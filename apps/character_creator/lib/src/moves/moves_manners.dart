// Japanese manners: the bows of everyday etiquette, the kneeling bows,
// the shrine's bows and claps, prayer hands and nodding.
//
//  * standing bows from the hips with a straight back, the eyes down, a
//    pause at the bottom and up a little slower than down: eshaku (a
//    light bow, about 15 degrees), keirei (the ordinary bow, about 30)
//    and saikeirei (the deepest, about 45, held longer), each with the
//    hands at the sides or folded in front (left over right);
//  * from seiza (sitting on the heels, the feet tucked under: where
//    'kneel' ends, so a game plays that first): the kneeling bow (zarei:
//    the hands slide down to the floor in front of the knees, the body
//    bows over them and comes back up) and dogeza (the hands flat on the
//    floor, the forehead down to it, held);
//  * at a shrine (nirei nihakushu ichirei): two deep bows, two claps, the
//    hands held together a moment, one deep bow;
//  * gassho: the palms pressed together before the chest, held;
//  * nodding: one small nod yes, and the quick nods of someone listening
//    (aizuchi).
//
// The legs are scored from where the weight is (moves_body.dart), the
// hands put where they belong on each figure (hand_place.dart: palm to
// palm, folded in front, flat on the floor; the forehead down to the
// floor in dogeza).
import 'moves.dart';
import 'moves_body.dart';
import 'moves_human.dart';

/// The manners moves' ids, in the order the Moves page lists them.
const mannerIds = [
  'eshaku', 'eshakuFolded', 'keirei', 'keireiFolded', 'saikeirei', //
  'saikeireiFolded', 'seizaBow', 'dogeza', 'shrineBow', 'gassho',
  'nodSmall', 'aizuchi',
];

/// When the hands are folded in front of a standing bow: (time, 0 to 1)
/// keys of how far they are there (hand_place.dart).
const foldedHands = <String, List<(double, double)>>{
  'eshakuFolded': [(0, 0), (0.45, 1), (1.85, 1), (2.4, 0)],
  'keireiFolded': [(0, 0), (0.45, 1), (3.15, 1), (3.75, 0)],
  'saikeireiFolded': [(0, 0), (0.5, 1), (4.75, 1), (5.4, 0)],
};

/// When the hands are flat on the floor in a kneeling bow: (time, 0 to
/// 1) keys.
const floorHands = <String, List<(double, double)>>{
  'seizaBow': [(0, 0), (0.6, 0), (1.6, 1), (2.75, 1), (3.65, 0)],
  'dogeza': [(0, 0), (0.5, 0), (2.1, 1), (4.2, 1), (5.4, 0)],
};

/// The same for a fall forward onto the hands (grief): they come down
/// under the shoulders and stay there.
const fallOnHands = <String, List<(double, double)>>{
  'sadKneel': [(6.4, 0), (7.3, 1), (60, 1)],
  'fallKneesHands': [(0.7, 0), (0.95, 1), (60, 1)],
  'fallBuckle': [(1.05, 0), (1.35, 1), (60, 1)],
  // (moves_platform.dart: down and up again)
  'landHard': [(0.12, 0), (0.27, 1), (1.02, 1), (1.25, 0)],
};

/// When the hands rest on the thighs in seiza (palms down, fingers
/// towards the knees): (time, 0 to 1) keys; 'kneel' (moves.dart) ends
/// there, the kneeling bows start and end there.
const thighHands = <String, List<(double, double)>>{
  'kneel': [(0, 0), (0.55, 0), (1.2, 1)],
  'seizaBow': [(0, 1)],
  'dogeza': [(0, 1)],
};

/// When the forehead is down on the floor in dogeza: (time, 0 to 1).
const foreheadDown = <String, List<(double, double)>>{
  'dogeza': [(0, 0), (1.3, 0), (2.1, 1), (4.2, 1), (4.9, 0)],
};

