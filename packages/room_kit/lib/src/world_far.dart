/// The light versions of a world's tiles (WORLD_FORMAT.md, "The light
/// versions"): a far tile for each tile, made from the tile's own built
/// parts (its land on a coarse grid that keeps every point of the tile's
/// edges, its roads as ribbons, its water, its buildings and trees as
/// plain masses, its lit windows, a mountain road's painted walls), and a far block for each square of
/// tiles, coarser again, for the far distance.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'build.dart';
import 'design.dart';
import 'finishes.dart';
import 'glb_export.dart' show glbTints;
import 'skater_art.dart' show roomTexture;
import 'world_cut.dart';

part 'world_far_sky.dart';

/// A far tile's land has this many squares a side (8 m ones in a 96 m
/// tile); a far block's are [farBlockStride] of them wide.
const farCells = 12;
const farBlockStride = 4;

/// How far round each corner of its land a far block takes the mean of the
/// lamps' light, in a world of [tileSize] m tiles: halfway to the next.
double farBlockSpread(double tileSize) =>
    tileSize / farCells * farBlockStride / 2;

/// A far block is this many tiles a side.
const farBlockTiles = 4;

/// The most triangles in a far tile and in a far block.
const farBudget = 1500;

/// The share of a far tile's or block's triangles its things always
/// have (buildings, woods, lit windows), however many its land and roads
/// take: where the land is heavy (a wide tile has many edge points) it
/// goes that much over its triangles, not bare. And the share of the
/// things' triangles kept for lit windows, when there are any (a tower
/// dark at night in the distance is a step in the picture where the full
/// tile takes over).
const farThingsShare = 1 / 3, farWindowShare = 0.4;
const farBlockBudget = 2000;

/// How far a road's ribbon lies over the land under it, and how far the
/// far land is let down under a road (so the ribbon is what shows).
const _lift = 0.1, _blockLift = 0.4, _under = 0.4;

double _lin(double v) =>
    v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _unlin(double v) =>
    v <= 0.0031308 ? v * 12.92 : 1.055 * math.pow(v, 1 / 2.4) - 0.055;

/// A picture's colour from far off: the mean of its texels as light
/// (see-through ones by how much they show), as an sRGB colour.
int pictureMean(Uint32List px) {
  var r = 0.0, g = 0.0, b = 0.0, n = 0.0;
  for (final c in px) {
    final a = (c >>> 24) / 255;
    if (a == 0) continue;
    r += _lin((c >> 16 & 0xFF) / 255) * a;
    g += _lin((c >> 8 & 0xFF) / 255) * a;
    b += _lin((c & 0xFF) / 255) * a;
    n += a;
  }
  if (n == 0) return 0xFFFFFFFF;
  int ch(double v) => (_unlin(v / n) * 255).round().clamp(0, 255);
  return 0xFF000000 | ch(r) << 16 | ch(g) << 8 | ch(b);
}

/// Each material's colour from far off, worked out once.
class _Means {
  _Means(this.textures);
  final Map<String, (RoomFinish, Uint32List)> textures;
  final _of = <String, int>{};

  int of(String material) => _of[material] ??= () {
    if (textures[material] case (_, final px)) return pictureMean(px);
    // (A water's own colour is in its name.)
    final hex = material.split(RegExp('[:_]')).last;
    if (hex.length == 6) {
      if (int.tryParse(hex, radix: 16) case final c?) return 0xFF000000 | c;
    }
    return 0xFFFFFFFF;
  }();
}

/// Triangles in one space, each corner with its normal and its colour
/// before light (0 to 255 a channel): 27 numbers a triangle.
class _Soup {
  final v = <double>[];

  /// Each triangle's picture's colour from far off.
  final tint = <int>[];
  int get count => v.length ~/ 27;

  void add(RoomPart p, Matrix4 at, _Means means) {
    final mesh = p.mesh!;
    final mean = means.of(p.material);
    final turn = at.getRotation();
    final pos = mesh.positions, nrm = mesh.normals, cols = mesh.colors;
    for (var t = 0; t < mesh.indices.length ~/ 3; t++) {
      tint.add(mean & 0xFFFFFF);
    }
    for (final i in mesh.indices) {
      final w = at.transformed3(
        Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]),
      );
      final n = turn.transformed(
        Vector3(nrm[i * 3], nrm[i * 3 + 1], nrm[i * 3 + 2]),
      );
      final c = cols == null ? 0xFFFFFFFF : cols[i];
      v
        ..add(w.x)
        ..add(w.y)
        ..add(w.z)
        ..add(n.x)
        ..add(n.y)
        ..add(n.z)
        ..add((c >> 16 & 0xFF).toDouble())
        ..add((c >> 8 & 0xFF).toDouble())
        ..add((c & 0xFF).toDouble());
    }
  }
}

/// Whether [p] (and what is under it) shows now.
bool _shown(RoomPart p) => p.visible && !p.stub && p.extras['visible'] != false;

bool _glows(String m) =>
    m == 'glow' || m == 'dim' || m.startsWith('glow:') || m.startsWith('dim:');

/// [p] and all under it that [take] says, into [soup], [p]'s parent at
/// [at].
void _gather(
  RoomPart p,
  Matrix4 at,
  _Soup soup,
  _Means means,
  bool Function(RoomPart) take,
) {
  if (!_shown(p)) return;
  final here = at * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
  if (p.mesh != null && take(p)) soup.add(p, here, means);
  for (final c in p.children) {
    _gather(c, here, soup, means, take);
  }
}

/// A point of a surface: its height, normal, its colour before light
/// and its picture's colour from far off ([t], RGB).
typedef _Hit = ({double y, Vector3 n, double r, double g, double b, int t});

/// The triangles of a [_Soup] by the square of ground they are over.
class _Sampler {
  _Sampler(this.soup, [this.cell = 2.0]) {
    final v = soup.v;
    for (var t = 0; t < soup.count; t++) {
      final o = t * 27;
      final x0 = math.min(v[o], math.min(v[o + 9], v[o + 18]));
      final x1 = math.max(v[o], math.max(v[o + 9], v[o + 18]));
      final z0 = math.min(v[o + 2], math.min(v[o + 11], v[o + 20]));
      final z1 = math.max(v[o + 2], math.max(v[o + 11], v[o + 20]));
      for (var i = (x0 / cell).floor(); i <= (x1 / cell).floor(); i++) {
        for (var j = (z0 / cell).floor(); j <= (z1 / cell).floor(); j++) {
          (_cells[_key(i, j)] ??= []).add(t);
        }
      }
    }
  }
  final _Soup soup;
  final double cell;
  final _cells = <int, List<int>>{};
  static int _key(int i, int j) => (i + 100000) * 400000 + (j + 100000);

  /// The highest of it over ([x], [z]), or null.
  _Hit? hit(double x, double z) {
    final list = _cells[_key((x / cell).floor(), (z / cell).floor())];
    if (list == null) return null;
    final v = soup.v;
    _Hit? best;
    for (final t in list) {
      final o = t * 27;
      final ax = v[o], az = v[o + 2];
      final bx = v[o + 9], bz = v[o + 11];
      final cx = v[o + 18], cz = v[o + 20];
      final den = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
      if (den.abs() < 1e-12) continue;
      final u = ((bz - cz) * (x - cx) + (cx - bx) * (z - cz)) / den;
      final w = ((cz - az) * (x - cx) + (ax - cx) * (z - cz)) / den;
      final q = 1 - u - w;
      if (u < -1e-6 || w < -1e-6 || q < -1e-6) continue;
      double mix(int k) => v[o + k] * u + v[o + 9 + k] * w + v[o + 18 + k] * q;
      final y = mix(1);
      if (best != null && y <= best.y) continue;
      best = (
        y: y,
        n: Vector3(mix(3), mix(4), mix(5)),
        r: mix(6),
        g: mix(7),
        b: mix(8),
        t: soup.tint[t],
      );
    }
    return best;
  }

  /// As [hit], its colour and normal the mean of the points [by] metres
  /// round it (a point where grounds meet is of them all).
  _Hit? round(double x, double z, [double by = 0.3]) {
    final own = hit(x, z);
    var r = 0.0, g = 0.0, b = 0.0, k = 0;
    var tr = 0, tg = 0, tb = 0;
    final n = Vector3.zero();
    double? y;
    for (final (dx, dz) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      final h = hit(x + dx * by, z + dz * by);
      if (h == null) continue;
      r += h.r;
      g += h.g;
      b += h.b;
      tr += h.t >> 16 & 0xFF;
      tg += h.t >> 8 & 0xFF;
      tb += h.t & 0xFF;
      n.add(h.n);
      y = math.max(y ?? h.y, h.y);
      k++;
    }
    if (k == 0) return own;
    if (n.length2 > 0) n.normalize();
    return (
      y: own?.y ?? y!,
      n: n,
      r: r / k,
      g: g / k,
      b: b / k,
      t: tr ~/ k << 16 | tg ~/ k << 8 | tb ~/ k,
    );
  }
}

/// A mesh being made: each corner its place, normal and colour.
class _Out {
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final col = <int>[], idx = <int>[];
  int get triangles => idx.length ~/ 3;

  // (A corner's colour here is a pair: its surface's own colour in the
  // low 24 bits, its picture's colour from far off in the 24 above.)
  static int colour(double r, double g, double b, [int tint = 0xFFFFFF]) =>
      tint << 24 |
      r.round().clamp(0, 255) << 16 |
      g.round().clamp(0, 255) << 8 |
      b.round().clamp(0, 255);
  static int of(_Hit h) => colour(h.r, h.g, h.b, h.t);

  /// The mean of the pairs [cs].
  static int mean(Iterable<int> cs) {
    final s = List.filled(6, 0);
    var n = 0;
    for (final c in cs) {
      for (var k = 0; k < 6; k++) {
        s[k] += c >> (k * 8) & 0xFF;
      }
      n++;
    }
    if (n == 0) return 0xFFFFFF808080;
    var out = 0;
    for (var k = 0; k < 6; k++) {
      out |= (s[k] / n).round() << (k * 8);
    }
    return out;
  }

  /// [c] with its picture's colour [k] times as bright.
  static int dimmed(int c, double k) =>
      c & 0xFFFFFF |
      ((c >> 40 & 0xFF) * k).round() << 40 |
      ((c >> 32 & 0xFF) * k).round() << 32 |
      ((c >> 24 & 0xFF) * k).round() << 24;

