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
//                    painted arch band, standing out of the hill it runs
//                    into: cut rock beside it, and over it a grass
//                    bank with bushes lying back to the hill's crest
//                    (a hump over and beside it whose flanks reach
//                    2.5 m past the piece's own cells each side, into
//                    the land the tunnel goes through); 2 m of tunnel
//                    behind it
//   rdTunnelBore     8 m of the tunnel: its lining, the hill over it
//                    (grass, bushes and young cedars on top, rock only
//                    low on its flanks), a row of lamps along its crown
//                    (a light)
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

/// How far the hill's bank stands over the portal's surround at a
/// mouth's front: from there it lies back up to its crest.
const _fmLip = 0.15;

/// The hump's height over [x] (its outline's).
double _fmHumpAt(double x) {
  for (var i = 0; i + 1 < _fmHump.length; i++) {
    final (xa, ya) = _fmHump[i];
    final (xb, yb) = _fmHump[i + 1];
    if (x >= xa && x <= xb) return ya + (yb - ya) * (x - xa) / (xb - xa);
  }
  return 0;
}

/// The hill the tunnel runs through from [z0] to [z1]: cut rock in
/// strata up its flanks (from 0.8 m under the ground), grass over its
/// shoulders and top; lumpy between its ends, which are plain so
/// sections meet.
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

  // (The way out from the outline at corner [i]: between its two
  // sides', so the hill's top is lit as one rounded slope.)
  Vector3 outAt(int i) {
    Vector3 side(int j) {
      final (xa, ya) = _fmHump[j];
      final (xb, yb) = _fmHump[j + 1];
      return Vector3(ya - yb, xb - xa, 0)..normalize();
    }

    final a = side(math.max(0, i - 1));
    final b = side(math.min(_fmHump.length - 2, i));
    return (a + b)..normalize();
  }

  // The hill's top and shoulders: one soft slope in the hillside's own
  // cover (grass worn to earth and stones in soft patches); the strip
  // under them the bank's, grass above and bare below, so the grass
  // comes down onto the cut rock unevenly.
  final top = MeshBuilder(), brow = MeshBuilder();
  for (var i = 3; i < _fmHump.length - 4; i++) {
    final isBrow = i == 3 || i == _fmHump.length - 5;
    final m = isBrow ? brow : top;
    // (The brow's upper side: the one nearer the middle.)
    final upper = i == 3 ? i + 1 : i;
    for (var s = 0; s < n; s++) {
      final v = <int>[];
      for (final (ss, ii) in [(s, i), (s, i + 1), (s + 1, i + 1), (s + 1, i)]) {
        final p = at(ss, ii);
        final o = outAt(ii);
        v.add(
          m.vertex(
            p.x,
            p.y,
            p.z,
            o.x,
            o.y,
            o.z,
            isBrow ? p.z / 8 : p.x / 8,
            isBrow ? (ii == upper ? 0.02 : 0.98) : p.z / 8,
          ),
        );
      }
      // (Wound to face out of the hill.)
      m
        ..triangle(v[0], v[2], v[1])
        ..triangle(v[0], v[3], v[2]);
    }
  }
  k.mesh(
    top.build(),
    0xFFFFFFFF,
    tex: 'nt_hill',
    alt: 'nt_hill',
    map: const TexMap.mesh(),
  );
  k.mesh(
    brow.build(),
    0xFFFFFFFF,
    tex: 'nt_hillbank',
    alt: 'nt_hillbank',
    map: const TexMap.mesh(),
  );
  for (var t = 0; t < 3; t++) {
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
    _frNature(k, g, Matrix4.identity(), _fmHumpTones[t], 'nt_rock');
  }
}

/// How wide the portal's surround is round the arch: a modest collar
/// of concrete, the hill's bank coming down to it all round.
const _fmCollar = 0.75;

/// The surround's outer outline, left to right over the top.
final _fmCollarLine = <(double, double)>[
  for (final (x, y) in _fmArch)
    if (y <= 3.2)
      (x + _fmCollar * x.sign, y)
    else
      () {
        final l = math.sqrt(x * x + (y - 3.2) * (y - 3.2));
        return (x + x / l * _fmCollar, y + (y - 3.2) / l * _fmCollar);
      }(),
];

/// The surround's top over [x] (its shoulder's height past its sides).
double _fmCollarAt(double x) {
  final line = [
    for (final p in _fmCollarLine)
      if (p.$2 >= 3.2) p,
  ];
  if (x <= line.first.$1) return line.first.$2;
  for (var i = 0; i + 1 < line.length; i++) {
    final (xa, ya) = line[i];
    final (xb, yb) = line[i + 1];
    if (x >= xa && x <= xb && xb > xa) {
      return ya + (yb - ya) * (x - xa) / (xb - xa);
    }
  }
  return line.last.$2;
}

