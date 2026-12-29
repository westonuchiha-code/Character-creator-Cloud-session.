// Everyday life, sitting and talking: on a bench, or on it at a table.
// Sitting down starts standing with the seat behind, like the stool
// and the sofa, so it joins on to anything that ends standing; every
// seated loop has the same hips and feet, so one cross-fades into
// another.
part of 'moves_everyday.dart';

/// The bench behind (its seat's top, front edge and depth) and the
/// table ahead (its top, near edge and depth); base figure.
const _seatTop = 0.45, _seatFront = -0.14, _seatDeep = 0.4, _seatWide = 1.5;

/// The table is drawn in over the knees, so the fore arms lie on it (its
/// edge clear of the widest belly, see the test); while
/// she sits down or gets up it stands [_tableOut] further off.
const _tableTop = 0.72, _tableEdge = 0.0, _tableDeep = 0.7, _tableWide = 1.2;
const _tableOut = 0.24;
const _seatBench = Furniture(
  'bench',
  0,
  _seatTop,
  _seatFront - _seatDeep / 2,
  _seatWide,
  _seatDeep,
);
const _table = Furniture(
  'table',
  0,
  _tableTop,
  _tableEdge + _tableDeep / 2,
  _tableWide,
  _tableDeep,
  out: _tableOut,
);

/// Seated: where the hips are, and the feet flat under the knees.
const _seatZ = -0.36, _seatY = -0.37;
const _seatFeet = <String, List<double>>{
  'lx': [0, 0.07],
  'rx': [0, -0.07],
  'lyaw': [0, 8],
  'ryaw': [0, 8],
  'lk': [0, 4],
  'rk': [0, 4],
};

const _seatLength = 2.4;

