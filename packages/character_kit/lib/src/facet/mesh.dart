import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// Joint names, the same as Puppet Stage's people (every move plays).
const facetJoints = [
  'hips', 'spine', 'chest', 'neck', 'head', //
  'upperArmL', 'lowerArmL', 'handL', 'upperArmR', 'lowerArmR', 'handR',
  'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR',
];

/// Joint numbers (indices into [facetJoints]).
abstract final class FJ {
  static const hips = 0, spine = 1, chest = 2, neck = 3, head = 4;
  static const upperArmL = 5, lowerArmL = 6, handL = 7;
  static const upperLegL = 11, lowerLegL = 12, footL = 13;

  /// Not a joint of the skeleton: a top's tail front, hinged at the hips
  /// and swung up by a lifted thigh (`TailHinge`). The skin makes its
  /// matrix from the hips and the legs as the figure is posed; exports
  /// fold it into the hips.
  static const tailHinge = 17;

  /// The right-side joint of a left-side one (and back).
  static int mirror(int j) => switch (j) {
    >= 5 && <= 7 => j + 3,
    >= 8 && <= 10 => j - 3,
    >= 11 && <= 13 => j + 3,
    >= 14 => j - 3,
    _ => j,
  };
}

/// The pieces of hanging cloth (`cloth.dart`): each is a grid of the
/// garment's own rows and columns, hung from the hips on cloth bones.
enum ClothPanel {
  /// A skirt or tassets (all the way round).
  skirt,

  /// A long coat's skirt (round the back, split up the front).
  coat,

  /// A top's tail below the hips (all the way round).
  tail,
}

/// Where a corner is on a [ClothPanel]'s mesh grid: column [col] (round
/// from the back's middle, or a coat's right front edge), row [row] (0:
/// the top, on the hips). [own]: its place is the grid point's (false: a
/// lining or a plate standing a little off it).
class ClothAt {
  const ClothAt(this.panel, this.col, this.row, {this.own = true});
  final ClothPanel panel;
  final int col, row;
  final bool own;
}

/// Which joints a vertex follows: [a], and [b] by [t] (0..1).
class Wt {
  const Wt(this.a, [this.b = 0, this.t = 0]);
  final int a, b;
  final double t;

  Wt get mirrored => Wt(FJ.mirror(a), FJ.mirror(b), t);
}

/// A rectangle of a texture page in texels of the PS1 page (the clean page
/// is the same layout, finer).
class TexRect {
  const TexRect(this.x, this.y, this.w, this.h);
  final double x, y, w, h;

  /// Texel at ([u], [v]) of the rectangle (0..1 across and down).
  /// (kept a little inside, so filtering never reaches the neighbours).
  (double, double) at(double u, double v) =>
      (x + 0.3 + u * (w - 0.6), y + 0.3 + v * (h - 0.6));
}

/// The light painted into the facets themselves (vertex colours, as PS1
/// models were pre-lit): from the front, above and a little to the
/// figure's right, never darker than [facetShadeFloor].
double facetShade(Vector3 n) {
  final d = n.dot(_bakeLight);
  return d >= 0 ? 0.8 + 0.2 * d : math.max(facetShadeFloor, 0.8 + 0.22 * d);
}

const facetShadeFloor = 0.72;
final _bakeLight = Vector3(-0.28, 0.7, 0.66).normalized();

/// One finished piece: flat-shaded triangles with skin weights. The mesh's
/// colours hold the baked light ([facetShade]) for drawing it unlit.
class FacetMesh {
  FacetMesh(this.mesh, this.joints, this.weights, {this.hangs, this.cloth});
  final Mesh mesh;

  /// Per corner, where it is on a piece of hanging cloth's grid
  /// (`cloth.dart`): 4 numbers each, the panel ([ClothPanel] index; -1:
  /// none), its column and row on the panel's mesh grid, and 1 if its
  /// place is the grid point's own (0: a lining or plate a little off
  /// it); null if no corner is.
  final Int16List? cloth;

