// Room between the legs, and under the seat, for a figure whose legs are
// one skin with its trousers (the low-poly realistic bodies: the ones
// `measureClosely` is asked for). A move is made on a figure with thin
// legs set well apart; on one in wide jeans the same angles run one shin
// through the other, and kneeling back on its heels it sits in its own
// calves. Here every key of a clip is checked on the figure it is built
// for: the legs are turned apart at the hips just far enough (each foot
// keeps the way it stands, and the higher of the two feet gives way
// more, so the one it stands on hardly moves), and a seat that is in the
// calves or the shoes is lifted off them, both feet and shins staying
// where they are.
//
// The base set's characters never come here: their moves are unchanged.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'skin_bones.dart';

/// A ball of a leg or of the seat, in its joint's own space.
class _Ball {
  _Ball(this.at, this.r);
  final Vector3 at;
  final double r;
}

class _Legs {
  /// Down each lower leg, along each shoe, and down each thigh,
  /// by joint name.
  final balls = <String, List<_Ball>>{};

  /// The seat's two cheeks, behind and below, in the hips' space.
  final seat = <_Ball>[];

  /// Of those, the hindmost of each cheek.
  final behind = <_Ball>[];

  /// How deep two balls are in each other as the figure simply stands.
  final resting = <(String, int, String, int), double>{};
  double size = 1;
}

final _measured = Expando<_Legs>();

/// How far the calves and the shoes may press into the seat (metres).
const _soft = 0.022;

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

Quaternion _turnOf(Matrix4 m) =>
    Quaternion.fromRotation(m.getRotation())..normalize();

_Legs _measure(Node root, Map<String, Matrix4> rest) {
  final out = _Legs();
  final hips = rest['hips'];
  if (hips == null) return out;
  out.size = hips.getTranslation().y / 0.95;
  final of = <String, List<Vector3>>{};
  for (final n in root.children) {
    final skin = n.skin;
    if (skin == null || n.mesh == null) continue;
    final p = skin.bindPositions;
    for (var v = 0; v < p.length ~/ 3; v++) {
      var best = 0;
      for (var k = 1; k < 4; k++) {
        if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
      }
      final joint = boneAt(skin, v * 4 + best).name;
      (of[joint] ??= []).add(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]));
    }
  }
  // Balls along one way of a joint's skin ([axis] 1 down it, 2 along it),
  // each as wide as the skin is there.
  List<_Ball> along(String joint, int axis, List<double> at) {
    final w = rest[joint], verts = of[joint];
    if (w == null || verts == null || verts.length < 8) return const [];
    final back = Matrix4.inverted(w);
    final q = [for (final v in verts) back.transformed3(v)];
    final a = q.map((v) => v[axis]).reduce(math.min);
    final b = q.map((v) => v[axis]).reduce(math.max);
    final other = axis == 1 ? 2 : 1;
    return [
      for (final t in at)
        () {
          final h = a + (b - a) * t, reach = (b - a) * 0.17 + 0.01;
          final near = [
            for (final v in q)
              if ((v[axis] - h).abs() < reach) v,
          ];
          final some = near.length < 4 ? q : near;
          double lo(int i) => some.map((v) => v[i]).reduce(math.min);
          double hi(int i) => some.map((v) => v[i]).reduce(math.max);
          final c = Vector3((lo(0) + hi(0)) / 2, 0, 0);
          c[axis] = h;
          c[other] = (lo(other) + hi(other)) / 2;
          return _Ball(c, (hi(0) - lo(0)) / 2);
        }(),
    ];
  }

  for (final s in const ['L', 'R']) {
    out.balls['lowerLeg$s'] = along('lowerLeg$s', 1, const [
      0.06, 0.24, 0.42, 0.6, 0.78, 0.95, //
    ]);
    out.balls['foot$s'] = along('foot$s', 2, const [0.18, 0.5, 0.82]);
    out.balls['upperLeg$s'] = along('upperLeg$s', 1, const [
      0.05, 0.25, 0.45, 0.65, 0.85, //
    ]);
  }
  // The seat: from its outmost corners behind and below on each side in,
  // round.
  final behind = of['hips'];
  if (behind != null) {
    final back = Matrix4.inverted(hips);
    final q = [for (final v in behind) back.transformed3(v)];
    for (final side in const [1.0, -1.0]) {
      final cheeks = [
        for (final v in q)
          if (v.x * side > 0.03 * out.size && v.z < 0) v,
      ];
      if (cheeks.length < 4) continue;
      final r = 0.088 * out.size;
      final hind = cheeks.reduce((a, b) => a.z < b.z ? a : b);
      out.behind.add(_Ball(Vector3(hind.x, hind.y, hind.z + r), r));
      out.seat.add(out.behind.last);
      // (and across it: a wide seat sits on the calves with all of it)
      for (final (from, to) in const [
        (0.03, 0.08),
        (0.08, 0.13),
        (0.13, 1.0),
      ]) {
        final cheek = [
          for (final v in q)
            if (v.x * side > from * out.size &&
                v.x * side <= to * out.size &&
                v.z < 0)
              v,
        ];
        if (cheek.length < 4) continue;
        // (and on round under it, which is what sits on the heels)
        for (final down in const [0.0, 0.45, 0.9, 1.3]) {
          final way = Vector3(0, -math.sin(down), -math.cos(down));
          final far = cheek.reduce((a, b) => a.dot(way) > b.dot(way) ? a : b);
          out.seat.add(_Ball(far - way * r, r));
        }
      }
    }
  }
  // What already touches standing is no fault of a move's.
  Vector3 at(String j, int i) => rest[j]!.transformed3(out.balls[j]![i].at);
  for (final (a, b) in _pairs) {
    if (rest[a] == null || rest[b] == null) continue;
    for (var i = 0; i < (out.balls[a]?.length ?? 0); i++) {
      for (var j = 0; j < (out.balls[b]?.length ?? 0); j++) {
        final d =
            out.balls[a]![i].r +
            out.balls[b]![j].r -
            (at(a, i) - at(b, j)).length;
        if (d > 0) out.resting[(a, i, b, j)] = d;
      }
    }
  }
  return out;
}

