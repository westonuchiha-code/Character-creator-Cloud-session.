/// Ashtrays as small decor: a few plain models ([ashtrayObjects]) with
/// their colour slots and colourways ([ashtraySlots],
/// [ashtrayColourways]: colourways.dart reads them). A round clear glass
/// stacking ashtray (and a used one), a square pressed-glass ashtray, an
/// amber bubble-glass ashtray, a round drip-glazed ceramic ashtray (and
/// a used one), a 1960s oval ceramic ashtray with its ridge of rests, a
/// pressed steel tin, an arcade's melamine ashtray (one, two stacked, a
/// used one) and an old cube console of our own design used as an
/// ashtray (lid gone, its well full of ash and butts, burnt and dirty).
///
/// Our own prints (ashtray_art.dart): made-up arcade names, never a real
/// make or logo; the console is our own shape. Each model's only
/// options: its colourway and, where it has one, its second picture
/// (the swap: another arcade name, another glaze). Used ones' butts are
/// the tobacco's stubbed-out butts (tobacco_objects.dart; their swap is
/// the white tip).
///
/// True sizes: the glass stacker 108 mm across and 37 tall, the square
/// one 115 mm, the arcade ashtray 104 mm, the console 140 mm a side.
/// Built in millimetres, then scaled. Every dish is one skin of rows
/// round it (outside, rim, inside, bottom), the rests pressed into its
/// rim; ash lies on the bottom inside the walls and butts lie on the
/// ash, never into it. Glass is the `clear` group (clear plastic's look:
/// it lights more than glass does on a dark room).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, agTop;
import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;
import 'tobacco_objects.dart' show addCigaretteButt, cigButtLength;

/// A colour picture's tint (it keeps its own colours).
const _pic = 0xFFFFFFFF;

/// The glasses: clear (a little green at its thickest), the square's
/// green, the bubble glass's amber.
const _clearGlass = 0xFFD4ECE4, _greenGlass = 0xFF86D858;
const _amberGlass = 0xFFF0A23A;

/// Ash, the tin's steel, the console's handle and its pivots.
const _ashC = 0xFFB2AEA8, _steel = 0xFFC4CAD2, _handleC = 0xFF2C2A32;

/// A piece: its triangles, colour, picture (none: plain), the swapped
/// look's, group.
class _Pc {
  _Pc(this.geo, this.colour, this.tex, {this.alt, this.group = 'body'});
  final AgGeo geo;
  final int colour;
  final String? tex;
  final String? alt;
  final String group;

  _Pc moved(Matrix4 m) =>
      _Pc(geo.moved(m), colour, tex, alt: alt, group: group);
}

void _add(ShapeKit k, List<_Pc> ps, Matrix4 m) {
  for (final p in ps) {
    if (p.geo.tris.isEmpty) continue;
    k.mesh(
      p.geo.build(m),
      p.colour,
      group: p.group,
      tex: p.tex,
      alt: p.alt,
      map: p.tex == null ? null : const TexMap.mesh(),
    );
  }
}

/// Millimetres to metres, turned [yaw].
Matrix4 _mm([double yaw = 0]) =>
    Matrix4.rotationY(yaw) * Matrix4.diagonal3Values(0.001, 0.001, 0.001);

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

// ---------------------------------------------------------------- dishes

/// A row of a dish: its radius (mm; across x before [_Plan.sx]), height,
/// its outline's squareness (2 round, higher squarer) and picture v.
typedef _Row = (double r, double y, double p, double v);

/// How far out a squareness-[p] outline is at [th] (1 on the axes).
double _rho(double th, double p) {
  final c = math.cos(th).abs(), s = math.sin(th).abs();
  return math.pow(math.pow(c, p) + math.pow(s, p), -1 / p).toDouble();
}

/// A dish's plan: [n] points round, stretched [sx] across; its rests
/// (angles; 0 to the right, pi/2 to the front), each a groove [depth]
/// deep, flat [a] mm either side of its middle and rounding up over [b]
/// mm more.
class _Plan {
  const _Plan({
    this.n = 96,
    this.sx = 1,
    this.rests = const [],
    this.depth = 0,
    this.a = 4.6,
    this.b = 3,
  });
  final int n;
  final double sx;
  final List<double> rests;
  final double depth, a, b;

  double th(int k) => 2 * math.pi * k / n;

  /// Where row ([r], [p]) is at [th], [y] up.
  Vector3 at(double r, double p, double th, double y) {
    final q = r * _rho(th, p);
    return _v(q * math.cos(th) * sx, y, q * math.sin(th));
  }
}

/// A grid of points: [rows] rows, each [n] + 1 round (the last the
/// first again), from [at].
typedef _Grid = List<List<Vector3>>;

_Grid _grid(int rows, int n, Vector3 Function(int row, int k) at) => [
  for (var i = 0; i < rows; i++) [for (var k = 0; k <= n; k++) at(i, k % n)],
];

/// u round each row by its length (left to right seen from the front).
List<List<double>> _us(_Grid g) => [
  for (final row in g)
    () {
      final n = row.length - 1;
      final cum = <double>[0];
      for (var k = 0; k < n; k++) {
        cum.add(cum.last + (row[k + 1] - row[k]).length);
      }
      final total = cum.last;
      return [
        for (var k = 0; k <= n; k++)
          total < 1e-9 ? 1 - k / n : 1 - cum[k] / total,
      ];
    }(),
];