  /// Per corner, 1 where it is cloth that hangs (a coat's skirt in the
  /// body: `drape.dart` lets it fall and lie on the legs and the floor);
  /// null if none does.
  final Uint8List? hangs;

  /// 4 joint numbers and 4 weights per vertex.
  final Uint16List joints;
  final Float32List weights;
}

class _Poly {
  _Poly(this.idx, this.uv, this.normals, [this.sort]);
  final List<int> idx;
  final List<double> uv;
  final List<Vector3>? normals;
  final Vector3? sort;
}

/// Builds a faceted mesh from flat polygons: every polygon keeps its own
/// normal (hard planes), corners carry their own texture coordinates.
class FacetBuilder {
  FacetBuilder(this.pageSize);

  /// Where a part puts its see-through pieces (glasses' lenses) while it
  /// is built, when they are to be see-through (`FacetSpec.clear`): a
  /// builder of their own, drawn with a clear surface. Null: into this
  /// one.
  FacetBuilder? clearInto;

  /// Whether it is for pieces a game puts on and takes off on their own
  /// (`equip_pieces.dart`): each whole, whatever else is worn, and a sock
  /// just over the leg that is there without it.
  bool apart = false;

  /// Size of the texture page the texel coordinates are in.
  final double pageSize;

  /// With [sortOut]: each triangle sorts as if it stood [sortOut] metres
  /// further out from [sortFrom] (see `Mesh.sortOffsets`): hair lying
  /// close on the head sorts over the head seen from its side, and
  /// behind it seen from the other.
  Vector3? sortFrom;
  double sortOut = 0;

  /// How much of the way down (from [sortFrom]) a triangle's offset
  /// keeps (0: straight out from the axis below it).
  double sortDown = 1;

  /// Whether a triangle below [sortFrom] sorts at its highest corner.
  bool sortRoot = false;

  /// Polygons added while this is set sort as if they stood that much off
  /// from where they are (a scarf's end lying on a broad back sorts over
  /// it however the back leans). Not with [sortFrom], which sets it for
  /// the whole mesh.
  Vector3? sortBy;
  final _pos = <Vector3>[];
  final _wt = <Wt>[];
  final _shade = <double>[];
  final _hang = <bool>[];
  final _cloth = <ClothAt?>[];
  final _polys = <_Poly>[];

  /// The corner points added so far.
  List<Vector3> get points => List.unmodifiable(_pos);

  int get triangleCount => _polys.fold(0, (n, p) => n + p.idx.length - 2);

  /// A corner point following [w], its baked brightness [shade] (1: none);
  /// [hang]: cloth hanging free ([FacetMesh.hangs]).
  /// [cloth]: where it is on a piece of hanging cloth ([ClothAt]).
  int vert(
    Vector3 p,
    Wt w, {
    double shade = 1,
    bool hang = false,
    ClothAt? cloth,
  }) {
    _pos.add(p.clone());
    _wt.add(w);
    _shade.add(shade);
    _hang.add(hang);
    _cloth.add(cloth);
    return _pos.length - 1;
  }

  /// Marks every corner so far that is on a cloth grid as off its grid
  /// point (a plate built from a copy of the cloth and moved out).
  void clothOffGrid() {
    for (var i = 0; i < _cloth.length; i++) {
      final c = _cloth[i];
      if (c != null) _cloth[i] = ClothAt(c.panel, c.col, c.row, own: false);
    }
  }

  Vector3 pos(int i) => _pos[i];

  /// How many corner points there are so far.
  int get vertCount => _pos.length;

  /// Makes corner point [i] follow [w].
  void setWeight(int i, Wt w) => _wt[i] = w;

  /// Adds everything in [o] (built for the same page).
  void addAll(FacetBuilder o) {
    final at = _pos.length;
    _pos.addAll(o._pos);
    _wt.addAll(o._wt);
    _shade.addAll(o._shade);
    _hang.addAll(o._hang);
    _cloth.addAll(o._cloth);
    for (final p in o._polys) {
      _polys.add(
        _Poly([for (final i in p.idx) i + at], p.uv, p.normals, p.sort),
      );
    }
  }

