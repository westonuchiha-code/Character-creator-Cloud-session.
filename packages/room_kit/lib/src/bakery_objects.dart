/// A bakery's breads, pastries, cakes and display things as small
/// decor, from the owner's bakery photos: one plain model per type
/// ([bakeryObjects]), for shelves, baskets and trays. Their only option
/// is their colourway where a bakery makes the same thing in flavours
/// (the melon pan's crust, a filling, the crepe cake, the sando's fruit,
/// the price card), [bakerySlots] and [bakeryColourways]
/// (colourways.dart reads them); the rest keep their own baked colours.
///
/// Breads and buns: curry bread, a sausage danish with cheese, a
/// cheese-topped bun, an anpan opened on its filling, a cream pan cut in
/// half, a melon pan, a sesame brioche bun, a sugar-dusted roll, a
/// floured bun toasted in the middle, a butter roll, a raisin scone, a
/// croissant, a twin croissant and a sugared twist. Pastries and cakes:
/// a custard danish, a kouign-amann, a pound cake, a glazed citrus loaf
/// with a dried orange slice, a crepe cake slice, a fruit sando and a
/// bun split for red bean and a slab of butter. To show them: a wicker
/// basket with a paper liner, a white tray with a striped liner, a wire
/// cooling rack and a blank price card on a stand.
///
/// True sizes; each stands on y = 0 with its bottom left out, pieces on
/// pieces touch and never cut into each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop;
import 'bake_geo.dart';
import 'catalogue.dart';
import 'colourways.dart';

// ---------------------------------------------------------------- colours

const _crust = 0xFFC07838, _gloss = 0xFFA85A26;
const _paleBread = 0xFFECCC92, _crumbC = 0xFFF2E4C6, _whiteBread = 0xFFF4EAD4;
const _pastry = 0xFFC8782E, _fried = 0xFFB86A2C;
const _creamC = 0xFFF8F2E4, _custard = 0xFFF0C040, _redBean = 0xFF5A2A2A;
const _butter = 0xFFF4E4A0, _cheese = 0xFFF0B030, _sausage = 0xFFB0503A;
const _sugarC = 0xFFF6F2EC, _sesameC = 0xFFEEDCA8, _raisin = 0xFF4A2430;
const _melonC = 0xFFEAB85A, _caramel = 0xFF8A4A1E, _cake = 0xFFC8883C;
const _cakeTop = 0xFFA0602C, _glaze = 0xFFF4F0E8, _orange = 0xFFF09030;
const _crepe = 0xFFE8C070, _fruit = 0xFFF49030;
const _wickerC = 0xFFB07838, _paperC = 0xFFF0E6D4, _trayC = 0xFFF4F2EE;
const _stripe = 0xFF5A6270, _metalC = 0xFFC8CCD0, _card = 0xFFF6F4EE;
const _stand = 0xFF2E2E32, _briocheC = 0xFFB8682C, _flour = 0xFFF2E6C8;

// ---------------------------------------------------------------- helpers

/// Rings of a dome: an ellipse [rx] × [rz] scaled by each (scale, y) of
/// [prof], [seg] points round, each point nudged out by up to [lump] (and
/// up by a third of it) its own way; the first ring stays on the floor.
List<List<Vector3>> _dome(
  double rx,
  double rz,
  List<(double, double)> prof, {
  int seg = 24,
  double lump = 0,
  int seed = 0,
  double p = 2,
}) => [
  for (final (j, (s, y)) in prof.indexed)
    [
      for (var i = 0; i < seg; i++)
        () {
          final t = 2 * math.pi * i / seg;
          final c = math.cos(t), sn = math.sin(t);
          // (A superellipse: p = 2 round, higher squarer.)
          final ex = c.sign * math.pow(c.abs(), 2 / p);
          final ez = sn.sign * math.pow(sn.abs(), 2 / p);
          final d = j == 0 || s == 0 ? 0.0 : (bkRand(i, j, seed) - 0.5) * lump;
          final dy = j == 0 ? 0.0 : (bkRand(i, j, seed + 1) - 0.5) * lump / 3;
          return Vector3(ex * (rx * s + d), y + dy, ez * (rz * s + d));
        }(),
    ],
];

/// The bounds of [ring] seen from above, for a picture once over it.
(double, double, double, double) _fit(List<Vector3> ring) =>
    bkBounds([for (final v in ring) (v.x, v.z)]);

/// Tiled from above: [rep] metres a repeat.
(double, double, double, double) _tile(double rep) => (0, 0, rep, rep);

/// A sweep: [secs] (across, up) cross-sections (the same count each,
/// round in one turning) along the floor [path], faces facing out, its
/// ends capped flat ([caps]). Pictures: v along the path, u round it,
/// [rep] metres a repeat.
void _sweep(
  BkParts out,
  List<Vector3> path,
  List<List<AgP>> secs, {
  String key = 'body',
  BkPick? pick,
  double rep = 0.03,
  bool caps = true,
}) {
  final n = path.length, m = secs.first.length;
  final rings = <List<Vector3>>[], ts = <Vector3>[];
  for (var i = 0; i < n; i++) {
    final t = i == 0
        ? path[1] - path[0]
        : i == n - 1
        ? path[n - 1] - path[n - 2]
        : path[i + 1] - path[i - 1];
    t.y = 0;
    t.normalize();
    ts.add(t);
    final s = Vector3(t.z, 0, -t.x);
    rings.add([
      for (final (a, u) in secs[i]) path[i] + s * a + Vector3(0, u, 0),
    ]);
  }
  // Which way is out: the top-most face of the middle faces up.
  final i0 = (n - 1) ~/ 2;
  var top = 0;
  for (var k = 1; k < m; k++) {
    final mid = secs[i0][k].$2 + secs[i0][(k + 1) % m].$2;
    final best = secs[i0][top].$2 + secs[i0][(top + 1) % m].$2;
    if (mid > best) top = k;
  }
  Vector3 diag(int i, int k) {
    final a = rings[i][k], b = rings[i][(k + 1) % m];
    final c = rings[i + 1][(k + 1) % m], d = rings[i + 1][k];
    return (d - b).cross(c - a);
  }

  final sign = diag(i0, top).y >= 0 ? 1.0 : -1.0;
  String to(Vector3 mid, Vector3 nrm) => pick == null ? key : pick(mid, nrm);
  var along = 0.0;
  for (var i = 0; i + 1 < n; i++) {
    final l = (path[i + 1] - path[i]).length;
    var r0 = 0.0, r1 = 0.0;
    for (var k = 0; k < m; k++) {
      final a = rings[i][k], b = rings[i][(k + 1) % m];
      final c = rings[i + 1][(k + 1) % m], d = rings[i + 1][k];
      final la = (b - a).length, ld = (c - d).length;
      final nrm = diag(i, k) * sign;
      out
          .of(to((a + b + c + d) * 0.25, nrm))
          .quad(
            a,
            b,
            c,
            d,
            (r0 / rep, along / rep),
            ((r0 + la) / rep, along / rep),
            ((r1 + ld) / rep, (along + l) / rep),
            (r1 / rep, (along + l) / rep),
            nrm,
          );
      r0 += la;
      r1 += ld;
    }
    along += l;
  }
  if (!caps) return;
  for (final (i, dir) in [(0, -1.0), (n - 1, 1.0)]) {
    final sec = bkCcw(secs[i]);
    final s = Vector3(ts[i].z, 0, -ts[i].x);
    Vector3 at(AgP q) => path[i] + s * q.$1 + Vector3(0, q.$2, 0);
    final o = ts[i] * dir;
    for (final (ia, ib, ic) in bkTriangulate(sec)) {
      final a = at(sec[ia]), b = at(sec[ib]), c = at(sec[ic]);
      out.of(to((a + b + c) / 3, o)).tri(
        a,
        b,
        c,
        (sec[ia].$1 / rep, sec[ia].$2 / rep),
        (sec[ib].$1 / rep, sec[ib].$2 / rep),
        (sec[ic].$1 / rep, sec[ic].$2 / rep),
        o,
      );
    }
  }
}

