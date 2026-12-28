/// The junkyard dog's moves: made from its rig, not keyed by hand. Its
/// paws stay where a pose puts them while the body moves over them. Its
/// death (`ko`) is finished in the builder, where every part is let go,
/// falls, bounces, rolls and comes to rest.
library;

import 'dart:math' as math;

import 'rig.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class DogMove {
  const DogMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.rootOffset,
    this.rootSpeed,
  });
  final String id, label;
  final double duration;
  final bool loop;

  /// 'field' (getting about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point).
  final List<(double, String, String)> events;

  /// Where it ends up from where it began ([x, z] metres), if it moves.
  final List<double>? rootOffset;

  /// Metres a second a game moves it forward while this plays (it walks
  /// on the spot).
  final double? rootSpeed;
  final DogPose Function(double t) pose;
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

/// How long its death is.
const junkDogKoSeconds = 5.0;

/// One leg of a gait at [u] (0 to 1 round a stride): planted and sliding
/// back for [duty] of it, then lifted and swung forward, the paw folding
/// under.
void _step(
  DogPaw paw,
  double u,
  double stride,
  double lift,
  double duty, [
  double fold = 0.9,
]) {
  final x = u - u.floorToDouble();
  if (x < duty) {
    paw.set(0, 0, stride / 2 - stride * x / duty);
    return;
  }
  final k = (x - duty) / (1 - duty);
  final up = math.sin(math.pi * k);
  paw.set(
    0,
    lift * up,
    -stride / 2 + stride * _ease(k),
    fold * math.sin(math.pi * math.min(1, k * 1.15)),
  );
}

const _walkStride = 0.42, _walkSeconds = 0.96, _walkDuty = 0.62;
const _runStride = 0.62, _runSeconds = 0.52, _runDuty = 0.36;

/// Head low, hackles up: how it stands in a fight.
DogPose _ready(double w) {
  final b = math.sin(w), q = math.sin(2 * w);
  return DogPose()
    ..body.setValues(0.012 * b, -0.05 + 0.01 * q, -0.03)
    ..bodyPitch = 0.05
    ..chestPitch = 0.03 + 0.01 * q
    ..neckPitch = 0.42 + 0.03 * q
    ..headPitch = -0.3
    ..headYaw = 0.05 * b
    ..jaw = 0.12 + 0.06 * q
    ..ears = 0.55
    ..tailUp = -0.25
    ..tailWag = 0.12 * b
    ..frontL.set(0.03, 0, 0.04)
    ..frontR.set(-0.03, 0, 0.04)
    ..backL.set(0.03, 0, -0.05)
    ..backR.set(-0.03, 0, -0.05);
}

/// Low at the back, head high: how it howls.
DogPose _low() => DogPose()
  ..body.setValues(0, -0.2, -0.03)
  ..bodyPitch = -0.38
  ..chestPitch = 0.1
  ..neckPitch = 0.1
  ..headPitch = 0.4
  ..tailUp = 0
  ..frontL.set(0, 0, -0.1)
  ..frontR.set(0, 0, -0.1)
  ..backL.set(0.05, 0, 0.06)
  ..backR.set(-0.05, 0, 0.06);