/// How high the hill's bank stands at a mouth's front over [x]: just
/// over the surround ([_fmLip]), and never over the hill itself.
double _fmBankAt(double x) {
  // (Its foot uneven: the earth hangs lower here, stands higher there.)
  final i = (x * 1.2).floor();
  final f = x * 1.2 - i;
  final wave = _flHash(i, 57) * (1 - f) + _flHash(i + 1, 57) * f;
  return math.min(_fmHumpAt(x), _fmCollarAt(x) + _fmLip + 0.45 * wave);
}

/// Where a mouth's bank and front are cut across: at each corner of the
/// hill's outline and of the surround's.
List<double> _fmBankCuts() {
  final half = _fmCollarLine.last.$1;
  final xs = <double>{
    for (final p in _fmHump) p.$1,
    for (final p in _fmCollarLine) p.$1,
    -half,
    half,
  }.toList()..sort();
  final cuts = [
    for (var i = 0; i < xs.length; i++)
      if (i == 0 || xs[i] - xs[i - 1] > 1e-6) xs[i],
  ];
  // (No stretch over half a metre: the bank rolls softly.)
  return [
    for (var i = 0; i < cuts.length; i++) ...[
      if (i > 0)
        for (var j = 1, n = ((cuts[i] - cuts[i - 1]) / 0.5).ceil(); j < n; j++)
          cuts[i - 1] + (cuts[i] - cuts[i - 1]) * j / n,
      cuts[i],
    ],
  ];
}

const _fmEarth = 0xFF9C7A54;

/// The rows a mouth's bank is cut into from the hill behind to its
/// front.
const _fmBankRows = 6;

/// Smooth noise over ([x], [z]) metres, a bump about [cell] m across.
double _fmRoll(double x, double z, double cell, int seed) {
  final fx = x / cell, fz = z / cell;
  final ix = fx.floor(), iz = fz.floor();
  double s(double t) => t * t * (3 - 2 * t);
  final tx = s(fx - ix), tz = s(fz - iz);
  double at(int a, int b) => _flHash(a * 31 + b * 57 + seed, seed);
  final near = at(ix, iz) * (1 - tx) + at(ix + 1, iz) * tx;
  final far = at(ix, iz + 1) * (1 - tx) + at(ix + 1, iz + 1) * tx;
  return near * (1 - tz) + far * tz;
}

/// A point of a mouth's bank over [x], [t] of the way from the hill
/// behind ([z0], the hill whole) to its front ([z1], just over the
/// surround): rolling softly between the two, as a hillside does,
/// swelling here and hollowed there, never in sharp lumps.
Vector3 _fmBankPoint(double x, double t, double z0, double z1) {
  final top = _fmHumpAt(x);
  final z = z0 + (z1 - z0) * t;
  // (None at its back, where it meets the hill, at its foot, where it
  // meets its lip over the surround, nor at its sides.)
  final hold =
      math.sin(t.clamp(0.0, 1.0) * math.pi) *
      ((8.0 - x.abs()) / 1.5).clamp(0.0, 1.0);
  final roll =
      0.55 * (_fmRoll(x, z, 2.6, 41) - 0.42) +
      0.2 * (_fmRoll(x, z, 1.1, 43) - 0.5);
  return Vector3(x, top + (_fmBankAt(x) - top) * t + roll * hold, z);
}