  int vert(double x, double y, double z, Vector3 n, int c) {
    pos
      ..add(x)
      ..add(y)
      ..add(z);
    nrm
      ..add(n.x)
      ..add(n.y)
      ..add(n.z);
    uv
      ..add(0)
      ..add(0);
    col.add(c);
    return col.length - 1;
  }

  Vector3 at(int i) => Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]);

  /// A triangle, turned to face [towards] (up when null); one with no
  /// area is left out.
  void tri(int a, int b, int c, [Vector3? towards]) {
    final n = (at(b) - at(a)).cross(at(c) - at(a));
    if (n.length2 < 1e-12) return;
    final d = towards == null ? n.y : n.dot(towards);
    idx
      ..add(a)
      ..add(d >= 0 ? b : c)
      ..add(d >= 0 ? c : b);
  }

  void addAll(_Out o, [Matrix4? m]) {
    final base = col.length;
    final turn = m?.getRotation();
    for (var i = 0; i < o.col.length; i++) {
      var p = o.at(i);
      var n = Vector3(o.nrm[i * 3], o.nrm[i * 3 + 1], o.nrm[i * 3 + 2]);
      if (m != null) {
        p = m.transformed3(p);
        n = turn!.transformed(n);
      }
      vert(p.x, p.y, p.z, n, o.col[i]);
    }
    for (final i in o.idx) {
      idx.add(base + i);
    }
  }

  /// As a mesh: its colours the surfaces' own, the pictures' with it
  /// for the .glb ([glbTints]).
  Mesh mesh() {
    final m = Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nrm),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(idx),
      colors: Uint32List.fromList([
        for (final c in col) 0xFF000000 | c & 0xFFFFFF,
      ]),
    );
    glbTints[m] = Uint32List.fromList([
      for (final c in col) c >> 24 & 0xFFFFFF,
    ]);
    return m;
  }
}

/// A building, a tree or another thing as a plain mass: boxes one on
/// another, each ring `[y, x0, z0, x1, z1]` in its own space ([at]: in
/// its tile's metres), a colour for each side and its top.
class FarMass {
  FarMass(this.name, this.building, this.at, this.rings, this.sides, this.top);
  final String name;
  final bool building;
  final Matrix4 at;
  final List<List<double>> rings;

  /// Its sides' colours before light: -x, +x, -z, +z.
  final List<int> sides;
  final int top;

  /// Its lit windows: each a mesh in its own space, the material and the
  /// extras of the part it is from.
  final windows = <(Mesh, String, Map<String, Object?>)>[];

  double get height => rings.last[0] - rings.first[0];
  double get width =>
      rings.map((r) => math.max(r[3] - r[1], r[4] - r[2])).reduce(math.max);

  double get volume {
    var v = 0.0;
    for (var k = 0; k + 1 < rings.length; k++) {
      final a = rings[k], b = rings[k + 1];
      v +=
          (b[0] - a[0]) *
          ((a[3] - a[1]) * (a[4] - a[2]) + (b[3] - b[1]) * (b[4] - b[2])) /
          2;
    }
    return v;
  }

  int get triangles {
    var n = 2;
    for (var k = 0; k + 1 < rings.length; k++) {
      n += _ledge(k) ? 2 : 8;
    }
    return n;
  }

  /// Whether ring [k] and the next are at one height: a ledge.
  bool _ledge(int k) => rings[k + 1][0] - rings[k][0] < 1e-6;

  /// Its middle on the ground, in its tile's metres.
  Vector3 get middle => at.transformed3(
    Vector3(
      (rings[0][1] + rings[0][3]) / 2,
      rings[0][0],
      (rings[0][2] + rings[0][4]) / 2,
    ),
  );

  /// Its extent at height [y]: x0, z0, x1, z1.
  List<double> extentAt(double y) {
    for (var k = 0; k + 1 < rings.length; k++) {
      final a = rings[k], b = rings[k + 1];
      if (y <= b[0] || k + 2 == rings.length) {
        final t = ((y - a[0]) / math.max(1e-6, b[0] - a[0])).clamp(0.0, 1.0);
        return [for (var i = 1; i < 5; i++) a[i] + (b[i] - a[i]) * t];
      }
    }
    return rings.last.sublist(1);
  }

  /// Its faces into [out], [m] its tile's place in [out]'s space, its
  /// foot [down] metres lower (into the ground, whatever that does).
  void _into(_Out out, Matrix4 m, double down) {
    final o = _Out();
    final normals = [
      Vector3(-1, 0, 0),
      Vector3(1, 0, 0),
      Vector3(0, 0, -1),
      Vector3(0, 0, 1),
    ];
    // (Its top, or a ledge's: whole, what stands on it hides the rest.)
    void lid(List<double> t) {
      final up = Vector3(0, 1, 0);
      final i = [
        o.vert(t[1], t[0], t[2], up, top),
        o.vert(t[3], t[0], t[2], up, top),
        o.vert(t[3], t[0], t[4], up, top),
        o.vert(t[1], t[0], t[4], up, top),
      ];
      o
        ..tri(i[0], i[1], i[2])
        ..tri(i[0], i[2], i[3]);
    }

    List<Vector3> side(List<double> r, int s, double y) => switch (s) {
      0 => [Vector3(r[1], y, r[2]), Vector3(r[1], y, r[4])],
      1 => [Vector3(r[3], y, r[2]), Vector3(r[3], y, r[4])],
      2 => [Vector3(r[1], y, r[2]), Vector3(r[3], y, r[2])],
      _ => [Vector3(r[1], y, r[4]), Vector3(r[3], y, r[4])],
    };
    for (var k = 0; k + 1 < rings.length; k++) {
      final a = rings[k], b = rings[k + 1];
      if (_ledge(k)) {
        lid(a);
        continue;
      }
      for (var s = 0; s < 4; s++) {
        final lo = side(a, s, a[0] - (k == 0 ? down : 0));
        final hi = side(b, s, b[0]);
        // (A slope of a building is its roof: its own way up, and the
        // colour of what faces up.)
        final rise = b[0] - a[0];
        final run = normals[s].dot(lo[0] - hi[0]);
        final roof = building && run > rise * 0.35;
        final n = roof
            ? (normals[s] * rise + Vector3(0, run, 0)).normalized()
            : normals[s];
        final i = [
          for (final p in [...lo, ...hi])
            o.vert(p.x, p.y, p.z, n, roof ? top : sides[s]),
        ];
        o
          ..tri(i[0], i[1], i[2], normals[s])
          ..tri(i[1], i[3], i[2], normals[s]);
      }
    }
    lid(rings.last);
    out.addAll(o, m * at);
  }
}

/// The thing [p] (a root part of a tile, in the tile's metres) as a
/// mass, or null when it has nothing to show. [of]: the place of the
/// building [p] is a piece of.
FarMass? _massOf(RoomPart p, _Means means, [Matrix4? of]) {
  final soup = _Soup();
  final own = Matrix4.compose(p.position, p.rotation, Vector3.all(1));
  final at = of == null ? own : of * own;
  bool solid(RoomPart q) =>
      q.extras['shadow'] != true &&
      q.extras['ground'] == null &&
      !_glows(q.material) &&
      // (A shop's sign, lit at night: drawn by itself, the same at every
      // time of day.)
      q.extras['sign'] is! String &&
      !q.material.startsWith('shade:') &&
      q.material != 'halo' &&
      q.layer == 0;
  for (final c in [if (p.mesh != null) _meshOnly(p), ...p.children]) {
    _gather(c, Matrix4.identity(), soup, means, solid);
  }
  if (soup.count == 0) return null;
  final v = soup.v;
  // (Its shape from what is there lit or not: a screen's lit face stands
  // a centimetre off its dark one, and a far file's mesh is the same at
  // every time of day.)
  final form = _Soup();
  for (final c in [if (p.mesh != null) _meshOnly(p), ...p.children]) {
    _gather(
      c,
      Matrix4.identity(),
      form,
      means,
      (q) => solid(q) && !q.extras.containsKey('litWhen'),
    );
  }
  if (form.count == 0) return null;
  final fv = form.v;
  var y0 = double.infinity, y1 = -double.infinity;
  for (var i = 1; i < fv.length; i += 9) {
    y0 = math.min(y0, fv[i]);
    y1 = math.max(y1, fv[i]);
  }
  if (y1 - y0 < 0.05) return null;
  // (Its extent where a level plane cuts it.)
  List<double>? cut(double y) {
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    for (var t = 0; t < form.count; t++) {
      final o = t * 27;
      for (var e = 0; e < 3; e++) {
        final a = o + e * 9, b = o + (e + 1) % 3 * 9;
        final ya = fv[a + 1], yb = fv[b + 1];
        if ((ya - y) * (yb - y) > 0 || ya == yb) continue;
        final k = (y - ya) / (yb - ya);
        final x = fv[a] + (fv[b] - fv[a]) * k,
            z = fv[a + 2] + (fv[b + 2] - fv[a + 2]) * k;
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        z0 = math.min(z0, z);
        z1 = math.max(z1, z);
      }
    }
    return x0.isFinite ? [x0, z0, x1, z1] : null;
  }

  final h = y1 - y0;
  final building =
      of != null ||
      p.name.startsWith('building_') ||
      p.extras['building'] != null;
  final rings = building ? _outline(form, cut, y0, y1) : <List<double>>[];
  for (final (f, at)
      in building
          ? const <(double, double)>[]
          : const [(0.04, 0.0), (0.35, 0.35), (0.7, 0.7), (0.96, 1.0)]) {
    final c = cut(y0 + h * f) ?? (rings.isEmpty ? null : rings.last.sublist(1));
    if (c == null) continue;
    rings.add([y0 + h * at, ...c]);
  }
  if (rings.length < 2) return null;
  // (A ring between two it lies straight between says nothing.)
  for (var k = building ? 0 : rings.length - 2; k > 0; k--) {
    final a = rings[k - 1], b = rings[k], c = rings[k + 1];
    final t = (b[0] - a[0]) / (c[0] - a[0]);
    var off = 0.0;
    for (var i = 1; i < 5; i++) {
      off = math.max(off, (a[i] + (c[i] - a[i]) * t - b[i]).abs());
    }
    if (off < 0.35) rings.removeAt(k);
  }
  // (Each side's colour: the mean of what faces that way, by its size.)
  final sum = List.generate(5, (_) => List.filled(7, 0.0));
  for (var t = 0; t < soup.count; t++) {
    final o = t * 27;
    final a = Vector3(v[o], v[o + 1], v[o + 2]);
    final n = (Vector3(v[o + 9], v[o + 10], v[o + 11]) - a).cross(
      Vector3(v[o + 18], v[o + 19], v[o + 20]) - a,
    );
    final area = n.length / 2;
    if (area < 1e-9) continue;
    final ax = n.x.abs(), ay = n.y.abs(), az = n.z.abs();
    final s = ay >= ax && ay >= az
        ? (n.y > 0 ? 4 : -1)
        : ax >= az
        ? (n.x < 0 ? 0 : 1)
        : (n.z < 0 ? 2 : 3);
    if (s < 0) continue;
    for (var c = 0; c < 3; c++) {
      sum[s][c] += (v[o + 6 + c] + v[o + 15 + c] + v[o + 24 + c]) / 3 * area;
      sum[s][4 + c] += (soup.tint[t] >> (16 - c * 8) & 0xFF) * area;
    }
    sum[s][3] += area;
  }
  final all = List.filled(7, 0.0);
  for (final s in sum) {
    for (var c = 0; c < 7; c++) {
      all[c] += s[c];
    }
  }
  int colourOf(List<double> s) {
    final from = s[3] > 0 ? s : all;
    if (from[3] == 0) return 0xFFFFFF808080;
    int t(int k) => (from[4 + k] / from[3]).round().clamp(0, 255);
    return _Out.colour(
      from[0] / from[3],
      from[1] / from[3],
      from[2] / from[3],
      t(0) << 16 | t(1) << 8 | t(2),
    );
  }

  final mass = FarMass(p.name, building, at, rings, [
    for (var s = 0; s < 4; s++) colourOf(sum[s]),
  ], colourOf(sum[4]));
  if (mass.building) {
    void windows(RoomPart q, Matrix4 m) {
      if (!q.visible || q.stub) return;
      final here = m * Matrix4.compose(q.position, q.rotation, Vector3.all(1));
      if (q.mesh != null &&
          (q.material.startsWith('glow:') || q.extras['sign'] is String) &&
          q.extras['door'] == null) {
        mass.windows.add((_onMass(q.mesh!, here, mass), q.material, q.extras));
      }
      for (final c in q.children) {
        windows(c, here);
      }
    }

    for (final c in p.children) {
      windows(c, Matrix4.identity());
    }
  }
  return mass;
}

