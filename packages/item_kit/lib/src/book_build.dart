/// Builds a closed book, standing on its bottom edge on Y = 0, its front
/// cover toward +Z and its spine on the left (the right for manga). A
/// hard-cover book is two boards, a spine and a page block set in from
/// the boards' edge (the square); a soft one is a single solid (cover,
/// spine and page edges). Nothing lies flat on anything and nothing cuts
/// through anything (docs/MODEL_RULES.md): the pages stand at least 1.5 mm
/// in from the board edges, the covers' inner faces touch the page block
/// with their faces turned away from it, and raised bands stand 2 mm off
/// the spine.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'registry.dart';

/// A book's measures, in metres, from its type and sliders.
class BookDims {
  BookDims(GameItemDesign d) : spec = bookOf(d) {
    double v(String id) => ItemKit.slider(id)!.valueIn(d);
    h = spec.h * (1 + 0.3 * v('bookHeight'));
    w = spec.w * (1 + 0.3 * v('bookWidth'));
    final minT = spec.wrapped ? 0.0025 : 2 * spec.board + 0.004;
    t = math.max(minT, spec.t * (1 + 0.6 * v('bookThick')));
    spine = d.part('bookSpine', 'flat');
    sx = spec.rtl ? 1.0 : -1.0;
  }
  final BookSpec spec;
  late final double h, w, t, sx;
  late final String spine;

  /// The spine's outer edge (x) and the way to the fore-edge (+1 or -1).
  double get e => sx * w / 2;
  double get fx => -sx;

  /// Half the page block's thickness (a soft book: half the whole).
  double get pz => spec.wrapped ? t / 2 : t / 2 - spec.board;

  /// How far a rounded spine bulges out.
  double get bulge => math.max(0.0012, 0.4 * pz);

  /// A raised band's height off the spine.
  static const bandH = 0.002;
}

typedef _Xz = (double x, double z);

/// The spine's outline from the front board to the back one: flat (two
/// points) or half an ellipse. [out] grows it outward (bands).
List<_Xz> _arc(BookDims k, {bool round = false, double out = 0}) {
  if (!round) return [(k.e + k.sx * out, k.pz), (k.e + k.sx * out, -k.pz)];
  const n = 6;
  return [
    for (var i = 0; i <= n; i++)
      () {
        final a = math.pi / 2 - math.pi * i / n;
        return (k.e + k.sx * (k.bulge + out) * math.cos(a), k.pz * math.sin(a));
      }(),
  ];
}

/// A box from [a] to [b] with a picture map per face (null: not built):
/// +Z, -Z, +X, -X, +Y, -Y.
void _slab(
  Facets f,
  Vector3 a,
  Vector3 b, {
  UvMap? pz,
  UvMap? nz,
  UvMap? px,
  UvMap? nx,
  UvMap? py,
  UvMap? ny,
}) {
  final lo = Vector3(
    math.min(a.x, b.x),
    math.min(a.y, b.y),
    math.min(a.z, b.z),
  );
  final hi = Vector3(
    math.max(a.x, b.x),
    math.max(a.y, b.y),
    math.max(a.z, b.z),
  );
  final c = (lo + hi) / 2;
  Vector3 v(int x, int y, int z) =>
      Vector3(x == 0 ? lo.x : hi.x, y == 0 ? lo.y : hi.y, z == 0 ? lo.z : hi.z);
  void q(UvMap? uv, List<Vector3> pts) {
    if (uv != null) f.face(pts, uv, inside: c);
  }

  q(pz, [v(0, 1, 1), v(1, 1, 1), v(1, 0, 1), v(0, 0, 1)]);
  q(nz, [v(1, 1, 0), v(0, 1, 0), v(0, 0, 0), v(1, 0, 0)]);
  q(px, [v(1, 1, 1), v(1, 1, 0), v(1, 0, 0), v(1, 0, 1)]);
  q(nx, [v(0, 1, 0), v(0, 1, 1), v(0, 0, 1), v(0, 0, 0)]);
  q(ny, [v(0, 0, 1), v(1, 0, 1), v(1, 0, 0), v(0, 0, 0)]);
  q(py, [v(0, 1, 0), v(1, 1, 0), v(1, 1, 1), v(0, 1, 1)]);
}

