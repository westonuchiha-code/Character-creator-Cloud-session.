// Everyday life, with things: talking on a hand radio, reading a map,
// typing standing at a console, looking through binoculars, carrying a
// box (standing, walking, putting it down, picking it up), petting an
// animal at knee height, throwing with a pull first.
part of 'moves_everyday.dart';

/// Feet a little apart, the toes out.
const _easyFeet = <String, List<double>>{
  'lx': [0, 0.035],
  'rx': [0, -0.035],
  'lyaw': [0, 7],
  'ryaw': [0, 9],
};

// ---------------------------------------------------------------- a radio

const _talkOn = 0.35, _talkOff = 2.3;

/// Talking on a hand radio (loop): it comes up to the mouth, she talks
/// into it with small nods, lowers it a little and listens, the head
/// turned to it, the eyes going round.
const _radioTalk = BodyScore(
  s: {
    ..._easyFeet,
    'px': [0, 0.02, 2.4, 0.024, 4.4, 0.02],
    'py': [0, -0.01],
    'pp': [0, 1],
    'pyaw': [0, -4],
  },
  j: {
    'spine': [(0, 1, 0, -2)],
    'chest': [(0, 1, 4, 0), (2.9, 0, -4, 0), (4.4, 1, 4, 0)],
    'neck': [(0, 3, 0, 0)],
    'head': [
      (0, 6, -8, 0),
      (0.6, 9, -8, 0),
      (0.95, 5, -8, 0),
      (1.3, 9, -9, 0),
      (1.7, 5, -8, 0),
      (2.1, 8, -8, 0),
      (2.9, -3, -22, -8),
      (3.5, -3, -10, -8),
      (3.9, -3, -24, -8),
      (4.4, 6, -8, 0),
    ],
    'fistR': [(0, 0.9, 0, 0)],
    ..._armsPlaced,
  },
);

HandGoal? _radioRight(HandScene s) {
  final away = _key([
    (0, 0.25),
    (0.3, 0),
    (2.3, 0),
    (2.8, 1),
    (3.95, 1),
    (4.4, 0.25),
  ], s.t);
  return _grip(
    s.lips +
        _v(-0.045, -0.055, 0.075) * s.k +
        _v(-0.07, -0.11, 0.03) * (away * s.k),
    _v(0.25, 1, -0.1),
    _v(0.55, 0, -0.85),
    -1,
    fist: 0.9,
    pole: _v(-0.6, -0.8, 0.1),
    face: away == 0 ? 'mouth' : null,
  );
}

// ------------------------------------------------------------------ a map

/// The map: how wide it is held (between the hands).
const _mapWide = 0.4;

/// The map's middle and the way up its sheet.
(Vector3, Vector3) _mapAt(HandScene s) =>
    (s.at('chest') + _v(0, -0.05, 0.3) * s.k, _v(0, 0.72, 0.7)..normalize());

HandGoal? _mapHand(HandScene s, double side) {
  final (mid, up) = _mapAt(s);
  return _grip(
    mid +
        _v(side * _mapWide / 2 * s.k, 0, 0) +
        (side > 0 ? s.pulled : Vector3.zero()),
    up,
    _v(-side, 0, 0),
    side,
    fist: 0.6,
    pole: _v(side * 0.7, -0.7, -0.2),
  );
}

/// Reading a map held open in both hands (loop): the eyes go over it,
/// then up and off to the left at the land, back to the map.
const _mapRead = BodyScore(
  s: {
    ..._easyFeet,
    'px': [0, -0.012, 3.0, 0.012, 6.0, -0.012],
    'py': [0, -0.01],
    'pp': [0, 2],
  },
  j: {
    'spine': [(0, 3, 0, 0)],
    'chest': [
      (0, 4, 0, 0),
      (3.2, 4, 0, 0),
      (4.0, 1, 7, 0),
      (5.0, 1, 7, 0),
      (6.0, 4, 0, 0),
    ],
    'neck': [
      (0, 8, 0, 0),
      (3.3, 8, 0, 0),
      (4.0, 0, 8, 0),
      (5.0, 0, 8, 0),
      (5.8, 8, 0, 0),
    ],
    'head': [
      (0, 18, -7, 0),
      (1.2, 20, 6, 0),
      (2.4, 16, -4, 0),
      (3.3, 18, 3, 0),
      (4.0, -4, 26, 0),
      (5.0, -4, 22, 0),
      (5.8, 18, -5, 0),
      (6.0, 18, -7, 0),
    ],
    'fistL': [(0, 0.6, 0, 0)],
    'fistR': [(0, 0.6, 0, 0)],
    ..._armsPlaced,
  },
);

