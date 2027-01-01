// Ways of walking for different people: looping walks with a manner of
// their own, for any character in place of `walk`. Like the goofy walks
// (moves_goofy.dart), each is moves_gait.dart's walk worked out from where
// the feet go, so the standing foot does not slide, with its own steps and
// its own trunk and arms.
import 'dart:math' as math;

import 'moves.dart';
import 'moves_gait.dart';
import 'moves_goofy.dart';

/// Their ids.
const walkerIds = [
  'walkStroll',
  'walkJaunty',
  'walkTough',
  'walkStooped',
  'walkElegant',
  'walkCatwalk',
  'walkPockets',
  'walkTalk',
  'walkHelmet',
  'walkArmsOut',
  'walkHandLeft',
  'walkHandRight',
  'runFlail',
];

/// They all go on the spot, the root moved at `rootSpeed`.
const walkerRoot = <String, String>{
  'walkStroll': 'speed',
  'walkJaunty': 'speed',
  'walkTough': 'speed',
  'walkStooped': 'speed',
  'walkElegant': 'speed',
  'walkCatwalk': 'speed',
  'walkPockets': 'speed',
  'walkTalk': 'speed',
  'walkHelmet': 'speed',
  'walkArmsOut': 'speed',
  'walkHandLeft': 'speed',
  'walkHandRight': 'speed',
  'runFlail': 'speed',
};

/// Hands in the pockets: nothing moves them off the clothes again.
const walkerPocketed = {'walkPockets', 'walkPocket'};

double _wave(double p) => math.cos(2 * math.pi * p);

/// A walk's steps, all of a kind but for what is named.
Gait _steps({
  required double speed,
  double onFloor = 0.58,
  required double reach,
  double heelOff = 32,
  double strike = -16,
  double clearance = 0.055,
  double high = 0.815,
  double dip = 0.032,
  double dipAt = 0.1,
  double turn = 7,
  double kick = 0.15,
  double pullBack = 0.5,
  double lean = 0,
}) => Gait(
  speed: speed,
  onFloor: onFloor,
  reach: reach,
  heelOff: heelOff,
  strike: strike,
  clearance: clearance,
  high: high,
  dip: dip,
  dipAt: dipAt,
  turn: turn,
  lean: lean,
  armSwing: 0,
  elbow: 0,
  elbowSwing: 0,
  armOut: 0,
  kick: kick,
  pullBack: pullBack,
);

/// The hips rolled by [roll] degrees (the left one up) with the legs kept
/// under them, and each foot set [narrow] degrees in from under its hip (a
/// model's walk goes along one line).
Pose _hips(double roll, {double narrow = 0}) => {
  'hips': (0, 0, roll),
  'upperLegL': (0, 0, -roll - narrow),
  'upperLegR': (0, 0, -roll + narrow),
  'footL': (0, 0, narrow),
  'footR': (0, 0, -narrow),
  'spine': (0, 0, -roll * 1.3),
};

Pose _and(Pose a, Pose b) => {
  ...a,
  for (final MapEntry(:key, :value) in b.entries)
    key: (
      (a[key]?.$1 ?? 0) + value.$1,
      (a[key]?.$2 ?? 0) + value.$2,
      (a[key]?.$3 ?? 0) + value.$3,
    ),
};

/// Out for a stroll: short slow steps, the arms hardly swinging, a look
/// off to the side now and then.
Move _stroll() => gaitOver(
  'walkStroll',
  'Walk: a slow stroll, looking about',
  1.3,
  cycles: 3,
  _steps(speed: 1.0, onFloor: 0.61, reach: 0.235, heelOff: 27, turn: 5),
  trunk: (p) {
    final roll = _wave(p - 0.05);
    final look = roundAt(const [
      (0.0, (0, 0, 0)),
      (0.2, (-3, 30, 3)),
      (0.42, (-3, 33, 3)),
      (0.58, (2, 2, 0)),
      (0.74, (0, -16, -2)),
      (0.9, (1, -4, 0)),
    ], p / 3);
    return {
      'spine': (-1, 0, 1.5 * roll),
      'chest': (-1, 3 * roll + look.$2 * 0.16, 2 * roll),
      'neck': (1, look.$2 * 0.3, -1.5 * roll),
      'head': (look.$1, look.$2 * 0.6 - 3 * roll, look.$3 - 2 * roll),
    };
  },
  arms: (p) => armPair(
    const [(0.04, (-15, 0, -8)), (0.54, (15, 0, -9))],
    const [(0.1, (-20, 0, 0)), (0.6, (-11, 0, 0))],
    p,
  ),
);

