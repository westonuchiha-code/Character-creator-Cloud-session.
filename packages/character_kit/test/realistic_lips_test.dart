// Lips picked for a face keep a colour of their own: redder than the
// skin they are in, on a pale face and on a dark one, and never paler
// than it (they used to come out the colour of the skin).
import 'package:character_kit/realistic.dart';
import 'package:character_kit/src/facet/realistic/face_paint.dart';
import 'package:flutter_test/flutter_test.dart';

// How red, and how light, the middle of [px] in the box is.
(double, double) _at(List<int> px, int x0, int x1, int y0, int y1) {
  var r = 0, g = 0, b = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final o = (y * 160 + x) * 4;
      r += px[o];
      g += px[o + 1];
      b += px[o + 2];
    }
  }
  final n = (x1 - x0) * (y1 - y0) * 255;
  return (r / g, (0.3 * r + 0.59 * g + 0.11 * b) / n);
}

void main() {
  for (final (head, tone) in const [(16, 2), (5, 16)]) {
    test('lips are redder than the skin of face $head, tone $tone', () {
      // (Whole, clear lips of the sheets, light and dark ones.)
      for (final lips in const [0, 2, 3, 4, 8, 12, 13, 14, 17, 18, 19, 41]) {
        final px = RFacePainter.of(
          RFaceLook(head: head, tone: tone, age: 0, lips: lips),
          RealisticSex.female,
        ).picture(RFaceParts.rest);
        final (red, light) = _at(px, 74, 86, 118, 126);
        final (skin, skinLight) = _at(px, 48, 56, 108, 118);
        expect(red / skin, greaterThan(1.05), reason: 'lips $lips');
        expect(light, lessThan(skinLight), reason: 'lips $lips');
      }
    });
  }
}
