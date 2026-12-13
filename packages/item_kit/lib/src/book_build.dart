/// Builds a closed book, standing on its bottom edge on Y = 0, its front
/// cover toward +Z and its spine on the left (the right for manga). A
/// book is two boards (a soft one's thin card), a spine and a page block
/// set in from the boards' edge (the square), so its page edges show on
/// the three open sides; then corner caps, a closure and a ribbon. Nothing
/// lies flat on anything and nothing cuts through anything
/// (docs/MODEL_RULES.md): the pages stand at least 1.2 mm in from the
/// board edges, faces that touch another solid are not built, raised
/// bands stand 2 mm off the spine, and the hardware's plates meet each
/// other only along edges.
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
  // sheets across the thickness. The covers' pictures are as many texels
  // as the game shows (coverTexels), in the corner of their regions.
  final (cw, ch, sw) = coverTexels(k);
  final fT = BAtlas.frontOf(cw, ch), bT = BAtlas.backOf(cw, ch);
  final sT = BAtlas.spineOf(sw, ch);
  UvMap front() =>
      (q) => fT.at((q.x - x0) / w, (h - q.y) / h);
  UvMap back() =>
      (q) => bT.at((x1 - q.x) / w, (h - q.y) / h);
  UvMap spineMap() => (q) {
    final u = (q.z + k.pz) / (2 * k.pz);
    return sT.at(sx < 0 ? u : 1 - u, (h - q.y) / h);
  };
  UvMap edgeMap(double along0, double along1, bool alongX) => (q) {
    final u = (q.z + k.pz) / (2 * k.pz);
    final a = alongX ? q.x : q.y;
    return BAtlas.edge.at(u, (a - along0) / (along1 - along0));
  };
  final spineFlat = flat(BAtlas.spineFlat);
  final coverFlat = flat(BAtlas.coverFlat);

  // Every book is two boards (a soft one's thin card), a spine and a page
  // block set in from the boards' edge by the square, so the page edges
  // show as a band on the three open sides.
  final b = k.cov, sq = k.sq;
  // (A wire spine, spiral or rings, has no spine piece: the wire goes
  // through the page block's holes.)
  final spiral = k.spine == 'spiral' || k.spine == 'rings';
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
  if (k.spine == 'spiral') _spiral(parts, k);
  if (k.spine == 'rings') _rings(parts, k);

  final corners = d.part('bookCorners') == 'caps' && k.spec.corners;
  final closure = k.spec.closures.contains(d.part('bookClosure'))
      ? d.part('bookClosure')
      : 'none';
  final ribbon = d.part('bookRibbon') == 'ribbon' && k.spec.ribbon;
  if (corners) _corners(parts, k);
  if (closure != 'none') _closure(parts, k, closure);
  if (ribbon) _ribbon(parts, k);
  final extras = BookExtras.of(d);
  _extras(parts, k, extras, closure);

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
      'title': bookTitleOf(d),
      'coverMaterial': d.part('bookMaterial', 'cloth'),
      'spineStyle': k.spine,
      'pageEdges': d.part('bookEdges', 'cream'),
      'corners': corners ? 'metal caps' : 'plain',
      'closure': closure,
      'ribbon': ribbon,
      'coverLayout': d.part('bookLayout', 'band'),
      'lettering': d.part('bookLetters', 'ink'),
      'author': bookAuthorOf(d),
      'obi': extras.obi,
      'indexTabs': extras.tabs,
      'clearCover': extras.jacket,
      'priceSticker': extras.sticker ? bookPriceOf(d) : null,
      'libraryNumber': extras.label ? libraryNumberOf(d).$1 : null,
      'tape': extras.tape,
      'readsRightToLeft': k.spec.rtl,
      'heightMm': (h * 10000).round() / 10,
      'widthMm': (w * 10000).round() / 10,
      'thicknessMm': (t * 10000).round() / 10,
      'pages': math.max(8, (2 * k.pz / 0.00009).round() ~/ 2 * 2),
      // What is written on them, page by page (empty: a blank book).
      'pageTexts': d.pages,
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintBookPage(d, look.textureScale)),
    info: info,
    shots: shots,
    clearBody: extras.jacket || extras.tape ? Clear.plastic : null,
  );
}

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

