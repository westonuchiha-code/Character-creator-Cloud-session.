part of 'street_objects.dart';

// The forest set (master list step 10j8), group `Forest`: what a road
// through a cedar forest runs past. From the owner's trail and shrine
// photos as the Photo World repo keeps them (westonuchiha-code/Photo-game:
// src/models/trail40.js, "a stand of straight cedars and a giant cedar
// wrapped in a straw rope with zig-zag paper streamers", "a rope fence on
// wooden posts along the drop"; src/models/shrines.js, "low red wooden
// shelter with a plank roof on a concrete platform ... stone statues
// wearing flowered bibs, two little stone lanterns, offering cups"), in
// the suite's own look (nature_shapes.dart's faceted skins, the street
// set's blocks and photo tiles). No words anywhere.
//   ntfCedar       a tall straight cedar, 13 m: a bare red trunk, a
//                 narrow dark crown high up (a car passes under it)
//   ntfCedarStand  three cedars of different heights standing together,
//                 one object (a forest takes many trees; an area holds
//                 200 objects)
//   ntfCedarGiant  the great cedar, 18 m, its roots spreading, a straw
//                 rope round its trunk with paper streamers
//   ntfTreeThin    a slender leaning forest tree, 7.3 m, a light crown
//   ntfLog         a fallen log, 3.6 m, moss along its top (knocked aside
//                 by a hard hit)
//   ntfLogSeat     a log to sit on, 1.9 m, as high as a bench: two seats
//   ntfStump       a cut stump, its roots mossy
//   frRopeFence   two posts and two sagging ropes, 2 m: laid end to end
//                 along a drop (knocked down by a car)
//   frShrine      a wayside shrine: a red shelter with a plank roof on a
//                 concrete platform, three stone figures in bibs, two
//                 stone lanterns, offering cups
// The trees are one skin each from root to tip (nothing cuts through
// anything) and have the nature set's Photo look (state `alt`).

// ------------------------------------------------------------- helpers

/// Triangles [g] moved by [m] in painted nature texture [tex] (its Photo
/// look beside it, as the nature set's).
void _frNature(ShapeKit k, AgGeo g, Matrix4 m, int c, String tex) => k.mesh(
  g.build(m),
  c,
  tex: tex,
  alt: naturePhotoOf(tex),
  map: const TexMap.mesh(),
);

/// Part of a shell round the y axis through [profile] ((height, radius)
/// from the bottom up) from angle [a0] to [a1] in [n] steps, facing out:
/// a cloth on a round figure, moss along a log. Angle 0 is +x, 270° +z.
AgGeo _frShell(List<AgP> profile, double a0, double a1, int n) {
  final g = AgGeo();
  Vector3 p(AgP q, double t) =>
      Vector3(q.$2 * math.cos(t), q.$1, -q.$2 * math.sin(t));
  for (var i = 0; i + 1 < profile.length; i++) {
    for (var s = 0; s < n; s++) {
      final t0 = a0 + (a1 - a0) * s / n, t1 = a0 + (a1 - a0) * (s + 1) / n;
      final tm = (t0 + t1) / 2;
      g.quad(
        p(profile[i], t0),
        p(profile[i], t1),
        p(profile[i + 1], t1),
        p(profile[i + 1], t0),
        (t0, profile[i].$1 / 0.3),
        (t1, profile[i].$1 / 0.3),
        (t1, profile[i + 1].$1 / 0.3),
        (t0, profile[i + 1].$1 / 0.3),
        Vector3(math.cos(tm), 0.2, -math.sin(tm)),
      );
    }
  }
  return g;
}

// ------------------------------------------------------------- cedars

const _frBark = 0xFFB0623C, _frBarkDark = 0xFF7A3E44;
const _frNeedle = 0xFF1F8266, _frNeedleLight = 0xFF3CB87A;
const _frNeedleDark = 0xFF17474A;
const _frRope = 0xFFE0C478, _frPaper = 0xFFF6F2E6;

