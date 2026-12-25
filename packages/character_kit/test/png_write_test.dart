// The small PNG writer (facet/png_write.dart): the picture read back is
// the picture written, pixel for pixel, with and without see-through
// pixels, flat or shaded; and it is never bigger than the plain writer's.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  final r = math.Random(7);
  final pictures = <String, (Uint32List, int, int)>{
    'flat blocks': (
      Uint32List.fromList([
        for (var y = 0; y < 48; y++)
          for (var x = 0; x < 64; x++)
            0xFF000000 | ((x ~/ 8) * 30) << 16 | ((y ~/ 8) * 40) << 8 | 0x40,
      ]),
      64,
      48,
    ),
    'a shaded ramp': (
      Uint32List.fromList([
        for (var y = 0; y < 40; y++)
          for (var x = 0; x < 40; x++)
            0xFF000000 | (x * 6) << 16 | (y * 6) << 8 | (x + y) * 3,
      ]),
      40,
      40,
    ),
    'see-through noise': (
      Uint32List.fromList([
        for (var i = 0; i < 33 * 17; i++)
          i % 5 == 0 ? 0 : r.nextInt(0x100000000),
      ]),
      33,
      17,
    ),
    'one pixel': (Uint32List.fromList([0x80123456]), 1, 1),
  };
  for (final e in pictures.entries) {
    test('${e.key}: read back as written, no bigger', () {
      final (argb, w, h) = e.value;
      final png = argbToPng(argb, w, h, smallest: true);
      final back = img.decodePng(png)!;
      expect((back.width, back.height), (w, h));
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = back.getPixel(x, y);
          final a = back.numChannels == 4 ? p.a.toInt() : 255;
          expect(
            a << 24 | p.r.toInt() << 16 | p.g.toInt() << 8 | p.b.toInt(),
            argb[y * w + x],
            reason: '$x, $y',
          );
        }
      }
      expect(png.length, lessThanOrEqualTo(argbToPng(argb, w, h).length));
    });
  }
}