  /// Leaves out the polygons [gone] says are never seen, given their
  /// corners (the head's facets under a cap of hair).
  void dropWhere(bool Function(List<Vector3> corners) gone) =>
      _polys.removeWhere((p) => gone([for (final i in p.idx) _pos[i]]));

  /// Calls [f] with the corners of each polygon so far.
  void eachPoly(void Function(List<Vector3> corners) f) {
    for (final p in _polys) {
      f([for (final i in p.idx) _pos[i]]);
    }
  }

  /// A copy of this holding only the polygons [keep] says (given their
  /// corners), as they are (the bare body cut into zones).
  FacetBuilder where(bool Function(List<Vector3> corners) keep) {
    final o = FacetBuilder(pageSize)
      ..sortFrom = sortFrom?.clone()
      ..sortOut = sortOut
      ..sortDown = sortDown
      ..sortRoot = sortRoot;
    o._pos.addAll([for (final p in _pos) p.clone()]);
    o._wt.addAll(_wt);
    o._shade.addAll(_shade);
    o._hang.addAll(_hang);
    o._cloth.addAll(_cloth);
    for (final p in _polys) {
      if (keep([for (final i in p.idx) _pos[i]])) o._polys.add(p);
    }
    return o;
  }

  /// A copy of this holding only the polygons [keep] says, given the
  /// middle of their texels (in texels of the page), as they are.
  FacetBuilder whereTexel(bool Function(double x, double y) keep) {
    final o = FacetBuilder(pageSize);
    o._pos.addAll([for (final p in _pos) p.clone()]);
    o._wt.addAll(_wt);
    o._shade.addAll(_shade);
    o._hang.addAll(_hang);
    o._cloth.addAll(_cloth);
    for (final p in _polys) {
      var x = 0.0, y = 0.0;
      final n = p.uv.length ~/ 2;
      for (var i = 0; i < n; i++) {
        x += p.uv[i * 2];
        y += p.uv[i * 2 + 1];
      }
      if (keep(x / n * pageSize, y / n * pageSize)) o._polys.add(p);
    }
    return o;
  }

  /// Makes every corner point so far follow [w].
  void follow(Wt w) {
    for (var i = 0; i < _wt.length; i++) {
      _wt[i] = w;
    }
  }

  /// Moves every corner point so far to where [f] puts it (hair pressed
  /// down under a hat).
  void reshape(Vector3 Function(Vector3 p) f) {
    for (var i = 0; i < _pos.length; i++) {
      _pos[i] = f(_pos[i]).clone();
    }
  }

  /// A flat polygon (3 or more corners, counter-clockwise from outside)
  /// with a texel per corner. [normals] replace the flat normal (faces
  /// that must not show a lighting crease).
  void poly(List<int> idx, List<(double, double)> texels, {List<Vector3>? n}) {
    assert(idx.length == texels.length && idx.length >= 3);
    _polys.add(
      _Poly(
        List.of(idx),
        [
          for (final t in texels) ...[t.$1 / pageSize, t.$2 / pageSize],
        ],
        n,
        sortBy,
      ),
    );
  }

  /// Like [poly], turned to face away from [inside] (so callers need not
  /// think about winding).
  void polyFacing(
    List<int> idx,
    List<(double, double)> texels,
    Vector3 inside, {
    List<Vector3>? n,
  }) {
    final c = Vector3.zero();
    for (final i in idx) {
      c.add(_pos[i]);
    }
    c.scale(1 / idx.length);
    if (_normal(idx).dot(c - inside) < 0) {
      poly(
        idx.reversed.toList(),
        texels.reversed.toList(),
        n: n?.reversed.toList(),
      );
    } else {
      poly(idx, texels, n: n);
    }
  }

  Vector3 _normal(List<int> idx) {
    // Newell's method: right for bent quads too.
    final n = Vector3.zero();
    for (var i = 0; i < idx.length; i++) {
      final a = _pos[idx[i]], b = _pos[idx[(i + 1) % idx.length]];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
    }
    final l = n.length;
    return l < 1e-12 ? Vector3(0, 1, 0) : n / l;
  }

