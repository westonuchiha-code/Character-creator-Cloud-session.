/// The fairy's figure reshaped into her kind of fairy: a muzzle or a
/// hooked nose drawn out of her own face, arms made longer, leaner or
/// furred, legs bent into a faun's, a bird's or an insect's. It is her own
/// skin that is moved (one surface, her own corners and weights), and her
/// joints go with it, so nothing is set onto her.
library;

import 'dart:math' as math;

import 'package:character_kit/realistic.dart' show PAtlas;
import 'package:engine3d/engine3d.dart';

import 'figure.dart';
import 'rig.dart';

double _soft(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// [v] at [x] along [k] ((place, value), ascending), eased between.
double _along(List<(double, double)> k, double x) {
  if (x <= k.first.$1) return k.first.$2;
  for (var i = 0; i + 1 < k.length; i++) {
    final (a, p) = k[i];
    final (b, q) = k[i + 1];
    if (x <= b) return p + (q - p) * _soft(a, b, x);
  }
  return k.last.$2;
}

/// How an animal's leg goes: her knee moved by [knee] (up, forward), her
/// heel lifted to [heel] of her knee's height and [back] behind; [round]
/// how thick it is against hers, from her hip (0) by her knee (1) to her
/// heel (2); [swing] how far its foot turns when hers would point.
class FairyLegShape {
  const FairyLegShape({
    required this.knee,
    required this.heel,
    required this.back,
    required this.toe,
    required this.round,
    required this.swing,
  });
  final (double, double) knee;
  final double heel, back, toe, swing;
  final List<(double, double)> round;
}

const fairyLegShapes = <String, FairyLegShape>{
  'faun': FairyLegShape(
    knee: (0.015, 0.06),
    heel: 0.56,
    back: 0.085,
    toe: 0.02,
    round: [
      (0, 1), (0.25, 1.06), (0.5, 1.2), (0.78, 1.18), (1, 1.1), //
      (1.3, 1.02), (1.7, 0.92), (2, 1.0),
    ],
    swing: 0.35,
  ),
  'bird': FairyLegShape(
    knee: (0.045, 0.07),
    heel: 0.66,
    back: 0.1,
    toe: 0.025,
    round: [
      (0, 1), (0.25, 1.08), (0.48, 1.24), (0.75, 1.16), (1, 0.98), //
      (1.3, 0.78), (1.65, 0.6), (2, 0.5),
    ],
    swing: 0.3,
  ),
  'insect': FairyLegShape(
    knee: (0.07, 0.085),
    heel: 0.3,
    back: 0.055,
    toe: 0.045,
    round: [
      (0, 1), (0.25, 0.94), (0.6, 0.78), (0.9, 0.62), (1, 0.8), //
      (1.15, 0.5), (1.7, 0.42), (2, 0.5),
    ],
    swing: 0.4,
  ),
};

/// Arms that are not a woman's.
const fairyArmShapes = {'long', 'fur', 'mantis'};

/// Faces drawn out of her own mesh.
const fairyFaceShapes = {'hag', 'beast', 'skull', 'mantis'};

class FairyShape {
  FairyShape(this.s) {
    final f = s.figure;
    bind.addAll(f.bind);
    final head = f.bind['head']!;
    _head = head;
    _size = f.top - head.y;
    final face = fairyFaceShapes.contains(s.face);
    final arm = fairyArmShapes.contains(s.hands);
    final leg = legShape;
    if (!face && !arm && leg == null) {
      body = f.body;
      return;
    }
    var m = f.body;
    if (leg != null) m = _noFeet(m);
    if (face) m = _finer(m, 0.15);
    if (s.face == 'beast') m = _finer(m, 0.1);
    final pos = List.of(m.pos);
    final moved = List.filled(m.count, false);
    void put(int i, Vector3 p) {
      if ((p - m.at(i)).length < 1e-5) return;
      moved[i] = true;
      pos[i * 3] = p.x;
      pos[i * 3 + 1] = p.y;
      pos[i * 3 + 2] = p.z;
    }

    for (final side in const ['L', 'R']) {
      if (arm) {
        for (final j in const ['lowerArm', 'hand']) {
          bind['$j$side'] = armAt(f.bind['$j$side']!, side);
        }
      }
      if (leg != null) {
        bind['lowerLeg$side'] = legAt(f.bind['lowerLeg$side']!, side);
        bind['foot$side'] = legAt(f.bind['foot$side']!, side);
      }
    }
    for (final i in m.idx.toSet()) {
      var arms = 0.0;
      for (var q = 0; q < 4; q++) {
        final j = m.joints[i * 4 + q];
        // (Her arms are joints 5 to 10 of the characters'.)
        if (j >= 5 && j <= 10) arms += m.weights[i * 4 + q];
      }
      final p = m.at(i);
      if (face && p.y > head.y - 0.25 * _size && arms < 0.1) {
        put(i, faceAt(p));
      } else if (arm && arms > 0) {
        put(i, armAt(p, p.x > 0 ? 'L' : 'R'));
      } else if (leg != null && arms == 0 && p.y < f.bind['upperLegL']!.y) {
        put(i, legAt(p, p.x > 0 ? 'L' : 'R'));
      }
    }
    body = _lit(
      FigureMesh(pos, m.nor, m.uv, m.joints, m.weights, m.idx),
      moved,
    );
  }

  final FairySpec s;

  /// Where her joints are, reshaped (metres, full-sized).
  final bind = <String, Vector3>{};
  late final FigureMesh body;
  late final Vector3 _head;
  late final double _size;
  FairyLegShape? get legShape => fairyLegShapes[s.legs];

  // ---------------------------------------------------------------- face

  /// A place on her head in heads: across, up from her jaw, forward.
  Vector3 inHead(Vector3 p) => (p - _head) / _size;
  Vector3 fromHead(Vector3 h) => _head + h * _size;

  /// The foremost point of her reshaped face [x] across and [y] up, in heads.
  Vector3 onFace(double x, double y) {
    final at = fromHead(Vector3(x, y, 0));
    var best = -double.infinity;
    final t = body.idx;
    for (var i = 0; i + 2 < t.length; i += 3) {
      final a = body.at(t[i]), b = body.at(t[i + 1]), c = body.at(t[i + 2]);
      final d = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
      if (d.abs() < 1e-12) continue;
      final u = ((b.y - c.y) * (at.x - c.x) + (c.x - b.x) * (at.y - c.y)) / d;
      final v = ((c.y - a.y) * (at.x - c.x) + (a.x - c.x) * (at.y - c.y)) / d;
      if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
      best = math.max(best, u * a.z + v * b.z + (1 - u - v) * c.z);
    }
    return Vector3(at.x, at.y, best.isFinite ? best : at.z + 0.5 * _size);
  }

  /// How high a muzzle's mouth is, [x] from its middle: down from under
  /// her nose, and up again along her cheeks.
  static double beastMouth(double x) => x < 0.1
      ? 0.2 - 0.055 * math.sin(math.pi / 2 * x / 0.1)
      : 0.145 + 2.6 * (x - 0.1) * (x - 0.1);

  /// Where [p] of her head goes.
  Vector3 faceAt(Vector3 p) {
    final h = inHead(p), x = h.x.abs(), side = h.x < 0 ? -1.0 : 1.0;
    final front = _soft(0.1, 0.42, h.z);
    var dx = 0.0, dy = 0.0, dz = 0.0;
    void push(
      double cx,
      double cy,
      double rx,
      double ry, {
      double out = 0,
      double up = 0,
      double wide = 0,
      bool blunt = false,
    }) {
      final a = (x - cx) / rx, b = (h.y - cy) / ry;
      final r = a * a + b * b;
      final k = math.exp(blunt ? -r * r : -r) * front;
      dz += out * k;
      dy += up * k;
      dx += wide * k;
    }

    switch (s.face) {
      case 'hag':
        // A nose hooked down toward a chin that turns up to meet it.
        push(0, 0.46, 0.07, 0.09, out: 0.2);
        push(0, 0.33, 0.08, 0.08, out: 0.24, up: -0.2);
        push(0, 0.01, 0.12, 0.09, out: 0.24, up: 0.03);
        push(0, 0.17, 0.16, 0.05, out: -0.07);
        push(0.25, 0.2, 0.09, 0.1, out: -0.08, wide: -0.03);
        push(0.25, 0.43, 0.08, 0.07, out: 0.05, wide: 0.03);
        push(0.17, 0.71, 0.13, 0.06, out: 0.07);
      case 'beast':
        // A short muzzle, her nose at its end.
        // (Blunt: as far out at its sides as in its middle.)
        push(0, 0.2, 0.165, 0.15, out: 0.36, blunt: true);
        push(0, 0.38, 0.11, 0.11, out: 0.14, up: 0.02);
        push(0, 0.5, 0.1, 0.07, out: 0.12);
        push(0, 0.0, 0.13, 0.08, out: 0.12, up: 0.1);
        // The line of her mouth, drawn in.
        dz -=
            0.055 *
            front *
            math.exp(-math.pow((h.y - beastMouth(x)) / 0.032, 2)) *
            _soft(0.27, 0.2, x);
        push(0.27, 0.2, 0.1, 0.13, out: -0.05, wide: -0.04);
        push(0.26, 0.5, 0.1, 0.08, out: 0.03, wide: 0.05);
        push(0.17, 0.72, 0.12, 0.06, out: 0.04, up: 0.03);
      case 'skull':
        push(0.2, 0.6, 0.11, 0.1, out: -0.13);
        push(0, 0.33, 0.085, 0.1, out: -0.2, up: 0.03);
        push(0.27, 0.22, 0.09, 0.12, out: -0.12, wide: -0.07);
        push(0.28, 0.43, 0.08, 0.06, out: 0.06, wide: 0.05);
        push(0, 0.17, 0.15, 0.07, out: 0.05);
        push(0, 0.0, 0.13, 0.07, out: 0.03);
        push(0.17, 0.74, 0.14, 0.05, out: 0.06);
      case 'mantis':
        // Broad over the eyes, down to a point of a chin.
        push(0, 0.33, 0.09, 0.12, out: -0.13);
        push(0, 0.17, 0.12, 0.09, out: 0.02);
        push(0, 0.0, 0.1, 0.09, out: 0.07, up: -0.1);
        final k = _along(const [
          (-0.25, 1.0), (-0.06, 0.5), (0.1, 0.52), (0.3, 0.78), //
          (0.55, 1.2), (0.75, 1.16), (0.95, 1.0),
        ], h.y);
        // (Not so broad under hair, or her temples come through it.)
        dx +=
            x * ((s.hasHair ? math.min(k, 1) : k) - 1) * _soft(-0.3, 0.15, h.z);
    }
    return fromHead(h + Vector3(dx * side, dy, dz));
  }

  /// The middle of her eye on [side] (1 left, -1 right) and the way it
  /// looks.
  (Vector3, Vector3) eye(double side) {
    final wide = s.face == 'mantis' ? 0.22 : 0.2;
    final h = Vector3(side * wide, 0.6, 0.53);
    return (
      fairyFaceShapes.contains(s.face) ? faceAt(fromHead(h)) : fromHead(h),
      Vector3(side * 0.34, 0.06, 0.94).normalized(),
    );
  }

  double get headSize => _size;

  // ---------------------------------------------------------------- arms

  /// Where [p] of her [side] arm goes.
  Vector3 armAt(Vector3 p, String side) {
    final b = s.figure.bind;
    final sh = b['upperArm$side']!, el = b['lowerArm$side']!;
    final wr = b['hand$side']!;
    final d = (wr - sh).normalized();
    final q = (p - sh).dot(d), e = (el - sh).dot(d), w = (wr - sh).dot(d);
    if (q <= 0) return p;
    final out = p - sh - d * q;
    // Along it: her elbow, wrist, knuckles and finger ends.
    final (fore, fingers, round) = switch (s.hands) {
      'long' => (
        1.34,
        1.95,
        const [
          (0.0, 1.0), (0.3, 0.9), (0.75, 0.8), (1.0, 1.0), //
          (1.3, 0.78), (1.75, 0.68), (2.0, 0.95), (2.4, 1.1), (3.0, 1.0),
        ],
      ),
      'fur' => (
        1.06,
        1.15,
        const [
          (0.0, 1.0), (0.3, 1.0), (0.8, 1.12), (1.0, 1.3), //
          (1.4, 1.42), (1.85, 1.3), (2.1, 1.2), (3.0, 1.12),
        ],
      ),
      _ => (
        1.22,
        0.5,
        const [
          (0.0, 1.0), (0.3, 0.9), (0.8, 0.72), (1.0, 0.85), //
          (1.25, 1.35), (1.6, 1.1), (1.95, 0.8), (2.2, 0.5), (3.0, 0.12),
        ],
      ),
    };
    const palm = 0.08;
    final t = q <= e
        ? q / e
        : q <= w
        ? 1 + (q - e) / (w - e)
        : 2 + (q - w) / 0.18;
    final to = q <= e
        ? q
        : q <= w
        ? e + (q - e) * fore
        : e +
              (w - e) * fore +
              math.min(q - w, palm) +
              math.max(0.0, q - w - palm) * fingers;
    return sh + d * to + out * _along(round, t);
  }

  // ---------------------------------------------------------------- legs

  /// Where the middle of her [side] leg is, [t] down it (0 hip, 1 knee,
  /// 2 heel): hers, and reshaped.
  (Vector3, Vector3) _legLine(double t, String side) {
    final b = s.figure.bind, l = legShape!;
    final h = b['upperLeg$side']!, k = b['lowerLeg$side']!;
    final a = b['foot$side']!;
    final k1 = k + Vector3(0, l.knee.$1, l.knee.$2);
    final a1 = Vector3(a.x, k.y * l.heel, -l.back);
    if (t <= 1) {
      final on = h + (k - h) * t;
      final to = h + (k1 - h) * t;
      // (Out of her hip without a corner.)
      to.z = k1.z * t * _soft(-0.35, 0.8, t);
      return (on, to);
    }
    return (k + (a - k) * (t - 1), k1 + (a1 - k1) * (t - 1));
  }

  Vector3 legAt(Vector3 p, String side) {
    final b = s.figure.bind;
    final h = b['upperLeg$side']!.y, k = b['lowerLeg$side']!.y;
    final a = b['foot$side']!.y;
    final t = p.y >= k ? (h - p.y) / (h - k) : 1 + (k - p.y) / (k - a);
    if (t <= 0) return p;
    final (on, to) = _legLine(math.min(t, 2), side);
    // (Her thighs part as they thicken: each about its own middle.)
    return to + (p - on) * legRound(t) - Vector3(0, p.y < a ? p.y - a : 0, 0);
  }

  /// The middle of her reshaped leg [t] down it.
  Vector3 legMiddle(double t, String side) => _legLine(math.min(t, 2), side).$2;

  /// How thick her leg is against her own at [t] down it.
  double legRound(double t) => _along(legShape!.round, t);

  /// Her skirt goes with her thighs: how far forward they are at height
  /// [y], and how much wider.
  (double, double) underSkirt(double y) {
    if (legShape == null) return (0, 1);
    final b = s.figure.bind;
    final h = b['upperLegL']!.y, k = b['lowerLegL']!.y;
    final t = ((h - y) / (h - k)).clamp(0.0, 1.0);
    final (on, to) = _legLine(t, 'L');
    return (to.z - on.z, math.max(1, 1 + (legRound(t) - 1) * 0.5));
  }

  /// Her feet go: an animal's leg grows its own.
  static FigureMesh _noFeet(FigureMesh m) {
    const s = PAtlas.size;
    bool foot(int i) {
      final u = m.uv[i * 2] * s, v = m.uv[i * 2 + 1] * s;
      bool on(double x, double y, double w, double h) =>
          u >= x - 0.5 && u <= x + w + 0.5 && v >= y - 0.5 && v <= y + h + 0.5;
      const a = PAtlas.shoe, b = PAtlas.heel;
      return on(a.x, a.y, a.w, a.h) || on(b.x, b.y, b.w, b.h);
    }

    return FigureMesh(m.pos, m.nor, m.uv, m.joints, m.weights, [
      for (var t = 0; t < m.idx.length; t += 3)
        if (!(foot(m.idx[t]) && foot(m.idx[t + 1]) && foot(m.idx[t + 2])))
          for (var k = 0; k < 3; k++) m.idx[t + k],
    ]);
  }

  // ------------------------------------------------------- finer, and lit

  /// The long edges of her face cut in half, so it has corners to shape.
  FigureMesh _finer(FigureMesh m, double long) {
    final pos = List.of(m.pos), nor = List.of(m.nor), uv = List.of(m.uv);
    final joints = List.of(m.joints), weights = List.of(m.weights);
    bool on(int i) {
      final h = inHead(m.at(i));
      // (The second time only the end of a muzzle and its mouth.)
      if (long < 0.15) {
        return h.z > 0.5 && h.y > 0.04 && h.y < 0.44 && h.x.abs() < 0.25;
      }
      final top = s.face == 'beast' ? 0.54 : 0.68;
      return h.z > 0.3 && h.y > -0.12 && h.y < top && h.x.abs() < 0.36;
    }

    final cut = <(int, int), int>{};
    int? half(int a, int b) {
      if (!on(a) || !on(b)) return null;
      if ((m.at(a) - m.at(b)).length < long * _size) return null;
      return cut.putIfAbsent(a < b ? (a, b) : (b, a), () {
        final n = pos.length ~/ 3;
        for (var q = 0; q < 3; q++) {
          pos.add((m.pos[a * 3 + q] + m.pos[b * 3 + q]) / 2);
          nor.add((m.nor[a * 3 + q] + m.nor[b * 3 + q]) / 2);
        }
        for (var q = 0; q < 2; q++) {
          uv.add((m.uv[a * 2 + q] + m.uv[b * 2 + q]) / 2);
        }
        final by = <int, double>{};
        for (final i in [a, b]) {
          for (var q = 0; q < 4; q++) {
            final w = m.weights[i * 4 + q] / 2;
            if (w > 0) {
              by.update(m.joints[i * 4 + q], (o) => o + w, ifAbsent: () => w);
            }
          }
        }
        final top = by.entries.toList()
          ..sort((x, y) => y.value.compareTo(x.value));
        for (var q = 0; q < 4; q++) {
          joints.add(q < top.length ? top[q].key : 0);
          weights.add(q < top.length ? top[q].value : 0);
        }
        return n;
      });
    }

    final idx = <int>[];
    for (var t = 0; t < m.idx.length; t += 3) {
      final c = [m.idx[t], m.idx[t + 1], m.idx[t + 2]];
      final h = [for (var k = 0; k < 3; k++) half(c[k], c[(k + 1) % 3])];
      final n = h.where((e) => e != null).length;
      if (n == 0) {
        idx.addAll(c);
      } else if (n == 3) {
        idx.addAll([c[0], h[0]!, h[2]!, h[0]!, c[1], h[1]!]);
        idx.addAll([h[2]!, h[1]!, c[2], h[0]!, h[1]!, h[2]!]);
      } else if (n == 1) {
        final k = h.indexWhere((e) => e != null);
        final (a, b, d) = (c[k], c[(k + 1) % 3], c[(k + 2) % 3]);
        idx.addAll([a, h[k]!, d, h[k]!, b, d]);
      } else {
        final k = h.indexWhere((e) => e == null);
        // (The whole edge runs from a to b.)
        final (a, b, d) = (c[k], c[(k + 1) % 3], c[(k + 2) % 3]);
        final x = h[(k + 1) % 3]!, y = h[(k + 2) % 3]!;
        idx.addAll([a, b, x, a, x, y, y, x, d]);
      }
    }
    return FigureMesh(pos, nor, uv, joints, weights, idx);
  }

  /// [m] with new normals where its corners [moved].
  static FigureMesh _lit(FigureMesh m, List<bool> moved) {
    (int, int, int) key(int i) {
      final p = m.at(i);
      return ((p.x * 1e5).round(), (p.y * 1e5).round(), (p.z * 1e5).round());
    }

    final sum = <(int, int, int), Vector3>{};
    for (var t = 0; t < m.idx.length; t += 3) {
      final a = m.at(m.idx[t]), b = m.at(m.idx[t + 1]), c = m.at(m.idx[t + 2]);
      final n = (b - a).cross(c - a);
      for (var k = 0; k < 3; k++) {
        sum.update(key(m.idx[t + k]), (o) => o + n, ifAbsent: () => n.clone());
      }
    }
    final nor = List.of(m.nor);
    for (final i in m.idx.toSet()) {
      final n = sum[key(i)]!;
      if (!moved[i] || n.length < 1e-12) continue;
      n.normalize();
      // (The figure's triangles may wind either way: as it was lit.)
      final was = m.normal(i);
      final k = n.dot(was) < 0 ? -1.0 : 1.0;
      nor[i * 3] = n.x * k;
      nor[i * 3 + 1] = n.y * k;
      nor[i * 3 + 2] = n.z * k;
    }
    return FigureMesh(m.pos, nor, m.uv, m.joints, m.weights, m.idx);
  }
}