final junkDogMoves = <DogMove>[
  DogMove('idle', 'Idle, panting (loop)', 2.4, group: 'field', (t) {
    final w = _tau * t / 2.4;
    final pant = math.sin(6 * w);
    return DogPose()
      ..body.setValues(0.008 * math.sin(w), 0.006 * math.sin(2 * w), 0)
      ..chestPitch = -0.012 * math.sin(2 * w)
      ..neckPitch = 0.03 * math.sin(2 * w + 0.6)
      ..neckYaw = 0.1 * math.sin(w)
      ..headYaw = 0.16 * math.sin(w + 0.4)
      ..headRoll = 0.08 * math.sin(w + 1.4)
      ..jaw = 0.2 + 0.05 * pant
      ..ears = 0.08 + 0.08 * math.sin(w)
      ..tailUp = 0.12
      ..tailWag = 0.45 * math.sin(3 * w);
  }),
  DogMove(
    'battleIdle',
    'Battle idle, growling (loop)',
    1.6,
    (t) => _ready(_tau * t / 1.6),
  ),
  DogMove('idleWeak', 'Low on health idle (loop)', 3.0, (t) {
    final w = _tau * t / 3.0, b = math.sin(w);
    final shake = _bump(t, 2.0, 2.2, 2.6) * math.sin(t * 46);
    return DogPose()
      ..body.setValues(-0.03 + 0.006 * shake, -0.12 + 0.012 * b, 0.02)
      ..bodyPitch = 0.1
      ..bodyRoll = 0.05 + 0.01 * shake
      ..chestPitch = 0.05 + 0.015 * b
      ..neckPitch = 0.55 + 0.05 * b
      ..headPitch = 0
      ..headRoll = 0.12
      ..jaw = 0.2 + 0.05 * b
      ..ears = 0.9
      ..tailUp = -0.75
      // (Its left front paw held up off the ground.)
      ..frontL.set(0, 0.1 + 0.01 * b, 0.04, 0.55)
      ..frontR.set(-0.02, 0, 0.02);
  }),
  DogMove(
    'walk',
    'Walk (loop)',
    _walkSeconds,
    group: 'field',
    rootSpeed: _walkStride / (_walkDuty * _walkSeconds),
    (t) {
      final u = t / _walkSeconds, w = _tau * u;
      final p = DogPose()
        ..body.setValues(0.012 * math.sin(w), 0.012 * math.cos(2 * w), 0)
        ..bodyRoll = 0.035 * math.sin(w)
        ..bodyYaw = 0.05 * math.sin(w)
        ..chestYaw = -0.08 * math.sin(w)
        ..chestRoll = -0.04 * math.sin(w)
        ..neckPitch = 0.12 + 0.05 * math.cos(2 * w)
        ..headPitch = -0.08 - 0.04 * math.cos(2 * w)
        ..headYaw = 0.05 * math.sin(w)
        ..jaw = 0.14
        ..tailUp = 0.08
        ..tailWag = 0.3 * math.sin(w + 0.6);
      // (Back, front, back, front: one side and then the other.)
      _step(p.backL, u, _walkStride, 0.09, _walkDuty);
      _step(p.frontL, u - 0.22, _walkStride, 0.1, _walkDuty);
      _step(p.backR, u - 0.5, _walkStride, 0.09, _walkDuty);
      _step(p.frontR, u - 0.72, _walkStride, 0.1, _walkDuty);
      return p;
    },
  ),
  DogMove(
    'run',
    'Run, a gallop (loop)',
    _runSeconds,
    group: 'field',
    rootSpeed: _runStride / (_runDuty * _runSeconds),
    (t) {
      final u = t / _runSeconds, w = _tau * u;
      // (Back paws push, it flies, front paws land and it folds up.)
      final rock = math.sin(w - 0.4);
      final p = DogPose()
        ..body.setValues(0, -0.03 + 0.05 * math.sin(w + 0.9), 0)
        ..bodyPitch = -0.1 * rock
        ..chestPitch = 0.16 * math.sin(w - 1.2)
        ..neckPitch = 0.35 + 0.1 * rock
        ..headPitch = -0.35 + 0.04 * rock
        ..jaw = 0.28
        ..ears = 0.75
        ..tailUp = -0.15 + 0.2 * rock;
      _step(p.backL, u, _runStride, 0.13, _runDuty, 1.1);
      _step(p.backR, u - 0.1, _runStride, 0.13, _runDuty, 1.1);
      _step(p.frontL, u - 0.46, _runStride, 0.15, _runDuty, 1.2);
      _step(p.frontR, u - 0.58, _runStride, 0.15, _runDuty, 1.2);
      // (Its back legs swing up outside its ribs.)
      p.backL.at.x = 0.035;
      p.backR.at.x = -0.035;
      return p;
    },
  ),
  DogMove(
    'attack',
    'Bite (once)',
    1.1,
    loop: false,
    events: [(0.46, 'hit', 'mouth')],
    (t) {
      final back = _bump(t, 0, 0.22, 0.4);
      final lunge = _bump(t, 0.26, 0.46, 1.05);
      final hop = _bump(t, 0.26, 0.36, 0.47) + _bump(t, 0.74, 0.86, 1.0);
      final open = t < 0.4 ? _ramp(t, 0.06, 0.34) : 1 - _ramp(t, 0.42, 0.47);
      // (It bites down and shakes what it caught.)
      final shake = _bump(t, 0.47, 0.56, 0.82) * math.sin((t - 0.47) * 38);
      final p = DogPose()
        ..body.setValues(0, -0.08 * back - 0.03 * lunge, -0.14 * back)
        ..bodyPitch = 0.05 * back - 0.06 * lunge
        ..chestPitch = 0.05 * back
        ..neckPitch = -0.15 * back + 0.5 * lunge
        ..headPitch = -0.15 * back - 0.4 * lunge
        ..headYaw = 0.3 * shake
        ..neckYaw = 0.18 * shake
        ..headRoll = 0.2 * shake
        ..jaw = 0.68 * open
        ..ears = 0.8 * math.max(back, lunge)
        ..tailUp = 0.2 * lunge
        ..backL.set(0, 0, 0)
        ..backR.set(0, 0, 0);
      p.body.z += 0.26 * lunge;
      p.frontL.set(0, 0.1 * hop, 0.3 * lunge, 0.5 * hop);
      p.frontR.set(0, 0.08 * hop, 0.24 * lunge, 0.5 * hop);
      return p;
    },
  ),
  DogMove(
    'attackPounce',
    'Pounce: leaps on its foe and springs back (once)',
    1.7,
    loop: false,
    events: [(0.42, 'jump', 'feet'), (0.8, 'hit', 'claw_L')],
    (t) {
      // Crouch, leap 1.3 m forward, land front paws first, hop back.
      final crouch = _bump(t, 0, 0.3, 0.46);
      final s = ((t - 0.4) / 0.44).clamp(0.0, 1.0), air = 4 * s * (1 - s);
      final land = _bump(t, 0.76, 0.88, 1.12);
      final hop = _bump(t, 1.08, 1.27, 1.5);
      final fwd = _ramp(t, 0.36, 0.84) * (1 - _ramp(t, 1.06, 1.52));
      final fly = _ramp(t, 0.38, 0.52) * (1 - _ramp(t, 0.68, 0.82));
      return DogPose()
        ..root.setValues(0, 0.5 * air + 0.12 * hop, 1.3 * fwd)
        ..body.setValues(
          0,
          -0.2 * crouch - 0.12 * land,
          -0.1 * crouch + 0.08 * land,
        )
        ..bodyPitch = 0.1 * crouch - 0.38 * fly + 0.16 * land + 0.08 * hop
        ..chestPitch = 0.06 * crouch - 0.05 * fly
        ..neckPitch = 0.35 * crouch + 0.3 * fly + 0.3 * land
        ..headPitch = -0.35 * crouch - 0.05 * fly - 0.1 * land
        ..jaw = 0.15 * crouch + 0.6 * fly + 0.3 * land
        ..ears = math.max(crouch, math.max(air, hop)) * 0.9
        ..tailUp = 0.3 * crouch - 0.3 * fly + 0.4 * land
        ..frontL.set(0.02, 0.36 * fly, 0.4 * fly + 0.05 * land, -0.5 * fly)
        ..frontR.set(-0.02, 0.3 * fly, 0.32 * fly + 0.02 * land, -0.4 * fly)
        ..backL.set(0, 0.03 * fly + 0.04 * hop, -0.28 * fly, 1.0 * fly)
        ..backR.set(0, 0.03 * fly + 0.04 * hop, -0.32 * fly, 1.0 * fly);
    },
  ),
  DogMove(
    'castMagic',
    'Bark (once)',
    1.3,
    loop: false,
    events: [(0.34, 'cast', 'mouth'), (0.74, 'roar', 'mouth')],
    (t) {
      final a = _bump(t, 0.22, 0.34, 0.56), b = _bump(t, 0.6, 0.74, 1.15);
      final wind = _bump(t, 0, 0.18, 0.32) + _bump(t, 0.48, 0.6, 0.7);
      final bark = a + 1.15 * b;
      return DogPose()
        ..body.setValues(0, -0.05 * wind + 0.03 * bark, -0.05 * wind)
        ..bodyPitch = 0.03 * wind - 0.07 * bark
        ..chestPitch = 0.04 * wind - 0.04 * bark
        ..neckPitch = 0.12 * wind + 0.12 * bark
        ..headPitch = 0.2 * wind - 0.42 * bark
        ..jaw = 0.05 + 0.6 * bark
        ..ears = 0.2 * wind
        ..tailUp = 0.3 * bark
        ..frontL.set(0, 0.03 * a, 0, 0.2 * a)
        ..frontR.set(0, 0.03 * b, 0, 0.2 * b);
    },
  ),
  DogMove('hit', 'Hit (once)', 0.55, loop: false, (t) {
    final k = _bump(t, 0, 0.1, 0.55);
    return DogPose()
      ..body.setValues(-0.03 * k, -0.06 * k, -0.12 * k)
      ..bodyRoll = -0.06 * k
      ..bodyPitch = -0.05 * k
      ..chestYaw = 0.12 * k
      ..neckPitch = -0.12 * k
      ..neckYaw = 0.35 * k
      ..headRoll = -0.3 * k
      ..headPitch = 0.25 * k
      ..jaw = 0.4 * k
      ..ears = k
      ..tailUp = -0.5 * k;
  }),
  DogMove(
    'knockback',
    'Knocked back (once)',
    1.0,
    loop: false,
    rootOffset: [0, -0.9],
    (t) {
      final slide = _ramp(t, 0, 0.45);
      final rock = _bump(t, 0, 0.16, 0.8);
      return DogPose()
        ..root.setValues(0, 0, -0.9 * slide)
        ..body.setValues(0, -0.1 * rock, -0.06 * rock)
        ..bodyPitch = -0.08 * rock
        ..neckPitch = 0.4 * rock
        ..headPitch = 0.1 * rock
        ..jaw = 0.3 * rock
        ..ears = rock
        ..tailUp = -0.4 * rock
        // (Its front paws brace, thrown out ahead of it.)
        ..frontL.set(0.03 * rock, 0, 0.14 * rock)
        ..frontR.set(-0.03 * rock, 0, 0.14 * rock);
    },
  ),
  DogMove('guard', 'Guard: hunkered down (loop)', 1.6, (t) {
    // Low to the ground, its head tucked behind its crown and collar.
    final w = _tau * t / 1.6, b = math.sin(w);
    return DogPose()
      ..body.setValues(0, -0.22 + 0.008 * b, -0.08)
      ..bodyPitch = 0.04
      ..chestPitch = 0.04
      ..neckPitch = 0.25 + 0.02 * b
      ..headPitch = 0.3
      ..jaw = 0.02
      ..ears = 1
      ..tailUp = -0.6
      ..frontL.set(0.05, 0, 0.1)
      ..frontR.set(-0.05, 0, 0.1)
      ..backL.set(0.05, 0, 0)
      ..backR.set(-0.05, 0, 0);
  }),
  DogMove('victory', 'Victory: howls (loop)', 2.8, (t) {
    final w = _tau * t / 2.8;
    final howl = 0.5 - 0.5 * math.cos(w);
    final p = _low()
      ..neckPitch = 0.05 - 0.3 * howl
      ..headPitch = 0.42 - 0.75 * howl
      ..jaw = 0.08 + 0.5 * howl
      ..ears = 0.6 * howl
      ..tailWag = 0.5 * math.sin(4 * w);
    p.headYaw = 0.06 * math.sin(7 * w) * howl;
    return p;
  }),
  DogMove(
    'ko',
    'Death: falls apart (once)',
    junkDogKoSeconds,
    loop: false,
    events: [(0.45, 'break', 'core'), (1.5, 'land', 'core')],
    (t) {
      final shake = _bump(t, 0, 0.35, 1.3) * math.sin(t * 52);
      // (The front goes first, then the back.)
      final front = _ramp(t, 0.85, 1.45), back = _ramp(t, 1.5, 2.05);
      return DogPose()
        ..body.setValues(
          0.008 * shake,
          -0.42 * back - 0.02 * front,
          0.05 * front,
        )
        ..bodyPitch = 0.42 * front * (1 - 0.85 * back) + 0.01 * shake
        ..bodyRoll = 0.02 * shake + 0.12 * back
        ..chestPitch = 0.12 * front
        ..chestRoll = 0.02 * shake
        ..neckPitch = 0.2 * _ramp(t, 0.2, 0.7) + 0.5 * front
        ..headPitch = 0.15 * front
        ..headRoll = 0.05 * shake + 0.25 * _ramp(t, 0.3, 0.9)
        ..jaw = 0.35 * _ramp(t, 0.05, 0.3)
        ..ears = _ramp(t, 0, 0.3)
        ..tailUp = -0.7 * _ramp(t, 0, 0.4)
        ..frontL.set(0.16 * front, 0, 0.18 * front)
        ..frontR.set(-0.18 * front, 0, 0.1 * front)
        ..backL.set(0.12 * back, 0, 0.1 * back)
        ..backR.set(-0.12 * back, 0, -0.04 * back);
    },
  ),
];

DogMove? junkDogMove(String id) {
  for (final m in junkDogMoves) {
    if (m.id == id) return m;
  }
  return null;
}
