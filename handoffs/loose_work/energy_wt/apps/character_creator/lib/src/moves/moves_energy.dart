// Energy attacks: the poses for throwing balls of energy and firing
// beams (packages/vfx_kit, energy.dart), bare-handed.
//
// Both hands, as a chain a game plays in a row:
//   energyCharge  into the coil: the knees sink, the body turns away and
//                 both hands cup a growing ball at the hip
//   energyFire    out of the coil: both palms thrust at the enemy, the
//                 weight behind them; ends braced in the thrust
//   energyHold    braced in the thrust while the beam runs (loop)
//   energyRecoil  the beam cuts out: kicked back, then to the stance
// Each whole in one clip, from the stance and back to it:
//   energyBlast   a quick small blast off the right palm
//   energyHand    a beam off the right palm, the left fist back
//   energyFinger  a thin beam off the right hand's finger tips
//   energyChest   gathered in a crouch, then out of the chest
//   energyMouth   a breath drawn in, then out of the mouth
//
// The hands are put where they belong on each body, key by key
// ([energyHands]: hand_place.dart). Where an attack starts through each
// clip is keyed in its file ([energyUse]; glb_moves.dart, the
// `energy_origin` node).
import 'dart:math' as math;

import 'moves.dart';
import 'moves_jrpg.dart' show readyStance, stanceFeet;
import 'moves_more.dart' show mixPose;

/// What an energy move is to an attack: where the attack starts
/// ([origin]: 'palms' between both, 'palm_R', 'fingertip_R',
/// 'chest_core', 'mouth'), its [role] ('charge', 'fire', 'hold' and
/// 'recoil' chain; 'attack' is whole in one clip), and when (seconds):
/// the glow starts to [gather], the attack is let go ([release]), a beam
/// can be held [from] then [to] then (a game stops the clip between them
/// for as long as its beam runs), a beam [end]s; [held]: the moment a
/// still shows the pose at its fullest.
typedef EnergyUse = ({
  String origin,
  String role,
  double? gather,
  double? release,
  double? from,
  double? to,
  double? end,
  double held,
});

const energyUse = <String, EnergyUse>{
  'energyCharge': (
    origin: 'palms',
    role: 'charge',
    gather: 0.3,
    release: null,
    from: 0.9,
    to: 1.6,
    end: null,
    held: 1.2,
  ),
  'energyFire': (
    origin: 'palms',
    role: 'fire',
    gather: null,
    release: 0.2,
    from: 0.34,
    to: 0.5,
    end: null,
    held: 0.42,
  ),
  'energyHold': (
    origin: 'palms',
    role: 'hold',
    gather: null,
    release: null,
    from: 0,
    to: 0.4,
    end: null,
    held: 0.2,
  ),
  'energyRecoil': (
    origin: 'palms',
    role: 'recoil',
    gather: null,
    release: null,
    from: null,
    to: null,
    end: 0.04,
    held: 0.16,
  ),
  'energyBlast': (
    origin: 'palm_R',
    role: 'attack',
    gather: 0.04,
    release: 0.24,
    from: 0.26,
    to: 0.4,
    end: 0.4,
    held: 0.3,
  ),
  'energyHand': (
    origin: 'palm_R',
    role: 'attack',
    gather: 0.1,
    release: 0.62,
    from: 0.74,
    to: 1.2,
    end: 1.2,
    held: 0.9,
  ),
  'energyFinger': (
    origin: 'fingertip_R',
    role: 'attack',
    gather: 0.08,
    release: 0.46,
    from: 0.54,
    to: 0.95,
    end: 0.95,
    held: 0.7,
  ),
  'energyChest': (
    origin: 'chest_core',
    role: 'attack',
    gather: 0.1,
    release: 0.66,
    from: 0.78,
    to: 1.2,
    end: 1.2,
    held: 0.95,
  ),
  'energyMouth': (
    origin: 'mouth',
    role: 'attack',
    gather: 0.1,
    release: 0.66,
    from: 0.78,
    to: 1.2,
    end: 1.2,
    held: 0.95,
  ),
};