/// The metal's photo tile laid over a piece round [c], [span] metres
/// across the tile: seen from the front (x across, y down), leaning with
/// z so its sides and edges carry the grain too.
UvMap _metalOver(Vector3 c, double span) =>
    (q) => BAtlas.metalTile.at(
      0.5 + ((q.x - c.x) + 0.6 * (q.z - c.z)) / span,
      0.5 + ((c.y - q.y) + 0.4 * (q.z - c.z)) / span,
    );

/// Metal caps on the fore corners of both boards: a plate on the cover,
/// one on the fore-edge and (at the top) one on the head, each a thin
/// solid standing proud of the board, touching it only by faces that are
/// not built and each other only along an edge.
void _corners(Parts parts, BookDims k) {
  final f = parts.of('caps', Surf.solid);
  final len = math.min(0.024, 0.13 * k.w);
  const g = 0.0009;
  final fe = k.fore, fx = k.fx;
  final xa = fe - fx * len;
  for (final front in [true, false]) {
    final zb0 = front ? k.pz : -k.t / 2, zb1 = front ? k.t / 2 : -k.pz;
    for (final top in [true, false]) {
      final ye = top ? k.h : 0.0;
      final yb = top ? k.h - len : len;
      final m = _metalOver(
        _v(fe - fx * len / 2, (ye + yb) / 2, front ? k.t / 2 : -k.t / 2),
        len * 1.3,
      );
      // On the cover.
      _slab(
        f,
        _v(xa, ye, front ? zb1 : zb0),
        _v(fe, yb, front ? zb1 + g : zb0 - g),
        pz: front ? m : null,
        nz: front ? null : m,
        px: m,
        nx: m,
        py: m,
        ny: m,
      );
      // On the fore-edge.
      _slab(
        f,
        _v(fe, ye, zb0),
        _v(fe + fx * g, yb, zb1),
        pz: m,
        nz: m,
        px: fx > 0 ? m : null,
        nx: fx > 0 ? null : m,
        py: m,
        ny: m,
      );
      // On the head (the foot would stand below the floor).
      if (top) {
        _slab(
          f,
          _v(xa, ye, zb0),
          _v(fe, ye + g, zb1),
          pz: m,
          nz: m,
          px: m,
          nx: m,
          py: m,
        );
      }
    }
  }
}

/// A hasp round the fore-edge: a thin band [sw] wide at height [yc],
/// lying on the front cover for [lf] and on the back for [lb], [g] thick.
/// One solid in a U (its inner faces, which touch the boards, are not
/// built).
void _hasp(
  Facets f,
  BookDims k,
  double yc,
  double sw,
  double g,
  double lf,
  double lb,
  UvMap uv,
) {
  final t2 = k.t / 2, fx = k.fx, fe = k.fore;
  double xo(double d) => fe + fx * d;
  final y0 = yc - sw / 2, y1 = yc + sw / 2;
  void wall(double ax, double az, double bx, double bz, double ox, double oz) {
    final mid = _v((ax + bx) / 2, yc, (az + bz) / 2);
    final out = _v(ox, 0, oz);
    f.face(
      [_v(ax, y1, az), _v(bx, y1, bz), _v(bx, y0, bz), _v(ax, y0, az)],
      uv,
      inside: mid - out * 1e-3,
    );
  }

  wall(xo(-lf), t2 + g, xo(g), t2 + g, 0, 1);
  wall(xo(g), t2 + g, xo(g), -t2 - g, fx, 0);
  wall(xo(g), -t2 - g, xo(-lb), -t2 - g, 0, -1);
  wall(xo(-lf), t2, xo(-lf), t2 + g, -fx, 0);
  wall(xo(-lb), -t2 - g, xo(-lb), -t2, -fx, 0);
  // The top and the bottom: the front arm, the fore part, the back arm.
  for (final (xa, xb, za, zb) in [
    (xo(-lf), xo(g), t2, t2 + g),
    (xo(0), xo(g), -t2, t2),
    (xo(-lb), xo(g), -t2 - g, -t2),
  ]) {
    for (final up in [true, false]) {
      final y = up ? y1 : y0;
      f.face(
        [_v(xa, y, za), _v(xb, y, za), _v(xb, y, zb), _v(xa, y, zb)],
        uv,
        inside: _v((xa + xb) / 2, up ? y - 1 : y + 1, (za + zb) / 2),
      );
    }
  }
}

