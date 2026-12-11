// Limit breaks: weapon flourishes, the way a PS2 / Dreamcast JRPG plays
// them. Each is a clear wind-up, a run of hits and a big finisher, then
// a finishing pose held a beat before the stance comes back, and every
// loadout plays its own version ([limitMove]):
//
//   limitOverdrive  a flurry: blow after blow, a big one to end it
//   limitSteelRush  a rush: hops in, lunging blows, a last thrust
//   limitStarfall   a leap: up from a deep crouch, a slam from above
//   limitWildWings  a spin: a blow, two turns with the gear out wide
//                   hitting as it comes round, a big one to end it
//
// What the hits are is the loadout's (its [_Kit]): bare hands punch,
// kick and hammer down with both fists; a sword cuts, cuts back rising
// and thrusts (the cut and the leap are the Basic and the Special
// attack's keys); two swords cut right, then left, and both at once; a
// sword and a shield bash with the shield, then cut; a vape wand first
// draws deep on the wand (moves_vape.dart's draw, the hand solved to the
// lips: [limitDraws]), blows the cloud, then sweeps wide with the wand
// and the free hand. The steps and their timing are the limit's own
// ([_flurry], [_rush], [_leap], [_spin]); the vape plays them after the
// draw.
//
// Each has cues for a game ([limitEvents]): `{"t", "event": "hit"}` at
// every blow, and the vape's smoke at the exhale and the blows
// (`effect`, blown from the mouth like the vape spells').
import 'gear_moves.dart'
    show
        Loadout,
        crossedArms,
        fistsUpArms,
        shieldAside,
        shieldBash,
        shieldGuard;
import 'moves.dart' show Move, Pose, keyedMoves;
import 'moves_human.dart';
import 'moves_jrpg.dart';
import 'moves_more.dart' show mirrorPose, mixPose;
import 'moves_vape.dart' show vapeDraw;

/// The limit breaks, in the Moves page's order.
const limitIds = [
  'limitOverdrive',
  'limitSteelRush',
  'limitStarfall',
  'limitWildWings',
];

const _names = {
  'limitOverdrive': 'Overdrive',
  'limitSteelRush': 'Steel Rush',
  'limitStarfall': 'Starfall',
  'limitWildWings': 'Wild Wings',
};

const _what = {
  'limitOverdrive': 'a flurry, then a finisher',
  'limitSteelRush': 'a lunging rush',
  'limitStarfall': 'a leap and a slam from above',
  'limitWildWings': 'a spinning combo',
};

/// The vape version's move id (its own: the wand hand is solved to the
/// lips while it draws, hand_place.dart).
String _vapeId(String id) => '${id}Vape';

/// When the vape versions' wand is at the lips (seconds), by move id.
final Map<String, ({double from, double to})> limitDraws = {
  for (final id in limitIds) _vapeId(id): (from: 0.5, to: 1.3),
};

/// How long the vape's draw puts the steps back (seconds).
const _drawTime = 1.0;

final _built = <(String, Loadout), Move>{};
final _events = <(String, Loadout), List<Map<String, Object?>>>{};

/// Limit break [id] as loadout [l] plays it (none: as keyed, a sword).
Move limitMove(String id, Loadout? l) {
  final lo = l ?? Loadout.sword;
  return _built[(id, lo)] ??= _make(id, lo);
}

/// The clip cues of limit break [id] played by [l] (none for another
/// move): a hit at every blow; the vape's smoke at the exhale and blows.
List<Map<String, Object?>>? limitEvents(String id, Loadout l) {
  if (!_names.containsKey(id)) return null;
  limitMove(id, l);
  return _events[(id, l)];
}

// ------------------------------------------------------------ the steps

/// One key of a limit: at [t] seconds the legs [legs] (and the hips'
/// lift), the kit's [beat] above them, the body turned [turn] degrees;
/// [hit]: a blow lands.
typedef _Step = ({double t, Pose legs, String beat, bool hit, double turn});

_Step _s(
  double t,
  Pose legs,
  String beat, {
  bool hit = false,
  double turn = 0,
}) => (t: t, legs: legs, beat: beat, hit: hit, turn: turn);

Pose _st(double lift, double z) => stanceLegs(lift: lift, z: z);
Pose _hop(double z) => {...airLegs(0.3, 0.06), 'slide': (0, z, 0)};