/// A lobed roll (a croissant, a butter roll): [len] tip to tip, [width]
/// and [height] at its middle, its tips bent [bend] toward +z, [lobes]
/// rolls with creases between, flat underneath.
void _crescent(
  BkParts out, {
  required double len,
  required double width,
  required double height,
  double bend = 0,
  int lobes = 5,
  double lobeDepth = 0.16,
  double tip = 0.14,
  String key = 'pastry',
  BkPick? pick,
  Matrix4? m,
  double rep = 0.03,
}) {
  final n = lobes * 4 + 1;
  final path = <Vector3>[], secs = <List<AgP>>[];
  for (var i = 0; i < n; i++) {
    final t = i / (n - 1);
    final x = (t - 0.5) * len;
    final q = 2 * x / len;
    path.add(Vector3(x, 0, bend * (1 - q * q) - bend / 2));
    final env = tip + (1 - tip) * math.pow(math.sin(math.pi * t), 0.7);
    final mod =
        1 -
        lobeDepth +
        lobeDepth * math.pow(math.sin(math.pi * lobes * t).abs(), 0.5);
    final w = width / 2 * env * mod, h = height * env * mod;
    secs.add([
      for (var j = 0; j <= 8; j++)
        (w * math.cos(math.pi * j / 8), h * math.sin(math.pi * j / 8)),
    ]);
  }
  final p = BkParts();
  _sweep(p, path, secs, key: key, pick: pick, rep: rep);
  out.addAll(p, m);
}

/// [count] bumps (chips, raisins) [r] across and [h] tall standing on
/// [surface] within [within] of the middle, well apart; [sides] round.
void _bumps(
  BkParts out,
  AgGeo surface,
  int count,
  double within,
  double r,
  double h,
  int seed,
  String key, {
  int sides = 6,
  double rx = 1,
  double rz = 1,
}) {
  final spots = <(double, double, double)>[];
  for (var i = 0; spots.length < count && i < 800; i++) {
    final a = bkRand(i, 0, seed) * 2 * math.pi;
    final d = math.sqrt(bkRand(i, 1, seed)) * within;
    final x = d * math.cos(a) * rx, z = d * math.sin(a) * rz;
    final s = 0.8 + bkRand(i, 2, seed) * 0.4;
    if (spots.any((o) {
      final e = math.sqrt((o.$1 - x) * (o.$1 - x) + (o.$2 - z) * (o.$2 - z));
      return e < r * (o.$3 + s) + 0.0015;
    })) {
      continue;
    }
    spots.add((x, z, s));
  }
  for (final (i, (x, z, s)) in spots.indexed) {
    final a0 = bkRand(i, 3, seed) * 2;
    // (Lumpy outlines: each point its own way.)
    double rr(double t) => r * (0.8 + 0.4 * bkRand((t * 10).round(), i, seed));
    final base = [
      for (final (px, pz) in bkScaled(
        bkRing(sides, rr, a0: a0),
        s,
        dx: x,
        dz: z,
      ))
        Vector3(px, bkHeightAt(surface, px, pz) + 0.0002, pz),
    ];
    final y0 = base.fold(0.0, (m, v) => math.max(m, v.y));
    List<Vector3> c(double k, double up) => [
      for (final (px, pz) in bkScaled(
        bkRing(sides, (t) => rr(t) * k, a0: a0),
        s,
        dx: x,
        dz: z,
      ))
        Vector3(px, y0 + up * s, pz),
    ];
    bkLoft3(
      out,
      [base, c(0.9, h * 0.45), c(0.5, h * 0.85), c(0, h)],
      key: key,
      rep: 0.012,
    );
  }
}

/// Faces by slope: those facing up more than [up] go to [top], the
/// rest to [side].
BkPick _slope(String top, String side, [double up = 0.55]) =>
    (mid, n) => n.y / n.length > up ? top : side;

// ----------------------------------------------------------- breads, buns

/// Curry bread: an oval 120 × 80 mm, 46 mm high, fried in panko crumbs
/// all over (a lumpy crust).
void _curryBread(ShapeKit k) {
  final rings = _dome(
    0.06,
    0.04,
    const [
      (1.0, 0.0),
      (1.03, 0.008),
      (1.0, 0.02),
      (0.9, 0.032),
      (0.7, 0.041),
      (0.4, 0.046),
    ],
    lump: 0.003,
    seed: 401,
  );
  final p = BkParts();
  bkLoft3(p, rings, key: 'panko', fit: _tile(0.03), rep: 0.03);
  bkAdd(k, p, {'panko': (_fried, 'bk_panko')}, Matrix4.rotationY(0.3));
}

