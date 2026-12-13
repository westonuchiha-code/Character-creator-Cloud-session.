// Quick look at a font: dart run tool/preview.dart <id> <out.png> [text...]
import 'dart:io';

import 'package:font_kit/font_kit.dart';

void main(List<String> a) {
  final font = buildFontById(a[0])!;
  final text = a.length > 2
      ? a.sublist(2).join('\n')
      : 'The quick brown fox jumps over the lazy dog 0123456789\n'
            'ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz\n'
            '!"#\$%&\'()*+,-./:;<=>?@[\\]^_`{|}~ ÀÉÎÕÜ çñß ¿¡\n'
            'ようこそ ゲームスタート ありがとう ガギ ドドド バーン！';
  final scale = int.tryParse(Platform.environment["SCALE"] ?? "") ?? 3;
  final lay = font.layout(text);
  final buf = PixelBuffer(
    lay.textWidth + 4,
    lay.height + 4,
    background: 0xFF1B1F33,
  );
  font.draw(buf, text, 2, 2);
  File(a[1]).writeAsBytesSync(buf.toPng(scale: scale));
}
