// Everyday life, work: a wrench at a bench, a repair crouched at
// something low, on the back under a vehicle, welding behind a hand
// mask, sweeping with a broom, hammering. Each holds its tool (the
// game's own model on the hand's attach node: a clip's `everyday.held`)
// and says where the work is done (`workAt`) and when a hammer lands or
// a weld sparks (`cues`).
part of 'moves_everyday.dart';

/// A hand closed round a thing whose length runs along [axis] (towards
/// the thumb's side of the fist), its palm facing as near [palm] as
/// that allows, the middle of the grip [at]; [side] +1 the left hand.
HandGoal _grip(
  Vector3 at,
  Vector3 axis,
  Vector3 palm,
  double side, {
  Vector3? pole,
  double by = 1,
  double fist = 1,
  double reach = 0.96,
  String? face,
}) {
  final u = axis.normalized();
  final p = (palm - u * palm.dot(u))..normalize();
  return HandGoal(
    at,
    palm: p,
    fingers: side < 0 ? p.cross(u) : u.cross(p),
    pole: pole,
    by: by,
    fist: fist,
    reach: reach,
    face: face,
  );
}

/// A hand flat on a top at ([x], [top], [z]) (base figure), the fingers
/// ahead and turned in a little.
HandGoal _flatOn(HandScene s, double x, double top, double z, double side) =>
    HandGoal(
      s.base(x, top, z),
      palm: _v(0, -1, 0),
      fingers: _v(-side * 0.3, 0, 0.95),
      pole: _v(side * 0.8, -0.3, -0.5),
    );

// ------------------------------------------------------------- the bench

/// The work bench ahead: its top, its near edge and how deep it is.
const _benchTop = 0.9, _benchEdge = 0.26, _benchDeep = 0.6, _benchWide = 1.3;
const _bench = Furniture(
  'bench',
  0,
  _benchTop,
  _benchEdge + _benchDeep / 2,
  _benchWide,
  _benchDeep,
);

/// Standing at the bench: the feet apart, the left a little ahead, the
/// toes out.
const _atBench = <String, List<double>>{
  'lx': [0, 0.055],
  'rx': [0, -0.06],
  'lz': [0, 0.06],
  'rz': [0, -0.05],
  'lyaw': [0, 6],
  'ryaw': [0, 12],
};

/// The bolt the wrench turns, on the bench.
const _bolt = (-0.05, _benchTop + 0.035, 0.42);

/// A wrench at the bench (loop): the left hand braced on the bench, the
/// right pulls the wrench round towards the body with the weight going
/// back behind it, swings it back out and pulls again.
const _wrenchStand = BodyScore(
  s: {
    ..._atBench,
    'pz': [0, 0.035, 1.25, -0.03, 1.8, 0.035, 3.05, -0.03, 3.6, 0.035],
    'py': [0, -0.02, 1.25, -0.04, 1.8, -0.02, 3.05, -0.04, 3.6, -0.02],
    'px': [0, -0.01, 1.25, 0.02, 1.8, -0.01, 3.05, 0.02, 3.6, -0.01],
    'pp': [0, 9, 1.25, 4, 1.8, 9, 3.05, 4, 3.6, 9],
    'pyaw': [0, 7, 1.25, -7, 1.8, 7, 3.05, -7, 3.6, 7],
  },
  j: {
    'spine': [
      (0, 6, 5, 0),
      (1.25, 4, -8, 0),
      (1.8, 6, 5, 0),
      (3.05, 4, -8, 0),
      (3.6, 6, 5, 0),
    ],
    'chest': [
      (0, 4, 6, 0),
      (1.25, 1, -13, 0),
      (1.8, 4, 6, 0),
      (3.05, 1, -13, 0),
      (3.6, 4, 6, 0),
    ],
    'neck': [(0, 8, 0, 0)],
    'head': [
      (0, 14, -8, 0),
      (1.25, 17, 6, 0),
      (1.8, 14, -8, 0),
      (3.05, 17, 6, 0),
      (3.6, 14, -8, 0),
    ],
    'fistR': [(0, 1, 0, 0)],
    ..._armsPlaced,
  },
);

