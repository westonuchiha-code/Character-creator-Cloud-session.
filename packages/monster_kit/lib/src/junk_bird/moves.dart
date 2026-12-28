/// The junkyard bird's moves: it hops, it flaps, it pecks and it rakes
/// with its claws. Its death (`ko`) is finished in the builder, where
/// every piece is let go.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../junk/assemble.dart' show JunkMove;
import 'rig.dart';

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
const junkBirdKoSeconds = 7.4;

const _hopSeconds = 1.0, _hopFar = 3.2, _stand = 0.42;

/// Wings half up, neck in an S, ready ([w] goes round once a breath).
BirdPose _ready(double w) => BirdPose()
  ..body.y = 3.7 + 0.06 * math.sin(w)
  ..open = 0.9
  ..lift = 0.42 + 0.07 * math.sin(w - 0.6)
  ..curl = 0.16 + 0.05 * math.sin(w - 1.2)
  ..twist = 0.12
  ..fan = 0.8 + 0.1 * math.sin(w)
  ..neck = 0.95 + 0.04 * math.sin(w)
  ..neck2 = 0.3
  ..head = -0.18 + 0.04 * math.sin(w - 0.8)
  ..jaw = 0.14 + 0.06 * math.sin(w);

BirdPose _flying(double w) {
  // (Down hard, up easier.)
  final beat = math.cos(w + 0.35 * math.sin(w));
  final o = BirdPose()
    ..body.setValues(0, 6.6 - 0.45 * math.cos(w - 0.9), 0)
    ..pitch = 0.2 + 0.05 * math.sin(w)
    ..open = 1
    ..lift = 0.2 + 0.52 * beat
    ..curl = -0.32 * math.cos(w - 1.2)
    ..twist = 0.16 * math.sin(w)
    ..tail = 0.05
    ..fan = 0.7
    ..neck = 0.55
    ..neck2 = 0.1
    ..head = -0.12 - 0.05 * math.sin(w)
    ..jaw = 0.1;
  for (var i = 0; i < 2; i++) {
    final sx = i == 0 ? 1.0 : -1.0;
    o.feet[i].setValues(
      sx * 0.85,
      o.body.y - 2.4 + 0.12 * math.sin(w + sx),
      -2.0,
    );
    o.toes[i] = -1.3;
  }
  return o;
}

BirdPose _hop(double u) {
  // On the ground its feet stay where they are (they slide back as fast
  // as a game moves it on); in the air they swing through to the front.
  const near = _hopFar * _stand;
  final o = BirdPose();
  final double z, y;
  if (u < _stand) {
    z = near / 2 - _hopFar * u;
    y = 0;
    final k = math.sin(math.pi * u / _stand);
    o.body.y = 3.55 - 0.5 * k;
    o.open = 0;
    o.neck = 0.85 - 0.1 * k;
  } else {
    final a = (u - _stand) / (1 - _stand);
    final up = math.sin(math.pi * a);
    z = -near / 2 + near * _ease(a);
    y = 1.05 * up;
    o.body.y = 3.55 + 1.25 * up;
    o.open = 0.85 * _ease(up * 1.3);
    o.neck = 0.85 + 0.12 * up;
    for (var i = 0; i < 2; i++) {
      o.toes[i] = -0.5 * math.sin(math.pi * math.min(1, a * 1.5));
    }
  }
  o
    ..lift = 0.35 + 0.35 * math.sin(_tau * (u - 0.35))
    ..curl = 0.2 * math.cos(_tau * (u - 0.35))
    ..pitch = 0.36 + 0.07 * math.sin(_tau * u)
    ..neck2 = 0.35
    ..head = -0.12
    ..fan = 0.4;
  for (var i = 0; i < 2; i++) {
    o.feet[i].setValues(
      i == 0 ? 0.95 : -0.95,
      birdAnkle + y,
      0.2 + z + (i == 0 ? 0.15 : -0.15),
    );
  }
  return o;
}

