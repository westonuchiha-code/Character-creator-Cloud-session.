// Driving stunts (EXPORTS.md, Cars: Feelings and moves, `stunt`): what a
// driver shows off with. They come back to where they began, so a game
// can play them on the spot or over and over.
part of 'acts.dart';

/// When its nose comes up off the ground and is down again, in
/// [_spinStand].
const _noseUp = 1.7, _noseDown = 3.95;

/// How fast it turns through the spin and the wheelstand (radians a
/// second, to its left): round once on its nose, then once in a wide arc.
const _turnRate = <(double, double)>[
  (0.3, 0),
  (0.7, 5.27),
  (1.5, 5.27),
  (2.1, 2.6),
  (3.7, 2.6),
  (4.3, 0),
];

/// How far round it is at [t]: twice, all told.
double _turnedAt(double t, [List<(double, double)> rate = _turnRate]) {
  double upTo(double end) {
    var sum = 0.0;
    for (var i = 1; i < rate.length; i++) {
      final (t0, r0) = rate[i - 1];
      final (t1, r1) = rate[i];
      if (end <= t0) break;
      final to = math.min(end, t1);
      final r = r0 + (r1 - r0) * (to - t0) / (t1 - t0);
      sum += (r0 + r) / 2 * (to - t0);
    }
    return sum;
  }

  return 4 * math.pi * upTo(t) / upTo(rate.last.$1);
}

/// The point it goes round, off its own middle: ahead at its nose while
/// its tail slides, then off to its left. (All that moves is that point
/// while the car is full round, so it never jumps and ends where it
/// began.)
(double, double) _roundPoint(double t, ActCar r) {
  final k = key(t, [(1.2, 0, E.lin), (2.4, 1, E.io)]);
  return (r.xF * (0.85 - 0.6 * k), -2.0 * k);
}

void _spinStand(Pose p, double t, ActCar r) {
  _idle(p, t);
  p.yaw = _turnedAt(t);
  final (ahead, side) = _roundPoint(t, r);
  final co = math.cos(p.yaw), si = math.sin(p.yaw);
  p.x = ahead - (ahead * co + side * si);
  p.z = side - (side * co - ahead * si);

  // Its tail squats as the power comes on; thrown out, it leans away from
  // the turn and shakes on its sliding tyres.
  final spin = _on(t, 0.35, _noseUp + 0.05, 0.3),
      up = _on(t, _noseUp, _noseDown, 0.35);
  p.front += 0.05 * _on(t, 0.05, 0.6, 0.2);
  p.rear -= 0.05 * _on(t, 0.05, 0.6, 0.2);
  p.roll += 0.085 * spin + 0.012 * (spin + up) * _wave(t, 0.17);

  // Up on its back wheels: snatched up, a little past, then balanced on
  // the throttle; the springs let the body rise and the front wheels hang.
  p.stand = key(t, [
    (_noseUp, 0, E.lin),
    (_noseUp + 0.45, 0.53, E.out),
    (_noseUp + 0.7, 0.45, E.io),
    (_noseUp + 1.1, 0.5, E.io),
    (_noseUp + 1.5, 0.45, E.io),
    (_noseUp + 1.85, 0.48, E.io),
    (_noseDown, 0, E.inn),
  ]);
  // (Level by then, and no higher than the springs reach: both back
  // tyres stay down.)
  p.heave = 0.045 * up;
  // Down on its nose, and up off it again.
  p.front += spring(t, _noseDown, -0.085, 2.5, 4.2);
  p.rear += spring(t, _noseDown, 0.04, 2.5, 4.5);
  p.roll += spring(t, 4.2, -0.04, 2.2, 4);

  // Turned into it, caught on opposite lock as the tail comes round; in
  // the air they hang turned the way it goes.
  p.steer = key(t, [
    (0.1, 0, E.io),
    (0.4, 0.45, E.io),
    (0.85, -0.45, E.io),
    (1.55, -0.3, E.lin),
    (2.05, 0.42, E.io),
    (3.5, 0.38, E.lin),
    (4.2, 0, E.io),
  ]);
  // The back wheels spin all the way; the front ones roll, then coast.
  p.spinR =
      -2 *
      math.pi *
      key(t, [
        (0.05, 0, E.lin),
        (0.5, 3, E.inn),
        (3.8, 30, E.lin),
        (4.3, 32, E.out),
      ]);
  p.spinF =
      -2 *
      math.pi *
      key(t, [(0.35, 0, E.lin), (1.7, 2, E.lin), (4.3, 4, E.out)]);

  p.marksFrom = 0.25;
  p.marks = _on(t, 0.25, 4.95, 0.45);
  _eyes(p, 1, high: t > 0.1 && t < _noseDown, brake: t > 4);
}

/// How fast it turns through [_swingStand]: thrown into the spin, and
/// never checked; it only runs down as the arc opens out.
const _swingRate = <(double, double)>[
  (0.25, 0),
  (0.75, 4.7),
  (1.5, 4.4),
  (2.6, 3.3),
  (3.6, 2.6),
  (4.3, 0),
];