/// One cedar standing at ([x], [z]), [h] tall (13 m: its own size; a
/// taller one is thicker too), its facets turned by [seed], its crown
/// [spread] times as wide (trees standing close keep theirs narrow).
void _frCedarAt(
  NtKit n,
  double x,
  double z,
  double h,
  int seed, {
  double spread = 1,
  int sides = 6,
  double root = 0,
  double base = 0,
  bool trunk = true,
}) {
  final s = h / 13, w = math.sqrt(s);
  NtRing bark(double y, double r, int c) =>
      NtRing(base + y * s, r * w, c, cx: x, cz: z, tex: 'nt_bark');
  // (The crown: a narrow column of drooping sprays, swelling and
  // drawing in up to a rounded tip, as a cedar's; no wide skirts.)
  // (Its tiers: each swells out and draws well in again under the
  // next, and stands a little off the trunk's line its own way, so the
  // sprays' tops catch the light and their undersides the shade: a
  // crown in layers, not one smooth green shape.)
  var tier = 0;
  NtRing spray(double y, double r, int c, {double turn = 0}) {
    final off = math.min(0.11, 1.12 - r) * (r > 0.45 ? 1.0 : 0.4);
    final way = _flHash(seed + tier++, 17) * 2 * math.pi;
    return NtRing(
      base + y * s,
      r * w * spread,
      c,
      cx: x + math.cos(way) * off * w * spread,
      cz: z + math.sin(way) * off * w * spread,
      turn: turn,
      rough: 0.1,
      lift: r > 0.6 ? -0.12 : 0.05,
      tex: 'nt_needle',
    );
  }

  n.skin(
    [
      if (trunk) ...[
        if (root > 0)
          NtRing(
            base - root,
            0.3 * w,
            _frBarkDark,
            cx: x,
            cz: z,
            tex: 'nt_bark',
          ),
        bark(0, 0.36, _frBarkDark),
        bark(0.45, 0.25, _frBark),
        bark(2.4, 0.22, _frBarkDark),
        bark(4.2, 0.2, _frBark),
        bark(5.6, 0.17, _frBarkDark),
      ],
      spray(5.9, 0.16, _frNeedleDark),
      spray(6.0, 0.95, _frNeedleDark, turn: 0.5),
      spray(7.2, 1.12, _frNeedle),
      spray(8.0, 0.62, _frNeedleDark, turn: 0.5),
      spray(8.9, 1.0, _frNeedle),
      spray(9.8, 0.5, _frNeedleDark, turn: 0.5),
      spray(10.6, 0.8, _frNeedleLight),
      spray(11.6, 0.36, _frNeedleDark, turn: 0.5),
      spray(12.4, 0.32, _frNeedleLight),
      NtRing(base + 13 * s, 0, _frNeedleLight, cx: x, cz: z, tex: 'nt_needle'),
    ],
    sides,
    seed: seed,
    m: 1.0,
  );
}

void _frCedar(ShapeKit k) {
  final n = NtKit(k);
  _frCedarAt(n, 0, 0, 13, 41);
  n.done();
}

/// Three cedars together, the tallest at the back left.
void _frCedarStand(ShapeKit k) {
  final n = NtKit(k);
  _frCedarAt(n, -1.5, -0.9, 14, 43, spread: 0.74);
  _frCedarAt(n, 1.5, -1.0, 11.6, 47, spread: 0.74);
  _frCedarAt(n, 0, 1.0, 12.8, 53, spread: 0.74);
  n.done();
}

