/// A town square's set ([townSquareObjects]), from the owner's JRPG
/// pictures (2026-12-26): an eight-sided fountain, a street lamp with
/// two arms, a low iron railing, a stone bench, a flower planter, three
/// stone steps and a ruin's column; with their colour slots and
/// colourways ([townSquareSlots], [townSquareColourways]).
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. The lamp's glass is a
/// glowing part. Each stands on y = 0, its footprint centred on the
/// origin; nothing runs through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _stone = 'nt_rock', _iron = 'ph_gunmetal', _leaf = 'nt_frond';

typedef _Tones = ({int light, int mid, int dark});

// (Cut limestone.)
const _Tones _lime = (light: 0xFFD2BC94, mid: 0xFFB49470, dark: 0xFF7C5C48);
// (Glazed tiles.)
const _Tones _tile = (light: 0xFFF89C80, mid: 0xFFE07058, dark: 0xFFA04440);
// (A second glaze, beside them.)
const _Tones _glaze = (light: 0xFF8CD4D0, mid: 0xFF4CA4AC, dark: 0xFF2C6478);
// (Painted iron.)
const _Tones _paint = (light: 0xFF7CA4B4, mid: 0xFF44708C, dark: 0xFF2C4460);
// (Brass: collars, finials.)
const _Tones _brass = (light: 0xFFFFE08C, mid: 0xFFF2B43C, dark: 0xFFB8743C);
// (Leaves.)
const _Tones _green = (light: 0xFF94CC60, mid: 0xFF60A84C, dark: 0xFF3C7C3C);
// (Petals: the big flowers, then the small ones and the eyes.)
const _Tones _pink = (light: 0xFFF088AC, mid: 0xFFD8447C, dark: 0xFFA03068);
const _Tones _sun = (light: 0xFFFFF0A0, mid: 0xFFFFD048, dark: 0xFFD89030);
const _water = 0xFF2C7CA4, _shallow = 0xFF4CA4BC, _foam = 0xFFA8DCE4;
const _soil = 0xFF4C3440;
const _glassHot = 0xFFFFF8D0, _glass = 0xFFFFE08C, _glassLow = 0xFFFFC060;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as parts of [group]: glowing with
/// [lit].
void _buildAs(
  ShapeKit k,
  String group,
  void Function(NtKit n) make, {
  bool lit = false,
}) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(
      ShapePart(
        group,
        p.mesh,
        p.colour,
        p.transform,
        tex: lit ? null : p.tex,
        altTex: lit ? null : p.altTex,
        map: lit ? null : p.map,
        lit: lit,
      ),
    );
  }
}

NtRing _r(
  double y,
  double r,
  int c,
  String? tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double rough = 0,
  double lift = 0,
  double turn = 0,
  int lobes = 0,
  double lobe = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  rough: rough,
  lift: lift,
  turn: turn,
  lobes: lobes,
  lobe: lobe,
  tex: tex,
);

/// A flat face [a], [b], [c], [e] (counter-clockwise from outside), its
/// texture 0.8 m to a tile.
void _quad(
  NtKit n,
  Vector3 a,
  Vector3 b,
  Vector3 c,
  Vector3 e,
  int col,
  String? tex,
) {
  final w = math.max((b - a).length, (c - e).length) / 0.8;
  final h = math.max((e - a).length, (c - b).length) / 0.8;
  n.tri(a, b, c, col, tex: tex, ua: (0, 0), ub: (w, 0), uc: (w, h));
  n.tri(a, c, e, col, tex: tex, ua: (0, 0), ub: (w, h), uc: (0, h));
}

/// One course of a [_blocks]: its height, half its width and depth, and
/// the colour of the band from it up to the next.
typedef _Course = (double y, double hx, double hz, int c);

/// A squared stone (or bar) of moulded [courses] from the bottom up,
/// its middle at ([cx], [cz]): a band of four faces between each two,
/// its long faces cut in [cut] lengths; closed on top in [top] and
/// underneath in [under] if given.
void _blocks(
  NtKit n,
  List<_Course> courses, {
  String? tex = _stone,
  double cx = 0,
  double cz = 0,
  int cut = 1,
  int? top,
  int? under,
}) {
  Vector3 at(_Course g, double u, double v) =>
      Vector3(cx + g.$2 * u, g.$1, cz + g.$3 * v);
  for (var i = 0; i + 1 < courses.length; i++) {
    final lo = courses[i], hi = courses[i + 1];
    for (var j = 0; j < cut; j++) {
      final u0 = 2 * j / cut - 1, u1 = 2 * (j + 1) / cut - 1;
      _quad(
        n,
        at(lo, u0, 1),
        at(lo, u1, 1),
        at(hi, u1, 1),
        at(hi, u0, 1),
        lo.$4,
        tex,
      );
      _quad(
        n,
        at(lo, u1, -1),
        at(lo, u0, -1),
        at(hi, u0, -1),
        at(hi, u1, -1),
        lo.$4,
        tex,
      );
    }
    _quad(
      n,
      at(lo, 1, 1),
      at(lo, 1, -1),
      at(hi, 1, -1),
      at(hi, 1, 1),
      lo.$4,
      tex,
    );
    _quad(
      n,
      at(lo, -1, -1),
      at(lo, -1, 1),
      at(hi, -1, 1),
      at(hi, -1, -1),
      lo.$4,
      tex,
    );
  }
  for (var j = 0; j < cut; j++) {
    final u0 = 2 * j / cut - 1, u1 = 2 * (j + 1) / cut - 1;
    if (top != null) {
      final g = courses.last;
      _quad(
        n,
        at(g, u0, 1),
        at(g, u1, 1),
        at(g, u1, -1),
        at(g, u0, -1),
        top,
        tex,
      );
    }
    if (under != null) {
      final g = courses.first;
      _quad(
        n,
        at(g, u0, -1),
        at(g, u1, -1),
        at(g, u1, 1),
        at(g, u0, 1),
        under,
        tex,
      );
    }
  }
}