/// Hands palm to palm before the chest: (time, how far they are there 0
/// to 1, how far apart 0 together to 1 wide, how far the right hand is
/// slid down its fingers 0 to 1) keys. A clap is apart, then together.
const palmHands = <String, List<(double, double, double, double)>>{
  'gassho': [(0, 0, 0.5, 0), (0.75, 1, 0, 0), (4.0, 1, 0, 0)],
  'shrineBow': [
    (4.6, 0, 0.5, 0),
    (5.25, 1, 0, 0),
    (5.45, 1, 0, 0.3),
    (5.7, 1, 0.85, 0.3),
    (5.86, 1, 0, 0.3),
    (5.92, 1, 0, 0.3),
    (6.2, 1, 0.85, 0.3),
    (6.36, 1, 0, 0.3),
    (6.5, 1, 0, 0.3),
    (6.75, 1, 0, 0),
    (8.1, 1, 0, 0),
    (8.75, 0, 0.4, 0),
  ],
};

// ---- the standing bows

/// A bow from the hips of [deg] degrees: down by [down] seconds after a
/// short start, held to [hold], up by [up] (slower than down), still by
/// [end]. The seat goes back over the feet as the body goes forward, the
/// back stays long, the head stays in line with it, the eyes going down.
BodyScore _bow(
  double deg, {
  required double start,
  required double down,
  required double hold,
  required double up,
  required double end,
  bool folded = false,
  bool slide = false,
  double backPer = 0.0021,
  double dropPer = 0.00055,
}) {
  final pp = deg * 0.9, spine = deg * 0.1;
  final back = -backPer * deg, drop = -dropPer * deg;
  // The hands at the sides go a little forward with a deep bow; with
  // [slide] they slide down the front of the thighs.
  final arm = slide ? -18.0 : -deg * 0.12;
  final fore = slide ? -6.0 : -deg * 0.08;
  return BodyScore(
    s: {
      'pp': [0, 0, start, -1, down, pp, hold, pp + 1, up, -1, end, 0],
      'pz': [0, 0, start, 0, down, back, hold, back, up, 0.002, end, 0],
      'py': [0, 0, start, 0, down, drop, hold, drop, up, 0, end, 0],
    },
    j: {
      'spine': [
        (0, 0, 0, 0),
        (start, -0.5, 0, 0),
        (down + 0.05, spine, 0, 0),
        (hold + 0.05, spine, 0, 0),
        (up + 0.06, -0.5, 0, 0),
        (end, 0, 0, 0),
      ],
      'neck': [
        (0, 0, 0, 0),
        (down + 0.08, 2, 0, 0),
        (hold + 0.1, 2, 0, 0),
        (up + 0.1, 0, 0, 0),
      ],
      // The eyes go down to the floor ahead: the head tips a little more
      // than the back, and is the last up.
      'head': [
        (0, 0, 0, 0),
        (start + 0.05, 2, 0, 0),
        (down + 0.1, 6, 0, 0),
        (hold + 0.12, 6, 0, 0),
        (up + 0.12, -1, 0, 0),
        (end, 0, 0, 0),
      ],
      if (!folded) ...{
        'upperArmL': [
          (0, 0, 0, 6),
          (down + 0.05, arm, 0, 4),
          (hold + 0.05, arm, 0, 4),
          (up + 0.08, 0.5, 0, 6),
          (end, 0, 0, 6),
        ],
        'upperArmR': [
          (0, 0, 0, -6),
          (down + 0.05, arm, 0, -4),
          (hold + 0.05, arm, 0, -4),
          (up + 0.08, 0.5, 0, -6),
          (end, 0, 0, -6),
        ],
        'lowerArmL': [
          (0, 0, 0, 0),
          (down + 0.1, fore, 0, 0),
          (hold + 0.1, fore, 0, 0),
          (up + 0.1, 0, 0, 0),
        ],
        'lowerArmR': [
          (0, 0, 0, 0),
          (down + 0.1, fore, 0, 0),
          (hold + 0.1, fore, 0, 0),
          (up + 0.1, 0, 0, 0),
        ],
      } else ...{
        // (hand_place.dart folds the hands: the arms only need channels)
        'upperArmL': [(0, 0, 0, 6)],
        'upperArmR': [(0, 0, 0, -6)],
        'lowerArmL': [(0, 0, 0, 0)],
        'lowerArmR': [(0, 0, 0, 0)],
      },
    },
  );
}

