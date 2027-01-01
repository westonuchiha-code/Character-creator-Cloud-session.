/// Food to carry and eat (plain items): a slice of toast, whole and with
/// a bite out of it. A slice lies flat, its face up, the top of the loaf
/// away from the front; the middle of that top edge is where a mouth holds
/// it ([PlainBuild.bite]; a bitten one by its foot).
library;

import 'dart:math' as math;

import 'geometry.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

final Map<String, PlainBuilder> foodBuilders = {
  'toast': (b) => _toast(b, bitten: false),
  'toastBitten': (b) => _toast(b, bitten: true),
};

/// A slice's size (metres): across, from its foot to its top, and thick.
const toastWide = 0.1, toastLong = 0.104, toastThick = 0.016;

/// How far a held slice goes into the mouth, and how far its far end
/// hangs down (radians).
const _biteIn = 0.007, _hang = 0.62;

/// Half a slice's outline (right side, from the middle of its foot up to
/// the middle of its top): straight sides, the top's two low humps wider
/// than they are.
const _half = <P2>[
  (0, -0.052),
  (0.04, -0.052),
  (0.045, -0.0495),
  (0.0465, -0.045),
  (0.0465, 0.018),
  (0.05, 0.026),
  (0.05, 0.037),
  (0.0455, 0.0465),
  (0.036, 0.0515),
  (0.022, 0.052),
  (0, 0.05),
];

/// The bite, from the right to the left of the top edge: three rounds of
/// teeth, the middle one deepest.
const _bite = <P2>[
  (0.0245, 0.0425),
  (0.0195, 0.0375),
  (0.013, 0.0365),
  (0.0115, 0.031),
  (0.006, 0.0275),
  (-0.004, 0.0275),
  (-0.0105, 0.031),
  (-0.0125, 0.037),
  (-0.0195, 0.0385),
  (-0.024, 0.0435),
];

void _toast(PlainBuild b, {required bool bitten}) {
  final whole = [
    ..._half,
    for (final (x, y) in _half.reversed.skip(1).take(_half.length - 2)) (-x, y),
  ];
  // (The bite takes the place of the top's middle.)
  final top = _half.length - 1;
  final shape = bitten
      ? [...whole.take(top), ..._bite, ...whole.skip(top + 1)]
      : whole;
  bool bit(int i) => bitten && i >= top - 1 && i < top + _bite.length;

  // How well done it is: pale gold to deep brown.
  final c = b.c, done = b.wear;
  final gold = mix(0xFFF2CE8A, 0xFFC07A34, done);
  final brown = mix(0xFFD69A4C, 0xFF7E4520, done);
  final crust = mix(0xFFB8702E, 0xFF6E3A1A, done);
  const crumb = 0xFFF8E8C4;
  final face = _face(b, whole, gold, brown, crust, c);
  final under = _face(b, whole, gold, brown, crust, const []);
  final skin = b.art(
    'board',
    crust,
    24,
    16,
    (a) {
      // (Lighter where the slice was cut, both sides.)
      a.rect(0, 0, 24, 2, brown);
      a.rect(0, 14, 24, 2, brown);
    },
    edge: 'none',
    wearK: 0,
  );
  final torn = b.art(
    'paper',
    crumb,
    24,
    16,
    (a) {
      a.rect(0, 0, 24, 3, gold);
      a.rect(0, 13, 24, 3, gold);
      final r = math.Random(5);
      for (var i = 0; i < 14; i++) {
        a.px(r.nextInt(24), 4 + r.nextInt(8), shade(crumb, 0.82));
      }
    },
    edge: 'none',
    wearK: 0,
  );
  extrude(
    b.s,
    shape,
    const [
      (0, 0.975),
      (0.0025, 1),
      (toastThick - 0.0025, 1),
      (toastThick, 0.975),
    ],
    frameUp(),
    side: skin,
    sides: [for (var i = 0; i < shape.length; i++) bit(i) ? torn : skin],
    cap0: under,
    cap1: face,
  );
  // A knob of butter, half melted into it.
  if (c.length > 1 && c[1] == _butterKnob) {
    final knob = b.art(
      'flat',
      _butterKnob,
      16,
      16,
      (a) {
        a.rect(0, 0, 16, 2, mix(_butterKnob, 0xFFFFFFFF, 0.5));
      },
      edge: 'none',
      wearK: 0,
    );
    placed(b.s, xf(at: v3(0.004, toastThick, 0.012), ry: 0.35), () {
      extrude(
        b.s,
        roundRect(0.026, 0.022, 0.005),
        const [(-0.001, 1.06), (0.0035, 1), (0.005, 0.86)],
        frameUp(),
        side: knob,
      );
    });
  }
  const mid = toastThick / 2;
  b.hold = v3(0, mid, 0.034);
  b.holdRadius = mid;
  // (A bitten one is held by its other edge, whole, the bite showing: the
  // bread each side of the bite would go into the cheeks.)
  b.bite = (v3(0, mid, bitten ? 0.052 - _biteIn : -0.05 + _biteIn), _hang);
  b.game['bitten'] = bitten;
}

