part of 'street_objects.dart';

// The scrapyard's junk (group `Industrial`), four plain models with
// colourways, made of the Car Creator's own parts (scrap_parts.g.dart:
// its door, bonnet, wing, bumper and wheel, written by car_kit's
// tool/scrap_parts_test.dart):
//
//   spHeapBig   a heap of scrapped car parts, 9 x 6 m, near 5 m high
//   spHeap      a smaller one, 4 x 4 m, over a person's head
//   spPanels    doors and bonnets sorted in piles, more leaning on them
//   spTyres     stacks of old tyres, the tallest over a person's head
//
// Three paints a model (body, trim, accent), bare steel (metal) and
// rubber; the tyres are all bare rubber until a colourway paints them. A heap is a dark mound with parts lying all over it, so there
// is no hole to see through and nothing hangs in the air.

const _spA = 0xFFE0A81E, _spB = 0xFF2A8C86, _spC = 0xFFB8443A;
const _spSteel = 0xFF8E9298, _spPale = 0xFFD8D4C8;
const _spRubber = 0xFF26262A, _spCore = 0xFF3E3632;

/// The stacks' tyres that a colourway can paint: rubber like the rest (a
/// hair off, so that each is a colour of its own to change).
const _spRubberB = 0xFF26262B, _spRubberC = 0xFF27262A;

/// Loose triangles by colour, made into one mesh a colour.
class _Scrap {
  final _pos = <int, List<double>>{};

  void tri(int c, Vector3 a, Vector3 b, Vector3 d) =>
      (_pos[c] ??= []).addAll([a.x, a.y, a.z, b.x, b.y, b.z, d.x, d.y, d.z]);

  /// Car part [kind] in [paint], turned by [q], its middle at [at].
  void part(String kind, int paint, Vector3 at, Quaternion q) {
    final (corners, faces) = scrapParts[kind]!;
    final m = Matrix4.compose(at, q, Vector3.all(1));
    final v = [
      for (var i = 0; i < corners.length; i += 3)
        m.transform3(
          Vector3(
            corners[i] / 1000,
            corners[i + 1] / 1000,
            corners[i + 2] / 1000,
          ),
        ),
    ];
    final colours = [paint, _spRubber, _spSteel, _spPale];
    for (final (s, idx) in faces.indexed) {
      for (var i = 0; i < idx.length; i += 3) {
        tri(colours[s], v[idx[i]], v[idx[i + 1]], v[idx[i + 2]]);
      }
    }
  }

  /// A tyre without its wheel, its axle along [q]'s y, its middle at
  /// [at].
  /// [under]: another lies on it in a stack, so its inside and its
  /// underside are never seen.
  void tyre(
    Vector3 at,
    Quaternion q, {
    double r = 0.31,
    double w = 0.2,
    bool under = false,
    int c = _spRubber,
  }) {
    const n = 10;
    final m = Matrix4.compose(at, q, Vector3.all(1));
    Vector3 p(int i, double rr, double y) {
      final a = i * 2 * math.pi / n;
      return m.transform3(Vector3(math.cos(a) * rr, y, math.sin(a) * rr));
    }

    // (Round its section: tread, side, inside, side.)
    final ring = [
      (r - 0.045, -w / 2),
      (r, -w / 2 + 0.045),
      (r, w / 2 - 0.045),
      (r - 0.045, w / 2),
      (r * 0.6, w / 2),
      (r * 0.6, -w / 2),
    ];
    for (var i = 0; i < n; i++) {
      for (var k = 0; k < (under ? 4 : 6); k++) {
        final (r0, y0) = ring[k];
        final (r1, y1) = ring[(k + 1) % 6];
        final a = p(i, r0, y0), b = p(i, r1, y1);
        final e = p(i + 1, r1, y1), d = p(i + 1, r0, y0);
        tri(c, a, b, e);
        tri(c, a, e, d);
      }
    }
  }

  List<_Piece> get _pieces => [
    for (final MapEntry(key: c, value: p) in _pos.entries)
      for (var i = 0; i < p.length; i += 9)
        _Piece(
          c,
          Vector3(p[i], p[i + 1], p[i + 2]),
          Vector3(p[i + 3], p[i + 4], p[i + 5]),
          Vector3(p[i + 6], p[i + 7], p[i + 8]),
        ),
  ];

