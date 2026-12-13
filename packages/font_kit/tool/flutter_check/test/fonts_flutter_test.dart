// Every font's exported .ttf must draw in Flutter's own text engine, dot for
// dot like our bitmaps:  cd packages/font_kit/tool/flutter_check && flutter test
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';

Future<PixelBuffer> flutterLine(
  String family,
  String text,
  double fontSize,
  int w,
  int h,
) async {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family,
        fontSize: fontSize,
        color: const Color(0xFFFFFFFF),
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  tp.paint(canvas, const Offset(4, 4));
  final image = await rec.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final out = PixelBuffer(w, h);
  final b = data!.buffer.asUint8List();
  for (var i = 0; i < w * h; i++) {
    final a = b[i * 4 + 3];
    out.pixels[i] =
        (a << 24) | (b[i * 4] << 16) | (b[i * 4 + 1] << 8) | b[i * 4 + 2];
  }
  image.dispose();
  return out;
}

void main() {
  for (final info in allFonts) {
    testWidgets('${info.name}: Flutter draws the exported TTF', (tester) async {
      final font = info.build();
      final family = '${info.name}Ttf';
      final ttf = exportTtf(font, family: family);
      await tester.runAsync(() async {
        final loader = FontLoader(
          family,
        )..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(ttf))));
        await loader.load();
        var proof = 'Hello World 0123';
        if (info.id == 'runes') proof = 'THE GATE 0123';
        if (info.hasKana && info.id != 'comic') proof += ' ようこそ';
        if (info.id == 'comic') proof += ' ドドド';
        const scale = 2;
        final w = 900, h = font.cellHeight * scale + 8;
        final flutterPx = await flutterLine(
          family,
          proof,
          (font.cellHeight * scale).toDouble(),
          w,
          h,
        );
        final ours = PixelBuffer(w, h);
        font.draw(ours, proof, 4, 4, style: const PixelTextStyle(scale: scale));
        var flutterInk = 0, oursInk = 0, best = 0;
        for (final p in flutterPx.pixels) {
          if ((p >>> 24) > 127) flutterInk++;
        }
        for (final p in ours.pixels) {
          if (p != 0) oursInk++;
        }
        for (var dy = -4; dy <= 4; dy++) {
          for (var dx = -4; dx <= 4; dx++) {
            var same = 0;
            for (var y = 4; y < h - 4; y++) {
              for (var x = 4; x < w - 8; x++) {
                if (ours.at(x, y) != 0 &&
                    (flutterPx.at(x + dx, y + dy) >>> 24) > 127) {
                  same++;
                }
              }
            }
            if (same > best) best = same;
          }
        }
        // ignore: avoid_print
        print(
          '${info.name}: ${(100 * best / oursInk).toStringAsFixed(1)}% of our '
          'dots, ${(100 * best / flutterInk).toStringAsFixed(1)}% of Flutter\'s',
        );
        expect(flutterInk, greaterThan(200));
        expect(best / oursInk, greaterThan(0.9));
        expect(best / flutterInk, greaterThan(0.9));
      });
    });
  }
}