const _butterKnob = 0xFFFFE27A;

/// A slice's face: browned toward its crust, its crumb's little holes
/// darker, and what is spread on it ([spread]: its colour, its shine).
Tex _face(
  PlainBuild b,
  List<P2> outline,
  int gold,
  int brown,
  int crust,
  List<int> spread,
) => b.art(
  'paper',
  gold,
  96,
  100,
  (a) {
    // How far inside the slice a place is (metres).
    double inside(double x, double y) {
      var d = double.infinity;
      for (var i = 0; i < outline.length; i++) {
        final (ax, ay) = outline[i];
        final (bx, by) = outline[(i + 1) % outline.length];
        final ex = bx - ax, ey = by - ay;
        final t = (((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey)).clamp(
          0.0,
          1.0,
        );
        final dx = x - ax - ex * t, dy = y - ay - ey * t;
        d = math.min(d, math.sqrt(dx * dx + dy * dy));
      }
      return d;
    }

    double wave(double x, double y, double s, double p) =>
        math.sin(x * s + p) * math.cos(y * s * 0.83 + p * 1.7);
    final r = math.Random(spread.isEmpty ? 3 : 4);
    a.picture(0, 0, a.w, a.h, (u, v) {
      final x = (u - 0.5) * toastWide, y = (0.5 - v) * toastLong;
      final e = inside(x, y);
      // (Patches the grill caught more.)
      final n = wave(x, y, 95, 0.6) * 0.5 + wave(x, y, 210, 2.1) * 0.3;
      final k = (1 - e / 0.02 + n * 0.35).clamp(0.0, 1.0);
      var c = mix(gold, brown, k * 0.85);
      if (e < 0.0035) c = mix(crust, brown, 0.25);
      if (e >= 0.004 && r.nextDouble() < 0.055) c = shade(c, 0.8);
      if (spread.isEmpty) return c;
      // The spread stops short of the crust, its edge uneven.
      final s = e - 0.0095 - 0.0045 * wave(x, y, 150, 1.2);
      if (s < 0) return c;
      final jam = spread[0];
      if (spread.length > 1 && spread[1] == _butterKnob) {
        // (Melted in: the crumb still shows through.)
        return mix(c, jam, 0.45 + 0.3 * (s / 0.02).clamp(0.0, 1.0));
      }
      if (s < 0.0014) return shade(jam, 0.72);
      // (Lumpy, with a wet shine on a few of the lumps.)
      final l =
          wave(x + 0.3 * y, y, 118, 0.3) +
          0.7 * wave(y - 0.4 * x, x, 191, 1.9) +
          0.4 * wave(x, y + 0.6 * x, 307, 4.1);
      if (l > 1.12) return mix(jam, 0xFFFFFFFF, 0.6);
      if (l > 0.55) return mix(jam, 0xFFFF6A5A, 0.4);
      return l < -0.5 ? shade(jam, 0.78) : jam;
    });
  },
  edge: 'none',
  wearK: 0,
);