// ---------------------------------------------------------------- typing

/// The console typed at, standing: the top of its keys, its near edge.
const _keysTop = 1.0, _keysEdge = 0.24, _keysDeep = 0.3, _keysWide = 0.7;
const _console = Furniture(
  'console',
  0,
  _keysTop,
  _keysEdge + _keysDeep / 2,
  _keysWide,
  _keysDeep,
);

HandGoal? _typeHand(HandScene s, double side) {
  // The hand goes down on a key and up, each hand in its own time, and
  // along the keys and back.
  final beat = side > 0 ? 0.31 : 0.27;
  final tap = math.max(
    0.0,
    math.sin(2 * math.pi * (s.t / 2.4) * (2.4 / beat).round()),
  );
  final along = math.sin(2 * math.pi * s.t / 2.4 + (side > 0 ? 0.6 : 2.1));
  return HandGoal(
    s.base(
      side * (0.1 + 0.025 * along),
      _keysTop + 0.022 - 0.014 * tap,
      _keysEdge + 0.15 + 0.015 * along * side,
    ),
    palm: _v(0, -1, 0),
    fingers: _v(-side * 0.22, -0.12, 0.96),
    pole: _v(side * 0.8, -0.5, -0.3),
  );
}

/// Typing standing at a console (loop): the eyes on the screen over the
/// keys, a look down at the hands and back.
const _typeStand = BodyScore(
  s: {
    ..._easyFeet,
    'pz': [0, 0.02],
    'py': [0, -0.01],
    'px': [0, 0.008, 1.2, -0.008, 2.4, 0.008],
    'pp': [0, 4],
  },
  j: {
    'spine': [(0, 3, 0, 0)],
    'chest': [(0, 3, 0, 0)],
    'neck': [(0, 0, 0, 0)],
    'head': [
      (0, -2, 0, 0),
      (1.3, -2, 3, 0),
      (1.6, 16, 0, 0),
      (1.95, 16, 0, 0),
      (2.25, -2, 0, 0),
      (2.4, -2, 0, 0),
    ],
    ..._armsPlaced,
  },
);

// ------------------------------------------------------------ binoculars

HandGoal? _binocularHand(HandScene s, double side) {
  final ahead = s.way('head', _v(0, 0, 1));
  final left = s.way('head', _v(1, 0, 0));
  return _grip(
    s.eyes +
        ahead * (0.1 * s.k) +
        left * (side * 0.065 * s.k) +
        _v(0, -0.012 * s.k, 0),
    -ahead,
    left * -side,
    side,
    fist: 0.6,
    pole: _v(side * 0.75, -0.65, 0.05),
    face: 'eyes',
  );
}

/// Looking through binoculars (loop): held to the eyes in both hands,
/// the elbows out, the body turning slowly from the right to the left
/// and back, stopping on something.
const _binoculars = BodyScore(
  s: {
    ..._easyFeet,
    'py': [0, -0.008],
    'pp': [0, -2],
    'pyaw': [0, -5, 2.2, 5, 3.2, 5, 5.0, -5],
    'lk': [0, 5, 2.2, -5, 3.2, -5, 5.0, 5],
    'rk': [0, 5, 2.2, -5, 3.2, -5, 5.0, 5],
  },
  j: {
    'spine': [
      (0, -2, -5, 0),
      (2.2, -2, 5, 0),
      (3.2, -2, 5, 0),
      (5.0, -2, -5, 0),
    ],
    'chest': [
      (0, -2, -8, 0),
      (2.2, -2, 8, 0),
      (3.2, -2, 9, 0),
      (5.0, -2, -8, 0),
    ],
    'neck': [(0, -2, 0, 0)],
    'head': [
      (0, -3, -4, 0),
      (2.2, -3, 4, 0),
      (3.2, -5, 5, 0),
      (5.0, -3, -4, 0),
    ],
    'fistL': [(0, 0.6, 0, 0)],
    'fistR': [(0, 0.6, 0, 0)],
    ..._armsPlaced,
  },
);

// ------------------------------------------------------------------ a box

/// The box carried: wide (between the hands), tall, deep; base figure.
const _boxSize = (0.4, 0.3, 0.3);

/// Where it stands on the floor when it is put down (its base's middle).
const _boxOn = (0.0, 0.0, 0.4);

/// The box's middle as it is carried: before the belly.
Vector3 _boxCarried(HandScene s) =>
    s.at('chest') +
    s.way('hips', _v(0, 0, 1)) * (0.27 * s.k) +
    _v(0, -0.14 * s.k, 0);

