/// Railway stock and a station ([railObjects]), from the owner's JRPG
/// pictures (2026-12-26): a goods van, a tank wagon, an open wagon of
/// ore, a small yard engine with its lamps and a station house; with
/// their colour slots and colourways ([railSlots], [railColourways]).
/// The wagons run along z like the track (`bkTrack`): stood over it,
/// their wheels sit on its rails.
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. Each stands on y = 0, its
/// footprint centred on the origin, its front to +z; nothing runs
/// through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _iron = 'ph_gunmetal', _paint = 'ph_enamel';
typedef _Tones = ({int light, int mid, int dark});
const _wood = 'np_boards', _stone = 'nt_rock';

// (Wheels, frames, buffers.)
const _Tones _steel = (light: 0xFF9C98AC, mid: 0xFF6C687C, dark: 0xFF3C384C);
// (A van's boards, a station's walls.)
const _Tones _plank = (light: 0xFFE8946C, mid: 0xFFC46448, dark: 0xFF803C40);
// (Trim: battens, bands, frames.)
const _Tones _cream = (light: 0xFFFFF0D0, mid: 0xFFE8D0A0, dark: 0xFFB09478);
// (A tank, an engine's body.)
const _Tones _teal = (light: 0xFF78D8C8, mid: 0xFF38A098, dark: 0xFF20606C);
// (Roofs.)
const _Tones _slate = (light: 0xFF8C94C0, mid: 0xFF5C6494, dark: 0xFF343C64);
// (Ore.)
const _Tones _ore = (light: 0xFFFFC85C, mid: 0xFFC8843C, dark: 0xFF6C4038);
const _dark = 0xFF241E2C, _lamp = 0xFFFFE9A0, _pane = 0xFFFFD878;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as parts of [group]: glowing with
/// [lit], shown only in [states] if given.
void _buildAs(
  ShapeKit k,
  String group,
  void Function(NtKit n) make, {
  bool lit = false,
  Set<String>? states,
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
        inStates: states,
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
  double square = 0,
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
  square: square,
  turn: turn,
  lobes: lobes,
  lobe: lobe,
  tex: tex,
);

/// The flat face [p], turned to look [out].
void _face(NtKit n, List<Vector3> p, Vector3 out, int c, String? tex) {
  final flip = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0;
  final q = flip ? p.reversed.toList() : p;
  final ax = out.x.abs(), ay = out.y.abs(), az = out.z.abs();
  (double, double) uv(Vector3 v) => ay >= ax && ay >= az
      ? (v.x * 1.4, v.z * 1.4)
      : (ax >= az ? (v.z * 1.4, -v.y * 1.4) : (v.x * 1.4, -v.y * 1.4));
  for (var i = 1; i + 1 < q.length; i++) {
    n.tri(
      q[0],
      q[i],
      q[i + 1],
      c,
      tex: tex,
      ua: uv(q[0]),
      ub: uv(q[i]),
      uc: uv(q[i + 1]),
    );
  }
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]), its faces cut
/// into pieces of at most about half a metre so they sort well; its
/// underside only with [under], its top only with [top], its front only
/// with [front] (off where windows are set in it).
void _cube(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  _Tones t,
  String? tex, {
  bool under = false,
  bool top = true,
  bool front = true,
  double cut = 0.55,
}) {
  final lo = Vector3(x0, y0, z0), hi = Vector3(x1, y1, z1);
  void grid(Vector3 o, Vector3 u, Vector3 v, Vector3 out, int c) {
    final nu = math.max(1, (u.length / cut).ceil());
    final nv = math.max(1, (v.length / cut).ceil());
    Vector3 at(int i, int j) => o + u * (i / nu) + v * (j / nv);
    for (var i = 0; i < nu; i++) {
      for (var j = 0; j < nv; j++) {
        _face(
          n,
          [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)],
          out,
          c,
          tex,
        );
      }
    }
  }

  final dx = Vector3(x1 - x0, 0, 0), dy = Vector3(0, y1 - y0, 0);
  final dz = Vector3(0, 0, z1 - z0);
  if (front) grid(Vector3(x0, y0, z1), dx, dy, Vector3(0, 0, 1), t.mid);
  grid(lo, dx, dy, Vector3(0, 0, -1), t.mid);
  grid(Vector3(x1, y0, z0), dz, dy, Vector3(1, 0, 0), t.mid);
  grid(lo, dz, dy, Vector3(-1, 0, 0), t.mid);
  if (top) grid(Vector3(x0, y1, z0), dx, dz, Vector3(0, 1, 0), t.light);
  if (under) grid(lo, dx, dz, Vector3(0, -1, 0), t.dark);
  assert(hi.y > lo.y);
}

