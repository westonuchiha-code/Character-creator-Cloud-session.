// The face's age (FaceDesign.age): what years put on a face, painted on
// the face page in the base set's own way (a few drawn lines of the
// mouth's weight, flat shade, dither; never a photo of wrinkles). Each
// step adds to the one before: lines from the nose to the mouth and at
// the eyes' corners, a crease under the eye, lines on the forehead, a
// heavier upper lid, hollower cheeks, lines down from the mouth's
// corners and a softer jaw, lines on the upper lip, age spots.
//
// It is painted on the skin before the eyes, brows, beard and mouth (so
// every mood, word, mouth, beard and make-up goes over it as on any
// face), and its lids go through the eyes' own lid drawing.
import 'dart:math' as math;

import 'emotion.dart';
import 'face_parts.dart' show FaceFeature;
import 'painter.dart';
import 'spec.dart';

/// The ages a face can be painted at, youngest first ([FaceDesign.age]
/// is an index into it; 0: none).
const faceAges = [
  FaceFeature('none', 'No age'),
  FaceFeature('grown', 'Middle-aged'),
  FaceFeature('older', 'Older'),
  FaceFeature('old', 'Old'),
  FaceFeature('veryOld', 'Very old'),
];

/// The colours age is drawn in on [c]'s skin: a faint line, a line, a
/// deep line, and a spot.
({int faint, int line, int deep, int spot}) _ageInk(FacetPalette c) => (
  faint: mixColor(c.skin, c.skinShade, 0.9),
  line: mixColor(c.skinShade, c.line, 0.3),
  deep: mixColor(c.skinShade, c.line, 0.5),
  spot: mixColor(mixColor(c.skinShade, 0xFF7A4A2C, 0.4), c.line, 0.12),
);

/// Paints [s]'s age on the bare skin of the face page: [cx] the face's
/// middle, [cheekY], [eyeY], [noseY], [mouthY] and [hairline] rows of the
/// page, [gap] the eyes' distance from the middle, [ew] by [eh] an eye,
/// [mouthHalf] the mouth's half width at rest, [half] the face's half
/// width on a row.
void paintAge(
  Painter p,
  FacetSpec s, {
  required double cx,
  required double cheekY,
  required double eyeY,
  required double noseY,
  required double mouthY,
  required double hairline,
  required double browY,
  required double gap,
  required double ew,
  required double eh,
  required double mouthHalf,
  required double Function(double y) half,
  bool oneEye = false,
}) {
  final h = s.head, age = h.age;
  if (age <= 0) return;
  final ink = _ageInk(s.palette);
  final eyeGap = oneEye ? 0.0 : gap;
  final nw = h.noseW;
  // (The nose's wing and the mouth's corner, from the middle.)
  final wing = 1.9 * nw + 1.7;
  final corner = math.max(mouthHalf + 2.4, wing + 1.6);

  // The lines from the nose's wings down round the mouth, bowed out
  // like brackets.
  for (final d in [-1.0, 1.0]) {
    final dy = mouthY - noseY;
    final top = (cx + d * wing, noseY - 0.6);
    final mid = (cx + d * (corner + 0.2), noseY + dy * 0.45);
    final low = (cx + d * (corner + 0.9), mouthY - 0.2);
    if (age == 1) {
      p.path([top, mid], ink.line, width: 0.9);
    } else {
      // (From the third step they run on past the mouth's corners
      // toward the jaw, which has gone soft.)
      p.path(
        [
          top,
          mid,
          low,
          if (age >= 3) (cx + d * (corner + 1.2), mouthY + 1.8),
          if (age >= 4) (cx + d * (corner + 0.7), mouthY + 4.2),
        ],
        age >= 4 ? ink.deep : ink.line,
        width: 1,
      );
    }
    if (age >= 3) {
      // Hollow cheeks: a line under the cheekbone, in from the face's
      // edge toward the mouth.
      final y0 = cheekY + (age >= 4 ? 3.4 : 2.6);
      final x0 = half(y0) - 3.4, x1 = corner + 4.2;
      if (x0 - x1 > 2) {
        final k = age >= 4 ? 0.6 : 0.45;
        p.line(
          cx + d * x0,
          y0,
          cx + d * (x0 + (x1 - x0) * k),
          y0 + (mouthY + 1.2 - y0) * k,
          age >= 4 ? ink.line : ink.faint,
          width: 0.9,
        );
      }
    }
  }

  // Crow's feet: short ticks fanning from the eyes' outer corners.
  final w = oneEye ? ew * oneEyeScale : ew;
  for (final d in [-1.0, 1.0]) {
    final x0 = cx + d * (eyeGap + w * 0.5 + 1.8);
    // (Only where the face has room for them beside the eye.)
    final room = half(eyeY) - 3.6 - (x0 - cx).abs();
    if (room < 1.2) continue;
    final len = math.min(room, 1.4);
    final ticks = [
      (0.9, 1.1),
      if (age >= 2) (-0.9, -0.9),
      if (age >= 4) (2.6, 1.6),
    ];
    for (final (dy0, dy1) in ticks) {
      p.line(
        x0,
        eyeY + dy0,
        x0 + d * len,
        eyeY + dy0 + dy1,
        age >= 3 ? ink.line : ink.faint,
        width: 0.9,
      );
    }
  }

  // The forehead's lines: bowed, broken in the middle (most hair's
  // fringe covers them; thin and swept-back hair shows them).
  if (age >= 2) {
    final top = hairline + 2.0, bottom = browY - 3.2;
    final room = bottom - top;
    final lines = room < 0 ? 0 : math.min(age - 1, (room / 2.4).floor() + 1);
    for (var i = 0; i < lines; i++) {
      final y = bottom - i * 2.4;
      final reach = (eyeGap + w * 0.3) * (1 - i * 0.16);
      for (final d in [-1.0, 1.0]) {
        // (Alternate lines break on the other side of the middle.)
        final from = (i.isEven ? d > 0 : d < 0) ? 2.6 : 0.0;
        p.path(
          [
            (cx + d * from, y - 0.6),
            (cx + d * reach * 0.6, y - 0.8),
            (cx + d * reach, y + 0.2),
          ],
          ink.line,
          width: 0.9,
        );
      }
    }
  }
  if (age >= 3 && !oneEye) {
    // The frown's furrow between the brows.
    p.line(cx - 0.9, browY + 0.4, cx - 0.6, browY + 2.6, ink.line, width: 0.9);
    if (age >= 4) {
      p.line(
        cx + 1.2,
        browY + 0.9,
        cx + 1.0,
        browY + 2.4,
        ink.line,
        width: 0.9,
      );
    }
  }

  // Age spots: on a temple, a cheek and the jaw (the same on every face).
  if (age >= 3) {
    final spots = [
      (-1.0, eyeGap + ew * 0.55, eyeY - eh * 0.72, 1.0),
      (1.0, eyeGap + ew * 0.2, cheekY + 3.6, 1.0),
      if (age >= 4) (1.0, eyeGap + ew * 0.7, eyeY - eh * 0.95, 0.8),
      if (age >= 4) (-1.0, eyeGap - ew * 0.1, cheekY + 4.4, 1.3),
      if (age >= 4) (-1.0, eyeGap + ew * 0.5, mouthY - 0.4, 0.8),
    ];
    for (final (d, dx, y, r) in spots) {
      final x = cx + d * math.min(dx, half(y) - 3.2);
      final fx = x.floorToDouble(), fy = y.floorToDouble();
      if (r > 1.1) {
        p.rect(fx, fy, fx + 2, fy + 1, ink.spot);
        p.rect(fx, fy + 1, fx + 1, fy + 2, ink.spot);
      } else if (r < 1) {
        p.rect(
          fx,
          fy,
          fx + 1,
          fy + 1,
          mixColor(ink.spot, s.palette.skin, 0.35),
        );
      } else {
        p.rect(fx, fy, fx + 1, fy + 1, ink.spot);
      }
    }
  }
}