/// A small pointed stud on the face through [at] looking along [out]: a
/// diamond [hw] by [hh] (half sizes), its point [high] off the face, its
/// left and right sides in [t]'s light and dark.
void _stud(
  NtKit n,
  Vector3 at,
  Vector3 out,
  double hw,
  double hh,
  double high,
  _Tones t,
) {
  final side = Vector3(0, 1, 0).cross(out)..normalize();
  final up = Vector3(0, hh, 0);
  final l = at - side * hw, r = at + side * hw, tip = at + out * high;
  n.tri(tip, at + up, l, t.light);
  n.tri(tip, l, at - up, t.mid);
  n.tri(tip, at - up, r, t.dark);
  n.tri(tip, r, at + up, t.mid);
}

// ------------------------------------------------------------- fountain

/// An octagonal fountain, 3 m across and 2.3 m tall: a stone basin on a
/// step, a tiled panel on each side, a column out of the water with a
/// wide bowl and a small one, water falling from each.
void _fountain(ShapeKit k) => _build(k, (n) {
  const s = _lime, a = _tile;
  NtRing o(double y, double r, int c, [String? tex = _stone]) =>
      _r(y, r, c, tex, turn: 0.5);
  // (Basin, water, column and bowls in one skin.)
  n.skin(
    [
      o(0, 1.61, s.dark),
      o(0.11, 1.61, s.light),
      o(0.11, 1.42, s.dark),
      o(0.17, 1.39, s.mid),
      o(0.46, 1.39, s.dark),
      o(0.49, 1.49, s.mid),
      o(0.55, 1.49, s.light),
      o(0.58, 1.46, s.light),
      o(0.58, 1.24, s.dark),
      o(0.44, 1.23, _water, null),
      o(0.44, 0.78, _shallow, null),
      o(0.44, 0.38, s.dark),
      o(0.56, 0.36, s.light),
      o(0.62, 0.24, s.mid),
      o(0.98, 0.18, s.light),
      o(1.03, 0.25, s.dark),
      o(1.08, 0.22, s.dark),
      o(1.27, 0.62, s.mid),
      o(1.36, 0.72, s.light),
      o(1.4, 0.71, s.light),
      o(1.4, 0.62, s.dark),
      o(1.35, 0.6, _shallow, null),
      o(1.35, 0.18, s.dark),
      o(1.43, 0.15, s.mid),
      o(1.7, 0.1, s.dark),
      o(1.84, 0.29, s.mid),
      o(1.9, 0.33, s.light),
      o(1.93, 0.32, s.light),
      o(1.93, 0.26, s.dark),
      o(1.9, 0.25, _shallow, null),
      o(1.9, 0.09, a.dark, null),
      o(1.97, 0.07, a.mid, null),
      o(2.06, 0.13, a.mid, null),
      o(2.15, 0.11, a.light, null),
    ],
    8,
    apex: 2.3,
  );
  final apothem = math.cos(math.pi / 8);
  for (var i = 0; i < 8; i++) {
    final t = i * math.pi / 4;
    final out = Vector3(math.sin(t), 0, math.cos(t));
    final side = Vector3(math.cos(t), 0, -math.sin(t));
    Vector3 at(double u, double y, double f) =>
        out * f + side * u + Vector3(0, y, 0);
    // (A tiled panel on the basin's side: its face, its four edges and
    // three studs along it.)
    final f0 = 1.39 * apothem, f1 = f0 + 0.022;
    const u = 0.4, y0 = 0.215, y1 = 0.415;
    _quad(
      n,
      at(-u, y0, f1),
      at(0, y0, f1),
      at(0, y1, f1),
      at(-u, y1, f1),
      a.mid,
      null,
    );
    _quad(
      n,
      at(0, y0, f1),
      at(u, y0, f1),
      at(u, y1, f1),
      at(0, y1, f1),
      a.mid,
      null,
    );
    _quad(
      n,
      at(-u, y1, f1),
      at(u, y1, f1),
      at(u, y1, f0),
      at(-u, y1, f0),
      a.light,
      null,
    );
    _quad(
      n,
      at(-u, y0, f0),
      at(u, y0, f0),
      at(u, y0, f1),
      at(-u, y0, f1),
      a.dark,
      null,
    );
    _quad(
      n,
      at(u, y0, f1),
      at(u, y0, f0),
      at(u, y1, f0),
      at(u, y1, f1),
      a.dark,
      null,
    );
    _quad(
      n,
      at(-u, y0, f0),
      at(-u, y0, f1),
      at(-u, y1, f1),
      at(-u, y1, f0),
      a.dark,
      null,
    );
    for (final x in const [-0.25, 0.0, 0.25]) {
      _stud(n, at(x, 0.315, f1 + 0.003), out, 0.09, 0.07, 0.022, _glaze);
    }
    // (Water: from the wide bowl on one side, the small one on the
    // next, and a pale ring where it lands.)
    final big = i.isEven;
    final path = big
        ? const [
            (0.62, 1.412),
            (0.72, 1.39),
            (0.79, 1.22),
            (0.84, 0.85),
            (0.87, 0.455),
          ]
        : const [
            (0.27, 1.941),
            (0.335, 1.925),
            (0.37, 1.8),
            (0.4, 1.6),
            (0.42, 1.365),
          ];
    n.strip(
      [for (final (f, y) in path) at(0, y, f)],
      big
          ? const [0.05, 0.06, 0.055, 0.065, 0.1]
          : const [0.03, 0.035, 0.03, 0.035, 0.05],
      side,
      _foam,
    );
    final (land, y) = path.last;
    final r = big ? 0.17 : 0.09;
    n.skin(
      [_r(y - 0.009, r, _foam, null, cx: out.x * land, cz: out.z * land)],
      7,
      apex: y - 0.006,
    );
  }
});

