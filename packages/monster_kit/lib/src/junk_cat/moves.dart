/// The junkyard cat's moves: made from its rig, not keyed by hand. The
/// footfalls are the cat's of the same package: a stalk of four slow
/// beats with the belly low, the head dead level and the shoulder blades
/// rolling; a run of bounds, the back folding and stretching. Its death
/// (`ko`) is finished in the builder, where every part is let go.
library;

import 'dart:math' as math;

import 'rig.dart';

/// A move: [pose] at any time from 0 to [duration] seconds.
class JunkCatMove {
  const JunkCatMove(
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

  /// Metres a second a game moves it forward while this plays (it goes
  /// on the spot).
  final double? rootSpeed;
  final CatPose Function(double t) pose;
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
const junkCatKoSeconds = 5.0;

/// How far its pounce carries it (metres).
const junkCatPounce = 5.0;

/// How its legs go round: a stride's [period], the part of it a paw is
/// on the ground ([duty]), how far the paw goes back in that ([travel]),
/// how high it is lifted, and where in the stride each paw starts.
class _Gait {
  const _Gait(this.period, this.duty, this.travel, this.lift, this.phase);
  final double period, duty, travel, lift;

  /// Hind left, front left, hind right, front right.
  final List<double> phase;

  double get speed => travel / (duty * period);

  void put(CatLeg leg, double u, {double middle = 0}) {
    final x = u - u.floorToDouble();
    if (x < duty) {
      // (Pushing off: the heel comes up as the paw is left behind.)
      leg.at.setValues(0, 0, middle + travel * (0.5 - x / duty));
      leg.heel = 0.5 * _ramp(x / duty, 0.45, 1);
      return;
    }
    final k = (x - duty) / (1 - duty), up = math.sin(math.pi * k);
    leg.at.setValues(0, lift * up, middle + travel * (_ease(k) - 0.5));
    leg.heel = 0.5 * (1 - _ramp(k, 0.3, 1)) + 0.45 * up;
    leg.toes = 0.55 * up;
  }

  /// How far through its time on the ground a leg is, as a hill: 0 as it
  /// lands and leaves, 1 with the body right over it.
  double over(double u) {
    final x = u - u.floorToDouble();
    return x < duty ? math.sin(math.pi * x / duty) : 0;
  }

  void all(CatPose p, double u, {double front = 0, double hind = 0}) {
    put(p.hindL, u + phase[0], middle: hind);
    put(p.frontL, u + phase[1], middle: front);
    put(p.hindR, u + phase[2], middle: hind);
    put(p.frontR, u + phase[3], middle: front);
  }
}

const _stalk = _Gait(2.2, 0.76, 1.3, 0.34, [0, 0.25, 0.5, 0.75]);
const _run = _Gait(0.62, 0.28, 1.9, 0.6, [0.0, 0.47, 0.06, 0.53]);

/// Low and ready, its weight back ([k] 0 to 1).
CatPose _crouch(double k) => CatPose()
  ..body.setValues(0, -0.8 * k, -0.1 * k)
  ..bodyPitch = 0.06 * k
  ..neckPitch = 0.26 * k
  ..headPitch = -0.32 * k
  ..bladeL = 0.2 * k
  ..bladeR = 0.2 * k;

final junkCatMoves = <JunkCatMove>[
  JunkCatMove('idle', 'Idle (loop)', 4.0, group: 'field', (t) {
    final k = t / 4.0, w = _tau * k, b = math.sin(w * 2);
    final look = _ramp(k, 0.15, 0.28) - _ramp(k, 0.55, 0.7);
    return CatPose()
      ..body.setValues(0.04 * math.sin(w), 0.03 * b, 0)
      ..chestPitch = -0.015 * b
      ..neckPitch = -0.12 + 0.02 * b
      ..neckYaw = 0.3 * look
      ..headYaw = 0.3 * look
      ..headRoll = 0.12 * look
      ..headPitch = 0.1
      ..tailSway = 0.1 * math.sin(w)
      ..tailWave = 0.12
      ..tailPhase = w * 2;
  }),
  JunkCatMove('battleIdle', 'Battle idle: crouched (loop)', 2.0, (t) {
    final w = _tau * t / 2.0, b = math.sin(w);
    return _crouch(1)
      ..body.x = 0.1 * b
      ..bodyRoll = -0.02 * b
      ..body.y += 0.03 * math.sin(w * 2)
      ..bladeL = 0.2 + 0.09 * b
      ..bladeR = 0.2 - 0.09 * b
      ..jaw = 0.1 + 0.05 * math.sin(w * 2)
      // (The tail lashing.)
      ..tailSway = 0.17 * b
      ..tailWave = 0.16
      ..tailPhase = w;
  }),
  JunkCatMove(
    'stalk',
    'Stalk (loop)',
    _stalk.period,
    group: 'field',
    rootSpeed: _stalk.speed,
    (t) {
      final u = t / _stalk.period, w = _tau * u;
      final p = _crouch(1);
      _stalk.all(p, u);
      return p
        ..body.x = 0.05 * math.sin(w)
        ..bodyYaw = 0.05 * math.sin(w + 0.6)
        ..chestYaw = -0.09 * math.sin(w + 0.6)
        ..chestRoll = 0.05 * math.sin(w + 1.2)
        // (The head held level and still over the rolling shoulders.)
        ..neckYaw = 0.04 * math.sin(w + 0.6)
        ..headRoll = -0.05 * math.sin(w + 1.2)
        ..bladeL = 0.08 + 0.3 * _stalk.over(u + _stalk.phase[1])
        ..bladeR = 0.08 + 0.3 * _stalk.over(u + _stalk.phase[3])
        ..tailLift = -0.3
        ..tailCurl = 0.13
        ..tailWave = 0.1
        ..tailPhase = w * 2;
    },
  ),
  JunkCatMove(
    'run',
    'Run (loop)',
    _run.period,
    group: 'field',
    rootSpeed: _run.speed,
    (t) {
      final u = t / _run.period, w = _tau * u;
      final gather = 0.5 + 0.5 * math.cos(w - _tau * 0.88);
      final stretch = 1 - gather;
      final p = CatPose();
      _run.all(p, u, front: 0.1, hind: 0.1);
      return p
        ..body.y = -0.3 + 0.22 * math.sin(w * 2 + 0.9)
        ..bodyPitch = -0.2 * gather + 0.12 * stretch
        ..chestPitch = 0.32 * gather - 0.14 * stretch
        ..neckPitch = -0.1 * gather + 0.12 * stretch
        ..headPitch = -0.05 * gather - 0.08 * stretch
        ..jaw = 0.15
        ..bladeL = 0.1 + 0.15 * _run.over(u + _run.phase[1])
        ..bladeR = 0.1 + 0.15 * _run.over(u + _run.phase[3])
        ..tailLift = 0.05 + 0.2 * stretch
        ..tailCurl = 0.05
        ..tailWave = 0.06
        ..tailPhase = w;
    },
  ),
  JunkCatMove(
    'attack',
    'Paw swipe (once)',
    1.3,
    loop: false,
    events: [(0.56, 'hit', 'paw_L')],
    (t) {
      // Its left paw: drawn up and out, then raked across the front.
      final low = _bump(t, 0, 0.3, 1.25);
      final up = _ramp(t, 0.08, 0.36), go = _ramp(t, 0.42, 0.64);
      final back = _ramp(t, 0.78, 1.18);
      final wind = up * (1 - go), hit = go * (1 - back);
      final p = _crouch(0.5 * low);
      final held = up * (1 - back);
      p.frontL
        ..at.setValues(
          0.55 * wind - 1.25 * hit,
          1.8 * wind + 2.0 * hit + 0.35 * _bump(t, 0.78, 1.0, 1.18),
          0.65 * wind + 1.9 * hit,
        )
        ..heel = -1.1 * held
        ..toes = -0.5 * wind + 0.25 * hit
        ..yaw = 0.3 * wind - 0.7 * hit;
      return p
        ..body.z -= 0.25 * wind - 0.45 * hit
        ..chestYaw = 0.2 * wind - 0.22 * hit
        ..chestRoll = -0.12 * wind + 0.08 * hit
        ..chestPitch = -0.12 * held
        ..neckYaw = -0.12 * wind + 0.12 * hit
        ..headRoll = 0.15 * wind
        ..jaw = 0.45 * hit + 0.1 * wind
        ..bladeL = 0.1 * held
        ..tailSway = -0.16 * wind + 0.2 * hit;
    },
  ),
  JunkCatMove(
    'attackPounce',
    'Pounce (once)',
    1.8,
    loop: false,
    events: [(0.62, 'jump', 'feet'), (1.1, 'hit', 'paw_L')],
    rootOffset: [0, junkCatPounce],
    (t) {
      final crouch = _bump(t, 0, 0.35, 0.72);
      final wiggle = math.sin(t * 26) * _bump(t, 0.25, 0.42, 0.6);
      final k = ((t - 0.6) / 0.52).clamp(0.0, 1.0);
      final air = math.sin(math.pi * k);
      final land = _bump(t, 1.04, 1.2, 1.7);
      final p = _crouch(crouch);
      final on = junkCatPounce * _ramp(t, 0.56, 1.14);
      // (The front paws leave first and land first; each stays where it
      // is on the ground until it leaves it.)
      void leg(CatLeg l, double a, double b, bool front) {
        final own = ((t - a) / (b - a)).clamp(0.0, 1.0);
        final high = math.sin(math.pi * own);
        l.at.setValues(
          0,
          (front ? 1.7 : 1.35) * high,
          junkCatPounce * _ramp(t, a, b) - on,
        );
        l.heel = (front ? -0.7 : 0.9) * high;
        l.toes = (front ? -0.35 : 0.7) * high;
      }

      leg(p.frontL, 0.56, 1.07, true);
      leg(p.frontR, 0.58, 1.09, true);
      leg(p.hindL, 0.66, 1.2, false);
      leg(p.hindR, 0.68, 1.22, false);
      return p
        ..root.z = on
        ..body.y += 1.15 * air - 0.45 * land
        ..body.x = 0.09 * wiggle
        ..bodyYaw = 0.06 * wiggle
        ..bodyPitch += air * (-0.3 + 0.62 * k)
        ..chestPitch = -0.14 * air + 0.05 * land
        ..neckPitch += 0.1 * air
        ..jaw = 0.65 * _bump(t, 0.6, 0.95, 1.3)
        ..bladeL += 0.2 * land
        ..bladeR += 0.2 * land
        ..tailLift = -0.35 + 0.45 * air + 0.15 * land
        ..tailSway = 0.05 * wiggle;
    },
  ),
  JunkCatMove('hit', 'Hit (once)', 0.7, loop: false, (t) {
    final k = _bump(t, 0, 0.13, 0.7);
    final rattle = k * math.sin(t * 55);
    return CatPose()
      ..body.setValues(0.03 * rattle, -0.2 * k, -0.4 * k)
      ..bodyRoll = 0.05 * k
      ..chestPitch = -0.1 * k
      ..chestYaw = 0.12 * k
      ..neckPitch = -0.25 * k
      ..neckYaw = -0.2 * k
      ..headRoll = -0.25 * k + 0.03 * rattle
      ..jaw = 0.45 * k
      ..tailLift = -0.35 + 0.5 * k
      ..tailSway = 0.12 * k;
  }),
  JunkCatMove(
    'ko',
    'Death: falls apart (once)',
    junkCatKoSeconds,
    loop: false,
    events: [(0.5, 'break', 'back'), (2.0, 'land', 'core')],
    (t) {
      // It stiffens and rattles, then its legs give.
      final shake = _bump(t, 0, 0.35, 1.1) * math.sin(t * 52);
      final fall = _ramp(t, 0.7, 1.9);
      final p = CatPose();
      for (final (l, x, z) in [
        (p.frontL, 0.35, 0.5),
        (p.frontR, -0.35, 0.3),
        (p.hindL, 0.3, -0.2),
        (p.hindR, -0.3, 0.1),
      ]) {
        l.at.setValues(x * fall, 0, z * fall);
      }
      return p
        ..body.setValues(0.04 * shake, 0.12 * _bump(t, 0, 0.35, 0.8), 0)
        ..body.y -= 1.0 * fall
        ..bodyRoll = 0.02 * shake + 0.08 * fall
        ..chestRoll = -0.02 * shake
        ..neckPitch = -0.25 * _bump(t, 0, 0.35, 1.0) + 0.3 * fall
        ..headRoll = 0.05 * shake + 0.2 * fall
        ..jaw = 0.35
        ..tailLift = 0.25 * _bump(t, 0, 0.35, 0.9) - 0.35 + 0.35 * fall
        ..tailWave = 0.05 * shake;
    },
  ),
];

JunkCatMove? junkCatMove(String id) {
  for (final m in junkCatMoves) {
    if (m.id == id) return m;
  }
  return null;
}