// eshaku: a light bow, quick down, a beat, up.
BodyScore _eshaku({bool folded = false, double at = 0}) => _bow(
  15,
  start: at + 0.08,
  down: at + 0.5,
  hold: at + 0.85,
  up: at + 1.45,
  end: at + 1.75,
  folded: folded,
);

// keirei: down in one count, held a count, up in two.
BodyScore _keirei({bool folded = false, double at = 0}) => _bow(
  30,
  start: at + 0.1,
  down: at + 0.95,
  hold: at + 1.65,
  up: at + 2.85,
  end: at + 3.2,
  folded: folded,
);

// saikeirei: slow down, held long, slowly up; the hands at the sides
// slide down the front of the thighs.
BodyScore _saikeirei({bool folded = false, double at = 0}) => _bow(
  45,
  start: at + 0.12,
  down: at + 1.3,
  hold: at + 2.8,
  up: at + 4.3,
  end: at + 4.75,
  folded: folded,
  slide: !folded,
);

// ---- seiza (where 'kneel' ends)

/// A kneeling bow: the hands go down to the floor (hand_place.dart), the
/// body bows from the hips over them, holds, comes up, and the hands go
/// back to the thighs.
const _seizaBow = BodyScore(
  s: {
    'pz': [0, 0.285, 0.95, 0.3, 1.7, 0.31, 2.65, 0.31, 3.45, 0.29, 4.2, 0.285],
    'py': [0, -0.5],
    'kf': [0, 1],
    'pp': [0, 0, 0.3, -1, 0.95, 18, 1.75, 50, 2.65, 51, 3.45, 4, 4.2, 0],
    'lp': [0, 165],
    'rp': [0, 165],
    'ly': [0, 0.135],
    'ry': [0, 0.135],
    'lz': [0, -0.21],
    'rz': [0, -0.21],
    'lk': [0, 7],
    'rk': [0, 7],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (1.0, 3, 0, 0),
      (1.8, 6, 0, 0),
      (2.7, 6, 0, 0),
      (3.5, 1, 0, 0),
      (4.2, 0, 0, 0),
    ],
    'chest': [(0, 0, 0, 0), (1.85, 3, 0, 0), (2.75, 3, 0, 0), (3.6, 0, 0, 0)],
    'neck': [(0, 0, 0, 0), (1.85, 4, 0, 0), (2.8, 4, 0, 0), (3.6, 0, 0, 0)],
    'head': [
      (0, 10, 0, 0),
      (0.9, 10, 0, 0),
      (1.9, 8, 0, 0),
      (2.85, 8, 0, 0),
      (3.7, 6, 0, 0),
      (4.2, 10, 0, 0),
    ],
    'upperArmL': [(0, -22, 0, 5), (4.2, -22, 0, 5)],
    'upperArmR': [(0, -22, 0, -5), (4.2, -22, 0, -5)],
    'lowerArmL': [(0, -42, 0, 0), (4.2, -42, 0, 0)],
    'lowerArmR': [(0, -42, 0, 0), (4.2, -42, 0, 0)],
  },
);