/// The skin of [g] from row [i0] to row [i1], facing the side its rows
/// turn to (out, going up the outside and in over the top); v per row
/// from [vs].
AgGeo _skinOf(
  _Grid g,
  int i0,
  int i1,
  List<double> vs, {
  bool flip = false,
  double uRep = 1,
}) {
  final us = [
    for (final row in _us(g)) [for (final u in row) u * uRep],
  ];
  final geo = AgGeo();
  for (var i = i0; i < i1; i++) {
    final pa = g[i], pb = g[i + 1];
    final n = pa.length - 1;
    for (var k = 0; k < n; k++) {
      var round = pa[k + 1] - pa[k];
      if (round.length < 1e-9) round = pb[k + 1] - pb[k];
      final along = (pb[k] + pb[k + 1]) - (pa[k] + pa[k + 1]);
      var out = along.cross(round);
      if (flip) out = -out;
      geo.quad(
        pa[k],
        pa[k + 1],
        pb[k + 1],
        pb[k],
        (us[i][k], vs[i]),
        (us[i][k + 1], vs[i]),
        (us[i + 1][k + 1], vs[i + 1]),
        (us[i + 1][k], vs[i + 1]),
        out,
      );
    }
  }
  return geo;
}

/// A dish: [rows] (outside up, over the rim, down the inside to the
/// middle) round [plan], its rests pressed into the rim (the rows near
/// the top squashed down into each groove).
class _Dish {
  _Dish(this.rows, this.plan) {
    final yRim = rows.map((r) => r.$2).reduce(math.max);
    final yBase = yRim - 1.6 * plan.depth;
    // (The rim's top row, to measure the rests round.)
    final rim = rows.firstWhere((r) => r.$2 == yRim);
    double groove(double th) {
      var g = 0.0;
      for (final f in plan.rests) {
        var d = (th - f) % (2 * math.pi);
        if (d > math.pi) d -= 2 * math.pi;
        final reach = plan.at(rim.$1, rim.$3, f, 0).length;
        final t = d.abs() * reach;
        final v = t < plan.a
            ? 1.0
            : t < plan.a + plan.b
            ? 0.5 + 0.5 * math.cos(math.pi * (t - plan.a) / plan.b)
            : 0.0;
        g = math.max(g, v);
      }
      return g;
    }

    grid = _grid(rows.length, plan.n, (i, k) {
      final (r, y, p, _) = rows[i];
      final th = plan.th(k);
      var yy = y;
      if (plan.depth > 0 && y > yBase) {
        yy =
            yBase +
            (y - yBase) * (1 - plan.depth * groove(th) / (yRim - yBase));
      }
      return plan.at(r, p, th, yy);
    });
    this.yRim = yRim;
  }

  final List<_Row> rows;
  final _Plan plan;
  late final _Grid grid;
  late final double yRim;

  List<double> get vs => [for (final r in rows) r.$4];

  /// The skin from row [i0] to [i1].
  AgGeo skin(int i0, int i1) => _skinOf(grid, i0, i1, vs);

  /// The inside wall's radius and squareness at height [y] (going down
  /// from row [from]).
  (double, double) wallAt(int from, double y) {
    for (var i = from; i + 1 < rows.length; i++) {
      final a = rows[i], b = rows[i + 1];
      if (a.$2 >= y && b.$2 <= y && a.$2 > b.$2) {
        final t = (a.$2 - y) / (a.$2 - b.$2);
        return (a.$1 + (b.$1 - a.$1) * t, a.$3 + (b.$3 - a.$3) * t);
      }
    }
    return (rows.last.$1, rows.last.$3);
  }
}

// ------------------------------------------------------------------- ash

/// A heap of ash on a dish's bottom: its top at ([x], [z]) is [base] up,
/// risen [mound] in the middle (out to [reach] across), with [heaps]
/// (x, z, radius, height) on it.
class _Ash {
  _Ash(this.base, this.reach, {this.mound = 0, this.heaps = const []});
  final double base, reach, mound;
  final List<(double, double, double, double)> heaps;

  /// Its smooth top (no grain).
  double top(double x, double z) {
    final d2 = (x * x + z * z) / (reach * reach);
    var y = base + mound * math.max(0, 1 - d2);
    for (final (hx, hz, hr, hh) in heaps) {
      final e = ((x - hx) * (x - hx) + (z - hz) * (z - hz)) / (hr * hr);
      if (e < 1) y += hh * (1 - e) * (1 - e);
    }
    return y;
  }

  /// The grain on top of it, at most this high.
  static const grain = 0.7;

  /// Where a butt lying flat over ([x], [z]) turned [yaw] rests: on the
  /// highest the ash comes under it (a gap above the grain).
  double restY(double x, double z, double yaw) {
    final dx = math.cos(yaw), dz = -math.sin(yaw);
    var hi = 0.0;
    for (var t = -3.0; t <= cigButtLength * 1000 + 3; t += 1.5) {
      for (var s = -7.0; s <= 7.0; s += 1.5) {
        hi = math.max(hi, top(x + dx * t - dz * s, z + dz * t + dx * s));
      }
    }
    return hi + grain + 0.25;
  }
}