HandGoal? _wrenchStandRight(HandScene s) {
  final p = s.t % 1.8;
  // The handle's way from the bolt (0: straight at the body, 90: out to
  // its right): pulled round, swung back out a little off the bolt.
  final deg = _key([(0, 108), (1.2, 22), (1.3, 22), (1.8, 108)], p);
  final back = _key([(1.25, 0), (1.5, 1), (1.8, 0)], p);
  final a = deg * math.pi / 180;
  final out = _v(-math.sin(a), 0, -math.cos(a));
  final bolt = s.base(_bolt.$1, _bolt.$2, _bolt.$3);
  return _grip(
    bolt + out * (0.16 * s.k) + _v(0, 0.025 * back * s.k, 0),
    -out,
    _v(0, -1, 0),
    -1,
    pole: _v(-0.8, -0.2, -0.6),
  );
}

/// The nail the hammer drives, on the bench.
const _nail = (-0.12, _benchTop + 0.02, 0.42);

/// When the hammer lands.
const _hammerHits = [0.6, 1.56];

/// Hammering at the bench (loop): the left hand steadies the work, the
/// hammer goes up from the elbow, the wrist cocked, comes down fast and
/// lands; the body drops in behind each blow; two blows a round, the
/// second lighter.
const _hammer = BodyScore(
  s: {
    ..._atBench,
    'pz': [0, 0.03],
    'py': [
      0, -0.02, 0.4, -0.008, 0.6, -0.035, 0.78, -0.02, 1.0, -0.02, 1.38, //
      -0.01, 1.56, -0.032, 1.74, -0.02, 2.0, -0.02,
    ],
    'pp': [
      0, 8, 0.4, 5, 0.6, 11, 0.78, 8, 1.0, 8, 1.38, 6, 1.56, 10.5, //
      1.74, 8, 2.0, 8,
    ],
  },
  j: {
    'spine': [(0, 5, 4, 0)],
    'chest': [
      (0, 5, 8, 0),
      (0.4, -1, 3, 0),
      (0.62, 9, 12, 0),
      (0.8, 5, 8, 0),
      (1.0, 5, 8, 0),
      (1.38, 0, 4, 0),
      (1.58, 8, 11, 0),
      (1.76, 5, 8, 0),
      (2.0, 5, 8, 0),
    ],
    'neck': [(0, 8, 0, 0)],
    'head': [
      (0, 15, 0, 0),
      (0.4, 12, 0, 0),
      (0.64, 18, 0, 0),
      (0.85, 15, 0, 0),
      (1.38, 13, 0, 0),
      (1.6, 17.5, 0, 0),
      (2.0, 15, 0, 0),
    ],
    'fistR': [(0, 1, 0, 0)],
    ..._armsPlaced,
  },
);

HandGoal? _hammerRight(HandScene s) {
  // How far the hammer is raised (0 on the nail, 1 at the top).
  final up = _key([
    (0, 0.14),
    (0.38, 1),
    (0.5, 1),
    (0.6, 0),
    (0.7, 0.14),
    (1.0, 0.14),
    (1.34, 0.8),
    (1.46, 0.8),
    (1.56, 0),
    (1.66, 0.14),
    (2.0, 0.14),
  ], s.t);
  final nail = s.base(_nail.$1, _nail.$2, _nail.$3);
  // The handle's way (to the head): down onto the nail, up and back at
  // the top; the fist a handle's length from the head.
  final way = (_v(0.1, -0.22, 1) * (1 - up) + _v(0.05, 1, 0.25) * up)
    ..normalize();
  final fist =
      nail +
      _v(-0.025, 0.05, -0.2) * (s.k * (1 - up)) +
      _v(-0.09, 0.4, -0.2) * (s.k * up);
  return _grip(fist, way, _v(1, 0, 0), -1, pole: _v(-0.7, -0.5, -0.5));
}

/// The seam the torch welds, along the bench: from, to.
const _seamFrom = (-0.13, _benchTop + 0.03, 0.46);
const _seamTo = (0.05, _benchTop + 0.03, 0.46);
const _weldOn = 0.5, _weldOff = 3.0;

