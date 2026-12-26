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
/// left to lie as they do. [legs]: only the legs, knees and thighs
/// included, are looked at (the hands may be on the floor on purpose).
void restOnFloor(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip, {
  bool legs = false,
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
  for (var i = 0; i < travel.times.length; i++) {
    // (a loop wraps to its start at its end: stop just short)
    clip.apply(math.min(travel.times[i], clip.duration - 1e-6));
    updateSkins(root);
    var low = 0.0;
    for (final (node, v) in points) {
      low = math.min(low, node.mesh!.positions[v * 3 + 1]);
    }
    travel.values[i * 3 + 1] -= low;
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
}