/// When its nose starts up, in the middle of the spin, and is down.
const _swingUp = 1.2, _swingDown = 3.85;

/// The spin's own speed throws the nose up: it slides wide, tail out, and
/// as the tail bites the car swings straight on up into the wheelstand.
void _swingStand(Pose p, double t, ActCar r) {
  _idle(p, t);
  p.yaw = _turnedAt(t, _swingRate);
  // (Round a point that moves out to its left all through the slide: the
  // car goes faster and faster out of the spin, and never stops.)
  final k = key(t, [(0.5, 0, E.lin), (2.4, 1, E.io)]);
  final ahead = r.xF * (0.9 - 0.6 * k), side = -0.5 - 1.6 * k;
  final co = math.cos(p.yaw), si = math.sin(p.yaw);
  p.x = ahead - (ahead * co + side * si);
  p.z = side - (side * co - ahead * si);

  // Thrown over on its outside springs in the slide; the tail squats as
  // it bites, and the lean goes into lifting the nose.
  final spin = key(t, [
    (0.3, 0, E.io),
    (0.75, 1, E.io),
    (1.2, 1, E.lin),
    (1.65, 0, E.io),
  ]);
  final up = _on(t, 1.35, _swingDown, 0.3);
  p.front += 0.05 * _on(t, 0.05, 0.55, 0.2);
  p.rear -= 0.05 * _on(t, 0.05, 0.55, 0.2);
  p.roll += 0.1 * spin + 0.012 * (spin + up) * _wave(t, 0.17);
  p.stand = key(t, [
    (_swingUp, 0, E.lin),
    (1.6, 0.2, E.inn),
    (2.0, 0.54, E.out),
    (2.35, 0.46, E.io),
    (2.75, 0.5, E.io),
    (3.15, 0.45, E.io),
    (3.45, 0.46, E.io),
    (_swingDown, 0, E.inn),
  ]);
  p.heave = 0.045 * up;
  p.front += spring(t, _swingDown, -0.085, 2.5, 4.2);
  p.rear += spring(t, _swingDown, 0.04, 2.5, 4.5);
  p.roll += spring(t, 4.15, -0.05, 2.2, 4);

  p.steer = key(t, [
    (0.05, 0, E.io),
    (0.35, 0.5, E.io),
    (0.8, -0.5, E.io),
    (1.3, -0.4, E.lin),
    (1.9, 0.42, E.io),
    (3.5, 0.38, E.lin),
    (4.2, 0, E.io),
  ]);
  p.spinR =
      -2 *
      math.pi *
      key(t, [
        (0.05, 0, E.lin),
        (0.45, 3, E.inn),
        (3.8, 31, E.lin),
        (4.3, 33, E.out),
      ]);
  p.spinF =
      -2 *
      math.pi *
      key(t, [(0.3, 0, E.lin), (1.4, 3, E.lin), (4.3, 6, E.out)]);

  p.marksFrom = 0.2;
  p.marks = _on(t, 0.2, 4.95, 0.45);
  _eyes(p, 1, high: t > 0.1 && t < _swingDown, brake: t > 4);
}

/// Smoke off both back tyres of a car turning at [rate], thrown out behind them
/// as they are turned then: thin at first, thick once they are hot. Each
/// puff opens as it goes and is gone in about a second, so the smoke
/// trails the tyres and the car is always seen.
List<Fx> _tyreSmoke(List<(double, double)> rate) => [
  for (var i = 0; i < 44; i++)
    for (final z in const [-0.6, 0.6])
      () {
        final at = 0.2 + i * 0.08 + (z > 0 ? 0.04 : 0);
        final yaw = _turnedAt(at, rate);
        final hot = key(at, [(0.2, 0, E.lin), (1.6, 1, E.lin)]);
        final far = 0.9 + 0.8 * hot;
        final alpha = (0xA0 + 0x38 * hot).round();
        return Fx(
          vfx.smokePuff,
          at,
          on: 'rearWheel',
          off: Vector3(-0.3, 0.16, z),
          scale: 0.8 + 1.0 * hot + 0.12 * (i % 3),
          tint: alpha << 24 | 0xEEF1F5,
          rate: 0.8 + 0.1 * (i % 2),
          drift: Vector3(-far * math.cos(yaw), 0.22, far * math.sin(yaw)),
          behind: true,
        );
      }(),
];

/// What a driver shows off with.
final stuntActs = <Act>[
  Act(
    'stunt_spin_wheelstand',
    _cars[3].$1,
    _cars[3].$2,
    5,
    _spinStand,
    parts: const {'headlights': 'popUp'},
    fx: _tyreSmoke(_turnRate),
    yaw: 0.95,
    pitch: -0.24,
    span: 6.0,
    target: Vector3(0.1, 0.75, -1.5),
  ),
  Act(
    'stunt_swing_wheelstand',
    _cars[3].$1,
    _cars[3].$2,
    5,
    _swingStand,
    parts: const {'headlights': 'popUp'},
    fx: _tyreSmoke(_swingRate),
    yaw: 0.95,
    pitch: -0.24,
    span: 6.4,
    target: Vector3(0.2, 0.75, -1.6),
  ),
];
