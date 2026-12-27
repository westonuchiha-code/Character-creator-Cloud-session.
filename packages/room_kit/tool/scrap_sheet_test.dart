// The scrapyard's junk for review: a row per model, from the front, from
// behind, in the PS1 look, then its colourways, beside a post as tall as
// a person (1.75 m).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/scrap_sheet_test.dart --dart-define=OUT=../../review/scrap
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/scrap');

void main() {
  test('sheet', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    const w = 520, h = 420;
    final r = GpuRenderer();
    var cols = 0;
    for (final t in scrapObjects) {
      cols = math.max(cols, 2 + colourwaysOf(t).length);
    }
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, t) in scrapObjects.indexed) {
      final ways = colourwaysOf(t);
      for (final (i, (way, yaw, look)) in [
        ('original', 0.5, RenderOptions.clean),
        ('original', 3.7, RenderOptions.clean),
        ('original', 0.5, const RenderOptions()),
        for (final way in ways.skip(1)) (way.id, 0.5, RenderOptions.clean),
      ].indexed) {
        final n = objectNode(t, colourway: way);
        final b = visibleBounds(n)!;
        final scene =
            Scene(
                sky: 0xFF8FB4CC,
                ambient: 0xFF8A8C98,
                sunDirection: Vector3(-0.3, -1, -0.5),
                sunColor: 0xFFF0E8DA,
                fogNear: 60,
                fogFar: 90,
              )
              ..root.add(
                Node(
                  mesh: planeMesh(30, 30),
                  material: Surface(color: 0xFF7A6248, lit: false),
                  layer: -2,
                ),
              )
              ..root.add(n)
              ..root.add(
                Node(
                  mesh: boxMesh(0.4, 1.75, 0.3),
                  material: Surface(color: 0xFFE8467C),
                )..position = Vector3(b[3] + 0.4, 0.875, b[5]),
              );
        final img = await r.renderImage(
          scene,
          flushCamera(b, yaw, -0.22),
          look,
          width: w,
          height: h,
        );
        canvas.drawImage(
          img,
          ui.Offset(i * w.toDouble(), row * h.toDouble()),
          ui.Paint(),
        );
      }
    }
    final img = await rec.endRecording().toImage(
      w * cols,
      h * scrapObjects.length,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/scrap.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