// ----------------------------------------------------------------- lamp

/// A square bar bent through [pts] in the plane z = 0, [half] thick
/// either side at each point, its two ends closed.
void _bent(
  NtKit n,
  List<(double, double)> pts,
  List<double> half,
  _Tones t,
  String? tex,
) {
  final p = [for (final (x, y) in pts) Vector3(x, y, 0)];
  // (The way across the bar at each point, in its plane.)
  Vector3 across(int i) {
    final d = p[math.min(i + 1, p.length - 1)] - p[math.max(i - 1, 0)];
    return Vector3(-d.y, d.x, 0)..normalize();
  }

  Vector3 at(int i, double u, double z) =>
      p[i] + across(i) * (half[i] * u) + Vector3(0, 0, half[i] * z);
  void face(int i, (double, double) c0, (double, double) c1, int col) {
    _quad(
      n,
      at(i, c0.$1, c0.$2),
      at(i + 1, c0.$1, c0.$2),
      at(i + 1, c1.$1, c1.$2),
      at(i, c1.$1, c1.$2),
      col,
      tex,
    );
  }

  for (var i = 0; i + 1 < p.length; i++) {
    face(i, (-1, 1), (1, 1), t.mid);
    face(i, (1, 1), (1, -1), t.light);
    face(i, (1, -1), (-1, -1), t.mid);
    face(i, (-1, -1), (-1, 1), t.dark);
  }
  final e = p.length - 1;
  _quad(n, at(0, -1, -1), at(0, -1, 1), at(0, 1, 1), at(0, 1, -1), t.dark, tex);
  _quad(n, at(e, -1, 1), at(e, -1, -1), at(e, 1, -1), at(e, 1, 1), t.dark, tex);
}

const _lampX = 0.52;