/// A mouth's hill from [z0] (the hill whole, as the tunnel behind it
/// has it) to its front at [z1]: a bank lying forward and down to just
/// over the portal's surround, rolling softly, lit as one slope; grass
/// at its top, worn to bare earth and stones toward its foot along a
/// wandering, frayed line (the hillside's own texture, not blocks of
/// colour); past the surround's sides it comes down onto the hill's cut
/// rock. So the hill reads as a hillside the road goes into, not a
/// block with a hole in it.
void _fmBank(ShapeKit k, double z0, double z1) {
  final xs = _fmBankCuts();
  final m = MeshBuilder();
  Vector3 at(int i, int r) => _fmBankPoint(xs[i], r / _fmBankRows, z0, z1);
  final index = <List<int>>[];
  for (var i = 0; i < xs.length; i++) {
    final row = <int>[];
    for (var r = 0; r <= _fmBankRows; r++) {
      final p = at(i, r);
      // (Its slope there, from its neighbours: lit smoothly across.)
      final ax =
          at(math.min(xs.length - 1, i + 1), r) - at(math.max(0, i - 1), r);
      final ar =
          at(i, math.min(_fmBankRows, r + 1)) - at(i, math.max(0, r - 1));
      var nn = ar.cross(ax);
      if (nn.length < 1e-9) nn = Vector3(0, 1, 1);
      if (nn.y + nn.z < 0) nn = -nn;
      nn.normalize();
      row.add(
        m.vertex(
          p.x,
          p.y,
          p.z,
          nn.x,
          nn.y,
          nn.z,
          p.x / 8,
          0.02 + 0.96 * r / _fmBankRows,
        ),
      );
    }
    index.add(row);
  }
  for (var i = 0; i + 1 < xs.length; i++) {
    for (var r = 0; r < _fmBankRows; r++) {
      final a = index[i][r], b = index[i + 1][r];
      final c = index[i + 1][r + 1], d = index[i][r + 1];
      // (Wound to face up and forward.)
      final pa = at(i, r), pb = at(i + 1, r), pd = at(i, r + 1);
      final face = (pb - pa).cross(pd - pa);
      if (face.y + face.z >= 0) {
        m
          ..triangle(a, b, c)
          ..triangle(a, c, d);
      } else {
        m
          ..triangle(a, c, b)
          ..triangle(a, d, c);
      }
    }
  }
  k.mesh(
    m.build(),
    0xFFFFFFFF,
    tex: 'nt_hillbank',
    alt: 'nt_hillbank',
    map: const TexMap.mesh(),
  );
}

/// What grows on the hill over the tunnel: low bushes ([bushes]: x, z,
/// radius, height), rocks showing through ([rocks]: the same) and
/// young cedars ([cedars]: x, z, height, seed), each
/// rooted in the hump at its own height ([bank]: on a mouth's bank,
/// which comes down to the portal's top at z 0.6 from the crest at -1).
void _fmHumpGrowth(
  ShapeKit k, {
  List<(double, double, double, double)> bushes = const [],
  List<(double, double, double, int)> cedars = const [],
  List<(double, double, double, double)> rocks = const [],
  bool bank = false,
}) {
  final n = NtKit(k);
  double ground(double x, double z) => bank
      ? _fmBankPoint(x, ((z + 1) / 1.6).clamp(0.0, 1.0), -1, 0.6).y
      : _fmHumpAt(x);
  // (Rocks showing through: low, squat, sunk in the hill.)
  for (final (x, z, r, h) in rocks) {
    final zc = z;
    final y = ground(x, z) - (bank ? 0.04 : 0.25);
    final warm = ((x * 10 + z * 3).round()).isEven;
    n.skin(
      [
        NtRing(
          y - (bank ? 0.04 : 0.14),
          r * (bank ? 0.6 : 0.9),
          _fmRockDark,
          cx: x,
          cz: zc,
          tex: 'nt_rock',
        ),
        NtRing(
          y + h * 0.5,
          r,
          warm ? _fmRockWarm : _fmRock,
          cx: x,
          cz: zc,
          rough: 0.08,
          tex: 'nt_rock',
        ),
        NtRing(
          y + h,
          r * 0.55,
          _fmRock,
          cx: x + r * 0.15,
          cz: zc,
          turn: 0.5,
          rough: 0.08,
          tex: 'nt_rock',
        ),
      ],
      5,
      seed: (x * 13 + z * 5).round() + 80,
      apex: y + h * 1.12,
      smooth: true,
    );
  }
  for (final (x, z, r, h) in bushes) {
    final zc = z;
    final y = ground(x, z) - (bank ? 0.0 : 0.12);
    n.skin(
      [
        NtRing(
          y - (bank ? 0.04 : 0.14),
          r * (bank ? 0.55 : 0.8),
          _fmBush,
          cx: x,
          cz: zc,
          tex: 'nt_leaf',
        ),
        NtRing(y + h * 0.35, r, _fmBush, cx: x, cz: zc, tex: 'nt_leaf'),
        NtRing(
          y + h * 0.8,
          r * 0.62,
          _fmFern,
          cx: x,
          cz: zc,
          turn: 0.5,
          tex: 'nt_leaf',
        ),
      ],
      6,
      seed: (x * 10 + z * 7).round() + 60,
      apex: y + h,
      smooth: true,
    );
  }
  for (final (x, z, h, seed) in cedars) {
    _frCedarAt(
      n,
      x,
      z,
      h,
      seed,
      spread: 1.25,
      sides: 5,
      root: 0.8,
      base: _fmHumpAt(x) - 0.15,
    );
  }
  n.done();
}