/// The left leg's parts against the right one's (never thigh on thigh).
const _pairs = [
  ('lowerLegL', 'lowerLegR'), ('lowerLegL', 'footR'), //
  ('footL', 'lowerLegR'), ('footL', 'footR'), //
  ('lowerLegL', 'upperLegR'), ('upperLegL', 'lowerLegR'), //
  ('footL', 'upperLegR'), ('upperLegL', 'footR'), //
];

/// One leg as it is in a key: where its hip is and how each part is
/// turned.
class _Leg {
  _Leg(this.hip, this.upper, this.lower, this.foot, this.toKnee, this.toAnkle);
  Vector3 hip;
  Quaternion upper, lower;
  final Quaternion foot;
  final Vector3 toKnee, toAnkle;

  Vector3 get knee =>
      hip + upper.asRotationMatrix().transformed(toKnee.clone());
  Vector3 get ankle =>
      knee + lower.asRotationMatrix().transformed(toAnkle.clone());

  _Leg copy() =>
      _Leg(hip.clone(), upper.clone(), lower.clone(), foot, toKnee, toAnkle);

  void turn(Quaternion q) {
    upper = (q * upper)..normalize();
    lower = (q * lower)..normalize();
  }

  /// The hip moved [by], the ankle left where it is.
  void moveHip(Vector3 by) {
    final a = ankle, k0 = knee, h0 = hip.clone();
    final h1 = h0 + by;
    final l1 = toKnee.length, l2 = toAnkle.length;
    final way = a - h1;
    final d = way.length.clamp((l1 - l2).abs() + 1e-4, l1 + l2 - 1e-4);
    final u = way.normalized();
    final x = (l1 * l1 - l2 * l2 + d * d) / (2 * d);
    final h = math.sqrt(math.max(0, l1 * l1 - x * x));
    var bend = k0 - h1;
    bend -= u * bend.dot(u);
    if (bend.length < 1e-5) return;
    final k1 = h1 + u * x + bend.normalized() * h;
    upper = (_between(k0 - h0, k1 - h1) * upper)..normalize();
    lower = (_between(a - k0, a - k1) * lower)..normalize();
    hip = h1;
  }
}

Quaternion _between(Vector3 a, Vector3 b) {
  final axis = a.cross(b);
  final s = axis.length;
  if (s < 1e-9) return Quaternion.identity();
  return Quaternion.axisAngle(axis / s, math.atan2(s, a.dot(b)));
}

