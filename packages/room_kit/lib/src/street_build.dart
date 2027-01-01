part of 'build.dart';

// The streets (streets.dart) as meshes: the area cut into half-metre
// squares, each square cut along the streets' shape (StreetNet: the
// roads, rounded where they join, and the pavements round them) into
// road, kerbstone and pavement, the road cut again into its painted
// lines and zebra crossings; the kerb's face standing between road and
// pavement and the pavement's outer edge stepping down to the land. Every
// corner sits on the land under it (the road a little over it, the
// pavement its kerb higher); the land under a street is graded to it
// (grade.dart: flat landings, straight slopes) and each square is cut
// along the creases between those pieces, so no piece of paving bends.

typedef _Pt = (double, double);

/// The least area (square metres) a triangle in a built mesh has: one
/// smaller (its corners in a line, or two on one point) covers nothing
/// and is left out of the meshes and so of the exported files.
const noAreaM2 = 1e-8;

final _f32 = Float32List(9);

/// Whether the triangle ([ax], [ay], [az]), ([bx]...), ([cx]...) has an
/// area of at least [noAreaM2], its corners as the file holds them (32
/// bit floats: a sliver whose corners fall in a line there has none).
bool _hasArea(
  double ax,
  double ay,
  double az,
  double bx,
  double by,
  double bz,
  double cx,
  double cy,
  double cz,
) {
  final f = _f32
    ..[0] = ax
    ..[1] = ay
    ..[2] = az
    ..[3] = bx
    ..[4] = by
    ..[5] = bz
    ..[6] = cx
    ..[7] = cy
    ..[8] = cz;
  final ux = f[3] - f[0], uy = f[4] - f[1], uz = f[5] - f[2];
  final vx = f[6] - f[0], vy = f[7] - f[1], vz = f[8] - f[2];
  final x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
  return x * x + y * y + z * z >= 4 * noAreaM2 * noAreaM2;
}

/// [indices]' vertices only, renumbered in order (those no triangle uses
/// left out): which old vertex each new one is.
(List<int>, Uint32List) _usedVertices(List<int> indices, int count) {
  final map = List<int>.filled(count, -1);
  final keep = <int>[];
  final out = Uint32List(indices.length);
  for (var k = 0; k < indices.length; k++) {
    final v = indices[k];
    var m = map[v];
    if (m < 0) {
      m = map[v] = keep.length;
      keep.add(v);
    }
    out[k] = m;
  }
  return (keep, out);
}

/// [list] ([width] numbers a vertex) for the vertices [keep].
Float32List _pick(List<double> list, List<int> keep, int width) {
  final out = Float32List(keep.length * width);
  for (var k = 0; k < keep.length; k++) {
    for (var c = 0; c < width; c++) {
      out[k * width + c] = list[keep[k] * width + c];
    }
  }
  return out;
}

/// The material of a road under snow (slushRoadFinish, laid along it).
const slushRoadMaterial = 'street:slush';

/// The road grounds that go to slush under snow (the rest are snowed as
/// ground: snow_ground.dart).
const _slushes = {'asphalt', 'phAsphalt', 'phAsphaltGrey'};

/// Where ([x], [z]) is from the street's middle [line]: (how far to its
/// right, how far along it).
(double, double) _alongLine(List<_Pt> line, double x, double z) {
  var best = double.infinity;
  var out = (0.0, 0.0);
  var run = 0.0;
  for (var i = 0; i + 1 < line.length; i++) {
    final (ax, az) = line[i];
    final (bx, bz) = line[i + 1];
    final dx = bx - ax, dz = bz - az;
    final len2 = dx * dx + dz * dz;
    final len = math.sqrt(len2);
    if (len < 1e-9) continue;
    final t = (((x - ax) * dx + (z - az) * dz) / len2).clamp(0.0, 1.0);
    final px = ax + dx * t, pz = az + dz * t;
    final d2 = (x - px) * (x - px) + (z - pz) * (z - pz);
    if (d2 < best) {
      best = d2;
      // (To the right of the way it runs: positive.)
      final side = (dx * (z - az) - dz * (x - ax)) >= 0 ? 1.0 : -1.0;
      out = (side * math.sqrt(d2), run + len * t);
    }
    run += len;
  }
  return out;
}

/// [poly] where [f] <= 0 (empty: none of it); the edges it was cut
/// along (each from where the outline leaves the kept part to where it
/// comes back) are added to [cut], and a side of [poly] lying along the
/// cut itself with it.
List<_Pt> _clipTo(
  List<_Pt> poly,
  double Function(double x, double z) f, [
  List<(_Pt, _Pt)>? cut,
]) {
  if (poly.length < 3) return const [];
  // (A corner on the cut to within rounding is on it.)
  final v = [
    for (final (x, z) in poly)
      if (f(x, z) case final d) d.abs() < 1e-9 ? 0.0 : d,
  ];
  final out = <_Pt>[];
  final crossed = <(_Pt, bool)>[];
  for (var i = 0; i < poly.length; i++) {
    final j = (i + 1) % poly.length;
    final a = poly[i], b = poly[j];
    if (v[i] <= 0) out.add(a);
    if ((v[i] <= 0) != (v[j] <= 0)) {
      // (Where it crosses: straight between the two for a straight edge,
      // narrowed down to the true crossing for a curved one.)
      _Pt at(double t) => (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t);
      var t = v[i] / (v[i] - v[j]);
      var fq = f(at(t).$1, at(t).$2);
      if (fq.abs() > 1e-4) {
        var lo = 0.0, hi = 1.0;
        final inLo = v[i] <= 0;
        for (var k = 0; k < 14 && fq.abs() > 1e-4; k++) {
          if ((fq <= 0) == inLo) {
            lo = t;
          } else {
            hi = t;
          }
          t = (lo + hi) / 2;
          fq = f(at(t).$1, at(t).$2);
        }
      }
      final q = at(t);
      out.add(q);
      crossed.add((q, v[i] <= 0));
    }
  }
  // (A corner lying on the cut is kept and crossed at once: the same
  // point twice, which would make triangles with no area. Kept once; the
  // cut edges below still start and end there.)
  bool same(_Pt a, _Pt b) =>
      (a.$1 - b.$1) * (a.$1 - b.$1) + (a.$2 - b.$2) * (a.$2 - b.$2) < 1e-14;
  for (var i = out.length - 1; i > 0; i--) {
    if (same(out[i], out[i - 1])) out.removeAt(i);
  }
  while (out.length > 1 && same(out.first, out.last)) {
    out.removeLast();
  }
  if (out.length < 3) return const [];
  if (cut != null) {
    // (Each leaving joined to the next coming back.)
    for (var i = 0; i < crossed.length; i++) {
      final (q, leaves) = crossed[i];
      if (!leaves) continue;
      cut.add((q, crossed[(i + 1) % crossed.length].$1));
    }
    // (A side both of whose corners are on the cut: nothing crosses, but
    // it is the border, where just past it is outside. Without it a road
    // whose edge fell on the squares' own lines had no kerb there.)
    for (var i = 0; i < poly.length; i++) {
      final a = poly[i], b = poly[(i + 1) % poly.length];
      if (v[i] != 0 || v[(i + 1) % poly.length] != 0 || same(a, b)) continue;
      final (mx, mz) = ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
      final (dx, dz) = (b.$1 - a.$1, b.$2 - a.$2);
      final k = 0.02 / math.sqrt(dx * dx + dz * dz);
      // (Which way is out: away from the piece's other corners.)
      var side = 0.0;
      for (final (x, z) in out) {
        side += dx * (z - a.$2) - dz * (x - a.$1);
      }
      final o = side > 0 ? k : -k;
      if (f(mx + dz * o, mz - dx * o) > 0) cut.add((a, b));
    }
  }
  return out;
}

