// Goofy walks: seven looping walks with a silly way of going, for any
// character in place of `walk`. Each is moves_gait.dart's walk worked out
// from where the feet go (so the standing foot does not slide), with its
// own steps, and its own trunk and arms laid over it.
import 'dart:math' as math;

import 'moves.dart';
import 'moves_gait.dart';

/// The goofy walks' ids.
const goofyIds = [
  'walkLoose',
  'walkHeadBack',
  'walkStomp',
  'walkCool',
  'walkPunch',
  'walkBouncy',
  'walkFling',
  'walkPocket',
];

/// Those walked with both hands closed into fists (a hand that carries
/// something keeps its own).
const goofyFists = {'walkPunch', 'walkBouncy'};

typedef _V = (double, double, double);

/// Round and round through [at] (part of the cycle, value), smoothly.
_V roundAt(List<(double, _V)> at, double p) {
  p -= p.floorToDouble();
  final n = at.length;
  var i = at.lastIndexWhere((k) => k.$1 <= p);
  if (i < 0) i = n - 1;
  final a = at[(i + n - 1) % n], b = at[i], c = at[(i + 1) % n];
  final d = at[(i + 2) % n];
  double gap(double from, double to) => (to - from) % 1.0;
  final span = gap(b.$1, c.$1), before = gap(a.$1, b.$1);
  final after = gap(c.$1, d.$1), u = gap(b.$1, p) / span;
  double one(double Function(_V) v) {
    final m0 = (v(c.$2) - v(a.$2)) / (span + before) * span;
    final m1 = (v(d.$2) - v(b.$2)) / (span + after) * span;
    final u2 = u * u, u3 = u2 * u;
    return (2 * u3 - 3 * u2 + 1) * v(b.$2) +
        (u3 - 2 * u2 + u) * m0 +
        (3 * u2 - 2 * u3) * v(c.$2) +
        (u3 - u2) * m1;
  }

  return (one((v) => v.$1), one((v) => v.$2), one((v) => v.$3));
}

double _wave(double p) => math.cos(2 * math.pi * p);

/// [gait] walked as [id]; [trunk] is laid over the walk's own spine, neck
/// and head, [arms] take the place of its arms (part of the cycle in: the
/// left foot lands at 0, the right one at a half). With [cycles] the loop is
/// that many of the gait's long, and the trunk and arms go on counting.
Move gaitOver(
  String id,
  String label,
  double duration,
  Gait gait, {
  required Pose Function(double p) trunk,
  required Pose Function(double p) arms,
  int cycles = 1,
}) {
  final g = gaitMove(id, label, duration, gait);
  return Move(
    id,
    label,
    duration * cycles,
    [
      for (var n = 0; n < cycles; n++)
        for (final (i, (t, pose)) in g.keys.indexed)
          // (each but the last one's end is the next one's start)
          if (i < g.keys.length - 1 || n == cycles - 1)
            (
              t + n * duration,
              () {
                // (the last key is the first again)
                final p = i == g.keys.length - 1 ? 0.0 : n + t / duration;
                final over = trunk(p);
                return {
                  ...pose,
                  for (final e in over.entries)
                    e.key: (
                      (pose[e.key]?.$1 ?? 0) + e.value.$1,
                      (pose[e.key]?.$2 ?? 0) + e.value.$2,
                      (pose[e.key]?.$3 ?? 0) + e.value.$3,
                    ),
                  ...arms(p),
                };
              }(),
            ),
    ],
    grounded: g.grounded,
    floorSlack: g.floorSlack,
  );
}

/// Both arms going through the same [upper] and [fore] half a cycle apart
/// (written for the right one, forward at 0, as the left foot lands; the
/// left one is its mirror).
Pose armPair(List<(double, _V)> upper, List<(double, _V)> fore, double p) {
  final (rx, ry, rz) = roundAt(upper, p);
  final (lx, ly, lz) = roundAt(upper, p + 0.5);
  final (fx, fy, fz) = roundAt(fore, p);
  final (gx, gy, gz) = roundAt(fore, p + 0.5);
  return {
    'upperArmR': (rx, ry, rz),
    'upperArmL': (lx, -ly, -lz),
    'lowerArmR': (fx, fy, fz),
    'lowerArmL': (gx, -gy, -gz),
  };
}

