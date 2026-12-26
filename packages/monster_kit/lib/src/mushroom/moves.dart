/// The walking mushroom's moves: made from its rig, not keyed by hand, so
/// each fits every cap, stem, leg type and count, with arms or none. Its
/// legs step in two alternating sets (two legs walk, four trot, six go
/// three and three); the stem bends, squashes and springs back; the cap
/// nods and tips a beat behind the body, as a heavy head on a soft neck.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class MushMove {
  const MushMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events,
  });
  final String id, label;
  final double duration;
  final bool loop;

  /// 'field' (walking about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point), for a spec.
  final List<(double, String, String)> Function(MushroomSpec s)? events;
  final MushPose Function(MushroomRig rig, double t) pose;
}

double _ease(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// 0 before [a], 1 after [b], eased between.
double _ramp(double t, double a, double b) => _ease((t - a) / (b - a));

/// Up from 0 at [a] to 1 at [b], back to 0 at [c].
double _bump(double t, double a, double b, double c) =>
    t < b ? _ramp(t, a, b) : 1 - _ramp(t, b, c);

double _avgLeg(MushroomSpec s) {
  var sum = 0.0;
  for (final l in s.legs) {
    sum += l.total;
  }
  return sum / s.legs.length;
}

/// How far the body can sink before its foot is on the ground.
double _room(MushroomSpec s) => s.yLow;

/// The stride and set of a walking leg.
class MushGait {
  MushGait(this.period, this.stride, this.lift, this.sink, {this.duty = 0.6});
  final double period, stride, lift, duty;

  /// How far the body rides below its rest height.
  final double sink;

  /// How fast the ground goes by under the feet (m/s, +Z).
  double get speed => stride / (duty * period);

  /// When leg [l] is in its step at [t] (0 as its foot lands, in front).
  double phase(MushLeg l, double t) =>
      (t / period + ((l.pair + (l.side > 0 ? 0 : 1)) % 2) * 0.5) % 1.0;

  /// What each leg does at [t], stepping on the spot.
  Map<String, LegStep> feet(MushroomRig rig, double t) {
    final out = <String, LegStep>{};
    for (final l in rig.spec.legs) {
      final ph = phase(l, t);
      if (ph < duty) {
        out[l.suffix] = LegStep(
          offset: Vector3(0, 0, stride * (0.5 - ph / duty)),
        );
      } else {
        final k = (ph - duty) / (1 - duty);
        final up = lift * math.sin(math.pi * k);
        // (Toes down as it leaves the ground, up as it lands: never more
        // than its height lets it.)
        final most = (0.35 * lift / math.max(1e-9, l.footLength)).clamp(
          0.0,
          0.5,
        );
        out[l.suffix] = LegStep(
          offset: Vector3(0, up, stride * (-0.5 + _ease(k))),
          pitch: most * math.sin(2 * math.pi * k),
        );
      }
    }
    return out;
  }
}

/// The longest stride every leg can reach with the body [sink] lower.
double _reach(MushroomSpec s, double sink) {
  var half = double.infinity;
  for (final l in s.legs) {
    final drop = l.hip.y - l.footH - sink;
    final dx = l.restFoot.x - l.hip.x, dz = l.restFoot.z - l.hip.z;
    final far = math.pow(0.96 * l.total, 2) - drop * drop - dx * dx;
    half = math.min(half, math.sqrt(math.max(0.0, far)) - dz.abs());
  }
  return math.max(0.0, 2 * half);
}

MushGait mushWalkGait(MushroomSpec s) {
  final leg = _avgLeg(s);
  final sink = math.min(0.05 * leg, 0.5 * _room(s));
  final want = (s.legKind == 'roots' ? 0.45 : 0.75) * leg;
  return MushGait(
    0.9,
    math.min(want, 0.9 * _reach(s, sink)),
    math.max(0.14 * leg, 0.03 * s.u),
    sink,
  );
}

MushGait mushRunGait(MushroomSpec s) {
  final leg = _avgLeg(s);
  final sink = math.min(0.1 * leg, 0.6 * _room(s));
  final want = (s.legKind == 'roots' ? 0.6 : 1.0) * leg;
  return MushGait(
    0.5,
    math.min(want, 0.95 * _reach(s, sink)),
    math.max(0.24 * leg, 0.05 * s.u),
    sink,
    duty: 0.5,
  );
}

/// Fists up in front (a guard, a boxer's bounce).
const _fists = ArmPose(raise: 0.15, swing: 1.0, bend: 1.5);

/// Both arms thrown up and out.
const _cheer = ArmPose(raise: 2.3, swing: 0.1, bend: 0.3);

/// Flung back behind it.
const _back = ArmPose(raise: 0.5, swing: -1.1, bend: 0.2);

/// Out to the sides (a spin).
const _wide = ArmPose(raise: 1.35, bend: 0.1);

/// Sat on its foot, its legs out flat round it.
Map<String, LegStep> _legsFlat(MushroomSpec s, [double k = 1]) {
  final legs = <String, LegStep>{};
  for (final l in s.legs) {
    final out = Vector3(l.restFoot.x - l.hip.x, 0, l.restFoot.z - l.hip.z);
    final dir =
        (out.length < 1e-6 ? l.toe : out.normalized()) * 0.6 + l.toe * 0.4;
    final far = 0.85 * l.total - out.length;
    legs[l.suffix] = LegStep(
      offset: dir.normalized() * (math.max(0.0, far) * k),
    );
  }
  return legs;
}

/// Planted like a plain mushroom: sat down, squashed, the cap pulled
/// down over its face.
MushPose _planted(MushroomSpec s, {double breathe = 0}) => MushPose(
  offset: Vector3(0, -_room(s), 0),
  squash: 0.07 + 0.012 * breathe,
  nod: 0.24 + 0.015 * breathe,
  armL: const ArmPose(bend: 0.2),
  legs: _legsFlat(s),
);

MushPose _mix(MushPose a, MushPose b, double k) {
  double m(double x, double y) => x + (y - x) * k;
  return MushPose(
    offset: a.offset + (b.offset - a.offset) * k,
    yaw: m(a.yaw, b.yaw),
    lean: m(a.lean, b.lean),
    roll: m(a.roll, b.roll),
    bend: m(a.bend, b.bend),
    sway: m(a.sway, b.sway),
    nod: m(a.nod, b.nod),
    tip: m(a.tip, b.tip),
    twist: m(a.twist, b.twist),
    squash: m(a.squash, b.squash),
    armL: a.armL.lerp(b.armL, k),
    armR: (a.armR ?? a.armL).lerp(b.armR ?? b.armL, k),
    veil: m(a.veil, b.veil),
    wobble: m(a.wobble, b.wobble),
    wobblePhase: m(a.wobblePhase, b.wobblePhase),
    legs: {
      for (final key in {...a.legs.keys, ...b.legs.keys})
        key: () {
          final x = a.legs[key] ?? LegStep(), y = b.legs[key] ?? LegStep();
          return LegStep(
            offset: x.offset + (y.offset - x.offset) * k,
            pitch: m(x.pitch, y.pitch),
            carried: m(x.carried, y.carried),
            local: x.local + (y.local - x.local) * k,
          );
        }(),
    },
  );
}

/// The battle idle's first moment: what the battle moves below start from
/// and end in.
MushPose _ready(MushroomRig rig) => mushroomMove('battleIdle')!.pose(rig, 0);

/// How far below its rest the body can crouch with its feet where they
/// stand: to the ground, or till a hip or a knee folded out is on it.
double _crouch(MushroomRig rig) => _crouches[rig] ??= () {
  final s = rig.spec;
  final lean = _ready(rig).lean;
  for (var k = 20; k > 0; k--) {
    final down = _room(s) * k / 20;
    final at = rig.world(MushPose(offset: Vector3(0, -down, 0), lean: lean));
    if (s.legs.every(
      (l) => [
        for (final j in const ['thigh', 'shin'])
          at['$j${l.suffix}']!.getTranslation().y,
      ].every((y) => y > 1.45 * l.radius),
    )) {
      return down;
    }
  }
  return 0.0;
}();
final _crouches = Expando<double>();

/// The battle idle's first moment changed by this much: the body [sink]
/// lower as a share of how far it can crouch and [y], [z] m on, leant,
/// bent and so on by the rest, its arms [arm] of the way to [armL] and
/// [armR]; nod, tip and squash [loose] of what they say (see [_loosely]).
/// All 0: the battle idle itself.
MushPose _from(
  MushroomRig rig,
  double loose, {
  double sink = 0,
  double y = 0,
  double z = 0,
  double lean = 0,
  double roll = 0,
  double bend = 0,
  double sway = 0,
  double nod = 0,
  double tip = 0,
  double twist = 0,
  double squash = 0,
  double veil = 0,
  double shaking = 0,
  double phase = 0,
  double arm = 0,
  ArmPose armL = ArmPose.rest,
  ArmPose? armR,
  Map<String, LegStep>? legs,
}) {
  final r = _ready(rig);
  final down = -sink * math.max(0.0, _crouch(rig) + r.offset.y);
  return MushPose(
    offset: r.offset + Vector3(0, y + down, z),
    lean: r.lean + lean,
    roll: r.roll + roll,
    bend: r.bend + bend,
    sway: r.sway + sway,
    nod: r.nod + loose * nod,
    tip: r.tip + loose * tip,
    twist: r.twist + twist,
    squash: r.squash + loose * squash,
    armL: r.armL.lerp(armL, arm),
    armR: r.armL.lerp(armR ?? armL, arm),
    veil: r.veil + veil,
    wobble: r.wobble + shaking,
    wobblePhase: r.wobblePhase + phase,
    legs: legs,
  );
}

/// Whether the cap's rim is clear of the stem in [p].
bool _rimClear(MushroomRig rig, MushPose p) {
  final s = rig.spec;
  final at = rig.world(p);
  final foot = at['body']!.getTranslation();
  final mid = at['stem']!.getTranslation();
  final top = at['neck']!.getTranslation();
  final cap = at['cap']!, capAt = rig.bind['cap']!;
  for (var i = 0; i < 24; i++) {
    final q = cap.transformed3(s.rimAt(2 * math.pi * i / 24) - capAt);
    for (final (a, b, y0, y1) in [
      (foot, mid, s.y0, s.yMid),
      (mid, top, s.yMid, s.yTop - 0.1 * s.u),
    ]) {
      final up = b - a;
      final k = (q - a).dot(up) / up.length2;
      if (k < 0 || k > 1) continue;
      if ((q - (a + up * k)).length < 0.9 * s.stemR(y0 + (y1 - y0) * k)) {
        return false;
      }
    }
  }
  return true;
}

/// A battle move whose cap nods, tips and squashes the stem by [loose] (0
/// to 1): as loose as a cap hanging close round its stem lets it be, the
/// same all through the move.
MushPose Function(MushroomRig, double) _loosely(
  double duration,
  MushPose Function(MushroomRig rig, double t, double loose) pose,
) {
  final found = Expando<double>();
  return (rig, t) => pose(
    rig,
    t,
    found[rig] ??= () {
      final n = (duration * 30).ceil();
      bool ok(double k) =>
          [for (var i = 1; i < n; i++) duration * i / n]
              .every((t) => _rimClear(rig, pose(rig, t, k)));
      if (ok(1)) return 1.0;
      var a = 0.0, b = 1.0;
      for (var i = 0; i < 6; i++) {
        final m = (a + b) / 2;
        ok(m) ? a = m : b = m;
      }
      return a;
    }(),
  );
}

/// Dies away ringing from [from] on, and is still by [to].
double _ring(double t, double from, double to, double speed) => t <= from
    ? 0
    : math.sin((t - from) * speed) *
          math.exp(-(t - from) * 5) *
          (1 - _ramp(t, from, to));

/// When it leaves the ground in its quake, and lands.
const _quakeUp = 0.74, _quakeDown = 1.18;

/// Elbows drawn back, ready to spring.
const _tucked = ArmPose(raise: 0.35, swing: -0.8, bend: 1.2);

/// The beats of its call, and the last of them.
const _stamps = [0.38, 0.68, 0.98], _shout = 1.42;

final mushroomMoves = <MushMove>[
  MushMove('idle', 'Idle (loop)', 3.0, group: 'field', (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 3.0;
    return MushPose(
      offset: Vector3(0, -0.012 * s.u * (1 + math.sin(w)), 0),
      squash: 0.02 * math.sin(w),
      sway: 0.02 * math.sin(w),
      nod: 0.05 * math.sin(w - 0.9),
      tip: 0.04 * math.sin(w - 1.2),
      twist: 0.1 * math.sin(w),
      armL: ArmPose(raise: 0.05 + 0.05 * math.sin(w), bend: 0.15),
      veil: 0.04 * math.sin(w + 1),
      wobble: 0.12,
      wobblePhase: 2 * w,
    );
  }),
  MushMove('battleIdle', 'Battle idle, bouncing (loop)', 1.2, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.2;
    final sink = math.min(0.1 * _avgLeg(s), 0.5 * _room(s));
    return MushPose(
      offset: Vector3(0, -sink * (0.7 + 0.3 * math.sin(2 * w)), 0),
      lean: 0.08,
      roll: 0.03 * math.sin(w),
      squash: 0.05 * math.sin(2 * w),
      bend: 0.05,
      nod: 0.1 + 0.07 * math.sin(2 * w - 1.0),
      tip: 0.05 * math.sin(w - 0.8),
      armL: _fists.lerp(ArmPose.rest, 0.1 + 0.1 * math.sin(2 * w)),
      veil: 0.06 * math.sin(2 * w),
      wobble: 0.2,
      wobblePhase: 2 * w,
    );
  }),
  MushMove('walk', 'Walk (loop)', 0.9, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = mushWalkGait(s);
    final w = 2 * math.pi * t / g.period;
    final two = s.legs.length == 2;
    // (On two legs it rocks over the foot it stands on.)
    final over = two ? math.cos(w - math.pi * g.duty) : 0.0;
    final side = two ? 0.3 * s.legs.first.hip.x.abs() : 0.0;
    return MushPose(
      offset: Vector3(side * over, -g.sink * (1 + 0.5 * math.cos(2 * w)), 0),
      lean: 0.04,
      roll: 0.05 * over,
      sway: -0.04 * over,
      bend: 0.03 * math.sin(2 * w),
      squash: 0.03 * math.cos(2 * w),
      nod: 0.06 * math.sin(2 * w - 1.1),
      tip: 0.07 * math.sin(w - 1.4),
      armL: ArmPose(raise: 0.05, swing: -0.5 * math.cos(w), bend: 0.35),
      armR: ArmPose(raise: 0.05, swing: 0.5 * math.cos(w), bend: 0.35),
      veil: 0.08 * math.sin(2 * w + 0.5),
      wobble: 0.2,
      wobblePhase: 2 * w,
      legs: g.feet(rig, t),
    );
  }),
  MushMove('run', 'Run (loop)', 0.5, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = mushRunGait(s);
    final w = 2 * math.pi * t / g.period;
    final two = s.legs.length == 2;
    final over = two ? math.cos(w - math.pi * g.duty) : 0.0;
    return MushPose(
      offset: Vector3(0, -g.sink * (0.6 + 0.4 * math.cos(2 * w)), 0),
      lean: 0.2,
      roll: 0.05 * over,
      bend: 0.08 + 0.04 * math.sin(2 * w),
      squash: 0.06 * math.cos(2 * w),
      nod: -0.12 + 0.1 * math.sin(2 * w - 1.2),
      tip: 0.08 * math.sin(w - 1.4),
      armL: ArmPose(raise: 0.1, swing: -0.9 * math.cos(w), bend: 1.2),
      armR: ArmPose(raise: 0.1, swing: 0.9 * math.cos(w), bend: 1.2),
      veil: -0.25,
      wobble: 0.3,
      wobblePhase: 2 * w,
      legs: g.feet(rig, t),
    );
  }),
  MushMove(
    'rest',
    'Planted, like a plain mushroom (loop)',
    4.0,
    group: 'field',
    (rig, t) => _planted(rig.spec, breathe: math.sin(2 * math.pi * t / 4.0)),
  ),
  MushMove(
    'sprout',
    'Sprouts up out of the ground, an entrance (once)',
    1.5,
    group: 'field',
    loop: false,
    events: (_) => const [(0.75, 'emerge', 'core')],
    (rig, t) {
      final s = rig.spec;
      // Planted and still; it shivers, pushes up taller than it is,
      // and settles on its feet.
      final shiver = _bump(t, 0.1, 0.5, 0.78) * math.sin(t * 44);
      final rise = _ramp(t, 0.66, 0.92);
      final spring = t > 0.8
          ? math.sin((t - 0.8) * 17) * math.exp(-(t - 0.8) * 5.5)
          : 0.0;
      final down = _planted(s);
      final p = _mix(
        MushPose(
          offset: down.offset.clone(),
          squash: down.squash + 0.16 * _ramp(t, 0.1, 0.66),
          nod: down.nod,
          twist: 0.07 * shiver,
          tip: 0.04 * shiver,
          armL: down.armL,
          legs: down.legs,
        ),
        MushPose(
          squash: -0.22 * spring,
          nod: -0.2 * spring,
          armL: ArmPose.rest.lerp(_cheer, 0.8 * _bump(t, 0.7, 0.95, 1.4)),
          veil: 0.25 * spring,
          wobble: 0.5,
          wobblePhase: t * 30,
        ),
        rise,
      );
      return p;
    },
  ),
  MushMove(
    'attack',
    'Cap slam (once)',
    1.1,
    loop: false,
    events: (_) => const [(0.5, 'hit', 'head_top')],
    (rig, t) {
      final s = rig.spec;
      final wind = _bump(t, 0, 0.32, 0.47);
      final slam = _bump(t, 0.36, 0.5, 1.0);
      final after = t > 0.5
          ? math.sin((t - 0.5) * 22) * math.exp(-(t - 0.5) * 6)
          : 0.0;
      return MushPose(
        offset: Vector3(
          0,
          -math.min(0.12 * _avgLeg(s), 0.5 * _room(s)) * slam,
          -0.06 * s.u * wind + 0.16 * s.u * slam,
        ),
        lean: -0.2 * wind + 0.3 * slam,
        bend: -0.3 * wind + 0.55 * slam + 0.08 * after,
        nod: -0.3 * wind + 0.5 * slam + 0.12 * after,
        squash: -0.1 * wind + 0.14 * slam + 0.06 * after,
        armL: ArmPose.rest.lerp(_cheer, 0.7 * wind).lerp(_back, slam),
        veil: 0.3 * wind - 0.3 * slam,
        wobble: 0.5 * math.max(wind, slam),
        wobblePhase: t * 30,
      );
    },
  ),
  MushMove(
    'capSpin',
    'Cap spin (once)',
    1.2,
    loop: false,
    events: (_) => const [(0.45, 'hit', 'core'), (0.7, 'hit', 'core')],
    (rig, t) {
      final s = rig.spec;
      // It winds its cap back, lets it go twice round, tipped over like
      // a spinning top, and it rocks to a stop.
      final wind = _bump(t, 0, 0.22, 0.34);
      final go = _ramp(t, 0.26, 0.92);
      final spinning = _bump(t, 0.26, 0.5, 0.98);
      final turn = -0.9 * wind + 4 * math.pi * go;
      final stop = t > 0.9
          ? math.sin((t - 0.9) * 20) * math.exp(-(t - 0.9) * 7)
          : 0.0;
      return MushPose(
        offset: Vector3(
          0,
          -math.min(0.1 * _avgLeg(s), 0.5 * _room(s)) * (wind + spinning),
          0.12 * s.u * spinning,
        ),
        lean: 0.12 * spinning,
        // (The stem leans round with the cap's low side.)
        bend: 0.14 * spinning * math.cos(turn),
        sway: 0.14 * spinning * math.sin(turn),
        squash: 0.1 * wind - 0.06 * spinning,
        twist: turn + 0.25 * stop,
        nod: 0.3 * spinning,
        tip: 0.06 * stop,
        armL: ArmPose.rest.lerp(_fists, wind).lerp(_wide, spinning),
        veil: -0.45 * spinning,
        wobble: 0.5 * spinning,
        wobblePhase: t * 40,
      );
    },
  ),
  MushMove(
    'castMagic',
    'Spore puff (once)',
    1.6,
    loop: false,
    events: (_) => const [
      (0.8, 'cast', 'head_top'),
      (0.8, 'spores', 'head_top'),
    ],
    (rig, t) {
      final s = rig.spec;
      // It squeezes down, shaking, and springs up: the cap pops and the
      // spores go.
      final charge = _bump(t, 0, 0.6, 0.82);
      final puff = _bump(t, 0.74, 0.84, 1.5);
      final shake = math.sin(t * 46) * charge;
      return MushPose(
        offset: Vector3(
          0,
          -math.min(0.18 * _avgLeg(s), 0.7 * _room(s)) * charge,
          0,
        ),
        squash: 0.22 * charge - 0.18 * puff,
        twist: 0.05 * shake,
        tip: 0.03 * shake,
        nod: 0.2 * charge - 0.3 * puff,
        bend: 0.1 * charge - 0.12 * puff,
        armL: _fists.lerp(ArmPose.rest, 1 - charge).lerp(_cheer, puff),
        veil: 0.2 * puff,
        wobble: 0.3 * charge + 0.6 * puff,
        wobblePhase: t * 40,
      );
    },
  ),
  MushMove(
    'quake',
    'Jump and quake, heavy, hits everyone (once)',
    2.1,
    loop: false,
    events: (_) => const [(_quakeDown, 'hit', 'cap_front')],
    _loosely(2.1, (rig, t, loose) {
      final s = rig.spec;
      // It squeezes down as low as it goes, shaking, springs up tall,
      // hangs there, and comes down on its foot with its cap flung down
      // over it: the ground shakes all round.
      final charge = _bump(t, 0, 0.5, _quakeUp + 0.02);
      final shake = math.sin(t * 50) * _bump(t, 0.2, 0.55, 0.72);
      final f = ((t - _quakeUp) / (_quakeDown - _quakeUp)).clamp(0.0, 1.0);
      // (Slow over the top, fast down.)
      final air = f < 0.55
          ? math.sin(math.pi / 2 * f / 0.55)
          : 1 - math.pow((f - 0.55) / 0.45, 2).toDouble();
      final rise = _bump(t, 0.68, 0.84, 1.08);
      final land = t < _quakeDown
          ? _ramp(t, _quakeDown - 0.08, _quakeDown)
          : 1 - _ramp(t, 1.5, 2.08);
      final after = _ring(t, _quakeDown, 1.9, 24);
      final high = (0.35 * s.u + 0.35 * _avgLeg(s)) * air;
      return _from(
        rig,
        loose,
        sink: 0.85 * charge + 0.95 * land,
        y: high,
        z: -0.03 * s.u * charge,
        lean: -0.06 * charge,
        bend: 0.12 * charge - 0.1 * rise + 0.08 * land,
        nod: 0.22 * charge - 0.34 * rise + 0.36 * land + 0.14 * after,
        tip: 0.03 * shake,
        twist: 0.05 * shake,
        squash: 0.24 * charge - 0.24 * rise + 0.27 * land + 0.08 * after,
        veil: 0.3 * rise - 0.15 * land,
        shaking: 0.3 * charge + 0.6 * _bump(t, 0.7, 1.2, 2.0),
        phase: 2 * math.pi * 10 * t / 2.1,
        arm: math.max(charge, math.max(rise, land)),
        armL: _tucked.lerp(_cheer, rise).lerp(_wide, land),
        legs: {
          for (final l in s.legs)
            l.suffix: LegStep(offset: Vector3(0, high, 0)),
        },
      );
    }),
  ),
  MushMove(
    'capSwat',
    'Cap swat, quick (once)',
    0.75,
    loop: false,
    events: (_) => const [(0.25, 'hit', 'cap_front')],
    _loosely(0.75, (rig, t, loose) {
      final s = rig.spec;
      // It leans away to its left and whips its cap's rim down across to
      // its right.
      final cock = _bump(t, 0, 0.13, 0.25);
      final hit = _bump(t, 0.15, 0.25, 0.72);
      final across = _bump(t, 0.17, 0.31, 0.74);
      final after = _ring(t, 0.31, 0.7, 26);
      return _from(
        rig,
        loose,
        sink: 0.3 * hit,
        z: (-0.08 * cock + 0.16 * hit) * s.u,
        lean: -0.1 * cock + 0.2 * hit,
        roll: 0.1 * cock - 0.1 * across,
        bend: -0.12 * cock + 0.4 * hit,
        sway: 0.34 * cock - 0.34 * across + 0.05 * after,
        nod: -0.15 * cock + 0.38 * hit,
        tip: 0.3 * cock - 0.3 * across + 0.1 * after,
        twist: 0.4 * cock - 0.4 * across,
        squash: 0.08 * cock - 0.08 * hit,
        veil: 0.2 * cock - 0.2 * hit,
        shaking: 0.4 * hit,
        phase: 2 * math.pi * 4 * t / 0.75,
        arm: math.max(cock, hit),
        armL: _fists.lerp(_back, hit),
        armR: _fists.lerp(_wide, hit),
      );
    }),
  ),
  MushMove(
    'sleepSpores',
    'Sleepy spores, sleep (once)',
    2.8,
    loop: false,
    events: (_) => const [
      (1.5, 'cast', 'cap_front'),
      (1.5, 'sleep', 'cap_front'),
      (1.75, 'sleep', 'cap_front'),
      (2.0, 'sleep', 'cap_front'),
    ],
    _loosely(2.8, (rig, t, loose) {
      final s = rig.spec;
      // It rocks from side to side like a cradle, its cap lolling a beat
      // behind, then bows and shakes the spores out from under its cap.
      final lull = _bump(t, 0, 0.35, 1.0) + _bump(t, 0.6, 1.0, 1.35);
      final k = math.min(1.0, lull) * (1 - _ramp(t, 1.05, 1.35));
      final w = 2 * math.pi * t / 1.3;
      final bow = _ramp(t, 1.2, 1.5) * (1 - _ramp(t, 2.15, 2.75));
      final sift =
          math.sin((t - 1.5) * 4 * 2 * math.pi) *
          _ramp(t, 1.45, 1.55) *
          (1 - _ramp(t, 2.0, 2.3));
      return _from(
        rig,
        loose,
        sink: 0.35 * bow + 0.25 * k * math.pow(math.sin(w), 2),
        z: 0.1 * s.u * bow,
        lean: 0.12 * bow,
        roll: 0.1 * k * math.sin(w),
        sway: 0.26 * k * math.sin(w) + 0.05 * sift,
        tip: 0.26 * k * math.sin(w - 0.8) + 0.16 * sift,
        bend: 0.32 * bow,
        nod: 0.12 * k + 0.42 * bow,
        twist: 0.14 * sift,
        squash: 0.06 * k * math.sin(2 * w) + 0.08 * bow,
        veil: -0.15 * bow,
        shaking: 0.25 * math.max(k, bow),
        phase: 2 * math.pi * 8 * t / 2.8,
        arm: math.max(k, bow),
        // (Its arms swing with it, then open out.)
        armL: ArmPose(raise: 0.5 + 0.5 * k * math.sin(w), bend: 0.3),
        armR: ArmPose(raise: 0.5 - 0.5 * k * math.sin(w), bend: 0.3),
      );
    }),
  ),
  MushMove(
    'stampCall',
    'Stamps for help (once)',
    2.3,
    loop: false,
    events: (_) => const [(_shout, 'call', 'core')],
    _loosely(2.3, (rig, t, loose) {
      final s = rig.spec;
      // Three stamps, its feet by turns, its cap thrown from side to side
      // with them; then it draws itself up as tall as it goes, its arms
      // up, and shivers there.
      final up = 0.12 * s.u + 0.18 * _avgLeg(s);
      final legs = <String, LegStep>{};
      var roll = 0.0, thud = 0.0;
      for (final (i, at) in _stamps.indexed) {
        final set = i % 2;
        final lift = t < at
            ? _ramp(t, at - 0.28, at - 0.1) * (1 - _ramp(t, at - 0.1, at))
            : 0.0;
        // (It leans onto the feet that stay.)
        final side = set == 0 ? -1 : 1;
        roll += side * _bump(t, at - 0.3, at - 0.1, at + 0.06);
        thud += _bump(t, at - 0.05, at + 0.02, at + 0.18);
        for (final l in s.legs) {
          if ((l.pair + (l.side > 0 ? 0 : 1)) % 2 != set || lift <= 0) {
            continue;
          }
          legs[l.suffix] = LegStep(offset: Vector3(0, up * lift, 0));
        }
      }
      final squat = _bump(t, 1.0, 1.2, 1.36);
      final tall = _ramp(t, 1.24, _shout) * (1 - _ramp(t, 1.85, 2.26));
      final shiver =
          math.sin((t - _shout) * 40) *
          _ramp(t, _shout, _shout + 0.05) *
          (1 - _ramp(t, 1.7, 1.95));
      final beat = _ramp(t, 0.05, 0.25) * (1 - _ramp(t, 1.0, 1.2));
      final pump = roll.clamp(-1.0, 1.0);
      return _from(
        rig,
        loose,
        sink: 0.45 * thud + 0.75 * squat,
        y: -_ready(rig).offset.y * tall,
        roll: 0.1 * roll,
        sway: 0.12 * roll,
        tip: 0.24 * roll + 0.04 * shiver,
        bend: 0.1 * squat - 0.14 * tall,
        nod: 0.16 * thud + 0.2 * squat - 0.38 * tall,
        twist: 0.05 * shiver,
        squash: 0.1 * thud + 0.2 * squat - 0.24 * tall,
        veil: 0.25 * tall,
        shaking: 0.3 * math.max(beat, tall),
        phase: 2 * math.pi * 9 * t / 2.3,
        arm: math.max(beat, math.max(squat, tall)),
        armL: ArmPose(
          raise: 0.5 + 0.4 * pump,
          swing: 0.7 * pump,
          bend: 1.0,
        ).lerp(_tucked, squat).lerp(_cheer, tall),
        armR: ArmPose(
          raise: 0.5 - 0.4 * pump,
          swing: -0.7 * pump,
          bend: 1.0,
        ).lerp(_tucked, squat).lerp(_cheer, tall),
        legs: legs,
      );
    }),
  ),
  MushMove('hit', 'Hit (once)', 0.6, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _bump(t, 0, 0.1, 0.6);
    final ring = math.sin(t * 26) * math.exp(-t * 7);
    return MushPose(
      offset: Vector3(0, 0, -0.14 * s.u * k),
      lean: -0.16 * k,
      roll: -0.06 * k,
      bend: -0.25 * k + 0.1 * ring,
      nod: -0.35 * k + 0.25 * ring,
      tip: 0.16 * k,
      squash: 0.1 * k + 0.05 * ring,
      armL: const ArmPose(
        raise: 0.9,
        swing: 0.3,
        bend: 0.4,
      ).lerp(ArmPose.rest, 1 - k),
      veil: 0.3 * k,
      wobble: 0.6 * k,
      wobblePhase: t * 40,
    );
  }),
  MushMove('guard', 'Guard, ducked under its cap (loop)', 1.4, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.4;
    return MushPose(
      offset: Vector3(
        0,
        -math.min(0.25 * _avgLeg(s), 0.8 * _room(s)),
        -0.02 * s.u,
      ),
      lean: 0.1,
      bend: 0.12,
      squash: 0.2 + 0.015 * math.sin(w),
      nod: 0.42 + 0.02 * math.sin(w),
      armL: _fists,
      veil: -0.1,
    );
  }),
  MushMove('dodge', 'Dodge, a hop aside (once)', 0.7, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _ramp(t, 0.08, 0.5);
    final hop = _bump(t, 0.08, 0.28, 0.5);
    final land = _bump(t, 0.46, 0.54, 0.7);
    final legs = <String, LegStep>{};
    for (final l in s.legs) {
      // Each foot lifts and lands again a little after the body.
      final fk = _ramp(t, 0.1 + 0.02 * l.pair, 0.5 + 0.02 * l.pair);
      legs[l.suffix] = LegStep(
        offset: Vector3(0.6 * s.u * fk, math.sin(math.pi * fk) * 0.16 * s.u, 0),
      );
    }
    return MushPose(
      offset: Vector3(
        0.6 * s.u * k,
        0.12 * s.u * hop - math.min(0.08 * _avgLeg(s), 0.5 * _room(s)) * land,
        0,
      ),
      roll: 0.14 * hop,
      sway: -0.2 * hop,
      tip: -0.3 * hop + 0.12 * land,
      squash: -0.08 * hop + 0.12 * land,
      armL: const ArmPose(raise: 1.0, bend: 0.3).lerp(ArmPose.rest, 1 - hop),
      wobble: 0.5 * hop,
      wobblePhase: t * 30,
      legs: legs,
    );
  }),
  MushMove('ko', 'Knocked out: wilts and keels over (once)', 2.2, loop: false, (
    rig,
    t,
  ) {
    final s = rig.spec;
    // It staggers, its legs give and it sits; then the stem goes soft
    // and the cap droops over forward till it rests on the ground.
    final stagger = _bump(t, 0, 0.15, 0.5);
    final sit = _ramp(t, 0.25, 0.8);
    final f = ((t - 0.55) / 1.15).clamp(0.0, 1.0);
    final droop = f * f * (3 - 2 * f);
    final settle = t > 1.7
        ? math.sin((t - 1.7) * 14) * math.exp(-(t - 1.7) * 6)
        : 0.0;
    final w = rig.wilt * (droop + 0.03 * settle);
    final soft = rig.wilted(w, 0);
    return MushPose(
      offset: Vector3(0, -_room(s) * sit, -0.05 * s.u * stagger),
      lean: -0.1 * stagger + soft.lean,
      roll: 0.05 * stagger,
      bend: -0.15 * stagger + soft.bend,
      nod: -0.2 * stagger + soft.nod,
      tip: 0.1 * droop,
      squash: 0.05 * stagger + 0.14 * droop,
      armL: ArmPose.rest
          .lerp(const ArmPose(raise: 0.8, swing: 0.4, bend: 0.5), stagger)
          .lerp(const ArmPose(swing: 0.25, bend: 0.05), droop),
      veil: soft.veil,
      wobble: 0.4 * stagger * (1 - droop),
      wobblePhase: t * 24,
      legs: _legsFlat(s, sit),
    );
  }),
  MushMove('victory', 'Victory, hopping (loop)', 1.6, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.6;
    // Two hops a loop: down, up, down.
    final ph = (t / 0.8) % 1.0;
    final air = ph > 0.3 && ph < 0.8
        ? math.sin(math.pi * (ph - 0.3) / 0.5)
        : 0.0;
    final crouch = ph <= 0.3 ? math.sin(math.pi * ph / 0.3) : 0.0;
    final sink = math.min(0.15 * _avgLeg(s), 0.6 * _room(s));
    final legs = <String, LegStep>{
      for (final l in s.legs)
        l.suffix: LegStep(offset: Vector3(0, 0.1 * s.u * air, 0)),
    };
    return MushPose(
      offset: Vector3(0, 0.14 * s.u * air - sink * crouch, 0),
      squash: 0.14 * crouch - 0.1 * air,
      nod: 0.12 * crouch - 0.15 * air,
      tip: 0.12 * math.sin(w),
      twist: 0.25 * math.sin(w),
      armL: _cheer.lerp(_fists, 0.5 * crouch),
      veil: 0.2 * air,
      wobble: 0.5,
      wobblePhase: 2 * w,
      legs: legs,
    );
  }),
];

MushMove? mushroomMove(String id) {
  for (final m in mushroomMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries it: (speed along +Z in m/s for a walk or run;
/// else the root's offset [x, z] at its end).
(double?, List<double>?) mushroomRoot(MushroomSpec s, String id) =>
    switch (id) {
      'walk' => (mushWalkGait(s).speed, null),
      'run' => (mushRunGait(s).speed, null),
      'dodge' => (null, [0.6 * s.u, 0]),
      _ => (null, null),
    };
