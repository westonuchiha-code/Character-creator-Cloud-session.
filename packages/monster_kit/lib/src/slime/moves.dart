/// The slime's moves: made from its rig, not keyed by hand, so each one
/// fits every shape and size. A slime gets about by squashing and
/// stretching (its creep and walk a wave of it, its run a string of
/// hops); its moods and battle moves match the other monsters' (the same
/// ids, so a game plays them alike). It always rests on the ground: its
/// lowest point is set on it every frame, raised by a move's
/// [SlimeMove.lift] while it hops.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to its [duration] (seconds; a big
/// slime moves slower).
class SlimeMove {
  const SlimeMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.lift,
  });
  final String id, label;
  final double Function(SlimeSpec s) duration;
  final bool loop;

  /// 'field' (getting about, moods) or 'battle'.
  final String group;

  /// Cues for a game: (share of the move's time, what, where: an attach
  /// point).
  final List<(double, String, String)> events;
  final SlimePose Function(SlimeRig rig, double t, double duration) pose;

  /// How high off the ground its lowest point is at a share of the move
  /// (metres; null: always on it).
  final double Function(SlimeSpec s, double share)? lift;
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

/// A slime's pace: a big one moves slower.
double _pace(SlimeSpec s) => math.pow(s.u / 0.5, 0.25).toDouble();

/// A settling jiggle after a jolt at [k0]: (amount, phase).
(double, double) _settle(double k, double k0, double amount, double length) {
  if (k < k0) return (0, 0);
  final dt = (k - k0) * length;
  return (amount * math.exp(-dt * 3.2), dt * 16);
}

/// Neutral: breathing slowly, a lazy jiggle, looking about.
SlimePose _idle(SlimeRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: 0.05 * math.sin(w * 2),
    wobble: 0.025,
    wobblePhase: w * 2,
    tilt: 0.05 * math.sin(w),
    twist: 0.18 * math.sin(w),
    lookYaw: 0.35 * math.sin(w),
    lookPitch: 0.1 * math.sin(w * 2),
    tendrilWave: 0.12,
    tendrilPhase: w,
    tendrilSway: 0.08 * math.sin(w),
  );
}

/// Ready: bouncing on the spot, leaning in, mouth a little open.
SlimePose _battleIdle(SlimeRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: 0.06 + 0.1 * math.sin(w * 2),
    pitch: 0.1,
    wobble: 0.04,
    wobblePhase: w * 2 + 1,
    jaw: 0.15 + 0.1 * math.sin(w * 2),
    lookPitch: -0.1,
    tendrilLift: 0.25,
    tendrilWave: 0.2,
    tendrilPhase: w * 2,
    tendrilReach: 0.2,
  );
}

/// Getting about: a wave of squash and stretch, the front reaching and
/// the rest following ([low]: flattened, a creep).
SlimePose _walk(SlimeRig rig, double t, double length, {double low = 0}) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: 0.12 * math.sin(w) + 0.3 * low,
    reach: 0.12 * math.max(0.0, math.sin(w + 0.8)),
    pitch: 0.08 * math.sin(w + 0.4) + 0.06 * low,
    nod: 0.06 * math.sin(w + 1.2),
    wobble: 0.03,
    wobblePhase: w * 2,
    jaw: 0,
    lookPitch: -0.08 * low,
    tendrilLift: -0.1 + 0.12 * math.sin(w),
    tendrilSway: 0.15 * math.sin(w),
    tendrilWave: 0.15,
    tendrilPhase: w,
  );
}

/// Bounding along: squash, spring, stretch in the air, land, squash.
SlimePose _run(SlimeRig rig, double t, double length) {
  final k = t / length;
  final air = math.sin(math.pi * k);
  final land = math.cos(math.pi * k);
  return SlimePose(
    squash: 0.3 * land * land - 0.25 * air,
    pitch: 0.18 * air - 0.05,
    nod: -0.1 * air,
    wobble: 0.05,
    wobblePhase: 2 * math.pi * k * 2,
    tendrilLift: 0.3 * air - 0.1,
    tendrilSway: -0.3 * air,
    tendrilWave: 0.25,
    tendrilPhase: 2 * math.pi * k,
  );
}

double _runLift(SlimeSpec s, double k) =>
    0.22 * s.height * math.sin(math.pi * k);

/// Resting: melted low, breathing slowly.
SlimePose _rest(SlimeRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: 0.4 + 0.04 * math.sin(w),
    tilt: 0.04 * math.sin(w),
    lookPitch: -0.25,
    tendrilLift: -0.25,
    tendrilCurl: 0.3,
    tendrilWave: 0.05,
    tendrilPhase: w,
  );
}

/// Happy: bouncing on the spot, jiggling, waving.
SlimePose _happy(SlimeRig rig, double t, double length) {
  final k = t / length;
  final w = 2 * math.pi * k;
  final hop = math.sin(w).abs();
  return SlimePose(
    squash: 0.25 * (1 - hop) * (1 - hop) - 0.15 * hop,
    wobble: 0.06,
    wobblePhase: w * 3,
    tilt: 0.12 * math.sin(w),
    lookPitch: 0.2,
    jaw: 0.2,
    tendrilLift: 0.5 + 0.2 * math.sin(w * 2),
    tendrilWave: 0.35,
    tendrilPhase: w * 2,
  );
}

