// Lying on the floor, not in it: the moves that lay the figure down were
// posed by the skeleton alone, so the back, the hips and the heels sank
// as deep as the body is thick there (3 to 5 cm on the base bodies, up
// to 20 cm on a short wide one or under a padded vest).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// The moves that lie on the floor, or get up from it.
const floorRested = {'lie', 'sleep', 'dead', 'koLying', 'getUp', 'revive'};

/// Gives the hips' travel in [clip] a key every 60th of a second (the
/// same path), so what is checked at its keys holds in between: legs
/// folding from one posed key to the next swing lower than at either.
/// Its number of keys (0: the hips do not travel).
int denseHips(Map<String, Node> joints, AnimationClip clip) {
  final i = clip.channels.indexWhere(
    (c) => c.target == joints['hips'] && c.path == AnimPath.translation,
  );
  if (i < 0) return 0;
  final was = clip.channels[i];
  final t = was.times, v = was.values;
  final n = math.max(1, (clip.duration * 60).ceil());
  if (t.length < 2 || t.length > n) return t.length;
  final times = Float32List(n + 1), values = Float32List((n + 1) * 3);
  var k = 0;
  for (var j = 0; j <= n; j++) {
    final at = clip.duration * j / n;
    times[j] = at;
    while (k + 2 < t.length && t[k + 1] < at) {
      k++;
    }
    final u = ((at - t[k]) / (t[k + 1] - t[k])).clamp(0.0, 1.0);
    for (var x = 0; x < 3; x++) {
      values[j * 3 + x] = v[k * 3 + x] + (v[k * 3 + 3 + x] - v[k * 3 + x]) * u;
    }
  }
  clip.channels[i] = Channel(was.target, was.path, times, values);
  return n + 1;
}

/// Lifts the hips of the figure under [root], key by key of [clip], as far as keeps its own skin (the stage's
/// `skin:` parts: the body and what is worn on it, as made) out of the
/// floor; never down. Hair, a hat, what is carried and hanging cloth are
/// left to lie as they do. [eased]: the lift comes in before it is needed
/// and goes after, not at once. [legs]: only the legs, knees and thighs
/// included, are looked at (the hands may be on the floor on purpose).
void restOnFloor(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip, {
  bool legs = false,
  bool eased = false,
}) {
  final hips = joints['hips'];
  if (hips == null) return;
  Channel? travel;
  for (final c in clip.channels) {
    if (c.target == hips && c.path == AnimPath.translation) travel = c;
  }
  if (travel == null) return;
  const left = {'skin:hair', 'skin:hat', 'skin:gear', 'skin:shade'};
  final points = <(Node, int)>[];
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null || left.contains(child.name)) continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var k = 1; k < per; k++) {
        if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
      }
      final j = skin.joints[skin.jointIndices[v * per + best]].name;
      // (the body's own joints and the legs' bends, not a cloth bone)
      if (legs && !j.contains('Leg') && !j.startsWith('foot')) continue;
      if (joints.containsKey(j) || j.startsWith('bend_')) {
        points.add((child, v));
      }
    }
  }
  if (points.isEmpty) return;
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();
  // (every key the hips have: a loop's closing key too)
  final need = List.filled(travel.times.length, 0.0);
  for (var i = 0; i < travel.times.length; i++) {
    // (a loop wraps to its start at its end: stop just short)
    clip.apply(math.min(travel.times[i], clip.duration - 1e-6));
    updateSkins(root);
    var low = 0.0;
    for (final (node, v) in points) {
      low = math.min(low, node.mesh!.positions[v * 3 + 1]);
    }
    need[i] = -low;
  }
  final up = eased ? _eased(travel.times, need, clip) : need;
  for (var i = 0; i < need.length; i++) {
    travel.values[i * 3 + 1] += up[i];
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

/// The outermost points of each shoe of the figure under [root] as it is made, in its foot
/// joint's own space (empty: a figure without skin). The figure stands at
/// rest; a shoe's own depth below the floor there is not counted.
Map<String, List<Vector3>> _soles(Node root) {
  final ways = [
    for (final x in [-1.0, 0.0, 1.0])
      for (final y in [-1.0, -0.5, 0.0, 0.5, 1.0])
        for (final z in [-1.0, -0.5, 0.0, 0.5, 1.0])
          if (x != 0 || y != 0 || z != 0) Vector3(x, y, z).normalized(),
  ];
  final rest = _worlds(root);
  final found = <String, List<Vector3>>{};
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null || child.name != 'skin:body') continue;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    for (var v = 0; v < mesh.vertexCount; v++) {
      for (var k = 0; k < per; k++) {
        if (skin.weights[v * per + k] < 0.6) continue;
        final j = skin.jointIndices[v * per + k];
        final name = skin.joints[j].name;
        if (name != 'footL' && name != 'footR') continue;
        (found[name] ??= []).add(
          skin.inverseBind[j].transformed3(
            Vector3(
              skin.bindPositions[v * 3],
              skin.bindPositions[v * 3 + 1],
              skin.bindPositions[v * 3 + 2],
            ),
          ),
        );
      }
    }
  }
  return {
    for (final e in found.entries)
      e.key: () {
        final low = e.value
            .map((p) => rest[e.key]!.transformed3(p.clone()).y)
            .reduce(math.min);
        final up = Matrix4.inverted(rest[e.key]!)
            .rotated3(Vector3(0, math.max(0, -low), 0));
        return {
          for (final d in ways)
            e.value.reduce((a, b) => a.dot(d) >= b.dot(d) ? a : b),
        }.map((p) => p + up).toList();
      }(),
  };
}

