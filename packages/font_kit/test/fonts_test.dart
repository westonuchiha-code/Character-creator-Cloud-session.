import 'dart:convert';
import 'dart:io';

import 'package:font_kit/font_kit.dart';
import 'package:test/test.dart';

/// What each font promises to draw.
String requiredChars(String id) {
  const ascii = ' !"#\$%&\'()*+,-./:;<=>?@[\\]^_`{|}~';
  const alnum =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  return switch (id) {
    'small' => alnum + ascii + latin1Chars,
    'arcade' =>
      alnum + ascii + hiraganaChars + katakanaChars + japanesePunctuation,
    'terminal' =>
      alnum +
          ascii +
          latin1Chars +
          generalPunctuation +
          hiraganaChars +
          katakanaChars +
          japanesePunctuation +
          boxChars +
          blockChars,
    'blackletter' => alnum + ascii + latin1Chars + generalPunctuation,
    'handwriting' =>
      alnum +
          ascii +
          latin1Chars +
          generalPunctuation +
          hiraganaChars +
          katakanaChars +
          japanesePunctuation,
    'comic' =>
      alnum +
          ascii +
          latin1Chars +
          generalPunctuation +
          katakanaChars +
          japanesePunctuation,
    'runes' => '$alnum.,!?:;-\'"()',
    _ => alnum + ascii,
  };
}

