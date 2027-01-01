part of 'build.dart';

// Buildings (buildings.dart) as meshes, each in its own space (x along
// its front, y up from its ground floor, z toward its front) under one
// part turned and placed on the ground.
//
// Boxy, rounded and container buildings are floors of walls: flat walls
// are cut round their openings (windows, doors, shop windows, band and
// round windows) into plain pieces, each opening with its reveals, its
// glass (and a lit twin) or door set back in it and a sill; a rounded
// building's round corners are surfaces with band windows. Then floor
// bands, walkways and their railings, side stairs, balconies, a deck,
// the shop's sign board and shutter, and the roof (with its parapet and
// clutter). Domes, half-domes, cone domes and towers are surfaces turned
// round an upright axis, with band windows and an arched porch door; an
// arch hut is a half barrel with a flat front. Each finish is one mesh.

/// The lit windows' colours (a few rooms warmer, a few cooler).
const _litColours = [0xFFFFD890, 0xFFFFE6B0, 0xFFF6C878, 0xFFE8F0FF];

/// The lit windows' material: unlit, the rooms behind the glass
/// (night_art.dart's picture), each pane's colour tinting its own.
const litWindowsMaterial = 'glow:$litWindowsTexture';

/// Where a lit face with no room behind it (a lamp's lens, a lit band)
/// is in the lit windows' picture: its plain row's middle.
const _litPlainUv = (0.5, (litRowPlain + 0.5) / litWindowsRows);

/// The window looks' materials (window_looks.dart): by day, and lit.
const windowPanesMaterial = 'tex:$windowPanesTexture';
const windowPanesLitMaterial = 'glow:$windowPanesLitTexture';

/// One of a building's window panes: its number ([WindowPick]'s key),
/// its middle and the way it faces in its building's space.
typedef BuildingPane = ({int n, Vector3 at, Vector3 out});

/// [b]'s own window panes in order (not its wings': each wing's part has
/// its own), as [BuildingWindows.picks] numbers them.
List<BuildingPane> buildingPanes(AreaBuilding b) {
  final side = 2 * AreaBuilding.maxSize;
  final d = RoomDesign(name: '', width: side, depth: side, outdoor: true);
  final out = <BuildingPane>[];
  // (Numbered as they are with looks on.)
  final looks = b.windows.copyWith(looks: const [WindowLook.glass]);
  _piece(
    d,
    b.copyWith(x: 0, z: 0, wings: const [], windows: looks),
    {},
    panes: out,
  );
  return out;
}

/// A pane's places in row [row] of the window looks' pictures: one bay
/// of it, or on a pane much wider than tall as many as it has room for,
/// the first bay [pick] choosing ([one]: one bay however wide).
List<(double, double)> _lookUv(
  List<Vector3> pts,
  Vector3 n,
  int row,
  int pick, {
  (double, double, double)? run,
  bool one = false,
}) {
  var h = Vector3(0, 1, 0).cross(n);
  if (h.length2 < 1e-9) h = Vector3(1, 0, 0);
  h.normalize();
  final v = n.cross(h)..normalize();
  final a = [for (final p in pts) p.dot(h)];
  final b = [for (final p in pts) p.dot(v)];
  final a0 = a.reduce(math.min), b1 = b.reduce(math.max);
  final wide = math.max(1e-6, a.reduce(math.max) - a0);
  final tall = math.max(1e-6, b1 - b.reduce(math.min));
  // (Part of a longer window: its share of the whole one's width.)
  final (s0, s1, w) = run ?? (0.0, wide, wide);
  // (A texel in from the row's edges: no bleed from the next row.)
  const e = 1 / windowPanesSize;
  final bays = one || w <= tall * 1.7
      ? 1
      : math.max(1, (w / math.max(tall * 1.2, 1.6)).round());
  final u0 = (pick % windowPanesBays) / windowPanesBays;
  return [
    for (var k = 0; k < pts.length; k++)
      (
        u0 + bays / windowPanesBays * (s0 + (s1 - s0) * (a[k] - a0) / wide) / w,
        row / windowPanesRows +
            e +
            (1 / windowPanesRows - 2 * e) * (b1 - b[k]) / tall,
      ),
  ];
}

/// A lit pane's places in the lit windows' picture: the pane ([pts],
/// facing [n]) seen square on, its top the row's top. [row]: the shop
/// (its picture running along the pane, as wide as two of its heights
/// a bay), the rooms (one room, [pick] choosing which, or a row of them
/// along a pane much wider than tall) or the office floor (running
/// along).
List<(double, double)> _litUv(List<Vector3> pts, Vector3 n, int row, int pick) {
  final at = _litMap(pts, n, row, pick);
  return [for (final p in pts) at(p)];
}

/// [_litUv]'s places as a rule: where any point of the pane's plane is.
(double, double) Function(Vector3 p) _litMap(
  List<Vector3> pts,
  Vector3 n,
  int row,
  int pick,
) {
  var h = Vector3(0, 1, 0).cross(n);
  if (h.length2 < 1e-9) h = Vector3(1, 0, 0);
  h.normalize();
  final v = n.cross(h)..normalize();
  var a0 = double.infinity, a1 = -double.infinity;
  var b0 = double.infinity, b1 = -double.infinity;
  for (final p in pts) {
    final a = p.dot(h), b = p.dot(v);
    a0 = math.min(a0, a);
    a1 = math.max(a1, a);
    b0 = math.min(b0, b);
    b1 = math.max(b1, b);
  }
  final w = math.max(1e-6, a1 - a0), tall = math.max(1e-6, b1 - b0);
  // (Half a texel in from the row's edges: no bleed from the next row.)
  const e = 0.5 / litWindowsSize;
  double down(double b) =>
      (row +
          e * litWindowsRows +
          (1 - 2 * e * litWindowsRows) * (b1 - b) / tall) /
      litWindowsRows;
  final room = 1 / litWindowsRooms;
  // (How much of the row the pane shows: a room; along a wide pane, as
  // many as its width has room for, a shop's bay two heights wide.)
  final double u0, span;
  if (row == litRowRooms && w <= tall * 1.7) {
    u0 = (pick % litWindowsRooms) * room + e;
    span = room - 2 * e;
  } else {
    final bay = row == litRowRooms ? math.max(tall * 1.2, 2.4) : tall;
    u0 = (pick % litWindowsRooms) * room;
    span = math.max(1.0, (w / bay).roundToDouble()) * room;
  }
  return (p) => (u0 + span * (p.dot(h) - a0) / w, down(p.dot(v)));
}

/// One finish's triangles in a building's space; [tint] gives every
/// corner a colour (the lit windows).
class _BMesh {
  _BMesh(this.metres, {this.tint = false, this.plainUv});
  final double metres;
  final bool tint;

  /// The picture place every corner takes unless its face gives its own
  /// (the lit windows' mesh: a face with no room behind it).
  final (double, double)? plainUv;

  /// Where a corner is in the picture unless its face gives its own (a
  /// lit pane with a hole in it: the room behind it, [_litMap]).
  (double, double) Function(Vector3 p)? uvAt;
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[];
  int colour = 0xFFFFFFFF;

  bool get isEmpty => _i.isEmpty;

  int _v(Vector3 p, Vector3 n, double u, double v) {
    _p.addAll([p.x, p.y, p.z]);
    _n.addAll([n.x, n.y, n.z]);
    _uv.addAll([u, v]);
    if (tint) _c.add(colour);
    return _p.length ~/ 3 - 1;
  }

  /// A flat face through [pts] (in order round it) facing [n], its
  /// picture laid along the way it faces most; [uv] given: those.
  void face(List<Vector3> pts, Vector3 n, {List<(double, double)>? uv}) {
    if (pts.length < 3) return;
    final m = metres;
    final ix = <int>[];
    for (var k = 0; k < pts.length; k++) {
      final p = pts[k];
      final (u, v) =
          uv?[k] ??
          uvAt?.call(p) ??
          plainUv ??
          (n.y.abs() > 0.7
              ? (p.x / m, p.z / m)
              : n.x.abs() > n.z.abs()
              ? (p.z / m, -p.y / m)
              : (p.x / m, -p.y / m));
      ix.add(_v(p, n, u, v));
    }
    for (var k = 1; k + 1 < ix.length; k++) {
      final a = ix[0], b = ix[k], c = ix[k + 1];
      final e1 = pts[k] - pts[0], e2 = pts[k + 1] - pts[0];
      if (e1.cross(e2).dot(n) >= 0) {
        _i.addAll([a, b, c]);
      } else {
        _i.addAll([a, c, b]);
      }
    }
  }

  /// A face through [pts] with a normal at each corner ([ns]) and its
  /// picture place in metres ([uvm]); corners that repeat are dropped.
  void faceN(List<Vector3> pts, List<Vector3> ns, List<(double, double)> uvm) {
    final keep = <int>[];
    for (var k = 0; k < pts.length; k++) {
      if (keep.isNotEmpty && (pts[k] - pts[keep.last]).length2 < 1e-10) {
        continue;
      }
      keep.add(k);
    }
    while (keep.length > 1 &&
        (pts[keep.first] - pts[keep.last]).length2 < 1e-10) {
      keep.removeLast();
    }
    if (keep.length < 3) return;
    final avg = Vector3.zero();
    for (final k in keep) {
      avg.add(ns[k]);
    }
    final ix = [
      for (final k in keep)
        _v(pts[k], ns[k], uvm[k].$1 / metres, uvm[k].$2 / metres),
    ];
    for (var k = 1; k + 1 < ix.length; k++) {
      final p0 = pts[keep[0]], p1 = pts[keep[k]], p2 = pts[keep[k + 1]];
      if ((p1 - p0).cross(p2 - p0).dot(avg) >= 0) {
        _i.addAll([ix[0], ix[k], ix[k + 1]]);
      } else {
        _i.addAll([ix[0], ix[k + 1], ix[k]]);
      }
    }
  }

  /// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]), its top and
  /// sides ([under]: its underside too).
  void box(
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1, {
    bool under = false,
  }) {
    V(double x, double y, double z) => Vector3(x, y, z);
    // (Each face cut into pieces no longer than [_boxPiece] each way: one
    // long face, a parapet's or a sign band's, warps its picture in the
    // PS1 look's sloppy texturing, as one long wall would.)
    List<double> cuts(double a, double c) {
      final n = math.max(1, ((c - a).abs() / _boxPiece).ceil());
      return [for (var k = 0; k <= n; k++) a + (c - a) * k / n];
    }

    final xs = cuts(x0, x1), ys = cuts(y0, y1), zs = cuts(z0, z1);
    void grid(
      List<double> as,
      List<double> bs,
      Vector3 Function(double a, double b) at,
      Vector3 n,
    ) {
      for (var i = 0; i + 1 < as.length; i++) {
        for (var j = 0; j + 1 < bs.length; j++) {
          face([
            at(as[i], bs[j]),
            at(as[i + 1], bs[j]),
            at(as[i + 1], bs[j + 1]),
            at(as[i], bs[j + 1]),
          ], n);
        }
      }
    }

    grid(xs, zs, (x, z) => V(x, y1, z), V(0, 1, 0));
    if (under) grid(xs, zs, (x, z) => V(x, y0, z), V(0, -1, 0));
    grid(xs, ys, (x, y) => V(x, y, z1), V(0, 0, 1));
    grid(xs, ys, (x, y) => V(x, y, z0), V(0, 0, -1));
    grid(zs, ys, (z, y) => V(x1, y, z), V(1, 0, 0));
    grid(zs, ys, (z, y) => V(x0, y, z), V(-1, 0, 0));
  }

  static const _boxPiece = 2.0;

  /// A four-cornered face ([pts] in order round it) cut into pieces no
  /// longer than [_boxPiece] each way (see [box]); [uv] given: the
  /// corners' picture places, spread across the pieces.
  void faceCut(List<Vector3> pts, Vector3 n, {List<(double, double)>? uv}) {
    final na = math.max(1, ((pts[1] - pts[0]).length / _boxPiece).ceil());
    final nb = math.max(1, ((pts[3] - pts[0]).length / _boxPiece).ceil());
    Vector3 at(double a, double b) =>
        pts[0] * ((1 - a) * (1 - b)) +
        pts[1] * (a * (1 - b)) +
        pts[2] * (a * b) +
        pts[3] * ((1 - a) * b);
    (double, double) uvAt(double a, double b) {
      double mix(double Function((double, double)) f) =>
          f(uv![0]) * (1 - a) * (1 - b) +
          f(uv[1]) * a * (1 - b) +
          f(uv[2]) * a * b +
          f(uv[3]) * (1 - a) * b;
      return (mix((p) => p.$1), mix((p) => p.$2));
    }

    for (var i = 0; i < na; i++) {
      for (var j = 0; j < nb; j++) {
        final a0 = i / na, a1 = (i + 1) / na, b0 = j / nb, b1 = (j + 1) / nb;
        final corners = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)];
        face(
          [for (final (a, b) in corners) at(a, b)],
          n,
          uv: uv == null ? null : [for (final (a, b) in corners) uvAt(a, b)],
        );
      }
    }
  }

  /// Adds [from]'s faces but what lies in [gaps]: doorways, each from x
  /// ([_DoorGap.x0]) to x and from its back ([_DoorGap.back]) forward,
  /// over the floor. What is left keeps its picture as it was.
  void addPast(_BMesh from, List<_DoorGap> gaps) {
    final p = from._p, nn = from._n, uv = from._uv;
    var left = [
      for (var t = 0; t + 2 < from._i.length; t += 3)
        [
          for (final v in from._i.sublist(t, t + 3))
            [
              p[v * 3],
              p[v * 3 + 1],
              p[v * 3 + 2],
              nn[v * 3],
              nn[v * 3 + 1],
              nn[v * 3 + 2],
              uv[v * 2],
              uv[v * 2 + 1],
            ],
        ],
    ];
    // (The two parts of a convex face either side of [axis] = [at].)
    (List<List<double>>, List<List<double>>) split(
      List<List<double>> f,
      int axis,
      double at,
    ) {
      final under = <List<double>>[], over = <List<double>>[];
      for (var k = 0; k < f.length; k++) {
        final a = f[k], b = f[(k + 1) % f.length];
        final da = a[axis] - at, db = b[axis] - at;
        if (da <= 1e-7) under.add(a);
        if (da >= -1e-7) over.add(a);
        if (da.abs() > 1e-7 && db.abs() > 1e-7 && da * db < 0) {
          final t = da / (da - db);
          final m = [for (var i = 0; i < 8; i++) a[i] + (b[i] - a[i]) * t];
          under.add(m);
          over.add(m);
        }
      }
      bool flat(List<List<double>> g) =>
          g.length < 3 || g.every((v) => (v[axis] - at).abs() < 1e-6);
      return (flat(under) ? const [] : under, flat(over) ? const [] : over);
    }

    for (final g in gaps) {
      final next = <List<List<double>>>[];
      for (final f in left) {
        bool out(int axis, double at, int side) =>
            f.every((v) => (v[axis] - at) * side >= -1e-7);
        if (out(g.along, g.x0, -1) ||
            out(g.along, g.x1, 1) ||
            out(g.outward, g.back, -g.sign) ||
            out(1, _DoorGap.floor, -1)) {
          next.add(f);
          continue;
        }
        var (keep, rest) = split(f, g.along, g.x0);
        next.add(keep);
        (rest, keep) = split(rest, g.along, g.x1);
        next.add(keep);
        if (g.sign > 0) {
          (keep, rest) = split(rest, g.outward, g.back);
        } else {
          (rest, keep) = split(rest, g.outward, g.back);
        }
        next.add(keep);
        (keep, _) = split(rest, 1, _DoorGap.floor);
        next.add(keep);
      }
      left = [
        for (final f in next)
          if (f.length > 2) f,
      ];
    }
    for (final f in left) {
      final ix = [
        for (final v in f)
          _v(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), v[6], v[7]),
      ];
      for (var k = 1; k + 1 < ix.length; k++) {
        _i.addAll([ix[0], ix[k], ix[k + 1]]);
      }
    }
  }

  /// Splits each triangle's sides at the corners in [cells] (filed by
  /// the [cell] cube they lie in) that lie along them, within [eps]:
  /// such a triangle becomes a fan from the corner across from the one
  /// side split, or round its middle when more are, through its corners
  /// and the new ones, each new corner's normal, picture place and
  /// colour from along its side ([_closeSeams]).
  void _splitAt(
    Map<(int, int, int), List<Vector3>> cells,
    double cell,
    double eps,
  ) {
    if (_i.isEmpty) return;
    final old = List.of(_i);
    _i.clear();
    Vector3 pos(int v) => Vector3(_p[v * 3], _p[v * 3 + 1], _p[v * 3 + 2]);
    // (The corners along a side from [a] to [b], in order from [a]:
    // their share of the way.)
    List<double> along(Vector3 a, Vector3 b) {
      final e = b - a;
      final l2 = e.length2;
      if (l2 < 1e-8) return const [];
      final l = math.sqrt(l2);
      final out = <double>[];
      int lo(double u, double v) => ((math.min(u, v) - eps) / cell).floor();
      int hi(double u, double v) => ((math.max(u, v) + eps) / cell).floor();
      for (var cx = lo(a.x, b.x); cx <= hi(a.x, b.x); cx++) {
        for (var cy = lo(a.y, b.y); cy <= hi(a.y, b.y); cy++) {
          for (var cz = lo(a.z, b.z); cz <= hi(a.z, b.z); cz++) {
            final list = cells[(cx, cy, cz)];
            if (list == null) continue;
            for (final q in list) {
              final t = (q - a).dot(e) / l2;
              if (t * l <= eps || (1 - t) * l <= eps) continue;
              if ((a + e * t - q).length > eps) continue;
              out.add(t);
            }
          }
        }
      }
      out.sort();
      return out;
    }

    // (A new corner between [a] and [b], [t] of the way.)
    int between(int a, int b, double t) {
      final pa = pos(a), pb = pos(b);
      final na = Vector3(_n[a * 3], _n[a * 3 + 1], _n[a * 3 + 2]);
      final nb = Vector3(_n[b * 3], _n[b * 3 + 1], _n[b * 3 + 2]);
      final nn = na * (1 - t) + nb * t;
      if (nn.length2 > 1e-12) nn.normalize();
      final saved = colour;
      if (tint) colour = _mix(_c[a], _c[b], t);
      final v = _v(
        pa + (pb - pa) * t,
        nn,
        _uv[a * 2] + (_uv[b * 2] - _uv[a * 2]) * t,
        _uv[a * 2 + 1] + (_uv[b * 2 + 1] - _uv[a * 2 + 1]) * t,
      );
      colour = saved;
      return v;
    }

    for (var k = 0; k < old.length; k += 3) {
      final a = old[k], b = old[k + 1], c = old[k + 2];
      final pa = pos(a), pb = pos(b), pc = pos(c);
      if ((pb - pa).cross(pc - pa).length2 < 1e-14) {
        _i.addAll([a, b, c]);
        continue;
      }
      final ab = along(pa, pb), bc = along(pb, pc), ca = along(pc, pa);
      if (ab.isEmpty && bc.isEmpty && ca.isEmpty) {
        _i.addAll([a, b, c]);
        continue;
      }
      // (Points along one side only: a fan from the corner across from
      // it, no new middle.)
      final one = [ab, bc, ca].where((s) => s.isNotEmpty).length == 1;
      if (one) {
        final (x, y, z, ts) = ab.isNotEmpty
            ? (a, b, c, ab)
            : bc.isNotEmpty
            ? (b, c, a, bc)
            : (c, a, b, ca);
        final row = [x, for (final t in ts) between(x, y, t), y];
        for (var r = 0; r + 1 < row.length; r++) {
          _i.addAll([z, row[r], row[r + 1]]);
        }
        continue;
      }
      final ring = [
        a,
        for (final t in ab) between(a, b, t),
        b,
        for (final t in bc) between(b, c, t),
        c,
        for (final t in ca) between(c, a, t),
      ];
      // (Its middle: the three corners' average.)
      final saved = colour;
      if (tint) colour = _mix(_mix(_c[a], _c[b], 0.5), _c[c], 1 / 3);
      final nm = Vector3(
        _n[a * 3] + _n[b * 3] + _n[c * 3],
        _n[a * 3 + 1] + _n[b * 3 + 1] + _n[c * 3 + 1],
        _n[a * 3 + 2] + _n[b * 3 + 2] + _n[c * 3 + 2],
      );
      if (nm.length2 > 1e-12) nm.normalize();
      final g = _v(
        (pa + pb + pc) / 3,
        nm,
        (_uv[a * 2] + _uv[b * 2] + _uv[c * 2]) / 3,
        (_uv[a * 2 + 1] + _uv[b * 2 + 1] + _uv[c * 2 + 1]) / 3,
      );
      colour = saved;
      for (var r = 0; r < ring.length; r++) {
        _i.addAll([g, ring[r], ring[(r + 1) % ring.length]]);
      }
    }
  }

  /// Moves every corner by -[c] (a chunk made where it sits, then
  /// centred on itself).
  void _shift(Vector3 c) {
    for (var i = 0; i + 2 < _p.length; i += 3) {
      _p[i] -= c.x;
      _p[i + 1] -= c.y;
      _p[i + 2] -= c.z;
    }
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(_p),
    normals: Float32List.fromList(_n),
    uvs: Float32List.fromList(_uv),
    indices: Uint32List.fromList(_i),
    colors: tint ? Uint32List.fromList(_c) : null,
  );
}

/// Closes the seams between a building's faces: wherever a corner of one
/// face lies along the side of another (a T-junction: a window piece's
/// corner on the long top side of the wall band under it, one floor's
/// wall pieces on the next floor's, a sill on its wall), that side is
/// split there, so neighbouring faces meet corner to corner. Otherwise
/// the two are drawn along slightly different lines and a hairline crack
/// of whatever is behind shows between them (worst in the PS1 look,
/// whose corners snap to its low resolution). Across all of [ms] (every
/// finish of one building): a wall meets its trim the same way.
void _closeSeams(List<_BMesh> ms) {
  const cell = 1.0, eps = 2e-4;
  // Every corner once, filed by the 1 m cube it lies in.
  final cells = <(int, int, int), List<Vector3>>{};
  final seen = <(int, int, int)>{};
  for (final m in ms) {
    final p = m._p;
    for (var i = 0; i < p.length; i += 3) {
      final x = p[i], y = p[i + 1], z = p[i + 2];
      if (!seen.add((
        (x / eps).round(),
        (y / eps).round(),
        (z / eps).round(),
      ))) {
        continue;
      }
      cells
          .putIfAbsent((
            (x / cell).floor(),
            (y / cell).floor(),
            (z / cell).floor(),
          ), () => [])
          .add(Vector3(x, y, z));
    }
  }
  if (cells.isEmpty) return;
  for (final m in ms) {
    m._splitAt(cells, cell, eps);
  }
}

/// A doorway through something that runs along a building's foot
/// ([_BMesh.addPast]): from [x0] to [x1], from [back] forward.
class _DoorGap {
  const _DoorGap(this.x0, this.x1, this.back)
    : side = DoorSide.front,
      wall = null;

  /// The gap at back or side door [o], whose floor is open [deep] in from
  /// its wall: [x0] to [x1] along that wall's own axis (x or z), [back] and
  /// [wall] on the other.
  factory _DoorGap.at(BuildingDoor o, double deep) {
    final s = o.side;
    final across = s == DoorSide.back;
    final mid = across ? o.x : o.z, wall = across ? o.z : o.x;
    final sign = across ? s.oz : s.ox;
    return _DoorGap._(
      mid - o.width / 2 - past,
      mid + o.width / 2 + past,
      wall - sign * (deep + past),
      s,
      wall,
    );
  }
  const _DoorGap._(this.x0, this.x1, this.back, this.side, this.wall);

  final double x0, x1, back;
  final DoorSide side;

  /// Where the wall it is in stands (null: the front).
  final double? wall;

  /// Which axis runs along its wall and which out of it (0 x, 2 z), and
  /// which way out is.
  int get along => side.oz != 0 ? 0 : 2;
  int get outward => 2 - along;
  int get sign => side.oz + side.ox;

  /// Just under the floor: what runs along the foot stays below it.
  static const floor = -0.01;

  /// How far the gap goes past the opening itself, either side and behind
  /// its door, so no two faces share a plane.
  static const past = 0.02;
}

/// A quad of a surface left open.
final _gap = _BMesh(1);

