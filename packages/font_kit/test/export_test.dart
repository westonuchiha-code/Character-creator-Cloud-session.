import 'dart:convert';
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

void main() {
  final font = buildDialogFont();
  late Uint8List ttf;
  setUpAll(() => ttf = exportTtf(font, family: 'Dialog'));

  group('TrueType', () {
    test('tables parse and checksums match', () {
      final t = TtfFile.parse(ttf);
      for (final name in [
        'cmap',
        'glyf',
        'head',
        'hhea',
        'hmtx',
        'loca',
        'maxp',
        'name',
        'OS/2',
        'post',
        'kern',
      ]) {
        expect(t.tables.containsKey(name), isTrue, reason: name);
      }
      expect(t.magic, 0x5F0F3CF5);
      expect(t.unitsPerEm, font.cellHeight * 128);
      expect(t.ascender, font.ascent * 128);
      expect(t.descender, -font.descent * 128);
      expect(t.numGlyphs, font.glyphs.length + 1);
      expect(t.numberOfHMetrics, t.numGlyphs);
      expect(t.names[1], 'Dialog');
      expect(t.names[2], 'Regular');
    });

    test('cmap maps every character, kana included, to its own glyph', () {
      final t = TtfFile.parse(ttf);
      final map = t.cmap;
      expect(map.keys.toSet(), font.codePoints.toSet());
      expect(map.values.toSet().length, map.length);
      for (final c in 'あいうえおアイウエオがパヴ、。「」ー～！？Aé'.runes) {
        expect(map.containsKey(c), isTrue, reason: String.fromCharCode(c));
      }
      expect(map.values.every((g) => g >= 1 && g < t.numGlyphs), isTrue);
    });

    test('advances and outlines match the bitmaps', () {
      final t = TtfFile.parse(ttf);
      final map = t.cmap;
      for (final cp in font.codePoints) {
        final g = font.glyphs[cp]!;
        final gid = map[cp]!;
        expect(
          t.advanceOf(gid),
          g.advance * 128,
          reason: String.fromCharCode(cp),
        );
        // Rasterise the outline again: same dots as the bitmap.
        final want = <(int, int)>{};
        for (var y = 0; y < g.height; y++) {
          for (var x = 0; x < g.width; x++) {
            if (g.ink(x, y)) {
              want.add((g.left + x, font.ascent - (g.top + y) - 1));
            }
          }
        }
        expect(t.inkDots(gid, 128), want, reason: String.fromCharCode(cp));
      }
    });

    test('kerning table has the pairs', () {
      final t = TtfFile.parse(ttf);
      final map = t.cmap;
      final k = t.kern;
      expect(k[(map[0x54]!, map[0x6F]!)], font.kern(0x54, 0x6F) * 128);
      expect(k.length, font.kerning.length);
    });

    test('a damaged file is refused', () {
      final bad = Uint8List.fromList(ttf)..[ttf.length - 9] ^= 0xFF;
      expect(() => TtfFile.parse(bad), throwsFormatException);
    });

    test('outlines are merged: a plain bar is one 4-point contour', () {
      final t = TtfFile.parse(ttf);
      final gid = t.cmap[0x2D]!; // '-'
      final o = t.outline(gid);
      expect(o.length, 1);
      expect(o.first.length, 4);
    });
  });

  group('PNG sheet and metrics', () {
    test('metrics agree with the sheet picture', () {
      final e = exportBmFont(font, pageFile: 'dialog.png');
      final image = img.decodePng(e.png)!;
      expect(image.width, e.width);
      expect(image.height, e.height);
      final chars = (e.json['chars'] as List).cast<Map<String, dynamic>>();
      expect(chars.length, font.glyphs.length);
      expect((e.json['common'] as Map)['lineHeight'], font.lineHeight);
      expect((e.json['common'] as Map)['base'], font.ascent);
      expect((e.json['pages'] as List).single, 'dialog.png');
      for (final c in chars) {
        final g = font.glyphs[c['id'] as int]!;
        expect(c['xadvance'], g.advance);
        expect(c['xoffset'], g.left);
        expect(c['yoffset'], g.top);
        if (g.isBlank) {
          expect(c['width'], 0);
          continue;
        }
        expect(c['width'], g.width);
        expect(c['height'], g.height);
        final x0 = c['x'] as int, y0 = c['y'] as int;
        expect(x0 + g.width, lessThanOrEqualTo(image.width));
        expect(y0 + g.height, lessThanOrEqualTo(image.height));
        for (var y = 0; y < g.height; y++) {
          for (var x = 0; x < g.width; x++) {
            final px = image.getPixel(x0 + x, y0 + y);
            expect(px.a > 0, g.ink(x, y), reason: '${c['char']} $x,$y');
          }
        }
      }
    });

    test('glyph boxes do not overlap', () {
      final e = exportBmFont(font);
      final boxes = [
        for (final c in (e.json['chars'] as List).cast<Map<String, dynamic>>())
          if ((c['width'] as int) > 0)
            (
              c['x'] as int,
              c['y'] as int,
              c['width'] as int,
              c['height'] as int,
            ),
      ];
      final owner = <(int, int)>{};
      for (final b in boxes) {
        for (var y = b.$2; y < b.$2 + b.$4; y++) {
          for (var x = b.$1; x < b.$1 + b.$3; x++) {
            expect(owner.add((x, y)), isTrue, reason: 'overlap at $x,$y');
          }
        }
      }
    });

    test('the .fnt text carries the same numbers', () {
      final e = exportBmFont(font, pageFile: 'd.png');
      expect(e.fnt, contains('common lineHeight=${font.lineHeight}'));
      expect(e.fnt, contains('page id=0 file="d.png"'));
      expect(
        RegExp(r'^char id=', multiLine: true).allMatches(e.fnt).length,
        font.glyphs.length,
      );
      expect(
        RegExp(r'^kerning first=', multiLine: true).allMatches(e.fnt).length,
        font.kerning.length,
      );
      expect(jsonDecode(bmFontJsonText(e)), isA<Map>());
    });
  });
}