/// Welding at the bench (loop): bent over the work, a hand mask held
/// before the face, the torch drawn slowly along the seam, the body
/// still; then the torch lifted, the mask aside for a look at the weld,
/// and back to the start.
const _weld = BodyScore(
  s: {
    ..._atBench,
    'pz': [0, 0.03],
    'py': [0, -0.04, 3.2, -0.045, 3.7, -0.03, 4.4, -0.04],
    'px': [0, -0.012, 3.0, 0.012, 4.4, -0.012],
    'pp': [0, 12, 3.0, 13, 3.6, 9, 4.4, 12],
  },
  j: {
    'spine': [(0, 7, -3, 0), (3.0, 7, 3, 0), (4.4, 7, -3, 0)],
    'chest': [(0, 5, -3, 0), (3.0, 5, 3, 0), (3.6, 3, 2, 0), (4.4, 5, -3, 0)],
    'neck': [(0, 6, 0, 0)],
    'head': [
      (0, 6, -6, 0),
      (3.0, 6, 5, 0),
      (3.5, 12, 4, 0),
      (3.9, 12, 0, 0),
      (4.4, 6, -6, 0),
    ],
    'fistR': [(0, 1, 0, 0)],
    'fistL': [(0, 1, 0, 0)],
    ..._armsPlaced,
  },
);

HandGoal? _weldRight(HandScene s) {
  final t = s.t;
  final along = _key([(_weldOn, 0), (_weldOff, 1), (3.5, 1), (4.3, 0)], t);
  final lifted = _key([
    (0, 0.5),
    (_weldOn, 0),
    (_weldOff, 0),
    (3.4, 1),
    (3.9, 1),
    (4.4, 0.5),
  ], t);
  // (a small weave across the seam while it burns)
  final weave = t > _weldOn && t < _weldOff
      ? math.sin((t - _weldOn) * 2 * math.pi * 2.4) * 0.006
      : 0.0;
  final tip = s.base(
    _seamFrom.$1 + (_seamTo.$1 - _seamFrom.$1) * along,
    _seamFrom.$2 + 0.012 + 0.07 * lifted,
    _seamFrom.$3 + weave,
  );
  final way = _v(0.3, -0.62, 0.72)..normalize();
  return _grip(
    tip - way * (0.2 * s.k),
    way,
    _v(1, 0, 0),
    -1,
    pole: _v(-0.8, -0.3, -0.4),
  );
}

HandGoal? _weldLeft(HandScene s) {
  // The mask's handle under the chin, the mask before the face; held
  // aside for a look.
  final aside = _key([(_weldOff + 0.1, 0), (3.5, 1), (3.85, 1), (4.3, 0)], s.t);
  final ahead = s.way('head', _v(0, 0, 1));
  final at =
      s.eyes +
      ahead * (0.17 * s.k) +
      _v(0.03, -0.14, 0) * s.k +
      _v(0.2, -0.1, -0.04) * (aside * s.k);
  return _grip(
    at,
    _v(0.25 * aside, 1, 0),
    _v(0, 0, -1),
    1,
    pole: _v(0.8, -0.6, 0.1),
  );
}

// ---------------------------------------------------------------- a broom

/// The broom: how long it is, and how far from its top end the upper
/// (left) and the lower (right) hand hold it; base figure.
const _broomLong = 1.35, _broomUpper = 0.16, _broomLower = 0.42;

/// Where the broom's head is on the floor (x, height, z) and where its
/// top end is (x, z) through the round: a long stroke from the right and
/// far to the left and near, lifted back, a shorter one, back.
const _broomHead = <(double, (double, double, double))>[
  (0, (-0.34, 0.03, 0.66)),
  (1.0, (0.12, 0.03, 0.52)),
  (1.15, (0.14, 0.08, 0.5)),
  (1.5, (-0.28, 0.08, 0.65)),
  (1.6, (-0.3, 0.03, 0.66)),
  (2.2, (0.06, 0.03, 0.56)),
  (2.32, (0.08, 0.08, 0.54)),
  (2.6, (-0.34, 0.03, 0.66)),
];
const _broomTop = <(double, (double, double))>[
  (0, (0.17, 0.27)),
  (1.0, (0.1, 0.17)),
  (1.5, (0.17, 0.26)),
  (2.2, (0.11, 0.18)),
  (2.6, (0.17, 0.27)),
];

