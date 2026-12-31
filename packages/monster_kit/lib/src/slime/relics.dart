/// What a jelly has swallowed and is digesting: real things from the other
/// creators (the wardrobe's helmet, breastplate and greave, the weapon
/// maker's sword and shield), rusted with the photo tiles, and an old skull.
/// Each is one low-detail model with a patch of the slime's page of its own,
/// and can be whole, part eaten or mostly gone: eaten in from one corner, to
/// a ragged edge.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart' show chestTileData;

import 'spec.dart' show slimeHash;

/// The things there are, each with its patch of the slime's page (texels).
const relicPatches = <String, TexRect>{
  'oldSkull': TexRect(0, 80, 48, 48),
  'helmet': TexRect(48, 80, 40, 24),
  'breastplate': TexRect(48, 104, 40, 24),
  'shield': TexRect(88, 80, 40, 20),
  'relicSword': TexRect(88, 100, 40, 12),
  'greave': TexRect(88, 112, 20, 16),
};

/// How far a thing is digested.
const relicWhole = 0, relicPart = 1, relicMost = 2;

/// One swallowed thing: its triangles (its longest side 1 long, its middle at
/// 0), each corner's place on its patch (0..1).
class Relic {
  Relic._(this.id, this.corners, this.uvs, this.jaw, this.shell, this._skin);
  final String id;

  /// Three corners a triangle.
  final List<Vector3> corners;
  final List<(double, double)> uvs;

  /// Whether each triangle is its lower jaw's.
  final List<bool> jaw;

  /// Hollow: its inside shows where it is eaten away.
  final bool shell;

  /// Its own colours, from the creator it comes out of (none: the skull).
  final (Uint32List, int, int)? _skin;

  int get triangles => corners.length ~/ 3;

  static final _made = <String, Relic>{};
  static Relic of(String id) => _made[id] ??= _make(id);

  // Where it is eaten: a share 0 (the last to go) .. 1 (the first).
  late final Vector3 _corner = switch (id) {
    'oldSkull' => Vector3(-0.75, 0.6, -0.35),
    'helmet' => Vector3(0.7, 0.5, 0.5),
    'breastplate' => Vector3(-0.8, 0.7, 0.3),
    'shield' => Vector3(0.7, 0, -0.7),
    'relicSword' => Vector3(1, 0, 0.12),
    _ => Vector3(0.3, 0.9, 0.3),
  }.normalized();

  double _eat(Vector3 p) {
    var n = 0.0, amp = 0.5;
    var f = 5.0;
    for (var o = 0; o < 3; o++) {
      n += amp * (_noise3(p * f, 7 + o) - 0.5);
      f *= 2.3;
      amp *= 0.55;
    }
    return p.dot(_corner) + n * 0.42;
  }

  // (How much of it is eaten at each stage, by its area.)
  late final List<double> _fronts = () {
    final all = <(double, double)>[];
    var area = 0.0;
    for (var t = 0; t < triangles; t++) {
      final a = corners[t * 3], b = corners[t * 3 + 1], c = corners[t * 3 + 2];
      final one = (b - a).cross(c - a).length / 6;
      for (final p in [
        (a * 2 + b + c) / 4,
        (a + b * 2 + c) / 4,
        (a + b + c * 2) / 4,
      ]) {
        all.add((_eat(p), one));
        area += one;
      }
    }
    all.sort((x, y) => y.$1.compareTo(x.$1));
    double at(double share) {
      var sum = 0.0;
      for (final (e, w) in all) {
        sum += w;
        if (sum >= area * share) return e;
      }
      return all.last.$1;
    }

    return [double.infinity, at(0.3), at(0.66)];
  }();

  /// How far inside what is left of it [p] is at [stage]: under 0 eaten away.
  double left(Vector3 p, int stage) =>
      stage == relicWhole ? 1 : _fronts[stage] - _eat(p);