/// A sausage danish: a laminated pastry boat 130 × 64 mm, a sausage
/// (100 mm, 22 across) lying on it and melted cheese over the sausage.
void _sausageDanish(ShapeKit k) {
  const base = 0.018;
  final rings = _dome(
    0.065,
    0.032,
    const [(1.0, 0.0), (1.02, 0.006), (0.95, 0.014), (0.82, base)],
    lump: 0.002,
    seed: 411,
    seg: 28,
  );
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 3), key: 'pastry', top: false);
  bkLoft3(p, rings.sublist(2), key: 'pastryTop', fit: _fit(rings.first));
  // The sausage: rounded ends, its bottom on the pastry's flat top.
  const r = 0.011, half = 0.05;
  final path = <Vector3>[], secs = <List<AgP>>[];
  for (var i = 0; i <= 10; i++) {
    final x = -half + 2 * half * i / 10;
    final e = math.pow(1 - math.pow((x / half).abs(), 6), 0.25).toDouble();
    final ri = r * math.max(e, 0.35);
    path.add(Vector3(x, 0, 0));
    secs.add([
      for (var j = 0; j < 10; j++)
        (
          ri * math.cos(2 * math.pi * j / 10 - math.pi / 2),
          base + ri + ri * math.sin(2 * math.pi * j / 10 - math.pi / 2),
        ),
    ]);
  }
  _sweep(p, path, secs, key: 'sausage', rep: 0.02);
  // The cheese: a thick strip draped over the sausage's top, clear of it.
  final cp = <Vector3>[], cs = <List<AgP>>[];
  for (var i = 0; i <= 6; i++) {
    final x = -0.034 + 0.068 * i / 6;
    cp.add(Vector3(x, 0, 0));
    final wob = 0.0008 * math.sin(i * 1.7);
    cs.add([
      for (var j = 0; j <= 6; j++)
        () {
          final a = math.pi * (0.15 + 0.7 * j / 6);
          final o = r + 0.0018 + wob;
          return (o * math.cos(a), base + r + o * math.sin(a));
        }(),
      for (var j = 6; j >= 0; j--)
        () {
          final a = math.pi * (0.15 + 0.7 * j / 6);
          const o = r + 0.0004;
          return (o * math.cos(a), base + r + o * math.sin(a));
        }(),
    ]);
  }
  _sweep(p, cp, cs, key: 'cheese', rep: 0.02);
  bkAdd(k, p, {
    'pastry': (_pastry, 'bk_flaky'),
    'pastryTop': (_pastry, 'bk_crustTop'),
    'sausage': (_sausage, 'bk_sausage'),
    'cheese': (_cheese, 'bk_cheese'),
  }, Matrix4.rotationY(-0.35));
}

/// A cheese bun: a round bun 96 mm across and 44 high, its top covered
/// in baked egg and cheese (yellow, browned in spots), its edge uneven.
void _cheeseBun(ShapeKit k) {
  final rings = _dome(
    0.048,
    0.048,
    const [
      (1.0, 0.0),
      (1.03, 0.01),
      (1.0, 0.022),
      (0.9, 0.032),
      (0.74, 0.039),
      (0.5, 0.042),
      (0.25, 0.0435),
    ],
    lump: 0.003,
    seed: 421,
  );
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 5), key: 'crust', top: false);
  bkLoft3(p, rings.sublist(4), key: 'cheese', fit: _fit(rings[4]));
  bkAdd(k, p, {
    'crust': (_crust, 'bk_crust'),
    'cheese': (_cheese, 'bk_cheese'),
  });
}

/// An anpan opened on top: a glossy round bun 92 mm across and 40 high,
/// a hole in its crown (crumb walls) showing the filling.
void _anpan(ShapeKit k) {
  final rings = _dome(0.045, 0.045, const [
    (1.0, 0.0),
    (1.03, 0.01),
    (1.0, 0.022),
    (0.85, 0.032),
    (0.6, 0.038),
    (0.44, 0.039),
    (0.38, 0.0345),
  ], seed: 431);
  // (The opening torn unevenly.)
  for (final j in [5, 6]) {
    for (final (i, v) in rings[j].indexed) {
      final f = 0.8 + 0.4 * bkRand(i, 0, 433) + 0.15 * math.sin(i * 0.7);
      v
        ..x *= f
        ..z *= f;
    }
  }
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 3), key: 'crust', top: false);
  bkLoft3(
    p,
    rings.sublist(2, 6),
    key: 'top',
    top: false,
    planarFrom: 0,
    fit: _fit(rings.first),
  );
  bkLoft3(p, rings.sublist(5, 7), key: 'crumb', top: false, rep: 0.02);
  bkLoft3(p, [rings[6]], key: 'filling', fit: _tile(0.02));
  bkAdd(k, p, {
    'crust': (_gloss, 'bk_crust'),
    'top': (_gloss, 'bk_crustTop'),
    'crumb': (_crumbC, 'bk_crumb'),
    'filling': (_redBean, 'bk_cream'),
  });
}

/// A cream pan cut in half: a round bun 110 mm across and 52 high, cut
/// down its middle (the cut faces +z), a thick pocket of cream inside a
/// rim of crumb, its top dusted with sugar.
void _creamPan(ShapeKit k) {
  const r = 0.055;
  const prof = [
    (1.0, 0.0),
    (1.02, 0.012),
    (0.95, 0.028),
    (0.8, 0.04),
    (0.55, 0.048),
    (0.25, 0.052),
  ];
  const seg = 12;
  // Half rings: from +x round the back (-z) to -x.
  final rings = [
    for (final (s, y) in prof)
      [
        for (var i = 0; i <= seg; i++)
          () {
            final t = math.pi + math.pi * i / seg;
            return Vector3(
              r * s * math.cos(-t + 2 * math.pi),
              y,
              r * s * math.sin(t),
            );
          }(),
      ],
  ];
  final p = BkParts();
  for (var j = 0; j + 1 < rings.length; j++) {
    var s0 = 0.0;
    for (var i = 0; i < seg; i++) {
      final a = rings[j][i], b = rings[j][i + 1];
      final c = rings[j + 1][i + 1], d = rings[j + 1][i];
      final mid = (a + b + c + d) * 0.25;
      final out = Vector3(mid.x, 0, mid.z)..normalize();
      out.y = j >= 3 ? 1.2 : 0.2;
      final l = (b - a).length;
      p
          .of(j >= 3 ? 'dust' : 'crust')
          .quad(
            a,
            b,
            c,
            d,
            (s0 / 0.03, -a.y / 0.03),
            ((s0 + l) / 0.03, -a.y / 0.03),
            ((s0 + l) / 0.03, -c.y / 0.03),
            (s0 / 0.03, -d.y / 0.03),
            out,
          );
      s0 += l;
    }
  }
  // The top: a half disc.
  bkLoft3(p, [rings.last], key: 'dust', fit: _tile(0.02));
  // The cut face (z = 0): crumb round the outside, cream within.
  final outer = <AgP>[
    for (final (s, y) in prof) (r * s, y),
    for (final (s, y) in prof.reversed) (-r * s, y),
  ];
  final inner = [for (final (x, y) in outer) (x * 0.66, 0.008 + y * 0.64)];
  final face = Vector3(0, 0, 1);
  Vector3 v(AgP q) => Vector3(q.$1, q.$2, 0);
  AgP uv(AgP q) => (q.$1 / 0.02, -q.$2 / 0.02);
  final n = outer.length;
  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    p
        .of('crumb')
        .quad(
          v(outer[i]),
          v(outer[j]),
          v(inner[j]),
          v(inner[i]),
          uv(outer[i]),
          uv(outer[j]),
          uv(inner[j]),
          uv(inner[i]),
          face,
        );
  }
  final ccw = bkCcw(inner);
  for (final (a, b, c) in bkTriangulate(ccw)) {
    p
        .of('cream')
        .tri(
          v(ccw[a]),
          v(ccw[b]),
          v(ccw[c]),
          uv(ccw[a]),
          uv(ccw[b]),
          uv(ccw[c]),
          face,
        );
  }
  bkAdd(k, p, {
    'crust': (_crust, 'bk_crust'),
    'dust': (_sugarC, 'bk_sugar'),
    'crumb': (_crumbC, 'bk_crumb'),
    'cream': (_creamC, 'bk_cream'),
  }, Matrix4.translation(Vector3(0, 0, 0.026)));
}

