// The body an energy move's arms must stay out of (hand_place.dart's
// _energy): the figure's own skin and clothes, part by part, as outlines
// round each joint, and how deep a round limb is in them.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

const _rings = 24;

/// What each joint's skin belongs to (null: not kept out of).
String? _partOf(String joint) => switch (joint) {
  'neck' || 'head' => 'head',
  'hips' || 'spine' || 'chest' => joint,
  _ when joint.contains('upperLegL') => 'upperLegL',
  _ when joint.contains('upperLegR') => 'upperLegR',
  _ => null,
};

/// A limb of its own that nothing is kept out of here.
String? _limb(String joint) =>
    const ['Arm', 'hand', 'lowerLeg', 'foot'].any(joint.contains)
    ? 'limb'
    : null;

/// One part: rings round its joint's own upright, slice by slice.
class _Outline {
  _Outline(this.joint, List<Vector3> own, double slice)
    : lo = own.map((p) => p.y).reduce(math.min),
      hi = own.map((p) => p.y).reduce(math.max) {
    n = ((hi - lo) / slice).ceil().clamp(1, 60);
    step = (hi - lo) / n + 1e-9;
    mid = Float64List(n * 2);
    radius = Float64List(n * _rings)..fillRange(0, n * _rings, -1);
    final box = [
      for (var b = 0; b < n; b++)
        [double.infinity, -double.infinity, double.infinity, -double.infinity],
    ];
    int at(Vector3 p) => ((p.y - lo) / step).floor().clamp(0, n - 1);
    for (final p in own) {
      final b = box[at(p)];
      b[0] = math.min(b[0], p.x);
      b[1] = math.max(b[1], p.x);
      b[2] = math.min(b[2], p.z);
      b[3] = math.max(b[3], p.z);
    }
    for (var b = 0; b < n; b++) {
      if (box[b][0] > box[b][1]) continue;
      mid[b * 2] = (box[b][0] + box[b][1]) / 2;
      mid[b * 2 + 1] = (box[b][2] + box[b][3]) / 2;
    }
    for (final p in own) {
      final b = at(p);
      final x = p.x - mid[b * 2], z = p.z - mid[b * 2 + 1];
      final k = b * _rings + _ring(x, z);
      radius[k] = math.max(radius[k], math.sqrt(x * x + z * z));
    }
    // (a gap in a ring: from the nearest on either side)
    for (var b = 0; b < n; b++) {
      final r = radius.sublist(b * _rings, (b + 1) * _rings);
      if (r.where((v) => v >= 0).length < _rings ~/ 3) {
        radius.fillRange(b * _rings, (b + 1) * _rings, 0);
        continue;
      }
      for (var k = 0; k < _rings; k++) {
        if (r[k] >= 0) continue;
        var before = 1, after = 1;
        while (r[(k - before) % _rings] < 0) {
          before++;
        }
        while (r[(k + after) % _rings] < 0) {
          after++;
        }
        final a = r[(k - before) % _rings], c = r[(k + after) % _rings];
        radius[b * _rings + k] = a + (c - a) * before / (before + after);
      }
    }
  }

  final Node joint;
  final double lo, hi;
  bool get openBelow => joint.name == 'head';
  bool get openAbove => joint.name == 'head' || joint.name == 'chest';
  late final int n;
  late final double step;
  late final Float64List mid, radius;

  static int _ring(double x, double z) =>
      ((math.atan2(z, x) + math.pi) / (2 * math.pi) * _rings).floor() % _rings;

  double _round(int b, Vector3 p) {
    final x = p.x - mid[b * 2], z = p.z - mid[b * 2 + 1];
    return radius[b * _rings + _ring(x, z)] - math.sqrt(x * x + z * z);
  }

  /// How far inside [p] (the joint's frame) is; below 0 outside: the
  /// nearest way out, to the side or up or down to a slice it is outside
  /// of (as move_fit.dart counts it).
  double inside(Vector3 p) {
    if (p.y < lo || p.y > hi) return -1;
    final b = ((p.y - lo) / step).floor().clamp(0, n - 1);
    final r = _round(b, p);
    if (r <= 0) return r;
    // (where the next part goes on from this one, chest to waist to hips,
    // its end is no way out)
    var out = r;
    if (openBelow) out = math.min(out, p.y - lo);
    if (openAbove) out = math.min(out, hi - p.y);
    for (final way in const [-1, 1]) {
      for (var o = b + way; o >= 0 && o < n; o += way) {
        final along = ((o - b).abs() - 0.5) * step;
        if (along >= out) break;
        if (_round(o, p) <= 0) {
          out = along;
          break;
        }
      }
    }
    return out;
  }
}

