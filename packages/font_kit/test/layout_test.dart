import 'package:font_kit/font_kit.dart';
import 'package:pixel_kit/pixel_kit.dart' show Sprite;
import 'package:test/test.dart';

void main() {
  final font = buildDialogFont();

  test('measure adds up advances and kerning', () {
    final m = font.measure('Hi');
    expect(m.width, font.glyphs[0x48]!.advance + font.glyphs[0x69]!.advance);
    expect(m.height, font.cellHeight);
    final two = font.measure('Hi\nHi');
    expect(two.height, font.cellHeight + font.lineHeight);
    final s3 = font.measure(
      'Hi',
      style: const PixelTextStyle(scale: 3, letterSpacing: 1),
    );
    expect(s3.width, (m.width + 1) * 3);
    expect(s3.height, font.cellHeight * 3);
  });

  test('line spacing grows the block', () {
    final a = font.measure('a\nb');
    final b = font.measure('a\nb', style: const PixelTextStyle(lineSpacing: 4));
    expect(b.height, a.height + 4);
  });

  test('wrapping stays within the width and keeps every word', () {
    const text = 'Welcome to Sunny Court! The shop opens at dawn.';
    const w = 90;
    final lay = font.layout(text, maxWidth: w);
    expect(lay.lines.length, greaterThan(1));
    for (final l in lay.lines) {
      expect(l.width, lessThanOrEqualTo(w), reason: l.text);
    }
    expect(lay.lines.map((l) => l.text).join(' '), text);
  });

  test('a word wider than the box is broken, nothing is lost', () {
    final lay = font.layout('Supercalifragilistic', maxWidth: 40);
    expect(lay.lines.length, greaterThan(1));
    for (final l in lay.lines) {
      expect(l.width, lessThanOrEqualTo(40));
    }
    expect(lay.lines.map((l) => l.text).join(), 'Supercalifragilistic');
  });

  test('Japanese wraps between characters, not before closing marks', () {
    const text = 'ようこそ、ゲームスタートです。ポーション！';
    final lay = font.layout(text, maxWidth: 12 * 6);
    expect(lay.lines.length, greaterThan(1));
    expect(lay.lines.map((l) => l.text).join(), text);
    for (final l in lay.lines.skip(1)) {
      expect('、。！ー'.contains(l.text.characters1), isFalse, reason: l.text);
    }
    for (final l in lay.lines) {
      expect(l.width, lessThanOrEqualTo(12 * 6 + 12));
    }
  });

  test('explicit newlines make lines', () {
    expect(font.layout('a\nb\n\nc').lines.length, 4);
  });

  PixelBuffer draw(PixelAlign a) {
    final b = PixelBuffer(60, 30);
    font.draw(
      b,
      'ii\nIIIIII',
      0,
      0,
      maxWidth: 60,
      style: PixelTextStyle(align: a, color: 0xFFFFFFFF),
    );
    return b;
  }

  // Leftmost/rightmost inked column of the rows holding the first line.
  (int, int) extent(PixelBuffer b, int y0, int y1) {
    var lo = 999, hi = -1;
    for (var y = y0; y < y1; y++) {
      for (var x = 0; x < b.width; x++) {
        if (b.at(x, y) != 0) {
          if (x < lo) lo = x;
          if (x > hi) hi = x;
        }
      }
    }
    return (lo, hi);
  }

  test('alignment moves the short line', () {
    final l = extent(draw(PixelAlign.left), 0, 13);
    final c = extent(draw(PixelAlign.center), 0, 13);
    final r = extent(draw(PixelAlign.right), 0, 13);
    expect(l.$1, lessThan(4));
    expect(c.$1, greaterThan(l.$1 + 10));
    expect(r.$2, greaterThan(c.$2));
    expect(r.$2, greaterThan(50));
    // The long line (second) spans the same in each.
    final long = extent(draw(PixelAlign.right), 15, 28);
    expect(long.$2, greaterThan(40));
  });

  test('scale makes blocks of dots', () {
    final b = PixelBuffer(40, 40);
    font.draw(b, 'I', 0, 0, style: const PixelTextStyle(scale: 3));
    var ink = 0;
    for (final p in b.pixels) {
      if (p != 0) ink++;
    }
    final g = font.glyphs[0x49]!;
    final dots = g.bits.where((e) => e != 0).length;
    expect(ink, dots * 9);
    // Every inked dot is part of a 3x3 block.
    for (var y = 0; y < 40; y++) {
      for (var x = 0; x < 40; x++) {
        if (b.at(x, y) != 0) {
          expect(b.at((x ~/ 3) * 3, (y ~/ 3) * 3), isNot(0));
        }
      }
    }
  });

  test('outline and shadow add dots around, never over, the letters', () {
    PixelBuffer make(PixelTextStyle s) {
      final b = PixelBuffer(30, 30);
      font.draw(b, 'I', 6, 6, style: s);
      return b;
    }

    final plain = make(const PixelTextStyle(color: 0xFFFF0000));
    final outl = make(
      const PixelTextStyle(color: 0xFFFF0000, outline: 0xFF0000FF),
    );
    final shad = make(
      const PixelTextStyle(color: 0xFFFF0000, shadow: 0xFF00FF00),
    );
    int count(PixelBuffer b, int c) => b.pixels.where((p) => p == c).length;
    expect(count(outl, 0xFFFF0000), count(plain, 0xFFFF0000));
    expect(count(outl, 0xFF0000FF), greaterThan(0));
    expect(count(shad, 0xFFFF0000), count(plain, 0xFFFF0000));
    expect(count(shad, 0xFF00FF00), greaterThan(0));
    // Outline touches only background or ink-adjacent dots.
    for (var y = 0; y < 30; y++) {
      for (var x = 0; x < 30; x++) {
        if (outl.at(x, y) == 0xFF0000FF) {
          var near = false;
          for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              if (plain.at(x + dx, y + dy) == 0xFFFF0000) near = true;
            }
          }
          expect(near, isTrue);
        }
      }
    }
    // Padding says how far the effects reach.
    const st = PixelTextStyle(scale: 2, outline: 1, shadow: 1);
    expect(st.padding.right, 4);
    expect(st.padding.left, 2);
  });

  test('drawing into a sprite', () {
    final s = Sprite.blank(40, 20);
    font.draw(PixelBuffer.ofSprite(s), 'Hi', 2, 2);
    expect(s.cel(0, 0).any((p) => p != 0), isTrue);
    final copy = PixelBuffer(40, 20);
    font.draw(copy, 'Hi', 2, 2);
    expect(copy.toSprite().cel(0, 0), s.cel(0, 0));
  });
}

extension on String {
  String get characters1 => String.fromCharCode(runes.first);
}