  /// Cuts the parts where they run through each other, and leaves out
  /// what nobody can see ([_seen]): the pieces touch along the cuts, so
  /// there is an order to draw them in (MODEL_RULES, 3), and it looks as
  /// it did. The heap's own triangles ([core]) stay whole: what goes into
  /// it is cut at them.
  void cut({required int core}) {
    final all = _seen(_pieces); print('S0 ${_pieces.length} -> ${all.length}');
    // (The heap's first, then the biggest: the smaller of two is cut.)
    all.sort((a, b) {
      final ca = a.colour == core, cb = b.colour == core;
      if (ca != cb) return ca ? -1 : 1;
      return b.size.compareTo(a.size);
    });
    // (By half metre of ground, to try only near ones.)
    final cells = <(int, int), List<_Piece>>{};
    Iterable<(int, int)> at(_Piece t) sync* {
      for (var x = (t.lo.x * 2).floor(); x <= (t.hi.x * 2).floor(); x++) {
        for (var z = (t.lo.z * 2).floor(); z <= (t.hi.z * 2).floor(); z++) {
          yield (x, z);
        }
      }
    }

    final kept = <_Piece>[];
    for (final t in all) {
      var pieces = [t];
      if (t.colour != core) {
        for (final o in <_Piece>{for (final c in at(t)) ...?cells[c]}) {
          if (!o.meets(t)) continue;
          pieces = [
            for (final p in pieces)
              if (o.crosses(p)) ...p.cutBy(o) else p,
          ];
        }
      }
      for (final p in pieces) {
        kept.add(p);
        for (final c in at(p)) {
          (cells[c] ??= []).add(p);
        }
      }
    }
    print('S1 cut ${kept.length}');
    _pos.clear();
    for (final p in _seen(kept)) {
      tri(p.colour, p.v[0], p.v[1], p.v[2]);
    }
  }

