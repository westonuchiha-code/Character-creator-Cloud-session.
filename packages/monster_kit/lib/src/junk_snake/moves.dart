/// The junkyard snake's moves: made from its curve, not keyed by hand.
/// Lying or fighting, its body keeps its place on the ground and only the
/// raised front (or the tail) moves; walking, it slithers along its own
/// track. Its death (`ko`) is finished in the builder, where every piece
/// is let go.
library;

import 'dart:math' as math;

import 'rig.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class SnakeMove {
  const SnakeMove(
    this.id,
    this.label,
    this.duration,
    this.pose, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.rootSpeed,
  });
  final String id, label;
  final double duration;
  final bool loop;

  /// 'field' (moving about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point).
  final List<(double, String, String)> events;

  /// Metres a second a game moves it forward while this plays (it
  /// slithers on the spot).
  final double? rootSpeed;
  final SnakePose Function(double t) pose;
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

const _walkWind = 0.95, _walkWave = 10.5, _walkSeconds = 2.4;

/// How long its death is.
const junkSnakeKoSeconds = 7.4;

/// Raised and ready, swaying ([w] goes round once a sway).
SnakePose _ready(double w) => SnakePose()
  ..tailUp = 0.9
  ..sway = 0.2 * math.sin(w)
  ..rise = 1.45 + 0.03 * math.sin(2 * w)
  ..crook = 0.35
  ..headYaw = -0.08 * math.sin(w)
  ..headPitch = -0.08 + 0.03 * math.sin(2 * w)
  ..jaw = 0.12 + 0.05 * math.sin(2 * w);

/// Down and dazed: its neck slumped along the ground, its hood limp, its
/// head lolling ([w] goes round once a loop).
SnakePose _dazed(double w) => SnakePose()
  ..tailUp = 0.12
  ..rise = 0.2 + 0.01 * math.sin(2 * w)
  ..crook = -0.28
  ..sway = 0.04 * math.sin(w)
  ..neckYaw = 0.3
  ..fold = 0.9
  ..headYaw = -0.12 + 0.1 * math.sin(w - 0.8)
  ..headPitch = -0.04 + 0.04 * math.sin(2 * w)
  ..headRoll = 0.22 * math.sin(w - 0.5)
  ..jaw = 0.18 + 0.05 * math.sin(2 * w);

