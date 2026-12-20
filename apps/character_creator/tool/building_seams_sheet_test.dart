// Review sheet: seams in building meshes. Every building type on flat
// ground under a magenta sky, in the PS1 look (and the walk-up flats in
// the clean look), so any crack between wall pieces shows as magenta
// through the wall. Each picture's label counts crack pixels: magenta
// with wall on both sides of it (left and right, or above and below).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/building_seams_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=NAME=seams_before.png
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

const _name = String.fromEnvironment('NAME', defaultValue: 'seams.png');
const _magenta = 0xFFFF00FF;
const _w = int.fromEnvironment('W', defaultValue: 320);
const _h = int.fromEnvironment('H', defaultValue: 240);
const _zoom = String.fromEnvironment('ZOOM', defaultValue: '1.25');

/// Pixels of [img] that are sky with wall either side of them.
Future<(int, ui.Image)> cracks(ui.Image img) async {
  final bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final w = img.width, h = img.height;
  bool sky(int x, int y) {
    final i = (y * w + x) * 4;
    final r = bytes.getUint8(i), g = bytes.getUint8(i + 1);
    final b = bytes.getUint8(i + 2);
    return r > 180 && g < 90 && b > 180;
  }

  // (A run of at most 3 sky pixels with wall at both its ends, across
  // or down: the PS1 look draws at a lower resolution, scaled up.)
  bool thin(int x, int y, int dx, int dy) {
    for (var a = 1; a <= 3; a++) {
      final xa = x - dx * a, ya = y - dy * a;
      if (xa < 0 || ya < 0) return false;
      if (sky(xa, ya)) continue;
      for (var b = 1; b + a <= 4; b++) {
        final xb = x + dx * b, yb = y + dy * b;
        if (xb >= w || yb >= h) return false;
        if (!sky(xb, yb)) return true;
      }
      return false;
    }
    return false;
  }

  var n = 0;
  final marked = Uint8List.fromList(bytes.buffer.asUint8List());
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (sky(x, y) && (thin(x, y, 1, 0) || thin(x, y, 0, 1))) {
        n++;
        // (Marked bright green on the sheet.)
        final i = (y * w + x) * 4;
        marked
          ..[i] = 0
          ..[i + 1] = 255
          ..[i + 2] = 0;
      }
    }
  }
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(marked, w, h, ui.PixelFormat.rgba8888, c.complete);
  return (n, await c.future);
}

Future<ui.Image> _shot(RoomDesign d, Camera cam, RenderOptions o) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final scene = roomScene();
  roomSkyOn(scene, d);
  scene
    ..fogNear = 4000
    ..fogFar = 5000;
  scene.root.add(v.root);
  v.light(scene);
  return GpuRenderer().renderImage(scene, cam, o, width: _w, height: _h);
}

Camera _look(Vector3 from, Vector3 at, {double fov = 50}) {
  final f = at - from;
  final flat = math.sqrt(f.x * f.x + f.z * f.z);
  return Camera(
    yaw: math.atan2(-f.x, -f.z),
    pitch: math.atan2(f.y, flat),
    fov: fov,
    near: 0.05,
  )..position = from;
}

void main() {
  testWidgets('building seams sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      // (Seen from far enough to frame the tallest towers whole.)
      final ps1 = const RenderOptions().copyWith(drawDistance: 300);
      final clean = RenderOptions.clean.copyWith(drawDistance: 300);
      final pics = <(String, ui.Image)>[];
      var total = 0;
      Future<void> one(BuildingType type, RenderOptions o, String look) async {
        const base = RoomDesign(
          name: 'Lot',
          width: 200,
          depth: 200,
          floor: 'phConcrete',
          outdoor: true,
          sky: _magenta,
        );
        final b0 = type.make('b', 0, 0);
        final (cx, cz) = b0.cells;
        final b = b0.copyWith(x: (200 - cx) ~/ 2, z: (200 - cz) ~/ 2);
        final d = repairRoom(
          base.copyWith(buildings: [b], skyFade: () => null),
        );
        final (x0, z0, x1, z1) = buildingRect(d, d.buildings.single);
        final size = math.max(x1 - x0, z1 - z0);
        final top = b.floors * b.storey + 1.5;
        final at = Vector3(0, top * 0.55, 0);
        final r = math.max(size, top) * double.parse(_zoom) + 3;
        final from = at + Vector3(r * 0.6, r * 0.25, r * 0.8);
        final img = await _shot(d, _look(from, at), o);
        final (n, shown) = await cracks(img);
        total += n;
        // ignore: avoid_print
        print('CRACKS ${type.name} $look $n');
        pics.add(('${type.label} ($look): $n', shown));
      }

      const only = String.fromEnvironment('ONLY');
      for (final type in BuildingType.values) {
        if (only.isNotEmpty && !only.split(',').contains(type.name)) continue;
        await one(type, ps1, 'PS1');
      }
      await one(BuildingType.flats, clean, 'clean');
      await sheet(_name, pics, cols: only.isEmpty ? 5 : 2, cw: _w, ch: _h);
      // ignore: avoid_print
      print('CRACK PIXELS TOTAL $total');
    });
  });
}
