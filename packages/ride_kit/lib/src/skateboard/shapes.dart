/// Deck shapes by era: each an outline (half widths along the length),
/// its kicks, and where its trucks go. Sizes are real ones, in metres.
library;

/// A deck's shape. Along the board, `s` runs 0 (tail tip) .. 1 (nose tip).
class DeckShape {
  const DeckShape(
    this.id,
    this.label,
    this.era, {
    required this.length,
    required this.width,
    required this.outline,
    required this.trucks,
    this.tailNotch = 0,
    this.tailKick = (0, 0),
    this.noseKick = (1, 0),
    this.note = '',
    this.gap = 0,
    this.snowOnly = false,
    this.tips,
    this.bend,
  });
  final String id, label, era, note;

  /// Two skis side by side (the twin-ski prototype): the gap between
  /// them, as a share of half of [width]; [outline] is then each ski's
  /// own half width, as a share of half of its width. 0: one deck.
  final double gap;

  /// It only rides on snow (it cannot take trucks).
  final bool snowOnly;

  /// On snow: how far the tail's and the nose's upturned tips reach (a
  /// share of the length) and how high they rise (metres): tail share,
  /// tail rise, nose share, nose rise. Null: worked out from the kicks.
  final (double, double, double, double)? tips;

  /// A snowboard's bend, tail to nose: (s, height of the base above the
  /// ground, metres). Null: flat but for its kicks.
  final List<(double, double)>? bend;

  /// Tip to tip, and at its widest.
  final double length, width;

  /// (s, half width as a share of half of [width]), tail to nose: the
  /// stations the deck is built from.
  final List<(double, double)> outline;

  /// Where the rear and front trucks sit (s).
  final (double, double) trucks;

  /// How far the V cut into the tail reaches (a share of [length]; a
  /// fishtail or swallowtail).
  final double tailNotch;

  /// Where each kick starts (s) and how high its tip rises (metres).
  final (double, double) tailKick, noseKick;

  /// Half the width at [s], as a share of half of [width].
  double halfWidthAt(double s) {
    if (s <= outline.first.$1) return outline.first.$2;
    for (var i = 0; i + 1 < outline.length; i++) {
      final (s0, w0) = outline[i];
      final (s1, w1) = outline[i + 1];
      if (s <= s1) return w0 + (w1 - w0) * (s - s0) / (s1 - s0);
    }
    return outline.last.$2;
  }

  /// How far the deck is lifted at [s] by its kicks. A kick bends in
  /// two steps: gently over its first [kickBend], then at its full
  /// slope.
  double lift(double s) {
    if (bend case final b?) return _along(b, s);
    final (ts, tr) = tailKick;
    final (ns, nr) = noseKick;
    if (s < ts && ts > 0) return _kick((ts - s) / ts, tr);
    if (s > ns && ns < 1) return _kick((s - ns) / (1 - ns), nr);
    return 0;
  }

  /// How far inside the deck's edge a point at [s], [across] (-1..1 of
  /// half the width) is, in the same shares: below 0 it is off the deck
  /// (between the skis of a twin-ski).
  double inside(double s, double across) {
    final hw = halfWidthAt(s);
    if (gap <= 0) return hw - across.abs();
    final half = (1 - gap) / 2;
    return hw * half - (across.abs() - (1 + gap) / 2).abs();
  }

  static double _along(List<(double, double)> at, double s) {
    if (s <= at.first.$1) return at.first.$2;
    for (var i = 0; i + 1 < at.length; i++) {
      final (s0, h0) = at[i];
      final (s1, h1) = at[i + 1];
      if (s <= s1) return h0 + (h1 - h0) * (s - s0) / (s1 - s0);
    }
    return at.last.$2;
  }

  static const kickBend = 0.32;
  static double _kick(double d, double rise) => d < kickBend
      ? rise * 0.13 * d / kickBend
      : rise * (0.13 + 0.87 * (d - kickBend) / (1 - kickBend));