/// A melon pan: a soft bun 100 mm across and 43 high under a sugared
/// cookie crust scored in diamonds, the crust's edge a little proud.
void _melonPan(ShapeKit k) {
  final rings = _dome(
    0.05,
    0.05,
    const [
      (1.0, 0.0),
      (1.02, 0.008),
      (0.97, 0.015),
      (1.0, 0.019),
      (0.92, 0.03),
      (0.76, 0.037),
      (0.5, 0.041),
      (0.25, 0.043),
    ],
    lump: 0.0015,
    seed: 441,
  );
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 3), key: 'bread', top: false);
  bkLoft3(
    p,
    rings.sublist(2),
    key: 'melon',
    planarFrom: 0,
    fit: _fit(rings[3]),
  );
  bkAdd(k, p, {
    'bread': (_paleBread, 'bk_crust'),
    'melon': (_melonC, 'bk_melon'),
  });
}

/// A brioche bun: tall and glossy dark, 82 mm across and 50 high, a
/// patch of sesame on its crown.
void _brioche(ShapeKit k) {
  final rings = _dome(0.04, 0.04, const [
    (1.0, 0.0),
    (1.04, 0.01),
    (1.02, 0.022),
    (0.9, 0.034),
    (0.7, 0.043),
    (0.42, 0.048),
    (0.36, 0.0485),
  ], seed: 451);
  // (The sesame patch's edge uneven.)
  for (final (i, v) in rings[6].indexed) {
    final f = 0.85 + 0.3 * bkRand(i, 0, 453);
    v
      ..x *= f
      ..z *= f;
  }
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 3), key: 'crust', top: false);
  bkLoft3(
    p,
    rings.sublist(2, 7),
    key: 'top',
    top: false,
    planarFrom: 0,
    fit: _fit(rings.first),
  );
  bkLoft3(p, [rings[6]], key: 'sesame', fit: _tile(0.012));
  bkAdd(k, p, {
    'crust': (_briocheC, 'bk_crust'),
    'top': (_briocheC, 'bk_crustTop'),
    'sesame': (_sesameC, 'bk_sesame'),
  });
}

/// A sugar-dusted soft roll: an oval 140 × 70 mm, 48 high, powdered
/// sugar over its top, the crust showing below.
void _sugarRoll(ShapeKit k) {
  final rings = _dome(
    0.07,
    0.035,
    const [
      (1.0, 0.0),
      (1.03, 0.01),
      (1.0, 0.022),
      (0.88, 0.034),
      (0.65, 0.043),
      (0.35, 0.047),
    ],
    lump: 0.002,
    seed: 461,
    seg: 28,
  );
  final p = BkParts();
  bkLoft3(
    p,
    rings,
    pick: _slope('dust', 'crust', 0.86),
    fit: _tile(0.02),
    rep: 0.03,
  );
  bkAdd(k, p, {
    'crust': (_crust, 'bk_crust'),
    'dust': (_sugarC, 'bk_sugar'),
  }, Matrix4.rotationY(0.4));
}

/// A floured bun: round and flat, 96 mm across and 36 high, white with
/// flour, toasted brown in an uneven patch in the middle.
void _flourBun(ShapeKit k) {
  final rings = _dome(0.048, 0.048, const [
    (1.0, 0.0),
    (1.02, 0.008),
    (0.98, 0.02),
    (0.88, 0.029),
    (0.7, 0.033),
    (0.45, 0.035),
    (0.3, 0.0356),
  ], seed: 471);
  for (final (i, v) in rings[6].indexed) {
    final f = 0.55 + 0.8 * bkRand(i, 0, 473);
    v
      ..x *= f
      ..z *= f;
  }
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 2), key: 'crust', top: false);
  bkLoft3(
    p,
    rings.sublist(1, 7),
    key: 'flour',
    top: false,
    fit: _tile(0.02),
    planarFrom: 0,
  );
  bkLoft3(p, [rings[6]], key: 'toast', fit: _fit(rings[6]));
  bkAdd(k, p, {
    'crust': (_crust, 'bk_crust'),
    'flour': (_flour, 'bk_sugar'),
    'toast': (_gloss, 'bk_crustTop'),
  });
}

/// A butter roll: small and glossy, 95 mm long, rolled in four.
void _butterRoll(ShapeKit k) {
  final p = BkParts();
  _crescent(
    p,
    len: 0.095,
    width: 0.05,
    height: 0.038,
    bend: 0.008,
    lobes: 4,
    lobeDepth: 0.12,
    tip: 0.3,
    key: 'crust',
  );
  bkAdd(k, p, {'crust': (_gloss, 'bk_crust')}, Matrix4.rotationY(0.3));
}

/// A raisin scone: craggy and round, 80 mm across and 44 high (48 with its raisins), raisins
/// standing out of its crust.
void _scone(ShapeKit k) {
  final rings = _dome(
    0.04,
    0.04,
    const [
      (1.0, 0.0),
      (1.03, 0.012),
      (1.0, 0.025),
      (0.88, 0.035),
      (0.6, 0.041),
      (0.3, 0.043),
    ],
    lump: 0.007,
    seed: 481,
  );
  final p = BkParts();
  bkLoft3(p, rings, key: 'scone', fit: _tile(0.03), rep: 0.03);
  _bumps(p, p.of('scone'), 14, 0.028, 0.004, 0.0035, 483, 'raisin', sides: 5);
  bkAdd(k, p, {'scone': (_cake, 'bk_scone'), 'raisin': (_raisin, 'bk_cream')});
}

/// A croissant: 150 mm tip to tip, 72 wide and 52 high at its middle,
/// rolled in seven, its tips curled forward.
void _croissant(ShapeKit k) {
  final p = BkParts();
  _crescent(p, len: 0.15, width: 0.072, height: 0.052, bend: 0.028, lobes: 7);
  bkAdd(k, p, {'pastry': (_pastry, 'bk_flaky')}, Matrix4.rotationY(-0.25));
}

/// A twin croissant: two laminated rolls bowed apart with a narrower one
/// between them, side by side (140 × 110 mm, 52 high), touching only.
void _twinCroissant(ShapeKit k) {
  final p = BkParts();
  for (final (z, w, h, bend, lobes) in [
    (-0.0385, 0.05, 0.05, -0.004, 6),
    (0.0, 0.026, 0.046, 0.0, 7),
    (0.0385, 0.05, 0.05, 0.004, 6),
  ]) {
    _crescent(
      p,
      len: 0.135,
      width: w,
      height: h,
      bend: bend,
      lobes: lobes,
      tip: 0.35,
      lobeDepth: 0.1,
      m: Matrix4.translation(Vector3(0, 0, z)),
    );
  }
  bkAdd(k, p, {'pastry': (_pastry, 'bk_flaky')}, Matrix4.rotationY(0.2));
}