/// How far apart two extents are: the most any side of one is from the
/// other's.
double _apart(List<double> a, List<double> b) {
  var most = 0.0;
  for (var i = 0; i < 4; i++) {
    most = math.max(most, (a[i] - b[i]).abs());
  }
  return most;
}

/// A building's rings, from its true extent at many heights ([soup] its
/// triangles, from [y0] to [y1]; [cut]: its extent at one height): where
/// it goes in or out all at once (a tank on a flat roof, eaves, a tower
/// on a hall) a ledge there, between those only the rings its walls and
/// roofs need.
List<List<double>> _outline(
  _Soup soup,
  List<double>? Function(double y) cut,
  double y0,
  double y1,
) {
  const levels = 24;
  final h = y1 - y0, step = h / levels, v = soup.v;
  final at = List.generate(
    levels,
    (_) => [
      double.infinity,
      double.infinity,
      -double.infinity,
      -double.infinity,
    ],
  );
  for (var t = 0; t < soup.count; t++) {
    final o = t * 27;
    for (var e = 0; e < 3; e++) {
      final a = o + e * 9, b = o + (e + 1) % 3 * 9;
      final ya = v[a + 1], yb = v[b + 1];
      if (ya == yb) continue;
      final lo = math.min(ya, yb), hi = math.max(ya, yb);
      final k0 = math.max(0, ((lo - y0) / step - 0.5).ceil());
      final k1 = math.min(levels - 1, ((hi - y0) / step - 0.5).floor());
      for (var k = k0; k <= k1; k++) {
        final f = (y0 + (k + 0.5) * step - ya) / (yb - ya);
        final x = v[a] + (v[b] - v[a]) * f;
        final z = v[a + 2] + (v[b + 2] - v[a + 2]) * f;
        final r = at[k];
        r[0] = math.min(r[0], x);
        r[1] = math.min(r[1], z);
        r[2] = math.max(r[2], x);
        r[3] = math.max(r[3], z);
      }
    }
  }
  var all = <List<double>>[
    for (final (k, r) in at.indexed)
      if (r[0].isFinite) [y0 + (k + 0.5) * step, ...r],
  ];
  if (all.length < 2) return const [];
  // (A mast or a flag pole on the top is nothing from far off.)
  var top = y1;
  while (all.length > 2 &&
      math.max(all.last[3] - all.last[1], all.last[4] - all.last[2]) < 0.8) {
    all.removeLast();
    top = all.last[0] + step / 2;
  }
  // The stretches with no step in them, each to the heights it is from
  // and to.
  final runs = <List<List<double>>>[
    [
      [y0, ...all.first.sublist(1)],
      all.first,
    ],
  ];
  for (var k = 1; k < all.length; k++) {
    var below = all[k - 1].sublist(1), above = all[k].sublist(1);
    final far = _apart(below, above);
    if (far >= 0.6) {
      final a = below, b = above;
      var lo = all[k - 1][0], hi = all[k][0];
      for (var n = 0; n < 7 && hi - lo > 0.02; n++) {
        final y = (lo + hi) / 2;
        final c = cut(y);
        if (c == null) break;
        if (_apart(c, a) <= _apart(c, b)) {
          lo = y;
          below = c;
        } else {
          hi = y;
          above = c;
        }
      }
      if (_apart(below, above) >= math.max(0.6, far * 0.6)) {
        runs.last.add([hi, ...below]);
        runs.add([
          [hi, ...above],
        ]);
      }
    }
    runs.last.add(all[k]);
  }
  // (To its very top: a pitched roof to its ridge, not past it.)
  final last = runs.last.last;
  final before = runs.last.length > 1 ? runs.last[runs.last.length - 2] : last;
  final up = last[0] - before[0];
  final t = up > 1e-6 ? (top - last[0]) / up : 0.0;
  final end = [for (var i = 1; i < 5; i++) last[i] + (last[i] - before[i]) * t];
  for (final (a, b) in const [(0, 2), (1, 3)]) {
    if (end[a] > end[b]) end[a] = end[b] = (end[a] + end[b]) / 2;
  }
  runs.last.add([top, ...end]);
  // (The steps that say least go first, into the stretch beside them
  // most like them: five stretches at the most, and none that is a sill
  // or a gutter. A house's narrow foot on a slope is in the ground.)
  while (runs.length > 1) {
    var least = double.infinity, which = 0, into = 0;
    for (var i = 0; i < runs.length; i++) {
      final r = runs[i];
      final tall = r.last[0] - r.first[0];
      // (How far all of it is from what would take its place.)
      double from(List<double> other) {
        final o = other.sublist(1);
        var sum = 0.0;
        for (final ring in r) {
          sum += _apart(ring.sublist(1), o);
        }
        return sum / r.length;
      }

      final down = i > 0 ? from(runs[i - 1].last) : double.infinity;
      final up = i + 1 < runs.length
          ? from(runs[i + 1].first)
          : double.infinity;
      var says = tall * math.min(down, up);
      if (i == 0) {
        final o = runs[1].first;
        if (r.every((a) => a[3] - a[1] <= o[3] - o[1] + 1e-6) &&
            r.every((a) => a[4] - a[2] <= o[4] - o[2] + 1e-6)) {
          says *= 0.3;
        }
      }
      if (says < least) {
        (least, which, into) = (says, i, down < up ? i - 1 : i + 1);
      }
    }
    if (runs.length <= 5 && least >= 1.2) break;
    final gone = runs[which];
    if (into < which) {
      runs[into].add([gone.last[0], ...runs[into].last.sublist(1)]);
    } else {
      runs[into].insert(0, [gone.first[0], ...runs[into].first.sublist(1)]);
    }
    runs.removeAt(which);
  }
  // The rings each stretch needs, no more than ten in all.
  List<List<double>> thin(List<List<double>> run, double off) {
    if (run.length < 3) return run;
    final a = run.first, b = run.last;
    var most = off, worst = 0;
    for (var k = 1; k < run.length - 1; k++) {
      final f = (run[k][0] - a[0]) / math.max(1e-6, b[0] - a[0]);
      for (var i = 1; i < 5; i++) {
        final d = (a[i] + (b[i] - a[i]) * f - run[k][i]).abs();
        if (d > most) (most, worst) = (d, k);
      }
    }
    if (worst == 0) return [a, b];
    return [
      ...thin(run.sublist(0, worst + 1), off),
      ...thin(run.sublist(worst), off).skip(1),
    ];
  }

  for (var off = 0.4; ; off *= 1.6) {
    final rings = [for (final r in runs) ...thin(r, off)];
    if (rings.length <= 2 * runs.length || rings.length <= 10) return rings;
  }
}

RoomPart _meshOnly(RoomPart p) =>
    RoomPart(p.name, mesh: p.mesh, material: p.material, extras: p.extras);

/// A window's [mesh] ([m]: into its building's space) laid on [mass]'s
/// side: each corner out to the side it faces, a little off it.
Mesh _onMass(Mesh mesh, Matrix4 m, FarMass mass) {
  final turn = m.getRotation();
  final n = mesh.positions.length ~/ 3;
  final pos = Float32List(n * 3), nrm = Float32List(n * 3);
  for (var i = 0; i < n; i++) {
    final p = m.transformed3(
      Vector3(
        mesh.positions[i * 3],
        mesh.positions[i * 3 + 1],
        mesh.positions[i * 3 + 2],
      ),
    );
    final d = turn.transformed(
      Vector3(
        mesh.normals[i * 3],
        mesh.normals[i * 3 + 1],
        mesh.normals[i * 3 + 2],
      ),
    );
    final e = mass.extentAt(p.y);
    if (d.x.abs() >= d.z.abs() && d.x.abs() > 0.5) {
      p.x = d.x < 0 ? e[0] - 0.06 : e[2] + 0.06;
      p.z = p.z.clamp(e[1], e[3]);
    } else if (d.z.abs() > 0.5) {
      p.z = d.z < 0 ? e[1] - 0.06 : e[3] + 0.06;
      p.x = p.x.clamp(e[0], e[2]);
    }
    pos
      ..[i * 3] = p.x
      ..[i * 3 + 1] = p.y
      ..[i * 3 + 2] = p.z;
    nrm
      ..[i * 3] = d.x
      ..[i * 3 + 1] = d.y
      ..[i * 3 + 2] = d.z;
  }
  return Mesh(
    positions: pos,
    normals: nrm,
    uvs: mesh.uvs,
    indices: mesh.indices,
    colors: mesh.colors,
  );
}