  /// The outline with a station where each kick starts and where it
  /// steepens, and where the tail's notch ends (so the bends and the V
  /// are where they should be).
  List<(double, double)> get stations {
    final at = <double>{
      for (final (s, _) in outline) s,
      if (tailKick.$2 != 0) ...[tailKick.$1, tailKick.$1 * (1 - kickBend)],
      if (noseKick.$2 != 0) ...[
        noseKick.$1,
        noseKick.$1 + (1 - noseKick.$1) * kickBend,
      ],
      if (tailNotch > 0) tailNotch,
      ...?bend?.map((p) => p.$1),
    }.toList()..sort();
    final out = <(double, double)>[];
    for (final s in at) {
      if (out.isNotEmpty && s - out.last.$1 < 0.012) continue;
      out.add((s, halfWidthAt(s)));
    }
    return out;
  }
}

/// Every deck shape, oldest first.
const deckShapes = <DeckShape>[
  DeckShape(
    'plank',
    'Plank',
    '60s',
    note: 'A home-made board: a short flat plank, rounded at the front.',
    length: 0.56,
    width: 0.15,
    outline: [
      (0, 0.78),
      (0.05, 0.97),
      (0.3, 1),
      (0.7, 1),
      (0.88, 0.86),
      (0.96, 0.6),
      (1, 0.3),
    ],
    trucks: (0.2, 0.78),
  ),
  DeckShape(
    'kicktail',
    'Kicktail',
    '70s',
    note: 'Narrow, with a square kicked tail and a pointed nose.',
    length: 0.69,
    width: 0.18,
    outline: [
      (0, 0.7),
      (0.04, 0.9),
      (0.16, 1),
      (0.55, 1),
      (0.78, 0.88),
      (0.92, 0.58),
      (1, 0.2),
    ],
    trucks: (0.26, 0.8),
    tailKick: (0.16, 0.034),
  ),
  DeckShape(
    'fishtail',
    'Fishtail',
    '70s',
    note: 'Pinched before a flared, notched tail.',
    length: 0.72,
    width: 0.2,
    outline: [
      (0, 0.82),
      (0.11, 0.6),
      (0.3, 0.9),
      (0.5, 1),
      (0.75, 0.86),
      (0.92, 0.5),
      (1, 0.15),
    ],
    trucks: (0.24, 0.8),
    tailNotch: 0.07,
  ),
  DeckShape(
    'swallowtail',
    'Swallowtail',
    '70s',
    note: 'Straight rails ending in two points.',
    length: 0.74,
    width: 0.2,
    outline: [
      (0, 0.8),
      (0.13, 0.96),
      (0.3, 1),
      (0.6, 1),
      (0.8, 0.86),
      (0.93, 0.55),
      (1, 0.2),
    ],
    trucks: (0.25, 0.8),
    tailNotch: 0.13,
  ),
  DeckShape(
    'pintail',
    'Pintail cruiser',
    '70s',
    note: 'A long teardrop for carving.',
    length: 0.95,
    width: 0.22,
    outline: [
      (0, 0.08),
      (0.1, 0.4),
      (0.25, 0.72),
      (0.45, 0.95),
      (0.6, 1),
      (0.78, 0.92),
      (0.9, 0.66),
      (0.97, 0.36),
      (1, 0.12),
    ],
    trucks: (0.2, 0.83),
  ),
  DeckShape(
    'pig',
    'Pig',
    '80s',
    note: 'Wide all the way, a big square kicked tail, a stub of a nose.',
    length: 0.76,
    width: 0.26,
    outline: [
      (0, 0.62),
      (0.03, 0.84),
      (0.1, 0.93),
      (0.3, 1),
      (0.62, 1),
      (0.8, 0.9),
      (0.9, 0.74),
      (0.97, 0.5),
      (1, 0.3),
    ],
    trucks: (0.3, 0.8),
    tailKick: (0.2, 0.042),
    noseKick: (0.88, 0.012),
  ),
  DeckShape(
    'hammerhead',
    'Hammerhead',
    '80s',
    note: 'A wide shaped deck with a notched, hammer-like nose.',
    length: 0.78,
    width: 0.255,
    outline: [
      (0, 0.55),
      (0.04, 0.8),
      (0.14, 0.9),
      (0.35, 1),
      (0.62, 0.98),
      (0.71, 0.74),
      (0.76, 0.74),
      (0.8, 0.95),
      (0.9, 0.9),
      (0.97, 0.6),
      (1, 0.3),
    ],
    trucks: (0.3, 0.74),
    tailKick: (0.2, 0.044),
    noseKick: (0.88, 0.014),
  ),
  DeckShape(
    'wingtail',
    'Wing tail',
    '80s',
    note: 'Wide shoulders, a pointed nose and a stepped, winged tail.',
    length: 0.77,
    width: 0.25,
    outline: [
      (0, 0.5),
      (0.03, 0.64),
      (0.19, 0.7),
      (0.23, 0.96),
      (0.5, 1),
      (0.72, 0.92),
      (0.88, 0.6),
      (0.96, 0.34),
      (1, 0.12),
    ],
    trucks: (0.3, 0.8),
    tailKick: (0.19, 0.042),
  ),
  DeckShape(
    'coffin',
    'Coffin',
    '80s',
    note: 'Straight lines only: widest at the shoulders.',
    length: 0.74,
    width: 0.24,
    outline: [
      (0, 0.5),
      (0.02, 0.56),
      (0.7, 1),
      (0.74, 1),
      (0.98, 0.62),
      (1, 0.56),
    ],
    trucks: (0.26, 0.8),
    tailKick: (0.18, 0.03),
  ),
  DeckShape(
    'popsicle',
    'Popsicle',
    '90s+',
    note: 'The modern street deck: the same both ways, both ends kicked.',
    length: 0.81,
    width: 0.205,
    outline: [
      (0, 0.35),
      (0.03, 0.68),
      (0.08, 0.9),
      (0.17, 1),
      (0.83, 1),
      (0.92, 0.9),
      (0.97, 0.68),
      (1, 0.35),
    ],
    trucks: (0.27, 0.73),
    tailKick: (0.17, 0.046),
    noseKick: (0.83, 0.05),
  ),
  DeckShape(
    'longboard',
    'Longboard',
    '90s+',
    note: 'Long and low, cut away round the wheels.',
    length: 1.05,
    width: 0.235,
    outline: [
      (0, 0.35),
      (0.04, 0.55),
      (0.12, 0.5),
      (0.2, 0.62),
      (0.3, 0.95),
      (0.5, 1),
      (0.7, 0.95),
      (0.8, 0.62),
      (0.88, 0.5),
      (0.96, 0.55),
      (1, 0.35),
    ],
    trucks: (0.12, 0.88),
  ),
  DeckShape(
    'cruiser',
    'Mini cruiser',
    '70s',
    note: 'The little moulded board: short, thick, a small kick.',
    length: 0.57,
    width: 0.15,
    outline: [
      (0, 0.55),
      (0.04, 0.8),
      (0.12, 0.95),
      (0.4, 1),
      (0.7, 0.95),
      (0.88, 0.7),
      (0.96, 0.45),
      (1, 0.2),
    ],
    trucks: (0.27, 0.8),
    tailKick: (0.19, 0.03),
  ),
];