/// The energy moves' ids.
final energyMoveIds = [...energyUse.keys];

/// How hands are placed through an energy move ([mode] 'both': the two
/// hands, cupped at the right hip to palms forward before the chest;
/// 'right': the right hand alone, the same way from its hip to before
/// its shoulder; 'finger': the right hand flat, its fingers at the
/// enemy): (time, how far they are placed 0 as keyed to 1, the thrust 0
/// at the hip to 1 forward) keys. Read at each of the move's own keys.
typedef EnergyHands = ({String mode, List<(double, double, double)> keys});

const energyHands = <String, EnergyHands>{
  'energyCharge': (mode: 'both', keys: [(0, 0, 0), (0.45, 1, 0), (1.6, 1, 0)]),
  'energyFire': (
    mode: 'both',
    keys: [(0, 1, 0), (0.06, 1, 0), (0.2, 1, 1), (0.5, 1, 1)],
  ),
  'energyHold': (mode: 'both', keys: [(0, 1, 1), (0.4, 1, 1)]),
  'energyRecoil': (mode: 'both', keys: [(0, 1, 1), (0.04, 1, 1), (0.16, 0, 1)]),
  'energyBlast': (
    mode: 'right',
    keys: [(0, 0, 0), (0.14, 1, 0), (0.24, 1, 1), (0.4, 1, 1), (0.7, 0, 1)],
  ),
  'energyHand': (
    mode: 'right',
    keys: [
      (0, 0, 0),
      (0.3, 1, 0),
      (0.52, 1, 0),
      (0.64, 1, 1),
      (1.2, 1, 1),
      (1.6, 0, 1),
    ],
  ),
  'energyFinger': (
    mode: 'finger',
    keys: [(0, 0, 1), (0.34, 0, 1), (0.46, 1, 1), (0.95, 1, 1), (1.25, 0, 1)],
  ),
};

const _deg = 180 / math.pi;
const _thigh = 0.4, _shin = 0.39, _leg = _thigh + _shin;

/// The stance's legs (moves_jrpg.dart's planted feet: the left ahead,
/// the right back) with the hips [lift] up and slid [z] forward, the
/// legs turned [out] degrees (wider on the feet), the right foot slid
/// [back] behind where the stance has it (a brace).
Pose _legs({
  double lift = -0.045,
  double z = 0,
  double out = 5,
  double back = 0,
}) {
  final dy = _leg + lift;
  (double, double) leg(double zf) {
    final dz = zf - z;
    final d = math.min(_leg - 0.001, math.sqrt(dz * dz + dy * dy));
    final a = math.atan2(dz, dy);
    final alpha = math.acos(
      ((_thigh * _thigh + d * d - _shin * _shin) / (2 * _thigh * d)).clamp(
        -1.0,
        1.0,
      ),
    );
    final knee = math.acos(
      ((_thigh * _thigh + _shin * _shin - d * d) / (2 * _thigh * _shin)).clamp(
        -1.0,
        1.0,
      ),
    );
    return (-(a + alpha) * _deg, 180 - knee * _deg);
  }

  final (uL, lL) = leg(stanceFeet.$1);
  final (uR, lR) = leg(stanceFeet.$2 - back);
  return {
    'lift': (lift, 0, 0),
    'slide': (0, z, 0),
    'upperLegL': (uL, 0, out),
    'lowerLegL': (lL, 0, 0),
    'footL': (-(uL + lL), 0, -out),
    'upperLegR': (uR, 0, -out),
    'lowerLegR': (lR, 0, 0),
    'footR': (-(uR + lR), 0, out),
  };
}