/// A shape made of straight edges: each function <= 0 inside.
typedef _Shape = List<double Function(double x, double z)>;

/// [poly] inside [shape] and the pieces outside it.
(List<_Pt>, List<List<_Pt>>) _split(List<_Pt> poly, _Shape shape) {
  var rest = poly;
  final outside = <List<_Pt>>[];
  for (final g in shape) {
    if (rest.isEmpty) break;
    final out = _clipTo(rest, (x, z) => -g(x, z));
    if (out.isNotEmpty) outside.add(out);
    rest = _clipTo(rest, g);
  }
  return (rest, outside);
}

/// One material's triangles.
class _StreetMesh {
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _i = <int>[];

  bool get isEmpty => _i.isEmpty;

  int _vert(double x, double y, double z, Vector3 n, double u, double v) {
    _p.addAll([x, y, z]);
    _n.addAll([n.x, n.y, n.z]);
    _uv.addAll([u, v]);
    return _p.length ~/ 3 - 1;
  }

  void _tri(int a, int b, int c, Vector3 n) {
    // (Turned to face [n].)
    final ax = _p[a * 3], ay = _p[a * 3 + 1], az = _p[a * 3 + 2];
    final e1 = Vector3(_p[b * 3] - ax, _p[b * 3 + 1] - ay, _p[b * 3 + 2] - az);
    final e2 = Vector3(_p[c * 3] - ax, _p[c * 3 + 1] - ay, _p[c * 3 + 2] - az);
    // (One with no area, its corners in a line, covers nothing.)
    if (!_hasArea(
      ax,
      ay,
      az,
      _p[b * 3],
      _p[b * 3 + 1],
      _p[b * 3 + 2],
      _p[c * 3],
      _p[c * 3 + 1],
      _p[c * 3 + 2],
    )) {
      return;
    }
    if (e1.cross(e2).dot(n) >= 0) {
      _i.addAll([a, b, c]);
    } else {
      _i.addAll([a, c, b]);
    }
  }

  /// [poly] lying at [y] over each corner, facing up, its picture
  /// [metres] a repeat over the area.
  /// [uv] given: each corner's picture place from it instead.
  void flat(
    List<_Pt> poly,
    double Function(double x, double z) y,
    double m, {
    (double, double) Function(double x, double z)? uv,
    Vector3 Function(double x, double z)? normal,
    bool down = false,
  }) {
    final up = Vector3(0, down ? -1 : 1, 0);
    final ix = [
      for (final (x, z) in poly)
        () {
          final (u, v) = uv?.call(x, z) ?? (x / m, z / m);
          return _vert(x, y(x, z), z, normal?.call(x, z) ?? up, u, v);
        }(),
    ];
    for (var k = 1; k + 1 < ix.length; k++) {
      _tri(ix[0], ix[k], ix[k + 1], up);
    }
  }

  /// [poly] lying in a plane at [y] over each corner (a slope), facing
  /// up its slope; its picture laid along the way it faces most.
  void plane(List<_Pt> poly, double Function(double x, double z) y, double m) {
    final pts = [for (final (x, z) in poly) Vector3(x, y(x, z), z)];
    // (Newell's normal: right for any outline.)
    final n = Vector3.zero();
    for (var k = 0; k < pts.length; k++) {
      final a = pts[k], b = pts[(k + 1) % pts.length];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
    }
    if (n.length2 < 1e-12) return;
    n.normalize();
    if (n.y < 0) n.negate();
    final flat = n.y > 0.7, alongX = n.x.abs() < n.z.abs();
    final ix = [
      for (final p in pts)
        _vert(
          p.x,
          p.y,
          p.z,
          n,
          flat || alongX ? p.x / m : p.z / m,
          flat ? p.z / m : -p.y / m,
        ),
    ];
    for (var k = 1; k + 1 < ix.length; k++) {
      _tri(ix[0], ix[k], ix[k + 1], n);
    }
  }

  /// A standing face from [a] to [b] between heights [lo] and [hi] at
  /// each end, facing [n].
  void wall(
    _Pt a,
    _Pt b,
    (double, double) lo,
    (double, double) hi,
    Vector3 n,
    double m,
  ) {
    final ua = (a.$1 + a.$2) / m, ub = ua + _dist(a, b) / m;
    final p0 = _vert(a.$1, lo.$1, a.$2, n, ua, -lo.$1 / m);
    final p1 = _vert(b.$1, lo.$2, b.$2, n, ub, -lo.$2 / m);
    final p2 = _vert(b.$1, hi.$2, b.$2, n, ub, -hi.$2 / m);
    final p3 = _vert(a.$1, hi.$1, a.$2, n, ua, -hi.$1 / m);
    _tri(p0, p1, p2, n);
    _tri(p0, p2, p3, n);
  }

  /// The mesh; each triangle sorts [sortBack] metres behind itself.
  Mesh build(double sortBack) {
    final offsets = Float32List(_i.length);
    for (var t = 0; t < _i.length; t += 3) {
      for (var k = 0; k < 3; k++) {
        var s = 0.0;
        for (var c = 0; c < 3; c++) {
          s += _n[_i[t + c] * 3 + k];
        }
        offsets[t + k] = -s / 3 * sortBack;
      }
    }
    final (keep, ix) = _usedVertices(_i, _p.length ~/ 3);
    return Mesh(
      positions: _pick(_p, keep, 3),
      normals: _pick(_n, keep, 3),
      uvs: _pick(_uv, keep, 2),
      indices: ix,
      sortOffsets: offsets,
    );
  }
}

/// Which way the road of street [k] faces where it is banked (null: it is
/// level across all along).
Vector3 Function(double x, double z)? _bankNormal(StreetNet net, int k) {
  if (!net.banked(k)) return null;
  return (x, z) {
    final sp = net.spot(k, x, z);
    final t = math.tan(net.bankAt(k, sp.s) * math.pi / 180);
    return Vector3(-sp.uz * t, 1, sp.ux * t)..normalize();
  };
}

double _dist(_Pt a, _Pt b) =>
    math.sqrt((b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2));

/// The finishes a street of [style] is made of: road, pavement, kerb,
/// and the colours of its centre line and other lines.
(String, String, String, int, int) streetFinishes(StreetStyle style) =>
    switch (style) {
      StreetStyle.town => (
        'phAsphalt',
        'phPavement',
        'phKerb',
        0xFFF2C434,
        0xFFF0ECE2,
      ),
      StreetStyle.plain => (
        'phAsphaltGrey',
        'phConcrete',
        'phKerb',
        0xFFF0ECE2,
        0xFFF0ECE2,
      ),
    };

