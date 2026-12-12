// Review sheet for Dialog's hiragana:
//   dart run tool/kana_sheet.dart <out.png> [previous Dialog.font.json]
import 'dart:convert';
import 'dart:io';

import 'package:font_kit/font_kit.dart';

const _rows = [
  'あいうえおかきくけこさしすせそたちつてと',
  'なにぬねのはひふへほまみむめもやゆよらり',
  'るれろわゐゑをん',
  'がぎぐげござじずぜぞだぢづでどばびぶべぼ',
  'ぱぴぷぺぽゔぁぃぅぇぉっゃゅょゎ',
];

const _words = [
  'ようこそ！',
  '「ちいさな　まちへ　ようこそ。」',
  '「ぼうけんを　はじめますか？」',
  'やくそう　まほうつかい',
  'ふしぎな　ぬいぐるみ',
  'ありがとう　ございます',
  'きゃっきゃ　ちょっと　しゅっぱつ',
];

void main(List<String> args) {
  final font = buildDialogFont();
  final old = args.length > 1
      ? PixelFont.fromJson(jsonDecode(File(args[1]).readAsStringSync()))
      : null;
  final buf = PixelBuffer(980, 1470, background: 0xFF1B2038);
  const label = PixelTextStyle(color: 0xFFFFD75E);
  var y = 8;
  void table(PixelFont f, String title, int color) {
    font.draw(buf, title, 8, y, style: label);
    y += 18;
    for (final r in _rows) {
      f.draw(buf, r, 8, y, style: PixelTextStyle(scale: 4, color: color));
      y += 15 * 4;
    }
    y += 6;
  }

  if (old != null) table(old, 'Previous, 4x', 0xFFFF9C9C);
  table(font, 'New, 4x', 0xFFB8FFC0);
  font.draw(buf, 'Words at 1x, 2x and 4x', 8, y, style: label);
  y += 18;
  for (final w in _words) {
    for (final s in [1, 2, 4]) {
      font.draw(buf, w, 8, y, style: PixelTextStyle(scale: s));
      y += 15 * s;
    }
    y += 6;
  }
  File(args.isEmpty ? 'kana_sheet.png' : args.first)
    ..createSync(recursive: true)
    ..writeAsBytesSync(buf.toPng());
}