/// A street lamp with two arms, 1.4 m across and 3.3 m tall: a moulded
/// iron post, an arm curling out and up either side, a six-sided
/// lantern standing on each; the glass glows while it is on.
void _twinLamp(ShapeKit k) {
  const p = _paint, b = _brass;
  _build(k, (n) {
    NtRing o(double y, double r, int c, [String? tex = _iron]) =>
        _r(y, r, c, tex, turn: 0.5);
    n.skin(
      [
        o(0, 0.23, p.dark),
        o(0.1, 0.23, p.light),
        o(0.13, 0.17, p.mid),
        o(0.48, 0.13, p.light),
        o(0.52, 0.15, b.mid, null),
        o(0.57, 0.15, b.light, null),
        o(0.6, 0.08, p.mid),
        o(1.0, 0.068, p.mid),
        o(1.4, 0.06, p.mid),
        o(1.8, 0.055, p.mid),
        o(2.1, 0.052, b.dark, null),
        o(2.13, 0.085, b.mid, null),
        o(2.18, 0.085, b.light, null),
        o(2.21, 0.055, p.mid),
        o(2.62, 0.05, p.light),
        o(2.66, 0.09, p.mid),
        o(2.71, 0.09, p.light),
        o(2.74, 0.04, b.dark, null),
        o(2.8, 0.04, b.dark, null),
        o(2.87, 0.085, b.mid, null),
        o(2.94, 0.075, b.light, null),
      ],
      8,
      apex: 3.12,
    );
    for (final f in const [1.0, -1.0]) {
      final x = _lampX * f;
      // (The arm: from the post's flat side down, out and up to the
      // lantern's cup; drawn from the left end so its faces look out.)
      const arm = [
        (0.056, 2.5),
        (0.16, 2.4),
        (0.3, 2.33),
        (0.43, 2.36),
        (0.51, 2.45),
        (_lampX, 2.558),
      ];
      const half = [0.034, 0.028, 0.026, 0.026, 0.024, 0.022];
      _bent(
        n,
        f > 0 ? arm : [for (final (ax, y) in arm.reversed) (-ax, y)],
        f > 0 ? half : half.reversed.toList(),
        p,
        _iron,
      );
      NtRing l(double y, double r, int c, [String? tex = _iron]) =>
          _r(y, r, c, tex, cx: x);
      // (The lantern's cup, closed underneath.)
      n.skin(
        [
          l(2.56, 0.001, p.dark),
          l(2.561, 0.045, p.dark),
          l(2.61, 0.105, p.mid),
          l(2.635, 0.105, p.light),
        ],
        6,
        apex: 2.636,
      );
      // (Its six bars, just off the corners of the glass.)
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        final out = Vector3(math.sin(a), 0, math.cos(a));
        Vector3 bar(double y, double r) => Vector3(x, y, 0) + out * (r + 0.006);
        n.strip(
          [bar(2.64, 0.088), bar(2.79, 0.128), bar(2.936, 0.165)],
          const [0.01, 0.01, 0.01],
          Vector3(out.z, 0, -out.x),
          p.mid,
        );
      }
      // (Its roof: the eave's underside, two slopes, a finial.)
      n.skin(
        [
          l(2.941, 0.001, p.dark),
          l(2.94, 0.2, p.dark),
          l(2.965, 0.2, p.mid),
          l(3.05, 0.1, p.light),
          l(3.1, 0.045, b.mid, null),
          l(3.15, 0.05, b.light, null),
        ],
        6,
        apex: 3.24,
      );
    }
  });
  _buildAs(k, 'glow', (n) {
    for (final f in const [1.0, -1.0]) {
      NtRing g(double y, double r, int c) => _r(y, r, c, null, cx: _lampX * f);
      n.skin([
        g(2.639, 0.088, _glassLow),
        g(2.71, 0.107, _glassHot),
        g(2.84, 0.141, _glass),
        g(2.936, 0.165, _glass),
      ], 6);
    }
  }, lit: true);
}

// -------------------------------------------------------------- railing

/// A low iron railing, 2 m long and 1.02 m tall, to set end to end: two
/// posts on feet with ball tops, four rails, pointed bars between them
/// and a row of brass diamonds under the top rail. The bars and posts
/// stand evenly across the join to the next length.
void _railing(ShapeKit k) => _build(k, (n) {
  const p = _paint, b = _brass;
  const pitch = 2 / 14, half = 0.032;
  double at(int i) => -1 + (i + 0.5) * pitch;
  bool post(int i) => i == 3 || i == 10;
  for (final x in [at(3), at(10)]) {
    _blocks(
      n,
      [
        (0, 0.075, 0.075, p.dark),
        (0.05, 0.075, 0.075, p.light),
        (0.075, half, half, p.mid),
        (0.45, half, half, p.mid),
        (0.86, half, half, p.dark),
        (0.875, 0.05, 0.05, p.light),
        (0.9, 0.05, 0.05, p.light),
      ],
      tex: _iron,
      cx: x,
      top: p.light,
    );
    n.skin(
      [
        _r(0.902, 0.022, b.dark, null, cx: x),
        _r(0.925, 0.05, b.mid, null, cx: x),
        _r(0.965, 0.05, b.light, null, cx: x),
        _r(0.995, 0.028, b.light, null, cx: x),
      ],
      6,
      apex: 1.02,
    );
  }
  // (The rails between and beside the posts, cut in short lengths.)
  for (final (x0, x1) in [
    (-1.0, at(3) - half),
    (at(3) + half, 0.0),
    (0.0, at(10) - half),
    (at(10) + half, 1.0),
  ]) {
    for (final (y0, y1, hz) in const [
      (0.13, 0.165, 0.016),
      (0.62, 0.645, 0.016),
      (0.755, 0.79, 0.024),
    ]) {
      _blocks(
        n,
        [(y0, (x1 - x0) / 2, hz, p.mid), (y1, (x1 - x0) / 2, hz, p.mid)],
        tex: _iron,
        cx: (x0 + x1) / 2,
        top: p.light,
        under: p.dark,
      );
    }
  }
  for (var i = 0; i < 14; i++) {
    if (post(i)) continue;
    final x = at(i);
    _blocks(
      n,
      [
        (0.165, 0.011, 0.011, p.mid),
        (0.4, 0.011, 0.011, p.mid),
        (0.62, 0.011, 0.011, p.mid),
      ],
      tex: _iron,
      cx: x,
    );
    // (The diamond over it, between the two upper rails, and its point
    // over the top one.)
    for (final z in const [1.0, -1.0]) {
      _stud(n, Vector3(x, 0.7, 0), Vector3(0, 0, z), 0.045, 0.053, 0.016, b);
    }
    n.skin(
      [
        _r(0.791, 0.012, p.dark, _iron, cx: x),
        _r(0.82, 0.024, p.light, _iron, cx: x),
      ],
      4,
      apex: 0.9,
    );
  }
});

// ---------------------------------------------------------------- bench

