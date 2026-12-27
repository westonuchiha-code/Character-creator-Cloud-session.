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
    this.rootSpeed,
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

  /// Metres a second a game moves it forward while this plays (it walks
  /// on the spot).
  final double? rootSpeed;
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

/// One limb of its walk at [u] (0 to 1 round a stride): planted for
/// [down] of it (going back under the body as the body goes forward over
/// it), then lifted and swung forward. It holds the ground at the walk's
/// speed when [stride] / [down] is the same for every limb.
(double, double) _step(
  double u,
  double stride,
  double lift, [
  double down = 0.6,
]) {
  final x = u - u.floorToDouble();
  if (x < down) return (stride / 2 - stride * x / down, 0);
  final k = (x - down) / (1 - down);
  return (-stride / 2 + stride * _ease(k), lift * math.sin(math.pi * k));
}

const _walkStride = 1.8, _walkSeconds = 1.6;

/// Its throw: when the lump leaves its fist, when it lands, and where
/// ([x, z] metres from where it stands) unless a game flies it elsewhere.
const junkApeThrowRelease = 1.05, junkApeThrowLand = 1.75;
const junkApeThrowTo = [0.0, 16.0];

/// [a] to [b] by [k].
double _lerp(double a, double b, double k) => a + (b - a) * k;

/// Down and dazed, swaying ([w] goes round once a sway).
ApePose _dazed(double w) {
  final b = math.sin(w);
  return ApePose()
    ..body.setValues(0.1 * b, -0.75 + 0.04 * math.sin(2 * w), 0.5)
    ..bodyPitch = 0.3
    ..bodyRoll = 0.05 * b
    ..chestPitch = 0.14
    ..chestRoll = 0.04 * math.sin(w + 1)
    ..headPitch = 0.55 + 0.05 * math.sin(2 * w)
    ..headRoll = 0.22 * math.sin(w + 0.6)
    ..headYaw = 0.2 * math.sin(w - 0.4)
    ..jaw = 0.4 + 0.08 * b
    ..fistL.setValues(0.7, 0, 0.2)
    ..fistR.setValues(-0.7, 0, 0.2)
    ..fistYawL = 0.35
    ..fistYawR = -0.35;
}