/// A panel cut into cells at [xs] and [ys] on the surface [at]: [cell]
/// gives a cell's colour, or null for one left out. A lit screen and the
/// housing round it are two calls that fill each other's gaps, so no
/// face lies behind a lit one (an exported file's faces are sorted, and
/// one close behind could be drawn over it).
void _cells(
  NtKit n,
  List<double> xs,
  List<double> ys,
  Vector3 Function(double x, double y) at,
  Vector3 out,
  String? tex,
  int? Function(int i, int j) cell,
) {
  for (var j = 0; j + 1 < ys.length; j++) {
    for (var i = 0; i + 1 < xs.length; i++) {
      final c = cell(i, j);
      if (c == null) continue;
      _face(
        n,
        [
          at(xs[i], ys[j]),
          at(xs[i + 1], ys[j]),
          at(xs[i + 1], ys[j + 1]),
          at(xs[i], ys[j + 1]),
        ],
        out,
        c,
        tex,
      );
    }
  }
}

/// A round turned on a level axis from [o] along [axis]: through
/// [rings] (metres along, radius, colour of the band up to the next),
/// [sides] round, its first and last rings closed flat.
void _drum(
  NtKit n,
  Vector3 o,
  Vector3 axis,
  List<(double, double, int)> rings,
  int sides,
  String? tex, {
  int? cap,
}) {
  final up = Vector3(0, 1, 0), side = axis.cross(up);
  Vector3 at((double, double, int) r, int j) {
    final a = (j + 0.5) * 2 * math.pi / sides;
    return o +
        axis * r.$1 +
        up * (math.cos(a) * r.$2) +
        side * (math.sin(a) * r.$2);
  }

  for (var i = 0; i + 1 < rings.length; i++) {
    final a = rings[i], b = rings[i + 1];
    for (var j = 0; j < sides; j++) {
      final p = [at(a, j), at(a, j + 1), at(b, j + 1), at(b, j)];
      final mid = (p[0] + p[1] + p[2] + p[3]) * 0.25;
      final along = (mid - o).dot(axis);
      var out = mid - o - axis * along;
      // (A step's face looks along the axis.)
      if ((b.$1 - a.$1).abs() < 1e-6) out = axis * (a.$2 > b.$2 ? 1.0 : -1.0);
      _face(n, p, out, a.$3, tex);
    }
  }
  for (final (r, s) in [(rings.first, -1.0), (rings.last, 1.0)]) {
    if (r.$2 < 0.005) continue;
    _face(
      n,
      [for (var j = 0; j < sides; j++) at(r, j)],
      axis * s,
      cap ?? r.$3,
      tex,
    );
  }
}

/// Where the track's rails are ([_rail] out from its middle, their tops
/// [_top] up).
const _rail = 0.55, _top = 0.290;