/// Long and loose: big open steps, the heel flicked up behind, leaning
/// back a little with the arms just hanging along.
Move _loose() => gaitOver(
  'walkLoose',
  'Goofy walk: long and loose',
  0.94,
  const Gait(
    speed: 1.6,
    onFloor: 0.5,
    reach: 0.36,
    heelOff: 48,
    strike: -20,
    clearance: 0.13,
    high: 0.815,
    dip: 0.07,
    dipAt: 0.06,
    turn: 9,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 1.15,
    pullBack: 0.4,
  ),
  trunk: (p) => {
    'spine': (-3, 0, 0),
    'chest': (-3 + 2 * _wave(2 * p - 0.1), 0, 3 * _wave(p)),
    'neck': (4, 0, 0),
    'head': (3 - 3 * _wave(2 * p - 0.2), 0, -3 * _wave(p - 0.05)),
  },
  arms: (p) => armPair(
    const [(0, (-15, 0, -7)), (0.5, (15, 0, -7))],
    const [(0.08, (-14, 0, 0)), (0.58, (-5, 0, 0))],
    p,
  ),
);

/// Head tipped right back, rolling from foot to foot, one arm drifting out
/// to the side and then the other.
Move _headBack() => gaitOver(
  'walkHeadBack',
  'Goofy walk: head back, wobbling',
  1.9,
  const Gait(
    speed: 0.95,
    onFloor: 0.62,
    reach: 0.2,
    heelOff: 24,
    strike: -10,
    clearance: 0.045,
    high: 0.805,
    dip: 0.035,
    dipAt: 0.1,
    turn: 7,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0.1,
    pullBack: 0.5,
  ),
  trunk: (p) {
    final roll = _wave(p - 0.2);
    return {
      'spine': (-6, 0, 5 * roll),
      'chest': (-5, 4 * _wave(p - 0.3), 6 * roll),
      'neck': (-9, 0, -3 * roll),
      'head': (-19, 6 * _wave(p - 0.35), -9 * _wave(p - 0.28)),
    };
  },
  arms: (p) => armPair(
    const [
      (0.0, (-8, 0, -11)),
      (0.2, (-6, 0, -40)),
      (0.32, (-2, 0, -46)),
      (0.55, (8, 0, -14)),
      (0.8, (2, 0, -8)),
    ],
    const [(0.0, (-14, 0, 0)), (0.3, (-26, 0, 0)), (0.65, (-10, 0, 0))],
    p,
  ),
);

/// Leaning right into it: big low lunges, the arms swung straight.
Move _stomp() => gaitOver(
  'walkStomp',
  'Goofy walk: leaning in, big lunges',
  0.86,
  const Gait(
    speed: 1.62,
    onFloor: 0.52,
    reach: 0.42,
    heelOff: 46,
    strike: -16,
    clearance: 0.07,
    high: 0.8,
    dip: 0.16,
    dipAt: 0.12,
    turn: 12,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0.2,
    pullBack: 0.6,
  ),
  trunk: (p) {
    final low = _wave(2 * p - 0.14);
    return {
      'hips': (5, 0, 0),
      'spine': (17 + 4 * low, 0, 0),
      'chest': (14 + 3 * low, 0, 0),
      'neck': (4, 0, 0),
      'head': (-31 - 5 * low, 0, 0),
    };
  },
  arms: (p) => armPair(
    const [
      (0.05, (-116, 0, -8)),
      (0.3, (-50, 0, -9)),
      (0.55, (26, 0, -12)),
      (0.8, (-46, 0, -9)),
    ],
    const [(0.12, (-22, 0, 0)), (0.6, (-5, 0, 0))],
    p,
  ),
);