/// The broom's top end and the way down its shaft at [t] (base figure).
(Vector3, Vector3) _broomAt(double t) {
  final head = _v(
    _key([for (final (k, p) in _broomHead) (k, p.$1)], t),
    _key([for (final (k, p) in _broomHead) (k, p.$2)], t),
    _key([for (final (k, p) in _broomHead) (k, p.$3)], t),
  );
  final tx = _key([for (final (k, p) in _broomTop) (k, p.$1)], t);
  final tz = _key([for (final (k, p) in _broomTop) (k, p.$2)], t);
  final flat = math.sqrt(
    math.pow(head.x - tx, 2) + math.pow(head.z - tz, 2).toDouble(),
  );
  final top = _v(
    tx,
    head.y + math.sqrt(math.max(0.01, _broomLong * _broomLong - flat * flat)),
    tz,
  );
  return (top, (head - top)..normalize());
}

HandGoal? _sweepHand(HandScene s, double side) {
  final (top, down) = _broomAt(s.t);
  // (the broom goes with the right hand: where that arm is too short
  // for the stroke, the left's place on the shaft comes in with it)
  final at =
      (top + down * (side > 0 ? _broomUpper : _broomLower)) * s.k +
      (side > 0 ? s.pulled : Vector3.zero());
  return _grip(
    at,
    -down,
    _v(-side, 0, 0.15),
    side,
    pole: side > 0 ? _v(0.9, -0.3, -0.3) : _v(-0.8, -0.3, -0.5),
  );
}

/// Sweeping (loop): the broom drawn across the floor ahead from the
/// right to the left, the weight going over with it and the chest
/// turning, lifted back, a shorter stroke, back.
const _sweep = BodyScore(
  s: {
    'lx': [0, 0.07],
    'rx': [0, -0.07],
    'lz': [0, 0.1],
    'rz': [0, -0.06],
    'lyaw': [0, 8],
    'ryaw': [0, 14],
    'px': [0, -0.045, 1.0, 0.04, 1.5, -0.04, 2.2, 0.03, 2.6, -0.045],
    'pz': [0, 0.04, 1.0, 0.0, 1.5, 0.035, 2.2, 0.005, 2.6, 0.04],
    'py': [0, -0.06, 1.0, -0.04, 1.5, -0.055, 2.2, -0.04, 2.6, -0.06],
    'pp': [0, 15, 1.0, 9, 1.5, 14, 2.2, 9, 2.6, 15],
    'pyaw': [0, -6, 1.0, 6, 1.5, -5, 2.2, 5, 2.6, -6],
  },
  j: {
    'spine': [
      (0, 9, -8, 0),
      (1.0, 7, 7, 0),
      (1.5, 9, -7, 0),
      (2.2, 7, 6, 0),
      (2.6, 9, -8, 0),
    ],
    'chest': [
      (0, 6, -12, 0),
      (1.0, 4, 10, 0),
      (1.5, 6, -10, 0),
      (2.2, 4, 9, 0),
      (2.6, 6, -12, 0),
    ],
    'neck': [(0, 6, 0, 0)],
    'head': [
      (0, 12, -12, 0),
      (1.0, 14, 8, 0),
      (1.5, 12, -10, 0),
      (2.2, 14, 7, 0),
      (2.6, 12, -12, 0),
    ],
    'fistR': [(0, 1, 0, 0)],
    'fistL': [(0, 1, 0, 0)],
    ..._armsPlaced,
  },
);

// ------------------------------------------------ something low to repair

/// The thing being repaired, low ahead: its top and middle; and the
/// bolt on its near face.
const _lowThing = Furniture('workpiece', 0, 0.42, 0.62, 0.5, 0.32);
const _lowBolt = (-0.02, 0.33, 0.44);

