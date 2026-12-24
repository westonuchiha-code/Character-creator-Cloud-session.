part of 'street_objects.dart';

// What closes a road in (master list step 10j8): the pieces that make a
// road through a wood or a hill read as a place, lined the whole way.
// Each is a section laid along a road's edge, its front +z toward the
// road. The wall of cedars and the rock face are also what a lining is
// made of (linings.dart, forest_linings.dart): the same build swept
// along a road's own line, round its bends.
//   ntfCedarWall     a wall of cedars, 8 m: a row of trunks close
//                    together, bushes between them, the wood a solid
//                    mass behind and over them, ragged along its top
//   ntfCedarGrove    a clump of seven cedars, 6 m square, seen from all
//                    round: the wood behind the wall, a hillside's cover
//   ntfRockFace      a cut rock face, 8 m long and 4.6 m high, strata in
//                    ledges, grass along its top: the uphill side of a
//                    road cut into a slope (the land behind it stands at
//                    its top)
//   ntfRockFaceShort the same, 4 m: round a bend
//   ntfVerge         a strip of undergrowth, 8 m: ferns, tufts, low
//                    bushes, a few flowers, along a road's edge under
//                    the trees
//   rdTunnelMouth    a road tunnel's mouth: a concrete portal with a
//                    painted arch band, standing out of the rock it runs
//                    into: a hump over and beside it whose flanks reach
//                    2.5 m past the piece's own cells each side, into
//                    the land the tunnel goes through; 2 m of tunnel
//                    behind it
//   rdTunnelBore     8 m of the tunnel: its lining, the rock over it, a
//                    row of lamps along its crown (a light)
// The trees' trunks and the rock run 0.8 m into the ground, so on a
// slope nothing hangs in the air. A tunnel is a mouth, bores, a mouth
// turned round, on a level straight; a car drives through (the
// footprints are the whole tunnel: a game reads the shape).

// ------------------------------------------------------------- cedars

/// The wall of cedars: 8 m along x, its front +z (forest_linings.dart).
void _fmCedarWall(ShapeKit k) => _flCedars(k, _flStraight(8, 1.5));

/// The clump of cedars.
void _fmCedarGrove(ShapeKit k) {
  final n = NtKit(k);
  const trees = [
    (0.0, 0.1, 15.4, 31),
    (-2.0, -1.5, 13.2, 37),
    (1.9, -1.7, 14.0, 41),
    (-2.1, 1.6, 12.6, 43),
    (2.0, 1.5, 13.6, 47),
    (0.1, -2.4, 12.0, 53),
    (-0.2, 2.4, 11.6, 59),
  ];
  for (final (x, z, h, seed) in trees) {
    _frCedarAt(n, x, z, h, seed, spread: 0.95, sides: 5, root: 0.8);
  }
  n.done();
}

// ------------------------------------------------------------- rock

/// A cut rock face [len] metres long: along x, its face +z.
void _fmRockFace(ShapeKit k, double len, int seed) =>
    _flRock(k, _flStraight(len, 0.95), seed: seed);

// ------------------------------------------------------------- verge

const _fmFlower = 0xFFF2789A;

