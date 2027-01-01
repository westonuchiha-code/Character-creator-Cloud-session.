// JRPG battle moves cut from the grooves and dances we already have (the
// owner's mapping, TODO.md item 15): the moves are played (their scores,
// their body timing), then trimmed, sped up or slowed, mirrored and laid
// over each other here. Nothing is keyed by hand where a groove does the
// job; the few added keys are the steps of a stumble and the sword arm
// held at the ready.
//
//   idle:          Rap, Bounce to the beat, DJ scratching, Two-step
//   damage:        Head bang with a stumble backwards
//   knocked back:  Lean back, skidding
//   dodge:         Dance 2 sped up, to the side; Dance 4's side slide
//   summon:        Shimmy over the summoning
//   confused:      Robot, slowed and swaying
//   status:        poisoned (Hit's winded fold, Sway), dozing (At ease,
//                  Sad, Nod), low health (Battle idle's breath, Hit),
//                  stunned and petrified (Hit's snap, held; Sway),
//                  berserk (Bounce, Head bang, the high guard)
//   victory:       Clap overhead, the Dance, Rap (both hands), Rap with a
//                  mic; the Dance and the rap with a sword
//   enter, steps:  the stance's feet stepping (into the fight, out of the
//                  line and back)
//   flee:          Turn around, quick, then Run glancing back
//
// Each move's weapon class is in gear_moves.dart (`weaponClassOf`); the
// weapon envelope checker (test/gear_envelope_test.dart) keeps the ones
// that hold gear clear of the body.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:character_kit/facet.dart' show FacetSpec;
import 'package:ride_kit/ride_kit.dart'
    show RideFoot, RideStance, rideFootOf, rideStances, stanceById;

import 'floor_lift.dart' show liftOffFloor, shoePoints;
import 'moves.dart';
import 'moves_body.dart';
import 'moves_dance.dart';
import 'moves_gait.dart';
import 'moves_human.dart';
import 'moves_jrpg.dart';
import 'moves_more.dart';
import 'moves_planted.dart';
import 'moves_walks.dart' show walkerRoot;
import 'moves_running.dart' show runningRoot;
import 'moves_turning.dart' show turningBack;
import 'rig.dart';
import 'skin_bones.dart';

part 'moves_climb.dart';
part 'moves_platform.dart';
part 'moves_ride.dart';

// ----------------------------------------------------------- the toolkit

/// A move as it is played on the Moves page (its score and body timing).
Move _played(String id) {
  for (final m in keyedMoves) {
    if (m.id == id) return humanMove(bodyMove(m));
  }
  for (final m in [...moreMoves, ...danceMoves, ...jrpgMoves]) {
    if (m.id == id) return m;
  }
  throw ArgumentError('no move $id');
}

final _cache = <String, Move>{};
Move _src(String id) => _cache[id] ??= _played(id);

const _zero = (0.0, 0.0, 0.0);
const _moved = {'lift', 'slide'};

/// The pose [t] of the way from [a] to [b], joint by joint.
Pose _mix(Pose a, Pose b, double t) {
  if (t <= 0) return a;
  if (t >= 1) return b;
  return {
    for (final j in {...a.keys, ...b.keys})
      j: _moved.contains(j)
          ? (
              (a[j] ?? _zero).$1 +
                  ((b[j] ?? _zero).$1 - (a[j] ?? _zero).$1) * t,
              (a[j] ?? _zero).$2 +
                  ((b[j] ?? _zero).$2 - (a[j] ?? _zero).$2) * t,
              0.0,
            )
          : turnBetween(a[j] ?? _zero, b[j] ?? _zero, t),
  };
}