/// A hand on a side of the box whose middle is [mid], a little under
/// its middle, the fingers ahead and down.
HandGoal _boxHand(
  HandScene s,
  Vector3 mid,
  double side, {
  double by = 1,
  double high = 0,
  double? wide,
}) {
  final left = s.way('hips', _v(1, 0, 0));
  final ahead = s.way('hips', _v(0, 0, 1));
  return HandGoal(
    mid +
        left * (side * (wide ?? _boxSize.$1) / 2 * s.k) +
        _v(0, (-0.05 + high) * s.k, 0) +
        (side > 0 ? s.pulled : Vector3.zero()),
    palm: left * -side,
    fingers: ahead * 0.9 + _v(0, -0.42, 0),
    pole: _v(side * 0.7, -0.5, -0.5),
    by: by,
  );
}

/// Standing with a box in the arms (loop): leaning back a little
/// against its weight, the knees easy, the weight going from foot to
/// foot, a hitch to get a better hold.
const _boxIdle = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.05],
    'lyaw': [0, 8],
    'ryaw': [0, 10],
    'px': [0, -0.015, 2.0, 0.015, 4.0, -0.015],
    'py': [
      0,
      -0.03,
      2.9,
      -0.03,
      3.1,
      -0.05,
      3.3,
      -0.022,
      3.6,
      -0.03,
      4.0,
      -0.03,
    ],
    'pz': [0, -0.01],
    'pp': [0, -4],
  },
  j: {
    'spine': [(0, -3, 0, 0)],
    'chest': [
      (0, -3, 0, 0),
      (3.1, -1, 0, 0),
      (3.3, -5, 0, 0),
      (3.7, -3, 0, 0),
      (4.0, -3, 0, 0),
    ],
    'neck': [(0, 4, 0, 0)],
    'head': [
      (0, 4, 0, 0),
      (1.5, 4, 10, 0),
      (2.6, 4, 0, 0),
      (3.2, 10, 0, 0),
      (4.0, 4, 0, 0),
    ],
    ..._armsPlaced,
  },
);

const _boxPutLength = 2.8, _boxPickLength = 2.8, _boxPut = 1.55;

