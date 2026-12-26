// Everyday life, short scene beats: the small things people do in a
// scene. Each starts with the weight and the head, the arm after; all
// but the loops start and end standing.
part of 'moves_everyday.dart';

/// The hand above the eyes, shading them (a lookout), [across] of the
/// way over the brow from the hand's own side (0) to the other (1).
HandGoal? _atBrow(
  HandScene s,
  double side,
  double by, {
  double across = 0.35,
  bool wipe = false,
}) {
  if (by <= 0) return null;
  final d = (s.eyes - s.lips).length;
  final ahead = s.way('head', _v(0, 0, 1));
  final up = s.way('head', _v(0, 1, 0));
  final left = s.way('head', _v(1, 0, 0));
  final at =
      s.eyes +
      up * ((wipe ? 0.7 : 0.55) * d) +
      ahead * ((wipe ? 0.3 : 0.55) * d) +
      left * (side * (0.9 - 1.5 * across) * d);
  return HandGoal(
    at,
    // (shading: the palm down; wiping: the back of the hand to the brow)
    palm: wipe ? ahead + _v(0, -0.2, 0) : _v(0, -1, 0) - ahead * 0.15,
    fingers: left * -side + up * (wipe ? 0.35 : 0.05) + ahead * 0.1,
    pole: left * (side * 0.75) + _v(0, -0.45, 0) + ahead * 0.5,
    by: by,
    reach: 0.98,
    face: 'brow',
  );
}

/// The right fist held before the lips, its thumb's side to them.
HandGoal? _fistAtLips(HandScene s, double by) {
  if (by <= 0) return null;
  final ahead = s.way('head', _v(0, 0, 1));
  final up = s.way('head', _v(0, 1, 0));
  final left = s.way('head', _v(1, 0, 0));
  return HandGoal(
    s.lips + ahead * (0.055 * s.k) - up * (0.02 * s.k) - left * (0.01 * s.k),
    palm: left,
    fingers: up * 0.8 + left * 0.45,
    pole: left * -0.6 + _v(0, -0.8, 0) + ahead * 0.1,
    by: by,
    fist: 1,
    face: 'mouth',
  );
}

/// The right hand laid on the heart.
HandGoal? _onHeart(HandScene s, double by) {
  if (by <= 0) return null;
  final c = s.at('chest');
  final left = s.way('chest', _v(1, 0, 0));
  final ahead = s.way('chest', _v(0, 0, 1));
  final from =
      Vector3(c.x, _chestY(s, 0.42), c.z) +
      left * (0.045 * s.k) +
      ahead * (0.6 * s.k);
  final hit = s.onTrunk(from, -ahead) ?? from - ahead * (0.48 * s.k);
  return HandGoal(
    hit + ahead * (0.012 * s.k),
    palm: -ahead,
    fingers: left + _v(0, 0.45, 0),
    pole: left * -0.55 + _v(0, -0.8, 0) + ahead * 0.1,
    by: by,
  );
}

/// The arms hugged round the body against the cold: each hand on the
/// other upper arm.
HandGoal? _hugged(HandScene s, double side) {
  final other = s.at(side > 0 ? 'upperArmR' : 'upperArmL');
  final elbow = s.at(side > 0 ? 'lowerArmR' : 'lowerArmL');
  final ahead = s.way('chest', _v(0, 0, 1));
  final left = s.way('chest', _v(1, 0, 0));
  final at = other + (elbow - other) * (side > 0 ? 0.55 : 0.8);
  return HandGoal(
    _roundFront(
      s,
      side,
      at +
          ahead * ((side > 0 ? 0.075 : 0.06) * s.k) +
          left * (side * 0.02 * s.k),
    ),
    palm: -ahead + left * (-side * 0.4),
    fingers: left * -side + _v(0, 0.25, 0),
    pole: left * (side * 0.4) + _v(0, -0.9, 0) + ahead * 0.2,
  );
}

