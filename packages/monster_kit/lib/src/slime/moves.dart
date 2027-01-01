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

/// How far what floats in it is behind the jelly (seconds; a big one more).
double slimeLag(SlimeSpec s) => 0.07 * math.sqrt(s.u / 0.5);

/// How fast a jelly cube shivers (swings a second): a small one fast, a big one
/// slow and rolling.
double slimeShiver(SlimeSpec s) => 2.6 * math.sqrt(0.5 / s.u);

/// [mv]'s pose at any time. A jelly cube's follows what the move tells it as
/// jelly does: its base holds, its top lags, swings back past the middle and
/// goes on swinging, less each time, till it is still.
SlimePose Function(double t) slimeJelly(SlimeRig rig, SlimeMove mv) {
  final s = rig.spec, length = mv.duration(s);
  if (!s.isBlock) return (t) => mv.pose(rig, t, length);
  const step = 1 / 120, die = 0.13;
  final n = (length / step).ceil();
  final h = length / n;
  final fast = 2 * math.pi * slimeShiver(s);
  List<double> told(int i) {
    final t = i * h, p = mv.pose(rig, t, length);
    var side = 0.0, fore = 0.0;
    if (mv.id == 'idle') {
      // (Nudged now and then, left alone to come to rest.)
      double nudge(double at) => _bump(t, at, at + 1.6 / fast, at + 3.2 / fast);
      side = 0.2 * nudge(0.08 * length);
      fore = -0.13 * nudge(0.56 * length);
    }
    return [
      p.pitch + 0.5 * p.nod + fore,
      p.roll + 0.5 * p.tilt + side,
      p.squash,
      p.twist + 0.4 * side,
    ];
  }

  final want = [for (var i = 0; i <= n; i++) told(i)];
  final x = List.of(want.first), v = List.filled(4, 0.0);
  final off = [for (var i = 0; i <= n; i++) List.filled(4, 0.0)];
  // (A loop goes round until each round is as the last.)
  final rounds = mv.loop ? (7 / (die * fast) / length).ceil() + 1 : 1;
  for (var r = 0; r < rounds; r++) {
    for (var i = 0; i <= n; i++) {
      for (var q = 0; q < 4; q++) {
        final most = q == 2 ? 0.17 : 0.24;
        final d = x[q] - want[i][q];
        off[i][q] = most * _tanh(d / most);
        if (i == n) continue;
        v[q] += (-fast * fast * d - 2 * die * fast * v[q]) * h;
        x[q] += v[q] * h;
      }
    }
  }
  // (Left as it was told where another move takes over.)
  final alone = mv.id == 'battleIdle' || !mv.loop;
  return (t) {
    final at = (t / h).clamp(0.0, n.toDouble());
    final i = math.min(at.floor(), n - 1), f = at - i;
    final k = t / length;
    final much = alone ? _ramp(k, 0, 0.12) * (1 - _ramp(k, 0.82, 1)) : 1.0;
    double d(int q) => much * (off[i][q] + (off[i + 1][q] - off[i][q]) * f);
    // (Its top swings furthest.)
    final told = mv.pose(rig, t, length);
    // (Splatted flat it can't lean, nor go much flatter: what is on its sides
    // would hold it up.)
    final flat = told.squash + d(2);
    final lean = 1 - 0.85 * _ramp(flat, 0.2, 0.55);
    return told.swung(
      pitch: 0.55 * lean * d(0),
      nod: 0.9 * lean * d(0),
      roll: 0.55 * lean * d(1),
      tilt: 0.9 * lean * d(1),
      squash: math.min(d(2), math.max(0, 0.56 - told.squash)),
      twist: d(3),
    );
  };
}

double _tanh(double x) {
  final e = math.exp(2 * x.clamp(-20.0, 20.0));
  return (e - 1) / (e + 1);
}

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

/// A jelly cube's happy hop: crouches, springs, lands squashed and swings on
/// until it is still ([slimeJelly]).
SlimePose _happyHop(SlimeRig rig, double t, double length) {
  final k = t / length;
  return SlimePose(
    squash:
        0.3 * _bump(k, 0, 0.1, 0.17) -
        0.24 * _bump(k, 0.12, 0.2, 0.33) +
        0.42 * _bump(k, 0.33, 0.365, 0.46),
    tilt: 0.1 * math.sin(2 * math.pi * k),
    twist: 0.25 * _bump(k, 0.14, 0.26, 0.42),
    lookPitch: 0.2,
    jaw: 0.2,
    tendrilLift: 0.5 + 0.2 * math.sin(4 * math.pi * k),
    tendrilWave: 0.35,
    tendrilPhase: 4 * math.pi * k,
  );
}