/// The finishing pose from [at], held [hold] seconds, then the stance.
List<_Step> _finish(double at, double hold, {double turn = 0}) => [
  _s(at, _st(-0.07, 0), 'finish', turn: turn),
  _s(at + hold, _st(-0.075, 0.005), 'finish', turn: turn),
  _s(at + hold + 0.45, stanceLegs(), 'ready', turn: turn),
];

/// Overdrive: blow after blow, then the big one.
List<_Step> _flurry(double hold) => [
  _s(0, stanceLegs(), 'ready'),
  _s(0.4, _st(-0.09, -0.03), 'windup'),
  _s(0.7, _st(-0.095, -0.035), 'windup'),
  _s(0.9, _st(-0.11, 0.06), 'a', hit: true),
  _s(1.12, _st(-0.1, 0.03), 'b', hit: true),
  _s(1.34, _st(-0.11, 0.06), 'a', hit: true),
  _s(1.56, _st(-0.1, 0.03), 'b', hit: true),
  _s(1.9, _st(-0.08, -0.02), 'bigUp'),
  _s(2.2, _st(-0.16, 0.07), 'c', hit: true),
  _s(2.45, _st(-0.15, 0.065), 'c'),
  ..._finish(2.8, hold),
];

/// Steel Rush: down low, hops in, lunging blows, a last thrust.
List<_Step> _rush(double hold) => [
  _s(0, stanceLegs(), 'ready'),
  _s(0.4, _st(-0.2, -0.05), 'windup'),
  _s(0.7, _st(-0.21, -0.06), 'windup'),
  _s(0.85, _hop(0.1), 'windup'),
  _s(1.0, _st(-0.12, 0.08), 'thrust', hit: true),
  _s(1.25, _st(-0.1, 0.05), 'a', hit: true),
  _s(1.42, _hop(0.1), 'b'),
  _s(1.58, _st(-0.12, 0.08), 'b', hit: true),
  _s(1.82, _st(-0.11, 0.06), 'a', hit: true),
  _s(2.12, _st(-0.08, -0.02), 'bigUp'),
  _s(2.42, _st(-0.16, 0.08), 'thrust', hit: true),
  _s(2.66, _st(-0.15, 0.075), 'thrust'),
  ..._finish(3.0, hold),
];

/// Starfall: a deep crouch, a leap, a hang at the top, the slam.
List<_Step> _leap(double hold) => [
  _s(0, stanceLegs(), 'ready'),
  _s(0.4, _st(-0.2, -0.04), 'windup'),
  _s(0.7, _st(-0.22, -0.05), 'windup'),
  _s(0.9, airLegs(0.5, 0.2), 'apex'),
  _s(1.05, airLegs(0.8, 0.3), 'apex'),
  _s(1.3, airLegs(0.8, 0.32), 'apex'),
  _s(1.48, airLegs(0.4, 0.12), 'apex'),
  _s(1.62, _st(-0.19, 0.06), 'slam', hit: true),
  _s(1.85, _st(-0.18, 0.06), 'slam'),
  _s(2.3, _st(-0.17, 0.06), 'slam'),
  ..._finish(2.75, hold),
];

/// Wild Wings: a blow, then two turns with the gear out wide, hitting
/// each time it comes round, and the big one.
List<_Step> _spin(double hold) => [
  _s(0, stanceLegs(), 'ready'),
  _s(0.4, _st(-0.09, -0.02), 'windup'),
  _s(0.65, _st(-0.095, -0.025), 'windup', turn: -10),
  _s(0.85, _st(-0.11, 0.05), 'a', hit: true),
  _s(1.05, _st(-0.1, 0.02), 'wings', turn: 120),
  _s(1.22, airLegs(0.3, 0.06), 'wings', turn: 240),
  _s(1.4, _st(-0.11, 0.03), 'wings', turn: 360, hit: true),
  _s(1.58, _st(-0.1, 0.02), 'wings', turn: 480),
  _s(1.75, airLegs(0.3, 0.06), 'wings', turn: 600),
  _s(1.92, _st(-0.12, 0.04), 'wings', turn: 720, hit: true),
  _s(2.15, _st(-0.1, 0), 'bigUp', turn: 720),
  _s(2.45, _st(-0.16, 0.07), 'c', turn: 720, hit: true),
  _s(2.7, _st(-0.15, 0.065), 'c', turn: 720),
  ..._finish(3.05, hold, turn: 720),
];

