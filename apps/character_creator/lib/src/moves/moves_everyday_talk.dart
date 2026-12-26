// Everyday life, talking and listening: two people facing each other
// at talking distance. Loops that can be cut or cross-faded anywhere;
// the hips and the chest carry the talk, the hands stay on the
// speaker's own side of the space between them.
part of 'moves_everyday.dart';

/// Where the other one's face is: straight ahead at talking distance
/// (base figure metres; the export scales it). Nothing of a talker
/// comes nearer to it than half way.
const _talkAt = (0.0, 1.42, 1.1);

/// A gesture's keys: (time, out to the hand's own side, up from the
/// shoulders, ahead, how much the hand is in it), metres on the base
/// figure in the chest's own turn.
typedef _Gest = (double, double, double, double, double);

HandGoal? _gesture(
  HandScene s,
  double side,
  List<_Gest> keys, {
  double up = 0.75,
  double inward = 0.35,
}) {
  final by = _key([for (final g in keys) (g.$1, g.$5)], s.t);
  if (by <= 0) return null;
  final x = _key([for (final g in keys) (g.$1, g.$2)], s.t);
  final y = _key([for (final g in keys) (g.$1, g.$3)], s.t);
  final z = _key([for (final g in keys) (g.$1, g.$4)], s.t);
  final sh = (s.at('upperArmL') + s.at('upperArmR')) / 2.0;
  final left = s.way('chest', _v(1, 0, 0));
  final ahead = s.way('chest', _v(0, 0, 1));
  return HandGoal(
    sh + (left * (side * x) + _v(0, y, 0) + ahead * z) * s.k,
    palm: left * (-side * inward) + _v(0, up, 0) + ahead * 0.25,
    fingers: ahead * 0.9 + left * (-side * 0.15) + _v(0, 0.25 * (1 - up), 0),
    pole: left * (side * 0.55) + _v(0, -0.8, 0) - ahead * 0.25,
    by: by,
  );
}

/// A hand on the belly.
HandGoal? _onBelly(HandScene s, double side, double by) {
  if (by <= 0) return null;
  final h = s.at('hips');
  final left = s.way('hips', _v(1, 0, 0));
  final ahead = s.way('hips', _v(0, 0, 1));
  final from =
      Vector3(h.x, _trunkY(s, 0.45), h.z) +
      left * (side * 0.02 * s.k) +
      ahead * (0.6 * s.k);
  final hit = s.onTrunk(from, -ahead) ?? from - ahead * (0.48 * s.k);
  return HandGoal(
    hit + ahead * (0.012 * s.k),
    palm: -ahead,
    fingers: left * -side + _v(0, -0.15, 0),
    pole: left * (side * 0.8) + _v(0, -0.5, 0) - ahead * 0.2,
    by: by,
  );
}

/// A hand by the mouth: at the chin ([shield] 0, thinking) or stood
/// beside the lips on the hand's own side, its palm across (1, a
/// whisper kept from the others).
HandGoal? _atMouth(HandScene s, double side, double by, {double shield = 0}) {
  if (by <= 0) return null;
  final d = (s.eyes - s.lips).length;
  final ahead = s.way('head', _v(0, 0, 1));
  final up = s.way('head', _v(0, 1, 0));
  final left = s.way('head', _v(1, 0, 0));
  final chin =
      s.lips -
      up * (0.3 * d + 0.06 * s.k) +
      ahead * (0.12 * d) +
      left * (side * 0.2 * d);
  final beside =
      s.lips +
      left * (side * 1.25 * d) +
      ahead * (0.15 * d) -
      up * (0.1 * d + 0.04 * s.k);
  return HandGoal(
    chin + (beside - chin) * shield,
    palm:
        (left * -side) * (0.3 + 0.7 * shield) -
        ahead * (1 - shield) +
        _v(0, 0.1, 0),
    fingers:
        up * (0.75 + 0.2 * shield) +
        left * (-side * 0.5 * (1 - shield)) +
        ahead * (0.35 * shield),
    pole: left * (side * 0.35) + _v(0, -0.9, 0) + ahead * 0.1,
    by: by,
    face: shield > 0.5 ? 'mouth' : 'chin',
  );
}