/// [a] to [b], [t] of the way (ARGB, each channel).
int _mix(int a, int b, double t) {
  var out = 0;
  for (var s = 0; s < 32; s += 8) {
    final x = a >> s & 255, y = b >> s & 255;
    out |= ((x + (y - x) * t).round().clamp(0, 255)) << s;
  }
  return out;
}

/// An opening in a wall: along it from [u0] to [u1], up from [v0] to
/// [v1] (metres from the wall's start and its foot), what fills it, and
/// whether its top is a round arch.
class _Opening {
  const _Opening(
    this.u0,
    this.u1,
    this.v0,
    this.v1,
    this.kind, [
    this.arch,
    this.pair,
  ]);
  final double u0, u1, v0, v1;

  /// A school's back or side pair of doors: whose this 'entry' is.
  final BuildingDoor? pair;

  /// 'window', 'shop' (a big window), 'door', 'glassdoor', 'french',
  /// 'band' (a long window), 'round' (a round window).
  final String kind;
  final bool? arch;
}

/// A rounded rectangle [hw] by [hd] (half sizes) round (0, [cz]), its
/// corners of radius [r] (0: square), in order from its front left
/// (+z the front), each corner in [segs] steps; points that meet are
/// one.
List<(double, double)> _outline(
  double hw,
  double hd,
  double r, {
  double cz = 0,
  int segs = 6,
}) {
  if (r <= 0) {
    return [(-hw, cz + hd), (hw, cz + hd), (hw, cz - hd), (-hw, cz - hd)];
  }
  final pts = <(double, double)>[];
  void add(double x, double z) {
    if (pts.isNotEmpty) {
      final (px, pz) = pts.last;
      if ((px - x).abs() < 1e-6 && (pz - z).abs() < 1e-6) return;
    }
    pts.add((x, z));
  }

  void arc(double cx, double czz, double from) {
    for (var k = 0; k <= segs; k++) {
      final a = from - k / segs * math.pi / 2;
      add(cx + math.cos(a) * r, czz + math.sin(a) * r);
    }
  }

  arc(hw - r, cz + hd - r, math.pi / 2);
  arc(hw - r, cz - hd + r, 0);
  arc(-hw + r, cz - hd + r, -math.pi / 2);
  arc(-hw + r, cz + hd - r, -math.pi);
  final (fx, fz) = pts.first;
  final (lx, lz) = pts.last;
  if ((fx - lx).abs() < 1e-6 && (fz - lz).abs() < 1e-6) pts.removeLast();
  return pts;
}

/// A squarish oval [a] by [b] (half sizes) round (0, [cz]) in [n]
/// points (a superellipse of power [power]).
List<(double, double)> _oval(
  double a,
  double b,
  int n, {
  double cz = 0,
  double power = 5,
}) => [
  for (var k = 0; k < n; k++)
    () {
      final t = k / n * math.pi * 2 + math.pi / 2;
      final c = math.cos(t), s = math.sin(t);
      return (
        a * c.sign * math.pow(c.abs(), 2 / power),
        cz + b * s.sign * math.pow(s.abs(), 2 / power),
      );
    }(),
];

/// [pts] (on a plane of constant z) clipped to the convex shape [shape]
/// (x, y points round it).
List<Vector3> _clipConvex(List<Vector3> pts, List<(double, double)> shape) {
  var out = pts;
  // (Which way round the shape goes.)
  var area = 0.0;
  for (var k = 0; k < shape.length; k++) {
    final (ax, ay) = shape[k];
    final (bx, by) = shape[(k + 1) % shape.length];
    area += ax * by - bx * ay;
  }
  final sgn = area >= 0 ? 1.0 : -1.0;
  for (var k = 0; k < shape.length && out.isNotEmpty; k++) {
    final (ax, ay) = shape[k];
    final (bx, by) = shape[(k + 1) % shape.length];
    double side(Vector3 p) =>
        sgn * ((bx - ax) * (p.y - ay) - (by - ay) * (p.x - ax));
    final next = <Vector3>[];
    for (var i = 0; i < out.length; i++) {
      final p = out[i], q = out[(i + 1) % out.length];
      final sp = side(p), sq = side(q);
      if (sp >= 0) next.add(p);
      if ((sp >= 0) != (sq >= 0)) {
        final t = sp / (sp - sq);
        next.add(p + (q - p) * t);
      }
    }
    out = next;
  }
  return out;
}

/// A building's own material for finish [name] in [colour].
/// A flat roof's parapet's height over the walls' top.
const _parapet = 0.8;