/// A paint colour's material.
String streetPaintMaterial(int c) =>
    'street:paint_${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// [d]'s streets as parts in [parts] (their finishes added to
/// [finishes], by material).
void _streetParts(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  List<_Roadside>? roadsides,
  RoomRegion? only,
]) {
  if (!d.outdoor || d.streets.isEmpty) return;
  final net = streetNetOf(d);
  if (net.isEmpty) return;
  final grades = gradeNetOf(d);
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double land(double x, double z) => landAtGrid(d, (x + hw) / c, (z + hd) / c);
  // (By a banked road: its facets, bank_build.dart.)
  final facets = _Facets((x, z) => grades.nearest(x, z, past: 1).$2, -hw, -hd);
  final anyBank =
      net.hasForks ||
      [for (var i = 0; i < net.streets.length; i++) net.banked(i)]
          .contains(true);
  var faceted = false;
  double ground(double x, double z) => faceted ? facets.at(x, z) : land(x, z);
  double roadY(double x, double z) => ground(x, z) + streetLift;
  double walkY(double x, double z) =>
      ground(x, z) + math.max(streetLift, net.kerbAt(x, z));
  // (Asked only beside the streets: what is far off may be any far.)
  double road(double x, double z) => net.road(x, z, past: 0);
  double outer(double x, double z) => net.paved(x, z, past: 0);

  // (Each material's mesh and how its picture repeats.)
  final meshes = <String, _StreetMesh>{};
  final repeat = <String, double>{};
  _StreetMesh meshFor(String material, RoomFinish f) {
    finishes[material] ??= f;
    repeat[material] = f.metres;
    return meshes[material] ??= _StreetMesh();
  }

  String groundMat(String id) {
    final m = groundMaterial(d, id);
    finishes[m] ??= _groundOr(d, id);
    return m;
  }

  // (Each street's crossings, worked out once.)
  final crossings = [
    for (var i = 0; i < net.streets.length; i++) net.crossings(i),
  ];

  // The squares the streets cover.
  var x0 = double.infinity, z0 = double.infinity;
  var x1 = -double.infinity, z1 = -double.infinity;
  for (var i = 0; i < net.streets.length; i++) {
    final s = net.streets[i];
    final r = net.maxHalf(i) + s.walk + streetCornerRadius;
    for (final (x, z) in net.line(i)) {
      x0 = math.min(x0, x - r);
      x1 = math.max(x1, x + r);
      z0 = math.min(z0, z - r);
      z1 = math.max(z1, z + r);
    }
  }
  for (final (a, b, e, f) in net.lotBoxes) {
    x0 = math.min(x0, a - c);
    z0 = math.min(z0, b - c);
    x1 = math.max(x1, e + c);
    z1 = math.max(z1, f + c);
  }
  if (only != null) {
    // (And a few metres round, for the roadsides that reach in.)
    x0 = math.max(x0, only.x0 - 3);
    z0 = math.max(z0, only.z0 - 3);
    x1 = math.min(x1, only.x1 + 3);
    z1 = math.min(z1, only.z1 + 3);
  }
  final i0 = ((math.max(x0, -hw) + hw) / c).floor();
  final i1 = ((math.min(x1, hw) + hw) / c).ceil();
  final j0 = ((math.max(z0, -hd) + hd) / c).floor();
  final j1 = ((math.min(z1, hd) + hd) / c).ceil();

  // (Where streets of different styles meet, their road and pavement
  // finishes part along the line where each street's road is the nearer
  // (StreetNet.nearest), cut through the squares, not square by square.)
  final styles = {for (final s in net.streets) s.style};
  double styleBorder(StreetStyle mine, double x, double z) {
    var a = double.infinity, b = double.infinity;
    for (final i in net.streetsNear(x, z)) {
      final v = net.roadOf(i, x, z);
      if (net.streets[i].style == mine) {
        a = math.min(a, v);
      } else {
        b = math.min(b, v);
      }
    }
    return a - b;
  }

  for (var j = j0; j < j1; j++) {
    for (var i = i0; i < i1; i++) {
      final ax = i * c - hw, az = j * c - hd;
      final cx = ax + c / 2, cz = az + c / 2;
      if (outer(cx, cz) > c) continue;
      final square = <_Pt>[
        (ax, az),
        (ax + c, az),
        (ax + c, az + c),
        (ax, az + c),
      ];
      final k = net.nearest(cx, cz);
      final st = net.streets[k];
      faceted = anyBank && grades.byBank(cx, cz, c);
      // (Cut along the creases where the graded pieces meet, so each
      // piece of road or pavement lies in one plane.)
      final creases = grades.creasesNear(cx, cz, c);
      void lay(
        _StreetMesh mesh,
        List<_Pt> poly,
        double Function(double, double) y,
        double m, {
        (double, double) Function(double x, double z)? uv,
      }) {
        if (faceted) {
          for (final q in facets.cut(poly)) {
            mesh.flat(q, y, m, uv: uv, normal: _bankNormal(net, k));
          }
          return;
        }
        var pieces = [poly];
        for (final f in creases) {
          pieces = [
            for (final q in pieces) ...[
              _clipTo(q, f),
              _clipTo(q, (x, z) => -f(x, z)),
            ],
          ].where((q) => q.length >= 3).toList();
        }
        for (final q in pieces) {
          mesh.flat(q, y, m, uv: uv);
        }
      }

      Iterable<(_Pt, _Pt)> along(List<(_Pt, _Pt)> lines) =>
          faceted ? lines.expand((l) => facets.cutLine(l.$1, l.$2)) : lines;

      final (_, _, kerbId, centreColour, lineColour) = streetFinishes(st.style);
      // [poly] in each style's part: this square's street's, and where
      // the border between styles runs through it, the other's.
      final mixed =
          styles.length > 1 && styleBorder(st.style, cx, cz).abs() < 1.0;
      void byStyle(
        List<_Pt> poly,
        void Function(List<_Pt> poly, StreetStyle style) f,
      ) {
        if (!mixed) return f(poly, st.style);
        double g(double x, double z) => styleBorder(st.style, x, z);
        final mine = _clipTo(poly, g);
        final theirs = _clipTo(poly, (x, z) => -g(x, z));
        if (mine.isNotEmpty) f(mine, st.style);
        if (theirs.isNotEmpty) {
          f(theirs, styles.firstWhere((s) => s != st.style));
        }
      }

      // The road, its kerb's face where it is cut.
      final edge = <(_Pt, _Pt)>[];
      final onRoad = _clipTo(square, road, edge);
      // The pavement: off the road, inside the streets' edge; its outer
      // edge where it is cut.
      final rim = <(_Pt, _Pt)>[];
      final off = _clipTo(square, (x, z) => -road(x, z));
      final pave = _clipTo(off, outer, rim);

      if (onRoad.isNotEmpty) {
        _paintRoad(
          net,
          k,
          crossings[k],
          onRoad,
          cx,
          cz,
          centreColour,
          lineColour,
          (whole) => byStyle(whole, (poly, style) {
            final roadId = streetFinishes(style).$1;
            // (Under snow an asphalt road is slush laid along it: banks
            // at its kerbs, tyre tracks down its lanes, snow_ground.dart.)
            if (d.snowy && _slushes.contains(roadId)) {
              final f = slushRoadFinish(d.snow);
              final line = net.line(k);
              lay(
                meshFor(slushRoadMaterial, f),
                poly,
                roadY,
                f.metres,
                uv: (x, z) {
                  final (across, along) = _alongLine(line, x, z);
                  final sc = net.sectionAt(k, along);
                  final w = math.max(1.0, sc.left + sc.right);
                  return (
                    (0.5 + (across - (sc.right - sc.left) / 2) / w).clamp(
                      0.01,
                      0.99,
                    ),
                    along / f.metres,
                  );
                },
              );
              return;
            }
            final m = groundMat(roadId);
            lay(meshFor(m, finishes[m]!), poly, roadY, repeat[m]!);
          }),
          (poly, colour) {
            final m = streetPaintMaterial(colour);
            lay(meshFor(m, streetPaint(colour)), poly, roadY, 2);
          },
        );
      }
      if (pave.isNotEmpty) {
        final km = groundMat(kerbId);
        final kerbBand = _clipTo(pave, (x, z) => road(x, z) - kerbWidth);
        final rest = _clipTo(pave, (x, z) => kerbWidth - road(x, z));
        if (kerbBand.isNotEmpty) {
          lay(meshFor(km, finishes[km]!), kerbBand, walkY, repeat[km]!);
        }
        if (rest.isNotEmpty) {
          byStyle(rest, (poly, style) {
            final wm = groundMat(streetFinishes(style).$2);
            lay(meshFor(wm, finishes[wm]!), poly, walkY, repeat[wm]!);
          });
        }
      }
      // The kerb's face: from the road up to the pavement, facing the
      // road (where there is a pavement and a kerb).
      for (final (a, b) in along(edge)) {
        final mx = (a.$1 + b.$1) / 2, mz = (a.$2 + b.$2) / 2;
        // (No pavement there: the roadside, edge_build.dart.)
        if (outer(mx, mz) >= -0.05) roadsides?.add((a, b, k));
        if (outer(mx, mz) >= -0.05 || net.kerbAt(mx, mz) <= 0) continue;
        final n = _down(road, mx, mz);
        final km = groundMat(kerbId);
        meshFor(km, finishes[km]!).wall(
          a,
          b,
          (roadY(a.$1, a.$2), roadY(b.$1, b.$2)),
          (walkY(a.$1, a.$2), walkY(b.$1, b.$2)),
          n,
          repeat[km]!,
        );
      }
      // The pavement's outer edge: down from it to the land, facing out.
      for (final (a, b) in along(rim)) {
        final mx = (a.$1 + b.$1) / 2, mz = (a.$2 + b.$2) / 2;
        if (net.kerbAt(mx, mz) <= 0) continue;
        final n = -_down(outer, mx, mz);
        final style = mixed && styleBorder(st.style, mx, mz) > 0
            ? styles.firstWhere((s) => s != st.style)
            : st.style;
        final wm = groundMat(streetFinishes(style).$2);
        meshFor(wm, finishes[wm]!).wall(
          a,
          b,
          (land(a.$1, a.$2) - 0.05, land(b.$1, b.$2) - 0.05),
          (walkY(a.$1, a.$2), walkY(b.$1, b.$2)),
          n,
          repeat[wm]!,
        );
      }
    }
  }

  _bridgeParts(d, net, finishes, parts, only);
  _tunnelParts(d, net, finishes, parts, only);
  _railParts(d, net, parts, only);
  parts
    ..addAll(_hillParts(d, net, finishes, only))
    ..addAll(_muralParts(d, net, only));

  final info = [
    for (var i = 0; i < net.streets.length; i++)
      {
        ...net.streets[i].toJson(),
        'line': [
          for (final (x, z) in net.line(i)) [round4(x), round4(z)],
        ],
        'crossings': [
          for (final (a, b) in crossings[i]) [round4(a), round4(b)],
        ],
      },
  ];
  var first = true;
  for (final e in meshes.entries) {
    if (e.value.isEmpty) continue;
    final paint = e.key.startsWith('street:');
    parts.add(
      RoomPart(
        'street_${e.key.replaceAll(':', '_')}',
        mesh: e.value.build(onLandSortBack),
        material: _wetOrDry(d, finishes, e.key),
        layer: -1,
        extras: {
          'street': paint ? 'paint' : 'surface',
          // (Painted lines are laid in the road, not over it: the road is
          // cut where they are, so the road is these with the surface.)
          if (e.key.startsWith('street:paint')) 'inRoad': true,
          if (first) 'streets': info,
          ..._wetLooks(d, finishes, e.key),
        },
      ),
    );
    first = false;
  }
}