/// The strip of undergrowth: along x.
void _fmVerge(ShapeKit k) {
  final n = NtKit(k);
  // Low bushes: soft domes.
  for (final (x, z, r, h) in const [
    (-3.3, -0.1, 0.42, 0.62),
    (-0.9, 0.12, 0.34, 0.5),
    (1.5, -0.14, 0.48, 0.72),
    (3.6, 0.1, 0.32, 0.5),
  ]) {
    n.skin(
      [
        NtRing(-0.3, r * 0.8, _fmBush, cx: x, cz: z, tex: 'nt_leaf'),
        NtRing(h * 0.35, r, _fmBush, cx: x, cz: z, tex: 'nt_leaf'),
        NtRing(
          h * 0.8,
          r * 0.62,
          _fmFern,
          cx: x,
          cz: z,
          turn: 0.5,
          tex: 'nt_leaf',
        ),
      ],
      6,
      seed: (x * 10).round() + 40,
      apex: h,
      smooth: true,
    );
  }
  // Ferns (fronds arching out from their roots) and a tuft, each in its
  // own place between the bushes.
  for (final (x, z, fern) in const [
    (-2.2, 0.0, true),
    (-1.52, 0.05, false),
    (0.35, -0.05, true),
    (2.72, 0.0, true),
  ]) {
    final fronds = fern ? 6 : 4;
    for (var f = 0; f < fronds; f++) {
      final a = f / fronds * 2 * math.pi + x;
      final dx = math.cos(a), dz = math.sin(a);
      final reach = fern ? 0.34 : 0.1, up = fern ? 0.4 : 0.55;
      n.strip(
        [
          Vector3(x + dx * 0.1, -0.05, z + dz * 0.1),
          Vector3(
            x + dx * (0.1 + reach * 0.5),
            up,
            z + dz * (0.1 + reach * 0.5),
          ),
          Vector3(
            x + dx * (0.1 + reach),
            up * (fern ? 0.75 : 1.25),
            z + dz * (0.1 + reach),
          ),
        ],
        fern ? const [0.025, 0.09, 0] : const [0.02, 0.03, 0],
        Vector3(-dz, 0, dx),
        f.isEven ? _fmFernLight : _fmFern,
        tex: 'nt_frond',
      );
    }
  }
  // Two flowers.
  for (final (x, z, y) in const [(-0.3, -0.3, 0.44), (2.1, 0.3, 0.38)]) {
    n.strip(
      [Vector3(x, 0, z), Vector3(x, y, z)],
      const [0.012, 0.012],
      Vector3(1, 0, 0),
      _fmFern,
      tex: 'nt_frond',
    );
    n.bud(Vector3(x, y, z), Vector3(0, 1, 0), 0.07, 0.05, 0.03, 5, _fmFlower);
  }
  n.done();
}

// ------------------------------------------------------------- tunnel

const _fmPortal = 0xFFD4CCBC, _fmBand = 0xFFF2B636, _fmLining = 0xFF8E8A86;
const _fmSodium = 0xFFFFC870;
const _fmHalf = 5.5, _fmTop = 6.4, _fmClear = 4.5;

/// The tunnel's inside outline, left to right over the top: 9 m wide,
/// 3.2 m walls, an arch to 5 m.
final _fmArch = <(double, double)>[
  (-_fmClear, 0),
  (-_fmClear, 1.6),
  (-_fmClear, 3.2),
  for (var i = 1; i < 8; i++)
    (
      -_fmClear * math.cos(i / 8 * math.pi),
      3.2 + 1.8 * math.sin(i / 8 * math.pi),
    ),
  (_fmClear, 3.2),
  (_fmClear, 1.6),
  (_fmClear, 0),
];

/// The tunnel's lining from [z0] to [z1] (facing in), in 2 m rings.
void _fmLiningRun(ShapeKit k, double z0, double z1) {
  final g = AgGeo();
  final n = ((z1 - z0) / 2).round();
  for (var s = 0; s < n; s++) {
    final za = z0 + (z1 - z0) * s / n, zb = z0 + (z1 - z0) * (s + 1) / n;
    for (var i = 0; i + 1 < _fmArch.length; i++) {
      final (xa, ya) = _fmArch[i];
      final (xb, yb) = _fmArch[i + 1];
      g.quad(
        Vector3(xa, ya, zb),
        Vector3(xa, ya, za),
        Vector3(xb, yb, za),
        Vector3(xb, yb, zb),
        (zb / 0.5, i * 1.0),
        (za / 0.5, i * 1.0),
        (za / 0.5, i + 1.0),
        (zb / 0.5, i + 1.0),
        Vector3(-(xa + xb) / 2, 3.2 - (ya + yb) / 2, 0)..normalize(),
      );
    }
  }
  _geo(k, g, Matrix4.identity(), _fmLining, 'concrete');
}

/// The rock the tunnel runs through, its outline left to right over the
/// top: a hump 16 m wide and 8.3 m high, wider than the portal, so its
/// flanks run into the land beside the road.
const _fmHump = <(double, double)>[
  (-8.0, -0.8),
  (-7.8, 1.2),
  (-7.3, 3.1),
  (-6.6, 5.0),
  (-5.6, 6.5),
  (-4.0, 7.5),
  (-2.0, 8.1),
  (0.0, 8.3),
  (2.0, 8.1),
  (4.0, 7.5),
  (5.6, 6.5),
  (6.6, 5.0),
  (7.3, 3.1),
  (7.8, 1.2),
  (8.0, -0.8),
];
const _fmHumpTop = 8.3;
const _fmHumpTones = [
  _fmRockDark,
  _fmRock,
  _fmRockWarm,
  _fmRock,
  _fmGrass,
  _fmGrass,
  _fmGrass,
];