/// Closures at the fore-edge: a leather strap with a buckle, a metal
/// clasp (hasp and catch) or a lock (a hasp and a keyhole plate).
void _closure(Parts parts, BookDims k, String kind) {
  final t2 = k.t / 2, fx = k.fx, fe = k.fore;
  final yc = k.h * 0.5;
  double xo(double d) => fe + fx * d;
  if (kind == 'strap') {
    final sw = math.min(0.03, math.max(0.012, k.h * 0.085));
    const g = 0.0011;
    final lf = 0.3 * k.w;
    _hasp(
      parts.of('strap', Surf.solid),
      k,
      yc,
      sw,
      g,
      lf,
      0.12 * k.w,
      flat(BAtlas.strap),
    );
    // The buckle: a metal frame round the strap (a block each side) with
    // its plate on top; nothing but their outer faces is built.
    final f = parts.of('buckle', Surf.solid);
    const bl = 0.022, gb = 0.0013, ew = 0.0018;
    final bx = xo(-0.1 * k.w);
    final metal = _metalOver(_v(bx, yc, t2), bl * 1.2);
    final za = t2, zb = t2 + g + gb;
    for (final up in [true, false]) {
      final ya = up ? yc + sw / 2 : yc - sw / 2 - ew;
      _slab(
        f,
        _v(bx - bl / 2, ya, za),
        _v(bx + bl / 2, ya + ew, zb),
        pz: metal,
        px: metal,
        nx: metal,
        py: up ? metal : null,
        ny: up ? null : metal,
      );
    }
    _slab(
      f,
      _v(bx - bl / 2, yc - sw / 2, t2 + g),
      _v(bx + bl / 2, yc + sw / 2, zb),
      pz: planarXY(
        BAtlas.buckle,
        bx - bl / 2,
        bx + bl / 2,
        yc - sw / 2,
        yc + sw / 2,
      ),
      px: metal,
      nx: metal,
    );
    return;
  }
  if (kind == 'padlock') {
    _padlock(parts, k);
    return;
  }
  final lock = kind == 'lock';
  final sw = lock ? 0.026 : 0.018;
  const g = 0.001;
  final lf = (lock ? 0.2 : 0.17) * k.w;
  final metal = _metalOver(_v(xo(-lf / 2), yc, 0), math.max(lf, k.t) * 1.1);
  _hasp(parts.of('hasp', Surf.solid), k, yc, sw, g, lf, 0.1 * k.w, metal);
  // The plate (a catch, or a lock's body) on the hasp's end.
  final f = parts.of('plate', Surf.solid);
  final pl = lock ? 0.028 : 0.022, ph = lock ? 0.003 : 0.0014;
  final pxc = xo(-lf + pl / 2 + 0.002);
  _slab(
    f,
    _v(pxc - pl / 2, yc - sw / 2, t2 + g),
    _v(pxc + pl / 2, yc + sw / 2, t2 + g + ph),
    pz: planarXY(
      lock ? BAtlas.lock : BAtlas.catchPlate,
      pxc - pl / 2,
      pxc + pl / 2,
      yc - sw / 2,
      yc + sw / 2,
    ),
    px: metal,
    nx: metal,
    py: metal,
    ny: metal,
  );
}