/// Happy: bouncing on the spot, jiggling, waving.
SlimePose _happy(SlimeRig rig, double t, double length) {
  if (rig.spec.isBlock) return _happyHop(rig, t, length);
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

double _happyLift(SlimeSpec s, double k) => s.isBlock
    ? 0.4 * s.height * math.sin(math.pi * ((k - 0.15) / 0.18).clamp(0.0, 1.0))
    : 0.12 * s.height * math.sin(2 * math.pi * k).abs();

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
    // (A maw gapes all the way, and draws nearly shut to gape again.)
    jaw: rig.spec.maw
        ? 0.15 + 1.05 * math.pow(0.5 - 0.5 * math.cos(w), 0.7)
        : 0.6 + 0.15 * math.sin(w * 2),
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
  // (A maw swallows what it is thrown over: a gulp going down.)
  final gulp = rig.spec.maw ? _bump(k, 0.66, 0.76, 0.92) : 0.0;
  return SlimePose(
    squash: -0.2 * back + 0.35 * hit - 0.13 * gulp,
    pitch: -0.2 * back + 0.45 * hit - 0.08 * gulp,
    nod: 0.25 * hit,
    reach: 0.4 * hit,
    swell: 0.05 * gulp,
    wobble: wob,
    wobblePhase: ph,
    jaw: rig.spec.maw ? _bite(k) : 0.3 * back + 0.9 * hit,
    tendrilLift: 0.5 * back,
    tendrilReach: 0.9 * hit,
  );
}