/// Masses near each other as one: those of [masses] that are no
/// building, by the square [cell] metres a side their middle is in
/// (a wood as a mass). [min]: a square with fewer is left as it is.
List<FarMass> _woods(List<FarMass> masses, double cell, {int min = 2}) {
  final out = <FarMass>[];
  final by = <(int, int), List<FarMass>>{};
  for (final m in masses) {
    if (m.building) {
      out.add(m);
      continue;
    }
    final c = m.middle;
    (by[((c.x / cell).floor(), (c.z / cell).floor())] ??= []).add(m);
  }
  for (final list in by.values) {
    if (list.length < min) {
      out.addAll(list);
      continue;
    }
    // (Each one's rings as boxes in the tile's own space, then the box
    // round them all at three heights.)
    var y0 = double.infinity, y1 = -double.infinity;
    final boxes = <(FarMass, double, double)>[];
    for (final m in list) {
      final a = m.at.transformed3(Vector3(0, m.rings.first[0], 0)).y;
      final b = m.at.transformed3(Vector3(0, m.rings.last[0], 0)).y;
      y0 = math.min(y0, a);
      y1 = math.max(y1, b);
      boxes.add((m, a, b));
    }
    // (As high as its trees are in the main: their mean top.)
    final top = boxes.map((b) => b.$3).reduce((a, b) => a + b) / boxes.length;
    final rings = <List<double>>[];
    // (Straight up: about the middle of all that stands in it.)
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    var cx = 0.0, cz = 0.0, whole = 0.0;
    final covered = [0.0, 0.0, 0.0];
    for (final (m, a, b) in boxes) {
      for (final (k, f) in const [0.0, 0.4, 1.0].indexed) {
        final e = m.extentAt(m.rings.first[0] + (b - a) * f);
        final area = math.max(1e-6, (e[2] - e[0]) * (e[3] - e[1]));
        final mid = m.at.transformed3(
          Vector3((e[0] + e[2]) / 2, 0, (e[1] + e[3]) / 2),
        );
        covered[k] += area;
        whole += area;
        cx += mid.x * area;
        cz += mid.z * area;
        for (final (x, z) in [
          (e[0], e[1]),
          (e[2], e[1]),
          (e[0], e[3]),
          (e[2], e[3]),
        ]) {
          final w = m.at.transformed3(Vector3(x, 0, z));
          x0 = math.min(x0, w.x);
          x1 = math.max(x1, w.x);
          z0 = math.min(z0, w.z);
          z1 = math.max(z1, w.z);
        }
      }
    }
    final w = math.max(1e-3, x1 - x0), d = math.max(1e-3, z1 - z0);
    for (final (k, f) in const [0.0, 0.4, 1.0].indexed) {
      // (No wider than what stands in it: a few trees far apart are a
      // mass as big as their crowns together, at their middle and about
      // square, not a slab over the ground between them; a full row of
      // them is as long as it is.)
      final full = math.min(1.0, covered[k] / (w * d));
      final long = math.pow(w / d, full).toDouble();
      final hx = math.min(w * 0.4999, math.sqrt(w * d * full * long) / 2);
      final hz = math.min(d * 0.4999, math.sqrt(w * d * full / long) / 2);
      final ox = (cx / whole).clamp(x0 + hx, x1 - hx);
      final oz = (cz / whole).clamp(z0 + hz, z1 - hz);
      rings.add([y0 + (top - y0) * f, ox - hx, oz - hz, ox + hx, oz + hz]);
    }
    // (The colour of its biggest and of those like it: a pink tree and a
    // green one are not a grey one.)
    final biggest = list.reduce((a, b) => b.volume > a.volume ? b : a);
    int off(int a, int b) => [
      for (var k = 0; k < 48; k += 8) ((a >> k & 0xFF) - (b >> k & 0xFF)).abs(),
    ].reduce(math.max);
    final like = [
      for (final m in list)
        if (off(m.top, biggest.top) <= 48) m,
    ];
    int mean(int Function(FarMass) of) => _Out.mean(like.map(of));

    out.add(
      FarMass(list.first.name, false, Matrix4.identity(), rings, [
        for (var s = 0; s < 4; s++) mean((m) => m.sides[s]),
      ], mean((m) => m.top)),
    );
  }
  return out;
}

/// A world's roads as ribbons, in the world's metres: [fine] for the far
/// tiles (carriageway and pavements, a point every 8 m), [coarse] for
/// the far blocks (one strip, every 16 m). A corner's colour says which
/// strip it is of (0 and 2 the pavements, 1 the carriageway, 3 a raised
/// road's side); its uv, how far from it (x, z metres) its strip's
/// middle is.
class FarRoads {
  FarRoads(RoomDesign d, List<Map<String, Object?>> roads) {
    fine = _ribbons(d, roads, 4, true);
    coarse = _ribbons(d, roads, 8, false);
  }
  late final Mesh? fine, coarse;

  static Mesh? _ribbons(
    RoomDesign d,
    List<Map<String, Object?>> roads,
    int stride,
    bool walks,
  ) {
    final o = _Out();
    final up = Vector3(0, 1, 0);
    for (final r in roads) {
      final all = ((r['centreLine'] as Map?)?['points'] as List?) ?? const [];
      if (all.length < 2) continue;
      final pts = <Vector3>[
        for (var i = 0; i < all.length; i++)
          if (i % stride == 0 || i == all.length - 1)
            Vector3(
              ((all[i] as List)[0] as num).toDouble(),
              (all[i][1] as num).toDouble(),
              (all[i][2] as num).toDouble(),
            ),
      ];
      final half = ((r['width'] as num?) ?? 6) / 2;
      final walk = ((r['walk'] as num?) ?? 0).toDouble();
      final strips = <(double, double, int)>[
        if (walks && walk > 0) (-half - walk, -half, 0),
        if (walks) (-half, half, 1) else (-half - walk, half + walk, 1),
        if (walks && walk > 0) (half, half + walk, 2),
      ];
      final across = <Vector3>[];
      final raised = <bool>[];
      for (var i = 0; i < pts.length; i++) {
        final a = pts[math.max(0, i - 1)],
            b = pts[math.min(pts.length - 1, i + 1)];
        final t = Vector3(b.x - a.x, 0, b.z - a.z);
        if (t.length2 < 1e-9) t.setValues(1, 0, 0);
        t.normalize();
        across.add(Vector3(-t.z, 0, t.x));
        raised.add(pts[i].y - groundHeight(d, pts[i].x, pts[i].z) > 1.5);
      }
      for (final (from, to, id) in strips) {
        int corner(int i, double off) {
          final p = pts[i] + across[i] * off;
          final k = o.vert(p.x, p.y, p.z, up, 0xFF000000 | id);
          final m = across[i] * ((from + to) / 2 - off);
          o.uv
            ..[k * 2] = m.x
            ..[k * 2 + 1] = m.z;
          return k;
        }

        var a0 = corner(0, from), a1 = corner(0, to);
        for (var i = 1; i < pts.length; i++) {
          final b0 = corner(i, from), b1 = corner(i, to);
          o
            ..tri(a0, a1, b0)
            ..tri(a1, b1, b0);
          a0 = b0;
          a1 = b1;
        }
      }
      // (A raised road's sides: a deck seen from below the road.)
      final out = half + walk;
      for (var i = 0; i + 1 < pts.length; i++) {
        if (!raised[i] && !raised[i + 1]) continue;
        for (final s in const [-1.0, 1.0]) {
          final n0 = across[i] * s, n1 = across[i + 1] * s;
          final p0 = pts[i] + n0 * out, p1 = pts[i + 1] + n1 * out;
          final i0 = o.vert(p0.x, p0.y, p0.z, n0, 0xFF000003);
          final i1 = o.vert(p1.x, p1.y, p1.z, n1, 0xFF000003);
          final i2 = o.vert(p0.x, p0.y - 1.2, p0.z, n0, 0xFF000003);
          final i3 = o.vert(p1.x, p1.y - 1.2, p1.z, n1, 0xFF000003);
          o
            ..tri(i0, i1, i2, n0)
            ..tri(i1, i3, i2, n0);
        }
      }
    }
    return o.idx.isEmpty ? null : o.mesh();
  }
}

/// What a far tile was made from, kept for the far block it is in. Its
/// land at each crossing of its grid's lines ([xs] by [zs], the tile's
/// metres, row by row): the height, the normal, the colour before light,
/// and the highest and lowest land round it.
class FarBits {
  FarBits(this.xs, this.zs)
    : y = Float64List(xs.length * zs.length),
      normal = Float64List(xs.length * zs.length * 3),
      pair = List.filled(xs.length * zs.length, 0),
      peak = Float64List(xs.length * zs.length * 3),
      low = Float64List(xs.length * zs.length);
  final List<double> xs, zs;
  final Float64List y, normal, low;

  /// Each crossing's colour: its surface's own, and its picture's from
  /// far off in the 24 bits above.
  final List<int> pair;

  /// The highest land vertex nearest each crossing: y, x, z.
  final Float64List peak;
  var masses = <FarMass>[];

  /// Its roads' colours: carriageway, a raised road's side.
  var road = 0x55565AFFFFFF;

  /// Its tracks' colours ([FarDecks.coloursIn]).
  var decks = <int, int>{};
  int at(int i, int j) => j * xs.length + i;

  /// As JSON, to be read back value for value ([FarBits.fromJson]): the
  /// exporter keeps it beside a world, so a far block can be made again
  /// without building all its tiles.
  Map<String, Object?> toJson() => {
    'xs': xs,
    'zs': zs,
    'y': y,
    'normal': normal,
    'pair': pair,
    'peak': peak,
    'low': low,
    'road': road,
    if (decks.isNotEmpty)
      'decks': [
        for (final MapEntry(:key, :value) in decks.entries) [key, value],
      ],
    'masses': [
      for (final m in masses)
        {
          'name': m.name,
          'building': m.building,
          'at': m.at.storage,
          'rings': m.rings,
          'sides': m.sides,
          'top': m.top,
          'windows': [
            for (final (mesh, material, extras) in m.windows)
              {
                'positions': mesh.positions,
                'normals': mesh.normals,
                'uvs': mesh.uvs,
                'indices': mesh.indices,
                'colors': ?mesh.colors,
                'material': material,
                'extras': extras,
              },
          ],
        },
    ],
  };