/// Dogeza: the hands to the floor, the body folds right down over the
/// knees, the back rounding, until the forehead is on the floor between
/// the hands; held; back up to seiza.
const _dogeza = BodyScore(
  s: {
    'pz': [0, 0.285, 1.0, 0.3, 2.1, 0.36, 4.2, 0.36, 5.3, 0.3, 6.4, 0.285],
    'py': [0, -0.5],
    'kf': [0, 1],
    'pp': [0, 0, 0.3, -1, 1.0, 20, 2.1, 62, 4.2, 63, 5.3, 12, 6.4, 0],
    'lp': [0, 165],
    'rp': [0, 165],
    'ly': [0, 0.135],
    'ry': [0, 0.135],
    'lz': [0, -0.21],
    'rz': [0, -0.21],
    'lk': [0, 9],
    'rk': [0, 9],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (1.05, 6, 0, 0),
      (2.15, 18, 0, 0),
      (4.25, 18, 0, 0),
      (5.4, 3, 0, 0),
      (6.4, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (1.1, 4, 0, 0),
      (2.2, 14, 0, 0),
      (4.3, 14, 0, 0),
      (5.45, 1, 0, 0),
      (6.4, 0, 0, 0),
    ],
    'neck': [(0, 0, 0, 0), (2.25, 4, 0, 0), (4.35, 4, 0, 0), (5.5, 0, 0, 0)],
    'head': [
      (0, 10, 0, 0),
      (1.0, 10, 0, 0),
      (2.3, 6, 0, 0),
      (4.4, 6, 0, 0),
      (5.6, 6, 0, 0),
      (6.4, 10, 0, 0),
    ],
    'upperArmL': [(0, -22, 0, 5), (6.4, -22, 0, 5)],
    'upperArmR': [(0, -22, 0, -5), (6.4, -22, 0, -5)],
    'lowerArmL': [(0, -42, 0, 0), (6.4, -42, 0, 0)],
    'lowerArmR': [(0, -42, 0, 0), (6.4, -42, 0, 0)],
  },
);

// ---- the shrine and prayer

/// Two deep bows, the hands brought together before the chest for two
/// claps (hand_place.dart), held together a moment with the eyes down,
/// lowered, one deep bow.
BodyScore _shrine() {
  BodyScore deep(double at) => _bow(
    70,
    start: at + 0.12,
    down: at + 1.0,
    hold: at + 1.5,
    up: at + 2.1,
    end: at + 2.3,
    slide: true,
    // (the hips drop a little more at this depth, so the legs never
    // straighten past their length and lift the heels)
    dropPer: 0.0009,
  );
  final a = deep(0), b = deep(2.3), c = deep(8.75);
  // (each bow's own first key, at 0, is left out)
  List<double> s3(String k) => [
    ...a.s[k]!,
    ...b.s[k]!.sublist(2),
    ...c.s[k]!.sublist(2),
  ];
  List<(double, double, double, double)> j3(String k) => [
    ...a.j[k]!.where((e) => e.$1 < 2.3),
    ...b.j[k]!.where((e) => e.$1 > 2.3 && e.$1 < 4.6),
    // (the claps: the arms are placed; the head bows a little over the
    // hands held together)
    if (k == 'head') ...[(5.3, 2, 0, 0), (6.7, 8, 0, 0), (8.1, 8, 0, 0)],
    if (k == 'neck') ...[(6.7, 3, 0, 0), (8.1, 3, 0, 0), (8.6, 0, 0, 0)],
    // (hanging again as the hands come down from the chest)
    if (k == 'upperArmL') (8.75, 0, 0, 6),
    if (k == 'upperArmR') (8.75, 0, 0, -6),
    if (k.startsWith('lowerArm')) (8.75, 0, 0, 0),
    ...c.j[k]!.where((e) => e.$1 > 8.75),
  ];
  return BodyScore(
    s: {for (final k in a.s.keys) k: s3(k)},
    j: {for (final k in a.j.keys) k: j3(k)},
  );
}