/// Which way [f] falls fastest at ([x], [z]), level (the way to its
/// inside).
Vector3 _down(double Function(double, double) f, double x, double z) {
  const e = 0.05;
  final gx = f(x + e, z) - f(x - e, z), gz = f(x, z + e) - f(x, z - e);
  final v = Vector3(-gx, 0, -gz);
  return v.length < 1e-9 ? Vector3(0, 0, 1) : v.normalized();
}

/// Road [poly] (in the square round ([cx], [cz]), street [k] the
/// nearest) as plain road ([plain]) and painted lines ([paint]): the
/// centre line (or the lines along a median), the lane lines between
/// lanes going the same way, the edge lines and the zebra crossings, the
/// lines left out where another road joins and across a crossing. Lines
/// follow the road round its curves and out where it widens.
void _paintRoad(
  StreetNet net,
  int k,
  List<(double, double)> crossings,
  List<_Pt> poly,
  double cx,
  double cz,
  int centreColour,
  int lineColour,
  void Function(List<_Pt>) plain,
  void Function(List<_Pt>, int) paint, {
  bool alone = false,
}) {
  final marks = <(_Shape, int)>[];
  // (A fork and its street are one road where they lie over each other:
  // both's lines.)
  final one = !net.hasForks
      ? [k]
      : net.forkParts(k, net.spot(k, cx, cz).s, more: 2);
  for (final j in one) {
    _roadLines(
      net,
      j,
      j == k ? crossings : const [],
      cx,
      cz,
      centreColour,
      lineColour,
      marks,
      alone: alone,
      one: one,
    );
  }
  var pieces = [poly];
  for (final (shape, colour) in marks) {
    final next = <List<_Pt>>[];
    for (final p in pieces) {
      final (inside, outside) = _split(p, shape);
      if (inside.isNotEmpty) paint(inside, colour);
      next.addAll(outside);
    }
    pieces = next;
  }
  for (final p in pieces) {
    plain(p);
  }
}

