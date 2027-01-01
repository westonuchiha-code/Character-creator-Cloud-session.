// Everyday life, standing about: townspeople waiting, each in its own
// way. Loops; the weight is on one leg or goes from one to the other,
// and the hands lie on the figure's own body (its hips, its chest, the
// small of its back), whatever its build and clothes.
part of 'moves_everyday.dart';

/// The weight on the left leg ([w] 1) or the right (-1): the hips over
/// that foot and up on its side, the trunk leaning back over it, the
/// other knee easy.
List<double> _over(List<(double, double)> keys, double by) => [
  for (final (t, w) in keys) ...[t, w * by],
];

/// A standing score with the weight as [w] says ((time, side) keys: +1
/// on the left leg, -1 on the right), the free foot a little ahead and
/// turned out.
Map<String, List<double>> _weight(List<(double, double)> w) => {
  'lx': [0, 0.035],
  'rx': [0, -0.035],
  'lz': [0, 0.0],
  'rz': [0, 0.045],
  'lyaw': [0, 6],
  'ryaw': [0, 16],
  'px': _over(w, 0.042),
  'pr': _over(w, 4.5),
};

/// The trunk's answer to [_weight]: the spine leaning back over the
/// standing leg, the head upright.
Map<String, List<(double, double, double, double)>> _weightTrunk(
  List<(double, double)> w, {
  double pitch = 2,
  double chest = 2,
}) => {
  'spine': [for (final (t, v) in w) (t, pitch, 0.0, -3.0 * v)],
  'chest': [for (final (t, v) in w) (t, chest, 0.0, -2.5 * v)],
};

/// The height between the hips and the chest's joints, [up] of the way.
double _trunkY(HandScene s, double up) {
  final h = s.at('hips').y, c = s.at('chest').y;
  return h + (c - h) * up;
}

/// The height between the chest's joint and the shoulders, [up] of the
/// way.
double _chestY(HandScene s, double up) {
  final c = s.at('chest').y;
  final sh = (s.at('upperArmL').y + s.at('upperArmR').y) / 2;
  return c + (sh - c) * up;
}

/// A hand on the hip: its palm on the waist's side, the fingers ahead
/// and down, the elbow out.
HandGoal? _onHip(HandScene s, double side, {double by = 1}) {
  final h = s.at('hips');
  final left = s.way('hips', _v(1, 0, 0));
  final ahead = s.way('hips', _v(0, 0, 1));
  final from =
      Vector3(h.x, _trunkY(s, 0.42), h.z) +
      left * (side * 0.6 * s.k) +
      ahead * (0.02 * s.k);
  final hit =
      s.onTrunk(from, left * -side) ?? from - left * (side * 0.45 * s.k);
  return HandGoal(
    hit,
    palm: left * -side,
    fingers: ahead * 0.85 + _v(0, -0.5, 0),
    pole: left * (side * 0.85) + ahead * -0.5,
    by: by,
  );
}

/// How long the arm on [side] is, shoulder to wrist.
double _armLong(HandScene s, double side) {
  final n = side > 0 ? 'L' : 'R';
  final e = s.at('lowerArm$n');
  return (e - s.at('upperArm$n')).length + (s.at('hand$n') - e).length;
}

/// Half as wide as the head, as near as the face tells its size.
double _headHalf(HandScene s) => 1.6 * (s.eyes - s.lips).length;

/// [to], a place in front of the body, for the hand on [side]; where the
/// arm is too short for the way round a wide body, as far towards it
/// over the front of the body as the arm does reach (so the hand lies on
/// the body, not in it).
Vector3 _roundFront(HandScene s, double side, Vector3 to) {
  final shoulder = s.at(side > 0 ? 'upperArmL' : 'upperArmR');
  // (the wrist reaches: the middle of the palm is half a hand further on)
  final most = 0.93 * _armLong(s, side) + 0.07 * s.k;
  if ((to - shoulder).length <= most) return to;
  final c = s.at('chest');
  final left = s.way('chest', _v(1, 0, 0));
  final ahead = s.way('chest', _v(0, 0, 1));
  final near =
      Vector3(c.x, _trunkY(s, 0.8), c.z) +
      left * ((shoulder - c).dot(left) * 0.55);
  Vector3 at(double u) {
    final p = near + (to - near) * u;
    final hit = s.onTrunk(p + ahead * (0.8 * s.k), -ahead);
    if (hit == null) return p;
    final out = (hit - p).dot(ahead) + 0.02 * s.k;
    return out > 0 ? p + ahead * out : p;
  }

  var a = 0.0, b = 1.0;
  for (var i = 0; i < 12; i++) {
    final m = (a + b) / 2;
    if ((at(m) - shoulder).length <= most) {
      a = m;
    } else {
      b = m;
    }
  }
  return at(a);
}