List<_Step> _steps(String id, double hold) => switch (id) {
  'limitSteelRush' => _rush(hold),
  'limitStarfall' => _leap(hold),
  'limitWildWings' => _spin(hold),
  _ => _flurry(hold),
};

// ---------------------------------------------------------- the kits

/// A loadout's blows, as upper-body poses (a beat may bring its own
/// legs: a kick): `ready`, `windup`, `a` and `b` (the quick blows),
/// `bigUp` (wound up for the big one), `c` (the big one), `thrust`,
/// `apex` (in the air), `slam`, `wings` (out wide in a spin), `finish`.
typedef _Kit = Map<String, Pose>;

const _upperJoints = {
  'spine', 'chest', 'neck', 'head', 'upperArmL', 'lowerArmL', 'handL', //
  'fistL', 'upperArmR', 'lowerArmR', 'handR', 'fistR',
};

Pose _up(Pose k) => {
  for (final e in k.entries)
    if (_upperJoints.contains(e.key)) e.key: e.value,
};

Pose _key(String id, int i) =>
    _up(jrpgKeyed.firstWhere((m) => m.id == id).keys[i].$2);

Pose _only(Pose k, List<String> names) => {
  for (final n in names)
    if (k.containsKey(n)) n: k[n]!,
};

const _armR = ['upperArmR', 'lowerArmR', 'handR'];

/// The right arm of [k] on the left, mirrored.
Pose _leftAsRight(Pose k) =>
    mirrorPose(_only(k, _armR))..putIfAbsent('handL', () => (0.0, 0.0, 0.0));

/// Both arms as [k]'s right, the trunk [trunk].
Pose _bothArms(Pose k, Pose trunk) => {
  ...trunk,
  ..._only(k, _armR),
  ..._leftAsRight(k),
};

final _kits = <Loadout, _Kit>{};

_Kit _kit(Loadout l) => _kits[l] ??= switch (l) {
  Loadout.unarmed => _bare(),
  Loadout.sword => _sword(),
  Loadout.dualSword => _dual(),
  Loadout.swordShield => _swordShield(),
  Loadout.vape => _vape(),
};

/// A sword: the Basic attack's wind-up and cut, a rising cut back, a
/// thrust, the Special attack's leap and slam; the finish flicks the
/// blade out low to the side.
_Kit _sword() {
  final apex = _key('special', 3);
  return {
    'ready': _up(readyStance()),
    'windup': _key('attack', 1),
    'a': _key('attack', 2),
    'b': {
      'spine': (4, 26, 0),
      'chest': (0, 20, 0),
      'neck': (0, -10, 0),
      'head': (-2, -20, 0),
      'upperArmL': (-36, 0, 22),
      'lowerArmL': (-92, 0, 0),
      'upperArmR': (-125, 0, -60),
      'lowerArmR': (-20, 0, 0),
      'handR': (30, 0, 0),
    },
    'bigUp': apex,
    'c': _key('special', 5),
    'thrust': {
      'spine': (14, -10, 0),
      'chest': (6, -8, 0),
      'neck': (0, 4, 0),
      'head': (-2, 8, 0),
      'upperArmL': (10, 0, 30),
      'lowerArmL': (-60, 0, 0),
      'upperArmR': (-88, 0, -4),
      'lowerArmR': (-4, 0, 0),
      'handR': (78, 0, 0),
    },
    'apex': apex,
    'slam': _key('special', 5),
    'wings': {
      'spine': (4, 0, 0),
      'chest': (-2, 0, 0),
      'head': (2, 0, 0),
      'upperArmR': (-10, 0, -85),
      'lowerArmR': (-10, 0, 0),
      'handR': (20, 0, 0),
      'upperArmL': (-10, 0, 80),
      'lowerArmL': (-20, 0, 0),
    },
    'finish': {
      'spine': (8, -14, 0),
      'chest': (4, -10, 0),
      'neck': (0, 6, 0),
      'head': (-4, 12, 0),
      'upperArmR': (-20, 0, -48),
      'lowerArmR': (-8, 0, 0),
      'handR': (50, 0, 0),
      'upperArmL': (-48, 0, 16),
      'lowerArmL': (-88, 0, 0),
    },
  };
}