/// [need] (a correction at each of [times]) eased in before it is needed
/// and out after, over [over] seconds, round a loop's seam too: never less
/// than [need], and no twitch where it starts or ends.
List<double> _eased(
  Float32List times,
  List<double> need,
  AnimationClip clip, {
  double over = 0.14,
}) {
  if (need.every((v) => v <= 0)) return need;
  double apart(int a, int b) {
    final d = (times[a] - times[b]).abs();
    return clip.loop ? math.min(d, (clip.duration - d).abs()) : d;
  }

  final n = need.length;
  final most = [
    for (var i = 0; i < n; i++)
      [
        for (var j = 0; j < n; j++)
          if (apart(i, j) <= over) need[j],
      ].reduce(math.max),
  ];
  return [
    for (var i = 0; i < n; i++)
      () {
        var sum = 0.0, all = 0.0;
        for (var j = 0; j < n; j++) {
          final d = apart(i, j);
          if (d > over) continue;
          final w = 0.5 + 0.5 * math.cos(math.pi * d / over) + 1e-6;
          sum += most[j] * w;
          all += w;
        }
        return sum / all;
      }(),
  ];
}

/// Keeps the shoes of the figure under [root] (as made, any size) out of
/// the floor in [clip]: a dipping foot is tipped at the ankle, as one
/// stands on the floor, by up to [most] degrees; what that leaves lifts
/// the hips. Call with the figure standing at rest.
void feetOnFloor(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip, {
  double most = 24,
}) {
  final soles = _soles(root);
  final hips = joints['hips'];
  if (soles.isEmpty || hips == null) return;
  Channel? of(Node? n, AnimPath path) {
    for (final c in clip.channels) {
      if (c.target == n && c.path == path) return c;
    }
    return null;
  }

  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();
  Vector3 lowest(Matrix4 w, List<Vector3> pts) => pts
      .map((p) => w.transformed3(p.clone()))
      .reduce((a, b) => a.y <= b.y ? a : b);
  for (final e in soles.entries) {
    final ch = of(joints[e.key], AnimPath.rotation);
    if (ch == null) continue;
    final n = ch.times.length;
    // How far the foot has to tip toes up, and toes down, at each key.
    final up = List.filled(n, 0.0), down = List.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      clip.apply(math.min(ch.times[i], clip.duration - 1e-6));
      final world = _worlds(root)[e.key]!;
      double low(double tip) =>
          lowest(world * Matrix4.rotationX(-tip), e.value).y;
      final now = low(0);
      if (now >= -1e-4) continue;
      // (whichever way helps, no further than it still does)
      var best = 0.0, depth = now;
      for (final way in [1.0, -1.0]) {
        for (var a = 1.0; a <= most; a++) {
          final y = low(way * a * math.pi / 180);
          if (y <= depth + 1e-5) break;
          depth = y;
          best = way * a * math.pi / 180;
          if (y >= 0) break;
        }
        if (best != 0) break;
      }
      best > 0 ? up[i] = best : down[i] = -best;
    }
    final u = _eased(ch.times, up, clip), d = _eased(ch.times, down, clip);
    for (var i = 0; i < n; i++) {
      final j = i * 4;
      final q =
          Quaternion(
            ch.values[j],
            ch.values[j + 1],
            ch.values[j + 2],
            ch.values[j + 3],
          ) *
          Quaternion.axisAngle(Vector3(1, 0, 0), d[i] - u[i]);
      ch.values.setAll(j, [q.x, q.y, q.z, q.w]);
    }
  }
  final travel = of(hips, AnimPath.translation);
  if (travel != null) {
    final need = List.filled(travel.times.length, 0.0);
    for (var i = 0; i < need.length; i++) {
      clip.apply(math.min(travel.times[i], clip.duration - 1e-6));
      final w = _worlds(root);
      for (final e in soles.entries) {
        need[i] = math.max(need[i], -lowest(w[e.key]!, e.value).y);
      }
    }
    final up = _eased(travel.times, need, clip);
    for (var i = 0; i < need.length; i++) {
      travel.values[i * 3 + 1] += up[i];
    }
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}