/// The coil, [k] of the way in (1: wound right up): low on wide knees,
/// the weight back, the body turned to its right over the cupped hands,
/// the face still on the enemy. (The arms: about where the hands will
/// be put.)
Pose _coil(double k, {double sink = 0}) => mixPose(
  _legs(lift: -0.045 - (0.085 + sink) * k, z: -0.045 * k, out: 5 + 8 * k),
  {
    'spine': (5 * k, 18 * k, 0),
    'chest': (5 * k, 28 * k, 0),
    'neck': (-2 * k, -14 * k, 0),
    'head': (-4 * k, -28 * k, 0),
    'upperArmR': (28 * k, 0, -18 * k),
    'lowerArmR': (-95 * k, 0, 0),
    'upperArmL': (-30 * k, 0, -30 * k),
    'lowerArmL': (-80 * k, 0, 0),
  },
);

/// The thrust: braced low and wide, the back foot slid out behind, the
/// body thrown past square into the push, the shoulders driving the
/// palms forward, the chin down behind them. [lean]: how far into it;
/// [shake]: a shudder (degrees) under the beam's push.
Pose _thrust({double lean = 1, double shake = 0}) => mixPose(
  _legs(lift: -0.15 - 0.01 * shake, z: 0.13 * lean, out: 17, back: 0.2),
  {
    'spine': (15 * lean + shake, -9 * lean, 0),
    'chest': (9 * lean, -13 * lean, 0),
    'neck': (-8 * lean, 8 * lean, 0),
    'head': (-11 * lean - shake, 13 * lean, 0),
    'upperArmR': (-84, 0, 8),
    'lowerArmR': (-10, 0, 0),
    'upperArmL': (-84, 0, -8),
    'lowerArmL': (-10, 0, 0),
  },
);

/// Thrown back by the beam cutting out: upright and past it, the weight
/// on the back leg, the arms flung up and apart.
Pose _kicked() => mixPose(_legs(lift: -0.07, z: -0.07, out: 12, back: 0.2), {
  'spine': (-9, 2, 0),
  'chest': (-9, 4, 0),
  'neck': (4, -2, 0),
  'head': (8, -4, 0),
  'upperArmR': (-70, 0, -34),
  'lowerArmR': (-74, 0, 0),
  'upperArmL': (-70, 0, 34),
  'lowerArmL': (-74, 0, 0),
});

/// The right hand drawn back to its hip, [k] of the way (the left arm
/// keeps the stance's guard): the body turned to its right over it.
Pose _draw(double k) => mixPose(readyStance(), {
  ..._legs(lift: -0.045 - 0.05 * k, z: -0.03 * k, out: 5 + 6 * k),
  'spine': (3 + 2 * k, 8 + 10 * k, 0),
  'chest': (2 * k, 14 + 14 * k, 0),
  'neck': (0, -8 - 6 * k, 0),
  'head': (2 - 2 * k, -16 - 14 * k, 0),
  'upperArmR': (-14 + 40 * k, 0, -16),
  'lowerArmR': (-36 - 60 * k, 0, 0),
});

/// The right palm driven out at the enemy, the right shoulder behind it
/// and the left fist snatched back to the ribs.
Pose _palmOut({double lean = 1}) =>
    mixPose(_legs(lift: -0.12, z: 0.1 * lean, out: 14, back: 0.12), {
      'spine': (10 * lean, -16 * lean, 0),
      'chest': (6 * lean, -26 * lean, 0),
      'neck': (-5 * lean, 14 * lean, 0),
      'head': (-8 * lean, 26 * lean, 0),
      'upperArmR': (-86, 0, 4),
      'lowerArmR': (-8, 0, 0),
      'upperArmL': (34, 0, 14),
      'lowerArmL': (-112, 0, 0),
    });

/// The right hand up by the ear, flat, before it comes down to point.
Pose _fingerUp() => mixPose(_legs(lift: -0.06, z: -0.02, out: 8), {
  'spine': (0, 14, 0),
  'chest': (-2, 20, 0),
  'neck': (0, -12, 0),
  'head': (0, -22, 0),
  'upperArmR': (-100, 0, -42),
  'lowerArmR': (-112, 0, 0),
  'upperArmL': (10, 0, 12),
  'lowerArmL': (-70, 0, 0),
});