/// Crouched at a repair (loop): down on the right knee, the left foot
/// flat ahead, bent in over the work; the left hand holds the piece, the
/// right turns a wrench on it in short pulls, the head following.
const _repairCrouch = BodyScore(
  s: {
    'pz': [0, -0.03, 1.1, -0.05, 1.6, -0.03, 2.7, -0.05, 3.2, -0.03],
    'py': [0, -0.3],
    'kf': [0, 1],
    'pp': [0, 17, 1.1, 14, 1.6, 17, 2.7, 14, 3.2, 17],
    'pyaw': [0, 4, 1.1, -3, 1.6, 4, 2.7, -3, 3.2, 4],
    'lx': [0, 0.05],
    'lz': [0, 0.2],
    'lyaw': [0, 8],
    'lk': [0, 10],
    'rx': [0, -0.03],
    'rz': [0, -0.33],
    'rp': [0, 55],
    'rk': [0, 2],
  },
  j: {
    'spine': [
      (0, 14, 3, 0),
      (1.1, 12, -5, 0),
      (1.6, 14, 3, 0),
      (2.7, 12, -5, 0),
      (3.2, 14, 3, 0),
    ],
    'chest': [
      (0, 9, 4, 0),
      (1.1, 7, -8, 0),
      (1.6, 9, 4, 0),
      (2.7, 7, -8, 0),
      (3.2, 9, 4, 0),
    ],
    'neck': [(0, 8, 0, 0)],
    'head': [
      (0, 14, -5, 0),
      (1.1, 16, 4, 0),
      (1.6, 14, -5, 0),
      (2.7, 16, 4, 0),
      (3.2, 14, -5, 0),
    ],
    'fistR': [(0, 1, 0, 0)],
    'fistL': [(0, 0.5, 0, 0)],
    ..._armsPlaced,
  },
);

HandGoal? _repairRight(HandScene s) {
  final p = s.t % 1.6;
  // The handle's way from the bolt, in the plane facing the body (0:
  // straight up, 90: out to its right): pulled down, swung back up.
  final deg = _key([(0, -15), (1.05, 70), (1.15, 70), (1.6, -15)], p);
  final back = _key([(1.1, 0), (1.35, 1), (1.6, 0)], p);
  final a = deg * math.pi / 180;
  final out = _v(-math.sin(a), math.cos(a), 0);
  final bolt = s.base(_lowBolt.$1, _lowBolt.$2, _lowBolt.$3);
  return _grip(
    bolt + out * (0.14 * s.k) + _v(0, 0, -0.02 * back * s.k),
    -out,
    _v(0, -0.2, 1),
    -1,
    pole: _v(-0.9, -0.1, -0.4),
  );
}

HandGoal? _repairLeft(HandScene s) => _grip(
  s.base(0.2, 0.36, 0.5),
  _v(0, 1, 0.15),
  _v(-1, 0, 0.2),
  1,
  fist: 0.5,
  pole: _v(0.9, 0.1, -0.4),
);

// ------------------------------------------------------- under a vehicle

/// On the back under a vehicle ahead: the low board (a creeper) the
/// body lies on, and the vehicle's underside (its `at.y` is how high
/// the underside is over the floor), the hips at the root, the head
/// under the vehicle.
const _creeper = Furniture('creeper', 0, 0.07, 0.2, 0.5, 1.05);
const _carUnder = Furniture('vehicleUnderside', 0, 0.56, 0.78, 1.7, 1.5);
const _underBolt = (0.1, 0.56, 0.42);

/// Lying under a vehicle at work (loop): on the back, the head under
/// it, one knee up and swaying a little, the other leg out; the left
/// hand flat up against the underside, the right turning a wrench
/// there, the head lifted to look.
const _underCar = BodyScore(
  s: {
    'pyaw': [0, 180],
    'pp': [0, -90],
    'py': [0, -0.69],
    'pz': [0, 0],
    // (her left is at -x now) the left knee up, its foot flat
    'lx': [0, -0.2, 2.0, -0.23, 4.0, -0.2],
    'lz': [0, -0.47],
    'lyaw': [0, 180],
    'lk': [0, -180, 2.0, -171, 4.0, -180],
    // the right leg out on its heel
    'rx': [0, 0.17],
    'ry': [0, 0.012],
    'rz': [0, -0.9],
    'rp': [0, -78],
    'ryaw': [0, -180],
    'rk': [0, 180],
  },
  j: {
    'spine': [(0, 1, 0, 0)],
    'chest': [(0, 4, 0, 0), (2.0, 5, 3, 0), (4.0, 4, 0, 0)],
    'neck': [(0, 4, 0, 0)],
    'head': [
      (0, 8, 10, 0),
      (1.0, 10, 14, 0),
      (2.0, 8, 8, 0),
      (3.0, 10, 14, 0),
      (4.0, 8, 10, 0),
    ],
    'fistR': [(0, 1, 0, 0)],
    ..._armsPlaced,
  },
);