/// A wagon's frame and running gear, [half] a length either way: four
/// wheels on the rails, two axles, the frame over them and buffers at
/// both ends. Its deck is at [_deck].
const _deck = 1.02;
void _frame(NtKit n, double half, {double axle = 0.0}) {
  const s = _steel, r = 0.26;
  final wz = axle == 0 ? half * 0.6 : axle;
  final x = Vector3(1, 0, 0);
  for (final z in [-wz, wz]) {
    for (final sx in const [-1.0, 1.0]) {
      _drum(
        n,
        Vector3(sx * _rail, _top + r, z),
        x * sx,
        [
          (-0.045, r + 0.03, s.dark),
          (-0.04, r, s.mid),
          (0.04, r, s.light),
          (0.04, r * 0.72, s.dark),
          (0.02, r * 0.72, s.dark),
          (0.02, 0.09, s.light),
          (0.09, 0.07, s.light),
        ],
        12,
        _iron,
      );
    }
    _drum(
      n,
      Vector3(-_rail + 0.06, _top + r, z),
      x,
      [(0, 0.04, s.dark), (_rail * 2 - 0.12, 0.04, s.dark)],
      6,
      _iron,
    );
  }
  // (The frame, clear over the wheels.)
  _cube(
    n,
    -0.74,
    _top + r * 2 + 0.05,
    -half,
    0.74,
    _deck,
    half,
    s,
    _iron,
    under: true,
  );
  for (final e in const [-1.0, 1.0]) {
    for (final bx in const [-0.48, 0.48]) {
      _drum(
        n,
        Vector3(bx, _deck - 0.05, e * (half + 0.004)),
        Vector3(0, 0, e),
        [
          (0, 0.05, s.mid),
          (0.1, 0.05, s.mid),
          (0.1, 0.11, s.light),
          (0.135, 0.11, s.light),
        ],
        8,
        _iron,
      );
    }
  }
}

/// A rounded roof over [-hx]..[hx] by [-hz]..[hz] from [y], [rise] high,
/// its eaves [_deck]-side edge 5 cm thick.
void _roof(
  NtKit n,
  double hx,
  double hz,
  double y,
  double rise,
  _Tones t, {
  double cz = 0,
}) {
  const steps = 6;
  Vector3 at(int i, double z, [double down = 0]) {
    final u = -1 + 2 * i / steps;
    return Vector3(u * hx, y + rise * (1 - u * u) - down, cz + z);
  }

  final cuts = math.max(1, (hz * 2 / 0.6).ceil());
  for (var i = 0; i < steps; i++) {
    final u = -1 + (2 * i + 1) / steps;
    for (var j = 0; j < cuts; j++) {
      final z0 = -hz + 2 * hz * j / cuts, z1 = -hz + 2 * hz * (j + 1) / cuts;
      _face(
        n,
        [at(i, z0), at(i + 1, z0), at(i + 1, z1), at(i, z1)],
        Vector3(u * 0.6, 1, 0),
        u.abs() < 0.4 ? t.light : t.mid,
        _paint,
      );
    }
    for (final e in const [-1.0, 1.0]) {
      final lo0 = Vector3(at(i, 0).x, y - 0.05, cz + e * hz);
      final lo1 = Vector3(at(i + 1, 0).x, y - 0.05, cz + e * hz);
      _face(
        n,
        [lo0, lo1, at(i + 1, e * hz), at(i, e * hz)],
        Vector3(0, 0, e),
        t.dark,
        _paint,
      );
    }
  }
  for (final e in const [-1.0, 1.0]) {
    for (var j = 0; j < cuts; j++) {
      final z0 = -hz + 2 * hz * j / cuts, z1 = -hz + 2 * hz * (j + 1) / cuts;
      _face(
        n,
        [
          Vector3(e * hx, y - 0.05, cz + z0),
          Vector3(e * hx, y - 0.05, cz + z1),
          Vector3(e * hx, y, cz + z1),
          Vector3(e * hx, y, cz + z0),
        ],
        Vector3(e, 0, 0),
        t.dark,
        _paint,
      );
    }
  }
}