/// The great cedar: wide roots, a trunk a car could hide behind, a big
/// crown from 10 m up; the straw rope at 2 m with five paper streamers.
void _frCedarGiant(ShapeKit k) {
  final n = NtKit(k);
  NtRing bark(double y, double r, int c, {int lobes = 0, double lobe = 0}) =>
      NtRing(y, r, c, lobes: lobes, lobe: lobe, tex: 'nt_bark');
  NtRing tier(double y, double r, int c, {double turn = 0}) => NtRing(
    y,
    r,
    c,
    turn: turn,
    rough: r > 1 ? 0.06 : 0,
    lift: r > 1 ? 0.12 : 0,
    tex: 'nt_needle',
  );
  n.skin(
    [
      bark(0, 1.22, _frBarkDark, lobes: 5, lobe: 0.14),
      bark(0.5, 1.0, _frBark, lobes: 5, lobe: 0.07),
      bark(1.4, 0.88, _frBarkDark),
      bark(2.6, 0.84, _frBark),
      bark(4.2, 0.78, _frBarkDark),
      bark(5.8, 0.73, _frBark),
      bark(7.4, 0.66, _frBarkDark),
      bark(9.0, 0.58, _frBark),
      bark(10.1, 0.5, _frBarkDark),
      tier(10.6, 0.42, _frNeedleDark),
      tier(10.2, 3.1, _frNeedle, turn: 0.5),
      tier(12.6, 1.1, _frNeedleDark),
      tier(12.3, 2.6, _frNeedle),
      tier(14.4, 0.9, _frNeedleDark),
      tier(14.1, 2.0, _frNeedleLight, turn: 0.5),
      tier(16.0, 0.6, _frNeedleDark),
      tier(15.8, 1.3, _frNeedleLight),
      tier(18, 0, _frNeedleLight),
    ],
    8,
    seed: 59,
    m: 1.4,
  );
  // (The streamers: zig-zag strips hanging from the rope, clear of it.)
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5 + 0.3;
    final out = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(out.z, 0, -out.x);
    Vector3 at(double down, double across) =>
        out * 1.06 + side * across + Vector3(0, 1.93 - down, 0);
    n.strip(
      [at(0, 0), at(0.15, 0.05), at(0.3, -0.05), at(0.45, 0.05)],
      const [0.05, 0.05, 0.05, 0.05],
      side,
      _frPaper,
    );
  }
  n.done();
  // (The rope: a ring standing off the trunk.)
  _tube(
    k,
    [
      for (var s = 0; s <= 16; s++)
        Vector3(
          0.97 * math.cos(2 * math.pi * s / 16),
          2.0,
          0.97 * math.sin(2 * math.pi * s / 16),
        ),
    ],
    0.06,
    _frRope,
    'np_thatch',
    caps: false,
  );
}

// ------------------------------------------------------------- thin tree

const _frPale = 0xFFB8A48E, _frPaleDark = 0xFF7C6870;
const _frLeaf = 0xFF86CE4C, _frLeafLight = 0xFFC4EC62, _frLeafDark = 0xFF3F8548;

/// A slender tree leaning to its right, its crown in two airy tiers.
void _frTreeThin(ShapeKit k) {
  final n = NtKit(k);
  NtRing leaf(
    double y,
    double r,
    int c,
    double cx, {
    double turn = 0,
    int lobes = 0,
  }) => NtRing(
    y,
    r,
    c,
    cx: cx,
    turn: turn,
    rough: r > 0.3 ? 0.09 : 0,
    lift: r > 0.3 ? 0.06 : 0,
    lobes: lobes,
    lobe: lobes > 0 ? 0.15 : 0,
    tex: 'nt_leaf',
  );
  n.skin(
    [
      const NtRing(0, 0.2, _frPaleDark, tex: 'nt_bark'),
      const NtRing(0.4, 0.13, _frPale, cx: 0.03, tex: 'nt_bark'),
      const NtRing(2.2, 0.11, _frPaleDark, cx: 0.22, tex: 'nt_bark'),
      const NtRing(4.0, 0.09, _frPale, cx: 0.5, tex: 'nt_bark'),
      leaf(4.35, 0.1, _frLeafDark, 0.55),
      leaf(4.2, 1.0, _frLeafDark, 0.6, turn: 0.5),
      leaf(4.9, 1.45, _frLeaf, 0.65, lobes: 3),
      leaf(5.55, 1.05, _frLeafLight, 0.7, turn: 0.5),
      leaf(5.95, 0.45, _frLeafDark, 0.75),
      leaf(5.9, 0.95, _frLeaf, 0.8),
      leaf(6.6, 0.8, _frLeafLight, 0.85, turn: 0.5),
    ],
    5,
    seed: 61,
    apex: 7.3,
    m: 1.0,
  );
  n.done();
}

// ------------------------------------------------------------- log, stump

const _frLogBark = 0xFF8A5A3A, _frCut = 0xFFE0B880;
const _frMoss = 0xFF6CBC4A, _frMossLight = 0xFFA8E05C;