/// In a fine mood: brisk and springy, up on the toes, the arms swung high
/// across the front and far out behind.
Move _jaunty() => gaitOver(
  'walkJaunty',
  'Walk: in a fine mood, arms swinging',
  0.96,
  _steps(
    speed: 1.42,
    onFloor: 0.55,
    reach: 0.32,
    heelOff: 46,
    strike: -22,
    clearance: 0.1,
    high: 0.835,
    dip: 0.085,
    dipAt: 0.14,
    turn: 9,
    kick: 0.4,
  ),
  trunk: (p) {
    final side = _wave(p - 0.06), low = _wave(2 * p - 0.18);
    return {
      'spine': (-2 + 1.5 * low, 0, 3 * side),
      'chest': (-4 + 2 * low, 5 * side, 3 * side),
      'neck': (0, -2 * side, -2 * side),
      'head': (-3 - 3 * _wave(2 * p - 0.3), -3 * side, -6 * _wave(p - 0.16)),
    };
  },
  arms: (p) => armPair(
    const [
      (0.03, (-54, 0, 6)),
      (0.28, (-4, 0, -14)),
      (0.53, (42, 0, -26)),
      (0.78, (0, 0, -16)),
    ],
    const [(0.08, (-56, 0, 0)), (0.58, (-14, 0, 0))],
    p,
  ),
);

/// Looking for trouble: wide and heavy, the shoulders rolling, the arms
/// held off the sides with the fists closed.
Move _tough() => gaitOver(
  'walkTough',
  'Walk: tough, shoulders rolling',
  1.16,
  _steps(
    speed: 1.2,
    onFloor: 0.6,
    reach: 0.28,
    heelOff: 28,
    clearance: 0.045,
    high: 0.79,
    dip: 0.05,
    dipAt: 0.12,
    turn: 9,
  ),
  trunk: (p) {
    final side = _wave(p - 0.07), low = _wave(2 * p - 0.14);
    return _and(_hips(0, narrow: -5), {
      'spine': (4, 0, 4 * side),
      'chest': (3 + 2 * low, 10 * side, 5 * side),
      'neck': (3, -4 * side, -3 * side),
      'head': (-8 + 2 * low, -6 * side, -4 * side),
    });
  },
  arms: (p) => armPair(
    const [(0.05, (-20, -24, -25)), (0.55, (20, -24, -30))],
    const [(0.1, (-38, 0, 0)), (0.6, (-24, 0, 0))],
    p,
  ),
);

/// Bent and tired: the back rounded, the head down, the feet hardly
/// leaving the floor, the arms hanging ahead of the body.
Move _stooped() => gaitOver(
  'walkStooped',
  'Walk: stooped and tired, trudging',
  1.28,
  _steps(
    speed: 0.78,
    onFloor: 0.64,
    reach: 0.19,
    heelOff: 20,
    strike: -6,
    clearance: 0.022,
    high: 0.785,
    dip: 0.03,
    dipAt: 0.14,
    turn: 4,
    kick: 0.05,
  ),
  trunk: (p) {
    final side = _wave(p - 0.1), low = _wave(2 * p - 0.2);
    return {
      'spine': (17 + 1.5 * low, 0, 4 * side),
      'chest': (18 + 2 * low, 3 * side, 4 * side),
      'neck': (12, 0, -2 * side),
      'head': (-6 + 4 * _wave(2 * p - 0.32), 0, -3 * side),
    };
  },
  arms: (p) => armPair(
    const [(0.1, (-40, 0, -5)), (0.6, (-28, 0, -7))],
    const [(0.16, (-17, 0, 0)), (0.66, (-10, 0, 0))],
    p,
  ),
);

/// Elegant: tall, long slow steps along one line, the hips swaying, the
/// chin up, the wrists loose.
Move _elegant() => gaitOver(
  'walkElegant',
  'Walk: elegant, unhurried, chin up',
  1.3,
  _steps(
    speed: 1.26,
    onFloor: 0.59,
    reach: 0.31,
    heelOff: 42,
    strike: -12,
    clearance: 0.06,
    high: 0.832,
    dip: 0.045,
    turn: 11,
    kick: 0.25,
  ),
  trunk: (p) {
    final side = _wave(p - 0.05), on = _wave(p - 0.22);
    return _and(_hips(4 * on, narrow: 4), {
      'spine': (-3, -3 * side, 0),
      'chest': (-5, 4 * side, -1.5 * on),
      'neck': (1, 0, 0),
      'head': (-5 + _wave(2 * p - 0.2), -4 * side, 3 * _wave(p - 0.3)),
    });
  },
  arms: (p) => armPair(
    const [
      (0.05, (-24, 0, -7)),
      (0.3, (-4, 0, -13)),
      (0.55, (22, 0, -15)),
      (0.8, (0, 0, -12)),
    ],
    const [(0.14, (-32, 0, 0)), (0.64, (-9, 0, 0))],
    p,
  ),
);