/// Two swords: the sword's blows with the right, then the left (the
/// cut mirrored), both at once for the big ones; out wide in the spin;
/// the finish crosses them.
_Kit _dual() {
  final s = _sword();
  final readyL = _leftAsRight(s['ready']!);
  final readyR = _only(s['ready']!, _armR);
  const Pose up = {
    'spine': (-6, 0, 0),
    'chest': (-8, 0, 0),
    'neck': (0, 0, 0),
    'head': (-14, 0, 0),
  };
  const Pose down = {
    'spine': (28, 0, 0),
    'chest': (10, 0, 0),
    'neck': (-4, 0, 0),
    'head': (-12, 0, 0),
  };
  return {
    'ready': {...s['ready']!, ...readyL},
    'windup': {...s['windup']!, ...readyL},
    'a': {...s['a']!, ...readyL},
    'b': {...mirrorPose(s['a']!), ...readyR},
    'bigUp': _bothArms(s['apex']!, up),
    'c': _bothArms(s['slam']!, down),
    'thrust': _bothArms(s['thrust']!, const {
      'spine': (14, 0, 0),
      'chest': (6, 0, 0),
      'neck': (0, 0, 0),
      'head': (-2, 0, 0),
    }),
    'apex': _bothArms(s['apex']!, up),
    'slam': _bothArms(s['slam']!, down),
    'wings': _bothArms(s['wings']!, _only(s['wings']!, ['spine', 'chest'])),
    'finish': {
      ..._only(s['finish']!, ['spine', 'chest', 'neck', 'head']),
      'spine': (6, 0, 0),
      'chest': (2, 0, 0),
      'head': (2, 0, 0),
      ...crossedArms,
    },
  };
}

/// A sword and a shield: the shield bashes, the sword cuts; the shield
/// held aside for the big blows and the spin, up for the finish.
_Kit _swordShield() {
  final s = _sword();
  Pose g(Pose k) => {...k, ...shieldGuard};
  Pose a(Pose k) => {...k, ...shieldAside};
  return {
    'ready': g(s['ready']!),
    'windup': g(s['windup']!),
    // (The bash: the shield shoved out ahead, the shoulder behind it,
    // the sword cocked back behind the head for the cut that follows.)
    'a': {
      'spine': (14, 24, 0),
      'chest': (6, 20, 0),
      'neck': (0, -12, 0),
      'head': (0, -24, 0),
      ..._only(_key('attack', 1), _armR),
      ...shieldBash,
    },
    'b': a(s['a']!),
    'bigUp': a(s['bigUp']!),
    'c': a(s['c']!),
    'thrust': g(s['thrust']!),
    'apex': a(s['apex']!),
    'slam': a(s['slam']!),
    'wings': a(s['wings']!),
    'finish': g(_key('battleIdleHigh', 0)),
  };
}