/// A goods van, 4.6 m long and 2.9 m tall: a boarded body with cream
/// battens and a sliding door each side, a rounded roof.
void _van(ShapeKit k) => _build(k, (n) {
  const b = _plank, c = _cream, half = 2.0;
  _frame(n, half);
  const y0 = _deck + 0.004, y1 = 2.5;
  _cube(n, -0.78, y0, -half, 0.78, y1, half, b, _wood, top: false);
  for (final sx in const [-1.0, 1.0]) {
    void slab(
      double z0,
      double yy0,
      double z1,
      double yy1,
      double out,
      _Tones t, [
      String? tex = _paint,
    ]) {
      const w = 0.782;
      final a = sx > 0 ? w : -w - out, e = sx > 0 ? w + out : -w;
      _cube(
        n,
        a,
        yy0,
        z0,
        e,
        yy1,
        z1,
        (light: t.light, mid: t.mid, dark: t.mid),
        tex,
        under: true,
      );
    }

    // (Corner posts, a rail top and bottom, the door and its cross.)
    for (final z in const [-1.99, -1.0, 0.9, 1.89]) {
      slab(z, y0 + 0.1, z + 0.1, y1 - 0.1, 0.035, c);
    }
    slab(-1.99, y0, 1.99, y0 + 0.095, 0.035, c);
    slab(-1.99, y1 - 0.095, 1.99, y1, 0.035, c);
    slab(-0.62, y0 + 0.16, 0.62, y1 - 0.16, 0.05, _slate, _wood);
    slab(0.42, 1.5, 0.5, 1.82, 0.095, _steel, _iron);
  }
  for (final e in const [-1.0, 1.0]) {
    for (final x in const [-0.76, -0.05, 0.66]) {
      _cube(
        n,
        x,
        y0 + 0.04,
        e > 0 ? half + 0.002 : -half - 0.037,
        x + 0.1,
        y1 - 0.04,
        e > 0 ? half + 0.037 : -half - 0.002,
        c,
        _paint,
        under: true,
      );
    }
  }
  _roof(n, 0.9, half + 0.12, y1 + 0.056, 0.3, _slate);
});

/// A tank wagon, 4.6 m long and 2.8 m tall: a round tank with cream
/// bands on two saddles, a filling dome on top, a valve at one end.
void _tanker(ShapeKit k) => _build(k, (n) {
  const t = _teal, c = _cream, half = 2.0, cy = 1.82, r = 0.68;
  _frame(n, half);
  for (final z in const [-1.2, 1.0]) {
    _cube(
      n,
      -0.55,
      _deck + 0.004,
      z,
      0.55,
      cy - r + 0.01,
      z + 0.2,
      _steel,
      _iron,
    );
  }
  final z = Vector3(0, 0, 1);
  _drum(
    n,
    Vector3(0, cy, -1.9),
    z,
    [
      (0, 0.42, t.dark),
      (0.12, 0.6, t.dark),
      (0.3, r, t.mid),
      (0.8, r, c.mid),
      (0.8, r + 0.02, c.mid),
      (0.94, r + 0.02, c.dark),
      (0.94, r, t.mid),
      (1.42, r, t.light),
      (1.9, r, t.light),
      (2.38, r, t.mid),
      (2.86, r, c.mid),
      (2.86, r + 0.02, c.mid),
      (3.0, r + 0.02, c.dark),
      (3.0, r, t.mid),
      (3.5, r, t.dark),
      (3.68, 0.6, t.dark),
      (3.8, 0.42, t.dark),
    ],
    12,
    _paint,
  );
  // (The dome and its lid.)
  n.skin(
    [
      _r(cy + r - 0.03, 0.3, t.dark, _paint),
      _r(cy + r + 0.16, 0.28, t.mid, _paint),
      _r(cy + r + 0.17, 0.32, _steel.dark, _iron),
      _r(cy + r + 0.23, 0.32, _steel.light, _iron),
    ],
    10,
    apex: cy + r + 0.27,
  );
  // (The valve wheel at the front end.)
  _drum(
    n,
    Vector3(0, 1.6, 1.906),
    z,
    [
      (0, 0.05, _steel.mid),
      (0.06, 0.05, _steel.mid),
      (0.06, 0.15, _plank.mid),
      (0.09, 0.15, _plank.light),
    ],
    10,
    _iron,
  );
});