  factory FarBits.fromJson(Map<String, Object?> j) {
    List<double> nums(Object? v) => [
      for (final n in v! as List) (n as num).toDouble(),
    ];
    final b = FarBits(nums(j['xs']), nums(j['zs']));
    b.y.setAll(0, nums(j['y']));
    b.normal.setAll(0, nums(j['normal']));
    b.pair.setAll(0, (j['pair']! as List).cast<int>());
    b.peak.setAll(0, nums(j['peak']));
    b.low.setAll(0, nums(j['low']));
    b.road = j['road']! as int;
    b.decks = {
      for (final e in (j['decks'] as List? ?? const []).cast<List>())
        e[0] as int: e[1] as int,
    };
    b.masses = [
      for (final m in (j['masses']! as List).cast<Map>())
        FarMass(
            m['name'] as String,
            m['building'] as bool,
            Matrix4.fromList(nums(m['at'])),
            [for (final r in m['rings'] as List) nums(r)],
            (m['sides'] as List).cast<int>(),
            m['top'] as int,
          )
          ..windows.addAll([
            for (final w in (m['windows'] as List).cast<Map>())
              (
                Mesh(
                  positions: Float32List.fromList(nums(w['positions'])),
                  normals: Float32List.fromList(nums(w['normals'])),
                  uvs: Float32List.fromList(nums(w['uvs'])),
                  indices: Uint32List.fromList(
                    (w['indices'] as List).cast<int>(),
                  ),
                  colors: w['colors'] == null
                      ? null
                      : Uint32List.fromList((w['colors'] as List).cast<int>()),
                ),
                w['material'] as String,
                (w['extras'] as Map).cast<String, Object?>(),
              ),
          ]),
    ];
    return b;
  }
}

/// A far tile: its parts (the tile's metres, for its .glb) and what it
/// was made from.
typedef FarTile = ({List<RoomPart> parts, FarBits bits});

/// The far version of one tile. [parts]: the tile's own parts as its
/// .glb has them (its metres); [box]: its ground, x0, z0, x1, z1 in its
/// metres; [roads]: the world's ribbons cut to it ([FarRoads.fine], the
/// tile's metres); [heightAt]: the land's height at a place of the tile
/// (its metres), for where the tile has no ground of its own (under a
/// building's plot, which is the building's); [deck]: the world's tracks
/// ([decks]) cut to it, lit as [design]'s time of day has them.
FarTile buildFarTile({
  required List<RoomPart> parts,
  required Map<String, (RoomFinish, Uint32List)> textures,
  required List<double> box,
  required double step,
  required double Function(double x, double z) heightAt,
  Mesh? roads,
  RoomDesign? design,
  FarDecks? decks,
  Mesh? deck,
  int budget = farBudget,
}) {
  final means = _Means(textures);
  final id = Matrix4.identity();
  bool isLand(RoomPart p) =>
      p.layer == -2 &&
      p.name != 'terrain_edge' &&
      (p.name == 'floor' ||
          p.name.startsWith('ground_') ||
          p.name.startsWith('terrain_'));
  final landSoup = _Soup(), streetSoup = _Soup(), waterSoup = _Soup();
  // (The ground: the land, and the streets laid in it.)
  final groundSoup = _Soup();
  final masses = <FarMass>[];
  final walls = _Out();
  for (final p in parts) {
    if (!_shown(p)) continue;
    if (p.extras['street'] == 'mural' || p.extras['painted'] == true) {
      _paintedWall(p, id, walls);
      continue;
    }
    if (p.mesh != null && p.children.isEmpty && isLand(p)) {
      _gather(p, id, landSoup, means, (_) => true);
      _gather(p, id, groundSoup, means, (_) => true);
    } else if (p.name.startsWith('street_ground_') && p.layer == -1) {
      _gather(p, id, streetSoup, means, (_) => true);
      _gather(p, id, groundSoup, means, (_) => true);
    } else if (p.name.startsWith('water_') && p.mesh != null) {
      _gather(p, id, waterSoup, means, (_) => true);
    } else if (p.name.startsWith('obj_') || p.name.startsWith('building_')) {
      if (p.extras['pieces'] is List && p.children.isNotEmpty) {
        // (A terraced row's houses, a building's wings: each its own.)
        final at = Matrix4.compose(p.position, p.rotation, Vector3.all(1));
        for (final c in p.children) {
          if (!_shown(c)) continue;
          if (_massOf(c, means, at) case final m?) masses.add(m);
        }
      } else if (_massOf(p, means) case final m?) {
        masses.add(m);
      }
    }
  }
  final land = _Sampler(landSoup), streets = _Sampler(streetSoup);
  final tracks = decks == null ? null : FarDecks.groundIn(parts, means);
  final ground = _Sampler(groundSoup);
  final x0 = box[0], z0 = box[1], x1 = box[2], z1 = box[3];
  List<double> lines(double a, double b) => [
    for (var v = a; v < b - 1e-6; v += step) v,
    b,
  ];
  final xs = lines(x0, x1), zs = lines(z0, z1);
  final bits = FarBits(xs, zs);
  final out = _Out();
  final up = Vector3(0, 1, 0);

  // The tile's own edge: every land point on it, once.
  final edge = <String, int>{};
  final chains = List.generate(4, (_) => <(double, int)>[]);
  {
    final v = groundSoup.v;
    final sums = <String, List<double>>{};
    final colours = <String, List<int>>{};
    for (var o = 0; o < v.length; o += 9) {
      final x = v[o], z = v[o + 2];
      final on = [
        (x - x0).abs() < 1e-4,
        (x - x1).abs() < 1e-4,
        (z - z0).abs() < 1e-4,
        (z - z1).abs() < 1e-4,
      ];
      if (!on.contains(true)) continue;
      final key = '${(x * 2000).round()}_${(z * 2000).round()}';
      final s = sums[key] ??= [x, v[o + 1], z, 0, 0, 0];
      // (Two grounds that meet here: the higher is what shows.)
      if (v[o + 1] > s[1]) s[1] = v[o + 1];
      for (var k = 3; k < 6; k++) {
        s[k] += v[o + k];
      }
      (colours[key] ??= []).add(
        _Out.colour(v[o + 6], v[o + 7], v[o + 8], groundSoup.tint[o ~/ 27]),
      );
    }
    sums.forEach((key, s) {
      final n = Vector3(s[3], s[4], s[5]);
      if (n.length2 > 0) n.normalize();
      final i = out.vert(s[0], s[1], s[2], n, _Out.mean(colours[key]!));
      edge[key] = i;
      if ((s[0] - x0).abs() < 1e-4) chains[0].add((s[2], i));
      if ((s[0] - x1).abs() < 1e-4) chains[1].add((s[2], i));
      if ((s[2] - z0).abs() < 1e-4) chains[2].add((s[0], i));
      if ((s[2] - z1).abs() < 1e-4) chains[3].add((s[0], i));
    });
    for (final c in chains) {
      c.sort((a, b) => a.$1.compareTo(b.$1));
    }
  }

  // The highest and lowest land round each crossing.
  final nx = xs.length, nz = zs.length;
  int near(List<double> ls, double v) {
    var best = 0;
    for (var i = 1; i < ls.length; i++) {
      if ((ls[i] - v).abs() < (ls[best] - v).abs()) best = i;
    }
    return best;
  }

  for (var k = 0; k < nx * nz; k++) {
    bits.peak[k * 3] = -double.infinity;
    bits.low[k] = double.infinity;
  }
  for (var o = 0; o < groundSoup.v.length; o += 9) {
    final x = groundSoup.v[o], y = groundSoup.v[o + 1], z = groundSoup.v[o + 2];
    final k = bits.at(near(xs, x), near(zs, z));
    if (y > bits.peak[k * 3]) {
      bits.peak
        ..[k * 3] = y
        ..[k * 3 + 1] = x
        ..[k * 3 + 2] = z;
    }
    if (y < bits.low[k]) bits.low[k] = y;
  }

  // (The colour of the land nearest a place that has none of its own:
  // under a road, on a building's plot.)
  int beside(double x, double z) {
    for (final r in [0.0, step / 2, step, step * 2]) {
      for (final (dx, dz) in const [
        (1, 0),
        (-1, 0),
        (0, 1),
        (0, -1),
        (1, 1),
        (-1, 1),
        (1, -1),
        (-1, -1),
      ]) {
        final h = land.round(
          (x + dx * r).clamp(x0 + 0.3, x1 - 0.3),
          (z + dz * r).clamp(z0 + 0.3, z1 - 0.3),
        );
        if (h != null) return _Out.of(h);
      }
    }
    return 0xFFFFFF808080;
  }

  bool edgeAt(int i, int j) => i == 0 || j == 0 || i == nx - 1 || j == nz - 1;
  // (The highest ground a crossing inside the tile stands for: y, x, z.)
  (double, double, double) claim(int i, int j) {
    final k = bits.at(i, j) * 3;
    var best = (bits.peak[k], bits.peak[k + 1], bits.peak[k + 2]);
    for (var dj = -1; dj <= 1; dj++) {
      for (var di = -1; di <= 1; di++) {
        if (!edgeAt(i + di, j + dj)) continue;
        final e = bits.at(i + di, j + dj) * 3;
        final px = bits.peak[e + 1], pz = bits.peak[e + 2];
        // (One on the edge itself is a point of the edge already.)
        if ((px - x0).abs() < 1e-3 ||
            (px - x1).abs() < 1e-3 ||
            (pz - z0).abs() < 1e-3 ||
            (pz - z1).abs() < 1e-3) {
          continue;
        }
        if (bits.peak[e] > best.$1) best = (bits.peak[e], px, pz);
      }
    }
    return best;
  }

  // The crossings: on the edge the tile's own points, inside the land
  // as it is there.
  final corner = List.filled(nx * nz, -1);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final k = bits.at(i, j);
      final x = xs[i], z = zs[j];
      final onEdge = i == 0 || j == 0 || i == nx - 1 || j == nz - 1;
      final h = ground.round(
        x.clamp(x0 + 0.3, x1 - 0.3),
        z.clamp(z0 + 0.3, z1 - 0.3),
      );
      var y = h?.y ?? heightAt(x, z);
      var n = h?.n ?? up;
      var c = h == null ? beside(x, z) : _Out.of(h);
      if (onEdge) {
        final key = '${(x * 2000).round()}_${(z * 2000).round()}';
        var e = edge[key];
        final sides = [i == 0, i == nx - 1, j == 0, j == nz - 1];
        final side = sides.indexOf(true);
        if (e == null &&
            sides.where((s) => s).length == 1 &&
            chains[side].isNotEmpty) {
          // (No point of the tile's just here, where its ground is flat
          // along the edge: the nearest one it has. A far tile's edge
          // has the tile's own points and no other.)
          final t = side < 2 ? z : x;
          var best = chains[side].first;
          for (final p in chains[side]) {
            if ((p.$1 - t).abs() < (best.$1 - t).abs()) best = p;
          }
          e = best.$2;
        }
        if (e == null) {
          // (A corner of the tile with no point: one there, as high as
          // the land is.)
          y = ground.hit(x, z)?.y ?? heightAt(x, z);
          e = out.vert(x, y, z, n, c);
          edge[key] = e;
          if (i == 0) chains[0].add((z, e));
          if (i == nx - 1) chains[1].add((z, e));
          if (j == 0) chains[2].add((x, e));
          if (j == nz - 1) chains[3].add((x, e));
        }
        corner[k] = e;
        y = out.pos[e * 3 + 1];
        n = Vector3(out.nrm[e * 3], out.nrm[e * 3 + 1], out.nrm[e * 3 + 2]);
        c = out.col[e];
      }
      bits.y[k] = y;
      bits.normal
        ..[k * 3] = n.x
        ..[k * 3 + 1] = n.y
        ..[k * 3 + 2] = n.z;
      bits.pair[k] = c;
      if (!bits.peak[k * 3].isFinite) {
        bits.peak
          ..[k * 3] = y
          ..[k * 3 + 1] = x
          ..[k * 3 + 2] = z;
        bits.low[k] = y;
      }
      if (onEdge) continue;
      var px = x, pz = z;
      // (A top of the ground near here: the crossing is on it, so the
      // skyline is the tile's own. One next to the tile's edge has the
      // tops out to the edge too.)
      final mine = claim(i, j);
      var top = mine.$1 > y + 0.05;
      for (var dj = -1; dj <= 1 && top; dj++) {
        for (var di = -1; di <= 1; di++) {
          if (di == 0 && dj == 0 || edgeAt(i + di, j + dj)) continue;
          if (claim(i + di, j + dj).$1 > mine.$1) top = false;
        }
      }
      final road = streets.hit(x, z) ?? tracks?.hit(x, z);
      if (top) {
        (y, px, pz) = mine;
      } else if (road != null && (road.y - y).abs() < 0.6) {
        // (Under a road: let down, so the road's ribbon is what shows,
        // and the colour of the land beside it.)
        y -= _under;
        c = beside(x, z);
      }
      corner[k] = out.vert(px, y, pz, n, c);
    }
  }
  for (final c in chains) {
    c.sort((a, b) => a.$1.compareTo(b.$1));
  }

  // (The tile's highest ground, if no point so far is as high: a point
  // of its own, in the square it is in.)
  (double, double, double)? lost;
  {
    var g = (-double.infinity, 0.0, 0.0);
    for (var o = 0; o < groundSoup.v.length; o += 9) {
      if (groundSoup.v[o + 1] > g.$1) {
        g = (groundSoup.v[o + 1], groundSoup.v[o], groundSoup.v[o + 2]);
      }
    }
    var has = false;
    for (var i = 1; i < out.pos.length; i += 3) {
      if (out.pos[i] >= g.$1 - 1e-6) has = true;
    }
    if (!has && g.$1.isFinite) lost = g;
  }

  // The squares: one with a side on the tile's edge has every point of
  // that side, round a point in its middle.
  List<int> between(int side, double a, double b) {
    final lo = math.min(a, b), hi = math.max(a, b);
    final list = [
      for (final (t, i) in chains[side])
        if (t > lo + 1e-4 && t < hi - 1e-4) i,
    ];
    return a < b ? list : list.reversed.toList();
  }

  double px(int c) => out.pos[c * 3];
  double pz(int c) => out.pos[c * 3 + 2];
  for (var j = 0; j + 1 < nz; j++) {
    for (var i = 0; i + 1 < nx; i++) {
      final c00 = corner[bits.at(i, j)], c10 = corner[bits.at(i + 1, j)];
      final c11 = corner[bits.at(i + 1, j + 1)],
          c01 = corner[bits.at(i, j + 1)];
      final ring = <int>[
        c00,
        if (j == 0) ...between(2, px(c00), px(c10)),
        c10,
        if (i == nx - 2) ...between(1, pz(c10), pz(c11)),
        c11,
        if (j == nz - 2) ...between(3, px(c11), px(c01)),
        c01,
        if (i == 0) ...between(0, pz(c01), pz(c00)),
      ];
      final here =
          lost != null &&
          lost.$2 >= xs[i] &&
          lost.$2 <= xs[i + 1] &&
          lost.$3 >= zs[j] &&
          lost.$3 <= zs[j + 1];
      if (ring.length == 4 && !here) {
        out
          ..tri(c00, c10, c11)
          ..tri(c00, c11, c01);
        continue;
      }
      var mx = (xs[i] + xs[i + 1]) / 2, mz = (zs[j] + zs[j + 1]) / 2;
      if (here) {
        mx = lost.$2;
        mz = lost.$3;
      }
      final h = ground.round(mx, mz);
      final m = out.vert(
        mx,
        here ? lost.$1 : h?.y ?? heightAt(mx, mz),
        mz,
        h?.n ?? up,
        h == null ? beside(mx, mz) : _Out.of(h),
      );
      for (var k = 0; k < ring.length; k++) {
        out.tri(m, ring[k], ring[(k + 1) % ring.length]);
      }
      if (here) lost = null;
    }
  }
  final landTriangles = out.triangles;
  final far = _Sampler(_soupOf(out), step);

  // The roads: the world's ribbons here, over the far land.
  if (roads != null) {
    final (ribbon, colour) = _ribbonOn(roads, far, streets, _lift, means);
    out.addAll(ribbon);
    bits.road = colour;
  }
  if (decks != null) {
    bits.decks = decks.coloursIn(design!, parts, means);
  }

  // The water: its own surface, coarser.
  if (waterSoup.count > 0) out.addAll(_coarser(waterSoup, step / 2, box));

  // The things: the biggest as they are, trees near each other as one
  // mass, the smallest left out, until it is within its triangles.
  bits.masses = masses;
  var keep = [
    for (final m in masses)
      if (m.building || (m.height >= 2.5 && m.width >= 1.2)) m,
  ];
  final things = _thingsRoom(out, budget);
  final room = things - _windowRoom(keep, things);
  int cost(List<FarMass> ms) => ms.fold(0, (a, m) => a + m.triangles);
  for (final cell in [step, step * 2, step * 4]) {
    if (cost(keep) <= room) break;
    keep = _woods(keep, cell);
  }
  keep.sort((a, b) => b.volume.compareTo(a.volume));
  while (keep.isNotEmpty && cost(keep) > room) {
    keep.removeLast();
  }
  for (final m in keep) {
    m._into(out, id, 1);
  }
  final windows = _windows(keep, id, things - cost(keep));
  // (A road's painted walls and their murals: a few big faces over its
  // triangles.)
  out.addAll(walls);
  return (
    parts: [
      RoomPart(
        'far',
        mesh: out.mesh(),
        extras: {'far': true, 'land': landTriangles},
      ),
      ...windows,
      if (decks != null && deck != null)
        decks.part(deck, bits.decks, far, _lift, 4),
    ],
    bits: bits,
  );
}