BirdPose _peck(double t) {
  final back = _ready(0)
    ..body.setValues(0, 3.6, -0.6)
    ..pitch = 0.68
    ..neck = 1.38
    ..neck2 = 0.9
    ..head = 0.1
    ..open = 1
    ..lift = 0.75
    ..jaw = 0.55;
  final out = _ready(0)
    ..body.setValues(0, 2.95, 0.95)
    ..pitch = -0.12
    ..neck = -0.05
    ..neck2 = -0.35
    ..head = -0.75
    ..open = 0.95
    ..lift = 0.6
    ..curl = 0.3
    ..tail = 0.35
    ..jaw = 0.6;
  final o = _ready(0)
      .mix(back, _ramp(t, 0, 0.42))
      .mix(out, _ramp(t, 0.46, 0.64));
  if (t > 0.6) o.jaw = 0.6 - 0.55 * _ramp(t, 0.6, 0.7);
  return o.mix(_ready(0), _ramp(t, 0.85, 1.5));
}

BirdPose _rake(double t) {
  // It crouches, beats itself up into the air, throws both feet out in
  // front, claws first, and drops back.
  final low = _ready(0)
    ..body.y = 2.9
    ..open = 1
    ..lift = 0.85
    ..neck = 0.7;
  final o = _ready(0).mix(low, _bump(t, 0, 0.35, 0.6));
  final up = _bump(t, 0.35, 0.95, 1.65), rake = _bump(t, 0.55, 0.92, 1.4);
  o
    ..body.y += 2.7 * up
    ..body.z += -0.5 * up
    ..pitch += 0.55 * rake
    ..open = o.open + (1 - o.open) * up
    ..lift = o.lift + up * (0.1 - 0.75 * math.sin(_tau * (t - 0.35) / 0.65))
    ..curl = 0.25 * up * math.cos(_tau * (t - 0.35) / 0.65)
    ..neck2 = 0.3 - 0.2 * rake
    ..head = -0.18 - 0.25 * rake
    ..jaw = 0.14 + 0.45 * rake
    ..fan = 0.8 + 0.2 * up;
  for (var i = 0; i < 2; i++) {
    final sx = i == 0 ? 1.0 : -1.0;
    final late = i == 0 ? 0.0 : 0.09;
    final r = _bump(t, 0.55 + late, 0.92 + late, 1.4);
    o.feet[i] += Vector3(-sx * 0.15 * r, 2.5 * up + 0.2 * r, 2.1 * r);
    o.toes[i] = -0.6 * up * (1 - r) + 1.0 * r;
    if (o.feet[i].y < birdAnkle + 0.5) {
      // (Level again before they are down.)
      o.toes[i] *= _ease((o.feet[i].y - birdAnkle) / 0.5);
    }
  }
  return o;
}

BirdPose _screech(double t) {
  final wind = _bump(t, 0, 0.32, 0.65), cry = _bump(t, 0.36, 0.68, 1.9);
  final shake = cry * math.sin(t * 42);
  return _ready(0)
    ..body.y = 3.7 - 0.45 * wind + 0.12 * cry
    ..pitch = 0.42 - 0.25 * wind + 0.2 * cry
    ..open = 0.9 - 0.45 * wind + 0.1 * cry
    ..lift = 0.42 - 0.25 * wind + 0.35 * cry + 0.015 * shake
    ..curl = 0.16 + 0.12 * cry
    ..fan = 0.8 + 0.2 * cry
    ..neck = 0.95 - 0.3 * wind + 0.25 * cry
    ..neck2 = 0.3 - 0.5 * wind + 0.35 * cry
    ..head = -0.18 - 0.35 * wind + 0.4 * cry + 0.014 * shake
    ..headRoll = 0.03 * shake
    ..jaw = 0.14 + 0.65 * cry;
}

