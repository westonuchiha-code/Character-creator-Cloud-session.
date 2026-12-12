// Draws review/fonts_kana_fix.png: the kana tables and samples, with the
// first (stroke-drawn) hiragana beside the new hand-pixelled ones.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:font_kit/font_kit.dart';
import 'package:font_kit/src/dialog/strokes.dart';

import 'old_hiragana.dart' as old;

void main() {
  test('kana sheet', () {
    final font = buildDialogFont();
    const bg = 0xFF1B1F33, white = 0xFFFFFFFF, gold = 0xFFFFD866;
    const width = 1280;
    final sheet = PixelBuffer(width, 2400, background: bg);
    var y = 8;
    void label(String t) {
      font.draw(
        sheet,
        t,
        10,
        y,
        style: const PixelTextStyle(scale: 2, color: gold),
      );
      y += 30;
    }

    void table(String chars, {int scale = 3, int per = 25}) {
      final cw = 13 * scale, ch = 14 * scale;
      final cs = chars.runes.toList();
      for (var i = 0; i < cs.length; i++) {
        final x = 10 + (i % per) * cw, yy = y + (i ~/ per) * ch;
        sheet.fillRect(x, yy, cw - 2, ch - 2, 0xFF232845);
        sheet.fillRect(x, yy + 11 * scale, cw - 2, 1, 0xFF3A4170);
        font.draw(
          sheet,
          String.fromCharCode(cs[i]),
          x + 1,
          yy + 1,
          style: PixelTextStyle(scale: scale, color: white),
        );
      }
      y += ((cs.length / per).ceil()) * ch + 14;
    }

    label('Hiragana (plain)');
    table('あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわゐゑをん');
    label('Hiragana voiced, half-voiced, small');
    table('がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽゔぁぃぅぇぉっゃゅょゎ');
    label('Katakana (plain)');
    table('アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヰヱヲンー');
    label('Katakana voiced, half-voiced, small');
    table('ガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポヴァィゥェォッャュョヮヵヶ');

    label('Worst ones: first version (top) and new (below), at 4x');
    const worst = 'あおそゐゑみむよらるなす';
    final cw = 13 * 4;
    for (var i = 0; i < worst.length; i++) {
      final c = worst[i];
      final x = 10 + i * (cw + 18);
      final rows = strokesToRows(old.hiraganaStrokes[c]!, height: 11);
      final g = Glyph.parse(
        rows.split('/').take(usedRows(rows)).join('/'),
        top: 1,
        advance: 12,
      );
      final f2 = PixelFont(
        name: 'old',
        cellHeight: 13,
        ascent: 11,
        glyphs: {c.runes.first: g},
        fallback: g,
      );
      sheet.fillRect(x, y, cw, 13 * 4, 0xFF3A2430);
      f2.draw(
        sheet,
        c,
        x,
        y,
        style: const PixelTextStyle(scale: 4, color: 0xFFFF9A9A),
      );
      sheet.fillRect(x, y + 13 * 4 + 4, cw, 13 * 4, 0xFF243A30);
      font.draw(
        sheet,
        c,
        x,
        y + 13 * 4 + 4,
        style: const PixelTextStyle(scale: 4, color: 0xFFA6FFB4),
      );
    }
    y += 13 * 8 + 24;

    label('Samples at 1x, 2x and 4x');
    for (final s in [
      'ようこそ！　ゲームスタート　ポーション',
      '「ちいさな　まちへ　ようこそ。」',
      '「ぼうけんを　はじめますか？」',
    ]) {
      for (final sc in [1, 2, 4]) {
        final lay = font.draw(
          sheet,
          s,
          10,
          y,
          style: PixelTextStyle(scale: sc, color: white),
          maxWidth: width - 20,
        );
        y += lay.height + 8;
      }
      y += 10;
    }
    final out = PixelBuffer(width, y + 10, background: bg);
    for (var i = 0; i < out.pixels.length; i++) {
      out.pixels[i] = sheet.pixels[i];
    }
    final dir = Directory('../../../../review')..createSync(recursive: true);
    File('${dir.path}/fonts_kana_fix.png').writeAsBytesSync(out.toPng());
  });
}