  /// The triangles with anything left of them at [stage].
  Iterable<int> kept(int stage, {bool withJaw = true}) sync* {
    for (var t = 0; t < triangles; t++) {
      if (jaw[t] && !withJaw) continue;
      if (stage == relicWhole) {
        yield t;
        continue;
      }
      final a = corners[t * 3], b = corners[t * 3 + 1], c = corners[t * 3 + 2];
      var any = false;
      const n = 6;
      for (var i = 0; i <= n && !any; i++) {
        for (var j = 0; j <= n - i && !any; j++) {
          final p = a * (i / n) + b * (j / n) + c * ((n - i - j) / n);
          any = left(p, stage) > -0.02;
        }
      }
      if (any) yield t;
    }
  }

  final _hulls = <bool, List<Vector3>>{};

  /// The corners that stick out the furthest, whichever way it is turned.
  List<Vector3> hull(bool withJaw) => _hulls[withJaw] ??= () {
    final all = [
      for (final t in kept(relicWhole, withJaw: withJaw))
        for (var k = 0; k < 3; k++) corners[t * 3 + k],
    ];
    final out = <Vector3>{};
    for (var i = 0; i < 90; i++) {
      final y = 1 - 2 * (i + 0.5) / 90, r = math.sqrt(1 - y * y);
      final d = Vector3(
        r * math.cos(i * 2.39996),
        y,
        r * math.sin(i * 2.39996),
      );
      out.add(all.reduce((a, b) => a.dot(d) >= b.dot(d) ? a : b));
    }
    return out.toList();
  }();

  // Where each spot of its patch is on it.
  final _maps = <(int, int), List<Vector3?>>{};
  List<Vector3?> _map(int w, int h) => _maps[(w, h)] ??= () {
    final out = List<Vector3?>.filled(w * h, null);
    for (var t = 0; t < triangles; t++) {
      final (u0, v0) = uvs[t * 3];
      final (u1, v1) = uvs[t * 3 + 1];
      final (u2, v2) = uvs[t * 3 + 2];
      final x0 = u0 * w, y0 = v0 * h, x1 = u1 * w, y1 = v1 * h;
      final x2 = u2 * w, y2 = v2 * h;
      final d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
      if (d.abs() < 1e-9) continue;
      final xa = math.min(x0, math.min(x1, x2)).floor().clamp(0, w - 1);
      final xb = math.max(x0, math.max(x1, x2)).ceil().clamp(0, w - 1);
      final ya = math.min(y0, math.min(y1, y2)).floor().clamp(0, h - 1);
      final yb = math.max(y0, math.max(y1, y2)).ceil().clamp(0, h - 1);
      for (var y = ya; y <= yb; y++) {
        for (var x = xa; x <= xb; x++) {
          final px = x + 0.5, py = y + 0.5;
          final b = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / d;
          final c = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / d;
          if (b < -1e-6 || c < -1e-6 || b + c > 1 + 1e-6) continue;
          out[y * w + x] =
              corners[t * 3] * (1 - b - c) +
              corners[t * 3 + 1] * b +
              corners[t * 3 + 2] * c;
        }
      }
    }
    // (The spots round it as the nearest on it, so no gap shows at a seam.)
    for (var pass = 0; pass < 6; pass++) {
      final was = List.of(out);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (was[y * w + x] != null) continue;
          for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final qx = x + dx, qy = y + dy;
            if (qx < 0 || qy < 0 || qx >= w || qy >= h) continue;
            final q = was[qy * w + qx];
            if (q != null) {
              out[y * w + x] = q;
              break;
            }
          }
        }
      }
    }
    return out;
  }();

  /// Its patch of the page, [w] x [h], eaten as far as [stage] (0 where
  /// nothing is left); [bone] the colour of its bone, [steel] what its steel
  /// is tinted with.
  Uint32List paint(
    int w,
    int h,
    int stage, {
    required int bone,
    required int steel,
  }) {
    final map = _map(w, h);
    final out = Uint32List(w * h);
    final texel = 1 / math.max(w, h);
    for (var i = 0; i < out.length; i++) {
      final p = map[i];
      final x = i % w, y = i ~/ w;
      if (p == null) {
        out[i] = 0xFF2A2018;
        continue;
      }
      final keep = left(p, stage);
      if (keep < 0) continue;
      var c = _skin == null
          ? _boneAt(p, (x + 0.5) / w, (y + 0.5) / h, x, y, bone)
          : _rustAt(p, _own((x + 0.5) / w, (y + 0.5) / h), x, y, steel, stage);
      // (Eaten thin and pale at the very edge, scorched behind it.)
      if (keep < 0.13) {
        final k = keep / 0.13;
        c = mixColor(
          c,
          _skin == null ? 0xFF3C2410 : 0xFF2A130A,
          0.75 * (1 - k),
        );
        if (keep < math.max(0.022, texel * 0.9)) {
          c = mixColor(c, _skin == null ? 0xFFF2E4B8 : 0xFFD8743A, 0.6);
        }
      }
      out[i] = c;
    }
    return out;
  }

  int _own(double u, double v) {
    final (px, w, h) = _skin!;
    final x = (u * w).floor().clamp(0, w - 1),
        y = (v * h).floor().clamp(0, h - 1);
    return 0xFF000000 | px[y * w + x];
  }
}