/// Street [k]'s painted lines by ([cx], [cz]), added to [marks] ([one]:
/// the streets it is one road with there, a fork's).
void _roadLines(
  StreetNet net,
  int k,
  List<(double, double)> crossings,
  double cx,
  double cz,
  int centreColour,
  int lineColour,
  List<(_Shape, int)> marks, {
  required bool alone,
  required List<int> one,
}) {
  final st = net.streets[k];
  final sp = net.spot(k, cx, cz);
  // (Where a corner is along the street and to its right, from the
  // stretch the square is nearest, run on past its ends.)
  final (
    double Function(double, double) s,
    double Function(double, double) o,
  ) = sp.seg < 0
      ? ((x, z) => 0.0, (x, z) => 0.0)
      : (
          (x, z) => net.local(k, sp.seg, x, z).$1,
          (x, z) => net.local(k, sp.seg, x, z).$2,
        );
  final lw = st.laneWidth;
  final here = net.lanesAt(k, sp.s);
  final hs = net.sectionAt(k, sp.s);
  final half = math.max(hs.left, hs.right);
  // (Does the cross-section change along this stretch? Then the lines
  // follow it: worked out where each corner is along the road.)
  final changing = st.byPieces && st.pieces.any((p) => p.changes);
  RoadSection sec(double sv) => changing ? net.sectionAt(k, sv) : hs;
  RoadLanes lanes(double sv) => changing ? net.lanesAt(k, sv) : here;
  // (Off a road it forks from, but for its own far edge, which is that
  // road's edge at first.)
  final fork = one.length > 1 ? net.forkOf(k) : null;
  final under = [
    if (fork != null)
      for (final j in one)
        if (net.after(j) < net.after(k)) j,
  ];
  final forks = [
    for (final j in one)
      if (j != k && net.forkOf(j)?.host == k) j,
  ];
  // A band along: o from [lo] to [hi] (each at s), s from [a] to [b]
  // (null: all), where [when] (at s) is at most 0.
  void band(
    double Function(double s) lo,
    double Function(double s) hi,
    int colour, [
    double? a,
    double? b,
    double Function(double s)? when,
    double Function(double x, double z)? where,
    bool over = false,
  ]) {
    marks.add((
      [
        (x, z) => lo(s(x, z)) - o(x, z),
        (x, z) => o(x, z) - hi(s(x, z)),
        if (a != null) (x, z) => a - s(x, z),
        if (b != null) (x, z) => s(x, z) - b,
        if (when != null) (x, z) => when(s(x, z)),
        ?where,
        if (!over)
          for (final j in under) (x, z) => 0.3 - net.roadOver(j, x, z),
      ],
      colour,
    ));
  }

  // Dashes [dash] long [gap] apart, [lo] to [hi] across.
  void dashes(
    double Function(double s) lo,
    double Function(double s) hi,
    int colour,
    double dash,
    double gap, [
    double Function(double s)? when,
    double Function(double x, double z)? where,
  ]) {
    final n0 = ((sp.s - 1) / (dash + gap)).floor() - 1;
    final n1 = ((sp.s + 1) / (dash + gap)).ceil() + 1;
    for (var n = n0; n <= n1; n++) {
      final a = n * (dash + gap);
      band(lo, hi, colour, a, a + dash, when, where);
    }
  }

  // (Lines stop at a bend of a street laid through points: each side's
  // own stretch would cross there. A road laid in pieces has none.)
  final line = net.line(k);
  var bend = false;
  if (!st.byPieces) {
    for (var b = 1; b + 1 < line.length; b++) {
      final dx = cx - line[b].$1, dz = cz - line[b].$2;
      if (dx * dx + dz * dz < (half + 0.6) * (half + 0.6)) bend = true;
    }
  }
  // Where slip roads run beside it ([RoadSlip.beside]): a broken line
  // between the two, no edge lines.
  final slips = <({bool right, double a, double b, double from})>[
    for (var j = 0; j < net.streets.length; j++)
      if (net.slipOf(j) == k)
        if (net.leadOf(j) case final l?)
          (
            right: net.streets[j].slip!.right,
            a: math.min(l.hostS(0), l.hostS(l.len)),
            b: math.max(l.hostS(0), l.hostS(l.len)),
            from: l.hostS(0),
          ),
  ];
  double besideSlip(double v, bool right) => [
    -1.0,
    for (final r in slips)
      if (r.right == right) math.min(v - r.a, r.b - v),
  ].reduce(math.max);
  if (st.edges) {
    for (final r in slips) {
      // (From where the slip road is half its width.)
      final a = r.a == r.from ? r.a + 4 : r.a;
      final b = r.b == r.from ? r.b - 4 : r.b;
      double edge(double v) => r.right ? sec(v).right - 0.12 : -sec(v).left;
      dashes(
        edge,
        (v) => edge(v) + 0.12,
        lineColour,
        2,
        2,
        (v) => math.max(a - v, v - b),
      );
    }
  }
  final crossing = crossings.any((r) => sp.s > r.$1 - 0.6 && sp.s < r.$2 + 0.6);
  // (A bridge's deck is on its own: what passes under it does not stop
  // its lines.)
  final joined =
      !alone &&
      net.others(k, cx, cz, past: 0, skip: one.length > 1 ? one : null) < 1.0;
  // (Lines stop a little short of the road's ends.)
  final ends =
      !net.loop(k) &&
      ((sp.s < 1.0 && fork == null) || sp.s > net.length(k) - 1.0);
  if (!crossing && !joined && !ends && !bend) {
    // The centre line, where the two ways meet with no median between.
    final twoWay = here.forward >= 0.5 && here.backward >= 0.5;
    double c(double sv) => sec(sv).divide;
    double mid(double sv) => lanes(sv).median / 2;
    if (twoWay && here.median < 0.3) {
      // (Where a median starts or ends, the line stops at its nose.)
      double open(double sv) => lanes(sv).median - 0.3;
      switch (st.centre) {
        case StreetLine.none:
          break;
        case StreetLine.solid:
          band(
            (v) => c(v) - 0.06,
            (v) => c(v) + 0.06,
            centreColour,
            null,
            null,
            open,
          );
        case StreetLine.double:
          band(
            (v) => c(v) - 0.19,
            (v) => c(v) - 0.07,
            centreColour,
            null,
            null,
            open,
          );
          band(
            (v) => c(v) + 0.07,
            (v) => c(v) + 0.19,
            centreColour,
            null,
            null,
            open,
          );
        case StreetLine.dashed:
          dashes(
            (v) => c(v) - 0.06,
            (v) => c(v) + 0.06,
            centreColour,
            3,
            3,
            open,
          );
      }
    }
    // Lines along a median, either side of it (the centre line's
    // colour), where it is wide enough to have a kerb.
    if (st.edges && here.median >= 0.3) {
      double wide(double sv) => 0.6 - lanes(sv).median;
      band(
        (v) => c(v) + mid(v) + 0.25,
        (v) => c(v) + mid(v) + 0.4,
        centreColour,
        null,
        null,
        wide,
      );
      band(
        (v) => c(v) - mid(v) - 0.4,
        (v) => c(v) - mid(v) - 0.25,
        centreColour,
        null,
        null,
        wide,
      );
    }
    // Lane lines between lanes going the same way: dashed, longer gaps
    // on a fast road; each only where the lane outside it is (nearly)
    // its full width.
    final (dash, gap) = st.speedClass == RoadSpeed.highway
        ? (3.0, 9.0)
        : (3.0, 5.0);
    for (final right in const [true, false]) {
      final (nr, nl) = st.sides(here);
      final n = right ? nr : nl;
      final sign = right ? 1.0 : -1.0;
      for (var j = 1; j < n.ceil(); j++) {
        double at(double sv) => c(sv) + sign * (mid(sv) + j * lw);
        double full(double sv) {
          final (r, l) = st.sides(lanes(sv));
          return j + 0.9 - (right ? r : l);
        }

        dashes(
          (v) => at(v) - 0.06,
          (v) => at(v) + 0.06,
          lineColour,
          dash,
          gap,
          full,
        );
      }
    }
    if (st.edges && net.slipOf(k) >= 0) {
      // (A slip road's edges follow its taper out of its street's edge;
      // none where it is still too narrow for two lines.)
      final lead = net.leadOf(k)?.len ?? 0;
      double wide(double v) {
        final (lo, hi) = net.slipSpan(k, v);
        return 1.2 - (hi - lo);
      }

      band(
        (v) => net.slipSpan(k, v).$2 - 0.4,
        (v) => net.slipSpan(k, v).$2 - 0.25,
        lineColour,
        null,
        null,
        (v) => math.max(wide(v), net.slipSide(k) > 0 ? lead - v : -1),
      );
      band(
        (v) => net.slipSpan(k, v).$1 + 0.25,
        (v) => net.slipSpan(k, v).$1 + 0.4,
        lineColour,
        null,
        null,
        (v) => math.max(wide(v), net.slipSide(k) < 0 ? lead - v : -1),
      );
    } else if (st.edges && half > 1.2) {
      for (final right in const [true, false]) {
        // (A fork's own far edge; its street's where the fork leaves it:
        // broken across the mouth.)
        final far = fork != null && right == (fork.right == (fork.way > 0));
        final open = [
          for (final j in forks)
            if (net.forkOf(j)!.right == right) j,
        ];
        double lo(double v) => right ? sec(v).right - 0.4 : -sec(v).left + 0.25;
        double hi(double v) => right ? sec(v).right - 0.25 : -sec(v).left + 0.4;
        band(
          lo,
          hi,
          lineColour,
          null,
          null,
          slips.isEmpty ? null : (v) => besideSlip(v, right),
          open.isEmpty
              ? null
              : (x, z) =>
                    open.map((j) => -net.roadOver(j, x, z)).reduce(math.max),
          far,
        );
        for (final j in open) {
          dashes(
            lo,
            hi,
            lineColour,
            2,
            3,
            null,
            (x, z) => net.roadOver(j, x, z) + 1.2,
          );
        }
      }
    }
  }
  // Zebra crossings: bars along the road, across its width.
  for (final (a, b) in crossings) {
    if (sp.s < a - 0.6 || sp.s > b + 0.6) continue;
    final x = net.sectionAt(k, (a + b) / 2);
    for (var lo = -x.left + 0.4; lo + 0.5 <= x.right - 0.3; lo += 1.0) {
      band((_) => lo, (_) => lo + 0.5, lineColour, a, b);
    }
  }
}