  /// Those of [all] that show from somewhere round the heap, from just
  /// under level to straight above: each is looked for from every way,
  /// all over it, and stays when any of it is in front (or nearly so).
  static List<_Piece> _seen(List<_Piece> all) {
    final px = double.parse(Platform.environment['PX'] ?? '0.012'); const turns = 16; final sl = double.parse(Platform.environment['SL'] ?? '0.75');
    final shows = List.filled(all.length, false);
    final most = Int32List(all.length);
    final small = List.filled(all.length, false), hit = List.filled(all.length, false);
    for (final up in const [-0.12, 0.2, 0.6, 1.05, math.pi / 2]) {
      for (var t = 0; t < (up > 1.5 ? 1 : turns); t++) {
        final a = t * 2 * math.pi / turns + up;
        // (To the eye, and the picture's across and up.)
        final eye = Vector3(
          math.sin(a) * math.cos(up),
          math.sin(up),
          math.cos(a) * math.cos(up),
        );
        final ex = Vector3(math.cos(a), 0, -math.sin(a)), ey = eye.cross(ex);
        final pts = Float64List(all.length * 9);
        var x0 = double.infinity, y0 = double.infinity;
        var x1 = -double.infinity, y1 = -double.infinity;
        for (final (i, p) in all.indexed) {
          for (var k = 0; k < 3; k++) {
            final x = ex.dot(p.v[k]) / px, y = ey.dot(p.v[k]) / px;
            pts[i * 9 + k * 3] = x;
            pts[i * 9 + k * 3 + 1] = y;
            pts[i * 9 + k * 3 + 2] = eye.dot(p.v[k]);
            x0 = math.min(x0, x);
            y0 = math.min(y0, y);
            x1 = math.max(x1, x);
            y1 = math.max(y1, y);
          }
        }
        final w = (x1 - x0).ceil() + 2, h = (y1 - y0).ceil() + 2;
        final who = Int32List(w * h)..fillRange(0, w * h, -1);
        final near = Float64List(w * h)
          ..fillRange(0, w * h, double.negativeInfinity);
        for (var i = 0; i < all.length; i++) {
          if (all[i].normal.dot(eye) <= 0) continue;
          final o = i * 9;
          final ax = pts[o] - x0, ay = pts[o + 1] - y0, az = pts[o + 2];
          final bx = pts[o + 3] - x0, by = pts[o + 4] - y0, bz = pts[o + 5];
          final cx = pts[o + 6] - x0, cy = pts[o + 7] - y0, cz = pts[o + 8];
          final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
          if (area.abs() < 1e-9) continue;
          final yb = math.max(ay, math.max(by, cy)).floor();
          final xb = math.max(ax, math.max(bx, cx)).floor();
          for (var y = math.min(ay, math.min(by, cy)).floor(); y <= yb; y++) {
            for (var x = math.min(ax, math.min(bx, cx)).floor(); x <= xb; x++) {
              final qx = x + 0.5 - ax, qy = y + 0.5 - ay;
              final l1 = (qx * (cy - ay) - (cx - ax) * qy) / area;
              final l2 = ((bx - ax) * qy - qx * (by - ay)) / area;
              if (l1 < 0 || l2 < 0 || l1 + l2 > 1) continue;
              final z = az + (bz - az) * l1 + (cz - az) * l2;
              hit[i] = true;
              if (z > near[y * w + x]) {
                near[y * w + x] = z;
                who[y * w + x] = i;
              }
            }
          }
        }
        final seen = Int32List(all.length);
        for (final i in who) {
          if (i >= 0) seen[i]++;
        }
        for (var i = 0; i < all.length; i++) {
          if (seen[i] > most[i]) most[i] = seen[i];
        }
        for (var i = 0; i < all.length; i++) {
          if (shows[i] || small[i] || hit[i]) continue;
          final p = all[i], facing = p.normal.dot(eye);
          if (facing <= 0.02) continue;
          // (A pixel's own slope, and a finger's width.)
          final slack = 0.003 + px * sl * math.min(4, math.sqrt(1 - math.min(1, facing * facing)) / facing);
          final long = math.max(
            (p.v[1] - p.v[0]).length,
            math.max((p.v[2] - p.v[1]).length, (p.v[0] - p.v[2]).length),
          );
          final n = (long / (px * 1.5)).ceil().clamp(3, 40);
          look:
          for (var j = 0; j <= n; j++) {
            for (var k = 0; k <= n - j; k++) {
              // (Just inside its edges.)
              final l1 = (j + 0.05) / (n + 0.15), l2 = (k + 0.05) / (n + 0.15);
              final l0 = 1 - l1 - l2;
              double at(int c) =>
                  pts[i * 9 + c] * l0 +
                  pts[i * 9 + 3 + c] * l1 +
                  pts[i * 9 + 6 + c] * l2;
              final o = (at(1) - y0).floor() * w + (at(0) - x0).floor();
              if (at(2) >= near[o] - slack) {
                small[i] = true;
                break look;
              }
            }
          }
        }
      }
    }
    final mv = int.parse(Platform.environment['MV'] ?? '0');
    for (var i = 0; i < all.length; i++) shows[i] = most[i] > mv;
    return [
      for (final (i, p) in all.indexed)
        if (shows[i]) p,
    ];
  }

  void into(ShapeKit k) {
    for (final e in _pos.entries) {
      final p = e.value, n = p.length ~/ 3;
      final nor = Float32List(p.length), uv = Float32List(n * 2);
      for (var t = 0; t < p.length; t += 9) {
        Vector3 at(int i) => Vector3(p[t + i], p[t + i + 1], p[t + i + 2]);
        final a = at(0);
        final f = (at(3) - a).cross(at(6) - a);
        if (f.length > 1e-12) f.normalize();
        for (var i = 0; i < 3; i++) {
          final o = t + i * 3;
          nor[o] = f.x;
          nor[o + 1] = f.y;
          nor[o + 2] = f.z;
          // (Laid on from the side it faces most.)
          final (u, v) = f.y.abs() > f.x.abs() && f.y.abs() > f.z.abs()
              ? (p[o], p[o + 2])
              : f.x.abs() > f.z.abs()
              ? (p[o + 2], p[o + 1])
              : (p[o], p[o + 1]);
          uv[o ~/ 3 * 2] = u / 0.6;
          uv[o ~/ 3 * 2 + 1] = v / 0.6;
        }
      }
      k.mesh(
        Mesh(
          positions: Float32List.fromList(p),
          normals: nor,
          uvs: uv,
          indices: Uint32List.fromList([for (var i = 0; i < n; i++) i]),
        ),
        e.key,
        tex: _tex(
          const {_spRubber, _spRubberB, _spRubberC}.contains(e.key)
              ? 'rubber'
              : e.key == _spSteel || e.key == _spCore
              ? 'gunmetal'
              : 'enamel',
        ),
        map: const TexMap.mesh(),
      );
    }
  }
}