/// Too cool: hunched, rolling the shoulders, one hand at the jacket, the
/// other arm swung low across the front.
Move _cool() => gaitOver(
  'walkCool',
  'Goofy walk: too cool',
  1.06,
  const Gait(
    speed: 1.2,
    onFloor: 0.58,
    reach: 0.27,
    heelOff: 30,
    strike: -10,
    clearance: 0.05,
    high: 0.77,
    dip: 0.05,
    dipAt: 0.12,
    turn: 9,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0.15,
    pullBack: 0.5,
  ),
  trunk: (p) {
    final roll = _wave(p - 0.05);
    return {
      'spine': (12, 0, 4 * roll),
      'chest': (14, 5 * roll, 6 * roll),
      'neck': (5, 0, -3 * roll),
      'head': (-19 + 3 * _wave(2 * p - 0.15), -6 * roll, -4 * roll),
    };
  },
  arms: (p) {
    final (x, y, z) = roundAt(const [
      (0.05, (-44, 0, 13)),
      (0.3, (-18, 0, -4)),
      (0.55, (10, 0, -15)),
      (0.8, (-12, 0, -8)),
    ], p);
    final bob = _wave(p - 0.55);
    return {
      'upperArmR': (x, y, z),
      'lowerArmR': (-24 - 10 * _wave(p - 0.1), 0, 0),
      'upperArmL': (2 - 5 * bob, 0, 20 + 2 * bob),
      'lowerArmL': (-98 - 3 * bob, -52, 0),
    };
  },
);

/// Knees up to the waist, punching straight ahead with every step.
Move _punch() => gaitOver(
  'walkPunch',
  'Goofy walk: high knees and punches',
  0.87,
  const Gait(
    speed: 0.95,
    onFloor: 0.52,
    reach: 0.24,
    heelOff: 32,
    strike: 4,
    clearance: 0.52,
    high: 0.81,
    dip: 0.05,
    dipAt: 0.2,
    turn: 7,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0,
    pullBack: 0.4,
  ),
  trunk: (p) {
    final up = _wave(2 * p - 0.5);
    final twist = _wave(p - 0.27);
    return {
      'spine': (3 + 4 * up, -5 * twist, 0),
      'chest': (3 + 4 * up, -9 * twist, 0),
      'neck': (0, 5 * twist, 0),
      'head': (-4 - 5 * up, 9 * twist, 0),
    };
  },
  // (the arm across from the knee that is up)
  arms: (p) => armPair(
    const [
      (0.0, (-86, 0, -4)),
      (0.12, (-64, 0, -6)),
      (0.3, (-4, 0, -9)),
      (0.5, (40, 0, -13)),
      (0.7, (8, 0, -9)),
      (0.87, (-42, 0, -5)),
    ],
    const [
      (0.0, (-6, 0, 0)),
      (0.12, (-20, 0, 0)),
      (0.3, (-56, 0, 0)),
      (0.5, (-78, 0, 0)),
      (0.7, (-112, 0, 0)),
      (0.87, (-104, 0, 0)),
    ],
    p + 0.23,
  ),
);

/// A cartoon stroll: right down into each step and up on the toes between,
/// the elbows pumping.
Move _bouncy() => gaitOver(
  'walkBouncy',
  'Goofy walk: bouncy stroll',
  1.1,
  const Gait(
    speed: 1.3,
    onFloor: 0.54,
    reach: 0.33,
    heelOff: 46,
    strike: -24,
    clearance: 0.17,
    high: 0.86,
    dip: 0.23,
    dipAt: 0.16,
    turn: 7,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0.35,
    pullBack: 0.5,
  ),
  trunk: (p) {
    final low = _wave(2 * p - 0.18);
    return {
      'spine': (1 + 3 * low, 0, 3 * _wave(p - 0.1)),
      'chest': (-3 + 3 * low, 0, 2 * _wave(p - 0.1)),
      'head': (-1 - 5 * _wave(2 * p - 0.3), 0, -5 * _wave(p - 0.15)),
    };
  },
  arms: (p) => armPair(
    const [(0.03, (-42, 0, -10)), (0.53, (40, 0, -16))],
    const [(0.06, (-104, 0, 0)), (0.56, (-72, 0, 0))],
    p,
  ),
);

