/// The junkyard ape's moves: made from its rig, not keyed by hand. It
/// stands on its knuckles; its fists and feet stay where a pose puts
/// them while the body moves over them. Its death (`ko`) is finished in
/// the builder, where every plate is let go and dropped to the ground.
library;

import 'dart:math' as math;

import 'rig.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class ApeMove {
  const ApeMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.rootOffset,
  });
  final String id, label;
  final double duration;
  final bool loop;

  /// 'field' (walking about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point).
  final List<(double, String, String)> events;

  /// Where it ends up from where it began ([x, z] metres), if it moves.
  final List<double>? rootOffset;
  final ApePose Function(double t) pose;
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

const _tau = math.pi * 2;

/// How far its death's collapse has gone at [t] (0 standing, 1 down).
double junkApeFall(double t) => _ramp(t, 0.7, 2.3);

/// How long its death is.
const junkApeKoSeconds = 3.8;

final junkApeMoves = <ApeMove>[
  ApeMove('idle', 'Idle (loop)', 3.2, group: 'field', (t) {
    final w = _tau * t / 3.2, b = math.sin(w);
    return ApePose()
      ..body.setValues(0.05 * math.sin(w + 0.8), 0.07 * b, 0)
      ..bodyPitch = 0.015 * b
      ..chestPitch = -0.03 * b
      ..headPitch = 0.04 * math.sin(w - 0.6)
      ..headYaw = 0.1 * math.sin(w + 1)
      ..jaw = 0.05 + 0.04 * b;
  }),
  ApeMove('battleIdle', 'Battle idle (loop)', 2.0, (t) {
    final w = _tau * t / 2.0, b = math.sin(w);
    return ApePose()
      ..body.setValues(0.12 * b, 0.1 * math.sin(2 * w), 0.2)
      ..bodyPitch = 0.05
      ..bodyRoll = -0.03 * b
      ..chestPitch = -0.04 * math.sin(2 * w)
      ..headPitch = 0.05
      ..headYaw = 0.08 * b
      ..jaw = 0.1 + 0.06 * math.sin(2 * w)
      // (Shifting its weight from fist to fist.)
      ..fistL.setValues(0, 0.3 * math.max(0, b), 0)
      ..fistR.setValues(0, 0.3 * math.max(0, -b), 0);
  }),
  ApeMove('idleWeak', 'Low on health idle (loop)', 3.6, (t) {
    final w = _tau * t / 3.6, b = math.sin(w);
    // (A shudder runs through it once a breath.)
    final shake = _bump(t, 2.5, 2.75, 3.1) * math.sin(t * 44);
    return ApePose()
      ..body.setValues(0.25 + 0.04 * shake, -0.5 + 0.06 * b, 0.25)
      ..bodyPitch = 0.2 + 0.03 * b
      ..bodyRoll = -0.1
      ..chestPitch = 0.1 + 0.02 * b
      ..chestRoll = -0.05 + 0.02 * shake
      ..headPitch = 0.45 + 0.06 * math.sin(w - 0.5)
      ..headRoll = 0.14
      ..headYaw = -0.1
      ..jaw = 0.32 + 0.1 * b
      // (Leaning on its left fist, the right arm hanging back.)
      ..fistL.setValues(-0.3, 0, 0.3)
      ..fistR.setValues(-0.4, 0, -1.3)
      ..fistYawR = -0.3;
  }),
  ApeMove('idleBuffed', 'Buffed up idle (loop)', 1.8, (t) {
    final w = _tau * t / 1.8, b = math.sin(w), q = math.sin(2 * w);
    return ApePose()
      ..body.setValues(0, 0.55 + 0.08 * q, -0.35)
      ..bodyPitch = -0.28
      ..chestPitch = -0.12 + 0.03 * q
      ..chestYaw = 0.07 * b
      ..headPitch = 0.3
      ..headYaw = -0.05 * b
      ..jaw = 0.25 + 0.15 * q
      // (Reared up, its fists off the ground and pumping.)
      ..fistL.setValues(0.8, 2.3 + 0.3 * q, -1.5)
      ..fistR.setValues(-0.8, 2.3 - 0.3 * q, -1.5)
      ..fistPitchL = -0.6
      ..fistPitchR = -0.6;
  }),
  ApeMove(
    'attack',
    'Double fist slam (once)',
    1.8,
    loop: false,
    events: [(0.8, 'hit', 'fist_L')],
    (t) {
      final up = _bump(t, 0, 0.55, 0.8);
      final down = _bump(t, 0.62, 0.8, 1.7);
      final shake = _bump(t, 0.8, 0.86, 1.2) * math.sin(t * 50);
      return ApePose()
        ..body.setValues(0, 0.9 * up - 0.35 * down, -0.5 * up + 0.6 * down)
        ..bodyPitch = -0.4 * up + 0.25 * down
        ..chestPitch = -0.15 * up + 0.1 * down
        ..headPitch = 0.3 * up - 0.1 * down
        ..jaw = 0.5 * up + 0.2 * down
        ..fistL.setValues(
          -0.4 * up - 1.0 * down,
          6.2 * up + 0.03 * shake,
          -0.6 * up + 1.5 * down,
        )
        ..fistR.setValues(
          0.4 * up + 1.0 * down,
          6.2 * up + 0.03 * shake,
          -0.6 * up + 1.5 * down,
        )
        ..fistPitchL = -1.2 * up
        ..fistPitchR = -1.2 * up;
    },
  ),
  ApeMove(
    'attackSwipe',
    'Backhand swipe (once)',
    1.4,
    loop: false,
    events: [(0.62, 'hit', 'fist_R')],
    (t) {
      final wind = _bump(t, 0, 0.42, 0.62);
      final swing = _ramp(t, 0.45, 0.72);
      final back = _ramp(t, 0.85, 1.4);
      final go = swing * (1 - back);
      return ApePose()
        ..body.setValues(-0.3 * wind + 0.5 * go, 0.1 * wind, 0.4 * go)
        ..bodyYaw = -0.2 * wind + 0.3 * go
        ..chestYaw = -0.35 * wind + 0.45 * go
        ..chestRoll = 0.1 * go
        ..headYaw = 0.25 * wind - 0.2 * go
        ..jaw = 0.3 * go
        // (Its right arm: drawn back and out, then across the front.)
        ..fistR.setValues(
          -1.8 * wind + 3.2 * go,
          2.2 * wind + 1.4 * go,
          -1.6 * wind + 0.9 * go,
        )
        ..fistYawR = -0.5 * wind + 0.9 * go
        ..fistPitchR = -0.3 * math.max(wind, go);
    },
  ),
  ApeMove(
    'attackBite',
    'Lunging bite (once)',
    1.2,
    loop: false,
    events: [(0.5, 'hit', 'mouth')],
    (t) {
      final back = _bump(t, 0, 0.25, 0.42);
      final lunge = _bump(t, 0.3, 0.5, 1.15);
      final open = t < 0.47 ? _ramp(t, 0.05, 0.4) : 1 - _ramp(t, 0.47, 0.54);
      return ApePose()
        ..body.setValues(0, -0.15 * lunge, -0.3 * back + 1.3 * lunge)
        ..bodyPitch = -0.08 * back + 0.16 * lunge
        ..chestPitch = 0.1 * lunge
        ..headPitch = -0.3 * back - 0.25 * lunge + 0.3 * (1 - open) * lunge
        ..jaw = 0.75 * open;
    },
  ),
  ApeMove('hit', 'Hit (once)', 0.6, loop: false, (t) {
    final k = _bump(t, 0, 0.12, 0.6);
    return ApePose()
      ..body.setValues(0, 0.05 * k, -0.4 * k)
      ..bodyPitch = -0.14 * k
      ..chestRoll = 0.09 * k
      ..chestPitch = -0.08 * k
      ..headPitch = -0.3 * k
      ..headRoll = -0.12 * k
      ..jaw = 0.3 * k;
  }),
  ApeMove(
    'knockback',
    'Knocked back (once)',
    1.2,
    loop: false,
    rootOffset: [0, -2.5],
    (t) {
      final slide = _ramp(t, 0, 0.55);
      final rock = _bump(t, 0, 0.18, 0.9);
      // (Its fists drag: left where they were for a moment as it goes.)
      final drag = _bump(t, 0, 0.16, 0.6);
      return ApePose()
        ..root.setValues(0, 0, -2.5 * slide)
        ..body.setValues(0, 0.15 * rock, -0.5 * rock)
        ..bodyPitch = -0.3 * rock
        ..chestPitch = -0.12 * rock
        ..headPitch = 0.35 * rock
        ..jaw = 0.4 * rock
        ..fistL.setValues(0.2 * drag, 0, 0.9 * drag)
        ..fistR.setValues(-0.2 * drag, 0, 0.9 * drag)
        ..footL.setValues(0, 0, 0.3 * drag)
        ..footR.setValues(0, 0, 0.3 * drag);
    },
  ),
  ApeMove(
    'ko',
    'Death: falls apart (once)',
    junkApeKoSeconds,
    loop: false,
    events: [(0.7, 'break', 'core'), (2.3, 'land', 'core')],
    (t) {
      final shake = _bump(t, 0, 0.3, 0.75) * math.sin(t * 46);
      final fall = junkApeFall(t);
      return ApePose()
        ..body.setValues(0.06 * shake, -1.9 * fall, 0.5 * fall)
        ..bodyPitch = 0.35 * fall + 0.02 * shake
        ..bodyRoll = 0.12 * fall
        ..chestPitch = 0.12 * fall
        ..chestRoll = 0.03 * shake
        ..headPitch = 0.6 * fall
        ..headRoll = 0.25 * fall
        ..jaw = 0.2 + 0.5 * fall
        ..fistL.setValues(1.3 * fall, 0, -0.6 * fall)
        ..fistR.setValues(-1.3 * fall, 0, -0.2 * fall)
        ..fistYawL = 0.5 * fall
        ..fistYawR = -0.4 * fall
        ..footL.setValues(0.6 * fall, 0, 0.3 * fall)
        ..footR.setValues(-0.6 * fall, 0, 0.5 * fall);
    },
  ),
];

ApeMove? junkApeMove(String id) {
  for (final m in junkApeMoves) {
    if (m.id == id) return m;
  }
  return null;
}