_Soup _soupOf(_Out o) {
  final s = _Soup();
  s.tint.addAll(List.filled(o.triangles, 0xFFFFFF));
  for (final i in o.idx) {
    s.v
      ..add(o.pos[i * 3])
      ..add(o.pos[i * 3 + 1])
      ..add(o.pos[i * 3 + 2])
      ..add(o.nrm[i * 3])
      ..add(o.nrm[i * 3 + 1])
      ..add(o.nrm[i * 3 + 2])
      ..add((o.col[i] >> 16 & 0xFF).toDouble())
      ..add((o.col[i] >> 8 & 0xFF).toDouble())
      ..add((o.col[i] & 0xFF).toDouble());
  }
  return s;
}

/// The ribbons [roads] laid over the land [far]: each corner as high as
/// its road, and no lower than the land there, [lift] over it; its
/// colour its strip's, as the tile's own streets are there ([streets];
/// null: [colour]). Returns the carriageway's colour with it.
(_Out, int) _ribbonOn(
  Mesh roads,
  _Sampler far,
  _Sampler? streets,
  double lift,
  _Means means, {
  int? colour,
}) {
  final n = roads.positions.length ~/ 3;
  final found = List<int?>.filled(n, null);
  final sums = List.generate(4, (_) => <int>[]);
  if (streets != null) {
    for (var i = 0; i < n; i++) {
      final id = roads.colors![i] & 3;
      if (id == 3) continue;
      final h = streets.hit(
        roads.positions[i * 3] + roads.uvs[i * 2],
        roads.positions[i * 3 + 2] + roads.uvs[i * 2 + 1],
      );
      if (h == null) continue;
      sums[id].add(found[i] = _Out.of(h));
    }
  }
  int usual(int id) {
    final s = sums[id == 3 ? 1 : id];
    final c = s.isNotEmpty
        ? _Out.mean(s)
        : colour ?? (id == 1 || id == 3 ? 0x55565AFFFFFF : 0x9A9A96FFFFFF);
    return id == 3 ? _Out.dimmed(c, 0.7) : c;
  }

  final out = _Out();
  for (var i = 0; i < n; i++) {
    final x = roads.positions[i * 3], z = roads.positions[i * 3 + 2];
    var y = roads.positions[i * 3 + 1] + lift;
    final id = roads.colors![i] & 3;
    final under = far.hit(x, z);
    if (under != null && id != 3) y = math.max(y, under.y + lift);
    out.vert(
      x,
      y,
      z,
      Vector3(
        roads.normals[i * 3],
        roads.normals[i * 3 + 1],
        roads.normals[i * 3 + 2],
      ),
      found[i] ?? usual(id),
    );
  }
  for (var t = 0; t < roads.indices.length; t += 3) {
    final a = roads.indices[t],
        b = roads.indices[t + 1],
        c = roads.indices[t + 2];
    final side = roads.colors![a] & 3 == 3;
    out.tri(
      a,
      b,
      c,
      side
          ? Vector3(
              roads.normals[a * 3],
              roads.normals[a * 3 + 1],
              roads.normals[a * 3 + 2],
            )
          : null,
    );
  }
  return (out, usual(1));
}