/// Side on behind the right arm, held out straight at the enemy; the
/// left hand on the hip.
Pose _fingerOut({double lean = 1}) =>
    mixPose(_legs(lift: -0.075, z: 0.04 * lean, out: 11, back: 0.06), {
      'spine': (4 * lean, -22, 0),
      'chest': (2 * lean, -34, 0),
      'neck': (-2, 20, 0),
      'head': (-3, 34, 0),
      'upperArmR': (-88, 0, 2),
      'lowerArmR': (-4, 0, 0),
      'upperArmL': (22, 0, 26),
      'lowerArmL': (-88, 0, 0),
    });

/// Hunched low over the gathering glow: the knees deep, the back round,
/// the fists drawn in by the ribs.
Pose _hunch(double k) =>
    mixPose(_legs(lift: -0.045 - 0.13 * k, z: -0.01 * k, out: 5 + 12 * k), {
      'spine': (3 + 17 * k, 8 - 8 * k, 0),
      'chest': (16 * k, 14 - 14 * k, 0),
      'neck': (4 * k, -8 + 8 * k, 0),
      'head': (2 + 8 * k, -16 + 16 * k, 0),
      'upperArmL': (-48 + 62 * k, 0, 16 + 8 * k),
      'lowerArmL': (-88 - 32 * k, 0, 0),
      'upperArmR': (-14 + 28 * k, 0, -16 - 8 * k),
      'lowerArmR': (-36 - 84 * k, 0, 0),
    });

/// The chest thrown open: up out of the crouch, the back arched, the
/// arms flung down and wide behind, the head back.
Pose _chestOut({double arch = 1}) =>
    mixPose(_legs(lift: -0.085, z: 0.05, out: 16, back: 0.1), {
      'spine': (3 * arch, 0, 0),
      'chest': (-3 * arch, 0, 0),
      'neck': (2, 0, 0),
      'head': (7 * arch, 0, 0),
      'upperArmL': (38, 0, 46),
      'lowerArmL': (-26, 0, 0),
      'upperArmR': (38, 0, -46),
      'lowerArmR': (-26, 0, 0),
    });

/// The breath drawn in: leant back off the front foot, the chest
/// filled, the head back, the fists down by the hips.
Pose _breathIn(double k) =>
    mixPose(_legs(lift: -0.045 - 0.02 * k, z: -0.05 * k, out: 5 + 6 * k), {
      'spine': (3 - 11 * k, 8 - 8 * k, 0),
      'chest': (-12 * k, 14 - 14 * k, 0),
      'neck': (-6 * k, -8 + 8 * k, 0),
      'head': (2 - 16 * k, -16 + 16 * k, 0),
      'upperArmL': (-48 + 60 * k, 0, 16 + 4 * k),
      'lowerArmL': (-88 + 50 * k, 0, 0),
      'upperArmR': (-14 + 26 * k, 0, -16 - 4 * k),
      'lowerArmR': (-36, 0, 0),
    });

/// The breath out: the whole body thrown forward behind the head, the
/// neck out, the arms flung back for balance.
Pose _breathOut({double lean = 1}) =>
    mixPose(_legs(lift: -0.14, z: 0.12 * lean, out: 16, back: 0.16), {
      'spine': (20 * lean, 0, 0),
      'chest': (12 * lean, 0, 0),
      'neck': (-6 * lean, 0, 0),
      'head': (-20 * lean, 0, 0),
      'upperArmL': (44, 0, 30),
      'lowerArmL': (-30, 0, 0),
      'upperArmR': (44, 0, -30),
      'lowerArmR': (-30, 0, 0),
    });