/// Down the catwalk: both hands on the hips (moves_emotion.dart puts them
/// there), a foot crossed right ahead of the other, the hips thrown out.
Move _catwalk() => gaitOver(
  'walkCatwalk',
  'Walk: catwalk strut, hands on the hips',
  1.08,
  _steps(
    speed: 1.3,
    onFloor: 0.57,
    reach: 0.32,
    heelOff: 44,
    strike: -10,
    clearance: 0.085,
    high: 0.83,
    dip: 0.055,
    turn: 13,
    kick: 0.35,
  ),
  trunk: (p) {
    final side = _wave(p - 0.05), on = _wave(p - 0.2);
    return _and(_hips(7 * on, narrow: 7.5), {
      'spine': (-4, -6 * side, 0),
      'chest': (-5, -7 * side, -2 * on),
      'neck': (2, 6 * side, 0),
      'head': (-2 + 1.5 * _wave(2 * p - 0.2), 5 * side, 2.5 * on),
    });
  },
  arms: (p) => const {
    'upperArmL': (22, 0, 44),
    'upperArmR': (22, 0, -44),
    'lowerArmL': (-86, -50, 0),
    'lowerArmR': (-86, 50, 0),
  },
);

/// Keeping to herself: both hands in the pockets, the shoulders up, the
/// eyes on the floor ahead, along a narrow line.
Move _pockets() => gaitOver(
  'walkPockets',
  'Walk: hands in the pockets, head down',
  1.2,
  _steps(speed: 1.06, onFloor: 0.6, reach: 0.25, heelOff: 32, turn: 6),
  trunk: (p) {
    final side = _wave(p - 0.07);
    return _and(_hips(1.5 * _wave(p - 0.22), narrow: 4.5), {
      'spine': (6, 0, 2 * side),
      'chest': (8, 5 * side, 2 * side),
      'neck': (8, -2 * side, -2 * side),
      'head': (8 + 2 * _wave(2 * p - 0.2), -3 * side, -2 * side),
    });
  },
  arms: (p) => {
    'upperArmL': (13 - 2 * _wave(p - 0.5), 0, 13),
    'upperArmR': (13 - 2 * _wave(p), 0, -13),
    'lowerArmL': (-32, -14, 0),
    'lowerArmR': (-32, 14, 0),
  },
);

/// Talking as he goes, with the hands: one counts it out, both open up,
/// the other waves it off.
Move _talk() => gaitOver(
  'walkTalk',
  'Walk: talking with the hands',
  1.16,
  cycles: 4,
  _steps(speed: 1.12, onFloor: 0.59, reach: 0.26, heelOff: 30),
  trunk: (p) {
    final side = _wave(p - 0.06), q = p / 4;
    final look = roundAt(const [
      (0.0, (0, 0, 0)),
      (0.14, (4, 22, 4)),
      (0.34, (-4, 30, -2)),
      (0.5, (2, 6, 0)),
      (0.66, (5, -20, -5)),
      (0.84, (-3, -12, -2)),
    ], q);
    return {
      'spine': (1, 0, 2 * side),
      'chest': (0, 4 * side + look.$2 * 0.25, 2 * side),
      'neck': (1, look.$2 * 0.3, -side),
      'head': (
        look.$1 + 2 * _wave(2 * p - 0.1),
        look.$2 * 0.55 - 3 * side,
        look.$3 - 2 * side,
      ),
    };
  },
  arms: (p) {
    final q = p / 4, beat = _wave(2 * p - 0.1), swing = _wave(p - 0.04);
    // (upper, fore; the left ones written as the right's mirror)
    final ru = roundAt(const [
      (0.0, (-4, 0, -9)),
      (0.1, (-30, 0, -14)),
      (0.22, (-34, 0, -12)),
      (0.34, (-26, -24, -32)),
      (0.44, (-22, -30, -36)),
      (0.56, (-4, 0, -12)),
      (0.8, (4, 0, -9)),
    ], q);
    final rf = roundAt(const [
      (0.0, (-16, 0, 0)),
      (0.1, (-84, 30, 0)),
      (0.22, (-92, 34, 0)),
      (0.34, (-72, -18, 0)),
      (0.44, (-66, -26, 0)),
      (0.56, (-22, 0, 0)),
      (0.8, (-14, 0, 0)),
    ], q);
    final lu = roundAt(const [
      (0.0, (4, 0, -9)),
      (0.18, (-8, 0, -10)),
      (0.34, (-26, -24, -32)),
      (0.44, (-24, -28, -34)),
      (0.58, (-34, 0, -10)),
      (0.7, (-46, 0, -2)),
      (0.8, (-30, -20, -36)),
      (0.9, (-6, 0, -14)),
    ], q);
    final lf = roundAt(const [
      (0.0, (-14, 0, 0)),
      (0.18, (-24, 0, 0)),
      (0.34, (-72, -18, 0)),
      (0.44, (-68, -24, 0)),
      (0.58, (-90, 34, 0)),
      (0.7, (-86, 40, 0)),
      (0.8, (-50, -10, 0)),
      (0.9, (-20, 0, 0)),
    ], q);
    // (an arm that hangs swings with the walk, one held up beats time)
    double free(double bend) => (1 - (-bend - 20) / 45).clamp(0.0, 1.0);
    final r = free(rf.$1), l = free(lf.$1);
    return {
      'upperArmR': (ru.$1 - 15 * swing * r, ru.$2, ru.$3),
      'lowerArmR': (rf.$1 + 9 * beat * (1 - r), rf.$2, 0),
      'upperArmL': (lu.$1 + 15 * swing * l, -lu.$2, -lu.$3),
      'lowerArmL': (lf.$1 + 9 * beat * (1 - l), -lf.$2, 0),
    };
  },
);