/// An open wagon, 4.6 m long and 2.1 m tall, heaped with ore: board
/// sides with steel straps, the ore in one lumpy heap.
void _open(ShapeKit k) => _build(k, (n) {
  const b = _teal, s = _steel, o = _ore, half = 2.0;
  _frame(n, half);
  const y0 = _deck + 0.004, y1 = 1.62;
  _cube(n, -0.78, y0, -half, 0.78, y1, half, b, _wood, top: false);
  for (final sx in const [-1.0, 1.0]) {
    for (final z in const [-1.96, -1.0, -0.05, 0.9, 1.86]) {
      final a = sx > 0 ? 0.782 : -0.832;
      _cube(n, a, y0, z, a + 0.05, y1 + 0.04, z + 0.1, s, _iron, under: true);
    }
  }
  // (The rim, and the ore from it.)
  _face(
    n,
    [
      Vector3(-0.78, y1, -half),
      Vector3(0.78, y1, -half),
      Vector3(0.78, y1, half),
      Vector3(-0.78, y1, half),
    ],
    Vector3(0, 1, 0),
    _dark,
    null,
  );
  n.skin(
    [
      _r(y1 + 0.006, 0.72, o.dark, _stone, rz: 1.9, square: 0.6, rough: 0.03),
      _r(y1 + 0.16, 0.58, o.mid, _stone, rz: 1.62, rough: 0.14),
      _r(y1 + 0.3, 0.38, o.mid, _stone, rz: 1.16, rough: 0.22),
      _r(y1 + 0.4, 0.18, o.light, _stone, rz: 0.6, rough: 0.24),
    ],
    14,
    apex: y1 + 0.44,
    seed: 6,
  );
});

// (The yard engine's cab: its four walls, each cut round two windows.)
typedef _Wall = ({
  List<double> xs,
  List<double> ys,
  Vector3 Function(double, double) at,
  Vector3 out,
});
bool _cabPane(int i, int j) => j == 2 && (i == 1 || i == 3);
final _cabWalls = <_Wall>[
  for (final e in const [-1.0, 1.0]) ...[
    (
      xs: const [-1.86, -1.75, -1.25, -1.07, -0.57, -0.46],
      ys: const [_deck + 0.004, 1.45, 1.87, 2.37, 2.6],
      at: (z, y) => Vector3(e * 0.78, y, z),
      out: Vector3(e, 0, 0),
    ),
    (
      xs: const [-0.78, -0.65, -0.15, 0.15, 0.65, 0.78],
      ys: [_deck + 0.004, 1.45, e > 0 ? 1.98 : 1.87, e > 0 ? 2.42 : 2.37, 2.6],
      at: (x, y) => Vector3(x, y, e > 0 ? -0.46 : -1.86),
      out: Vector3(0, 0, e),
    ),
  ],
];