/// [ash]'s top inside [dish] (its edge 0.4 mm in from the inside wall
/// at the ash's height, going down from row [from]): rows in to the
/// middle, grain on all but the edge.
_Pc _ashPc(_Dish dish, int from, _Ash ash, {int rings = 9}) {
  final (re, pe) = dish.wallAt(from, ash.base);
  final plan = dish.plan;
  final g = _grid(rings + 1, plan.n, (i, k) {
    final r = (re - 0.4) * (1 - i / rings);
    final th = plan.th(k);
    final p = plan.at(r, pe, th, 0);
    var y = ash.top(p.x, p.z);
    if (i > 0) y += _Ash.grain * _rnd(i, k, 7);
    if (i == 0) y = ash.base;
    return _v(p.x, y, p.z);
  });
  final vs = [for (var i = 0; i <= rings; i++) i / rings * 2];
  return _Pc(_skinOf(g, 0, rings, vs, uRep: 6), _ashC, 'at_ash');
}

double _rnd(int a, int b, int s) {
  var h = (a * 374761393 + b * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) % 1000) / 1000;
}

/// A butt lying flat on [ash], its mouth end at ([x], [z]) mm, pointing
/// [yaw] (0: along +x); [m]: the object's own turn.
void _buttFlat(ShapeKit k, _Ash ash, double x, double z, double yaw) {
  final y = ash.restY(x, z, yaw);
  addCigaretteButt(
    k,
    Matrix4.translation(_v(x, y, z) * 0.001) * Matrix4.rotationY(yaw),
  );
}

/// A butt from [from] (its mouth end's underside, mm) down to [to] (its
/// burnt end's), e.g. lying in a rest with its end on the ash.
void _buttLine(ShapeKit k, Vector3 from, Vector3 to) {
  final d = to - from;
  final flat = math.sqrt(d.x * d.x + d.z * d.z);
  final yaw = math.atan2(-d.z, d.x), pitch = math.atan2(d.y, flat);
  addCigaretteButt(
    k,
    Matrix4.translation(from * 0.001) *
        Matrix4.rotationY(yaw) *
        Matrix4.rotationZ(pitch),
  );
}

/// A butt lying in [dish]'s rest at [th] (rim row [rimIn]: the rim top's
/// inner edge), its burnt end down on [ash] [reach] mm in from the rim.
void _buttInRest(
  ShapeKit k,
  _Dish dish,
  int rimIn,
  _Ash ash,
  double th,
  double reach,
) {
  final row = dish.rows[rimIn];
  final edge = dish.plan.at(row.$1, row.$3, th, 0);
  final inward = -edge.clone()
    ..y = 0
    ..normalize();
  final pivot = edge + _v(0, dish.yRim - dish.plan.depth + 0.25, 0);
  final endXZ = edge + inward * reach;
  final end = _v(
    endXZ.x,
    ash.top(endXZ.x, endXZ.z) + _Ash.grain + 0.35,
    endXZ.z,
  );
  final dir = (pivot - end)..normalize();
  final mouth = end + dir * (cigButtLength * 1000);
  _buttLine(k, mouth, end);
}

// ----------------------------------------------------------------- glass

/// The round glass stacker (108 × 37 mm): a narrow thick foot, rings
/// stepping out up its side, a broad rim with three rests, a thick
/// bottom with two rings pressed in it.
List<_Row> _roundRows() => const [
  (41.0, 0.0, 2, 0),
  (43, 1.2, 2, 0),
  (44, 10, 2, 0),
  (45.5, 11.5, 2, 0),
  (46.5, 18, 2, 0),
  (48, 19.5, 2, 0),
  (50, 27, 2, 0),
  (52.5, 31, 2, 0),
  (54, 34, 2, 0),
  (53.6, 36.2, 2, 0),
  (52, 37, 2, 0),
  (47, 37, 2, 0),
  (45.5, 36, 2, 0),
  (42, 30, 2, 0),
  (38, 22, 2, 0),
  (36.5, 18.5, 2, 0),
  (34.5, 17, 2, 0),
  (31, 16.6, 2, 0),
  (29.5, 17.6, 2, 0),
  (28, 16.6, 2, 0),
  (19, 16.3, 2, 0),
  (17.5, 17.1, 2, 0),
  (16, 16.3, 2, 0),
  (8, 16.1, 2, 0),
  (0, 16, 2, 0),
];

const _roundRests = [math.pi / 2, math.pi / 2 + 2.0944, math.pi / 2 - 2.0944];

_Dish _roundDish() =>
    _Dish(_roundRows(), const _Plan(rests: _roundRests, depth: 7));

void _glassRound(ShapeKit k) {
  final d = _roundDish();
  _add(k, [
    _Pc(d.skin(0, d.rows.length - 1), _clearGlass, null, group: 'clear'),
  ], _mm());
}

void _glassRoundUsed(ShapeKit k) {
  final d = _roundDish();
  final ash = _Ash(
    17.6,
    30,
    mound: 1.5,
    heaps: const [(-12, -10, 12, 3.5), (14, 8, 8, 1.5)],
  );
  _add(k, [
    _Pc(d.skin(0, d.rows.length - 1), _clearGlass, null, group: 'clear'),
    _ashPc(d, 12, ash),
  ], _mm());
  _buttInRest(k, d, 11, ash, _roundRests[1], 24);
  _buttFlat(k, ash, 8, 14, 0.4);
  _buttFlat(k, ash, -20, 6, -0.5);
}