// ---------------------------------------------------------------- scores

/// Pointing the way: the weight onto the left leg and the head round
/// to the left first, the chest after, then the left arm out along the
/// road (to her left and a little ahead), held with a nod, and back.
final _pointWay = () {
  const w = [(0.0, 0.0), (0.5, 1.0), (2.2, 1.0), (3.0, 0.0)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, 0],
      'ryaw': [0, 8],
      'lyaw': [0, 8, 0.4, 8],
      'py': [0, 0, 0.5, -0.012, 2.2, -0.012, 3.0, 0],
    },
    j: {
      'spine': [
        (0, 0, 0, 0),
        (0.7, 0, 10, -3),
        (2.2, 0, 10, -3),
        (3.0, 0, 0, 0),
      ],
      'chest': [
        (0, 0, 0, 0),
        (0.8, 0, 16, -2),
        (2.2, 0, 16, -2),
        (3.0, 0, 0, 0),
      ],
      'neck': [(0, 0, 0, 0), (0.4, 0, 14, 0), (2.2, 0, 14, 0), (2.9, 0, 0, 0)],
      'head': [
        (0, 0, 0, 0),
        (0.4, 0, 30, 0),
        (1.3, 0, 30, 0),
        (1.6, 2, -22, 0),
        (1.85, 9, -22, 0),
        (2.1, 0, -20, 0),
        (2.6, 0, 0, 0),
        (3.0, 0, 0, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

HandGoal? _pointLeft(HandScene s) {
  final by = _smooth(_key([(0.45, 0), (1.1, 1), (2.2, 1), (2.9, 0)], s.t));
  if (by <= 0) return null;
  final sh = s.at('upperArmL');
  final way = _v(0.82, 0.02, 0.57);
  return HandGoal(
    sh + way * (0.62 * s.k),
    palm: _v(0, -1, 0),
    fingers: way,
    pole: _v(0.2, -0.9, -0.3),
    by: by,
    reach: 0.97,
  );
}

/// Beckoning: the chin up and the weight back first, then the right
/// hand out palm up at shoulder height and drawn in from the elbow to
/// beside the face twice, the fingers coming up and back: come here.
const _beckonCome = BodyScore(
  s: {
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 6],
    'ryaw': [0, 6],
    'pz': [
      0,
      0,
      0.5,
      -0.015,
      1.1,
      -0.03,
      1.5,
      -0.015,
      1.9,
      -0.03,
      2.3,
      -0.015,
      3.0,
      0,
    ],
    'pp': [0, 0, 0.5, -2, 2.3, -2, 3.0, 0],
    'px': [0, 0, 0.5, -0.02, 2.3, -0.02, 3.0, 0],
    'pr': [0, 0, 0.5, -2, 2.3, -2, 3.0, 0],
  },
  j: {
    'spine': [(0, 0, 0, 0), (0.5, -2, 0, 2), (2.3, -2, 0, 2), (3.0, 0, 0, 0)],
    'chest': [
      (0, 0, 0, 0),
      (0.6, -2, -6, 0),
      (1.1, -4, -3, 0),
      (1.5, -2, -6, 0),
      (1.9, -4, -3, 0),
      (2.3, -2, -6, 0),
      (3.0, 0, 0, 0),
    ],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (0.35, -8, 0, 0),
      (0.7, -3, 0, -4),
      (1.1, -9, 0, -6),
      (1.5, -3, 0, -4),
      (1.9, -9, 0, -6),
      (2.3, -3, 0, -3),
      (3.0, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _beckonHere(HandScene s) {
  final by = _smooth(_key([(0.25, 0), (0.8, 1), (2.35, 1), (2.95, 0)], s.t));
  if (by <= 0) return null;
  final inn = _key([(0.8, 0), (1.15, 1), (1.5, 0), (1.9, 1), (2.3, 0)], s.t);
  final sh = s.at('upperArmR');
  final left = s.way('chest', _v(1, 0, 0));
  final ahead = s.way('chest', _v(0, 0, 1));
  final head = s.at('head');
  // Out: ahead of the shoulder, clear of the head; in: beside the face.
  final side = math.max(
    (sh - head).dot(left).abs() + 0.03 * s.k,
    _headHalf(s) + 0.07 * s.k,
  );
  final d = (s.eyes - s.lips).length;
  final out = sh + left * (-0.03 * s.k) + ahead * (0.42 * s.k);
  final near =
      Vector3(head.x, math.min(s.lips.y - 0.4 * d, sh.y + 0.2 * s.k), head.z) +
      left * -side +
      ahead * (0.17 * s.k);
  return HandGoal(
    out + (near - out) * inn,
    palm: _v(0, 1 - 0.75 * inn, 0) - ahead * inn + left * 0.15,
    fingers: ahead * (1 - 1.15 * inn) + _v(0, 0.15 + 0.95 * inn, 0),
    pole: left * -0.45 + _v(0, -0.9, 0) - ahead * 0.1,
    by: by,
  );
}

/// A step back in surprise: the head and chest jerk back, the hands
/// fly up before the chest, the right foot catches the weight behind;
/// a stare, then the foot is brought back and the hands come down.
const _surpriseBack = BodyScore(
  s: {
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 6],
    'ryaw': [0, 6, 0.16, 6, 0.38, 22, 1.95, 22, 2.3, 6, 2.6, 6],
    'rz': [0, 0, 0.16, 0, 0.38, -0.3, 1.95, -0.3, 2.3, 0, 2.6, 0],
    'ry': [
      0,
      0,
      0.12,
      0,
      0.27,
      0.06,
      0.42,
      0,
      1.9,
      0,
      2.12,
      0.05,
      2.35,
      0,
      2.6,
      0,
    ],
    'lp': [0, 0, 0.45, -8, 1.9, -8, 2.3, 0, 2.6, 0],
    'pz': [
      0,
      0,
      0.15,
      -0.04,
      0.45,
      -0.2,
      0.7,
      -0.17,
      1.9,
      -0.17,
      2.35,
      0,
      2.6,
      0,
    ],
    'py': [
      0,
      0,
      0.3,
      0.01,
      0.5,
      -0.05,
      0.8,
      -0.03,
      1.9,
      -0.03,
      2.35,
      0,
      2.6,
      0,
    ],
    'pp': [0, 0, 0.2, -7, 0.5, -4, 1.9, -4, 2.35, 0, 2.6, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.2, -8, 0, 0),
      (0.6, -5, 0, 0),
      (1.9, -5, 0, 0),
      (2.4, 0, 0, 0),
      (2.6, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.2, -10, 0, 0),
      (0.6, -6, 0, 0),
      (1.9, -6, 0, 0),
      (2.4, 0, 0, 0),
      (2.6, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.15, -10, 0, 0),
      (0.6, 4, 0, 0),
      (1.9, 4, 0, 0),
      (2.4, 0, 0, 0),
      (2.6, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.12, -12, 0, 0),
      (0.6, 6, 0, 0),
      (1.9, 6, 0, 0),
      (2.4, 0, 0, 0),
      (2.6, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

const _surpriseHands = <_Gest>[
  (0.0, 0.16, -0.36, 0.16, 0),
  (0.1, 0.16, -0.36, 0.16, 0),
  (0.4, 0.24, -0.02, 0.24, 1),
  (0.7, 0.2, -0.08, 0.26, 1),
  (1.8, 0.2, -0.1, 0.26, 1),
  (2.5, 0.16, -0.36, 0.16, 0),
  (2.6, 0.16, -0.36, 0.16, 0),
];

/// Looking up at something huge: the eyes and head go up first, then
/// further, the chest arching after them, the weight back on the heels
/// and a foot set back to keep from falling over; held, mouth open,
/// then down again.
const _lookUpHuge = BodyScore(
  s: {
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 6],
    'ryaw': [0, 6, 0.95, 6, 1.25, 18, 3.75, 18, 4.15, 6, 4.6, 6],
    'rz': [0, 0, 0.95, 0, 1.25, -0.2, 3.75, -0.2, 4.15, 0, 4.6, 0],
    'ry': [
      0,
      0,
      0.9,
      0,
      1.1,
      0.045,
      1.3,
      0,
      3.7,
      0,
      3.95,
      0.045,
      4.2,
      0,
      4.6,
      0,
    ],
    'pz': [0, 0, 0.9, -0.03, 1.4, -0.11, 3.7, -0.11, 4.2, 0, 4.6, 0],
    'py': [0, 0, 1.4, -0.02, 3.7, -0.02, 4.2, 0, 4.6, 0],
    'pp': [0, 0, 0.9, -3, 1.5, -2, 2.6, -3, 3.7, -3, 4.3, 0, 4.6, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.9, -3, 0, 0),
      (1.6, -4, 0, 0),
      (2.6, -5, 0, 0),
      (3.7, -5, 0, 0),
      (4.4, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.9, -4, 0, 0),
      (1.6, -6, 0, 0),
      (2.6, -7, 0, 0),
      (3.7, -7, 0, 0),
      (4.4, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.5, -12, 0, 0),
      (1.6, -18, 0, 0),
      (3.6, -18, 0, 0),
      (4.3, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.45, -18, 0, 0),
      (1.6, -26, 0, 0),
      (2.6, -30, 5, 0),
      (3.2, -30, -5, 0),
      (3.6, -28, 0, 0),
      (4.3, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Where the edge is in [_lookDownEdge]: just before the toes.
const _edgeAt = (0.0, 0.0, 0.2);

/// Looking down over an edge: a careful half step up to it, the hips
/// kept back and the knees bent, the arms out a little for balance,
/// then the head and chest out over the drop; a look, a swallow, and
/// back upright with a step away.
const _lookDownEdge = BodyScore(
  s: {
    'lx': [0, 0.06],
    'rx': [0, -0.06],
    'lyaw': [0, 8],
    'ryaw': [0, 8],
    'lz': [0, 0, 0.35, 0, 0.7, 0.1, 3.65, 0.1, 4.0, 0, 4.6, 0],
    'ly': [
      0,
      0,
      0.3,
      0,
      0.52,
      0.03,
      0.75,
      0,
      3.6,
      0,
      3.82,
      0.03,
      4.05,
      0,
      4.6,
      0,
    ],
    'pz': [0, 0, 0.8, 0.0, 1.6, -0.07, 3.3, -0.07, 4.0, 0, 4.6, 0],
    'py': [0, 0, 0.8, -0.03, 1.6, -0.09, 3.3, -0.09, 4.1, 0, 4.6, 0],
    'pp': [0, 0, 0.8, 4, 1.7, 22, 2.4, 25, 3.2, 22, 4.0, 0, 4.6, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.8, 3, 0, 0),
      (1.7, 10, 0, 0),
      (3.2, 10, 0, 0),
      (4.0, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.8, 2, 0, 0),
      (1.7, 8, 0, 0),
      (2.4, 9, -5, 0),
      (3.2, 8, 4, 0),
      (4.0, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.6, 10, 0, 0),
      (1.7, 14, 0, 0),
      (3.2, 14, 0, 0),
      (3.9, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.5, 16, 0, 0),
      (1.7, 22, 0, 0),
      (2.4, 24, -8, 0),
      (3.0, 24, 8, 0),
      (3.3, 22, 0, 0),
      (3.9, 0, 0, 0),
      (4.6, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

const _edgeHands = <_Gest>[
  (0.0, 0.16, -0.36, 0.16, 0),
  (0.4, 0.16, -0.36, 0.16, 0),
  (1.5, 0.34, -0.34, -0.02, 1),
  (3.3, 0.36, -0.34, -0.04, 1),
  (4.2, 0.16, -0.36, 0.16, 0),
  (4.6, 0.16, -0.36, 0.16, 0),
];

const _kneelLength = 2.0;

/// Down onto one knee to a child's height: the weight onto the left
/// foot, the right foot set back, down until the right knee is on the
/// floor, the body upright, the left fore arm laid on the left knee.
const _kneelToChild = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.04],
    'lyaw': [0, 8],
    'ryaw': [0, 6, 0.25, 6, 0.7, 0, _kneelLength, 0],
    'lz': [0, 0.05],
    'rz': [0, 0, 0.25, 0, 0.7, -0.46, _kneelLength, -0.46],
    'ry': [0, 0, 0.2, 0, 0.45, 0.05, 0.75, 0.0, _kneelLength, 0],
    'rp': [0, 0, 0.2, 0, 0.75, 30, 1.5, 55, _kneelLength, 55],
    'lk': [0, 0, 1.5, 8, _kneelLength, 8],
    'kf': [0, 0, 0.7, 0, 1.5, 1, _kneelLength, 1],
    'py': [0, 0, 0.7, -0.06, 1.5, -0.3, _kneelLength, -0.3],
    'pz': [0, 0, 0.7, -0.1, 1.5, -0.17, _kneelLength, -0.17],
    'pp': [0, 0, 0.8, 12, 1.5, 6, _kneelLength, 5],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.8, 6, 0, 0),
      (1.6, 2, 0, 0),
      (_kneelLength, 2, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.8, 4, 0, 0),
      (1.6, 0, 0, 0),
      (_kneelLength, 0, 0, 0),
    ],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (0.4, 14, 0, 0),
      (1.3, 10, 0, 0),
      (_kneelLength, 4, 0, 4),
    ],
    ..._armsPlaced,
  },
);

/// The left fore arm on the left knee ([by] of the way there).
HandGoal? _onKnee(HandScene s, double by) {
  if (by <= 0) return null;
  return HandGoal(
    // (on the thigh's own top, just behind the knee)
    s.thigh('L', 0.72),
    palm: _v(0, -1, 0),
    fingers: _v(-0.8, -0.2, 0.5),
    pole: _v(0.8, -0.3, -0.5),
    by: by,
  );
}

/// On one knee, talking to a child (loop): small nods, the right hand
/// turning over low before the knee, the head to one side.
const _kneelChildTalk = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.04],
    'lyaw': [0, 8],
    'ryaw': [0, 0],
    'lz': [0, 0.05],
    'rz': [0, -0.46],
    'rp': [0, 55],
    'lk': [0, 8],
    'kf': [0, 1],
    'py': [0, -0.3],
    'pz': [0, -0.17],
    'pp': [0, 5, 2.0, 8, 4.0, 5, 6.0, 5],
  },
  j: {
    'spine': [(0, 2, 0, 0)],
    'chest': [(0, 0, 0, 0), (2.0, 3, -4, 0), (4.0, 0, 0, 0), (6.0, 0, 0, 0)],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 4, 0, 4),
      (1.2, 4, 0, 5),
      (1.45, 12, 0, 5),
      (1.8, 3, 0, 5),
      (3.0, 2, 0, -5),
      (4.4, 4, 0, -4),
      (4.65, 11, 0, -4),
      (5.0, 4, 0, 0),
      (6.0, 4, 0, 4),
    ],
    ..._armsPlaced,
  },
);

const _kneelR = <_Gest>[
  (0.0, 0.14, -0.4, 0.2, 0),
  (1.6, 0.14, -0.4, 0.2, 0),
  (2.3, 0.22, -0.06, 0.34, 1),
  (2.9, 0.32, -0.11, 0.32, 1),
  (3.5, 0.21, -0.04, 0.36, 1),
  (4.6, 0.14, -0.4, 0.2, 0),
  (6.0, 0.14, -0.4, 0.2, 0),
];

/// A hand to the heart: the weight settles, the right hand comes up
/// onto the chest, the head bows over it and the eyes come up again.
final _handToHeart = () {
  const w = [(0.0, 0.0), (0.6, -0.7), (2.6, -0.7), (3.4, 0.0)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, 0],
      'ryaw': [0, 8],
      'lyaw': [0, 8],
      'py': [0, 0, 0.6, -0.012, 2.6, -0.012, 3.4, 0],
    },
    j: {
      'spine': [
        (0, 0, 0, 0),
        (1.3, 5, 0, 2),
        (2.0, 5, 0, 2),
        (2.8, 0, 0, 0),
        (3.4, 0, 0, 0),
      ],
      'chest': [
        (0, 0, 0, 0),
        (0.7, -3, 0, 0),
        (1.4, 4, 0, 0),
        (2.0, 4, 0, 0),
        (2.8, 0, 0, 0),
        (3.4, 0, 0, 0),
      ],
      'neck': [
        (0, 0, 0, 0),
        (1.4, 8, 0, 0),
        (2.0, 8, 0, 0),
        (2.6, 0, 0, 0),
        (3.4, 0, 0, 0),
      ],
      'head': [
        (0, 0, 0, 0),
        (0.6, -3, 0, 0),
        (1.4, 14, 0, 3),
        (2.0, 14, 0, 3),
        (2.6, 0, 0, 0),
        (3.4, 0, 0, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Keeping a lookout (loop): the feet apart, a hand shading the eyes,
/// the whole body turning slowly from one side to the other with the
/// head leading; the hand down for a breath, and again.
const _lookout = BodyScore(
  s: {
    'lx': [0, 0.08],
    'rx': [0, -0.08],
    'lyaw': [0, 14],
    'ryaw': [0, 14],
    'px': [0, -0.025, 3.6, 0.025, 7.0, -0.025, 9.0, -0.025],
    'pr': [0, -2, 3.6, 2, 7.0, -2, 9.0, -2],
    'py': [0, -0.012],
    'pp': [0, 3],
  },
  j: {
    'spine': [(0, 2, -8, 0), (3.6, 2, 8, 0), (7.0, 2, -8, 0), (9.0, 2, -8, 0)],
    'chest': [
      (0, 0, -12, 0),
      (3.6, 0, 12, 0),
      (7.0, 0, -12, 0),
      (9.0, 0, -12, 0),
    ],
    'neck': [(0, -3, 0, 0)],
    'head': [
      (0, -2, -22, 0),
      (1.6, -2, 0, 0),
      (3.2, -2, 26, 0),
      (3.8, -2, 24, 0),
      (5.4, -2, 0, 0),
      (6.8, -2, -24, 0),
      (7.6, 2, -10, 0),
      (8.4, 2, -14, 0),
      (9.0, -2, -22, 0),
    ],
    ..._armsPlaced,
  },
);

/// Shivering with cold (loop): the arms hugged round the body, the
/// shoulders up and the head pulled in, the knees a little bent, a
/// fast small shake all through, stamping from one foot to the other.
final _shiverCold = () {
  List<(double, double, double, double)> shake(double p, double a) => [
    for (var i = 0; i <= 32; i++)
      (
        i * 0.1,
        p,
        0.0,
        i == 0 || i == 32
            ? 0.0
            : (i.isEven ? a : -a) * (0.6 + 0.4 * math.sin(i * 0.6)),
      ),
  ];
  return BodyScore(
    s: {
      'lx': [0, 0.025],
      'rx': [0, -0.025],
      'lyaw': [0, 2],
      'ryaw': [0, 2],
      'lk': [0, -4],
      'rk': [0, -4],
      'py': [0, -0.035, 0.8, -0.045, 1.6, -0.035, 2.4, -0.045, 3.2, -0.035],
      'px': [0, 0.02, 1.6, -0.02, 3.2, 0.02],
      'pp': [0, 6],
      // (a stamp of each foot in turn)
      'ry': [0, 0, 0.3, 0, 0.5, 0.035, 0.7, 0, 3.2, 0],
      'ly': [0, 0, 1.9, 0, 2.1, 0.035, 2.3, 0, 3.2, 0],
    },
    j: {
      'spine': shake(6, 1.2),
      'chest': shake(8, 1.6),
      'neck': [(0, 10, 0, 0)],
      'head': [
        (0, -4, 0, 0),
        (0.8, -2, 6, 3),
        (1.6, -4, 0, 0),
        (2.4, -2, -6, -3),
        (3.2, -4, 0, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Wiping the brow in the heat (loop): standing sagged, the weight on
/// one leg; a breath out, the back of the right hand drawn across the
/// brow and shaken off, the shoulders dropping again.
final _wipeBrow = () {
  const w = [(0.0, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.02, 2.4, -0.026, 5.0, -0.02],
      'pp': [0, 3],
    },
    j: {
      ..._weightTrunk(w, pitch: 5, chest: 5),
      'neck': [
        (0, 6, 0, 0),
        (1.2, -2, 0, 0),
        (2.4, -2, 0, 0),
        (3.2, 6, 0, 0),
        (5.0, 6, 0, 0),
      ],
      'head': [
        (0, 6, 0, 3),
        (0.6, 8, 0, 3),
        (1.2, -8, 0, 2),
        (2.4, -6, 8, 0),
        (3.2, 4, 0, 3),
        (4.2, 8, -6, 3),
        (5.0, 6, 0, 3),
      ],
      ..._armsPlaced,
    },
  );
}();

/// A cough: a breath in, then the fist to the mouth and the chest
/// jerking forward over it twice, the shoulders round; a breath, and
/// upright.
const _cough = BodyScore(
  s: {
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 6],
    'ryaw': [0, 6],
    'py': [
      0,
      0,
      0.5,
      -0.008,
      0.75,
      -0.03,
      0.95,
      -0.02,
      1.2,
      -0.034,
      1.45,
      -0.02,
      2.4,
      0,
    ],
    'pp': [0, 0, 0.4, -3, 0.75, 9, 0.95, 5, 1.2, 11, 1.45, 6, 2.4, 0],
    'pz': [0, 0, 0.75, -0.02, 1.2, -0.025, 2.4, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.4, -3, 0, 0),
      (0.75, 8, 0, 0),
      (0.95, 4, 0, 0),
      (1.2, 10, 0, 0),
      (1.45, 5, 0, 0),
      (2.4, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.4, -5, 0, 0),
      (0.75, 10, 0, 0),
      (0.95, 5, 0, 0),
      (1.2, 12, 0, 0),
      (1.45, 6, 0, 0),
      (2.4, 0, 0, 0),
    ],
    'neck': [(0, 0, 0, 0), (0.75, 8, 0, 0), (1.45, 8, 0, 0), (2.4, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (0.4, -6, 0, 0),
      (0.75, 12, 6, 0),
      (0.95, 6, 6, 0),
      (1.2, 14, 6, 0),
      (1.45, 6, 6, 0),
      (1.9, -3, 0, 0),
      (2.4, 0, 0, 0),
    ],
    'fistR': [
      (0, 0, 0, 0),
      (0.5, 1, 0, 0),
      (1.6, 1, 0, 0),
      (2.2, 0, 0, 0),
      (2.4, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// The scene beats.
final everydayBeats = <Everyday>[
  Everyday(
    'pointWay',
    'Point the way',
    3.0,
    _pointWay,
    left: _pointLeft,
    workAt: (0.82 * 3, 1.4, 0.57 * 3),
    cues: const [('point', 1.1)],
    group: 'townBeats',
  ),
  Everyday(
    'beckonCome',
    'Beckon: come here',
    3.0,
    _beckonCome,
    right: _beckonHere,
    cues: const [('beckon', 1.15), ('beckon', 1.9)],
    group: 'townBeats',
  ),
  Everyday(
    'surpriseBack',
    'Step back in surprise',
    2.6,
    _surpriseBack,
    left: (s) => _gesture(s, 1, _surpriseHands, up: 0.1, inward: -0.1),
    right: (s) => _gesture(s, -1, _surpriseHands, up: 0.1, inward: -0.1),
    group: 'townBeats',
  ),
  Everyday(
    'lookUpHuge',
    'Look up at something huge',
    4.6,
    _lookUpHuge,
    workAt: (0, 6.0, 4.0),
    group: 'townBeats',
  ),
  Everyday(
    'lookDownEdge',
    'Look down over an edge',
    4.6,
    _lookDownEdge,
    left: (s) => _gesture(s, 1, _edgeHands, up: -0.9, inward: 0.1),
    right: (s) => _gesture(s, -1, _edgeHands, up: -0.9, inward: 0.1),
    workAt: _edgeAt,
    group: 'townBeats',
  ),
  Everyday(
    'kneelToChild',
    'Kneel down to a child (ends kneeling)',
    _kneelLength,
    _kneelToChild,
    left: (s) => _onKnee(s, _smooth(_key([(1.1, 0), (1.8, 1)], s.t))),
    workAt: (0, 0.95, 0.75),
    group: 'townBeats',
  ),
  Everyday(
    'kneelChildTalk',
    'On one knee, talk to a child (loop)',
    6.0,
    _kneelChildTalk,
    loop: true,
    left: (s) => _onKnee(s, 1),
    right: (s) => _gesture(s, -1, _kneelR),
    workAt: (0, 0.95, 0.75),
    group: 'townBeats',
  ),
  Everyday(
    'kneelChildUp',
    'Get up from kneeling to a child',
    _kneelLength,
    _reversed(_kneelToChild, _kneelLength, _kneelLength),
    left: _reversedAim(
      (s) => _onKnee(s, _smooth(_key([(1.1, 0), (1.8, 1)], s.t))),
      _kneelLength,
      _kneelLength,
    ),
    workAt: (0, 0.95, 0.75),
    group: 'townBeats',
  ),
  Everyday(
    'handToHeart',
    'A hand to the heart',
    3.4,
    _handToHeart,
    right: (s) => _onHeart(
      s,
      _smooth(_key([(0.5, 0), (1.2, 1), (2.3, 1), (3.1, 0)], s.t)),
    ),
    group: 'townBeats',
  ),
  Everyday(
    'lookout',
    'Keep a lookout, a hand over the eyes (loop)',
    9.0,
    _lookout,
    loop: true,
    right: (s) => _atBrow(
      s,
      -1,
      _smooth(_key([(0, 1), (6.9, 1), (7.6, 0), (8.3, 0), (9.0, 1)], s.t)),
    ),
    group: 'townBeats',
  ),
  Everyday(
    'shiverCold',
    'Shiver with cold (loop)',
    3.2,
    _shiverCold,
    loop: true,
    left: (s) => _hugged(s, 1),
    right: (s) => _hugged(s, -1),
    group: 'townBeats',
  ),
  Everyday(
    'wipeBrow',
    'Wipe the brow in the heat (loop)',
    5.0,
    _wipeBrow,
    loop: true,
    right: (s) => _atBrow(
      s,
      -1,
      _smooth(_key([(0.5, 0), (1.3, 1), (2.3, 1), (3.0, 0)], s.t)),
      across: _key([(1.3, 0.95), (2.3, 0.0)], s.t),
      wipe: true,
    ),
    group: 'townBeats',
  ),
  Everyday(
    'cough',
    'Cough into a fist',
    2.4,
    _cough,
    right: (s) => _fistAtLips(
      s,
      _smooth(_key([(0.25, 0), (0.7, 1), (1.5, 1), (2.2, 0)], s.t)),
    ),
    cues: const [('cough', 0.75), ('cough', 1.2)],
    group: 'townBeats',
  ),
];