/// A yard engine, 4.6 m long and 2.9 m tall: a long bonnet with vents
/// and a chimney to the front, a cab behind with lit windows, striped
/// ends and two round lamps.
void _engine(ShapeKit k) {
  const t = _plank, c = _cream, s = _steel, half = 2.0;
  _build(k, (n) {
    _frame(n, half);
    const y0 = _deck + 0.004;
    // (The bonnet, a step in from the frame.)
    _cube(n, -0.52, y0, -0.44, 0.52, 1.82, 1.8, t, _paint);
    for (final sx in const [-1.0, 1.0]) {
      for (var i = 0; i < 4; i++) {
        final a = sx > 0 ? 0.522 : -0.552, z = -0.2 + i * 0.46;
        _cube(
          n,
          a,
          1.2,
          z,
          a + 0.03,
          1.6,
          z + 0.3,
          (light: s.light, mid: s.dark, dark: s.dark),
          _iron,
          under: true,
        );
      }
      // (A handrail along the footplate.)
      for (final z in const [-0.3, 0.7, 1.7]) {
        final a = sx * 0.68;
        _cube(n, a - 0.015, y0, z, a + 0.015, 1.5, z + 0.03, c, _paint);
      }
      _cube(
        n,
        sx * 0.68 - 0.02,
        1.504,
        -0.32,
        sx * 0.68 + 0.02,
        1.54,
        1.75,
        c,
        _paint,
        under: true,
      );
    }
    // (The nose: a cream band and a grille.)
    _cube(
      n,
      -0.42,
      1.06,
      1.83,
      0.42,
      1.34,
      1.86,
      (light: s.light, mid: s.dark, dark: s.dark),
      _iron,
      under: true,
    );
    // (The chimney and a dome on the bonnet.)
    n.skin(
      [
        _r(1.824, 0.13, s.dark, _iron, cz: 1.3),
        _r(2.2, 0.11, s.mid, _iron, cz: 1.3),
        _r(2.22, 0.17, c.mid, _paint, cz: 1.3),
        _r(2.32, 0.17, c.light, _paint, cz: 1.3),
        _r(2.33, 0.11, _dark, null, cz: 1.3),
      ],
      8,
      apex: 2.3,
    );
    n.skin(
      [
        _r(1.824, 0.2, c.dark, _paint, cz: 0.45),
        _r(1.95, 0.19, c.mid, _paint, cz: 0.45),
        _r(2.05, 0.1, c.light, _paint, cz: 0.45),
      ],
      8,
      apex: 2.08,
    );
    // (The cab.)
    for (final w in _cabWalls) {
      _cells(
        n,
        w.xs,
        w.ys,
        w.at,
        w.out,
        _paint,
        (i, j) => _cabPane(i, j) ? null : t.mid,
      );
    }
    _roof(n, 0.9, 0.82, 2.656, 0.24, _slate, cz: -1.16);
  });
  // (Stripes across both ends of the frame.)
  _build(k, (n) {
    for (final e in const [-1.0, 1.0]) {
      final z = e * (half + 0.004);
      for (var i = 0; i < 6; i++) {
        final x0 = -0.36 + i * 0.12;
        _face(
          n,
          [
            Vector3(x0, _deck - 0.09, z),
            Vector3(x0 + 0.12, _deck - 0.09, z),
            Vector3(x0 + 0.12, _deck - 0.008, z),
            Vector3(x0, _deck - 0.008, z),
          ],
          Vector3(0, 0, e),
          i.isEven ? c.light : t.dark,
          null,
        );
      }
    }
  });
  _buildAs(k, 'glow', (n) {
    for (final w in _cabWalls) {
      _cells(
        n,
        w.xs,
        w.ys,
        w.at,
        w.out,
        null,
        (i, j) => _cabPane(i, j) ? _pane : null,
      );
    }
    final z = Vector3(0, 0, 1);
    for (final x in const [-0.3, 0.3]) {
      _drum(
        n,
        Vector3(x, 1.56, 1.806),
        z,
        [(0, 0.12, _cream.mid), (0.06, 0.12, _lamp), (0.09, 0.08, _lamp)],
        8,
        null,
      );
    }
  }, lit: true);
}

// (The station's front: two pairs of panes, a glazing bar across each.)
const _stationX = [
  -2.3, -1.87, -1.42, -1.38, -0.93, -0.42, 0.0, //
  0.42, 0.93, 1.38, 1.42, 1.87, 2.3,
];
const _stationY = [0.304, 0.7, 1.06, 1.5, 1.54, 1.94, 2.5];
bool _stationPane(int i, int j) =>
    (j == 2 || j == 4) && (i == 1 || i == 3 || i == 8 || i == 10);