final junkSnakeMoves = <SnakeMove>[
  SnakeMove('idle', 'Idle, swaying (loop)', 4.0, group: 'field', (t) {
    final w = _tau * t / 4.0;
    return SnakePose()
      ..rise = 1.2 + 0.03 * math.sin(w)
      ..crook = 0.1
      ..sway = 0.14 * math.sin(w)
      ..headYaw = 0.22 * math.sin(w - 0.7)
      ..headPitch = -0.1
      ..fold = 0.75
      ..rattle = 0.12 * math.sin(w)
      ..jaw = 0.05 + 0.03 * math.sin(w);
  }),
  SnakeMove(
    'battleIdle',
    'Battle idle, hood spread (loop)',
    2.4,
    (t) => _ready(_tau * t / 2.4)..rattle = 0.16 * math.sin(_tau * t * 5),
  ),
  SnakeMove(
    'walk',
    'Slither (loop)',
    _walkSeconds,
    group: 'field',
    rootSpeed: _walkWave / _walkSeconds * snakeHeadway(_walkWind),
    (t) {
      final u = t / _walkSeconds;
      return SnakePose()
        ..wind = _walkWind
        ..wave = _walkWave
        ..along = _walkWave * u
        ..rise = 0.95
        ..crook = -0.05
        ..fold = 0.9
        ..sway = 0.1 * math.sin(_tau * u)
        ..headPitch = -0.08
        ..headYaw = -0.06 * math.sin(_tau * u);
    },
  ),
  SnakeMove(
    'attack',
    'Bite: strikes (once)',
    1.5,
    loop: false,
    events: [(0.62, 'hit', 'mouth')],
    (t) {
      // It draws back into an S, then the whole neck shoots out flat.
      final back = SnakePose()
        ..tailUp = 1.1
        ..rise = 2.25
        ..crook = -0.35
        ..headPitch = 0.1
        ..jaw = 0.5;
      final out = SnakePose()
        ..tailUp = 0.7
        ..rise = 0.42
        ..crook = -0.1
        ..headPitch = -0.05
        ..fold = 0.5
        ..jaw = 0.9;
      final a = _ready(0).mix(back, _ramp(t, 0, 0.42));
      final b = a.mix(out, _ramp(t, 0.46, 0.62));
      if (t > 0.6) b.jaw = 0.9 - 0.85 * _ramp(t, 0.6, 0.68);
      return b.mix(_ready(0), _ramp(t, 0.8, 1.5));
    },
  ),
  SnakeMove(
    'attackTail',
    'Tail sweep, round its right side (once)',
    1.8,
    loop: false,
    events: [(0.85, 'hit', 'tail')],
    (t) {
      final wind = _bump(t, 0, 0.45, 0.8), go = _bump(t, 0.5, 0.9, 1.8);
      return _ready(0)
        ..wind = 1.3 - 0.95 * go
        ..sweep = 0.5 * wind - 4.8 * go
        ..rise = 1.45 - 0.25 * go
        ..neckYaw = -0.2 * wind + 0.35 * go
        ..headYaw = 0.1 * wind - 0.3 * go
        ..jaw = 0.12 + 0.35 * go;
    },
  ),
  SnakeMove(
    'castMagic',
    'Hiss, hood wide (once)',
    1.9,
    loop: false,
    events: [(0.6, 'cast', 'mouth')],
    (t) {
      final wind = _bump(t, 0, 0.3, 0.6), hiss = _bump(t, 0.35, 0.65, 1.85);
      final shake = hiss * math.sin(t * 44);
      return _ready(0)
        ..rise = 1.45 - 0.2 * wind + 0.12 * hiss
        ..crook = 0.35 - 0.3 * wind + 0.05 * hiss
        ..fold = 0.5 * wind * (1 - hiss)
        ..headPitch = -0.08 - 0.2 * wind + 0.18 * hiss + 0.012 * shake
        ..headRoll = 0.025 * shake
        ..rattle = 0.25 * hiss * math.sin(t * 34)
        ..jaw = 0.12 + 0.85 * hiss;
    },
  ),
  SnakeMove('hit', 'Hit (once)', 0.7, loop: false, (t) {
    final k = _bump(t, 0, 0.13, 0.7);
    return _ready(0)
      ..rise = 1.45 + 0.4 * k
      ..crook = 0.35 + 0.5 * k
      ..neckYaw = 0.22 * k
      ..headPitch = -0.08 + 0.5 * k
      ..headRoll = -0.3 * k
      ..jaw = 0.12 + 0.45 * k;
  }),
  SnakeMove('guard', 'Guard, head tucked down, hood wide (loop)', 1.8, (t) {
    // Its hood wide, its head tucked down against it.
    final b = math.sin(_tau * t / 1.8);
    return SnakePose()
      ..tailUp = 0.9
      ..rise = 1.4 + 0.02 * b
      ..crook = 0.02
      ..sway = -0.02 + 0.02 * b
      ..headPitch = -0.33 + 0.02 * b
      ..jaw = 0.04;
  }),
  SnakeMove(
    'stagger',
    'Stagger: reels and goes down (once)',
    1.4,
    loop: false,
    events: [(0.9, 'land', 'head')],
    (t) {
      final reeled = SnakePose()
        ..tailUp = 0.6
        ..rise = 1.8
        ..crook = 0.9
        ..neckYaw = -0.35
        ..headPitch = 0.5
        ..headRoll = 0.35
        ..fold = 0.2
        ..jaw = 0.65;
      final a = _ready(0).mix(reeled, _bump(t, 0, 0.3, 0.85));
      return a.mix(_dazed(0), _ramp(t, 0.4, 1.05));
    },
  ),
  SnakeMove(
    'staggered',
    'Staggered: down and dazed (loop)',
    2.8,
    (t) => _dazed(_tau * t / 2.8),
  ),
  SnakeMove('staggerUp', 'Stagger: gets back up (once)', 1.2, loop: false, (t) {
    final shake = _bump(t, 0.1, 0.4, 0.85) * math.sin(t * 28);
    return _dazed(0).mix(_ready(0), _ramp(t, 0.3, 1.1))
      ..headYaw += 0.16 * shake
      ..headRoll += 0.12 * shake;
  }),
  SnakeMove('victory', 'Victory: rears up and weaves (loop)', 2.8, (t) {
    // Tall, hood wide, weaving from side to side, its rattle going.
    final w = _tau * t / 2.8;
    return SnakePose()
      ..tailUp = 1.2
      ..rise = 1.55
      ..crook = 0.75 + 0.08 * math.sin(2 * w)
      ..neckYaw = 0.22 * math.sin(w)
      ..sway = 0.19 * math.sin(w)
      ..headYaw = -0.1 * math.sin(w)
      ..headPitch = 0.28 + 0.08 * math.sin(2 * w)
      ..headRoll = -0.12 * math.sin(w)
      ..jaw = 0.5 + 0.2 * math.sin(2 * w)
      ..rattle = 0.22 * math.sin(14 * w);
  }),
  SnakeMove(
    'ko',
    'Death: falls apart (once)',
    junkSnakeKoSeconds,
    loop: false,
    events: [(0.75, 'break', 'head'), (1.5, 'land', 'head')],
    (t) {
      // It rears with a shudder; then the neck gives way as the pieces go.
      final up = _bump(t, 0, 0.4, 1.0), k = _ramp(t, 0.7, 1.7);
      final d = ((t - 0.7) / 0.8).clamp(0.0, 1.0), fall = 0.3 * k + 0.7 * d * d;
      final shake = _bump(t, 0.1, 0.45, 1.0) * math.sin(t * 46);
      return _ready(0)
        ..rise = 1.45 + 0.2 * up - 1.45 * fall
        ..crook = 0.35 + 0.4 * up - 0.4 * fall
        ..headPitch = -0.08 + 0.45 * up + 0.05 * fall
        ..headRoll = 0.06 * shake + 0.22 * fall
        ..neckYaw = 0.04 * shake + 0.3 * fall
        ..jaw = 0.12 + 0.5 * up + 0.2 * fall;
    },
  ),
];

SnakeMove? junkSnakeMove(String id) {
  for (final m in junkSnakeMoves) {
    if (m.id == id) return m;
  }
  return null;
}