// ---------------------------------------------------------------- scores

/// Calm talk (loop): the weight on the left leg, the right hand turning
/// over low before the belly with the words, a nod, a tilt, the weight
/// over onto the other leg half way and the left hand taking over.
final _talkCalm = () {
  const w = [(0.0, _l), (2.9, _l), (3.8, _r), (7.1, _r), (8.0, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.012],
    },
    j: {
      ..._weightTrunk(w),
      'chest': [
        (0, 2, 0, -2.5),
        (0.9, 4, -4, -2.5),
        (1.9, 1, 0, -2.5),
        (2.9, 3, 0, -2.5),
        (3.8, 2, 0, 2.5),
        (4.9, 4, 4, 2.5),
        (5.9, 1, 0, 2.5),
        (7.1, 3, 0, 2.5),
        (8.0, 2, 0, -2.5),
      ],
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 0, 0, 3),
        (0.8, 5, -4, 4),
        (1.5, -2, 0, 2),
        (2.3, 4, 5, 3),
        (3.2, 0, 0, 0),
        (4.0, 0, 0, -3),
        (4.8, 5, 4, -4),
        (5.5, -2, 0, -2),
        (6.3, 4, -5, -3),
        (7.2, 0, 0, 0),
        (8.0, 0, 0, 3),
      ],
      ..._armsPlaced,
    },
  );
}();

const _calmR = <_Gest>[
  (0.0, 0.14, -0.3, 0.22, 0),
  (0.7, 0.16, -0.3, 0.3, 1),
  (1.3, 0.22, -0.34, 0.26, 1),
  (1.9, 0.14, -0.26, 0.32, 1),
  (2.6, 0.2, -0.32, 0.27, 1),
  (3.5, 0.16, -0.4, 0.2, 0),
  (8.0, 0.14, -0.3, 0.22, 0),
];
const _calmL = <_Gest>[
  (0.0, 0.14, -0.3, 0.22, 0),
  (3.9, 0.14, -0.3, 0.22, 0),
  (4.7, 0.16, -0.3, 0.3, 1),
  (5.3, 0.22, -0.34, 0.26, 1),
  (5.9, 0.14, -0.26, 0.32, 1),
  (6.6, 0.2, -0.32, 0.27, 1),
  (7.5, 0.16, -0.4, 0.2, 0),
  (8.0, 0.14, -0.3, 0.22, 0),
];

/// Excited talk (loop): leaning in, bouncing on the knees, both hands
/// up and wide, thrown open and drawn in again, the head quick.
const _talkExcited = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.05],
    'lyaw': [0, 10],
    'ryaw': [0, 10],
    'py': [
      0, -0.02, 0.4, -0.045, 0.8, -0.015, 1.2, -0.045, 1.6, -0.02, //
      2.2, -0.05, 2.7, -0.01, 3.2, -0.04, 3.6, -0.02,
    ],
    'pz': [0, 0.02, 1.2, 0.04, 2.2, 0.01, 3.6, 0.02],
    'pp': [0, 4, 1.2, 7, 2.4, 2, 3.6, 4],
    'px': [0, -0.012, 1.8, 0.012, 3.6, -0.012],
  },
  j: {
    'spine': [(0, 3, 0, 0), (1.2, 5, 0, 2), (2.4, 0, 0, -2), (3.6, 3, 0, 0)],
    'chest': [
      (0, 2, -5, 0),
      (0.8, 5, 5, 0),
      (1.6, 2, -4, 0),
      (2.5, -3, 4, 0),
      (3.6, 2, -5, 0),
    ],
    'neck': [(0, -3, 0, 0)],
    'head': [
      (0, -4, 0, 0),
      (0.4, 4, -6, 3),
      (0.8, -6, 4, -3),
      (1.2, 3, 0, 4),
      (1.6, -5, -5, 0),
      (2.2, 4, 6, -4),
      (2.7, -8, 0, 0),
      (3.2, 2, -4, 3),
      (3.6, -4, 0, 0),
    ],
    ..._armsPlaced,
  },
);