/// The square pressed-glass ashtray (115 mm): thick bevelled sides, a
/// broad flat rim with a rest in each corner, a rounded-square well.
void _glassSquare(ShapeKit k) {
  final d = _Dish(
    const [
      (49.0, 0.0, 6, 0),
      (51, 1.5, 6, 0),
      (54.5, 24, 7, 0),
      (57.5, 28, 8, 0),
      (57.2, 30, 8, 0),
      (55.8, 31, 8, 0),
      (46.5, 31, 6, 0),
      (45, 30, 5, 0),
      (38, 17, 4, 0),
      (36, 14.5, 4, 0),
      (34, 13.6, 3.6, 0),
      (24, 13.3, 3, 0),
      (12, 13.1, 2.4, 0),
      (0, 13, 2, 0),
    ],
    const _Plan(
      rests: [math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4],
      depth: 6.5,
    ),
  );
  _add(k, [
    _Pc(d.skin(0, d.rows.length - 1), _greenGlass, null, group: 'clear'),
  ], _mm());
}

/// The bubble-glass ashtray (130 mm, rounded square): a low thick dish,
/// four rests mid-side, bubbles pressed up out of its flat bottom.
void _bubble(ShapeKit k) {
  final d = _Dish(const [
    (52.0, 0.0, 3, 0),
    (54, 1.5, 3, 0),
    (60, 13, 3.2, 0),
    (63.5, 19, 3.4, 0),
    (65, 22.5, 3.4, 0),
    (64.5, 24.6, 3.4, 0),
    (63, 25.4, 3.4, 0),
    (55.5, 25.4, 3.2, 0),
    (54, 24.4, 3.1, 0),
    (46, 14, 2.8, 0),
    (43.5, 12, 2.6, 0),
    (40, 11.5, 2.5, 0),
    (28, 11.5, 2.3, 0),
    (14, 11.5, 2.1, 0),
    (0, 11.5, 2, 0),
  ], const _Plan(rests: [0, math.pi / 2, math.pi, 3 * math.pi / 2], depth: 6));
  final ps = [
    _Pc(d.skin(0, d.rows.length - 1), _amberGlass, null, group: 'clear'),
  ];
  // Bubbles: low domes on a staggered grid, each its own size.
  for (var j = -4; j <= 4; j++) {
    for (var i = -4; i <= 4; i++) {
      final x = (i + (j.isOdd ? 0.5 : 0)) * 8.2, z = j * 7.1;
      if (x * x + z * z > 35 * 35) continue;
      final rb = 2.6 + 1.2 * _rnd(i + 9, j + 9, 3);
      ps.add(
        _Pc(
          _dome(x, 11.55, z, rb, rb * 0.55),
          _amberGlass,
          null,
          group: 'clear',
        ),
      );
    }
  }
  _add(k, ps, _mm());
}

/// A low dome [r] across and [h] high standing on ([x], [y], [z]), its
/// bottom left open.
AgGeo _dome(double x, double y, double z, double r, double h) {
  const n = 8;
  final rows = [(1.0, 0.0), (0.82, 0.5), (0.5, 0.86), (0.0, 1.0)];
  final g = _grid(rows.length, n, (i, k) {
    final t = 2 * math.pi * k / n;
    final (f, u) = rows[i];
    return _v(x + r * f * math.cos(t), y + h * u, z + r * f * math.sin(t));
  });
  return _skinOf(g, 0, rows.length - 1, const [0, 0.3, 0.6, 1]);
}

// --------------------------------------------------------------- ceramic

/// The round glazed ashtray (140 × 28.5 mm): a foot ring, a sloping side,
/// a broad rim with four deep rests, a wide shallow well. v as its
/// glaze's rows (foot 0, outside to 0.375, rim to 0.5, in to 1).
_Dish _ceramicDish() => _Dish(
  const [
    (50.0, 0.0, 2, 0.0),
    (52, 2.5, 2, 0.03),
    (56, 5, 2, 0.08),
    (64, 14, 2, 0.2),
    (68.5, 22, 2, 0.3),
    (70, 25.5, 2, 0.36),
    (69.5, 27.5, 2, 0.39),
    (67.5, 28.5, 2, 0.42),
    (60, 28.5, 2, 0.47),
    (57, 27.5, 2, 0.5),
    (50, 20, 2, 0.6),
    (44, 14, 2, 0.7),
    (40, 12, 2, 0.76),
    (30, 11.2, 2, 0.84),
    (15, 10.6, 2, 0.93),
    (0, 10.4, 2, 1),
  ],
  const _Plan(
    rests: [math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4],
    depth: 9,
    a: 5,
    b: 3.5,
  ),
);

List<_Pc> _ceramicPcs(_Dish d) => [
  _Pc(d.skin(0, d.rows.length - 1), _pic, 'at_glazeA', alt: 'at_glazeB'),
];

void _ceramic(ShapeKit k) => _add(k, _ceramicPcs(_ceramicDish()), _mm());