// A bridge's concrete, each tinting the concrete photo tile: the
// parapets' tops and coping, their faces, the deck's edge beam, the
// underside, the piers.
const _bcTop = 0xFFFFFCF4, _bcFace = 0xFFF0EBE0, _bcBeam = 0xFFCFC8BA;
const _bcUnder = 0xFFB4AEA4, _bcPier = 0xFFE6E0D4;

/// [net]'s bridges as parts in [parts] (their finishes added to
/// [finishes]): each a deck along its street at its road's height, its
/// road with its lane lines, its median and walkways a kerb higher, a
/// low parapet along each side, the deck's faces down to its underside
/// ([bridgeDeck] deep) and its piers ([bridgePiers]) down to the land.
/// One part a material a bridge: `street_bridge_<street>_<n>_<material>`.
void _bridgeParts(
  RoomDesign d,
  StreetNet net,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  String groundMat(String id) {
    final m = groundMaterial(d, id);
    finishes[m] ??= _groundOr(d, id);
    return m;
  }

  for (var k = 0; k < net.streets.length; k++) {
    final st = net.streets[k];
    final rails = net.bridges(k).isEmpty
        ? const <List<RailSection>>[]
        : railSections(d, net, k);
    final railAt = {
      for (final run in rails)
        for (final s in run) s.id: s.middle,
    };
    for (final (bi, (a, b)) in net.bridges(k).indexed) {
      final meshes = <String, _StreetMesh>{};
      final repeat = <String, double>{};
      _StreetMesh meshFor(String material, [RoomFinish? f]) {
        f ??= finishes[material]!;
        finishes[material] ??= f;
        repeat[material] = f.metres;
        return meshes[material] ??= _StreetMesh();
      }

      final (roadId, walkId, kerbId, centreColour, lineColour) = streetFinishes(
        st.style,
      );
      final roadM = groundMat(roadId), walkM = groundMat(walkId);
      final kerbM = groundMat(kerbId);
      // (Its concrete: the concrete photo tile, each face tinted (tops
      // lightest, the underside darkest), a repeat every 1.5 m laid by
      // position so neighbouring faces line up.)
      final concrete = _TrackMesh();
      final up = Vector3(0, 1, 0);
      (double, double) uvTop(Vector3 q) => (q.x / 1.5, q.z / 1.5);
      (double, double) uvSide(Vector3 q) => ((q.x + q.z) / 1.5, -q.y / 1.5);
      double top(double s) => streetSurfaceAt(d, net, k, s);
      double level(double x, double z) {
        final sp = net.spot(k, x, z);
        return top(sp.s) + net.tilt(k, sp.s, sp.o);
      }

      final facing = _bankNormal(net, k);
      final facets = facing == null
          ? null
          : _Facets(level, -d.widthM / 2, -d.depthM / 2);
      final topAt = facets?.at ?? level;
      void lay(
        _StreetMesh mesh,
        List<_Pt> poly,
        double Function(double, double) y,
        double m,
      ) {
        for (final q in facets?.cut(poly) ?? [poly]) {
          mesh.flat(q, y, m, normal: facing);
        }
      }

      _Pt at(double s, double o) {
        final (x, z, fx, fz) = net.frameAt(k, s);
        return (x - fz * o, z + fx * o);
      }

      // (Whether all of it at s is off away from what is built.)
      final wide = net.maxHalf(k) + st.walk + 4;
      bool far(double s) {
        if (only == null) return false;
        final (x, z, _, _) = net.frameAt(k, s);
        return !only.holds(x, z, wide);
      }

      final n = math.max(2, ((b - a) / 1.0).ceil());
      final kerb = math.max(st.kerb, 0.0);
      final sections = parapetSections(d, net, k, a, b);
      for (final (g, p) in sections.indexed) {
        final (x, z) = at((p.from + p.to) / 2, 0);
        // (With the guardrail in front of it, in the same tile.)
        concrete.groups[g] = railAt[p.rail] ?? (x, z);
      }
      // (Which of its metres are open to a slip road or fork beside it.)
      final joins = deckJoins(net, k);
      final opens = <(int, bool), bool>{};
      bool open(int j, bool right) =>
          joins &&
          (opens[(j, right)] ??= deckOpen(
            d,
            net,
            k,
            a + (b - a) * (j + 0.5) / n,
            right: right,
          ));
      // Each metre along it: a band across.
      for (var j = 0; j < n; j++) {
        final s0 = a + (b - a) * j / n, s1 = a + (b - a) * (j + 1) / n;
        if (far(s0)) continue;
        // (Its cross-section's breaks at both ends: the walkway, the
        // road, the median, the road, the walkway, the parapets.)
        List<double> cuts(double s) {
          final sc = net.sectionAt(k, s);
          final m = net.lanesAt(k, s).median / 2;
          final (l, r) = bridgeEdges(net, k, s);
          final (lo, hi) = deckRoad(net, k, s, sc);
          return [
            -l,
            -l + parapetWide(st),
            lo,
            (sc.divide - m).clamp(lo, hi),
            (sc.divide + m).clamp(lo, hi),
            hi,
            r - parapetWide(st),
            r,
          ];
        }

        final c0 = cuts(s0), c1 = cuts(s1);
        List<_Pt> quad(int lo, int hi) => [
          at(s0, c0[lo]),
          at(s1, c1[lo]),
          at(s1, c1[hi]),
          at(s0, c0[hi]),
        ];
        bool wide(int lo, int hi) =>
            c0[hi] - c0[lo] > 0.01 || c1[hi] - c1[lo] > 0.01;
        // The road either side of the median, its lines painted on.
        for (final (lo, hi) in const [(2, 3), (4, 5)]) {
          if (!wide(lo, hi)) continue;
          final q = quad(lo, hi);
          final cx = (q[0].$1 + q[2].$1) / 2, cz = (q[0].$2 + q[2].$2) / 2;
          _paintRoad(
            net,
            k,
            const [],
            q,
            cx,
            cz,
            centreColour,
            lineColour,
            (poly) => lay(meshFor(roadM), poly, topAt, repeat[roadM]!),
            (poly, colour) {
              final m = streetPaintMaterial(colour);
              lay(meshFor(m, streetPaint(colour)), poly, topAt, 2);
            },
            alone: true,
          );
        }
        // The walkways and the median, a kerb higher, their kerbs'
        // faces towards the road.
        double raised(double x, double z) => topAt(x, z) + kerb;
        // (Open to a slip road beside it: no walkway or parapet there.)
        final openL = open(j, false), openR = open(j, true);
        for (final (lo, hi, face) in const [(1, 2, 2), (3, 4, -1), (5, 6, 5)]) {
          if (!wide(lo, hi)) continue;
          if (lo == 1 && openL || lo == 5 && openR) continue;
          lay(
            meshFor(lo == 3 ? kerbM : walkM),
            quad(lo, hi),
            raised,
            repeat[lo == 3 ? kerbM : walkM]!,
          );
          for (final e in face < 0 ? [3, 4] : [face]) {
            if (kerb <= 0) continue;
            final p0 = at(s0, c0[e]), p1 = at(s1, c1[e]);
            final y0 = top(s0) + net.tilt(k, s0, c0[e]);
            final y1 = top(s1) + net.tilt(k, s1, c1[e]);
            final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
            // (Facing the road: right at the left walkway's edge and the
            // median's right edge, left at the others.)
            final side = (e == 2 || e == 4) ? 1.0 : -1.0;
            for (final (q0, q1) in facets?.cutLine(p0, p1) ?? [(p0, p1)]) {
              final (h0, h1) = facets == null
                  ? (y0, y1)
                  : (topAt(q0.$1, q0.$2), topAt(q1.$1, q1.$2));
              meshFor(kerbM).wall(
                q0,
                q1,
                (h0, h1),
                (h0 + kerb, h1 + kerb),
                Vector3(-fz * side, 0, fx * side),
                repeat[kerbM]!,
              );
            }
          }
        }
        // The deck's edges and its underside.
        final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
        Vector3 p(double s, int cut, double h) {
          final o = (s == s0 ? c0 : c1)[cut];
          final (x, z) = at(s, o);
          return Vector3(x, top(s) + net.tilt(k, s, o) + h, z);
        }

        for (final (lo, hi, side) in const [(0, 1, -1.0), (6, 7, 1.0)]) {
          final base = st.walk > 0 ? kerb : 0.0;
          final outer = side < 0 ? lo : hi;
          final out = Vector3(-fz * side, 0, fx * side);
          if (side < 0 ? openL : openR) {
            // (The deck goes on to the other road's edge, whatever the
            // two's heights and leans.)
            final edge = side < 0 ? 2 : 5;
            // (A fork's against its street's: road under the seam, so no
            // daylight shows through it.)
            if (net.forkOf(k) case final f?
                when s0 < f.len && forkHostRight(f) == side > 0) {
              final e0 = c0[edge], e1 = c1[edge];
              lay(
                meshFor(roadM),
                [
                  at(s0, e0 - 0.3),
                  at(s1, e1 - 0.3),
                  at(s1, e1 + 0.3),
                  at(s0, e0 + 0.3),
                ],
                (x, z) => topAt(x, z) - 0.02,
                repeat[roadM]!,
              );
            }
            final g0 = deckGore(d, net, k, s0, right: side > 0);
            final g1 = deckGore(d, net, k, s1, right: side > 0);
            if (g0 == null && g1 == null) continue;
            Vector3 gore(double s, (double, double, double)? g) => g == null
                ? p(s, edge, -0.015)
                : Vector3(g.$1, g.$2 - 0.015, g.$3);
            concrete.quad(
              p(s0, edge, -0.015),
              p(s1, edge, -0.015),
              gore(s1, g1),
              gore(s0, g0),
              _bcFace,
              facing: up,
              uvOf: uvTop,
            );
            continue;
          }
          // (A viaduct's barriers: viaduct_build.dart.)
          if (st.viaduct != null) continue;
          // (Where it starts again past an open stretch: the deck's end;
          // the parapet's is its section's.)
          for (final (s, q, way) in [(s0, j - 1, -1.0), (s1, j + 1, 1.0)]) {
            if (q < 0 || q >= n || !open(q, side > 0)) continue;
            concrete.quad(
              p(s, lo, -bridgeDeck),
              p(s, hi, -bridgeDeck),
              p(s, hi, base),
              p(s, lo, base),
              _bcFace,
              facing: Vector3(fx * way, 0, fz * way),
              uvOf: uvSide,
            );
          }
          // (The deck's own edge: it stays when the parapet breaks, its
          // top under the parapet too.)
          concrete.quad(
            p(s0, outer, -bridgeDeck),
            p(s1, outer, -bridgeDeck),
            p(s1, outer, -0.05),
            p(s0, outer, -0.05),
            _bcBeam,
            facing: out,
            uvOf: uvSide,
          );
          concrete.quad(
            p(s0, outer, -0.05),
            p(s1, outer, -0.05),
            p(s1, outer, base),
            p(s0, outer, base),
            _bcFace,
            facing: out,
            uvOf: uvSide,
          );
          concrete.quad(
            p(s0, lo, base),
            p(s1, lo, base),
            p(s1, hi, base),
            p(s0, hi, base),
            _bcUnder,
            facing: up,
            uvOf: uvTop,
          );
        }
        if (st.viaduct != null) continue;
        concrete.quad(
          p(s0, 0, -bridgeDeck),
          p(s1, 0, -bridgeDeck),
          p(s1, 7, -bridgeDeck),
          p(s0, 7, -bridgeDeck),
          _bcUnder,
          facing: -up,
          uvOf: uvTop,
        );
      }
      // The parapets, section by section (each one's triangles together):
      // tops, inner faces, outer faces with a coping band along the top,
      // and their ends, seen once the section beside one has gone.
      // (A viaduct's barriers: viaduct_build.dart.)
      for (final (g, section) in sections.indexed) {
        if (st.viaduct != null) break;
        final side = section.right ? 1.0 : -1.0;
        final base = st.walk > 0 ? kerb : 0.0;
        const t = bridgeParapet;
        concrete.tag = g * MeshTags.parts;
        for (var j = 0; j < n; j++) {
          final s0 = a + (b - a) * j / n, s1 = a + (b - a) * (j + 1) / n;
          final from = math.max(s0, section.from);
          final to = math.min(s1, section.to);
          if (to - from < 1e-6 || far(s0)) continue;
          // (Straight between this metre's two ends, as the deck is.)
          Vector3 end(double s, bool outer, double h) {
            final (l, r) = bridgeEdges(net, k, s);
            final o =
                ((section.right ? r : l) - (outer ? 0 : bridgeParapetWidth)) *
                side;
            final (x, z) = at(s, o);
            return Vector3(x, top(s) + net.tilt(k, s, o) + h, z);
          }

          Vector3 q(double s, bool outer, double h) {
            final f = (s - s0) / (s1 - s0);
            if (f <= 0) return end(s0, outer, h);
            if (f >= 1) return end(s1, outer, h);
            final p = end(s0, outer, h);
            return p + (end(s1, outer, h) - p) * f;
          }

          final (_, _, fx, fz) = net.frameAt(k, (s0 + s1) / 2);
          final out = Vector3(-fz * side, 0, fx * side);
          void face(
            (bool, double) lo,
            (bool, double) hi,
            int colour,
            Vector3 facing,
            (double, double) Function(Vector3 q) uvOf,
          ) => concrete.quad(
            q(from, lo.$1, lo.$2),
            q(to, lo.$1, lo.$2),
            q(to, hi.$1, hi.$2),
            q(from, hi.$1, hi.$2),
            colour,
            facing: facing,
            uvOf: uvOf,
          );
          face((false, base + t), (true, base + t), _bcTop, up, uvTop);
          face((false, base), (false, base + t), _bcFace, -out, uvSide);
          face((true, base + t - 0.18), (true, base + t), _bcTop, out, uvSide);
          face((true, base), (true, base + t - 0.18), _bcFace, out, uvSide);
          for (final (s, way) in [
            if (from == section.from) (from, -1.0),
            if (to == section.to) (to, 1.0),
          ]) {
            concrete.quad(
              q(s, false, base),
              q(s, true, base),
              q(s, true, base + t),
              q(s, false, base + t),
              _bcFace,
              facing: Vector3(fx, 0, fz) * way,
              uvOf: uvSide,
            );
          }
        }
        concrete.tag = -1;
      }
      // Its ends' faces, under the road (where its embankments meet it).
      for (final (s, way) in [(a, -1.0), (b, 1.0)]) {
        if (far(s)) continue;
        final (l, r) = bridgeEdges(net, k, s);
        final (_, _, fx, fz) = net.frameAt(k, s);
        final (lx, lz) = at(s, -l);
        final (rx, rz) = at(s, r);
        final yl = top(s) + net.tilt(k, s, -l), yr = top(s) + net.tilt(k, s, r);
        concrete.quad(
          Vector3(lx, yl - bridgeDeck, lz),
          Vector3(rx, yr - bridgeDeck, rz),
          Vector3(rx, yr - 0.05, rz),
          Vector3(lx, yl - 0.05, lz),
          _bcBeam,
          facing: Vector3(fx * way, 0, fz * way),
          uvOf: uvSide,
        );
      }
      // The piers: square columns from the land to a wider cap under
      // the deck.
      if (st.viaduct != null) {
        _viaduct(d, net, k, bi, a, b, concrete, parts, sections, (s, right) {
          final j = ((s - a) / (b - a) * n).floor().clamp(0, n - 1);
          return open(j, right);
        }, far);
      }
      for (final (px, pz, foot, cap, fx, fz)
          in st.viaduct != null
              ? const <(double, double, double, double, double, double)>[]
              : bridgePiers(d, net, k, a, b)) {
        if (only != null && !only.holds(px, pz, 4)) continue;
        final along = Vector3(fx, 0, fz), across = Vector3(-fz, 0, fx);
        const h = bridgePier / 2;
        // (Under a banked deck its cap leans with it.)
        final lean = net.banked(k)
            ? -net.bankAt(k, net.spot(k, px, pz).s) * math.pi / 180
            : 0.0;
        final capAcross = across * math.cos(lean) + up * math.sin(lean);
        final capUp = up * math.cos(lean) - across * math.sin(lean);
        final neck = lean == 0 ? 0.35 : 0.2;
        concrete.box(
          Vector3(px, (foot + cap - neck) / 2, pz),
          across,
          up,
          along,
          Vector3(h, (cap - neck - foot) / 2, h),
          _bcPier,
          metres: 1.5,
        );
        concrete.box(
          Vector3(px, cap, pz) - capUp * 0.175,
          capAcross,
          capUp,
          along,
          Vector3(h + 0.25, 0.175, h + 0.12),
          _bcFace,
          metres: 1.5,
          bottom: true,
        );
      }
      if (!concrete.isEmpty) {
        parts.add(
          RoomPart(
            'street_bridge_${st.id}_${bi}_concrete',
            mesh: concrete.build(),
            material: 'tex:np_concrete',
            extras: {'street': 'bridge', 'bridge': '${st.id}_$bi'},
          ),
        );
      }
      for (final e in meshes.entries) {
        if (e.value.isEmpty) continue;
        parts.add(
          RoomPart(
            'street_bridge_${st.id}_${bi}_${e.key.replaceAll(':', '_')}',
            mesh: e.value.build(0),
            material: _wetOrDry(d, finishes, e.key),
            extras: {
              'street': 'bridge',
              'bridge': '${st.id}_$bi',
              if (e.key.startsWith('street:paint')) 'inRoad': true,
              ..._wetLooks(d, finishes, e.key),
            },
          ),
        );
      }
    }
  }
}