/// A bookmark ribbon: out of the foot of the page block, down to the
/// floor, then lying along it out past the fore-edge with a pointed end.
void _ribbon(Parts parts, BookDims k) {
  final f = parts.of('ribbon', Surf.solid);
  final rb = flat(BAtlas.ribbon);
  final fx = k.fx;
  final wr = math.min(0.012, 0.7 * 2 * k.pz);
  const tr = 0.0007;
  final xr = k.e + fx * 0.62 * k.w;
  final lh = fx * (k.fore - xr) + 0.07;
  double xs(double s) => xr + fx * s;
  final hw = wr / 2;
  // The drop: a thin box from the floor ribbon up to the pages.
  _slab(
    f,
    _v(xs(0), tr, -hw),
    _v(xs(tr), k.sq, hw),
    pz: rb,
    nz: rb,
    px: rb,
    nx: rb,
  );
  // The flat part: a plate with a pointed end. Its top is built from where
  // the drop stands off.
  final tip = [
    (0.0, -hw), (lh - wr, -hw), (lh, 0.0), (lh - wr, hw), (0.0, hw), //
  ];
  final topStart = [
    (tr, -hw), (lh - wr, -hw), (lh, 0.0), (lh - wr, hw), (tr, hw), //
  ];
  f.face(
    [for (final (s, z) in topStart) _v(xs(s), tr, z)],
    rb,
    inside: _v(xs(lh / 2), 0, 0),
  );
  f.face(
    [for (final (s, z) in tip) _v(xs(s), 0, z)],
    rb,
    inside: _v(xs(lh / 2), tr, 0),
  );
  for (var i = 0; i < tip.length; i++) {
    final (s0, z0) = tip[i];
    final (s1, z1) = tip[(i + 1) % tip.length];
    f.face(
      [
        _v(xs(s0), tr, z0), _v(xs(s1), tr, z1), //
        _v(xs(s1), 0, z1), _v(xs(s0), 0, z0),
      ],
      rb,
      inside: _v(xs(lh / 2), tr / 2, 0),
    );
  }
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
    final metal = _metalOver(_v(k.e, y, 0), 2 * zt + 0.004);
    f.tube(path, 2 * r, metal, sides: 5, plane: Vector3(0, 1, 0));
  }
}

/// Metal rings (a ring-bound manual): a few thick C-shaped loops, like
/// the spiral's but bigger and fewer.
void _rings(Parts parts, BookDims k) {
  final f = parts.of('rings', Surf.solid);
  const r = 0.0016;
  final zt = k.t / 2 + r * 1.05;
  final n = k.h < 0.25 ? 3 : 4;
  for (var i = 0; i < n; i++) {
    final y = k.h * (0.5 + (i - (n - 1) / 2) * 0.8 / n);
    final path = <Vector3>[Vector3(k.e + k.fx * 0.006, y, zt)];
    const steps = 8;
    for (var s = 0; s <= steps; s++) {
      final a = math.pi / 2 - math.pi * s / steps;
      path.add(Vector3(k.e + k.sx * zt * math.cos(a), y, zt * math.sin(a)));
    }
    path.add(Vector3(k.e + k.fx * 0.006, y, -zt));
    final metal = _metalOver(_v(k.e, y, 0), 2 * zt + 0.006);
    f.tube(path, 2 * r, metal, sides: 6, plane: Vector3(0, 1, 0));
  }
}

// ------------------------------------------------------------ extras

/// How far the extras stand off what they lie on: a layer more than the
/// sort's slack (itemSortSlack) off the one under it.
const _jacketGap = 0.002, _layerGap = 0.0012;

/// Points on the half ellipse round the spine ([rx] out from its edge,
/// [rz] across), from back to front, only where |z| <= [zl].
List<_Xz> _spineEllipse(
  BookDims k,
  double rx,
  double rz,
  double zl, {
  int n = 10,
}) {
  final a0 = zl >= rz ? math.pi / 2 : math.asin(zl / rz);
  return [
    for (var i = 0; i <= n; i++)
      () {
        final a = -a0 + 2 * a0 * i / n;
        return (k.e + k.sx * rx * math.cos(a), rz * math.sin(a));
      }(),
  ];
}