/// A figure's head, trunk and thighs, for arms to be kept out of.
class EnergyBody {
  /// Read off the skin under [root]; [size]: against Juno's.
  EnergyBody(Node root, double size) {
    final own = <Node, List<Vector3>>{};
    final frame = <String, Node>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (n, _) {
        final mesh = n.mesh, skin = n.skin;
        if (mesh == null || skin == null || !n.visible) return;
        // (hair, a hat, a bag: worn, not the body itself)
        if (n.name.contains('hair') || n.name.contains('bag')) return;
        final bare = const [
          'body',
          'face',
          'head',
          'skull',
        ].any(n.name.contains);
        final per = skin.jointIndices.length ~/ mesh.vertexCount;
        final part = [for (final j in skin.joints) _partOf(j.name)];
        // (into a joint's own frame by the skin's own bind: a realistic
        // body is bound with its arms out, not as it stands at rest)
        final into = <Node, Matrix4>{};
        for (final (i, j) in skin.joints.indexed) {
          if (part[i] != j.name) continue;
          frame[j.name] = j;
          into[j] = skin.inverseBind[i];
        }
        // How much each corner follows each part.
        final follows = [
          for (var v = 0; v < mesh.vertexCount; v++)
            () {
              final sum = <String, double>{};
              for (var k = 0; k < per; k++) {
                final j = skin.jointIndices[v * per + k];
                final p = part[j] ?? _limb(skin.joints[j].name);
                if (p == null) continue;
                sum[p] = (sum[p] ?? 0) + skin.weights[v * per + k];
              }
              return sum;
            }(),
        ];
        // (the part followed most, [x] of the way from corner a to b: a
        // jacket's faces run from its hem to the chest in one)
        String? of(int a, int b, double x) {
          String? best;
          var most = 0.0;
          for (final p in {...follows[a].keys, ...follows[b].keys}) {
            final w = (follows[a][p] ?? 0) * (1 - x) + (follows[b][p] ?? 0) * x;
            if (w > most) {
              most = w;
              best = p;
            }
          }
          return into.containsKey(frame[best]) ? best : null;
        }

        Vector3 at(int v) => Vector3(
          skin.bindPositions[v * 3],
          skin.bindPositions[v * 3 + 1],
          skin.bindPositions[v * 3 + 2],
        );
        final ix = mesh.indices;
        for (var t = 0; t + 2 < ix.length; t += 3) {
          final c = [ix[t], ix[t + 1], ix[t + 2]];
          for (var k = 0; k < 3; k++) {
            final a = c[k], b = c[(k + 1) % 3];
            final pa = at(a), pb = at(b);
            final n = ((pb - pa).length / (0.03 * size)).ceil().clamp(1, 16);
            for (var i = 0; i < n; i++) {
              final p = of(a, b, i / n);
              if (p == null || (p == 'head' && !bare)) continue;
              final j = frame[p]!;
              (own[j] ??= []).add(
                into[j]!.transformed3(pa + (pb - pa) * (i / n)),
              );
            }
          }
        }
      });
    }
    for (final MapEntry(key: joint, value: points) in own.entries) {
      if (points.length < 24) continue;
      _parts.add(_Outline(joint, points, 0.025 * size));
    }
  }

  final _parts = <_Outline>[];

  /// The body as it stands in the pose [w], ready to be asked.
  List<(Matrix4, Object)> posed(Map<String, Matrix4> w) => [
    for (final p in _parts) (Matrix4.inverted(w[p.joint.name]!), p),
  ];

  /// How deep a limb [r] round is at [at], running along [way], in the
  /// body [posed]: in its head, its trunk and its thighs (0 or less:
  /// clear). Asked round its outside, not at its middle: a fore arm by
  /// the neck may still be up in the jaw.
  static List<double> depths(
    List<(Matrix4, Object)> posed,
    Vector3 at,
    Vector3 way,
    double r,
  ) {
    final most = List.filled(3, -1.0);
    final a = way.normalized();
    final u = a.cross(a.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0))
      ..normalize();
    final v = a.cross(u);
    final round = [
      for (var k = 0; k < 8; k++)
        at +
            u * (r * math.cos(k * math.pi / 4)) +
            v * (r * math.sin(k * math.pi / 4)),
    ];
    for (final (back, part) in posed) {
      part as _Outline;
      final k = part.joint.name == 'head'
          ? 0
          : part.joint.name.startsWith('upperLeg')
          ? 2
          : 1;
      for (final p in round) {
        most[k] = math.max(most[k], part.inside(back.transformed3(p.clone())));
      }
    }
    return most;
  }
}

/// The least distance between the stretches [a]-[b] and [c]-[d].
double stretchGap(Vector3 a, Vector3 b, Vector3 c, Vector3 d) {
  final u = b - a, v = d - c, w = a - c;
  final uu = u.dot(u), uv = u.dot(v), vv = v.dot(v);
  final uw = u.dot(w), vw = v.dot(w);
  final den = uu * vv - uv * uv;
  var s = den < 1e-12 ? 0.0 : ((uv * vw - vv * uw) / den).clamp(0.0, 1.0);
  final t = ((uv * s + vw) / vv).clamp(0.0, 1.0);
  s = ((uv * t - uw) / uu).clamp(0.0, 1.0);
  return (w + u * s - v * t).length;
}