/// A sugared twist: a soft roll twisted along its length, 170 mm long,
/// 50 wide and 40 high, ten twists, powdered sugar down its crown.
void _twist(ShapeKit k) {
  final p = BkParts();
  _crescent(
    p,
    len: 0.17,
    width: 0.05,
    height: 0.04,
    lobes: 10,
    lobeDepth: 0.12,
    tip: 0.45,
    // (Sugar down the crown's middle only.)
    pick: (mid, n) => mid.z.abs() < 0.009 && mid.y > 0.02 ? 'dust' : 'crust',
  );
  bkAdd(k, p, {
    'crust': (_crust, 'bk_crust'),
    'dust': (_sugarC, 'bk_sugar'),
  }, Matrix4.rotationY(-0.3));
}

// ---------------------------------------------------------- pastries, cakes

/// A custard danish: a round laminated pastry 90 mm across and 32
/// high, custard set in its middle.
void _custardDanish(ShapeKit k) {
  final rings = _dome(
    0.045,
    0.045,
    const [
      (1.0, 0.0),
      (1.04, 0.01),
      (1.0, 0.022),
      (0.85, 0.03),
      (0.62, 0.033),
      (0.52, 0.0275),
      (0.3, 0.03),
    ],
    lump: 0.002,
    seed: 491,
  );
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 6), key: 'pastry', top: false, rep: 0.03);
  bkLoft3(p, rings.sublist(5), key: 'custard', fit: _fit(rings[5]));
  bkAdd(k, p, {
    'pastry': (_pastry, 'bk_flaky'),
    'custard': (_custard, 'bk_cream'),
  });
}

/// A kouign-amann: tall and round, 92 mm across and 65 high, its sides
/// showing the layers, its top caramelised dark.
void _kouign(ShapeKit k) {
  final rings = _dome(
    0.045,
    0.045,
    const [
      (1.0, 0.0),
      (1.04, 0.012),
      (1.05, 0.03),
      (1.02, 0.048),
      (0.95, 0.058),
      (0.8, 0.063),
      (0.5, 0.065),
    ],
    lump: 0.002,
    seed: 501,
  );
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 4), key: 'side', top: false, rep: 0.03);
  bkLoft3(p, rings.sublist(3), key: 'top', planarFrom: 0, fit: _fit(rings[2]));
  bkAdd(k, p, {
    'side': (0xFFD89A50, 'bk_flaky'),
    'top': (_caramel, 'bk_crustTop'),
  });
}

/// A pound cake: a loaf 180 × 85 mm and 79 high, golden sides, its
/// domed top baked darker.
void _poundCake(ShapeKit k) {
  final rings = _dome(
    0.09,
    0.0425,
    const [
      (1.0, 0.0),
      (1.0, 0.06),
      (0.97, 0.068),
      (0.85, 0.075),
      (0.55, 0.079),
    ],
    p: 8,
    seg: 36,
    lump: 0.0015,
    seed: 511,
  );
  final p = BkParts();
  bkLoft3(p, rings.sublist(0, 2), key: 'side', top: false, rep: 0.04);
  bkLoft3(
    p,
    rings.sublist(1),
    key: 'top',
    planarFrom: 0,
    fit: _fit(rings.first),
  );
  bkAdd(k, p, {
    'side': (_cake, 'bk_crust'),
    'top': (_cakeTop, 'bk_crustTop'),
  }, Matrix4.rotationY(0.15));
}

/// A glazed citrus loaf: a little square loaf 82 mm across and 72
/// high, white glaze over its top and running down its sides in drips,
/// a dried orange slice on top.
void _citrusLoaf(ShapeKit k) {
  const h = 0.07;
  final prof = <(double, double)>[
    for (var j = 0; j <= 10; j++) (1.0, h * j / 10),
    (0.95, h + 0.002),
  ];
  final rings = _dome(0.041, 0.041, prof, p: 7, seg: 48, seed: 521);
  final p = BkParts();
  String pick(Vector3 mid, Vector3 n) {
    if (n.y / n.length > 0.5) return 'glaze';
    final col = ((math.atan2(mid.z, mid.x) + math.pi) / (2 * math.pi) * 48)
        .floor();
    final drip = 0.006 + bkRand(col, 0, 523) * bkRand(col, 1, 523) * 0.04;
    return mid.y > h - drip ? 'glaze' : 'cake';
  }

  bkLoft3(p, rings, pick: pick, fit: _tile(0.03), rep: 0.04);
  // The orange slice: 46 mm across, 3 thick, lying on the glaze.
  final slice = [
    for (final (s, y) in const [(1.0, 0.0), (1.0, 0.003)])
      [
        for (final (x, z) in bkRing(16, (_) => 0.023 * s))
          Vector3(x - 0.004, h + 0.002 + y, z + 0.003),
      ],
  ];
  final sp = BkParts();
  bkLoft3(sp, slice, key: 'orange', fit: _fit(slice.first));
  p.addAll(sp);
  bkAdd(k, p, {
    'cake': (_cake, 'bk_crust'),
    'glaze': (_glaze, 'bk_cream'),
    'orange': (_orange, 'bk_orange'),
  }, Matrix4.rotationY(0.3));
}