/// Flinging itself along: long lunges, one arm thrown up over the head,
/// the other out ahead.
Move _fling() => gaitOver(
  'walkFling',
  'Goofy walk: flinging the arms',
  0.93,
  const Gait(
    speed: 1.65,
    onFloor: 0.51,
    reach: 0.4,
    heelOff: 48,
    strike: -20,
    clearance: 0.08,
    high: 0.81,
    dip: 0.11,
    dipAt: 0.1,
    turn: 13,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0.3,
    pullBack: 0.55,
  ),
  trunk: (p) {
    final low = _wave(2 * p - 0.12);
    return {
      'spine': (6 + 2 * low, 0, 3 * _wave(p)),
      'chest': (3 + 3 * low, -5 * _wave(p), 5 * _wave(p)),
      'neck': (0, 3 * _wave(p), 0),
      'head': (-9 - 4 * low, 5 * _wave(p), -6 * _wave(p - 0.08)),
    };
  },
  arms: (p) {
    final (rx, ry, rz) = roundAt(const [
      (0.0, (-128, 0, -16)),
      (0.14, (-142, 0, -20)),
      (0.36, (-52, 0, -14)),
      (0.56, (30, 0, -16)),
      (0.78, (-34, 0, -14)),
    ], p);
    final (fx, _, _) = roundAt(const [
      (0.0, (-14, 0, 0)),
      (0.18, (-46, 0, 0)),
      (0.4, (-34, 0, 0)),
      (0.6, (-6, 0, 0)),
    ], p);
    final (lx, _, lz) = roundAt(const [
      (0.03, (-98, 0, 10)),
      (0.28, (-30, 0, 11)),
      (0.53, (34, 0, 18)),
      (0.78, (-26, 0, 11)),
    ], p + 0.5);
    final (gx, _, _) = roundAt(const [
      (0.1, (-28, 0, 0)),
      (0.6, (-6, 0, 0)),
    ], p + 0.5);
    return {
      'upperArmR': (rx, ry, rz),
      'lowerArmR': (fx, 0, 0),
      'upperArmL': (lx, 0, lz),
      'lowerArmL': (gx, 0, 0),
    };
  },
);

/// In no hurry at all: upright and slow, a thumb hooked in the pocket,
/// the shoulders rolling a little over the other arm's easy swing.
Move _pocket() => gaitOver(
  'walkPocket',
  'Walk: a thumb in the pocket, no hurry',
  1.24,
  const Gait(
    speed: 0.95,
    onFloor: 0.6,
    reach: 0.25,
    heelOff: 28,
    strike: -14,
    clearance: 0.05,
    high: 0.815,
    dip: 0.03,
    dipAt: 0.12,
    turn: 8,
    lean: 0,
    armSwing: 0,
    elbow: 0,
    elbowSwing: 0,
    armOut: 0,
    kick: 0.15,
    pullBack: 0.5,
  ),
  trunk: (p) {
    final roll = _wave(p - 0.05);
    return {
      'spine': (-1, 0, 2.5 * roll),
      'chest': (-2, 4 * roll, 3 * roll),
      'neck': (2, 0, -1.5 * roll),
      'head': (2 + 1.5 * _wave(2 * p - 0.15), -4 * roll, -2 * roll),
    };
  },
  arms: (p) {
    final (x, _, z) = roundAt(const [
      (0.03, (22, 0, 8)),
      (0.53, (-24, 0, 6)),
    ], p);
    return {
      'upperArmL': (x, 0, z),
      'lowerArmL': (-14 - 7 * _wave(p - 0.55), 0, 0),
      'upperArmR': (13 - 2 * _wave(p), 0, -13),
      'lowerArmR': (-32 - 2 * _wave(p), 14, 0),
    };
  },
);

/// The goofy walks as played.
final goofyMoves = <Move>[
  _loose(),
  _headBack(),
  _stomp(),
  _cool(),
  _punch(),
  _bouncy(),
  _fling(),
  _pocket(),
];