/// [d] (a book) as a model.
ItemModel buildBook(GameItemDesign d, FacetLook look) {
  final k = BookDims(d);
  final parts = Parts();
  final h = k.h, w = k.w, t = k.t, e = k.e, fx = k.fx, sx = k.sx;
  final round = k.spine == 'rounded';
  final x0 = -w / 2, x1 = w / 2;

  // Picture maps. The front cover is seen from +Z (x to the right), the
  // back from -Z (x reversed), the spine from outside; page edges run in
  // sheets across the thickness.
  UvMap front() =>
      (q) => BAtlas.front.at((q.x - x0) / w, (h - q.y) / h);
  UvMap back() =>
      (q) => BAtlas.back.at((x1 - q.x) / w, (h - q.y) / h);
  UvMap spineMap() => (q) {
    final u = (q.z + k.pz) / (2 * k.pz);
    return BAtlas.spine.at(sx < 0 ? u : 1 - u, (h - q.y) / h);
  };
  UvMap edgeMap(double along0, double along1, bool alongX) => (q) {
    final u = (q.z + k.pz) / (2 * k.pz);
    final a = alongX ? q.x : q.y;
    return BAtlas.edge.at(u, (a - along0) / (along1 - along0));
  };
  final spineFlat = flat(BAtlas.spineFlat);
  final coverFlat = flat(BAtlas.coverFlat);

  if (k.spec.wrapped) {
    // One solid: front, back, the spine (flat or half round), page edges.
    final f = parts.of('book', Surf.solid);
    final foreX = sx < 0 ? x1 : x0;
    final arc = _arc(k, round: round);
    final inside = Vector3((e + foreX) / 2, h / 2, 0);
    // Front and back.
    f.face(
      [
        Vector3(foreX, h, t / 2), Vector3(e, h, t / 2), //
        Vector3(e, 0, t / 2), Vector3(foreX, 0, t / 2),
      ],
      front(),
      inside: inside,
    );
    f.face(
      [
        Vector3(e, h, -t / 2), Vector3(foreX, h, -t / 2), //
        Vector3(foreX, 0, -t / 2), Vector3(e, 0, -t / 2),
      ],
      back(),
      inside: inside,
    );
    // The spine.
    for (var i = 0; i + 1 < arc.length; i++) {
      final (ax, az) = arc[i];
      final (bx, bz) = arc[i + 1];
      f.face(
        [
          Vector3(ax, h, az), Vector3(bx, h, bz), //
          Vector3(bx, 0, bz), Vector3(ax, 0, az),
        ],
        spineMap(),
        inside: inside,
      );
    }
    // The fore-edge and the top and bottom (page edges, the spine's
    // curve in cover colour).
    f.face(
      [
        Vector3(foreX, h, -t / 2), Vector3(foreX, h, t / 2), //
        Vector3(foreX, 0, t / 2), Vector3(foreX, 0, -t / 2),
      ],
      edgeMap(0, h, false),
      inside: inside,
    );
    for (final top in [true, false]) {
      final y = top ? h : 0.0;
      f.face(
        [
          Vector3(foreX, y, -t / 2), Vector3(foreX, y, t / 2), //
          Vector3(e, y, t / 2), Vector3(e, y, -t / 2),
        ],
        edgeMap(math.min(e, foreX), math.max(e, foreX), true),
        inside: inside,
      );
      if (arc.length > 2) {
        f.face(
          [for (final (x, z) in arc) Vector3(x, y, z)],
          spineFlat,
          inside: inside,
        );
      }
    }
  } else {
    final b = k.spec.board, sq = k.spec.square;
    final spiral = k.spine == 'spiral';
    // Boards: the cover outside, its own edges, an end-paper inside.
    final boards = parts.of('cover', Surf.solid);
    _slab(
      boards,
      Vector3(x0, 0, t / 2 - b),
      Vector3(x1, h, t / 2),
      pz: front(),
      nz: flat(BAtlas.inner),
      px: coverFlat,
      nx: coverFlat,
      py: coverFlat,
      ny: coverFlat,
    );
    _slab(
      boards,
      Vector3(x0, 0, -t / 2),
      Vector3(x1, h, -t / 2 + b),
      nz: back(),
      pz: flat(BAtlas.inner),
      px: coverFlat,
      nx: coverFlat,
      py: coverFlat,
      ny: coverFlat,
    );

    // The page block, set in by the square, touching the boards' inner
    // faces (those faces are not built) and the spine.
    final ts = spiral ? 0.0 : 0.003;
    final pages = parts.of('pages', Surf.solid);
    final pa = e + fx * ts, pb = e + fx * (w - sq);
    final px0 = math.min(pa, pb), px1 = math.max(pa, pb);
    final foreUv = edgeMap(0, h, false);
    final spineSideUv = spiral ? edgeMap(0, h, false) : null;
    // (A spiral book's page block shows its spine side between the wire.)
    _slab(
      pages,
      Vector3(px0, sq, -k.pz),
      Vector3(px1, h - sq, k.pz),
      px: fx > 0 ? foreUv : spineSideUv,
      nx: fx > 0 ? spineSideUv : foreUv,
      py: edgeMap(px0, px1, true),
      ny: edgeMap(px0, px1, true),
    );
    if (!spiral) {
      // The spine piece between the boards.
      final sp = parts.of('spine', Surf.solid);
      final arc = _arc(k, round: round);
      final inner = e + fx * ts;
      final c = Vector3(e + fx * ts / 2, h / 2, 0);
      for (var i = 0; i + 1 < arc.length; i++) {
        final (ax, az) = arc[i];
        final (bx, bz) = arc[i + 1];
        sp.face(
          [
            Vector3(ax, h, az), Vector3(bx, h, bz), //
            Vector3(bx, 0, bz), Vector3(ax, 0, az),
          ],
          spineMap(),
          inside: c,
        );
      }
      for (final y in [h, 0.0]) {
        sp.face(
          [
            for (final (x, z) in arc) Vector3(x, y, z),
            Vector3(inner, y, -k.pz),
            Vector3(inner, y, k.pz),
          ],
          spineFlat,
          inside: c,
        );
      }
      if (k.spine == 'bands') _bands(parts, k, round, c);
    }
    if (spiral) _spiral(parts, k);
  }

  final pieces = parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final front0 = Vector3(0, h / 2, t / 2);
  final spineAt = Vector3(e, h / 2, 0);
  final shots = shotsOf(
    lo,
    hi,
    lo,
    hi,
    detail: (front0, math.max(w, h) * 1.05),
    end: (spineAt, h * 1.05),
  );
  // The spine view: from the spine's side.
  final big = math.max(h, w);
  shots['cap'] = ItemShot(
    Vector3((lo.x + hi.x) / 2, h / 2, 0),
    big * 1.2,
    -0.12,
    sx < 0 ? -1.05 : 1.05,
  );
  final info = ItemInfo(
    family: 'book',
    material: d.part('bookMaterial', 'cloth'),
    hold: Vector3(e, h / 2, 0),
    holdRadius: t / 2,
    bounds: (lo, hi),
    points: {'cover': front0, 'spine': spineAt},
    game: {
      'type': k.spec.id,
      'coverMaterial': d.part('bookMaterial', 'cloth'),
      'spineStyle': k.spine,
      'pageEdges': d.part('bookEdges', 'cream'),
      'readsRightToLeft': k.spec.rtl,
      'heightMm': (h * 10000).round() / 10,
      'widthMm': (w * 10000).round() / 10,
      'thicknessMm': (t * 10000).round() / 10,
      'pages': math.max(8, (2 * k.pz / 0.00009).round() ~/ 2 * 2),
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintBookPage(d, look.textureScale)),
    info: info,
    shots: shots,
  );
}