  /// A tube through [rings] (each the same number of points, going round
  /// the same way), textured from [rect]: u round the tube, v per ring
  /// from [vs] (or per corner from [cornerVs], rings that do not lie
  /// level). [uShift] turns the texture round the tube (0..1).
  void tube(
    List<List<int>> rings,
    TexRect rect,
    List<double> vs, {
    List<List<double>>? cornerVs,
    double uShift = 0,
    bool capStart = false,
    bool capEnd = false,
    bool Function(int band, int side)? skip,
  }) {
    final n = rings.first.length;
    double v(int ring, int k) => cornerVs?[ring][k] ?? vs[ring];
    Vector3 centre(List<int> r) {
      final c = Vector3.zero();
      for (final i in r) {
        c.add(_pos[i]);
      }
      return c / r.length.toDouble();
    }

    for (var j = 0; j + 1 < rings.length; j++) {
      final lo = rings[j], up = rings[j + 1];
      final inside = (centre(lo) + centre(up)) / 2.0;
      for (var k = 0; k < n; k++) {
        // ([skip] leaves out sides nobody will see.)
        if (skip != null && skip(j, k)) continue;
        final k1 = (k + 1) % n;
        final u0 = uShift + k / n, u1 = uShift + (k + 1) / n;
        final idx = [lo[k1], lo[k], up[k], up[k1]];
        final tx = [
          rect.at(u1, v(j, k1)),
          rect.at(u0, v(j, k)),
          rect.at(u0, v(j + 1, k)),
          rect.at(u1, v(j + 1, k1)),
        ];
        // Collapsed edges (a ring pinched to a point) make triangles.
        final keep = <int>[];
        for (var q = 0; q < 4; q++) {
          final p = _pos[idx[q]], prev = _pos[idx[(q + 3) % 4]];
          if ((p - prev).length2 > 1e-10) keep.add(q);
        }
        if (keep.length < 3) continue;
        polyFacing(
          [for (final q in keep) idx[q]],
          [for (final q in keep) tx[q]],
          inside,
        );
      }
    }
    if (capStart) cap(rings.first, rect, vs.first, centre(rings.last));
    if (capEnd) cap(rings.last, rect, vs.last, centre(rings.first));
  }

  /// Closes [ring] with one flat polygon, coloured by the texture row [v]
  /// of [rect] (its middle texel), facing away from [inside].
  void cap(List<int> ring, TexRect rect, double v, Vector3 inside) {
    final n = ring.length;
    polyFacing(ring, [
      for (var k = 0; k < n; k++)
        rect.at(0.5 + 0.02 * math.cos(k * 2 * math.pi / n), v),
    ], inside);
  }