/// A triangle of a heap, to cut where others run through it.
class _Piece {
  _Piece(this.colour, Vector3 a, Vector3 b, Vector3 c) : v = [a, b, c] {
    final n = (b - a).cross(c - a);
    size = n.length;
    normal = size > 1e-12 ? n * (1 / size) : Vector3(0, 1, 0);
    off = normal.dot(a);
    double least(double Function(Vector3 p) of) =>
        math.min(of(a), math.min(of(b), of(c)));
    double most(double Function(Vector3 p) of) =>
        math.max(of(a), math.max(of(b), of(c)));
    lo = Vector3(least((p) => p.x), least((p) => p.y), least((p) => p.z));
    hi = Vector3(most((p) => p.x), most((p) => p.y), most((p) => p.z));
  }

  final int colour;
  final List<Vector3> v;
  late final double size, off;
  late final Vector3 normal, lo, hi;

  /// How far through each other two may go and still count as touching
  /// (metres).
  static final touch = double.parse(Platform.environment['TO'] ?? '0.0015');

  /// Whether the boxes round the two meet.
  bool meets(_Piece o) =>
      lo.x <= o.hi.x &&
      o.lo.x <= hi.x &&
      lo.y <= o.hi.y &&
      o.lo.y <= hi.y &&
      lo.z <= o.hi.z &&
      o.lo.z <= hi.z;

  /// How far [p] is in front of this one's plane.
  double front(Vector3 p) => normal.dot(p) - off;

  /// Where this one's edges go through [o]'s plane, along [dir] (null:
  /// it does not reach [touch] through it on both sides).
  (double, double)? _through(_Piece o, Vector3 dir) {
    final d = [for (final p in v) o.front(p)];
    if (!d.any((x) => x > touch) || !d.any((x) => x < -touch)) return null;
    var a = double.infinity, b = -double.infinity;
    for (var i = 0; i < 3; i++) {
      final j = (i + 1) % 3;
      if ((d[i] > 0) == (d[j] > 0)) continue;
      final at = dir.dot(v[i] + (v[j] - v[i]) * (d[i] / (d[i] - d[j])));
      a = math.min(a, at);
      b = math.max(b, at);
    }
    return (a, b);
  }

  /// Whether the two run through each other.
  bool crosses(_Piece o) {
    if (!meets(o)) return false;
    final dir = normal.cross(o.normal);
    if (dir.length < 1e-4) return false;
    dir.normalize();
    final a = _through(o, dir);
    if (a == null) return false;
    final b = o._through(this, dir);
    if (b == null) return false;
    return math.min(a.$2, b.$2) - math.max(a.$1, b.$1) > touch;
  }

  /// This one in pieces, cut along [o]'s plane.
  List<_Piece> cutBy(_Piece o) {
    final d = [for (final p in v) o.front(p)];
    // (The corner alone on its side, then the other two.)
    var i = 0;
    while ((d[i] > 0) == (d[(i + 1) % 3] > 0) ||
        (d[i] > 0) == (d[(i + 2) % 3] > 0)) {
      i++;
    }
    final j = (i + 1) % 3, k = (i + 2) % 3;
    final a = v[i], b = v[j], c = v[k];
    final ab = a + (b - a) * (d[i] / (d[i] - d[j]));
    final ac = a + (c - a) * (d[i] / (d[i] - d[k]));
    return [
      for (final (p, q, r) in [(a, ab, ac), (ab, b, c), (ab, c, ac)])
        if ((q - p).cross(r - p).length > 1e-7) _Piece(colour, p, q, r),
    ];
  }
}

