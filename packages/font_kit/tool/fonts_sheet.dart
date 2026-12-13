// The review sheet of every font: dart run tool/fonts_sheet.dart <out.png>
import 'dart:io';

import 'package:font_kit/font_kit.dart';

const _bg = 0xFF1B1F33;
const _panel = 0xFF252B4A;
const _white = 0xFFFFFFFF;
const _gold = 0xFFFFD866;
const _dim = 0xFF8C93B8;
const _width = 1760;

void main(List<String> args) {
  final out = args.isEmpty ? 'fonts_all.png' : args.first;
  final label = buildDialogFont();
  final buf = PixelBuffer(_width, 9000, background: _bg);
  var y = 8;

  void text(
    PixelFont f,
    String s,
    int x,
    int scale, {
    int color = _white,
    int spacing = 0,
    int? maxWidth,
    int gap = 6,
  }) {
    final lay = f.draw(
      buf,
      s,
      x,
      y,
      style: PixelTextStyle(
        scale: scale,
        color: color,
        letterSpacing: spacing,
        lineSpacing: 0,
      ),
      maxWidth: maxWidth,
    );
    y += lay.height + gap;
  }

  for (final info in allFonts) {
    final font = info.build();
    final top = y;
    buf.fillRect(4, y - 4, _width - 8, 4, _panel);
    y += 4;
    text(
      label,
      '${font.name}  -  ${font.cellHeight}-dot cell, '
      '${font.glyphs.length} characters',
      12,
      2,
      color: _gold,
    );

    // Whole character set, in rows.
    final scale = (font.cellHeight <= 13 && !_wide(font)) ? 3 : 2;
    final cps = [
      for (final c in font.codePoints)
        if (!font.glyphs[c]!.isBlank &&
            !(c >= 0xE000 && c < 0xF000) &&
            !(info.id == 'runes' && c >= 0x61 && c <= 0x7A))
          c,
    ];
    final maxAdv = font.glyphs.values.fold(
      0,
      (m, g) => g.advance > m ? g.advance : m,
    );
    final cell = (maxAdv + 1) * scale;
    final perRow = (_width - 24) ~/ cell;
    // Rows are cut where the kind of character changes, then by width.
    final groups = <List<int>>[];
    int kind(int c) => c < 0x80
        ? 0
        : c < 0x250
        ? 1
        : c < 0x3000
        ? 2
        : 3;
    for (final c in cps) {
      if (groups.isEmpty || kind(groups.last.last) != kind(c)) groups.add([]);
      groups.last.add(c);
    }
    for (final g in groups) {
      // Wide kana separately from narrow signs so the rows stay tidy.
      for (var i = 0; i < g.length; i += perRow) {
        final row = g.sublist(i, (i + perRow).clamp(0, g.length));
        text(
          font,
          String.fromCharCodes(row),
          12,
          scale,
          spacing: 1,
          gap: font.cellHeight <= 8 ? 6 : 2,
        );
      }
    }
    y += 8;

    // The sample.
    const pangram = 'The quick brown fox jumps over the lazy dog 0123456789';
    text(font, pangram, 12, 2, gap: 8, maxWidth: _width - 24);

    // Themed lines.
    switch (info.id) {
      case 'dialog':
        text(font, 'Welcome, traveller! Hold A to run.', 12, 2, gap: 8);
      case 'small':
        text(
          font,
          'LABEL 0123  Größe: 12 mm  Café 7  é à ü ñ ç',
          12,
          3,
          gap: 8,
        );
      case 'arcade':
        text(font, 'HIGH SCORE 004200', 12, 4, color: _gold, gap: 8);
      case 'terminal':
        text(font, _window(), 12, 2, gap: 8);
      case 'blackletter':
        text(font, 'The Grimoire of Ash', 12, 3, gap: 8);
      case 'handwriting':
        text(font, 'Dear diary, today we found the key.', 12, 3, gap: 8);
      case 'comic':
        text(font, 'KA-BOOM! WHAT WAS THAT?', 12, 3, gap: 8);
      case 'runes':
        const english = 'THE GATE OPENS AT DAWN';
        text(font, english, 12, 3, gap: 2);
        text(label, english, 12, 2, color: _dim, gap: 8);
        text(
          font,
          runesEncode('The gate opens at dawn, 7 times!'),
          12,
          3,
          gap: 2,
        );
        text(
          label,
          'THE GATE OPENS AT DAWN, 7 TIMES!  (decoded: '
          '${runesDecode(runesEncode('The gate opens at dawn, 7 times!'))})',
          12,
          1,
          color: _dim,
          gap: 8,
        );
    }

    // Kana.
    if (info.hasKana) {
      final lines = info.id == 'comic'
          ? 'ドドド バーン！ ゲームスタート ゴゴゴ ズン！'
          : 'ようこそ  ゲームスタート  ありがとう';
      text(
        font,
        lines,
        12,
        info.id == 'terminal' || info.id == 'comic' ? 2 : 3,
        gap: 8,
      );
      if (info.id != 'comic') {
        text(
          font,
          'がぎぐげご ぱぴぷぺぽ ゔ ぁぃぅぇぉ っゃゅょ ガギグゲゴ パピプペポ ヴ ッ ャ ュ ョ',
          12,
          2,
          gap: 8,
        );
      }
    }
    y += 6;
    assert(top < y);
  }

  final h = y + 4;
  final cropped = PixelBuffer(_width, h);
  cropped.pixels.setRange(0, _width * h, buf.pixels);
  File(out)
    ..createSync(recursive: true)
    ..writeAsBytesSync(cropped.toPng());
  stdout.writeln('Wrote $out ($_width x $h)');
}

bool _wide(PixelFont f) => f.glyphs.values.any((g) => g.advance >= 14);

/// A little window in box drawing characters, every row the same width.
String _window() {
  const w = 30;
  String row(String l, String fill, String r, [String text = '']) =>
      l + text.padRight(w, fill) + r;
  return [
    row('┌', '─', '┐'),
    row('│', ' ', '│', ' TERMINAL  v1.0'),
    row('├', '─', '┤'),
    row('│', ' ', '│', ' A> dir'),
    row('│', ' ', '│', ' README   TXT   1,024  ░▒▓█'),
    row('└', '─', '┘'),
    row('╔', '═', '╗'),
    row('║', ' ', '║', ' Name           Score'),
    row('╠', '═', '╣'),
    row('║', ' ', '║', ' Ada            004200'),
    row('╚', '═', '╝'),
  ].join('\n');
}