BirdPose _dying(double t) {
  // It rears and beats once as its feathers go; then its legs give way.
  final up = _bump(t, 0, 0.45, 1.5), shake = _bump(t, 0.1, 0.5, 1.7);
  final d = ((t - 1.6) / 0.5).clamp(0.0, 1.0), fall = d * d;
  final limp = _ramp(t, 1.45, 2.2);
  return _ready(0)
    ..body.setValues(0.05 * shake * math.sin(t * 40), 3.7 - 2.35 * fall, 0)
    ..pitch = 0.42 + 0.22 * up - 0.42 * fall
    ..roll = 0.1 * fall
    ..open = 0.9 + 0.1 * up
    ..lift = 0.42 + 0.35 * up - 0.5 * limp
    ..curl = 0.16 - 0.3 * limp
    ..neck = 0.95 + 0.4 * up - 0.85 * limp
    ..neck2 = 0.3 + 0.35 * up - 0.7 * limp
    ..head = -0.18 + 0.5 * up - 0.1 * limp + 0.03 * shake * math.sin(t * 46)
    ..headRoll = 0.3 * limp
    ..jaw = 0.14 + 0.55 * up + 0.2 * limp;
}

/// Down and dazed: sunk on its legs, its wings hanging, its head lolling
/// ([w] goes round once a loop).
BirdPose _dazed(double w) => BirdPose()
  ..body.setValues(0, 2.36 + 0.03 * math.sin(2 * w), 0.1)
  ..pitch = 0
  ..roll = 0.05 * math.sin(w)
  ..open = 0.95
  ..lift = 0.06 + 0.03 * math.sin(2 * w)
  ..curl = -0.08
  ..fan = 0.3
  ..tail = -0.1
  ..neck = -0.06 + 0.02 * math.sin(2 * w)
  ..neck2 = -0.5
  ..neckYaw = 0.12 * math.sin(w)
  ..head = -0.55 + 0.02 * math.sin(2 * w)
  ..headYaw = 0.12 * math.sin(w - 0.6)
  ..headRoll = 0.24 * math.sin(w - 0.4)
  ..jaw = 0.34 + 0.06 * math.sin(2 * w);

BirdPose _stagger(double t) {
  final reeled = _ready(0)
    ..body.setValues(0, 3.7, -0.6)
    ..pitch = 0.78
    ..roll = 0.12
    ..open = 1
    ..lift = 0.85
    ..neck = 1.3
    ..neck2 = 0.8
    ..head = 0.45
    ..headRoll = -0.3
    ..jaw = 0.6;
  final a = _ready(0).mix(reeled, _bump(t, 0, 0.3, 0.8));
  return a.mix(_dazed(0), _ramp(t, 0.42, 1.05));
}

JunkMove _move(
  String id,
  String label,
  double duration,
  BirdPose Function(double t) pose, {
  bool loop = true,
  String group = 'battle',
  List<(double, String, String)> events = const [],
  double? rootSpeed,
  bool falls = false,
}) => JunkMove(
  id,
  label,
  duration,
  (t) => birdFrame(pose(t)),
  loop: loop,
  group: group,
  events: events,
  rootSpeed: rootSpeed,
  falls: falls,
);