/// Gassho: the palms brought together before the chest (hand_place.dart),
/// the head and the back bowing a little over them, the eyes down; held.
const _gassho = BodyScore(
  s: {
    'pp': [0, 0, 0.8, 0, 1.5, 9, 4.0, 9],
    'pz': [0, 0, 1.5, -0.018],
  },
  j: {
    'spine': [(0, 0, 0, 0), (1.55, 2, 0, 0)],
    'neck': [(0, 0, 0, 0), (1.6, 4, 0, 0)],
    'head': [(0, 0, 0, 0), (0.6, 3, 0, 0), (1.7, 12, 0, 0), (4.0, 12, 0, 0)],
    'upperArmL': [(0, 0, 0, 6)],
    'upperArmR': [(0, 0, 0, -6)],
    'lowerArmL': [(0, 0, 0, 0)],
    'lowerArmR': [(0, 0, 0, 0)],
  },
);

// ---- nodding

/// One small nod yes: the head dips and comes back, the neck with it.
final _nodSmall = Move('nodSmall', 'Small nod (once)', 0.9, loop: false, [
  (0, {'upperArmL': (0, 0, 6), 'upperArmR': (0, 0, -6)}),
  (
    0.32,
    {
      'neck': (5, 0, 0),
      'head': (11, 0, 0),
      'upperArmL': (0, 0, 6),
      'upperArmR': (0, 0, -6),
    },
  ),
  (
    0.62,
    {
      'neck': (0, 0, 0),
      'head': (-1, 0, 0),
      'upperArmL': (0, 0, 6),
      'upperArmR': (0, 0, -6),
    },
  ),
  (0.9, {'upperArmL': (0, 0, 6), 'upperArmR': (0, 0, -6)}),
]);

/// Aizuchi: listening, three quick small nods ("hai, hai, hai") and a
/// moment still, round again; the chest gives a little with each.
final _aizuchi = Move('aizuchi', 'Listening nods (aizuchi, loop)', 1.8, [
  for (final (t, n) in const [
    (0.0, 0.0),
    (0.16, 1.0),
    (0.32, 0.1),
    (0.48, 0.9),
    (0.64, 0.1),
    (0.8, 0.8),
    (1.02, 0.0),
    (1.8, 0.0),
  ])
    (
      t,
      {
        'chest': (1.5 * n, 0, 0),
        'neck': (3 * n, 0, 0),
        'head': (8 * n, 0, 0),
        'upperArmL': (0, 0, 6),
        'upperArmR': (0, 0, -6),
      },
    ),
]);

Move _scored(String id, String label, double d, BodyScore s) =>
    humanMove(scoredMove(Move(id, label, d, const [], loop: false), s));

/// The manners moves as played.
final mannerMoves = <Move>[
  _scored('eshaku', 'Bow: eshaku (15°, hands at sides)', 1.75, _eshaku()),
  _scored(
    'eshakuFolded',
    'Bow: eshaku (15°, hands folded)',
    2.4,
    _eshaku(folded: true, at: 0.45),
  ),
  _scored('keirei', 'Bow: keirei (30°, hands at sides)', 3.2, _keirei()),
  _scored(
    'keireiFolded',
    'Bow: keirei (30°, hands folded)',
    3.75,
    _keirei(folded: true, at: 0.45),
  ),
  _scored(
    'saikeirei',
    'Bow: saikeirei (45°, held; hands down the thighs)',
    4.75,
    _saikeirei(),
  ),
  _scored(
    'saikeireiFolded',
    'Bow: saikeirei (45°, held; hands folded)',
    5.4,
    _saikeirei(folded: true, at: 0.5),
  ),
  _scored(
    'seizaBow',
    'Kneeling bow (from seiza, hands on the floor)',
    4.2,
    _seizaBow,
  ),
  _scored('dogeza', 'Dogeza (from seiza, held)', 6.4, _dogeza),
  _scored('shrineBow', 'Shrine: two bows, two claps, one bow', 11.1, _shrine()),
  _scored('gassho', 'Prayer hands (gassho, held)', 4.0, _gassho),
  humanMove(_nodSmall),
  humanMove(_aizuchi),
];