void _ceramicUsed(ShapeKit k) {
  final d = _ceramicDish();
  final ash = _Ash(
    12.6,
    40,
    mound: 1.2,
    heaps: const [(10, -14, 14, 3), (-22, 12, 9, 1.6)],
  );
  _add(k, [..._ceramicPcs(d), _ashPc(d, 9, ash)], _mm());
  _buttInRest(k, d, 8, ash, 3 * math.pi / 4, 30);
  _buttInRest(k, d, 8, ash, 7 * math.pi / 4, 26);
  _buttFlat(k, ash, -14, -8, 0.9);
  _buttFlat(k, ash, 2, 20, -0.2);
}

/// The oval 1960s ashtray (168 × 120 × 34 mm), green glazed: a deep
/// oval bowl and a ridge across its middle with five rests in it.
void _oval(ShapeKit k) {
  final d = _Dish(const [
    (46.0, 0.0, 2, 0.0),
    (48, 2, 2, 0.03),
    (54, 12, 2, 0.16),
    (58.5, 24, 2, 0.3),
    (60, 30, 2, 0.37),
    (59.5, 33, 2, 0.41),
    (57.5, 34, 2, 0.44),
    (54, 34, 2, 0.47),
    (52, 33, 2, 0.5),
    (45, 20, 2, 0.62),
    (40, 14, 2, 0.72),
    (36, 11, 2, 0.8),
    (25, 11, 2, 0.88),
    (10, 11, 2, 0.95),
    (0, 11, 2, 1),
  ], const _Plan(sx: 1.4));
  _add(k, [
    _Pc(d.skin(0, d.rows.length - 1), _pic, 'at_ovalA', alt: 'at_ovalB'),
    _ridge(),
  ], _mm());
}

/// The oval's ridge: a rounded wall along x on the bottom (y = 11),
/// [len] long either side, its top 24 up with five rests dipped in it.
_Pc _ridge() {
  const len = 47.0, w = 4.6, y0 = 11.05, top = 27.0;
  const rests = [-32.0, -16, 0, 16, 32];
  // Its cross-section: up one side, over the top, down the other.
  const sec = [
    (-1.0, 0.0),
    (-1, 0.7),
    (-0.75, 0.9),
    (-0.35, 1.0),
    (0.35, 1.0),
    (0.75, 0.9),
    (1, 0.7),
    (1, 0.0),
  ];
  const cols = 48;
  double xAt(int c) => -len + 2 * len * c / cols;
  // (Its height: rests dipped 6 mm, the ends rounded down.)
  double hAt(double x) {
    var h = top;
    for (final r in rests) {
      final t = (x - r).abs();
      if (t < 3.5) {
        h -= 6;
      } else if (t < 6) {
        h -= 3 + 3 * math.cos(math.pi * (t - 3.5) / 2.5);
      }
    }
    final e = len - x.abs();
    if (e < 6) h = y0 + (h - y0) * math.sqrt(math.max(0.05, e / 6));
    return h;
  }

  final g = [
    for (final (s, f) in sec)
      [
        for (var c = 0; c <= cols; c++)
          _v(xAt(c), y0 + (hAt(xAt(c)) - y0) * f, s * w),
      ],
  ];
  final geo = AgGeo();
  for (var i = 0; i + 1 < sec.length; i++) {
    for (var c = 0; c < cols; c++) {
      final a0 = g[i][c],
          a1 = g[i][c + 1],
          b0 = g[i + 1][c],
          b1 = g[i + 1][c + 1];
      final mid = (a0 + a1 + b0 + b1) * 0.25;
      final out = _v(0, mid.y - y0 + 2, mid.z * 2);
      final u0 = 0.3 + 0.4 * c / cols, u1 = 0.3 + 0.4 * (c + 1) / cols;
      final v0 = i == 0 ? 0.52 : 0.44,
          v1 = i + 1 == sec.length - 1 ? 0.52 : 0.44;
      geo.quad(a0, a1, b1, b0, (u0, v0), (u1, v0), (u1, v1), (u0, v1), out);
    }
  }
  // Its ends: the cross-section closed at each end.
  for (final (c, sx) in [(0, -1.0), (cols, 1.0)]) {
    final pts = [for (var i = 0; i < sec.length; i++) g[i][c]];
    final mid = pts.reduce((a, b) => a + b) / pts.length.toDouble();
    for (var i = 0; i + 1 < pts.length; i++) {
      geo.tri(mid, pts[i], pts[i + 1], (0.5, 0.45), (0.5, 0.45), (
        0.5,
        0.45,
      ), _v(sx, 0, 0));
    }
  }
  return _Pc(geo, _pic, 'at_ovalA', alt: 'at_ovalB');
}

// ------------------------------------------------------------------- tin

/// A pressed steel tin (88 × 21 mm): a sloped side up to a rolled lip,
/// two rests pressed in it, a thin flat bottom with rings in it. The
/// outside and inside face apart, 0.8 mm between them.
void _tin(ShapeKit k) {
  final d = _Dish(const [
    (36.0, 0.0, 2, 0.0),
    (37, 0.8, 2, 0.03),
    (40, 14, 2, 0.24),
    (42, 17, 2, 0.3),
    (43.6, 18.4, 2, 0.34),
    (44.3, 19.6, 2, 0.37),
    (43.8, 20.6, 2, 0.4),
    (42.6, 21, 2, 0.43),
    (41.4, 20.4, 2, 0.46),
    (39.2, 14, 2, 0.56),
    (36.2, 1.8, 2, 0.66),
    (35, 0.8, 2, 0.7),
    (30.5, 0.8, 2, 0.74),
    (29.5, 1.4, 2, 0.76),
    (28.5, 0.8, 2, 0.78),
    (20, 0.8, 2, 0.86),
    (19, 1.3, 2, 0.88),
    (18, 0.8, 2, 0.9),
    (0, 0.8, 2, 1),
  ], const _Plan(rests: [0, math.pi], depth: 5, a: 4.4, b: 2.4));
  _add(k, [_Pc(d.skin(0, d.rows.length - 1), _steel, 'at_tin')], _mm());
}