/// Gives the legs of every key of [clip] room from each other and lifts
/// the seat off the calves (see the top of this file). The clip's legs
/// have [count] keys, the same for all six joints. [toRest] puts the
/// figure in its resting pose. Returns whether any key was changed.
bool spaceLegs(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  const names = [
    'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR', //
  ];
  final hips = joints['hips'];
  if (count < 1 || hips == null) return false;
  final turning = <String, Channel>{};
  for (final n in names) {
    if (joints[n] == null) return false;
    for (final ch in clip.channels) {
      if (ch.target == joints[n] && ch.path == AnimPath.rotation) {
        turning[n] = ch;
      }
    }
    if (turning[n] == null || turning[n]!.times.length != count) return false;
  }
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final hipsWere = hips.position.clone();
  toRest();
  final legs = _measured[root] ??= _measure(root, _worlds(root));
  final times = turning['upperLegL']!.times;
  final n = clip.loop && count > 2 ? count - 1 : count;
  int key(int i) =>
      clip.loop && count > 2 ? (i % n + n) % n : i.clamp(0, count - 1);

  // As the clip has it.
  final place = <Vector3>[], turned = <Quaternion>[];
  final hipsWorld = <Matrix4>[];
  final posed = <Map<String, _Leg>>[];
  for (var i = 0; i < count; i++) {
    toRest();
    clip.apply(clip.loop && i == count - 1 ? times[0] : times[i]);
    final w = _worlds(root);
    place.add(hips.position.clone());
    turned.add(_turnOf(w['hips']!));
    hipsWorld.add(w['hips']!);
    posed.add({
      for (final s in const ['L', 'R'])
        s: _Leg(
          w['upperLeg$s']!.getTranslation(),
          _turnOf(w['upperLeg$s']!),
          _turnOf(w['lowerLeg$s']!),
          _turnOf(w['foot$s']!),
          joints['lowerLeg$s']!.position,
          joints['foot$s']!.position,
        ),
    });
  }
  void restore() {
    for (final e in was.entries) {
      joints[e.key]!.rotation = e.value;
    }
    hips.position = hipsWere;
  }

  Vector3 ballAt(Map<String, _Leg> pose, String joint, int i) {
    final l = pose[joint[joint.length - 1]]!;
    final b = legs.balls[joint]![i].at.clone();
    if (joint.startsWith('upper')) {
      return l.hip + l.upper.asRotationMatrix().transformed(b);
    }
    if (joint.startsWith('lower')) {
      return l.knee + l.lower.asRotationMatrix().transformed(b);
    }
    return l.ankle + l.foot.asRotationMatrix().transformed(b);
  }

  // The seat off the calves: how far up the hips have to go.
  double lift(int i) {
    if (legs.seat.isEmpty) return 0;
    final up = Vector3(0, 1, 0);
    var by = 0.0;
    for (var step = 0; step < 14; step++) {
      final pose = {
        for (final e in posed[i].entries)
          e.key: e.value.copy()..moveHip(up * by),
      };
      var worst = 0.0;
      for (final s in const ['L', 'R']) {
        final l = pose[s]!;
        // (Only sitting back on a folded leg.)
        final fold = (l.hip - l.knee).normalized().dot(
          (l.ankle - l.knee).normalized(),
        );
        if (fold < 0.35) continue;
        final share = ((fold - 0.35) / 0.25).clamp(0.0, 1.0);
        final other = pose[s == 'L' ? 'R' : 'L']!.ankle;
        final held = l.ankle.y > other.y + 0.12 * legs.size;
        for (final part in ['lowerLeg$s', 'foot$s']) {
          for (var k = 0; k < legs.balls[part]!.length; k++) {
            if (part.startsWith('lower') && k > 3) continue; // near the knee
            final p = ballAt(pose, part, k), r = legs.balls[part]![k].r;
            // (a leg held up is not sat on: only from behind)
            for (final b in held ? legs.behind : legs.seat) {
              final c = hipsWorld[i].transformed3(b.at.clone()) + up * by;
              // (Lying on its side the seat is not over the heel.)
              if (c.y < p.y) continue;
              final d = b.r + r - (c - p).length - _soft * legs.size;
              worst = math.max(worst, d * share);
            }
          }
        }
      }
      if (worst < 0.002) break;
      by += worst;
      if (by > 0.16 * legs.size) return 0.16 * legs.size;
    }
    return by;
  }

  final raw = [for (var i = 0; i < count; i++) lift(key(i))];
  final step = count > 1 ? clip.duration / (count - 1) : 1.0;
  final wide = math.max(1, (0.12 / math.max(step, 1e-3)).round());
  final most = [
    for (var i = 0; i < count; i++)
      [for (var k = -wide; k <= wide; k++) raw[key(i + k)]].reduce(math.max),
  ];
  final up = [
    for (var i = 0; i < count; i++)
      [for (var k = -wide; k <= wide; k++) most[key(i + k)]]
              .reduce((a, b) => a + b) /
          (2 * wide + 1),
  ];
  final lifted = up.any((v) => v > 0.004);
  if (lifted) {
    for (var i = 0; i < count; i++) {
      for (final l in posed[i].values) {
        l.moveHip(Vector3(0, up[i], 0));
      }
    }
  }

  // The legs off each other.
  var apart = false;
  final fix = {
    for (final s in const ['L', 'R'])
      s: List.generate(count, (_) => Quaternion.identity()),
  };
  for (var i = 0; i < n; i++) {
    final pose = {for (final e in posed[i].entries) e.key: e.value.copy()};
    var best = double.infinity;
    var turnL = Quaternion.identity(), turnR = Quaternion.identity();
    var bestL = turnL, bestR = turnR;
    for (var step = 0; step < 18; step++) {
      var worst = 0.006 * legs.size;
      (Vector3, Vector3)? where;
      for (final (a, b) in _pairs) {
        for (var j = 0; j < legs.balls[a]!.length; j++) {
          final p = ballAt(pose, a, j), r = legs.balls[a]![j].r;
          for (var k = 0; k < legs.balls[b]!.length; k++) {
            final q = ballAt(pose, b, k);
            final d =
                r +
                legs.balls[b]![k].r -
                (p - q).length -
                (legs.resting[(a, j, b, k)] ?? 0);
            if (d > worst) (worst, where) = (d, (p, q));
          }
        }
      }
      if (where == null) {
        (bestL, bestR) = (turnL, turnR);
        break;
      }
      if (worst < best) (best, bestL, bestR) = (worst, turnL, turnR);
      if (step == 17) break;
      final (p, q) = where;
      // Level, so no foot leaves the floor or goes into it; where one is
      // straight over the other, out to the leg's own side.
      final side = hipsWorld[i].getColumn(0).xyz..y = 0;
      var out = Vector3(p.x - q.x, 0, p.z - q.z);
      final flat = out.length;
      if (flat < 0.03) out += side.normalized() * (0.03 - flat);
      out.normalize();
      final hl = pose['L']!.ankle.y, hr = pose['R']!.ankle.y;
      final share =
          0.5 + 0.42 * ((hl - hr) / (0.07 * legs.size)).clamp(-1.0, 1.0);
      Quaternion? turn(_Leg l, Vector3 at, Vector3 way, double by) {
        final arm = at - l.hip;
        final axis = arm.cross(way);
        if (axis.length < 1e-6 || arm.length < 0.05) return null;
        return Quaternion.axisAngle(
          axis.normalized(),
          math.min(by / arm.length, 0.06),
        );
      }

      final a = turn(pose['L']!, p, out, worst * share);
      final b = turn(pose['R']!, q, -out, worst * (1 - share));
      if (a != null) {
        pose['L']!.turn(a);
        turnL = (a * turnL)..normalize();
      }
      if (b != null) {
        pose['R']!.turn(b);
        turnR = (b * turnR)..normalize();
      }
      apart = true;
    }
    fix['L']![i] = bestL;
    fix['R']![i] = bestR;
  }
  if (!lifted && !apart) {
    restore();
    return false;
  }
  // Given and taken away over a tenth of a second, as an arm's room is.
  Quaternion mean(List<Quaternion> q, int i) {
    var x = 0.0, y = 0.0, z = 0.0, w = 0.0;
    final reach = math.max(1, wide ~/ 2);
    var small = 1.0;
    for (var k = -reach; k <= reach; k++) {
      final v = q[key(i + k)], s = v.w < 0 ? -1.0 : 1.0;
      final share = 1.0 + reach - k.abs();
      x += v.x * s * share;
      y += v.y * s * share;
      z += v.z * s * share;
      w += v.w * s * share;
      small = math.min(small, v.w.abs());
    }
    return Quaternion(x, y, z, w)..normalize();
  }

  if (apart) {
    for (final s in const ['L', 'R']) {
      final own = fix[s]!;
      final eased = [for (var i = 0; i < count; i++) mean(own, i)];
      for (var i = 0; i < count; i++) {
        posed[i][s]!.turn(eased[i]);
      }
    }
  }
  void write(Channel ch, int i, Quaternion q) =>
      ch.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
  for (var i = 0; i < count; i++) {
    for (final s in const ['L', 'R']) {
      final l = posed[key(i)][s]!;
      write(
        turning['upperLeg$s']!,
        i,
        (turned[key(i)].inverted() * l.upper)..normalize(),
      );
      write(
        turning['lowerLeg$s']!,
        i,
        (l.upper.inverted() * l.lower)..normalize(),
      );
      write(turning['foot$s']!, i, (l.lower.inverted() * l.foot)..normalize());
    }
  }
  if (lifted) {
    final v = Float32List(count * 3);
    for (var i = 0; i < count; i++) {
      final p = place[key(i)];
      v.setAll(i * 3, [p.x, p.y + up[key(i)], p.z]);
    }
    clip.channels
      ..removeWhere((c) => c.target == hips && c.path == AnimPath.translation)
      ..add(Channel(hips, AnimPath.translation, times, v));
  }
  restore();
  return true;
}