final _greys = <String, (int, int, Uint8List)>{};

/// A photo tile's grain at ([x], [y]): -1 .. 1.
double _grain(String id, int x, int y) {
  final (w, h, g) = _greys[id] ??= () {
    final (w, h, d) = chestTileData[id] ?? weaponTileData[id]!;
    return (w, h, base64Decode(d));
  }();
  return ((g[(y % h) * w + x % w] - 128) / 128).clamp(-1.0, 1.0);
}

int _lift(int c, double k) => k < 0
    ? mixColor(c, 0xFF000000, (-k).clamp(0.0, 1.0) * 0.65)
    : mixColor(c, 0xFFFFFFFF, k.clamp(0.0, 1.0) * 0.5);

double _soft(double x, double a, double b) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _noise3(Vector3 p, int seed) {
  final x = p.x + 40, y = p.y + 40, z = p.z + 40;
  final x0 = x.floor(), y0 = y.floor(), z0 = z.floor();
  double s(double t) => t * t * (3 - 2 * t);
  final fx = s(x - x0), fy = s(y - y0), fz = s(z - z0);
  double h(int i, int j, int k) =>
      slimeHash((x0 + i) * 31 + (z0 + k) * 57, y0 + j, seed);
  double l(double a, double b, double t) => a + (b - a) * t;
  return l(
    l(l(h(0, 0, 0), h(1, 0, 0), fx), l(h(0, 1, 0), h(1, 1, 0), fx), fy),
    l(l(h(0, 0, 1), h(1, 0, 1), fx), l(h(0, 1, 1), h(1, 1, 1), fx), fy),
    fz,
  );
}

/// Its own colour gone to rust: the rust tile's grain where it has taken, the
/// iron one's where bare metal is left.
int _rustAt(Vector3 p, int own, int x, int y, int steel, int stage) {
  final bare = _lift(
    mixColor(shadeColor(own, 0.78), steel, 0.2),
    _grain('iron', x, y) * 0.55,
  );
  final where =
      0.62 * _noise3(p * 4.2, 3) +
      0.38 * _noise3(p * 11, 4) +
      _grain('rust', x, y) * 0.16;
  final much = _soft(where, 0.56 - 0.05 * stage, 0.4 - 0.05 * stage);
  final red = _lift(
    mixColor(0xFF7A3418, 0xFFB45A24, _noise3(p * 7, 9)),
    _grain('rust', x, y) * 0.9,
  );
  return mixColor(bare, red, 0.92 * (1 - 0.85 * much));
}

// ------------------------------------------------------------- the skull

/// The skull's rings from its crown to its teeth: how high, half how wide,
/// how far to its front and to its back.
const _skullRings = [
  (0.500, 0.00, 0.00, 0.00),
  (0.478, 0.16, 0.15, 0.20),
  (0.400, 0.275, 0.29, 0.36),
  (0.270, 0.345, 0.375, 0.46),
  (0.140, 0.362, 0.415, 0.495),
  (0.055, 0.350, 0.430, 0.500),
  (-0.020, 0.335, 0.400, 0.490),
  (-0.090, 0.325, 0.385, 0.455),
  (-0.160, 0.310, 0.385, 0.380),
  (-0.225, 0.235, 0.395, 0.260),
  (-0.290, 0.180, 0.405, 0.110),
  (-0.355, 0.165, 0.395, 0.040),
];