/// Off to the start: sure of himself, something big hanging from the right
/// hand, held clear of the leg (a helmet, a bucket), the left arm swinging.
Move _helmet() => gaitOver(
  'walkHelmet',
  'Walk: a helmet hanging from one hand',
  1.12,
  _steps(speed: 1.28, onFloor: 0.58, reach: 0.29, heelOff: 34),
  trunk: (p) {
    final side = _wave(p - 0.06);
    return {
      'spine': (-1, 0, 2 + 2 * side),
      'chest': (-2, 6 * side, 1.5 + 2 * side),
      'neck': (1, -2 * side, -1.5 - side),
      'head': (-1 + 1.5 * _wave(2 * p - 0.15), -4 * side, -1.5 - side),
    };
  },
  arms: (p) => {
    'upperArmL': (22 * _wave(p - 0.04), 0, 13),
    'lowerArmL': (-22 + 8 * _wave(p - 0.1), 0, 0),
    // (it swings less than an empty one, a little late)
    'upperArmR': (-3 - 6 * _wave(p - 0.1), -26, -27 - _wave(2 * p - 0.2)),
    'lowerArmR': (-20 - 3 * _wave(p - 0.14), 0, 0),
  },
);

/// Playing at it: the arms held out wide, tipping from side to side like an
/// aeroplane, the knees swung up.
Move _armsOut() => gaitOver(
  'walkArmsOut',
  'Walk: playing, arms out wide and tipping',
  1.1,
  cycles: 2,
  _steps(
    speed: 1.1,
    onFloor: 0.54,
    reach: 0.25,
    heelOff: 44,
    strike: -8,
    clearance: 0.19,
    high: 0.825,
    dip: 0.07,
    dipAt: 0.14,
    turn: 6,
    kick: 0.5,
  ),
  trunk: (p) {
    final tip = _wave(p / 2 - 0.06), side = _wave(p - 0.1);
    return {
      'spine': (1, 0, 8 * tip + 2 * side),
      'chest': (-2, 8 * tip, 9 * tip),
      'neck': (0, 0, -6 * tip),
      'head': (-4, 14 * _wave(p / 2 - 0.12), -8 * tip),
    };
  },
  arms: (p) {
    final late = _wave(p / 2 - 0.12), flap = _wave(2 * p - 0.3);
    return {
      'upperArmL': (-6, 0, 82 + 8 * late + 4 * flap),
      'upperArmR': (-6, 0, -82 + 8 * late - 4 * flap),
      'lowerArmL': (-10, 0, 7 * flap),
      'lowerArmR': (-10, 0, -7 * flap),
    };
  },
);