/// A surface with its corners brought together by the square [cell]
/// metres a side they are in (those on the edge of [box] stay on it).
_Out _coarser(_Soup soup, double cell, List<double> box) {
  final v = soup.v;
  final out = _Out();
  final groups = <String, List<int>>{};
  final keys = <String>[];
  for (var o = 0; o < v.length; o += 9) {
    final x = v[o], z = v[o + 2];
    final e =
        ((x - box[0]).abs() < 1e-4 ? 1 : 0) |
        ((x - box[2]).abs() < 1e-4 ? 2 : 0) |
        ((z - box[1]).abs() < 1e-4 ? 4 : 0) |
        ((z - box[3]).abs() < 1e-4 ? 8 : 0);
    final key = '${(x / cell).floor()}_${(z / cell).floor()}_$e';
    keys.add(key);
    (groups[key] ??= []).add(o);
  }
  final at = <String, int>{};
  groups.forEach((key, list) {
    var mx = 0.0, mz = 0.0;
    final s = List.filled(9, 0.0);
    for (final o in list) {
      mx += v[o];
      mz += v[o + 2];
      for (var k = 0; k < 9; k++) {
        s[k] += v[o + k];
      }
    }
    mx /= list.length;
    mz /= list.length;
    // (The corner of them nearest their middle: one of the surface's
    // own, so an edge stays an edge.)
    var best = list.first;
    for (final o in list) {
      double d(int q) =>
          (v[q] - mx) * (v[q] - mx) + (v[q + 2] - mz) * (v[q + 2] - mz);
      if (d(o) < d(best)) best = o;
    }
    final n = Vector3(s[3], s[4], s[5]);
    if (n.length2 > 0) n.normalize();
    at[key] = out.vert(
      v[best],
      v[best + 1],
      v[best + 2],
      n,
      _Out.mean([
        for (final o in list)
          _Out.colour(v[o + 6], v[o + 7], v[o + 8], soup.tint[o ~/ 27]),
      ]),
    );
  });
  for (var t = 0; t + 2 < keys.length; t += 3) {
    final a = at[keys[t]]!, b = at[keys[t + 1]]!, c = at[keys[t + 2]]!;
    if (a == b || b == c || a == c) continue;
    out.tri(a, b, c);
  }
  return out;
}

/// The lit windows of [masses] as parts ([m]: each mass's tile in the
/// parts' space), the biggest buildings' first, within [room] triangles:
/// one part for each material and set of extras.
List<RoomPart> _windows(
  List<FarMass> masses,
  Matrix4 m,
  int room, [
  Matrix4 Function(FarMass)? tileOf,
]) {
  final groups = <String, (String, Map<String, Object?>, List<Mesh>)>{};
  // (More windows than there is room for: of each building's, the same
  // share, spread evenly over it.)
  final all = masses.fold(
    0,
    (n, m) => n + m.windows.fold(0, (k, w) => k + w.$1.triangleCount),
  );
  final share = all <= room ? 1.0 : room / all;
  for (final mass in masses) {
    final at = (tileOf?.call(mass) ?? m) * mass.at;
    for (final (whole, material, extras) in mass.windows) {
      final mesh = share >= 1 ? whole : _thinned(whole, share);
      if (mesh.indices.isEmpty) continue;
      final turn = at.getRotation();
      final n = mesh.positions.length ~/ 3;
      final pos = Float32List(n * 3), nrm = Float32List(n * 3);
      for (var i = 0; i < n; i++) {
        final p = at.transformed3(
          Vector3(
            mesh.positions[i * 3],
            mesh.positions[i * 3 + 1],
            mesh.positions[i * 3 + 2],
          ),
        );
        final d = turn.transformed(
          Vector3(
            mesh.normals[i * 3],
            mesh.normals[i * 3 + 1],
            mesh.normals[i * 3 + 2],
          ),
        );
        pos
          ..[i * 3] = p.x
          ..[i * 3 + 1] = p.y
          ..[i * 3 + 2] = p.z;
        nrm
          ..[i * 3] = d.x
          ..[i * 3 + 1] = d.y
          ..[i * 3 + 2] = d.z;
      }
      final key = '$material ${jsonEncode(extras)}';
      (groups[key] ??= (material, extras, [])).$3.add(
        Mesh(
          positions: pos,
          normals: nrm,
          uvs: mesh.uvs,
          indices: mesh.indices,
          colors: mesh.colors,
        ),
      );
    }
  }
  var k = 0;
  return [
    for (final (material, extras, meshes) in groups.values)
      RoomPart(
        k++ == 0 ? 'far_windows' : 'far_windows_$k',
        mesh: _joined(meshes),
        material: material,
        extras: {...extras, 'far': true},
      ),
  ];
}

/// A painted wall's big faces ([p]: a road's wall, or a mural on one) into
/// [out], a mural's picture as its colours at each corner, half a square
/// round it.
void _paintedWall(RoomPart p, Matrix4 at, _Out out) {
  if (!_shown(p)) return;
  final here = at * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
  for (final c in p.children) {
    _paintedWall(c, here, out);
  }
  final mesh = p.mesh;
  if (mesh == null || !p.material.startsWith('tex:')) return;
  final mural = p.extras['street'] == 'mural';
  if (!mural && !p.material.endsWith('np_concrete')) return;
  final t = roomTexture(p.material.substring(4));
  if (t == null) return;
  final px = t.pixels;
  final mean = pictureMean(px) & 0xFFFFFF;
  // (The wall behind a mural, its concrete's grain in its paint.)
  final paint = colourFromHex(p.extras['wallColour']) ?? 0xFFC8C2B4;
  var wall = 0xFF000000;
  for (final s in const [0, 8, 16]) {
    wall |= ((paint >> s & 0xFF) * 0.8).round() << s;
  }
  // (The picture round a corner, the wall where it shows through.)
  int seen(double u, double v) {
    final x = (u * t.w).round(), y = (v * t.h).round();
    final r = t.h ~/ 5;
    final near = Uint32List.fromList([
      for (var j = math.max(0, y - r); j < math.min(t.h, y + r); j += 3)
        for (var i = math.max(0, x - r); i < math.min(t.w, x + r); i += 3)
          px[j * t.w + i] >>> 24 < 128 ? wall : px[j * t.w + i] | 0xFF000000,
    ]);
    return near.isEmpty ? wall & 0xFFFFFF : pictureMean(near) & 0xFFFFFF;
  }

  final turn = here.getRotation();
  final pos = mesh.positions, nrm = mesh.normals;
  for (var k = 0; k + 2 < mesh.indices.length; k += 3) {
    final ix = [for (var c = 0; c < 3; c++) mesh.indices[k + c]];
    final v = [
      for (final i in ix)
        here.transformed3(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])),
    ];
    // (Ribs, copings and ends are too small to see.)
    if (!mural && (v[1] - v[0]).cross(v[2] - v[0]).length < 2.5) continue;
    final own = [
      for (final (c, i) in ix.indexed)
        () {
          final n = turn.transformed(
            Vector3(nrm[i * 3], nrm[i * 3 + 1], nrm[i * 3 + 2]),
          );
          return (
            out.vert(
              v[c].x + (mural ? n.x * 0.15 : 0),
              v[c].y,
              v[c].z + (mural ? n.z * 0.15 : 0),
              n,
              mural
                  ? 0xFFFFFF << 24 | seen(mesh.uvs[i * 2], mesh.uvs[i * 2 + 1])
                  : mean << 24 | (mesh.colors?[i] ?? 0xFFFFFFFF) & 0xFFFFFF,
            ),
            n,
          );
        }(),
    ];
    out.tri(own[0].$1, own[1].$1, own[2].$1, own[0].$2);
  }
}

/// The triangles the things of a far tile or block of [budget] may
/// have, its land and roads in [out]: what is left, and never less than
/// [farThingsShare] of it.
int _thingsRoom(_Out out, int budget) =>
    math.max(budget - out.triangles, (budget * farThingsShare).floor());

/// The triangles of [things] kept for the lit windows of [masses]: all
/// of them, up to [farWindowShare] of it.
int _windowRoom(List<FarMass> masses, int things) => math.min(
  masses.fold(
    0,
    (n, m) => n + m.windows.fold(0, (k, w) => k + w.$1.triangleCount),
  ),
  (things * farWindowShare).floor(),
);

/// [share] of [mesh]'s windows, spread evenly over it in its own order
/// (a window: the triangles that share corners).
Mesh _thinned(Mesh mesh, double share) {
  final n = mesh.positions.length ~/ 3;
  final of = List.generate(n, (i) => i);
  int root(int i) {
    while (of[i] != i) {
      i = of[i] = of[of[i]];
    }
    return i;
  }

  final idx = mesh.indices;
  for (var t = 0; t + 2 < idx.length; t += 3) {
    final a = root(idx[t]);
    of[root(idx[t + 1])] = a;
    of[root(idx[t + 2])] = a;
  }
  // (Each window in the order its first triangle comes.)
  final order = <int, int>{};
  for (var t = 0; t + 2 < idx.length; t += 3) {
    order.putIfAbsent(root(idx[t]), () => order.length);
  }
  bool kept(int k) => ((k + 1) * share).floor() > (k * share).floor();
  final map = <int, int>{};
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final col = <int>[], out = <int>[];
  for (var t = 0; t + 2 < idx.length; t += 3) {
    if (!kept(order[root(idx[t])]!)) continue;
    for (var c = 0; c < 3; c++) {
      final i = idx[t + c];
      out.add(
        map.putIfAbsent(i, () {
          pos.addAll(mesh.positions.sublist(i * 3, i * 3 + 3));
          nrm.addAll(mesh.normals.sublist(i * 3, i * 3 + 3));
          uv.addAll(mesh.uvs.sublist(i * 2, i * 2 + 2));
          if (mesh.colors case final cs?) col.add(cs[i]);
          return map.length;
        }),
      );
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nrm),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(out),
    colors: mesh.colors == null ? null : Uint32List.fromList(col),
  );
}

