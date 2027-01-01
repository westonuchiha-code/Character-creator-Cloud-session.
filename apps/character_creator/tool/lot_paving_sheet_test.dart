// Buildings' own paving (AreaBuilding.paving) beside a street that bends,
// a straight one and none near: its edges run straight, joined to the
// street's pavement.
//
//   OUT=some/dir flutter test --enable-impeller --enable-flutter-gpu \
//     tool/lot_paving_sheet_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

final _out = Platform.environment['OUT'] ?? 'build/lot_paving';

/// Four shops side by side and one apart, paved [paving] metres out, by a
/// street through [points].
RoomDesign lots(
  List<(int, int)> points, {
  double paving = 1.5,
  bool front = true,
}) => repairRoom(
  RoomDesign(
    name: 'Lots',
    width: 160,
    depth: 110,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF8CC8F0,
    streets: [RoomStreet(id: 's', points: points)],
    buildings: [
      for (final (i, x) in [24, 44, 64, 84, 116].indexed)
        BuildingType.shop
            .make('b$i', x, 30)
            .copyWith(
              width: 20,
              depth: 18,
              paving: paving,
              pavingFront: front,
              shutter: ShutterState.none,
            ),
    ],
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  Directory(_out).createSync(recursive: true);
  const bend = [(4, 58), (60, 63), (110, 70), (156, 62)];
  for (final (name, d) in [
    ('bend', lots(bend)),
    ('bend_round', lots(bend, paving: 2.5, front: false)),
    ('straight', lots([(4, 62), (156, 62)])),
    ('apart', lots([(4, 90), (156, 90)])),
  ]) {
    testWidgets(name, (t) async {
      await t.runAsync(() async {
        final v = await instantiateRoom(buildRoomModel(d));
        final (ambient, sun) = outdoorLight(d);
        final s = Scene(
          sky: d.sky,
          ambient: ambient,
          sunDirection: roomSunDirection,
          sunColor: sun,
        )..root.add(v.root);
        for (final (view, eye, to) in [
          ('above', Vector3(-2, 30, 14), Vector3(-2, 0, -3)),
          ('eye', Vector3(-29, 2.4, 0.5), Vector3(-10, 0, -2.5)),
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
            width: 1280,
            height: 720,
          );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$_out/${name}_$view.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        }
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