// ---------------------------------------------------------------- arcade

/// The arcade's melamine ashtray (104 × 32 mm): a straight printed side,
/// a thick rim with three rests (none over the name on the front), a
/// round well. v: the print's rows (the rim 0, the side's foot 1).
_Dish _arcadeDish() => _Dish(
  const [
    (44.0, 0.0, 2, 1.0),
    (46, 1, 2, 1.0),
    (48.5, 4, 2, 1.0),
    (50, 15, 2, 0.5),
    (51, 26, 2, 0.0),
    (52, 29, 2, 0.0),
    (51.5, 31, 2, 0.2),
    (50, 32, 2, 0.4),
    (45.5, 32, 2, 0.6),
    (44, 31, 2, 0.8),
    (40, 20, 2, 0.2),
    (36, 13, 2, 0.5),
    (33, 11, 2, 0.7),
    (25, 10.5, 2, 0.2),
    (12, 10.2, 2, 0.6),
    (0, 10, 2, 1.0),
  ],
  const _Plan(
    rests: [3 * math.pi / 2, math.pi / 6, 5 * math.pi / 6],
    depth: 6,
    a: 4.6,
  ),
);

List<_Pc> _arcadePcs(_Dish d) => [
  _Pc(d.skin(0, 2), _pic, 'at_mel'),
  _Pc(d.skin(2, 4), _pic, 'at_melA', alt: 'at_melB'),
  _Pc(d.skin(4, d.rows.length - 1), _pic, 'at_mel'),
];

void _arcade(ShapeKit k) => _add(k, _arcadePcs(_arcadeDish()), _mm());

void _arcadeStack(ShapeKit k) {
  final d = _arcadeDish();
  final ps = _arcadePcs(d);
  _add(k, ps, _mm());
  // (The top one sits on the bottom one's rim, turned a little.)
  _add(k, ps, Matrix4.translation(_v(0, 0.0321, 0)) * _mm(0.7));
}

void _arcadeUsed(ShapeKit k) {
  final d = _arcadeDish();
  final ash = _Ash(
    11.8,
    30,
    mound: 1.4,
    heaps: const [(-8, 10, 12, 2.6), (15, -12, 7, 1.4)],
  );
  _add(k, [..._arcadePcs(d), _ashPc(d, 9, ash)], _mm());
  _buttInRest(k, d, 8, ash, math.pi / 6, 24);
  _buttFlat(k, ash, -16, -12, 0.3);
  _buttFlat(k, ash, 4, 4, 2.2);
  _buttFlat(k, ash, -10, 18, -0.15);
}

// --------------------------------------------------------------- console

/// The old cube console (140 mm a side, 112 tall; our own design): its
/// rounded upright edges, a chamfered top round a square well where its
/// lid was, full of ash and butts; a folding handle on the back.
void _console(ShapeKit k) {
  const ps = 10.0, pw = 9.0;
  final d = _Dish(const [
    (70.0, 0.0, ps, 1.0),
    (70, 20, ps, 0.81),
    (70, 40, ps, 0.62),
    (70, 60, ps, 0.43),
    (70, 80, ps, 0.25),
    (70, 106, ps, 0.0),
    (67.5, 110.6, ps, 0.12),
    (65, 112, ps, 0.22),
    (52, 112, pw, 0.9),
    (50.5, 110.8, pw, 1.0),
    (50, 104, pw, 0.0),
    (49.6, 92, pw, 0.5),
    (49.2, 80, pw, 1.0),
    (47, 79, pw, 0.0),
    (24, 79, pw, 0.5),
    (0, 79, pw, 1.0),
  ], const _Plan(n: 112));
  final ash = _Ash(
    101,
    40,
    mound: 2,
    heaps: const [(-22, -20, 14, 5), (24, 22, 11, 3), (26, -26, 8, 2.5)],
  );
  final pcs = [
    _Pc(d.skin(0, 5), _pic, 'at_conSide'),
    _Pc(d.skin(5, 9), _pic, 'at_conTop'),
    _Pc(d.skin(9, 12), _pic, 'at_conWell'),
    _ashPc(d, 9, ash, rings: 12),
    ..._handle(),
  ];
  _add(k, pcs, _mm());
  _buttFlat(k, ash, -30, 14, 0.2);
  _buttFlat(k, ash, 4, -8, -0.9);
  _buttFlat(k, ash, 10, 26, 2.9);
  _buttFlat(k, ash, -6, -34, 0.1);
  _buttFlat(k, ash, 22, -6, 1.7);
  // One left burning down on the top's front corner.
  addCigaretteButt(
    k,
    Matrix4.translation(_v(-62, 112.05, 50) * 0.001) * Matrix4.rotationY(0.6),
  );
}