  /// The finished mesh: three corners of its own per triangle.
  FacetMesh build() {
    var corners = 0, tris = 0;
    for (final p in _polys) {
      corners += p.idx.length;
      tris += p.idx.length - 2;
    }
    final positions = Float32List(corners * 3),
        normals = Float32List(corners * 3),
        uvs = Float32List(corners * 2);
    final colors = Uint32List(corners);
    final joints = Uint16List(corners * 4);
    final weights = Float32List(corners * 4);
    final anyHang = _hang.contains(true);
    final hangs = anyHang ? Uint8List(corners) : null;
    final anyCloth = _cloth.any((c) => c != null);
    final cloth = anyCloth
        ? (Int16List(corners * 4)..fillRange(0, corners * 4, -1))
        : null;
    final indices = Uint32List(tris * 3);
    final from = sortFrom;
    final sort = from == null && _polys.every((p) => p.sort == null)
        ? null
        : Float32List(tris * 3);
    var v = 0, t = 0;
    for (final p in _polys) {
      final n = _normal(p.idx);
      final base = v;
      if (from == null) {
        if (p.sort case final o? when sort != null) {
          for (var k = 0; k + 2 < p.idx.length; k++) {
            sort.setAll((t + k) * 3, [o.x, o.y, o.z]);
          }
        }
      } else if (sort != null) {
        final c = Vector3.zero();
        for (final i in p.idx) {
          c.add(_pos[i]);
        }
        c.scale(1 / p.idx.length);
        final o = c - from;
        // (Below the head, hanging hair sorts out from its axis, not
        // down.)
        if (o.y < 0) o.y *= sortDown;
        if (o.length > 1e-9) o.scale(sortOut / o.length);
        for (var k = 0; k + 2 < p.idx.length; k++) {
          // (A long lock hanging from the head sorts where it hangs from
          // (its highest corner), not by its middle far below.)
          var lift = Vector3.zero();
          if (c.y < from.y && sortRoot) {
            final tri = [p.idx[0], p.idx[k + 1], p.idx[k + 2]];
            final tc = (_pos[tri[0]] + _pos[tri[1]] + _pos[tri[2]]) / 3;
            var top = _pos[tri[0]];
            for (final i in tri) {
              if (_pos[i].y > top.y) top = _pos[i];
            }
            lift = top - tc;
          }
          sort
            ..[(t + k) * 3] = o.x + lift.x
            ..[(t + k) * 3 + 1] = o.y + lift.y
            ..[(t + k) * 3 + 2] = o.z + lift.z;
        }
      }
      for (var k = 0; k < p.idx.length; k++) {
        final i = p.idx[k];
        final q = _pos[i];
        final nn = p.normals?[k] ?? n;
        positions
          ..[v * 3] = q.x
          ..[v * 3 + 1] = q.y
          ..[v * 3 + 2] = q.z;
        normals
          ..[v * 3] = nn.x
          ..[v * 3 + 1] = nn.y
          ..[v * 3 + 2] = nn.z;
        uvs
          ..[v * 2] = p.uv[k * 2]
          ..[v * 2 + 1] = p.uv[k * 2 + 1];
        final s = ((_shade[i] * facetShade(nn)).clamp(0.0, 1.0) * 255).round();
        colors[v] = 0xFF000000 | (s << 16) | (s << 8) | s;
        final w = _wt[i];
        joints
          ..[v * 4] = w.a
          ..[v * 4 + 1] = w.b;
        weights
          ..[v * 4] = 1 - w.t
          ..[v * 4 + 1] = w.t;
        if (hangs != null && _hang[i]) hangs[v] = 1;
        final ca = _cloth[i];
        if (cloth != null && ca != null) {
          cloth
            ..[v * 4] = ca.panel.index
            ..[v * 4 + 1] = ca.col
            ..[v * 4 + 2] = ca.row
            ..[v * 4 + 3] = ca.own ? 1 : 0;
        }
        v++;
      }
      for (var k = 1; k + 1 < p.idx.length; k++) {
        indices
          ..[t * 3] = base
          ..[t * 3 + 1] = base + k
          ..[t * 3 + 2] = base + k + 1;
        t++;
      }
    }
    return FacetMesh(
      Mesh(
        positions: positions,
        normals: normals,
        uvs: uvs,
        indices: indices,
        colors: colors,
        sortOffsets: sort,
      ),
      joints,
      weights,
      hangs: hangs,
      cloth: cloth,
    );
  }
}

/// Points of an [n]-sided ring round [c] (level), starting at the back and
/// going round by the figure's left (+X) to the front (+Z). [turn] turns it
/// by part of a step (0.5: the front and back are flat planes). [square]
/// (0..1)
/// pushes the corners out toward a box.
List<Vector3> ringPoints(
  Vector3 c,
  int n,
  double rx,
  double rzFront,
  double rzBack, {
  double turn = 0.5,
  double square = 0,
}) {
  final out = <Vector3>[];
  for (var k = 0; k < n; k++) {
    final a = 2 * math.pi * (k + turn) / n;
    var sx = math.sin(a), sz = -math.cos(a);
    if (square > 0) {
      // Superellipse: exponent below 1 squares the ring.
      final e = 1 - 0.7 * square;
      sx = sx.sign * math.pow(sx.abs(), e);
      sz = sz.sign * math.pow(sz.abs(), e);
    }
    out.add(
      Vector3(c.x + sx * rx, c.y, c.z + sz * (sz > 0 ? rzFront : rzBack)),
    );
  }
  return out;
}