const _excited = <_Gest>[
  (0.0, 0.2, -0.16, 0.26, 1),
  (0.4, 0.34, -0.06, 0.24, 1),
  (0.8, 0.16, -0.2, 0.3, 1),
  (1.2, 0.3, -0.1, 0.28, 1),
  (1.6, 0.14, -0.14, 0.3, 1),
  (2.2, 0.4, 0.04, 0.16, 1),
  (2.7, 0.36, 0.08, 0.14, 1),
  (3.2, 0.18, -0.2, 0.3, 1),
  (3.6, 0.2, -0.16, 0.26, 1),
];

/// Arguing (loop): a foot forward, the weight thrown onto it with each
/// point made, the right hand chopping down before the chest, the left
/// on the hip, the chin out; then back on the heels with the hand
/// thrown wide: well?
const _talkArgue = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.06],
    'lz': [0, 0.07],
    'rz': [0, -0.05],
    'lyaw': [0, 6],
    'ryaw': [0, 24],
    'rp': [0, 4, 0.5, 10, 1.0, 5, 1.5, 10, 2.1, 6, 3.1, 0, 4.4, 4],
    'pz': [
      0,
      0.02,
      0.5,
      0.055,
      0.9,
      0.03,
      1.5,
      0.06,
      2.1,
      0.035,
      3.1,
      -0.03,
      3.8,
      -0.025,
      4.4,
      0.02,
    ],
    'px': [0, 0.015],
    'py': [
      0,
      -0.02,
      0.5,
      -0.035,
      0.9,
      -0.02,
      1.5,
      -0.038,
      2.1,
      -0.022,
      3.1,
      -0.012,
      4.4,
      -0.02,
    ],
    'pp': [0, 5, 0.5, 10, 0.9, 6, 1.5, 11, 2.1, 7, 3.1, -3, 3.8, -2, 4.4, 5],
    'pyaw': [0, -6],
  },
  j: {
    'spine': [
      (0, 3, 2, 0),
      (0.5, 6, 4, 0),
      (0.9, 3, 2, 0),
      (1.5, 7, 4, 0),
      (2.1, 4, 2, 0),
      (3.1, -3, 0, 0),
      (4.4, 3, 2, 0),
    ],
    'chest': [
      (0, 2, 5, 0),
      (0.5, 5, 9, 0),
      (0.9, 2, 5, 0),
      (1.5, 6, 9, 0),
      (2.1, 3, 5, 0),
      (3.1, -4, 0, 0),
      (4.4, 2, 5, 0),
    ],
    'neck': [
      (0, -6, 0, 0),
      (0.5, -10, 0, 0),
      (0.9, -6, 0, 0),
      (1.5, -11, 0, 0),
      (2.1, -7, 0, 0),
      (3.1, 0, 0, 0),
      (4.4, -6, 0, 0),
    ],
    'head': [
      (0, -4, 0, 0),
      (0.5, -2, 0, 0),
      (0.9, -5, 3, 0),
      (1.5, -2, 0, 0),
      (2.1, -5, -3, 0),
      (2.7, -6, 8, 5),
      (3.1, -8, -8, -4),
      (3.8, -8, 0, 5),
      (4.4, -4, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _argueRight(HandScene s) {
  // (two chops, edge of the hand down; then thrown wide, palm up)
  final wide = _key([(2.2, 0), (3.0, 1), (3.8, 1), (4.4, 0)], s.t);
  final g = _gesture(
    s,
    -1,
    const [
      (0.0, 0.08, -0.08, 0.22, 1),
      (0.3, 0.08, 0.0, 0.22, 1),
      (0.5, 0.08, -0.24, 0.27, 1),
      (1.0, 0.08, -0.04, 0.22, 1),
      (1.3, 0.08, 0.02, 0.2, 1),
      (1.5, 0.08, -0.26, 0.27, 1),
      (2.2, 0.1, -0.22, 0.26, 1),
      (3.0, 0.42, -0.26, 0.14, 1),
      (3.8, 0.4, -0.28, 0.14, 1),
      (4.4, 0.08, -0.08, 0.22, 1),
    ],
    up: 0.15 + 0.75 * wide,
    inward: 1 - 0.8 * wide,
  );
  return g;
}

/// Explaining with the hands (loop): this on one side, that on the
/// other, the two brought together, then laid out wide: the chest
/// turns to each in turn and the eyes go to the hand and back.
final _talkExplain = () {
  const w = [
    (0.0, 0.4),
    (1.5, -0.8),
    (3.0, 0.8),
    (4.6, 0.0),
    (6.4, 0.0),
    (7.2, 0.4),
  ];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, 0.0],
      'ryaw': [0, 10],
      'lyaw': [0, 10],
      'py': [0, -0.014],
      'pp': [0, 2],
    },
    j: {
      ..._weightTrunk(w),
      'chest': [
        (0, 2, 0, 0),
        (1.5, 3, -10, 2),
        (3.0, 3, 10, -2),
        (4.6, 5, 0, 0),
        (5.6, 0, 0, 0),
        (6.4, 0, 0, 0),
        (7.2, 2, 0, 0),
      ],
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 0, 0, 0),
        (1.2, 8, -14, 0),
        (1.9, -2, 0, 0),
        (2.8, 8, 14, 0),
        (3.5, -2, 0, 0),
        (4.6, 6, 0, 0),
        (5.6, -5, 0, 4),
        (6.4, -4, 0, 4),
        (7.2, 0, 0, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

const _explainR = <_Gest>[
  (0.0, 0.14, -0.3, 0.22, 0),
  (0.5, 0.14, -0.3, 0.22, 0),
  (1.4, 0.26, -0.2, 0.3, 1),
  (2.2, 0.24, -0.24, 0.3, 1),
  (3.0, 0.1, -0.24, 0.26, 1),
  (4.5, 0.035, -0.18, 0.3, 1),
  (5.6, 0.36, -0.17, 0.2, 1),
  (6.3, 0.34, -0.19, 0.2, 1),
  (7.2, 0.14, -0.3, 0.22, 0),
];
const _explainL = <_Gest>[
  (0.0, 0.14, -0.3, 0.22, 0),
  (1.9, 0.14, -0.3, 0.22, 0),
  (2.9, 0.26, -0.2, 0.3, 1),
  (3.7, 0.24, -0.24, 0.3, 1),
  (4.5, 0.035, -0.18, 0.3, 1),
  (5.6, 0.36, -0.17, 0.2, 1),
  (6.3, 0.34, -0.19, 0.2, 1),
  (7.2, 0.14, -0.3, 0.22, 0),
];

/// Whispering behind a hand (loop): a look over each shoulder first,
/// then leaning in from the hips, the head turned a little, the right
/// hand stood beside the mouth; a few words, a look to see how it was
/// taken, and upright again.
const _talkWhisper = BodyScore(
  s: {
    'lx': [0, 0.04],
    'rx': [0, -0.04],
    'lz': [0, 0.08],
    'rz': [0, -0.03],
    'lyaw': [0, 4],
    'ryaw': [0, 20],
    'rp': [0, 0, 1.6, 0, 2.4, 8, 4.6, 8, 5.4, 0, 6.4, 0],
    'pz': [0, 0, 1.6, 0, 2.4, 0.01, 4.6, 0.01, 5.4, 0, 6.4, 0],
    'px': [0, 0, 2.4, 0.02, 4.6, 0.02, 5.4, 0, 6.4, 0],
    'py': [0, -0.01, 2.4, -0.035, 4.6, -0.035, 5.4, -0.01, 6.4, -0.01],
    'pp': [0, 0, 1.6, 0, 2.4, 3, 4.6, 3, 5.4, 0, 6.4, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (1.6, 0, 0, 0),
      (2.4, 3, 0, 3),
      (4.6, 3, 0, 3),
      (5.4, 0, 0, 0),
      (6.4, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.6, 0, -8, 0),
      (1.2, 0, 8, 0),
      (1.7, 0, 0, 0),
      (2.4, 4, 6, 3),
      (4.6, 4, 6, 3),
      (5.4, 0, 0, 0),
      (6.4, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (2.4, -10, 0, 0),
      (4.6, -10, 0, 0),
      (5.4, 0, 0, 0),
      (6.4, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.6, 0, -32, 0),
      (1.2, 0, 30, 0),
      (1.7, 0, 0, 0),
      (2.4, -8, 12, 6),
      (3.0, -5, 12, 6),
      (3.5, -9, 12, 6),
      (4.0, -5, 12, 6),
      (4.6, -8, 10, 6),
      (5.4, 0, 0, 0),
      (5.9, 3, 0, -4),
      (6.4, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Listening and nodding (loop): the weight on the right leg, the hands
/// one over the other in front, the head a little to one side, nods
/// one at a time and then two together, the weight over to the other
/// leg between.
final _listenNod = () {
  const w = [(0.0, _r), (3.2, _r), (4.2, _l), (6.8, _l), (7.6, _r)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.012],
      'pp': [0, 2],
    },
    j: {
      ..._weightTrunk(w, pitch: 3, chest: 3),
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 0, 0, -5),
        (0.9, 0, 0, -5),
        (1.15, 10, 0, -5),
        (1.5, 0, 0, -5),
        (2.6, 1, 4, -6),
        (2.85, 9, 4, -6),
        (3.1, 2, 4, -5),
        (3.35, 9, 4, -4),
        (3.7, 0, 0, 0),
        (4.6, 0, 0, 5),
        (5.6, -3, -4, 6),
        (5.85, 8, -4, 6),
        (6.2, 0, 0, 5),
        (7.6, 0, 0, -5),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Doubtful listening (loop): leaning back on the right leg, the left
/// arm across the belly, the right hand at the chin; the head tips to
/// one side, a slow shake, the chin comes up: is that so.
final _listenDoubt = () {
  const w = [(0.0, _r)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, -0.02],
      'lz': [0, 0.05],
      'py': [0, -0.012],
      'pp': [0, -4],
      'pz': [0, -0.015],
    },
    j: {
      ..._weightTrunk(w, pitch: -3, chest: -1),
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 2, 0, 7),
        (1.4, 2, 0, 8),
        (2.0, 3, -9, 5),
        (2.7, 3, 9, 5),
        (3.4, 3, -7, 5),
        (4.0, 2, 0, 6),
        (4.8, -7, 0, -4),
        (5.6, -6, 0, -4),
        (6.4, 2, 0, 7),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Laughing along (loop): the head back and the chest open on the
/// breath in, then the shoulders shaking, folding forward over a hand
/// on the belly, a step of the weight to the side, up again with a
/// last shake.
const _laughAlong = BodyScore(
  s: {
    'lx': [0, 0.04],
    'rx': [0, -0.04],
    'lyaw': [0, 10],
    'ryaw': [0, 10],
    'px': [0, 0, 1.6, 0.025, 3.0, -0.02, 4.2, 0],
    'pr': [0, 0, 1.6, 2, 3.0, -2, 4.2, 0],
    'py': [
      0,
      -0.01,
      0.5,
      -0.004,
      0.9,
      -0.03,
      1.1,
      -0.022,
      1.3,
      -0.034,
      1.5,
      -0.024, //
      1.7,
      -0.036,
      1.9,
      -0.026,
      2.1,
      -0.034,
      2.5,
      -0.02,
      3.4,
      -0.012,
      4.2,
      -0.01,
    ],
    'pz': [0, 0, 0.5, 0.01, 1.3, -0.03, 2.1, -0.03, 3.0, 0, 4.2, 0],
    'pp': [0, 0, 0.5, -5, 1.3, 9, 2.1, 10, 3.0, 2, 4.2, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.5, -6, 0, 0),
      (1.3, 8, 0, 0),
      (2.1, 9, 0, 0),
      (3.0, 0, 0, 0),
      (4.2, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.5, -8, 0, 0),
      (0.9, 4, 0, 0),
      (1.1, 8, 0, 0),
      (1.3, 4, 0, 0),
      (1.5, 9, 0, 0),
      (1.7, 5, 0, 0),
      (1.9, 9, 0, 0),
      (2.1, 6, 0, 0),
      (3.0, -2, 0, 0),
      (3.3, 2, 0, 0),
      (3.6, -1, 0, 0),
      (4.2, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.5, -8, 0, 0),
      (1.3, 4, 0, 0),
      (3.0, -3, 0, 0),
      (4.2, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.5, -16, 0, 0),
      (0.9, -4, 0, 4),
      (1.3, 8, 5, 4),
      (2.1, 10, -4, -3),
      (3.0, -8, 0, 0),
      (3.5, -2, 0, 3),
      (4.2, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// The talking and listening moves.
final everydayTalk = <Everyday>[
  Everyday(
    'talkCalm',
    'Talk calmly (loop)',
    8.0,
    _talkCalm,
    loop: true,
    left: (s) => _gesture(s, 1, _calmL),
    right: (s) => _gesture(s, -1, _calmR),
    workAt: _talkAt,
    group: 'townTalk',
  ),
  Everyday(
    'talkExcited',
    'Talk excitedly (loop)',
    3.6,
    _talkExcited,
    loop: true,
    left: (s) => _gesture(s, 1, _excited, up: 0.5),
    right: (s) => _gesture(s, -1, _excited, up: 0.5),
    workAt: _talkAt,
    group: 'townTalk',
  ),
  Everyday(
    'talkArgue',
    'Argue (loop)',
    4.4,
    _talkArgue,
    loop: true,
    left: (s) => _onHip(s, 1),
    right: _argueRight,
    workAt: _talkAt,
    cues: const [('point', 0.5), ('point', 1.5)],
    group: 'townTalk',
  ),
  Everyday(
    'talkExplain',
    'Explain with the hands (loop)',
    7.2,
    _talkExplain,
    loop: true,
    left: (s) => _gesture(s, 1, _explainL, up: 0.6),
    right: (s) => _gesture(s, -1, _explainR, up: 0.6),
    workAt: _talkAt,
    group: 'townTalk',
  ),
  Everyday(
    'talkWhisper',
    'Whisper behind a hand (loop)',
    6.4,
    _talkWhisper,
    loop: true,
    right: (s) => _atMouth(
      s,
      -1,
      _smooth(_key([(1.6, 0), (2.4, 1), (4.6, 1), (5.4, 0)], s.t)),
      shield: 1,
    ),
    workAt: _talkAt,
    cues: const [('whisperOn', 2.4), ('whisperOff', 4.6)],
    group: 'townTalk',
  ),
  Everyday(
    'listenNod',
    'Listen and nod (loop)',
    7.6,
    _listenNod,
    loop: true,
    left: (s) => _inFront(s, 1),
    right: (s) => _inFront(s, -1),
    workAt: _talkAt,
    group: 'townTalk',
  ),
  Everyday(
    'listenDoubt',
    'Listen, doubtful (loop)',
    6.4,
    _listenDoubt,
    loop: true,
    left: (s) => _onBelly(s, 1, 1),
    right: (s) => _atMouth(s, -1, 1),
    workAt: _talkAt,
    group: 'townTalk',
  ),
  Everyday(
    'laughAlong',
    'Laugh along (loop)',
    4.2,
    _laughAlong,
    loop: true,
    right: (s) => _onBelly(
      s,
      -1,
      _smooth(_key([(0.6, 0), (1.3, 1), (2.3, 1), (3.2, 0)], s.t)),
    ),
    workAt: _talkAt,
    group: 'townTalk',
  ),
];