/// The outline round the spine side [out] off the book: the back's arm
/// [lb] long (from the spine edge), round the spine, the front's arm [lf]
/// long. [overBands]: it clears raised bands. Its points run the way a
/// picture on it reads left to right from outside.
List<_Xz> _wrap(
  BookDims k,
  double out,
  double lf,
  double lb, {
  bool overBands = true,
}) {
  final zo = k.t / 2 + out;
  final o = out + (overBands && k.spine == 'bands' ? BookDims.bandH : 0);
  final pts = <_Xz>[(k.e + k.fx * lb, -zo)];
  if (k.spine == 'rounded') {
    pts.addAll(_spineEllipse(k, k.bulge + o, zo, zo));
  } else {
    pts
      ..add((k.e + k.sx * o, -zo))
      ..add((k.e + k.sx * o, zo));
  }
  pts.add((k.e + k.fx * lf, zo));
  return k.sx < 0 ? pts : pts.reversed.toList();
}

/// A strip along the outline [outer] from [y0] up to [y1]: its outer
/// faces carry [tex] (across: along the outline; down: y), and, if the
/// [inner] outline (what it lies on, as many points) is given, its rims
/// and ends ([edge]) down to it; the faces on what it lies on are not
/// built.
void _strip(
  Facets f,
  List<_Xz> outer,
  List<_Xz>? inner,
  double y0,
  double y1,
  Tex tex,
  UvMap edge,
) {
  final along = <double>[0];
  for (var i = 0; i + 1 < outer.length; i++) {
    final (ax, az) = outer[i];
    final (bx, bz) = outer[i + 1];
    along.add(
      along.last + math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)),
    );
  }
  final total = math.max(1e-9, along.last);
  // The middle of the book (x = 0, z = 0) is inside every outline.
  final ym = (y0 + y1) / 2;
  for (var i = 0; i + 1 < outer.length; i++) {
    final (ax, az) = outer[i];
    final (bx, bz) = outer[i + 1];
    final s0 = along[i], len = along[i + 1] - s0;
    (double, double) uv(Vector3 q) {
      final d = math.sqrt((q.x - ax) * (q.x - ax) + (q.z - az) * (q.z - az));
      return tex.at((s0 + math.min(d, len)) / total, (y1 - q.y) / (y1 - y0));
    }

    // (Inside: toward the book's middle, off the face's own line.)
    final mx = (ax + bx) / 2, mz = (az + bz) / 2;
    final nx = -(bz - az), nz = bx - ax;
    final toMid = -mx * nx - mz * nz;
    final s = toMid >= 0 ? 1.0 : -1.0;
    final ins = _v(mx + s * nx * 0.01, ym, mz + s * nz * 0.01);
    f.face(
      [_v(ax, y1, az), _v(bx, y1, bz), _v(bx, y0, bz), _v(ax, y0, az)],
      uv,
      inside: ins,
    );
    if (inner == null) continue;
    final (cxi, czi) = inner[i + 1];
    final (dxi, dzi) = inner[i];
    for (final (y, up) in [(y1, true), (y0, false)]) {
      f.face(
        [_v(ax, y, az), _v(bx, y, bz), _v(cxi, y, czi), _v(dxi, y, dzi)],
        edge,
        inside: _v(mx, up ? y - 1 : y + 1, mz),
      );
    }
  }
  if (inner == null) return;
  // The ends, from the outline down to what it lies on.
  for (final (o, i, next) in [
    (outer.first, inner.first, outer[1]),
    (outer.last, inner.last, outer[outer.length - 2]),
  ]) {
    final (ox, oz) = o;
    final (ix, iz) = i;
    final (nx, nz) = next;
    f.face(
      [_v(ox, y1, oz), _v(ix, y1, iz), _v(ix, y0, iz), _v(ox, y0, oz)],
      edge,
      inside: _v(nx, ym, nz),
    );
  }
}