/// Putting the box down, from [_boxIdle]: down on bent knees, the back
/// leaning over it, the box set on the floor ahead, the hands off it,
/// up again with the arms empty.
const _boxPutDown = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.05],
    'lyaw': [0, 8],
    'ryaw': [0, 10],
    'lk': [0, 0, 1.3, 14, 1.8, 14, 2.8, 0],
    'rk': [0, 0, 1.3, 14, 1.8, 14, 2.8, 0],
    'px': [0, -0.015, 1.0, 0, 2.8, 0],
    'py': [0, -0.03, 0.5, -0.1, 1.3, -0.46, 1.8, -0.46, 2.4, -0.06, 2.8, 0],
    'pz': [0, -0.01, 1.3, -0.13, 1.8, -0.13, 2.8, 0],
    'pp': [0, -4, 0.5, 6, 1.3, 46, 1.8, 46, 2.4, 8, 2.8, 0],
  },
  j: {
    'spine': [(0, -3, 0, 0), (1.3, 14, 0, 0), (1.8, 14, 0, 0), (2.8, 0, 0, 0)],
    'chest': [(0, -3, 0, 0), (1.3, 8, 0, 0), (1.8, 8, 0, 0), (2.8, 0, 0, 0)],
    'neck': [(0, 4, 0, 0), (1.3, -10, 0, 0), (1.8, -10, 0, 0), (2.8, 0, 0, 0)],
    'head': [
      (0, 4, 0, 0),
      (0.6, 14, 0, 0),
      (1.3, -8, 0, 0),
      (1.8, -8, 0, 0),
      (2.8, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _boxPutHand(HandScene s, double side) {
  final t = s.t;
  final down = _smooth(_key([(0.85, 0), (1.42, 1)], t));
  final on = _key([(_boxPut, 1), (2.15, 0)], t);
  final floor = s.base(_boxOn.$1, _boxOn.$2 + _boxSize.$2 / 2, _boxOn.$3);
  final mid = _boxCarried(s) * (1 - down) + floor * down;
  if (on <= 0) return null;
  // (off the box: out to the sides and up as the arms come away)
  final off = 1 - _key([(_boxPut, 1), (_boxPut + 0.25, 0)], t);
  // (on the floor the hands are on the upper part of its sides)
  final g = _boxHand(s, mid, side, by: _smooth(on), high: 0.12 * down);
  return HandGoal(
    g.at +
        s.way('hips', _v(side, 0, 0)) * (0.05 * off * s.k) +
        _v(0, 0.06 * off * s.k, 0),
    palm: g.palm,
    fingers: g.fingers,
    pole: g.pole,
    by: g.by,
  );
}

/// The walk with a box: short steps, the body upright against the
/// load, the arms still.
const _boxGait = Gait(
  speed: 0.95,
  onFloor: 0.6,
  reach: 0.2,
  heelOff: 28,
  strike: -10,
  clearance: 0.045,
  high: 0.8,
  dip: 0.03,
  dipAt: 0.08,
  turn: 3,
  lean: -3,
  armSwing: 0,
  elbow: 16,
  elbowSwing: 0,
  armOut: 6,
  kick: 0.1,
  pullBack: 0.5,
);

// ----------------------------------------------------------------- petting

/// The animal's back, where it is stroked (knee height, ahead and a
/// little to the right).
const _petAt = (-0.1, 0.5, 0.42);
const _strokes = [1.2, 1.95, 2.7];

/// Petting an animal at knee height: down on bent knees with the back
/// leaning to it, the right hand strokes along its back three times, a
/// pat, up again.
const _petAnimal = BodyScore(
  s: {
    ..._easyFeet,
    'lk': [0, 0, 0.9, 10, 3.6, 10, 4.4, 0],
    'rk': [0, 0, 0.9, 10, 3.6, 10, 4.4, 0],
    'px': [0, 0, 0.9, -0.02, 3.6, -0.02, 4.4, 0],
    'py': [0, 0, 0.9, -0.24, 3.6, -0.24, 4.4, 0],
    'pz': [0, 0, 0.9, -0.07, 3.6, -0.07, 4.4, 0],
    'pp': [0, 0, 0.9, 30, 3.6, 30, 4.4, 0],
  },
  j: {
    'spine': [(0, 0, 0, 0), (0.9, 12, -5, 0), (3.6, 12, -5, 0), (4.4, 0, 0, 0)],
    'chest': [(0, 0, 0, 0), (0.9, 8, -8, 0), (3.6, 8, -8, 0), (4.4, 0, 0, 0)],
    'neck': [(0, 0, 0, 0), (0.9, -12, 0, 0), (3.6, -12, 0, 0), (4.4, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (0.5, 14, -6, 0),
      (0.9, -6, -8, 4),
      (2.0, -6, -8, -5),
      (3.0, -6, -8, 5),
      (3.6, -6, -8, 0),
      (4.4, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _petRight(HandScene s) {
  final t = s.t;
  final by = _smooth(_key([(0.35, 0), (1.0, 1), (3.5, 1), (4.15, 0)], t));
  if (by <= 0) return null;
  // Each stroke: down onto the back ahead, drawn back along it, lifted
  // and out again.
  var along = 0.0, lifted = 1.0;
  for (final at in _strokes) {
    final u = (t - at) / 0.75;
    if (u >= 0 && u < 1) {
      along = _key([(0, 0), (0.62, 1), (1, 0)], u);
      lifted = _key([(0, 0.25), (0.1, 0), (0.6, 0), (0.8, 1), (1, 0.25)], u);
    }
  }
  if (t < _strokes.first) lifted = _key([(0.9, 1), (_strokes.first, 0.25)], t);
  if (t >= _strokes.last + 0.75) {
    lifted = 0.25 + 0.75 * _key([(3.45, 0), (3.7, 1)], t);
  }
  return HandGoal(
    s.base(
      _petAt.$1,
      _petAt.$2 + 0.05 * lifted,
      _petAt.$3 + 0.09 - 0.2 * along,
    ),
    palm: _v(0, -1, 0),
    fingers: _v(0.15, -0.15 + 0.3 * lifted, 1),
    pole: _v(-0.9, -0.2, -0.4),
    by: by,
  );
}

// ---------------------------------------------------------------- a throw

const _throwRelease = 1.08;

/// A throw with a pull first: the weight back on the right foot, the
/// chest turned away, the right hand drawn far back and up, the left
/// arm out at the mark; then the hips and chest come round, the weight
/// goes over the left foot, the arm whips over the shoulder and lets go,
/// follows through down across the body with the right heel coming up,
/// and back to standing.
const _throwWindup = BodyScore(
  s: {
    'lx': [0, 0.04],
    'rx': [0, -0.05],
    'lz': [0, 0.07],
    'rz': [0, -0.07],
    'lyaw': [0, 4],
    'ryaw': [0, 26],
    'px': [0, 0, 0.7, -0.035, 0.86, -0.032, 1.12, 0.02, 1.35, 0.03, 2.0, 0],
    'pz': [0, 0, 0.7, -0.05, 0.86, -0.045, 1.12, 0.035, 1.35, 0.055, 2.0, 0],
    'py': [0, 0, 0.7, -0.06, 0.86, -0.06, 1.12, -0.055, 1.35, -0.08, 2.0, 0],
    'pp': [0, 0, 0.7, -5, 0.88, -4, 1.08, 10, 1.35, 20, 2.0, 0],
    'pyaw': [0, 0, 0.7, -10, 0.86, -9, 1.14, 4, 1.4, 7, 2.0, 0],
    'lk': [0, 0, 0.7, 10, 0.86, 9, 1.14, -4, 1.4, -7, 2.0, 0],
    'rk': [0, 0, 0.7, 10, 0.86, 9, 1.14, -4, 1.4, -7, 2.0, 0],
    'rp': [0, 0, 0.95, 0, 1.07, 2, 1.2, 20, 1.4, 30, 1.8, 6, 1.93, 1.5, 2.0, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.7, -5, -22, 0),
      (0.88, -5, -21, 0),
      (1.08, 6, 13, 0),
      (1.35, 10, 20, 0),
      (2.0, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.7, -5, -28, -4),
      (0.88, -5, -26, -4),
      (1.08, 5, 18, 3),
      (1.35, 9, 26, 4),
      (2.0, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.7, 3, 20, 0),
      (1.08, -5, -10, 0),
      (1.35, -12, -20, 0),
      (2.0, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.7, 2, 18, 0),
      (1.08, -5, -8, 0),
      (1.35, -8, -14, 0),
      (2.0, 0, 0, 0),
    ],
    'fistR': [
      (0, 0.6, 0, 0),
      (1.0, 0.6, 0, 0),
      (1.14, 0, 0, 0),
      (2.0, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// [from]: where the hand already is as the pull starts (null: hanging).
HandGoal? _throwRight(HandScene s, {HandGoal? from}) {
  final t = s.t;
  final by = _key([
    (0, from == null ? 0 : 1),
    (0.3, 1),
    (1.5, 1),
    (1.95, 0),
  ], t);
  if (by <= 0) return null;
  final keys = <(double, HandGoal)>[
    (
      0.0,
      from ??
          HandGoal(
            s.base(-0.24, 0.98, 0.12),
            palm: _v(1, 0, 0),
            fingers: _v(0, -0.3, 1),
            pole: _v(-0.7, -0.3, -0.7),
          ),
    ),
    (
      0.7,
      HandGoal(
        s.base(-0.44, 1.46, -0.36),
        palm: _v(0.2, 0.5, 0.85),
        fingers: _v(-0.2, 0.85, -0.5),
        pole: _v(-0.9, -0.5, -0.2),
        reach: 0.98,
      ),
    ),
    (
      0.88,
      HandGoal(
        s.base(-0.42, 1.5, -0.33),
        palm: _v(0.2, 0.5, 0.85),
        fingers: _v(-0.2, 0.85, -0.5),
        pole: _v(-0.9, -0.5, -0.2),
        reach: 0.98,
      ),
    ),
    (
      0.99,
      HandGoal(
        s.base(-0.3, 1.66, 0.12),
        palm: _v(0, 0.1, 1),
        fingers: _v(0, 1, 0.1),
        pole: _v(-0.9, -0.4, 0.1),
        reach: 0.985,
      ),
    ),
    (
      _throwRelease,
      HandGoal(
        s.base(-0.2, 1.5, 0.56),
        palm: _v(0, -0.45, 0.9),
        fingers: _v(0, 0.8, 0.6),
        pole: _v(-0.8, -0.6, 0),
        reach: 0.985,
      ),
    ),
    (
      1.35,
      HandGoal(
        s.base(-0.02, 0.84, 0.46),
        palm: _v(0.3, -0.5, -0.8),
        fingers: _v(0.3, -0.8, 0.5),
        pole: _v(-0.95, -0.2, -0.2),
        reach: 0.98,
      ),
    ),
    (
      2.0,
      HandGoal(
        s.base(-0.24, 0.84, 0.05),
        palm: _v(1, 0, 0),
        fingers: _v(0, -1, 0.15),
        pole: _v(-0.7, -0.3, -0.7),
      ),
    ),
  ];
  var i = 0;
  while (i + 2 < keys.length && t >= keys[i + 1].$1) {
    i++;
  }
  final (ta, a) = keys[i];
  final (tb, b) = keys[i + 1];
  final u = ((t - ta) / (tb - ta)).clamp(0.0, 1.0);
  // (eased into and out of the pull, straight through the throw)
  final e = i == 0 || i >= 4 ? _smooth(u) : u;
  final g = _blend(a, b, e);
  return HandGoal(
    g.at,
    palm: g.palm,
    fingers: g.fingers,
    pole: g.pole,
    by: by,
    fist: g.fist,
    reach: a.reach + (b.reach - a.reach) * e,
  );
}

HandGoal? _throwLeft(HandScene s) {
  final t = s.t;
  final by = _smooth(_key([(0.1, 0), (0.6, 1), (1.0, 1), (1.5, 0)], t));
  if (by <= 0) return null;
  // Out at the mark in the pull, drawn in to the chest in the throw.
  final inn = _smooth(_key([(0.88, 0), (1.12, 1)], t));
  final out = HandGoal(
    s.base(0.16, 1.3, 0.5),
    palm: _v(0, -1, 0),
    fingers: _v(-0.1, 0.1, 1),
    pole: _v(0.6, -0.7, -0.2),
  );
  final close = HandGoal(
    s.base(0.24, 1.05, 0.2),
    palm: _v(-0.7, -0.5, -0.3),
    fingers: _v(-0.3, 0.3, 0.9),
    pole: _v(0.8, -0.4, -0.5),
  );
  return _blend(out, close, inn, by: by);
}

// --------------------------------------------------------- a grenade, a mine

/// The pull with a pin out first: when the pin comes out, and how much
/// later than in [_throwWindup] everything after it is.
const _pinOut = 0.62, _pinFirst = 0.85;
const _grenadeRelease = _throwRelease + _pinFirst;

BodyScore _later(
  BodyScore score,
  double by,
  Map<String, List<(double, double, double, double)>> before,
) => BodyScore(
  s: {
    for (final e in score.s.entries)
      e.key: [
        for (var i = 0; i < e.value.length; i += 2) ...[
          i == 0 ? 0.0 : e.value[i] + by,
          e.value[i + 1],
        ],
      ],
  },
  j: {
    for (final e in score.j.entries)
      e.key: [
        ...before[e.key] ?? [e.value.first],
        for (final (t, x, y, z) in e.value.skip(1)) (t + by, x, y, z),
      ],
  },
);

final _grenadeThrow = () {
  final late = _later(_throwWindup, _pinFirst, const {
    'spine': [(0, 0, 0, 0), (_pinOut, 3, 0, 0), (_pinFirst, 0, 0, 0)],
    'neck': [(0, 0, 0, 0), (0.35, 8, 0, 0), (_pinOut, 6, 0, 0)],
    'head': [(0, 0, 0, 0), (0.35, 16, 0, 0), (_pinOut, 12, 0, 0)],
    'fistR': [(0, 0.6, 0, 0)],
  });
  return BodyScore(
    s: late.s,
    j: {
      ...late.j,
      'fistL': const [
        (0, 0, 0, 0),
        (0.3, 0.2, 0, 0),
        (0.48, 0.9, 0, 0),
        (1.0, 0.9, 0, 0),
        (1.2, 0, 0, 0),
      ],
    },
  );
}();

/// The grenade before the chest, its ring to the left hand.
HandGoal _grenadeAt(HandScene s, {double by = 1}) => HandGoal(
  s.base(-0.09, 1.2, 0.3),
  palm: _v(0.95, 0, -0.3),
  fingers: _v(0.25, 0.25, 0.93),
  pole: _v(-0.8, -0.6, -0.2),
  by: by,
);

HandGoal? _grenadeRight(HandScene s) => s.t < _pinFirst
    ? _grenadeAt(s, by: _key([(0, 0), (0.4, 1)], s.t))
    : _throwRight(s.shifted(s.t - _pinFirst), from: _grenadeAt(s));

HandGoal? _grenadeLeft(HandScene s) {
  final t = s.t;
  HandGoal at(double x, double y, double z) => HandGoal(
    s.base(x, y, z),
    palm: _v(-0.6, -0.5, -0.6),
    fingers: _v(-0.85, 0.2, 0.45),
    pole: _v(0.85, -0.5, -0.2),
  );
  // To the ring, and out sideways with the pin.
  final pull = _blend(
    at(0.07, 1.27, 0.31),
    at(0.3, 1.3, 0.3),
    _key([(0.5, 0), (_pinOut + 0.12, 1)], t),
    by: _key([(0, 0), (0.42, 1)], t),
  );
  final mark = _throwLeft(s.shifted(math.max(0, t - _pinFirst)));
  if (mark == null) return t < 1.2 ? pull : null;
  final over = _key([(0.8, 0), (1.45, 1)], t);
  if (over >= 1) return mark;
  return _blend(pull, mark, over, by: 1);
}

/// Setting a mine down, from holding it before the belly: bent knees, the mine flat on the ground
/// ahead, the hands off it, the right one pressing its top, up again.
const _mineSize = (0.3, 0.07, 0.3), _mineOn = (0.0, 0.0, 0.36);
const _mineDown = 1.5, _mineArmed = 2.2, _mineLength = 3.4;

const _minePlace = BodyScore(
  s: {
    'lx': [0, 0.05],
    'rx': [0, -0.05],
    'lyaw': [0, 8],
    'ryaw': [0, 10],
    'lk': [0, 0, 1.3, 16, 2.4, 16, 3.4, 0],
    'rk': [0, 0, 1.3, 16, 2.4, 16, 3.4, 0],
    'py': [0, 0, 0.5, -0.1, 1.35, -0.46, 2.4, -0.46, 3.0, -0.06, 3.4, 0],
    'pz': [0, 0, 1.35, -0.13, 2.4, -0.13, 3.4, 0],
    'pp': [0, 0, 0.5, 6, 1.35, 52, 2.4, 52, 3.0, 8, 3.4, 0],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (1.35, 16, 0, 0),
      (1.8, 14, 0, 0),
      (_mineArmed, 23, 5, 0),
      (2.5, 14, 0, 0),
      (3.4, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (1.35, 8, 0, 0),
      (1.8, 8, 0, 0),
      (_mineArmed, 9, 8, 0),
      (2.5, 8, 0, 0),
      (3.4, 0, 0, 0),
    ],
    'neck': [(0, 0, 0, 0), (1.35, -10, 0, 0), (2.4, -10, 0, 0), (3.4, 0, 0, 0)],
    'head': [
      (0, 0, 0, 0),
      (0.6, 14, 0, 0),
      (1.35, -6, 0, 0),
      (2.4, -6, 0, 0),
      (3.4, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

HandGoal? _mineHand(HandScene s, double side) {
  final t = s.t;
  final down = _smooth(_key([(0.8, 0), (_mineDown - 0.1, 1)], t));
  final floor = s.base(_mineOn.$1, _mineOn.$2 + 0.075, _mineOn.$3);
  final mid = _boxCarried(s) * (1 - down) + floor * down;
  final off = _key([(_mineDown, 0), (_mineDown + 0.3, 1)], t);
  // (Held by its upper edge as it goes down: the arms are not at the end
  // of their reach, where a hair more or less throws the hand about.)
  final g = _boxHand(
    s,
    mid,
    side,
    high: 0.05 + 0.045 * down,
    wide: _mineSize.$1,
  );
  final by = _smooth(_key([(2.25, 1), (3.35, 0)], t));
  // (Off it: out and up, resting by the knees.)
  final clear = HandGoal(
    g.at +
        s.way('hips', _v(side, 0, 0)) * (0.05 * s.k) +
        _v(0, 0.12 * s.k, -0.06 * s.k),
    palm: g.palm,
    fingers: g.fingers,
    pole: g.pole,
  );
  final free = _blend(g, clear, off, by: by);
  if (side > 0) return free;
  // The right hand over it, down on its top and off.
  final press = HandGoal(
    s.base(
      _mineOn.$1 - 0.02,
      0.082 + 0.12 * (1 - _key([(1.95, 0), (_mineArmed, 1), (2.4, 0)], t)),
      _mineOn.$3 + 0.03,
    ),
    palm: _v(0, -1, 0.1),
    fingers: _v(0.15, -0.25, 0.95),
    pole: _v(-0.8, 0.1, -0.5),
  );
  return _blend(
    free,
    press,
    _key([(_mineDown + 0.15, 0), (1.98, 1), (2.3, 1), (2.6, 0)], t),
    by: by,
  );
}

/// The moves with things.
final everydayThings = <Everyday>[
  Everyday(
    'radioTalk',
    'Talk on a hand radio (loop; the radio in the right hand)',
    4.4,
    _radioTalk,
    loop: true,
    right: _radioRight,
    held: const [Held('radio', 'right')],
    cues: const [('talkOn', _talkOn), ('talkOff', _talkOff)],
    group: 'townThings',
  ),
  Everyday(
    'mapRead',
    'Read a map (loop; the map open in both hands)',
    6.0,
    _mapRead,
    loop: true,
    left: (s) => _mapHand(s, 1),
    right: (s) => _mapHand(s, -1),
    held: const [Held('map', 'both', size: (_mapWide, 0.3, 0))],
    group: 'townThings',
  ),
  Everyday(
    'typeStand',
    'Type standing at a console (loop)',
    2.4,
    _typeStand,
    loop: true,
    left: (s) => _typeHand(s, 1),
    right: (s) => _typeHand(s, -1),
    furniture: const [_console],
    group: 'townThings',
  ),
  Everyday(
    'binocularsLook',
    'Look through binoculars (loop; in both hands)',
    5.0,
    _binoculars,
    loop: true,
    left: (s) => _binocularHand(s, 1),
    right: (s) => _binocularHand(s, -1),
    held: const [Held('binoculars', 'both', size: (0.13, 0.06, 0.14))],
    group: 'townThings',
  ),
  Everyday(
    'boxIdle',
    'Stand holding a box (loop)',
    4.0,
    _boxIdle,
    loop: true,
    left: (s) => _boxHand(s, _boxCarried(s), 1),
    right: (s) => _boxHand(s, _boxCarried(s), -1),
    held: const [Held('box', 'both', size: _boxSize, open: true)],
    group: 'townThings',
  ),
  Everyday(
    'boxWalk',
    'Walk carrying a box (loop)',
    1.2,
    const BodyScore(s: {}, j: {}),
    loop: true,
    made: () =>
        gaitMove('boxWalk', 'Walk carrying a box (loop)', 1.2, _boxGait),
    left: (s) => _boxHand(s, _boxCarried(s), 1),
    right: (s) => _boxHand(s, _boxCarried(s), -1),
    held: const [Held('box', 'both', size: _boxSize, open: true)],
    group: 'townThings',
  ),
  Everyday(
    'boxPutDown',
    'Put a box down (from holding it)',
    _boxPutLength,
    _boxPutDown,
    left: (s) => _boxPutHand(s, 1),
    right: (s) => _boxPutHand(s, -1),
    held: const [
      Held(
        'box',
        'both',
        release: _boxPut,
        to: _boxOn,
        size: _boxSize,
        open: true,
      ),
    ],
    group: 'townThings',
  ),
  Everyday(
    'boxPickUp',
    'Pick a box up (ends holding it)',
    _boxPickLength,
    _reversed(_boxPutDown, _boxPutLength, _boxPickLength),
    left: _reversedAim((s) => _boxPutHand(s, 1), _boxPutLength, _boxPickLength),
    right: _reversedAim(
      (s) => _boxPutHand(s, -1),
      _boxPutLength,
      _boxPickLength,
    ),
    held: const [
      Held(
        'box',
        'both',
        take: (_boxPutLength - _boxPut) * _boxPickLength / _boxPutLength,
        from: _boxOn,
        size: _boxSize,
        open: true,
      ),
    ],
    group: 'townThings',
  ),
  Everyday(
    'petAnimal',
    'Pet an animal at knee height',
    4.4,
    _petAnimal,
    right: _petRight,
    workAt: _petAt,
    cues: [for (final t in _strokes) ('stroke', t)],
    group: 'townThings',
  ),
  Everyday(
    'throwWindup',
    'Throw with a pull first',
    2.0,
    _throwWindup,
    left: _throwLeft,
    right: _throwRight,
    held: const [Held('thrown', 'right', release: _throwRelease)],
    cues: const [('release', _throwRelease)],
    group: 'townThings',
  ),
  Everyday(
    'grenadeThrow',
    'Pull the pin and throw a grenade',
    2.0 + _pinFirst,
    _grenadeThrow,
    left: _grenadeLeft,
    right: _grenadeRight,
    held: const [Held('grenade', 'right', release: _grenadeRelease)],
    cues: const [('pinOut', _pinOut), ('release', _grenadeRelease)],
    group: 'townThings',
  ),
  Everyday(
    'minePlace',
    'Put a mine down and arm it (from holding it)',
    _mineLength,
    _minePlace,
    left: (s) => _mineHand(s, 1),
    right: (s) => _mineHand(s, -1),
    held: const [
      Held(
        'mine',
        'both',
        release: _mineDown,
        to: _mineOn,
        size: _mineSize,
        open: true,
      ),
    ],
    workAt: _mineOn,
    cues: const [('armed', _mineArmed)],
    group: 'townThings',
  ),
];
