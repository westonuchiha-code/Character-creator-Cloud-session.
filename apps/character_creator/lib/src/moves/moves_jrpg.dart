// Copied unchanged from apps/puppet_stage/lib/src/moves_jrpg.dart (Character Creator's
// minimal move player; keep in step with Puppet Stage).
// The JRPG move set (turn-based battle, going down, limit breaks and
// world life), mixed from the moves we have: the sword stance and cut,
// the crouch helpers and knees of moves_more.dart, the reactions, the
// dances. New keys only where nothing fitted. Written for a person whose
// hips stand 0.95 high ('lift' and 'slide' scale to others); played with
// [humanMove]'s timing (eases, overlap, a wind-up before each action).
//
// The battle moves are posed for a sword in the right fist (the blade
// runs out along the hand, forward when the arm hangs) and a shield on
// the left fore arm, and read the same with nothing held. The feet are
// planted: a stance's legs are solved from where the feet stand
// ([_plant]), so the hips may move while the feet stay put.
import 'dart:math' as math;

import 'moves.dart';
import 'moves_human.dart';
import 'moves_limit.dart';
import 'moves_more.dart';

const _deg = 180 / math.pi;
const _thigh = 0.4, _shin = 0.39, _leg = _thigh + _shin;

/// The legs of a figure whose feet stand [zL] and [zR] metres ahead of
/// the hips' standing place while the hips are [lift] up and slid [x]
/// sideways and [z] forward: the feet do not move, the knees bend to
/// suit, the soles stay flat. [splay]: how far the legs turn out.
Pose _plant({
  double zL = 0,
  double zR = 0,
  double lift = 0,
  double x = 0,
  double z = 0,
  double splay = 4,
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

  final (uL, lL) = leg(zL);
  final (uR, lR) = leg(zR);
  return {
    'lift': (lift, 0, 0),
    'slide': (x, z, 0),
    'upperLegL': (uL, 0, splay),
    'lowerLegL': (lL, 0, 0),
    'footL': (-(uL + lL), 0, -splay),
    'upperLegR': (uR, 0, -splay),
    'lowerLegR': (lR, 0, 0),
    'footR': (-(uR + lR), 0, splay),
  };
}

/// Off the floor: both legs tucked [up] (0 straight, 1 fully), toes down.
Pose _air(double up, double lift) => {
  'lift': (lift, 0, 0),
  'upperLegL': (-45 * up, 0, 5),
  'upperLegR': (-45 * up, 0, -5),
  'lowerLegL': (80 * up, 0, 0),
  'lowerLegR': (80 * up, 0, 0),
  'footL': (25, 0, 0),
  'footR': (25, 0, 0),
};

// ---------------------------------------------------------------- battle

/// Where the feet stand in the fighting stance: the left ahead, the right
/// back, hips a little low.
const _fL = 0.13, _fR = -0.13;
Pose _stanceLegs({double lift = -0.045, double x = 0, double z = 0}) =>
    _plant(zL: _fL, zR: _fR, lift: lift, x: x, z: z, splay: 5);

/// The shield arm up before the chest, the sword hand low by the hip
/// with the blade out ahead; the body turned a little away, the head
/// turned back to the enemy.
const _readyBody = <String, (double, double, double)>{
  'spine': (3, 8, 0),
  'chest': (0, 14, 0),
  'neck': (0, -8, 0),
  'head': (2, -16, 0),
  'upperArmL': (-48, 0, 16),
  'lowerArmL': (-88, 0, 0),
  'upperArmR': (-14, 0, -16),
  'lowerArmR': (-36, 0, 0),
};

Pose _ready({double lift = -0.045, double x = 0, double z = 0}) =>
    mixPose(_stanceLegs(lift: lift, x: x, z: z), _readyBody);

/// The fighting stance as the remixed moves (moves_remix.dart) start and
/// end in it.
Pose readyStance() => _ready();

/// Where the stance's feet stand (left ahead, right back), metres.
const stanceFeet = (_fL, _fR);

final _battleIdle = Move(
  'battleIdle',
  'Battle idle (loop; sword, shield)',
  2.4,
  [
    (0, _ready()),
    (
      1.2,
      mixPose(_ready(lift: -0.062, z: 0.012), {
        'chest': (-2, 2, 0),
        'upperArmL': (-3, 0, 2),
        'upperArmR': (-4, 0, -2),
        'lowerArmR': (-6, 0, 0),
        'head': (-1, -2, 0),
      }),
    ),
    (2.4, _ready()),
  ],
);

/// The sword held up by the shoulder, point to the sky, the shield square
/// ahead: a tense idle, a touch lower.
Pose _highGuard({double lift = -0.07, double z = 0, double tip = 0}) =>
    mixPose(_stanceLegs(lift: lift, z: z), {
      'spine': (6, 14, 0),
      'chest': (0, 20, 0),
      'neck': (0, -12, 0),
      'head': (4, -22, 0),
      'upperArmL': (-62, 0, 8),
      'lowerArmL': (-92, 0, 6),
      'upperArmR': (-50 + tip, 0, -42),
      'lowerArmR': (-118, 0, 0),
      'handR': (80, 0, 0),
    });

final _battleIdleHigh = Move(
  'battleIdleHigh',
  'Battle idle, sword up (loop; sword, shield)',
  2.0,
  [
    (0, _highGuard()),
    (0.5, _highGuard(lift: -0.078, z: -0.008, tip: -3)),
    (1.0, _highGuard(lift: -0.07, tip: 2)),
    (1.5, _highGuard(lift: -0.078, z: 0.008, tip: -2)),
    (2.0, _highGuard()),
  ],
);

/// At ease between turns: weight on the right leg, the sword hanging
/// point down and forward, the shield arm loose.
Pose _atEase([double look = 0]) => mixPose(standPose, onRight(1), {
  'upperArmR': (6, 0, -10),
  'lowerArmR': (-12, 0, 0),
  'handR': (55, 0, 0),
  'upperArmL': (4, 0, 10),
  'lowerArmL': (-30, 0, 0),
  'head': (-3, -10 + look, 0),
  'neck': (0, -4, 0),
  'chest': (-2, 6, 0),
});

final _battleIdleEase = Move(
  'battleIdleEase',
  'Battle idle, at ease (loop; sword, shield)',
  3.2,
  levelFeet: true,
  [
    (0, _atEase()),
    (1.0, mixPose(_atEase(-8), {'chest': (-1, 0, 0)})),
    (2.2, mixPose(_atEase(12), {'head': (2, 0, -3)})),
    (3.2, _atEase()),
  ],
);

final _attack = Move('attack', 'Basic attack (once; sword)', 1.3, loop: false, [
  (0, _ready()),
  // Wind up: the sword goes up behind the shoulder, the body turns away,
  // the weight sits back; the shield comes in.
  (
    0.3,
    mixPose(_stanceLegs(lift: -0.075, z: -0.03), {
      'spine': (-4, 28, 0),
      'chest': (-4, 24, 0),
      'neck': (0, -18, 0),
      'head': (0, -30, 0),
      'upperArmL': (-40, 0, 20),
      'lowerArmL': (-100, 0, 0),
      'upperArmR': (-100, 0, -75),
      'lowerArmR': (-100, 0, 0),
      'handR': (80, 0, 0),
    }),
  ),
  // The cut: down and across, the whole body turning through it, the
  // weight thrown onto the front foot.
  (
    0.48,
    mixPose(_stanceLegs(lift: -0.11, z: 0.07), {
      'spine': (18, -22, 0),
      'chest': (8, -18, 0),
      'neck': (0, 8, 0),
      'head': (-4, 14, 0),
      'upperArmL': (10, 0, 30),
      'lowerArmL': (-70, 0, 0),
      'upperArmR': (-92, 0, 16),
      'lowerArmR': (-6, 0, 0),
      'handR': (70, 0, 0),
    }),
  ),
  // Follow through: the blade ends low across the body.
  (
    0.66,
    mixPose(_stanceLegs(lift: -0.115, z: 0.075), {
      'spine': (20, -28, 0),
      'chest': (8, -20, 0),
      'neck': (0, 10, 0),
      'head': (-2, 16, 0),
      'upperArmL': (14, 0, 34),
      'lowerArmL': (-66, 0, 0),
      'upperArmR': (-58, 0, 28),
      'lowerArmR': (-10, 0, 0),
      'handR': (80, 0, 0),
    }),
  ),
  // Back to the stance with the sword lifted, so the blade passes over
  // the front knee, not through it.
  (
    0.95,
    mixPose(_stanceLegs(lift: -0.08, z: 0.035), {
      'spine': (10, -10, 0),
      'chest': (4, -6, 0),
      'neck': (0, 2, 0),
      'head': (0, 0, 0),
      'upperArmL': (-20, 0, 24),
      'lowerArmL': (-80, 0, 0),
      'upperArmR': (-62, 0, -6),
      'lowerArmR': (-50, 0, 0),
      'handR': (10, 0, 0),
    }),
  ),
  (1.3, _ready()),
]);

/// The free (left) hand casts; the sword hangs back out of the way.
const _swordBack = <String, (double, double, double)>{
  'upperArmR': (16, 0, -14),
  'lowerArmR': (-20, 0, 0),
};

final _castMagic = Move(
  'castMagic',
  'Magic attack (once; sword)',
  1.9,
  loop: false,
  [
    (0, _ready()),
    // The hand rises over the head, the face follows it, the back arches.
    (
      0.4,
      mixPose(_stanceLegs(lift: -0.03), _swordBack, {
        'spine': (-6, 4, 0),
        'chest': (-8, 6, 0),
        'neck': (-6, 0, 0),
        'head': (-14, -6, 0),
        'upperArmL': (-150, 0, 22),
        'lowerArmL': (-22, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    // Gathering: held up, the fingers tense.
    (
      0.75,
      mixPose(_stanceLegs(lift: -0.035), _swordBack, {
        'spine': (-7, 4, 0),
        'chest': (-9, 6, 0),
        'neck': (-6, 0, 0),
        'head': (-16, -6, 0),
        'upperArmL': (-156, 0, 20),
        'lowerArmL': (-30, 0, 0),
        'handL': (-24, 0, 0),
      }),
    ),
    // The throw: the palm punched out at the enemy, the weight behind it.
    (
      0.98,
      mixPose(_stanceLegs(lift: -0.09, z: 0.06), _swordBack, {
        'spine': (12, -6, 0),
        'chest': (4, -8, 0),
        'neck': (0, 0, 0),
        'head': (2, 0, 0),
        'upperArmL': (-96, 0, 6),
        'lowerArmL': (-4, 0, 0),
        'handL': (-50, 0, 0),
      }),
    ),
    (
      1.35,
      mixPose(_stanceLegs(lift: -0.085, z: 0.055), _swordBack, {
        'spine': (10, -6, 0),
        'chest': (3, -8, 0),
        'head': (2, 0, 0),
        'upperArmL': (-92, 0, 6),
        'lowerArmL': (-8, 0, 0),
        'handL': (-46, 0, 0),
      }),
    ),
    (1.9, _ready()),
  ],
);

final _special = Move(
  'special',
  'Special attack (once; sword)',
  1.8,
  loop: false,
  [
    (0, _ready()),
    // Down into the crouch, the sword drawn back low behind.
    (
      0.3,
      mixPose(_stanceLegs(lift: -0.2, z: -0.04), {
        'spine': (22, 20, 0),
        'chest': (6, 14, 0),
        'neck': (-6, -10, 0),
        'head': (-14, -20, 0),
        'upperArmL': (-30, 0, 24),
        'lowerArmL': (-90, 0, 0),
        'upperArmR': (-30, 0, -72),
        'lowerArmR': (-20, 0, 0),
      }),
    ),
    // The leap: sword high over the head, legs tucked (the arm reached up
    // and the blade along it, clear of the head).
    (
      0.5,
      mixPose(_air(0.5, 0.18), {
        'spine': (-10, 6, 0),
        'chest': (-10, 4, 0),
        'head': (-18, -6, 0),
        'upperArmL': (-20, 0, 50),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-140, 0, -40),
        'lowerArmR': (-40, 0, 0),
        'handR': (30, 0, 0),
      }),
    ),
    (
      0.62,
      mixPose(_air(0.8, 0.26), {
        'spine': (-8, 4, 0),
        'chest': (-8, 2, 0),
        'head': (-14, -4, 0),
        'upperArmL': (-20, 0, 48),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-160, 0, -30),
        'lowerArmR': (-25, 0, 0),
        'handR': (35, 0, 0),
      }),
    ),
    (
      0.76,
      mixPose(_air(0.4, 0.1), {
        'spine': (6, 0, 0),
        'chest': (2, 0, 0),
        'head': (-4, 0, 0),
        'upperArmL': (-10, 0, 40),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (-150, 0, -26),
        'lowerArmR': (-30, 0, 0),
      }),
    ),
    // The landing slam: the blade driven down and forward, in the knees,
    // the shield arm thrown back for balance (the blade lands outside the
    // right knee).
    (
      0.9,
      mixPose(_stanceLegs(lift: -0.18, z: 0.06), {
        'spine': (30, -6, 0),
        'chest': (10, -4, 0),
        'neck': (-4, 0, 0),
        'head': (-12, 0, 0),
        'upperArmL': (30, 0, 46),
        'lowerArmL': (-50, 0, 0),
        'upperArmR': (-72, 0, -14),
        'lowerArmR': (-4, 0, 0),
        'handR': (10, 0, 0),
      }),
    ),
    (
      1.2,
      mixPose(_stanceLegs(lift: -0.17, z: 0.06), {
        'spine': (28, -6, 0),
        'chest': (10, -4, 0),
        'neck': (-4, 0, 0),
        'head': (-12, 0, 0),
        'upperArmL': (28, 0, 44),
        'lowerArmL': (-50, 0, 0),
        'upperArmR': (-70, 0, -14),
        'lowerArmR': (-6, 0, 0),
        'handR': (10, 0, 0),
      }),
    ),
    (1.8, _ready()),
  ],
);

/// Calling: feet nearly square, the sword hanging back.
Pose _callLegs({double lift = -0.03, double z = 0}) =>
    _plant(zL: 0.05, zR: -0.05, lift: lift, z: z, splay: 6);

final _summon = Move('summon', 'Summon (once; sword)', 2.6, loop: false, [
  (0, _ready()),
  // The arms open low, palms up, the head bowed.
  (
    0.5,
    mixPose(_callLegs(lift: -0.05), {
      'spine': (8, 0, 0),
      'chest': (4, 0, 0),
      'neck': (8, 0, 0),
      'head': (14, 0, 0),
      'upperArmL': (14, 0, 54),
      'lowerArmL': (-16, 0, 0),
      'handL': (0, 0, -30),
      'upperArmR': (14, 0, -54),
      'lowerArmR': (-16, 0, 0),
      'handR': (0, 0, 30),
    }),
  ),
  // They sweep up and wide, the face to the sky, the body opening.
  (
    1.05,
    mixPose(_callLegs(lift: -0.004), {
      'spine': (-10, 0, 0),
      'chest': (-12, 0, 0),
      'neck': (-18, 0, 0),
      'head': (-28, 0, 0),
      'upperArmL': (-30, 0, 148),
      'lowerArmL': (-10, 0, 10),
      'handL': (-10, 0, -20),
      'upperArmR': (-30, 0, -148),
      'lowerArmR': (-10, 0, -10),
      'handR': (-10, 0, 20),
    }),
  ),
  // Held there, trembling.
  (
    1.4,
    mixPose(_callLegs(lift: -0.008), {
      'spine': (-11, 0, 0),
      'chest': (-13, 0, 0),
      'neck': (-18, 0, 0),
      'head': (-30, 0, 0),
      'upperArmL': (-32, 0, 152),
      'lowerArmL': (-10, 0, 12),
      'handL': (-10, 0, -20),
      'upperArmR': (-32, 0, -152),
      'lowerArmR': (-10, 0, -12),
      'handR': (-10, 0, 20),
    }),
  ),
  (
    1.7,
    mixPose(_callLegs(lift: -0.004), {
      'spine': (-10, 0, 0),
      'chest': (-12, 0, 0),
      'neck': (-18, 0, 0),
      'head': (-28, 0, 0),
      'upperArmL': (-30, 0, 146),
      'lowerArmL': (-10, 0, 10),
      'handL': (-10, 0, -20),
      'upperArmR': (-30, 0, -146),
      'lowerArmR': (-10, 0, -10),
      'handR': (-10, 0, 20),
    }),
  ),
  // The arms come down crossed at the chest, then the stance returns.
  (
    2.1,
    mixPose(_callLegs(lift: -0.04), {
      'spine': (6, 0, 0),
      'chest': (4, 0, 0),
      'neck': (4, 0, 0),
      'head': (8, 0, 0),
      'upperArmL': (-40, 0, 14),
      'lowerArmL': (-110, 0, 30),
      'upperArmR': (-36, 0, -14),
      'lowerArmR': (-110, 0, -30),
    }),
  ),
  (2.6, _ready()),
]);

final _defendMagic = Move(
  'defendMagic',
  'Defensive magic (once; sword, shield)',
  1.7,
  loop: false,
  [
    (0, _ready()),
    // The hand drawn up to the shoulder, a dip.
    (
      0.35,
      mixPose(_stanceLegs(lift: -0.11, z: -0.02), _swordBack, {
        'spine': (8, 10, 0),
        'chest': (2, 8, 0),
        'neck': (0, -6, 0),
        'head': (4, -10, 0),
        'upperArmL': (-60, 0, 34),
        'lowerArmL': (-130, 0, 0),
        'handL': (-30, 0, 0),
      }),
    ),
    // The palm pressed out and down: a wall raised before the party.
    (
      0.62,
      mixPose(_stanceLegs(lift: -0.14, z: 0.03), _swordBack, {
        'spine': (16, -4, 0),
        'chest': (6, -4, 0),
        'neck': (0, 0, 0),
        'head': (8, 0, 0),
        'upperArmL': (-64, 0, 8),
        'lowerArmL': (-6, 0, 0),
        'handL': (-58, 0, 0),
      }),
    ),
    (
      1.15,
      mixPose(_stanceLegs(lift: -0.135, z: 0.03), _swordBack, {
        'spine': (15, -4, 0),
        'chest': (6, -4, 0),
        'head': (7, 0, 0),
        'upperArmL': (-62, 0, 8),
        'lowerArmL': (-8, 0, 0),
        'handL': (-56, 0, 0),
      }),
    ),
    (1.7, _ready()),
  ],
);

final _heal = Move('heal', 'Healing (once; sword)', 2.0, loop: false, [
  (0, _ready()),
  // The hand to the heart, the head bowed.
  (
    0.45,
    mixPose(_callLegs(lift: -0.035), _swordBack, {
      'spine': (6, 0, 0),
      'chest': (4, 0, 0),
      'neck': (10, 0, 0),
      'head': (18, 0, 0),
      'upperArmL': (-32, 0, 22),
      'lowerArmL': (-124, 0, -24),
      'handL': (-20, 0, 0),
    }),
  ),
  (
    0.85,
    mixPose(_callLegs(lift: -0.04), _swordBack, {
      'spine': (7, 0, 0),
      'chest': (5, 0, 0),
      'neck': (10, 0, 0),
      'head': (20, 0, 0),
      'upperArmL': (-34, 0, 22),
      'lowerArmL': (-126, 0, -24),
      'handL': (-22, 0, 0),
    }),
  ),
  // It opens out and up, light rising from the palm, the face with it.
  (
    1.25,
    mixPose(_callLegs(lift: -0.015), _swordBack, {
      'spine': (-4, 0, 0),
      'chest': (-6, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-12, 0, 0),
      'upperArmL': (-112, 0, 34),
      'lowerArmL': (-36, 0, 0),
      'handL': (-46, 0, 0),
    }),
  ),
  (
    1.55,
    mixPose(_callLegs(lift: -0.015), _swordBack, {
      'spine': (-4, 0, 0),
      'chest': (-6, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-12, 0, 0),
      'upperArmL': (-116, 0, 34),
      'lowerArmL': (-34, 0, 0),
      'handL': (-50, 0, 0),
    }),
  ),
  (2.0, _ready()),
]);

final _throwItem = Move(
  'throwItem',
  'Throw an item (once; sword)',
  1.4,
  loop: false,
  [
    (0, _ready()),
    // The free hand goes to the belt pouch.
    (
      0.25,
      mixPose(_stanceLegs(lift: -0.05), _swordBack, {
        'spine': (4, 10, 0),
        'chest': (2, 12, 0),
        'neck': (0, -8, 0),
        'head': (6, -14, 0),
        'upperArmL': (12, 0, 12),
        'lowerArmL': (-92, 0, -42),
      }),
    ),
    // Winds back, the body turning with it.
    (
      0.52,
      mixPose(_stanceLegs(lift: -0.07, z: -0.03), _swordBack, {
        'spine': (-4, 24, 0),
        'chest': (-4, 20, 0),
        'neck': (0, -16, 0),
        'head': (0, -26, 0),
        'upperArmL': (-40, 0, 110),
        'lowerArmL': (-110, 0, 0),
        'handL': (-20, 0, 0),
      }),
    ),
    // The throw: overarm, the weight onto the front foot.
    (
      0.72,
      mixPose(_stanceLegs(lift: -0.1, z: 0.06), _swordBack, {
        'spine': (14, -16, 0),
        'chest': (6, -12, 0),
        'neck': (0, 4, 0),
        'head': (-2, 8, 0),
        'upperArmL': (-112, 0, 12),
        'lowerArmL': (-8, 0, 0),
        'handL': (20, 0, 0),
      }),
    ),
    (
      0.9,
      mixPose(_stanceLegs(lift: -0.1, z: 0.06), _swordBack, {
        'spine': (16, -18, 0),
        'chest': (6, -12, 0),
        'neck': (0, 4, 0),
        'head': (-4, 8, 0),
        'upperArmL': (-78, 0, 18),
        'lowerArmL': (-14, 0, 0),
        'handL': (26, 0, 0),
      }),
    ),
    (1.4, _ready()),
  ],
);

/// Chanting a spell (the charge before a cast): the free hand up before
/// the chest, palm out, the fingers working; the head bowed over it, the
/// body rocking a little; the sword back out of the way.
Pose _chant({double lift = -0.06, double rock = 0, double hand = 0}) =>
    mixPose(_stanceLegs(lift: lift), _swordBack, {
      'spine': (6 + rock, 2, 0),
      'chest': (4 + rock * 0.5, 4, 0),
      'neck': (6, 0, 0),
      'head': (12, -4, 0),
      'upperArmL': (-40 + hand, 0, 16),
      'lowerArmL': (-80 - hand, 0, -10),
      'handL': (-34 + hand * 1.5, 0, 0),
    });

final _castChant = Move('castChant', 'Chanting a spell (loop; sword)', 1.6, [
  (0, _chant()),
  (0.4, _chant(lift: -0.068, rock: 2, hand: -6)),
  (0.8, _chant(lift: -0.062, rock: 0, hand: 4)),
  (1.2, _chant(lift: -0.07, rock: 2, hand: -4)),
  (1.6, _chant()),
]);

/// Using an item (a potion): the free hand to the belt pouch, then the
/// bottle held up high and out ahead, the face looking up at it as it
/// works, then down and back to the stance; the sword back out of the
/// way. (The stage puts the potion in the left hand: potion_prop.dart.)
final _useItem = Move(
  'useItem',
  'Use an item, a potion held up (once; sword)',
  1.9,
  loop: false,
  [
    (0, _ready()),
    // The free hand goes to the belt pouch.
    (
      0.3,
      mixPose(_stanceLegs(lift: -0.05), _swordBack, {
        'spine': (4, 10, 0),
        'chest': (2, 12, 0),
        'neck': (0, -8, 0),
        'head': (8, -14, 0),
        'upperArmL': (12, 0, 12),
        'lowerArmL': (-92, 0, -42),
      }),
    ),
    // Up it goes: high and a little ahead, the face following it.
    (
      0.7,
      mixPose(_stanceLegs(lift: -0.03), _swordBack, {
        'spine': (-5, 4, 0),
        'chest': (-7, 6, 0),
        'neck': (-6, 0, 0),
        'head': (-14, -6, 0),
        'upperArmL': (-140, 0, 40),
        'lowerArmL': (-20, 0, 0),
        'handL': (-6, 0, 0),
      }),
    ),
    // Held up while it works.
    (
      1.15,
      mixPose(_stanceLegs(lift: -0.035), _swordBack, {
        'spine': (-6, 4, 0),
        'chest': (-8, 6, 0),
        'neck': (-6, 0, 0),
        'head': (-16, -6, 0),
        'upperArmL': (-144, 0, 38),
        'lowerArmL': (-24, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    (
      1.45,
      mixPose(_stanceLegs(lift: -0.045), _swordBack, {
        'spine': (2, 6, 0),
        'chest': (0, 8, 0),
        'neck': (0, -4, 0),
        'head': (2, -10, 0),
        'upperArmL': (-70, 0, 18),
        'lowerArmL': (-70, 0, 0),
        'handL': (-10, 0, 0),
      }),
    ),
    (1.9, _ready()),
  ],
);

/// The stance's legs with both feet skidded [skid] metres back (the hips
/// [z] over from the feet's first place).
Pose _skidLegs(double skid, {double lift = -0.045, double z = 0}) =>
    _plant(zL: _fL + skid, zR: _fR + skid, lift: lift, z: z, splay: 5);

/// Getting hit, as it read first: the snap back (0.14 s) and the winded
/// fold (0.4 s) the status moves hold (moves_remix.dart); not played
/// itself.
final _hitPoses = Move(
  'hitPoses',
  'Getting hit, the status poses',
  1.0,
  loop: false,
  [
    (0, _ready()),
    // The blow lands: the body snaps back and down, the arms fly.
    (
      0.14,
      mixPose(_stanceLegs(lift: -0.1, z: -0.07), {
        'spine': (-18, 14, 0),
        'chest': (-10, 10, 0),
        'neck': (-8, -8, 0),
        'head': (-22, -14, 0),
        'upperArmL': (-24, 0, 44),
        'lowerArmL': (-60, 0, 0),
        'upperArmR': (16, 0, -40),
        'lowerArmR': (-40, 0, 0),
      }),
    ),
    // Folds over it, winded (not so far the shield meets the knees).
    (
      0.4,
      mixPose(_stanceLegs(lift: -0.07, z: -0.045), {
        'spine': (8, 12, 0),
        'chest': (5, 10, 0),
        'neck': (6, -8, 0),
        'head': (10, -12, 0),
        'upperArmL': (-30, 0, 24),
        'lowerArmL': (-96, 0, 0),
        'upperArmR': (4, 0, -22),
        'lowerArmR': (-50, 0, 0),
      }),
    ),
    (1.0, _ready()),
  ],
);

/// [_hitPoses] as the status moves play them.
final Move hitStatusPoses = humanMove(_hitPoses);

/// Getting hit, readable at the battle camera's distance: no wind-up (a
/// blow is not seen coming: [humanMove]), the blow lands in a frame or
/// two. The head and the chest snap back and twist away, the arms fly
/// up and out, both feet skid back a hand's width; a winded fold over
/// it, and back into the stance, the feet sliding back to their place.
final _hit = Move(
  'hit',
  'Getting hit (once; sword, shield)',
  0.9,
  loop: false,
  [
    (0, _ready()),
    // The blow lands: thrown back and turned away, the arms flung.
    (
      0.05,
      mixPose(_skidLegs(-0.04, lift: -0.07, z: -0.1), {
        'spine': (-22, 22, -6),
        'chest': (-14, 16, -4),
        'neck': (-12, -6, 0),
        'head': (-30, -10, 8),
        'upperArmL': (-16, 0, 56),
        'lowerArmL': (-44, 0, 0),
        'upperArmR': (26, 0, -52),
        'lowerArmR': (-28, 0, 0),
      }),
    ),
    // The skid: carried back on both feet, still thrown back.
    (
      0.16,
      mixPose(_skidLegs(-0.12, lift: -0.09, z: -0.17), {
        'spine': (-20, 22, -6),
        'chest': (-12, 16, -4),
        'neck': (-10, -6, 0),
        'head': (-24, -12, 6),
        'upperArmL': (-18, 0, 50),
        'lowerArmL': (-50, 0, 0),
        'upperArmR': (22, 0, -46),
        'lowerArmR': (-34, 0, 0),
      }),
    ),
    // Winded: folds over it, low, the arms pulled in.
    (
      0.34,
      mixPose(_skidLegs(-0.12, lift: -0.11, z: -0.13), {
        'spine': (10, 12, 0),
        'chest': (6, 8, 0),
        'neck': (6, -8, 0),
        'head': (12, -14, 0),
        'upperArmL': (-34, 0, 22),
        'lowerArmL': (-96, 0, 0),
        'upperArmR': (-2, 0, -20),
        'lowerArmR': (-56, 0, 0),
      }),
    ),
    // Up again where the skid left it.
    (0.55, mixPose(_skidLegs(-0.1, lift: -0.06, z: -0.1), _readyBody)),
    (0.9, _ready()),
  ],
);

/// A heavy blow: the hit, bigger. Thrown further back and round, the
/// arms flung wide, a long skid; the knees give and it staggers,
/// swaying to the side, before it rights itself and slides back to its
/// place.
final _hitHeavy = Move(
  'hitHeavy',
  'Heavy hit, knocked staggering (once; sword, shield)',
  1.5,
  loop: false,
  [
    (0, _ready()),
    (
      0.05,
      mixPose(_skidLegs(-0.06, lift: -0.08, z: -0.15), {
        'spine': (-28, 26, -8),
        'chest': (-18, 18, -6),
        'neck': (-14, -6, 0),
        'head': (-34, -12, 10),
        'upperArmL': (-24, 0, 68),
        'lowerArmL': (-34, 0, 0),
        'upperArmR': (34, 0, -64),
        'lowerArmR': (-20, 0, 0),
      }),
    ),
    (
      0.24,
      mixPose(_skidLegs(-0.24, lift: -0.12, z: -0.32), {
        'spine': (-24, 26, -8),
        'chest': (-16, 18, -6),
        'neck': (-12, -6, 0),
        'head': (-28, -14, 8),
        'upperArmL': (-24, 0, 60),
        'lowerArmL': (-44, 0, 0),
        'upperArmR': (28, 0, -56),
        'lowerArmR': (-28, 0, 0),
      }),
    ),
    // The knees give: low, folded over, staggering.
    (
      0.46,
      mixPose(_skidLegs(-0.24, lift: -0.16, z: -0.26), {
        'spine': (14, 14, 4),
        'chest': (8, 10, 2),
        'neck': (8, -6, 0),
        'head': (16, -12, -4),
        'upperArmL': (-38, 0, 26),
        'lowerArmL': (-98, 0, 0),
        'upperArmR': (-4, 0, -26),
        'lowerArmR': (-62, 0, 0),
      }),
    ),
    // Swaying to the side as it catches its balance.
    (
      0.7,
      mixPose(
        _plant(
          zL: _fL - 0.24,
          zR: _fR - 0.24,
          lift: -0.13,
          x: 0.035,
          z: -0.27,
          splay: 5,
        ),
        {
          'spine': (8, 10, 8),
          'chest': (4, 10, 5),
          'neck': (4, -8, -4),
          'head': (6, -14, -8),
          'upperArmL': (-40, 0, 24),
          'lowerArmL': (-92, 0, 0),
          'upperArmR': (-8, 0, -30),
          'lowerArmR': (-50, 0, 0),
        },
      ),
    ),
    // Upright again, where the skid left it.
    (1.0, mixPose(_skidLegs(-0.22, lift: -0.06, z: -0.22), _readyBody)),
    (1.5, _ready()),
  ],
);

/// Braced behind the shield: the fore arm up before the face, the head
/// tucked, low in the knees, the sword back.
Pose _brace({double lift = -0.13, double z = -0.02, double shake = 0}) =>
    mixPose(_stanceLegs(lift: lift, z: z), {
      'spine': (12 + shake, 14, 0),
      'chest': (6, 12, 0),
      'neck': (6, -8, 0),
      'head': (12, -12, 0),
      'upperArmL': (-72, 0, 2),
      'lowerArmL': (-104 - 2 * shake, 0, 20),
      'upperArmR': (24, 0, -20),
      'lowerArmR': (-40, 0, 0),
    });

final _guard = Move('guard', 'Guard (loop; sword, shield)', 2.0, [
  (0, _brace()),
  (0.5, _brace(lift: -0.138, shake: 1)),
  (1.0, _brace(lift: -0.132, z: -0.025, shake: -0.5)),
  (1.5, _brace(lift: -0.14, shake: 1.2)),
  (2.0, _brace()),
]);

/// Proud: the sword lowered at the side, point down and out ahead (on
/// the shoulder it lay against the head), the free hand on the hip, chin
/// up, the weight on the right leg.
Pose _proud([double chin = 0]) => mixPose(standPose, onRight(1), {
  'upperArmR': (-6, 0, -26),
  'lowerArmR': (-24, 0, 0),
  'handR': (45, 0, 0),
  'upperArmL': (20, 0, 40),
  'lowerArmL': (-80, 0, -45),
  'spine': (-4, -6, 0),
  'chest': (-4, -8, 0),
  'neck': (-4, 4, 0),
  'head': (-10 + chin, 6, -4),
});

final _victory = Move(
  'victory',
  'Victory pose (once; sword)',
  2.8,
  loop: false,
  [
    (
      0,
      mixPose(standPose, _callLegs(lift: -0.02), {
        'upperArmR': (0, 0, -16),
        'handR': (20, 0, 0),
      }),
    ),
    // A dip, then the sword thrust at the sky.
    (
      0.3,
      mixPose(_callLegs(lift: -0.08, z: -0.02), {
        'spine': (10, 0, 0),
        'chest': (6, 0, 0),
        'head': (6, 0, 0),
        'upperArmL': (-20, 0, 24),
        'lowerArmL': (-70, 0, 0),
        // (out from the hip: the blade clear of the thigh)
        'upperArmR': (8, 0, -36),
        'lowerArmR': (-30, 0, 0),
        'handR': (30, 0, 0),
      }),
    ),
    (
      0.55,
      mixPose(_callLegs(lift: -0.002, z: 0.01), {
        'spine': (-10, 0, 0),
        'chest': (-10, 0, 0),
        'neck': (-8, 0, 0),
        'head': (-20, 0, 0),
        'upperArmL': (-10, 0, 46),
        'lowerArmL': (-30, 0, 0),
        'upperArmR': (-12, 0, -168),
        'lowerArmR': (-12, 0, 0),
        'handR': (-20, 0, 0),
      }),
    ),
    (
      1.2,
      mixPose(_callLegs(lift: -0.006, z: 0.01), {
        'spine': (-9, 0, 0),
        'chest': (-9, 0, 0),
        'neck': (-8, 0, 0),
        'head': (-18, 0, -4),
        'upperArmL': (-10, 0, 44),
        'lowerArmL': (-30, 0, 0),
        'upperArmR': (-10, 0, -166),
        'lowerArmR': (-14, 0, 0),
        'handR': (-20, 0, 0),
      }),
    ),
    // Lowered onto the shoulder, the hand to the hip: proud.
    (1.75, _proud(4)),
    (2.3, _proud()),
    (2.8, _proud()),
  ],
);

// ------------------------------------------------------------------ down

/// Flat on the back: the hips turned over, the legs loose, the arms out.
Pose _onBack({double head = 6, double roll = 20, double arms = 68}) => {
  'hips': (-90, 0, 0),
  'lift': (-0.63, 0, 0),
  'upperLegL': (-12, 0, 6),
  'upperLegR': (-6, 0, -8),
  'lowerLegL': (18, 0, 0),
  'lowerLegR': (10, 0, 0),
  'footL': (-16, 0, 0),
  'footR': (-20, 0, 0),
  'upperArmL': (2, 0, arms),
  'upperArmR': (-2, 0, -arms + 8),
  'lowerArmL': (-14, 0, 0),
  'lowerArmR': (-30, 0, 0),
  'neck': (2, roll * 0.3, 0),
  'head': (head, roll, 0),
};

final _ko = Move('ko', 'Knocked out (once; sword, shield)', 2.0, loop: false, [
  (0, mixPose(standPose, _callLegs(lift: -0.02))),
  // The blow: back and up on the toes of the mind, the arms thrown.
  (
    0.28,
    mixPose(_callLegs(lift: -0.05, z: -0.04), {
      'spine': (-14, 0, 0),
      'chest': (-8, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-18, 0, 0),
      'upperArmL': (-30, 0, 50),
      'lowerArmL': (-40, 0, 0),
      'upperArmR': (-30, 0, -50),
      'lowerArmR': (-40, 0, 0),
    }),
  ),
  // The knees go.
  (
    0.7,
    mixPose(_callLegs(lift: -0.3, z: -0.1), {
      'spine': (18, 0, 0),
      'chest': (10, 0, 0),
      'neck': (10, 0, 0),
      'head': (20, 0, 0),
      'upperArmL': (-16, 0, 14),
      'lowerArmL': (-30, 0, 0),
      'upperArmR': (-16, 0, -14),
      'lowerArmR': (-30, 0, 0),
    }),
  ),
  // Over backwards.
  (
    1.1,
    {
      'hips': (-45, 0, 0),
      'lift': (-0.4, 0, 0),
      'upperLegL': (-40, 0, 6),
      'upperLegR': (-36, 0, -6),
      'lowerLegL': (54, 0, 0),
      'lowerLegR': (50, 0, 0),
      'footL': (-10, 0, 0),
      'footR': (-14, 0, 0),
      'spine': (6, 0, 0),
      'chest': (4, 0, 0),
      'head': (10, 0, 0),
      'upperArmL': (-6, 0, 50),
      'upperArmR': (-6, 0, -50),
      'lowerArmL': (-20, 0, 0),
      'lowerArmR': (-20, 0, 0),
    },
  ),
  // Lands flat, the head rolling to the side as it settles.
  (1.45, _onBack(head: 12, roll: 6, arms: 74)),
  (2.0, _onBack()),
]);

final _koLying = Move('koLying', 'Knocked out, lying (loop)', 3.2, [
  (0, _onBack()),
  (
    1.6,
    mixPose(_onBack(head: 5, roll: 17), {
      'chest': (-1.5, 0, 0),
      'upperArmL': (0, 0, 1),
      'upperArmR': (0, 0, -1),
    }),
  ),
  (3.2, _onBack()),
]);

/// Face down, still: one arm flung up past the head, the other along
/// the side, one knee drawn a little, the head turned on its cheek.
const _faceDown = <String, (double, double, double)>{
  'hips': (90, 0, 0),
  'lift': (-0.65, 0, 0),
  'spine': (-4, 0, 0),
  'chest': (-4, 0, 0),
  'neck': (-6, 30, 0),
  'head': (-14, 46, 0),
  'upperArmR': (-150, 0, -24),
  'lowerArmR': (-24, 0, 0),
  'handR': (-10, 0, 0),
  'upperArmL': (22, 0, 14),
  'lowerArmL': (-10, 0, 0),
  'upperLegL': (-20, 0, 12),
  'lowerLegL': (34, 0, 0),
  'upperLegR': (4, 0, -4),
  'lowerLegR': (8, 0, 0),
  'footL': (-30, 0, 0),
  'footR': (40, 0, 0),
};

final _dead = Move('dead', 'Dead (loop; still)', 3.0, [
  (0, _faceDown),
  (3.0, _faceDown),
]);

final _revive = Move('revive', 'Revive, getting up (once)', 3.0, loop: false, [
  (0, _onBack()),
  // Comes to: the head lifts, a hand to the floor.
  (
    0.5,
    mixPose(_onBack(head: -4, roll: 10, arms: 50), {
      'spine': (6, 0, 0),
      'chest': (6, 0, 0),
    }),
  ),
  // Sits up, propped on the arms, the knees drawing up.
  (
    1.05,
    {
      'hips': (-18, 0, 0),
      'lift': (-0.68, 0, 0),
      'upperLegL': (-78, 0, 8),
      'upperLegR': (-70, 0, -8),
      'lowerLegL': (30, 0, 0),
      'lowerLegR': (22, 0, 0),
      'footL': (-40, 0, 0),
      'footR': (-44, 0, 0),
      'spine': (12, 0, 0),
      'chest': (8, 0, 0),
      'neck': (4, 0, 0),
      'head': (6, 0, 0),
      'upperArmL': (44, 0, 24),
      'upperArmR': (44, 0, -24),
      'lowerArmL': (-16, 0, 0),
      'lowerArmR': (-16, 0, 0),
    },
  ),
  // The feet drawn in, the knees up by the chest.
  (
    1.4,
    {
      'hips': (-8, 0, 0),
      'lift': (-0.56, 0, 0),
      'upperLegL': (-96, 0, 10),
      'upperLegR': (-90, 0, -10),
      'lowerLegL': (100, 0, 0),
      'lowerLegR': (94, 0, 0),
      'footL': (-4, 0, 0),
      'footR': (-6, 0, 0),
      'spine': (18, 0, 0),
      'chest': (8, 0, 0),
      'neck': (2, 0, 0),
      'head': (2, 0, 0),
      'upperArmL': (24, 0, 24),
      'upperArmR': (24, 0, -24),
      'lowerArmL': (-30, 0, 0),
      'lowerArmR': (-30, 0, 0),
    },
  ),
  // Rocks up into a squat, the hands on the knees.
  (
    1.8,
    mixPose(_plant(zL: 0.1, zR: -0.02, lift: -0.44, z: -0.1, splay: 8), {
      'spine': (30, 0, 0),
      'chest': (10, 0, 0),
      'neck': (-4, 0, 0),
      'head': (-8, 0, 0),
      'upperArmL': (-50, 0, 12),
      'lowerArmL': (-56, 0, 0),
      'upperArmR': (-46, 0, -12),
      'lowerArmR': (-60, 0, 0),
    }),
  ),
  // Pushes up to standing.
  (
    2.3,
    mixPose(_plant(zL: 0.1, zR: -0.02, lift: -0.16, z: -0.02), {
      'spine': (16, 0, 0),
      'chest': (6, 0, 0),
      'head': (-4, 0, 0),
      'upperArmL': (-20, 0, 14),
      'lowerArmL': (-40, 0, 0),
      'upperArmR': (-14, 0, -14),
      'lowerArmR': (-40, 0, 0),
    }),
  ),
  (3.0, mixPose(standPose, _plant(zL: 0.1, zR: -0.02, lift: -0.01))),
]);

// ----------------------------------------------------------- limit breaks

// (moves_limit.dart: weapon flourishes, one per loadout.)

/// The fighting stance's legs, the feet planted (for moves_limit.dart).
Pose stanceLegs({double lift = -0.045, double z = 0}) =>
    _stanceLegs(lift: lift, z: z);

/// Off the floor, the legs tucked [up] (for moves_limit.dart).
Pose airLegs(double up, double lift) => _air(up, lift);

// ----------------------------------------------------------------- world

final _lookAround = Move('lookAround', 'Look around (loop)', 4.4, [
  (0, mixPose(standPose, {'slide': (0, 0, 0)})),
  (
    0.9,
    mixPose(standPose, {
      'slide': (0.016, 0, 0),
      'chest': (0, 14, 0),
      'neck': (0, 12, 0),
      'head': (-2, 44, 0),
    }),
  ),
  (
    1.6,
    mixPose(standPose, {
      'slide': (0.016, 0, 0),
      'chest': (0, 12, 0),
      'neck': (0, 12, 0),
      'head': (-5, 38, 2),
    }),
  ),
  (
    2.6,
    mixPose(standPose, {
      'slide': (-0.016, 0, 0),
      'chest': (0, -14, 0),
      'neck': (0, -12, 0),
      'head': (-2, -44, 0),
    }),
  ),
  (
    3.3,
    mixPose(standPose, {
      'slide': (-0.016, 0, 0),
      'chest': (0, -12, 0),
      'neck': (0, -12, 0),
      'head': (-5, -38, -2),
    }),
  ),
  (4.4, mixPose(standPose, {'slide': (0, 0, 0)})),
]);

/// Leaning in, the free hand to the chin.
Pose _peer(Map<String, (double, double, double)> head) =>
    mixPose(_plant(zL: 0.04, zR: -0.04, lift: -0.03, z: 0.03), {
      'spine': (16, 0, 0),
      'chest': (6, 0, 0),
      'upperArmL': (-42, 0, 22),
      'lowerArmL': (-126, 0, -4),
      'upperArmR': (-4, 0, -8),
      'lowerArmR': (-24, 0, 0),
    }, head);

final _inspect = Move('inspect', 'Inspect (once)', 2.6, loop: false, [
  (0, mixPose(standPose, _plant(zL: 0.04, zR: -0.04, lift: -0.01))),
  (0.5, _peer({'neck': (4, 0, 0), 'head': (10, 0, 0)})),
  (1.0, _peer({'neck': (4, 4, 0), 'head': (12, 16, -9)})),
  (1.55, _peer({'neck': (4, -4, 0), 'head': (8, -12, 7)})),
  (1.95, _peer({'neck': (6, 0, 0), 'head': (22, 0, 0)})),
  (2.6, mixPose(standPose, _plant(zL: 0.04, zR: -0.04, lift: -0.01))),
]);

/// Down at a chest: feet apart, the hips back and low.
Pose _atChest(double lift, double back, Pose body) =>
    mixPose(_plant(zL: 0.02, zR: -0.02, lift: lift, z: -back, splay: 9), body);

final _openChest = Move('openChest', 'Open a chest (once)', 3.4, loop: false, [
  (0, mixPose(standPose, _plant(zL: 0.02, zR: -0.02, lift: -0.01, splay: 9))),
  // Down to the lid, both hands reaching for it.
  (
    0.28,
    _atChest(-0.17, 0.05, {
      'spine': (18, 0, 0),
      'chest': (6, 0, 0),
      'head': (6, 0, 0),
      'upperArmL': (-30, 0, 12),
      'upperArmR': (-30, 0, -12),
      'lowerArmL': (-20, 0, 0),
      'lowerArmR': (-20, 0, 0),
    }),
  ),
  (
    0.55,
    _atChest(-0.38, 0.1, {
      'spine': (32, 0, 0),
      'chest': (10, 0, 0),
      'neck': (-2, 0, 0),
      'head': (6, 0, 0),
      'upperArmL': (-56, 0, 14),
      'upperArmR': (-56, 0, -14),
      'lowerArmL': (-16, 0, 0),
      'lowerArmR': (-16, 0, 0),
    }),
  ),
  (
    0.9,
    _atChest(-0.4, 0.1, {
      'spine': (34, 0, 0),
      'chest': (10, 0, 0),
      'neck': (-2, 0, 0),
      'head': (8, 0, 0),
      'upperArmL': (-62, 0, 14),
      'upperArmR': (-62, 0, -14),
      'lowerArmL': (-30, 0, 0),
      'lowerArmR': (-30, 0, 0),
    }),
  ),
  // The lid swings up and over; the body leans back from it.
  (
    1.35,
    _atChest(-0.3, 0.08, {
      'spine': (6, 0, 0),
      'chest': (-4, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-8, 0, 0),
      'upperArmL': (-118, 0, 16),
      'upperArmR': (-118, 0, -16),
      'lowerArmL': (-34, 0, 0),
      'lowerArmR': (-34, 0, 0),
    }),
  ),
  // Up with the prize held out before the chest...
  (
    1.9,
    _atChest(-0.02, 0.0, {
      'spine': (2, 0, 0),
      'neck': (4, 0, 0),
      'head': (14, 0, 0),
      'upperArmL': (-70, 0, 12),
      'upperArmR': (-70, 0, -12),
      'lowerArmL': (-40, 0, -14),
      'lowerArmR': (-40, 0, 14),
    }),
  ),
  // ...and up over the head, the face lifting to it.
  (
    2.35,
    _atChest(-0.004, 0.0, {
      'spine': (-6, 0, 0),
      'chest': (-6, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-16, 0, 0),
      'upperArmL': (-162, 0, 18),
      'upperArmR': (-162, 0, -18),
      'lowerArmL': (-12, 0, -8),
      'lowerArmR': (-12, 0, 8),
    }),
  ),
  (
    2.85,
    _atChest(-0.008, 0.0, {
      'spine': (-5, 0, 0),
      'chest': (-6, 0, 0),
      'neck': (-6, 0, 0),
      'head': (-14, 0, 0),
      'upperArmL': (-160, 0, 18),
      'upperArmR': (-160, 0, -18),
      'lowerArmL': (-14, 0, -8),
      'lowerArmR': (-14, 0, 8),
    }),
  ),
  (3.4, mixPose(standPose, _plant(zL: 0.02, zR: -0.02, lift: -0.01, splay: 9))),
]);

final _pickUp = Move('pickUp', 'Pick up (once)', 2.2, loop: false, [
  (0, mixPose(standPose, _plant(zL: 0.1, zR: -0.1, lift: -0.01))),
  // Bends down to it, the left hand reaching.
  (
    0.55,
    mixPose(_plant(zL: 0.1, zR: -0.1, lift: -0.3, z: -0.08), {
      'spine': (40, 0, 0),
      'chest': (14, 0, 0),
      'neck': (4, 0, 0),
      'head': (16, 0, 0),
      'upperArmL': (-72, 0, 10),
      'lowerArmL': (-10, 0, 0),
      'upperArmR': (-10, 0, -10),
      'lowerArmR': (-30, 0, 0),
    }),
  ),
  (
    0.85,
    mixPose(_plant(zL: 0.1, zR: -0.1, lift: -0.34, z: -0.08), {
      'spine': (46, 0, 0),
      'chest': (14, 0, 0),
      'neck': (4, 0, 0),
      'head': (14, 0, 0),
      'upperArmL': (-96, 0, 8),
      'lowerArmL': (-6, 0, 0),
      'handL': (20, 0, 0),
      'upperArmR': (-10, 0, -10),
      'lowerArmR': (-30, 0, 0),
    }),
  ),
  // Up with it, to have a look.
  (
    1.3,
    mixPose(_plant(zL: 0.1, zR: -0.1, lift: -0.06, z: -0.01), {
      'spine': (8, 0, 0),
      'chest': (2, 0, 0),
      'neck': (4, 0, 0),
      'head': (10, 0, 0),
      'upperArmL': (-56, 0, 16),
      'lowerArmL': (-96, 0, 0),
      'handL': (-10, 0, 0),
      'upperArmR': (-2, 0, -8),
      'lowerArmR': (-20, 0, 0),
    }),
  ),
  (
    1.7,
    mixPose(_plant(zL: 0.1, zR: -0.1, lift: -0.02), {
      'spine': (4, 0, 0),
      'neck': (6, 0, 0),
      'head': (16, 6, -4),
      'upperArmL': (-50, 0, 18),
      'lowerArmL': (-112, 0, 0),
      'handL': (-14, 0, 0),
      'upperArmR': (-2, 0, -8),
      'lowerArmR': (-20, 0, 0),
    }),
  ),
  (2.2, mixPose(standPose, _plant(zL: 0.1, zR: -0.1, lift: -0.01))),
]);

/// Against a wall on the left: the shoulder on it, the arms folded (laid
/// over each other by hand_place.dart), the weight on the near leg.
Pose _wall([double turn = 0]) => {
  'slide': (0.08, 0, 0),
  'lift': (-0.016, 0, 0),
  'spine': (0, 0, -9),
  'chest': (2, 0, -5),
  'neck': (0, turn * 0.4, 3),
  'head': (-2, turn, 6),
  'upperArmL': (-40, 0, -28),
  'lowerArmL': (-100, 0, -35),
  'upperArmR': (-45, 0, 28),
  'lowerArmR': (-100, 0, 35),
};

final _leanWall = Move('leanWall', 'Lean on a wall (loop)', 4.2, [
  (0, _wall()),
  (1.4, mixPose(_wall(26), {'chest': (-1.5, 0, 0)})),
  (2.6, mixPose(_wall(20), {'chest': (-1.5, 0, 0)})),
  (4.2, _wall()),
]);

Pose _slump(double k) => {
  'slide': (0.012 * k, 0, 0),
  'lift': (-0.008, 0, 0),
  'spine': (10, 0, 0),
  'chest': (8 + 2 * k, 0, 0),
  'neck': (10, 0, 0),
  'head': (22 + 5 * k, 0, 3 * k),
  'upperArmL': (6, 0, 5),
  'upperArmR': (6, 0, -5),
  'lowerArmL': (-8, 0, 0),
  'lowerArmR': (-8, 0, 0),
};

final _sad = Move('sad', 'Sad (loop)', 3.4, [
  (0, _slump(0)),
  (1.7, _slump(1)),
  (3.4, _slump(0)),
]);

/// Asleep on the left side, curled up, the hands under the cheek.
Pose _asleep([double breath = 0]) => {
  'hips': (0, 0, 84),
  'lift': (-0.6, 0, 0),
  'spine': (12, 0, 0),
  'chest': (8 - 1.5 * breath, 0, 0),
  'neck': (6, 0, 0),
  'head': (10, 0, -8),
  'upperLegL': (-62, 0, 6),
  'upperLegR': (-70, 0, -2),
  'lowerLegL': (84, 0, 0),
  'lowerLegR': (92, 0, 0),
  'footL': (30, 0, 0),
  'footR': (34, 0, 0),
  'upperArmL': (-60, 0, 10),
  'lowerArmL': (-130, 0, 0),
  'upperArmR': (-70, 0, -12),
  'lowerArmR': (-124, 0, 0),
};

final _sleep = Move('sleep', 'Sleep (loop)', 4.0, [
  (0, _asleep()),
  (2.0, _asleep(1)),
  (4.0, _asleep()),
]);

// --------------------------------------------------------------- the set

/// The battle moves: three idles, the attacks, support, getting hit, the
/// guard and the victory pose.
final jrpgBattle = <Move>[
  _battleIdle,
  _battleIdleHigh,
  _battleIdleEase,
  _attack,
  _castMagic,
  _special,
  _summon,
  _defendMagic,
  _heal,
  _throwItem,
  _castChant,
  _useItem,
  _hit,
  _hitHeavy,
  _guard,
  _victory,
];

/// Going down and getting back up.
final jrpgDown = <Move>[_ko, _koLying, _dead, _revive];

/// Limit breaks: weapon flourishes (moves_limit.dart), as a sword plays
/// them; each loadout plays its own ([limitMove]).
final jrpgLimit = <Move>[for (final id in limitIds) limitMove(id, null)];

/// World life, new here. [jrpgWorldBorrowed] lists the older moves that
/// belong on the same page.
final jrpgWorld = <Move>[
  _lookAround,
  _inspect,
  _openChest,
  _pickUp,
  _leanWall,
  _sad,
  _sleep,
];

/// Older moves that are world life too (talking, nodding, a shrug, waves,
/// sitting, cheering, startled): the Moves page lists them with the new.
const jrpgWorldBorrowed = [
  'talk', 'nod', 'shake', 'shrug', 'wave', 'bigWave', 'sit', 'cheer', //
  'think', 'startled', 'joyHop',
];

/// Moves that lie on the floor (the hips are not lifted to keep the soles
/// out of it, and the arms lie as posed). Falling and getting up keep the
/// usual rule: the hips rise where a sole or a knee would dip.
const onFloorMoves = {'koLying', 'dead', 'sleep'};

/// Every JRPG move, as keyed (the catalogue plays them with [humanMove]).
final jrpgKeyed = <Move>[...jrpgBattle, ...jrpgDown, ...jrpgWorld];

/// The JRPG moves as played: our keys with a body's timing, and the
/// limit breaks (already timed).
final jrpgMoves = <Move>[for (final m in jrpgKeyed) humanMove(m), ...jrpgLimit];
