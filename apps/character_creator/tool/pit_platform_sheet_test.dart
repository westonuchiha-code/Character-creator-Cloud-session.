// Platforms over a pit, in walk mode: a run of tiles level with the floor
// with someone on them, one of them gone, and platforms low over deep
// water. One picture.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/pit_platform_sheet_test.dart --dart-define=OUT=/some/file.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/pits.png');
  test('platforms over a pit', () async {
    await GpuRenderer.prepare();
    RoomDesign put(RoomDesign d, RoomPlatform p, int x, int z) {
      final o = platformObject(p);
      final (n, why) = placeObject(d, o.type, x, z, 0, from: o);
      if (n == null) throw StateError(why!);
      return n;
    }

    var tiles = const RoomDesign(
      name: 'Hall',
      width: 40,
      depth: 28,
      height: 6,
      floor: 'tileCream',
      pits: [RoomPit(id: 'pit1', x: 12, z: 0, width: 16, depth: 28, deep: 6)],
    );
    for (var x = 12; x < 28; x += 4) {
      final p = RoomPlatform.of(PlatformMade.stone, PlatformKind.crumble);
      tiles = put(tiles, p.copyWith(top: 0), x, 12);
    }
    var water = const RoomDesign(
      name: 'Yard',
      width: 40,
      depth: 28,
      height: 4,
      openSky: true,
      pits: [
        RoomPit(
          id: 'pit1',
          x: 12,
          z: 0,
          width: 16,
          depth: 28,
          deep: 5,
          liquid: PitLiquid.water,
          level: 0.8,
        ),
      ],
    );
    for (final (i, made) in PlatformMade.values.indexed) {
      final p = RoomPlatform.of(made, PlatformKind.sink);
      water = put(water, p.copyWith(top: -0.6 + i * 0.2), 12 + i * 4, 12);
    }
    const w = 760.0, h = 520.0;
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, (d, x, wait)) in [
      (tiles, -1.0, 0.1),
      (tiles, -1.0, 2.2),
      (water, -5.0, 0.1),
    ].indexed) {
      final walk = RoomWalk(d, junoDesign);
      await walk.load(model);
      walk
        ..x = x
        ..z = 0
        ..y = 0
        ..facing = 1.5708
        ..camYaw = 0.6
        ..camPitch = -0.55
        ..camDist = 5.5;
      for (var k = 0; k < wait * 30; k++) {
        walk.step(1 / 30, turn: 1e-6);
      }
      final part = ui.PictureRecorder();
      walk.paint(
        ui.Canvas(part),
        const ui.Size(w, h),
        const RenderOptions(lowRes: 480, wobble: false),
      );
      c.drawImage(
        await part.endRecording().toImage(w.toInt(), h.toInt()),
        ui.Offset(i * (w + 8), 0),
        ui.Paint(),
      );
    }
    final img = await rec.endRecording().toImage((w * 3 + 16).toInt(), 520);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(out)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