/// The rock over and beside the tunnel from [z0] to [z1]: strata up its
/// flanks (from 0.8 m under the ground), grass over its top; lumpy
/// between its ends, which are plain so sections meet.
void _fmHull(ShapeKit k, double z0, double z1) {
  final n = ((z1 - z0) / 2).round().clamp(1, 8);
  Vector3 at(int s, int i) {
    final (x, y) = _fmHump[i];
    final inner = s > 0 && s < n && i > 0 && i < _fmHump.length - 1;
    final lump = inner
        ? 0.36 * (_flHash(s * 7 + (z0 * 3).round(), i) - 0.5)
        : 0;
    final up = y > 6 ? 1.0 : 0.3;
    return Vector3(
      x + lump * (1 - up) * x.sign,
      y + lump * up,
      z0 + (z1 - z0) * s / n,
    );
  }

  final half = _fmHump.length ~/ 2;
  for (var t = 0; t < half; t++) {
    final g = AgGeo();
    for (final i in [t, _fmHump.length - 2 - t]) {
      final (xa, ya) = _fmHump[i];
      final (xb, yb) = _fmHump[i + 1];
      final out = Vector3(ya - yb, xb - xa, 0);
      for (var s = 0; s < n; s++) {
        final a = at(s, i), b = at(s, i + 1);
        final c = at(s + 1, i + 1), d = at(s + 1, i);
        g.quad(
          a,
          b,
          c,
          d,
          (a.z * 0.5, i * 1.0),
          (b.z * 0.5, i + 1.0),
          (c.z * 0.5, i + 1.0),
          (d.z * 0.5, i * 1.0),
          out,
        );
      }
    }
    final grass = _fmHumpTones[t] == _fmGrass;
    _frNature(
      k,
      g,
      Matrix4.identity(),
      _fmHumpTones[t],
      grass ? 'nt_leaf' : 'nt_rock',
    );
  }
}

/// The rock's face at [z] looking +z, round a portal: from the portal's
/// own outline (its sides and top) out to the hump's.
AgGeo _fmFlanks(double z) {
  final g = AgGeo();
  Vector3 inPortal((double, double) p) =>
      Vector3(p.$1.clamp(-_fmHalf, _fmHalf), math.min(p.$2, _fmTop), z);
  for (var i = 0; i + 1 < _fmHump.length; i++) {
    final a = Vector3(_fmHump[i].$1, _fmHump[i].$2, z);
    final b = Vector3(_fmHump[i + 1].$1, _fmHump[i + 1].$2, z);
    final c = inPortal(_fmHump[i + 1]), d = inPortal(_fmHump[i]);
    g.quad(
      a,
      b,
      c,
      d,
      (a.x * 0.5, a.y * 0.5),
      (b.x * 0.5, b.y * 0.5),
      (c.x * 0.5, c.y * 0.5),
      (d.x * 0.5, d.y * 0.5),
      Vector3(0, 0, 1),
    );
  }
  return g;
}

/// The portal's own thickness from [z0] to [z1]: its two sides and its
/// top.
AgGeo _fmPortalEdge(double z0, double z1) {
  final g = AgGeo();
  const corners = [
    (-_fmHalf, -0.8),
    (-_fmHalf, _fmTop),
    (_fmHalf, _fmTop),
    (_fmHalf, -0.8),
  ];
  for (var i = 0; i + 1 < corners.length; i++) {
    final (xa, ya) = corners[i];
    final (xb, yb) = corners[i + 1];
    g.quad(
      Vector3(xa, ya, z0),
      Vector3(xb, yb, z0),
      Vector3(xb, yb, z1),
      Vector3(xa, ya, z1),
      (0, i * 1.0),
      (0, i + 1.0),
      (1, i + 1.0),
      (1, i * 1.0),
      Vector3(ya - yb, xb - xa, 0),
    );
  }
  return g;
}