/// Move [m]'s pose at [t] seconds (a loop goes round), its feet levelled
/// if the move levels them.
Pose _at(Move m, double t) {
  final d = m.duration;
  if (m.loop) {
    t %= d;
  } else {
    t = t.clamp(0.0, d);
  }
  final keys = m.keys;
  var lo = 0, hi = keys.length - 1;
  while (hi - lo > 1) {
    final mid = (lo + hi) >> 1;
    if (keys[mid].$1 <= t) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  final (ta, a) = keys[lo];
  final (tb, b) = keys[hi];
  final p = _mix(a, b, tb > ta ? ((t - ta) / (tb - ta)).clamp(0.0, 1.0) : 0);
  if (!m.levelFeet) return p;
  final out = Map.of(p);
  for (final s in ['L', 'R']) {
    final sum = (p['upperLeg$s']?.$1 ?? 0) + (p['lowerLeg$s']?.$1 ?? 0);
    final f = p['foot$s'] ?? _zero;
    out['foot$s'] = (f.$1 - sum, f.$2, f.$3);
  }
  return out;
}

/// [base] with [joints] taken [w] of the way to [top]'s.
Pose _take(Pose base, Pose top, Iterable<String> joints, [double w = 1]) => {
  ...base,
  for (final j in joints)
    if (top.containsKey(j) || base.containsKey(j))
      j: _mix({j: base[j] ?? _zero}, {j: top[j] ?? _zero}, w)[j]!,
};

/// [p] with [add] added on, angle by angle.
Pose _plus(Pose p, Pose add) => {
  ...p,
  for (final e in add.entries)
    e.key: (
      (p[e.key] ?? _zero).$1 + e.value.$1,
      (p[e.key] ?? _zero).$2 + e.value.$2,
      (p[e.key] ?? _zero).$3 + e.value.$3,
    ),
};

double _ease(double x) {
  final c = x.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

/// 0 before [a], rising to 1 at [b].
double _rise(double t, double a, double b) => _ease((t - a) / (b - a));

/// A smooth track through (time, value) points.
double Function(double) _track(List<(double, double)> points) {
  final c = EaseCurve(
    [for (final p in points) p.$1],
    [for (final p in points) p.$2],
    wrap: false,
  );
  return c.at;
}

const _armsR = ['upperArmR', 'lowerArmR', 'handR'];
const _armsL = ['upperArmL', 'lowerArmL', 'handL'];
const _arms = [..._armsL, ..._armsR];
const _trunk = ['spine', 'chest', 'neck', 'head'];
const _legJoints = [
  'lift', 'slide', 'hips', 'upperLegL', 'lowerLegL', 'footL', //
  'upperLegR', 'lowerLegR', 'footR',
];

/// The legs of a figure whose feet stand [zL] and [zR] ahead of the hips'
/// place and [yL] / [yR] off the floor, the hips [lift] up and [x] / [z]
/// over (moves_jrpg.dart's planted stance, with a foot that can step).
Pose _legs({
  double zL = 0,
  double zR = 0,
  double yL = 0,
  double yR = 0,
  double lift = 0,
  double x = 0,
  double z = 0,
  double splay = 5,
}) {
  const thigh = 0.4, shin = 0.39, leg = thigh + shin, deg = 180 / math.pi;
  (double, double) solve(double zf, double yf) {
    final dy = leg + lift - yf, dz = zf - z;
    final d = math.min(leg - 0.001, math.sqrt(dz * dz + dy * dy));
    final a = math.atan2(dz, dy);
    final alpha = math.acos(
      ((thigh * thigh + d * d - shin * shin) / (2 * thigh * d)).clamp(
        -1.0,
        1.0,
      ),
    );
    final knee = math.acos(
      ((thigh * thigh + shin * shin - d * d) / (2 * thigh * shin)).clamp(
        -1.0,
        1.0,
      ),
    );
    return (-(a + alpha) * deg, 180 - knee * deg);
  }

  final (uL, lL) = solve(zL, yL);
  final (uR, lR) = solve(zR, yR);
  // A foot off the floor hangs its toes a little.
  return {
    'lift': (lift, 0, 0),
    'slide': (x, z, 0),
    'upperLegL': (uL, 0, splay),
    'lowerLegL': (lL, 0, 0),
    'footL': (-(uL + lL) + 120 * yL, 0, -splay),
    'upperLegR': (uR, 0, -splay),
    'lowerLegR': (lR, 0, 0),
    'footR': (-(uR + lR) + 120 * yR, 0, splay),
  };
}

/// A move made of [f] read every 1/[fps] s; a loop ends on its first key.
Move _bake(
  String id,
  String label,
  double d,
  Pose Function(double t) f, {
  bool loop = true,
  int fps = 40,
  bool grounded = true,
}) {
  final n = math.max(2, (d * fps).ceil());
  final keys = <(double, Pose)>[
    for (var i = 0; i < n; i++) (d * i / n, f(d * i / n)),
  ];
  keys.add((d, loop ? keys.first.$2 : f(d)));
  return Move(id, label, d, keys, loop: loop, grounded: grounded);
}

// ------------------------------------------------------------ the stance

final Pose _ready = readyStance();

// ----------------------------------------------------------------- idles

/// Rapping (one foot forward, the knees dropping on the beat), the sword
/// hand halfway to the stance's so the blade stays out ahead.
final _idleRap = () {
  final rap = _src('rap');
  return _bake(
    'idleRap',
    'Battle idle, rapping (loop; sword, shield; from Rap)',
    rap.duration,
    (t) => _take(_at(rap, t), _ready, _armsR, 0.55),
  );
}();

/// Bouncing to the beat in the stance's arms.
final _idleBounce = () {
  final b = _src('bounce');
  // Two bounces a loop, a touch slower than the groove.
  const rate = 0.85;
  return _bake(
    'idleBounce',
    'Battle idle, bouncing (loop; sword, shield; from Bounce to the beat)',
    2 * b.duration / rate,
    (t) {
      final p = _at(b, t * rate);
      final bob = (p['lift']?.$1 ?? 0) * 120;
      return _plus(_take(p, _ready, _arms), {
        'lowerArmR': (bob, 0, 0),
        'lowerArmL': (bob * 0.6, 0, 0),
      });
    },
  );
}();

/// DJ scratching over the bounce's knees: the hands at the decks, the
/// head nodding with the beat.
final _idleScratch = () {
  final s = _src('scratch'), b = _src('bounce');
  return _bake(
    'idleScratch',
    'Battle idle, DJ scratching (loop; nothing held; from DJ scratching '
        'and Bounce to the beat)',
    2 * s.duration,
    (t) => _take(_at(s, t), _at(b, t), [..._legJoints, 'head', 'neck']),
  );
}();

/// The two-step, the sword arm swinging only half as far from the stance.
final _idleTwoStep = () {
  final s = _src('twoStep');
  return _bake(
    'idleTwoStep',
    'Battle idle, two-step (loop; sword; from Two-step)',
    s.duration,
    (t) => _take(_at(s, t), _ready, _armsR, 0.5),
  );
}();

// ---------------------------------------------------------------- damage

/// Hit: the head snaps back and bangs forward (Head bang, sped up), the
/// arms fly as in the battle hit, and a stumble backwards on the right
/// foot, then back into the stance.
final _hurt = () {
  final hb = _src('headbang'), hit = _src('hit');
  final (fl, fr) = stanceFeet;
  final hipsZ = _track([
    (0, 0), (0.06, -0.07), (0.4, -0.17), (0.75, -0.16), (1.0, -0.02), //
    (1.3, 0),
  ]);
  final footR = _track([
    (0, fr), (0.12, fr), (0.38, fr - 0.22), (0.75, fr - 0.22), (1.0, fr), //
    (1.3, fr),
  ]);
  final upR = _track([
    (0, 0), (0.12, 0), (0.25, 0.07), (0.38, 0), (0.75, 0), (0.87, 0.05), //
    (1.0, 0), (1.3, 0),
  ]);
  final lift = _track([
    (0, -0.045), (0.06, -0.07), (0.45, -0.09), (0.75, -0.07), //
    (1.05, -0.05), (1.3, -0.045),
  ]);
  // Head bang's down beat (0.25 s: the head flung back) to its next (0.7
  // s: thrown forward), played in a third of the time.
  Pose bang(double t) {
    final u = ((t - 0.08) / 0.3).clamp(0.0, 1.0);
    return _at(hb, 0.25 + 0.45 * u);
  }

  return _bake(
    'hurt',
    'Hit, head snapped and stumbling (once; sword, shield; from Head bang)',
    1.3,
    loop: false,
    (t) {
      final legs = _legs(
        zL: fl,
        zR: footR(t),
        yR: upR(t),
        lift: lift(t),
        z: hipsZ(t),
      );
      // The hit's arms and its back thrown back and twisted, a little
      // later and longer than its own; the head and neck bang fully on
      // top (the back follows the bang a third of the way as it folds,
      // the shield off the knees).
      final h = _at(hit, t * 0.8);
      final b = bang(t), w = _rise(t, 0.0, 0.06);
      final body = _take(
        _take(_take(_ready, h, ['spine', 'chest']), b, ['neck', 'head'], w),
        b,
        ['spine', 'chest'],
        // (the back straightens before the right foot steps back in)
        0.3 * _rise(t, 0.2, 0.35) * (1 - _rise(t, 0.5, 0.75)),
      );
      final p = _take({...body, ...legs}, h, _arms);
      return _mix(p, _ready, _rise(t, 0.85, 1.3));
    },
  );
}();

// ---------------------------------------------------------- knocked back

/// Knocked back: Lean back, deeper, as the blow skids both feet back
/// across the floor; held, then two steps back to the place and the
/// stance.
final _knockedBack = () {
  final lean = _src('lean');
  final (fl, fr) = stanceFeet;
  const skid = -0.26;
  final slide = _track([(0, 0), (0.08, 0), (0.5, skid), (1.3, skid)]);
  final stepL = _track([(0, 0), (1.0, 0), (1.25, -skid)]);
  final stepR = _track([(0, 0), (1.25, 0), (1.5, -skid)]);
  final upL = _track([(0, 0), (1.0, 0), (1.12, 0.06), (1.25, 0)]);
  final upR = _track([(0, 0), (1.25, 0), (1.37, 0.06), (1.5, 0)]);
  final hips = _track([(0, 0), (1.0, 0), (1.5, -skid), (1.8, -skid)]);
  final low = _track([
    (0, -0.045), (0.1, -0.09), (0.55, -0.1), (1.0, -0.08), (1.5, -0.05), //
    (1.8, -0.045),
  ]);
  return _bake(
    'knockedBack',
    'Knocked back (once; sword, shield; from Lean back)',
    1.8,
    loop: false,
    (t) {
      final s = slide(t);
      final legs = _legs(
        zL: fl + s + stepL(t),
        zR: fr + s + stepR(t),
        yL: upL(t),
        yR: upR(t),
        lift: low(t),
        z: s + hips(t),
      );
      // The lean, half again as deep, played slower as it is held.
      final l = _at(lean, 0.7 * t);
      final deep = {
        for (final j in ['spine', 'chest'])
          j: ((l[j] ?? _zero).$1 * 1.5, (l[j] ?? _zero).$2, (l[j] ?? _zero).$3),
      };
      final leaned = _take(_take(_ready, l, [..._trunk, ..._arms]), deep, [
        'spine',
        'chest',
      ]);
      // The sword stays half at the ready.
      final body = _take(leaned, _ready, _armsR, 0.5);
      final p = _mix(_ready, body, _rise(t, 0.02, 0.16));
      return {..._mix(p, _ready, _rise(t, 1.05, 1.7)), ...legs};
    },
  );
}();

// ----------------------------------------------------------------- dodge

/// Dodge: Dance 2's step at twice the speed, out to the side and back,
/// in the stance's arms (the body turns with the step half as far).
final _dodgeStep = () {
  final d2 = _src('rogerRabbit');
  final out = _track([
    (0, 0),
    (0.1, 0),
    (0.45, 0.38),
    (0.75, 0.38),
    (1.15, 0),
    (1.3, 0),
  ]);
  return _bake(
    'dodgeStep',
    'Dodge, a quick side step (once; sword, shield; from ${danceLabel('rogerRabbit')})',
    1.3,
    loop: false,
    (t) {
      final step = _at(d2, (2 * (t - 0.05)).clamp(0.0, d2.duration));
      final legs = {for (final j in _legJoints) j: step[j] ?? _zero};
      final sl = legs['slide']!;
      legs['slide'] = (sl.$1 + out(t), sl.$2, 0);
      final upper = _take(_ready, step, ['spine', 'chest'], 0.5);
      final p = {...upper, ...legs};
      return _mix(
        _mix(_ready, p, _rise(t, 0, 0.1)),
        _ready,
        _rise(t, 1.15, 1.3),
      );
    },
  );
}();

/// Dodge: Dance 4's slide to the side and back, twice as wide and a
/// little faster, in the stance's arms.
final _dodgeSlide = () {
  final d4 = _src('flyGirls');
  const from = 0.45, to = 1.65, rate = 1.4, lead = 0.1;
  final len = (to - from) / rate;
  final d = len + 2 * lead;
  final x0 = _at(d4, from)['slide']!.$1, x1 = _at(d4, to)['slide']!.$1;
  return _bake(
    'dodgeSlide',
    'Dodge, a slide to the side (once; sword, shield; from ${danceLabel('flyGirls')})',
    d,
    loop: false,
    (t) {
      final u = ((t - lead) / len).clamp(0.0, 1.0);
      final step = _at(d4, from + (to - from) * u);
      final legs = {for (final j in _legJoints) j: step[j] ?? _zero};
      final sl = legs['slide']!;
      final x = 2.2 * (sl.$1 - (x0 + (x1 - x0) * u));
      legs['slide'] = (x, sl.$2, 0);
      final h = legs['hips']!;
      legs['hips'] = (h.$1, h.$2 * 0.6, h.$3);
      // (the sword hand a little higher, the blade over the knee the
      // slide lifts)
      final upper = _plus(_take(_ready, step, ['spine', 'chest'], 0.4), {
        'upperArmR': (-16, 0, -6),
      });
      // The head keeps to the enemy as the hips turn.
      final head = upper['head']!;
      upper['head'] = (head.$1, head.$2 - h.$2 * 0.5, head.$3);
      final p = {...upper, ...legs};
      return _mix(
        _mix(_ready, p, _rise(t, 0, lead)),
        _ready,
        _rise(t, d - lead, d),
      );
    },
  );
}();

// ---------------------------------------------------------------- summon

/// Summon: the shoulders shimmy (Shimmy, its arms at first) as the call
/// gathers, the arms then sweep up as in the summoning, still shaking.
final _summonShimmy = () {
  final sh = _src('shimmy'), call = _src('summon');
  return _bake(
    'summonShimmy',
    'Summon, shimmying (once; staff; from Shimmy)',
    call.duration,
    loop: false,
    (t) {
      final base = _at(call, t);
      final s = _at(sh, t);
      // The shimmy's arms while the call gathers.
      final arms = _rise(t, 0.2, 0.45) * (1 - _rise(t, 0.8, 1.1));
      var p = _take(base, s, _arms, arms);
      // Its shaking shoulders all through the call.
      // (smaller while the arms are up: the shield stays off the head)
      final shake =
          _rise(t, 0.25, 0.5) *
          (1 - 0.6 * _rise(t, 0.9, 1.2)) *
          (1 - _rise(t, 1.7, 2.1));
      final c = s['chest'] ?? _zero;
      p = _plus(p, {
        'chest': (0, c.$2 * shake, 0),
        'neck': (0, -c.$2 * 0.5 * shake, 0),
      });
      return p;
    },
  );
}();

// -------------------------------------------------------------- confused

/// Confused: the Robot, slowed, the head rolling in a slow circle and the
/// hips swaying as if dizzy, the knees soft.
final _confused = () {
  final r = _src('robot');
  const rate = 0.75;
  final d = r.duration / rate;
  return _bake('confused', 'Confused (loop; sword; from Robot)', d, (t) {
    final p = _at(r, t * rate);
    final a = 2 * math.pi * t / (d / 2);
    final lift = -0.02 - 0.008 * math.cos(2 * a), x = 0.02 * math.sin(a);
    final legs = {
      'lift': (lift, 0.0, 0.0),
      'slide': (x, 0.0, 0.0),
      ...plantedLegs(lift, x, 0),
    };
    return _plus(
      {...p, ...legs},
      {
        'head': (5 * math.sin(a + 1), 0, 9 * math.cos(a)),
        'neck': (0, 0, 4 * math.cos(a - 0.5)),
        'spine': (0, 0, -3 * math.sin(a)),
      },
    );
  });
}();

// --------------------------------------------------------------- victory

/// Clapping overhead over the bounce's knees.
final _victoryClap = () {
  final c = _src('clapHigh'), b = _src('bounce');
  return _bake(
    'victoryClap',
    'Victory, clapping overhead (loop; nothing held; from Clap overhead)',
    c.duration,
    (t) => _take(_at(c, t), _at(b, t), _legJoints),
  );
}();

/// The Dance, a fifth faster.
final _victoryDance = () {
  final d = _src('dance');
  const rate = 1.2;
  return _bake(
    'victoryDance',
    'Victory, dancing (loop; nothing held; from Dance)',
    d.duration / rate,
    (t) => _at(d, t * rate),
  );
}();

/// The Dance with a sword: the sword arm thrown up and out as the dance
/// throws it, the blade out to the side, never over the head.
final _victoryDanceSword = () {
  final d = _src('dance');
  const rate = 1.2;
  return _bake(
    'victoryDanceSword',
    'Victory, dancing (loop; sword; from Dance)',
    d.duration / rate,
    (t) {
      final p = _at(d, t * rate);
      final u = p['upperArmR'] ?? _zero;
      // The higher the arm, the more the blade points up along it.
      final up = ((-u.$3 - 60) / 80).clamp(0.0, 1.0);
      return _plus(p, {'handR': (30 * up, 0, 0)});
    },
  );
}();

/// Rap with both hands over the rap's feet (one forward, the knees
/// dropping on the beat).
final _victoryRap = () {
  final r2 = _src('rap2'), r = _src('rap');
  return _bake(
    'victoryRap',
    'Victory, rapping (loop; nothing held; from Rap (both hands))',
    r2.duration,
    (t) => _take(_at(r2, t), _at(r, t), _legJoints),
  );
}();

/// Rap with a mic, leaning back into it (Lean back's body).
final _victoryMic = () {
  final m = _src('rapMic'), l = _src('lean');
  return _bake(
    'victoryMic',
    'Victory, on the mic (loop; nothing held; from Rap with a mic and Lean back)',
    m.duration,
    (t) {
      final p = _at(m, t), b = _at(l, t);
      final lean = _take(p, b, ['spine', ..._legJoints]);
      return lean;
    },
  );
}();

/// Rapping with the free hand, the sword held high overhead, pumped on
/// the beat (the battle victory's raised sword).
final _victoryRapSword = () {
  final r2 = _src('rap2'), r = _src('rap');
  return _bake(
    'victoryRapSword',
    'Victory, sword up and rapping (loop; sword; from Rap (both hands))',
    r2.duration,
    (t) {
      final p = _take(_at(r2, t), _at(r, t), _legJoints);
      final beat = math.cos(2 * math.pi * t / (r2.duration / 2));
      return {
        ...p,
        'upperArmR': (-12, 0, -160 + 6 * beat),
        'lowerArmR': (-14 - 6 * beat, 0, 0),
        // (the blade up along the arm, high over the head)
        'handR': (45, 0, 0),
      };
    },
  );
}();

// ---------------------------------------------------------------- status
//
// Status effects, each a looping battle idle the game swaps in while the
// status lasts. The hands are posed for the stance's sword and shield;
// gearMove plays them for each loadout (gear_moves.dart).

/// The sword hand of the idle at ease: the arm hanging, the blade point
/// down and forward (the weapon lowered).
Pose _swordDown(double t) => _only(_at(_src('battleIdleEase'), t), _armsR);

Pose _only(Pose p, Iterable<String> joints) => {
  for (final j in joints)
    if (p.containsKey(j)) j: p[j]!,
};

/// Poisoned: Hit's winded fold held, the free hand on the stomach (Think's
/// arm across the body), the sword hanging as at ease, Sway's lean side
/// to side, slowed, the head lolling after it, the knees dipping
/// queasily twice a loop.
final _poisoned = () {
  final hit = hitStatusPoses, sway = _src('sway');
  final belly = _only(_at(_src('think'), 0), _armsL);
  final (fl, fr) = stanceFeet;
  final fold = _at(hit, 0.4);
  const rate = 0.8;
  final d = sway.duration / rate;
  return _bake(
    'poisoned',
    'Poisoned, a sickly sway (loop; sword, shield; from Hit, Sway and '
        'At ease)',
    d,
    (t) {
      final s = _at(sway, t * rate);
      final lean = (s['spine'] ?? _zero).$3, roll = (s['head'] ?? _zero).$3;
      final dip = 0.5 - 0.5 * math.cos(4 * math.pi * t / d);
      final legs = _legs(
        zL: fl,
        zR: fr,
        lift: -0.06 - 0.018 * dip,
        x: -0.005 * lean,
        z: -0.01,
      );
      final body = {..._take(_ready, fold, _trunk), ...belly, ..._swordDown(t)};
      return _plus(
        {...body, ...legs},
        {
          'spine': (5 + 3 * dip, 0, 1.3 * lean),
          'chest': (3, 0, 0),
          'neck': (0, 0, 1.5 * roll),
          'head': (8 + 6 * dip, 0, 1.8 * roll),
        },
      );
    },
  );
}();

/// Asleep standing: the idle at ease, slumping by degrees into Sad's
/// slump as the head drops; it wakes with a start (the head snaps up)
/// and Nod's bob shakes it off, then it nods off again.
final _dozing = () {
  final ease = _src('battleIdleEase'), sad = _src('sad'), nod = _src('nod');
  const d = 4.4;
  final droop = _track([
    (0, 0), (0.4, 0.05), (2.2, 0.55), (3.1, 1), (3.2, 1), (3.38, -0.2), //
    (3.8, 0), (d, 0),
  ]);
  final slump = _at(sad, sad.duration / 2);
  return _bake(
    'dozing',
    'Asleep, dozing on its feet (loop; sword, shield; from At ease, Sad '
        'and Nod)',
    d,
    (t) {
      final e = _at(ease, ease.duration * t / d);
      final w = droop(t);
      final wc = w.clamp(0.0, 1.0);
      // (Sad's hung head only a third of the way: the hat brim must not
      // cover the face)
      var p = _take(_take(e, slump, ['spine', 'chest'], wc * 0.9), slump, [
        'neck',
        'head',
      ], wc * 0.3);
      // Shaking it off: Nod, its bob half as deep, after the start.
      final u = t - 3.38;
      if (u > 0 && u < nod.duration) {
        final n = _at(nod, u);
        p = _plus(p, {'head': ((n['head'] ?? _zero).$1 * 0.5, 0, 0)});
      }
      final breath = math.sin(2 * math.pi * t / (d / 2));
      return _plus(p, {
        'lift': (-0.012 * w, 0, 0),
        // (the slump mostly in the back and shoulders, the head only
        // tipped a little and to the side: a hat brim never hides the
        // face)
        'chest': (1.5 * breath + 6 * w, 0, 0),
        'neck': (2 * w, 0, 0),
        'head': (2 * w, 0, 9 * w.clamp(0.0, 1.0)),
        'upperArmL': (5 * w.clamp(0.0, 1.0), 0, 0),
        'upperArmR': (4 * w.clamp(0.0, 1.0), 0, 0),
      });
    },
  );
}();

/// Low health: the stance hunched over (Hit's winded fold, half way),
/// low in the knees, the weapon lowered as at ease, the free hand on the
/// front knee; the battle idle's breath, twice as fast and three times
/// as deep, heaving the shoulders.
final _lowHealth = () {
  final hit = hitStatusPoses, bi = _src('battleIdle');
  final (fl, fr) = stanceFeet;
  final fold = _at(hit, 0.4);
  const breaths = 2, per = 1.05;
  const d = breaths * per;
  return _bake(
    'lowHealth',
    'Low health, hunched and panting (loop; sword, shield; from Battle '
        'idle and Hit)',
    d,
    (t) {
      final b = _at(bi, bi.duration * (t / per));
      final heave = 0.5 - 0.5 * math.cos(2 * math.pi * t / per);
      final legs = _legs(
        zL: fl,
        zR: fr,
        lift: -0.085 - 0.012 * heave,
        z: -0.015,
      );
      var p = _plus(_take(_ready, fold, _trunk), {
        'spine': (8, 0, 0),
        'chest': (4, 0, 0),
      });
      // The breath: the idle's rise and fall, three times as deep.
      final breath = <String, (double, double, double)>{
        for (final j in ['chest', 'head'])
          j: (3 * ((b[j] ?? _zero).$1 - (_ready[j] ?? _zero).$1), 0.0, 0.0),
      };
      p = _plus(p, breath);
      p = {
        ...p,
        ..._swordDown(t * 0.6),
        'upperArmL': (-28.0, 0.0, 6.0),
        'lowerArmL': (-24.0, 0.0, 0.0),
      };
      return _plus(
        {...p, ...legs},
        {
          'chest': (-4 * heave, 0, 0),
          'upperArmL': (0, 0, 3 * heave),
          'upperArmR': (-3 * heave, 0, -3 * heave),
          'neck': (-3 * heave, 0, 0),
        },
      );
    },
  );
}();

/// Hit's snap back, held: the stunned pose and the petrified one.
Pose _stiff(double lift) {
  final snap = _at(hitStatusPoses, 0.14);
  final (fl, fr) = stanceFeet;
  return {
    ..._take(_take(_ready, snap, _trunk, 0.6), snap, _arms, 0.35),
    ..._legs(zL: fl, zR: fr, lift: lift, z: -0.03),
  };
}

/// Stunned: frozen stiff in Hit's snap back (a fine tremble), then the
/// knees go and it wobbles round in circles, the head rolling wide (the
/// stars), Sway's lean twice as fast; then it jolts stiff again.
final _stunned = () {
  final sway = _src('sway');
  final (fl, fr) = stanceFeet;
  final stiff = _stiff(-0.03);
  const d = 3.2, from = 1.0, to = 2.75;
  return _bake(
    'stunned',
    'Stunned, stiff then wobbling (loop; sword, '
        'shield; from Hit and Sway)',
    d,
    (t) {
      // How far into the wobble (0 stiff, 1 wobbling), the jolt back quick.
      final w = _rise(t, from, from + 0.35) * (1 - _rise(t, to, to + 0.15));
      final a = 2 * math.pi * (t - from) / ((to - from) / 2);
      final s = _at(sway, 2 * (t - from));
      final lean = (s['spine'] ?? _zero).$3;
      final x = 0.028 * math.sin(a) * w, z = (-0.03 + 0.022 * math.cos(a)) * w;
      final tremble = (1 - w) * math.sin(2 * math.pi * 13 * t);
      final legs = _legs(
        zL: fl,
        zR: fr,
        lift: -0.03 - 0.035 * w,
        x: x,
        z: z - 0.03 * (1 - w),
      );
      final loose = _mix(stiff, _ready, 0.6);
      final p = _mix(stiff, loose, w);
      return _plus(
        {...p, ...legs},
        {
          'spine': (tremble, 0, -1.2 * lean * w),
          'chest': (-0.6 * tremble, 0, 0),
          'neck': (0, 0, 6 * math.cos(a - 0.6) * w),
          'head': (
            7 * math.sin(a - 0.6) * w + 0.8 * tremble,
            0,
            11 * math.cos(a - 0.9) * w,
          ),
        },
      );
    },
  );
}();

/// Petrified (stone, or frozen in ice): Hit's snap back, held dead
/// still.
final _petrified = () {
  final p = _stiff(-0.05);
  return _bake(
    'petrified',
    'Petrified, frozen still (loop; sword, shield; from Hit, held)',
    2.0,
    (t) => p,
    fps: 2,
  );
}();

/// Berserk: Bounce to the beat, faster and twice as deep, the feet wide
/// in the stance, the sword up as in the high guard, the head banging on
/// every bounce (Head bang).
final _berserk = () {
  final b = _src('bounce'), hb = _src('headbang'), hi = _src('battleIdleHigh');
  final (fl, fr) = stanceFeet;
  const rate = 1.3;
  final beat = b.duration / rate;
  final d = 2 * beat;
  return _bake(
    'berserk',
    'Berserk, bouncing with rage (loop; sword, shield; from Bounce to the '
        'beat, Head bang and the high guard)',
    d,
    (t) {
      final u = (t % beat) / beat;
      final p = _at(b, u * b.duration);
      final drop = (p['lift']?.$1 ?? 0) - (_at(b, 0)['lift']?.$1 ?? 0);
      final legs = _legs(
        zL: fl + 0.03,
        zR: fr - 0.03,
        lift: -0.08 + 2 * drop,
        z: 0.01,
        splay: 9,
      );
      final h = _at(hi, hi.duration * t / d);
      final bang = _at(hb, u * hb.duration);
      var body = _take(h, bang, ['neck', 'head'], 0.4);
      body = _plus(body, {
        'spine': (8, 0, 0),
        'chest': (6, 0, 0),
        'lowerArmR': (-60 * drop, 0, 0),
        'lowerArmL': (-40 * drop, 0, 0),
      });
      return {...body, ...legs};
    },
  );
}();

// ------------------------------------------------------------- the field
//
// Field moves for a 3D JRPG's towns and dungeons, cut from what we have:
//
//   turns:      the idle, the pelvis turning over two (four) pivot steps
//   walk back:  the walk played backwards, slower
//   push, pull: the walk's gait slowed and leaning, the arms out at a block
//   run stop:   a skid out of the run, leaning back (Startled's arms)
//   jump back:  Startled at twice the speed, its hop sent backwards
//   get up:     Fall over and Sit down played backwards
//   chair:      the idle's upper body over legs bent onto a seat
//   drink:      Rap with a mic's hand at the lips, the head tipped back
//   fall, land: the big jump's apex (the arms flailing) and its landing
//
// A game moves the root: [fieldRootTurn] and the clip extras
// (glb_moves.dart: `rootSpeed`, `rootTurnDegrees`, `rootOffset`).

/// The idle's upper body at [t] (its breathing), the legs standing.
Pose _idleAt(double t) => _at(_src('idle'), t);

/// Half the width between the hip joints, in 'slide' units (Juno's 8 cm
/// over her size).
const _hipHalf = 0.09;

(double, double) _rot((double, double) p, double deg) {
  final a = deg * math.pi / 180, c = math.cos(a), s = math.sin(a);
  // Turning to the left (+yaw) takes ahead (+z) towards the left (+x).
  return (p.$1 * c + p.$2 * s, -p.$1 * s + p.$2 * c);
}

/// A turn on the spot of [total] degrees (+ to the left) in [steps] pivot
/// steps over [d] seconds: each step the body turns about one hip joint,
/// that foot planted (its leg twisting under the turning pelvis), while
/// the other foot lifts and is set down under its own hip. The planted
/// foot swivels on the spot after the pelvis once it is left far enough
/// behind ([_toeOut], [_toeIn] degrees: left a whole step behind, its
/// toes or its heel went across the other shoe), and on the last step
/// all the way to the new heading, so the turn ends standing square.
const _toeOut = 35.0, _toeIn = 10.0;

Move _turn(String id, String label, double total, int steps, double d) {
  final per = total / steps;
  // Where a foot set down at [from] has swivelled to when the pelvis
  // reaches [yaw] on step [i].
  double planted(double from, double yaw, bool leftFoot, int i) {
    if (i == steps - 1) return total;
    final most = (per > 0) == leftFoot ? _toeIn : _toeOut;
    return (yaw - from).abs() <= most ? from : yaw - per.sign * most;
  }

  const lead = 0.06;
  final stepLen = (d - 2 * lead) / steps;
  // The state at the start of each step: hip joints (x, z), yaw, and the
  // yaw each foot was set down at.
  final starts =
      <((double, double), (double, double), double, double, double)>[];
  var l = (_hipHalf, 0.0), r = (-_hipHalf, 0.0);
  var yaw = 0.0, footL = 0.0, footR = 0.0;
  // Turning left, the left foot opens first (pivot on the right).
  var swingLeft = total > 0;
  for (var i = 0; i < steps; i++) {
    starts.add((l, r, yaw, footL, footR));
    final pivot = swingLeft ? r : l;
    (double, double) about((double, double) p) {
      final q = _rot((p.$1 - pivot.$1, p.$2 - pivot.$2), per);
      return (pivot.$1 + q.$1, pivot.$2 + q.$2);
    }

    if (swingLeft) {
      l = about(l);
      footL = yaw + per;
      footR = planted(footR, yaw + per, false, i);
    } else {
      r = about(r);
      footR = yaw + per;
      footL = planted(footL, yaw + per, true, i);
    }
    yaw += per;
    swingLeft = !swingLeft;
  }
  Pose at(double t) {
    final i = ((t - lead) / stepLen).floor().clamp(0, steps - 1);
    final u = ((t - lead - i * stepLen) / stepLen).clamp(0.0, 1.0);
    final e = _ease(u);
    final (l0, r0, y0, fl, fr) = starts[i];
    final left = (total > 0) == (i.isEven);
    final pivot = left ? r0 : l0;
    (double, double) about((double, double) p) {
      final q = _rot((p.$1 - pivot.$1, p.$2 - pivot.$2), per * e);
      return (pivot.$1 + q.$1, pivot.$2 + q.$2);
    }

    final y = y0 + per * e;
    final l1 = left ? about(l0) : l0, r1 = left ? r0 : about(r0);
    final mid = ((l1.$1 + r1.$1) / 2, (l1.$2 + r1.$2) / 2);
    // The swinging foot: up and over, turning to the new heading.
    final up = math.sin(math.pi * u);
    final swingYaw = (left ? fl : fr) + (y0 + per - (left ? fl : fr)) * e;
    // (the planted foot's own heading: swivelling after the pelvis)
    final plantL = fl + (planted(fl, y0 + per, true, i) - fl) * e;
    final plantR = fr + (planted(fr, y0 + per, false, i) - fr) * e;
    Pose leg(String s, bool swing, double footYaw) => {
      'upperLeg$s': (swing ? -22 * up : 0, footYaw - y, 0),
      'lowerLeg$s': (swing ? 40 * up : 0, 0, 0),
      'foot$s': (swing ? -18 * up : 0, 0, 0),
    };
    // The body leads the feet a little: the head looks into the turn.
    final look = per.sign * 12 * math.sin(math.pi * ((t / d).clamp(0.0, 1.0)));
    return _plus(
      {
        ..._idleAt(t),
        'hips': (0, y, 0),
        'slide': (mid.$1, mid.$2, 0),
        'lift': (-0.012 * up, 0, 0),
        ...leg('L', left, left ? swingYaw : plantL),
        ...leg('R', !left, left ? plantR : swingYaw),
      },
      {'head': (0, look, 0), 'neck': (0, look * 0.5, 0)},
    );
  }

  return _bake(id, label, d, at, loop: false);
}

final _turnLeft = _turn(
  'turnLeft',
  'Turn left 90° (once; root turns)',
  90,
  2,
  0.9,
);
final _turnRight = _turn(
  'turnRight',
  'Turn right 90° (once; root turns)',
  -90,
  2,
  0.9,
);
final _turnAround = _turn(
  'turnAround',
  'Turn around 180° (once; root turns)',
  180,
  4,
  1.5,
);

/// The walk played backwards, a little slower: the feet still go with the
/// floor (the root goes back).
final _walkBack = () {
  final w = _src('walk');
  const d = 1.3;
  return _bake(
    'walkBack',
    'Walk backwards (loop; from Walk, reversed)',
    d,
    (t) => _at(w, w.duration * (1 - t / d)),
  );
}();

/// The walk's gait slowed, short steps, leaning into the push.
const _pushGait = Gait(
  speed: 0.7,
  onFloor: 0.62,
  reach: 0.17,
  heelOff: 30,
  strike: -6,
  clearance: 0.04,
  high: 0.79,
  dip: 0.02,
  dipAt: 0.1,
  turn: 4,
  lean: 20,
  armSwing: 0,
  elbow: 0,
  elbowSwing: 0,
  armOut: 0,
  kick: 0.1,
  pullBack: 0.5,
);

/// Both hands out at a block's face (chest high), the shoulders
/// working with the steps.
Pose _blockArms(double p, double reach) => {
  'upperArmL': (-72 + 4 * math.sin(4 * math.pi * p), 0, 14),
  'upperArmR': (-72 - 4 * math.sin(4 * math.pi * p), 0, -14),
  'lowerArmL': (-reach, 0, 0),
  'lowerArmR': (-reach, 0, 0),
  'handL': (-40, 0, 0),
  'handR': (-40, 0, 0),
};

final _push = () {
  final g = gaitMove('push', '', 1.7, _pushGait);
  return _bake(
    'push',
    'Push a block (loop; from Walk, slowed and leaning)',
    g.duration,
    (t) => {..._at(g, t), ..._blockArms(t / g.duration, 28)},
  );
}();

/// Pulling: the push's gait upright, played backwards (the feet set down
/// toes first), the arms gripping lower.
final _pull = () {
  final g = gaitMove(
    'pull',
    '',
    1.9,
    const Gait(
      speed: 0.6,
      onFloor: 0.62,
      reach: 0.16,
      heelOff: 28,
      strike: -6,
      clearance: 0.04,
      high: 0.79,
      dip: 0.02,
      dipAt: 0.1,
      turn: 4,
      lean: -4,
      armSwing: 0,
      elbow: 0,
      elbowSwing: 0,
      armOut: 0,
      kick: 0.1,
      pullBack: 0.5,
    ),
  );
  final d = g.duration;
  return _bake(
    'pull',
    'Pull a block (loop; from Walk, slowed, backwards)',
    d,
    (t) => _plus(
      {..._at(g, d - t), ..._blockArms(t / d, 18)},
      {
        'spine': (-6, 0, 0),
        'upperArmL': (14, 0, 0),
        'upperArmR': (14, 0, 0),
        'handL': (60, 0, 0),
        'handR': (60, 0, 0),
      },
    ),
  );
}();

/// The run stopped short: both feet planted ahead, skidding the last of
/// the run's speed away as the body leans back (Startled's flung arms),
/// then a step back under the hips and the idle.
final _runStop = () {
  final st = _src('startled');
  const d = 1.0, skid = 0.6, stop = 0.34;
  // Ease out from the run's speed (3.6 m/s) to a stop.
  double s(double t) {
    final u = (t / stop).clamp(0.0, 1.0);
    return skid * (1 - (1 - u) * (1 - u));
  }

  final low = _track([
    (0, -0.03),
    (0.12, -0.1),
    (0.4, -0.11),
    (0.7, -0.04),
    (1.0, 0),
  ]);
  final ahead = _track([
    (0, 0.18),
    (0.4, 0.22),
    (0.55, 0.22),
    (0.8, 0.0),
    (1.0, 0),
  ]);
  final back = _track([(0, -0.05), (0.4, -0.02), (0.6, 0.0), (1.0, 0)]);
  final upL = _track([(0, 0), (0.55, 0), (0.67, 0.07), (0.8, 0), (1.0, 0)]);
  final lean = _track([(0, 4), (0.12, -16), (0.4, -14), (0.75, -3), (1.0, 0)]);
  return _bake(
    'runStop',
    'Run, skid to a stop (once; root moves ahead)',
    d,
    loop: false,
    (t) {
      final z = s(t);
      final legs = _legs(
        zL: z + ahead(t),
        zR: z + back(t),
        yL: upL(t),
        lift: low(t),
        z: z,
        splay: 3,
      );
      final arms = _only(_at(st, 0.3), _arms);
      final body = _take(
        _idleAt(t),
        arms,
        _arms,
        0.8 * (1 - _rise(t, 0.45, 0.95)),
      );
      final p = _plus(body, {
        'spine': (lean(t), 0, 0),
        'chest': (lean(t) * 0.4, 0, 0),
        'head': (-lean(t) * 0.5, 0, 0),
      });
      return {...p, ...legs};
    },
  );
}();

/// "!": Startled at twice the speed, its little hop sent backwards.
final _jumpBack = () {
  final st = _src('startled');
  const d = 0.95, hop = -0.32;
  final z = _track([(0, 0), (0.12, 0), (0.4, hop), (0.95, hop)]);
  final up = _track([(0, 0), (0.12, 0), (0.26, 0.07), (0.4, 0), (0.95, 0)]);
  final low = _track([
    (0, 0), (0.1, -0.06), (0.16, 0.02), (0.28, 0.06), (0.42, -0.09), //
    (0.6, -0.07), (0.95, 0),
  ]);
  return _bake(
    'jumpBack',
    'Jump back, startled "!" (once; root moves back)',
    d,
    loop: false,
    (t) {
      final legs = _legs(
        zL: z(t) + 0.03 * up(t),
        zR: z(t) - 0.02 * up(t),
        yL: up(t),
        yR: up(t),
        lift: low(t),
        z: z(t),
        splay: 6,
      );
      final upper = _only(_at(st, 2 * t), [..._trunk, ..._arms]);
      return _mix(
        {..._idleAt(t), ...upper, ...legs},
        {..._idleAt(t), ...legs},
        _rise(t, 0.8, 0.95),
      );
    },
  );
}();

/// [id] played backwards over [d] seconds (a getting up).
Move _reversed(String id, String newId, String label, double d) {
  final m = _src(id);
  return _bake(
    newId,
    label,
    d,
    loop: false,
    (t) => _at(m, m.duration * (1 - _ease(t / d))),
  );
}

final _getUp = _reversed(
  'lie',
  'getUp',
  'Get up off the floor (once; from Fall over, reversed)',
  1.8,
);
final _standUp = _reversed(
  'sit',
  'standUp',
  'Stand up from the floor (once; from Sit down, reversed)',
  1.3,
);

/// Sitting down on a chair behind: the hips go back and down onto the
/// seat (the feet planted), the body leaning over and coming upright,
/// the hands on the thighs; then held, breathing.
Pose _chairAt(double t, double k) {
  // (The walk's leg lengths: the feet stay where they stand.)
  final legs = {
    'lift': (-0.36 * k, 0.0, 0.0),
    'slide': (0.0, -0.3 * k, 0.0),
    ...plantedLegs(-0.36 * k, 0, -0.3 * k),
  };
  final lean = 22 * math.sin(math.pi * k.clamp(0.0, 1.0)) + 4 * k;
  return _plus(
    _take(
      {..._idleAt(t), ...legs},
      {
        'upperArmL': (-28, 0, 10),
        'upperArmR': (-28, 0, -10),
        'lowerArmL': (-40, 0, 0),
        'lowerArmR': (-40, 0, 0),
      },
      ['upperArmL', 'upperArmR', 'lowerArmL', 'lowerArmR'],
      k,
    ),
    {
      'spine': (lean, 0, 0),
      'chest': (lean * 0.3, 0, 0),
      'head': (-lean * 0.4, 0, 0),
    },
  );
}

final _sitChair = _bake(
  'sitChair',
  'Sit on a chair (once, then held; seat behind)',
  1.6,
  loop: false,
  (t) => _chairAt(t, _rise(t, 0.1, 1.2)),
);

final _standChair = _bake(
  'standFromChair',
  'Stand up from a chair (once)',
  1.3,
  loop: false,
  (t) => _chairAt(t, 1 - _rise(t, 0.05, 1.15)),
);

/// Drinking a potion: Rap with a mic's hand to the lips, the head tipped
/// back for a long swig, then down.
final _drink = () {
  final mic = _src('rapMic');
  final atLips = _only(_at(mic, 0), _armsR);
  return _bake(
    'drinkPotion',
    'Drink a potion (once; from Rap with a mic)',
    2.2,
    loop: false,
    (t) {
      final up = _rise(t, 0.1, 0.55) * (1 - _rise(t, 1.6, 2.1));
      final tip = _rise(t, 0.5, 0.8) * (1 - _rise(t, 1.35, 1.65));
      return _plus(_take(_idleAt(t), atLips, _armsR, up), {
        'neck': (-12 * tip, 0, 0),
        'head': (-26 * tip, -16 * tip, 0),
        'chest': (-5 * tip, 0, 0),
        'upperArmR': (12 * tip, 0, 28 * up),
      });
    },
  );
}();

/// Falling (loop): the big jump at its height, the arms flailing and
/// the legs pedalling; the game moves the root down.
final _fall = () {
  final jb = _src('jumpBig');
  final apex = _at(jb, jumpTimings['jumpBig']!.apex);
  const d = 0.8;
  return _bake('fall', 'Fall (loop; from Big jump, the arms flailing)', d, (t) {
    final w = 2 * math.pi * t / d;
    return _plus(
      {...apex, 'lift': (0, 0, 0)},
      {
        'upperArmL': (-10 * math.sin(w), 0, 70 + 25 * math.sin(w)),
        'upperArmR': (10 * math.sin(w), 0, -70 - 25 * math.sin(w + 1)),
        'lowerArmL': (0, 0, 20 * math.sin(w + 0.5)),
        'lowerArmR': (0, 0, -20 * math.sin(w + 1.5)),
        'upperLegL': (-12 * math.sin(w), 0, 0),
        'upperLegR': (12 * math.sin(w), 0, 0),
        'lowerLegL': (10 + 10 * math.sin(w), 0, 0),
        'lowerLegR': (10 - 10 * math.sin(w), 0, 0),
        'head': (-6, 0, 0),
      },
    );
  });
}();

/// Landing: the big jump from touch down to standing.
final _land = () {
  final jb = _src('jumpBig');
  final jt = jumpTimings['jumpBig']!;
  final d = jt.end - jt.land + 0.05;
  return _bake(
    'land',
    'Land (once; from Big jump)',
    d,
    loop: false,
    (t) => _at(jb, jt.land - 0.05 + t),
  );
}();

// ------------------------------------------------- the field, by reach
//
// Field moves that set the hands and feet on things: a ladder's rungs, a
// ledge, a door's handle, an item passed from hand to hand. The limbs are
// solved to the points (a two-bone reach) in metres of the base figure
// (Juno), so a planted foot or a gripping hand stays where it is put:
//
//   strafe:      the idle's upper body over legs stepping to the side,
//                step and close, the feet facing ahead
//   ladder:      the hands with the opposite feet, rung over rung
//   ledge:       hang, pull up, press over the edge, a knee up, stand
//   door:        a hand to the handle, a push, two steps through
//   give, take:  a hand out at chest height; both hands take it
//
// A game moves the root (glb_moves.dart: `rootSpeed` with `rootDir`,
// `rootClimb`, `rootOffset` with `rootRise`, `handleAt`, `handoffAt`).

/// Metres of 'lift' and 'slide' (the base figure's size).
const _unit = 0.865 / 0.95;

/// The base figure at rest (metres): the hips' height, the hip joints
/// from the hips, the ankle's height, the bones.
const _hipsUp = 0.865, _hipX = 0.076, _hipDown = 0.04, _ankleUp = 0.105;
const _thigh = 0.365, _shin = 0.355, _upperArm = 0.21, _foreArm = 0.2;
const _spineLen = 0.105, _chestLen = 0.13, _shoulderX = 0.158;
const _shoulderUp = 0.09;
const _deg = 180 / math.pi;

typedef _V = (double, double, double);

_V _add(_V a, _V b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
_V _sub(_V a, _V b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);

/// [v] turned [deg] about X (+: up turns to ahead, a lean forward).
_V _pitch(_V v, double deg) {
  final a = deg / _deg, c = math.cos(a), s = math.sin(a);
  return (v.$1, v.$2 * c - v.$3 * s, v.$2 * s + v.$3 * c);
}

/// The angles of a two-bone limb (bones [a] and [b]) hanging from its
/// root that set its end at [to] (metres, in its parent's axes, from the
/// root): the first bone's bend (X) and side (Z), then the second bone's
/// bend (a knee bends back, an [elbow] forward). Out of reach: straight
/// at it.
(double, double, double) _reach(
  _V to,
  double a,
  double b, {
  bool elbow = false,
}) {
  var (x, y, z) = to;
  final len = math.sqrt(x * x + y * y + z * z);
  final d = len.clamp((a - b).abs() + 0.03, a + b - 0.0005);
  if (len > 1e-9) {
    x *= d / len;
    y *= d / len;
    z *= d / len;
  }
  final k = math.acos(((d * d - a * a - b * b) / (2 * a * b)).clamp(-1.0, 1.0));
  final low = elbow ? -k : k;
  // The end in the limb's own plane, then its side and its bend.
  final py = -a - b * math.cos(low), pz = -b * math.sin(low);
  final side = math.asin((x / -py).clamp(-1.0, 1.0));
  var bend = math.atan2(z, y) - math.atan2(pz, py * math.cos(side));
  while (bend > math.pi) {
    bend -= 2 * math.pi;
  }
  while (bend < -math.pi) {
    bend += 2 * math.pi;
  }
  return (bend * _deg, side * _deg, low * _deg);
}

/// The hips at [hips] (metres from the root) and the ankles at [l] and
/// [r]: the hips' place and the legs' angles, the feet flat ([toeL] /
/// [toeR] degrees toes down).
Pose _legsTo(_V hips, _V l, _V r, {double toeL = 0, double toeR = 0}) {
  Pose leg(String s, double sx, _V at, double toe) {
    final joint = _add(hips, (sx * _hipX, -_hipDown, 0));
    final (u, side, k) = _reach(_sub(at, joint), _thigh, _shin);
    return {
      'upperLeg$s': (u, 0, side),
      'lowerLeg$s': (k, 0, 0),
      'foot$s': (-(u + k) + toe, 0, -side),
    };
  }

  return {
    'lift': ((hips.$2 - _hipsUp) / _unit, 0, 0),
    'slide': (hips.$1 / _unit, hips.$3 / _unit, 0),
    'hips': _zero,
    ...leg('L', 1, l, toeL),
    ...leg('R', -1, r, toeR),
  };
}

/// One leg ([sx] +1 the left) with its ankle at [at], as [_legsTo], but
/// the knee pointing toward [knee]: for a foot beside or above the hip,
/// where the bend and side of [_legsTo] turn the knee any way at all.
Pose _legKnee(_V hips, double sx, _V at, _V knee, {double toe = 0}) {
  Vector3 v(_V p) => Vector3(p.$1, p.$2, p.$3);
  final to = v(_sub(at, _add(hips, (sx * _hipX, -_hipDown, 0))));
  final d = to.length.clamp(0.12, _thigh + _shin - 0.0005);
  final line = to.normalized();
  final way = v(knee)..sub(line * line.dot(v(knee)));
  way.normalize();
  // Along the line to the ankle as far as the thigh goes, the rest of it
  // toward the knee.
  final along = (_thigh * _thigh + d * d - _shin * _shin) / (2 * d);
  final off = math.sqrt(math.max(0, _thigh * _thigh - along * along));
  final thigh = (line * along + way * off)..normalize();
  final bend = math.acos(
    ((d * d - _thigh * _thigh - _shin * _shin) / (2 * _thigh * _shin)).clamp(
      -1.0,
      1.0,
    ),
  );
  final x = way.cross(line)..normalize();
  final y = -thigh;
  final z = x.cross(y);
  final upper = Matrix4(
    x.x,
    x.y,
    x.z,
    0, //
    y.x,
    y.y,
    y.z,
    0,
    z.x,
    z.y,
    z.z,
    0,
    0,
    0,
    0,
    1,
  );
  // The foot flat, whatever the leg does.
  final foot = Matrix4.rotationX(-bend)
    ..multiply(upper.transposed())
    ..multiply(Matrix4.rotationX(toe / _deg));
  // (the angles a pose names: about Y, then X, then Z)
  _V angles(Matrix4 m) => (
    math.asin((-m.entry(1, 2)).clamp(-1.0, 1.0)) * _deg,
    math.atan2(m.entry(0, 2), m.entry(2, 2)) * _deg,
    math.atan2(m.entry(1, 0), m.entry(1, 1)) * _deg,
  );
  final s = sx > 0 ? 'L' : 'R';
  return {
    'upperLeg$s': angles(upper),
    'lowerLeg$s': (bend * _deg, 0, 0),
    'foot$s': angles(foot),
  };
}

/// The arms' angles that set the wrists at [l] and [r] (metres from the
/// root; null: that arm left out), the hips at [hips], the spine leaning
/// [sp] and the chest [cp] degrees forward.
Pose _armsTo(_V hips, _V? l, _V? r, {double sp = 0, double cp = 0}) {
  final spine = _add(hips, (0, _spineLen, 0));
  final chest = _add(spine, _pitch((0, _chestLen, 0), sp));
  Pose arm(String s, double sx, _V at) {
    final shoulder = _add(
      chest,
      _pitch((sx * _shoulderX, _shoulderUp, 0), sp + cp),
    );
    final to = _pitch(_sub(at, shoulder), -(sp + cp));
    final (u, side, k) = _reach(to, _upperArm, _foreArm, elbow: true);
    return {'upperArm$s': (u, 0, side), 'lowerArm$s': (k, 0, 0)};
  }

  return {if (l != null) ...arm('L', 1, l), if (r != null) ...arm('R', -1, r)};
}

/// Closed hands (0 open to 1 closed), as a clip keys them.
Pose _fists(double l, double r) => {'fistL': (l, 0, 0), 'fistR': (r, 0, 0)};

/// Stepping to the side, [side] +1 to the left (-1 the right): the lead
/// foot steps out, the other closes in after it, both facing ahead, the
/// knees soft for the wide steps; the idle's upper body leaning a touch
/// into the way it goes, the arms a little out.
Move _strafe(String id, String label, double side) {
  const d = 0.7, stride = 0.36, swing = 0.35, gap = 0.15, up = 0.06;
  // How far a planted foot goes by under the hips (the floor's way).
  const travel = stride * (1 - swing);
  final stand = _idleAt(0);
  (double, double) foot(double p, double from, double middle) {
    final u = (p - from) % 1.0;
    if (u < swing) {
      final e = _ease(u / swing);
      return (
        middle + side * travel * (e - 0.5),
        up * math.sin(math.pi * u / swing),
      );
    }
    final v = (u - swing) / (1 - swing);
    return (middle + side * travel * (0.5 - v), 0);
  }

  return _bake(id, label, d, (t) {
    final p = t / d;
    final lead = foot(p, 0, side * gap), trail = foot(p, 0.5, -side * gap);
    final (l, r) = side > 0 ? (lead, trail) : (trail, lead);
    // Lowest as the weight is on both feet (after each foot lands).
    final bob = 0.006 * (1 + math.cos(4 * math.pi * (p - 0.42)));
    final hips = (0.0, _hipsUp - 0.05 - bob, 0.0);
    return {
      ..._plus(stand, {
        'spine': (0, 0, -3 * side),
        'neck': (0, 0, 2 * side),
        'upperArmL': (0, 0, 6),
        'upperArmR': (0, 0, -6),
      }),
      ..._legsTo(hips, (l.$1, _ankleUp + l.$2, 0), (r.$1, _ankleUp + r.$2, 0)),
    };
  });
}

final _strafeLeft = _strafe(
  'strafeLeft',
  'Strafe left, a side step (loop; root goes left)',
  1,
);
final _strafeRight = _strafe(
  'strafeRight',
  'Strafe right, a side step (loop; root goes right)',
  -1,
);

/// The ladder (base figure): rungs a quarter metre apart, a loop's time,
/// the part of it a hand or foot is off its rung, the highest a foot and a
/// hand plant (metres from the root), how far ahead they are, how far back
/// off the rungs one comes as it goes up.
const _rung = 0.25, _ladderD = 1.2, _ladderSwing = 0.4;
const _ladderDrop = 2 * _rung * (1 - _ladderSwing);
const _footTop = 0.65, _handTop = 1.48, _footZ = 0.2, _handZ = 0.24;
const _ladderOff = 0.06;

/// How far back from the root the hips are on a ladder: the arms reach
/// ahead to the rungs, the elbows low.
const _ladderBack = -0.04;

/// A hand or foot on the ladder at [p] of the loop, starting its climb at
/// [from]: (height, how far back off the rungs, how open the hand).
/// Planted, it goes down with its rung; going up it leaves and lands at
/// the rungs' speed (no jolt at either end).
(double, double, double) _ladderLimb(double p, double from, double top) {
  final u = (p - from) % 1.0;
  if (u < _ladderSwing) {
    final s = u / _ladderSwing, s2 = s * s, s3 = s2 * s;
    const m = -_ladderDrop * _ladderSwing / (1 - _ladderSwing);
    final y =
        (2 * s3 - 3 * s2 + 1) * (top - _ladderDrop) +
        (s3 - 2 * s2 + s) * m +
        (-2 * s3 + 3 * s2) * top +
        (s3 - s2) * m;
    final arc = math.sin(math.pi * s);
    return (y, _ladderOff * arc, arc);
  }
  final v = (u - _ladderSwing) / (1 - _ladderSwing);
  return (top - _ladderDrop * v, 0, 0);
}

/// On a ladder: the hips at [at], the ankles at [lf] / [rf] and the wrists
/// at [lh] / [rh] (metres from the root), the toes [toeL] / [toeR] down,
/// the hands [shutL] / [shutR] closed, the spine leaning [sp] degrees
/// (the chest half that), the neck and head [neck] / [head].
Pose _onLadder(
  _V at,
  _V lf,
  _V rf,
  _V lh,
  _V rh, {
  required double toeL,
  required double toeR,
  required double shutL,
  required double shutR,
  double sp = 4,
  double neck = -4,
  double head = -10,
}) {
  final cp = sp / 2;
  return {
    ..._idleAt(0),
    'spine': (sp, 0, 0),
    'chest': (cp, 0, 0),
    'neck': (neck, 0, 0),
    'head': (head, 0, 0),
    'handL': (20, 0, 0),
    'handR': (20, 0, 0),
    ..._legsTo(at, lf, rf, toeL: toeL, toeR: toeR),
    ..._armsTo(at, lh, rh, sp: sp, cp: cp),
    ..._fists(shutL, shutR),
  };
}

/// The ladder at [p] of its loop: the hips, each limb's place and how
/// open (off its rung) it is.
({
  _V at,
  _V lf,
  _V rf,
  _V lh,
  _V rh,
  double oLf,
  double oRf,
  double oLh,
  double oRh,
})
_ladderAt(double p) {
  final lf = _ladderLimb(p, 0, _footTop), rf = _ladderLimb(p, 0.5, _footTop);
  final rh = _ladderLimb(p, 0, _handTop), lh = _ladderLimb(p, 0.5, _handTop);
  return (
    at: (0.012 * math.sin(2 * math.pi * p), _hipsUp, _ladderBack),
    lf: (0.11, lf.$1, _footZ - lf.$2),
    rf: (-0.11, rf.$1, _footZ - rf.$2),
    lh: (0.2, lh.$1, _handZ - lh.$2),
    rh: (-0.2, rh.$1, _handZ - rh.$2),
    oLf: lf.$3,
    oRf: rf.$3,
    oLh: lh.$3,
    oRh: rh.$3,
  );
}

/// Climbing a ladder (loop): the rungs a quarter metre apart, each hand
/// and foot going up two of them a loop, the right hand with the left
/// foot, then the left hand with the right foot; a planted hand or foot
/// goes down with its rung as the root climbs, the hands closed on the
/// rungs, the head up.
final _ladder = _bake(
  'ladderClimb',
  'Climb a ladder (loop; root climbs)',
  _ladderD,
  grounded: false,
  (t) {
    final l = _ladderAt(t / _ladderD);
    return _onLadder(
      l.at,
      l.lf,
      l.rf,
      l.lh,
      l.rh,
      toeL: 8 + 20 * l.oLf,
      toeR: 8 + 20 * l.oRf,
      shutL: 1 - 0.8 * l.oLh,
      shutR: 1 - 0.8 * l.oRh,
    );
  },
);

/// The floor at a ladder's top, above the root where Climb off a ladder's
/// top starts (base figure; `rootRise` says for this character).
const fieldLadderTop = 1.45;

/// Climbing off a ladder's top onto the floor, from the loop's first pose
/// (a game plays it once the root is [fieldLadderTop] under the floor):
/// both hands up onto the floor's edge, a foot up a rung, the other up a
/// rung, the left foot up and over onto the floor, the body pushed up
/// over the hands, the right foot on, and standing (the root then goes up
/// and ahead: `rootRise`, `rootOffset`).
final _ladderTop = () {
  const d = 2.8, h = fieldLadderTop, gripY = h + 0.03, gripZ = 0.26;
  const onZ = 0.45, onY = h + _ankleUp;
  final s = _ladderAt(0);
  final hy = _track([
    (0, _hipsUp), (0.3, _hipsUp + 0.015), (0.7, 1.1), (1.1, 1.35), //
    (1.35, 1.6), (1.55, 1.72), (1.8, 1.82), (2.2, 2.2), (2.6, h + _hipsUp), //
    (d, h + _hipsUp),
  ]);
  final hz = _track([
    (0, _ladderBack), (0.7, 0), (1.1, 0), (1.5, 0.05), (1.8, 0.2), //
    (2.2, 0.4), (2.6, onZ),
    (d, onZ),
  ]);
  final lean = _track([
    (0, 4),
    (0.7, 6),
    (1.3, 14),
    (1.7, 18),
    (2.1, 9),
    (2.6, 1),
    (d, 0),
  ]);
  final neck = _track([(0, -4), (1.4, -2), (2.4, 0), (d, 0)]);
  final head = _track([(0, -10), (0.8, -12), (1.6, 4), (2.4, 0), (d, 0)]);
  // A foot or hand moved from [from] to [to] over [a]..[b], back off the
  // rungs as it goes; [over]: up first, then ahead (onto the floor).
  (_V, double) move(
    _V from,
    _V to,
    double a,
    double b,
    double t, {
    bool over = false,
  }) {
    final u = ((t - a) / (b - a)).clamp(0.0, 1.0);
    final arc = math.sin(math.pi * u);
    final up = over ? _rise(t, a, a + (b - a) * 0.6) : _ease(u);
    final ahead = over ? _rise(t, a + (b - a) * 0.35, b) : _ease(u);
    return (
      (
        from.$1 + (to.$1 - from.$1) * _ease(u),
        from.$2 + (to.$2 - from.$2) * up + (over ? 0.08 * arc : 0),
        from.$3 + (to.$3 - from.$3) * ahead - _ladderOff * arc,
      ),
      arc,
    );
  }

  final stand = _idleAt(0);
  return _bake(
    'ladderClimbTop',
    "Climb off a ladder's top onto the floor (once; root goes up and ahead)",
    d,
    loop: false,
    grounded: false,
    (t) {
      // The left foot up a rung, the right up a rung, the left over onto
      // the floor, then the right.
      final lf1 = (s.lf.$1, s.lf.$2 + 2 * _rung, s.lf.$3);
      final rf1 = (s.rf.$1, s.rf.$2 + 2 * _rung, s.rf.$3);
      final (lf, aL) = t < 1.2
          ? move(s.lf, lf1, 0.3, 0.7, t)
          : move(lf1, (0.096, onY, onZ), 1.2, 1.7, t, over: true);
      final (rf, aR) = t < 1.8
          ? move(s.rf, rf1, 0.7, 1.1, t)
          : move(rf1, (-0.096, onY, onZ), 1.8, 2.3, t, over: true);
      // (the left foot swings out to the side and over, its knee out: in
      // front the leg would fold flat and the knee go through the chest)
      final out = math.sin(math.pi * _rise(t, 1.2, 1.7));
      final wide = _add(lf, (0.08 * out, 0, 0));
      final toeL = t < 1.2 ? 8 + 20 * aL : 8 * (1 - _rise(t, 1.2, 1.7));
      final toeR = t < 1.8 ? 8 + 20 * aR : 8 * (1 - _rise(t, 1.8, 2.3));
      // Both hands up onto the floor's edge.
      final (rh, oR) = move(s.rh, (-0.2, gripY, gripZ), 0, 0.45, t);
      final (lh, oL) = move(s.lh, (0.2, gripY, gripZ), 0.25, 0.6, t);
      final hips = (s.at.$1, hy(t), hz(t));
      // The left hand lets go first and swings out for balance, over the
      // knee coming round under it; the right one bears on the edge, a
      // little further out as the thigh under it straightens.
      final free = _rise(t, 1.02, 1.36), bear = _rise(t, 1.15, 1.45);
      final lh1 = (
        lh.$1 + (0.46 - lh.$1) * free,
        lh.$2 + (hips.$2 + 0.17 - lh.$2) * free,
        lh.$3 + (hips.$3 + 0.2 - lh.$3) * free,
      );
      final rh1 = _add(rh, (-0.09 * bear, 0.03 * bear, -0.04 * bear));
      final q = _onLadder(
        hips,
        wide,
        rf,
        lh1,
        rh1,
        toeL: toeL,
        toeR: toeR,
        shutL: (1 - 0.8 * oL) * (1 - 0.7 * free),
        shutR: 1 - 0.8 * oR,
        sp: lean(t),
        neck: neck(t),
        head: head(t),
      );
      final p = {
        ...q,
        if (t > 1.2)
          ..._legKnee(hips, 1, wide, (1.7 * out, 0.4 * out, 1), toe: toeL),
      };
      // Let go as the body comes up over the hands; then stand.
      final upR = _rise(t, 1.45, 1.85), upL = _rise(t, 1.65, 2.2);
      final up = _rise(t, 2.3, d);
      final armsOff = _take(_take(p, stand, [..._armsR, 'fistR'], upR), stand, [
        ..._armsL,
        'fistL',
      ], upL);
      return _take(armsOff, stand, [..._trunk, 'hips'], up);
    },
  );
}();

/// Hanging from a ledge 1.7 m up, then climbing onto it: the hands on its
/// edge, the body pulled up, pressed over the edge leaning on the hands,
/// the right foot swung out to the side and up onto it (straight up, the
/// leg would have to fold flat and the knee go through the chest), then
/// the left, the right one brought in under the hips, and standing on it
/// (the root then goes up and ahead: `rootRise`, `rootOffset`).
final _ledge = () {
  const d = 2.6, h = 1.7, gripY = h + 0.03, gripZ = 0.26;
  final hy = _track([
    (0, h - 0.675), (0.3, h - 0.67), (1.0, h - 0.25), (1.4, h + 0.08), //
    (1.65, h + 0.17), (1.85, h + 0.35), (2.3, h + _hipsUp),
    (2.6, h + _hipsUp),
  ]);
  final hz = _track([
    (0, 0.1), (0.3, 0.1), (1.0, 0.08), (1.4, 0.08), (1.65, 0.13), //
    (1.85, 0.24), (2.3, 0.45), (2.6, 0.45),
  ]);
  final lean = _track([
    (0, -3),
    (0.3, -3),
    (1.0, 8),
    (1.4, 20),
    (1.8, 22),
    (2.3, 4),
    (2.6, 0),
  ]);
  final look = _track([(0, -14), (0.9, -6), (1.4, 10), (2.0, 6), (2.6, 0)]);
  _V hipsAt(double t) => (0, hy(t), hz(t));
  // A dangling foot, the knee a little bent, the toes pointing down.
  _V dangle(double t, double sx) =>
      _add(hipsAt(t), (sx * 0.09, -_hipDown - 0.66, -0.08));
  // A foot coming up onto the ledge from dangling, over [a] to [b],
  // swung [wide] out to the side on its way and set down [apart] from the
  // middle.
  _V climb(
    double t,
    double sx,
    double a,
    double b, {
    double wide = 0,
    double apart = 0.096,
  }) {
    final from = dangle(a, sx);
    const to = (0.0, h + _ankleUp, 0.45);
    final up = _rise(t, a, a + (b - a) * 0.7);
    final ahead = _rise(t, a + (b - a) * 0.3, b);
    final hop = 0.08 * math.sin(math.pi * ((t - a) / (b - a)).clamp(0.0, 1.0));
    final out = wide * math.sin(math.pi * _rise(t, a, b));
    return (
      sx * (0.09 + (apart - 0.09) * up + out),
      from.$2 + (to.$2 - from.$2) * up + hop,
      from.$3 + (to.$3 - from.$3) * ahead,
    );
  }

  final stand = _idleAt(0);
  return _bake(
    'ledgeClimbUp',
    'Climb up a ledge from hanging (once; root goes up and ahead)',
    d,
    loop: false,
    grounded: false,
    (t) {
      final hips = hipsAt(t);
      var r = t < 1.15
          ? dangle(t, -1)
          : climb(t, -1, 1.15, 1.65, wide: 0.24, apart: 0.2);
      // (brought in under the hips once the left one stands)
      final inward = _rise(t, 2.25, 2.5);
      final out =
          _rise(t, 1.12, 1.28) * (1 - 0.6 * _rise(t, 1.65, 2.3)) * (1 - inward);
      if (inward > 0) {
        r = (
          r.$1 + (0.2 - 0.096) * inward,
          r.$2 + 0.03 * math.sin(math.pi * inward),
          r.$3,
        );
      }
      final l = t < 1.8 ? dangle(t, 1) : climb(t, 1, 1.8, 2.3);
      final pointR = 45 * (1 - _rise(t, 1.15, 1.65));
      final pointL = 45 * (1 - _rise(t, 1.8, 2.3));
      final sp = lean(t) * 0.6, cp = lean(t) * 0.4;
      // (the right hand, inside the raised knee, comes up in front of the
      // chest before it goes down at the side: over the thigh, not
      // through it)
      final off = _rise(t, 1.6, 1.9);
      final grip = _armsTo(
        hips,
        (0.2, gripY, gripZ),
        (
          -0.2 - 0.04 * off + 0.09 * math.sin(math.pi * off),
          gripY + (hips.$2 + 0.24 - gripY) * off,
          gripZ + (hips.$3 + 0.34 - gripZ) * off,
        ),
        sp: sp,
        cp: cp,
      );
      final arms = _take(
        _take(stand, grip, _armsL, 1 - _rise(t, 1.6, 2.0)),
        grip,
        _armsR,
        1 - _rise(t, 1.95, 2.3),
      );
      return {
        ...arms,
        'spine': (sp, 0, 0),
        'chest': (cp, 0, 0),
        'head': (look(t), 0, 0),
        ..._legsTo(hips, l, r, toeL: pointL, toeR: pointR),
        // (the knee up, a little out to the side, as the foot comes over the
        // edge, ahead again once the left one stands beside it. Aimed out
        // to the side, along the leg itself there, it flipped over)
        ..._legKnee(hips, -1, r, (-0.3 * out, 1.4 * out, 1), toe: pointR),
        ..._fists(1 - _rise(t, 1.6, 1.8), 1 - _rise(t, 1.65, 1.85)),
      };
    },
  );
}();

/// Opening a door ahead (hinged on the left, pushed open): the right hand
/// to the handle, a turn of it, a push as the first step goes in, then
/// let go (the door swings on) and two more steps through, the feet
/// together 0.9 m on (`rootOffset`). The handle: where `handleAt` says.
final _door = () {
  const d = 2.4, hingeX = 0.45, hingeZ = 0.42, radius = 0.73;
  const handleY = 0.95;
  final swing = _track([(0, 0), (0.75, 0), (1.35, 30), (2.4, 30)]);
  final hz = _track([
    (0, 0), (0.6, 0), (0.85, 0.04), (1.2, 0.24), (1.5, 0.48), (1.8, 0.7), //
    (2.1, 0.86), (2.4, 0.9),
  ]);
  final hy = _track([
    (0, _hipsUp), (0.8, _hipsUp), (1.0, _hipsUp - 0.04), //
    (2.0, _hipsUp - 0.04), (2.3, _hipsUp), (2.4, _hipsUp),
  ]);
  final lean = _track([(0, 0), (0.75, 2), (1.3, 9), (2.0, 2), (2.4, 0)]);
  // Each foot's steps: (from, to, z after).
  const stepsL = [(0.8, 1.2, 0.45), (1.7, 2.05, 0.9)];
  const stepsR = [(1.25, 1.7, 0.9)];
  _V foot(double t, double sx, List<(double, double, double)> steps) {
    var z = 0.0, y = 0.0;
    for (final (a, b, to) in steps) {
      if (t <= a) break;
      final u = ((t - a) / (b - a)).clamp(0.0, 1.0);
      final from = z;
      z = from + (to - from) * _ease(u);
      y = 0.07 * math.sin(math.pi * u);
    }
    return (sx * 0.096, _ankleUp + y, z);
  }

  final stand = _idleAt(0);
  return _bake(
    'doorOpen',
    'Open a door, pushing it, and go through (once; root moves ahead)',
    d,
    loop: false,
    (t) {
      final hips = (0.0, hy(t), hz(t));
      final a = swing(t) / _deg;
      // The handle on the swinging door; the wrist just this side of it.
      final handle = (
        hingeX - radius * math.cos(a),
        handleY,
        hingeZ + radius * math.sin(a),
      );
      final wrist = _add(handle, (-0.07 * math.sin(a), 0, -0.07 * math.cos(a)));
      final sp = lean(t) * 0.6, cp = lean(t) * 0.4;
      final reach = _armsTo(hips, null, wrist, sp: sp, cp: cp);
      final on = _rise(t, 0.2, 0.6) * (1 - _rise(t, 1.35, 1.75));
      final turn = _rise(t, 0.6, 0.72) * (1 - _rise(t, 0.78, 0.92));
      // The free arm swings a little with the steps.
      final walk = _rise(t, 0.8, 1.0) * (1 - _rise(t, 2.0, 2.3));
      final swingL = 14 * walk * math.sin(2 * math.pi * (t - 0.8) / 0.9);
      return _plus(
        {
          ..._take(stand, reach, _armsR, on),
          'spine': (sp, 0, 0),
          'chest': (cp, 0, 0),
          'head': (10 * on, -8 * on, 0),
          'handR': (0, 0, -35 * turn),
          ..._legsTo(hips, foot(t, 1, stepsL), foot(t, -1, stepsR)),
          ..._fists(0, 0.7 * on),
        },
        {'upperArmL': (swingL, 0, 0)},
      );
    },
  );
}();

/// Opening a door ahead that opens towards her (hinged on the left,
/// pulled): the right hand to the handle, a turn of it, a pull of about
/// 30 degrees as she steps back and to the right out of its way, then let
/// go (the game swings the door the rest of the way) and walk through,
/// the feet together 0.9 m on (`rootOffset`). The handle: `handleAt`.
final _doorPull = () {
  const d = 3.2, hingeX = 0.45, hingeZ = 0.42, radius = 0.73;
  const handleY = 0.95, backX = -0.25, backZ = -0.22;
  final swing = _track([(0, 0), (0.8, 0), (1.5, 30), (d, 30)]);
  final hx = _track([
    (0, 0),
    (0.8, 0),
    (1.5, backX),
    (1.8, backX),
    (2.4, -0.08),
    (3.0, 0),
    (d, 0),
  ]);
  final hz = _track([
    (0, 0), (0.8, 0), (1.5, backZ), (1.8, backZ), (2.1, -0.02), //
    (2.4, 0.35), (2.75, 0.72), (3.0, 0.9), (d, 0.9),
  ]);
  final hy = _track([
    (0, _hipsUp), (0.75, _hipsUp), (0.95, _hipsUp - 0.04), //
    (2.9, _hipsUp - 0.04), (3.1, _hipsUp), (d, _hipsUp),
  ]);
  final lean = _track([
    (0, 0),
    (0.7, 5),
    (1.1, -3),
    (1.5, -2),
    (1.9, 3),
    (2.8, 2),
    (d, 0),
  ]);
  // Each foot's steps: (from, to, x after, z after).
  const stepsL = [
    (1.1, 1.45, 0.096 + backX, backZ + 0.02),
    (1.8, 2.15, 0.0, 0.15),
    (2.4, 2.75, 0.096, 0.9),
  ];
  const stepsR = [
    (0.8, 1.15, -0.096 + backX, backZ - 0.03),
    (2.1, 2.45, -0.1, 0.55),
    (2.7, 3.0, -0.096, 0.9),
  ];
  _V foot(double t, double sx, List<(double, double, double, double)> steps) {
    var x = sx * 0.096, z = 0.0, y = 0.0;
    for (final (a, b, tx, tz) in steps) {
      if (t <= a) break;
      final u = ((t - a) / (b - a)).clamp(0.0, 1.0);
      final (fx, fz) = (x, z);
      x = fx + (tx - fx) * _ease(u);
      z = fz + (tz - fz) * _ease(u);
      y = 0.07 * math.sin(math.pi * u);
    }
    return (x, _ankleUp + y, z);
  }

  final stand = _idleAt(0);
  return _bake(
    'doorPull',
    'Open a door, pulling it, and go through (once; root moves ahead)',
    d,
    loop: false,
    (t) {
      final hips = (hx(t), hy(t), hz(t));
      final a = swing(t) / _deg;
      // The handle on the door swinging towards her; the wrist this side.
      final handle = (
        hingeX - radius * math.cos(a),
        handleY,
        hingeZ - radius * math.sin(a),
      );
      final wrist = _add(handle, (0.07 * math.sin(a), 0, -0.07 * math.cos(a)));
      final sp = lean(t) * 0.6, cp = lean(t) * 0.4;
      final reach = _armsTo(hips, null, wrist, sp: sp, cp: cp);
      final on = _rise(t, 0.2, 0.65) * (1 - _rise(t, 1.5, 1.9));
      final turn = _rise(t, 0.62, 0.74) * (1 - _rise(t, 0.78, 0.92));
      // The free arm swings a little with the steps through.
      final walk = _rise(t, 1.8, 2.0) * (1 - _rise(t, 2.8, 3.1));
      final swingL = 14 * walk * math.sin(2 * math.pi * (t - 1.8) / 0.65);
      return _plus(
        {
          ..._take(stand, reach, _armsR, on),
          'spine': (sp, 0, 0),
          'chest': (cp, 0, 0),
          'head': (10 * on, -8 * on, 0),
          'handR': (0, 0, -35 * turn),
          ..._legsTo(hips, foot(t, 1, stepsL), foot(t, -1, stepsR)),
          ..._fists(0, 0.7 * on),
        },
        {'upperArmL': (swingL, 0, 0)},
      );
    },
  );
}();

/// When the item goes from the giver's hand to the taker's (seconds into
/// both Give an item and Receive an item).
const fieldHandoff = 1.1;

/// Giving an item to someone ahead: the right hand brings it up and out
/// at chest height with a little bow, holds it out as it is taken, and
/// comes back empty.
final _give = () {
  final stand = _idleAt(0);
  return _bake(
    'giveItem',
    'Give an item (once; the other one plays Receive an item)',
    2.2,
    loop: false,
    (t) {
      final bow = 6 * _rise(t, 0.6, 1.0) * (1 - _rise(t, 1.3, 1.8));
      final sp = bow * 0.6, cp = bow * 0.4;
      final out = _rise(t, 0.25, 0.85) * (1 - _rise(t, 1.35, 1.9));
      final hand = _armsTo(
        (0, _hipsUp, 0),
        null,
        (-0.05, 1.05, 0.34),
        sp: sp,
        cp: cp,
      );
      final held = _rise(t, 0.15, 0.3) * (1 - _rise(t, fieldHandoff, 1.25));
      return {
        ..._take(stand, hand, _armsR, out),
        'spine': (sp, 0, 0),
        'chest': (cp, 0, 0),
        'head': (8 * out, 0, 0),
        'handR': (-10 * out, 0, 0),
        ..._fists(0, 0.8 * held),
      };
    },
  );
}();

/// Taking an item someone ahead holds out: both hands come up under it,
/// close on it, bring it to the chest for a look, then down.
final _receive = () {
  final stand = _idleAt(0);
  const hips = (0.0, _hipsUp, 0.0);
  return _bake(
    'receiveItem',
    'Receive an item (once; the other one plays Give an item)',
    2.2,
    loop: false,
    (t) {
      final reach = _rise(t, 0.45, 1.0) * (1 - _rise(t, 1.85, 2.2));
      final pull = _rise(t, 1.2, 1.6);
      final ahead = 0.37 - 0.15 * pull, high = 1.02 - 0.02 * pull;
      final hands = _armsTo(hips, (0.13, high, ahead), (-0.03, high, ahead));
      final look = 10 * _rise(t, 0.4, 0.9) + 10 * pull;
      final shut = 0.7 * _rise(t, 1.02, 1.18) * reach;
      return {
        ..._take(stand, hands, _arms, reach),
        'head': (look * (1 - _rise(t, 1.85, 2.2)), 0, 0),
        'handL': (-15 * reach, 0, 0),
        'handR': (-15 * reach, 0, 0),
        ..._fists(shut, shut),
      };
    },
  );
}();

/// Where a game reads the hands off a field move (glb_moves.dart): when
/// (seconds) and which hands (the middle of them).
const fieldHands = <String, (double, List<String>)>{
  'doorOpen': (0.75, ['handR']),
  'doorPull': (0.8, ['handR']),
  'giveItem': (fieldHandoff, ['handR']),
  'receiveItem': (fieldHandoff, ['handL', 'handR']),
};

/// The field moves, by what the game uses them for.
final remixFieldTurn = <Move>[_turnLeft, _turnRight, _turnAround];
final remixFieldLocomotion = <Move>[
  _walkBack,
  _runStop,
  _push,
  _pull,
  _strafeLeft,
  _strafeRight,
];
final remixFieldClimb = <Move>[_ladder, _ladderTop, _ledge];
final remixFieldWorld = <Move>[_door, _doorPull, _give, _receive];
final remixFieldAir = <Move>[_jumpBack, _fall, _land];
final remixFieldRest = <Move>[_sitChair, _standChair, _standUp, _getUp];
final remixFieldItem = <Move>[_drink];

/// Every field move remixed here.
final remixField = <Move>[
  ...remixFieldTurn,
  ...remixFieldLocomotion,
  ...remixFieldAir,
  ...remixFieldRest,
  ...remixFieldItem,
  ...remixFieldClimb,
  ...remixFieldWorld,
];

/// The turn each field turn ends on (degrees, + to the left): the clip
/// turns the body; at its end the game turns the root this far.
const fieldRootTurn = <String, double>{
  'turnLeft': 90,
  'turnRight': -90,
  'turnAround': 180,
  'runTurn': 180,
  ...turningBack,
};

/// How a field move moves the root (glb_moves.dart writes the numbers):
/// `speed`, a loop on the spot the root moves through at `rootSpeed`;
/// `arc`, the same round a curve (`rootTurnRate` too: moves_turning.dart);
/// `end`, the clip moves (turns) the body itself and the root follows at
/// its end (`rootOffset`, `rootTurnDegrees`); `seat`, where the hips sit;
/// `side`, a loop stepping sideways (`rootSpeed` along `rootDir`);
/// `climb`, a loop the root climbs through (`rootClimb`); `ledge`, the
/// body climbs up and on, the root follows at its end (`rootOffset`,
/// `rootRise`).
const fieldRoot = <String, String>{
  'walk': 'speed',
  'run': 'speed',
  'walkBack': 'speed',
  'boxWalk': 'speed',
  'stackWalk': 'speed',
  'elderWalk': 'speed',
  'walkLoose': 'speed',
  'walkHeadBack': 'speed',
  'walkStomp': 'speed',
  'walkCool': 'speed',
  'walkPunch': 'speed',
  'walkBouncy': 'speed',
  'walkFling': 'speed',
  'walkPocket': 'speed',
  ...walkerRoot,
  ...runningRoot,
  'stickWalk': 'speed',
  'push': 'speed',
  'pull': 'speed',
  'turnLeft': 'end',
  'turnRight': 'end',
  'turnAround': 'end',
  'runStop': 'end',
  'runTurn': 'end',
  'walkUpSlope': 'ground',
  'walkDownSlope': 'ground',
  'walkUpStairs': 'ground',
  'walkDownStairs': 'ground',
  'walkTurnLeft': 'arc',
  'walkTurnRight': 'arc',
  'runTurnLeft': 'arc',
  'runTurnRight': 'arc',
  'walkAboutLeft': 'end',
  'walkAboutRight': 'end',
  'runAboutLeft': 'end',
  'runAboutRight': 'end',
  'crouchWalk': 'speed',
  'jumpBack': 'end',
  'dramaCartwheel': 'end',
  'sitChair': 'seat',
  'strafeLeft': 'side',
  'strafeRight': 'side',
  'ladderClimb': 'climb',
  'ledgeClimbUp': 'ledge',
  'swimOut': 'ledge',
  'landHard': 'end',
  'ladderClimbTop': 'ledge',
  'doorOpen': 'end',
  'doorPull': 'end',
};

// --------------------------------------------------------------- the set

// ------------------------------------ entering, stepping out, fleeing
//
// A fight's comings and goings, in the stance's arms: stepping into the
// stance, out of the line to act and back, and turning tail to run. A
// game moves the root ([battleRoot], [battleRootTurn]; glb_moves.dart
// writes `rootOffset`, `rootTurnDegrees` and `rootSpeed`).

/// [p] without its legs (the stance's upper body, or another's).
Pose _upperOf(Pose p) => {
  for (final e in p.entries)
    if (!_legJoints.contains(e.key)) e.key: e.value,
};

/// 0 outside [a] to [b] seconds, rising to [h] in the middle (a foot up).
double Function(double) _hump(double a, double b, double h) => (t) {
  final u = (t - a) / (b - a);
  return u <= 0 || u >= 1 ? 0 : h * math.sin(math.pi * u);
};

/// Into the fight: from standing, the left foot steps ahead and the
/// right back into the stance, the hips dropping, the guard coming up and
/// the sword brought round (up and out, then down) to the ready.
final _battleEnter = () {
  final (fl, fr) = stanceFeet;
  const d = 1.3;
  final zL = _track([(0, 0), (0.15, 0), (0.45, fl), (d, fl)]);
  final zR = _track([(0, 0), (0.35, 0), (0.65, fr), (d, fr)]);
  final yL = _hump(0.15, 0.45, 0.05), yR = _hump(0.35, 0.65, 0.04);
  final low = _track([
    (0, 0), (0.3, -0.02), (0.7, -0.07), (0.95, -0.04), (d, -0.045), //
  ]);
  final ready = _upperOf(_ready);
  return _bake(
    'battleEnter',
    'Into the fight, stepping into the stance (once; sword, shield)',
    d,
    loop: false,
    (t) {
      final legs = _legs(
        zL: zL(t),
        zR: zR(t),
        yL: yL(t),
        yR: yR(t),
        lift: low(t),
      );
      final up = _mix(_upperOf(_idleAt(t)), ready, _rise(t, 0.1, 0.8));
      final swing = math.sin(math.pi * _rise(t, 0.25, 0.95));
      return _plus(
        {...up, ...legs},
        {
          'upperArmR': (-35 * swing, 0, -20 * swing),
          'lowerArmR': (-20 * swing, 0, 0),
        },
      );
    },
  );
}();

/// A step out of (or back into) the line, [dist] metres (+ ahead) over
/// [d] seconds, in the stance: the foot on the way's side leads (the
/// front foot going ahead, the back foot going back), the other follows,
/// the hips riding low between them; the body leans into it.
Move _stepOut(String id, String label, double dist, double d) {
  final (fl, fr) = stanceFeet;
  final ahead = dist > 0;
  double Function(double) move(double a, double b) =>
      (t) => dist * _rise(t, a * d, b * d);
  final lead = move(0.08, 0.5), trail = move(0.38, 0.82);
  final leadUp = _hump(0.08 * d, 0.5 * d, 0.06);
  final trailUp = _hump(0.38 * d, 0.82 * d, 0.05);
  final z = _track([
    (0, 0),
    (0.08 * d, 0),
    (0.5 * d, 0.6 * dist),
    (0.82 * d, dist),
    (d, dist),
  ]);
  final low = _track([
    (0, -0.045),
    (0.3 * d, -0.07),
    (0.6 * d, -0.065),
    (0.9 * d, -0.045),
    (d, -0.045),
  ]);
  return _bake(id, label, d, loop: false, (t) {
    final legs = ahead
        ? _legs(
            zL: fl + lead(t),
            zR: fr + trail(t),
            yL: leadUp(t),
            yR: trailUp(t),
            lift: low(t),
            z: z(t),
          )
        : _legs(
            zL: fl + trail(t),
            zR: fr + lead(t),
            yL: trailUp(t),
            yR: leadUp(t),
            lift: low(t),
            z: z(t),
          );
    final lean = (ahead ? 5 : -4) * math.sin(math.pi * (t / d).clamp(0, 1));
    return _plus(
      {..._ready, ...legs},
      {
        'spine': (lean, 0, 0),
        'chest': (lean * 0.5, 0, 0),
        'head': (-lean * 0.6, 0, 0),
      },
    );
  });
}

final _stepForward = _stepOut(
  'stepForward',
  'Step forward out of the line (once; sword, shield; root moves ahead)',
  0.4,
  0.8,
);
final _stepBack = _stepOut(
  'stepBack',
  'Step back into the line (once; sword, shield; root moves back)',
  -0.4,
  0.8,
);

/// Running away (loop): the run, two strides a loop, leaning on and
/// glancing back over the shoulder once a loop. The sword arm is held,
/// not swung: the hand before the belly, out to the right, the blade
/// ahead and a little up (out of the knees' way, never up past the
/// face), bobbing with the strides.
final _fleeRun = () {
  const stride = 0.62;
  final r = gaitMove('fleeRun', '', stride, runGait);
  const d = 2 * stride;
  const carry = <String, (double, double, double)>{
    'upperArmR': (-30, 0, -22),
    'lowerArmR': (-30, 0, 0),
    'handR': (0, 0, 0),
  };
  return _bake(
    'fleeRun',
    'Running away, glancing back (loop; sword; from Run)',
    d,
    (t) {
      final s = math.sin(math.pi * t / d), g = s * s;
      final bob = 6 * math.sin(4 * math.pi * t / d);
      return _plus(_take(_at(r, t), carry, _armsR), {
        'upperArmR': (bob, 0, 0),
        'spine': (6, 0, 0),
        'chest': (2, 18 * g, 0),
        'neck': (0, 22 * g, 0),
        'head': (-4 * g, 38 * g, 0),
      });
    },
  );
}();

/// Fleeing: the feet drawn in from the stance, then turning tail (half a
/// turn on the spot, quick steps), the arms going from the guard to the
/// run's and the head looking back at the enemy; [_fleeRun] follows.
final _flee = () {
  const collect = 0.2, d = 1.3;
  final turn = _turn('flee', '', 180, 4, d - collect);
  final (fl, fr) = stanceFeet;
  final stance = _legs(zL: fl, zR: fr, lift: -0.045);
  final ready = _upperOf(_ready);
  final run0 = _upperOf(_at(_fleeRun, 0));
  return _bake(
    'flee',
    'Flee, turning tail (once; sword, shield; root turns)',
    d,
    loop: false,
    (t) {
      final p = _at(turn, math.max(0, t - collect));
      final legs = _mix(stance, {
        for (final j in _legJoints) j: p[j] ?? _zero,
      }, _rise(t, 0, collect));
      final up = _mix(ready, run0, _rise(t, 0.15, 1.0));
      final look = 30 * math.sin(math.pi * _rise(t, 0.5, d));
      return _plus(
        {...up, ...legs},
        {'head': (0, look, 0), 'neck': (0, look * 0.5, 0)},
      );
    },
  );
}();

/// How a battle move moves the root (as [fieldRoot]; glb_moves.dart
/// writes the numbers): the steps and the turn tail move the body, the
/// root follows at the end; the run away is a loop on the spot.
const battleRoot = <String, String>{
  'stepForward': 'end',
  'stepBack': 'end',
  'flee': 'end',
  'fleeRun': 'speed',
};

/// The turn a battle move ends on (degrees, + to the left).
const battleRootTurn = <String, double>{'flee': 180};

/// The remixed battle moves, by what the game uses them for.
final remixIdle = <Move>[_idleRap, _idleBounce, _idleScratch, _idleTwoStep];
final remixDamage = <Move>[_hurt];
final remixKnockedBack = <Move>[_knockedBack];
final remixDodge = <Move>[_dodgeStep, _dodgeSlide];
final remixSummon = <Move>[_summonShimmy];
final remixConfused = <Move>[_confused];
final remixStatus = <Move>[
  _poisoned,
  _dozing,
  _lowHealth,
  _stunned,
  _petrified,
  _berserk,
];
final remixBattleMove = <Move>[
  _battleEnter,
  _stepForward,
  _stepBack,
  _flee,
  _fleeRun,
];
final remixVictory = <Move>[
  _victoryClap,
  _victoryDance,
  _victoryDanceSword,
  _victoryRap,
  _victoryRapSword,
  _victoryMic,
];

/// Every remixed move, as played.
final remixMoves = <Move>[
  ...remixIdle,
  ...remixBattleMove,
  ...remixDamage,
  ...remixKnockedBack,
  ...remixDodge,
  ...remixSummon,
  ...remixConfused,
  ...remixStatus,
  ...remixVictory,
];