/// Sitting down on a bench: a look back for it, the hips back and the
/// chest forward over the feet, down onto the seat, the weight taken,
/// and upright with the hands on the thighs.
const _benchSit = BodyScore(
  s: {
    ..._seatFeet,
    'pz': [0, 0, 0.5, -0.04, 1.3, -0.33, 1.7, _seatZ, _seatLength, _seatZ],
    'py': [
      0,
      0,
      0.5,
      -0.04,
      1.3,
      _seatY + 0.02,
      1.55,
      _seatY - 0.012,
      1.9,
      _seatY,
      _seatLength,
      _seatY,
    ],
    'pp': [0, 0, 0.5, 14, 1.2, 26, 1.6, 16, 2.1, 3, _seatLength, 4],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.6, 6, 0, 0),
      (1.3, 10, 0, 0),
      (2.1, 2, 0, 0),
      (_seatLength, 2, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (1.3, 6, 0, 0),
      (2.1, 0, 0, 0),
      (_seatLength, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (1.3, -8, 0, 0),
      (2.1, 0, 0, 0),
      (_seatLength, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.3, 8, -30, 0),
      (0.7, 10, -26, 0),
      (1.3, -8, 0, 0),
      (2.1, 0, 0, 0),
      (_seatLength, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// A hand on its own thigh.
HandGoal? _onThigh(HandScene s, double side, double by, {double along = 0.55}) {
  if (by <= 0) return null;
  return HandGoal(
    s.thigh(side > 0 ? 'L' : 'R', along),
    palm: _v(0, -1, 0),
    fingers: _v(-side * 0.35, -0.1, 1),
    pole: _v(side, -0.4, -0.4),
    by: by,
  );
}

/// A hand flat on the table, the fore arm lying on it.
HandGoal? _onTable(
  HandScene s,
  double side,
  double by, {
  double x = 0.13,
  double z = 0.06,
}) {
  if (by <= 0) return null;
  return HandGoal(
    s.base(side * x, _tableTop, _tableEdge + z),
    palm: _v(0, -1, 0),
    fingers: _v(-side * 0.7, 0, 0.7),
    pole: _v(side * 0.9, -0.35, -0.25),
    by: by,
  );
}

Map<String, List<double>> _seated({
  required List<double> pp,
  List<double> px = const [0, 0],
}) => {
  ..._seatFeet,
  'pz': [0, _seatZ],
  'py': [0, _seatY],
  'pp': pp,
  'px': px,
};

/// Seated on the bench (loop): the hands on the thighs, a breath, a
/// look to one side and along the street, a shift of the weight.
final _benchIdle = BodyScore(
  s: _seated(pp: [0, 4, 3.5, 2, 7.0, 4], px: [0, 0, 3.5, 0.012, 7.0, 0]),
  j: {
    'spine': [(0, 2, 0, 0), (3.5, 0, 0, 1), (7.0, 2, 0, 0)],
    'chest': [(0, 0, 0, 0), (2.0, 0, -6, 0), (5.0, 0, 6, 0), (7.0, 0, 0, 0)],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (1.4, 2, -24, 0),
      (2.8, 2, -20, 0),
      (4.2, -4, 18, 0),
      (5.6, -2, 22, 0),
      (7.0, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Talking, seated on the bench (loop): turned a little to the one
/// beside, leaning in on a fore arm, the other hand talking.
final _benchTalk = BodyScore(
  s: _seated(pp: [0, 8, 1.6, 11, 3.2, 7, 4.8, 10, 6.4, 8]),
  j: {
    'spine': [(0, 4, 8, 0), (3.2, 4, 10, 0), (6.4, 4, 8, 0)],
    'chest': [
      (0, 2, 10, 0),
      (1.6, 4, 14, 0),
      (3.2, 2, 10, 0),
      (4.8, 4, 13, 0),
      (6.4, 2, 10, 0),
    ],
    'neck': [(0, -4, 0, 0)],
    'head': [
      (0, -2, 22, 0),
      (0.8, 4, 24, 3),
      (1.6, -3, 20, 0),
      (2.4, 3, 24, -3),
      (3.4, -2, 8, 0),
      (4.4, 4, 22, 3),
      (5.4, -3, 24, 0),
      (6.4, -2, 22, 0),
    ],
    ..._armsPlaced,
  },
);

const _benchTalkR = <_Gest>[
  (0.0, 0.16, -0.17, 0.27, 1),
  (0.8, 0.09, -0.09, 0.32, 1),
  (1.6, 0.2, -0.16, 0.29, 1),
  (2.4, 0.08, -0.07, 0.32, 1),
  (3.4, 0.18, -0.2, 0.25, 1),
  (4.4, 0.09, -0.1, 0.32, 1),
  (5.4, 0.22, -0.13, 0.28, 1),
  (6.4, 0.16, -0.17, 0.27, 1),
];

/// Listening, seated on the bench (loop): leaning forward with the
/// fore arms on the thighs, the head turned to the one talking, nods.
final _benchListen = BodyScore(
  s: _seated(pp: [0, 18, 3.4, 20, 6.8, 18]),
  j: {
    'spine': [(0, 8, 6, 0)],
    'chest': [(0, 6, 8, 0), (3.4, 7, 10, 0), (6.8, 6, 8, 0)],
    'neck': [(0, -14, 0, 0)],
    'head': [
      (0, -8, 22, 0),
      (1.2, -8, 22, 0),
      (1.45, 2, 22, 0),
      (1.8, -8, 22, 0),
      (3.2, -8, 20, 4),
      (3.45, 1, 20, 4),
      (3.7, -7, 20, 4),
      (3.95, 1, 20, 4),
      (4.3, -8, 22, 2),
      (5.6, -10, 6, 0),
      (6.8, -8, 22, 0),
    ],
    ..._armsPlaced,
  },
);

/// Talking at a table (loop): the left fore arm on the table, the
/// right hand talking over it, leaning in and sitting back.
final _tableTalk = BodyScore(
  s: _seated(pp: [0, 10, 1.8, 13, 3.6, 8, 5.4, 12, 7.2, 10]),
  j: {
    'spine': [(0, 5, 0, 0), (3.6, 3, 0, 0), (7.2, 5, 0, 0)],
    'chest': [
      (0, 3, 0, 0),
      (1.8, 5, -4, 0),
      (3.6, 1, 0, 0),
      (5.4, 4, 4, 0),
      (7.2, 3, 0, 0),
    ],
    'neck': [(0, -8, 0, 0)],
    'head': [
      (0, -4, 0, 0),
      (0.9, 3, -4, 3),
      (1.8, -5, 0, 0),
      (2.7, 2, 5, -3),
      (3.6, -6, 0, 0),
      (4.5, 3, 0, 4),
      (5.4, -4, -4, 0),
      (6.3, 2, 0, -3),
      (7.2, -4, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// The right hand talking over the table: (time, out to the right, over
/// its top, past its edge), base figure.
HandGoal _tableTalkRight(HandScene s) {
  double key(double Function((double, double, double, double)) of) => _key([
    for (final g in const [
      (0.0, 0.17, 0.09, 0.1),
      (0.9, 0.22, 0.16, 0.13),
      (1.8, 0.12, 0.1, 0.16),
      (2.7, 0.27, 0.14, 0.11),
      (3.6, 0.17, 0.07, 0.08),
      (4.5, 0.13, 0.19, 0.12),
      (5.4, 0.25, 0.12, 0.14),
      (6.3, 0.14, 0.11, 0.14),
      (7.2, 0.17, 0.09, 0.1),
    ])
      (g.$1, of(g)),
  ], s.t);
  return HandGoal(
    s.base(
      -key((g) => g.$2),
      _tableTop + key((g) => g.$3),
      _tableEdge - 0.04 + key((g) => g.$4),
    ),
    palm: _v(0.35, 0.6, 0.25),
    fingers: _v(0.15, 0.1, 0.9),
    pole: _v(-0.7, -0.7, -0.3),
  );
}

/// Listening at a table (loop): leaning on both fore arms, the hands
/// one over the other on the table, nods, a look down at the hands.
final _tableListen = BodyScore(
  s: _seated(pp: [0, 15, 3.5, 17, 7.0, 15]),
  j: {
    'spine': [(0, 7, 0, 0)],
    'chest': [(0, 5, 0, 0), (3.5, 6, 0, 0), (7.0, 5, 0, 0)],
    'neck': [(0, -12, 0, 0)],
    'head': [
      (0, -8, 0, 4),
      (1.3, -8, 0, 4),
      (1.55, 2, 0, 4),
      (1.9, -8, 0, 4),
      (3.4, -8, 0, -3),
      (3.65, 1, 0, -3),
      (3.9, -7, 0, -3),
      (5.0, 8, -6, 0),
      (6.0, 6, -4, 0),
      (7.0, -8, 0, 4),
    ],
    ..._armsPlaced,
  },
);

/// Laughing hard on a sofa or a bench (loop): thrown back, folding over
/// to slap the thigh, thrown back again to the other side, the other hand
/// on the belly or in the air.
final _benchLaugh = BodyScore(
  s: _seated(
    pp: [0, 6, 0.6, -10, 1.2, -8, 1.9, 16, 2.6, 14, 3.3, -9, 3.9, -7, 4.8, 6],
    px: [0, 0, 0.8, -0.012, 2.2, 0, 3.5, 0.012, 4.8, 0],
  ),
  j: {
    'spine': [
      (0, 6, 0, 0),
      (0.7, -8, 0, -4),
      (1.2, -6, 0, -4),
      (1.9, 14, 0, 0),
      (2.6, 12, 0, 0),
      (3.4, -8, 0, 5),
      (3.9, -6, 0, 5),
      (4.8, 6, 0, 0),
    ],
    'chest': [
      (0, 4, 0, 0),
      for (var i = 1; i < 16; i++)
        (
          i * 0.3,
          (i < 5 || (i > 9 && i < 14) ? -5.0 : 8.0) + (i.isEven ? 3 : -3),
          0,
          0,
        ),
      (4.8, 4, 0, 0),
    ],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 2, 0, 0),
      (0.7, -22, 0, -8),
      (0.95, -14, 6, -8),
      (1.2, -22, 8, -6),
      (1.9, 12, 0, 0),
      (2.2, 4, 10, 0),
      (2.6, 12, 14, 0),
      (3.3, -20, -10, 8),
      (3.6, -12, -14, 8),
      (3.9, -20, -10, 6),
      (4.8, 2, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// The hand that slaps the thigh: up beside it, down, twice over.
HandGoal? _laughSlap(HandScene s) {
  final up = _key(const [
    (0, 0),
    (0.7, 1),
    (1.5, 1),
    (1.8, 0),
    (2.0, 0.6),
    (2.2, 0),
    (2.4, 0.6),
    (2.6, 0),
    (4.8, 0),
  ], s.t);
  final on = _onThigh(s, -1, 1, along: 0.7)!;
  return HandGoal(
    on.at + _v(-0.05 * up, 0.24 * up, 0.02 * up) * s.k,
    palm: on.palm,
    fingers: on.fingers,
    pole: on.pole,
    by: 1,
  );
}

const _laughL = <_Gest>[
  (0.0, 0.16, -0.24, 0.24, 1),
  (0.7, 0.3, -0.08, 0.24, 1),
  (1.2, 0.26, -0.13, 0.26, 1),
  (1.9, 0.14, -0.26, 0.26, 1),
  (2.6, 0.16, -0.24, 0.26, 1),
  (3.3, 0.34, -0.04, 0.2, 1),
  (3.6, 0.3, -0.1, 0.24, 1),
  (3.9, 0.34, -0.05, 0.2, 1),
  (4.8, 0.16, -0.24, 0.24, 1),
];

Everyday _seatMove(
  String id,
  String label,
  double d,
  BodyScore score, {
  bool loop = true,
  HandAim? left,
  HandAim? right,
  bool table = false,
  double? seatAt,
  List<(double, double)> rests = const [(0, 1)],
  (double, double, double)? workAt,
}) => Everyday(
  id,
  label,
  d,
  score,
  loop: loop,
  left: left,
  right: right,
  furniture: table ? const [_seatBench, _table] : const [_seatBench],
  seatAt: seatAt ?? 0,
  rests: rests,
  workAt: workAt,
  group: 'townSeat',
);

/// The hands go onto the thighs as the knees bend, and ride down on them
/// (clear of the seat the hips come down on).
double _sitHands(double t) => _smooth(_key([(0.35, 0), (1.0, 1)], t));

/// The sitting and talking moves.
final everydaySeat = <Everyday>[
  _seatMove(
    'benchSit',
    'Sit down on a bench (once, ends seated; bench behind)',
    _seatLength,
    _benchSit,
    loop: false,
    left: (s) => _onThigh(s, 1, _sitHands(s.t)),
    right: (s) => _onThigh(s, -1, _sitHands(s.t)),
    seatAt: _seatLength,
    rests: const [(1.2, 0), (1.55, 1)],
  ),
  _seatMove(
    'benchIdle',
    'Sit on a bench (loop)',
    7.0,
    _benchIdle,
    left: (s) => _onThigh(s, 1, 1),
    right: (s) => _onThigh(s, -1, 1),
  ),
  _seatMove(
    'benchTalk',
    'Talk, sitting on a bench (loop)',
    6.4,
    _benchTalk,
    left: (s) => _onThigh(s, 1, 1, along: 0.7),
    right: (s) => _gesture(s, -1, _benchTalkR, up: 0.6),
    workAt: (0.55, 0.95, -0.3),
  ),
  _seatMove(
    'benchListen',
    'Listen, sitting on a bench (loop)',
    6.8,
    _benchListen,
    left: (s) => _onThigh(s, 1, 1, along: 0.8),
    right: (s) => _onThigh(s, -1, 1, along: 0.8),
    workAt: (0.55, 0.95, -0.3),
  ),
  _seatMove(
    'benchLaugh',
    'Laugh out loud, sitting on a sofa or a bench (loop)',
    4.8,
    _benchLaugh,
    left: (s) => _gesture(s, 1, _laughL, up: 0.3),
    right: _laughSlap,
  ),
  _seatMove(
    'tableTalk',
    'Talk, sitting at a table (loop)',
    7.2,
    _tableTalk,
    table: true,
    left: (s) => _onTable(s, 1, 1),
    right: _tableTalkRight,
    workAt: (0, 0.95, 2 * _tableEdge + _tableDeep + 0.24),
  ),
  _seatMove(
    'tableListen',
    'Listen, sitting at a table (loop)',
    7.0,
    _tableListen,
    table: true,
    left: (s) => _onTable(s, 1, 1, x: 0.05, z: 0.08),
    right: (s) => _onTable(s, -1, 1, x: 0.03, z: 0.06),
    workAt: (0, 0.95, 2 * _tableEdge + _tableDeep + 0.24),
  ),
  _seatMove(
    'benchUp',
    'Get up from a bench (once)',
    _seatLength,
    _reversed(_benchSit, _seatLength, _seatLength),
    loop: false,
    left: _reversedAim(
      (s) => _onThigh(s, 1, _sitHands(s.t)),
      _seatLength,
      _seatLength,
    ),
    right: _reversedAim(
      (s) => _onThigh(s, -1, _sitHands(s.t)),
      _seatLength,
      _seatLength,
    ),
    seatAt: 0,
    rests: const [(_seatLength - 1.55, 1), (_seatLength - 1.2, 0)],
  ),
];
