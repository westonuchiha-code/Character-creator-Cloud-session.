// The realistic bodies' two arms kept out of each other in the moves that
// swing one past the other (their fore arms are thicker, for their
// length, than those the moves were drawn on).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'moves/rig.dart';

/// The moves [armsApart] is for: the arms pass, they do not hold. (Where
/// the hands are meant to meet or lie on each other they stay as posed.)
const armsPassIn = {
  'limitStarfall', 'limitSteelRush', 'swordCut', 'swordStance', //
  'nodSway', 'leanWall',
};

/// [clip] with the upper arms turned out, about the chest's own upright,
/// for as long and as far as it takes for the fore arms and hands to pass
/// each other; eased in and out over a few pictures.
AnimationClip armsApart(AnimationClip clip, Character rig, {int fps = 30}) {
  final d = clip.duration;
  final n = math.max(2, (d * fps).ceil() + 1);
  final times = Float32List.fromList([
    for (var k = 0; k < n; k++) math.min(d, k / fps),
  ]);
  final size = rig.hipsY / rig.liftRef;
  final apart = 0.112 * size, hand = 0.10 * size;
  const sides = ['L', 'R'];
  final up = {for (final s in sides) s: rig.joints['upperArm$s']!};
  (Vector3, Vector3) reach(String s, Map<Node, Matrix4> w) {
    final wrist = w[rig.joints['hand$s']!]!;
    return (
      w[rig.joints['lowerArm$s']!]!.getTranslation(),
      wrist.transformed3(Vector3(0, -hand, 0)),
    );
  }

  final was = {
    for (final e in rig.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = rig.joints['hips']!.position.clone();
  final posed = {for (final s in sides) s: <Quaternion>[]};
  final need = List.filled(n, 0.0);
  const step = math.pi / 180, most = 32;
  for (var k = 0; k < n; k++) {
    clip.apply(math.min(times[k], d - 1e-7));
    for (final s in sides) {
      posed[s]!.add(up[s]!.rotation.clone());
    }
    for (var i = 0; i <= most; i++) {
      _turnOut(up, posed, k, i * step);
      final w = <Node, Matrix4>{};
      for (final c in rig.root.children) {
        c.visit(Matrix4.identity(), (j, m) => w[j] = m.clone());
      }
      final (a, b) = reach('L', w);
      final (p, q) = reach('R', w);
      need[k] = i * step;
      if (_between(a, b, p, q) >= apart) break;
    }
  }
  for (final e in was.entries) {
    rig.joints[e.key]!.rotation = e.value;
  }
  rig.joints['hips']!.position = at;
  if (need.every((v) => v == 0)) return clip;
  // (At least as far as each picture needs, and no sudden start.)
  final loop = clip.loop && n > 8, m = loop ? n - 1 : n;
  int on(int k) => loop ? (k % m + m) % m : k.clamp(0, m - 1);
  final wide = [
    for (var k = 0; k < m; k++)
      [for (var j = -3; j <= 3; j++) need[on(k + j)]].reduce(math.max),
  ];
  final turn = [
    for (var k = 0; k < m; k++)
      [for (var j = -3; j <= 3; j++) wide[on(k + j)]].reduce((a, b) => a + b) /
          7,
  ];
  if (loop) turn.add(turn.first);
  final keys = {for (final s in sides) s: Float32List(n * 4)};
  for (var k = 0; k < n; k++) {
    _turnOut(up, posed, k, turn[k]);
    for (final s in sides) {
      var q = up[s]!.rotation;
      final o = keys[s]!;
      if (k > 0) {
        final e = k * 4 - 4;
        if (q.x * o[e] + q.y * o[e + 1] + q.z * o[e + 2] + q.w * o[e + 3] < 0) {
          q = Quaternion(-q.x, -q.y, -q.z, -q.w);
        }
      }
      o.setAll(k * 4, [q.x, q.y, q.z, q.w]);
    }
  }
  for (final s in sides) {
    up[s]!.rotation = was['upperArm$s']!;
  }
  return AnimationClip(
    clip.name,
    [
      for (final c in clip.channels)
        if (c.path != AnimPath.rotation || !up.containsValue(c.target)) c,
      for (final s in sides)
        Channel(up[s]!, AnimPath.rotation, times, keys[s]!),
    ],
    duration: d,
    loop: clip.loop,
  );
}

/// Both upper arms as posed at key [k], turned [by] radians out.
void _turnOut(
  Map<String, Node> up,
  Map<String, List<Quaternion>> posed,
  int k,
  double by,
) {
  for (final (s, sign) in const [('L', 1.0), ('R', -1.0)]) {
    up[s]!.rotation =
        (Quaternion.axisAngle(Vector3(0, 1, 0), by * sign) * posed[s]![k])
          ..normalize();
  }
}

/// How near the lines [a]-[b] and [p]-[q] come.
double _between(Vector3 a, Vector3 b, Vector3 p, Vector3 q) {
  final u = b - a, v = q - p, w = a - p;
  final uu = u.dot(u), uv = u.dot(v), vv = v.dot(v);
  final uw = u.dot(w), vw = v.dot(w);
  final den = uu * vv - uv * uv;
  var s = den < 1e-9 ? 0.0 : ((uv * vw - vv * uw) / den).clamp(0.0, 1.0);
  final t = ((uv * s + vw) / vv).clamp(0.0, 1.0);
  s = ((uv * t - uw) / uu).clamp(0.0, 1.0);
  return (a + u * s - p - v * t).length;
}