/// Bare hands, fists closed: a jab, a cross, a front kick; both fists
/// hammered down from the leap, a double palm strike; the finish a fist
/// to the sky.
_Kit _bare() {
  final punch = keyedMoves.firstWhere((m) => m.id == 'punch').keys;
  const fists = {'fistL': (1.0, 0.0, 0.0), 'fistR': (1.0, 0.0, 0.0)};
  const open = {'fistL': (0.0, 0.0, 0.0), 'fistR': (0.0, 0.0, 0.0)};
  final guardL = _only(fistsUpArms, ['upperArmL', 'lowerArmL', 'handL']);
  final guardR = _only(fistsUpArms, _armR);
  Pose coil(double turn) => {
    'spine': (4, turn, 0),
    'chest': (0, turn * 0.7, 0),
    'neck': (0, -turn * 0.45, 0),
    'head': (2, -turn * 0.85, 0),
    ...fistsUpArms,
    ...fists,
  };
  final hammer = <String, (double, double, double)>{
    'upperArmR': (-60, 0, -8),
    'lowerArmR': (-10, 0, 0),
  };
  final overhead = <String, (double, double, double)>{
    'upperArmR': (-165, 0, -15),
    'lowerArmR': (-30, 0, 0),
  };
  return {
    'ready': {..._up(readyStance()), ...fistsUpArms, ...fists},
    'windup': coil(26),
    'a': {
      'spine': (5, -20, 0),
      'chest': (0, -6, 0),
      'head': (0, 14, 0),
      ..._only(punch[1].$2, ['upperArmL', 'lowerArmL']),
      'handL': (0, 0, 0),
      ...guardR,
      ...fists,
    },
    'b': {
      'spine': (5, 20, 0),
      'chest': (0, 6, 0),
      'head': (0, -14, 0),
      ..._only(punch[3].$2, ['upperArmR', 'lowerArmR']),
      'handR': (0, 0, 0),
      ...guardL,
      ...fists,
    },
    'bigUp': coil(34),
    // (A front kick: the right leg up straight, the fists up.)
    'c': {
      'spine': (-10, 0, 0),
      'chest': (-4, 0, 0),
      'head': (6, 0, 0),
      ...fistsUpArms,
      ...fists,
      'upperLegR': (-85, 0, -4),
      'lowerLegR': (-5, 0, 0),
      'footR': (30, 0, 0),
    },
    'thrust': _bothArms(
      {
        'upperArmR': (-88, 0, -8),
        'lowerArmR': (-4, 0, 0),
        'handR': (-50, 0, 0),
      },
      {'spine': (12, 0, 0), 'chest': (4, 0, 0), 'head': (-4, 0, 0), ...open},
    ),
    'apex': _bothArms(overhead, {
      'spine': (-8, 0, 0),
      'chest': (-6, 0, 0),
      'head': (-14, 0, 0),
      ...fists,
    }),
    'slam': _bothArms(hammer, {
      'spine': (30, 0, 0),
      'chest': (10, 0, 0),
      'head': (-12, 0, 0),
      ...fists,
    }),
    'wings': {
      'spine': (4, 0, 0),
      'head': (2, 0, 0),
      'upperArmR': (-10, 0, -85),
      'lowerArmR': (-10, 0, 0),
      ...guardL,
      ...fists,
    },
    'finish': {
      'spine': (-4, 0, 0),
      'chest': (-4, 0, 0),
      'head': (-8, 0, 0),
      'upperArmR': (-165, 0, -12),
      'lowerArmR': (-15, 0, 0),
      ...guardL,
      ...fists,
    },
  };
}