String buildingMaterial(String name, int colour) =>
    'building:${name}_${(colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// [d]'s buildings as parts in [parts] (their finishes added to
/// [finishes], by material).
void _buildingParts(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  if (!d.outdoor) return;
  for (final b in d.buildings) {
    if (!_buildingNearRegion(d, b, only)) continue;
    parts.add(_building(d, b, finishes));
  }
}

/// Building [b] as a part: one piece as it is; a terraced row or a
/// building with wings, a part holding each piece's (each standing on
/// its own ground, a side wing on the main body's floor, a roof wing on
/// its roof), its extras gathering theirs.
RoomPart _building(
  RoomDesign d,
  AreaBuilding b,
  Map<String, RoomFinish> finishes,
) {
  final pieces = buildingPieces(b);
  if (pieces.length == 1 && b.wings.isEmpty && b.units <= 1) {
    return _piece(d, b, finishes, rooms: b.rooms, marks: true).$1;
  }
  final first = pieces.first.body;
  final (mainBase, _) = buildingBase(d, first);
  final kids = <RoomPart>[];
  final doors = <Map<String, Object?>>[];
  final signs = <Object?>[];
  var height = 0.0;
  var (rx0, rz0, rx1, rz1) = buildingRect(d, first);
  for (final pc in pieces) {
    final body = pc.body;
    final (cx, cz) = body.cells;
    // (A piece off the area's grid is left out.)
    if (body.x < 0 || body.z < 0 || body.x + cx > d.width) continue;
    if (body.z + cz > d.depth) continue;
    final double? base = pc.onTop
        ? mainBase + BuildingPlan(first).wallTop + 0.02
        : pc.joined
        ? mainBase
        : null;
    final (part, info) = _piece(
      d,
      body,
      finishes,
      baseAt: base,
      onTop: pc.onTop,
      prefix: pc.prefix,
      rooms: b.rooms,
    );
    kids.add(part);
    doors.addAll((info['doors'] as List).cast());
    if (info['sign'] case final s?) signs.add(s);
    height = math.max(
      height,
      (info['base'] as double) + (info['height'] as double) - mainBase,
    );
    final (x0, z0, x1, z1) = buildingRect(d, body);
    rx0 = math.min(rx0, x0);
    rz0 = math.min(rz0, z0);
    rx1 = math.max(rx1, x1);
    rz1 = math.max(rz1, z1);
  }
  return RoomPart(
    'building_${b.id}',
    children: kids,
    extras: {
      'building': b.toJson(),
      'rect': [round4(rx0), round4(rz0), round4(rx1), round4(rz1)],
      'base': round4(mainBase),
      'height': round4(height),
      'doors': doors,
      if (signs.isNotEmpty) 'sign': signs.first,
      'states': {'lit': b.lit},
      'pieces': [for (final pc in pieces) pc.body.id],
      if (missingDoors(b) case final m when m.isNotEmpty)
        'doorMarks': _doorMarks(m),
    },
  );
}

/// The ground under a piece [b] standing on the land, its ground floor
/// at [base], in its own space: a floor just under its ground floor over
/// its whole footprint, the shape buildingInside gives (the land is cut
/// away there, see terrain_build), and a skirt round it from that floor
/// to the land, so the cut never shows through, even with the building
/// hidden or swapped.
_BMesh _groundSlab(RoomDesign d, AreaBuilding b, double base) {
  final out = _BMesh(1.6);
  final p = BuildingPlan(b);
  const c0 = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double land(double lx, double lz) {
    if (d.terrain == null) return 0;
    final (x, _, z) = buildingToRoom(d, b, 0, lx, 0, lz);
    return soilAtGrid(d, (x + hw) / c0, (z + hd) / c0);
  }

  const y = -0.02;
  final up = Vector3(0, 1, 0);
  // A skirt between the floor and the land along one edge of a shape
  // round ([cx], [cz]): down (or up) to the land just outside it, past
  // where the land is cut away (a terraced neighbour's floor there: the
  // step between them).
  void skirt(double ax, double az, double bx, double bz, double cx, double cz) {
    final ex = bx - ax, ez = bz - az;
    final len = math.sqrt(ex * ex + ez * ez);
    if (len < 1e-4) return;
    var nx = ez / len, nz = -ex / len;
    if (nx * ((ax + bx) / 2 - cx) + nz * ((az + bz) / 2 - cz) < 0) {
      nx = -nx;
      nz = -nz;
    }
    const past = 0.15;
    final ha = land(ax + nx * past, az + nz * past) - base;
    final hb = land(bx + nx * past, bz + nz * past) - base;
    if ((ha - y).abs() < 0.05 && (hb - y).abs() < 0.05) return;
    final pts = [
      Vector3(ax, y, az),
      Vector3(bx, y, bz),
      Vector3(bx, hb, bz),
      Vector3(ax, ha, az),
    ];
    // (Seen from either side: from the land's cut, or from the floor.)
    final side = Vector3(ez / len, 0, -ex / len);
    out.face(pts, side);
    out.face(pts, -side);
  }

  // A flat shape (convex, its corners in order), with its skirt.
  void shape(List<(double, double)> pts) {
    out.face([for (final (x, z) in pts) Vector3(x, y, z)], up);
    var cx = 0.0, cz = 0.0;
    for (final (x, z) in pts) {
      cx += x / pts.length;
      cz += z / pts.length;
    }
    for (var k = 0; k < pts.length; k++) {
      final (ax, az) = pts[k];
      final (bx, bz) = pts[(k + 1) % pts.length];
      skirt(ax, az, bx, bz, cx, cz);
    }
  }

  void rect(double x0, double x1, double z0, double z1) {
    if (x1 - x0 < 1e-3 || z1 - z0 < 1e-3) return;
    shape([(x0, z0), (x0, z1), (x1, z1), (x1, z0)]);
  }

  // An ellipse's outline (from angle [a0] to [a1]), round its curve:
  // its corners a little outside it, so it covers all of it.
  List<(double, double)> arc(
    double cx,
    double cz,
    double rx,
    double rz, [
    double a0 = 0,
    double a1 = 2 * math.pi,
  ]) {
    final n = math.max(12, (math.max(rx, rz) * 3 * (a1 - a0) / math.pi).ceil());
    final k = 1 / math.cos((a1 - a0) / n / 2);
    return [
      for (var i = 0; i < n; i++)
        (
          cx + math.cos(a0 + (a1 - a0) * (i + 0.5) / n) * rx * k,
          cz + math.sin(a0 + (a1 - a0) * (i + 0.5) / n) * rz * k,
        ),
    ];
  }

  if (p.deck) rect(-p.w / 2, p.w / 2, p.front, p.dz / 2);
  // (Under a porch's slab, under a clock tower's foot.)
  if (p.porch) {
    final (a, c) = p.porchSide;
    rect(a, c, p.front, p.entryFront + BuildingPlan.porchDepth);
  }
  if (p.clockTower && !p.deck) {
    final (a, c) = p.tower;
    final z1 = p.front + BuildingPlan.towerOut;
    if (p.porch) {
      final (pa, pc) = p.porchSide;
      rect(a, pa, p.front, z1);
      rect(pc, c, p.front, z1);
    } else {
      rect(a, c, p.front, z1);
    }
  }
  switch (b.form) {
    case BuildingForm.box:
      final x1 = p.stairs ? p.w / 2 - AreaBuilding.stairsWidth : p.w / 2;
      rect(-p.w / 2, x1, -p.dz / 2, p.front);
    case BuildingForm.containers:
      final (x0, x1, z0, z1) = p.body(0);
      rect(x0, x1, z0, z1);
    case BuildingForm.arch:
      final (rx, _) = p.arch;
      rect(-rx, rx, -p.dz / 2, p.dz / 2);
    case BuildingForm.rounded:
      final r = p.corner, hdz = (p.front + p.dz / 2) / 2;
      final ix = p.w / 2 - r, iz = hdz - r, m = p.middle;
      final pts = <(double, double)>[];
      for (final (sx, sz, a) in [
        (1.0, 1.0, 0.0),
        (-1.0, 1.0, math.pi / 2),
        (-1.0, -1.0, math.pi),
        (1.0, -1.0, 3 * math.pi / 2),
      ]) {
        pts.addAll(arc(sx * ix, m + sz * iz, r, r, a, a + math.pi / 2));
      }
      shape(pts);
    case BuildingForm.dome:
    case BuildingForm.halfDome:
    case BuildingForm.cone:
      final (rx, rz, mz, _) = p.dome;
      if (b.form == BuildingForm.halfDome) {
        shape([
          (rx * 1.01, mz),
          ...arc(0, mz, rx, rz, 0, math.pi),
          (-rx * 1.01, mz),
        ]);
      } else {
        shape(arc(0, mz, rx, rz));
      }
    case BuildingForm.tower:
      shape(arc(0, 0, p.towerRadius, p.towerRadius));
    case BuildingForm.walled:
      const t = BuildingPlan.wallThick;
      final x = p.w / 2, z = p.dz / 2;
      rect(-x, x, -z, -z + t);
      rect(-x, x, z - t, z);
      rect(-x, -x + t, -z + t, z - t);
      rect(x - t, x, -z + t, z - t);
      if (b.corners) {
        for (final (cx, cz) in p.towers) {
          shape(arc(cx, cz, p.towerR, p.towerR));
        }
      }
  }
  return out;
}

/// How far ([x], [z]) is inside any piece of [b] standing on the ground
/// (m; below 0: outside them all).
double buildingInsideAny(RoomDesign d, AreaBuilding b, double x, double z) {
  var v = double.negativeInfinity;
  for (final pc in buildingPieces(b)) {
    if (pc.onTop) continue;
    v = math.max(v, buildingInside(d, pc.body, x, z));
  }
  return v;
}

/// How far from a building's footprint (metres) [buildingsNear] still
/// lists it: one left out is more than 2 outside ([buildingInside], which
/// counts slower than metres from a long dome).
const buildingNear = 16.0;

final _buildingGrids = Expando<BoxGrid>();

/// The box round every piece of [b], [r] metres more all round.
GroundBox _buildingBox(RoomDesign d, AreaBuilding b, double r) {
  var x0 = double.infinity, z0 = double.infinity;
  var x1 = -double.infinity, z1 = -double.infinity;
  for (final pc in buildingPieces(b)) {
    final (ax, az, bx, bz) = buildingRect(d, pc.body);
    x0 = math.min(x0, ax);
    z0 = math.min(z0, az);
    x1 = math.max(x1, bx);
    z1 = math.max(z1, bz);
  }
  return (x0 - r, z0 - r, x1 + r, z1 + r);
}

/// Whether [b] can show or shine in [only] (null: always).
bool _buildingNearRegion(RoomDesign d, AreaBuilding b, RoomRegion? only) {
  if (only == null) return true;
  final (x0, z0, x1, z1) = _buildingBox(d, b, regionRound);
  return only.touches(x0, z0, x1, z1);
}

/// [d]'s buildings with a piece standing within [buildingNear] metres of
/// ([x], [z]), in order (and a few further off).
Iterable<AreaBuilding> buildingsNear(RoomDesign d, double x, double z) {
  if (d.buildings.isEmpty) return const [];
  final grid = _buildingGrids[d.land] ??= BoxGrid([
    for (final b in d.buildings)
      // (A half dome's flat back counts as near all along the line it is
      // on. An area up to 100 m keeps that.)
      if (!d.limits.big &&
          buildingPieces(b).any((pc) => pc.body.form == BuildingForm.halfDome))
        endlessBox
      else
        _buildingBox(d, b, buildingNear),
  ]);
  return grid.at(x, z).map((i) => d.buildings[i]);
}

/// A stable number from [s] (its windows' scatter).
int _seedOf(String s) {
  var h = 0x811C9DC5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// Where [b] stands: its ground floor's height (the ground just in
/// front of its middle: the pavement, and a deck's height over it) and
/// the lowest ground under it.
(double, double) buildingBase(RoomDesign d, AreaBuilding b) {
  final floor = buildingFloorBefore(d, b);
  final base = floor - BuildingPlan(b).lift;
  final (x0, z0, x1, z1) = buildingRect(d, b);
  var low = base;
  for (var x = x0; x <= x1 + 1e-6; x += 0.5) {
    for (var z = z0; z <= z1 + 1e-6; z += 0.5) {
      low = math.min(low, groundHeight(d, x, z));
    }
  }
  return (floor, low);
}

/// One piece [b] of a building as a part (`building_<id>`), and its
/// extras: its ground floor at [base] (null: on the ground in front of
/// it), its doors' keys after [prefix], linked by [rooms].
(RoomPart, Map<String, Object?>) _piece(
  RoomDesign d,
  AreaBuilding b,
  Map<String, RoomFinish> finishes, {
  double? baseAt,
  bool marks = false,
  bool onTop = false,
  String prefix = '',
  Map<String, String> rooms = const {},
  List<BuildingPane>? panes,
}) {
  final p = BuildingPlan(b);
  final (ground, groundLow) = buildingBase(d, b);
  final base = baseAt ?? ground;
  // (On a roof: no plinth down to the ground.)
  final low = onTop ? base + 0.1 : math.min(groundLow, base);
  final s = b.storey, w = p.w, dz = p.dz;
  final top = p.wallTop;
  final foot = math.min(0.0, low - base) - 0.15;

  final meshes = <String, _BMesh>{};
  _BMesh mesh(String material, RoomFinish Function() finish) {
    final f = finishes[material] ??= finish();
    return meshes[material] ??= _BMesh(f.metres);
  }

  _BMesh fin(String name, int colour) =>
      mesh(buildingMaterial(name, colour), () => buildingFinish(name, colour));
  var wall = fin(b.wall.tile, b.colour);
  var wallCol = b.colour;
  // (Its ground floor's breakable sections, building_breaks.dart: where
  // facade() left them open, and how many each side got.)
  final breaches = <_Breach>[];
  final bays = <String, int>{};
  // (Smooth plaster: its trim painted as even.)
  final even = b.wall == WallFinish.plaster;
  final trim = fin(even ? 'paint' : 'stucco', b.trim);
  final accent = fin('cast', b.accent);
  final concrete = fin('cast', 0xFF9C9890);
  final glass = fin('glass', 0xFF46566C);
  _BMesh roof() => fin(b.roofFinish.tileOn(b.roof), b.roofColour);
  _BMesh metal() => fin('cast', 0xFF3C3E44);
  _BMesh inside() => fin('cast', 0xFF2A2A30);

  // How far in from the wall the floor is open behind a ground-floor
  // opening of [kind]: its door's set-back, an entry or a service bay all
  // of it; null: not one to go in by.
  double? doorDepth(String kind) => switch (kind) {
    'door' || 'glassdoor' => 0.14,
    'garage' => 0.18,
    'bay' => math.min(6.5, dz - 2.0),
    'entry' => p.entryDepth,
    _ => null,
  };

  _BMesh shutterM() => fin('shutter', 0xFFB8BCC0);
  final lit = meshes[litWindowsMaterial] = _BMesh(
    1,
    tint: true,
    plainUv: _litPlainUv,
  );
  // (An auto shop's service bays, GroundFloor.bays: each bay's door shut,
  // open, and open lit at night, its own parts so a game shows the one it
  // wants; in the order of the bays along the front.)
  final bayDoors = <(_BMesh, _BMesh, _BMesh)>[];
  // (A school entrance's entry, by day and lit; its doors' leaves.)
  final entries = <(String, _BMesh, _BMesh)>[];
  final leaves = <_Leaf>[];
  // (Panes left dark at night: about one in four, the same each time.)
  final darkGlass = _BMesh(glass.metres);
  final lookDay = _BMesh(1, tint: true), lookDark = _BMesh(1, tint: true);
  final lookLit = _BMesh(1, tint: true);
  final seed = _seedOf(b.id);
  var litCount = 0, paneCount = 0, lookCount = -1;
  bool darkPane() {
    final h = _seedOf('$seed:${paneCount++}');
    return h % 4 == 0;
  }

  V(double x, double y, double z) => Vector3(x, y, z);

  // Pane number [paneCount] in one of the window looks (false: this
  // building's, or this window's, is the older painted room), its planks
  // with it: by day in [lookDay] and lit in [lookLit], or always dark in
  // [lookDark].
  // A long window round a curve is several panes of one window: [run]
  // gives where this one starts and ends along it and how long it is,
  // [first] its first (they share a number, a look and a lamp).
  bool lookPane(
    List<Vector3> pts,
    List<Vector3> ns, {
    (double, double, double)? run,
    bool first = true,
  }) {
    if (first) lookCount++;
    final n = lookCount;
    final out = Vector3.zero();
    ns.forEach(out.add);
    out.normalize();
    final mid = Vector3.zero();
    pts.forEach(mid.add);
    mid.scale(1 / pts.length);
    if (first) panes?.add((n: n, at: mid, out: out));
    final ws = b.windows;
    final own = ws.picks[n] ?? const WindowPick();
    if (own.boards) {
      final plank = fin('boards', 0xFF6E5A48);
      final across = V(0, 1, 0).cross(out);
      if (across.length2 > 1e-6) {
        across.normalize();
        var half = 0.0, up = 0.0;
        for (final p in pts) {
          half = math.max(half, (p - mid).dot(across).abs());
          up = math.max(up, (p.y - mid.y).abs());
        }
        final count = math.max(3, (up * 2 / 0.42).round());
        for (var k = 0; k < count; k++) {
          final tilt = (_seedOf('$seed:plank:$n:$k') % 100 / 50 - 1) * 0.06;
          final y = -up + 2 * up * (k + 0.5) / count;
          Vector3 c(double a, double e, double o) =>
              mid +
              across * a +
              V(0, y + e * 0.1 + tilt * a / math.max(half, 0.3), 0) +
              out * o;
          final o = 0.05 + (k % 2) * 0.015;
          plank.faceCut([
            c(-half, -1, o),
            c(half, -1, o),
            c(half, 1, o),
            c(-half, 1, o),
          ], out);
          plank.face([
            c(-half, 1, o),
            c(half, 1, o),
            c(half, 1, 0),
            c(-half, 1, 0),
          ], V(0, 1, 0));
          plank.face([
            c(-half, -1, o),
            c(half, -1, o),
            c(half, -1, 0),
            c(-half, -1, 0),
          ], V(0, -1, 0));
        }
      }
    }
    final look =
        own.look ??
        (ws.looks.isEmpty
            ? null
            : ws.looks[_seedOf('$seed:look:$n') % ws.looks.length]);
    if (look == null) return false;
    final bay = _seedOf('$seed:bay:$n');
    List<(double, double)> uvOf({bool one = false}) =>
        _lookUv(pts, out, look.row, bay, run: run, one: one);
    final uv = uvOf();
    void add(_BMesh m, int colour, [List<(double, double)>? at]) {
      m.colour = colour;
      m.faceN(pts, ns, at ?? uv);
    }

    final cloth = look == WindowLook.curtains || look == WindowLook.blinds;
    final day = cloth ? ws.cloth : 0xFFFFFFFF;
    final on =
        own.lit ??
        (look != WindowLook.glass &&
            _seedOf('$seed:on:$n') % 1000 < ws.share * 1000);
    if (!on) {
      add(lookDark, day);
      return true;
    }
    add(lookDay, day);
    // (A shop's front is one room: every pane of it the same light.)
    final shop = b.ground == GroundFloor.shop && mid.y < s;
    final lamp =
        _litColours[_seedOf('$seed:lamp:${shop ? 'shop' : n}') %
            _litColours.length];
    // (Light through cloth takes the cloth's colour.)
    int ch(int s) =>
        ((lamp >> s & 255) * (0.45 + 0.55 * (day >> s & 255) / 255)).round();
    // (A glow is one light, however long the window.)
    add(
      lookLit,
      0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0),
      look == WindowLook.glow ? uvOf(one: true) : null,
    );
    return true;
  }

  // A pane of glass and its lit twin: the room behind it ([row] of the
  // lit windows' picture: a shop, a room, an office floor).
  void pane(List<Vector3> pts, Vector3 n, {int row = litRowRooms}) {
    if (lookPane(pts, [for (final _ in pts) n])) return;
    if (darkPane()) {
      darkGlass.face(pts, n);
      return;
    }
    glass.face(pts, n);
    lit.colour = _litColours[litCount++ % _litColours.length];
    lit.face(pts, n, uv: _litUv(pts, n, row, _seedOf('$seed:room:$litCount')));
  }

  // A surface through rows of points (each row the same count, the same
  // way round; [closed]: each row's end joins its start), its corners'
  // normals smooth from their neighbours ([flat]: each quad's own),
  // turned away from [centre] ([inward]: toward it). [pick] gives each
  // quad's finish (null: a window, glass and its lit twin; _gap: none);
  // [uv] each corner's picture place in metres (j up to the row's
  // count on a closed surface, so pictures don't wrap back).
  void grid(
    List<List<Vector3>> rows, {
    required bool closed,
    required Vector3 centre,
    required _BMesh? Function(int i, int j) pick,
    required (double, double) Function(int i, int j) uv,
    bool inward = false,
    bool flat = false,
  }) {
    final n = rows.length, m = rows.first.length;
    Vector3 turned(Vector3 nn, Vector3 at) {
      if (nn.length2 < 1e-14) nn = at - centre;
      if (nn.length2 < 1e-14) nn = V(0, 1, 0);
      nn.normalize();
      if (nn.dot(at - centre) < 0) nn.negate();
      if (inward) nn.negate();
      return nn;
    }

    Vector3 normal(int i, int j) {
      final r = rows[i];
      final jn = closed ? (j + 1) % m : math.min(j + 1, m - 1);
      final jp = closed ? (j - 1 + m) % m : math.max(j - 1, 0);
      final tj = r[jn] - r[jp];
      final ti = rows[math.min(i + 1, n - 1)][j] - rows[math.max(i - 1, 0)][j];
      return turned(tj.cross(ti), r[j]);
    }

    for (var i = 0; i + 1 < n; i++) {
      final cols = closed ? m : m - 1;
      // (The window looks: which panes of this row join into one window,
      // each pane's start and end along it, as its viewer sees it.)
      final runs = <int, ((double, double, double), bool)>{};
      final row = b.windows.isPlain
          ? null
          : [for (var j = 0; j < cols; j++) pick(i, j)];
      // (From the first wall after a window: one across a round wall's
      // seam stays one.)
      var start = 0;
      if (row != null) {
        double wide(int j) => (rows[i][(j + 1) % m] - rows[i][j]).length;
        if (closed) {
          start = math.max(0, row.indexWhere((m) => m != null));
        }
        var list = <int>[];
        void close() {
          if (list.isEmpty) return;
          final len = list.fold(0.0, (a, j) => a + wide(j));
          final j0 = list.first;
          final ahead = rows[i][(j0 + 1) % m] - rows[i][j0];
          final right =
              V(0, 1, 0).cross(rows[i][j0] - centre).dot(ahead) >= 0 != inward;
          var at = 0.0;
          for (final j in list) {
            final e = at + wide(j);
            runs[j] = (
              right ? (at, e, len) : (len - e, len - at, len),
              j == j0,
            );
            at = e;
          }
          list = [];
        }

        for (var k = 0; k < cols; k++) {
          final j = (start + k) % cols;
          if (row[j] == null) {
            list.add(j);
          } else {
            close();
          }
        }
        close();
      }
      for (var c = 0; c < cols; c++) {
        final j = (start + c) % cols;
        final mm = row == null ? pick(i, j) : row[j];
        if (identical(mm, _gap)) continue;
        final j2 = (j + 1) % m;
        final pts = [rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]];
        final List<Vector3> ns;
        if (flat) {
          final mid = (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25;
          var q = (pts[2] - pts[0]).cross(pts[3] - pts[1]);
          if (q.length2 < 1e-14) q = (pts[1] - pts[0]).cross(pts[3] - pts[0]);
          final nn = turned(q, mid);
          ns = [nn, nn, nn, nn];
        } else {
          ns = [
            normal(i, j),
            normal(i, j2),
            normal(i + 1, j2),
            normal(i + 1, j),
          ];
        }
        final uvs = [uv(i, j), uv(i, j + 1), uv(i + 1, j + 1), uv(i + 1, j)];
        if (mm == null &&
            row != null &&
            lookPane(pts, ns, run: runs[j]!.$1, first: runs[j]!.$2)) {
          continue;
        } else if (mm == null && darkPane()) {
          darkGlass.faceN(pts, ns, uvs);
        } else if (mm == null) {
          glass.faceN(pts, ns, uvs);
          lit.colour = _litColours[litCount++ % _litColours.length];
          // (Each pane round a curved front its own room.)
          final nn = (ns[0] + ns[1] + ns[2] + ns[3])..normalize();
          lit.faceN(
            pts,
            ns,
            _litUv(pts, nn, litRowRooms, _seedOf('$seed:room:$litCount')),
          );
        } else {
          mm.faceN(pts, ns, uvs);
        }
      }
    }
  }

  // Rows round an upright axis at ([cx], [cz]): each row a height and a
  // scale of the ellipse [rx] by [rz], [segs] steps round ([half]: the
  // front half only, from +x round to -x).
  void lathe(
    double cx,
    double cz,
    double rx,
    double rz,
    List<(double, double)> rows,
    int segs, {
    required Vector3 centre,
    required _BMesh? Function(int i, int j) pick,
    bool half = false,
    bool inward = false,
    bool flat = false,
  }) {
    final turn = half ? math.pi : math.pi * 2;
    final cols = half ? segs + 1 : segs;
    grid(
      [
        for (final (y, k) in rows)
          [
            for (var j = 0; j < cols; j++)
              V(
                cx + math.cos(j / segs * turn) * rx * k,
                y,
                cz + math.sin(j / segs * turn) * rz * k,
              ),
          ],
      ],
      closed: !half,
      centre: centre,
      pick: pick,
      inward: inward,
      flat: flat,
      uv: (i, j) => (j / segs * turn * (rx + rz) / 2, -rows[i].$1),
    );
  }

  // Rows of outline [pts] at heights [ys].
  List<List<Vector3>> ringRows(List<(double, double)> pts, List<double> ys) => [
    for (final y in ys) [for (final (x, z) in pts) V(x, y, z)],
  ];

  // How far round outline [pts] each point is (and the whole way round).
  List<double> ringLengths(List<(double, double)> pts) {
    final out = [0.0];
    for (var k = 0; k < pts.length; k++) {
      final (ax, az) = pts[k];
      final (bx, bz) = pts[(k + 1) % pts.length];
      out.add(
        out.last + math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2)),
      );
    }
    return out;
  }

  // A wall round outline [pts] from [ys]' first to its last height.
  void ringWall(
    List<(double, double)> pts,
    List<double> ys,
    _BMesh? Function(int i, int j) pick, {
    double cz = 0,
    bool inward = false,
  }) {
    final along = ringLengths(pts);
    grid(
      ringRows(pts, ys),
      closed: true,
      centre: V(0, (ys.first + ys.last) / 2, cz),
      pick: pick,
      inward: inward,
      uv: (i, j) => (along[j], -ys[i]),
    );
  }

  // A flat ring between outlines [a] and [b] (the same count) at [y],
  // facing up ([up]) or down.
  void ringFlat(
    List<(double, double)> a,
    List<(double, double)> b,
    double y,
    _BMesh m, {
    bool up = true,
    double cz = 0,
  }) {
    final rows = [
      ringRows(a, [y]).first,
      ringRows(b, [y]).first,
    ];
    grid(
      rows,
      closed: true,
      centre: V(0, y + (up ? -50 : 50), cz),
      flat: true,
      pick: (_, _) => m,
      uv: (i, j) {
        final q = rows[i][j % a.length];
        return (q.x, q.z);
      },
    );
  }

  // One flat wall: from [o] along [u] (unit, level) facing [n], [len]
  // long, from [v0] up to [v1], cut round [openings]; [clip] trims its
  // pieces (an arch hut's front to its arch).
  void facade(
    Vector3 o,
    Vector3 u,
    Vector3 n,
    double len,
    double v0,
    double v1,
    List<_Opening> openings, {
    List<Vector3> Function(List<Vector3>)? clip,
    String? breakSide,
    double room = 0,
  }) {
    // (A ground floor wall that breaks: its plain stretches a car fits
    // through, clear of its openings and its corners, each a bay left
    // open for its section; its shop windows' panes too, below.)
    final breaks = breakSide != null && clip == null;
    if (breaks) {
      bays[breakSide] ??= 0;
      const va = 0.25;
      final vb = v1 - 0.35;
      final blocked = [
        (-1.0, 0.25),
        (len - 0.25, len + 1.0),
        // (Clear of a window's sill (0.06 out), a door's frame.)
        for (final q in openings)
          q.kind == 'window' || q.kind == 'band' || q.kind == 'class'
              ? (q.u0 - 0.12, q.u1 + 0.12)
              : (q.u0 - 0.2, q.u1 + 0.2),
      ]..sort((x, y) => x.$1.compareTo(y.$1));
      var from = 0.25;
      final spans = <(double, double)>[];
      for (final (a, c) in blocked) {
        if (a > from) spans.add((from, a));
        from = math.max(from, c);
      }
      final added = <_Opening>[];
      if (vb - va >= 2.0) {
        for (final (a, c) in spans) {
          // (Wide enough for a car-sized hole: a kei car is 1.5 m.)
          if (c - a < 2.0) continue;
          final k = ((c - a) / 4.2).ceil();
          for (var i = 0; i < k; i++) {
            final ua = a + (c - a) * i / k, ub = a + (c - a) * (i + 1) / k;
            added.add(_Opening(ua, ub, va, vb, 'breach'));
            breaches.add(
              _Breach(
                o,
                u,
                n,
                ua,
                ub,
                va,
                vb,
                tile: b.wall.tile,
                colour: wallCol,
                side: breakSide,
                room: room,
              ),
            );
            bays[breakSide] = bays[breakSide]! + 1;
          }
        }
      }
      openings = [...openings, ...added];
    }
    Vector3 at(double a, double v, [double depth = 0]) =>
        o + u * a + V(0, v, 0) - n * depth;
    void piece(List<Vector3> pts) {
      final q = clip == null ? pts : clip(pts);
      if (q.length >= 3) wall.face(q, n);
    }

    // (Smooth plaster's faint marks: under each window sill, and along the
    // wall's foot over its plinth. Pieces of the wall itself, in a picture
    // that ends in the wall's own colour.)
    const wearDeep = 0.5, wearFoot = 0.25;
    final worn = even && clip == null;
    final footWorn = v0 < 0 && v1 > wearFoot + wearDeep;
    bool sill(_Opening q) =>
        q.kind == 'window' || q.kind == 'band' || q.kind == 'class';
    final wear = worn ? fin('plasterWear', wallCol) : null;
    bool wornPiece(double ua, double ub, double va, double vb) {
      if (wear == null) return false;
      final um = (ua + ub) / 2, vm = (va + vb) / 2;
      double? from;
      var down = true;
      for (final q in openings) {
        if (!sill(q) || um < q.u0 || um > q.u1) continue;
        if (vm < q.v0 && vm > q.v0 - wearDeep) from = q.v0;
      }
      if (from == null &&
          footWorn &&
          vm > wearFoot &&
          vm < wearFoot + wearDeep) {
        from = wearFoot;
        down = false;
      }
      if (from == null) return false;
      // (Down the picture from its marked edge, short of its ends.)
      double t(double v) =>
          (0.02 + 0.96 * (down ? from! - v : v - from!) / wearDeep).clamp(
            0.02,
            0.98,
          );
      wear.face(
        [at(ua, va), at(ub, va), at(ub, vb), at(ua, vb)],
        n,
        uv: [
          (ua / 2, t(va)),
          (ub / 2, t(va)),
          (ub / 2, t(vb)),
          (ua / 2, t(vb)),
        ],
      );
      return true;
    }

    final us = {
      0.0,
      len,
      for (final q in openings) ...[q.u0, q.u1],
    }.toList()..sort();
    final vs = {
      v0,
      v1,
      for (final q in openings) ...[q.v0, q.v1],
      if (worn) ...[
        for (final q in openings)
          if (sill(q) && q.v0 - wearDeep > v0) q.v0 - wearDeep,
        if (footWorn) ...[wearFoot, wearFoot + wearDeep],
      ],
    }.toList()..sort();
    bool open(double a, double v) =>
        openings.any((q) => a > q.u0 && a < q.u1 && v > q.v0 && v < q.v1);
    for (var j = 0; j + 1 < vs.length; j++) {
      final va = vs[j], vb = vs[j + 1];
      if (vb - va < 1e-6) continue;
      // (The wall along this band, cut at every opening's sides, not
      // merged into runs: each piece meets those above and below it
      // corner to corner, so no seam opens between them, and small
      // pieces keep the PS1 look's texture warp small.)
      for (var k = 0; k + 1 < us.length; k++) {
        final ua = us[k], ub = us[k + 1];
        if (ub - ua < 1e-6 || open((ua + ub) / 2, (va + vb) / 2)) continue;
        if (wornPiece(ua, ub, va, vb)) continue;
        piece([at(ua, va), at(ub, va), at(ub, vb), at(ua, vb)]);
      }
    }
    // The room behind an opening a car or a person goes in by: a service
    // bay's, or a school entrance's ([entry]).
    (_BMesh, _BMesh) bayRoom(_Opening q, double dd, {double? entryDeep}) {
      final entry = entryDeep != null;
      // (Open: the bay itself, a room a car drives into: its back
      // wall, sides, ceiling and floor. By day dark; at night in its
      // lamps' light: a concrete floor with its joints, walls painted
      // pale over a darker dado, a light tube down the ceiling, all
      // brightest under it and dimmer to the corners.)
      final colour = entry ? _entryColour : 0xFF2A2A30;
      final inF = finishes[buildingMaterial('cast', colour)] ??= buildingFinish(
        'cast',
        colour,
      );
      final dark = _BMesh(inF.metres);
      final glowIn = _BMesh(1, tint: true);
      final deep = entryDeep ?? math.min(6.5, dz - 2.0);
      final uc = (q.u0 + q.u1) / 2, vTop = q.v1;
      // (How lit a spot (bay space: across, up, in) is.)
      double light(double a, double v, double dep) {
        final da = (a - uc) / (q.u1 - q.u0);
        final dv = (vTop - v) / vTop;
        final dd2 = (dep - deep * 0.45) / deep;
        return (1.0 - 0.55 * (da * da * 2 + dv * dv * 0.6 + dd2 * dd2)).clamp(
          0.38,
          1.0,
        );
      }

      int shade(int c, double k) {
        int ch(int sh, int warm) =>
            ((c >> sh & 255) * k * warm / 255).round().clamp(0, 255);
        return 0xFF000000 | ch(16, 255) << 16 | ch(8, 240) << 8 | ch(0, 214);
      }

      // (A surface across the bay from [p0] along [ea] (metres [la])
      // and [eb] ([lb]), in pieces of about half a metre; [col] the
      // colour at a piece's place before the light.)
      void surface(
        double Function(double i, double j) ua,
        double Function(double i, double j) va,
        double Function(double i, double j) da,
        double la,
        double lb,
        Vector3 nn,
        int Function(double a, double v, double dep) col,
      ) {
        final ni = math.max(1, (la / 0.5).ceil());
        final nj = math.max(1, (lb / 0.5).ceil());
        Vector3 pt(double i, double j) => at(ua(i, j), va(i, j), da(i, j));
        dark.faceCut([pt(0, 0), pt(1, 0), pt(1, 1), pt(0, 1)], nn);
        for (var i = 0; i < ni; i++) {
          for (var j = 0; j < nj; j++) {
            final i0 = i / ni, i1 = (i + 1) / ni;
            final j0 = j / nj, j1 = (j + 1) / nj;
            final im = (i0 + i1) / 2, jm = (j0 + j1) / 2;
            final ca = ua(im, jm), cv = va(im, jm), cd = da(im, jm);
            glowIn.colour = shade(col(ca, cv, cd), light(ca, cv, cd));
            glowIn.face([pt(i0, j0), pt(i1, j0), pt(i1, j1), pt(i0, j1)], nn);
          }
        }
      }

      final grain = _seedOf('${b.id}:bay:${q.u0.toStringAsFixed(2)}');
      int speck(double a, double c) {
        final h = _seedOf('$grain:${(a * 2).floor()}:${(c * 2).floor()}');
        return h % 9 - 4;
      }

      int grey(int base, int dv) {
        int ch(int sh) => ((base >> sh & 255) + dv).clamp(0, 255);
        return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
      }

      // (Walls: pale paint over a blue-grey dado to 1.1 m.)
      int wallAt(double a, double v, double dep) =>
          v < 1.1 ? grey(0xFF6E7C8A, speck(a + dep, v)) : 0xFFDCD6CA;
      final w0 = q.u1 - q.u0, h0 = q.v1 - q.v0, d0 = deep - dd;
      // The back wall.
      surface(
        (i, j) => q.u0 + w0 * i,
        (i, j) => q.v0 + h0 * j,
        (i, j) => deep,
        w0,
        h0,
        n,
        wallAt,
      );
      // The sides.
      surface(
        (i, j) => q.u0,
        (i, j) => q.v0 + h0 * j,
        (i, j) => dd + d0 * i,
        d0,
        h0,
        u,
        wallAt,
      );
      surface(
        (i, j) => q.u1,
        (i, j) => q.v0 + h0 * j,
        (i, j) => deep - d0 * i,
        d0,
        h0,
        -u,
        wallAt,
      );
      // The ceiling, its light tube down the middle.
      surface(
        (i, j) => q.u0 + w0 * j,
        (i, j) => q.v1,
        (i, j) => dd + d0 * i,
        d0,
        w0,
        V(0, -1, 0),
        (a, v, dep) =>
            (a - uc).abs() < 0.26 && dep > dd + 0.5 ? 0xFFFFFFFF : 0xFFC8C4BC,
      );
      // The floor: concrete, its joints every 2 m, an oil mark.
      surface(
        (i, j) => q.u0 + w0 * j,
        (i, j) => q.v0 + 0.01,
        (i, j) => deep - d0 * i,
        d0,
        w0,
        V(0, 1, 0),
        (a, v, dep) {
          if ((dep % 2.0) < 0.25 && dep > dd + 0.3) {
            return 0xFF6E6A64;
          }
          final oil =
              !entry && (a - uc).abs() < 0.5 && (dep - deep * 0.5).abs() < 0.5;
          return grey(oil ? 0xFF5E5A56 : 0xFFA29E96, speck(a, dep) * 2);
        },
      );
      return (dark, glowIn);
    }

    for (final q in openings) {
      if (q.kind == 'breach' || q.kind == 'gap') continue;
      final shop =
          q.kind == 'shop' ||
          q.kind == 'garage' ||
          q.kind == 'stall' ||
          q.kind == 'bay';
      final round = q.kind == 'round';
      final arched = q.arch == true && !round;
      final dd = q.kind == 'curtain'
          ? 0.06
          : q.kind == 'stall'
          ? 0.9
          : shop
          ? 0.18
          : q.kind == 'entry'
          ? 0.24
          : 0.14;
      // (Reveals: top, sill, sides; round the curve of a round or an
      // arched one, so nothing is left open between the hole and what is
      // set back in it.)
      final side = shop ? accent : wall;
      final rad0 = (q.u1 - q.u0) / 2, uc0 = (q.u0 + q.u1) / 2;
      final vc0 = round ? (q.v0 + q.v1) / 2 : q.v1 - rad0;
      if (round || arched) {
        final steps = round ? 16 : 8, turn = round ? math.pi * 2 : math.pi;
        for (var k = 0; k < steps; k++) {
          final a = k / steps * turn, c = (k + 1) / steps * turn;
          Vector3 p(double t, double depth) =>
              at(uc0 + math.cos(t) * rad0, vc0 + math.sin(t) * rad0, depth);
          final mid = (a + c) / 2;
          side.face([
            p(a, 0),
            p(c, 0),
            p(c, dd),
            p(a, dd),
          ], u * -math.cos(mid) + V(0, -math.sin(mid), 0));
        }
      }
      if (!round) {
        if (!arched) {
          side.face([
            at(q.u0, q.v1),
            at(q.u1, q.v1),
            at(q.u1, q.v1, dd),
            at(q.u0, q.v1, dd),
          ], V(0, -1, 0));
        }
        // (A door's sill is walked on: concrete; an entrance's, its porch's.)
        (q.kind == 'entry'
                ? fin('cast', 0xFFC4BEB2)
                : q.v0 == 0 && doorDepth(q.kind) != null
                ? concrete
                : side)
            .face([
              at(q.u0, q.v0),
              at(q.u1, q.v0),
              at(q.u1, q.v0, dd),
              at(q.u0, q.v0, dd),
            ], V(0, 1, 0));
        final top = arched ? vc0 : q.v1;
        side.face([
          at(q.u0, q.v0),
          at(q.u0, top),
          at(q.u0, top, dd),
          at(q.u0, q.v0, dd),
        ], u);
        side.face([
          at(q.u1, q.v0),
          at(q.u1, top),
          at(q.u1, top, dd),
          at(q.u1, q.v0, dd),
        ], -u);
      }
      // Its shape: square, a round window, or an arch over a square.
      final rad = (q.u1 - q.u0) / 2, uc = (q.u0 + q.u1) / 2;
      final vc = round ? (q.v0 + q.v1) / 2 : q.v1 - rad;
      final List<(double, double)> shape;
      if (round) {
        shape = [
          for (var k = 0; k < 16; k++)
            (
              uc + math.cos(k / 16 * math.pi * 2) * rad,
              vc + math.sin(k / 16 * math.pi * 2) * rad,
            ),
        ];
      } else if (arched) {
        shape = [
          (q.u0, q.v0),
          (q.u1, q.v0),
          for (var k = 0; k <= 8; k++)
            (
              uc + math.cos(k / 8 * math.pi) * rad,
              vc + math.sin(k / 8 * math.pi) * rad,
            ),
        ];
      } else {
        shape = [(q.u0, q.v0), (q.u1, q.v0), (q.u1, q.v1), (q.u0, q.v1)];
      }
      // (The wall filling the corners round a round top, and its frame.)
      if (round || arched) {
        final corners = [
          (q.u1, q.v1, 0.0),
          (q.u0, q.v1, math.pi / 2),
          if (round) ...[(q.u0, q.v0, math.pi), (q.u1, q.v0, math.pi * 1.5)],
        ];
        for (final (cu, cv, a0) in corners) {
          piece([
            at(cu, cv),
            for (var k = 0; k <= 4; k++)
              at(
                uc + math.cos(a0 + k / 4 * math.pi / 2) * rad,
                vc + math.sin(a0 + k / 4 * math.pi / 2) * rad,
              ),
          ]);
        }
        final steps = round ? 16 : 8, turn = round ? math.pi * 2 : math.pi;
        for (var k = 0; k < steps; k++) {
          final a = k / steps * turn, c = (k + 1) / steps * turn;
          Vector3 rim(double t, double r) =>
              at(uc + math.cos(t) * r, vc + math.sin(t) * r, -0.025);
          trim.face([
            rim(a, rad),
            rim(c, rad),
            rim(c, rad + 0.1),
            rim(a, rad + 0.1),
          ], n);
        }
      }
      final fill = [for (final (a, v) in shape) at(a, v, dd)];
      switch (q.kind) {
        case 'garage':
          // (A roll-up door: shut, its slats; up, the dark garage.)
          if (b.shutter == ShutterState.open) {
            inside().face(fill, n);
            shutterM().box(q.u0, q.v1 - 0.3, 0, q.u1, q.v1, 0.01, under: true);
          } else {
            shutterM().face(fill, n);
            for (var v = q.v0 + 0.3; v < q.v1 - 0.1; v += 0.3) {
              trim.face([
                at(q.u0 + 0.02, v - 0.015, dd - 0.01),
                at(q.u1 - 0.02, v - 0.015, dd - 0.01),
                at(q.u1 - 0.02, v + 0.015, dd - 0.01),
                at(q.u0 + 0.02, v + 0.015, dd - 0.01),
              ], n);
            }
          }
        case 'bay':
          // (A service bay's roll-up door, both ways: shut, its slats;
          // up, the dark bay, and lit inside at night.)
          final shutF = finishes[buildingMaterial('shutter', 0xFFB8BCC0)] ??=
              buildingFinish('shutter', 0xFFB8BCC0);
          final shut = _BMesh(shutF.metres)..faceCut(fill, n);
          for (var v = q.v0 + 0.3; v < q.v1 - 0.1; v += 0.3) {
            // (A rib across: its face and its top and bottom.)
            final a0 = q.u0 + 0.02, a1 = q.u1 - 0.02;
            const r = 0.02;
            shut.face([
              at(a0, v - r, dd - r),
              at(a1, v - r, dd - r),
              at(a1, v + r, dd - r),
              at(a0, v + r, dd - r),
            ], n);
            shut.face([
              at(a0, v + r, dd - r),
              at(a1, v + r, dd - r),
              at(a1, v + r, dd),
              at(a0, v + r, dd),
            ], V(0, 1, 0));
            shut.face([
              at(a0, v - r, dd),
              at(a1, v - r, dd),
              at(a1, v - r, dd - r),
              at(a0, v - r, dd - r),
            ], V(0, -1, 0));
          }
          final (dark, glowIn) = bayRoom(q, dd);
          bayDoors.add((shut, dark, glowIn));
        case 'entry' when q.pair != null:
          // (A school's back or side doors: one pair, its own entry.)
          final o2 = q.pair!;
          final (day, night) = bayRoom(q, dd, entryDeep: o2.depth);
          entries.add(('${o2.key}_entry', day, night));
          for (final left in [true, false]) {
            const half = BuildingPlan.pairWidth / 2;
            leaves.add(
              _Leaf(
                o2.key,
                left: left,
                hinge: at(left ? q.u0 : q.u1, 0, 0.1),
                width: half - 0.012,
                height: q.v1 - q.v0 - 0.02,
                yaw: o2.side.yaw,
              ),
            );
          }
        case 'entry':
          // (A school entrance: the entry behind it, a post between each
          // two pairs of doors, each pair's leaves hung just inside.)
          final (day, night) = bayRoom(q, dd, entryDeep: p.entryDepth);
          entries.add(('entry', day, night));
          final pairs = p.entryPairs;
          final h = q.v1 - q.v0;
          const half = BuildingPlan.pairWidth / 2;
          const post = BuildingPlan.pairPost / 2;
          final mids = [for (final (_, x) in pairs) x]..sort();
          for (final m in mids.skip(1)) {
            final x = m - half - post;
            accent.box(x - post, 0, o.z - 0.2, x + post, q.v1, o.z - 0.02);
          }
          for (final (key, x) in pairs) {
            for (final left in [true, false]) {
              leaves.add(
                _Leaf(
                  key,
                  left: left,
                  hinge: V(x + (left ? -half : half), 0, o.z - 0.1),
                  width: half - 0.012,
                  height: h - 0.02,
                ),
              );
            }
          }
        case 'stall':
          // (Open over its counter: the dark stall; shut, its shutter.)
          (b.shutter == ShutterState.closed ? shutterM() : inside()).face(
            fill,
            n,
          );
        case 'door':
          accent.face(fill, n);
          // (A handle.)
          final hx = q.u1 - 0.12;
          final h0 = at(hx - 0.03, 1.0, dd - 0.05),
              h1 = at(hx + 0.03, 1.12, dd - 0.05);
          trim.face([h0, V(h1.x, h0.y, h1.z), h1, V(h0.x, h1.y, h0.z)], n);
        default:
          if (breaks && q.kind == 'shop') {
            // (A shop window that breaks: its pane is its section's.)
            breaches.add(
              _Breach(
                o,
                u,
                n,
                q.u0,
                q.u1,
                q.v0,
                q.v1,
                tile: 'glass',
                colour: 0xFF46566C,
                side: breakSide,
                room: room,
                glass: true,
                dd: dd,
              ),
            );
            bays[breakSide] = bays[breakSide]! + 1;
          } else {
            pane(
              fill,
              n,
              row: q.kind == 'shop' || q.kind == 'glassdoor'
                  ? litRowShop
                  : q.kind == 'band' || q.kind == 'curtain' || q.kind == 'class'
                  ? litRowOffice
                  : litRowRooms,
            );
          }
          // (Mullions: frame bars down wide panes, every 1.5 m along a
          // band window, and across tall square windows.)
          if (!round) {
            final bar = shop || q.kind == 'glassdoor' ? accent : trim;
            final count = q.kind == 'band'
                ? ((q.u1 - q.u0) / 1.5).round()
                : q.kind == 'class'
                ? math.max(2, ((q.u1 - q.u0) / 0.8).round())
                : (q.u1 - q.u0 > 1.1 ? 2 : 1);
            for (var k = 1; k < count; k++) {
              final mu = q.u0 + (q.u1 - q.u0) * k / count;
              bar.face([
                at(mu - 0.03, q.v0, dd - 0.02),
                at(mu + 0.03, q.v0, dd - 0.02),
                at(mu + 0.03, q.v1, dd - 0.02),
                at(mu - 0.03, q.v1, dd - 0.02),
              ], n);
            }
          }
          if ((q.kind == 'window' && !arched || q.kind == 'class') &&
              q.v1 - q.v0 > 1.0) {
            final mv = q.v0 + (q.v1 - q.v0) * 0.62;
            trim.face([
              at(q.u0, mv - 0.03, dd - 0.02),
              at(q.u1, mv - 0.03, dd - 0.02),
              at(q.u1, mv + 0.03, dd - 0.02),
              at(q.u0, mv + 0.03, dd - 0.02),
            ], n);
          }
      }
      // (A sill under windows.)
      if (q.kind == 'window' || q.kind == 'band' || q.kind == 'class') {
        final a0 = q.u0 - 0.06, a1 = q.u1 + 0.06;
        final v0 = q.v0 - 0.06, v1 = q.v0;
        const out = -0.07, back = 0.02;
        trim.face([
          at(a0, v1, back),
          at(a1, v1, back),
          at(a1, v1, out),
          at(a0, v1, out),
        ], V(0, 1, 0));
        trim.face([
          at(a0, v0, back),
          at(a1, v0, back),
          at(a1, v0, out),
          at(a0, v0, out),
        ], V(0, -1, 0));
        trim.face([
          at(a0, v0, out),
          at(a1, v0, out),
          at(a1, v1, out),
          at(a0, v1, out),
        ], n);
        trim.face([
          at(a0, v0, back),
          at(a0, v1, back),
          at(a0, v1, out),
          at(a0, v0, out),
        ], -u);
        trim.face([
          at(a1, v0, back),
          at(a1, v1, back),
          at(a1, v1, out),
          at(a1, v0, out),
        ], u);
      }
    }
  }

  // Windows spaced along a wall [len] long, on a floor from [v0].
  List<_Opening> windows(double len, double v0, {double every = 3.2}) {
    final n = (len / every).floor();
    if (n < 1) return const [];
    final step = len / n;
    return [
      for (var k = 0; k < n; k++)
        _Opening(
          step * (k + 0.5) - 0.6,
          step * (k + 0.5) + 0.6,
          v0 + 0.9,
          v0 + 2.2,
          'window',
          b.arches,
        ),
    ];
  }

  // Classroom windows along a wall from [a] to [c], on a floor from [v0]:
  // wide, a pier between each two.
  List<_Opening> classrooms(double a, double c, [double v0 = 0]) {
    final n = ((c - a) / 3.1).floor();
    if (n < 1) return const [];
    final step = (c - a) / n;
    return [
      for (var k = 0; k < n; k++)
        _Opening(
          a + step * k + 0.3,
          a + step * (k + 1) - 0.3,
          v0 + 0.9,
          v0 + math.min(2.9, s - 0.45),
          'class',
        ),
    ];
  }

  // An arched porch round a door at x 0 whose front is at [zf], running
  // back to [zb] (into the building), the door [doorW] wide ([glassy]:
  // a glass door).
  // ([side]: turned to face out of that side, round ([cx], [cz]).)
  void porch(
    double zf,
    double zb,
    double doorW,
    bool glassy, {
    DoorSide side = DoorSide.front,
    double cx = 0,
    double cz = 0,
  }) {
    Vector3 dir(double a, double y, double o) {
      final (x, z) = side.place(a, o);
      return Vector3(x, y, z);
    }

    Vector3 V(double a, double y, double o) {
      final (x, z) = side.place(a, o);
      return Vector3(cx + x, y, cz + z);
    }

    final a = doorW / 2 + 0.35, di = doorW / 2;
    const doorH = 2.3;
    final hs = doorH - di;
    List<(double, double)> arch(double r, double y0) => [
      (r, y0),
      for (var k = 0; k <= 8; k++)
        (math.cos(k / 8 * math.pi) * r, hs + math.sin(k / 8 * math.pi) * r),
      (-r, y0),
    ];
    final outer = arch(a, foot), inner = arch(di, 0);
    for (var k = 0; k + 1 < outer.length; k++) {
      final (ox0, oy0) = outer[k];
      final (ox1, oy1) = outer[k + 1];
      final (ix0, iy0) = inner[k];
      final (ix1, iy1) = inner[k + 1];
      // (Its front, round the door.)
      trim.face([
        V(ox0, oy0, zf),
        V(ox1, oy1, zf),
        V(ix1, iy1, zf),
        V(ix0, iy0, zf),
      ], dir(0, 0, 1));
      // (Its outside, back into the building.)
      final out = dir(oy1 - oy0, -(ox1 - ox0), 0);
      if (out.dot(dir((ox0 + ox1) / 2, (oy0 + oy1) / 2 - hs, 0)) < 0) {
        out.negate();
      }
      out.normalize();
      trim.face([
        V(ox0, oy0, zf),
        V(ox1, oy1, zf),
        V(ox1, oy1, zb),
        V(ox0, oy0, zb),
      ], out);
      // (The reveal in to the door.)
      trim.face([
        V(ix0, iy0, zf),
        V(ix1, iy1, zf),
        V(ix1, iy1, zf - 0.25),
        V(ix0, iy0, zf - 0.25),
      ], -out);
    }
    final door = [for (final (x, y) in inner) V(x, y, zf - 0.25)];
    if (glassy) {
      pane(door, dir(0, 0, 1), row: litRowShop);
      accent.face([
        V(-0.03, 0, zf - 0.23),
        V(0.03, 0, zf - 0.23),
        V(0.03, doorH, zf - 0.23),
        V(-0.03, doorH, zf - 0.23),
      ], dir(0, 0, 1));
    } else {
      accent.face(door, dir(0, 0, 1));
      trim.face([
        V(di - 0.18, 1.0, zf - 0.2),
        V(di - 0.12, 1.0, zf - 0.2),
        V(di - 0.12, 1.12, zf - 0.2),
        V(di - 0.18, 1.12, zf - 0.2),
      ], dir(0, 0, 1));
    }
    // (A step at the door; a back or side one's is its own part.)
    if (side != DoorSide.front) return;
    concrete.box(-a, foot, zf - 0.1, a, 0.0, zf + 0.35);
  }

  // An antenna standing at ([x], [y], [z]): a mast, a cross bar and a
  // ball at its tip.
  double antenna(double x, double y, double z) {
    concrete.box(x - 0.04, y - 0.3, z - 0.04, x + 0.04, y + 1.8, z + 0.04);
    concrete.box(x - 0.35, y + 1.3, z - 0.03, x + 0.35, y + 1.36, z + 0.03);
    accent.box(x - 0.09, y + 1.8, z - 0.09, x + 0.09, y + 1.98, z + 0.09);
    return y + 1.98;
  }

  // A small dome cap of radius [r] standing on height [y] at ([x], [z]).
  double cap(double x, double z, double r, double y, _BMesh m) {
    final h = r * 0.85;
    lathe(
      x,
      z,
      r,
      r,
      [
        for (var k = 0; k <= 4; k++)
          (
            y + h * math.sin(k / 4 * math.pi / 2),
            math.cos(k / 4 * math.pi / 2),
          ),
      ],
      12,
      centre: V(x, y, z),
      pick: (_, _) => m,
    );
    // (Its underside, where it overhangs: seen from below, on a slope.)
    m.face([
      for (var k = 0; k < 12; k++)
        V(
          x + math.cos(k / 12 * math.pi * 2) * r,
          y,
          z + math.sin(k / 12 * math.pi * 2) * r,
        ),
    ], V(0, -1, 0));
    return y + h;
  }

  // A band of concrete along a building's foot ([band]), stopping at each
  // doorway in [gaps]: its ends there closed from the front wall at [zf]
  // out to its face ([proud]), up to its top [up]. Into [to] (null: the
  // concrete); [sill]: it goes on under the doors, to the ground.
  void footBand(
    _BMesh band,
    List<_DoorGap> gaps,
    double zf,
    double proud,
    double up, {
    _BMesh? to,
    bool sill = true,
  }) {
    final m = (to ?? concrete)..addPast(band, gaps);
    const y = _DoorGap.floor;
    for (final g in gaps) {
      final w = g.wall ?? zf, z = w + g.sign * proud;
      if ((g.back - z) * g.sign > 0) continue;
      // (Along its wall, up, and on the axis out of it.)
      Vector3 at(double a, double y, double o) =>
          g.along == 0 ? V(a, y, o) : V(o, y, a);
      for (final (x, side) in [(g.x0, 1.0), (g.x1, -1.0)]) {
        m.face([
          at(x, y, w),
          at(x, y, z),
          at(x, up, z),
          at(x, up, w),
        ], at(side, 0, 0));
      }
      if (!sill) continue;
      m.face([
        at(g.x0, y, w),
        at(g.x1, y, w),
        at(g.x1, y, z),
        at(g.x0, y, z),
      ], V(0, 1, 0));
    }
  }

  final others = p.otherDoors;
  final doors = [
    for (final o in buildingDoors(b))
      if (o.side == DoorSide.front) o,
  ];
  // (Behind a back or side door's porch: no pane there.)
  bool behindPorch(double x, double z) => others.any(
    (o) =>
        p.porchOn(o.side) &&
        o.side.out(x, z) > 0 &&
        o.side.along(x - o.x, z - o.z).abs() < o.width / 2 + 0.6,
  );
  // The porches of the back and side doors, [wallAt] giving how far out
  // from the middle the wall still is at the porch's top.
  void otherPorches(double Function(BuildingDoor o) wallAt) {
    for (final o in others) {
      if (!p.porchOn(o.side)) continue;
      final out = o.side.out(o.x, o.z);
      final (px, pz) = o.side.place(o.side.along(o.x, o.z), 0);
      porch(out, wallAt(o), o.width, false, side: o.side, cx: px, cz: pz);
    }
  }

  // The opening of the door in [side] in a wall laid out from [from]
  // along it (null: no door there), and [ops] with it in, clear of it.
  final otherTop = b.arches ? 2.45 : 2.1;
  List<_Opening> withDoor(DoorSide side, Vector3 from, List<_Opening> ops) {
    final o = others.where((o) => o.side == side).firstOrNull;
    if (o == null || p.porchOn(side)) return ops;
    final m = side.along(o.x - from.x, o.z - from.z), h = o.width / 2;
    return [
      o.depth > 0
          ? _Opening(m - h, m + h, 0, p.entryHeight, 'entry', null, o)
          : _Opening(m - h, m + h, 0, otherTop, 'door', b.arches),
      for (final q in ops)
        if (q.u1 < m - h - 0.3 || q.u0 > m + h + 0.3) q,
    ];
  }

  // Each back and side door's step: a slab at the door, level with the
  // floor, and steps down to the ground outside it.
  final steps = <String, _BMesh>{};
  final drops = <String, double>{};
  for (final o in others) {
    final (ox, oz) = o.side.place(0, 1.2);
    final (gx, _, gz) = buildingToRoom(d, b, base, o.x + ox, 0, o.z + oz);
    final drop = onTop
        ? 0.0
        : (base - groundHeight(d, gx, gz)).clamp(0.0, 3.0).toDouble();
    drops[o.key] = drop;
    final gate = b.form == BuildingForm.walled;
    final st = doorStep(drop);
    // (A gate's ground is level with it: a step only where it drops.)
    if (gate && st.rises == 0) continue;
    final m = steps[o.key] = _BMesh(concrete.metres);
    final deep = math.min(foot, -drop - 0.15);
    void box(double a, double from, double to, double y) {
      final (x0, z0) = o.side.place(-a, from);
      final (x1, z1) = o.side.place(a, to);
      m.box(
        o.x + math.min(x0, x1),
        deep,
        o.z + math.min(z0, z1),
        o.x + math.max(x0, x1),
        y,
        o.z + math.max(z0, z1),
      );
    }

    final half = o.width / 2 + (p.porchOn(o.side) ? 0.35 : 0.3);
    if (p.porchOn(o.side)) box(o.width / 2 - 0.005, -0.25, 0, doorStepTop);
    box(half, 0, st.slab, doorStepTop);
    for (var k = 1; k < st.rises; k++) {
      box(
        half,
        st.slab + (k - 1) * 0.3,
        st.slab + k * 0.3,
        -drop * k / st.rises,
      );
    }
  }
  var height = top;
  Vector3? clockAt;
  Map<String, Object?>? signInfo, screenInfo;
  final signParts = <RoomPart>[];
  // (A sign board's face, [x0] to [x1], [y0] to [y1], at [z]: [blank], the
  // picture slot, a game's own picture filling it corner to corner; with a
  // ready picture on it, that is hidden, and two more faces stand there,
  // as it is by day and lit, one shown.)
  void signFace(
    _BMesh blank,
    double x0,
    double y0,
    double x1,
    double y1,
    double z,
  ) {
    finishes['building:sign'] ??= buildingFinish('stucco', 0xFFD8D2C4);
    final art = shopSign(b.signPicture);
    final size = [round4(x1 - x0), round4(y1 - y0)];
    signInfo = {'picture': 'sign', 'size': size, 'sign': ?art?.id};
    signParts.add(
      RoomPart(
        '${b.id}_sign',
        mesh: blank.build(),
        material: 'building:sign',
        extras: {
          'picture': 'sign',
          'size': size,
          if (art != null) 'visible': false,
        },
      ),
    );
    if (art == null) return;
    for (final lit in const [false, true]) {
      final face = _BMesh(1);
      for (final r in shopSignRun(art, x1 - x0, y1 - y0)) {
        final a = x0 + (x1 - x0) * r.x0, c = x0 + (x1 - x0) * r.x1;
        face.faceCut(
          [
            Vector3(a, y0, z),
            Vector3(c, y0, z),
            Vector3(c, y1, z),
            Vector3(a, y1, z),
          ],
          Vector3(0, 0, 1),
          uv: [(r.u0, r.v1), (r.u1, r.v1), (r.u1, r.v0), (r.u0, r.v0)],
        );
      }
      signParts.add(
        RoomPart(
          '${b.id}_sign_picture${lit ? '_lit' : ''}',
          mesh: face.build(),
          material: '${lit ? 'glow' : 'tex'}:$shopSignsTexture',
          extras: {
            'sign': art.id,
            'state': 'lit',
            'litWhen': lit,
            if (lit != b.lit) 'visible': false,
          },
        ),
      );
    }
  }

  final screenParts = <RoomPart>[];

  if (b.form.fronted) {
    final rounded = b.form == BuildingForm.rounded;
    final containers = b.form == BuildingForm.containers;
    final r = p.corner, mz = p.middle;
    final hdR = (p.front + dz / 2) / 2;
    final ring = rounded
        ? _outline(w / 2, hdR, r, cz: mz)
        : const <(double, double)>[];
    bool flatEdge(int j) {
      final (ax, az) = ring[j];
      final (bx, bz) = ring[(j + 1) % ring.length];
      return (az - bz).abs() < 1e-6 && (ax - bx).abs() > 1e-6;
    }

    // A band round a rounded building, [g] proud of its wall, from [ya]
    // to [yb].
    void ledge(double g, double ya, double yb, _BMesh m) {
      final outer = _outline(w / 2 + g, hdR + g, r + g, cz: mz);
      ringWall(outer, [ya, yb], (_, _) => m, cz: mz);
      ringFlat(outer, ring, yb, m, cz: mz);
      if (ya > foot + 0.01) ringFlat(ring, outer, ya, m, up: false, cz: mz);
    }

    final colours = [b.colour, b.accent, b.roofColour];
    final houseDoorTop = b.arches ? 2.45 : 2.1;
    // A big screen over the upper front: where it stands (x0, x1, y0,
    // y1); the windows behind it left out.
    (double, double, double, double)? screen;
    if (b.screen && b.floors >= 2 && !containers && !p.walkways) {
      final (x0, x1, _, _) = p.body(1);
      final len = x1 - x0;
      final sw = math.min(len - 1.0, math.max(3.0, len * 0.64));
      final sy0 = s + 0.5;
      final sy1 = math.min(top - 0.4, sy0 + math.max(2.2, sw * 0.62));
      if (sw >= 2.4 && sy1 - sy0 >= 1.8) {
        final mx = (x0 + x1) / 2;
        screen = (mx - sw / 2, mx + sw / 2, sy0, sy1);
      }
    }
    bool behindScreen(double x0, double yf, _Opening o) {
      final sc = screen;
      if (sc == null) return false;
      return x0 + o.u1 > sc.$1 - 0.3 &&
          x0 + o.u0 < sc.$2 + 0.3 &&
          yf + o.v1 > sc.$3 - 0.3 &&
          yf + o.v0 < sc.$4 + 0.3;
    }

    // A glass curtain wall's panes along a wall [len] long.
    List<_Opening> curtain(double len) {
      final n = math.max(1, (len / 1.6).round());
      final step = len / n;
      return [
        for (var k = 0; k < n; k++)
          _Opening(
            step * k + 0.07,
            step * (k + 1) - 0.07,
            0.32,
            s - 0.06,
            'curtain',
          ),
      ];
    }

    // The clock tower: its front and sides out from the wall, floor by
    // floor, then all round over the roof, a cap on it and its clock.
    void clockTower() {
      final (a, c) = p.tower;
      final len = c - a;
      const out = BuildingPlan.towerOut;
      final zf = p.front, zo = zf + out, zb = zf - 4.6;
      final up = top + BuildingPlan.towerUp;
      final mid = (a + c) / 2;
      for (var f = 0; f < b.floors; f++) {
        final yf = f * s;
        final va = f == 0 ? foot : 0.0;
        final ops = <_Opening>[];
        if (f == 0 && p.entrance) {
          final (e0, e1) = p.entrySpan;
          ops.add(_Opening(e0 - a, e1 - a, 0, p.entryHeight, 'entry'));
        } else if (f > 0 && b.upper != UpperFloors.plain) {
          // (Its stairs' windows: one wide bay of glass.)
          ops.add(
            _Opening(len / 2 - 1.5, len / 2 + 1.5, 0.6, s - 0.45, 'class'),
          );
        }
        facade(V(a, yf, zo), V(1, 0, 0), V(0, 0, 1), len, va, s, ops);
        facade(V(a, yf, zf), V(0, 0, 1), V(-1, 0, 0), out, va, s, const []);
        facade(V(c, yf, zo), V(0, 0, -1), V(1, 0, 0), out, va, s, const []);
      }
      if (!p.entrance) {
        concrete.box(a - 0.04, foot, zf, c + 0.04, 0.25, zo + 0.04);
      }
      const h = BuildingPlan.towerUp;
      final deep = zo - zb;
      facade(V(a, top, zo), V(1, 0, 0), V(0, 0, 1), len, 0, h, const []);
      facade(V(c, top, zb), V(-1, 0, 0), V(0, 0, -1), len, 0, h, const []);
      facade(V(a, top, zb), V(0, 0, 1), V(-1, 0, 0), deep, 0, h, const []);
      facade(V(c, top, zo), V(0, 0, -1), V(1, 0, 0), deep, 0, h, const []);
      trim.box(
        a - 0.2,
        up,
        zb - 0.2,
        c + 0.2,
        up + 0.24,
        zo + 0.2,
        under: true,
      );
      roof().box(a - 0.05, up + 0.24, zb - 0.05, c + 0.05, up + 0.3, zo + 0.05);
      // The clock: a rim, a white face, a mark at each hour (longer ones
      // at the quarters); its hands are their own parts.
      final cy = top + h * 0.52;
      const r = 1.05, n = 24;
      Vector3 at(double t, double rr, double z) =>
          V(mid + math.sin(t) * rr, cy + math.cos(t) * rr, zo + z);
      final face = fin('paint', 0xFFFFFFFF);
      List<Vector3> disc(double z) => [
        for (var k = 0; k < n; k++) at(k / n * math.pi * 2, r, z),
      ];
      face.face(disc(0.06), V(0, 0, 1));
      lit.colour = 0xFFFFF2C8;
      lit.face(disc(0.065), V(0, 0, 1));
      for (var k = 0; k < n; k++) {
        final t0 = k / n * math.pi * 2, t1 = (k + 1) / n * math.pi * 2;
        final tm = (t0 + t1) / 2;
        final o = V(math.sin(tm), math.cos(tm), 0);
        const ro = r + 0.14;
        accent
          ..face([
            at(t0, r, 0.12),
            at(t1, r, 0.12),
            at(t1, ro, 0.12),
            at(t0, ro, 0.12),
          ], V(0, 0, 1))
          ..face([
            at(t0, ro, 0),
            at(t1, ro, 0),
            at(t1, ro, 0.12),
            at(t0, ro, 0.12),
          ], o)
          ..face([
            at(t0, r, 0.06),
            at(t1, r, 0.06),
            at(t1, r, 0.12),
            at(t0, r, 0.12),
          ], -o);
      }
      for (var k = 0; k < 12; k++) {
        final t = k * math.pi / 6;
        final o = V(math.sin(t), math.cos(t), 0), q = V(o.y, -o.x, 0);
        final wd = k % 3 == 0 ? 0.045 : 0.025, r0 = k % 3 == 0 ? 0.76 : 0.86;
        final m = V(mid, cy, zo + 0.07);
        metal().face([
          m + o * r0 - q * wd,
          m + o * r0 + q * wd,
          m + o * 0.97 + q * wd,
          m + o * 0.97 - q * wd,
        ], V(0, 0, 1));
      }
      clockAt = V(mid, cy, zo + 0.08);
    }

    // A school entrance's porch: a slab and a step down along its front, a
    // canopy on two posts over it.
    void schoolPorch() {
      final (a, c) = p.porchSide;
      final z0 = p.entryFront, z1 = z0 + BuildingPlan.porchDepth;
      const under = BuildingPlan.porchHeight / 2, step = BuildingPlan.porchStep;
      if (p.porch) {
        final ground = fin('cast', 0xFFC4BEB2);
        // (Just past the ground's skirt round it, [_groundSlab], or the two
        // flicker in one plane.)
        const lap = 0.015;
        ground.box(a - lap, foot, z0, c + lap, 0, z1 + lap);
        ground.box(a - lap, foot, z1 + lap, c + lap, -under, z1 + step);
      }
      final y = math.min(BuildingPlan.canopyHeight, s - 0.4);
      final zc = p.porch ? z1 + 0.1 : z0 + 1.5;
      trim.box(a - 0.25, y, z0, c + 0.25, y + 0.26, zc, under: true);
      accent.box(a - 0.29, y + 0.08, z0, c + 0.29, y + 0.18, zc + 0.04);
      if (p.porch) {
        for (final x in [a + 0.1, c - 0.42]) {
          trim.box(x, 0, z1 - 0.5, x + 0.32, y, z1 - 0.18);
        }
      }
      // (A lamp under it, lit at night.)
      lit.colour = 0xFFFFF0D0;
      final m = (a + c) / 2, zl = (z0 + zc) / 2;
      trim.box(m - 0.6, y - 0.07, zl - 0.16, m + 0.6, y, zl + 0.16);
      lit.face([
        V(m - 0.55, y - 0.075, zl - 0.12),
        V(m + 0.55, y - 0.075, zl - 0.12),
        V(m + 0.55, y - 0.075, zl + 0.12),
        V(m - 0.55, y - 0.075, zl + 0.12),
      ], V(0, -1, 0));
    }

    // The fence round the roof: posts, rails, upright bars (flat, seen
    // from both sides).
    void roofFence() {
      final m = fin('cast', b.accent);
      for (final (xa, za, xb, zb) in p.fenceRuns) {
        final len = (xb - xa) + (zb - za);
        if (len < 0.5) continue;
        final u = V((xb - xa) / len, 0, (zb - za) / len);
        final nn = V(u.z, 0, -u.x);
        final o = V(xa, top, za);
        void strip(double a, double c, double v0, double v1) {
          final pts = [
            o + u * a + V(0, v0, 0),
            o + u * c + V(0, v0, 0),
            o + u * c + V(0, v1, 0),
            o + u * a + V(0, v1, 0),
          ];
          m.face(pts, nn);
          m.face(pts, -nn);
        }

        const h = BuildingPlan.fenceHeight;
        final posts = math.max(1, (len / 2.4).ceil());
        for (var k = 0; k <= posts; k++) {
          final q = o + u * (len * k / posts);
          m.box(q.x - 0.04, top, q.z - 0.04, q.x + 0.04, top + h, q.z + 0.04);
        }
        for (var k = 0; k < posts; k++) {
          final a = len * k / posts, c = len * (k + 1) / posts;
          strip(a, c, h - 0.1, h - 0.04);
          strip(a, c, _parapet + 0.14, _parapet + 0.19);
          for (var j = 1; j < 8; j++) {
            final t = a + (c - a) * j / 8;
            strip(t - 0.015, t + 0.015, _parapet + 0.14, h - 0.04);
          }
        }
      }
    }

    // Timber framing over a wall laid out as facade() lays it: posts at
    // its ends and between its openings, rails along its foot and head,
    // braces across wide panels.
    final timber = b.timbered ? fin('boards', 0xFF4A3424) : null;
    void frame(
      Vector3 o,
      Vector3 u,
      Vector3 n,
      double len,
      double v0,
      double v1,
      List<_Opening> openings,
    ) {
      final tm = timber;
      if (tm == null) return;
      Vector3 at(double a, double v) => o + u * a + V(0, v, 0) + n * 0.03;
      void strip(double a0, double va, double a1, double vb, double wd) {
        // (A strip from (a0, va) to (a1, vb), [wd] wide.)
        final da = a1 - a0, dv = vb - va;
        final l = math.sqrt(da * da + dv * dv);
        if (l < 1e-6) return;
        final pa = -dv / l * wd / 2, pv = da / l * wd / 2;
        tm.face([
          at(a0 + pa, va + pv),
          at(a0 - pa, va - pv),
          at(a1 - pa, vb - pv),
          at(a1 + pa, vb + pv),
        ], n);
      }

      final ops = [...openings]..sort((a, c) => a.u0.compareTo(c.u0));
      final posts = <double>[0.09, len - 0.09];
      for (var k = 0; k + 1 < ops.length; k++) {
        if (ops[k + 1].u0 - ops[k].u1 > 0.4) {
          posts.add((ops[k].u1 + ops[k + 1].u0) / 2);
        }
      }
      final va = math.max(v0, 0.0) + 0.08, vb = v1 - 0.1;
      // (Its foot rail stops at each door.)
      var a0 = 0.0;
      for (final q in ops) {
        if (q.v0 > va || doorDepth(q.kind) == null) continue;
        strip(a0, va, q.u0, va, 0.16);
        a0 = q.u1;
      }
      strip(a0, va, len, va, 0.16);
      strip(0, vb, len, vb, 0.16);
      for (final a in posts) {
        strip(a, va, a, vb, 0.16);
      }
      // (Braces in the end panels, clear of the openings.)
      final firstOpen = ops.isEmpty ? len : ops.first.u0;
      final lastOpen = ops.isEmpty ? 0.0 : ops.last.u1;
      if (firstOpen - 0.09 > 0.9) {
        strip(0.12, va + 0.1, math.min(firstOpen - 0.15, 1.4), vb - 0.1, 0.13);
      }
      if (len - 0.09 - lastOpen > 0.9 && ops.isNotEmpty) {
        strip(
          len - 0.12,
          va + 0.1,
          math.max(lastOpen + 0.15, len - 1.4),
          vb - 0.1,
          0.13,
        );
      }
    }

    // An air-conditioning unit hung on a wall facing [n] (level), its top
    // at [y], its back against the wall at ([x], [z]).
    void acUnit(double x, double y, double z, Vector3 n) {
      final unit = fin('cast', 0xFFD8D6D0);
      final t = V(-n.z, 0, n.x);
      Vector3 at(double a, double v, double o) =>
          V(x, y, z) + t * a + V(0, v, 0) + n * o;
      unit.box(
        math.min(at(-0.38, -0.5, 0).x, at(0.38, 0, 0.42).x),
        y - 0.5,
        math.min(at(-0.38, -0.5, 0).z, at(0.38, 0, 0.42).z),
        math.max(at(-0.38, -0.5, 0).x, at(0.38, 0, 0.42).x),
        y,
        math.max(at(-0.38, -0.5, 0).z, at(0.38, 0, 0.42).z),
        under: true,
      );
      // (Its fan's grille, and a bracket under it.)
      metal().face([
        at(-0.24, -0.42, 0.43),
        at(0.24, -0.42, 0.43),
        at(0.24, -0.08, 0.43),
        at(-0.24, -0.08, 0.43),
      ], n);
      metal().face([
        at(-0.3, -0.5, 0.02),
        at(-0.26, -0.5, 0.02),
        at(-0.26, -0.5, 0.4),
        at(-0.3, -0.5, 0.4),
      ], V(0, -1, 0));
    }

    for (var f = 0; f < b.floors; f++) {
      final (x0, x1, zb, zf) = p.body(f);
      final y0 = f == 0 ? foot : f * s, y1 = (f + 1) * s;
      final yf = f * s;
      final len = x1 - x0;
      if (containers) {
        wallCol = colours[f % colours.length];
        wall = fin(b.wall.tile, wallCol);
      }
      // The front.
      final front = <_Opening>[];
      if (f == 0) {
        final door = doors.where((o) => o.floor == 0).firstOrNull;
        switch (b.ground) {
          case GroundFloor.shop:
            final dx = door!.x - x0;
            front.add(
              _Opening(0.5, dx - door.width / 2 - 0.4, 0.55, 2.6, 'shop'),
            );
            front.add(
              _Opening(
                dx - door.width / 2,
                dx + door.width / 2,
                0,
                b.arches ? 2.5 : 2.3,
                'glassdoor',
                b.arches,
              ),
            );
          case GroundFloor.house:
            final dx = door!.x - x0;
            front.add(
              _Opening(dx - 0.5, dx + 0.5, 0, houseDoorTop, 'door', b.arches),
            );
            for (final o in windows(len, 0)) {
              if (o.u1 < dx - 0.8 || o.u0 > dx + 0.8) front.add(o);
            }
          case GroundFloor.lobby:
            final dx = door!.x - x0;
            front.add(
              _Opening(
                dx - 0.9,
                dx + 0.9,
                0,
                b.arches ? 2.8 : 2.4,
                'glassdoor',
                b.arches,
              ),
            );
            for (final o in windows(len, 0)) {
              if (o.u1 < dx - 1.3 || o.u0 > dx + 1.3) front.add(o);
            }
          case GroundFloor.garage:
            final g = doors.firstWhere((o) => o.key == 'garage');
            final gx = g.x - x0, gh = math.min(2.6, s - 0.25);
            front.add(
              _Opening(gx - g.width / 2, gx + g.width / 2, 0, gh, 'garage'),
            );
            final side = doors.where((o) => o.key == 'door').firstOrNull;
            if (side != null) {
              final sx = side.x - x0;
              front.add(
                _Opening(
                  sx - 0.45,
                  sx + 0.45,
                  0,
                  math.min(2.1, gh),
                  'door',
                  b.arches,
                ),
              );
            }
          case GroundFloor.stall:
            front.add(
              _Opening(0.5, len - 0.5, 0.95, math.min(2.55, s - 0.3), 'stall'),
            );
          case GroundFloor.bays:
            // (The office's glass door and window, then the bays.)
            final dx = door!.x - x0;
            front.add(_Opening(dx - 0.5, dx + 0.5, 0, 2.3, 'glassdoor'));
            front.add(_Opening(dx + 0.8, dx + 1.6, 0.9, 2.3, 'window'));
            final gh = BuildingPlan.bayHeight(s);
            for (final o in doors.where((o) => o.key.startsWith('bay_'))) {
              final bx = o.x - x0;
              front.add(
                _Opening(bx - o.width / 2, bx + o.width / 2, 0, gh, 'bay'),
              );
            }
          case GroundFloor.entrance:
            // (Classroom windows either side of it; the doors themselves in
            // the clock tower's foot when it has one.)
            final (e0, e1) = p.entrySpan;
            final (a, c) = p.clockTower ? p.tower : (e0 - 0.6, e1 + 0.6);
            front
              ..addAll(classrooms(0.3, a - x0 - 0.1))
              ..addAll(classrooms(c - x0 + 0.1, len - 0.3));
            if (!p.clockTower) {
              front.add(_Opening(e0 - x0, e1 - x0, 0, p.entryHeight, 'entry'));
            }
          case GroundFloor.plain:
            front.addAll(windows(len, 0));
        }
      } else {
        switch (b.upper) {
          case UpperFloors.walkways when p.walkways:
            for (final o in doors.where((o) => o.floor == f)) {
              final dx = o.x - x0;
              front.add(
                _Opening(
                  dx - 0.45,
                  dx + 0.45,
                  0,
                  b.arches ? 2.25 : 2.0,
                  'door',
                  b.arches,
                ),
              );
              front.add(_Opening(dx + 0.9, dx + 1.9, 1.0, 2.0, 'window'));
            }
          case UpperFloors.balconies:
            for (final o in windows(len, 0, every: 3.6)) {
              front.add(
                _Opening(
                  o.u0 - 0.1,
                  o.u1 + 0.1,
                  0,
                  b.arches ? math.min(2.6, s - 0.3) : 2.2,
                  'french',
                  b.arches,
                ),
              );
            }
          case UpperFloors.bands:
            if (len > 2) {
              front.add(_Opening(0.6, len - 0.6, 0.95, 2.05, 'band'));
            }
          case UpperFloors.portholes:
            final n = (len / 2.6).floor();
            for (var k = 0; k < n; k++) {
              final c = len / n * (k + 0.5);
              front.add(_Opening(c - 0.45, c + 0.45, 1.15, 2.05, 'round'));
            }
          case UpperFloors.glass:
            front.addAll(curtain(len));
          case UpperFloors.classrooms:
            if (p.clockTower) {
              front
                ..addAll(classrooms(0.3, p.tower.$1 - x0 - 0.1))
                ..addAll(classrooms(p.tower.$2 - x0 + 0.1, len - 0.3));
            } else {
              front.addAll(classrooms(0.3, len - 0.3));
            }
          case UpperFloors.plain:
            break;
          default:
            front.addAll(windows(len, 0));
        }
        front.removeWhere((o) => behindScreen(x0, yf, o));
      }
      if (p.clockTower) {
        // (Open to the tower in front of it.)
        final (a, c) = p.tower;
        front
          ..removeWhere((o) => o.u1 > a - x0 - 0.05 && o.u0 < c - x0 + 0.05)
          ..add(_Opening(a - x0, c - x0, y0 - yf, y1 - yf, 'gap'));
      }
      // (A thin ledge over classroom windows.)
      for (final o in front.where((o) => o.kind == 'class')) {
        trim.box(
          x0 + o.u0 - 0.3,
          yf + o.v1 + 0.08,
          zf,
          x0 + o.u1 + 0.3,
          yf + o.v1 + 0.18,
          zf + 0.4,
          under: true,
        );
      }
      final framed =
          timber != null &&
          !rounded &&
          !containers &&
          (f > 0 ||
              b.ground == GroundFloor.house ||
              b.ground == GroundFloor.plain);
      // (Its ground floor's walls that break: the front, or all round.)
      final brkFront = f == 0 && b.breakWalls != BreakWalls.none;
      final brkAll = f == 0 && b.breakWalls == BreakWalls.all;
      facade(
        V(x0, yf, zf),
        V(1, 0, 0),
        V(0, 0, 1),
        len,
        y0 - yf,
        y1 - yf,
        [for (final o in front) o],
        breakSide: brkFront ? 'front' : null,
        room: zf - zb,
      );
      if (framed) {
        frame(
          V(x0, yf, zf),
          V(1, 0, 0),
          V(0, 0, 1),
          len,
          y0 - yf,
          y1 - yf,
          front,
        );
      }
      // The back and the sides.
      List<_Opening> ground(DoorSide side, Vector3 from, List<_Opening> ops) =>
          f == 0 ? withDoor(side, from, ops) : ops;
      final backOps = ground(
        DoorSide.back,
        V(x1, yf, zb),
        b.upper == UpperFloors.glass && f > 0
            ? curtain(len)
            : b.upper == UpperFloors.portholes && f > 0
            ? [
                for (var k = 0; k < (len / 2.6).floor(); k++)
                  () {
                    final c = len / (len / 2.6).floor() * (k + 0.5);
                    return _Opening(c - 0.45, c + 0.45, 1.15, 2.05, 'round');
                  }(),
              ]
            : (f == 0
                  ? b.ground == GroundFloor.entrance
                  : b.upper == UpperFloors.classrooms)
            ? classrooms(0.3, len - 0.3)
            : windows(len, 0),
      );
      facade(
        V(x1, yf, zb),
        V(-1, 0, 0),
        V(0, 0, -1),
        len,
        y0 - yf,
        y1 - yf,
        backOps,
        breakSide: brkAll ? 'back' : null,
        room: zf - zb,
      );
      if (framed) {
        frame(
          V(x1, yf, zb),
          V(-1, 0, 0),
          V(0, 0, -1),
          len,
          y0 - yf,
          y1 - yf,
          backOps,
        );
      }
      // (Air-conditioning units hung under some of the front's windows.)
      if (b.acUnits && f > 0) {
        for (final (k, o) in front.indexed) {
          if (o.kind != 'window' && o.kind != 'curtain') continue;
          if (_seedOf('$seed:ac:$f:$k') % 5 >= 2) continue;
          final ux = x0 + (o.u0 + o.u1) / 2;
          final uy = yf + (o.kind == 'curtain' ? 0.32 : o.v0) - 0.12;
          acUnit(ux, uy, zf, V(0, 0, 1));
        }
      }
      final side = zf - zb;
      if (rounded) {
        // (Its round ends, with band windows.)
        final lit0 = f == 0
            ? b.ground != GroundFloor.plain
            : b.upper != UpperFloors.plain;
        final shopEnds = f == 0 && b.ground == GroundFloor.shop;
        final ys = !lit0
            ? [y0, y1]
            : shopEnds
            ? [y0, 0.55, 2.6, y1]
            : [y0, yf + 0.9, yf + 2.0, y1];
        final every = shopEnds || (f > 0 && b.upper == UpperFloors.bands)
            ? 6
            : 3;
        ringWall(ring, ys, (i, j) {
          if (flatEdge(j)) return _gap;
          if (!lit0 || i != 1 || j % every == every - 1) return wall;
          final (ax, az) = ring[j];
          final (bx, bz) = ring[(j + 1) % ring.length];
          return f == 0 && behindPorch((ax + bx) / 2, (az + bz) / 2)
              ? wall
              : null;
        }, cz: mz);
        // (Back to where the round end meets the porch's far side.)
        if (f == 0) {
          otherPorches(
            (o) =>
                w / 2 -
                r +
                math.sqrt(
                  math.max(0, r * r - math.pow(o.width / 2 + 0.35, 2)),
                ) -
                0.1,
          );
        }
      } else {
        final glassy = b.upper == UpperFloors.glass && f > 0;
        final leftOps = ground(
          DoorSide.left,
          V(x0, yf, zb),
          glassy
              ? curtain(side)
              : side > 5
              ? windows(side, 0, every: 4)
              : const <_Opening>[],
        );
        final rightOps = ground(
          DoorSide.right,
          V(x1, yf, zf),
          p.stairs
              ? const <_Opening>[]
              : glassy
              ? curtain(side)
              : side > 5
              ? windows(side, 0, every: 4)
              : const <_Opening>[],
        );
        facade(
          V(x0, yf, zb),
          V(0, 0, 1),
          V(-1, 0, 0),
          side,
          y0 - yf,
          y1 - yf,
          leftOps,
          breakSide: brkAll ? 'left' : null,
          room: len,
        );
        // (Not under outside stairs up its right side.)
        facade(
          V(x1, yf, zf),
          V(0, 0, -1),
          V(1, 0, 0),
          side,
          y0 - yf,
          y1 - yf,
          rightOps,
          breakSide: brkAll && !p.stairs ? 'right' : null,
          room: len,
        );
        if (framed) {
          frame(
            V(x0, yf, zb),
            V(0, 0, 1),
            V(-1, 0, 0),
            side,
            y0 - yf,
            y1 - yf,
            leftOps,
          );
          frame(
            V(x1, yf, zf),
            V(0, 0, -1),
            V(1, 0, 0),
            side,
            y0 - yf,
            y1 - yf,
            rightOps,
          );
        }
        if (b.acUnits && f > 0) {
          for (final (k, o) in leftOps.indexed) {
            if (_seedOf('$seed:acl:$f:$k') % 3 != 0) continue;
            final uz = zb + (o.u0 + o.u1) / 2;
            final uy = yf + (o.kind == 'curtain' ? 0.32 : o.v0) - 0.12;
            acUnit(x0, uy, uz, V(-1, 0, 0));
          }
        }
      }
      // (A plinth band round the foot.)
      if (f == 0) {
        final band = _BMesh(concrete.metres);
        final doorGaps = <_DoorGap>[];
        if (rounded) {
          ledge(0.04, foot, 0.25, band);
        } else {
          band.box(x0 - 0.04, foot, zb - 0.04, x1 + 0.04, 0.25, zf + 0.04);
        }
        doorGaps.addAll([
          for (final o in front)
            if (o.v0 < 0.25)
              if (doorDepth(o.kind) case final deep?)
                _DoorGap(
                  x0 + o.u0 - _DoorGap.past,
                  x0 + o.u1 + _DoorGap.past,
                  zf - deep - _DoorGap.past,
                ),
          // (In the clock tower's foot, out in front.)
          if (p.clockTower && p.entrance)
            _DoorGap(
              p.entrySpan.$1 - _DoorGap.past,
              p.entrySpan.$2 + _DoorGap.past,
              p.entryFront - p.entryDepth - _DoorGap.past,
            ),
          for (final o in others)
            if (!p.porchOn(o.side))
              _DoorGap.at(o, o.depth > 0 ? o.depth : 0.14),
        ]);
        footBand(band, doorGaps, zf, 0.04, 0.25);
      }
      if (containers) {
        // (A container's frame: corner posts, rails top and bottom.)
        final ya = f == 0 ? 0.0 : yf;
        for (final x in [x0 - 0.06, x1 - 0.12]) {
          for (final z in [zb - 0.06, zf - 0.12]) {
            trim.box(x, ya, z, x + 0.18, y1, z + 0.18);
          }
        }
        for (final (za, zc) in [
          (zf - 0.02, zf + 0.06),
          (zb - 0.06, zb + 0.02),
        ]) {
          trim.box(x0, y1 - 0.16, za, x1, y1, zc);
          final rail = _BMesh(trim.metres)..box(x0, ya, za, x1, ya + 0.14, zc);
          // (Not across a way in that is walked or driven through.)
          footBand(
            rail,
            [
              if (f == 0 && za > zb + 1)
                for (final o in front)
                  if (o.kind == 'entry' || o.kind == 'bay')
                    _DoorGap(x0 + o.u0, x0 + o.u1, zf - 1),
              if (f == 0 && za < zb)
                for (final o in others)
                  if (o.side == DoorSide.back && o.depth > 0) _DoorGap.at(o, 1),
            ],
            zf,
            0.06,
            0.14,
            to: trim,
            sill: false,
          );
        }
      } else if (f > 0) {
        // (A band at the floor line.)
        if (rounded) {
          ledge(0.04, yf - 0.12, yf + 0.02, trim);
        } else {
          trim.box(
            x0 - 0.04,
            yf - 0.12,
            zb - 0.04,
            x1 + 0.04,
            yf + 0.02,
            zf + 0.04,
          );
        }
      }
      // Balconies.
      if (f > 0 && b.upper == UpperFloors.balconies) {
        for (final o in windows(len, 0, every: 3.6)) {
          final bx0 = x0 + o.u0 - 0.4, bx1 = x0 + o.u1 + 0.4;
          concrete.box(
            bx0,
            yf - 0.15,
            zf,
            bx1,
            yf + 0.05,
            zf + 1.0,
            under: true,
          );
          trim.box(bx0, yf + 0.05, zf + 0.92, bx1, yf + 1.0, zf + 1.0);
          trim.box(bx0, yf + 0.05, zf, bx0 + 0.08, yf + 1.0, zf + 1.0);
          trim.box(bx1 - 0.08, yf + 0.05, zf, bx1, yf + 1.0, zf + 1.0);
        }
      }
    }
    wall = fin(b.wall.tile, b.colour);
    if (p.clockTower) clockTower();
    if (p.entrance) schoolPorch();

    // A deck along the front: boards on a skirt, steps down at its left
    // end, railings round it.
    if (p.deck) {
      final timber = fin('boards', 0xFFB08050);
      final z0 = p.front, z1 = dz / 2;
      final xe = -w / 2 + 1.4;
      timber.box(xe, foot, z0, w / 2, 0, z1);
      final n = (p.lift / 0.19).ceil(), rise = p.lift / n, run = 1.4 / n;
      for (var k = 0; k < n - 1; k++) {
        timber.box(
          xe - (k + 1) * run,
          foot,
          z1 - 1.3,
          xe - k * run,
          -(k + 1) * rise,
          z1,
        );
      }
      // (Railings: posts, a top rail and a middle rail.)
      void rail(double xa, double za, double xb, double zb) {
        final len = math.sqrt(math.pow(xb - xa, 2) + math.pow(zb - za, 2));
        final posts = math.max(1, (len / 1.4).ceil());
        for (var k = 0; k <= posts; k++) {
          final t = k / posts;
          final x = xa + (xb - xa) * t, z = za + (zb - za) * t;
          trim.box(x - 0.05, 0, z - 0.05, x + 0.05, 1.0, z + 0.05);
        }
        for (final y in [0.92, 0.5]) {
          trim.box(
            math.min(xa, xb) - 0.03,
            y,
            math.min(za, zb) - 0.03,
            math.max(xa, xb) + 0.03,
            y + 0.08,
            math.max(za, zb) + 0.03,
          );
        }
      }

      rail(xe, z1 - 0.06, w / 2 - 0.06, z1 - 0.06);
      rail(w / 2 - 0.06, z0, w / 2 - 0.06, z1 - 0.06);
      rail(xe, z0, xe, z1 - 1.35);
    }

    // The shop: its stall riser, sign board, shutter.
    if (b.ground == GroundFloor.shop) {
      final (x0, x1, _, zf) = p.body(0);
      final door = doors.first;
      final wx1 = door.x - door.width / 2 - 0.4;
      accent.box(x0 + 0.5, 0, zf - 0.18, wx1, 0.55, zf + 0.02);
      // (Over an awning when it has one.)
      final sy0 = b.awning ? 3.3 : 2.9, sy1 = math.min(top + 0.4, sy0 + 0.8);
      if (b.sign && sy1 - sy0 > 0.3) {
        // (A board standing out from the wall in the accent colour, a
        // frame round its face; its face a picture slot.)
        final sx0 = x0 + 0.4, sx1 = x1 - 0.4;
        const fr = 0.1;
        accent.box(
          sx0 - fr,
          sy0 - fr,
          zf,
          sx1 + fr,
          sy1 + fr,
          zf + 0.22,
          under: true,
        );
        for (final (a0, c0, a1, c1) in [
          (sx0 - fr, sy0 - fr, sx1 + fr, sy0),
          (sx0 - fr, sy1, sx1 + fr, sy1 + fr),
          (sx0 - fr, sy0, sx0, sy1),
          (sx1, sy0, sx1 + fr, sy1),
        ]) {
          trim.box(a0, c0, zf + 0.22, a1, c1, zf + 0.28, under: true);
        }
        final face = _BMesh(1);
        face.face(
          [
            V(sx0, sy0, zf + 0.23),
            V(sx1, sy0, zf + 0.23),
            V(sx1, sy1, zf + 0.23),
            V(sx0, sy1, zf + 0.23),
          ],
          V(0, 0, 1),
          uv: const [(0, 1), (1, 1), (1, 0), (0, 0)],
        );
        signFace(face, sx0, sy0, sx1, sy1, zf + 0.23);
      }
      if (b.shutter != ShutterState.none) {
        final sh = fin('shutter', 0xFFB8BCC0);
        final hx1 = x1 - 0.2;
        sh.box(x0 + 0.4, 2.62, zf, hx1, 2.62 + 0.26, zf + 0.26, under: true);
        if (b.shutter == ShutterState.closed) {
          sh.face([
            V(x0 + 0.45, 0, zf + 0.04),
            V(hx1 - 0.05, 0, zf + 0.04),
            V(hx1 - 0.05, 2.62, zf + 0.04),
            V(x0 + 0.45, 2.62, zf + 0.04),
          ], V(0, 0, 1));
        }
      }
    } else if (b.ground == GroundFloor.house && !p.deck && !b.awning) {
      // (A canopy over the door.)
      final door = doors.first;
      trim.box(
        door.x - 0.8,
        houseDoorTop + 0.15,
        door.z,
        door.x + 0.8,
        houseDoorTop + 0.27,
        door.z + 0.7,
        under: true,
      );
    }

    // (And over a house's back and side doors.)
    if (b.ground == GroundFloor.house && !b.awning) {
      for (final o in others) {
        if (p.porchOn(o.side)) continue;
        final (ax, az) = o.side.place(-0.8, 0);
        final (cx, cz) = o.side.place(0.8, 0.7);
        trim.box(
          o.x + math.min(ax, cx),
          otherTop + 0.15,
          o.z + math.min(az, cz),
          o.x + math.max(ax, cx),
          otherTop + 0.27,
          o.z + math.max(az, cz),
          under: true,
        );
      }
    }

    // An auto shop's front: a roll-up door's housing over each bay, a
    // lamp on each, and over them all the sign band in the accent colour,
    // a stripe in the trim colour along its foot, its sign a picture slot.
    if (b.ground == GroundFloor.bays && b.form.fronted) {
      final (x0, x1, _, zf) = p.body(0);
      final gh = BuildingPlan.bayHeight(s);
      final bayList = doors.where((o) => o.key.startsWith('bay_')).toList();
      final sh = shutterM();
      final m = metal();
      for (final o in bayList) {
        final a0 = o.x - o.width / 2 - 0.08, a1 = o.x + o.width / 2 + 0.08;
        sh.box(a0, gh, zf + 0.003, a1, gh + 0.32, zf + 0.3, under: true);
        // (The lamp on the housing's front; its lens lit at night.)
        m.box(
          o.x - 0.2,
          gh + 0.2,
          zf + 0.3,
          o.x + 0.2,
          gh + 0.3,
          zf + 0.42,
          under: true,
        );
        lit.colour = 0xFFFFF0D0;
        lit.face([
          V(o.x - 0.17, gh + 0.197, zf + 0.33),
          V(o.x + 0.17, gh + 0.197, zf + 0.33),
          V(o.x + 0.17, gh + 0.197, zf + 0.40),
          V(o.x - 0.17, gh + 0.197, zf + 0.40),
        ], V(0, -1, 0));
      }
      // (Up over a flat roof's parapet, so the band is the front's top: the
      // sign the shop's face, no bare wall over it.)
      final by0 = gh + 0.42;
      final by1 = b.roof == BuildingRoof.flat && b.floors == 1
          ? s + _parapet + 0.1
          : s - 0.1;
      if (by1 - by0 > 0.4) {
        accent.box(x0, by0, zf + 0.003, x1, by1, zf + 0.18, under: true);
        trim.box(x0, by0, zf + 0.18, x1, by0 + 0.12, zf + 0.2, under: true);
        if (b.sign && bayList.isNotEmpty) {
          final sx0 = bayList.first.x - bayList.first.width / 2;
          final sx1 = bayList.last.x + bayList.last.width / 2;
          final sy0 = by0 + 0.22, sy1 = by1 - 0.1;
          final face = _BMesh(1);
          face.faceCut(
            [
              V(sx0, sy0, zf + 0.19),
              V(sx1, sy0, zf + 0.19),
              V(sx1, sy1, zf + 0.19),
              V(sx0, sy1, zf + 0.19),
            ],
            V(0, 0, 1),
            uv: const [(0, 1), (1, 1), (1, 0), (0, 0)],
          );
          signFace(face, sx0, sy0, sx1, sy1, zf + 0.19);
        }
      }
    }

    // A stall's counter: a board along the foot of its opening.
    if (b.ground == GroundFloor.stall) {
      final (x0, x1, _, zf) = p.body(0);
      trim.box(x0 + 0.4, 0.9, zf - 0.9, x1 - 0.4, 0.97, zf + 0.25, under: true);
    }

    // A striped awning over the ground floor's front (a house's door):
    // a slope out from the wall, a valance hanging from its edge.
    if (b.awning && !p.deck && b.ground != GroundFloor.plain) {
      final (x0, x1, _, zf) = p.body(0);
      final door = doors.firstOrNull;
      final (ax0, ax1) = b.ground == GroundFloor.house && door != null
          ? (door.x - 0.95, door.x + 0.95)
          : (x0 + 0.25, x1 - 0.25);
      final ya = b.ground == GroundFloor.house
          ? houseDoorTop + 0.5
          : math.min(s - 0.05, 3.05);
      const out = 1.3, drop = 0.45, flap = 0.24;
      final n = math.max(2, ((ax1 - ax0) / 0.5).round());
      final step = (ax1 - ax0) / n;
      final slope = V(0, out, drop)..normalize();
      for (var k = 0; k < n; k++) {
        final m = k.isEven ? accent : trim;
        final a = ax0 + step * k, c = a + step;
        m.face([
          V(a, ya, zf),
          V(c, ya, zf),
          V(c, ya - drop, zf + out),
          V(a, ya - drop, zf + out),
        ], slope);
        m.face([
          V(a, ya - 0.02, zf),
          V(c, ya - 0.02, zf),
          V(c, ya - drop - 0.02, zf + out),
          V(a, ya - drop - 0.02, zf + out),
        ], -slope);
        m.face([
          V(a, ya - drop, zf + out),
          V(c, ya - drop, zf + out),
          V(c, ya - drop - flap, zf + out),
          V(a, ya - drop - flap, zf + out),
        ], V(0, 0, 1));
        m.face([
          V(a, ya - drop, zf + out - 0.02),
          V(c, ya - drop, zf + out - 0.02),
          V(c, ya - drop - flap, zf + out - 0.02),
          V(a, ya - drop - flap, zf + out - 0.02),
        ], V(0, 0, -1));
      }
      for (final x in [ax0, ax1]) {
        trim.face([
          V(x, ya, zf),
          V(x, ya - drop, zf + out),
          V(x, ya - drop - flap, zf + out),
        ], V(x == ax0 ? -1 : 1, 0, 0));
      }
    }

    // The big screen: a frame standing out from the wall, its face a
    // picture slot, glowing at night.
    if (screen != null) {
      final (sx0, sx1, sy0, sy1) = screen;
      final zf = p.body(1).$4;
      accent.box(
        sx0 - 0.16,
        sy0 - 0.16,
        zf,
        sx1 + 0.16,
        sy1 + 0.16,
        zf + 0.3,
        under: true,
      );
      final faceAt = [
        V(sx0, sy0, zf + 0.31),
        V(sx1, sy0, zf + 0.31),
        V(sx1, sy1, zf + 0.31),
        V(sx0, sy1, zf + 0.31),
      ];
      const uvs = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)];
      final day = _BMesh(1)..face(faceAt, V(0, 0, 1), uv: uvs);
      final night = _BMesh(1, tint: true)..colour = 0xFFB8D4FF;
      night.face(faceAt, V(0, 0, 1), uv: uvs);
      finishes['building:screen'] ??= buildingFinish('stucco', 0xFF30343C);
      screenInfo = {
        'picture': 'screen',
        'size': [round4(sx1 - sx0), round4(sy1 - sy0)],
      };
      screenParts.addAll([
        RoomPart(
          '${b.id}_screen',
          mesh: day.build(),
          material: 'building:screen',
          extras: {
            ...screenInfo,
            'state': 'lit',
            'litWhen': false,
            if (b.lit) 'visible': false,
          },
        ),
        RoomPart(
          '${b.id}_screen_lit',
          mesh: night.build(),
          material: 'glow',
          extras: {
            ...screenInfo,
            'state': 'lit',
            'litWhen': true,
            if (!b.lit) 'visible': false,
          },
        ),
      ]);
    }

    // A fire escape down the right side: a landing at each upper floor,
    // a flight up between each two, a ladder down from the first.
    if (b.fireEscape && b.floors >= 3 && !p.stairs && !rounded && !containers) {
      final (_, x1, zb, zf) = p.body(1);
      final mz = (zb + zf) / 2;
      final half = math.min(1.7, (zf - zb) / 2 - 0.4);
      final xo = x1 + 1.1;
      final m = metal();
      for (var f = 1; f < b.floors; f++) {
        final y = f * s;
        m.box(x1, y - 0.06, mz - half, xo, y, mz + half, under: true);
        // (Its railing: posts, a top rail, a middle rail.)
        for (final (za, zc) in [(mz - half, mz + half)]) {
          m.box(xo - 0.05, y + 0.95, za, xo, y + 1.0, zc);
          m.box(xo - 0.05, y + 0.5, za, xo, y + 0.54, zc);
          for (var k = 0; k <= 4; k++) {
            final z = za + (zc - za) * k / 4;
            m.box(xo - 0.05, y, z - 0.025, xo, y + 1.0, z + 0.025);
          }
        }
        for (final z in [mz - half, mz + half - 0.05]) {
          m.box(x1, y + 0.95, z, xo, y + 1.0, z + 0.05);
        }
        // (The flight up to the next landing, along its outer half.)
        if (f + 1 < b.floors) {
          final steps = (s / 0.24).ceil();
          final up = f.isOdd;
          for (var k = 0; k < steps; k++) {
            final t0 = k / steps, t1 = (k + 1) / steps;
            final za = up
                ? mz - half + 2 * half * t0
                : mz + half - 2 * half * t1;
            final zc = za + 2 * half / steps;
            final yy = y + s * t1;
            m.box(x1 + 0.55, yy - 0.04, za, xo - 0.06, yy, zc, under: true);
          }
          // (Its stringer.)
          final (zs0, zs1) = up
              ? (mz - half, mz + half)
              : (mz + half, mz - half);
          m.face([
            V(xo - 0.05, y, zs0),
            V(xo - 0.05, y + s, zs1),
            V(xo - 0.05, y + s + 0.12, zs1),
            V(xo - 0.05, y + 0.12, zs0),
          ], V(1, 0, 0));
        }
      }
      // (The ladder from the first landing, stopping well over the
      // ground.)
      final lz = mz + half - 0.5, ly0 = 2.2, ly1 = s;
      for (final z in [lz - 0.22, lz + 0.22]) {
        m.box(xo - 0.35, ly0, z - 0.025, xo - 0.3, ly1, z + 0.025);
      }
      for (var y = ly0 + 0.15; y < ly1; y += 0.3) {
        m.box(xo - 0.35, y, lz - 0.22, xo - 0.3, y + 0.04, lz + 0.22);
      }
    }

    // Outside walkways, their railings, and the posts at their ends.
    if (p.walkways) {
      final (_, _, _, zw) = p.body(1);
      final (_, _, _, z0f) = p.body(0);
      final zEdge = p.front;
      // (Down to the lowest ground under it, as the walls go.)
      concrete.box(-w / 2, foot, math.min(zw, z0f), w / 2, 0.12, zEdge);
      for (var f = 1; f < b.floors; f++) {
        final y = f * s;
        concrete.box(-w / 2, y - 0.22, zw, w / 2, y, zEdge, under: true);
        trim.box(-w / 2, y, zEdge - 0.1, w / 2, y + 1.05, zEdge);
        trim.box(-w / 2, y, zw, -w / 2 + 0.1, y + 1.05, zEdge);
      }
      for (final x in [-w / 2, w / 2 - 0.3]) {
        wall.box(x, 0, zEdge - 0.35, x + 0.3, top, zEdge - 0.05);
      }
    }

    // Side stairs: two flights a floor, up from the walkway to a landing
    // at the back and on up to the walkway above.
    if (p.stairs) {
      final (_, xb, _, zw) = p.body(1);
      final steps = ((s / 2) / 0.19).ceil();
      final rise = s / 2 / steps, run = 0.28;
      final rr = steps * run;
      final ax0 = xb + 0.05, ax1 = xb + 1.1, bx0 = xb + 1.2, bx1 = w / 2 - 0.05;
      for (var f = 0; f + 1 < b.floors; f++) {
        final y = f * s;
        for (var k = 0; k < steps; k++) {
          // (Flight A: back, away from the walkway.)
          final za = zw - (k + 1) * run, ya = y + (k + 1) * rise;
          concrete.box(ax0, ya - 0.2, za, ax1, ya, za + run, under: true);
          // (Flight B: forward again, to the floor above.)
          final zb2 = zw - rr + k * run, yb = y + s / 2 + (k + 1) * rise;
          concrete.box(bx0, yb - 0.2, zb2, bx1, yb, zb2 + run, under: true);
        }
        final yl = y + s / 2;
        concrete.box(
          ax0,
          yl - 0.22,
          zw - rr - 1.1,
          bx1,
          yl,
          zw - rr,
          under: true,
        );
        // (Railings: round the landing, outside flight B.)
        trim.box(ax0, yl, zw - rr - 1.1, bx1, yl + 1.0, zw - rr - 1.02);
        trim.box(bx1 - 0.06, yl, zw - rr - 1.1, bx1, yl + 1.0, zw - rr);
        trim.face([
          V(bx1, y + s / 2, zw - rr),
          V(bx1, y + s, zw),
          V(bx1, y + s + 1.0, zw),
          V(bx1, y + s / 2 + 1.0, zw - rr),
        ], V(1, 0, 0));
      }
    }

    // Beam ends under the roof line, front and back.
    if (b.beams && !containers) {
      final timber = fin('boards', 0xFF6E4A2E);
      final (x0, x1, zb, zf) = p.body(b.floors - 1);
      final y = top - 0.45;
      final n = math.max(1, ((x1 - x0) / 1.3).floor());
      for (var k = 0; k < n; k++) {
        final x = x0 + (x1 - x0) * (k + 0.5) / n;
        timber.box(x - 0.1, y, zf - 0.1, x + 0.1, y + 0.2, zf + 0.5);
        timber.box(x - 0.1, y, zb - 0.5, x + 0.1, y + 0.2, zb + 0.1);
      }
    }

    // The roof.
    final zB = -dz / 2, zF = p.front, hz = (zF - zB) / 2, cz = (zF + zB) / 2;
    final kind = containers
        ? null
        : rounded &&
              (b.roof == BuildingRoof.pitched || b.roof == BuildingRoof.shed)
        ? BuildingRoof.flat
        : b.roof;
    // (Rooftop clutter on a flat roof: a water tank on legs at the back,
    // two air-conditioning units.)
    void clutter() {
      if (!b.clutter) return;
      final (x0, x1, zb, zf) = p.body(b.floors - 1);
      final tx = x0 + 2.0, tz = zb + 1.8;
      for (final (lx, lz) in [
        (-0.6, -0.6),
        (0.6, -0.6),
        (0.6, 0.6),
        (-0.6, 0.6),
      ]) {
        concrete.box(
          tx + lx - 0.06,
          top,
          tz + lz - 0.06,
          tx + lx + 0.06,
          top + 0.9,
          tz + lz + 0.06,
        );
      }
      final tank = fin('sheet', 0xFFCCD0C8);
      const th = 1.5;
      lathe(
        tx,
        tz,
        0.85,
        0.85,
        [(top + 0.9, 1), (top + 0.9 + th, 1)],
        10,
        centre: V(tx, top + 1.6, tz),
        pick: (_, _) => tank,
        flat: true,
      );
      lathe(
        tx,
        tz,
        0.85,
        0.85,
        [(top + 0.9 + th, 1), (top + 0.9 + th + 0.15, 0)],
        10,
        centre: V(tx, top, tz),
        pick: (_, _) => tank,
        flat: true,
      );
      height = math.max(height, top + 0.9 + th + 0.15);
      final unit = fin('cast', 0xFFD8D6D0);
      for (var k = 0; k < 2; k++) {
        final ux = x1 - 1.6 - k * 1.3, uz = zf - 1.6;
        unit.box(ux - 0.5, top, uz - 0.35, ux + 0.5, top + 0.7, uz + 0.35);
        // (Its fan's grille.)
        concrete.face([
          V(ux - 0.3, top + 0.12, uz + 0.36),
          V(ux + 0.3, top + 0.12, uz + 0.36),
          V(ux + 0.3, top + 0.58, uz + 0.36),
          V(ux - 0.3, top + 0.58, uz + 0.36),
        ], V(0, 0, 1));
      }
    }

    if (containers) {
      // (Each container's top where none stands on it, and its underside
      // where it reaches past the one below.)
      List<(double, double)> minus(double a, double c, (double, double)? o) {
        if (o == null) return [(a, c)];
        final (oa, oc) = o;
        return [
          if (math.min(c, oa) - a > 0.01) (a, math.min(c, oa)),
          if (c - math.max(a, oc) > 0.01) (math.max(a, oc), c),
        ];
      }

      for (var f = 0; f < b.floors; f++) {
        final (x0, x1, zb, zf) = p.body(f);
        final y1 = (f + 1) * s;
        final over = f + 1 < b.floors ? p.body(f + 1) : null;
        for (final (a, c) in minus(
          x0,
          x1,
          over == null ? null : (over.$1, over.$2),
        )) {
          roof().face([
            V(a, y1, zb),
            V(c, y1, zb),
            V(c, y1, zf),
            V(a, y1, zf),
          ], V(0, 1, 0));
        }
        if (f > 0) {
          final under = p.body(f - 1);
          wall = fin(b.wall.tile, colours[f % colours.length]);
          for (final (a, c) in minus(x0, x1, (under.$1, under.$2))) {
            wall.face([
              V(a, f * s, zb),
              V(c, f * s, zb),
              V(c, f * s, zf),
              V(a, f * s, zf),
            ], V(0, -1, 0));
          }
          wall = fin(b.wall.tile, b.colour);
        }
      }
    } else {
      switch (kind!) {
        case BuildingRoof.flat:
          const t = 0.22, ph = _parapet;
          if (rounded) {
            roof().face([
              for (final (x, z) in ring) V(x, top + 0.02, z),
            ], V(0, 1, 0));
            final inner = _outline(w / 2 - t, hdR - t, r - t, cz: mz);
            final out = _outline(w / 2 + 0.03, hdR + 0.03, r + 0.03, cz: mz);
            ringWall(ring, [top, top + ph], (_, _) => wall, cz: mz);
            ringWall(
              inner,
              [top, top + ph],
              (_, _) => wall,
              cz: mz,
              inward: true,
            );
            ringWall(out, [top + ph, top + ph + 0.06], (_, _) => trim, cz: mz);
            final capIn = _outline(
              w / 2 - t - 0.03,
              hdR - t - 0.03,
              r - t - 0.03,
              cz: mz,
            );
            ringFlat(out, capIn, top + ph + 0.06, trim, cz: mz);
          } else {
            // (Inside the walls: its sides would lie on theirs.)
            roof().box(
              -w / 2 + 0.06,
              top - 0.2,
              zB + 0.06,
              w / 2 - 0.06,
              top + 0.02,
              zF - 0.06,
            );
            // (Outside stairs up the right side to the roof: solid steps
            // from the front back, a gap in the parapet where they come
            // up.)
            var gap = (0.0, 0.0);
            if (b.roofStairs) {
              final steps = (top / 0.2).ceil();
              final run = math.min(0.3, (zF - zB - 1.2) / steps);
              final rise = top / steps;
              final sx0 = w / 2, sx1 = w / 2 + 1.0;
              for (var k = 0; k < steps; k++) {
                final z1 = zF - 0.2 - k * run, z0 = z1 - run;
                wall.box(sx0, foot, z0, sx1, (k + 1) * rise, z1);
              }
              final zt = zF - 0.2 - steps * run;
              // (The landing at the top.)
              wall.box(sx0, foot, zt - 0.9, sx1, top, zt);
              trim.box(sx1 - 0.15, top, zt - 0.9, sx1, top + 0.8, zt);
              gap = (zt - 0.9, zt);
            }
            // (The parapet and its cap.)
            final (g0, g1) = gap;
            for (final (a0, c0, a1, c1) in [
              (-w / 2, zB, w / 2, zB + t),
              (-w / 2, zF - t, w / 2, zF),
              (-w / 2, zB + t, -w / 2 + t, zF - t),
              if (g1 > g0) ...[
                (w / 2 - t, zB + t, w / 2, g0),
                (w / 2 - t, g1, w / 2, zF - t),
              ] else
                (w / 2 - t, zB + t, w / 2, zF - t),
            ]) {
              if (c1 - c0 < 0.05) continue;
              wall.box(a0, top, c0, a1, top + ph, c1);
              trim.box(
                a0 - 0.03,
                top + ph,
                c0 - 0.03,
                a1 + 0.03,
                top + ph + 0.06,
                c1 + 0.03,
              );
            }
          }
          height = top + ph + 0.06;
          if (p.clockTower) height = top + BuildingPlan.towerUp + 0.3;
          roofFence();
          // (A crown: a band round the parapet, lit at night.)
          if (b.crown) {
            final cy0 = top + 0.18, cy1 = top + 0.58;
            final band = rounded
                ? _outline(w / 2 + 0.02, hdR + 0.02, r + 0.02, cz: mz)
                : _outline(w / 2 + 0.02, (zF - zB) / 2 + 0.02, 0, cz: cz);
            final along = ringLengths(band);
            for (final (m, off) in [(accent, 0.0), (lit, 0.01)]) {
              if (identical(m, lit)) lit.colour = 0xFFFFF2C8;
              final o2 = band;
              for (var k = 0; k < o2.length; k++) {
                final (ax, az) = o2[k];
                final (bx, bz) = o2[(k + 1) % o2.length];
                final nx = bz - az, nz = -(bx - ax);
                final nn = V(nx, 0, nz);
                if (nn.length2 < 1e-12) continue;
                nn.normalize();
                if (nn.dot(
                      V((ax + bx) / 2, 0, (az + bz) / 2 - (rounded ? mz : cz)),
                    ) <
                    0) {
                  nn.negate();
                }
                m.face(
                  [
                    V(ax, cy0, az) + nn * off,
                    V(bx, cy0, bz) + nn * off,
                    V(bx, cy1, bz) + nn * off,
                    V(ax, cy1, az) + nn * off,
                  ],
                  nn,
                  // (The lit band: plain light.)
                  uv: identical(m, lit)
                      ? null
                      : [
                          (along[k], -cy0),
                          (along[k + 1], -cy0),
                          (along[k + 1], -cy1),
                          (along[k], -cy1),
                        ],
                );
              }
            }
          }
          clutter();
        case BuildingRoof.pitched:
          const o = 0.4;
          final tn = math.tan(28 * math.pi / 180);
          final ridge = top + hz * tn;
          final eave = top - o * tn;
          for (final sgn in [1.0, -1.0]) {
            final e = V(0, eave, cz + sgn * (hz + o));
            final n = V(
              0,
              math.cos(28 * math.pi / 180),
              sgn * math.sin(28 * math.pi / 180),
            );
            final pts = [
              V(-w / 2 - o, ridge, cz),
              V(w / 2 + o, ridge, cz),
              V(w / 2 + o, e.y, e.z),
              V(-w / 2 - o, e.y, e.z),
            ];
            roof().face(pts, n);
            trim.face([for (final q in pts) q - V(0, 0.08, 0)], -n);
            // (The fascia board along the eave.)
            trim.box(
              -w / 2 - o,
              e.y - 0.2,
              e.z - (sgn > 0 ? 0.05 : 0),
              w / 2 + o,
              e.y,
              e.z + (sgn > 0 ? 0 : 0.05),
            );
          }
          // (The gable ends.)
          for (final sx in [-w / 2, w / 2]) {
            wall.face([
              V(sx, top, zB),
              V(sx, top, zF),
              V(sx, ridge - 0.08, cz),
            ], V(sx.sign, 0, 0));
          }
          height = ridge;
        case BuildingRoof.shed:
          const o = 0.35;
          final slope = math.tan(10 * math.pi / 180);
          final yFront = top, yBack = top + (zF - zB + o) * slope;
          final n = V(0, 1, 0)..z = slope;
          n.normalize();
          final pts = [
            V(-w / 2 - o, yBack, zB - o * 0.3),
            V(w / 2 + o, yBack, zB - o * 0.3),
            V(w / 2 + o, yFront - o * slope, zF + o),
            V(-w / 2 - o, yFront - o * slope, zF + o),
          ];
          roof().face(pts, n);
          trim.face([for (final q in pts) q - V(0, 0.08, 0)], -n);
          final yb = top + (zF - zB) * slope;
          wall.face([
            V(-w / 2, top, zB),
            V(w / 2, top, zB),
            V(w / 2, yb, zB),
            V(-w / 2, yb, zB),
          ], V(0, 0, -1));
          for (final sx in [-w / 2, w / 2]) {
            wall.face([
              V(sx, top, zB),
              V(sx, top, zF),
              V(sx, yb, zB),
            ], V(sx.sign, 0, 0));
          }
          height = yBack;
        case BuildingRoof.round:
          // A rounded edge (a quarter round all round), the top flat.
          final rr = rounded
              ? math.min(1.4, r - 0.05)
              : math.min(1.4, math.min(w / 2, hz) * 0.5);
          final rows = <List<(double, double)>>[];
          final ys = <double>[];
          for (var k = 0; k <= 4; k++) {
            final t = k / 4 * math.pi / 2;
            final inset = rr * (1 - math.cos(t));
            rows.add(
              _outline(
                w / 2 - inset,
                (rounded ? hdR : hz) - inset,
                rounded ? r - inset : 0,
                cz: rounded ? mz : cz,
              ),
            );
            ys.add(top + rr * math.sin(t));
          }
          final along = ringLengths(rows.first);
          grid(
            [
              for (var k = 0; k < rows.length; k++)
                [for (final (x, z) in rows[k]) V(x, ys[k], z)],
            ],
            closed: true,
            centre: V(0, top, rounded ? mz : cz),
            flat: !rounded,
            pick: (_, _) => wall,
            uv: (i, j) => (along[j], -ys[i] - i * rr * 0.4),
          );
          roof().face([
            for (final (x, z) in rows.last) V(x, top + rr, z),
          ], V(0, 1, 0));
          height = top + rr;
        case BuildingRoof.overhang:
          // A big rounded roof over the walls (thatch, sod, shingles):
          // squarish ovals rising and closing in, a lip at the eave, a
          // soffit under it.
          const o = 0.85, n = 32;
          final hw = w / 2, hd = rounded ? hdR : hz, zc = rounded ? mz : cz;
          final eave = top - 0.35;
          final rise = (math.min(hw, hd) * 0.75).clamp(1.3, 3.2);
          final small = math.min(hw, hd) + o;
          final rings = <List<(double, double)>>[];
          final ys = <double>[];
          rings.add(_oval(hw + o - 0.1, hd + o - 0.1, n, cz: zc, power: 6));
          ys.add(eave - 0.3);
          for (var k = 0; k <= 6; k++) {
            final t = k / 6 * math.pi / 2;
            final inset = small * (1 - math.cos(t)) * 0.94;
            rings.add(
              _oval(
                hw + o - inset,
                hd + o - inset,
                n,
                cz: zc,
                power: 6 - k * 0.5,
              ),
            );
            ys.add(eave + rise * math.sin(t));
          }
          final rm = roof();
          grid(
            [
              for (var k = 0; k < rings.length; k++)
                [for (final (x, z) in rings[k]) V(x, ys[k], z)],
            ],
            closed: true,
            centre: V(0, eave - rise * 0.6, zc),
            pick: (_, _) => rm,
            uv: (i, j) => (j / n * (hw + hd) * 3.2, -i * rise * 0.45),
          );
          rm.face([
            for (final (x, z) in rings.last) V(x, ys.last, z),
          ], V(0, 1, 0));
          // (The soffit, from inside the walls out to the lip.)
          ringFlat(
            _oval(hw * 0.6, hd * 0.6, n, cz: zc, power: 6),
            rings.first,
            eave - 0.3,
            trim,
            up: false,
            cz: zc,
          );
          height = eave + rise;
      }
    }
  } else if (b.form == BuildingForm.walled) {
    // A walled compound: a wall round the footprint with a coping (and
    // merlons on top with rooftop clutter on), a gate in its front
    // between two posts, its leaves shut or swung open, round towers at
    // its corners with slit windows and caps.
    const t = BuildingPlan.wallThick;
    final h = (b.floors * s).clamp(2.0, 12.0);
    final hw = w / 2, hd = dz / 2, g = p.gate / 2;
    final gateTop = math.min(h - 0.3, 3.4);
    void run(double x0, double z0, double x1, double z1) {
      if (x1 - x0 < 0.02 || z1 - z0 < 0.02) return;
      wall.box(x0, foot, z0, x1, h, z1);
      trim.box(x0 - 0.04, h, z0 - 0.04, x1 + 0.04, h + 0.1, z1 + 0.04);
      if (b.clutter) {
        // (Merlons along its top.)
        final along = x1 - x0 > z1 - z0;
        final len = along ? x1 - x0 : z1 - z0;
        final n = (len / 1.0).floor();
        for (var k = 0; k < n; k += 2) {
          final a0 = (along ? x0 : z0) + len * k / n;
          final a1 = a0 + len / n;
          if (along) {
            wall.box(a0, h + 0.1, z0, a1, h + 0.6, z1);
          } else {
            wall.box(x0, h + 0.1, a0, x1, h + 0.6, a1);
          }
        }
      }
    }

    // (A wall with a gate of its own is left open for it.)
    BuildingDoor? gateIn(DoorSide side) =>
        others.where((o) => o.side == side).firstOrNull;
    if (gateIn(DoorSide.back) case final o?) {
      run(-hw, -hd, -o.width / 2 - 0.25, -hd + t);
      run(o.width / 2 + 0.25, -hd, hw, -hd + t);
    } else {
      run(-hw, -hd, hw, -hd + t);
    }
    for (final (side, x0, x1) in [
      (DoorSide.left, -hw, -hw + t),
      (DoorSide.right, hw - t, hw),
    ]) {
      if (gateIn(side) case final o?) {
        run(x0, -hd + t, x1, -o.width / 2 - 0.25);
        run(x0, o.width / 2 + 0.25, x1, hd);
      } else {
        run(x0, -hd + t, x1, hd);
      }
    }
    run(-hw + t, hd - t, -g - 0.25, hd);
    run(g + 0.25, hd - t, hw - t, hd);
    // (Over the gate: the wall above its lintel.)
    if (h - gateTop > 0.2) {
      wall.box(-g - 0.25, gateTop, hd - t, g + 0.25, h, hd);
      trim.box(-g - 0.29, h, hd - t - 0.04, g + 0.29, h + 0.1, hd + 0.04);
    }
    accent.box(
      -g - 0.3,
      gateTop - 0.25,
      hd - t - 0.05,
      g + 0.3,
      gateTop,
      hd + 0.05,
      under: true,
    );
    // (The gate's posts.)
    for (final x in [-g - 0.25, g + 0.25]) {
      accent.box(x - 0.28, foot, hd - t - 0.12, x + 0.28, h + 0.35, hd + 0.12);
      trim.box(
        x - 0.33,
        h + 0.35,
        hd - t - 0.17,
        x + 0.33,
        h + 0.45,
        hd + 0.17,
      );
    }
    // (Its leaves: shut across it, or swung in against the wall.)
    final leaf = fin('boards', b.accent);
    if (b.shutter == ShutterState.closed) {
      leaf.box(-g, 0, hd - t / 2 - 0.05, g, gateTop - 0.25, hd - t / 2 + 0.05);
    } else if (b.shutter == ShutterState.open) {
      for (final sg in [-1.0, 1.0]) {
        final x = sg * (g + 0.05);
        leaf.box(
          math.min(x, x - sg * 0.1),
          0,
          hd - t - g,
          math.max(x, x - sg * 0.1),
          gateTop - 0.25,
          hd - t,
        );
      }
    }
    // (Its other gates: as the front's, their posts, lintel and leaves.)
    for (final o in others) {
      final g = o.width / 2;
      void box(
        _BMesh m,
        double a0,
        double y0,
        double o0,
        double a1,
        double y1,
        double o1, {
        bool under = false,
      }) {
        final (x0, z0) = o.side.place(a0, o0);
        final (x1, z1) = o.side.place(a1, o1);
        m.box(
          o.x + math.min(x0, x1),
          y0,
          o.z + math.min(z0, z1),
          o.x + math.max(x0, x1),
          y1,
          o.z + math.max(z0, z1),
          under: under,
        );
      }

      if (h - gateTop > 0.2) {
        box(wall, -g - 0.25, gateTop, -t, g + 0.25, h, 0);
        box(trim, -g - 0.29, h, -t - 0.04, g + 0.29, h + 0.1, 0.04);
      }
      box(
        accent,
        -g - 0.3,
        gateTop - 0.25,
        -t - 0.05,
        g + 0.3,
        gateTop,
        0.05,
        under: true,
      );
      for (final a in [-g - 0.25, g + 0.25]) {
        box(accent, a - 0.28, foot, -t - 0.12, a + 0.28, h + 0.35, 0.12);
        box(trim, a - 0.33, h + 0.35, -t - 0.17, a + 0.33, h + 0.45, 0.17);
      }
      if (b.shutter == ShutterState.closed) {
        box(leaf, -g, 0, -t / 2 - 0.05, g, gateTop - 0.25, -t / 2 + 0.05);
      } else if (b.shutter == ShutterState.open) {
        for (final sg in [-1.0, 1.0]) {
          final a = sg * (g + 0.05), c = a - sg * 0.1;
          box(
            leaf,
            math.min(a, c),
            0,
            -t - g,
            math.max(a, c),
            gateTop - 0.25,
            -t,
          );
        }
      }
    }
    // (Its corner towers.)
    if (b.corners) {
      final rr = p.towerR;
      final th = h + 1.4;
      for (final (tx, tz) in p.towers) {
        lathe(
          tx,
          tz,
          rr,
          rr,
          [(foot, 1), (h - 0.9, 1), (h - 0.3, 1), (th, 1)],
          14,
          centre: V(tx, th / 2, tz),
          pick: (i, j) => i == 1 && j % 4 == 1 ? null : wall,
        );
        if (b.roof == BuildingRoof.flat) {
          roof().face([
            for (var k = 13; k >= 0; k--)
              V(
                tx + math.cos(k / 14 * math.pi * 2) * rr,
                th,
                tz + math.sin(k / 14 * math.pi * 2) * rr,
              ),
          ], V(0, 1, 0));
          lathe(
            tx,
            tz,
            rr + 0.06,
            rr + 0.06,
            [(th, 1), (th + 0.12, 1)],
            14,
            centre: V(tx, th, tz),
            pick: (_, _) => trim,
          );
          height = math.max(height, th + 0.12);
        } else {
          final capTop = cap(tx, tz, rr + 0.15, th, roof());
          height = math.max(height, capTop);
        }
      }
    }
    height = math.max(height, h + (b.clutter ? 0.6 : 0.1));
  } else if (b.form == BuildingForm.tower) {
    // A round tower: floors of band windows, a disc on top with windows
    // round its rim, a little dome on it.
    final rad = p.towerRadius;
    const segs = 16;
    final door = doors.firstOrNull;
    final doorZone = door == null ? 0.0 : (door.width / 2 + 0.6) / rad;
    bool doorSeg(int j) {
      final a = (j + 0.5) / segs * math.pi * 2;
      return (a - math.pi / 2).abs() < doorZone;
    }

    lathe(
      0,
      0,
      rad + 0.05,
      rad + 0.05,
      [(foot, 1), (0.25, 1)],
      segs,
      centre: V(0, 0, 0),
      pick: (_, _) => concrete,
    );
    for (var f = 0; f < b.floors; f++) {
      final yf = f * s;
      final ys = [f == 0 ? 0.25 : yf, yf + 0.9, yf + 2.0, (f + 1) * s];
      lathe(
        0,
        0,
        rad,
        rad,
        [for (final y in ys) (y, 1.0)],
        segs,
        centre: V(0, (ys.first + ys.last) / 2, 0),
        pick: (i, j) {
          if (i != 1 || j % 4 == 3 || (f == 0 && doorSeg(j))) return wall;
          final a = (j + 0.5) / segs * math.pi * 2;
          return f == 0 && behindPorch(math.cos(a) * rad, math.sin(a) * rad)
              ? wall
              : null;
        },
      );
      if (f > 0) {
        lathe(
          0,
          0,
          rad + 0.08,
          rad + 0.08,
          [(yf - 0.14, 1), (yf + 0.02, 1)],
          segs,
          centre: V(0, yf, 0),
          pick: (_, _) => trim,
          flat: true,
        );
        lathe(
          0,
          0,
          rad + 0.08,
          rad + 0.08,
          [(yf + 0.02, 1), (yf + 0.02, rad / (rad + 0.08))],
          segs,
          centre: V(0, yf - 50, 0),
          pick: (_, _) => trim,
          flat: true,
        );
      }
    }
    if (door != null) {
      porch(p.porchFront, rad - 0.8, door.width, b.ground != GroundFloor.house);
    }
    otherPorches((o) => rad - 0.8);
    if (b.roof != BuildingRoof.flat) {
      // (A dome cap the tower's width, in the roof colour.)
      lathe(
        0,
        0,
        rad + 0.12,
        rad + 0.12,
        [(top - 0.1, 1), (top + 0.05, 1)],
        segs,
        centre: V(0, top, 0),
        pick: (_, _) => trim,
        flat: true,
      );
      height = cap(0, 0, rad + 0.12, top + 0.05, fin('cast', b.roofColour));
      if (b.clutter) height = antenna(0, height, 0);
    } else {
      // (The disc: its underside, its rim of windows, its top.)
      final rs = rad + 1.1, rd = rad * 0.62;
      lathe(
        0,
        0,
        rad,
        rad,
        [(top - 0.05, 1), (top + 0.35, rs / rad)],
        segs,
        centre: V(0, top + 50, 0),
        pick: (_, _) => trim,
        flat: true,
      );
      lathe(
        0,
        0,
        rs,
        rs,
        [(top + 0.35, 1), (top + 0.75, 1)],
        segs * 2,
        centre: V(0, top + 0.55, 0),
        pick: (_, j) => j.isEven ? null : trim,
        flat: true,
      );
      lathe(
        0,
        0,
        rs,
        rs,
        [(top + 0.75, 1), (top + 0.75, rd / rs)],
        segs,
        centre: V(0, top - 50, 0),
        pick: (_, _) => trim,
        flat: true,
      );
      height = cap(0, 0, rd, top + 0.75, fin('cast', b.roofColour));
      if (b.clutter) height = antenna(0, height, 0);
    }
  } else if (b.form == BuildingForm.arch) {
    // An arch hut: a half barrel front to back, its front flat with the
    // door and windows (or all glass), its back plain.
    final (rx, ry) = p.arch;
    const segs = 14;
    final section = [
      (rx, foot),
      for (var k = 0; k <= segs; k++)
        (math.cos(k / segs * math.pi) * rx, math.sin(k / segs * math.pi) * ry),
      (-rx, foot),
    ];
    final along = [0.0];
    for (var k = 1; k < section.length; k++) {
      final (ax, ay) = section[k - 1];
      final (bx, by) = section[k];
      along.add(
        along.last + math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2)),
      );
    }
    final zs = [for (var k = 0; k <= 4; k++) -dz / 2 + dz * k / 4];
    grid(
      [
        for (final z in zs) [for (final (x, y) in section) V(x, y, z)],
      ],
      closed: false,
      centre: V(0, 0, 0),
      pick: (_, _) => wall,
      // (Its ribs run round the arch.)
      uv: (i, j) => (zs[i], -along[j]),
    );
    final band = _BMesh(concrete.metres)
      ..box(-rx - 0.06, foot, -dz / 2 - 0.06, rx + 0.06, 0.15, dz / 2 + 0.06);
    footBand(
      band,
      [
        for (final o in doors)
          _DoorGap(
            o.x - o.width / 2 - _DoorGap.past,
            o.x + o.width / 2 + _DoorGap.past,
            dz / 2 - 0.14 - _DoorGap.past,
          ),
        for (final o in others)
          if (!p.porchOn(o.side)) _DoorGap.at(o, 0.14),
      ],
      dz / 2,
      0.06,
      0.15,
    );
    // (The rim round each end.)
    for (final ze in [dz / 2, -dz / 2]) {
      final n = V(0, 0, ze.sign);
      for (var k = 1; k + 2 < section.length; k++) {
        final (ax, ay) = section[k];
        final (bx, by) = section[k + 1];
        final ka = 1 + 0.16 / rx, kb = 1 + 0.16 / ry;
        trim.face([
          V(ax, ay, ze + ze.sign * 0.02),
          V(bx, by, ze + ze.sign * 0.02),
          V(bx * ka, by * kb, ze + ze.sign * 0.02),
          V(ax * ka, ay * kb, ze + ze.sign * 0.02),
        ], n);
      }
    }
    List<Vector3> inArch(List<Vector3> pts) => _clipConvex(pts, section);
    // (The back: plain, or with a door in it.)
    if (others.any((o) => o.side == DoorSide.back)) {
      final from = V(rx, 0, -dz / 2);
      facade(
        from,
        V(-1, 0, 0),
        V(0, 0, -1),
        rx * 2,
        foot,
        ry,
        withDoor(DoorSide.back, from, const []),
        clip: inArch,
      );
    } else {
      wall.face([
        for (final (x, y) in section.reversed) V(x, y, -dz / 2),
      ], V(0, 0, -1));
    }
    // (In to where the roof is over the porch's top.)
    otherPorches(
      (o) => rx * math.sqrt(math.max(0, 1 - math.pow(2.7 / ry, 2))) - 0.15,
    );
    final door = doors.firstOrNull;
    final glassy =
        b.ground == GroundFloor.shop || b.ground == GroundFloor.lobby;
    if (glassy) {
      // An all-glass front in a frame of bars, the door in its middle.
      const inset = 0.3;
      final inner = [
        for (final (x, y) in section.skip(1).take(segs + 1))
          (x * (1 - inset / rx), math.max(0.0, y * (1 - inset / ry))),
      ];
      final ring = [for (final (x, y) in section) V(x, y, dz / 2)];
      for (var k = 1; k + 2 < section.length; k++) {
        final (ix0, iy0) = inner[k - 1];
        final (ix1, iy1) = inner[k];
        wall.face([
          ring[k],
          ring[k + 1],
          V(ix1, iy1, dz / 2),
          V(ix0, iy0, dz / 2),
        ], V(0, 0, 1));
      }
      wall.face([
        V(rx, foot, dz / 2),
        V(-rx, foot, dz / 2),
        V(-rx, 0, dz / 2),
        V(rx, 0, dz / 2),
      ], V(0, 0, 1));
      pane([for (final (x, y) in inner) V(x, y, dz / 2 - 0.12)], V(0, 0, 1));
      final bars = <List<Vector3>>[];
      for (var x = -rx + 1.2; x < rx - 0.6; x += 1.2) {
        bars.add([
          V(x - 0.04, 0, 0),
          V(x + 0.04, 0, 0),
          V(x + 0.04, ry, 0),
          V(x - 0.04, ry, 0),
        ]);
      }
      bars.add([
        V(-rx, 2.4, 0),
        V(rx, 2.4, 0),
        V(rx, 2.48, 0),
        V(-rx, 2.48, 0),
      ]);
      final innerShape = [(rx, 0.0), ...inner, (-rx, 0.0)];
      for (final bar in bars) {
        final q = _clipConvex(bar, innerShape);
        if (q.length >= 3) {
          accent.face([
            for (final v in q) V(v.x, v.y, dz / 2 - 0.1),
          ], V(0, 0, 1));
        }
      }
    } else {
      final openings = <_Opening>[];
      if (door != null) {
        openings.add(
          _Opening(
            rx - door.width / 2,
            rx + door.width / 2,
            0,
            b.arches ? 2.45 : 2.1,
            'door',
            b.arches,
          ),
        );
      }
      for (var f = 0; f < b.floors; f++) {
        for (final x in [rx * 0.5, -rx * 0.5, if (f > 0) 0.0]) {
          final y1 = f * s + 2.2;
          final room =
              ry *
              math.sqrt(math.max(0, 1 - math.pow((x.abs() + 0.7) / rx, 2)));
          if (room < y1 + 0.2 || (x.abs() < 1.4 && f == 0)) continue;
          openings.add(
            _Opening(
              rx + x - 0.6,
              rx + x + 0.6,
              f * s + 0.9,
              y1,
              'window',
              b.arches,
            ),
          );
        }
      }
      facade(
        V(-rx, 0, dz / 2),
        V(1, 0, 0),
        V(0, 0, 1),
        rx * 2,
        foot,
        ry,
        openings,
        clip: inArch,
      );
    }
    height = ry;
  } else {
    // A dome, a half-dome against a flat back wall, or a cone dome:
    // rings rising and closing in, band windows round them, an arched
    // porch door, a little turret and an antenna.
    final (rx, rz, mz, h) = p.dome;
    final half = b.form == BuildingForm.halfDome;
    final cone = b.form == BuildingForm.cone;
    double k(double y) {
      if (y <= 0) return 1;
      final t = math.min(1.0, y / h);
      return cone
          ? math.pow(1 - math.pow(t, 1.3), 0.8).toDouble()
          : math.sqrt(math.max(0, 1 - t * t));
    }

    final ys = <double>[foot, 0.25, 0.75];
    final bands = <(double, double)>[];
    final capMesh = fin('cast', b.roofColour);
    for (var f = 0; f < b.floors; f++) {
      final sill = f * s + 0.9, head = f * s + 2.0;
      if (head < h && k(head) >= 0.45) {
        ys.addAll([sill, head]);
        bands.add((sill, head));
      }
    }
    for (var a = 10; a <= 90; a += 10) {
      final y = cone ? h * a / 90 : h * math.sin(a * math.pi / 180);
      final inBand = bands.any((q) => y > q.$1 - 0.1 && y < q.$2 + 0.1);
      if ((ys.every((q) => (q - y).abs() > 0.25) && !inBand) || a == 90) {
        ys.add(y);
      }
    }
    final lastHead = bands.isEmpty ? 0.75 : bands.last.$2;
    final capFrom = math.max(h * 0.8, lastHead + 0.3);
    ys.removeWhere((y) => y > capFrom - 0.2 && y < capFrom + 0.2);
    ys
      ..add(capFrom)
      ..sort();
    final segs = half ? 12 : 24;
    final door = doors.firstOrNull;
    final doorZone = door == null ? 0.0 : (door.width / 2 + 0.6) / rx;
    lathe(
      0,
      mz,
      rx,
      rz,
      [for (final y in ys) (y, k(y))],
      segs,
      half: half,
      centre: V(0, 0, mz),
      pick: (i, j) {
        final y0 = ys[i], y1 = ys[i + 1];
        if (y1 <= 0.26) return concrete;
        // (A band in the accent colour over the plinth; the top a cap in
        // the roof colour.)
        if (y0 >= capFrom - 1e-6) return capMesh;
        if (y1 <= 0.75 && y0 >= 0.25 - 1e-6) return accent;
        final band = bands.indexWhere(
          (q) => (q.$1 - y0).abs() < 1e-6 && (q.$2 - y1).abs() < 1e-6,
        );
        if (band < 0) return wall;
        final a = (j + 0.5) / segs * (half ? math.pi : math.pi * 2);
        if (band == 0 && (a - math.pi / 2).abs() < doorZone) return wall;
        if (band == 0 && behindPorch(math.cos(a) * rx, mz + math.sin(a) * rz)) {
          return wall;
        }
        return cone ? (j % 3 == 1 ? null : wall) : (j % 4 != 3 ? null : wall);
      },
    );
    // (A ring of ground round its foot.)
    final ring = (rx + 0.4) / rx;
    final ground = _BMesh(concrete.metres);
    lathe(
      0,
      mz,
      rx,
      rz,
      [(foot, ring), (0.15, ring)],
      segs,
      half: half,
      centre: V(0, 0, mz),
      pick: (_, _) => ground,
      flat: true,
    );
    lathe(
      0,
      mz,
      rx,
      rz,
      [(0.15, ring), (0.15, 1)],
      segs,
      half: half,
      centre: V(0, -50, mz),
      pick: (_, _) => ground,
      flat: true,
    );
    // (Not across the way in under its porch: it ends inside its sides.)
    concrete.addPast(ground, [
      if (door != null)
        _DoorGap(
          -door.width / 2 - _DoorGap.past,
          door.width / 2 + _DoorGap.past,
          p.porchFront - 0.25 - _DoorGap.past,
        ),
      for (final o in others)
        if (p.porchOn(o.side)) _DoorGap.at(o, 0.25),
    ]);
    // (In to where the dome is over the porch's top.)
    otherPorches((o) {
      final back = o.side == DoorSide.back;
      final (own, across) = back ? (rz, rx) : (rx, rz);
      final off = o.width / 2 + 0.35 + (back ? 0 : (o.z - mz).abs());
      final kk = k(2.7);
      return own * math.sqrt(math.max(0, kk * kk - math.pow(off / across, 2))) -
          0.15 -
          (back ? mz : 0);
    });
    if (half && others.any((o) => o.side == DoorSide.back)) {
      // (Its flat back with a door in it.)
      final shape = [
        for (final y in ys) (rx * k(y), y),
        for (final y in ys.reversed) (-rx * k(y), y),
      ];
      final from = V(rx, 0, mz);
      facade(
        from,
        V(-1, 0, 0),
        V(0, 0, -1),
        rx * 2,
        foot,
        ys.last,
        withDoor(DoorSide.back, from, const []),
        clip: (pts) => _clipConvex(pts, shape),
      );
    } else if (half) {
      wall.face([
        for (final y in ys) V(rx * k(y), y, mz),
        for (final y in ys.reversed) V(-rx * k(y), y, mz),
      ], V(0, 0, -1));
    }
    if (door != null) {
      porch(
        p.porchFront,
        mz + rz - 1.2,
        door.width,
        b.ground != GroundFloor.house,
      );
    }
    height = h;
    if (b.clutter) {
      // (A turret rising out of the dome, its cap in the roof colour,
      // windows round its front; an antenna on top.)
      final tx = -rx * 0.42, tz = mz + (half ? rz * 0.35 : -rz * 0.1);
      final ts = math.sqrt(
        math.max(0, 1 - math.pow(tx / rx, 2) - math.pow((tz - mz) / rz, 2)),
      );
      final ys0 = cone ? h * (1 - math.pow(1 - ts, 1 / 0.8)) : h * ts;
      final ty = cone ? math.min(ys0, h * 0.7) : ys0;
      final tr = (rx * 0.16).clamp(0.7, 1.4);
      lathe(
        tx,
        tz,
        tr,
        tr,
        [(ty - 0.6, 1), (ty + 0.5, 1), (ty + 1.0, 1), (ty + 1.4, 1)],
        12,
        centre: V(tx, ty, tz),
        pick: (i, j) => i == 1 && j >= 1 && j <= 5 && j != 3 ? null : wall,
      );
      final capTop = cap(
        tx,
        tz,
        tr + 0.08,
        ty + 1.4,
        fin('cast', b.roofColour),
      );
      height = math.max(height, antenna(0, h, mz + (half ? rz * 0.2 : 0)));
      height = math.max(height, capTop);
    }
  }

  // (Faces meeting corner to corner, no hairline cracks between them.)
  final breachBuilds = [
    for (final (k, q) in breaches.indexed)
      () {
        final name = '${b.id}_break_${q.side}_$k';
        return (
          name,
          _breachBuild(d, b, base, q, name, seed + k * 31, finishes),
        );
      }(),
  ];
  _closeSeams([
    ...meshes.values,
    darkGlass,
    lookDay,
    lookDark,
    lookLit,
    for (final (shut, dark, glowIn) in bayDoors) ...[shut, dark, glowIn],
    for (final (_, day, night) in entries) ...[day, night],
    ...steps.values,
    for (final (_, bb) in breachBuilds) ...bb.all,
  ]);
  // The parts: each finish one mesh, the glass and its lit twin (one
  // shown), the sign's picture slot, each door a point.
  final kids = <RoomPart>[];
  for (final e in meshes.entries) {
    if (e.value.isEmpty) continue;
    final glow = e.key == litWindowsMaterial;
    final isGlass = e.key == buildingMaterial('glass', 0xFF46566C);
    kids.add(
      RoomPart(
        glow
            ? '${b.id}_windows_lit'
            : isGlass
            ? '${b.id}_windows'
            : '${b.id}_${e.key.replaceAll(':', '_')}',
        mesh: e.value.build(),
        material: e.key,
        extras: {
          if (glow || isGlass) 'state': 'lit',
          if (glow) 'litWhen': true,
          if (isGlass) 'litWhen': false,
          if ((glow && !b.lit) || (isGlass && b.lit)) 'visible': false,
        },
      ),
    );
  }
  for (final e in steps.entries) {
    kids.add(
      RoomPart(
        '${b.id}_${e.key}_step',
        mesh: e.value.build(),
        material: buildingMaterial('cast', 0xFF9C9890),
        extras: {'step': '$prefix${e.key}'},
      ),
    );
  }
  if (!onTop) {
    final g = _groundSlab(d, b, base);
    if (!g.isEmpty) {
      kids.add(
        RoomPart(
          '${b.id}_ground',
          mesh: g.build(),
          material: buildingMaterial('cast', 0xFF9C9890),
          extras: const {'ground': true},
        ),
      );
    }
  }
  // (The window looks: by day and lit, one shown; those never lit.)
  for (final (m, name, material, litWhen) in [
    (lookDay, 'panes', windowPanesMaterial, false),
    (lookLit, 'panes_lit', windowPanesLitMaterial, true),
    (lookDark, 'panes_dark', windowPanesMaterial, null),
  ]) {
    if (m.isEmpty) continue;
    kids.add(
      RoomPart(
        '${b.id}_$name',
        mesh: m.build(),
        material: material,
        extras: {
          if (litWhen != null) ...{
            'state': 'lit',
            'litWhen': litWhen,
            if (litWhen != b.lit) 'visible': false,
          },
        },
      ),
    );
  }
  if (!darkGlass.isEmpty) {
    kids.add(
      RoomPart(
        '${b.id}_windows_dark',
        mesh: darkGlass.build(),
        material: buildingMaterial('glass', 0xFF46566C),
      ),
    );
  }
  kids.addAll(signParts);
  // (Each service bay's door: shut, open, open and lit; one shown, by
  // its shutter and whether it is lit. A game shows the one it wants.)
  final bayShown = b.shutter != ShutterState.closed;
  for (final (k, (shut, dark, glowIn)) in bayDoors.indexed) {
    final key = '${prefix}bay_${k + 1}';
    kids.addAll([
      RoomPart(
        '${b.id}_${key}_shut',
        mesh: shut.build(),
        material: buildingMaterial('shutter', 0xFFB8BCC0),
        extras: {
          'door': key,
          'state': 'open',
          'openWhen': false,
          if (bayShown) 'visible': false,
        },
      ),
      RoomPart(
        '${b.id}_${key}_open',
        mesh: dark.build(),
        material: buildingMaterial('cast', 0xFF2A2A30),
        extras: {
          'door': key,
          'state': 'open',
          'openWhen': true,
          'litWhen': false,
          if (!bayShown || b.lit) 'visible': false,
        },
      ),
      RoomPart(
        '${b.id}_${key}_open_lit',
        mesh: glowIn.build(),
        material: 'glow',
        extras: {
          'door': key,
          'state': 'open',
          'openWhen': true,
          'litWhen': true,
          if (!bayShown || !b.lit) 'visible': false,
        },
      ),
    ]);
  }
  // (A school entrance: the entry by day and lit, and its doors' leaves,
  // each a node at its hinge.)
  for (final (part, day, night) in entries) {
    for (final (name, mesh, glow) in [
      (part, day, false),
      ('${part}_lit', night, true),
    ]) {
      kids.add(
        RoomPart(
          '${b.id}_$name',
          mesh: mesh.build(),
          material: glow ? 'glow' : buildingMaterial('cast', _entryColour),
          extras: {
            'state': 'lit',
            'litWhen': glow,
            if (glow != b.lit) 'visible': false,
          },
        ),
      );
    }
  }
  for (final l in leaves) {
    final leaf = _leafPart(b, l, prefix, finishes);
    if (l.yaw == 0) {
      kids.add(leaf);
      continue;
    }
    // (In a node turned as its wall is, so the leaf itself turns from 0
    // as the front's do.)
    kids.add(
      RoomPart(
        '${leaf.name}_hinge',
        position: l.hinge.clone(),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), l.yaw),
        children: [leaf],
      ),
    );
  }
  if (clockAt case final at?) kids.addAll(_clockHands(b, at, finishes));
  for (final (name, bb) in breachBuilds) {
    kids.add(_breachPart(name, bb, b.lit));
  }
  // (What does not work well, for a game's AI to read.)
  final missing = marks ? missingDoors(b) : const <(String, DoorSide)>[];
  final breakMarks = <Map<String, Object?>>[
    if (b.breakWalls != BreakWalls.none && !b.form.fronted)
      {
        'kind': 'noBreakWalls',
        'note':
            'a ${b.form.label.toLowerCase()} has curved or solid walls: '
            'none of them break',
      },
    for (final e in bays.entries)
      if (e.value == 0)
        {
          'kind': 'noBay',
          'side': e.key,
          'note':
              'no stretch of plain wall 2 m wide between its openings '
              'on its ${e.key}: nothing there breaks',
        },
    if (breaches.isNotEmpty && b.timbered)
      {
        'kind': 'timberOverHole',
        'note': 'its timber framing stays where it was over a hole',
      },
    if (breaches.isNotEmpty && b.deck)
      {'kind': 'deck', 'note': 'rubble in front of its front lies on its deck'},
    if (leaves.isNotEmpty && b.breakWalls != BreakWalls.none)
      {
        'kind': 'entranceDoors',
        'note':
            'its front doors do not break: they open (each leaf turns at its '
            'hinge)',
      },
    if (bayDoors.isNotEmpty && b.breakWalls != BreakWalls.none)
      {
        'kind': 'bayDoors',
        'note':
            'its service bays\' roll-up doors do not break: a car goes in '
            'through an open one (each shut or open by its parts)',
      },
  ];
  kids.addAll(screenParts);
  final (bx0, bz0, bx1, bz1) = buildingRect(d, b);
  final doorInfo = <Map<String, Object?>>[];
  for (final o in [...doors, ...others]) {
    final room = rooms['$prefix${o.key}'];
    final (rx, ry, rz) = buildingToRoom(d, b, base, o.x, o.y, o.z);
    final info = {
      'door': '$prefix${o.key}',
      'floor': o.floor,
      'width': o.width,
      'room': ?room,
      // (A service bay: its roll-up door's parts, shut and open.)
      if (o.key.startsWith('bay_')) ...{
        'kind': 'bay',
        'height': round4(BuildingPlan.bayHeight(b.storey)),
        // (How far in its floor runs from the door.)
        'depth': round4(math.min(6.5, p.dz - 2.0) - 0.18),
        'shutPart': '${b.id}_$prefix${o.key}_shut',
        'openParts': [
          '${b.id}_$prefix${o.key}_open',
          '${b.id}_$prefix${o.key}_open_lit',
        ],
        'open': b.shutter != ShutterState.closed,
      },
      // (A school entrance's pair of doors: its doorway, its leaves.)
      if (p.entrance &&
          o.floor == 0 &&
          (o.side == DoorSide.front || o.depth > 0)) ...{
        'kind': 'doubleDoor',
        'height': round4(p.entryHeight),
        'depth': round4(o.depth > 0 ? o.depth : p.entryDepth),
        'leaves': [
          for (final side in ['left', 'right'])
            '${b.id}_$prefix${o.key}_leaf_$side',
        ],
        'open': b.shutter == ShutterState.open,
      },
      // (A back or side door: its wall, and its step down to the ground.)
      if (o.side != DoorSide.front) ...{
        'side': o.side.name,
        if (steps.containsKey(o.key))
          'step': {
            'part': '${b.id}_${o.key}_step',
            'drop': round4(drops[o.key]!),
            'rises': doorStep(drops[o.key]!).rises,
            'reach': round4(doorStep(drops[o.key]!).reach),
          },
      },
    };
    var facing = (b.facing.yaw + o.side.yaw) * 180 / math.pi;
    if (o.side != DoorSide.front) {
      if (facing > 180.01) facing -= 360;
      if (facing < -179.99) facing += 360;
    }
    doorInfo.add({
      ...info,
      'position': [round4(rx), round4(ry), round4(rz)],
      'facing': round4(facing),
    });
    kids.add(
      RoomPart(
        '${b.id}_door_${o.key}',
        position: Vector3(o.x, o.y, o.z),
        rotation: o.side == DoorSide.front
            ? null
            : Quaternion.axisAngle(Vector3(0, 1, 0), o.side.yaw),
        extras: info,
      ),
    );
  }
  final (cx, _, cz) = buildingToRoom(d, b, base, 0, 0, 0);
  final extras = <String, Object?>{
    'building': b.toJson(),
    'rect': [round4(bx0), round4(bz0), round4(bx1), round4(bz1)],
    'base': round4(base),
    'height': round4(height),
    'doors': doorInfo,
    'sign': ?signInfo,
    'screen': ?screenInfo,
    if (clockAt != null)
      'clock': {
        'hour': '${b.id}_clock_hour',
        'minute': '${b.id}_clock_minute',
        'shows': _clockShows,
      },
    // (In its own space: solids.dart.)
    'solids': [
      for (final x in buildingSolids(b, foot, prefix: prefix, drops: drops))
        x.toJson(),
    ],
    'states': {'lit': b.lit},
    if (breachBuilds.isNotEmpty)
      'breakWalls': [
        for (final (name, bb) in breachBuilds) {'node': name, ...bb.info},
      ],
    if (breakMarks.isNotEmpty) 'breakMarks': breakMarks,
    if (missing.isNotEmpty) 'doorMarks': _doorMarks(missing),
  };
  return (
    RoomPart(
      'building_${b.id}',
      position: Vector3(cx, base, cz),
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), b.facing.yaw),
      children: kids,
      extras: extras,
    ),
    {...extras, 'base': base, 'height': height},
  );
}