/// A face across the tunnel at [z] looking [out] (+1: +z): from the
/// arch out to the rock's outline; [band] > 0: only that much round the
/// arch (the painted band).
AgGeo _fmFace(double z, double out, {double band = 0}) {
  final g = AgGeo();
  // (Each arch point's partner on the outline: straight out from the
  // tunnel's middle to the rectangle.)
  (double, double) outer(double x, double y) {
    if (band > 0) {
      final dx = x, dy = y - 3.2;
      if (y <= 3.2) return (x + band * x.sign, y);
      final l = math.sqrt(dx * dx + dy * dy);
      return (x + dx / l * band, y + dy / l * band);
    }
    if (y <= 3.2) return (_fmHalf * x.sign, y);
    final dx = x, dy = y - 3.2;
    final kx = dx.abs() < 1e-9 ? double.infinity : _fmHalf / dx.abs();
    final ky = (_fmTop - 3.2) / dy;
    final t = math.min(kx, ky);
    return (dx * t, 3.2 + dy * t);
  }

  for (var i = 0; i + 1 < _fmArch.length; i++) {
    final (xa, ya) = _fmArch[i];
    final (xb, yb) = _fmArch[i + 1];
    final (oxa, oya) = outer(xa, ya);
    final (oxb, oyb) = outer(xb, yb);
    final a = Vector3(xa, ya, z), b = Vector3(xb, yb, z);
    final c = Vector3(oxb, oyb, z), d = Vector3(oxa, oya, z);
    // (Where the outline turns its corner between them: the corner.)
    final sideA = (oxa.abs() - _fmHalf).abs() < 1e-6 && oya < _fmTop - 1e-6;
    final sideB = (oxb.abs() - _fmHalf).abs() < 1e-6 && oyb < _fmTop - 1e-6;
    if (band == 0 && sideA != sideB && ya >= 3.2 && yb >= 3.2) {
      final corner = Vector3(_fmHalf * (sideA ? oxa : oxb).sign, _fmTop, z);
      g.tri(c, corner, d, (c.x, c.y), (corner.x, corner.y), (
        d.x,
        d.y,
      ), Vector3(0, 0, out));
    }
    if (out > 0) {
      g.quad(
        b,
        a,
        d,
        c,
        (xb, yb),
        (xa, ya),
        (oxa, oya),
        (oxb, oyb),
        Vector3(0, 0, 1),
      );
    } else {
      g.quad(
        a,
        b,
        c,
        d,
        (xa, ya),
        (xb, yb),
        (oxb, oyb),
        (oxa, oya),
        Vector3(0, 0, -1),
      );
    }
  }
  return g;
}

/// The tunnel's mouth: its portal +z, 2 m of tunnel behind it.
void _fmTunnelMouth(ShapeKit k) {
  _geo(k, _fmFace(1.0, 1), Matrix4.identity(), _fmPortal, 'concrete');
  _geo(k, _fmFace(1.02, 1, band: 0.4), Matrix4.identity(), _fmBand, 'enamel');
  _geo(k, _fmPortalEdge(0.6, 1.0), Matrix4.identity(), _fmPortal, 'concrete');
  _fmLiningRun(k, -1, 1);
  _fmHull(k, -1, 0.6);
  _frNature(k, _fmFlanks(0.6), Matrix4.identity(), _fmRockDark, 'nt_rock');
}

/// 8 m of tunnel along z, lamps along its crown.
void _fmTunnelBore(ShapeKit k) {
  _fmLiningRun(k, -4, 4);
  _fmHull(k, -4, 4);
  for (final z in const [-2.0, 2.0]) {
    _box(k, 0.5, 0.05, 1.2, _fmSodium, 0, 4.955, z, group: 'glow');
  }
}

// ------------------------------------------------------------- registry