/// A stone bench, 1.7 m long and 0.47 m to its seat: a moulded slab with
/// a tiled panel let into it on two waisted feet, a stretcher between.
void _bench(ShapeKit k) => _build(k, (n) {
  const s = _lime, a = _tile;
  for (final x in const [-0.56, 0.56]) {
    _blocks(n, [
      (0, 0.13, 0.215, s.dark),
      (0.06, 0.13, 0.215, s.light),
      (0.085, 0.105, 0.18, s.mid),
      (0.2, 0.07, 0.115, s.mid),
      (0.31, 0.105, 0.18, s.dark),
      (0.335, 0.13, 0.205, s.light),
      (0.369, 0.13, 0.205, s.light),
    ], cx: x);
  }
  _blocks(
    n,
    const [(0.17, 0.48, 0.04, 0xFF7C5C48), (0.23, 0.48, 0.04, 0xFF7C5C48)],
    cut: 2,
    top: s.mid,
    under: s.dark,
  );
  // (The slab; the panel is the middle of its own top.)
  _blocks(
    n,
    [
      (0.37, 0.79, 0.205, s.dark),
      (0.39, 0.85, 0.243, s.mid),
      (0.445, 0.85, 0.243, s.light),
      (0.468, 0.825, 0.218, s.light),
      (0.468, 0.74, 0.135, a.dark),
      (0.468, 0.715, 0.11, a.mid),
    ],
    cut: 4,
    under: s.dark,
  );
  // (Tiles: light and dark in turn.)
  const u = 0.715, v = 0.11;
  for (var i = 0; i < 6; i++) {
    final x0 = -u + i * u / 3, x1 = x0 + u / 3, xm = (x0 + x1) / 2;
    Vector3 q(double x, double z) => Vector3(x, 0.468, z);
    final mid = [q(xm, v), q(x1, 0), q(xm, -v), q(x0, 0)];
    _quad(n, mid[0], mid[1], mid[2], mid[3], _glaze.mid, null);
    final col = i.isEven ? a.mid : a.light;
    n.tri(q(x0, v), q(xm, v), q(x0, 0), col);
    n.tri(q(xm, v), q(x1, v), q(x1, 0), col);
    n.tri(q(x1, 0), q(x1, -v), q(xm, -v), col);
    n.tri(q(xm, -v), q(x0, -v), q(x0, 0), col);
  }
});

// -------------------------------------------------------------- planter

/// A flower planter, 1.4 m long and 0.86 m tall: a moulded stone box on
/// a foot, a bush in it swelling over the rim, big flowers and small
/// ones all over it.
void _planter(ShapeKit k) => _build(k, (n) {
  const s = _lime, g = _green;
  _blocks(
    n,
    [
      (0, 0.66, 0.26, s.dark),
      (0.06, 0.66, 0.26, s.light),
      (0.08, 0.61, 0.215, s.mid),
      (0.34, 0.65, 0.25, s.dark),
      (0.365, 0.7, 0.3, s.mid),
      (0.425, 0.7, 0.3, s.light),
      (0.44, 0.685, 0.285, s.light),
      (0.44, 0.625, 0.225, s.dark),
      (0.4, 0.615, 0.215, _soil),
    ],
    cut: 3,
    top: _soil,
  );
  // (The leaves: one bushy mass out of the soil, swelling over the rim
  // clear of it.)
  n.skin(
    [
      _r(0.401, 0.58, g.dark, _leaf, rz: 0.17),
      _r(0.46, 0.59, g.dark, _leaf, rz: 0.19, turn: 0.5),
      _r(0.51, 0.65, g.mid, _leaf, rz: 0.25, rough: 0.09, lift: 0.03),
      _r(
        0.6,
        0.58,
        g.light,
        _leaf,
        rz: 0.22,
        rough: 0.16,
        lift: 0.035,
        turn: 0.5,
      ),
      _r(0.66, 0.4, g.light, _leaf, rz: 0.13, rough: 0.2, lift: 0.03),
    ],
    16,
    seed: 23,
    apex: 0.68,
  );
  // (The flowers: each on a short stalk leaning out.)
  const spots = [
    (-0.52, 0.2),
    (-0.3, 0.2),
    (-0.08, 0.2),
    (0.14, 0.2),
    (0.36, 0.2),
    (0.56, 0.2),
    (-0.42, 0.05),
    (-0.19, 0.05),
    (0.03, 0.05),
    (0.25, 0.05),
    (0.46, 0.05),
    (-0.53, -0.09),
    (-0.3, -0.09),
    (-0.08, -0.09),
    (0.14, -0.09),
    (0.36, -0.09),
    (0.55, -0.09),
    (-0.42, -0.22),
    (-0.19, -0.22),
    (0.03, -0.22),
    (0.25, -0.22),
    (0.45, -0.22),
  ];
  for (final (i, (x, z)) in spots.indexed) {
    // (The mass as an egg: the point over (x, z) and the way out.)
    const ex = 0.74, ey = 0.23, ez = 0.31;
    final h = math.sqrt(
      math.max(0.02, 1 - x * x / (ex * ex) - z * z / (ez * ez)),
    );
    final foot = Vector3(x, 0.47 + ey * h, z);
    final out = Vector3(x * 0.7, 0.8, z * 2.2 + 0.12)..normalize();
    final head = foot + out * (0.075 + (i * 5 % 4) * 0.022);
    final r = 0.092 + (i * 3 % 4) * 0.006;
    n.strip(
      [foot + out * 0.012, head - out * (r * 0.32)],
      const [0.007, 0.007],
      Vector3(1, 0, 0),
      g.dark,
    );
    final small = i % 3 == 1;
    n.bloom(
      head,
      out,
      small ? r * 0.8 : r,
      small ? 4 : 5,
      small ? _sun.mid : (i % 3 == 0 ? _pink.mid : _pink.light),
      small ? _sun.dark : _pink.dark,
      small ? _pink.dark : _sun.mid,
      notch: 0.62,
      turn: i * 0.7,
    );
  }
});