/// The back and side doors asked for that there is no wall for, for a
/// game's AI to read.
List<Map<String, Object?>> _doorMarks(List<(String, DoorSide)> missing) => [
  for (final (prefix, side) in missing)
    {
      'kind': 'noWallForDoor',
      'door': '$prefix${side.name}_door',
      'side': side.name,
      'note':
          'no wall for a door there: a wing or outside stairs stand against '
          'it, or it is too short or too low. It has none on that side',
    },
];

/// A school entrance's entry's colour by day.
const _entryColour = 0xFFA49E92;

/// One leaf of a school entrance's doors: which pair's ([key]), hung at
/// its left or right end, its hinge (at its foot), its size.
class _Leaf {
  const _Leaf(
    this.key, {
    required this.left,
    required this.hinge,
    required this.width,
    required this.height,
    this.yaw = 0,
  });
  final String key;
  final bool left;
  final Vector3 hinge;
  final double width, height;

  /// How far its doorway is turned from the front (radians).
  final double yaw;
}

/// How far an entrance's leaves turn, in from the porch (radians: just
/// short of square, clear of the next pair's).
const _leafAngle = 1.5;

/// Leaf [l] of [b]'s front doors as a node at its hinge: a frame in the
/// accent colour, glass over a kick plate and a push bar, turned in by
/// `openAngle` about its upright axis.
RoomPart _leafPart(
  AreaBuilding b,
  _Leaf l,
  String prefix,
  Map<String, RoomFinish> finishes,
) {
  final name = '${b.id}_$prefix${l.key}_leaf_${l.left ? 'left' : 'right'}';
  final d = l.left ? 1.0 : -1.0;
  _BMesh fin(String tile, int colour) => _BMesh(
    (finishes[buildingMaterial(tile, colour)] ??= buildingFinish(
      tile,
      colour,
    )).metres,
  );
  final frame = fin('cast', b.accent), bar = fin('cast', 0xFFD8DCE0);
  final glass = fin('glass', 0xFF46566C);
  final lit = _BMesh(1, tint: true, plainUv: _litPlainUv);
  void box(_BMesh m, double a, double y0, double c, double y1, double t) =>
      m.box(
        math.min(a * d, c * d),
        y0,
        -t,
        math.max(a * d, c * d),
        y1,
        t,
        under: true,
      );
  final w = l.width, h = l.height;
  const st = 0.09, kick = 0.32, t = 0.025, y = 0.015;
  box(frame, 0, y, st, h, t);
  box(frame, w - st, y, w, h, t);
  box(frame, st, y, w - st, kick, t);
  box(frame, st, h - st, w - st, h, t);
  for (final side in [1.0, -1.0]) {
    final pts = [
      Vector3(st * d, kick, 0.008 * side),
      Vector3((w - st) * d, kick, 0.008 * side),
      Vector3((w - st) * d, h - st, 0.008 * side),
      Vector3(st * d, h - st, 0.008 * side),
    ];
    final n = Vector3(0, 0, side);
    glass.face(pts, n);
    lit.colour = 0xFFFFF0D0;
    lit.face(pts, n);
    // (The push bar, on both faces.)
    final za = 0.03 * side, zb = 0.075 * side;
    bar.box(
      math.min(0.12 * d, (w - 0.12) * d),
      1.0,
      math.min(za, zb),
      math.max(0.12 * d, (w - 0.12) * d),
      1.05,
      math.max(za, zb),
      under: true,
    );
  }
  _closeSeams([frame, glass]);
  _closeSeams([frame, lit]);
  // (Turned in, away from the porch: the left leaf's free end is at +x.)
  final open = _leafAngle * d;
  return RoomPart(
    name,
    position: l.yaw == 0 ? l.hinge.clone() : Vector3.zero(),
    rotation: Quaternion.axisAngle(
      Vector3(0, 1, 0),
      b.shutter == ShutterState.open ? open : 0,
    ),
    extras: {
      'door': '$prefix${l.key}',
      'leaf': l.left ? 'left' : 'right',
      'opens': true,
      'axis': 'Y',
      'openAngle': round4(open),
      'width': round4(w),
      'height': round4(h),
      'open': b.shutter == ShutterState.open,
    },
    children: [
      RoomPart(
        '${name}_frame',
        mesh: frame.build(),
        material: buildingMaterial('cast', b.accent),
      ),
      RoomPart(
        '${name}_bar',
        mesh: bar.build(),
        material: buildingMaterial('cast', 0xFFD8DCE0),
      ),
      RoomPart(
        '${name}_glass',
        mesh: glass.build(),
        material: buildingMaterial('glass', 0xFF46566C),
        extras: {'state': 'lit', 'litWhen': false, if (b.lit) 'visible': false},
      ),
      RoomPart(
        '${name}_glass_lit',
        mesh: lit.build(),
        material: litWindowsMaterial,
        extras: {
          'door': '$prefix${l.key}',
          'state': 'lit',
          'litWhen': true,
          if (!b.lit) 'visible': false,
        },
      ),
    ],
  );
}