/// The road-closing pieces (see the top of forest_masses.dart).
final forestMassObjects = <RoomObjectType>[
  RoomObjectType(
    'ntfCedarWall',
    'Cedar wall',
    'Forest',
    16,
    10,
    16.3,
    _fmCedarWall,
    tags: _frPhoto,
  ),
  RoomObjectType(
    'ntfCedarGrove',
    'Cedar grove',
    'Forest',
    12,
    12,
    15.4,
    _fmCedarGrove,
    tags: _frPhoto,
  ),
  RoomObjectType(
    'ntfRockFace',
    'Cut rock face',
    'Forest',
    16,
    4,
    4.7,
    (k) => _fmRockFace(k, 8, 3),
    tags: _frPhoto,
  ),
  RoomObjectType(
    'ntfRockFaceShort',
    'Cut rock face, short',
    'Forest',
    8,
    4,
    4.7,
    (k) => _fmRockFace(k, 4, 5),
    tags: _frPhoto,
  ),
  RoomObjectType(
    'ntfVerge',
    'Undergrowth strip',
    'Forest',
    16,
    2,
    0.75,
    _fmVerge,
    tags: _frPhoto,
  ),
  RoomObjectType(
    'rdTunnelMouth',
    'Tunnel mouth',
    'Forest',
    22,
    4,
    _fmHumpTop,
    _fmTunnelMouth,
  ),
  RoomObjectType(
    'rdTunnelBore',
    'Tunnel section',
    'Forest',
    22,
    16,
    _fmHumpTop,
    _fmTunnelBore,
    tags: const RoomTags(
      light: LightTag(0, 4.6, 0, colour: _fmSodium, range: 11),
    ),
  ),
];

const _fmRockSlots = [
  ColourSlot('body', [_fmRock, _fmRockWarm, _fmRockDark]),
  ColourSlot('accent', [_fmGrass]),
];
final _fmRockWays = [
  _way('sandstone', 'Sandstone', body: 0xFFD8A868, accent: 0xFF7CBC4A),
  _way('slate', 'Blue slate', body: 0xFF5C7C9C, accent: 0xFF4CAC8A),
  _way('canyon', 'Red canyon', body: 0xFFC8684A, accent: 0xFFE8C83C),
  _way('chalk', 'Chalk', body: 0xFFD8D4C8, accent: 0xFF6A9C54, muted: true),
];
const _fmTunnelSlots = [
  ColourSlot('body', [_fmPortal]),
  ColourSlot('accent', [_fmBand]),
];
final _fmTunnelWays = [
  _way('coral', 'Coral band', body: 0xFFE4DCCC, accent: 0xFFF2786A),
  _way('teal', 'Teal band', body: 0xFFD8D4C4, accent: 0xFF2E9C9A),
  _way('mint', 'Mint portal, plum band', body: 0xFF9EDCC8, accent: 0xFF6A2E5E),
];

const _forestMassSlots = <String, List<ColourSlot>>{
  // (The wood behind a wall's trunks goes with its needles; the bushes
  // at its foot with them too.)
  'ntfCedarWall': [
    ColourSlot('body', [
      _frNeedle,
      _frNeedleLight,
      _frNeedleDark,
      _fmShade,
      _flDeep,
      _flDeepLight,
      _fmBush,
      _fmFern,
      _fmFernLight,
    ]),
    ColourSlot('trim', [_frBark, _frBarkDark]),
  ],
  'ntfCedarGrove': _frCedarSlots,
  'ntfRockFace': _fmRockSlots,
  'ntfRockFaceShort': _fmRockSlots,
  'ntfVerge': [
    ColourSlot('body', [_fmFern, _fmFernLight, _fmBush]),
    ColourSlot('accent', [_fmFlower]),
  ],
  'rdTunnelMouth': _fmTunnelSlots,
};
final _forestMassWays = <String, List<RoomColourway>>{
  'ntfCedarWall': _frCedarWays,
  'ntfCedarGrove': _frCedarWays,
  'ntfRockFace': _fmRockWays,
  'ntfRockFaceShort': _fmRockWays,
  'ntfVerge': [
    _way(
      'gold',
      'Gold bracken, blue flowers',
      body: 0xFFD8A83C,
      accent: 0xFF5C8CF0,
    ),
    _way(
      'teal',
      'Teal fern, yellow flowers',
      body: 0xFF2E9C8A,
      accent: 0xFFF2D03C,
    ),
    _way(
      'lilac',
      'Lilac heather, white flowers',
      body: 0xFF9C7CC8,
      accent: 0xFFF4F0E6,
    ),
  ],
  'rdTunnelMouth': _fmTunnelWays,
};
