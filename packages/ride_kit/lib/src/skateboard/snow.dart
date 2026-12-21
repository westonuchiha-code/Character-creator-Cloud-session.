/// Snowboards, in the skateboard's creator: any shape (a street deck's
/// or a snowboard's) ridden on snow is made a snowboard's size, given a
/// bend and bindings; a snowboard's shape on trucks is cut to a street
/// deck's size. The sizes are real ones, in metres.
library;

import 'dart:math' as math;

import 'shapes.dart';

/// A snowboard length: tip to tip, and the stance its bindings are set
/// at (the stance class the riding moves are made for).
class SnowLength {
  const SnowLength(this.id, this.label, this.length, this.stance, this.note);
  final String id, label, note;
  final double length, stance;
}

/// The lengths, shortest first (as a sizing chart goes by the rider's
/// height).
const snowLengths = <SnowLength>[
  SnowLength('kid', 'Kid size', 1.10, 0.36, 'For the smallest riders.'),
  SnowLength('short', 'Short', 1.35, 0.42, 'Small riders, park laps.'),
  SnowLength('mid', 'Medium', 1.50, 0.47, 'Most grown-ups.'),
  SnowLength('long', 'Long', 1.62, 0.51, 'Tall riders, deep snow.'),
];

SnowLength snowLength(String id) =>
    snowLengths.firstWhere((l) => l.id == id, orElse: () => snowLengths[2]);

/// Widest point of a snowboard by its width option (a grown-up's
/// length; shorter boards are narrower).
const snowWidths = {'narrow': 0.27, 'regular': 0.29, 'wide': 0.31};

/// How far back the bindings are set from the middle (metres on a
/// medium board).
const snowSetbacks = {'centred': 0.0, 'back': 0.025, 'farBack': 0.07};

/// The bend profiles: the base's height between where it touches the
/// snow (u: 0 tail contact .. 1 nose contact), metres (about twice a
/// real board's, so the bend reads at PS1 sizes).
double snowBend(String profile, double u) {
  final d = (2 * u - 1).abs();
  return switch (profile) {
    'rocker' => 0.028 * d * d,
    'flat' => 0,
    'hybrid' => 0.013 * math.sin(2 * math.pi * u).abs(),
    'flatRocker' => d > 0.5 ? 0.022 * math.pow((d - 0.5) / 0.5, 2) : 0,
    _ => 0.018 * math.sin(math.pi * u), // camber
  };
}

/// How each binding's foot is turned towards the nose (degrees): the
/// riding moves' own (moves_ride.dart: front 15, back 5).
const bindingYaw = (15.0, 5.0);

/// What a shape's tips do on snow: tail share, tail rise, nose share,
/// nose rise (a street deck's from its kicks).
(double, double, double, double) snowTips(DeckShape s) =>
    s.tips ??
    (
      0.08,
      s.tailKick.$2 > 0 ? 0.045 : 0.025,
      0.09,
      s.noseKick.$2 > 0 ? 0.05 : 0.04,
    );

/// [s] as a snowboard: [length] long, [width] wide at its widest, bent
/// by [profile], its bindings [stance] apart set back [setback] metres
/// from the middle. Its `trucks` are where the bindings go.
DeckShape snowForm(
  DeckShape s, {
  required double length,
  required double width,
  required String profile,
  required double stance,
  double setback = 0,
}) {
  final (tt, tr, nt, nr) = snowTips(s);
  final a = tt, b = 1 - nt;
  double h(double x) {
    if (x < a) {
      return snowBend(profile, 0) + tr * math.pow((a - x) / a, 1.6);
    }
    if (x > b) {
      return snowBend(profile, 1) + nr * math.pow((x - b) / (1 - b), 1.6);
    }
    return snowBend(profile, (x - a) / (b - a));
  }

  final at = <double>{
    for (var k = 0; k <= 2; k++) a * k / 2,
    for (var k = 1; k < 8; k++) a + (b - a) * k / 8,
    for (var k = 0; k <= 3; k++) b + (1 - b) * k / 3,
  }.toList()..sort();
  final mid = 0.5 - setback / length;
  return DeckShape(
    s.id,
    s.label,
    s.era,
    note: s.note,
    length: length,
    width: width,
    outline: s.outline,
    trucks: (mid - stance / 2 / length, mid + stance / 2 / length),
    tailNotch: s.tailNotch,
    gap: s.gap,
    snowOnly: s.snowOnly,
    tips: (tt, tr, nt, nr),
    bend: [for (final x in at) (x, h(x))],
  );
}

/// How much wider than a snowboard a street deck [s] rides on snow: half
/// of how much stubbier (or slimmer) it is than a popsicle, 0.9 .. 1.2.
/// A snowboard shape: 1.
double streetProportion(DeckShape s) {
  if (!deckShapes.contains(s)) return 1;
  final pop = deckShape('popsicle');
  final r = (s.width / s.length) / (pop.width / pop.length);
  return (1 + 0.5 * (r - 1)).clamp(0.9, 1.2);
}

/// A snowboard's shape [s] cut to a street deck: the popsicle's size,
/// trucks and kicks (so it rides with the popsicle's stance class).
DeckShape wheelForm(DeckShape s) {
  final pop = deckShape('popsicle');
  return DeckShape(
    s.id,
    s.label,
    s.era,
    note: s.note,
    length: pop.length,
    width: pop.width,
    outline: s.outline,
    trucks: pop.trucks,
    tailNotch: s.tailNotch,
    tailKick: pop.tailKick,
    noseKick: pop.noseKick,
  );
}