/// The time a building's clock shows as built (hours, minutes).
const _clockShows = [8, 25];

/// The two hands of [b]'s clock at [at] (its middle, on its face), each a
/// node turning about its own z: up at 12, clockwise as seen from the
/// front (a negative turn).
List<RoomPart> _clockHands(
  AreaBuilding b,
  Vector3 at,
  Map<String, RoomFinish> finishes,
) {
  const colour = 0xFF3C3E44;
  final material = buildingMaterial('cast', colour);
  final f = finishes[material] ??= buildingFinish('cast', colour);
  final minutes = _clockShows[1] / 60, hours = (_clockShows[0] + minutes) / 12;
  return [
    for (final (name, turn, long, tail, half, z) in [
      ('hour', hours, 0.55, 0.12, 0.05, 0.0),
      ('minute', minutes, 0.86, 0.17, 0.035, 0.015),
    ])
      RoomPart(
        '${b.id}_clock_$name',
        mesh:
            (_BMesh(f.metres)..face([
                  Vector3(-half, -tail, 0),
                  Vector3(half, -tail, 0),
                  Vector3(half * 0.6, long, 0),
                  Vector3(-half * 0.6, long, 0),
                ], Vector3(0, 0, 1)))
                .build(),
        material: material,
        position: at + Vector3(0, 0, z),
        rotation: Quaternion.axisAngle(Vector3(0, 0, 1), -turn * 2 * math.pi),
        extras: {'clock': name, 'axis': 'Z', 'turn': -1},
      ),
  ];
}