/// What puts its middle, with its jaw on, at 0.
const _skullUp = 0.05;

/// The skull's surface at ring [r] (a share between two is one between) and
/// way round [a] (0 its front).
Vector3 _skullAt(double r, double a) {
  final i = r.floor().clamp(0, _skullRings.length - 2);
  final f = r - i;
  final (y0, w0, f0, b0) = _skullRings[i];
  final (y1, w1, f1, b1) = _skullRings[i + 1];
  double l(double p, double q) => p + (q - p) * f;
  final w = l(w0, w1), y = l(y0, y1);
  final s = math.sin(a), c = math.cos(a);
  // (A face is flatter than a round.)
  final flat = _soft(y, 0.2, -0.05) * (c > 0 ? 1 : 0);
  final z =
      (c > 0 ? l(f0, f1) : l(b0, b1)) *
      c.sign *
      math.pow(c.abs(), 1 - 0.32 * flat);
  final p = Vector3(w * s, y, z.toDouble());
  if (p.z <= 0) return p;
  double hump(double x, double y, double rx, double ry) {
    final dx = (p.x.abs() - x) / rx, dy = (p.y - y) / ry;
    return math.exp(-(dx * dx + dy * dy));
  }

  // Its brow, cheekbones and temples; its eyes and nose sunk in.
  p.z += 0.035 * hump(0.13, 0.055, 0.12, 0.035);
  p.z += 0.03 * hump(0.22, -0.13, 0.08, 0.045);
  p.x += 0.045 * p.x.sign * hump(0.32, -0.115, 0.09, 0.045);
  p.x -= 0.04 * p.x.sign * hump(0.34, 0.03, 0.05, 0.08);
  p.z -= 0.17 * _socket(p) + 0.09 * _nose(p);
  return p;
}

/// 1 deep in an eye socket .. 0 out of it.
double _socket(Vector3 p) {
  final dx = (p.x.abs() - 0.152) / 0.098,
      dy = (p.y + 0.04 + 0.12 * (p.x.abs() - 0.15)) / 0.078;
  return _soft(math.sqrt(dx * dx + dy * dy), 1.15, 0.6);
}

/// 1 in the nose's hole .. 0 out of it (narrow on top, wide below).
double _nose(Vector3 p) {
  final t = ((p.y + 0.095) / -0.115).clamp(-0.4, 1.4);
  final wide = 0.018 + 0.05 * t.clamp(0.0, 1.0);
  final dx = p.x.abs() / wide;
  final dy = t < 0 ? -t * 4 : (t > 1 ? (t - 1) * 5 : 0.0);
  return _soft(math.sqrt(dx * dx + dy * dy), 1.2, 0.75);
}