/// The extras: an obi band, index tabs, a clear plastic jacket, a price
/// sticker, a library label on the spine and tape round its head. Each
/// lies a layer off what it is on (a jacket over the covers, the obi,
/// stickers and labels on the jacket when there is one), meets it only
/// with faces that are not built, and keeps clear of the others.
void _extras(Parts parts, BookDims k, BookExtras x, String closure) {
  final h = k.h, w = k.w, t2 = k.t / 2;
  final base = x.jacket ? _jacketGap : 0.0;
  if (x.jacket) {
    // One clear sheet round the covers and the spine, wrapped round the
    // boards' fore-edges.
    final f = parts.of('jacket', Surf.body);
    final g = _jacketGap;
    final out = _wrap(k, g, w + g, w + g);
    _strip(f, out, null, 0, h, BAtlas.jacket, flat(BAtlas.jacket));
    final fe = k.fore + k.fx * g, zIn = t2 - k.cov;
    for (final s in [1.0, -1.0]) {
      final za = s * (t2 + g), zb = s * zIn;
      f.face(
        [_v(fe, h, za), _v(fe, h, zb), _v(fe, 0, zb), _v(fe, 0, za)],
        flat(BAtlas.jacket),
        inside: _v(0, h / 2, 0),
      );
    }
  }
  if (x.obi) {
    final y1 = h * 0.3;
    _strip(
      parts.of('obi', Surf.solid),
      _wrap(k, base + _layerGap, w, w),
      _wrap(k, base, w, w),
      0.0015,
      y1,
      BAtlas.obi,
      flat(BAtlas.obiEdge),
    );
  }
  if (x.tape) {
    // Clear tape round the head of the spine (a mend), its arms a few
    // centimetres onto the covers.
    final arm = math.min(0.03, 0.3 * w);
    _strip(
      parts.of('tape', Surf.body),
      _wrap(k, base + _layerGap, arm, arm),
      null,
      h * 0.865,
      h * 0.93,
      BAtlas.tape,
      flat(BAtlas.tape),
    );
  }
  if (x.label) {
    // On the spine, low down: above an obi, between raised bands.
    final (ya, yb) = x.obi
        ? (h * 0.34, h * 0.45)
        : k.spine == 'bands'
        ? (h * 0.17, h * 0.3)
        : (h * 0.06, h * 0.17);
    final zl = k.pz * 0.78;
    final List<_Xz> inner, outer;
    if (k.spine == 'rounded') {
      // On the jacket's outline, or on the spine's own curve.
      final (rx, rz) = x.jacket ? (k.bulge + base, t2 + base) : (k.bulge, k.pz);
      inner = _spineEllipse(k, rx, rz, zl);
      outer = _spineEllipse(k, rx + _layerGap, rz + _layerGap, zl);
    } else {
      final o = base + (x.jacket && k.spine == 'bands' ? BookDims.bandH : 0);
      inner = [(k.e + k.sx * o, -zl), (k.e + k.sx * o, zl)];
      outer = [
        (k.e + k.sx * (o + _layerGap), -zl),
        (k.e + k.sx * (o + _layerGap), zl),
      ];
    }
    _strip(
      parts.of('label', Surf.solid),
      k.sx < 0 ? outer : outer.reversed.toList(),
      k.sx < 0 ? inner : inner.reversed.toList(),
      ya,
      yb,
      BAtlas.label,
      flat(BAtlas.labelEdge),
    );
  }
  if (x.sticker) {
    // A price sticker on the front near the spine, low (above an obi).
    final sw = math.min(0.024, 0.3 * w), sh = sw * 0.62;
    final xa = k.e + k.fx * 0.012, xb = xa + k.fx * sw;
    final ya = x.obi ? h * 0.3 + 0.008 : h * 0.05;
    final za = t2 + base, zb = za + _layerGap;
    final lo = math.min(xa, xb), hi = math.max(xa, xb);
    final edge = flat(BAtlas.stickerEdge);
    _slab(
      parts.of('sticker', Surf.solid),
      _v(lo, ya, za),
      _v(hi, ya + sh, zb),
      pz: planarXY(BAtlas.sticker, lo, hi, ya, ya + sh),
      px: edge,
      nx: edge,
      py: edge,
      ny: edge,
    );
  }
  if (x.tabs) _tabs(parts, k, closure);
}

