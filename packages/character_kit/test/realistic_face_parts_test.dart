// Any nose, eyes, lips and brows on any face: the sheets' and the ones
// sent on their own after them, each changes the face's picture, on both
// bodies, and no two are the same.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

// How much of two face pictures differs, in a part of the tile.
int _apart(Uint8List a, Uint8List b, int y0, int y1) {
  var n = 0;
  for (var i = y0 * 160 * 4; i < y1 * 160 * 4; i++) {
    if ((a[i] - b[i]).abs() > 6) n++;
  }
  return n;
}

void main() {
  for (final sex in RealisticSex.values) {
    final base = sex == RealisticSex.male
        ? const RFaceLook(head: 24)
        : const RFaceLook(head: 3);
    test('${sex.label}: every part there is changes the face', () {
      final rest = RFacePainter.of(base, sex).picture(RFaceParts.rest);
      for (final (name, with_, y0, y1)
          in <(String, RFaceLook Function(int), int, int)>[
            ('nose', (i) => base.copyWith(nose: () => i), 70, 120),
            ('eyes', (i) => base.copyWith(eyes: () => i), 55, 95),
            ('lips', (i) => base.copyWith(lips: () => i), 105, 140),
            ('brows', (i) => base.copyWith(brows: () => i), 40, 80),
          ]) {
        final seen = <String>{};
        for (var i = 0; i < RFaceArt.parts; i++) {
          final px = RFacePainter.of(with_(i), sex).picture(RFaceParts.rest);
          expect(_apart(px, rest, y0, y1), greaterThan(60), reason: '$name $i');
          seen.add(base64.encode(px));
        }
        expect(seen, hasLength(RFaceArt.parts), reason: '$name: all different');
      }
    });
  }
}