/// The turn that takes [from] to [to] (unit vectors).
Quaternion _spArc(Vector3 from, Vector3 to) {
  final c = from.cross(to), d = from.dot(to);
  if (c.length < 1e-6) {
    return d > 0
        ? Quaternion.identity()
        : Quaternion.axisAngle(Vector3(1, 0, 0), math.pi);
  }
  return Quaternion.axisAngle(c.normalized(), math.atan2(c.length, d));
}

/// A heap [rx] by [rz] (half its size) and about [h] high, of [n] parts.
void _spMound(ShapeKit k, double rx, double rz, double h, int n, int seed) {
  final rnd = math.Random(seed);
  final out = _Scrap();
  // (Two humps, so it is a heap and not a cone.)
  final hump = 0.3 * rx;
  double top(double x, double z) {
    double one(double cx, double cz, double hh, double s) {
      final dx = (x - cx) / (rx * s), dz = (z - cz) / (rz * s);
      final d = math.sqrt(dx * dx + dz * dz);
      return d >= 1 ? 0 : hh * (1 - math.pow(d, 1.5));
    }

    return math.max(
      one(-hump * 0.5, 0, h, 0.84),
      one(hump * 1.4, 0.06 * rz, h * 0.68, 0.6),
    );
  }

  Vector3 normal(double x, double z) {
    const e = 0.08;
    return Vector3(
      (top(x - e, z) - top(x + e, z)) / (2 * e),
      1,
      (top(x, z - e) - top(x, z + e)) / (2 * e),
    )..normalize();
  }

  // The mound itself.
  const cols = 10, rows = 8;
  Vector3 g(int i, int j) {
    final x = (i / cols * 2 - 1) * rx * 0.92,
        z = (j / rows * 2 - 1) * rz * 0.92;
    return Vector3(x, math.max(0, top(x, z) - 0.12), z);
  }

  for (var i = 0; i < cols; i++) {
    for (var j = 0; j < rows; j++) {
      final a = g(i, j), b = g(i + 1, j), c = g(i + 1, j + 1), d = g(i, j + 1);
      if (a.y + b.y + c.y + d.y <= 0) continue;
      out
        ..tri(_spCore, a, d, c)
        ..tri(_spCore, a, c, b);
    }
  }
  // The parts, evenly over it (a sunflower's spread), lying the way it
  // slopes, each a little askew.
  const kinds = [
    'door', 'bonnet', 'tyre', 'wing', 'door', 'bumper', 'bonnet', 'tyre',
    'door', 'wing', 'bonnet', 'bumper', 'door', 'bonnet', 'wheel', //
  ];
  const paints = [_spA, _spB, _spC, _spA, _spSteel, _spB, _spPale];
  for (var i = 0; i < n; i++) {
    final f = math.sqrt((i + 0.5) / n) * 0.97;
    final a = i * 2.39996 + rnd.nextDouble() * 0.3;
    final x = math.cos(a) * f * (rx - 0.35), z = math.sin(a) * f * (rz - 0.35);
    final kind = kinds[i % kinds.length];
    final paint = paints[rnd.nextInt(paints.length)];
    final up =
        (normal(x, z) +
              Vector3(
                    rnd.nextDouble() - 0.5,
                    rnd.nextDouble() * 0.3,
                    rnd.nextDouble() - 0.5,
                  ) *
                  0.4)
          ..normalize();
    // (Its flat side: a door's, a wing's and a wheel's is z, a bonnet's
    // and a tyre's y; a bumper lies on its back.)
    final flat = switch (kind) {
      'bonnet' || 'tyre' => Vector3(0, 1, 0),
      'bumper' => Vector3(1, 0, 0),
      _ => Vector3(0, 0, 1),
    };
    final q =
        _spArc(flat, up) *
        Quaternion.axisAngle(flat, rnd.nextDouble() * 2 * math.pi);
    // (Its low corner in the heap, or on the ground at the foot.)
    final at = Vector3(x, top(x, z), z) + up * (rnd.nextDouble() * 0.2);
    var low = double.infinity;
    final m = Matrix4.compose(at, q, Vector3.all(1));
    if (kind != 'tyre') {
      final (corners, _) = scrapParts[kind]!;
      for (var c = 0; c < corners.length; c += 3) {
        low = math.min(
          low,
          m
              .transform3(
                Vector3(
                  corners[c] / 1000,
                  corners[c + 1] / 1000,
                  corners[c + 2] / 1000,
                ),
              )
              .y,
        );
      }
    } else {
      low = at.y - 0.31 * math.sqrt(1 - up.y * up.y) - 0.1 * up.y;
    }
    if (low < 0.01) at.y += 0.01 - low;
    // (None reaches out of the heap's own ground.)
    if (kind == 'tyre') {
      at
        ..x = at.x.clamp(0.36 - rx, rx - 0.36)
        ..z = at.z.clamp(0.36 - rz, rz - 0.36);
    } else {
      final (corners, _) = scrapParts[kind]!;
      final placed = Matrix4.compose(at, q, Vector3.all(1));
      var ox = 0.0, oz = 0.0;
      for (var c = 0; c < corners.length; c += 3) {
        final p = placed.transform3(
          Vector3(
            corners[c] / 1000,
            corners[c + 1] / 1000,
            corners[c + 2] / 1000,
          ),
        );
        if (p.x.abs() - rx + 0.03 > ox.abs()) {
          ox = p.x.sign * (p.x.abs() - rx + 0.03);
        }
        if (p.z.abs() - rz + 0.03 > oz.abs()) {
          oz = p.z.sign * (p.z.abs() - rz + 0.03);
        }
      }
      at
        ..x -= ox
        ..z -= oz;
    }
    if (kind == 'tyre') {
      out.tyre(at, q);
    } else {
      out.part(kind, paint, at, q);
    }
  }
  out
    ..cut(core: _spCore)
    ..into(k);
}