/// Old bone at [p]: honey brown over the owner's bone colour, the bone tile's
/// grain, cracks and grime; dark in its sockets.
int _boneAt(Vector3 at, double u, double v, int x, int y, int bone) {
  if (v > 0.925 && u > 0.81) return 0xFF1C1009;
  if (v > 0.82 && u > 0.81) {
    final c = mixColor(bone, 0xFFD8B070, 0.35);
    return _lift(
      shadeColor(c, 0.72 + 0.4 * _soft(v, 0.835, 0.9)),
      _grain('bone', x, y) * 0.25,
    );
  }
  // (As it was sculpted, before its middle was put at 0.)
  final p = at - Vector3(0, _skullUp, 0);
  final stain = 0.6 * _noise3(p * 3.1, 21) + 0.4 * _noise3(p * 8, 22);
  var c = mixColor(bone, 0xFF9A6428, 0.25 + 0.6 * _soft(stain, 0.35, 0.68));
  c = mixColor(c, 0xFF4A2C14, 0.55 * _soft(_noise3(p * 5.5, 23), 0.56, 0.78));
  c = _lift(c, _grain('bone', x, y) * 0.6);
  // (Lighter on top, dirt gathered low.)
  c = shadeColor(c, 0.92 + 0.22 * _soft(p.y, -0.2, 0.4));
  // Cracks: down from the crown, round the cheek, and the seam over the top.
  double line(double d, double w) => _soft(d.abs(), w, w * 0.3);
  final jag =
      0.05 * (_noise3(p * 16, 31) - 0.5) + 0.09 * (_noise3(p * 6, 32) - 0.5);
  var crack = 0.0;
  if (p.y > 0.06) {
    crack = math.max(
      crack,
      line(p.x - 0.09 - 0.25 * (p.y - 0.06) + jag * 1.6, 0.011) *
          (p.z > 0.05 ? 1 : 0),
    );
    crack = math.max(crack, 0.7 * line(p.z + 0.1 + jag * 1.4, 0.012));
  }
  if (p.z > 0.1 && p.y < -0.06 && p.y > -0.3) {
    crack = math.max(
      crack,
      0.9 * line(p.x + 0.1 + 0.5 * (p.y + 0.15) + jag, 0.009),
    );
    crack = math.max(
      crack,
      0.8 *
          line(p.y + 0.2 - 0.3 * (p.x - 0.1) + jag, 0.009) *
          (p.x > 0.05 ? 1 : 0),
    );
  }
  c = mixColor(c, 0xFF1E1008, 0.8 * crack);
  // A small hole in its brow.
  final hole = math.sqrt(math.pow(p.x - 0.2, 2) + math.pow(p.y - 0.17, 2));
  if (p.z > 0.1) c = mixColor(c, 0xFF120A06, _soft(hole, 0.032, 0.018));
  if (p.z > 0.05) {
    // (Its rims catch the light, its hollows go dark.)
    final e = math.max(_socket(p), _nose(p));
    c = mixColor(
      c,
      mixColor(bone, 0xFFC89048, 0.4),
      0.35 * _soft(e, 0.02, 0.2) * (1 - e),
    );
    c = mixColor(c, 0xFF140B06, 0.96 * _soft(e, 0.25, 0.7));
    // The roots of its teeth.
    if (p.y < -0.26 && p.z > 0.2) {
      final a = math.atan2(p.x, p.z - 0.12);
      c = mixColor(
        c,
        0xFF3A2010,
        0.5 * _soft(math.sin(a * 21).abs(), 0.35, 0.05),
      );
    }
  }
  return c;
}