/// Snowboard shapes, oldest first. Their size here is a middling
/// snowboard's: on snow the board's length and width options size them;
/// on trucks (all but the twin-ski) they are cut to a street deck's size
/// (snow.dart).
const snowShapes = <DeckShape>[
  DeckShape(
    'twinSki',
    'Twin-ski prototype',
    '60s',
    note:
        'Two wooden skis joined by cross plates: the forerunner of the '
        'snowboard. Snow only.',
    length: 1.5,
    width: 0.29,
    gap: 0.18,
    snowOnly: true,
    outline: [
      (0, 0.75),
      (0.03, 0.95),
      (0.08, 1),
      (0.8, 1),
      (0.9, 0.92),
      (0.96, 0.7),
      (0.99, 0.4),
      (1, 0.15),
    ],
    trucks: (0.343, 0.657),
    tips: (0.04, 0.02, 0.14, 0.08),
  ),
  DeckShape(
    'finBoard',
    'Early fin board',
    '70s',
    note:
        'The first snowboards: a pointed, upturned surf nose and a square '
        'tail. Fins and a stomp mat go with it (Snow extras).',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.84),
      (0.02, 0.97),
      (0.08, 1),
      (0.62, 1),
      (0.78, 0.9),
      (0.9, 0.66),
      (0.97, 0.34),
      (1, 0.1),
    ],
    trucks: (0.343, 0.657),
    tips: (0.03, 0.008, 0.2, 0.1),
  ),
  DeckShape(
    'swallowPowder',
    'Swallowtail powder',
    '80s',
    note: 'A wide nose for deep snow and a forked tail that sinks.',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.66),
      (0.05, 0.72),
      (0.18, 0.78),
      (0.45, 0.86),
      (0.7, 0.96),
      (0.84, 1),
      (0.93, 0.92),
      (0.98, 0.68),
      (1, 0.38),
    ],
    trucks: (0.343, 0.657),
    tailNotch: 0.12,
    tips: (0.05, 0.015, 0.17, 0.085),
  ),
  DeckShape(
    'pinPowder',
    'Pintail powder',
    '80s',
    note: 'A wide nose narrowing to a pointed tail.',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.1),
      (0.05, 0.38),
      (0.16, 0.66),
      (0.42, 0.87),
      (0.72, 0.97),
      (0.84, 1),
      (0.93, 0.9),
      (0.98, 0.64),
      (1, 0.32),
    ],
    trucks: (0.343, 0.657),
    tips: (0.06, 0.015, 0.17, 0.085),
  ),
  DeckShape(
    'freestyle80',
    'Freestyle',
    '80s',
    note: 'A round nose and a squared, notched squash tail: the loud era.',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.62),
      (0.015, 0.86),
      (0.04, 0.96),
      (0.1, 1),
      (0.45, 0.92),
      (0.75, 0.95),
      (0.88, 1),
      (0.95, 0.86),
      (0.99, 0.55),
      (1, 0.35),
    ],
    trucks: (0.343, 0.657),
    tailNotch: 0.03,
    tips: (0.07, 0.035, 0.12, 0.07),
  ),
  DeckShape(
    'twinTip',
    'Twin tip',
    '90s+',
    note: 'The same both ways, rides either way round: park and pipe.',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.5),
      (0.02, 0.78),
      (0.05, 0.93),
      (0.1, 1),
      (0.3, 0.9),
      (0.5, 0.86),
      (0.7, 0.9),
      (0.9, 1),
      (0.95, 0.93),
      (0.98, 0.78),
      (1, 0.5),
    ],
    trucks: (0.343, 0.657),
    tips: (0.11, 0.05, 0.11, 0.05),
  ),
  DeckShape(
    'directional',
    'All-mountain directional',
    '90s+',
    note: 'A longer nose than tail, the tail less rounded.',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.56),
      (0.015, 0.8),
      (0.05, 0.94),
      (0.09, 0.97),
      (0.4, 0.86),
      (0.75, 0.92),
      (0.88, 1),
      (0.94, 0.95),
      (0.98, 0.78),
      (1, 0.5),
    ],
    trucks: (0.343, 0.657),
    tips: (0.09, 0.04, 0.13, 0.06),
  ),
  DeckShape(
    'freeride',
    'Directional freeride',
    '90s+',
    note: 'Tapered: a wide, long nose, a narrower tail with a small notch.',
    length: 1.5,
    width: 0.29,
    outline: [
      (0, 0.6),
      (0.02, 0.76),
      (0.07, 0.88),
      (0.4, 0.82),
      (0.72, 0.92),
      (0.86, 1),
      (0.93, 0.93),
      (0.98, 0.7),
      (1, 0.42),
    ],
    trucks: (0.343, 0.657),
    tailNotch: 0.02,
    tips: (0.08, 0.035, 0.15, 0.07),
  ),
];

/// Every shape: the street decks, then the snowboards.
const allDeckShapes = [...deckShapes, ...snowShapes];

DeckShape deckShape(String id) =>
    allDeckShapes.firstWhere((s) => s.id == id, orElse: () => deckShapes.first);