final _energyCharge = Move(
  'energyCharge',
  'Energy: charge (once; bare hands)',
  1.6,
  loop: false,
  [
    (0, readyStance()),
    (0.45, _coil(0.92)),
    // (winding tighter while it gathers)
    (0.9, _coil(1)),
    (1.25, _coil(1, sink: 0.012)),
    (1.6, _coil(1)),
  ],
);

final _energyFire = Move(
  'energyFire',
  'Energy: fire with both hands (once; bare hands)',
  0.5,
  loop: false,
  [
    (0, _coil(1)),
    // (a last wind back before it goes)
    (0.06, _coil(1.06)),
    (0.2, _thrust(lean: 1.12)),
    (0.34, _thrust()),
    (0.5, _thrust()),
  ],
);

final _energyHold = Move(
  'energyHold',
  'Energy: hold the beam (loop; bare hands)',
  0.4,
  [
    (0, _thrust()),
    (0.1, _thrust(lean: 0.97, shake: 1.2)),
    (0.2, _thrust(lean: 1.02)),
    (0.3, _thrust(lean: 0.96, shake: -1)),
    (0.4, _thrust()),
  ],
);

final _energyRecoil = Move(
  'energyRecoil',
  'Energy: recoil (once; bare hands)',
  0.9,
  loop: false,
  [
    (0, _thrust()),
    (0.04, _thrust(lean: 1.04)),
    (0.16, _kicked()),
    (0.34, mixPose(_kicked(), _legs(lift: -0.09, z: -0.05, out: 9, back: 0.1))),
    (0.9, readyStance()),
  ],
);

final _energyBlast = Move(
  'energyBlast',
  'Energy: quick blast (once; bare hands)',
  0.7,
  loop: false,
  [
    (0, readyStance()),
    (0.14, _draw(1)),
    (0.24, _palmOut(lean: 1.1)),
    (0.4, _palmOut(lean: 0.95)),
    (0.7, readyStance()),
  ],
);

final _energyHand = Move(
  'energyHand',
  'Energy: beam off one hand (once; bare hands)',
  1.6,
  loop: false,
  [
    (0, readyStance()),
    (0.3, _draw(1)),
    (0.52, _draw(1.12)),
    (0.64, _palmOut(lean: 1.12)),
    (0.76, _palmOut()),
    (1.2, _palmOut(lean: 0.96)),
    (1.6, readyStance()),
  ],
);

final _energyFinger = Move(
  'energyFinger',
  'Energy: beam off the finger tips (once; bare hands)',
  1.25,
  loop: false,
  [
    (0, readyStance()),
    (0.24, _fingerUp()),
    (0.34, _fingerUp()),
    (0.46, _fingerOut(lean: 1.2)),
    (0.56, _fingerOut()),
    (0.95, _fingerOut()),
    (1.25, readyStance()),
  ],
);

final _energyChest = Move(
  'energyChest',
  'Energy: out of the chest (once; bare hands)',
  1.6,
  loop: false,
  [
    (0, readyStance()),
    (0.34, _hunch(1)),
    (0.56, _hunch(1.08)),
    (0.68, _chestOut(arch: 1.2)),
    (0.8, _chestOut()),
    (1.2, _chestOut(arch: 0.94)),
    (1.6, readyStance()),
  ],
);

final _energyMouth = Move(
  'energyMouth',
  'Energy: out of the mouth (once; bare hands)',
  1.6,
  loop: false,
  [
    (0, readyStance()),
    (0.4, _breathIn(1)),
    (0.56, _breathIn(1.1)),
    (0.68, _breathOut(lean: 1.12)),
    (0.8, _breathOut()),
    (1.2, _breathOut(lean: 0.96)),
    (1.6, readyStance()),
  ],
);

/// The energy moves, as played.
final List<Move> energyMoves = [
  _energyCharge,
  _energyFire,
  _energyHold,
  _energyRecoil,
  _energyBlast,
  _energyHand,
  _energyFinger,
  _energyChest,
  _energyMouth,
];
