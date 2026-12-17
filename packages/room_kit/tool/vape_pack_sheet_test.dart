// The vape packaging and the cartridge stand for review: one sheet per
// model (<id>.png): every picture it can swap to, every colourway, then
// its front, side and back and a PS1-look picture. Every picture is
// labelled.
//
//   flutter test tool/vape_pack_sheet_test.dart --dart-define=OUT=../../review/packaging
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/vape_pack');
const only = String.fromEnvironment('ONLY');

const _cell = 240.0, _cols = 6, _ink = 0xFFF2EEE4;

void _text(ui.Canvas c, String s, double x, double y, {double size = 13}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(_ink)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 230));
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
  test('vape packaging sheets', () async {
    await _fonts();
    final r = Renderer();
    for (final t in vapePackObjects) {
      if (only.isNotEmpty && t.id != only) continue;
      final looks = vapePackLookNames[t.id]!;
      final ways = colourwaysOf(t);
      // Rows: pictures; colourways (one or two rows); views.
      final wayRows = (ways.length / _cols).ceil();
      final rows = 1 + wayRows + 1;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final bg = ui.Paint()..color = const ui.Color(0xFF3A3448);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, _cols * _cell, rows * _cell + 30),
        ui.Paint()..color = const ui.Color(0xFF242030),
      );
      _text(canvas, t.label, 8, 6, size: 16);
      void draw(
        int row,
        int col,
        String label, {
        int look = 0,
        String? way,
        double yaw = 0.45,
        double pitch = -0.35,
        bool ps1 = false,
      }) {
        final n = objectNode(
          t,
          state: {'alt': look == 1, 'look': look >= 2 ? look - 1 : 0},
          colourway: way,
        );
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
        canvas.translate(col * _cell, 30 + row * _cell);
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

      for (final (l, name) in looks.indexed) {
        draw(0, l, name, look: l, yaw: 0.25);
      }
      for (final (i, w) in ways.indexed) {
        draw(1 + i ~/ _cols, i % _cols, w.label, way: w.id, look: i % 4);
      }
      final v = rows - 1;
      draw(v, 0, 'Front', yaw: 0, pitch: -0.15);
      draw(v, 1, 'Side', yaw: math.pi / 2, pitch: -0.15);
      draw(v, 2, 'Back', yaw: math.pi, pitch: -0.15);
      draw(v, 3, 'From above', yaw: 0.6, pitch: -1.0);
      draw(v, 4, 'PS1 look', ps1: true);
      if (ways.any((w) => w.isClear)) {
        final c = ways.firstWhere((w) => w.isClear);
        draw(v, 5, '${c.label}: inside', way: c.id, yaw: 0.2, pitch: -0.2);
      } else {
        draw(v, 5, 'Close, low', yaw: -0.5, pitch: -0.1);
      }
      final img = await rec.endRecording().toImage(
        (_cols * _cell).round(),
        (rows * _cell + 30).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/${t.id}.png').writeAsBytesSync(Uint8List.sublistView(png!));
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