Relic _skull() {
  final pts = <Vector3>[], uv = <(double, double)>[], jaw = <bool>[];
  void tri(List<Vector3> p, List<(double, double)> q, bool j) {
    for (var i = 0; i < 3; i++) {
      pts.add(p[i]);
      uv.add(q[i]);
    }
    jaw.add(j);
  }

  void quad(List<Vector3> p, List<(double, double)> q, Vector3 inside, bool j) {
    for (final f in const [
      [0, 1, 2],
      [0, 2, 3],
    ]) {
      var o = f;
      final n = (p[f[1]] - p[f[0]]).cross(p[f[2]] - p[f[0]]);
      if (n.length < 1e-9) continue;
      if (n.dot((p[f[0]] + p[f[1]] + p[f[2]]) / 3 - inside) < 0) {
        o = [f[0], f[2], f[1]];
      }
      tri([for (final i in o) p[i]], [for (final i in o) q[i]], j);
    }
  }

  // The skull itself: closest together over its face.
  const ways = [
    -math.pi, -2.45, -1.9, -1.42, -1.02, -0.74, -0.5, -0.28, -0.1, //
    0.1, 0.28, 0.5, 0.74, 1.02, 1.42, 1.9, 2.45, math.pi,
  ];
  const top = 0.80;
  final rows = _skullRings.length - 1;
  // (By the way round it, widened over its face.)
  double across(double a) =>
      0.5 + 0.5 * a.sign * math.pow(a.abs() / math.pi, 0.72);
  (double, double) uvAt(int r, int i) => (across(ways[i]), top * r / rows);
  for (var r = 0; r < rows; r++) {
    for (var i = 0; i + 1 < ways.length; i++) {
      quad(
        [
          _skullAt(r + 0.0, ways[i]),
          _skullAt(r + 0.0, ways[i + 1]),
          _skullAt(r + 1.0, ways[i + 1]),
          _skullAt(r + 1.0, ways[i]),
        ],
        [uvAt(r, i), uvAt(r, i + 1), uvAt(r + 1, i + 1), uvAt(r + 1, i)],
        Vector3(0, 0.02, -0.02),
        false,
      );
    }
  }
  // Its underside, sunk up into it.
  final under = Vector3(0, -0.2, 0.05);
  for (var i = 0; i + 1 < ways.length; i++) {
    final a = _skullAt(rows + 0.0, ways[i]),
        b = _skullAt(rows + 0.0, ways[i + 1]);
    tri((b - a).cross(under - a).y < 0 ? [a, b, under] : [b, a, under], const [
      (0.86, 0.94),
      (0.88, 0.94),
      (0.87, 0.97),
    ], false);
  }

  // A tooth: a tapered peg from [root] to [tip].
  void tooth(Vector3 root, Vector3 tip, Vector3 side, double w, bool j) {
    final out = side.cross(tip - root).normalized() * (w * 0.55);
    final s = side.normalized() * (w * 0.5);
    List<Vector3> ring(Vector3 c, double k) => [
      c - s * k - out * k, c + s * k - out * k, //
      c + s * k + out * k, c - s * k + out * k,
    ];
    final a = ring(root, 1), b = ring(tip, 0.72), c = (root + tip) / 2;
    const q0 = (0.82, 0.84),
        q1 = (0.98, 0.84),
        q2 = (0.98, 0.93),
        q3 = (0.82, 0.93);
    for (var i = 0; i < 4; i++) {
      final k = (i + 1) % 4;
      quad([a[i], a[k], b[k], b[i]], const [q0, q1, q2, q3], c, j);
    }
    quad(b, const [q2, q3, q3, q2], c, j);
  }

  // (Gapped: some are long gone.)
  for (final (n, a) in const [
    -0.86,
    -0.56,
    -0.2,
    0.08,
    0.36,
    0.64,
    0.92,
  ].indexed) {
    if (n == 1) continue;
    final p = _skullAt(rows - 0.1, a) - Vector3(0, 0, 0.012);
    final side = Vector3(math.cos(a), 0, -math.sin(a));
    final long = 0.062 + 0.02 * slimeHash(n, 3, 44);
    tooth(p, p + Vector3(0, -long, 0.006), side, 0.05, false);
  }

  // The jaw: a bow of bone up to its hinges, hanging a little open.
  Vector3 bow(double k, double y, double o) {
    // (k -1 .. 1 round it; o out from its middle line.)
    final m = k.abs();
    final x =
        k.sign *
        (0.245 + o) *
        math.pow(math.sin(math.min(1.0, m * 1.35) * math.pi / 2), 0.8);
    final z = 0.385 + o - 0.40 * math.pow(m, 1.7);
    return Vector3(x.toDouble(), y, z.toDouble());
  }

  double low(double m) =>
      m < 0.7 ? -0.60 + 0.07 * m : -0.551 + 0.17 * (m - 0.7) / 0.3;
  double high(double m) =>
      m < 0.7 ? -0.475 + 0.02 * m : -0.461 + 0.27 * (m - 0.7) / 0.3;
  const ks = [-1.0, -0.86, -0.7, -0.48, -0.24, 0.0, 0.24, 0.48, 0.7, 0.86, 1.0];
  for (var i = 0; i + 1 < ks.length; i++) {
    final k0 = ks[i], k1 = ks[i + 1];
    List<Vector3> sect(double k) => [
      bow(k, low(k.abs()), 0.012), bow(k, high(k.abs()), 0), //
      bow(k, high(k.abs()), -0.05), bow(k, low(k.abs()), -0.045),
    ];
    final a = sect(k0), b = sect(k1);
    final mid = [...a, ...b].reduce((x, y) => x + y) / 8;
    double u(double k) => 0.4 + 0.38 * k;
    const v = [0.99, 0.84, 0.84, 0.99];
    for (var q = 0; q < 4; q++) {
      final n = (q + 1) % 4;
      quad(
        [a[q], b[q], b[n], a[n]],
        q == 1 || q == 3
            ? [
                (u(k0), v[q]),
                (u(k1), v[q]),
                (u(k1), v[q] - 0.02),
                (u(k0), v[q] - 0.02),
              ]
            : [(u(k0), v[q]), (u(k1), v[q]), (u(k1), v[n]), (u(k0), v[n])],
        mid,
        true,
      );
    }
  }
  for (final (n, k) in const [-0.5, -0.32, -0.02, 0.14, 0.45].indexed) {
    final p = bow(k, high(k.abs()) - 0.01, -0.022);
    final q = bow(k + 0.05, high(k.abs()) - 0.01, -0.022);
    tooth(
      p,
      p + Vector3(0, 0.055 + 0.015 * slimeHash(n, 4, 45), 0),
      q - p,
      0.046,
      true,
    );
  }
  return Relic._(
    'oldSkull',
    [for (final p in pts) p + Vector3(0, _skullUp, 0)],
    uv,
    jaw,
    true,
    null,
  );
}