/// The bark and the two cut ends of a log lying along x, its middle [y]
/// up, as thick along it as [profile] ([seg] sides).
Matrix4 _frLyingLog(ShapeKit k, List<AgP> profile, double y, int seg) {
  // (The lathe's own z along x.)
  final m =
      Matrix4.translation(Vector3(0, y, 0)) * Matrix4.rotationY(math.pi / 2);
  _frNature(k, agLathe(profile, seg: seg, rep: 0.3), m, _frLogBark, 'nt_bark');
  for (final ((z, r), out) in [(profile.first, -1.0), (profile.last, 1.0)]) {
    final g = AgGeo();
    agCap(
      g,
      agCcw([
        for (var q = 0; q < seg; q++)
          (
            math.cos(2 * math.pi * q / seg) * r,
            math.sin(2 * math.pi * q / seg) * r,
          ),
      ]),
      z,
      Vector3(0, 0, out),
      null,
      0.2,
    );
    k.mesh(g.build(m), _frCut, tex: _tex('board'), map: const TexMap.mesh());
  }
  return m;
}

/// The sitting log: as high as a bench, so whoever sits on benches sits
/// on it; its bark worn, no moss where people sit.
void _frSittingLog(ShapeKit k) => _frLyingLog(
  k,
  const [(-0.95, 0.262), (-0.4, 0.258), (0.4, 0.252), (0.95, 0.246)],
  0.222,
  8,
);

/// The fallen log: lying along x, thicker at its left end, its cut ends
/// pale, moss along its top in two patches.
void _frLog(ShapeKit k) {
  final m = _frLyingLog(
    k,
    const [
      (-1.8, 0.32),
      (-1.2, 0.325),
      (-0.6, 0.31),
      (0, 0.305),
      (0.6, 0.29),
      (1.2, 0.28),
      (1.8, 0.26),
    ],
    0.34,
    7,
  );
  // (The moss: shells 3 cm off the bark over its top. In the lathe's own
  // space: up is its +y, so a shell round its z axis.)
  AgGeo moss(double z0, double z1, double r0, double r1, double half) {
    final g = AgGeo();
    const n = 4;
    Vector3 p(double z, double r, double t) =>
        Vector3(r * math.cos(t), r * math.sin(t), z);
    final cuts = math.max(1, ((z1 - z0) / 0.45).ceil());
    for (var c = 0; c < cuts; c++) {
      final za = z0 + (z1 - z0) * c / cuts,
          zb = z0 + (z1 - z0) * (c + 1) / cuts;
      final ra = r0 + (r1 - r0) * c / cuts,
          rb = r0 + (r1 - r0) * (c + 1) / cuts;
      for (var s = 0; s < n; s++) {
        final t0 = math.pi / 2 - half + 2 * half * s / n;
        final t1 = math.pi / 2 - half + 2 * half * (s + 1) / n;
        final tm = (t0 + t1) / 2;
        g.quad(
          p(za, ra, t0),
          p(za, ra, t1),
          p(zb, rb, t1),
          p(zb, rb, t0),
          (t0, za / 0.4),
          (t1, za / 0.4),
          (t1, zb / 0.4),
          (t0, zb / 0.4),
          Vector3(math.cos(tm), math.sin(tm), 0),
        );
      }
    }
    return g;
  }

  _frNature(k, moss(-1.5, -0.2, 0.36, 0.345, 0.95), m, _frMoss, 'nt_leaf');
  _frNature(k, moss(0.5, 1.4, 0.33, 0.31, 0.7), m, _frMossLight, 'nt_leaf');
}

/// The stump: cut flat at knee height, its roots spreading, mossy.
void _frStump(ShapeKit k) {
  final n = NtKit(k);
  n.skin(
    const [
      NtRing(0, 0.56, _frMoss, lobes: 4, lobe: 0.2, tex: 'nt_leaf'),
      NtRing(0.15, 0.42, _frLogBark, lobes: 4, lobe: 0.08, tex: 'nt_bark'),
      NtRing(0.5, 0.38, _frLogBark, tex: 'nt_bark'),
      NtRing(0.56, 0.35, _frCut),
    ],
    7,
    seed: 67,
    apex: 0.56,
    m: 0.6,
  );
  n.done();
}

// ------------------------------------------------------------- rope fence

const _frPost = 0xFF7A5A3A;

/// The rope fence: a post at each end, two ropes sagging between them.
void _frRopeFence(ShapeKit k) {
  for (final x in const [-0.95, 0.95]) {
    _lathe(
      k,
      const [(0, 0), (0, 0.07), (0.98, 0.06), (1.02, 0.04), (1.02, 0)],
      _frPost,
      'board',
      seg: 6,
      at: Matrix4.translation(Vector3(x, 0, 0)),
    );
  }
  for (final y in const [0.85, 0.5]) {
    _tube(
      k,
      [
        Vector3(-0.88, y, 0),
        Vector3(-0.44, y - 0.06, 0),
        Vector3(0, y - 0.08, 0),
        Vector3(0.44, y - 0.06, 0),
        Vector3(0.88, y, 0),
      ],
      0.018,
      _frRope,
      'np_thatch',
      sides: 4,
      caps: false,
    );
  }
}