/// A station house, 5 m wide and 3.9 m tall, facing +z: boarded walls
/// on a stone foot, a tiled gable roof out over the platform side on
/// four posts, a door between two lit windows.
void _station(ShapeKit k) {
  const b = _plank, c = _cream, s = _slate;
  const hx = 2.3, z0 = -1.4, z1 = 0.5, eave = 2.5, ridge = 3.7;
  _build(k, (n) {
    _cube(n, -hx - 0.08, 0, z0 - 0.08, hx + 0.08, 0.3, z1 + 0.08, (
      light: _steel.light,
      mid: _steel.mid,
      dark: _steel.dark,
    ), _stone);
    _cube(n, -hx, 0.304, z0, hx, eave, z1, b, _wood, top: false, front: false);
    _cells(
      n,
      _stationX,
      _stationY,
      (x, y) => Vector3(x, y, z1),
      Vector3(0, 0, 1),
      _wood,
      (i, j) => _stationPane(i, j) ? null : b.mid,
    );
    // (Corner boards and a rail under the eaves.)
    for (final x in const [-hx, -0.62, 0.52, hx - 0.1]) {
      _cube(
        n,
        x,
        0.306,
        z1 + 0.002,
        x + 0.1,
        eave - 0.12,
        z1 + 0.04,
        c,
        _paint,
        under: true,
      );
    }
    _cube(
      n,
      -hx,
      eave - 0.116,
      z1 + 0.002,
      hx,
      eave - 0.01,
      z1 + 0.04,
      c,
      _paint,
      under: true,
    );
    // (The door, its step, the window frames.)
    _cube(
      n,
      -0.42,
      0.306,
      z1 + 0.002,
      0.42,
      2.1,
      z1 + 0.05,
      s,
      _wood,
      under: true,
    );
    _cube(
      n,
      0.26,
      1.1,
      z1 + 0.054,
      0.34,
      1.18,
      z1 + 0.09,
      c,
      _paint,
      under: true,
    );
    _cube(n, -0.6, 0, z1 + 0.09, 0.6, 0.15, z1 + 0.5, _steel, _stone);
    for (final x in const [-1.95, 0.85]) {
      _cube(
        n,
        x,
        0.95,
        z1 + 0.002,
        x + 1.1,
        1.05,
        z1 + 0.09,
        c,
        _paint,
        under: true,
      );
      _cube(
        n,
        x,
        1.95,
        z1 + 0.002,
        x + 1.1,
        2.03,
        z1 + 0.06,
        c,
        _paint,
        under: true,
      );
    }
    // (The canopy's posts.)
    for (final x in const [-2.2, -0.9, 0.82, 2.12]) {
      _cube(n, x, 0, 1.3, x + 0.09, eave - 0.24, 1.39, c, _paint);
    }
    // (The gables.)
    const mid = (z0 + z1) / 2;
    for (final e in const [-1.0, 1.0]) {
      _face(
        n,
        [
          Vector3(e * hx, eave, z0),
          Vector3(e * hx, eave, z1),
          Vector3(e * hx, ridge - 0.06, mid),
        ],
        Vector3(e, 0, 0),
        b.light,
        _wood,
      );
    }
    // (The roof: two slopes in rows of tiles, the front one running on
    // out over the platform.)
    void slope(double za, double ya, double zb, double yb, int rows) {
      const cuts = 10, ox = hx + 0.18;
      final out = Vector3(
        0,
        (zb - za).abs(),
        (yb - ya).abs() * (za > zb ? 1 : -1),
      );
      for (var j = 0; j < rows; j++) {
        final a0 = j / rows, a1 = (j + 1) / rows;
        for (var i = 0; i < cuts; i++) {
          final x0 = -ox + 2 * ox * i / cuts,
              x1 = -ox + 2 * ox * (i + 1) / cuts;
          double y(double a) => ya + (yb - ya) * a;
          double z(double a) => za + (zb - za) * a;
          _face(
            n,
            [
              Vector3(x0, y(a0) + 0.04, z(a0)),
              Vector3(x1, y(a0) + 0.04, z(a0)),
              Vector3(x1, y(a1), z(a1)),
              Vector3(x0, y(a1), z(a1)),
            ],
            out,
            (i * 5 + j * 3) % 7 == 0
                ? s.light
                : ((i * 3 + j * 5) % 8 == 0 ? s.dark : s.mid),
            _paint,
          );
          _face(
            n,
            [
              Vector3(x0, y(a0), z(a0)),
              Vector3(x1, y(a0), z(a0)),
              Vector3(x1, y(a0) + 0.04, z(a0)),
              Vector3(x0, y(a0) + 0.04, z(a0)),
            ],
            Vector3(0, 0, za > zb ? 1 : -1),
            s.dark,
            null,
          );
          // (Its underside, where it runs out past the wall.)
          if (za > zb && z(a1) >= z1) {
            _face(
              n,
              [
                Vector3(x0, y(a0) - 0.03, z(a0)),
                Vector3(x1, y(a0) - 0.03, z(a0)),
                Vector3(x1, y(a1) - 0.03, z(a1)),
                Vector3(x0, y(a1) - 0.03, z(a1)),
              ],
              out * -1,
              c.dark,
              _wood,
            );
          }
        }
      }
    }

    slope(1.48, 2.3, mid, ridge, 6);
    slope(z0 - 0.15, 2.3, mid, ridge, 4);
    _cube(
      n,
      -hx - 0.2,
      ridge + 0.006,
      mid - 0.07,
      hx + 0.2,
      ridge + 0.09,
      mid + 0.07,
      c,
      _paint,
      under: true,
    );
    // (A chimney at the back.)
    _cube(
      n,
      1.3,
      3.3,
      z0 + 0.12,
      1.66,
      3.95,
      z0 + 0.4,
      (light: _steel.light, mid: b.mid, dark: b.dark),
      _stone,
      under: true,
    );
  });
  _buildAs(k, 'glow', (n) {
    _cells(
      n,
      _stationX,
      _stationY,
      (x, y) => Vector3(x, y, z1),
      Vector3(0, 0, 1),
      null,
      (i, j) => _stationPane(i, j) ? (j == 2 ? _pane : _lamp) : null,
    );
  }, lit: true);
}

