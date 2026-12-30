// A sheet of a small and a big room's lamps: as they were, and with the
// room's own light down, the lamps' brightness and reach changed; in both
// looks. OUT=folder.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/lamps');

/// A room 4 by 4 m (or 12 by 9) with three floor lamps, lit.
RoomDesign lampRoom(RoomLamps l, {bool big = false}) => repairRoom(
  RoomDesign(
    name: 'Lamps',
    width: big ? 24 : 8,
    depth: big ? 18 : 8,
    height: big ? 4 : 2.8,
    walls: 'dgRuinCourses',
    floor: 'dgRuinFlags',
    trim: const WallTrim(band: 'oak', skirting: 'stone', cornice: 'stepped'),
    lamps: l,
    objects: [
      for (final (i, (x, z)) in [
        (0, 0),
        (big ? 22 : 7, 1),
        (big ? 12 : 0, big ? 0 : 6),
      ].indexed)
        PlacedObject(
          id: 'l$i',
          type: 'floorLamp',
          x: x,
          z: z,
          state: const {'on': true},
        ),
    ],
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('lamps', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer.enabled ? GpuRenderer() : Renderer();
    const w = 760, h = 520;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const dark = RoomLamps(daylight: 0.4, brightness: 0.8, reach: 0.5);
    for (final (i, (d, clean)) in [
      (lampRoom(RoomLamps.standard), true),
      (lampRoom(dark), true),
      (lampRoom(const RoomLamps(daylight: 0.15, reach: 0.6)), false),
      (lampRoom(const RoomLamps(brightness: 0.3, daylight: 0.7)), false),
      (lampRoom(RoomLamps.standard, big: true), true),
      (
        lampRoom(
          const RoomLamps(daylight: 0.3, brightness: 1.6, reach: 0.8),
          big: true,
        ),
        true,
      ),
    ].indexed) {
      final v = await instantiateRoom(buildRoomModel(d));
      final (ambient, sun) = outdoorLight(d);
      final scene = Scene(
        sky: 0xFF14121C,
        ambient: ambient,
        sunDirection: roomSunDirection.clone(),
        sunColor: sun,
        fogNear: 60,
        fogFar: 90,
      )..root.add(v.root);
      v.light(scene);
      final at = Vector3(0.6, 1.7, d.depthM / 2 - 0.3);
      final cam = Camera(yaw: 0.15, pitch: -0.12, fov: 74, near: 0.05)
        ..position = at;
      v.cutawayAt(at);
      final img = await r.renderImage(
        scene,
        cam,
        clean ? RenderOptions.clean : const RenderOptions(fog: false),
        width: w,
        height: h,
      );
      canvas.drawImage(
        img,
        ui.Offset((i % 2) * w + 0.0, (i ~/ 2) * h + 0.0),
        ui.Paint(),
      );
      v.dispose();
    }
    final img = await rec.endRecording().toImage(2 * w, 3 * h);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/lamps.png').writeAsBytesSync(Uint8List.sublistView(b!));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
