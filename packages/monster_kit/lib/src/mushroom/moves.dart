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