final railObjects = <RoomObjectType>[
  RoomObjectType('rwVan', 'Goods van', 'Railway', 4, 10, 2.86, _van),
  RoomObjectType('rwTanker', 'Tank wagon', 'Railway', 4, 10, 2.77, _tanker),
  RoomObjectType('rwOpen', 'Ore wagon', 'Railway', 4, 10, 2.06, _open),
  RoomObjectType(
    'rwEngine',
    'Yard engine',
    'Railway',
    4,
    10,
    2.9,
    _engine,
    tags: const RoomTags(
      light: LightTag(0, 1.6, 2.1, colour: 0xFFFFE0A0, range: 7),
    ),
  ),
  RoomObjectType(
    'rwStation',
    'Station house',
    'Railway',
    10,
    6,
    3.95,
    _station,
    tags: const RoomTags(
      light: LightTag(0, 1.7, 1.0, colour: 0xFFFFD890, range: 7),
    ),
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the boards, a tank or an engine's paint;
/// `trim` battens, bands and frames; `accent` the roof, or the ore;
/// `metal` the wheels and frame. Lamps and windows keep their glow.
final railSlots = <String, List<ColourSlot>>{
  for (final id in const ['rwVan', 'rwEngine', 'rwStation'])
    id: [
      ColourSlot('body', _all(_plank)),
      ColourSlot('trim', _all(_cream)),
      ColourSlot('accent', _all(_slate)),
      ColourSlot('metal', _all(_steel)),
    ],
  'rwTanker': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('trim', _all(_cream)),
    ColourSlot('accent', _all(_plank)),
    ColourSlot('metal', _all(_steel)),
  ],
  'rwOpen': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('accent', _all(_ore)),
    ColourSlot('metal', _all(_steel)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
);

final _bodyWays = [
  _way(
    'grape',
    'Grape and mint',
    0xFF7C58B0,
    trim: 0xFFA8E8C8,
    accent: 0xFF3C8C88,
    metal: 0xFF5C5470,
  ),
  _way(
    'sun',
    'Sunflower and navy',
    0xFFF0B838,
    trim: 0xFFFFF4DC,
    accent: 0xFF38508C,
    metal: 0xFF50506C,
  ),
  _way(
    'sea',
    'Sea blue and coral',
    0xFF3C84C8,
    trim: 0xFFF8C0A0,
    accent: 0xFFD85C54,
    metal: 0xFF4C5470,
  ),
  _way(
    'moss',
    'Moss and pink',
    0xFF6C8C48,
    trim: 0xFFF4B4C8,
    accent: 0xFF7C4460,
    metal: 0xFF5C5850,
  ),
];

/// Their colourways.
final railColourways = <String, List<RoomColourway>>{
  for (final id in const ['rwVan', 'rwEngine', 'rwStation', 'rwTanker'])
    id: _bodyWays,
  'rwOpen': [
    _way(
      'grape',
      'Grape, copper ore',
      0xFF7C58B0,
      accent: 0xFF48B090,
      metal: 0xFF5C5470,
    ),
    _way(
      'sun',
      'Sunflower, coal',
      0xFFF0B838,
      accent: 0xFF484458,
      metal: 0xFF50506C,
    ),
    _way(
      'sea',
      'Sea blue, red ore',
      0xFF3C84C8,
      accent: 0xFFC85848,
      metal: 0xFF4C5470,
    ),
    _way(
      'moss',
      'Moss, crystal',
      0xFF6C8C48,
      accent: 0xFFE088D0,
      metal: 0xFF5C5850,
    ),
  ],
};