/// A maw's bite through its lunge: wide open as it comes down, its teeth
/// snapping shut on the blow, one chew, then shut.
double _bite(double k) {
  if (k < 0.36) return 1.2 * _ramp(k, 0.06, 0.33);
  if (k < 0.435) return 1.2 * (1 - math.pow((k - 0.36) / 0.075, 2));
  if (k < 0.47) return 0;
  return 0.45 * _bump(k, 0.47, 0.55, 0.62);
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

/// How a key pose is come into: eased both ends, speeding up (a strike),
/// or slowing down (a follow-through, a settle).
enum _Go { smooth, strike, settle }

/// The battle idle, bouncing on, with [keys] taking over from it: (share,
/// the pose then, how it gets there); [jiggle] more on top. It starts
/// and ends on the idle's first pose.
SlimePose _keyed(
  SlimeRig rig,
  double t,
  double length,
  List<(double, SlimePose, _Go)> keys, {
  double jiggle = 0,
}) {
  final k = t / length;
  final cycle = 1.2 * _pace(rig.spec);
  final turns = math.max(1, (length / cycle).round());
  final base = _battleIdle(rig, k * turns, 1);
  // (Its waves run on from the idle's.)
  final phase = base.tendrilPhase;
  var from = (0.0, base);
  for (final (at, pose, how) in keys) {
    if (k < at) {
      final x = (k - from.$1) / (at - from.$1);
      return from.$2.lerp(
        pose,
        switch (how) {
          _Go.smooth => _ease(x),
          _Go.strike => x * x,
          _Go.settle => 1 - (1 - x) * (1 - x),
        },
        jiggle: jiggle,
        phase: phase,
      );
    }
    from = (at, pose);
  }
  final x = (k - from.$1) / (1 - from.$1);
  return from.$2.lerp(base, _ease(x), jiggle: jiggle * (1 - x), phase: phase);
}

/// A settling jiggle as one number.
double _ring(double k, double k0, double amount, double length) {
  final (a, ph) = _settle(k, k0, amount, length);
  return a * math.sin(ph);
}

/// Heavy: flattens right down, quivering, springs up high over its foe,
/// hangs there drawn tall, drops and splats; then a hop back.
SlimePose _bodySlam(SlimeRig rig, double t, double length) {
  final s = rig.spec;
  final k = t / length;
  final far = _slamFar(s);
  // (A puddle is all but flat already.)
  final flat = s.shape == 'puddle' ? 0.54 : (s.isBlock ? 0.57 : 0.62);
  final charge = _ramp(k, 0.1, 0.26) * (1 - _ramp(k, 0.27, 0.32));
  return _keyed(
    rig,
    t,
    length,
    [
      (
        0.17,
        SlimePose(
          squash: flat - 0.12,
          pitch: -0.12,
          nod: -0.1,
          jaw: 0.1,
          lookPitch: 0.35,
          tendrilLift: -0.05,
          tendrilCurl: 0.5,
        ),
        _Go.settle,
      ),
      (
        0.28,
        SlimePose(
          squash: flat,
          pitch: -0.18,
          nod: -0.1,
          jaw: 0.1,
          lookPitch: 0.45,
          tendrilCurl: 0.7,
        ),
        _Go.smooth,
      ),
      // Springs.
      (
        0.35,
        SlimePose(
          offset: Vector3(0, 0, far * 0.3),
          squash: -0.42,
          heap: 1,
          pitch: 0.1,
          jaw: 0.4,
          tendrilLift: -0.4,
        ),
        _Go.settle,
      ),
      (
        0.47,
        SlimePose(
          offset: Vector3(0, 0, far * 0.85),
          squash: -0.2,
          heap: 1,
          pitch: 0.12,
          nod: 0.2,
          jaw: 0.9,
          lookPitch: -0.4,
          tendrilLift: 0.8,
          tendrilWave: 0.2,
        ),
        _Go.smooth,
      ),
      (
        0.545,
        SlimePose(
          offset: Vector3(0, 0, far),
          squash: -0.35,
          heap: 1.1,
          pitch: 0.05,
          nod: 0.15,
          jaw: 1.0,
          lookPitch: -0.4,
          tendrilLift: 1.0,
        ),
        _Go.smooth,
      ),
      // Splat.
      (
        0.58,
        SlimePose(
          offset: Vector3(0, 0, far),
          squash: flat,
          jaw: 0.4,
          lookPitch: -0.2,
          tendrilLift: 0.55,
        ),
        _Go.settle,
      ),
      (
        0.7,
        SlimePose(
          offset: Vector3(0, 0, far),
          squash: flat - 0.08,
          pitch: 0.05,
          jaw: 0.3,
          tendrilLift: 0.3,
        ),
        _Go.smooth,
      ),
      // And back.
      (
        0.79,
        SlimePose(
          offset: Vector3(0, 0, far * 0.5),
          squash: -0.2,
          heap: 0.6,
          pitch: -0.12,
          jaw: 0.1,
          tendrilLift: 0.4,
        ),
        _Go.smooth,
      ),
      (
        0.88,
        SlimePose(squash: 0.35, pitch: 0.05, jaw: 0.15, tendrilLift: 0.1),
        _Go.smooth,
      ),
    ],
    jiggle:
        0.03 * charge * math.sin(t * 45) +
        _ring(k, 0.58, 0.07, length) * (1 - _ramp(k, 0.68, 0.74)),
  );
}

double _slamFar(SlimeSpec s) => 0.6 * s.u + 0.4 * s.radius;

double _bodySlamLift(SlimeSpec s, double k) {
  final h = 0.55 * s.height + 0.35 * s.u;
  if (k < 0.28 || k > 0.88) return 0;
  // Up fast, hangs, drops faster.
  if (k < 0.47) {
    final x = 1 - (k - 0.28) / 0.19;
    return h * (1 - x * x);
  }
  if (k < 0.57) {
    final x = (k - 0.47) / 0.1;
    return h * (1 - x * x * x);
  }
  if (k <= 0.7) return 0;
  return 0.3 * h * math.sin(math.pi * (k - 0.7) / 0.18);
}

/// Quick: winds round, then lashes its first tendril straight through;
/// one with none long enough throws out a lump of its own front.
SlimePose _lash(SlimeRig rig, double t, double length) {
  final k = t / length;
  final arm = rig.spec.lashes;
  final round = rig.lashAngle * SlimeRig.whipLead;
  return _keyed(rig, t, length, [
    (
      0.3,
      SlimePose(
        squash: 0.1,
        twist: 0.75,
        tilt: arm ? -0.12 : 0,
        pitch: -0.18,
        nod: -0.1,
        heap: 0.8,
        reach: arm ? 0 : -0.15,
        jaw: 0.1,
        lookYaw: -0.5,
        tendrilLift: 0.2,
        whip: -1,
      ),
      _Go.settle,
    ),
    (
      0.42,
      SlimePose(
        squash: 0.12,
        twist: arm ? 0.1 - round : -0.1,
        pitch: 0.3,
        nod: 0.15,
        reach: arm ? 0.12 : 0.75,
        lump: arm ? 0.8 : 2.3,
        jaw: 0.6,
        lookYaw: 0.2,
        tendrilLift: -0.1,
        whip: 1,
      ),
      _Go.strike,
    ),
    (
      0.56,
      SlimePose(
        squash: 0.18,
        twist: arm ? -0.1 - round : -0.15,
        pitch: 0.32,
        nod: 0.2,
        reach: arm ? 0.1 : 0.7,
        lump: arm ? 0.8 : 2.1,
        jaw: 0.5,
        lookYaw: 0.3,
        tendrilLift: -0.05,
        whip: 0.9,
      ),
      _Go.settle,
    ),
  ], jiggle: _ring(k, 0.42, 0.06, length));
}

/// Hits everybody: draws itself up and blows up, shaking, then bursts
/// out flat all round in a wave of sticky jelly, and pulls together.
SlimePose _splash(SlimeRig rig, double t, double length) {
  final k = t / length;
  final shake = _ramp(k, 0.14, 0.36) * (1 - _ramp(k, 0.38, 0.42));
  return _keyed(
    rig,
    t,
    length,
    [
      (
        0.12,
        SlimePose(squash: 0.4, jaw: 0.05, tendrilCurl: 0.5, tendrilLift: 0),
        _Go.settle,
      ),
      (
        0.3,
        SlimePose(
          squash: -0.4,
          swell: 0.16,
          heap: 1,
          jaw: 0.05,
          nod: -0.1,
          lookPitch: 0.35,
          tendrilLift: 0.6,
          tendrilCurl: 0.6,
        ),
        _Go.smooth,
      ),
      (
        0.4,
        SlimePose(
          squash: -0.42,
          swell: 0.26,
          heap: 1.5,
          jaw: 0.1,
          nod: -0.1,
          lookPitch: 0.45,
          tendrilLift: 0.7,
          tendrilCurl: 0.8,
        ),
        _Go.smooth,
      ),
      (
        0.46,
        SlimePose(
          squash: 0.7,
          swell: 0.36,
          jaw: 1.0,
          lookPitch: 0.1,
          tendrilLift: 0.3,
          tendrilCurl: -0.5,
        ),
        _Go.strike,
      ),
      // The wave runs back and out once more.
      (
        0.56,
        SlimePose(squash: 0.5, swell: 0.12, jaw: 0.6, tendrilLift: 0.4),
        _Go.smooth,
      ),
      (
        0.66,
        SlimePose(squash: 0.68, swell: 0.26, jaw: 0.6, tendrilLift: 0.2),
        _Go.smooth,
      ),
      (
        0.78,
        SlimePose(
          squash: 0.62,
          swell: 0.15,
          jaw: 0.3,
          lookPitch: -0.1,
          tendrilLift: 0.1,
        ),
        _Go.settle,
      ),
      (
        0.9,
        SlimePose(squash: -0.15, heap: 0.4, jaw: 0.1, tendrilLift: 0.35),
        _Go.smooth,
      ),
    ],
    jiggle:
        0.05 * shake * math.sin(t * 42) +
        _ring(k, 0.46, 0.08, length) * (1 - _ramp(k, 0.7, 0.85)),
  );
}

/// Power-up: three great gulps, each blowing it up bigger; holds there,
/// huge and quivering, then settles.
SlimePose _swellUp(SlimeRig rig, double t, double length) {
  final k = t / length;
  SlimePose gape(double big, double side) => SlimePose(
    squash: -0.12,
    swell: big,
    heap: big * 3 + 0.3,
    pitch: -0.1,
    nod: -0.3,
    tilt: 0.12 * side,
    jaw: 1.0,
    lookPitch: 0.3,
    tendrilLift: 0.6,
  );
  SlimePose gulp(double big, double side) => SlimePose(
    squash: 0.2,
    swell: big,
    heap: big * 3,
    pitch: 0.06,
    nod: 0.12,
    tilt: -0.08 * side,
    jaw: 0,
    lookPitch: -0.1,
    tendrilLift: 0.2,
    tendrilCurl: 0.4,
  );
  final hold = _ramp(k, 0.66, 0.72) * (1 - _ramp(k, 0.8, 0.88));
  return _keyed(
    rig,
    t,
    length,
    [
      (0.12, gape(0, 1), _Go.settle),
      (0.2, gulp(0.12, 1), _Go.strike),
      (0.32, gape(0.1, -1), _Go.settle),
      (0.4, gulp(0.24, -1), _Go.strike),
      (0.54, gape(0.2, 1), _Go.settle),
      (0.62, gulp(0.45, 1), _Go.strike),
      (
        0.7,
        SlimePose(
          squash: -0.2,
          swell: 0.52,
          heap: 1.8,
          pitch: 0.12,
          nod: 0.12,
          jaw: 0.7,
          lookPitch: -0.2,
          tendrilLift: 0.9,
          tendrilWave: 0.3,
        ),
        _Go.settle,
      ),
      (
        0.84,
        SlimePose(
          squash: -0.16,
          swell: 0.47,
          heap: 1.7,
          pitch: 0.12,
          nod: 0.12,
          jaw: 0.6,
          lookPitch: -0.2,
          tendrilLift: 0.9,
          tendrilWave: 0.3,
        ),
        _Go.smooth,
      ),
    ],
    jiggle:
        0.02 * hold * math.sin(t * 40) +
        _ring(k, 0.2, 0.05, length) * (1 - _ramp(k, 0.28, 0.32)) +
        _ring(k, 0.4, 0.06, length) * (1 - _ramp(k, 0.48, 0.54)) +
        _ring(k, 0.62, 0.07, length) * (1 - _ramp(k, 0.8, 0.9)),
  );
}

/// Calls for help: draws its top up on a long neck to be seen over the
/// fight, and swings it from side to side like a waving arm, mouth open,
/// three times over; then lets itself down.
SlimePose _callBlobs(SlimeRig rig, double t, double length) {
  final k = t / length;
  SlimePose up(double side, double loud) => SlimePose(
    squash: -0.22,
    neck: 1 - 0.12 * side.abs(),
    wave: 0.9 * side,
    twist: 0.15 * side,
    nod: -0.12,
    jaw: loud,
    lookPitch: 0.35,
    lookYaw: 0.4 * side,
    tendrilLift: 0.9,
    tendrilSway: 0.5 * side,
    tendrilWave: 0.45,
  );
  return _keyed(rig, t, length, [
    (
      0.12,
      SlimePose(
        squash: 0.32,
        jaw: 0.05,
        lookPitch: 0.3,
        tendrilLift: 0.1,
        tendrilCurl: 0.4,
      ),
      _Go.settle,
    ),
    (0.24, up(0, 0.2), _Go.smooth),
    (0.34, up(1, 1), _Go.smooth),
    (0.46, up(-1, 0.9), _Go.smooth),
    (0.58, up(1, 1), _Go.smooth),
    (0.7, up(-1, 0.9), _Go.smooth),
    (0.79, up(0, 0.4), _Go.smooth),
    (0.89, SlimePose(squash: 0.25, jaw: 0.15, tendrilLift: 0.2), _Go.smooth),
  ], jiggle: _ring(k, 0.88, 0.04, length));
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
    (s) => (s.isBlock ? 2.2 : 1.0) * _pace(s),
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
  SlimeMove(
    'bodySlam',
    'Body slam, a heavy leap and splat (once)',
    (s) => 2.2 * _pace(s),
    _bodySlam,
    loop: false,
    events: const [(0.58, 'hit', 'core')],
    lift: _bodySlamLift,
  ),
  SlimeMove(
    'lash',
    'Lash, quick (once)',
    (s) => 0.85 * _pace(s),
    _lash,
    loop: false,
    events: const [(0.42, 'hit', 'lash')],
  ),
  SlimeMove(
    'splash',
    'Splash, sticks everybody down (once)',
    (s) => 2.2 * _pace(s),
    _splash,
    loop: false,
    events: const [(0.46, 'cast', 'core'), (0.46, 'web', 'core')],
  ),
  SlimeMove(
    'swellUp',
    'Swells up, a power-up (once)',
    (s) => 2.4 * _pace(s),
    _swellUp,
    loop: false,
    events: const [(0.62, 'power', 'core')],
  ),
  SlimeMove(
    'callBlobs',
    'Calls for help, waving up tall (once)',
    (s) => 2.6 * _pace(s),
    _callBlobs,
    loop: false,
    events: const [(0.34, 'call', 'mouth')],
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