/// The folding handle: a pivot on each side near the back, a round bar
/// from them down and round behind the back.
List<_Pc> _handle() {
  const x = 77.6, r = 2.5;
  final ps = <_Pc>[];
  for (final s in [-1.0, 1.0]) {
    // (The pivot: a short round boss standing off the side.)
    final c = _v(s * 70, 96, -40);
    final ring = <Vector3>[];
    const n = 10;
    for (var k = 0; k <= n; k++) {
      final t = 2 * math.pi * k / n;
      ring.add(_v(0, 5 * math.cos(t), 5 * math.sin(t)));
    }
    final g = AgGeo();
    for (var k = 0; k < n; k++) {
      final a0 = c + ring[k], a1 = c + ring[k + 1];
      final b0 = a0 + _v(s * 5, 0, 0), b1 = a1 + _v(s * 5, 0, 0);
      g.quad(
        a0,
        a1,
        b1,
        b0,
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        (ring[k] + ring[k + 1]) * 0.5,
      );
      g.tri(c + _v(s * 5, 0, 0), b0, b1, (0, 0), (1, 0), (1, 1), _v(s, 0, 0));
    }
    ps.add(_Pc(g, _handleC, photoTexId('plastic')));
  }
  final path = [
    _v(-x, 96, -40),
    _v(-x, 70, -74),
    _v(-56, 66, -74.5),
    _v(56, 66, -74.5),
    _v(x, 70, -74),
    _v(x, 96, -40),
  ];
  ps.add(_Pc(_tube(path, r), _handleC, photoTexId('plastic')));
  return ps;
}

/// A round bar [r] across along [path], its ends closed.
AgGeo _tube(List<Vector3> path, double r) {
  const n = 8;
  final g = AgGeo();
  List<Vector3> ringAt(int i) {
    final a = i == 0 ? path[1] - path[0] : path[i] - path[i - 1];
    final b = i == path.length - 1 ? a : path[i + 1] - path[i];
    final t = (a.normalized() + b.normalized())..normalize();
    final side = t.cross(_v(0, 1, 0)).length > 0.1
        ? t.cross(_v(0, 1, 0)).normalized()
        : t.cross(_v(1, 0, 0)).normalized();
    final up = side.cross(t).normalized();
    return [
      for (var k = 0; k <= n; k++)
        path[i] +
            side * (r * math.cos(2 * math.pi * k / n)) +
            up * (r * math.sin(2 * math.pi * k / n)),
    ];
  }

  final rings = [for (var i = 0; i < path.length; i++) ringAt(i)];
  for (var i = 0; i + 1 < path.length; i++) {
    for (var k = 0; k < n; k++) {
      final mid = (rings[i][k] + rings[i][k + 1]) * 0.5 - path[i];
      g.quad(
        rings[i][k],
        rings[i][k + 1],
        rings[i + 1][k + 1],
        rings[i + 1][k],
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        mid,
      );
    }
  }
  for (final (i, dir) in [
    (0, path[0] - path[1]),
    (path.length - 1, path.last - path[path.length - 2]),
  ]) {
    for (var k = 0; k < n; k++) {
      g.tri(path[i], rings[i][k], rings[i][k + 1], (0, 0), (1, 0), (1, 1), dir);
    }
  }
  return g;
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f,
  String? swap,
) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(swap: swap),
);

/// The ashtrays: glass, ceramic, the tin, the arcade's, the console.
final ashtrayObjects = <RoomObjectType>[
  _type('atGlassRound', 'Glass ashtray', _glassRound, null),
  _type(
    'atGlassRoundUsed',
    'Used glass ashtray',
    _glassRoundUsed,
    'white tips',
  ),
  _type('atGlassSquare', 'Square glass ashtray', _glassSquare, null),
  _type('atBubble', 'Bubble glass ashtray', _bubble, null),
  _type('atCeramic', 'Glazed ashtray', _ceramic, 'combed glaze'),
  _type('atCeramicUsed', 'Used glazed ashtray', _ceramicUsed, 'combed glaze'),
  _type('atOval', 'Oval ceramic ashtray', _oval, 'speckled glaze'),
  _type('atTin', 'Tin ashtray', _tin, null),
  _type('atArcade', 'Arcade ashtray', _arcade, 'KOMETRA print'),
  _type(
    'atArcadeStack',
    'Arcade ashtrays, stacked',
    _arcadeStack,
    'KOMETRA print',
  ),
  _type('atArcadeUsed', 'Used arcade ashtray', _arcadeUsed, 'KOMETRA print'),
  _type('atConsole', 'Old console ashtray', _console, 'white tips'),
];

const _melTex = {'at_mel', 'at_melA', 'at_melB'};