final junkBirdMoves = <JunkMove>[
  _move('idle', 'Idle, hunched, wings shut (loop)', 4.8, group: 'field', (t) {
    final w = _tau * t / 4.8;
    // It looks to one side, then snaps round to the other.
    final look =
        _ramp(t, 0.5, 0.75) - 2 * _ramp(t, 2.3, 2.6) + _ramp(t, 4, 4.3);
    return BirdPose()
      ..body.y = 3.65 + 0.05 * math.sin(2 * w)
      ..neck = 0.62 + 0.03 * math.sin(2 * w)
      ..neck2 = 0.05
      ..head = -0.22
      ..headYaw = 0.6 * look
      ..headRoll = 0.12 * look
      ..open = 0.02 + 0.02 * math.sin(2 * w)
      ..fan = 0.2
      ..tail = -0.05 + 0.05 * math.sin(2 * w);
  }),
  _move(
    'battleIdle',
    'Battle idle, wings raised (loop)',
    2.0,
    (t) => _ready(_tau * t / 2.0),
  ),
  _move(
    'walk',
    'Hop (loop)',
    _hopSeconds,
    group: 'field',
    rootSpeed: _hopFar / _hopSeconds,
    (t) => _hop(t / _hopSeconds),
  ),
  _move(
    'fly',
    'Fly, heavy flaps (loop)',
    1.2,
    group: 'field',
    rootSpeed: 7,
    (t) => _flying(_tau * t / 1.2),
  ),
  _move(
    'attack',
    'Beak: pecks (once)',
    1.5,
    _peck,
    loop: false,
    events: const [(0.64, 'hit', 'mouth')],
  ),
  _move(
    'attackClaw',
    'Claws: leaps and rakes (once)',
    1.8,
    _rake,
    loop: false,
    events: const [(0.92, 'hit', 'claw_L'), (1.01, 'hit', 'claw_R')],
  ),
  _move(
    'castMagic',
    'Screech, wings wide (once)',
    2.0,
    _screech,
    loop: false,
    events: const [(0.65, 'cast', 'mouth')],
  ),
  _move('hit', 'Hit (once)', 0.7, loop: false, (t) {
    final k = _bump(t, 0, 0.13, 0.7);
    return _ready(0)
      ..body.setValues(0, 3.7 - 0.2 * k, -0.45 * k)
      ..pitch = 0.42 + 0.3 * k
      ..roll = 0.1 * k
      ..lift = 0.42 + 0.4 * k
      ..neck = 0.95 + 0.3 * k
      ..neck2 = 0.3 + 0.5 * k
      ..head = -0.18 + 0.55 * k
      ..headRoll = -0.3 * k
      ..jaw = 0.14 + 0.45 * k;
  }),
  _move('guard', 'Guard, hunched under its wings (loop)', 1.8, (t) {
    // Low, both wings brought down round it, its head drawn in.
    final b = math.sin(_tau * t / 1.8);
    return BirdPose()
      ..body.setValues(0, 3.0 + 0.04 * b, -0.3)
      ..pitch = 0.3
      ..open = 1
      ..lift = 0.04 + 0.02 * b
      ..curl = -0.22
      ..twist = -0.3
      ..fan = 1
      ..neck = 0.85
      ..neck2 = 0.1
      ..head = -0.72 + 0.02 * b
      ..jaw = 0.05;
  }),
  _move(
    'stagger',
    'Stagger: reels and goes down (once)',
    1.4,
    _stagger,
    loop: false,
    events: const [(0.95, 'land', 'mouth')],
  ),
  _move(
    'staggered',
    'Staggered: down and dazed (loop)',
    2.8,
    (t) => _dazed(_tau * t / 2.8),
  ),
  _move('staggerUp', 'Stagger: gets back up (once)', 1.2, loop: false, (t) {
    final shake = _bump(t, 0.1, 0.4, 0.85) * math.sin(t * 28);
    return _dazed(0).mix(_ready(0), _ramp(t, 0.3, 1.1))
      ..headYaw += 0.2 * shake
      ..headRoll += 0.12 * shake;
  }),
  _move('victory', 'Victory: crows, wings beating (loop)', 2.4, (t) {
    // Drawn up tall, its beak to the sky, two proud beats to a loop.
    final w = _tau * t / 2.4;
    return BirdPose()
      ..body.y = 3.78 + 0.08 * math.sin(2 * w)
      ..pitch = 0.62
      ..open = 1
      ..lift = 0.55 + 0.3 * math.sin(2 * w)
      ..curl = 0.12 + 0.18 * math.sin(2 * w - 1.1)
      ..twist = 0.1
      ..fan = 1
      ..neck = 1.25
      ..neck2 = 0.75
      ..neckYaw = 0.14 * math.sin(w)
      ..head = 0.42 + 0.08 * math.sin(2 * w)
      ..headYaw = 0.16 * math.sin(w)
      ..jaw = 0.45 + 0.2 * math.sin(2 * w);
  }),
  _move(
    'ko',
    'Death: falls apart (once)',
    junkBirdKoSeconds,
    _dying,
    loop: false,
    falls: true,
    events: const [(0.55, 'break', 'back'), (2.1, 'land', 'core')],
  ),
];

JunkMove? junkBirdMove(String id) {
  for (final m in junkBirdMoves) {
    if (m.id == id) return m;
  }
  return null;
}
