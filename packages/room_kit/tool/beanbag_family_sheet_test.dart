// The beanbag family for review: each new seat from three angles, then
// its colourways, the classic round one at the end of each row; in
// sheets of [rows] seats.
//
//   flutter test tool/beanbag_family_sheet_test.dart \
//     --dart-define=OUT=../../review
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/beanbag');
const rows = int.fromEnvironment('ROWS', defaultValue: 4);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('beanbag family sheets', () async {
    const cell = 300.0;
    final classic = roomObjectType('skBeanbag')!;
    final r = Renderer();
    for (var s = 0; s * rows < beanbagObjects.length; s++) {
      final types = beanbagObjects.skip(s * rows).take(rows).toList();
      var cols = 0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (row, t) in types.indexed) {
        final ways = colourwaysOf(t);
        // One scale along a row: framed to hold the seat and the classic.
        final frame = visibleBounds(
          Node(children: [objectNode(t), objectNode(classic)]),
        )!;
        final views = [
          (t, ways[0].id, 0.6, -0.4),
          (t, ways[0].id, 2.6, -0.25),
          (t, ways[0].id, -1.2, -0.8),
          for (final w in ways.skip(1)) (t, w.id, 0.6, -0.4),
          (classic, 'original', 0.6, -0.4),
        ];
        if (views.length > cols) cols = views.length;
        for (final (i, (type, way, yaw, pitch)) in views.indexed) {
          final n = objectNode(type, colourway: way);
          final scene = Scene(
            sky: 0xFF2E2A3A,
            ambient: 0xFF8A8494,
            sunDirection: Vector3(-0.3, -1, -0.5),
            sunColor: 0xFFE8E2D6,
            fogNear: 60,
            fogFar: 90,
          )..root.add(n);
          final cam = flushCamera(frame, yaw, pitch);
          canvas.save();
          canvas.translate(i * cell, row * cell);
          canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4));
          canvas.drawRect(
            const ui.Rect.fromLTWH(0, 0, cell - 4, cell - 4),
            ui.Paint()..color = const ui.Color(0xFF3A3448),
          );
          r.paint(
            canvas,
            const ui.Size(cell - 4, cell - 4),
            scene,
            cam,
            const RenderOptions(wobble: false),
          );
          canvas.restore();
        }
      }
      final img = await rec.endRecording().toImage(
        (cell * cols).round(),
        (cell * types.length).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/beanbags_${s + 1}.png')
          .writeAsBytesSync(Uint8List.sublistView(png!));
    }
  });
}