Mesh _joined(List<Mesh> meshes) {
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final idx = <int>[], col = <int>[];
  final colours = meshes.any((m) => m.colors != null);
  for (final m in meshes) {
    final base = pos.length ~/ 3;
    pos.addAll(m.positions);
    nrm.addAll(m.normals);
    uv.addAll(m.uvs);
    if (colours) {
      col.addAll(m.colors ?? List.filled(m.positions.length ~/ 3, 0xFFFFFFFF));
    }
    for (final i in m.indices) {
      idx.add(base + i);
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nrm),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
    colors: colours ? Uint32List.fromList(col) : null,
  );
}

/// The far block of the tiles [tiles] (each tile's far bits and its
/// middle in the block's metres): their land on a grid [farBlockStride]
/// times as coarse with a skirt down all round, its tops kept, the
/// world's roads as single ribbons ([roads]: [FarRoads.coarse] cut to the
/// block, its metres), the biggest buildings, the woods as masses.
List<RoomPart> buildFarBlock({
  required List<(FarBits, Vector3)> tiles,
  required Map<String, (RoomFinish, Uint32List)> textures,
  required double step,
  Mesh? roads,
  FarDecks? decks,
  Mesh? deck,
  int budget = farBlockBudget,
}) {
  final means = _Means(textures);
  // (Every crossing of the tiles' grids in the block, by its place.)
  int key(double v) => (v * 100).round();
  final xsSet = <int, double>{}, zsSet = <int, double>{};
  final cross = <(int, int), (FarBits, int)>{};
  for (final (b, at) in tiles) {
    for (var j = 0; j < b.zs.length; j++) {
      for (var i = 0; i < b.xs.length; i++) {
        final x = b.xs[i] + at.x, z = b.zs[j] + at.z;
        xsSet[key(x)] = x;
        zsSet[key(z)] = z;
        cross[(key(x), key(z))] = (b, b.at(i, j));
      }
    }
  }
  final xs = xsSet.values.toList()..sort(), zs = zsSet.values.toList()..sort();
  // (The block's own lines: every [farBlockStride]th, and its last.)
  List<int> lines(int n) => [
    for (var i = 0; i < n - 1; i += farBlockStride) i,
    n - 1,
  ];
  final li = lines(xs.length), lj = lines(zs.length);
  (FarBits, int)? at(int i, int j) => cross[(key(xs[i]), key(zs[j]))];
  final out = _Out();
  final corner = <(int, int), int>{};
  final low = <(int, int), double>{};
  for (final (b, j) in lj.indexed) {
    for (final (a, i) in li.indexed) {
      final c = at(i, j);
      if (c == null) continue;
      final (bits, k) = c;
      final onEdge =
          a == 0 || b == 0 || a == li.length - 1 || b == lj.length - 1;
      var x = xs[i], y = bits.y[k], z = zs[j];
      // (The highest and lowest land round it, as far as halfway to the
      // next of the block's lines.)
      final r = farBlockStride ~/ 2;
      var top = -double.infinity, tx = x, tz = z, bottom = y;
      // (A corner next to the block's edge has the land out to the edge
      // too: the edge's own corners stay where the next block has them.)
      final i0 = a == 1 ? -i : -r, i1 = a == li.length - 2 ? xs.length : r;
      final j0 = b == 1 ? -j : -r, j1 = b == lj.length - 2 ? zs.length : r;
      for (var dj = j0; dj <= j1; dj++) {
        for (var di = i0; di <= i1; di++) {
          final ii = i + di, jj = j + dj;
          if (ii < 0 || jj < 0 || ii >= xs.length || jj >= zs.length) continue;
          final n = at(ii, jj);
          if (n == null) continue;
          final (nb, nk) = n;
          // (Its tile's middle: where its own places are from.)
          final ox = xs[ii] - nb.xs[nk % nb.xs.length];
          final oz = zs[jj] - nb.zs[nk ~/ nb.xs.length];
          if (nb.peak[nk * 3] > top) {
            top = nb.peak[nk * 3];
            tx = nb.peak[nk * 3 + 1] + ox;
            tz = nb.peak[nk * 3 + 2] + oz;
          }
          bottom = math.min(bottom, nb.low[nk]);
        }
      }
      low[(a, b)] = bottom;
      if (!onEdge && top > y + 0.3) {
        // (A top of the land: the corner is on it, where it is.)
        var isTop = true;
        for (var dj = -farBlockStride; dj <= farBlockStride && isTop; dj++) {
          for (var di = -farBlockStride; di <= farBlockStride; di++) {
            final ii = i + di, jj = j + dj;
            if (ii < 0 || jj < 0 || ii >= xs.length || jj >= zs.length) {
              continue;
            }
            if (at(ii, jj) case (final nb, final nk)
                when nb.peak[nk * 3] > top) {
              isTop = false;
            }
          }
        }
        if (isTop) {
          x = tx;
          y = top;
          z = tz;
        }
      }
      corner[(a, b)] = out.vert(
        x,
        y,
        z,
        Vector3(
          bits.normal[k * 3],
          bits.normal[k * 3 + 1],
          bits.normal[k * 3 + 2],
        ),
        bits.pair[k],
      );
    }
  }
  // (The block's highest land, if no corner is as high: a point of its
  // own, in the square it is in.)
  (double, double, double)? lost;
  {
    var g = (-double.infinity, 0.0, 0.0);
    for (var jj = 0; jj < zs.length; jj++) {
      for (var ii = 0; ii < xs.length; ii++) {
        if (at(ii, jj) case (final nb, final nk) when nb.peak[nk * 3] > g.$1) {
          g = (
            nb.peak[nk * 3],
            nb.peak[nk * 3 + 1] + xs[ii] - nb.xs[nk % nb.xs.length],
            nb.peak[nk * 3 + 2] + zs[jj] - nb.zs[nk ~/ nb.xs.length],
          );
        }
      }
    }
    var has = false;
    for (var i = 1; i < out.pos.length; i += 3) {
      if (out.pos[i] >= g.$1 - 1e-6) has = true;
    }
    if (!has && g.$1.isFinite) lost = g;
  }

  int? skirt(int a, int b) {
    final c = corner[(a, b)];
    if (c == null) return null;
    final p = out.at(c);
    return out.vert(
      p.x,
      low[(a, b)]! - 2,
      p.z,
      Vector3(out.nrm[c * 3], out.nrm[c * 3 + 1], out.nrm[c * 3 + 2]),
      out.col[c],
    );
  }

  for (var b = 0; b + 1 < lj.length; b++) {
    for (var a = 0; a + 1 < li.length; a++) {
      final c00 = corner[(a, b)], c10 = corner[(a + 1, b)];
      final c11 = corner[(a + 1, b + 1)], c01 = corner[(a, b + 1)];
      if (c00 == null || c10 == null || c11 == null || c01 == null) continue;
      final here =
          lost != null &&
          lost.$2 >= xs[li[a]] &&
          lost.$2 <= xs[li[a + 1]] &&
          lost.$3 >= zs[lj[b]] &&
          lost.$3 <= zs[lj[b + 1]];
      if (here) {
        final m = out.vert(
          lost.$2,
          lost.$1,
          lost.$3,
          Vector3(0, 1, 0),
          out.col[c00],
        );
        out
          ..tri(m, c00, c10)
          ..tri(m, c10, c11)
          ..tri(m, c11, c01)
          ..tri(m, c01, c00);
        lost = null;
      } else {
        out
          ..tri(c00, c10, c11)
          ..tri(c00, c11, c01);
      }
      // (The skirt: down from each side that is the block's edge.)
      for (final (on, p, q, away) in [
        (b == 0, (a, b), (a + 1, b), Vector3(0, 0, -1)),
        (b == lj.length - 2, (a, b + 1), (a + 1, b + 1), Vector3(0, 0, 1)),
        (a == 0, (a, b), (a, b + 1), Vector3(-1, 0, 0)),
        (a == li.length - 2, (a + 1, b), (a + 1, b + 1), Vector3(1, 0, 0)),
      ]) {
        if (!on) continue;
        final s0 = skirt(p.$1, p.$2), s1 = skirt(q.$1, q.$2);
        if (s0 == null || s1 == null) continue;
        out
          ..tri(corner[p]!, corner[q]!, s0, away)
          ..tri(corner[q]!, s1, s0, away);
      }
    }
  }
  final landTriangles = out.triangles;
  final far = _Sampler(_soupOf(out), step * farBlockStride);
  if (roads != null) {
    out.addAll(
      _ribbonOn(
        roads,
        far,
        null,
        _blockLift,
        means,
        colour: _Out.mean([for (final (bits, _) in tiles) bits.road]),
      ).$1,
    );
  }
  // The biggest buildings; the trees as woods, a mass for each square
  // of the block's grid with a few in it.
  var masses = <FarMass>[];
  for (final (bits, at) in tiles) {
    final m = Matrix4.translation(at);
    for (final mass in bits.masses) {
      if (!mass.building && mass.height < 4) continue;
      // (Each in the block's own space.)
      masses.add(
        FarMass(
          mass.name,
          mass.building,
          m * mass.at,
          mass.rings,
          mass.sides,
          mass.top,
        )..windows.addAll(mass.windows),
      );
    }
  }
  masses = [
    for (final m in _woods(masses, step * farBlockStride, min: 3))
      // (A wood, or a building: a tree alone is too small from here.)
      if (m.building || m.at.isIdentity()) m,
  ]..sort((a, b) => b.volume.compareTo(a.volume));
  final things = _thingsRoom(out, budget);
  final room = things - _windowRoom(masses, things);
  var used = 0;
  final keep = <FarMass>[];
  for (final m in masses) {
    if (used + m.triangles > room) continue;
    used += m.triangles;
    keep.add(m);
  }
  final id = Matrix4.identity();
  for (final m in keep) {
    m._into(out, id, 3);
  }
  return [
    RoomPart(
      'far',
      mesh: out.mesh(),
      extras: {'far': true, 'land': landTriangles},
    ),
    ..._windows(keep, id, things - used),
    if (decks != null && deck != null)
      decks.part(
        deck,
        FarDecks.meanOf([for (final (bits, _) in tiles) bits.decks]),
        far,
        _blockLift,
        8,
      ),
  ];
}

/// The grid of a world's far blocks: [farBlockTiles] of [grid]'s tiles a
/// side.
WorldGrid farBlockGrid(WorldGrid grid) => WorldGrid.over(grid, farBlockTiles);