// ---------------------------------------------------------------- steps

/// Three stone steps, 2 m wide, 1 m deep and 0.54 m tall: treads of
/// uneven slabs with a worn front edge, a row of glazed tiles up each
/// riser. The back is flat, to set against a terrace.
void _steps(ShapeKit k) => _build(k, (n) {
  const s = _lime, a = _tile, b = _glaze;
  const rise = 0.18, lip = 0.05, nose = 0.03, bevel = 0.018;
  const go = 1 / 3, back = -0.5;
  const cuts = [
    [-1.0, -0.62, -0.1, 0.3, 0.72, 1.0],
    [-1.0, -0.74, -0.34, 0.12, 0.5, 1.0],
    [-1.0, -0.5, -0.06, 0.42, 0.66, 1.0],
  ];
  for (var i = 0; i < 3; i++) {
    final y0 = i * rise, y1 = y0 + rise - lip, y2 = y0 + rise;
    final front = 0.5 - i * go, riser = front - nose;
    final tread = i == 2 ? back : front - go - nose;
    // (The tiles: a diamond in each, its corners in the other glaze.)
    for (var j = 0; j < 8; j++) {
      final x0 = -1 + j * 0.25, x1 = x0 + 0.25, xm = x0 + 0.125;
      final ym = (y0 + y1) / 2;
      Vector3 q(double x, double y) => Vector3(x, y, riser);
      final col = (i + j).isEven ? a.mid : a.light;
      _quad(n, q(xm, y0), q(x1, ym), q(xm, y1), q(x0, ym), col, null);
      n.tri(q(x0, y0), q(xm, y0), q(x0, ym), b.mid);
      n.tri(q(xm, y0), q(x1, y0), q(x1, ym), b.mid);
      n.tri(q(x1, ym), q(x1, y1), q(xm, y1), b.dark);
      n.tri(q(xm, y1), q(x0, y1), q(x0, ym), b.dark);
    }
    // (The slabs: underside of the lip, its front, its worn edge, the
    // tread.)
    for (var j = 0; j + 1 < cuts[i].length; j++) {
      final x0 = cuts[i][j], x1 = cuts[i][j + 1];
      final odd = (i + j).isOdd;
      void band(double ya, double za, double yb, double zb, int c) => _quad(
        n,
        Vector3(x0, ya, za),
        Vector3(x1, ya, za),
        Vector3(x1, yb, zb),
        Vector3(x0, yb, zb),
        c,
        _stone,
      );
      band(y1, riser, y1, front, s.dark);
      band(y1, front, y2 - bevel, front, s.mid);
      band(y2 - bevel, front, y2, front - bevel, s.light);
      band(y2, front - bevel, y2, tread, odd ? s.mid : s.light);
      // (The back, in the same lengths.)
      _quad(
        n,
        Vector3(x1, y0, back),
        Vector3(x0, y0, back),
        Vector3(x0, y2, back),
        Vector3(x1, y2, back),
        s.dark,
        _stone,
      );
    }
    // (The two ends: a course under the slab, then the slab.)
    for (final f in const [1.0, -1.0]) {
      void end(List<(double, double)> zy, int c) {
        final pts = [for (final (z, y) in zy) Vector3(f, y, z)];
        for (var j = 1; j + 1 < pts.length; j++) {
          final (p, q, r) = (pts[0], pts[j], pts[j + 1]);
          (double, double) uv(Vector3 v) => (v.z / 0.8, v.y / 0.8);
          if (f > 0) {
            n.tri(p, q, r, c, tex: _stone, ua: uv(p), ub: uv(q), uc: uv(r));
          } else {
            n.tri(p, r, q, c, tex: _stone, ua: uv(p), ub: uv(r), uc: uv(q));
          }
        }
      }

      final mid = (riser + back) / 2;
      end([(riser, y0), (mid, y0), (mid, y1), (riser, y1)], s.dark);
      end([(mid, y0), (back, y0), (back, y1), (mid, y1)], s.dark);
      end([
        (front, y1),
        (back, y1),
        (back, y2),
        (front - bevel, y2),
        (front, y2 - bevel),
      ], s.mid);
    }
  }
});

// --------------------------------------------------------------- column