/// [net]'s guardrails as parts in [parts] (`street_rails_<street>`, its
/// extras `street: rails`): a steel W-beam along each run of
/// [streetRails], its face to the road and its back flat, on posts every
/// [railPostGap] metres reaching down to the land (to the deck on a
/// bridge), the Track kit's guardrail in the world's steel.
void _railParts(
  RoomDesign d,
  StreetNet net,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  final up = Vector3(0, 1, 0);
  for (var i = 0; i < net.streets.length; i++) {
    final mesh = _TrackMesh();
    for (final run in railSections(d, net, i)) {
      final pts = [
        for (final s in run) ...[...s.points.take(s.points.length - 1)],
        run.last.points.last,
      ];
      final sgn = run.first.right ? 1.0 : -1.0;
      // (Each length's way out from the road, level, and the joints
      // between them mitred, so the lengths meet corner to corner; the
      // steel tile runs on along the rail.)
      final foot = [for (final (_, x, y, z, _) in pts) Vector3(x, y, z)];
      final segOut = List<Vector3?>.filled(pts.length, null);
      final along = List<double>.filled(pts.length, 0);
      for (var k = 0; k + 1 < pts.length; k++) {
        final dx = foot[k + 1].x - foot[k].x, dz = foot[k + 1].z - foot[k].z;
        final l = math.sqrt(dx * dx + dz * dz);
        along[k + 1] = along[k] + l;
        // (Out from the road: right of the way it runs on its right.)
        if (l >= 1e-6) segOut[k] = Vector3(-dz / l, 0, dx / l) * sgn;
      }
      final joint = _barrierJoints(segOut, pts.length - 1, false);
      var k = 0;
      for (final section in run) {
        // (Its own triangles in one piece: its beam, then each post.)
        final group = mesh.groups.length * MeshTags.parts;
        mesh.groups[mesh.groups.length] = section.middle;
        mesh.tag = group;
        final first = k;
        for (; k < first + section.points.length - 1; k++) {
          final outV = segOut[k];
          if (outV == null) continue;
          _railBeam(
            mesh,
            foot[k],
            foot[k + 1],
            joint[k]!,
            joint[k + 1]!,
            along[k],
            along[k + 1],
            outV,
            railHeight,
            _railSteel,
          );
        }
        // The posts behind it, down to the land.
        for (final (n, (s, x, y, z, ground)) in section.posts.indexed) {
          mesh.tag = group + 1 + n;
          // (Turned as the length it stands on is.)
          var on = first;
          while (on < k - 1 && (segOut[on] == null || pts[on + 1].$1 < s)) {
            on++;
          }
          final outV = segOut[on];
          if (outV == null) continue;
          final low = math.min(ground, y) - 0.1;
          final h = (y + 0.72 - low) / 2;
          mesh.box(
            Vector3(x, low + h, z) + outV * 0.15,
            outV,
            up,
            Vector3(outV.z, 0, -outV.x) * sgn,
            Vector3(0.05, h, 0.06),
            _railPost,
          );
        }
      }
    }
    if (mesh.isEmpty) continue;
    parts.add(
      RoomPart(
        'street_rails_${net.streets[i].id}',
        mesh: mesh.build(),
        material: 'tex:worn',
        extras: {'street': 'rails', 'of': net.streets[i].id},
      ),
    );
  }
}

