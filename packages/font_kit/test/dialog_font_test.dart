import 'package:font_kit/font_kit.dart';
import 'package:test/test.dart';

void main() {
  final font = buildDialogFont();

  test('the declared character set is all there', () {
    final required = <int>{
      ...'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'.runes,
      ...r' !"#$%&'
              "'()*+,-./:;<=>?@[\\]^_`{|}~"
          .runes,
      ...'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõöøùúûüýþÿ'.runes,
      ...'—–‘’“”…€£¥©'.runes,
      ...'あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわゐゑをん'.runes,
      ...'がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽゔぁぃぅぇぉっゃゅょゎ'.runes,
      ...'アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヰヱヲン'.runes,
      ...'ガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポヴァィゥェォッャュョヮヵヶー'.runes,
      ...'、。「」『』・～！？'.runes,
    };
    expect([
      for (final c in required)
        if (!font.has(c)) String.fromCharCode(c),
    ], isEmpty);
    for (var c = 0xC0; c <= 0xFF; c++) {
      expect(font.has(c), isTrue, reason: 'U+${c.toRadixString(16)}');
    }
  });

  test('every glyph fits the cell and is not blank (except spaces)', () {
    for (final cp in font.codePoints) {
      final g = font.glyphs[cp]!;
      final name = 'U+${cp.toRadixString(16)} ${String.fromCharCode(cp)}';
      expect(g.top, greaterThanOrEqualTo(0), reason: name);
      expect(
        g.top + g.height,
        lessThanOrEqualTo(font.cellHeight),
        reason: name,
      );
      expect(g.advance, greaterThan(0), reason: name);
      if (![0x20, 0xA0, 0x3000].contains(cp)) {
        expect(g.isBlank, isFalse, reason: name);
      }
      expect(g.left + g.width, lessThanOrEqualTo(g.advance + 1), reason: name);
    }
  });

  test('capitals, digits and small letters keep their heights', () {
    int topOf(String c) => font.glyphs[c.runes.first]!.top;
    int bottomOf(String c) {
      final g = font.glyphs[c.runes.first]!;
      return g.top + g.height;
    }

    for (final c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'.split('')) {
      expect(topOf(c), 3, reason: c);
      expect(bottomOf(c), font.ascent, reason: c);
    }
    for (final c in 'acemnorsuvwxz'.split('')) {
      expect(topOf(c), 5, reason: c);
      expect(bottomOf(c), font.ascent, reason: c);
    }
    // Descenders go below the baseline.
    for (final c in 'gjpqy'.split('')) {
      expect(bottomOf(c), greaterThan(font.ascent), reason: c);
    }
    // Ascenders reach the capital line.
    for (final c in 'bdfhkl'.split('')) {
      expect(topOf(c), 3, reason: c);
    }
  });

  test('look-alikes differ', () {
    String rows(String c) => font.glyphs[c.runes.first]!.rows;
    final groups = [
      'l1I|',
      'O0',
      'シツ',
      'ソン',
      'クケ',
      'ウワ',
      'ヌス',
      'ぬめ',
      'ねれわ',
      'いり',
      'はほ',
      'こニ',
      'ロ口',
    ];
    for (final g in groups) {
      final cs = g.replaceAll('|', '').split('');
      final seen = <String>{};
      for (final c in cs) {
        if (!font.has(c.runes.first)) continue;
        expect(seen.add(rows(c)), isTrue, reason: 'same picture: $g / $c');
      }
    }
  });

  test('voiced kana carry a mark that the plain kana does not', () {
    for (final p in ['かが', 'はば', 'はぱ', 'カガ', 'ハパ', 'ウヴ', 'うゔ']) {
      final a = font.glyphs[p.runes.first]!, b = font.glyphs[p.runes.last]!;
      expect(a.rows, isNot(b.rows), reason: p);
      expect(b.top, 0, reason: p);
    }
  });

  test('kana are full width and Latin is narrower', () {
    for (final c in 'あアがヴ、。「」ー！？'.runes) {
      expect(font.glyphs[c]!.advance, 12, reason: String.fromCharCode(c));
    }
    expect(font.glyphs[0x41]!.advance, lessThan(12));
  });

  test('kerning pairs exist and shift the pen', () {
    expect(font.kern(0x54, 0x6F), lessThan(0)); // To
    expect(font.kern(0x41, 0x54), lessThan(0)); // AT
    final lay = font.layout('To');
    final plain = font.glyphs[0x54]!.advance;
    expect(lay.lines.first.glyphs[1].x, plain + font.kern(0x54, 0x6F));
  });

  test('JSON round trip keeps everything', () {
    final j = font.toJson();
    expect(j['kind'], 'font');
    final back = PixelFont.fromJson(j);
    expect(back.name, font.name);
    expect(back.cellHeight, font.cellHeight);
    expect(back.ascent, font.ascent);
    expect(back.codePoints, font.codePoints);
    for (final c in font.codePoints) {
      final a = font.glyphs[c]!, b = back.glyphs[c]!;
      expect(b.rows, a.rows, reason: '$c');
      expect(b.advance, a.advance);
      expect(b.left, a.left);
      expect(b.top, a.top);
    }
    expect(back.kerning, font.kerning);
    expect(back.fallback.rows, font.fallback.rows);
  });
}
