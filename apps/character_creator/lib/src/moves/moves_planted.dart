// Moves written by where the feet are and which way the arms point. A move
// is a few poses ([Beat]s); between them every number goes on a curve that
// never overshoots, so what is held stays held and a planted foot stays on
// its spot. The leg angles are worked out from the feet 30 times a second
// (two bone IK, the knee over the toes), the arm angles from the way each
// half of the arm points.
//
// The lengths are the base figure's, as in moves_gait.dart; buildClip fits
// the clip to the figure it is played on.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Vector3;

import 'floor_rest.dart' show plantedRest;
import 'moves.dart';
import 'moves_dance.dart' show dancePlants;
import 'turns.dart';

const _thigh = 0.365, _shin = 0.355;
const _hipY = 0.825, _hipX = 0.076, _hipDrop = 0.04;
const _ankleY = 0.105, _ballZ = 0.21;
const _size = 0.865 / 0.95;
const _deg = math.pi / 180;

typedef V3 = (double, double, double);

/// A foot: metres to her left ([x]) and ahead ([z]) of the middle, metres
/// off the floor ([up]), degrees turned to her left ([yaw]) and toes down
/// ([toes]: standing, the heel comes up over the ball of the foot; below
/// zero the toes come up).
class Foot {
  const Foot(this.x, this.z, {this.up = 0, this.yaw = 0, this.toes = 0});
  final double x, z, up, yaw, toes;
}

/// An arm: the way the upper arm points and the way the fore arm does, each
/// as (out to its own side, up, ahead) of the chest. [turn]: the hand turned
/// about the fore arm (degrees), the thumb from the inside up.
class Arm {
  const Arm(this.upper, this.fore, {this.turn = 0});
  final V3 upper, fore;
  final double turn;
}

/// The pose at [at] seconds. What is left out stays as it was in the beat
/// before.
class Beat {
  const Beat(
    this.at, {
    this.lift,
    this.x,
    this.z,
    this.turn,
    this.flip,
    this.spin,
    this.lies,
    this.air,
    this.hips,
    this.spine,
    this.chest,
    this.head,
    this.left,
    this.right,
    this.armL,
    this.armR,
  });
  final double at;

  /// The hips: up from standing (metres), to her left, ahead.
  final double? lift, x, z;

  /// Degrees the whole figure, feet and all, is turned to her left. A move
  /// that loops may end whole turns on from where it began.
  final double? turn;

  /// Degrees the whole figure, legs and all, is tipped over forward about
  /// the hips (a somersault, a fall; -90 on the back, 90 on the front), and
  /// before that turned to her left about its own long axis ([spin]: lying,
  /// onto its side). The feet are given as if it were upright.
  final double? flip, spin;

  /// In a move that rests on the floor: how far the body lies flat on it
  /// (0 to 1), and how far it is thrown off it (metres).
  final double? lies, air;
  final V3? hips, spine, chest, head;
  final Foot? left, right;
  final Arm? armL, armR;
}

const _count = 4 + 12 + 10 + 12 + 4 + 2;

List<double> _numbers(Beat b, List<double>? was) {
  List<double> v(V3? p, int at) => p == null
      ? (was == null ? const [0, 0, 0] : was.sublist(at, at + 3))
      : [p.$1, p.$2, p.$3];
  double one(double? d, int at) => d ?? was?[at] ?? 0;
  List<double> foot(Foot? f, int at) =>
      f == null ? was!.sublist(at, at + 5) : [f.x, f.z, f.up, f.yaw, f.toes];
  List<double> unit(V3 p) {
    final n = math.sqrt(p.$1 * p.$1 + p.$2 * p.$2 + p.$3 * p.$3);
    return [p.$1 / n, p.$2 / n, p.$3 / n];
  }

  List<double> arm(Arm? a, int at) => a == null
      ? was!.sublist(at, at + 6)
      : [...unit(a.upper), ...unit(a.fore)];
  return [
    one(b.lift, 0), one(b.x, 1), one(b.z, 2), one(b.turn, 3), //
    ...v(b.hips, 4), ...v(b.spine, 7), ...v(b.chest, 10), ...v(b.head, 13),
    ...foot(b.left, 16), ...foot(b.right, 21),
    ...arm(b.armL, 26), ...arm(b.armR, 32), //
    one(b.flip, 38), one(b.spin, 39), one(b.lies, 40), one(b.air, 41),
    b.armL?.turn ?? was![42], b.armR?.turn ?? was![43],
  ];
}