// ---------------------------------------------- out of the other creators

/// [pos] (three corners a triangle) with its longest side 1 long, its middle
/// at 0.
List<Vector3> _fit(List<Vector3> pos) {
  final lo = pos.first.clone(), hi = pos.first.clone();
  for (final p in pos) {
    Vector3.min(lo, p, lo);
    Vector3.max(hi, p, hi);
  }
  final d = hi - lo, c = (lo + hi) / 2;
  final k = 1 / math.max(d.x, math.max(d.y, d.z));
  return [for (final p in pos) (p - c) * k];
}

Relic _worn(String id, String slot, {bool oneSide = false, bool open = false}) {
  final d = junoDesign.copyWith(
    top: 'armour_breastplate',
    accessories: const {PartSlot.head: 'armour_sallet'},
    socks: 'armour_greaves',
  );
  final piece = equipPiece(d, slot, look: FacetLook.clean)!;
  final m = piece.mesh.mesh, p = m.positions, idx = m.indices;
  final at = <Vector3>[], uv = <(double, double)>[];
  for (var t = 0; t + 2 < idx.length; t += 3) {
    final three = [
      for (var k = 0; k < 3; k++)
        Vector3(
          p[idx[t + k] * 3],
          p[idx[t + k] * 3 + 1],
          p[idx[t + k] * 3 + 2],
        ),
    ];
    if (oneSide && three.any((v) => v.x < 0)) continue;
    at.addAll(three);
    uv.addAll([
      for (var k = 0; k < 3; k++)
        (m.uvs[idx[t + k] * 2], m.uvs[idx[t + k] * 2 + 1]),
    ]);
  }
  if (open) {
    // (Empty: no neck or waist of what is worn in it closing its ends.)
    var lo = at.first.y, hi = lo;
    for (final v in at) {
      lo = math.min(lo, v.y);
      hi = math.max(hi, v.y);
    }
    for (var t = at.length - 3; t >= 0; t -= 3) {
      double y(int k) => (at[t + k].y - lo) / (hi - lo);
      if ((y(0) + y(1) + y(2)) / 3 < 0.1 ||
          math.max(y(0), math.max(y(1), y(2))) > 0.95) {
        at.removeRange(t, t + 3);
        uv.removeRange(t, t + 3);
      }
    }
  }
  return Relic._(id, _fit(at), uv, List.filled(at.length ~/ 3, false), true, (
    piece.texture,
    piece.textureWidth,
    piece.textureHeight,
  ));
}

