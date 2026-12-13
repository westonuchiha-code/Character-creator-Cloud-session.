// A strip of the beanbag for review: three angles in its own look, then
// three colourways.
//
//   flutter test tool/beanbag_sheet_test.dart \
//     --dart-define=OUT=../../review --dart-define=TAG=new
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/beanbag');
const tag = String.fromEnvironment('TAG', defaultValue: 'new');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('beanbag strip', () async {
    const cell = 300.0;
    final t = roomObjectType('skBeanbag')!;
    final ways = colourwaysOf(t);
    final views = [
      (ways[0].id, 0.6, -0.4),
      (ways[0].id, 2.6, -0.25),
      (ways[0].id, -1.2, -0.8),
      for (final w in ways.skip(1).take(3)) (w.id, 0.6, -0.4),
    ];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final r = Renderer();
    for (final (i, (way, yaw, pitch)) in views.indexed) {
      final n = objectNode(t, colourway: way);
      final scene = Scene(
        sky: 0xFF2E2A3A,
        ambient: 0xFF8A8494,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 60,
        fogFar: 90,
      )..root.add(n);
      final cam = flushCamera(visibleBounds(n)!, yaw, pitch);
      canvas.save();
      canvas.translate(i * cell, 0);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell));
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, cell - 4, cell),
        ui.Paint()..color = const ui.Color(0xFF3A3448),
      );
      r.paint(
        canvas,
        const ui.Size(cell - 4, cell),
        scene,
        cam,
        const RenderOptions(wobble: false),
      );
      canvas.restore();
    }
    final img = await rec.endRecording().toImage(
      (cell * views.length).round(),
      cell.round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/beanbag_$tag.png').writeAsBytesSync(Uint8List.sublistView(png!));
  });
}
