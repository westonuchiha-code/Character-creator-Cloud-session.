// Everyday life, asleep: a nap on a sofa with the hat (or just the chin)
// down and a look out from under it, nodding off on a seat with the arms
// crossed, turning the head over in bed, snoring with an arm thrown up,
// and tipping over on a sofa, curled up under a blanket.
//
// The eyes are shut while they sleep ([Everyday.asleep]): a game export
// says which face shows when (EXPORTS.md "Everyday moves", `faces`).
part of 'moves_everyday.dart';

const _napLength = 9.0;

/// Napping, half lying on the sofa: the head down on the chest (a hat's
/// brim over the eyes), the hand on the belly; the hand comes up to the
/// brim, lifts it, he looks out from under it one way and the other, and
/// pulls it down again.
final _sofaNap = BodyScore(
  s: {
    'pz': [0, -0.27],
    'py': [0, -0.352],
    'pp': [0, -52, 2.2, -53, 3.6, -50, 6.2, -50, _napLength, -52],
    'pr': [0, -1],
    'lx': [0, 0.03],
    'rx': [0, -0.05],
    'lz': [0, 0.38],
    'rz': [0, 0.34],
    'lp': [0, -24],
    'rp': [0, -20],
    'lyaw': [0, 14],
    'ryaw': [0, 22],
    'lk': [0, 12],
    'rk': [0, 20],
  },
  j: {
    'spine': [
      (0, 14, 0, 1),
      (1.3, 12, 0, 1),
      (2.6, 14, 0, 1),
      (4.0, 16, 0, 0),
      (6.2, 16, 0, 0),
      (_napLength, 14, 0, 1),
    ],
    'chest': [
      (0, 9, 0, 0),
      (1.3, 5, 0, 0),
      (2.6, 9, 0, 0),
      (4.0, 9, -4, 0),
      (5.4, 9, 5, 0),
      (6.8, 9, 0, 0),
      (7.9, 5, 0, 0),
      (_napLength, 9, 0, 0),
    ],
    'neck': [
      (0, 24, 0, 0),
      (3.1, 24, 0, 0),
      (3.9, 6, 0, 0),
      (6.2, 6, 0, 0),
      (7.2, 24, 0, 0),
      (_napLength, 24, 0, 0),
    ],
    'head': [
      (0, 40, 6, 4),
      (1.3, 37, 6, 4),
      (3.0, 40, 6, 3),
      (3.9, 8, -4, 0),
      (4.5, 5, -26, 0),
      (5.1, 6, -24, 0),
      (5.7, 6, 24, 0),
      (6.2, 8, 20, 0),
      (7.2, 43, 6, 4),
      (_napLength, 40, 6, 4),
    ],
    ..._armsPlaced,
  },
);

/// A hand lying on the belly, where the belly is now, the elbow out: laid
/// along its own round, from the side to the middle.
HandGoal _onTummy(HandScene s, double side, {double low = 0.06}) {
  final ahead = s.way('spine', _v(0, 0, 1));
  final left = s.way('spine', _v(1, 0, 0));
  final up = s.way('spine', _v(0, 1, 0));
  Vector3 skin(double x) {
    final c = s.on('spine', _v(side * x, low, 0));
    return s.onTrunk(c + ahead * (0.6 * s.k), -ahead) ??
        c + ahead * (0.11 * s.k);
  }

  final at = skin(0.035);
  var along = skin(-0.03) - skin(0.1);
  if (along.length < 0.02 * s.k) along = left * -side;
  along.normalize();
  final out = (ahead - along * ahead.dot(along))..normalize();
  return HandGoal(
    at,
    palm: -out,
    fingers: along - up * 0.15,
    pole: left * side - up * 0.5 - ahead * 0.25,
    lies: true,
  );
}

/// The left arm fallen beside, the hand palm up on the cushion (its back
/// on it: the palm that much higher).
HandGoal _fallenLeft(HandScene s) {
  final h = s.at('hips');
  return HandGoal(
    _v(h.x + 0.27 * s.k, (_sofaTop + 0.045) * s.k, h.z + 0.08 * s.k),
    palm: _v(0.15, 1, 0),
    fingers: _v(0.25, 0, 1),
    pole: _v(1, -0.2, -0.5),
  );
}

