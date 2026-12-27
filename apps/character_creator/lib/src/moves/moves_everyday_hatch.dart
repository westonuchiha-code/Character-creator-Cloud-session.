// Everyday life, a hatch in a deck (a tank's turret, a boat, a roof): down
// into it, standing waist-deep in it, and out of it again. The root is on
// the floor inside, under the middle of the opening, in all three, so a
// game puts its own hatch over the root once and plays them one after the
// other; the deck she climbs in from and out onto is behind (-Z), level
// with the rim.
part of 'moves_everyday.dart';

/// The rim (as high as the waist over the floor inside) and the opening,
/// as wide as it is long: the widest body goes through it. Base figure.
const _rimTop = 0.97, _rimHalf = 0.445;
const _hatchRing = Furniture(
  'hatch',
  0,
  _rimTop,
  0,
  2 * _rimHalf,
  2 * _rimHalf,
);

/// Where she stands on the deck, the toes short of the rim.
const _deckZ = -0.7;

/// How long climbing in takes, and climbing out (the same way back, the
/// push up slower than the drop).
const _hatchLength = 4.3;
const _hatchOutLength = 5.4;

/// Down into the hatch: a look into it, down to sit on the deck behind
/// the rim with the hands beside her, one leg over it and in, then the
/// other, forward to the edge, the weight on the hands and off it down to
/// the floor inside, straight again with the hands on the rim.
const _hatchIn = BodyScore(
  s: {
    'pz': [
      0,
      _deckZ,
      0.35,
      _deckZ - 0.03,
      0.95,
      -1.0,
      1.2,
      -1.02,
      1.5,
      -1.02,
      1.9,
      -0.97,
      2.25,
      -0.72,
      2.5,
      -0.55,
      2.83,
      -0.24,
      3.11,
      -0.06,
      3.46,
      0,
      _hatchLength,
      0,
    ],
    'py': [
      0,
      _rimTop,
      0.35,
      _rimTop - 0.06,
      0.95,
      _rimTop - 0.66,
      1.25,
      _rimTop - 0.815,
      1.3,
      _rimTop - 0.815,
      2.3,
      _rimTop - 0.815,
      2.55,
      _rimTop - 0.7,
      2.83,
      _rimTop - 0.72,
      3.19,
      -0.005,
      3.39,
      -0.05,
      3.74,
      0,
      _hatchLength,
      0,
    ],
    'pp': [
      0,
      0,
      0.35,
      12,
      0.7,
      10,
      1.05,
      -28,
      1.25,
      -36,
      1.8,
      -36,
      2.05,
      -30,
      2.45,
      -2,
      2.83,
      10,
      3.32,
      8,
      3.88,
      0,
      _hatchLength,
      0,
    ],
    'px': [0, 0, 1.45, 0.015, 1.9, -0.015, 2.3, 0, _hatchLength, 0],
    // The right leg first, then the left: up over the rim, in, hanging,
    // down to the floor.
    'rz': [
      0,
      _deckZ,
      1.25,
      _deckZ,
      1.5,
      -0.45,
      1.75,
      -0.33,
      2.1,
      -0.32,
      2.4,
      -0.24,
      2.9,
      -0.1,
      3.15,
      0,
      _hatchLength,
      0,
    ],
    'ry': [
      0,
      _rimTop,
      1.25,
      _rimTop,
      1.45,
      _rimTop + 0.08,
      1.7,
      _rimTop + 0.0,
      2.0,
      _rimTop - 0.12,
      2.45,
      _rimTop - 0.4,
      2.9,
      0.2,
      3.29,
      0,
      _hatchLength,
      0,
    ],
    'rp': [
      0,
      0,
      1.25,
      0,
      1.45,
      6,
      1.75,
      10,
      2.4,
      14,
      2.97,
      12,
      3.32,
      0,
      _hatchLength,
      0,
    ],
    'lz': [
      0,
      _deckZ,
      1.55,
      _deckZ,
      1.78,
      -0.46,
      2.0,
      -0.33,
      2.3,
      -0.28,
      2.5,
      -0.22,
      2.9,
      -0.1,
      3.11,
      0,
      _hatchLength,
      0,
    ],
    'ly': [
      0,
      _rimTop,
      1.55,
      _rimTop,
      1.75,
      _rimTop + 0.08,
      1.98,
      _rimTop + 0.0,
      2.2,
      _rimTop - 0.12,
      2.5,
      _rimTop - 0.38,
      2.9,
      0.18,
      3.22,
      0,
      _hatchLength,
      0,
    ],
    'lp': [
      0,
      0,
      1.55,
      0,
      1.75,
      6,
      2.0,
      10,
      2.5,
      14,
      2.93,
      12,
      3.25,
      0,
      _hatchLength,
      0,
    ],
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 6],
    'ryaw': [0, 6],
    'lk': [0, 4, 1.0, 10, 1.9, 6, 2.5, -2, 3.04, -2, _hatchLength, 2],
    'rk': [0, 4, 1.0, 10, 1.9, 6, 2.5, -2, 3.04, -2, _hatchLength, 2],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (0.4, 8, 0, 0),
      (0.8, 18, 0, 0),
      (1.25, 34, 0, 0),
      (2.0, 32, 0, 0),
      (2.5, 14, 0, 0),
      (3.46, 6, 0, 0),
      (_hatchLength, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (0.95, 14, 0, 0),
      (2.1, 6, 0, 0),
      (2.83, 4, 0, 0),
      (_hatchLength, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (0.4, 10, 0, 0),
      (1.0, -4, 0, 0),
      (2.4, 6, 0, 0),
      (3.32, 4, 0, 0),
      (_hatchLength, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.3, 16, 0, 0),
      (0.8, 6, 0, 0),
      (1.5, 8, 6, 0),
      (1.95, 8, -6, 0),
      (2.62, 14, 0, 0),
      (3.46, 2, 0, 0),
      (_hatchLength, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// A hand flat on the rim beside her.
HandGoal _onRim(HandScene s, double side, {double z = 0.02}) => HandGoal(
  s.base(side * (_rimHalf + 0.04), _rimTop, z),
  palm: _v(0, -1, 0),
  fingers: _v(-side * 0.1, 0, 1),
  pole: _v(side * 0.75, -0.1, -0.65),
);

/// A hand flat on the deck beside the hips, wherever they are: the arm
/// taking the weight as she sits down and moves along.
HandGoal _onDeck(HandScene s, double side) {
  final hips = s.at('hips');
  final shoulder = s.at(side > 0 ? 'upperArmL' : 'upperArmR');
  return HandGoal(
    Vector3(shoulder.x + side * 0.12 * s.k, _rimTop * s.k, hips.z - 0.06 * s.k),
    palm: _v(0, -1, 0),
    fingers: _v(side * 0.35, 0, 0.9),
    pole: _v(side * 0.7, 0, -0.7),
  );
}

HandGoal? _hatchHand(HandScene s, double side) {
  final by = _smooth(_key([(0.35, 0), (1.0, 1)], s.t));
  if (by <= 0) return null;
  final u = _smooth(_key([(2.35, 0), (2.95, 1)], s.t));
  return _blend(_onDeck(s, side), _onRim(s, side), u, by: by);
}

/// Standing in the hatch (loop): waist-deep, a hand on the rim each side,
/// the weight going over, a long look to her left, then to her right.
const _turretStand = BodyScore(
  s: {
    'px': [0, 0, 1.4, 0.02, 3.2, 0.02, 4.6, -0.02, 6.6, -0.02, 8.0, 0],
    'pr': [0, 0, 1.4, -1.5, 3.2, -1.5, 4.6, 1.5, 6.6, 1.5, 8.0, 0],
    'py': [0, 0, 1.4, -0.006, 3.9, 0, 5.2, -0.006, 8.0, 0],
    'lx': [0, 0.03],
    'rx': [0, -0.03],
    'lyaw': [0, 6],
    'ryaw': [0, 6],
    'lk': [0, 2],
    'rk': [0, 2],
  },
  j: {
    'spine': [
      (0, 0, 0, 0),
      (1.4, 1, 6, 0),
      (3.2, 1, 6, 0),
      (4.6, 1, -6, 0),
      (6.6, 1, -6, 0),
      (8.0, 0, 0, 0),
    ],
    'chest': [
      (0, 0, 0, 0),
      (1.3, 1, 9, 1),
      (3.2, 0, 9, 1),
      (4.5, 1, -9, -1),
      (6.6, 0, -9, -1),
      (8.0, 0, 0, 0),
    ],
    'neck': [
      (0, 0, 0, 0),
      (1.0, 0, 12, 0),
      (3.2, 0, 14, 0),
      (4.2, 0, -12, 0),
      (6.6, 0, -14, 0),
      (8.0, 0, 0, 0),
    ],
    'head': [
      (0, 0, 0, 0),
      (0.9, -3, 24, 0),
      (2.1, 3, 30, 0),
      (3.2, -2, 22, 0),
      (4.1, 0, -22, 0),
      (5.4, 3, -30, 0),
      (6.6, -3, -24, 0),
      (8.0, 0, 0, 0),
    ],
    ..._armsPlaced,
  },
);

/// When climbing out is where climbing in is at [t].
double _outAt(double t) => (_hatchLength - t) * _hatchOutLength / _hatchLength;

/// Where the figure stands on the deck behind the rim.
const _onDeckAt = (0.0, _rimTop, _deckZ);

/// Into a hatch, in it, out of it.
final everydayHatch = <Everyday>[
  Everyday(
    'hatchIn',
    'Climb down into a hatch (once; ends standing in it)',
    _hatchLength,
    _hatchIn,
    left: (s) => _hatchHand(s, 1),
    right: (s) => _hatchHand(s, -1),
    furniture: const [_hatchRing],
    seatAt: 1.4,
    rests: const [(0.85, 0), (1.2, 1), (2.9, 1), (3.15, 0)],
    startsAt: _onDeckAt,
    deck: (
      top: _rimTop,
      z: _deckZ,
      edge: -_rimHalf,
      left: const [(1.55, 1), (1.7, 0)],
      right: const [(1.25, 1), (1.4, 0)],
    ),
    cues: const [('land', 3.3)],
    group: 'townHatch',
  ),
  Everyday(
    'turretStand',
    'Stand in a hatch, hands on its rim (loop)',
    8.0,
    _turretStand,
    loop: true,
    left: (s) => _onRim(s, 1),
    right: (s) => _onRim(s, -1),
    furniture: const [_hatchRing],
    group: 'townHatch',
  ),
  Everyday(
    'hatchOut',
    'Climb out of a hatch (once; ends on the deck behind it)',
    _hatchOutLength,
    _reversed(_hatchIn, _hatchLength, _hatchOutLength),
    left: _reversedAim((s) => _hatchHand(s, 1), _hatchLength, _hatchOutLength),
    right: _reversedAim(
      (s) => _hatchHand(s, -1),
      _hatchLength,
      _hatchOutLength,
    ),
    furniture: const [_hatchRing],
    seatAt: _outAt(1.4),
    rests: [
      (_outAt(3.15), 0),
      (_outAt(2.9), 1),
      (_outAt(1.2), 1),
      (_outAt(0.85), 0),
    ],
    endsAt: _onDeckAt,
    deck: (
      top: _rimTop,
      z: _deckZ,
      edge: -_rimHalf,
      left: [(_outAt(1.7), 0), (_outAt(1.55), 1)],
      right: [(_outAt(1.4), 0), (_outAt(1.25), 1)],
    ),
    group: 'townHatch',
  ),
];