void main() {
  for (final info in allFonts) {
    group(info.name, () {
      final font = info.build();

      test('the declared character set is all there', () {
        final missing = [
          for (final c in requiredChars(info.id).runes)
            if (!font.has(c)) String.fromCharCode(c),
        ];
        expect(missing, isEmpty);
      });

      test('kana only where promised', () {
        final hasKana = font.codePoints.any((c) => c >= 0x3041 && c <= 0x30FF);
        expect(hasKana, info.hasKana);
      });

      test('every glyph fits the cell and is not blank (except spaces)', () {
        for (final cp in font.codePoints) {
          final g = font.glyphs[cp]!;
          final name = 'U+${cp.toRadixString(16)} ${String.fromCharCode(cp)}';
          expect(g.top, greaterThanOrEqualTo(0), reason: name);
          expect(g.left, greaterThanOrEqualTo(0), reason: name);
          expect(
            g.top + g.height,
            lessThanOrEqualTo(font.cellHeight),
            reason: name,
          );
          expect(g.advance, greaterThan(0), reason: name);
          if (![0x20, 0xA0, 0x3000].contains(cp)) {
            expect(g.isBlank, isFalse, reason: name);
          }
          expect(
            g.left + g.width,
            lessThanOrEqualTo(g.advance + 2),
            reason: name,
          );
        }
        expect(
          font.fallback.top + font.fallback.height,
          lessThanOrEqualTo(font.cellHeight),
        );
      });

      test('metrics are sane', () {
        expect(font.ascent, inInclusiveRange(1, font.cellHeight));
        expect(font.capHeight, greaterThan(0));
        expect(font.xHeight, greaterThan(0));
        expect(font.xHeight, lessThanOrEqualTo(font.capHeight));
      });

      test('look-alikes differ', () {
        String rows(String c) => font.glyphs[c.runes.first]!.rows;
        // Lower case that draws capitals cannot tell l from L (or I).
        final capsOnly = info.id == 'arcade' || info.id == 'comic';
        final groups = info.id == 'runes'
            ? <String>[]
            : [capsOnly ? 'I1' : 'l1I', 'O0', if (capsOnly) 'Z2'];
        for (final g in groups) {
          final seen = <String>{};
          for (final c in g.split('')) {
            expect(seen.add(rows(c)), isTrue, reason: 'same picture: $g / $c');
          }
        }
      });

      test('capitals are taller than small letters; descenders hang', () {
        if (info.id == 'arcade' || info.id == 'comic' || info.id == 'runes') {
          return; // no separate small letters
        }
        Glyph g(String c) => font.glyphs[c.runes.first]!;
        expect(g('x').height, lessThan(g('H').height), reason: 'x < H');
        // Handwriting's baseline wanders by a dot on purpose.
        final slack = info.id == 'handwriting' ? 1 : 0;
        expect(
          (g('H').top + g('H').height - font.ascent).abs(),
          lessThanOrEqualTo(slack),
          reason: 'H sits on',
        );
        expect(
          (g('x').top + g('x').height - font.ascent).abs(),
          lessThanOrEqualTo(slack),
          reason: 'x sits on',
        );
        for (final c in ['g', 'p', 'q', 'y']) {
          expect(g(c).top + g(c).height, greaterThan(font.ascent), reason: c);
        }
      });

      test('kerning pairs exist and shift the pen', () {
        if (info.id == 'terminal' || info.id == 'runes') {
          expect(font.kerning, isEmpty);
          return;
        }
        expect(font.kerning, isNotEmpty);
        final pair = font.kerning.keys.first;
        final a = pair >> 21, b = pair & 0x1FFFFF;
        expect(font.kern(a, b), lessThan(0));
        final lay = font.layout(String.fromCharCodes([a, b]));
        expect(
          lay.lines.first.glyphs[1].x,
          font.glyphs[a]!.advance + font.kern(a, b),
        );
      });

      test('JSON round trip keeps everything', () {
        final j = jsonDecode(jsonEncode(font.toJson()));
        expect((j as Map)['kind'], 'font');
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

      test('TTF export reads back with the same shapes', () {
        final t = TtfFile.parse(exportTtf(font, family: font.name));
        expect(t.unitsPerEm, font.cellHeight * 128);
        expect(t.ascender, font.ascent * 128);
        expect(t.names[1], font.name);
        final map = t.cmap;
        expect(map.keys.toSet(), font.codePoints.toSet());
        for (final cp in font.codePoints) {
          final g = font.glyphs[cp]!;
          final gid = map[cp]!;
          final name = 'U+${cp.toRadixString(16)}';
          expect(t.advanceOf(gid), g.advance * 128, reason: name);
          final want = <(int, int)>{};
          for (var y = 0; y < g.height; y++) {
            for (var x = 0; x < g.width; x++) {
              if (g.ink(x, y)) {
                want.add((g.left + x, font.ascent - (g.top + y) - 1));
              }
            }
          }
          expect(t.inkDots(gid, 128), want, reason: name);
        }
        for (final e in font.kerning.entries) {
          final a = e.key >> 21, b = e.key & 0x1FFFFF;
          if (map.containsKey(a) && map.containsKey(b)) {
            expect(t.kern[(map[a]!, map[b]!)], e.value * 128);
          }
        }
      });

      test('text draws', () {
        final buf = PixelBuffer(400, 80);
        font.draw(buf, 'Hello World 123', 1, 1);
        expect(buf.pixels.any((p) => p != 0), isTrue);
      });
    });
  }

  test('the registry lists every font once', () {
    expect(allFonts.map((f) => f.id).toSet().length, allFonts.length);
    expect(allFonts.map((f) => f.id), [
      'dialog',
      'small',
      'arcade',
      'terminal',
      'blackletter',
      'handwriting',
      'comic',
      'runes',
    ]);
    expect(buildFontById('nothing'), isNull);
    for (final f in allFonts) {
      expect(f.build().name, f.name);
    }
  });

  group('Small', () {
    final font = buildSmallFont();
    test('keeps the wardrobe font\'s capitals and digits', () {
      final file = File(
        '../character_kit/lib/src/facet/wardrobe/pixel_font.dart',
      );
      if (!file.existsSync()) {
        markTestSkipped('character_kit is not next to font_kit');
        return;
      }
      final src = file.readAsStringSync();
      final re = RegExp(r"^\s*'(.)': '([#./]+)',$", multiLine: true);
      var n = 0;
      for (final m in re.allMatches(src)) {
        final ch = m.group(1)!;
        if (ch == '0') continue; // slashed here, so it is not the O
        if (ch == '-') continue; // sits on the same row as the small letters
        n++;
        final g = font.glyphs[ch.runes.first]!;
        expect(g.rows, m.group(2), reason: ch);
        expect(g.top, 3, reason: ch);
      }
      expect(n, greaterThanOrEqualTo(36));
    });
    test('small letters have a steady height', () {
      for (final c in 'acemnorsuvwxz'.split('')) {
        final g = font.glyphs[c.runes.first]!;
        expect(g.top, 5, reason: c);
        expect(g.top + g.height, font.ascent, reason: c);
      }
      for (final c in 'bdfhkl'.split('')) {
        expect(font.glyphs[c.runes.first]!.top, 3, reason: c);
      }
      for (final c in 'gjpqy'.split('')) {
        final g = font.glyphs[c.runes.first]!;
        expect(g.top + g.height, greaterThan(font.ascent), reason: c);
      }
    });
  });

  group('Terminal', () {
    final font = buildTerminalFont();
    test('every Latin letter takes a full 8 dot cell, kana 16', () {
      for (final cp in font.codePoints) {
        final g = font.glyphs[cp]!;
        final wide = (cp >= 0x3000 && cp <= 0x30FF) || (cp >= 0xFF00);
        expect(g.advance, wide ? 16 : 8, reason: 'U+${cp.toRadixString(16)}');
      }
    });
    test('box pieces join their neighbours', () {
      // The right edge of ─ meets the left edge of the next ─ in the same
      // row, and ┼'s four arms reach the cell's four edges.
      Set<(int, int)> dots(String c) {
        final g = font.glyphs[c.runes.first]!;
        return {
          for (var y = 0; y < g.height; y++)
            for (var x = 0; x < g.width; x++)
              if (g.ink(x, y)) (g.left + x, g.top + y),
        };
      }

      final h = dots('─');
      expect(
        h.where((p) => p.$1 == 0).map((p) => p.$2),
        h.where((p) => p.$1 == 7).map((p) => p.$2),
      );
      for (final c in ['┼', '╬']) {
        final d = dots(c);
        for (final edge in [
          (int x, int y) => y == 0,
          (int x, int y) => y == 15,
          (int x, int y) => x == 0,
          (int x, int y) => x == 7,
        ]) {
          expect(d.any((p) => edge(p.$1, p.$2)), isTrue, reason: c);
        }
      }
      expect(dots('│').map((p) => p.$1).toSet(), {3});
      expect(dots('║').map((p) => p.$1).toSet(), {2, 4});
      // Shades get denser.
      expect(dots('░').length, lessThan(dots('▒').length));
      expect(dots('▒').length, lessThan(dots('▓').length));
      expect(dots('▓').length, lessThan(dots('█').length));
      expect(dots('█').length, 128);
    });
  });

  group('Arcade', () {
    final font = buildArcadeFont();
    test('capitals fill the 8 dot cell with two dot strokes', () {
      for (final c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')) {
        final g = font.glyphs[c.runes.first]!;
        expect(g.top, 0, reason: c);
        expect(g.height, 8, reason: c);
      }
      expect(font.glyphs[0x61], same(font.glyphs[0x41]));
    });
    test('digits are all the same width', () {
      final adv = {for (var c = 0x30; c <= 0x39; c++) font.glyphs[c]!.advance};
      expect(adv.length, 1);
    });
  });

  group('Handwriting', () {
    final font = buildHandwritingFont();
    test('the baseline wanders, the same way every time', () {
      final bottoms = {
        for (final c in 'ABCDEFGHIJKLMNOPRSTUVWXYZ'.split(''))
          font.glyphs[c.runes.first]!.top + font.glyphs[c.runes.first]!.height,
      };
      expect(bottoms.length, greaterThan(1));
      final again = buildHandwritingFont();
      for (final cp in font.codePoints) {
        expect(again.glyphs[cp]!.rows, font.glyphs[cp]!.rows);
      }
    });
    test('small letters carry join strokes', () {
      // The exit stroke makes a small letter wider than its Dialog shape.
      final plain = buildDialogFont();
      expect(font.glyphs[0x6E]!.width, greaterThan(plain.glyphs[0x6E]!.width));
    });
  });

  group('Comic', () {
    final font = buildComicFont();
    test('lower case is small capitals of the capitals', () {
      for (final c in 'abcdefghijklmnopqrstuvwxyz'.split('')) {
        final small = font.glyphs[c.runes.first]!;
        final big = font.glyphs[c.toUpperCase().runes.first]!;
        expect(small.height, lessThan(big.height), reason: c);
      }
      expect(font.has(0xE9), isTrue); // é draws small capital E-acute
    });
    test('hiragana is left out, katakana is in', () {
      expect(font.has('あ'.runes.first), isFalse);
      expect(font.has('ド'.runes.first), isTrue);
    });
  });

  group('Runes', () {
    final font = buildRunesFont();
    final letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    test('the table maps each letter to a rune and back', () {
      for (final c in letters.split('')) {
        final pic = runePicture(c)!;
        expect(runeCharFor(pic), c);
        expect(runePicture(c.toLowerCase()), pic, reason: 'case: $c');
      }
      for (final c in '0123456789'.split('')) {
        expect(runeCharFor(runePicture(c)!), c);
      }
      expect(runePicture('é'), isNull);
    });
    test('every rune is its own picture, a few dots apart', () {
      final keys = runeStrokes.keys.toList();
      for (var i = 0; i < keys.length; i++) {
        for (var j = i + 1; j < keys.length; j++) {
          final a = font.glyphs[keys[i].runes.first]!;
          final b = font.glyphs[keys[j].runes.first]!;
          var diff = 0;
          for (var y = 0; y < 12; y++) {
            for (var x = 0; x < 8; x++) {
              final ia = a.ink(x - a.left, y - a.top);
              final ib = b.ink(x - b.left, y - b.top);
              if (ia != ib) diff++;
            }
          }
          // Letters and numerals are well apart; plain signs just differ.
          final sign =
              !RegExp('[A-Z0-9]').hasMatch(keys[i] + keys[j]) ||
              !RegExp('[A-Z0-9]').hasMatch(keys[i]) ||
              !RegExp('[A-Z0-9]').hasMatch(keys[j]);
          expect(
            diff,
            greaterThanOrEqualTo(sign ? 1 : 4),
            reason: '${keys[i]} ${keys[j]}',
          );
        }
      }
    });
    test('letters are 9 dots tall, numerals 5', () {
      for (final c in letters.split('')) {
        expect(font.glyphs[c.runes.first]!.height, 9, reason: c);
      }
      for (final c in '0123456789'.split('')) {
        expect(font.glyphs[c.runes.first]!.height, 5, reason: c);
      }
    });
    test('English goes to runes and comes back', () {
      const text = 'The gate opens at dawn, 7 times!';
      final runes = runesEncode(text);
      expect(runes, isNot(text));
      // Runes are private use characters; signs and spaces stay.
      expect(runes.contains(', '), isTrue);
      expect(runesDecode(runes), text.toUpperCase());
      expect(runesDecode(text), text.toUpperCase());
      for (final c in runes.runes) {
        expect(font.has(c), isTrue, reason: c.toRadixString(16));
      }
      // The font draws the private use code points like the plain letters.
      for (var i = 0; i < 26; i++) {
        expect(
          font.glyphs[runeLetterBase + i]!.rows,
          font.glyphs[0x41 + i]!.rows,
        );
      }
    });
  });
}