/// A ruin's column, 0.9 m across its base and 3 m tall: a squared plinth,
/// a rounded foot, a fluted shaft of four drums settled a little out of
/// line, broken off at the top; ivy winding up it.
void _column(ShapeKit k) => _build(k, (n) {
  const s = _lime, g = _green;
  _blocks(n, [
    (0, 0.45, 0.45, s.dark),
    (0.05, 0.45, 0.45, s.mid),
    (0.18, 0.45, 0.45, s.light),
    (0.2, 0.43, 0.43, s.light),
  ], top: s.light);
  // (Twenty-four sides, every other one drawn in: the flutes. The seed puts
  // the waves on the corners.)
  NtRing f(double y, double r, int c, {double cx = 0, double cz = 0}) =>
      _r(y, r, c, _stone, cx: cx, cz: cz, lobes: 12, lobe: 0.07);
  n.skin(
    [
      _r(0.202, 0.4, s.dark, _stone),
      _r(0.25, 0.42, s.mid, _stone),
      _r(0.31, 0.4, s.light, _stone),
      _r(0.35, 0.34, s.dark, _stone),
      _r(0.38, 0.36, s.mid, _stone),
      _r(0.42, 0.35, s.light, _stone),
      f(0.46, 0.292, s.mid),
      f(1.02, 0.288, s.dark),
      f(1.04, 0.268, s.dark, cx: 0.005),
      f(1.06, 0.286, s.light, cx: 0.012, cz: 0.006),
      f(1.6, 0.278, s.dark, cx: 0.012, cz: 0.006),
      f(1.62, 0.258, s.dark),
      f(1.64, 0.274, s.mid, cx: -0.01, cz: 0.008),
      f(2.16, 0.264, s.dark, cx: -0.01, cz: 0.008),
      f(2.18, 0.243, s.dark),
      f(2.2, 0.26, s.light, cx: 0.012, cz: -0.01),
      f(2.52, 0.254, s.mid, cx: 0.012, cz: -0.01),
      _r(2.64, 0.236, s.light, _stone, cx: 0.02, rough: 0.05, lift: 0.1),
      _r(2.71, 0.17, s.mid, _stone, cx: 0.07, rough: 0.14, lift: 0.05),
      _r(2.86, 0.09, s.light, _stone, cx: 0.13, rough: 0.2, lift: 0.05),
    ],
    24,
    seed: 22,
    apex: 2.9,
  );
  // (The ivy: a stem in short flat lengths clear of the shaft, a leaf
  // by turns either side of it.)
  const count = 32;
  Vector3 on(double i, double off) {
    final t = 0.35 + i * 0.27, y = 0.5 + i * 0.06;
    final r = 0.337 - y * 0.017 + off;
    return Vector3(math.sin(t) * r, y, math.cos(t) * r);
  }

  for (var i = 0; i < count; i++) {
    final p = on(i.toDouble(), 0), q = on(i + 1.0, 0);
    final out = Vector3(p.x + q.x, 0, p.z + q.z)..normalize();
    final along = (q - p).normalized();
    final across = out.cross(along)..normalize();
    final w = across * 0.014;
    _quad(n, p + w, p - w, q - w, q + w, g.dark, null);
  }
  for (var i = 0; i < count; i++) {
    final up = i.isEven ? 1.0 : -1.0;
    final c = on(i + 0.5, 0.012);
    final out = Vector3(c.x, 0, c.z)..normalize();
    final side = Vector3(0, 1, 0).cross(out)..normalize();
    final size = 0.105 * (1 - i / count * 0.45);
    final dir = (side * 0.35 + Vector3(0, up, 0)).normalized();
    final wide = dir.cross(out)..normalize();
    // (From the stem out to its tip, folded along the middle.)
    final root = c, tip = c + dir * (size * 1.7) + out * 0.03;
    final mid = c + dir * (size * 0.7) + out * 0.03;
    final l = c + dir * (size * 0.6) - wide * (size * 0.75) + out * 0.012;
    final r = c + dir * (size * 0.6) + wide * (size * 0.75) + out * 0.012;
    final a = i % 3 == 0 ? g.light : g.mid;
    for (final (p, q, e, col) in [
      (root, r, mid, a),
      (mid, r, tip, a),
      (root, mid, l, g.light),
      (mid, tip, l, g.light),
    ]) {
      n.tri(p, q, e, col);
      n.tri(p, e, q, g.dark);
    }
  }
});