// ------------------------------------------------------------- shrine

const _frRed = 0xFFC8342E, _frRoof = 0xFF3A4A5A, _frBib = 0xFFF27A9A;
const _frStone = 0xFFA8A4B4, _frStoneDark = 0xFF8A8698, _frCup = 0xFF3AC0B4;

/// A stone figure standing at ([x], [y], [z]), [s] times 0.57 m tall: a
/// robed body and a round head in one piece, a cloth bib on its chest.
void _frFigure(ShapeKit k, double x, double y, double z, double s) {
  final at = Matrix4.translation(Vector3(x, y, z));
  List<AgP> scaled(List<AgP> p) => [for (final (h, r) in p) (h * s, r * s)];
  _lathe(
    k,
    scaled(const [
      (0, 0),
      (0, 0.13),
      (0.05, 0.145),
      (0.28, 0.12),
      (0.36, 0.075),
      (0.385, 0.06),
      (0.41, 0.085),
      (0.47, 0.105),
      (0.53, 0.085),
      (0.565, 0.04),
      (0.565, 0),
    ]),
    _frStone,
    'concrete',
    at: at,
  );
  // (The bib: over the front three faces, 14 mm off the stone.)
  _geo(
    k,
    _frShell(
      scaled(const [(0.17, 0.146), (0.28, 0.134), (0.35, 0.095)]),
      math.pi * 1.25,
      math.pi * 1.75,
      2,
    ),
    at,
    _frBib,
    'denim_seam',
  );
}

/// A small stone lantern standing at ([x], [y], [z]).
void _frLantern(ShapeKit k, double x, double y, double z) {
  for (final (w, h, at, c) in const [
    (0.22, 0.05, 0.0, _frStoneDark),
    (0.1, 0.16, 0.05, _frStone),
    (0.18, 0.16, 0.21, _frStone),
    (0.26, 0.05, 0.37, _frStoneDark),
    (0.08, 0.05, 0.42, _frStone),
  ]) {
    _box(k, w, h, w, c, x, y + at + h / 2, z, tile: 'concrete');
  }
}

/// The wayside shrine: its open front +z.
void _frShrine(ShapeKit k) {
  const top = 0.5, zc = -0.25;
  // The pad, the platform and a step up to it.
  _box(k, 3.0, 0.12, 1.9, _concrete, 0, 0.06, 0, tile: 'concrete');
  _box(k, 2.5, 0.38, 1.2, _concrete, 0, 0.31, zc, tile: 'concrete');
  _box(k, 0.9, 0.1, 0.4, _concrete, 0, 0.17, 0.6, tile: 'concrete');
  // The shelter: four posts (the front pair taller), the walls of boards
  // between them, a beam across the front.
  for (final x in const [-1.15, 1.15]) {
    _box(k, 0.09, 1.31, 0.09, _frRed, x, top + 0.655, 0.28, tile: 'board');
    _box(k, 0.09, 1.15, 0.09, _frRed, x, top + 0.575, -0.78, tile: 'board');
    _box(k, 0.03, 0.9, 0.97, _frRed, x, top + 0.45, zc, tile: 'board');
  }
  _box(k, 2.21, 0.9, 0.03, _frRed, 0, top + 0.45, -0.78, tile: 'board');
  _box(k, 2.21, 0.08, 0.06, _frRed, 0, top + 1.2, 0.28, tile: 'board');
  // The roof: planks sloping to the back, over all of it.
  _box(k, 2.9, 0.05, 1.6, _frRoof, 0, 1.795, zc, tile: 'board', turnX: -0.15);
  // The figures (the middle one the biggest), the lanterns, the cups.
  _frFigure(k, -0.68, top, -0.42, 1);
  _frFigure(k, 0, top, -0.42, 1.22);
  _frFigure(k, 0.68, top, -0.42, 1);
  _frLantern(k, -0.92, top, 0.05);
  _frLantern(k, 0.92, top, 0.05);
  for (final x in const [-0.3, 0.3]) {
    _lathe(
      k,
      const [(0, 0), (0, 0.028), (0.055, 0.038), (0.055, 0)],
      _frCup,
      'enamel',
      seg: 6,
      at: Matrix4.translation(Vector3(x, top, 0.12)),
    );
  }
}