/// The arms crossed on the chest: the right hand on the left of it,
/// the left hand tucked in on the right under the other arm.
HandGoal? _crossed(HandScene s, double side) {
  final c = s.at('chest');
  final left = s.way('chest', _v(1, 0, 0));
  final ahead = s.way('chest', _v(0, 0, 1));
  // (the right hand goes to her left side, over the left arm)
  final over = side < 0;
  final from =
      Vector3(c.x, _chestY(s, over ? 0.2 : 0.02), c.z) +
      left * (-side * 0.105 * s.k) +
      ahead * (0.6 * s.k);
  final hit = s.onTrunk(from, -ahead) ?? from - ahead * (0.48 * s.k);
  return HandGoal(
    hit + ahead * ((over ? 0.05 : 0.012) * s.k),
    palm: -ahead,
    fingers: left * -side + _v(0, 0.12, 0),
    pole: left * (side * 0.5) + _v(0, -0.85, 0) + ahead * 0.15,
  );
}

/// The hands behind the back, one in the other at the small of it, the
/// backs of the hands to the body.
HandGoal? _behindBack(HandScene s, double side) {
  final h = s.at('hips');
  final left = s.way('hips', _v(1, 0, 0));
  final ahead = s.way('hips', _v(0, 0, 1));
  final from =
      Vector3(h.x, _trunkY(s, 0.22), h.z) +
      left * (side * 0.025 * s.k) -
      ahead * (0.6 * s.k);
  final hit = s.onTrunk(from, ahead) ?? from + ahead * (0.5 * s.k);
  return HandGoal(
    hit - ahead * ((side < 0 ? 0.05 : 0.075) * s.k),
    palm: -ahead,
    fingers: left * -side + _v(0, -0.45, 0),
    pole: left * (side * 0.8) - ahead * 0.5 + _v(0, -0.2, 0),
  );
}

/// The hands one over the other low in front.
HandGoal? _inFront(HandScene s, double side) {
  final h = s.at('hips');
  final left = s.way('hips', _v(1, 0, 0));
  final ahead = s.way('hips', _v(0, 0, 1));
  final from =
      Vector3(h.x, _trunkY(s, 0.02), h.z) +
      left * (side * 0.03 * s.k) +
      ahead * (0.6 * s.k);
  final hit = s.onTrunk(from, -ahead) ?? from - ahead * (0.5 * s.k);
  return HandGoal(
    _roundFront(s, side, hit + ahead * ((side < 0 ? 0.01 : 0.04) * s.k)),
    palm: -ahead,
    fingers: left * -side + _v(0, -0.7, 0),
    pole: left * (side * 0.7) - ahead * 0.5 + _v(0, -0.3, 0),
  );
}

/// A point on the head: [way] from its middle (x to her left, y up, z
/// ahead, in the head's own turn), on its surface as near as the face
/// tells its size.
Vector3 _onHead(HandScene s, Vector3 way) {
  final d = (s.eyes - s.lips).length;
  final ahead = s.way('head', _v(0, 0, 1));
  final up = s.way('head', _v(0, 1, 0));
  final left = s.way('head', _v(1, 0, 0));
  final mid = s.lips + up * d - ahead * (1.35 * d);
  final w = way.normalized();
  return mid + (left * w.x + up * w.y + ahead * w.z) * (1.6 * d);
}

const _l = 1.0, _r = -1.0;

// -------------------------------------------------------------- the moves