/// The ashtrays' colour slots: glass (`accent`), glazes, melamine and
/// the console's plastic (`body`, their pictures), steel (`metal`), the
/// console's handle (`trim`).
final ashtraySlots = <String, List<ColourSlot>>{
  for (final t in ashtrayObjects)
    t.id: switch (t.id) {
      'atGlassRound' || 'atGlassRoundUsed' => const [
        ColourSlot('accent', [_clearGlass]),
      ],
      'atGlassSquare' => const [
        ColourSlot('accent', [_greenGlass]),
      ],
      'atBubble' => const [
        ColourSlot('accent', [_amberGlass]),
      ],
      'atCeramic' || 'atCeramicUsed' => const [
        ColourSlot('body', [_pic], textures: {'at_glazeA', 'at_glazeB'}),
      ],
      'atOval' => const [
        ColourSlot('body', [_pic], textures: {'at_ovalA', 'at_ovalB'}),
      ],
      'atTin' => const [
        ColourSlot('metal', [_steel]),
      ],
      'atConsole' => const [
        ColourSlot('body', [_pic], textures: {'at_conSide', 'at_conTop'}),
        ColourSlot('trim', [_handleC]),
      ],
      _ => const [
        ColourSlot('body', [_pic], textures: _melTex),
      ],
    },
};

const _roundWays = [
  RoomColourway('cobalt', 'Cobalt glass', colours: {'accent': 0xFF4A7CF4}),
  RoomColourway('rose', 'Rose glass', colours: {'accent': 0xFFF488B4}),
  RoomColourway('uranium', 'Vaseline yellow', colours: {'accent': 0xFFC8F048}),
  RoomColourway(
    'smoke',
    'Smoked glass',
    colours: {'accent': 0xFF8C8A94},
    muted: true,
  ),
];

const _squareWays = [
  RoomColourway('amber', 'Amber glass', colours: {'accent': 0xFFF0A23A}),
  RoomColourway('ruby', 'Ruby glass', colours: {'accent': 0xFFE8384C}),
  RoomColourway('aqua', 'Aqua glass', colours: {'accent': 0xFF48DCD4}),
  RoomColourway('violet', 'Violet glass', colours: {'accent': 0xFFA868F0}),
];

const _bubbleWays = [
  RoomColourway('avocado', 'Avocado glass', colours: {'accent': 0xFF9ACC48}),
  RoomColourway('cobalt', 'Cobalt glass', colours: {'accent': 0xFF4A7CF4}),
  RoomColourway('amethyst', 'Amethyst glass', colours: {'accent': 0xFFC078EC}),
  RoomColourway(
    'tangerine',
    'Tangerine glass',
    colours: {'accent': 0xFFFF7A2A},
  ),
];

const _glazeWays = [
  RoomColourway('turquoise', 'Turquoise drip', colours: {'body': 0xFF30B8B0}),
  RoomColourway('persimmon', 'Persimmon drip', colours: {'body': 0xFFE85A2A}),
  RoomColourway('lilac', 'Lilac drip', colours: {'body': 0xFFB49AEC}),
  RoomColourway(
    'oatmeal',
    'Oatmeal drip',
    colours: {'body': 0xFFD8CCB0},
    muted: true,
  ),
];

const _ovalWays = [
  RoomColourway('harvest', 'Harvest orange', colours: {'body': 0xFFE8782A}),
  RoomColourway('sky', 'Sky blue', colours: {'body': 0xFF5AACE8}),
  RoomColourway('mustard', 'Mustard', colours: {'body': 0xFFE0B030}),
  RoomColourway(
    'chocolate',
    'Chocolate',
    colours: {'body': 0xFF6E4C36},
    muted: true,
  ),
];

const _tinWays = [
  RoomColourway('red', 'Red enamel', colours: {'metal': 0xFFD03038}),
  RoomColourway('gold', 'Gold', colours: {'metal': 0xFFE0B848}),
  RoomColourway('teal', 'Teal enamel', colours: {'metal': 0xFF20A4A0}),
  RoomColourway(
    'black',
    'Black enamel',
    colours: {'metal': 0xFF34343A},
    muted: true,
  ),
];

const _arcadeWays = [
  RoomColourway('blue', 'Blue', colours: {'body': 0xFF2A4CD8}),
  RoomColourway('lime', 'Lime', colours: {'body': 0xFF48C83A}),
  RoomColourway('purple', 'Purple', colours: {'body': 0xFF7A34C0}),
  RoomColourway('black', 'Black', colours: {'body': 0xFF26262C}, muted: true),
];

const _consoleWays = [
  RoomColourway(
    'grape',
    'Grape, black handle',
    colours: {'body': 0xFF6A3AB8, 'trim': 0xFF1E1C24},
  ),
  RoomColourway(
    'orange',
    'Orange, grey handle',
    colours: {'body': 0xFFE0702A, 'trim': 0xFF5A5A62},
  ),
  RoomColourway(
    'seafoam',
    'Seafoam, purple handle',
    colours: {'body': 0xFF40B0A0, 'trim': 0xFF4A2A80},
  ),
  RoomColourway(
    'platinum',
    'Platinum, black handle',
    colours: {'body': 0xFFB8B8C2, 'trim': 0xFF26262C},
    muted: true,
  ),
];

/// The ashtrays' colourways (after their own look).
final ashtrayColourways = <String, List<RoomColourway>>{
  for (final t in ashtrayObjects)
    t.id: switch (t.id) {
      'atGlassRound' || 'atGlassRoundUsed' => _roundWays,
      'atGlassSquare' => _squareWays,
      'atBubble' => _bubbleWays,
      'atCeramic' || 'atCeramicUsed' => _glazeWays,
      'atOval' => _ovalWays,
      'atTin' => _tinWays,
      'atConsole' => _consoleWays,
      _ => _arcadeWays,
    },
};