void _spHeapBig(ShapeKit k) => _spMound(k, 4.5, 3, 4.4, 104, 5);
void _spHeap(ShapeKit k) => _spMound(k, 2, 2, 1.9, 38, 9);

/// Bonnets in one pile, doors in another, a few more leaning on them.
void _spPanels(ShapeKit k) {
  final rnd = math.Random(3);
  final out = _Scrap();
  final flat = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
  const paints = [_spA, _spC, _spB, _spPale, _spA, _spSteel, _spB, _spC];
  Quaternion askew() =>
      Quaternion.axisAngle(Vector3(0, 1, 0), (rnd.nextDouble() - 0.5) * 0.3);
  for (var i = 0; i < 13; i++) {
    out.part(
      'bonnet',
      paints[i % 8],
      Vector3(-0.85, 0.1 + i * 0.075, -0.05),
      askew(),
    );
  }
  for (var i = 0; i < 7; i++) {
    out.part(
      'door',
      paints[(i + 3) % 8],
      Vector3(0.55, 0.08 + i * 0.16, -0.05),
      askew() * flat,
    );
  }
  // (Leaning on the doors' pile from the right, their feet on the
  // ground.)
  for (var i = 0; i < 2; i++) {
    const lean = 0.3;
    out.part(
      'door',
      i == 0 ? _spC : _spA,
      Vector3(1.27 + i * 0.17 - 0.0, 0.565, -0.05 + i * 0.06),
      Quaternion.axisAngle(Vector3(0, 0, 1), lean) *
          Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
    );
  }
  out.into(k);
}

