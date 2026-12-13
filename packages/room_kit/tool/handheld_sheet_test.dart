// The handheld LCD games for review: a row per shell, each display
// (loose, on a stand, carded) from the front and from above-left, then
// the shell's colourways (on the stand), and a close-up of the loose
// one; one sheet.
//
//   flutter test tool/handheld_sheet_test.dart \
//     --dart-define=OUT=../../review
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/handheld');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('handheld games sheet', () async {
    const cell = 260.0;
    final r = Renderer();
    const shells = ['hhClassic', 'hhQuiz', 'hhTall'];
    var cols = 0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, id) in shells.indexed) {
      final loose = roomObjectType(id)!;
      final stand = roomObjectType('${id}Stand')!;
      final card = roomObjectType('${id}Card')!;
      final ways = colourwaysOf(stand);
      // (Each picture framed on its own: they are tiny.)
      final views = [
        (loose, 'original', 0.0, -1.2),
        (loose, 'original', 0.7, -0.5),
        (stand, 'original', 0.0, -0.15),
        (stand, 'original', 0.8, -0.35),
        (card, 'original', 0.0, -0.1),
        (card, 'original', 0.9, -0.3),
        for (final w in ways.skip(1)) (stand, w.id, 0.35, -0.25),
        for (final w in ways.skip(1)) (card, w.id, 0.35, -0.2),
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
        final cam = flushCamera(visibleBounds(n)!, yaw, pitch);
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
      (cell * shells.length).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/lcd_games.png').writeAsBytesSync(Uint8List.sublistView(png!));
  });
}