/// The value at [t] on the curve through ([at], [v]) that never goes past
/// a key (Fritsch and Carlson's); round the loop when [round].
double _on(List<double> at, List<double> v, double t, bool round) {
  final n = at.length;
  var i = 0;
  while (i < n - 2 && t >= at[i + 1]) {
    i++;
  }
  double step(int k) => at[k + 1] - at[k];
  double slope(int k) => (v[k + 1] - v[k]) / step(k);
  double tangent(int k) {
    final double a, b, ha, hb;
    if (k > 0 && k < n - 1) {
      (a, b, ha, hb) = (slope(k - 1), slope(k), step(k - 1), step(k));
    } else if (round) {
      (a, b, ha, hb) = (slope(n - 2), slope(0), step(n - 2), step(0));
    } else {
      return 0;
    }
    if (a * b <= 0) return 0;
    final p = 2 * hb + ha, q = hb + 2 * ha;
    return (p + q) / (p / a + q / b);
  }

  final h = step(i), u = ((t - at[i]) / h).clamp(0.0, 1.0);
  final u2 = u * u, u3 = u2 * u;
  return (2 * u3 - 3 * u2 + 1) * v[i] +
      (u3 - 2 * u2 + u) * h * tangent(i) +
      (3 * u2 - 2 * u3) * v[i + 1] +
      (u3 - u2) * h * tangent(i + 1);
}

Matrix4 _turned(V3 e) =>
    Matrix4.rotationY(e.$2 * _deg) *
    Matrix4.rotationX(e.$1 * _deg) *
    Matrix4.rotationZ(e.$3 * _deg);

Matrix4 _tipped(List<double> f) =>
    Matrix4.rotationX(f[38] * _deg) * Matrix4.rotationY(f[39] * _deg);

V3 _angles(Matrix4 m) => anglesOfRows(
  m00: m.entry(0, 0),
  m02: m.entry(0, 2),
  m10: m.entry(1, 0),
  m11: m.entry(1, 1),
  m12: m.entry(1, 2),
  m20: m.entry(2, 0),
  m22: m.entry(2, 2),
);

/// The rotation whose down axis is [down] and whose front is as near
/// [ahead] as that leaves.
Matrix4 _facing(Vector3 down, Vector3 ahead) {
  final y = -down.normalized();
  final z = (ahead - y * ahead.dot(y)).normalized();
  final x = y.cross(z);
  // (column by column)
  return Matrix4(
    x.x,
    x.y,
    x.z,
    0, //
    y.x,
    y.y,
    y.z,
    0,
    z.x,
    z.y,
    z.z,
    0,
    0,
    0,
    0,
    1,
  );
}

/// The angles of an arm on side [s] (1 left, -1 right).
(V3, V3) _arm(List<double> v, double s) {
  final a = Vector3(v[0] * s, v[1], v[2]).normalized();
  final b = Vector3(v[3] * s, v[4], v[5]).normalized();
  // The elbow bends the fore arm to the front of the upper arm. (A nearly
  // straight arm has no such front: it is given the body's.)
  var front = b - a * b.dot(a);
  final bent = front.length;
  final body = a.y.abs() < 0.8
      ? Vector3(0, a.y > 0 ? 0.6 : 1, a.y > 0 ? 1 : 0.6)
      : Vector3(0, 0, 1);
  front += body * (math.max(0, 0.25 - bent) * 1.2);
  return (
    _angles(_facing(a, front)),
    (-math.acos(a.dot(b).clamp(-1.0, 1.0)) / _deg, 0, 0),
  );
}