/// A crepe cake slice: a 40° wedge 110 mm long and 60 high, nineteen
/// crepes with cream between showing on its sides, a browned crepe on
/// top. The crepes' colour is its flavour (colourways).
void _crepeSlice(ShapeKit k) {
  const len = 0.11, half = 0.35, h = 0.06, arcSeg = 6;
  const crepeT = 0.002, creamT = 0.0012;
  // Bands from the floor up: crepe, cream, crepe ... crepe.
  final bands = <(double, double, String)>[];
  var y = 0.0;
  while (y + crepeT <= h + 1e-9) {
    bands.add((y, y + crepeT, 'crepe'));
    y += crepeT;
    if (y + creamT + crepeT > h + 1e-9) break;
    bands.add((y, y + creamT, 'cream'));
    y += creamT;
  }
  final top = bands.last.$2;
  final edge = <AgP>[
    for (var i = 0; i <= arcSeg; i++)
      () {
        final a = -half + 2 * half * i / arcSeg;
        return (len * math.sin(a), len * math.cos(a));
      }(),
  ];
  final p = BkParts();
  for (final (y0, y1, key) in bands) {
    final g = p.of(key);
    // The two cut sides (tip to the arc's ends) and the arc.
    for (final (ex, ez) in [edge.first, edge.last]) {
      final a = Vector3(0, y0, 0), b = Vector3(ex, y0, ez);
      final c = Vector3(ex, y1, ez), d = Vector3(0, y1, 0);
      final out = Vector3(ez, 0, -ex) * (ex < 0 ? -1 : 1);
      g.quad(
        a,
        b,
        c,
        d,
        (0, y0 / 0.02),
        (len / 0.02, y0 / 0.02),
        (len / 0.02, y1 / 0.02),
        (0, y1 / 0.02),
        out,
      );
    }
    for (var i = 0; i < arcSeg; i++) {
      final (ax, az) = edge[i];
      final (bx, bz) = edge[i + 1];
      final out = Vector3((ax + bx) / 2, 0, (az + bz) / 2);
      g.quad(
        Vector3(ax, y0, az),
        Vector3(bx, y0, bz),
        Vector3(bx, y1, bz),
        Vector3(ax, y1, az),
        (i * 0.6, y0 / 0.02),
        ((i + 1) * 0.6, y0 / 0.02),
        ((i + 1) * 0.6, y1 / 0.02),
        (i * 0.6, y1 / 0.02),
        out,
      );
    }
  }
  bkLoft(
    p,
    [
      ([(0.0, 0.0), ...edge.reversed], top),
    ],
    key: 'top',
    fit: _tile(0.03),
  );
  bkAdd(k, p, {
    'crepe': (_crepe, 'bk_cream'),
    'cream': (_creamC, 'bk_cream'),
    'top': (_crepe, 'bk_crepeTop'),
  }, Matrix4.translation(Vector3(0, 0, -len / 2)));
}

/// A fruit sando: half a sandwich of soft white bread (crusts off), 100
/// mm wide, 48 deep and 56 high, whipped cream between, its cut face (to
/// the front) showing three halves of fruit set in the cream.
void _fruitSando(ShapeKit k) {
  const hx = 0.05, hz = 0.024, b0 = 0.014, b1 = 0.042, h = 0.056;
  final p = BkParts();
  AgP uv(double u, double v) => (u / 0.03, -v / 0.03);
  // The back and the two ends: bread, cream, bread.
  for (final (ax, az, bx, bz, n) in [
    (hx, -hz, -hx, -hz, Vector3(0, 0, -1)),
    (-hx, -hz, -hx, hz, Vector3(-1, 0, 0)),
    (hx, hz, hx, -hz, Vector3(1, 0, 0)),
  ]) {
    final l = (bx - ax).abs() + (bz - az).abs();
    for (final (y0, y1, key) in [
      (0.0, b0, 'bread'),
      (b0, b1, 'cream'),
      (b1, h, 'bread'),
    ]) {
      p
          .of(key)
          .quad(
            Vector3(ax, y0, az),
            Vector3(bx, y0, bz),
            Vector3(bx, y1, bz),
            Vector3(ax, y1, az),
            uv(0, y0),
            uv(l, y0),
            uv(l, y1),
            uv(0, y1),
            n,
          );
    }
  }
  // The top.
  p
      .of('bread')
      .quad(
        Vector3(-hx, h, -hz),
        Vector3(hx, h, -hz),
        Vector3(hx, h, hz),
        Vector3(-hx, h, hz),
        uv(0, 0),
        uv(2 * hx, 0),
        uv(2 * hx, 2 * hz),
        uv(0, 2 * hz),
        Vector3(0, 1, 0),
      );
  // The cut face: its bread bands, then the cream round the fruit.
  final front = Vector3(0, 0, 1);
  for (final (y0, y1) in [(0.0, b0), (b1, h)]) {
    p
        .of('bread')
        .quad(
          Vector3(-hx, y0, hz),
          Vector3(hx, y0, hz),
          Vector3(hx, y1, hz),
          Vector3(-hx, y1, hz),
          uv(0, y0),
          uv(2 * hx, y0),
          uv(2 * hx, y1),
          uv(0, y1),
          front,
        );
  }
  const fr = 0.0125;
  const fruits = [-0.03, 0.0, 0.03];
  final cream = <AgP>[(-hx, b0)];
  for (final cx in fruits) {
    for (var i = 0; i <= 8; i++) {
      final a = math.pi - math.pi * i / 8;
      cream.add((cx + fr * math.cos(a), b0 + fr * math.sin(a)));
    }
  }
  cream.addAll([(hx, b0), (hx, b1), (-hx, b1)]);
  Vector3 v(AgP q) => Vector3(q.$1, q.$2, hz);
  final cc = bkCcw(cream);
  for (final (a, b, c) in bkTriangulate(cc)) {
    p
        .of('cream')
        .tri(
          v(cc[a]),
          v(cc[b]),
          v(cc[c]),
          uv(cc[a].$1, cc[a].$2),
          uv(cc[b].$1, cc[b].$2),
          uv(cc[c].$1, cc[c].$2),
          front,
        );
  }
  for (final cx in fruits) {
    for (var i = 0; i < 8; i++) {
      final a0 = math.pi * i / 8, a1 = math.pi * (i + 1) / 8;
      AgP fuv(double a, double r) =>
          (0.5 + r / fr * 0.5 * math.cos(a), 0.5 - r / fr * 0.5 * math.sin(a));
      p
          .of('fruit')
          .tri(
            v((cx, b0)),
            v((cx + fr * math.cos(a0), b0 + fr * math.sin(a0))),
            v((cx + fr * math.cos(a1), b0 + fr * math.sin(a1))),
            fuv(0, 0),
            fuv(a0, fr),
            fuv(a1, fr),
            front,
          );
    }
  }
  bkAdd(k, p, {
    'bread': (_whiteBread, 'bk_cream'),
    'cream': (_creamC, 'bk_cream'),
    'fruit': (_fruit, 'bk_orange'),
  });
}

/// A bun split for a filling: a glossy round bun 92 mm across and 67
/// high, cut across, a thick layer of red bean and a slab of butter
/// showing at the front between its halves.
void _butterBun(ShapeKit k) {
  const r = 0.046, y0 = 0.02, y1 = 0.034;
  final bottom = _dome(r, r, const [
    (1.0, 0.0),
    (1.03, 0.009),
    (1.0, y0),
  ], seed: 531);
  final p = BkParts();
  bkLoft3(p, bottom, key: 'crust', top: false);
  bkLoft3(p, [bottom.last], key: 'crumb', fit: _tile(0.03));
  // The filling: a ring 0.9 of the bun's, the butter's straight front
  // standing out of it.
  List<AgP> fill() => [
    for (final (x, z) in bkRing(28, (_) => r * 0.9))
      z > 0 && x.abs() < r * 0.42 ? (x, r * 0.96) : (x, z),
  ];
  bkLoft(
    p,
    [(fill(), y0), (fill(), y1)],
    top: false,
    pick: (mid, n) =>
        mid.z > r * 0.8 && mid.x.abs() < r * 0.42 ? 'butter' : 'filling',
    rep: 0.02,
  );
  final top = _dome(r, r, const [
    (1.0, y1),
    (1.03, y1 + 0.006),
    (1.0, y1 + 0.016),
    (0.85, y1 + 0.025),
    (0.6, y1 + 0.031),
    (0.3, y1 + 0.033),
  ], seed: 533);
  bkLoft3(p, top.sublist(0, 3), key: 'crust', top: false);
  bkLoft3(
    p,
    [top.first],
    key: 'crumb',
    top: false,
    bottom: true,
    fit: _tile(0.03),
  );
  bkLoft3(p, top.sublist(2), key: 'top', planarFrom: 0, fit: _fit(top.first));
  bkAdd(k, p, {
    'crust': (_gloss, 'bk_crust'),
    'top': (_gloss, 'bk_crustTop'),
    'crumb': (_crumbC, 'bk_crumb'),
    'filling': (_redBean, 'bk_cream'),
    'butter': (_butter, 'bk_cream'),
  });
}

