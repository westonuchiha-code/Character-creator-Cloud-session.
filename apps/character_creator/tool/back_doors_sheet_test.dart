// Back and side doors (AreaBuilding.backDoor, leftDoor, rightDoor) on every
// building shape, seen from behind at each back corner, and close.
//
//   OUT=some/dir flutter test --enable-impeller --enable-flutter-gpu \
//     tool/back_doors_sheet_test.dart
//
// ONLY=box,dome: those shapes alone. STYLE=realistic: that look.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

final _env = Platform.environment;
final _out = _env['OUT'] ?? 'build/back_doors';
const _w = 960, _h = 600;

AreaBuilding _all(AreaBuilding b) =>
    b.copyWith(backDoor: true, leftDoor: true, rightDoor: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  final only = (_env['ONLY'] ?? '').split(',').where((s) => s != '').toSet();
  final real = _env['STYLE'] == 'realistic';
  Directory(_out).createSync(recursive: true);
  AreaBuilding of(BuildingType t) => _all(t.make('b', 30, 30));
  final house = of(BuildingType.house);
  final kinds = <String, AreaBuilding>{
    'box': house,
    'arched': house.copyWith(arches: true, timbered: true),
    'deck': house.copyWith(deck: true),
    'shop': of(BuildingType.shop),
    'school': of(BuildingType.school),
    'school_open': of(BuildingType.school).copyWith(shutter: ShutterState.open),
    'stairs': of(BuildingType.flats),
    for (final f in BuildingForm.values.skip(1))
      f.name: house.copyWith(
        form: f,
        width: 24,
        depth: 18,
        shutter: ShutterState.open,
      ),
  };
  for (final MapEntry(key: name, value: b) in kinds.entries) {
    if (only.isNotEmpty && !only.contains(name)) continue;
    testWidgets(name, (t) async {
      await t.runAsync(() async {
        final d = repairRoom(
          RoomDesign(
            name: 'Lot',
            width: 140,
            depth: 140,
            floor: 'phGrass',
            outdoor: true,
            sky: 0xFF8CC8F0,
            buildings: [b],
          ).copyWith(style: real ? RoomStyle.realistic : null),
        );
        final v = await instantiateRoom(buildRoomModel(d));
        final own = d.buildings.first;
        final (x0, z0, x1, z1) = buildingRect(d, own);
        final base = buildingBase(d, own).$1;
        final (ambient, sun) = outdoorLight(d);
        final s = Scene(
          sky: d.sky,
          ambient: ambient,
          sunDirection: roomSunDirection,
          sunColor: sun,
        );
        if (d.hasSky) roomSkyOn(s, d);
        s.root.add(v.root);
        final far = 5.0 + (x1 - x0) * 0.25;
        final back = Vector3((x0 + x1) / 2, base + 1.6, z0);
        for (final (view, eye, to) in [
          (
            'left',
            Vector3(x0 - far, base + 3.4, z0 - far),
            Vector3(x0 + 2, base + 1.4, z0 + 2),
          ),
          (
            'right',
            Vector3(x1 + far, base + 3.4, z0 - far),
            Vector3(x1 - 2, base + 1.4, z0 + 2),
          ),
          ('close', back + Vector3(1.6, 0, -4), back + Vector3(0, -0.4, 0)),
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
            RenderOptions.clean.copyWith(drawDistance: 120, fog: false),
            width: _w,
            height: _h,
          );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/${name}_$view.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