/// A weapon laid flat, its length along X, seen from above and from below on
/// the two halves of its patch ([tall]: one over the other).
Relic _weapon(String id, String type, String colourway, {bool tall = false}) {
  final w = buildWeaponModel(WeaponDesign(type, colourway, ''))!;
  final m = w.mesh, idx = m.indices, p = m.positions;
  final raw = [
    for (final i in idx) Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
  ];
  final one = _fit(raw);
  final lo = one.first.clone(), hi = one.first.clone();
  for (final v in one) {
    Vector3.min(lo, v, lo);
    Vector3.max(hi, v, hi);
  }
  final size = hi - lo;
  final order = [0, 1, 2]..sort((a, b) => size[b].compareTo(size[a]));
  final turned = [
    for (final v in one) Vector3(v[order[0]], v[order[2]], v[order[1]]),
  ];
  // (Turning it so may have made it its own mirror picture.)
  final even = const {
    '012',
    '120',
    '201',
  }.contains('${order[0]}${order[2]}${order[1]}');
  final sx = size[order[0]], sz = size[order[1]];
  const tw = 160;
  final th = tall ? 48 : 80;
  final page = Uint32List(tw * th)..fillRange(0, tw * th, 0xFF4A4038);
  final deep = Float64List(tw * th)..fillRange(0, tw * th, -1e9);
  final at = <Vector3>[], uv = <(double, double)>[];
  for (var t = 0; t + 2 < idx.length; t += 3) {
    final k = even ? [t, t + 1, t + 2] : [t, t + 2, t + 1];
    final c = [for (final i in k) turned[i]];
    final n = (c[1] - c[0]).cross(c[2] - c[0]);
    final up = n.y >= 0;
    (double, double) place(Vector3 v) {
      final a = (v.x / sx + 0.5) * 0.94 + 0.03,
          b = (v.z / sz + 0.5) * 0.9 + 0.05;
      return tall ? (a, (up ? b : b + 1) / 2) : ((up ? a : a + 1) / 2, b);
    }

    final q = [for (final v in c) place(v)];
    at.addAll(c);
    uv.addAll(q);
    // Its own paint, laid on its patch.
    final x = [for (final (a, _) in q) a * tw],
        y = [for (final (_, b) in q) b * th];
    final d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
    if (d.abs() < 1e-6) continue;
    for (
      var py = y.reduce(math.min).floor();
      py <= y.reduce(math.max).ceil();
      py++
    ) {
      for (
        var px = x.reduce(math.min).floor();
        px <= x.reduce(math.max).ceil();
        px++
      ) {
        if (px < 0 || py < 0 || px >= tw || py >= th) continue;
        final fx = px + 0.5, fy = py + 0.5;
        final b1 =
            ((fx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (fy - y[0])) / d;
        final b2 =
            ((x[1] - x[0]) * (fy - y[0]) - (fx - x[0]) * (y[1] - y[0])) / d;
        if (b1 < -0.02 || b2 < -0.02 || b1 + b2 > 1.04) continue;
        final h =
            (c[0].y * (1 - b1 - b2) + c[1].y * b1 + c[2].y * b2) *
            (up ? 1 : -1);
        if (h <= deep[py * tw + px]) continue;
        deep[py * tw + px] = h;
        final u = [for (final i in k) m.uvs[idx[i] * 2]];
        final v = [for (final i in k) m.uvs[idx[i] * 2 + 1]];
        final sxp =
            ((u[0] * (1 - b1 - b2) + u[1] * b1 + u[2] * b2) * WeaponModel.pageW)
                .floor();
        final syp =
            ((v[0] * (1 - b1 - b2) + v[1] * b1 + v[2] * b2) * WeaponModel.pageH)
                .floor();
        page[py * tw + px] =
            0xFF000000 |
            w.page[syp.clamp(0, WeaponModel.pageH - 1) * WeaponModel.pageW +
                sxp.clamp(0, WeaponModel.pageW - 1)];
      }
    }
  }
  return Relic._(id, at, uv, List.filled(at.length ~/ 3, false), false, (
    page,
    tw,
    th,
  ));
}

Relic _make(String id) => switch (id) {
  'oldSkull' => _skull(),
  'helmet' => _worn(id, PartSlot.head.name),
  'breastplate' => _worn(id, pieceTop, open: true),
  'greave' => _worn(id, pieceSocks, oneSide: true),
  'shield' => _weapon(id, 'roundShield', 'crest'),
  _ => _weapon(id, 'kopis', 'bronzeAge', tall: true),
};