// ------------------------------------------------------------- display

/// A wicker basket: 360 × 260 mm at its rim and 90 high, its walls
/// flared, a thick rim, a sheet of baking paper lining it and folded out
/// over the rim on every side.
void _basket(ShapeKit k) {
  const hx = 0.18, hz = 0.13, h = 0.08, floor = 0.012;
  List<Vector3> ring(double x, double z, double y) => [
    for (final v in _dome(x, z, [(1.0, 0.0)], p: 8, seg: 32).first)
      Vector3(v.x, y, v.z),
  ];
  final walls = [
    ring(hx - 0.02, hz - 0.02, 0),
    ring(hx, hz, h),
    ring(hx + 0.004, hz + 0.004, h + 0.002),
    ring(hx + 0.004, hz + 0.004, h + 0.01),
    ring(hx - 0.008, hz - 0.008, h + 0.01),
    ring(hx - 0.008, hz - 0.008, h),
    ring(hx - 0.028, hz - 0.028, floor),
  ];
  final p = BkParts();
  bkLoft3(p, walls, key: 'wicker', fit: _tile(0.04), rep: 0.04);
  // The liner: a sheet of baking paper laid in, 3 mm off the floor and
  // the inside, rising up the walls to a third of their height at the
  // middle of each side and up past the rim at the corners; its back
  // (2 mm off the wicker) seen where it stands above the rim.
  final unit = _dome(1, 1, [(1.0, 0.0)], p: 8, seg: 32).first;
  for (final (g, back) in [(0.003, false), (0.002, true)]) {
    final low = ring(hx - 0.028 - g, hz - 0.028 - g, floor + 0.002);
    final top = ring(hx - 0.008 - g, hz - 0.008 - g, h);
    final wall = [
      for (var i = 0; i < low.length; i++)
        () {
          // (1 at the corners, 0 at the middle of a side.)
          final c = (math.min(unit[i].x.abs(), unit[i].z.abs()) / 0.917).clamp(
            0.0,
            1.0,
          );
          final y =
              floor +
              (h - floor) * 0.3 +
              (h + 0.012 - floor) * 0.7 * math.pow(c, 2);
          // (Up the flared wall, then straight up above the rim.)
          final f = ((y - floor) / (h - floor)).clamp(0.0, 1.0);
          final w = low[i], v = top[i];
          return Vector3(w.x + (v.x - w.x) * f, y, w.z + (v.z - w.z) * f);
        }(),
    ];
    // (Down the inside faces in, up it faces the wicker.)
    bkLoft3(
      p,
      back ? [low, wall] : [wall, low],
      key: 'paper',
      top: !back,
      fit: _tile(0.05),
      rep: 0.05,
    );
  }
  bkAdd(k, p, {
    'wicker': (_wickerC, 'bk_wicker'),
    'paper': (_paperC, 'bk_paper'),
  });
}

/// A white serving tray: 340 × 250 mm, a 20 mm lip, a paper liner on
/// its floor with dark stripes near its two ends.
void _tray(ShapeKit k) {
  List<Vector3> ring(double x, double z, double y) => [
    for (final v in _dome(x, z, [(1.0, 0.0)], p: 10, seg: 32).first)
      Vector3(v.x, y, v.z),
  ];
  final p = BkParts();
  bkLoft3(
    p,
    [
      ring(0.165, 0.12, 0),
      ring(0.17, 0.125, 0.02),
      ring(0.163, 0.118, 0.02),
      ring(0.158, 0.113, 0.006),
    ],
    key: 'tray',
    fit: _tile(0.1),
    rep: 0.1,
  );
  // The liner: bands across, 2 mm over the floor.
  const lx = 0.15, lz = 0.105, y = 0.008;
  const bands = [
    (0.06, 'paper'),
    (0.08, 'stripe'),
    (0.02, 'paper'),
    (0.02, 'stripe'),
    (0.64, 'paper'),
    (0.02, 'stripe'),
    (0.02, 'paper'),
    (0.08, 'stripe'),
    (0.06, 'paper'),
  ];
  var x0 = -lx;
  for (final (f, key) in bands) {
    final x1 = x0 + 2 * lx * f;
    p
        .of(key)
        .quad(
          Vector3(x0, y, -lz),
          Vector3(x1, y, -lz),
          Vector3(x1, y, lz),
          Vector3(x0, y, lz),
          (x0 / 0.05, 0),
          (x1 / 0.05, 0),
          (x1 / 0.05, 2 * lz / 0.05),
          (x0 / 0.05, 2 * lz / 0.05),
          Vector3(0, 1, 0),
        );
    x0 = x1;
  }
  bkAdd(k, p, {
    'tray': (_trayC, 'bk_cream'),
    'paper': (_paperC, 'bk_paper'),
    'stripe': (_stripe, 'bk_paper'),
  });
}

/// A wire cooling rack: 400 × 300 mm, a frame of square rods on four
/// feet, 39 wires across it every 10 mm; 22.5 mm high.
void _rack(ShapeKit k) {
  final p = BkParts();
  const hx = 0.2, hz = 0.15, rod = 0.006, feet = 0.014, wire = 0.0025;
  Matrix4 at(double x, double y, double z) =>
      Matrix4.translation(Vector3(x, y, z));
  // The feet, then the frame on them: long rods front and back, short
  // ones between them at the ends.
  for (final x in [-hx + 0.01, hx - 0.01]) {
    for (final z in [-hz + rod / 2, hz - rod / 2]) {
      bkBlock(p, 0.008, feet, rod, key: 'metal', m: at(x, 0, z));
    }
  }
  for (final z in [-hz + rod / 2, hz - rod / 2]) {
    bkBlock(p, 2 * hx, rod, rod, key: 'metal', m: at(0, feet, z));
  }
  for (final x in [-hx + rod / 2, hx - rod / 2]) {
    bkBlock(p, rod, rod, 2 * hz - 2 * rod, key: 'metal', m: at(x, feet, 0));
  }
  // The wires, lying on the front and back rods.
  for (var i = 0; i < 39; i++) {
    final x = -0.19 + i * 0.01;
    bkBlock(p, wire, wire, 2 * hz, key: 'metal', m: at(x, feet + rod, 0));
  }
  bkAdd(k, p, {'metal': (_metalC, 'bk_metal')});
}