/// The hand from the belly up to the brim and back. The way there goes
/// out before the chest and the chin, not through them.
HandGoal? _napRight(HandScene s) {
  final u = _key(const [(2.4, 0), (3.2, 1), (6.7, 1), (7.7, 0)], s.t);
  final rest = _onTummy(s, -1, low: 0.02);
  if (u <= 0) return rest;
  final brim = _atBrow(s, -1, 1, across: 0.3)!;
  final ahead = s.way('chest', _v(0, 0, 1));
  final g = _blend(rest, brim, u, by: 1);
  return HandGoal(
    g.at + ahead * (math.sin(math.pi * u) * 0.1 * s.k),
    palm: g.palm,
    fingers: g.fingers,
    pole: g.pole,
    reach: 0.98,
    face: u >= 1 ? 'brow' : null,
  );
}

const _nodLength = 8.0;

/// Nodding off, sitting with the arms crossed: the lids go, the head
/// sinks a step at a time, forward and over to one side, the back
/// rounding after it; a start, half up, and it settles back.
final _benchNod = BodyScore(
  s: _seated(
    pp: [0, -5, 2.0, -5, 5.6, 0, 6.3, -7, _nodLength, -5],
    px: [0, 0, 5.4, 0.012, 6.3, 0, _nodLength, 0],
  ),
  j: {
    'spine': [
      (0, 6, 0, 0),
      (2.0, 7, 0, 0),
      (3.6, 11, 0, -2),
      (5.6, 15, 0, -4),
      (6.2, 3, 0, 0),
      (_nodLength, 6, 0, 0),
    ],
    'chest': [
      (0, 4, 0, 0),
      (1.8, 5, 0, -1),
      (3.6, 9, 0, -3),
      (5.6, 13, 0, -5),
      (6.2, 0, 0, 0),
      (_nodLength, 4, 0, 0),
    ],
    'neck': [
      (0, 2, 0, 0),
      (1.6, 5, 0, -1),
      (2.6, 9, 0, -3),
      (4.2, 15, 0, -5),
      (5.6, 20, 0, -7),
      (6.05, -4, 0, 0),
      (6.9, 1, 0, 0),
      (_nodLength, 2, 0, 0),
    ],
    'head': [
      (0, 2, 0, 0),
      (1.0, 6, 0, -1),
      (1.5, 14, 2, -4),
      (2.3, 15, 2, -5),
      (2.8, 23, 3, -8),
      (3.8, 24, 3, -9),
      (4.3, 32, 4, -13),
      (5.6, 34, 4, -14),
      (6.0, -6, -4, 2),
      (6.6, -3, 8, 1),
      (7.2, 1, 0, 0),
      (_nodLength, 2, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Lying in bed as `bedSleep` does, legs and all, with [j]'s back, neck
/// and head.
BodyScore _inBed(
  Map<String, List<(double, double, double, double)>> j, {
  Map<String, List<double>> s = const {},
}) => BodyScore(s: {..._bedSleep.s, ...s}, j: {..._bedSleep.j, ...j});

const _turnLength = 8.0;

/// Asleep on the back, the head rolling over slowly from one side to the
/// other and back, the shoulders going a little with it.
final _bedTurn = _inBed({
  'spine': [
    (0, 2, 0, 0),
    (2.0, 0.5, 0, 0),
    (4.0, 2, 0, 0),
    (6.0, 0.5, 0, 0),
    (_turnLength, 2, 0, 0),
  ],
  'chest': [
    (0, 3, 3, 0),
    (2.0, -1, 3, 0),
    (4.0, 3, -4, 0),
    (6.0, -1, -4, 0),
    (_turnLength, 3, 3, 0),
  ],
  'neck': [
    (0, 8, 5, 0),
    (1.6, 8, 5, 0),
    (3.4, 8, -7, 0),
    (5.6, 8, -7, 0),
    (7.4, 8, 5, 0),
    (_turnLength, 8, 5, 0),
  ],
  'head': [
    (0, 7, 30, 4),
    (1.5, 6, 32, 4),
    (2.5, 10, 0, 0),
    (3.5, 7, -34, -4),
    (5.5, 6, -36, -4),
    (6.5, 10, -2, 0),
    (7.5, 7, 30, 4),
    (_turnLength, 7, 30, 4),
  ],
});

const _snoreLength = 6.4;

/// Snoring on the back, the left arm thrown up beside the head; the
/// other lifts off the belly at the elbow and flops back onto it.
final _bedSnore = _inBed({
  'spine': [
    (0, 3, 0, 0),
    (1.6, -3, 0, 0),
    (3.2, 3, 0, 0),
    (4.8, -3, 0, 0),
    (_snoreLength, 3, 0, 0),
  ],
  'chest': [
    (0, 4, 0, 0),
    (1.6, -5, 0, 0),
    (3.2, 4, 0, 0),
    (4.8, -5, 0, 0),
    (_snoreLength, 4, 0, 0),
  ],
  'neck': [
    (0, 4, 0, 0),
    (1.7, 0, 0, 0),
    (3.3, 4, 0, 0),
    (4.9, 0, 0, 0),
    (_snoreLength, 4, 0, 0),
  ],
  'head': [
    (0, 2, -16, -4),
    (1.8, -6, -16, -4),
    (3.4, 2, -18, -4),
    (5.0, -6, -18, -4),
    (_snoreLength, 2, -16, -4),
  ],
});

/// The left arm thrown up: the elbow on the pillow beside the head, the
/// fore arm standing, its loose fist hanging over the brow.
HandGoal _armUp(HandScene s) {
  final sh = s.at('upperArmL');
  final up = s.way('chest', _v(0, 1, 0)), left = s.way('chest', _v(1, 0, 0));
  return HandGoal(
    sh + up * (0.27 * s.k) + _v(0, 0.2 * s.k, 0),
    palm: left * -1 - _v(0, 0.3, 0),
    fingers: up * 0.7 - left * 0.4 - _v(0, 0.35, 0),
    pole: left + up * 0.5 - _v(0, 0.8, 0),
    reach: 0.98,
    fist: 1,
  );
}

/// The right hand lifted off the belly, the elbow staying down, held a
/// moment, dropped.
HandGoal _snoreRight(HandScene s) {
  final rest = _onTummy(s, -1);
  final u = _key(const [
    (1.7, 0),
    (2.7, 1),
    (3.2, 0.94),
    (3.55, 0),
    (3.7, 0.1),
    (3.9, 0),
  ], s.t);
  if (u <= 0) return rest;
  final ahead = s.way('spine', _v(0, 0, 1));
  final left = s.way('spine', _v(1, 0, 0));
  final up = s.way('spine', _v(0, 1, 0));
  return HandGoal(
    rest.at + (ahead * 0.2 - left * 0.1 + up * 0.02) * (u * s.k),
    palm: rest.palm * (1 - u) + (up * -0.8 - ahead * 0.5) * u,
    fingers: rest.fingers * (1 - 0.6 * u) + (ahead * 0.5 + left * 0.3) * u,
    pole: rest.pole,
    lies: true,
  );
}

const _curlLength = 6.4, _curlSleepLength = 5.0;

/// How the body lies curled up on its left side along the sofa: the hips,
/// the ankles, and how they are turned.
const _curlX = -0.24, _curlY = -0.3, _curlZ = -0.44, _curlRoll = -82.0;

/// Tipping over on the sofa: sitting up with the blanket held to the
/// chest, a nod, another, the back rounds, the body goes over to the
/// left and slides back into the seat; the legs come up after it, one
/// and then the other, and curl in.
const _sofaCurl = BodyScore(
  s: {
    'px': [0, 0, 3.0, 0, 4.2, -0.14, 5.4, _curlX, _curlLength, _curlX],
    'pz': [0, -0.36, 2.6, -0.36, 4.2, -0.42, 5.4, _curlZ, _curlLength, _curlZ],
    'py': [0, -0.352, 3.0, -0.352, 4.2, -0.33, 5.2, _curlY],
    'pp': [0, 2, 1.0, 5, 1.6, 2, 2.8, 8, 4.2, 0, 5.4, 0],
    'pr': [0, 0, 2.6, -2, 3.4, -26, 4.2, -72, 4.6, _curlRoll, 5.4, _curlRoll],
    'lx': [0, 0.07, 3.65, 0.07, 4.6, -0.36, 5.5, -0.62],
    'ly': [0, 0, 3.45, 0, 4.5, 0.36, 5.5, 0.365],
    'lz': [0, 0, 3.65, 0, 4.6, 0.02, 5.5, -0.24],
    'lp': [0, 0, 3.45, 0, 3.9, 18, 4.9, 0],
    'lyaw': [0, 8, 3.65, 8, 5.2, -48],
    'lr': [0, 0, 3.65, 0, 4.8, -84],
    'lk': [0, 4, 3.45, 4, 5.2, 48],
    'rx': [0, -0.07, 3.5, -0.07, 4.2, -0.34, 5.3, -0.44],
    'ry': [0, 0, 3.3, 0, 4.2, 0.44, 5.3, 0.45],
    'rz': [0, 0, 3.5, 0, 4.2, 0.08, 5.3, -0.17],
    'rp': [0, 0, 3.3, 0, 3.7, 18, 4.5, 0],
    'ryaw': [0, 8, 3.5, 8, 5.0, 48],
    'rr': [0, 0, 3.5, 0, 4.5, -84],
    'rk': [0, 4, 3.3, 4, 5.0, -48],
  },
  j: {
    'spine': [
      (0, 6, 0, 0),
      (1.0, 9, 0, 0),
      (1.6, 6, 0, 0),
      (2.8, 14, 0, -4),
      (4.0, 16, 0, -4),
      (5.4, 20, 0, 5),
      (_curlLength, 20, 0, 5),
    ],
    'chest': [
      (0, 4, 0, 0),
      (1.0, 7, 0, 0),
      (1.6, 4, 0, 0),
      (2.8, 11, 0, -4),
      (4.0, 11, 0, 2),
      (5.4, 14, 0, 6),
      (_curlLength, 14, 0, 6),
    ],
    'neck': [
      (0, 4, 0, 0),
      (1.0, 12, 0, 0),
      (1.6, 4, 0, 0),
      (2.8, 16, 0, -4),
      (4.0, 12, 0, 2),
      (5.0, 5, 0, -14),
      (_curlLength, 5, 0, -14),
    ],
    'head': [
      (0, 6, 0, 0),
      (0.9, 26, 0, 0),
      (1.4, 8, 0, 0),
      (2.6, 32, 0, -8),
      (3.4, 26, 0, -6),
      (4.3, 14, 0, 6),
      (5.0, 2, 0, -20),
      (_curlLength, 2, 0, -18),
    ],
    ..._armsPlaced,
  },
);

/// Curled up asleep on the side (loop): the end of [_sofaCurl], breathing.
final _curlSleep = BodyScore(
  s: {
    for (final e in _sofaCurl.s.entries) e.key: [0, e.value.last],
  },
  j: {
    for (final e in _sofaCurl.j.entries)
      e.key: switch (e.key) {
        'spine' || 'chest' => [
          (0, e.value.last.$2, 0, e.value.last.$4),
          (2.1, e.value.last.$2 - 3, 0, e.value.last.$4),
          (_curlSleepLength, e.value.last.$2, 0, e.value.last.$4),
        ],
        _ => [(0, e.value.last.$2, e.value.last.$3, e.value.last.$4)],
      },
  },
);

/// A hand holding the blanket's edge to the chest, under the chin.
HandGoal _blanket(HandScene s, double side) {
  final left = s.way('chest', _v(1, 0, 0));
  final up = s.way('chest', _v(0, 1, 0));
  final ahead = s.way('chest', _v(0, 0, 1));
  final c = s.at('chest') + (left * (side * 0.036) + up * 0.045) * s.k;
  final hit = s.onTrunk(c + ahead * (0.6 * s.k), -ahead);
  return HandGoal(
    (hit ?? c + ahead * (0.12 * s.k)) + ahead * (0.035 * s.k),
    palm: -ahead - left * (side * 0.3),
    fingers: left * -side + up * 0.45,
    pole: left * (side * 0.25) - up,
    fist: 1,
  );
}

const _blanketHeld = [Held('blanket', 'right'), Held('blanket', 'left')];

/// The sleeping moves.
final everydaySleep = <Everyday>[
  Everyday(
    'sofaNap',
    'Nap on a sofa, the hat down, and a look out from under it (loop)',
    _napLength,
    _sofaNap,
    loop: true,
    group: 'townSleep',
    left: _fallenLeft,
    right: _napRight,
    furniture: const [_sofa],
    seatAt: 0,
    asleep: const [(0, 3.7), (6.6, _napLength)],
  ),
  Everyday(
    'benchNodOff',
    'Nod off on a seat, the arms crossed (loop)',
    _nodLength,
    _benchNod,
    loop: true,
    group: 'townSleep',
    left: (s) => _crossed(s, 1),
    right: (s) => _crossed(s, -1),
    furniture: const [_seatBench],
    seatAt: 0,
    asleep: const [(1.2, 5.95), (7.4, _nodLength)],
  ),
  Everyday(
    'bedTurnHead',
    'Asleep in bed, the head turning over (loop)',
    _turnLength,
    _bedTurn,
    loop: true,
    group: 'townSleep',
    left: (s) => _bedSleepHand(s, 1),
    right: (s) => _bedSleepHand(s, -1),
    furniture: const [_bed],
    seatAt: 0,
    asleep: const [(0, _turnLength)],
  ),
  Everyday(
    'bedSnore',
    'Snoring in bed, an arm thrown up (loop)',
    _snoreLength,
    _bedSnore,
    loop: true,
    group: 'townSleep',
    left: _armUp,
    right: _snoreRight,
    furniture: const [_bed],
    seatAt: 0,
    asleep: const [(0, _snoreLength)],
    shapes: const {'L': 'fist'},
  ),
  Everyday(
    'sofaCurlUp',
    'Tip over asleep on a sofa and curl up (once, then held)',
    _curlLength,
    _sofaCurl,
    group: 'townSleep',
    left: (s) => _blanket(s, 1),
    right: (s) => _blanket(s, -1),
    furniture: const [_sofa],
    held: _blanketHeld,
    shapes: const {'L': 'fist', 'R': 'fist'},
    seatAt: _curlLength,
    asleep: const [(0.6, 1.25), (2.1, _curlLength)],
  ),
  Everyday(
    'sofaCurlSleep',
    'Curled up asleep on a sofa (loop)',
    _curlSleepLength,
    _curlSleep,
    loop: true,
    group: 'townSleep',
    left: (s) => _blanket(s, 1),
    right: (s) => _blanket(s, -1),
    furniture: const [_sofa],
    held: _blanketHeld,
    shapes: const {'L': 'fist', 'R': 'fist'},
    seatAt: 0,
    asleep: const [(0, _curlSleepLength)],
  ),
];

/// Whether the eyes are shut in move [id] at [t] seconds (asleep); null
/// for a move nobody sleeps in.
bool? asleepAt(String id, double t) {
  final e = everydayById[id];
  if (e == null || e.asleep.isEmpty) return null;
  return e.asleep.any((s) => t >= s.$1 && t < s.$2 + 1e-6);
}

/// The faces of a move somebody sleeps in: which picture is on from when
/// (seconds).
List<Map<String, Object>> _sleepFaces(Everyday e) {
  final out = <Map<String, Object>>[];
  if (e.asleep.first.$1 > 0) out.add({'at': 0, 'face': 'face_neutral'});
  for (final (from, to) in e.asleep) {
    out.add({'at': from, 'face': 'face_blink'});
    if (to < e.duration) out.add({'at': to, 'face': 'face_neutral'});
  }
  return out;
}
