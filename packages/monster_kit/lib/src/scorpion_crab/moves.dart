/// The scorpion / crab's moves: made from its rig, not keyed by hand, so
/// each fits every shell, back, tail, claw and leg count. Walking legs
/// step in two alternating sets, any number of pairs; claws pinch, rise
/// and guard; a tail curls, cocks and strikes (a crab with no tail
/// smashes with its claws instead).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../spider/rig.dart' show LegAngles, LegCommand;
import 'rig.dart';
import 'spec.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class ScMove {
  const ScMove(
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
  final List<(double, String, String)> Function(ScorpionCrabSpec s)? events;
  final ScPose Function(ScorpionCrabRig rig, double t) pose;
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

double _avgLeg(ScorpionCrabSpec s) {
  var sum = 0.0;
  for (final l in s.legs) {
    sum += l.total;
  }
  return sum / s.legs.length;
}

/// Claws up and out, open: a threat, a cheer, a spell.
const _up = ClawAngles.deg(70, 45, 25, 80, 0, 60);

/// Reaching forward to pinch.
const _strike = ClawAngles.deg(35, 5, 5, 0, -5, -10);

/// Brought down hard in front (a tailless smash).
const _smash = ClawAngles.deg(40, -20, 5, -35, -5, -45);

/// Held up before the face.
const _guard = ClawAngles.deg(50, 25, 5, 60, -15, 45);

/// Tucked in under (knocked out).
const _tuck = ClawAngles.deg(60, -30, -10, -50, -30, -40);

/// The stride and set of a walking leg.
class ScGait {
  ScGait(this.period, this.stride, this.lift, {this.duty = 0.58});
  final double period, stride, lift, duty;

  /// How fast the ground goes by under the feet (m/s, +Z).
  double get speed => stride / (duty * period);

  /// Where each foot is at [t] (world), stepping on the spot.
  Map<String, LegCommand> feet(ScorpionCrabRig rig, double t) {
    final out = <String, LegCommand>{};
    for (final l in rig.spec.legs) {
      final set = (l.pair + (l.side > 0 ? 0 : 1)) % 2;
      final ph = (t / period + set * 0.5 + l.pair * 0.07) % 1.0;
      double z, y;
      if (ph < duty) {
        z = stride * (0.5 - ph / duty);
        y = 0;
      } else {
        final k = (ph - duty) / (1 - duty);
        z = stride * (-0.5 + _ease(k));
        y = lift * math.sin(math.pi * k);
      }
      out[l.suffix] = LegCommand(rig.restFoot[l.suffix]! + Vector3(0, y, z));
    }
    return out;
  }
}

ScGait scWalkGait(ScorpionCrabSpec s) =>
    ScGait(1.1, 0.26 * _avgLeg(s), math.max(0.12 * s.height, 0.04 * s.u));
ScGait scRunGait(ScorpionCrabSpec s) => ScGait(
  0.6,
  0.4 * _avgLeg(s),
  math.max(0.2 * s.height, 0.06 * s.u),
  duty: 0.52,
);

final scorpionCrabMoves = <ScMove>[
  ScMove('idle', 'Idle (loop)', 3.0, group: 'field', (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 3.0;
    return ScPose(
      offset: Vector3(0, 0.01 * s.u * math.sin(w), 0),
      backPitch: 0.03 * math.sin(w + 0.6),
      tailCurl: 0.06 * math.sin(w),
      tailYaw: 0.12 * math.sin(w * 0.5 * 2),
      clawL: _up,
      clawWeight: 0.06 + 0.06 * math.sin(w),
      openL: 0.15 + 0.15 * math.sin(w * 2),
      openR: 0.15 + 0.15 * math.sin(w * 2 + 1.4),
      feelers: 0.1 + 0.08 * math.sin(w * 2),
      feelerWave: 0.12 * math.sin(w * 3),
    );
  }),
  ScMove('battleIdle', 'Battle idle (loop)', 1.6, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.6;
    return ScPose(
      offset: Vector3(0, -0.08 * s.height + 0.012 * s.u * math.sin(w), 0),
      pitch: 0.06 + 0.02 * math.sin(w),
      backPitch: 0.06,
      tailCurl: 0.25 + 0.08 * math.sin(w),
      tailYaw: 0.08 * math.sin(w),
      clawL: _up,
      clawWeight: 0.35 + 0.08 * math.sin(w),
      openL: 0.45 + 0.35 * math.sin(w * 2),
      openR: 0.45 + 0.35 * math.sin(w * 2 + 1.2),
      feelers: 0.3,
      feelerWave: 0.15 * math.sin(w * 2),
    );
  }),
  ScMove('walk', 'Walk (loop)', 1.1, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = scWalkGait(s);
    final w = 2 * math.pi * t / g.period;
    return ScPose(
      offset: Vector3(0, -0.02 * s.height + 0.01 * s.u * math.sin(2 * w), 0),
      roll: 0.02 * math.sin(w),
      backYaw: 0.04 * math.sin(w),
      tailYaw: 0.1 * math.sin(w),
      tailCurl: 0.04 * math.sin(2 * w),
      clawL: _strike,
      clawWeight: 0.12 + 0.05 * math.sin(w),
      openL: 0.1,
      openR: 0.1,
      feelers: 0.15,
      feelerWave: 0.1 * math.sin(2 * w),
      legs: g.feet(rig, t),
    );
  }),
  ScMove('run', 'Run (loop)', 0.6, group: 'field', (rig, t) {
    final s = rig.spec;
    final g = scRunGait(s);
    final w = 2 * math.pi * t / g.period;
    return ScPose(
      offset: Vector3(0, -0.08 * s.height + 0.015 * s.u * math.sin(2 * w), 0),
      pitch: -0.04,
      roll: 0.03 * math.sin(w),
      backYaw: 0.06 * math.sin(w),
      tailYaw: 0.14 * math.sin(w),
      tailCurl: 0.1,
      clawL: _strike,
      clawWeight: 0.3,
      feelers: 0.3,
      legs: g.feet(rig, t),
    );
  }),
  ScMove(
    'attack',
    'Pinch (once)',
    1.2,
    loop: false,
    events: (s) => [(0.55, 'hit', s.claws.isEmpty ? 'mouth' : 'claw_L')],
    (rig, t) {
      final s = rig.spec;
      final up = _bump(t, 0, 0.3, 0.55);
      final lunge = _bump(t, 0.3, 0.55, 1.1);
      final reach = _ramp(t, 0.25, 0.5);
      final open = t < 0.5 ? _ramp(t, 0.05, 0.35) : 1 - _ramp(t, 0.5, 0.58);
      return ScPose(
        offset: Vector3(
          0,
          0.06 * s.height * up,
          -0.06 * s.u * up + 0.28 * s.u * lunge,
        ),
        pitch: 0.18 * up - 0.12 * lunge,
        backPitch: 0.1 * up,
        tailCurl: 0.2 * up,
        clawL: _up.lerp(_strike, reach),
        clawWeight: math.max(up, lunge),
        openL: open,
        openR: open,
        feelers: 0.4 * up,
      );
    },
  ),
  ScMove(
    'sting',
    'Tail strike (once; a crab smashes)',
    1.4,
    loop: false,
    events: (s) => [
      (
        0.6,
        'hit',
        s.tail != null
            ? 'tail_tip'
            : s.claws.isEmpty
            ? 'mouth'
            : 'claw_L',
      ),
    ],
    (rig, t) {
      final s = rig.spec;
      final cock = _bump(t, 0, 0.42, 0.6);
      final hit = _bump(t, 0.45, 0.6, 1.25);
      if (s.tail == null) {
        // Claws up, then brought down hard.
        final raise = _bump(t, 0, 0.42, 0.62);
        return ScPose(
          offset: Vector3(0, 0.05 * s.height * raise, 0.1 * s.u * hit),
          pitch: 0.2 * raise - 0.12 * hit,
          clawL: _up.lerp(_smash, _ramp(t, 0.42, 0.6)),
          clawWeight: math.max(raise, hit),
          openL: 0.2 * raise,
          openR: 0.2 * raise,
          eyeFold: 0.4 * hit,
        );
      }
      return ScPose(
        offset: Vector3(0, -0.04 * s.height * cock, 0.08 * s.u * hit),
        pitch: -0.08 * cock + 0.1 * hit,
        backPitch: 0.12 * cock - 0.05 * hit,
        tailCurl: -0.35 * cock + 0.45 * hit,
        tailStrike: 1.1 * hit,
        clawL: _guard,
        clawWeight: 0.4 * math.max(cock, hit),
        openL: 0.3 * cock,
        openR: 0.3 * cock,
      );
    },
  ),
  ScMove(
    'castMagic',
    'Cast magic (once)',
    1.6,
    loop: false,
    events: (_) => const [(0.8, 'cast', 'core')],
    (rig, t) {
      final s = rig.spec;
      final rise = _bump(t, 0, 0.6, 1.4);
      final jolt = _bump(t, 0.74, 0.8, 0.95);
      return ScPose(
        offset: Vector3(0, 0.08 * s.height * rise, -0.04 * s.u * jolt),
        pitch: 0.22 * rise,
        backPitch: 0.1 * rise,
        tailCurl: 0.3 * rise + 0.15 * jolt,
        tailYaw: 0.1 * math.sin(t * 30) * rise,
        clawL: _up,
        clawWeight: rise,
        openL: rise,
        openR: rise,
        feelers: 0.6 * rise,
      );
    },
  ),
  ScMove('hit', 'Hit (once)', 0.6, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _bump(t, 0, 0.1, 0.6);
    return ScPose(
      offset: Vector3(0, 0.04 * s.height * k, -0.16 * s.u * k),
      pitch: 0.18 * k,
      roll: 0.06 * k,
      backPitch: -0.1 * k,
      tailCurl: -0.25 * k,
      clawL: _guard,
      clawWeight: 0.5 * k,
      openL: 0.8 * k,
      openR: 0.8 * k,
      eyeFold: 0.7 * k,
      feelers: -0.2 * k,
    );
  }),
  ScMove('guard', 'Guard (loop)', 1.4, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 1.4;
    return ScPose(
      offset: Vector3(0, -0.25 * s.height, -0.03 * s.u),
      pitch: 0.12 + 0.02 * math.sin(w),
      backPitch: 0.08,
      tailCurl: 0.35 + 0.04 * math.sin(w),
      clawL: _guard,
      clawWeight: 1,
      openL: 0.05,
      openR: 0.05,
      eyeFold: 1,
      feelers: -0.2,
    );
  }),
  ScMove('dodge', 'Dodge, side skitter (once)', 0.7, loop: false, (rig, t) {
    final s = rig.spec;
    final k = _ramp(t, 0.05, 0.5);
    final hop = _bump(t, 0.05, 0.25, 0.5);
    final legs = <String, LegCommand>{};
    for (final l in s.legs) {
      // Each foot lifts and lands again a little after the body.
      final fk = _ramp(t, 0.08 + 0.02 * l.pair, 0.48 + 0.02 * l.pair);
      final lift = math.sin(math.pi * fk) * 0.3 * s.height;
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]! + Vector3(0.6 * s.u * fk, lift, 0),
      );
    }
    return ScPose(
      offset: Vector3(0.6 * s.u * k, 0.1 * s.height * hop, 0),
      roll: -0.12 * hop,
      backYaw: -0.12 * hop,
      tailYaw: -0.3 * hop,
      clawL: _guard,
      clawWeight: 0.4 * hop,
      eyeFold: 0.5 * hop,
      legs: legs,
    );
  }),
  ScMove('ko', 'Knocked out, flips over (once)', 2.0, loop: false, (rig, t) {
    final s = rig.spec;
    final drop = _ramp(t, 0, 0.45);
    final flip = _ramp(t, 0.5, 1.25);
    final curl = _ramp(t, 0.35, 1.3);
    final legs = <String, LegCommand>{};
    for (final l in s.legs) {
      final rest = rig.restAngles[l.suffix]!;
      // Legs splay flat as it sinks, then curl up as it rolls over.
      final splay = LegAngles(rest.yaw, 0.05, -0.15, -0.35);
      final curled = LegAngles(
        rest.yaw * 0.85,
        -0.15,
        -1.75 - 0.1 * l.pair,
        -2.6,
      );
      legs[l.suffix] = LegCommand(
        rig.restFoot[l.suffix]!,
        angles: rest.lerp(splay, drop).lerp(curled, curl),
        weight: 1,
      );
    }
    // (Sinks toward its belly, then lies on whatever is lowest as it
    // rolls: the bake lifts it out of the ground.)
    return ScPose(
      offset: Vector3(0, -0.9 * s.height * drop - 4 * s.height * flip, 0),
      pitch: 0.1 * drop,
      roll: math.pi * flip,
      backPitch: -0.1 * curl,
      tailCurl: -0.3 * curl,
      clawL: _tuck,
      clawWeight: curl,
      openL: 0.6 * curl,
      openR: 0.6 * curl,
      eyeFold: drop,
      feelers: -0.4 * curl,
      legs: legs,
    );
  }),
  ScMove('victory', 'Victory (loop)', 2.2, (rig, t) {
    final s = rig.spec;
    final w = 2 * math.pi * t / 2.2;
    return ScPose(
      offset: Vector3(0, 0.1 * s.height, -0.04 * s.u),
      pitch: 0.25 + 0.04 * math.sin(w * 2),
      backPitch: 0.12,
      tailCurl: 0.2 + 0.1 * math.sin(w * 2),
      tailYaw: 0.25 * math.sin(w),
      clawL: _up,
      clawR: const ClawAngles.deg(70, 40, 25, 70, 5, 50),
      clawWeight: 0.9 + 0.1 * math.sin(w * 2),
      openL: 0.5 + 0.5 * math.sin(w * 4),
      openR: 0.5 + 0.5 * math.sin(w * 4 + math.pi),
      feelers: 0.5,
      feelerWave: 0.25 * math.sin(w * 4),
    );
  }),
];

ScMove? scorpionCrabMove(String id) {
  for (final m in scorpionCrabMoves) {
    if (m.id == id) return m;
  }
  return null;
}

/// How far a move carries it: (speed along +Z in m/s for a walk or run;
/// else the root's offset [x, z] at its end).
(double?, List<double>?) scorpionCrabRoot(ScorpionCrabSpec s, String id) =>
    switch (id) {
      'walk' => (scWalkGait(s).speed, null),
      'run' => (scRunGait(s).speed, null),
      'dodge' => (null, [0.6 * s.u, 0]),
      _ => (null, null),
    };