/// A price card on a stand: a blank card 70 × 50 mm leaning back a
/// little on a thin post in a small black base; 92 mm high.
void _priceTag(ShapeKit k) {
  final p = BkParts();
  bkBlock(p, 0.04, 0.008, 0.025, key: 'stand');
  bkBlock(
    p,
    0.003,
    0.04,
    0.003,
    key: 'stand',
    m: Matrix4.translation(Vector3(0, 0.008, 0)),
  );
  // The card: its lower back edge just in front of the post's top.
  const tilt = 0.2, cy = 0.043, cz = 0.0032;
  bkBlock(
    p,
    0.07,
    0.05,
    0.0012,
    key: 'card',
    rep: 0.07,
    m:
        Matrix4.translation(Vector3(0, cy, cz + 0.0006)) *
        Matrix4.rotationX(-tilt),
  );
  bkAdd(k, p, {'stand': (_stand, 'bk_metal'), 'card': (_card, 'bk_cream')});
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(String id, String label, void Function(ShapeKit k) f) =>
    RoomObjectType(id, label, 'Small things', 1, 1, agTop(f), f, small: true);

/// The bakery: breads and buns, pastries and cakes, then what shows
/// them.
final bakeryObjects = <RoomObjectType>[
  _type('bkCurryBread', 'Curry bread', _curryBread),
  _type('bkSausageDanish', 'Sausage danish', _sausageDanish),
  _type('bkCheeseBun', 'Cheese bun', _cheeseBun),
  _type('bkAnpan', 'Anpan, opened', _anpan),
  _type('bkCreamPan', 'Cream pan, cut', _creamPan),
  _type('bkMelonPan', 'Melon pan', _melonPan),
  _type('bkBrioche', 'Sesame brioche bun', _brioche),
  _type('bkSugarRoll', 'Sugar-dusted roll', _sugarRoll),
  _type('bkFlourBun', 'Floured bun', _flourBun),
  _type('bkButterRoll', 'Butter roll', _butterRoll),
  _type('bkScone', 'Raisin scone', _scone),
  _type('bkCroissant', 'Croissant', _croissant),
  _type('bkTwinCroissant', 'Twin croissant', _twinCroissant),
  _type('bkTwist', 'Sugared twist', _twist),
  _type('bkCustardDanish', 'Custard danish', _custardDanish),
  _type('bkKouignAmann', 'Kouign-amann', _kouign),
  _type('bkPoundCake', 'Pound cake', _poundCake),
  _type('bkCitrusLoaf', 'Glazed citrus loaf', _citrusLoaf),
  _type('bkCrepeSlice', 'Crepe cake slice', _crepeSlice),
  _type('bkFruitSando', 'Fruit sando', _fruitSando),
  _type('bkButterBun', 'Red bean and butter bun', _butterBun),
  _type('bkBasket', 'Bread basket', _basket),
  _type('bkTray', 'Bakery tray', _tray),
  _type('bkRack', 'Cooling rack', _rack),
  _type('bkPriceTag', 'Price card on a stand', _priceTag),
];

/// The colour slots of the ones made in flavours; the rest keep their
/// baked colours (no slots).
final bakerySlots = <String, List<ColourSlot>>{
  for (final t in bakeryObjects) t.id: const [],
  'bkAnpan': const [
    ColourSlot('trim', [_redBean]),
  ],
  'bkCreamPan': const [
    ColourSlot('trim', [_creamC]),
  ],
  'bkMelonPan': const [
    ColourSlot('body', [_melonC]),
  ],
  'bkCrepeSlice': const [
    ColourSlot('body', [_crepe]),
  ],
  'bkFruitSando': const [
    ColourSlot('trim', [_fruit]),
  ],
  'bkButterBun': const [
    ColourSlot('trim', [_redBean]),
    ColourSlot('accent', [_butter]),
  ],
  'bkPriceTag': const [
    ColourSlot('body', [_card]),
  ],
};

/// Their colourways: flavours.
final bakeryColourways = <String, List<RoomColourway>>{
  for (final t in bakeryObjects) t.id: const [],
  'bkAnpan': const [
    RoomColourway('blueberry', 'Blueberry', colours: {'trim': 0xFF5A3A78}),
    RoomColourway('custard', 'Custard', colours: {'trim': _custard}),
    RoomColourway('matcha', 'Matcha cream', colours: {'trim': 0xFF8CB04A}),
  ],
  'bkCreamPan': const [
    RoomColourway('custard', 'Custard', colours: {'trim': _custard}),
    RoomColourway(
      'chocolate',
      'Chocolate cream',
      colours: {'trim': 0xFF6A4028},
    ),
    RoomColourway('matcha', 'Matcha cream', colours: {'trim': 0xFF9CB85A}),
  ],
  'bkMelonPan': const [
    RoomColourway('matcha', 'Matcha', colours: {'body': 0xFF9CB850}),
    RoomColourway('chocolate', 'Chocolate', colours: {'body': 0xFF6A4630}),
    RoomColourway('strawberry', 'Strawberry', colours: {'body': 0xFFF0A0A8}),
  ],
  'bkCrepeSlice': const [
    RoomColourway('chocolate', 'Chocolate', colours: {'body': 0xFF5A3424}),
    RoomColourway('matcha', 'Matcha', colours: {'body': 0xFF8CA848}),
    RoomColourway('mango', 'Mango', colours: {'body': 0xFFF4B830}),
    RoomColourway('ube', 'Ube', colours: {'body': 0xFF9A7AC0}),
  ],
  'bkFruitSando': const [
    RoomColourway('strawberry', 'Strawberry', colours: {'trim': 0xFFE83848}),
    RoomColourway('kiwi', 'Kiwi', colours: {'trim': 0xFF88B040}),
    RoomColourway('redBean', 'Red bean', colours: {'trim': _redBean}),
  ],
  'bkButterBun': const [
    RoomColourway(
      'pistachio',
      'Pistachio cream',
      colours: {'trim': 0xFF9CB860, 'accent': 0xFF9CB860},
    ),
    RoomColourway(
      'sweetPotato',
      'Purple sweet potato cream',
      colours: {'trim': 0xFFA078C0, 'accent': 0xFFA078C0},
    ),
    RoomColourway(
      'whipped',
      'Whipped cream',
      colours: {'trim': _creamC, 'accent': _creamC},
    ),
  ],
  'bkPriceTag': const [
    RoomColourway('kraft', 'Kraft', colours: {'body': 0xFFC8A070}),
    RoomColourway('black', 'Black', colours: {'body': 0xFF303034}),
    RoomColourway('pink', 'Pink', colours: {'body': 0xFFF4C8D0}),
  ],
};