/// Index tabs: thin lettered card tabs between the pages, standing out
/// of the fore-edge past the boards, at steps down the book and across
/// its thickness. None where a closure crosses the fore-edge.
void _tabs(Parts parts, BookDims k, String closure) {
  final f = parts.of('tabs', Surf.solid);
  const n = 5, p = 0.007, tz = 0.0006;
  final th = math.min(0.018, 0.12 * k.h);
  final pb = k.e + k.fx * (k.w - k.sq);
  final tip = k.fore + k.fx * p;
  final lo = math.min(pb, tip), hi = math.max(pb, tip);
  final zMax = k.pz - tz / 2 - 0.0003;
  final yc = k.h * 0.5;
  const sw = 0.03;
  for (var i = 0; i < n; i++) {
    final y = k.h * (0.15 + 0.17 * i);
    if (closure != 'none' && (y - yc).abs() < sw / 2 + th / 2 + 0.004) {
      continue;
    }
    final z = zMax * (0.75 - 1.5 * i / (n - 1));
    final tex = BAtlas.tab(i);
    // (The letter on the part that stands out, both sides.)
    UvMap face(bool fromFront) => (q) {
      final u = (q.x - k.fore) / (tip - k.fore);
      return tex.at(
        fromFront == (k.fx > 0) ? u : 1 - u,
        (y + th / 2 - q.y) / th,
      );
    };
    final edge = flat(BAtlas.tabEdge(i));
    _slab(
      f,
      _v(lo, y - th / 2, z - tz / 2),
      _v(hi, y + th / 2, z + tz / 2),
      pz: face(true),
      nz: face(false),
      px: k.fx > 0 ? edge : null,
      nx: k.fx > 0 ? null : edge,
      py: edge,
      ny: edge,
    );
  }
}

/// A diary's padlock strap: a strap round the fore-edge, a metal plate
/// on its end, and a little padlock hanging in front of the cover below
/// it, its shackle up over the plate (clear of it).
void _padlock(Parts parts, BookDims k) {
  final t2 = k.t / 2, fx = k.fx, fe = k.fore;
  final yc = k.h * 0.5;
  double xo(double d) => fe + fx * d;
  final sw = math.min(0.022, math.max(0.011, k.h * 0.075));
  const g = 0.0011;
  final lf = 0.27 * k.w;
  _hasp(
    parts.of('strap', Surf.solid),
    k,
    yc,
    sw,
    g,
    lf,
    0.12 * k.w,
    flat(BAtlas.strap),
  );
  // The plate on the strap's end.
  const pl = 0.018, ph = 0.0014;
  final pxc = xo(-lf + pl / 2 + 0.002);
  final metal = _metalOver(_v(pxc, yc, t2), 0.03);
  final f = parts.of('plate', Surf.solid);
  _slab(
    f,
    _v(pxc - pl / 2, yc - sw / 2, t2 + g),
    _v(pxc + pl / 2, yc + sw / 2, t2 + g + ph),
    pz: metal,
    px: metal,
    nx: metal,
    py: metal,
    ny: metal,
  );
  // The padlock: a body below the strap, well in front of the cover.
  final pk = parts.of('padlock', Surf.solid);
  const bw = 0.012, bh = 0.013, bd = 0.004;
  final yTop = yc - sw / 2 - 0.002;
  final za = t2 + 0.0028, zb = za + bd;
  _slab(
    pk,
    _v(pxc - bw / 2, yTop - bh, za),
    _v(pxc + bw / 2, yTop, zb),
    pz: planarXY(BAtlas.lock, pxc - bw / 2, pxc + bw / 2, yTop - bh, yTop),
    nz: metal,
    px: metal,
    nx: metal,
    py: metal,
    ny: metal,
  );
  // Its shackle: a U from the body's top up over the plate.
  const s = 0.0034, r = 0.0009;
  final zc = (za + zb) / 2, top = yc + 0.001;
  final path = <Vector3>[_v(pxc - s, yTop, zc), _v(pxc - s, top, zc)];
  for (var i = 1; i < 6; i++) {
    final a = math.pi - math.pi * i / 6;
    path.add(_v(pxc + s * math.cos(a), top + s * math.sin(a), zc));
  }
  path
    ..add(_v(pxc + s, top, zc))
    ..add(_v(pxc + s, yTop, zc));
  pk.tube(path, 2 * r, metal, sides: 6);
}
