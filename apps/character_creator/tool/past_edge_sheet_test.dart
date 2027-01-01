// The ground past an outdoor area's edge, seen from in the area: every
// kind of far backdrop, several grounds, times of day, snow, both looks.
//
//   OUT=some/dir flutter test --enable-impeller --enable-flutter-gpu \
//     tool/past_edge_sheet_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

final _out = Platform.environment['OUT'] ?? 'build/past_edge';
final _file = Platform.environment['FILE'] == '1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  Directory(_out).createSync(recursive: true);
  RoomDesign area(
    AreaBackdrop b, {
    String floor = 'phGrass',
    double snow = 0,
    bool land = false,
    int wide = 100,
  }) {
    final d = RoomDesign(
      name: 'Edge',
      width: wide,
      depth: 80,
      floor: floor,
      outdoor: true,
      sky: 0xFF8CC8F0,
      snow: snow,
      backdrop: b,
    );
    return repairRoom(
      land ? d.copyWith(terrain: () => RoomTerrain.flat(d)) : d,
    );
  }

  final at = {
    'hills': area(AreaBackdrop.hills),
    'land': area(AreaBackdrop.woodedHills, land: true),
    'mountains': area(AreaBackdrop.mountains, floor: 'phMeadow'),
    'mesas': area(AreaBackdrop.mesas, floor: 'phSand', land: true),
    'skyline': area(AreaBackdrop.skyline, floor: 'phPavement'),
    'harbour': area(AreaBackdrop.harbour, floor: 'phConcrete'),
    'snow': area(AreaBackdrop.woodedHills, snow: 0.8),
    'dusk': withTimeOfDay(area(AreaBackdrop.hills), DayTime.dusk),
    'night': withTimeOfDay(area(AreaBackdrop.hills), DayTime.night),
    'realistic': area(AreaBackdrop.hills).copyWith(style: RoomStyle.realistic),
    'big': area(AreaBackdrop.hills, wide: 400),
  };
  for (final MapEntry(key: name, value: d) in at.entries) {
    testWidgets(name, (t) async {
      await t.runAsync(() async {
        final root = _file
            ? (await loadGltfModel(exportRoomGlb(d))).node
            : (await instantiateRoom(buildRoomModel(d))).root;
        final (ambient, sun) = outdoorLight(d);
        final s = Scene(
          sky: d.sky,
          ambient: ambient,
          sunDirection: roomSunDirection,
          sunColor: sun,
        )..root.add(root);
        final hw = d.widthM / 2, hd = d.depthM / 2;
        for (final (view, eye, to) in [
          (
            'eye',
            Vector3(hw - 14, 2.2, hd - 12),
            Vector3(hw + 12, 0.4, hd + 2),
          ),
          ('high', Vector3(hw - 30, 16, hd - 26), Vector3(hw + 4, 0, hd + 4)),
        ]) {
          final way = to - eye;
          final img = await GpuRenderer().renderImage(
            s,
            Camera(
              yaw: math.atan2(-way.x, -way.z),
              pitch: math.asin(way.y / way.length),
              fov: 60,
              near: 0.05,
            )..position = eye,
            RenderOptions.clean.copyWith(drawDistance: 1000, fog: false),
            width: 1280,
            height: 720,
          );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/${name}_$view.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