/// Four stacks of old tyres, each a little crooked, one against them.
void _spTyres(ShapeKit k) {
  final rnd = math.Random(8);
  final out = _Scrap();
  // (Painted in no strict order, as they were thrown on.)
  const paints = [_spRubber, _spRubberB, _spRubber, _spRubberC, _spRubberB];
  var on = 0;
  for (final (x, z, n) in const [
    (-0.62, -0.33, 11),
    (0.04, -0.36, 9),
    (0.68, -0.32, 10),
    (-0.3, 0.3, 6),
  ]) {
    for (var i = 0; i < n; i++) {
      out.tyre(
        Vector3(
          x + (rnd.nextDouble() - 0.5) * 0.06,
          0.1 + i * 0.203,
          z + (rnd.nextDouble() - 0.5) * 0.06,
        ),
        Quaternion.axisAngle(Vector3(0, 1, 0), rnd.nextDouble()),
        under: i < n - 1,
        c: paints[on++ % paints.length],
      );
    }
    // (Dark down the hole: the one below the top is shut.)
    final y = (n - 1) * 0.203;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4, b = a + math.pi / 4;
      out.tri(
        _spCore,
        Vector3(x, y, z),
        Vector3(x + math.cos(b) * 0.22, y, z + math.sin(b) * 0.22),
        Vector3(x + math.cos(a) * 0.22, y, z + math.sin(a) * 0.22),
      );
    }
  }
  out.tyre(
    Vector3(0.56, 0.31, 0.22),
    Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2 - 0.22),
    c: _spRubberC,
  );
  out.into(k);
}

/// The scrapyard's junk (see the top of scrap_props.dart).
final scrapObjects = <RoomObjectType>[
  RoomObjectType(
    'spHeapBig',
    'Scrap heap, big',
    'Industrial',
    18,
    12,
    4.9,
    _spHeapBig,
  ),
  RoomObjectType('spHeap', 'Scrap heap', 'Industrial', 8, 8, 2.2, _spHeap),
  RoomObjectType(
    'spPanels',
    'Piles of car panels',
    'Industrial',
    7,
    3,
    1.15,
    _spPanels,
  ),
  RoomObjectType(
    'spTyres',
    'Stacks of old tyres',
    'Industrial',
    4,
    3,
    2.3,
    _spTyres,
  ),
];

const _spSlots = <ColourSlot>[
  ColourSlot('body', [_spA]),
  ColourSlot('trim', [_spB]),
  ColourSlot('accent', [_spC]),
  ColourSlot('metal', [_spSteel]),
];

const _scrapSlots = <String, List<ColourSlot>>{
  'spHeapBig': _spSlots,
  'spHeap': _spSlots,
  'spPanels': _spSlots,
  'spTyres': [
    ColourSlot('body', [_spRubber]),
    ColourSlot('trim', [_spRubberB]),
    ColourSlot('accent', [_spRubberC]),
  ],
};

final _spWays = [
  _way(
    'grape',
    'Grape, lime and pink',
    body: 0xFF6A48A8,
    trim: 0xFF8ACC2E,
    accent: 0xFFE0508C,
    metal: _spSteel,
  ),
  _way(
    'cobalt',
    'Cobalt, orange and cream',
    body: 0xFF2E5CC8,
    trim: 0xFFE8742A,
    accent: 0xFFE8DCC0,
    metal: _spSteel,
  ),
  _way(
    'rusted',
    'Rusted through',
    body: 0xFF8A4A30,
    trim: 0xFF6A5A4A,
    accent: 0xFFA8643A,
    metal: 0xFF7A6A60,
    muted: true,
  ),
];

final _scrapWays = <String, List<RoomColourway>>{
  'spHeapBig': _spWays,
  'spHeap': _spWays,
  'spPanels': _spWays,
  'spTyres': [
    _way(
      'trackside',
      'Painted for the track: red and white',
      body: _spRubber,
      trim: 0xFFF2EEE2,
      accent: 0xFFE0342E,
    ),
    _way(
      'playground',
      'Turquoise, hot pink and lemon',
      body: 0xFF1FA8A4,
      trim: 0xFFF05A9C,
      accent: 0xFFF6D83C,
    ),
    _way(
      'grape',
      'Grape and lime on black',
      body: _spRubber,
      trim: 0xFF7A4CC0,
      accent: 0xFF9ADA34,
    ),
    _way(
      'dusty',
      'Dusty',
      body: 0xFF4A4642,
      trim: 0xFF4A4642,
      accent: 0xFF4A4642,
      muted: true,
    ),
  ],
};