/// The hill's front at [z] looking +z, round a portal's surround: the
/// bank's lip of earth over the surround ([rock] false), or the cut
/// rock beside it, down to under the ground ([rock] true).
AgGeo _fmFlanks(double z, {required bool rock}) {
  final g = AgGeo();
  final half = _fmCollarLine.last.$1;
  final xs = _fmBankCuts();
  for (var i = 0; i + 1 < xs.length; i++) {
    final xa = xs[i], xb = xs[i + 1];
    final beside = (xa + xb) / 2 < -half || (xa + xb) / 2 > half;
    if (beside != rock) continue;
    final a = Vector3(xa, _fmBankAt(xa), z);
    final b = Vector3(xb, _fmBankAt(xb), z);
    final c = Vector3(xb, beside ? -0.8 : _fmCollarAt(xb), z);
    final d = Vector3(xa, beside ? -0.8 : _fmCollarAt(xa), z);
    if (a.y - d.y < 1e-6 && b.y - c.y < 1e-6) continue;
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

/// The surround's own thickness from [z0] to [z1]: round its outline,
/// from under the ground.
AgGeo _fmPortalEdge(double z0, double z1) {
  final g = AgGeo();
  final corners = [
    (_fmCollarLine.first.$1, -0.8),
    ..._fmCollarLine,
    (_fmCollarLine.last.$1, -0.8),
  ];
  for (var i = 0; i + 1 < corners.length; i++) {
    final (xa, ya) = corners[i];
    final (xb, yb) = corners[i + 1];
    if ((xa - xb).abs() + (ya - yb).abs() < 1e-9) continue;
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
  _geo(
    k,
    _fmFace(1.0, 1, band: _fmCollar),
    Matrix4.identity(),
    _fmPortal,
    'concrete',
  );
  _geo(k, _fmFace(1.02, 1, band: 0.4), Matrix4.identity(), _fmBand, 'enamel');
  _geo(k, _fmPortalEdge(0.6, 1.0), Matrix4.identity(), _fmPortal, 'concrete');
  _fmLiningRun(k, -1, 1);
  _fmBank(k, -1, 0.6);
  _frNature(
    k,
    _fmFlanks(0.6, rock: false),
    Matrix4.identity(),
    _fmEarth,
    'nt_rock',
  );
  _frNature(
    k,
    _fmFlanks(0.6, rock: true),
    Matrix4.identity(),
    _fmRockDark,
    'nt_rock',
  );
  // (What grows along the bank's top, where the hill levels: a clump
  // here, one alone there, big and small. None down the steep bank
  // itself: what is sunk in a steep slope would draw through it.)
  _fmHumpGrowth(
    k,
    bank: true,
    bushes: const [
      (-5.4, -1.0, 0.42, 0.55),
      (-4.5, -1.0, 0.7, 1.05),
      (-3.8, -1.0, 0.36, 0.5),
      (-1.2, -1.0, 0.5, 0.7),
      (0.7, -1.0, 0.8, 1.15),
      (1.6, -1.0, 0.38, 0.5),
      (4.2, -1.0, 0.6, 0.9),
    ],
    rocks: const [(2.9, -1.0, 0.5, 0.4), (-2.7, -1.0, 0.36, 0.3)],
  );
}

/// 8 m of tunnel along z, lamps along its crown.
void _fmTunnelBore(ShapeKit k) {
  _fmLiningRun(k, -4, 4);
  _fmHull(k, -4, 4);
  // (The hill's own cover, as a hillside grows it: young cedars of
  // every size where they took, off its crest's line; bushes in clumps
  // and alone; rocks showing through.)
  _fmHumpGrowth(
    k,
    bushes: const [
      (-5.1, -2.9, 0.75, 1.1),
      (-4.4, -2.3, 0.45, 0.6),
      (3.4, -3.3, 0.6, 0.85),
      (-3.2, 1.2, 0.4, 0.55),
      (5.2, 0.4, 0.8, 1.15),
      (4.5, 1.1, 0.42, 0.6),
      (1.1, 3.3, 0.55, 0.8),
      (-5.6, 2.7, 0.5, 0.7),
    ],
    rocks: const [(0.9, -2.0, 0.7, 0.45), (3.9, 2.6, 0.5, 0.35)],
    cedars: const [
      (-2.3, -2.6, 6.2, 71),
      (-1.2, -1.7, 3.4, 83),
      (2.7, -0.2, 4.6, 73),
      (-0.3, 2.4, 5.4, 79),
      (4.1, -2.2, 3.0, 89),
    ],
  );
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
    _fmHumpTop + 0.4,
    _fmTunnelMouth,
  ),
  RoomObjectType(
    'rdTunnelBore',
    'Tunnel section',
    'Forest',
    22,
    16,
    _fmHumpTop + 6.0,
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