HandGoal? _underCarRight(HandScene s) {
  final p = s.t % 2.0;
  final deg = _key([(0, 60), (1.3, -30), (1.45, -30), (2.0, 60)], p);
  final back = _key([(1.4, 0), (1.7, 1), (2.0, 0)], p);
  final a = deg * math.pi / 180;
  // (the handle's way from the bolt, flat under the vehicle)
  final out = _v(math.cos(a), 0, -math.sin(a));
  final bolt = s.base(_underBolt.$1, _underBolt.$2, _underBolt.$3);
  return _grip(
    bolt + out * (0.14 * s.k) - _v(0, (0.035 + 0.02 * back) * s.k, 0),
    -out,
    _v(0, 1, 0),
    -1,
    pole: _v(1, -0.2, -0.6),
    reach: 0.985,
  );
}

HandGoal? _underCarLeft(HandScene s) => HandGoal(
  s.base(-0.15, _carUnder.top, 0.4),
  palm: _v(0, 1, 0),
  fingers: _v(0.25, 0, 1),
  pole: _v(-1, -0.3, -0.5),
  reach: 0.985,
);

/// The work moves.
final everydayWork = <Everyday>[
  Everyday(
    'wrenchStand',
    'Wrench work at a bench (loop; a wrench in the right hand)',
    3.6,
    _wrenchStand,
    loop: true,
    left: (s) => _flatOn(s, 0.2, _benchTop, 0.38, 1),
    right: _wrenchStandRight,
    furniture: const [_bench],
    held: const [Held('wrench', 'right')],
    workAt: _bolt,
    group: 'townWork',
  ),
  Everyday(
    'repairCrouch',
    'Repair something low, on one knee (loop; a wrench)',
    3.2,
    _repairCrouch,
    loop: true,
    left: _repairLeft,
    right: _repairRight,
    furniture: const [_lowThing],
    held: const [Held('wrench', 'right')],
    workAt: _lowBolt,
    group: 'townWork',
  ),
  Everyday(
    'underCarWork',
    'Work under a vehicle, on the back (loop; a wrench)',
    4.0,
    _underCar,
    loop: true,
    left: _underCarLeft,
    right: _underCarRight,
    furniture: const [_creeper, _carUnder],
    held: const [Held('wrench', 'right')],
    seatAt: 0,
    workAt: _underBolt,
    group: 'townWork',
  ),
  Everyday(
    'weld',
    'Weld at a bench (loop; a torch, a hand mask in the left)',
    4.4,
    _weld,
    loop: true,
    left: _weldLeft,
    right: _weldRight,
    furniture: const [_bench],
    held: const [Held('weldingTorch', 'right'), Held('weldingMask', 'left')],
    workAt: ((-0.13 + 0.05) / 2, _benchTop + 0.03, 0.38),
    cues: const [('sparksOn', _weldOn), ('sparksOff', _weldOff)],
    group: 'townWork',
  ),
  Everyday(
    'sweep',
    'Sweep the floor (loop; a broom in both hands)',
    2.6,
    _sweep,
    loop: true,
    left: (s) => _sweepHand(s, 1),
    right: (s) => _sweepHand(s, -1),
    held: const [Held('broom', 'both')],
    group: 'townWork',
  ),
  Everyday(
    'hammer',
    'Hammer at a bench (loop; a hammer in the right hand)',
    2.0,
    _hammer,
    loop: true,
    left: (s) => _flatOn(s, 0.08, _benchTop, 0.44, 1),
    right: _hammerRight,
    furniture: const [_bench],
    held: const [Held('hammer', 'right')],
    workAt: _nail,
    cues: [for (final t in _hammerHits) ('hit', t)],
    group: 'townWork',
  ),
];