/// A guardrail's beam and posts, each tinting the worn steel tile.
const _railSteel = 0xFFB4BAC2, _railPost = 0xFF8E949C;

/// The material a street mesh in [material] is drawn with: its wet twin
/// ([wetMaterial]) when [d] is wet after rain ([RoomDesign.rainy]).
String _wetOrDry(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  String material,
) => d.rainy && _wetTwin(d, finishes, material) != null
    ? _wetTwin(d, finishes, material)!
    : material;

/// Its wet twin's material, its finish added to [finishes] (null: none,
/// as under snow, or a material with no finish of its own).
String? _wetTwin(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  String material,
) {
  if (!d.outdoor || d.snowy) return null;
  final f = material == 'floor' ? _groundOr(d, d.floor) : finishes[material];
  if (f == null) return null;
  final w = wetMaterial(material == 'floor' ? 'ground:${d.floor}' : material);
  finishes[w] ??= wetFinish(f, d.rainy ? d.wet : 1);
  return w;
}

/// A street mesh's two looks for its extras: `dry` and `wet`, the
/// materials a game swaps between after rain (both in the file).
Map<String, Object?> _wetLooks(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  String material,
) {
  final w = _wetTwin(d, finishes, material);
  if (w == null) return const {};
  return {'dry': material, 'wet': w};
}