/// Hand in hand with someone on the left ([side] 1) or the right: that arm
/// held out low to them and swung between the two, the other loose, now
/// and then a look across. Two doing it, one each way, keep step.
Move _inHand(double side) => gaitOver(
  side > 0 ? 'walkHandLeft' : 'walkHandRight',
  'Walk: hand in hand, someone on the ${side > 0 ? 'left' : 'right'}',
  1.24,
  cycles: 3,
  _steps(
    speed: 1.05,
    onFloor: 0.6,
    reach: 0.25,
    heelOff: 30,
    clearance: 0.05,
    dip: 0.036,
    turn: 4,
  ),
  trunk: (p) {
    final roll = _wave(p - 0.06);
    final look = roundAt(const [
      (0.0, (0, 0, 0)),
      (0.18, (1, 36, 5)),
      (0.5, (-2, 38, 7)),
      (0.68, (0, 4, 0)),
      (0.86, (1, -3, 0)),
    ], p / 3);
    return {
      'spine': (-1, 0, 2.5 * roll),
      'chest': (-2, 3 * roll + side * look.$2 * 0.15, 2.5 * roll),
      'neck': (1, side * look.$2 * 0.3, -1.5 * roll),
      'head': (
        look.$1,
        side * look.$2 * 0.6 - 3 * roll,
        side * look.$3 - 2 * roll,
      ),
    };
  },
  arms: (p) {
    final swing = _wave(p - 0.04);
    // (Both swing the held hands the same way at once; the shoulders turn
    // the left one's along with it and the right one's against it.)
    final reach = side > 0 ? 12.0 : 27.0;
    final held = ((-4 + reach * swing, 0.0, side * 27), (-10.0, 0.0, 0.0));
    final free = ((-15 * swing, 0.0, -side * 12), (-16.0, 0.0, 0.0));
    return {
      'upperArmL': side > 0 ? held.$1 : free.$1,
      'lowerArmL': side > 0 ? held.$2 : free.$2,
      'upperArmR': side > 0 ? free.$1 : held.$1,
      'lowerArmR': side > 0 ? free.$2 : held.$2,
    };
  },
);

/// Running for it, all over the place: light and high, the elbows up and
/// the fore arms thrown from side to side.
Move _flail() => gaitOver(
  'runFlail',
  'Run: flailing, elbows out',
  0.62,
  _steps(
    speed: 2.0,
    onFloor: 0.33,
    reach: 0.22,
    heelOff: 46,
    strike: -4,
    clearance: 0.16,
    high: 0.815,
    dip: 0.06,
    dipAt: 0.5,
    turn: 12,
    kick: 1.1,
    pullBack: 0.8,
  ),
  trunk: (p) {
    final side = _wave(p - 0.08);
    return {
      'spine': (-3, 8 * side, 5 * side),
      'chest': (-5, 16 * side, 5 * side),
      'neck': (0, -8 * side, -3 * side),
      'head': (-6, -10 * side, -11 * _wave(p - 0.2)),
    };
  },
  arms: (p) => armPair(
    const [(0.05, (-34, 0, -58)), (0.55, (16, 0, -72))],
    const [(0.12, (-112, 30, 0)), (0.62, (-74, -40, 0))],
    p,
  ),
);

/// The walks as played.
final walkerMoves = <Move>[
  _stroll(),
  _jaunty(),
  _tough(),
  _stooped(),
  _elegant(),
  _catwalk(),
  _pockets(),
  _talk(),
  _helmet(),
  _armsOut(),
  _inHand(1),
  _inHand(-1),
  _flail(),
];

/// Those walked with both hands closed into fists.
const walkerFists = {'walkTough'};

/// One hand of its own: closed round what hangs from it.
const walkerHands = <String, Map<String, String>>{
  'walkHelmet': {'R': 'fist'},
};

/// The loops of more than one round of two steps, and how many.
const walkerRounds = <String, int>{
  'walkStroll': 3,
  'walkTalk': 4,
  'walkArmsOut': 2,
  'walkHandLeft': 3,
  'walkHandRight': 3,
};

/// What a walk's clip says about itself (EXPORTS.md "Ways of walking").
Map<String, Object>? walkerExtras(String id) => switch (id) {
  'walkHelmet' => {
    'held': [
      {'item': 'helmet', 'hand': 'right', 'attach': 'grip_R'},
    ],
  },
  'walkHandLeft' || 'walkHandRight' => {
    'handInHand': {
      'hand': id == 'walkHandLeft' ? 'left' : 'right',
      'attach': id == 'walkHandLeft' ? 'grip_L' : 'grip_R',
      'partnerClip': id == 'walkHandLeft' ? 'walkHandRight' : 'walkHandLeft',
    },
  },
  _ => null,
};