/// For each move, key by key: whether the left and the right foot stand on
/// the spot they stood on in the key before.
final plantedStill = <String, List<(bool, bool)>>{};

/// The move [id] through [beats], [duration] seconds. The first beat gives
/// everything; a [loop] comes back to it at the end by itself, [turns]
/// whole turns to the left on. One that [rests] is put on the floor by the
/// figure's own skin all the way (floor_rest.dart), so only the shape of
/// each pose counts, not how high its hips are; tipped over (`flip`), its
/// feet are given from under the hips.
Move plantedMove(
  String id,
  String label,
  double duration,
  List<Beat> beats, {
  bool loop = true,
  int turns = 0,
  bool rests = false,
}) {
  final at = [for (final b in beats) b.at], v = <List<double>>[];
  for (final b in beats) {
    final was = v.lastOrNull, now = _numbers(b, was);
    // (tipped over, the legs go where the hips go: the feet are given from
    // under them)
    if (rests && now[38] != 0) {
      for (final (o, foot) in [(16, b.left), (21, b.right)]) {
        final held = foot == null && was![38] != 0;
        now[o] += held ? now[1] - was[1] : (foot == null ? 0 : now[1]);
        now[o + 1] += held ? now[2] - was[2] : (foot == null ? 0 : now[2]);
      }
    }
    v.add(now);
  }
  if (loop) {
    at.add(duration);
    v.add([...v.first]..[3] += 360.0 * turns);
  }
  final n = (duration * 30).round();
  final frames = [
    for (var i = 0; i <= n; i++)
      [
        for (var k = 0; k < _count; k++)
          _on(at, [for (final p in v) p[k]], duration * i / n, loop),
      ],
  ];
  // Where each ankle is (hers, before the whole figure's turn).
  Vector3 ankle(List<double> f, int o) {
    final yaw = f[o + 3] * _deg, toes = math.max(0.0, f[o + 4]) * _deg;
    // (over the ball of the foot as the heel comes up)
    final back = _ballZ - (_ballZ * math.cos(toes) - _ankleY * math.sin(toes));
    final up = _ankleY * math.cos(toes) + _ballZ * math.sin(toes);
    return Vector3(
      f[o] + math.sin(yaw) * back,
      f[o + 2] + up,
      f[o + 1] + math.cos(yaw) * back,
    );
  }

  Vector3 hip(List<double> f, double s, double lift) =>
      Vector3(f[1], _hipY + _hipDrop + lift, f[2]) +
      _turned((f[4], f[5], f[6]))
          .transformed3(Vector3(s * _hipX, -_hipDrop, 0));
  // The hips no higher than a standing leg reaches.
  var down = [
    for (final f in frames)
      () {
        var most = 0.0;
        for (final (o, s) in const [(16, 1.0), (21, -1.0)]) {
          if (f[o + 2] > 0.03 || f[38] != 0 || f[39] != 0) continue;
          final a = ankle(f, o), h = hip(f, s, f[0]);
          final flat = math.sqrt(
            math.pow(a.x - h.x, 2) + math.pow(a.z - h.z, 2),
          );
          const long = _thigh + _shin - 0.006;
          if (flat >= long) continue;
          final high = a.y + math.sqrt(long * long - flat * flat);
          most = math.max(most, h.y - high);
        }
        return most;
      }(),
  ];
  for (var pass = 0; pass < 4; pass++) {
    down = [
      for (var i = 0; i <= n; i++)
        () {
          final a = i > 0 ? down[i - 1] : (loop ? down[n - 1] : down[0]);
          final b = i < n ? down[i + 1] : (loop ? down[1] : down[n]);
          return math.max(down[i], (a + 2 * down[i] + b) / 4);
        }(),
    ];
  }
  final keys = <(double, Pose)>[];
  final handsTurn = v.any((p) => p[42] != 0 || p[43] != 0);
  for (final (i, f) in frames.indexed) {
    final lift = f[0] - down[i];
    final body = _turned((f[4], f[5], f[6]));
    final whole = Matrix4.rotationY(f[3] * _deg);
    final pose = <String, V3>{
      'lift': (lift / _size, 0, 0),
      'hips': _angles(whole * _tipped(f) * body),
      'spine': (f[7], f[8], f[9]),
      'chest': (f[10], f[11], f[12]),
      'neck': (f[13] * 0.4, f[14] * 0.4, f[15] * 0.4),
      'head': (f[13] * 0.6, f[14] * 0.6, f[15] * 0.6),
    };
    final to = whole.transformed3(Vector3(f[1], 0, f[2]));
    pose['slide'] = (to.x / _size, to.z / _size, 0);
    for (final (side, o, s) in const [('L', 16, 1.0), ('R', 21, -1.0)]) {
      final h = hip(f, s, lift), a = ankle(f, o);
      final way = a - h;
      final d = way.length.clamp(0.16, _thigh + _shin - 0.002);
      way.normalize();
      // The knee goes over the toes (most of the way there from where the
      // hips face), carried along by the leg's own swing from straight
      // down under the hips: a leg kicked up ahead keeps its knee on top,
      // never rolling over on the way.
      final yaw = (f[o + 3] - f[5]) / 1.35 * _deg;
      final front = Vector3(math.sin(yaw), 0, math.cos(yaw));
      final leg = body.transposed().transformed3(way.clone());
      // (the shortest turn from straight down to the leg, on [front])
      final out = body.transformed3(
        front -
            (leg + Vector3(0, -1, 0)) *
                (leg.dot(front) / math.max(1 - leg.y, 1e-3)),
      );
      final c = (_thigh * _thigh + d * d - _shin * _shin) / (2 * _thigh * d);
      final u = math.acos(c.clamp(-1.0, 1.0));
      final k = math.acos(
        ((_thigh * _thigh + _shin * _shin - d * d) / (2 * _thigh * _shin))
            .clamp(-1.0, 1.0),
      );
      final knee = way * math.cos(u) + out * math.sin(u);
      final thigh = _facing(knee, out);
      final inHips = body.transposed() * thigh;
      final bend = 180 - k / _deg;
      pose['upperLeg$side'] = _angles(inHips);
      pose['lowerLeg$side'] = (bend, 0, 0);
      final shin = thigh * Matrix4.rotationX(bend * _deg);
      final sole = _turned((f[o + 4], f[o + 3], 0));
      pose['foot$side'] = _angles(shin.transposed() * sole);
    }
    final (ul, fl) = _arm(f.sublist(26, 32), 1);
    final (ur, fr) = _arm(f.sublist(32, 38), -1);
    pose['upperArmL'] = ul;
    pose['lowerArmL'] = fl;
    pose['upperArmR'] = ur;
    pose['lowerArmR'] = fr;
    if (handsTurn) {
      pose['handL'] = (0, f[42], 0);
      pose['handR'] = (0, -f[43], 0);
    }
    keys.add((duration * i / n, pose));
  }
  bool still(int i, int o) =>
      i > 0 &&
      frames[i][o + 2] == 0 &&
      frames[i][3] == frames[i - 1][3] &&
      [for (var k = o; k < o + 5; k++) (frames[i][k] - frames[i - 1][k]).abs()]
          .every((d) => d < 1e-6);
  if (rests) {
    plantedRest[id] = (t) {
      double of(int k) =>
          _on(at, [for (final p in v) p[k]], t.clamp(0.0, duration), loop);
      return (of(40), of(41));
    };
  }
  plantedStill[id] = [
    for (var i = 0; i <= n; i++) (still(i, 16), still(i, 21)),
  ];
  // (its legs are given room on the figure as a dance's are; a fall's tuck
  // under it or lie on each other)
  if (!rests) {
    dancePlants[id] = [for (final f in frames) (f[18] < 0.005, f[23] < 0.005)];
  }
  return Move(id, label, duration, keys, loop: loop);
}