double _happyLift(SlimeSpec s, double k) =>
    0.12 * s.height * math.sin(2 * math.pi * k).abs();

/// Scared: drawn up small and thin, shivering, leaning away.
SlimePose _scared(SlimeRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: -0.22 + 0.03 * math.sin(w * 10),
    pitch: -0.16,
    wobble: 0.03,
    wobblePhase: w * 14,
    lookYaw: 0.3 * math.sin(w),
    lookPitch: 0.15,
    tendrilLift: -0.2,
    tendrilCurl: 0.6,
    tendrilWave: 0.06,
    tendrilPhase: w * 8,
  );
}

/// Aggressive: reared up tall over its front, swaying, maw open,
/// tendrils raised.
SlimePose _threat(SlimeRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: -0.3 + 0.04 * math.sin(w * 2),
    pitch: 0.2,
    nod: 0.2,
    tilt: 0.1 * math.sin(w),
    wobble: 0.03,
    wobblePhase: w * 2,
    jaw: 0.6 + 0.15 * math.sin(w * 2),
    lookPitch: -0.15,
    tendrilLift: 0.7,
    tendrilSway: 0.2 * math.sin(w),
    tendrilWave: 0.3,
    tendrilPhase: w,
    tendrilReach: 0.3,
  );
}

/// A lunge: draws back tall, throws itself forward and flat, mouth (and
/// front tendrils) first.
SlimePose _attack(SlimeRig rig, double t, double length) {
  final k = t / length;
  final back = _bump(k, 0, 0.25, 0.4);
  final hit = _bump(k, 0.3, 0.45, 0.8);
  final (wob, ph) = _settle(k, 0.45, 0.08, length);
  return SlimePose(
    squash: -0.2 * back + 0.35 * hit,
    pitch: -0.2 * back + 0.45 * hit,
    nod: 0.25 * hit,
    reach: 0.4 * hit,
    wobble: wob,
    wobblePhase: ph,
    jaw: 0.3 * back + 0.9 * hit,
    tendrilLift: 0.5 * back,
    tendrilReach: 0.9 * hit,
  );
}

/// Spitting: swells up tall, then spits from the mouth.
SlimePose _spit(SlimeRig rig, double t, double length) {
  final k = t / length;
  final swell = _bump(k, 0, 0.35, 0.5);
  final spit = _bump(k, 0.4, 0.47, 0.75);
  final (wob, ph) = _settle(k, 0.47, 0.07, length);
  return SlimePose(
    squash: -0.25 * swell + 0.25 * spit,
    pitch: -0.12 * swell + 0.3 * spit,
    nod: -0.1 * swell + 0.2 * spit,
    reach: 0.2 * spit,
    wobble: wob + 0.03 * swell,
    wobblePhase: ph + t * 30 * swell,
    jaw: 0.4 * swell + 1.0 * spit,
    tendrilLift: 0.4 * swell,
    tendrilWave: 0.2 * swell,
    tendrilPhase: t * 20,
  );
}

/// Hit: knocked back and squashed, jiggling as it settles.
SlimePose _hit(SlimeRig rig, double t, double length) {
  final k = t / length;
  final jolt = _bump(k, 0, 0.12, 0.6);
  final (wob, ph) = _settle(k, 0.1, 0.12, length);
  return SlimePose(
    squash: 0.3 * jolt,
    pitch: -0.3 * jolt,
    nod: -0.15 * jolt,
    wobble: wob,
    wobblePhase: ph,
    jaw: 0.4 * jolt,
    tendrilLift: 0.4 * jolt,
    tendrilCurl: -0.3 * jolt,
  );
}

/// Guard: pulled in flat and firm, tendrils curled close.
SlimePose _guard(SlimeRig rig, double t, double length) {
  final w = 2 * math.pi * t / length;
  return SlimePose(
    squash: 0.42 + 0.03 * math.sin(w),
    pitch: -0.05,
    wobble: 0.015,
    wobblePhase: w * 3,
    lookPitch: -0.1,
    tendrilLift: -0.1,
    tendrilCurl: 0.9,
  );
}

/// A hop aside (to its left).
SlimePose _dodge(SlimeRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final go = _ramp(k, 0.15, 0.75);
  final crouch = _bump(k, 0, 0.12, 0.25) + _bump(k, 0.7, 0.82, 1);
  final air = math.sin(math.pi * _ramp(k, 0.15, 0.75));
  return SlimePose(
    offset: Vector3(0.55 * s.u * go, 0, 0),
    squash: 0.3 * crouch - 0.2 * air,
    roll: 0.25 * air,
    tilt: 0.15 * air,
    wobble: 0.05 * crouch,
    wobblePhase: t * 25,
    tendrilLift: 0.3 * air,
    tendrilSway: -0.3 * air,
  );
}

