// The candy and ice cream for review (candy.png): a row per model with
// every wrapper or label it can swap to, in the clean look, then one row
// of every model in the PS1 look. Every picture is labelled.
//
//   flutter test tool/candy_sheet_test.dart --dart-define=OUT=../../review/rooms
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/candy');

const _cell = 200.0, _name = 150.0, _cols = 7, _ink = 0xFFF2EEE4;

void _text(ui.Canvas c, String s, double x, double y, {double size = 13}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(_ink)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 190));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('candy sheet', () async {
    await _fonts();
    final r = Renderer();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final bg = ui.Paint()..color = const ui.Color(0xFF3A3448);
    final rows = candyObjects.length + 1;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, _name + _cols * _cell, rows * _cell),
      ui.Paint()..color = const ui.Color(0xFF242030),
    );
    void draw(
      int row,
      int col,
      RoomObjectType t,
      String label, {
      int look = 0,
      bool ps1 = false,
    }) {
      final n = objectNode(
        t,
        state: {'alt': look == 1, 'look': look >= 2 ? look - 1 : 0},
      );
      final scene = Scene(
        sky: 0xFF2E2A3A,
        ambient: 0xFF8A8494,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 60,
        fogFar: 90,
      )..root.add(n);
      final cam = flushCamera(visibleBounds(n)!, 0.35, -0.5);
      canvas.save();
      canvas.translate(_name + col * _cell, row * _cell);
      canvas.clipRect(const ui.Rect.fromLTWH(0, 0, _cell - 4, _cell - 4));
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, _cell - 4, _cell - 4), bg);
      r.paint(
        canvas,
        const ui.Size(_cell - 4, _cell - 24),
        scene,
        cam,
        ps1 ? const RenderOptions(wobble: false) : RenderOptions.clean,
      );
      _text(canvas, label, 6, _cell - 22, size: 12);
      canvas.restore();
    }

    for (final (i, t) in candyObjects.indexed) {
      _text(canvas, t.label, 8, i * _cell + 10, size: 15);
      final names = candyLookNames[t.id]!;
      for (final (l, name) in names.indexed) {
        draw(i, l, t, 'Wrapper: $name', look: l);
      }
    }
    final last = rows - 1;
    _text(canvas, 'PS1 look', 8, last * _cell + 10, size: 15);
    for (final (i, t) in candyObjects.indexed) {
      draw(last, i, t, 'PS1: ${t.id}', ps1: true);
    }
    final img = await rec.endRecording().toImage(
      (_name + _cols * _cell).round(),
      (rows * _cell).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/candy.png').writeAsBytesSync(Uint8List.sublistView(png!));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