/// Pose [a] to pose [b] by [k] (0 to 1).
ApePose _mix(ApePose a, ApePose b, double k) {
  double m(double x, double y) => x + (y - x) * k;
  final out = ApePose()
    ..bodyPitch = m(a.bodyPitch, b.bodyPitch)
    ..bodyYaw = m(a.bodyYaw, b.bodyYaw)
    ..bodyRoll = m(a.bodyRoll, b.bodyRoll)
    ..chestPitch = m(a.chestPitch, b.chestPitch)
    ..chestYaw = m(a.chestYaw, b.chestYaw)
    ..chestRoll = m(a.chestRoll, b.chestRoll)
    ..headPitch = m(a.headPitch, b.headPitch)
    ..headYaw = m(a.headYaw, b.headYaw)
    ..headRoll = m(a.headRoll, b.headRoll)
    ..jaw = m(a.jaw, b.jaw)
    ..fistTwistL = m(a.fistTwistL, b.fistTwistL)
    ..fistTwistR = m(a.fistTwistR, b.fistTwistR)
    ..fistYawL = m(a.fistYawL, b.fistYawL)
    ..fistYawR = m(a.fistYawR, b.fistYawR);
  for (final (o, x, y) in [
    (out.root, a.root, b.root),
    (out.body, a.body, b.body),
    (out.fistL, a.fistL, b.fistL),
    (out.fistR, a.fistR, b.fistR),
    (out.footL, a.footL, b.footL),
    (out.footR, a.footR, b.footR),
  ]) {
    o.setFrom(x + (y - x) * k);
  }
  return out;
}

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
      ..fistR.setValues(-0.8, 2.3 - 0.3 * q, -1.5);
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
        ..fistTwistL = math.pi * up
        ..fistTwistR = -math.pi * up;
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
        ..fistYawR = -0.5 * wind + 0.9 * go;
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
    'attackPound',
    'Leaping ground pound (once)',
    2.4,
    loop: false,
    events: [(1.15, 'hit', 'pound'), (1.15, 'shock', 'pound')],
    (t) {
      // Crouches, leaps with both fists clasped overhead, comes down on
      // them together.
      final crouch = _bump(t, 0, 0.4, 0.7);
      final leap = _bump(t, 0.55, 0.9, 1.15);
      final slam = _bump(t, 1.05, 1.15, 2.3);
      final shake = _bump(t, 1.15, 1.2, 1.6) * math.sin(t * 50);
      final together = math.max(leap, slam);
      return ApePose()
        ..root.setValues(0, 3.4 * leap, 0)
        ..body.setValues(
          0,
          -0.7 * crouch + 0.5 * leap - 0.55 * slam + 0.03 * shake,
          -0.3 * crouch + 0.7 * slam,
        )
        ..bodyPitch = 0.2 * crouch - 0.5 * leap + 0.4 * slam
        ..chestPitch = -0.2 * leap + 0.15 * slam
        ..headPitch = 0.35 * leap - 0.15 * slam
        ..jaw = 0.7 * leap + 0.3 * slam
        ..fistL.setValues(-2.6 * together, 9.2 * leap, -3.0 * leap + 0.9 * slam)
        ..fistR.setValues(2.6 * together, 9.2 * leap, -3.0 * leap + 0.9 * slam)
        ..fistTwistL = math.pi * leap
        ..fistTwistR = -math.pi * leap
        ..footL.setValues(0, 0.9 * leap, 0.5 * leap)
        ..footR.setValues(0, 0.9 * leap, 0.5 * leap);
    },
  ),
  ApeMove(
    'attackThrow',
    'Thrown lump of scrap (once)',
    2.3,
    loop: false,
    events: [
      (junkApeThrowRelease, 'throw', 'fist_R'),
      (junkApeThrowLand, 'hit', 'scrap_lump'),
    ],
    (t) {
      // Digs a lump out of its own chest, winds it back over its head
      // and hurls it.
      final dig = _ramp(t, 0, 0.35);
      final wind = _ramp(t, 0.45, 0.85);
      final fling = _ramp(t, 0.92, 1.1);
      final back = _ramp(t, 1.4, 2.3);
      double path(double belly, double over, double out) =>
          _lerp(_lerp(_lerp(belly * dig, over, wind), out, fling), 0, back);
      final coil = wind * (1 - fling);
      final thrown = fling * (1 - back);
      return ApePose()
        ..body.setValues(
          0.3 * coil - 0.3 * thrown,
          0.3 * coil,
          -0.5 * coil + 0.6 * thrown,
        )
        ..bodyPitch = -0.25 * coil + 0.3 * thrown
        ..bodyYaw = -0.25 * coil + 0.3 * thrown
        ..chestYaw = -0.4 * coil + 0.45 * thrown
        ..headPitch = 0.2 * coil - 0.1 * thrown
        ..jaw = 0.3 * coil + 0.7 * thrown
        ..fistR.setValues(
          path(2.9, -1.2, 1.2),
          path(2.8, 8.4, 6.0),
          path(-1.2, -4.9, 0.6),
        )
        ..fistTwistR = -math.pi * 0.5 * wind * (1 - back)
        ..lumpHold = _ramp(t, 0.28, 0.42);
    },
  ),
  ApeMove(
    'attackCharge',
    'Charge and shoulder hit (once)',
    2.7,
    loop: false,
    events: [(1.1, 'hit', 'shoulder_L')],
    (t) {
      // Scrapes back and drops a shoulder, runs in on its knuckles and
      // rams, then backs off to where it stood.
      final wind = _bump(t, 0, 0.45, 0.7);
      final run = _ramp(t, 0.62, 1.1);
      final ram = _bump(t, 0.9, 1.1, 1.5);
      final back = _ramp(t, 1.45, 2.6);
      final there = run * (1 - back);
      final stride = math.sin(t * 22);
      final going = _bump(t, 0.62, 0.85, 1.1);
      final backing = _bump(t, 1.45, 2.0, 2.6);
      final hop = (math.sin(t * 9) * 0.5 + 0.5) * backing;
      return ApePose()
        ..root.setValues(0, 0.25 * hop, -1.2 * wind + 7.5 * there)
        ..body.setValues(
          -0.5 * ram,
          -0.5 * wind - 0.6 * ram,
          -0.4 * wind + 0.9 * ram,
        )
        ..bodyPitch = 0.2 * wind + 0.35 * ram
        ..bodyYaw = -0.25 * wind - 0.45 * ram
        ..bodyRoll = -0.2 * ram
        ..chestYaw = -0.2 * wind - 0.4 * ram
        ..headYaw = 0.2 * wind + 0.5 * ram
        ..headPitch = 0.15 * ram
        ..jaw = 0.4 * ram
        ..fistL.setValues(
          -0.8 * ram,
          0.5 * going * math.max(0, stride) + 2.4 * ram,
          -3.2 * ram,
        )
        ..fistR.setValues(
          -1.4 * ram,
          0.5 * going * math.max(0, -stride) + 0.3 * hop + 0.2 * ram,
          -0.6 * ram,
        )
        ..footL.setValues(0, 0.35 * going * math.max(0, -stride) + 0.2 * hop, 0)
        ..footR.setValues(0, 0.35 * going * math.max(0, stride) + 0.2 * hop, 0);
    },
  ),
  ApeMove(
    'powerUp',
    'Roar that powers it up (once)',
    2.6,
    loop: false,
    events: [(0.8, 'roar', 'mouth'), (1.2, 'buff', 'core')],
    (t) {
      // Rears up off its knuckles, arms flung wide and back, head
      // thrown back, shaking with it.
      final up = _ramp(t, 0.1, 0.7) * (1 - _ramp(t, 2.0, 2.6));
      final gather = _bump(t, 0, 0.25, 0.6);
      final tremble = up * math.sin(t * 42);
      return ApePose()
        ..body.setValues(0.03 * tremble, -0.4 * gather + 1.0 * up, -0.7 * up)
        ..bodyPitch = 0.15 * gather - 0.45 * up
        ..chestPitch = -0.2 * up
        ..chestRoll = 0.03 * tremble
        ..headPitch = -0.55 * up + 0.2 * gather
        ..headRoll = 0.05 * tremble
        ..jaw = 0.95 * up
        ..fistL.setValues(2.4 * up, 3.0 * up + 0.08 * tremble, -3.4 * up)
        ..fistR.setValues(-2.4 * up, 3.0 * up - 0.08 * tremble, -3.4 * up)
        ..fistTwistL = 0.6 * up
        ..fistTwistR = -0.6 * up;
    },
  ),
  ApeMove(
    'attackSweep',
    'Low sweep across the whole front (once)',
    2.1,
    loop: false,
    events: [(0.82, 'hit', 'fist_R')],
    (t) {
      // Drops low, draws its right arm out and back, and drags it flat
      // across the ground from one side of the front to the other.
      final wind = _ramp(t, 0, 0.5);
      final sweep = _ramp(t, 0.6, 1.05);
      final back = _ramp(t, 1.25, 2.1);
      final on = wind * (1 - back);
      // (Round its middle, a fist's reach out: from where it rests,
      // back out on its right, across to out on its left, and round
      // again to where it rests.)
      const rest = 0.9472, reach = 6.16;
      final a = _lerp(_lerp(_lerp(rest, -0.45, wind), 2.45, sweep), rest, back);
      final x = -reach * math.cos(a) + 3.6, z = reach * math.sin(a) - 5.0;
      final turn = _lerp(-0.35, 0.6, sweep);
      // (Its left arm lifts clear of the sweep, up and back for balance.)
      final clear = _ramp(t, 0.35, 0.7) * (1 - _ramp(t, 1.3, 1.9));
      return ApePose()
        ..body.setValues(0.5 * turn * on, -1.1 * on, 0.3 * on)
        ..bodyPitch = 0.35 * on
        ..bodyYaw = turn * on
        ..chestYaw = 0.7 * turn * on
        ..chestRoll = -0.15 * on
        ..headYaw = -0.4 * turn * on
        ..jaw = 0.5 * on * sweep
        ..fistR.setValues(x, 0.9 * _bump(t, 0.05, 0.3, 0.6) + 0.25 * on, z)
        ..fistYawR = (a - rest) * 0.8
        ..fistL.setValues(
          1.6 * clear,
          1.2 * _ramp(t, 0.3, 0.48) * (1 - _ramp(t, 1.7, 1.95)) + 2.4 * clear,
          -4.4 * clear,
        );
    },
  ),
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
    'walk',
    'Walk (loop)',
    _walkSeconds,
    group: 'field',
    rootSpeed: _walkStride / (0.6 * _walkSeconds),
    (t) {
      // A knuckle walk: a fist and the far foot go together.
      final u = t / _walkSeconds, w = _tau * u;
      final (zl, yl) = _step(u, _walkStride, 0.7);
      final (zr, yr) = _step(u + 0.5, _walkStride, 0.7);
      // (Its feet step shorter than its fists, so they are down for less.)
      final (fzl, fyl) = _step(u + 0.55, _walkStride * 0.8, 0.4, 0.48);
      final (fzr, fyr) = _step(u + 0.05, _walkStride * 0.8, 0.4, 0.48);
      return ApePose()
        ..body.setValues(0.14 * math.sin(w), 0.1 * math.cos(2 * w), 0)
        ..bodyRoll = 0.06 * math.sin(w)
        ..bodyYaw = 0.05 * math.sin(w + 0.5)
        ..chestYaw = -0.12 * math.sin(w + 0.5)
        ..chestRoll = -0.05 * math.sin(w)
        ..headYaw = 0.08 * math.sin(w + 0.5)
        ..headPitch = 0.04 * math.cos(2 * w)
        ..jaw = 0.08
        ..fistL.setValues(0, yl, zl)
        ..fistR.setValues(0, yr, zr)
        ..footL.setValues(0, fyl, fzl)
        ..footR.setValues(0, fyr, fzr);
    },
  ),
  ApeMove(
    'entrance',
    'Entrance: drops in and roars (once)',
    3.0,
    loop: false,
    events: [(0.7, 'land', 'feet'), (1.5, 'roar', 'mouth')],
    (t) {
      // It falls out of the sky, lands hard, then rears up and roars.
      final double fall = 1 - (t / 0.7).clamp(0.0, 1.0);
      final squash = _bump(t, 0.66, 0.78, 1.25);
      final roar = _bump(t, 1.1, 1.5, 2.8);
      final shake = roar * math.sin(t * 38);
      return ApePose()
        ..root.setValues(0, 16 * fall * fall, 0)
        ..body.setValues(
          0,
          -0.8 * squash + 0.6 * roar,
          0.3 * squash - 0.4 * roar,
        )
        ..bodyPitch = 0.2 * squash - 0.3 * roar
        ..chestPitch = 0.1 * squash - 0.16 * roar + 0.012 * shake
        ..headPitch = 0.25 * squash - 0.45 * roar
        ..headRoll = 0.03 * shake
        ..jaw = 0.1 + 0.75 * roar
        ..fistL.setValues(0.5 * squash + 1.0 * roar, 1.9 * roar, -1.3 * roar)
        ..fistR.setValues(-0.5 * squash - 1.0 * roar, 1.9 * roar, -1.3 * roar);
    },
  ),
  ApeMove(
    'castMagic',
    'Roar (once)',
    1.8,
    loop: false,
    events: [(0.6, 'cast', 'mouth')],
    (t) {
      final wind = _bump(t, 0, 0.3, 0.55);
      final roar = _bump(t, 0.4, 0.65, 1.7);
      final shake = roar * math.sin(t * 40);
      return ApePose()
        ..body.setValues(
          0,
          -0.25 * wind + 0.35 * roar,
          -0.3 * wind + 0.5 * roar,
        )
        ..bodyPitch = 0.1 * wind - 0.1 * roar
        ..chestPitch = 0.12 * wind - 0.1 * roar + 0.012 * shake
        ..headPitch = 0.3 * wind - 0.35 * roar
        ..headRoll = 0.03 * shake
        ..jaw = 0.05 + 0.8 * roar
        ..fistL.setValues(0.5 * roar, 0, -0.5 * roar)
        ..fistR.setValues(-0.5 * roar, 0, -0.5 * roar);
    },
  ),
  ApeMove('guard', 'Guard (loop)', 1.6, (t) {
    // Hunched, its fists crossed over its chest and its heart.
    final w = _tau * t / 1.6, b = math.sin(w);
    return ApePose()
      ..body.setValues(0, -0.25 + 0.03 * b, -0.5)
      ..bodyPitch = -0.12
      ..chestPitch = 0.1
      ..headPitch = 0.3
      ..jaw = 0.05
      ..fistL.setValues(-1.9, 3.0 + 0.05 * b, 0.5)
      ..fistR.setValues(1.9, 3.0 - 0.05 * b, 0.5)
      // (The backs of its hands to whatever is coming.)
      ..fistTwistL = math.pi
      ..fistTwistR = math.pi;
  }),
  ApeMove(
    'stagger',
    'Stagger: reels and goes down (once)',
    1.3,
    loop: false,
    events: [(0.75, 'land', 'fist_L')],
    (t) {
      final reel = _bump(t, 0, 0.3, 0.7);
      final reeled = ApePose()
        ..body.setValues(0.3, 0.5, -0.9)
        ..bodyPitch = -0.3
        ..bodyRoll = 0.12
        ..chestPitch = -0.12
        ..headPitch = -0.35
        ..headRoll = -0.2
        ..jaw = 0.6
        ..fistL.setValues(0.6, 2.2, -1.2)
        ..fistR.setValues(-0.9, 2.9, -1.6);
      final a = _mix(ApePose(), reeled, reel);
      return _mix(a, _dazed(0), _ramp(t, 0.5, 1.0));
    },
  ),
  ApeMove(
    'staggered',
    'Staggered: down and dazed (loop)',
    2.4,
    (t) => _dazed(_tau * t / 2.4),
  ),
  ApeMove('staggerUp', 'Stagger: gets back up (once)', 1.1, loop: false, (t) {
    final shake = _bump(t, 0.1, 0.35, 0.7) * math.sin(t * 30);
    return _mix(_dazed(0), ApePose(), _ramp(t, 0.3, 1.0))
      ..headYaw += 0.25 * shake
      ..headRoll += 0.1 * shake;
  }),
  ApeMove('victory', 'Victory: beats its chest (loop)', 2.0, (t) {
    final w = _tau * t / 2.0;
    // (Each fist thumps its side of the chest in turn, four to a loop.)
    final l = math.max(0.0, math.sin(2 * w)),
        r = math.max(0.0, -math.sin(2 * w));
    return ApePose()
      ..body.setValues(0, 0.6 + 0.05 * math.sin(4 * w), -0.4)
      ..bodyPitch = -0.3
      ..chestPitch = -0.12
      ..chestYaw = 0.08 * math.sin(2 * w)
      ..headPitch = -0.1 + 0.06 * math.sin(w)
      ..jaw = 0.45 + 0.2 * math.sin(4 * w)
      ..fistL.setValues(-1.3 - 0.4 * l, 3.3, 0.6 - 0.45 * l)
      ..fistR.setValues(1.3 + 0.4 * r, 3.3, 0.6 - 0.45 * r)
      ..fistTwistL = math.pi
      ..fistTwistR = math.pi;
  }),
  ApeMove(
    'phase2',
    'Second phase: bursts its armour off (once)',
    2.6,
    loop: false,
    events: [(0.62, 'break', 'chest'), (1.0, 'roar', 'mouth')],
    (t) {
      // It curls in, then throws its chest out: the armour flies off and
      // its heart is bare.
      final curl = _bump(t, 0, 0.4, 0.66);
      final flex = _bump(t, 0.5, 0.7, 2.4);
      final shake = flex * math.sin(t * 42);
      return ApePose()
        ..body.setValues(0, -0.4 * curl + 0.6 * flex, 0.3 * curl - 0.4 * flex)
        ..bodyPitch = 0.2 * curl - 0.3 * flex
        ..chestPitch = 0.14 * curl - 0.14 * flex + 0.012 * shake
        ..headPitch = 0.4 * curl - 0.4 * flex
        ..headRoll = 0.03 * shake
        ..jaw = 0.1 + 0.75 * flex
        ..fistL.setValues(-0.6 * curl + 1.6 * flex, 2.4 * flex, -1.4 * flex)
        ..fistR.setValues(0.6 * curl - 1.6 * flex, 2.4 * flex, -1.4 * flex);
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
        // (Shut as a hit leaves it, then loose.)
        ..jaw = 0.2 * _ramp(t, 0, 0.3) + 0.5 * fall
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