/// [eye] as an aged face wears it: the upper lid hangs lower, most over
/// the outer end (an open eye only: shut, happy and swapped eyes are
/// the same at any age).
EyeState agedEye(int age, EyeState eye) {
  if (age < 2 || eye.open < 0.5 || eye.open > 1.0) return eye;
  if (eye.happy >= 0.5 || eye.swap != EyeSwap.none || eye.spiral >= 0.5) {
    return eye;
  }
  final (inn, out) = switch (age) {
    2 => (0.0, 0.07),
    3 => (0.05, 0.13),
    _ => (0.09, 0.2),
  };
  return eye.copyWith(
    lidIn: math.max(eye.lidIn, inn),
    lidOut: math.max(eye.lidOut, out),
  );
}

/// The crease under an aged eye at ([ex], [ey]) on side [d] (drawn after
/// the eye; not under an eye that has an under-eye style of its own).
void paintAgedEye(
  Painter p,
  FacetSpec s,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final h = s.head, age = h.age;
  if (age <= 0 || h.underEye == 'bags' || h.underEye == 'softLid') return;
  final ink = _ageInk(s.palette);
  final rx = ew / 2, y = ey + eh / 2;
  if (age >= 2) {
    p.path(
      [
        (ex - d * rx * 0.7, y + 1.3),
        (ex - d * rx * 0.05, y + 2.3),
        (ex + d * rx * 0.75, y + 1.7),
      ],
      age >= 3 ? ink.line : ink.faint,
      width: 0.9,
    );
  }
  if (age >= 4) {
    // A bag: a second, shorter crease under the first.
    p.path(
      [(ex - d * rx * 0.35, y + 3.5), (ex + d * rx * 0.45, y + 3.7)],
      ink.faint,
      width: 0.9,
    );
  }
}
