/// The junkyard snake's skeleton: a long row of segments along one curve,
/// a head with a jaw at its front and two hinged halves of a hood behind
/// it. A pose says how the curve lies: its front part rises off the
/// ground, the rest lies on it and winds from side to side along a track,
/// so when it slithers every segment follows the one in front. Metres, +Y
/// up, facing +Z, its left +X.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../junk_ape/rig.dart' show quatSlerp, quatTurn;

export '../junk_ape/rig.dart' show quatFromAxes, quatSlerp, quatTurn;

/// How much of it (from the head back) can rise off the ground.
const snakeNeck = 7.6;

/// Its length from the back of the head to the last segment.
const snakeLength = 23.0;

double _ease(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// How thick it is (its radius) [s] metres behind the head.
double snakeRadius(double s) {
  if (s < 8) return 0.56 + 0.3 * _ease(s / 7);
  return 0.86 - 0.66 * math.pow((s - 8) / (snakeLength - 8), 1.15);
}

/// The middle of each segment, metres behind the head.
final List<double> snakeSegments = () {
  final out = <double>[];
  var s = 0.45;
  while (s < snakeLength) {
    out.add(s);
    s += math.max(0.46, snakeRadius(s) * 1.06);
  }
  return List<double>.unmodifiable(out);
}();

/// The segment the hood hangs on.
const snakeHoodSegment = 2;

/// Its body joints and what each hangs from, parents first (every plate
/// and loose piece has a joint of its own under one of these).
final List<(String, String?)> junkSnakeJoints = [
  ('root', null),
  for (var i = 0; i < snakeSegments.length; i++) ('seg_$i', 'root'),
  ('head', 'root'),
  ('jaw', 'head'),
  ('hood_L', 'seg_$snakeHoodSegment'),
  ('hood_R', 'seg_$snakeHoodSegment'),
];

/// A pose. Angles in radians.
class SnakePose {
  /// The whole monster's place (a knock back slides it).
  final root = Vector3.zero();

  /// How far to the side the body turns as it winds, and how long one
  /// whole wave is along the body.
  double wind = 1.3, wave = 13.5;

  /// How far along its track it is (metres): add to it and every segment
  /// moves up to where the one in front was.
  double along = 0;

  /// How steeply the front rises, and how far the neck has bent back down
  /// where it meets the head (both nose up from level).
  double rise = 1.45, crook = 0.5;

  /// The raised front turned to its left, and swayed the same way
  /// (a curve in it, the head still facing on).
  double neckYaw = 0, sway = 0;
  double headPitch = 0, headYaw = 0, headRoll = 0;

  /// The jaw dropped open.
  double jaw = 0.06;

  /// The hood folded back against the neck (0 spread, 1 folded).
  double fold = 0;

  /// The back half swept round to its left (radians by the tail's end),
  /// and the tail's end lifted.
  double sweep = 0, tailUp = 0;

  /// The tail's end shaking.
  double rattle = 0;

  SnakePose mix(SnakePose b, double k) {
    double m(double x, double y) => x + (y - x) * k;
    return SnakePose()
      ..root.setFrom(root + (b.root - root) * k)
      ..wind = m(wind, b.wind)
      ..wave = m(wave, b.wave)
      ..along = m(along, b.along)
      ..rise = m(rise, b.rise)
      ..crook = m(crook, b.crook)
      ..neckYaw = m(neckYaw, b.neckYaw)
      ..sway = m(sway, b.sway)
      ..headPitch = m(headPitch, b.headPitch)
      ..headYaw = m(headYaw, b.headYaw)
      ..headRoll = m(headRoll, b.headRoll)
      ..jaw = m(jaw, b.jaw)
      ..fold = m(fold, b.fold)
      ..sweep = m(sweep, b.sweep)
      ..tailUp = m(tailUp, b.tailUp)
      ..rattle = m(rattle, b.rattle);
  }
}

/// Turned to its left by [yaw], nose up by [up], leaned by [roll].
Quaternion snakeTurn(double yaw, double up, [double roll = 0]) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
    Quaternion.axisAngle(Vector3(1, 0, 0), -up) *
    Quaternion.axisAngle(Vector3(0, 0, 1), roll);

/// Where every body joint is in a pose: its place and its turn (+Z along
/// the body to the head, +Y its back).
class SnakeFrame {
  final at = <String, Vector3>{};
  final turn = <String, Quaternion>{};
}

/// How far straight on a track winding by [wind] gets for each metre
/// along it.
double snakeHeadway(double wind) {
  var sum = 0.0;
  for (var i = 0; i < 360; i++) {
    sum += math.cos(wind * math.sin(i * math.pi / 180));
  }
  return sum / 360;
}

/// Where every body joint is in pose [p] ([SnakePose.root] left out).
SnakeFrame snakeFrame(SnakePose p) {
  const step = 0.05;
  final f = SnakeFrame()
    ..at['root'] = Vector3.zero()
    ..turn['root'] = Quaternion.identity();
  final k = 2 * math.pi / p.wave;
  // The way the track goes [a] metres along it.
  double track(double a) => p.wind * math.sin(k * a);
  // The heading and the climb [s] metres behind the head.
  double heading(double s) {
    final u = 1 - s / snakeNeck;
    final own = track(p.along - (s - snakeNeck));
    if (u > 0) {
      final e = _ease(u * 1.5);
      return own * (1 - e) + (p.neckYaw + p.sway * math.sin(u * 5.6)) * e;
    }
    final back = (s - snakeNeck) / (snakeLength - snakeNeck);
    return own +
        p.sweep * math.pow(back, 1.3) +
        p.rattle * _ease((back - 0.72) / 0.28);
  }

  double climb(double s) {
    final u = 1 - s / snakeNeck;
    if (u > 0) {
      final up = p.rise * _ease(u / 0.6);
      return up + (p.crook - p.rise) * _ease((u - 0.58) / 0.42);
    }
    final back = (s - snakeNeck) / (snakeLength - snakeNeck);
    return -p.tailUp * _ease((back - 0.55) / 0.45);
  }

  // The neck's foot: on the track, which slides back under it as fast as
  // it gets on along it.
  final foot = Vector3.zero();
  if (p.along != 0) {
    final n = math.max(1, (p.along.abs() / step).round());
    final d = p.along / n;
    for (var i = 0; i < n; i++) {
      final h = track((i + 0.5) * d);
      foot.x += math.sin(h) * d;
      foot.z += math.cos(h) * d;
    }
    foot.z -= p.along * snakeHeadway(p.wind);
  }

  // Along the curve both ways from there.
  final spots = <(double, String)>[
    (0, 'head'),
    for (final (i, s) in snakeSegments.indexed) (s, 'seg_$i'),
  ];
  Vector3 way(double s) {
    final h = heading(s), c = climb(s);
    return Vector3(
      math.sin(h) * math.cos(c),
      math.sin(c),
      math.cos(h) * math.cos(c),
    );
  }

  // How high the middle must be for a segment there to rest on the ground.
  double rest(double s) {
    final r = snakeRadius(s), c = climb(s);
    return 0.02 + r * math.cos(c).abs() + r * 0.27 * math.sin(c).abs();
  }

  void put(double s, Vector3 at) {
    for (final (q, name) in spots) {
      if ((q - s).abs() <= step / 2 + 1e-9 && !f.at.containsKey(name)) {
        final v = at + way(s) * (s - q);
        v.y = math.max(v.y, rest(q));
        f.at[name] = v;
        f.turn[name] = name == 'head'
            ? snakeTurn(p.neckYaw + p.headYaw, p.headPitch, p.headRoll)
            : snakeTurn(heading(q), climb(q));
      }
    }
  }

  final start = Vector3(foot.x, rest(snakeNeck), foot.z);
  final n = (snakeNeck / step).round();
  var at = start.clone();
  for (var i = n; i >= 0; i--) {
    final s = i * step;
    at.y = math.max(at.y, rest(s));
    put(s, at);
    at = at + way(s - step / 2) * step;
  }
  at = start.clone();
  final m = ((snakeLength + 1 - snakeNeck) / step).round();
  for (var i = 1; i <= m; i++) {
    final s = snakeNeck + i * step;
    at = at - way(s - step / 2) * step;
    // (On the ground as it thins; the lifted end climbs from there.)
    if (climb(s) == 0) {
      at.y = rest(s);
    } else {
      at.y = math.max(at.y, rest(s));
    }
    put(s, at);
  }

  void child(String name, String up, Vector3 from, Quaternion turn) {
    f.at[name] = f.at[up]! + quatTurn(f.turn[up]!, from);
    f.turn[name] = f.turn[up]! * turn;
  }

  child('jaw', 'head', snakeJawAt, snakeTurn(0, -p.jaw));
  for (final sx in [1.0, -1.0]) {
    child(
      sx > 0 ? 'hood_L' : 'hood_R',
      'seg_$snakeHoodSegment',
      Vector3(sx * 0.58, -0.42, 0),
      Quaternion.axisAngle(Vector3(0, 0, 1), sx * p.fold * 1.25),
    );
  }
  return f;
}

/// The jaw's hinge, from the head's joint.
final snakeJawAt = Vector3(0, -0.12, 0.25);

/// From turn [a] to turn [b] (see [quatSlerp]).
Quaternion snakeBetween(Quaternion a, Quaternion b, double t) =>
    quatSlerp(a, b, t);