double _dodgeLift(SlimeSpec s, double k) =>
    0.25 * s.height * math.sin(math.pi * _ramp(k, 0.15, 0.75));

/// Knocked out: a jolt, then it melts into a puddle.
SlimePose _ko(SlimeRig rig, double t, double length) {
  final k = t / length;
  final jolt = _bump(k, 0, 0.06, 0.2);
  final melt = _ramp(k, 0.12, 0.7);
  final (wob, ph) = _settle(k, 0.6, 0.05, length);
  return SlimePose(
    squash: -0.15 * jolt + 0.58 * melt,
    pitch: -0.15 * jolt,
    tilt: 0.1 * melt,
    wobble: wob,
    wobblePhase: ph,
    jaw: 0.5 * jolt + 0.25 * melt,
    lookPitch: -0.5 * melt,
    lookYaw: 0.3 * melt,
    tendrilLift: 0.3 * jolt + 0.45 * melt,
    tendrilCurl: -0.2 * melt,
  );
}

/// Victory: springing up and down, stretched tall at the top of each.
SlimePose _victory(SlimeRig rig, double t, double length) {
  final k = t / length;
  final w = 2 * math.pi * k;
  final air = math.sin(w).abs();
  return SlimePose(
    squash: 0.3 * (1 - air) * (1 - air) - 0.3 * air,
    nod: -0.1 * air,
    wobble: 0.05,
    wobblePhase: w * 3,
    jaw: 0.4 * air,
    lookPitch: 0.3,
    tendrilLift: 0.9 * air + 0.2,
    tendrilWave: 0.3,
    tendrilPhase: w * 2,
  );
}

double _victoryLift(SlimeSpec s, double k) =>
    0.3 * s.height * math.sin(2 * math.pi * k).abs();

final slimeMoves = <SlimeMove>[
  SlimeMove('idle', 'Idle, jiggling (loop)', (s) => 3.2, _idle, group: 'field'),
  SlimeMove(
    'battleIdle',
    'Battle idle, bouncing (loop)',
    (s) => 1.2 * _pace(s),
    _battleIdle,
  ),
  SlimeMove(
    'walk',
    'Walk, a squishing slide (loop)',
    (s) => 1.2 * _pace(s),
    (rig, t, l) => _walk(rig, t, l),
    group: 'field',
  ),
  SlimeMove(
    'run',
    'Run, bounding hops (loop)',
    (s) => 0.6 * _pace(s),
    _run,
    group: 'field',
    lift: _runLift,
  ),
  SlimeMove(
    'creep',
    'Creep, oozing low (loop)',
    (s) => 1.8 * _pace(s),
    (rig, t, l) => _walk(rig, t, l, low: 1),
    group: 'field',
  ),
  SlimeMove(
    'rest',
    'Resting, melted low (loop)',
    (s) => 4.0,
    _rest,
    group: 'field',
  ),
  SlimeMove(
    'happy',
    'Happy, bouncing (loop)',
    (s) => 1.0 * _pace(s),
    _happy,
    group: 'field',
    lift: _happyLift,
  ),
  SlimeMove(
    'scared',
    'Scared, shivering (loop)',
    (s) => 1.6,
    _scared,
    group: 'field',
  ),
  SlimeMove('threat', 'Aggressive, reared up (loop)', (s) => 1.6, _threat),
  SlimeMove(
    'attack',
    'Lunge (once)',
    (s) => 1.0 * _pace(s),
    _attack,
    loop: false,
    events: const [(0.45, 'hit', 'mouth')],
  ),
  SlimeMove(
    'castMagic',
    'Spit (once)',
    (s) => 1.3 * _pace(s),
    _spit,
    loop: false,
    events: const [(0.47, 'cast', 'mouth')],
  ),
  SlimeMove('hit', 'Hit (once)', (s) => 0.9 * _pace(s), _hit, loop: false),
  SlimeMove('guard', 'Guard, pulled in flat (loop)', (s) => 1.6, _guard),
  SlimeMove(
    'dodge',
    'Dodge, a hop aside (once)',
    (s) => 0.8 * _pace(s),
    _dodge,
    loop: false,
    lift: _dodgeLift,
  ),
  SlimeMove('ko', 'Knocked out, melts (once)', (s) => 2.0, _ko, loop: false),
  SlimeMove(
    'victory',
    'Victory, springing (loop)',
    (s) => 1.6 * _pace(s),
    _victory,
    lift: _victoryLift,
  ),
];

SlimeMove? slimeMove(String id) {
  for (final m in slimeMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries the slime: (speed along +Z in m/s for walking,
/// running and creeping; else the root's offset [x, z] at its end).
(double?, List<double>?) slimeRoot(SlimeSpec s, String id) {
  final w = s.radius * 2;
  double per(String m) => slimeMove(m)!.duration(s);
  return switch (id) {
    'walk' => (0.35 * w / per('walk'), null),
    'creep' => (0.25 * w / per('creep'), null),
    'run' => (0.9 * w / per('run'), null),
    'dodge' => (null, [0.55 * s.u, 0]),
    _ => (null, null),
  };
}