// ------------------------------------------------------------- registry

const _frPhoto = RoomTags(swap: 'Photo');

/// The forest set (see the top of forest_props.dart).
final forestObjects = <RoomObjectType>[
  RoomObjectType(
    'ntfCedar',
    'Tall cedar',
    'Forest',
    2,
    2,
    13,
    _frCedar,
    tags: _frPhoto,
    crown: const RoomCrown(-1.5, -1.5, 1.5, 1.5, 6.6),
  ),
  RoomObjectType(
    'ntfCedarStand',
    'Cedar stand (three)',
    'Forest',
    8,
    6,
    14,
    _frCedarStand,
    tags: _frPhoto,
    crown: const RoomCrown(-2.7, -2.2, 2.7, 2.2, 5.8),
  ),
  RoomObjectType(
    'ntfCedarGiant',
    'Great cedar with its rope',
    'Forest',
    6,
    6,
    18,
    _frCedarGiant,
    tags: _frPhoto,
    crown: const RoomCrown(-3.4, -3.4, 3.4, 3.4, 9.8),
  ),
  RoomObjectType(
    'ntfTreeThin',
    'Slender tree',
    'Forest',
    1,
    1,
    7.3,
    _frTreeThin,
    tags: _frPhoto,
    crown: const RoomCrown(-1.0, -1.7, 2.4, 1.7, 3.9),
  ),
  RoomObjectType(
    'ntfLog',
    'Fallen log',
    'Forest',
    8,
    2,
    0.72,
    _frLog,
    tags: const RoomTags(
      swap: 'Photo',
      breaks: BreakTag('knocks', speed: 10, mass: 260),
    ),
  ),
  const RoomObjectType(
    'ntfLogSeat',
    'Sitting log',
    'Forest',
    4,
    1,
    0.52,
    _frSittingLog,
    tags: RoomTags(
      swap: 'Photo',
      seats: [SeatSpot(-0.45, 0.5, 0), SeatSpot(0.45, 0.5, 0)],
    ),
  ),
  RoomObjectType(
    'ntfStump',
    'Mossy stump',
    'Forest',
    3,
    3,
    0.56,
    _frStump,
    tags: _frPhoto,
  ),
  RoomObjectType(
    'frRopeFence',
    'Rope fence',
    'Forest',
    4,
    1,
    1.02,
    _frRopeFence,
    tags: const RoomTags(breaks: BreakTag('knocks', speed: 2, mass: 14)),
  ),
  RoomObjectType('frShrine', 'Wayside shrine', 'Forest', 6, 4, 1.95, _frShrine),
];

const _frCedarSlots = [
  ColourSlot('body', [_frNeedle, _frNeedleLight, _frNeedleDark]),
  ColourSlot('trim', [_frBark, _frBarkDark]),
];

/// The forest set's colour slots (as [streetSlots]): `body` the needles
/// or leaves (their tones), the bark of a log, a fence's posts, a
/// shrine's red wood; `trim` the trunk, a cut end, the ropes, a shrine's
/// roof; `accent` the great cedar's rope, the moss, the figures' bibs.
const _forestSlots = <String, List<ColourSlot>>{
  'ntfCedar': _frCedarSlots,
  'ntfCedarStand': _frCedarSlots,
  'ntfCedarGiant': [
    ..._frCedarSlots,
    ColourSlot('accent', [_frRope]),
  ],
  'ntfTreeThin': [
    ColourSlot('body', [_frLeaf, _frLeafLight, _frLeafDark]),
    ColourSlot('trim', [_frPale, _frPaleDark]),
  ],
  'ntfLog': [
    ColourSlot('body', [_frLogBark]),
    ColourSlot('trim', [_frCut]),
    ColourSlot('accent', [_frMoss, _frMossLight]),
  ],
  'ntfLogSeat': [
    ColourSlot('body', [_frLogBark]),
    ColourSlot('trim', [_frCut]),
  ],
  'ntfStump': [
    ColourSlot('body', [_frLogBark]),
    ColourSlot('trim', [_frCut]),
    ColourSlot('accent', [_frMoss]),
  ],
  'frRopeFence': [
    ColourSlot('body', [_frPost]),
    ColourSlot('trim', [_frRope]),
  ],
  'frShrine': [
    ColourSlot('body', [_frRed]),
    ColourSlot('trim', [_frRoof]),
    ColourSlot('accent', [_frBib]),
  ],
};

