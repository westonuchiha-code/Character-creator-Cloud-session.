/// Builds a cardboard box standing on Y = 0, its front toward +Z. A shut
/// box is one skin (walls and a top). An open one is a tray: outer walls,
/// inner walls a wall's thickness in, a rim between them and a floor;
/// its flaps (or lid) are thin slabs turned up on their hinge edge, each
/// staying on its own side of the wall it hangs on, so nothing cuts
/// through anything, and no face lies flat on another
/// (docs/MODEL_RULES.md). The cut edges of corrugated board show their
/// flute.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'boxes.dart';
import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';

typedef _Xf = Vector3 Function(Vector3 p);

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

Vector3 _rotY(Vector3 p, double a) {
  if (a == 0) return p;
  final c = math.cos(a), s = math.sin(a);
  return Vector3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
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

/// [d] (a box) as a model.
ItemModel buildBox(GameItemDesign d, FacetLook look) {
  final b = _Boxes(BoxPlan(d));
  for (final u in b.plan.units) {
    b.unit(u);
  }
  final plan = b.plan;
  final pieces = b.parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final first = plan.units.first;
  final front = Vector3(0, plan.h / 2, first.d / 2);
  final topAt = Vector3(0, hi.y, 0);
  final big = math.max(hi.x - lo.x, math.max(hi.y - lo.y, hi.z - lo.z));
  final shots = shotsOf(
    lo,
    hi,
    lo,
    hi,
    detail: (front, math.max(plan.w, plan.h) * 1.15),
    end: (Vector3((lo.x + hi.x) / 2, hi.y, (lo.z + hi.z) / 2), big * 1.1),
  );
  // (A box is looked into from above.)
  shots['inside'] = ItemShot((lo + hi) / 2, big * 1.1, -0.85, 0.45);
  shots['cap'] = ItemShot((lo + hi) / 2, big * 1.15, -0.62, 0.7);
  // (Where the marker wrote: the left wall, or the top.)
  shots['marker'] = ItemShot((lo + hi) / 2, big * 1.15, -0.5, -0.95);
  final shut = plan.state == 'closed' || plan.state == 'taped';
  final flat = const {
    'shipping',
    'lid',
    'mailer',
    'flat',
    'pizza',
  }.contains(plan.spec.id);
  final info = ItemInfo(
    family: 'box',
    material: plan.material,
    hold: Vector3(0, plan.h / 2, 0),
    holdRadius: math.min(plan.w, plan.d) / 2,
    bounds: (lo, hi),
    // (A shut flat box is seen from above, not by its edge.)
    icon: shut && hi.y - lo.y < 0.3 * math.max(hi.x - lo.x, hi.z - lo.z)
        ? const IconView(yaw: 0.4, pitch: -0.85)
        : null,
    points: {'front': front, 'top': topAt},
    game: {
      'type': plan.spec.id,
      'state': plan.state,
      'container': true,
      'open': !shut,
      'contents': plan.fill,
      // (A shut, flat-topped box can be stood on: where its top is.)
      'surfaceTop': shut && flat ? (plan.h * 10000).round() / 10000 : null,
      'taped': plan.state == 'taped',
      'label': plan.units.any((u) => u.label),
      'handlingIcons': plan.units.any((u) => u.icons),
      'marker': d.part('boxScribble') == 'word' ? boxWordOf(d) : null,
      'wear': (plan.wear * 100).round() / 100,
      'boxes': plan.units.where((u) => u.kind != 'lid').length,
      'widthMm': (plan.w * 10000).round() / 10,
      'heightMm': (plan.h * 10000).round() / 10,
      'depthMm': (plan.d * 10000).round() / 10,
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintBoxPage(d, look.textureScale)),
    info: info,
    shots: shots,
  );
}

class _Boxes {
  _Boxes(this.plan);
  final BoxPlan plan;
  final parts = Parts();

  double get t => plan.wall;

  /// A flap's play at its sides.
  static const m = 0.002;

  Facets of(String name, BoxUnit u) =>
      parts.of(plan.units.length > 1 ? '$name${u.index}' : name, Surf.solid);

  _Xf place(BoxUnit u) =>
      (p) => _rotY(p, u.yaw) + Vector3(u.x, u.y, u.z);

  void within(Facets f, _Xf xf, void Function() build) {
    final before = f.transform;
    f.transform = xf;
    build();
    f.transform = before;
  }

  // ---------------------------------------------------------- maps

  /// Wall [i] of [u] (front, right, back, left), the strip's height
  /// standing for [top] metres.
  UvMap wall(BoxUnit u, int i, [double? top]) {
    final tx = boxFaceTex(u, i), h = top ?? u.h, w = u.w, d = u.d;
    return switch (i) {
      0 => (p) => tx.at((p.x + w / 2) / w, (h - p.y) / h),
      1 => (p) => tx.at((d / 2 - p.z) / d, (h - p.y) / h),
      2 => (p) => tx.at((w / 2 - p.x) / w, (h - p.y) / h),
      _ => (p) => tx.at((p.z + d / 2) / d, (h - p.y) / h),
    };
  }

  /// [u]'s top, seen from above with the front at the bottom.
  UvMap top(BoxUnit u) {
    final tx = boxTopTex(u);
    return (p) => tx.at((p.x + u.w / 2) / u.w, (p.z + u.d / 2) / u.d);
  }

  late final crease = flat(BoxAtlas.crease);

  /// A cut edge [len] metres long: the flute, [along] metres from its
  /// start and [across] (0..1) through the board.
  UvMap cut(
    double len,
    double Function(Vector3 p) along,
    double Function(Vector3 p) across, {
    bool side = false,
  }) {
    if (!plan.fluted) return flat(BoxAtlas.boardEdge);
    final ke = math.min(2 * plan.texels, 126 / math.max(len, 1e-6));
    final tx = side ? BoxAtlas.fluteSide : BoxAtlas.flute;
    return (p) =>
        tx.at((along(p) * ke / 128).clamp(0.0, 1.0), across(p).clamp(0.0, 1.0));
  }

  /// An inner wall: [u] along it, the dark growing down to [y0].
  UvMap innerWall(double Function(Vector3 p) u, double y0, double y1) =>
      (p) => BoxAtlas.innerWall.at(u(p), (y1 - p.y) / math.max(1e-6, y1 - y0));

  // ---------------------------------------------------------- pieces

  /// A flap lying shut from its hinge (local: x along the hinge from
  /// [x0] to [x1], y up through the board, -z its [len]) turned up by
  /// [theta], its hinge [dist] from the middle at [y], on the side
  /// [yaw] turns it to.
  _Xf hinge(double yaw, double y, double dist, double theta, _Xf place) {
    final c = math.cos(theta), s = math.sin(theta);
    return (p) {
      final v = -p.z, n = p.y;
      return place(
        _rotY(_v(p.x, y + v * s + n * c, dist - v * c + n * s), yaw),
      );
    };
  }

  void flap(
    Facets f,
    _Xf xf,
    double x0,
    double x1,
    double len, {
    required UvMap outer,
    required UvMap inner,
    bool endCut = true,
    double? thick,
  }) {
    final th = thick ?? t;
    within(f, xf, () {
      _slab(
        f,
        _v(x0, 0, -len),
        _v(x1, th, 0),
        py: outer,
        ny: inner,
        nz: endCut ? cut(x1 - x0, (p) => p.x - x0, (p) => p.y / th) : crease,
        px: cut(len, (p) => -p.z, (p) => p.y / th, side: true),
        nx: cut(len, (p) => -p.z, (p) => p.y / th, side: true),
        pz: crease,
      );
    });
  }

  UvMap innerFlap(double x0, double x1, double len) =>
      (p) => BoxAtlas.innerFlap.at((p.x - x0) / (x1 - x0), -p.z / len);

  UvMap plainFlap(double x0, double x1, double len) =>
      (p) => BoxAtlas.plainOut.at((p.x - x0) / (x1 - x0), -p.z / len);

  /// A tray: outer walls up to [h] (the sides to [sideTop]), inner walls
  /// [tx] (sides) and [tz] (front and back) in, from [bottom] up, a rim
  /// and a floor at [floor] (null: none, something fills it).
  void tray(
    Facets out,
    Facets ins,
    BoxUnit u, {
    required double h,
    double? sideTop,
    required double tx,
    required double tz,
    required double bottom,
    double? floor,
    bool cutRim = false,
  }) {
    final w2 = u.w / 2, d2 = u.d / 2, hs = sideTop ?? h;
    final xi = w2 - tx, zi = d2 - tz;
    final c = _v(0, h / 2, 0);
    // Outer walls.
    out.face(
      [_v(-w2, h, d2), _v(w2, h, d2), _v(w2, 0, d2), _v(-w2, 0, d2)],
      wall(u, 0),
      inside: c,
    );
    out.face(
      [_v(w2, hs, d2), _v(w2, hs, -d2), _v(w2, 0, -d2), _v(w2, 0, d2)],
      wall(u, 1),
      inside: c,
    );
    out.face(
      [_v(w2, h, -d2), _v(-w2, h, -d2), _v(-w2, 0, -d2), _v(w2, 0, -d2)],
      wall(u, 2),
      inside: c,
    );
    out.face(
      [_v(-w2, hs, -d2), _v(-w2, hs, d2), _v(-w2, 0, d2), _v(-w2, 0, -d2)],
      wall(u, 3),
      inside: c,
    );
    // Rims: the sides' full length, the front's and back's between them.
    final below = _v(0, -1, 0);
    UvMap rim(double len, bool alongX, double from, double thick) => cutRim
        ? cut(
            len,
            (p) => (alongX ? p.x : p.z) + len / 2,
            (p) => ((alongX ? p.z : p.x).abs() - from) / thick,
          )
        : crease;
    for (final s in [-1.0, 1.0]) {
      ins.face(
        [
          _v(s * xi, hs, -d2),
          _v(s * w2, hs, -d2),
          _v(s * w2, hs, d2),
          _v(s * xi, hs, d2),
        ],
        rim(u.d, false, xi, tx),
        inside: below,
      );
      ins.face(
        [
          _v(-xi, h, s * zi),
          _v(xi, h, s * zi),
          _v(xi, h, s * d2),
          _v(-xi, h, s * d2),
        ],
        rim(2 * xi, true, zi, tz),
        inside: below,
      );
      if (hs > h + 1e-6) {
        // (A rail's ends, above the front and back walls.)
        for (final e in [-1.0, 1.0]) {
          ins.face(
            [
              _v(s * xi, hs, e * d2),
              _v(s * w2, hs, e * d2),
              _v(s * w2, h, e * d2),
              _v(s * xi, h, e * d2),
            ],
            crease,
            inside: c,
          );
        }
      }
    }
    // Inner walls, facing in.
    final far = 4 * (u.w + u.d);
    ins.face(
      [_v(-xi, h, zi), _v(xi, h, zi), _v(xi, bottom, zi), _v(-xi, bottom, zi)],
      innerWall((p) => (xi - p.x) / (2 * xi), floor ?? bottom, h),
      inside: _v(0, h / 2, far),
    );
    ins.face(
      [
        _v(-xi, h, -zi),
        _v(xi, h, -zi),
        _v(xi, bottom, -zi),
        _v(-xi, bottom, -zi),
      ],
      innerWall((p) => (p.x + xi) / (2 * xi), floor ?? bottom, h),
      inside: _v(0, h / 2, -far),
    );
    for (final s in [-1.0, 1.0]) {
      ins.face(
        [
          _v(s * xi, hs, -zi),
          _v(s * xi, hs, zi),
          _v(s * xi, bottom, zi),
          _v(s * xi, bottom, -zi),
        ],
        innerWall((p) => (p.z + zi) / (2 * zi), floor ?? bottom, hs),
        inside: _v(s * far, h / 2, 0),
      );
    }
    if (floor != null) {
      ins.face(
        [
          _v(-xi, floor, -zi),
          _v(xi, floor, -zi),
          _v(xi, floor, zi),
          _v(-xi, floor, zi),
        ],
        (p) => BoxAtlas.floor.at((p.x + xi) / (2 * xi), (p.z + zi) / (2 * zi)),
        inside: below,
      );
    }
  }

  /// What is in a tray [xi] by [zi] (half sizes) from [floor] up to
  /// [h]: the height the inner walls start at, and whether the floor
  /// shows.
  (double, bool) contents(
    BoxUnit u,
    double xi,
    double zi,
    double floor,
    double h,
  ) {
    if (!plan.showsFill || !u.open) return (floor, true);
    final f = of('contents', u);
    final hi = h - floor;
    f.transform = place(u);
    try {
      return _contents(f, xi, zi, floor, hi);
    } finally {
      f.transform = null;
    }
  }

  (double, bool) _contents(
    Facets f,
    double xi,
    double zi,
    double floor,
    double hi,
  ) {
    if (plan.fill == 'peanuts') {
      // A mound: level round the walls, up in the middle.
      final ym = floor + hi * 0.7, bump = math.min(hi * 0.14, 0.035);
      final r = math.Random(plan.seed);
      final ring = [
        for (final (x, z) in const [
          (-1, -1),
          (0, -1),
          (1, -1),
          (1, 0),
          (1, 1),
          (0, 1),
          (-1, 1),
          (-1, 0), //
        ])
          _v(x * xi, ym, z * zi),
      ];
      final mids = [
        for (var i = 0; i < 8; i++)
          ring[i] * 0.5 +
              _v(0, ym * 0.5 + bump * (0.4 + 0.5 * r.nextDouble()), 0),
      ];
      final peak = _v(xi * 0.1, ym + bump * 1.25, -zi * 0.08);
      (double, double) uv(Vector3 p) =>
          BoxAtlas.peanuts.at((p.x + xi) / (2 * xi), (p.z + zi) / (2 * zi));
      final below = _v(0, floor - 1, 0);
      for (var i = 0; i < 8; i++) {
        final j = (i + 1) % 8;
        f.face([ring[i], ring[j], mids[j], mids[i]], uv, inside: below);
        f.face([mids[i], mids[j], peak], uv, inside: below);
      }
      return (ym, false);
    }
    // A few things standing on the floor, clear of each other and the
    // walls.
    final ih = hi * 0.72;
    UvMap band(Tex tx, double y1) =>
        (p) => tx.at(0.5, (y1 - p.y) / math.max(1e-6, y1 - floor));
    final ha = ih * 0.8;
    _slab(
      f,
      _v(-0.84 * xi, floor, -0.86 * zi),
      _v(-0.1 * xi, floor + ha, 0.08 * zi),
      pz: band(BoxAtlas.itemA, floor + ha),
      nz: band(BoxAtlas.itemA, floor + ha),
      px: band(BoxAtlas.itemA, floor + ha),
      nx: band(BoxAtlas.itemA, floor + ha),
      py: flat(BoxAtlas.itemTop(0)),
    );
    final hc = ih * 0.38;
    _slab(
      f,
      _v(0.12 * xi, floor, -0.84 * zi),
      _v(0.8 * xi, floor + hc, -0.3 * zi),
      pz: band(BoxAtlas.itemC, floor + hc),
      nz: band(BoxAtlas.itemC, floor + hc),
      px: band(BoxAtlas.itemC, floor + hc),
      nx: band(BoxAtlas.itemC, floor + hc),
      py: flat(BoxAtlas.itemTop(2)),
    );
    // A can.
    final cr = 0.3 * math.min(xi, zi), cx = 0.46 * xi, cz = 0.42 * zi;
    final hb = math.min(ih, math.max(cr * 2.4, ih * 0.5));
    const sides = 8;
    final lo = <Vector3>[], hiRing = <Vector3>[];
    for (var i = 0; i < sides; i++) {
      final a = (i + 0.5) / sides * 2 * math.pi;
      lo.add(_v(cx + cr * math.cos(a), floor, cz + cr * math.sin(a)));
      hiRing.add(_v(cx + cr * math.cos(a), floor + hb, cz + cr * math.sin(a)));
    }
    final mid = _v(cx, floor + hb / 2, cz);
    for (var i = 0; i < sides; i++) {
      final j = (i + 1) % sides;
      f.face(
        [hiRing[i], hiRing[j], lo[j], lo[i]],
        band(BoxAtlas.itemB, floor + hb),
        inside: mid,
      );
    }
    f.face(hiRing, flat(BoxAtlas.itemTop(1)), inside: mid);
    return (floor, true);
  }

  /// A shut box's skin: four walls up to [h] and a top, the front right
  /// top corner crushed in if [dent].
  void shell(Facets f, BoxUnit u, double h, {bool dent = false}) {
    final w2 = u.w / 2, d2 = u.d / 2;
    final c = _v(0, h / 2, 0);
    final back = [
      _v(w2, h, -d2), _v(-w2, h, -d2), _v(-w2, 0, -d2), _v(w2, 0, -d2), //
    ];
    final left = [
      _v(-w2, h, -d2), _v(-w2, h, d2), _v(-w2, 0, d2), _v(-w2, 0, -d2), //
    ];
    f.face(back, wall(u, 2, h), inside: c);
    f.face(left, wall(u, 3, h), inside: c);
    if (!dent) {
      f.face(
        [_v(-w2, h, d2), _v(w2, h, d2), _v(w2, 0, d2), _v(-w2, 0, d2)],
        wall(u, 0, h),
        inside: c,
      );
      f.face(
        [_v(w2, h, d2), _v(w2, h, -d2), _v(w2, 0, -d2), _v(w2, 0, d2)],
        wall(u, 1, h),
        inside: c,
      );
      f.face(
        [_v(-w2, h, -d2), _v(w2, h, -d2), _v(w2, h, d2), _v(-w2, h, d2)],
        top(u),
        inside: c,
      );
      return;
    }
    final k = math.min(0.035, 0.16 * math.min(u.w, math.min(h, u.d)));
    final pa = _v(w2 - k, h, d2),
        pb = _v(w2, h, d2 - k),
        pc = _v(w2, h - k, d2);
    final px = _v(w2 - 0.42 * k, h - 0.42 * k, d2 - 0.42 * k);
    f.face(
      [_v(-w2, h, d2), pa, pc, _v(w2, 0, d2), _v(-w2, 0, d2)],
      wall(u, 0, h),
      inside: c,
    );
    f.face(
      [pb, _v(w2, h, -d2), _v(w2, 0, -d2), _v(w2, 0, d2), pc],
      wall(u, 1, h),
      inside: c,
    );
    f.face(
      [_v(-w2, h, -d2), _v(w2, h, -d2), pb, pa, _v(-w2, h, d2)],
      top(u),
      inside: c,
    );
    f.face([pa, pb, px], top(u), inside: c);
    f.face([pa, px, pc], wall(u, 0, h), inside: c);
    f.face([pb, pc, px], wall(u, 1, h), inside: c);
  }

  // ---------------------------------------------------------- units

  void unit(BoxUnit u) {
    switch (u.kind) {
      case 'ship':
        ship(u);
      case 'lidBase':
        lidBase(u);
      case 'lid':
        lid(u);
      case 'mailer':
        mailer(u);
      case 'carry':
        carry(u);
      case 'pizza':
        pizza(u);
      case 'pile':
        pile(u);
    }
  }

  void ship(BoxUnit u) {
    final body = of('box', u), pl = place(u);
    if (!u.open) {
      within(body, pl, () => shell(body, u, u.h, dent: u.dent));
      return;
    }
    final ins = of('inside', u), w2 = u.w / 2, d2 = u.d / 2;
    final (bottom, showFloor) = contents(u, w2 - t, d2 - t, t, u.h);
    within(body, pl, () {
      within(ins, pl, () {
        tray(
          body,
          ins,
          u,
          h: u.h,
          tx: t,
          tz: t,
          bottom: bottom,
          floor: showFloor ? t : null,
        );
      });
    });
    // The flaps: the long ones (front, back), the short ones (sides),
    // each on its own side of its wall.
    final r = math.Random(plan.seed + u.index * 7);
    double deg(double a) => (a + (r.nextDouble() - 0.5) * 8) * math.pi / 180;
    final half = u.state == 'half';
    final angles = half
        ? [deg(58), deg(36), deg(104), deg(122)]
        : [deg(128), deg(116), deg(138), deg(110)];
    final fl = of('flaps', u);
    final len = d2 - 0.003, tt = boxTopTex(u);
    final x0 = -w2 + m, x1 = w2 - m;
    flap(
      fl,
      hinge(0, u.h, d2, angles[0], pl),
      x0,
      x1,
      len,
      outer: (p) => tt.at((p.x + w2) / u.w, (u.d + p.z) / u.d),
      inner: innerFlap(x0, x1, len),
    );
    flap(
      fl,
      hinge(math.pi, u.h, d2, angles[1], pl),
      x0,
      x1,
      len,
      outer: (p) => tt.at((w2 - p.x) / u.w, -p.z / u.d),
      inner: innerFlap(x0, x1, len),
    );
    final z0 = -d2 + m, z1 = d2 - m;
    for (final (i, yaw) in [(2, -math.pi / 2), (3, math.pi / 2)]) {
      flap(
        fl,
        hinge(yaw, u.h, w2, angles[i], pl),
        z0,
        z1,
        math.min(len, w2 - 0.003),
        outer: plainFlap(z0, z1, len),
        inner: innerFlap(z0, z1, len),
      );
    }
  }

  void lidBase(BoxUnit u) {
    final body = of('box', u), pl = place(u);
    final lidU = plan.units[1];
    if (!u.open) {
      // (Under the lid's skirt the base is not built.)
      final h = lidU.y, w2 = u.w / 2, d2 = u.d / 2, c = _v(0, h / 2, 0);
      within(body, pl, () {
        for (final (i, pts) in [
          [_v(-w2, h, d2), _v(w2, h, d2), _v(w2, 0, d2), _v(-w2, 0, d2)],
          [_v(w2, h, d2), _v(w2, h, -d2), _v(w2, 0, -d2), _v(w2, 0, d2)],
          [_v(w2, h, -d2), _v(-w2, h, -d2), _v(-w2, 0, -d2), _v(w2, 0, -d2)],
          [_v(-w2, h, -d2), _v(-w2, h, d2), _v(-w2, 0, d2), _v(-w2, 0, -d2)],
        ].indexed) {
          body.face(pts, wall(u, i), inside: c);
        }
      });
      return;
    }
    final ins = of('inside', u), w2 = u.w / 2, d2 = u.d / 2;
    final (bottom, showFloor) = contents(u, w2 - t, d2 - t, t, u.h);
    within(body, pl, () {
      within(ins, pl, () {
        tray(
          body,
          ins,
          u,
          h: u.h,
          tx: t,
          tz: t,
          bottom: bottom,
          floor: showFloor ? t : null,
          cutRim: true,
        );
      });
    });
  }

  void lid(BoxUnit u) {
    final f = of('lid', u), base = plan.units[0];
    final w2 = u.w / 2, d2 = u.d / 2, hs = u.h, g = plan.lidGap;
    final c = _v(0, hs / 2, 0);
    final off = base.open;
    _Xf xf = place(u);
    if (off) {
      // The lid off: stood on its back edge behind the base, leaning on
      // it, its top toward the base.
      const lean = 0.25, clear = 0.004;
      final cs = math.cos(lean), sn = math.sin(lean);
      final ez = -base.d / 2, ey = base.h;
      final oz = u.d * cs > ey
          ? ez - (clear + ey * sn) / cs
          : ez - clear - u.d * sn;
      xf = (p) {
        final a = p.z + d2, n = hs - p.y;
        return _v(-p.x, a * cs + n * sn, oz + a * sn - n * cs);
      };
    }
    within(f, xf, () {
      for (final (i, pts) in [
        [_v(-w2, hs, d2), _v(w2, hs, d2), _v(w2, 0, d2), _v(-w2, 0, d2)],
        [_v(w2, hs, d2), _v(w2, hs, -d2), _v(w2, 0, -d2), _v(w2, 0, d2)],
        [_v(w2, hs, -d2), _v(-w2, hs, -d2), _v(-w2, 0, -d2), _v(w2, 0, -d2)],
        [_v(-w2, hs, -d2), _v(-w2, hs, d2), _v(-w2, 0, d2), _v(-w2, 0, -d2)],
      ].indexed) {
        f.face(pts, wall(u, i), inside: c);
      }
      f.face(
        [_v(-w2, hs, -d2), _v(w2, hs, -d2), _v(w2, hs, d2), _v(-w2, hs, d2)],
        top(u),
        inside: c,
      );
      // The skirt's bottom edge: in to the base when shut, the board's
      // own thickness when off.
      final in2 = off ? t : g, xi = w2 - in2, zi = d2 - in2;
      final above = _v(0, hs, 0);
      UvMap edge(double len, bool alongX, double from) => off
          ? cut(
              len,
              (p) => (alongX ? p.x : p.z) + len / 2,
              (p) => ((alongX ? p.z : p.x).abs() - from) / in2,
            )
          : crease;
      for (final s in [-1.0, 1.0]) {
        f.face(
          [
            _v(s * xi, 0, -d2),
            _v(s * w2, 0, -d2),
            _v(s * w2, 0, d2),
            _v(s * xi, 0, d2),
          ],
          edge(u.d, false, xi),
          inside: above,
        );
        f.face(
          [
            _v(-xi, 0, s * zi),
            _v(xi, 0, s * zi),
            _v(xi, 0, s * d2),
            _v(-xi, 0, s * d2),
          ],
          edge(2 * xi, true, zi),
          inside: above,
        );
      }
      if (!off) return;
      // Its inside.
      final ht = hs - t, far = 4 * (u.w + u.d);
      UvMap inner(double Function(Vector3) uu) =>
          (p) => BoxAtlas.innerFlap.at(uu(p), (ht - p.y) / ht);
      f.face(
        [_v(-xi, ht, zi), _v(xi, ht, zi), _v(xi, 0, zi), _v(-xi, 0, zi)],
        inner((p) => (p.x + xi) / (2 * xi)),
        inside: _v(0, ht / 2, far),
      );
      f.face(
        [_v(-xi, ht, -zi), _v(xi, ht, -zi), _v(xi, 0, -zi), _v(-xi, 0, -zi)],
        inner((p) => (p.x + xi) / (2 * xi)),
        inside: _v(0, ht / 2, -far),
      );
      for (final s in [-1.0, 1.0]) {
        f.face(
          [
            _v(s * xi, ht, -zi),
            _v(s * xi, ht, zi),
            _v(s * xi, 0, zi),
            _v(s * xi, 0, -zi),
          ],
          inner((p) => (p.z + zi) / (2 * zi)),
          inside: _v(s * far, ht / 2, 0),
        );
      }
      f.face(
        [_v(-xi, ht, -zi), _v(xi, ht, -zi), _v(xi, ht, zi), _v(-xi, ht, zi)],
        (p) =>
            BoxAtlas.innerFlap.at((p.x + xi) / (2 * xi), (p.z + zi) / (2 * zi)),
        inside: _v(0, hs + 1, 0),
      );
    });
  }

  void mailer(BoxUnit u) {
    final body = of('box', u), pl = place(u);
    final w2 = u.w / 2, d2 = u.d / 2;
    final rail = math.min(0.004, u.h * 0.12), ht = u.h - rail;
    final ts = math.min(2 * t, u.w / 8), xi = w2 - ts;
    final c = _v(0, ht / 2, 0);
    if (!u.open) {
      within(body, pl, () {
        body.face(
          [_v(-w2, ht, d2), _v(w2, ht, d2), _v(w2, 0, d2), _v(-w2, 0, d2)],
          wall(u, 0),
          inside: c,
        );
        body.face(
          [_v(w2, ht, -d2), _v(-w2, ht, -d2), _v(-w2, 0, -d2), _v(w2, 0, -d2)],
          wall(u, 2),
          inside: c,
        );
        body.face(
          [_v(w2, u.h, d2), _v(w2, u.h, -d2), _v(w2, 0, -d2), _v(w2, 0, d2)],
          wall(u, 1),
          inside: c,
        );
        body.face(
          [
            _v(-w2, u.h, -d2),
            _v(-w2, u.h, d2),
            _v(-w2, 0, d2),
            _v(-w2, 0, -d2),
          ],
          wall(u, 3),
          inside: c,
        );
        // The lid, between the side walls' rolled tops.
        body.face(
          [_v(-xi, ht, -d2), _v(xi, ht, -d2), _v(xi, ht, d2), _v(-xi, ht, d2)],
          top(u),
          inside: c,
        );
        for (final s in [-1.0, 1.0]) {
          body.face(
            [
              _v(s * xi, u.h, -d2),
              _v(s * w2, u.h, -d2),
              _v(s * w2, u.h, d2),
              _v(s * xi, u.h, d2),
            ],
            crease,
            inside: c,
          );
          body.face(
            [
              _v(s * xi, u.h, -d2),
              _v(s * xi, u.h, d2),
              _v(s * xi, ht, d2),
              _v(s * xi, ht, -d2),
            ],
            crease,
            inside: _v(s * 4 * u.w, ht, 0),
          );
          for (final e in [-1.0, 1.0]) {
            body.face(
              [
                _v(s * xi, u.h, e * d2),
                _v(s * w2, u.h, e * d2),
                _v(s * w2, ht, e * d2),
                _v(s * xi, ht, e * d2),
              ],
              crease,
              inside: c,
            );
          }
        }
      });
      return;
    }
    final ins = of('inside', u);
    final (bottom, showFloor) = contents(u, xi, d2 - t, t, ht);
    within(body, pl, () {
      within(ins, pl, () {
        tray(
          body,
          ins,
          u,
          h: ht,
          sideTop: u.h,
          tx: ts,
          tz: t,
          bottom: bottom,
          floor: showFloor ? t : null,
        );
      });
    });
    // The lid on its back edge, its tuck flap on its front edge and an
    // ear on each side.
    final half = u.state == 'half';
    final theta = (half ? 38 : 108) * math.pi / 180;
    final lidXf = hinge(math.pi, ht, d2, theta, pl);
    final lf = of('lid', u), xw = xi - m, len = u.d - t - 0.004;
    final tt = boxTopTex(u);
    flap(
      lf,
      lidXf,
      -xw,
      xw,
      len,
      outer: (p) => tt.at((w2 - p.x) / u.w, -p.z / u.d),
      inner: innerFlap(-xw, xw, len),
      endCut: false,
    );
    final beta = (half ? 80 : 35) * math.pi / 180;
    final cb = math.cos(beta), sb = math.sin(beta);
    final tl = math.min(ht * 0.75, len * 0.55), xa = xw - 0.004;
    flap(
      lf,
      (p) {
        final v = -p.z, n = p.y;
        return lidXf(_v(p.x, -v * sb + n * cb, -(len + v * cb + n * sb)));
      },
      -xa,
      xa,
      tl,
      outer: plainFlap(-xa, xa, tl),
      inner: innerFlap(-xa, xa, tl),
    );
    final be = (half ? 85 : 75) * math.pi / 180;
    final ce = math.cos(be), se = math.sin(be);
    final ew = math.min(0.3 * len, 0.08), el = math.min(0.045, 0.2 * len);
    for (final s in [-1.0, 1.0]) {
      within(
        lf,
        (p) {
          final x = s * (xw + p.x * ce + p.y * se);
          return lidXf(_v(x, -p.x * se + p.y * ce, p.z));
        },
        () {
          _slab(
            lf,
            _v(0, 0, -len),
            _v(el, t, -(len - ew)),
            py: (p) => BoxAtlas.plainOut.at(p.x / el, (p.z + len) / ew),
            ny: (p) => BoxAtlas.innerFlap.at(p.x / el, (p.z + len) / ew),
            px: cut(ew, (p) => p.z + len, (p) => p.y / t),
            pz: cut(el, (p) => p.x, (p) => p.y / t, side: true),
            nz: cut(el, (p) => p.x, (p) => p.y / t, side: true),
            nx: crease,
          );
        },
      );
    }
  }

  void carry(BoxUnit u) {
    final body = of('box', u), pl = place(u);
    within(body, pl, () => shell(body, u, u.h, dent: u.dent));
    // The handle: a plastic strap arched over the top, its ends on it.
    final f = of('handle', u);
    final a = math.min(0.28 * u.w, 0.09), hh = math.min(0.035, 0.6 * a);
    final hz = math.min(0.011, u.d / 5);
    const th = 0.004;
    final h = u.h;
    final outer = [
      (-a, h),
      (-0.8 * a, h + 0.75 * hh),
      (-0.35 * a, h + hh),
      (0.35 * a, h + hh),
      (0.8 * a, h + 0.75 * hh),
      (a, h),
    ];
    final inner = [
      (-a + 1.3 * th, h),
      (-0.8 * a + th, h + 0.75 * hh - th),
      (-0.35 * a, h + hh - th),
      (0.35 * a, h + hh - th),
      (0.8 * a - th, h + 0.75 * hh - th),
      (a - 1.3 * th, h),
    ];
    final uv = flat(BoxAtlas.handle), lit = flat(BoxAtlas.handleLit);
    within(f, pl, () {
      for (var i = 0; i + 1 < outer.length; i++) {
        final (ox0, oy0) = outer[i];
        final (ox1, oy1) = outer[i + 1];
        final (ix0, iy0) = inner[i];
        final (ix1, iy1) = inner[i + 1];
        final om = _v((ox0 + ox1) / 2, (oy0 + oy1) / 2, 0);
        final im = _v((ix0 + ix1) / 2, (iy0 + iy1) / 2, 0);
        f.face(
          [
            _v(ox0, oy0, -hz),
            _v(ox1, oy1, -hz),
            _v(ox1, oy1, hz),
            _v(ox0, oy0, hz),
          ],
          i == 2 ? lit : uv,
          inside: im,
        );
        f.face(
          [
            _v(ix0, iy0, -hz),
            _v(ix1, iy1, -hz),
            _v(ix1, iy1, hz),
            _v(ix0, iy0, hz),
          ],
          uv,
          inside: om,
        );
        for (final s in [-1.0, 1.0]) {
          f.face(
            [
              _v(ox0, oy0, s * hz),
              _v(ox1, oy1, s * hz),
              _v(ix1, iy1, s * hz),
              _v(ix0, iy0, s * hz),
            ],
            uv,
            inside: (om + im) / 2,
          );
        }
      }
    });
  }

  void pizza(BoxUnit u) {
    final body = of('box', u), pl = place(u);
    final w2 = u.w / 2, d2 = u.d / 2, h = u.h;
    // The outline from above: back right, the tip (front), back left.
    final pb = (w2, -d2), pc = (0.0, d2), pa = (-w2, -d2);
    final side = u.side;
    final c = _v(0, h / 2, -d2 / 3);
    final tR = boxFaceTex(u, 0), tB = boxFaceTex(u, 1), tL = boxFaceTex(u, 2);
    double along((double, double) from, Vector3 p) {
      final dx = p.x - from.$1, dz = p.z - from.$2;
      return math.sqrt(dx * dx + dz * dz);
    }

    (double, double) right(Vector3 p) =>
        tR.at(along(pc, p) / side, (h - p.y) / h);
    (double, double) back(Vector3 p) => tB.at((w2 - p.x) / u.w, (h - p.y) / h);
    (double, double) left(Vector3 p) =>
        tL.at(along(pa, p) / side, (h - p.y) / h);
    void walls(Facets f) {
      for (final (a, b, uv) in [
        (pc, pb, right),
        (pb, pa, back),
        (pa, pc, left),
      ]) {
        f.face(
          [
            _v(a.$1, h, a.$2),
            _v(b.$1, h, b.$2),
            _v(b.$1, 0, b.$2),
            _v(a.$1, 0, a.$2),
          ],
          uv,
          inside: c,
        );
      }
    }

    if (!u.open) {
      within(body, pl, () {
        walls(body);
        body.face(
          [_v(pa.$1, h, pa.$2), _v(pb.$1, h, pb.$2), _v(pc.$1, h, pc.$2)],
          top(u),
          inside: c,
        );
      });
      return;
    }
    // The tray: its inside a wall's thickness in from each edge.
    final per = u.w + 2 * side, inR = u.w * u.d / per;
    final ix = 0.0, iz = (u.w * d2 + side * -d2 + side * -d2) / per;
    final k = 1 - t / inR;
    (double, double) inset((double, double) p, [double kk = 0]) {
      final s = kk == 0 ? k : kk;
      return (ix + (p.$1 - ix) * s, iz + (p.$2 - iz) * s);
    }

    final qa = inset(pa), qb = inset(pb), qc = inset(pc);
    final ins = of('inside', u);
    final fy = math.min(t, h * 0.3);
    final below = _v(0, -1, 0);
    within(body, pl, () => walls(body));
    within(ins, pl, () {
      for (final (a, b, qa2, qb2, isBack) in [
        (pc, pb, qc, qb, false),
        (pb, pa, qb, qa, true),
        (pa, pc, qa, qc, false),
      ]) {
        final len = math
            .sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2))
            .toDouble();
        // The rim: a fold at the back (the lid's hinge), cut edges on
        // the sides.
        ins.face(
          [
            _v(a.$1, h, a.$2),
            _v(b.$1, h, b.$2),
            _v(qb2.$1, h, qb2.$2),
            _v(qa2.$1, h, qa2.$2),
          ],
          isBack
              ? crease
              : cut(len, (p) => along(a, p), (p) => 0.5, side: true),
          inside: below,
        );
        final mx = (a.$1 + b.$1) / 2, mz = (a.$2 + b.$2) / 2;
        final il = math
            .sqrt(math.pow(qa2.$1 - qb2.$1, 2) + math.pow(qa2.$2 - qb2.$2, 2))
            .toDouble();
        ins.face(
          [
            _v(qa2.$1, h, qa2.$2),
            _v(qb2.$1, h, qb2.$2),
            _v(qb2.$1, fy, qb2.$2),
            _v(qa2.$1, fy, qa2.$2),
          ],
          innerWall((p) => along(qa2, p) / il, fy, h),
          // (Facing in: away from a point far outside this wall.)
          inside: _v(ix + (mx - ix) * 50, h / 2, iz + (mz - iz) * 50),
        );
      }
      ins.face(
        [_v(qa.$1, fy, qa.$2), _v(qb.$1, fy, qb.$2), _v(qc.$1, fy, qc.$2)],
        (p) => BoxAtlas.floor.at((p.x + w2) / u.w, (p.z + d2) / u.d),
        inside: below,
      );
    });
    if (plan.showsFill) {
      // A slice, clear of the walls.
      final f = of('contents', u);
      final sa = inset(pa, k * 0.82), sb = inset(pb, k * 0.82);
      final sc = inset(pc, k * 0.82);
      final sy = fy + math.min(0.012, (h - fy) * 0.45);
      final mid = _v(ix, fy, iz);
      within(f, pl, () {
        f.face(
          [_v(sa.$1, sy, sa.$2), _v(sb.$1, sy, sb.$2), _v(sc.$1, sy, sc.$2)],
          (p) => BoxAtlas.slice.at((p.x + w2) / u.w, (p.z + d2) / u.d),
          inside: mid,
        );
        for (final (a, b) in [(sa, sb), (sb, sc), (sc, sa)]) {
          f.face(
            [
              _v(a.$1, sy, a.$2),
              _v(b.$1, sy, b.$2),
              _v(b.$1, fy, b.$2),
              _v(a.$1, fy, a.$2),
            ],
            flat(BoxAtlas.crust),
            inside: mid,
          );
        }
      });
    }
    // The lid: a slab on the back edge.
    final theta = (u.state == 'half' ? 40 : 112) * math.pi / 180;
    final xf = hinge(math.pi, h, d2, theta, pl);
    final lf = of('lid', u), len = u.d - 0.004, a = w2 - m;
    final tt = boxTopTex(u);
    final mid = _v(0, t / 2, -len / 3);
    (double, double) outer(Vector3 p) => tt.at((w2 - p.x) / u.w, -p.z / u.d);
    (double, double) inner(Vector3 p) =>
        BoxAtlas.innerFlap.at((p.x + a) / (2 * a), -p.z / len);
    within(lf, xf, () {
      lf.face([_v(-a, t, 0), _v(a, t, 0), _v(0, t, -len)], outer, inside: mid);
      lf.face([_v(-a, 0, 0), _v(a, 0, 0), _v(0, 0, -len)], inner, inside: mid);
      lf.face(
        [_v(-a, 0, 0), _v(a, 0, 0), _v(a, t, 0), _v(-a, t, 0)],
        crease,
        inside: mid,
      );
      for (final s in [-1.0, 1.0]) {
        lf.face(
          [_v(s * a, 0, 0), _v(0, 0, -len), _v(0, t, -len), _v(s * a, t, 0)],
          cut(side, (p) => -p.z * side / len, (p) => p.y / t, side: true),
          inside: mid,
        );
      }
    });
  }

  void pile(BoxUnit u) {
    // Flat sheets in three bundles, each a little off the one under it.
    final f = of('box', u);
    const n = 3;
    const shifts = [
      (0.0, 0.0, 0.0),
      (0.011, -0.007, 0.035),
      (-0.009, 0.008, -0.05),
    ];
    final w2 = u.w / 2, d2 = u.d / 2;
    for (var i = 0; i < n; i++) {
      final y0 = u.h * i / n, y1 = u.h * (i + 1) / n;
      final (dx, dz, yaw) = shifts[i];
      final pl = place(u);
      final c = _v(0, (y0 + y1) / 2, 0);
      within(f, (p) => pl(_rotY(p, yaw) + _v(dx, 0, dz)), () {
        for (final (k, pts) in [
          [_v(-w2, y1, d2), _v(w2, y1, d2), _v(w2, y0, d2), _v(-w2, y0, d2)],
          [_v(w2, y1, d2), _v(w2, y1, -d2), _v(w2, y0, -d2), _v(w2, y0, d2)],
          [
            _v(w2, y1, -d2),
            _v(-w2, y1, -d2),
            _v(-w2, y0, -d2),
            _v(w2, y0, -d2),
          ],
          [
            _v(-w2, y1, -d2),
            _v(-w2, y1, d2),
            _v(-w2, y0, d2),
            _v(-w2, y0, -d2),
          ],
        ].indexed) {
          f.face(pts, wall(u, k), inside: c);
        }
        f.face(
          [_v(-w2, y1, -d2), _v(w2, y1, -d2), _v(w2, y1, d2), _v(-w2, y1, d2)],
          top(u),
          inside: c,
        );
      });
    }
  }
}