/// A vape wand: after the draw (the steps' wind-up is the blow), wide
/// sweeps of the wand and the free hand, the arms flung up and swept
/// down for the big ones; the finish points the wand, the free hand on
/// the hip.
_Kit _vape() => {
  'ready': _up(readyStance()),
  'draw0': vapeDraw(0),
  'draw1': vapeDraw(1.8),
  'draw2': vapeDraw(2),
  'windup': {
    'spine': (10, -2, 0),
    'chest': (6, -2, 0),
    'neck': (12, 0, 0),
    'head': (-8, 0, 0),
    'upperArmR': (-35, 0, -40),
    'lowerArmR': (-70, 0, 0),
    'handR': (-10, 0, 0),
    'upperArmL': (-78, 0, 14),
    'lowerArmL': (-20, 0, 0),
    'handL': (-30, 0, 0),
  },
  'a': {
    'spine': (6, -26, 0),
    'chest': (4, -20, 0),
    'neck': (0, 10, 0),
    'head': (-6, 14, 0),
    'upperArmR': (-15, 0, -80),
    'lowerArmR': (-10, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-80, 0, 10),
    'lowerArmL': (-15, 0, 0),
    'handL': (-30, 0, 0),
  },
  'b': {
    'spine': (6, 26, 0),
    'chest': (4, 20, 0),
    'neck': (0, -10, 0),
    'head': (-6, -14, 0),
    'upperArmR': (-85, 0, -10),
    'lowerArmR': (-10, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-15, 0, 80),
    'lowerArmL': (-10, 0, 0),
    'handL': (-20, 0, 0),
  },
  'bigUp': {
    'spine': (-6, 0, 0),
    'chest': (-8, 0, 0),
    'neck': (-4, 0, 0),
    'head': (-16, 0, 0),
    'upperArmR': (-150, 0, -30),
    'lowerArmR': (-20, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-150, 0, 30),
    'lowerArmL': (-20, 0, 0),
    'handL': (0, 0, 0),
  },
  'c': {
    'spine': (24, 0, 0),
    'chest': (8, 0, 0),
    'neck': (0, 0, 0),
    'head': (-14, 0, 0),
    'upperArmR': (-40, 0, -60),
    'lowerArmR': (-5, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-40, 0, 60),
    'lowerArmL': (-5, 0, 0),
    'handL': (-20, 0, 0),
  },
  'thrust': {
    'spine': (12, -8, 0),
    'chest': (4, -6, 0),
    'neck': (4, 0, 0),
    'head': (-6, 6, 0),
    'upperArmR': (-88, 0, -6),
    'lowerArmR': (-4, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (20, 0, 30),
    'lowerArmL': (-30, 0, 0),
    'handL': (0, 0, 0),
  },
  'apex': {
    'spine': (-6, 0, 0),
    'chest': (-8, 0, 0),
    'neck': (-4, 0, 0),
    'head': (-16, 0, 0),
    'upperArmR': (-150, 0, -30),
    'lowerArmR': (-20, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-150, 0, 30),
    'lowerArmL': (-20, 0, 0),
    'handL': (0, 0, 0),
  },
  'slam': {
    'spine': (24, 0, 0),
    'chest': (8, 0, 0),
    'neck': (0, 0, 0),
    'head': (-14, 0, 0),
    'upperArmR': (-40, 0, -60),
    'lowerArmR': (-5, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-40, 0, 60),
    'lowerArmL': (-5, 0, 0),
    'handL': (-20, 0, 0),
  },
  'wings': {
    'spine': (2, 0, 0),
    'chest': (-2, 0, 0),
    'neck': (0, 0, 0),
    'head': (-6, 0, 0),
    'upperArmR': (-10, 0, -85),
    'lowerArmR': (-5, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (-10, 0, 85),
    'lowerArmL': (-5, 0, 0),
    'handL': (0, 0, 0),
  },
  'finish': {
    'spine': (-2, -8, 0),
    'chest': (-2, -6, 0),
    'neck': (0, 0, 0),
    'head': (-6, -8, -4),
    'upperArmR': (-75, 0, -45),
    'lowerArmR': (-10, 0, 0),
    'handR': (0, 0, 0),
    'upperArmL': (20, 0, 40),
    'lowerArmL': (-80, 0, -45),
    'handL': (0, 0, 0),
  },
};

// ------------------------------------------------------------ building

Move _make(String id, Loadout l) {
  final vape = l == Loadout.vape;
  final kit = _kit(l);
  final base = _steps(id, vape ? 0.45 : 0.65);
  final steps = vape
      ? [
          base.first,
          _s(0.5, _st(-0.03, 0), 'draw0'),
          _s(0.95, _st(-0.035, 0), 'draw1'),
          _s(1.3, _st(-0.035, 0), 'draw2'),
          for (final s in base.skip(1))
            _s(s.t + _drawTime, s.legs, s.beat, hit: s.hit, turn: s.turn),
        ]
      : base;
  final keys = <(double, Pose)>[
    for (final s in steps)
      (
        s.t,
        mixPose(
          {...s.legs, ...kit[s.beat]!},
          {if (s.turn != 0) 'hips': (0, s.turn, 0)},
        ),
      ),
  ];
  final events = <Map<String, Object?>>[];
  if (vape) {
    // The cloud blown at the exhale, up and ahead.
    events.add({
      't': limitDraws[_vapeId(id)]!.to + 0.08,
      'effect': 'smoke_cloud_big',
      'at': 'castPoint',
      'dir': [0, 0.3, 0.95],
    });
  }
  for (final s in steps) {
    if (!s.hit) continue;
    events.add({'t': s.t, 'event': 'hit'});
    if (vape) {
      final big = s.beat == 'c' || s.beat == 'slam' || s.beat == 'thrust';
      events.add({
        't': s.t,
        'effect': big ? 'smoke_rings' : 'smoke_trick',
        'at': 'castPoint',
        'dir': [0, big ? 0.1 : 0.2, 1],
      });
    }
  }
  _events[(id, l)] = events;
  final what = vape ? 'a deep draw, then ${_what[id]}' : _what[id];
  return humanMove(
    Move(
      vape ? _vapeId(id) : id,
      'Limit break: ${_names[id]} (once; ${l.label}: $what)',
      steps.last.t,
      keys,
      loop: false,
    ),
  );
}