/// Standing easy (loop): the weight on the left leg, then over onto the
/// right and back, the arms loose, a look about.
final _standEasy = () {
  const w = [(0.0, _l), (2.8, _l), (4.0, _r), (6.8, _r), (8.0, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.014, 3.4, -0.022, 4.0, -0.014, 7.4, -0.022, 8.0, -0.014],
    },
    j: {
      ..._weightTrunk(w),
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 0, 0, 2),
        (1.4, 2, -16, 2),
        (2.6, 0, -4, 2),
        (4.2, -1, 4, -2),
        (5.6, -3, 20, -2),
        (6.8, 0, 6, -2),
        (8.0, 0, 0, 2),
      ],
    },
  );
}();

/// Arms crossed (loop): the weight on the right leg, leaning back a
/// little, a slow look to one side and a lift of the chin.
final _standArmsCrossed = () {
  const w = [(0.0, _r)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, -0.01],
      'lz': [0, 0.05],
      'py': [0, -0.012],
      'pp': [0, -3],
    },
    j: {
      ..._weightTrunk(w, pitch: -2, chest: 0),
      'chest': [(0, 0, 0, 2.5), (3.0, -2, 0, 2.5), (6.0, 0, 0, 2.5)],
      'neck': [(0, 2, 0, 0)],
      'head': [
        (0, 2, 0, -3),
        (1.5, 2, 0, -3),
        (2.4, 0, 22, -2),
        (3.8, -4, 20, -2),
        (4.8, 2, 0, -3),
        (6.0, 2, 0, -3),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Arms crossed, rocking (loop): the weight thrown from leg to leg in
/// time, the shoulders going with it, the chin up.
final _standCrossedRock = () {
  const w = [(0.0, _l), (0.7, _r), (1.4, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'lx': [0, 0.1],
      'rx': [0, -0.1],
      'rz': [0, 0.0],
      'lyaw': [0, 14],
      'ryaw': [0, 14],
      'py': [
        0, -0.03, 0.35, -0.012, 0.7, -0.03, 1.05, -0.012, 1.4, -0.03, //
      ],
      'px': _over(w, 0.075),
      'pr': _over(w, 6),
      'pp': [0, -3],
    },
    j: {
      'spine': [(0, -3, 0, -7), (0.7, -3, 0, 7), (1.4, -3, 0, -7)],
      'chest': [(0, -3, 11, -7), (0.7, -3, -11, 7), (1.4, -3, 11, -7)],
      'neck': [(0, -2, 0, 0)],
      'head': [
        (0, -4, -7, 11),
        (0.35, -8, 0, 0),
        (0.7, -4, 7, -11),
        (1.05, -8, 0, 0),
        (1.4, -4, -7, 11),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Hands on the hips (loop): the feet apart, the chest up, looking
/// from one side to the other, the weight going a little with the look.
const _standHandsHips = BodyScore(
  s: {
    'lx': [0, 0.07],
    'rx': [0, -0.07],
    'lyaw': [0, 12],
    'ryaw': [0, 12],
    'px': [0, -0.015, 3.0, 0.015, 6.0, -0.015],
    'pr': [0, -1.5, 3.0, 1.5, 6.0, -1.5],
    'py': [0, -0.008],
    'pp': [0, -2],
  },
  j: {
    'spine': [(0, -2, 0, 1), (3.0, -2, 0, -1), (6.0, -2, 0, 1)],
    'chest': [(0, -3, -5, 0), (3.0, -3, 5, 0), (6.0, -3, -5, 0)],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 2, -18, 0),
      (1.6, 2, -20, 0),
      (3.0, -2, 16, 0),
      (4.6, -2, 20, 0),
      (6.0, 2, -18, 0),
    ],
    ..._armsPlaced,
  },
);

/// Hands behind the back (loop): upright, the chest out, rocking a
/// little, a look up and round.
final _standHandsBack = () {
  const w = [(0.0, 0.5), (3.5, -0.5), (7.0, 0.5)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, 0.0],
      'ryaw': [0, 9],
      'lyaw': [0, 9],
      'pz': [0, 0.0, 1.75, 0.012, 3.5, 0.0, 5.25, 0.012, 7.0, 0.0],
      'py': [0, -0.006],
      'pp': [0, -2],
    },
    j: {
      ..._weightTrunk(w, pitch: -3, chest: -4),
      'neck': [(0, -2, 0, 0)],
      'head': [
        (0, -2, 0, 0),
        (1.4, -14, 8, 0),
        (2.8, -12, -10, 0),
        (4.0, 0, -4, 0),
        (5.4, 2, 14, 0),
        (7.0, -2, 0, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Standing about politely (loop): one hand over the other in front, hardly
/// stirring, the eyes going from one thing to the next, a breath.
final _standHandsFront = () {
  const w = [(0.0, -0.55), (4.6, -0.55), (6.0, 0.4), (8.4, 0.4), (9.0, -0.55)];
  return BodyScore(
    s: {
      ..._weight(w),
      'lz': [0, 0.02],
      'ryaw': [0, 14],
      'py': [0, -0.008],
      'pp': [0, -1],
    },
    j: {
      ..._weightTrunk(w, pitch: -1, chest: -1),
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 0, 4, 0),
        (1.0, 0, 5, 0),
        (1.5, -2, -30, 2),
        (2.9, -1, -32, 2),
        (3.4, 2, 10, -2),
        (4.5, 2, 12, -2),
        (5.1, -3, 34, -3),
        (6.4, -3, 32, -3),
        (7.1, 8, 4, 0),
        (8.2, 7, 2, 0),
        (9.0, 0, 4, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Kept waiting (loop): the hands in front, one goes up to the face to set
/// the glasses straight, a look off to each side, down again, a look at the
/// floor, from one foot to the other.
final _standWaitFace = () {
  const w = [(0.0, _r), (2.9, _r), (3.9, _l), (6.2, _l), (7.0, _r)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.012],
    },
    j: {
      ..._weightTrunk(w),
      'neck': [
        (0, 0, 0, 0),
        (0.9, 5, 0, 0),
        (2.1, 2, 0, 0),
        (4.9, 7, 0, 0),
        (6.1, 7, 0, 0),
        (7.0, 0, 0, 0),
      ],
      'head': [
        (0, 0, 0, 0),
        (0.9, 7, -6, -4),
        (1.5, 2, -4, -3),
        (2.2, -3, 26, 2),
        (3.1, -2, 28, 2),
        (3.9, -2, -26, 0),
        (4.5, 0, -24, 0),
        (5.1, 15, 4, 0),
        (6.1, 14, 6, 0),
        (7.0, 0, 0, 0),
      ],
      ..._armsPlaced,
    },
  );
}();

/// The right hand: the finger tips to the rim of the glasses beside the
/// eye, a little push, and down to the other hand again.
HandGoal? _glassesRight(HandScene s) {
  final up = _smooth(_key([(0.2, 0), (0.95, 1), (1.75, 1), (2.6, 0)], s.t));
  final low = _inFront(s, -1);
  if (up <= 0 || low == null) return low;
  final push = _smooth(_key([(1.0, 0), (1.2, 1), (1.45, 0)], s.t));
  final high = s.way('head', _v(0, 1, 0)), left = s.way('head', _v(1, 0, 0));
  final ahead = s.way('head', _v(0, 0, 1));
  final at =
      _onHead(s, _v(-0.62, -0.42, 0.72)) -
      left * (0.012 * s.k) +
      high * (0.012 * push * s.k);
  final there = HandGoal(
    at,
    palm: left * 0.75 - ahead * 0.5,
    fingers: high * 0.9 + left * 0.12 - ahead * 0.05,
    pole: _v(-0.6, -0.8, 0.1),
    face: 'eyes',
  );
  return up >= 1 ? there : _blend(low, there, up);
}

/// Checking a wristwatch (loop): waiting with the weight on the right
/// leg, the left wrist brought up before the chest and looked at, down
/// again, a look off along the street, a breath out.
final _standCheckWatch = () {
  const w = [(0.0, _r)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, -0.01],
      'lz': [0, 0.045],
      'py': [0, -0.012],
    },
    j: {
      ..._weightTrunk(w),
      'chest': [
        (0, 2, 0, 2.5),
        (1.0, 4, 6, 2.5),
        (2.3, 4, 6, 2.5),
        (3.2, 0, -4, 2.5),
        (4.4, 3, 0, 2.5),
        (5.4, 2, 0, 2.5),
      ],
      'neck': [(0, 0, 0, 0), (1.1, 8, 0, 0), (2.3, 8, 0, 0), (3.0, 0, 0, 0)],
      'head': [
        (0, 0, -6, -3),
        (1.1, 20, 12, -2),
        (2.3, 20, 12, -2),
        (3.1, -3, -24, -3),
        (4.3, -3, -22, -3),
        (5.4, 0, -6, -3),
      ],
      ..._armsPlaced,
    },
  );
}();

HandGoal? _watchLeft(HandScene s) {
  final by = _smooth(_key([(0.3, 0), (1.05, 1), (2.35, 1), (3.1, 0)], s.t));
  if (by <= 0) return null;
  final c = s.at('chest');
  final ahead = s.way('chest', _v(0, 0, 1));
  final left = s.way('chest', _v(1, 0, 0));
  return HandGoal(
    Vector3(c.x, _chestY(s, 0.25), c.z) +
        ahead * (0.26 * s.k) -
        left * (0.03 * s.k),
    palm: _v(0, -0.9, -0.4),
    fingers: left * -1 + _v(0, 0.1, 0),
    pole: left * 0.7 + _v(0, -0.7, 0),
    by: by,
  );
}

/// Tapping a foot (loop): the weight on the left leg, a hand on that
/// hip, the right foot out on its heel and tapping, a look away and
/// back, a sigh.
final _standTapFoot = () {
  const w = [(0.0, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'rz': [0, 0.1],
      'ryaw': [0, 22],
      'py': [0, -0.012],
      'rp': [
        0, 0, 0.14, -15, 0.3, 0, 0.44, -15, 0.6, 0, 0.74, -15, 0.9, 0, //
        1.04, -15, 1.2, 0, 2.2, 0, 2.34, -15, 2.5, 0, 2.64, -15, 2.8, 0, //
        4.0, 0,
      ],
    },
    j: {
      ..._weightTrunk(w),
      'chest': [
        (0, 2, 0, -2.5),
        (1.6, 0, 0, -2.5),
        (2.1, 4, 0, -2.5),
        (4.0, 2, 0, -2.5),
      ],
      'neck': [(0, 0, 0, 0)],
      'head': [
        (0, 2, 0, 3),
        (1.3, 2, 0, 3),
        (1.9, -4, 24, 2),
        (2.9, -4, 22, 2),
        (3.5, 2, 0, 3),
        (4.0, 2, 0, 3),
      ],
      ..._armsPlaced,
    },
  );
}();

/// Rocking on the heels (loop): the hands one over the other in front,
/// up onto the toes, back down and onto the heels, the toes off the
/// floor, and again; the eyes wander up.
const _standRockHeels = BodyScore(
  s: {
    'lx': [0, 0.02],
    'rx': [0, -0.02],
    'lyaw': [0, 6],
    'ryaw': [0, 6],
    'lp': [0, 0, 0.9, 13, 1.5, 13, 2.2, 0, 2.9, -9, 3.4, -9, 4.0, 0],
    'rp': [0, 0, 0.9, 13, 1.5, 13, 2.2, 0, 2.9, -9, 3.4, -9, 4.0, 0],
    // (the legs stay straight: the body goes up with the heels)
    'py': [0, 0, 0.9, 0.03, 1.5, 0.03, 2.2, 0, 4.0, 0],
    'pz': [
      0,
      0,
      0.9,
      0.03,
      1.5,
      0.03,
      2.2,
      0,
      2.9,
      -0.035,
      3.4,
      -0.035,
      4.0,
      0,
    ],
    'pp': [0, 0, 0.9, 2, 1.5, 2, 2.2, 0, 2.9, -2, 3.4, -2, 4.0, 0],
  },
  j: {
    'spine': [(0, 0, 0, 0)],
    'chest': [(0, 0, 0, 0), (1.2, -2, 0, 0), (3.1, 2, 0, 0), (4.0, 0, 0, 0)],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (1.2, -10, 10, 0),
      (2.2, -4, 0, 0),
      (3.1, 4, -8, 0),
      (4.0, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// Scratching the head (loop): the weight on the left leg, the right
/// hand up to the back of the head, the head tipped to it, a scratch,
/// the hand down again and a look round, at a loss.
final _standScratchHead = () {
  const w = [(0.0, _l)];
  return BodyScore(
    s: {
      ..._weight(w),
      'py': [0, -0.012],
    },
    j: {
      ..._weightTrunk(w),
      'neck': [(0, 0, 0, 0), (1.0, 6, 0, 0), (2.8, 6, 0, 0), (3.6, 0, 0, 0)],
      'head': [
        (0, 0, 8, 3),
        (1.0, 10, -6, -8),
        (2.8, 10, -6, -8),
        (3.6, -2, 16, 2),
        (4.6, -2, 14, 2),
        (5.4, 0, 8, 3),
      ],
      ..._armsPlaced,
    },
  );
}();

HandGoal? _scratchRight(HandScene s) {
  final by = _smooth(_key([(0.25, 0), (1.05, 1), (2.8, 1), (3.6, 0)], s.t));
  if (by <= 0) return null;
  final rub =
      math.sin(2 * math.pi * (s.t - 1.05) / 0.36) *
      (s.t > 1.05 && s.t < 2.8 ? 1 : 0);
  final up = s.way('head', _v(0, 1, 0));
  final left = s.way('head', _v(1, 0, 0));
  final at = _onHead(s, _v(-0.45, 0.5, -0.75)) + up * (0.018 * rub * s.k);
  final inward = (_onHead(s, _v(0.45, -0.5, 0.75)) - at)..normalize();
  return HandGoal(
    at,
    palm: inward,
    fingers: up * 0.8 + left * 0.6,
    pole: _v(-0.9, -0.1, -0.35),
    by: by,
    reach: 0.98,
    face: 'head',
  );
}

/// A stretch (loop): both arms up over the head and back, up on the
/// toes, the back arched, held, let go with a breath out, the arms
/// dropping, the shoulders rolled, standing loose until the next.
const _standStretch = BodyScore(
  s: {
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 8],
    'ryaw': [0, 8],
    'lp': [0, 0, 1.0, 0, 1.7, 12, 2.9, 12, 3.6, 0, 6.5, 0],
    'rp': [0, 0, 1.0, 0, 1.7, 12, 2.9, 12, 3.6, 0, 6.5, 0],
    'pz': [0, 0, 1.7, 0.035, 2.9, 0.035, 3.6, 0, 6.5, 0],
    // (up on straight legs as the heels leave the floor)
    'py': [
      0, -0.01, 1.0, -0.012, 1.7, 0.022, 2.9, 0.022, 3.6, -0.02, 4.4, //
      -0.01, 6.5, -0.01,
    ],
    'pp': [0, 0, 1.7, -5, 2.9, -6, 3.6, 2, 4.6, 0, 6.5, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (1.7, -7, 0, 0),
      (2.9, -8, 0, 2),
      (3.7, 3, 0, 0),
      (4.8, 0, 0, 0),
      (6.5, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (1.7, -8, 0, 0),
      (2.9, -9, 0, 3),
      (3.7, 4, 0, 0),
      (4.8, 0, 0, 0),
      (6.5, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (1.7, -8, 0, 0),
      (2.9, -8, 0, 0),
      (3.7, 4, 0, 0),
      (6.5, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (1.7, -12, 0, 0),
      (2.9, -12, 0, 4),
      (3.7, 8, 0, 0),
      (4.6, 0, -10, 0),
      (5.4, 0, 10, 0),
      (6.5, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _stretchHand(HandScene s, double side) {
  final by = _smooth(_key([(0.5, 0), (1.3, 1), (3.9, 1), (4.5, 0)], s.t));
  if (by <= 0) return null;
  final up = _smooth(_key([(0.5, 0), (1.7, 1), (2.9, 1), (4.0, 0)], s.t));
  // (let down out to the sides, clear of the body, to where they hang)
  final down = _smooth(_key([(2.9, 0), (4.1, 1)], s.t));
  final sh = (s.at('upperArmL') + s.at('upperArmR')) / 2.0;
  // (up beside the head, however big it is, not through it)
  final beside = math.max(0.1, _headHalf(s) / s.k + 0.05);
  final out = math.sin(math.pi * up) * 0.24 + beside + 0.2 * down;
  return HandGoal(
    sh +
        _v(
              side * out,
              0.1 + 0.42 * up - 0.5 * down,
              0.12 - 0.2 * up - 0.06 * down,
            ) *
            s.k,
    palm: _v(-side * (0.3 + 0.6 * down), 0.9 * (1 - down), 0.2),
    fingers: _v(-side * 0.5 * (1 - down), 0.6 - 1.5 * down, -0.5 * (1 - down)),
    pole: _v(side * 0.9, -0.1, 0.4 - 0.8 * down),
    by: by,
    reach: 0.985,
  );
}

/// The standing-about moves.
final everydayStand = <Everyday>[
  Everyday(
    'standEasy',
    'Stand easy, the weight on one leg (loop)',
    8.0,
    _standEasy,
    loop: true,
    group: 'townStand',
  ),
  Everyday(
    'standArmsCrossed',
    'Stand with the arms crossed (loop)',
    6.0,
    _standArmsCrossed,
    loop: true,
    left: (s) => _crossed(s, 1),
    right: (s) => _crossed(s, -1),
    group: 'townStand',
  ),
  Everyday(
    'standCrossedRock',
    'Arms crossed, rocking from side to side (loop)',
    1.4,
    _standCrossedRock,
    loop: true,
    left: (s) => _crossed(s, 1),
    right: (s) => _crossed(s, -1),
    group: 'townStand',
  ),
  Everyday(
    'standHandsHips',
    'Stand with the hands on the hips (loop)',
    6.0,
    _standHandsHips,
    loop: true,
    left: (s) => _onHip(s, 1),
    right: (s) => _onHip(s, -1),
    group: 'townStand',
  ),
  Everyday(
    'standHandsBack',
    'Stand with the hands behind the back (loop)',
    7.0,
    _standHandsBack,
    loop: true,
    left: (s) => _behindBack(s, 1),
    right: (s) => _behindBack(s, -1),
    group: 'townStand',
  ),
  Everyday(
    'standHandsFront',
    'Stand with the hands in front, looking about (loop)',
    9.0,
    _standHandsFront,
    loop: true,
    left: (s) => _inFront(s, 1),
    right: (s) => _inFront(s, -1),
    group: 'townStand',
  ),
  Everyday(
    'standWaitFace',
    'Wait, setting the glasses straight (loop)',
    7.0,
    _standWaitFace,
    loop: true,
    left: (s) => _inFront(s, 1),
    right: _glassesRight,
    group: 'townStand',
  ),
  Everyday(
    'standCheckWatch',
    'Wait and check a wristwatch (loop)',
    5.4,
    _standCheckWatch,
    loop: true,
    left: _watchLeft,
    group: 'townStand',
  ),
  Everyday(
    'standTapFoot',
    'Wait tapping a foot, a hand on the hip (loop)',
    4.0,
    _standTapFoot,
    loop: true,
    left: (s) => _onHip(s, 1),
    cues: const [
      ('tap', 0.3),
      ('tap', 0.6),
      ('tap', 0.9),
      ('tap', 1.2),
      ('tap', 2.5),
      ('tap', 2.8), //
    ],
    group: 'townStand',
  ),
  Everyday(
    'standRockHeels',
    'Rock on the heels, hands in front (loop)',
    4.0,
    _standRockHeels,
    loop: true,
    left: (s) => _inFront(s, 1),
    right: (s) => _inFront(s, -1),
    group: 'townStand',
  ),
  Everyday(
    'standScratchHead',
    'Scratch the head, at a loss (loop)',
    5.4,
    _standScratchHead,
    loop: true,
    right: _scratchRight,
    group: 'townStand',
  ),
  Everyday(
    'standStretch',
    'Stretch, arms over the head (loop)',
    6.5,
    _standStretch,
    loop: true,
    left: (s) => _stretchHand(s, 1),
    right: (s) => _stretchHand(s, -1),
    group: 'townStand',
  ),
];