final _frCedarWays = [
  _way('blueSpruce', 'Blue cedar', body: 0xFF4C8EB4, trim: 0xFF6C4C54),
  _way('goldLarch', 'Gold cedar', body: 0xFFE4A232, trim: 0xFF7C4E3C),
  _way('plum', 'Plum dusk', body: 0xFF8A4AA0, trim: 0xFF4A3448),
  _way('frosted', 'Frosted mint', body: 0xFFA4D8CC, trim: 0xFF8C7C84),
];

final _frWoodWays = [
  _way(
    'birch',
    'Birch',
    body: 0xFFD8D0C0,
    trim: 0xFFF0E4C8,
    accent: 0xFF6CBC4A,
  ),
  _way(
    'redwood',
    'Redwood',
    body: 0xFFA8523A,
    trim: 0xFFE8A878,
    accent: 0xFF4CAC8A,
  ),
  _way(
    'charred',
    'Charred',
    body: 0xFF3A3238,
    trim: 0xFF8A6A54,
    accent: 0xFFE8C83C,
  ),
];

/// The forest set's colourways (as [streetColourways]).
final _forestWays = <String, List<RoomColourway>>{
  'ntfCedar': _frCedarWays,
  'ntfCedarStand': _frCedarWays,
  'ntfCedarGiant': [
    _way(
      'blueSpruce',
      'Blue cedar, red rope',
      body: 0xFF4C8EB4,
      trim: 0xFF6C4C54,
      accent: 0xFFC8342E,
    ),
    _way(
      'goldLarch',
      'Gold cedar, white rope',
      body: 0xFFE4A232,
      trim: 0xFF7C4E3C,
      accent: 0xFFF4F0E6,
    ),
    _way(
      'plum',
      'Plum dusk, gold rope',
      body: 0xFF8A4AA0,
      trim: 0xFF4A3448,
      accent: 0xFFE8C83C,
    ),
    _way(
      'frosted',
      'Frosted mint, coral rope',
      body: 0xFFA4D8CC,
      trim: 0xFF8C7C84,
      accent: 0xFFF2786A,
    ),
  ],
  'ntfTreeThin': [
    _way('ember', 'Ember fall', body: 0xFFF27830, trim: 0xFF5C3A4A),
    _way('blossom', 'Blossom', body: 0xFFF594BE, trim: 0xFF745058),
    _way('ginkgo', 'Ginkgo gold', body: 0xFFF2B636, trim: 0xFFB09C8C),
    _way('jacaranda', 'Jacaranda', body: 0xFF9C7CEA, trim: 0xFF6C5C5C),
  ],
  'ntfLog': _frWoodWays,
  'ntfLogSeat': _frWoodWays,
  'ntfStump': _frWoodWays,
  'frRopeFence': [
    _way('red', 'Red posts, white rope', body: 0xFFC8342E, trim: 0xFFF4F0E6),
    _way('teal', 'Teal posts, gold rope', body: 0xFF2E8C8A, trim: 0xFFE8C83C),
    _way(
      'silvered',
      'Silvered wood',
      body: 0xFFA8A49C,
      trim: 0xFFC8BCA4,
      muted: true,
    ),
  ],
  'frShrine': [
    _way(
      'teal',
      'Teal, gold roof',
      body: 0xFF2E8C8A,
      trim: 0xFFE8C83A,
      accent: 0xFFF2786A,
    ),
    _way(
      'indigo',
      'Indigo, cream roof',
      body: 0xFF3A4AA8,
      trim: 0xFFE9E1CC,
      accent: 0xFFFFD45C,
    ),
    _way(
      'sunflower',
      'Sunflower, plum roof',
      body: 0xFFF2B636,
      trim: 0xFF6A2E5E,
      accent: 0xFF3AC0C0,
    ),
    _way(
      'weathered',
      'Weathered',
      body: 0xFF9A7A62,
      trim: 0xFF6A6460,
      accent: 0xFFC8B8A0,
      muted: true,
    ),
  ],
};
