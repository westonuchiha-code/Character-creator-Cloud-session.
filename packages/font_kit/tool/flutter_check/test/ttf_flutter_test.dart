// Proves the exported .ttf works in Flutter's text engine and draws the
// review sheet (review/fonts_*.png in the repo root, git-ignored).
//
//   cd packages/font_kit/tool/flutter_check && flutter test
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';

const _bg = 0xFF1B1F33;
const _panel = 0xFF2A3A8C;
const _panelEdge = 0xFFE8E8F8;
const _white = 0xFFFFFFFF;
const _gold = 0xFFFFD866;
const _dim = 0xFF8C93B8;

/// Text drawn by Flutter from the exported TTF, as ARGB pixels.
Future<PixelBuffer> flutterLine(
  String text,
  double fontSize,
  int w,
  int h,
) async {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'DialogTtf',
        fontSize: fontSize,
        color: const Color(0xFFFFFFFF),
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  tp.paint(canvas, Offset.zero);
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
  final font = buildDialogFont();

  testWidgets('exported TTF draws in Flutter and makes the review sheet', (
    tester,
  ) async {
    final ttf = exportTtf(font, family: 'Dialog');
    final review = Directory('../../../../review')..createSync(recursive: true);
    File('${review.path}/Dialog.ttf').writeAsBytesSync(ttf);

    await tester.runAsync(() async {
      final loader = FontLoader('DialogTtf')
        ..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(ttf))));
      await loader.load();

      // Does Flutter draw the text the same way the bitmaps do?
      const proof = 'Hello, Wörld! ようこそ ゲームスタート';
      final flutterPx = await flutterLine(proof, 26, 900, 40);
      final ours = PixelBuffer(900, 40);
      font.draw(ours, proof, 0, 0, style: const PixelTextStyle(scale: 2));
      // Compare dot for dot, allowing the engine's own whole-dot offset.
      var flutterInk = 0, oursInk = 0, bestSame = 0, bestDy = 0, bestDx = 0;
      for (final p in flutterPx.pixels) {
        if ((p >>> 24) > 127) flutterInk++;
      }
      for (final p in ours.pixels) {
        if (p != 0) oursInk++;
      }
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          var same = 0;
          for (var yy = 4; yy < 36; yy++) {
            for (var xx = 4; xx < 890; xx++) {
              if (ours.at(xx, yy) != 0 &&
                  (flutterPx.at(xx + dx, yy + dy) >>> 24) > 127) {
                same++;
              }
            }
          }
          if (same > bestSame) {
            bestSame = same;
            bestDy = dy;
            bestDx = dx;
          }
        }
      }
      // ignore: avoid_print
      print(
        'Flutter vs bitmaps: offset ($bestDx,$bestDy), '
        '${(100 * bestSame / oursInk).toStringAsFixed(1)}% of our dots, '
        '${(100 * bestSame / flutterInk).toStringAsFixed(1)}% of its dots',
      );
      expect(flutterInk, greaterThan(500));
      expect(bestSame / oursInk, greaterThan(0.9));
      expect(bestSame / flutterInk, greaterThan(0.9));

      // ---- The sheet ----
      const cellW = 14 * 3, cellH = 15 * 3, per = 32;
      final cps = font.codePoints;
      final rows = (cps.length / per).ceil();
      const width = per * cellW + 20;
      final gridTop = 40;
      final samplesTop = gridTop + rows * cellH + 30;
      final sheet = PixelBuffer(width, samplesTop + 2600, background: _bg);

      void label(String t, int x, int y, [int color = _gold]) => font.draw(
        sheet,
        t,
        x,
        y,
        style: PixelTextStyle(scale: 2, color: color),
      );

      label(
        'Dialog: whole character set at 3x  (${cps.length} glyphs, cell 13 dots, '
        'kana 12 wide)',
        10,
        8,
      );
      for (var i = 0; i < cps.length; i++) {
        final x = 10 + (i % per) * cellW, y = gridTop + (i ~/ per) * cellH;
        sheet.fillRect(x, y, cellW - 2, cellH - 2, 0xFF232845);
        // Baseline guide.
        sheet.fillRect(x, y + font.ascent * 3, cellW - 2, 1, 0xFF3A4170);
        font.draw(
          sheet,
          String.fromCharCode(cps[i]),
          x + 2,
          y + 1,
          style: const PixelTextStyle(scale: 3, color: _white),
        );
      }

      var y = samplesTop;
      void section(String t) {
        label(t, 10, y);
        y += 28;
      }

      // A JRPG window with text at 1x, 2x, 4x.
      int window(
        String text,
        int scale,
        int x,
        int yy,
        int boxW, {
        PixelTextStyle? style,
      }) {
        final st = (style ?? const PixelTextStyle()).copyWith(scale: scale);
        final lay = font.layout(
          text,
          style: st,
          maxWidth: boxW - 16 * scale ~/ 2,
        );
        final boxH = lay.height + 12 * scale ~/ 2 + 4;
        sheet.fillRect(x, yy, boxW, boxH, _panelEdge);
        sheet.fillRect(x + 2, yy + 2, boxW - 4, boxH - 4, _panel);
        sheet.fillRect(x + 4, yy + 4, boxW - 8, boxH - 8, 0xFF1A2466);
        font.drawLayout(
          sheet,
          lay,
          x + 8 * scale ~/ 2 + 2,
          yy + 6 * scale ~/ 2 + 2,
        );
        return boxH;
      }

      section('English dialog box at 1x, 2x and 4x (white text, shadow)');
      const dialog = 'Welcome to Sunny Court!\nThe shop opens at dawn.';
      const shadowStyle = PixelTextStyle(color: _white, shadow: 0xFF000000);
      var x0 = 10;
      var tall = 0;
      for (final s in [1, 2, 4]) {
        final bw = s == 4 ? 760 : (s == 2 ? 400 : 200);
        final bh = window(dialog, s, x0, y, bw, style: shadowStyle);
        if (bh > tall) tall = bh;
        x0 += bw + 12;
        if (x0 > width - 200 && s != 4) {
          x0 = 10;
        }
      }
      y += tall + 24;

      section('Accented and extra characters at 1x, 2x, 4x');
      const accents =
          'Crème brûlée, jalapeño, Zoë, Æsir, façade, Übergrößen\n'
          '“Quoted” — ‘single’ … €5 £3 ¥100 © 2x² ± ?¿Qué? ¡Hola!';
      for (final s in [1, 2]) {
        final lay = font.draw(
          sheet,
          accents,
          10,
          y,
          style: PixelTextStyle(scale: s, color: _white),
          maxWidth: width - 20,
        );
        y += lay.height + 12;
      }
      final lay4 = font.draw(
        sheet,
        'Crème brûlée, façade Ünï',
        10,
        y,
        style: const PixelTextStyle(scale: 4, color: _white),
      );
      y += lay4.height + 20;

      section('Japanese: hiragana and katakana at 1x, 2x, 4x');
      const ja = <String>['ようこそ！', 'ゲームスタート', 'ポーション'];
      for (final s in [1, 2, 4]) {
        var xx = 10, rowH = 0;
        for (final t in ja) {
          final l = font.draw(
            sheet,
            t,
            xx,
            y,
            style: PixelTextStyle(scale: s, color: _white),
          );
          xx += l.textWidth + 24 * s ~/ 1;
          if (l.height > rowH) rowH = l.height;
        }
        y += rowH + 14;
      }
      final jaLong =
          'ひらがな: あいうえお かきくけこ さしすせそ たちつてと なにぬねの はひふへほ まみむめも やゆよ らりるれろ わゐゑをん\n'
          'カタカナ: アイウエオ カキクケコ サシスセソ タチツテト ナニヌネノ ハヒフヘホ マミムメモ ヤユヨ ラリルレロ ワヰヱヲン\n'
          'にごり: がぎぐげご ざじずぜぞ だぢづでど ばびぶべぼ ぱぴぷぺぽ ゔ ガギグゲゴ ザジズゼゾ ダヂヅデド バビブベボ パピプペポ ヴ\n'
          'ちいさい: ぁぃぅぇぉっゃゅょゎ ァィゥェォッャュョヮヵヶ   ー ・ 、。「こんにちは」『ほん』～！？\n'
          'まぎらわしい: シ ツ ソ ン ク ケ ウ ワ ヌ ス ぬ め ね れ わ い り は ほ l 1 I O 0';
      final ljl = font.draw(
        sheet,
        jaLong,
        10,
        y,
        style: const PixelTextStyle(scale: 2, color: _white),
        maxWidth: width - 20,
      );
      y += ljl.height + 16;

      section('Outline and drop shadow (at 1x, 2x, 4x)');
      sheet.fillRect(10, y, width - 20, 130, 0xFF6EA8E8);
      sheet.fillRect(10, y + 130, width - 20, 100, 0xFF3A7A3A);
      var xx = 20;
      for (final s in [1, 2, 4]) {
        final a = font.draw(
          sheet,
          'Outline ゆうしゃ',
          xx,
          y + 12,
          style: PixelTextStyle(scale: s, color: _white, outline: 0xFF000000),
        );
        font.draw(
          sheet,
          'Outline ゲーム',
          xx,
          y + 14 + a.height + 6 * s,
          style: PixelTextStyle(scale: s, color: _white, outline: 0xFF000000),
        );
        xx += 300 + (s == 4 ? 100 : 0);
      }
      xx = 20;
      for (final s in [1, 2, 4]) {
        final a = font.draw(
          sheet,
          'Shadow ポーション',
          xx,
          y + 140,
          style: PixelTextStyle(scale: s, color: _white, shadow: 0xFF202020),
        );
        font.draw(
          sheet,
          'Both ようこそ',
          xx,
          y + 144 + a.height,
          style: PixelTextStyle(
            scale: s,
            color: _gold,
            outline: 0xFF402000,
            shadow: 0xAA000000,
          ),
        );
        xx += 300 + (s == 4 ? 100 : 0);
      }
      y += 240;
      font.draw(
        sheet,
        'Wrapped, centred (box 150 dots wide), right aligned:',
        10,
        y,
        style: const PixelTextStyle(scale: 1, color: _dim),
      );
      y += 18;
      var bx = 10;
      for (final al in PixelAlign.values) {
        sheet.fillRect(bx, y, 150, 62, _panel);
        font.draw(
          sheet,
          'Welcome to Sunny Court! The shop opens at dawn.',
          bx,
          y + 2,
          maxWidth: 150,
          style: PixelTextStyle(align: al, color: _white),
        );
        bx += 170;
      }
      y += 80;

      section(
        'Exported TTF drawn by Flutter\'s text engine (top) vs our bitmaps (bottom)',
      );
      sheet.drawBuffer(flutterPx, 10, y);
      y += 44;
      sheet.drawBuffer(ours, 10, y);
      y += 44;
      final big = await flutterLine(proof, 52, 1800, 70);
      final bigOurs = PixelBuffer(1800, 70);
      font.draw(bigOurs, proof, 0, 0, style: const PixelTextStyle(scale: 4));
      sheet.drawBuffer(big, 10, y);
      y += 74;
      sheet.drawBuffer(bigOurs, 10, y);
      y += 80;

      // Trim the sheet to what was used.
      final out = PixelBuffer(width, y + 10, background: _bg);
      for (var row = 0; row < out.height; row++) {
        for (var col = 0; col < width; col++) {
          out.pixels[row * width + col] = sheet.pixels[row * width + col];
        }
      }
      File('${review.path}/fonts_halfway.png').writeAsBytesSync(out.toPng());
    });
  });
}