/// The town square's set.
final townSquareObjects = <RoomObjectType>[
  RoomObjectType(
    'tsFountain',
    'Octagonal fountain',
    'Town square',
    6,
    6,
    2.3,
    _fountain,
  ),
  RoomObjectType(
    'tsTwinLamp',
    'Twin-arm street lamp',
    'Town square',
    3,
    1,
    3.25,
    _twinLamp,
    tags: const RoomTags(
      light: LightTag(0, 2.8, 0, colour: 0xFFFFD890, range: 9),
    ),
  ),
  RoomObjectType(
    'tsRailing',
    'Low iron railing',
    'Town square',
    4,
    1,
    1.02,
    _railing,
  ),
  RoomObjectType(
    'tsBench',
    'Stone bench',
    'Town square',
    4,
    1,
    0.47,
    _bench,
    tags: const RoomTags(
      seats: [SeatSpot(-0.4, 0.47, 0.04), SeatSpot(0.4, 0.47, 0.04)],
    ),
  ),
  RoomObjectType(
    'tsPlanter',
    'Flower planter',
    'Town square',
    3,
    2,
    0.95,
    _planter,
  ),
  RoomObjectType('tsSteps', 'Stone steps', 'Town square', 4, 2, 0.55, _steps),
  RoomObjectType(
    'tsColumn',
    'Standing column',
    'Town square',
    2,
    2,
    3,
    _column,
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the stone or iron, `accent` the tiles,
/// brass, big flowers or ivy, `metal` the second glaze or the small
/// flowers, `trim` the leaves.
final townSquareSlots = <String, List<ColourSlot>>{
  'tsFountain': [
    ColourSlot('body', _all(_lime)),
    ColourSlot('accent', _all(_tile)),
    ColourSlot('metal', _all(_glaze)),
  ],
  // (A glow keeps its light in every colourway: the glass is in no
  // slot.)
  'tsTwinLamp': [
    ColourSlot('body', _all(_paint)),
    ColourSlot('accent', _all(_brass)),
  ],
  'tsRailing': [
    ColourSlot('body', _all(_paint)),
    ColourSlot('accent', _all(_brass)),
  ],
  'tsBench': [
    ColourSlot('body', _all(_lime)),
    ColourSlot('accent', _all(_tile)),
    ColourSlot('metal', _all(_glaze)),
  ],
  'tsPlanter': [
    ColourSlot('body', _all(_lime)),
    ColourSlot('trim', _all(_green)),
    ColourSlot('accent', _all(_pink)),
    ColourSlot('metal', _all(_sun)),
  ],
  'tsSteps': [
    ColourSlot('body', _all(_lime)),
    ColourSlot('accent', _all(_tile)),
    ColourSlot('metal', _all(_glaze)),
  ],
  'tsColumn': [
    ColourSlot('body', _all(_lime)),
    ColourSlot('accent', _all(_green)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

// (Tiled stone: the fountain, the bench and the steps match.)
final _tiledWays = [
  _way(
    'lagoon',
    'Rose stone and cobalt',
    0xFFC47C74,
    accent: 0xFF3C60C8,
    metal: 0xFFF2C43C,
  ),
  _way(
    'citrus',
    'Mint stone and tangerine',
    0xFF64A888,
    accent: 0xFFF08438,
    metal: 0xFFF4E8C8,
  ),
  _way(
    'plum',
    'Lilac stone and lime',
    0xFF8C70B8,
    accent: 0xFFA0CC3C,
    metal: 0xFF6C3C94,
  ),
  _way(
    'slate',
    'Blue slate and jade',
    0xFF647490,
    accent: 0xFF4C9C84,
    metal: 0xFFD8D4C4,
    muted: true,
  ),
];

final _ironWays = [
  _way('red', 'Red lacquer and mint', 0xFFC8443C, accent: 0xFF8CE0C0),
  _way('violet', 'Violet and orange', 0xFF7450B0, accent: 0xFFFF9438),
  _way('verdigris', 'Green copper and pink', 0xFF4CA88C, accent: 0xFFF490B0),
  _way(
    'black',
    'Black iron and silver',
    0xFF54506C,
    accent: 0xFFC8D0DC,
    muted: true,
  ),
];

final _planterWays = [
  _way(
    'blue',
    'Coral stone, blue flowers',
    0xFFE89880,
    trim: 0xFF58A87C,
    accent: 0xFF4878E0,
    metal: 0xFFF8F0D0,
  ),
  _way(
    'flame',
    'Teal stone, orange flowers',
    0xFF60ACB0,
    trim: 0xFF94B840,
    accent: 0xFFF87830,
    metal: 0xFF8C3C54,
  ),
  _way(
    'violet',
    'Butter stone, violet flowers',
    0xFFF0D488,
    trim: 0xFF489870,
    accent: 0xFF9458D8,
    metal: 0xFFFFA03C,
  ),
  _way(
    'white',
    'Slate, white flowers',
    0xFF8490A8,
    trim: 0xFF6C9C70,
    accent: 0xFFF0E8E8,
    metal: 0xFFF0C050,
    muted: true,
  ),
];

final _columnWays = [
  _way('rose', 'Rose marble, teal ivy', 0xFFC47C80, accent: 0xFF2C9C94),
  _way('jade', 'Jade, scarlet ivy', 0xFF5CA484, accent: 0xFFD84C44),
  _way('dusk', 'Violet stone, gold ivy', 0xFF8470B4, accent: 0xFFE8B438),
  _way('ash', 'Ash grey, dry ivy', 0xFF908C88, accent: 0xFF94945C, muted: true),
];

/// Their colourways (each piece's own colours come first, as drawn).
final townSquareColourways = <String, List<RoomColourway>>{
  'tsFountain': _tiledWays,
  'tsTwinLamp': _ironWays,
  'tsRailing': _ironWays,
  'tsBench': _tiledWays,
  'tsPlanter': _planterWays,
  'tsSteps': _tiledWays,
  'tsColumn': _columnWays,
};