/// Raised bands across the spine (four, the top and bottom ones a little
/// in from the ends), each a ring of faces standing [BookDims.bandH] off
/// the spine.
void _bands(Parts parts, BookDims k, bool round, Vector3 inside) {
  final f = parts.of('bands', Surf.solid);
  final inner = _arc(k, round: round);
  final outer = _arc(k, round: round, out: BookDims.bandH);
  final bh = math.max(0.0035, k.h * 0.022);
  final band = flat(BAtlas.band);
  for (var i = 0; i < 4; i++) {
    final y0 = k.h * (0.14 + 0.2 * i) + (i >= 2 ? k.h * 0.12 : 0) - bh / 2;
    final y1 = y0 + bh;
    for (var s = 0; s + 1 < inner.length; s++) {
      final (ax, az) = outer[s];
      final (bx, bz) = outer[s + 1];
      final (cx, cz) = inner[s + 1];
      final (dx, dz) = inner[s];
      f.face(
        [
          Vector3(ax, y1, az), Vector3(bx, y1, bz), //
          Vector3(bx, y0, bz), Vector3(ax, y0, az),
        ],
        band,
        inside: inside,
      );
      for (final (y, up) in [(y1, true), (y0, false)]) {
        f.face(
          [
            Vector3(ax, y, az), Vector3(bx, y, bz), //
            Vector3(cx, y, cz), Vector3(dx, y, dz),
          ],
          band,
          inside: Vector3(inside.x, up ? y - 1 : y + 1, inside.z),
        );
      }
    }
    // The flat spine's band ends (a half-round one tapers to nothing).
    if (!round) {
      for (final end in [0, inner.length - 1]) {
        final (ox, oz) = outer[end];
        final (ix, iz) = inner[end];
        f.face(
          [
            Vector3(ox, y1, oz), Vector3(ix, y1, iz), //
            Vector3(ix, y0, iz), Vector3(ox, y0, oz),
          ],
          band,
          inside: inside,
        );
      }
    }
  }
}

/// A spiral wire: C-shaped loops resting on the covers, out past the
/// spine edge.
void _spiral(Parts parts, BookDims k) {
  final f = parts.of('spiral', Surf.solid);
  final metal = flat(BAtlas.metal);
  const r = 0.0009;
  final zt = k.t / 2 + r * 1.05;
  final n = math.max(6, (k.h / 0.0127).floor());
  for (var i = 0; i < n; i++) {
    final y = k.h * (i + 0.5) / n;
    final path = <Vector3>[Vector3(k.e + k.fx * 0.004, y, zt)];
    const steps = 6;
    for (var s = 0; s <= steps; s++) {
      final a = math.pi / 2 - math.pi * s / steps;
      path.add(Vector3(k.e + k.sx * zt * math.cos(a), y, zt * math.sin(a)));
    }
    path.add(Vector3(k.e + k.fx * 0.004, y, -zt));
    f.tube(path, 2 * r, metal, sides: 5, plane: Vector3(0, 1, 0));
  }
}
