// Cars standing as scenery in a Room Creator area (room_car.dart): one
// picture of an outdoor area with every body in it wrecked, turned
// each way, from two sides (room_wrecks.png).
//
//   flutter test tool/room_wreck_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/sheets');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('room_wrecks.png', (tester) async {
    await tester.runAsync(() async {
      var d = const RoomDesign(
        name: 'Scrap Yard',
        outdoor: true,
        floor: 'asphalt',
        width: 56,
        depth: 40,
      );
      var i = 0;
      for (final body in carBodies) {
        final json = sceneryCar(
          CarKit.repair(
            CarKit.presets[i % CarKit.presets.length].withPart('body', body.id),
          ),
          stage: DamageStage.wrecked,
        );
        final type = carTypeFor(json)!;
        final turn = i % 4;
        final x = 3 + (i % 5) * 10, z = 4 + (i ~/ 5) * 16 + (i.isOdd ? 3 : 0);
        final (next, why) = placeObject(
          d,
          type,
          x,
          z,
          turn,
          from: PlacedObject(id: '', type: type, x: x, z: z, car: json),
        );
        expect(next, isNotNull, reason: '${body.id}: $why');
        d = next!;
        i++;
      }
      const w = 1400.0, h = 760.0;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final renderer = Renderer();
      for (final (k, yaw) in [0.7, -2.4].indexed) {
        final view = await instantiateRoom(buildRoomModel(d));
        final cars = await attachRoomCars(view, d);
        final scene = Scene(
          sky: 0xFF9DB8D0,
          ambient: 0xFF8A8C90,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFF0E8D8,
          fogNear: 80,
          fogFar: 140,
        )..root.add(view.root);
        view.light(scene);
        final cam = Camera(yaw: yaw, pitch: -0.5, fov: 40, near: 0.05);
        final span = math.max(d.widthM, d.depthM);
        cam.position = Vector3(0, 0.5, 0) - cam.forward * (span * 0.82);
        c.save();
        c.translate(k * w / 2, 0);
        c.clipRect(const ui.Rect.fromLTWH(0, 0, w / 2, h));
        renderer.paint(
          c,
          const ui.Size(w / 2, h),
          scene,
          cam,
          RenderOptions.clean,
        );
        c.restore();
        renderer.clearCache();
        cars.dispose();
        view.dispose();
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/room_wrecks.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
