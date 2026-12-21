part of 'street_objects.dart';

// The beach town set's props (master list step 10b, from the owner's 18
// beach photos, 2026-12-21: the low-poly beach kits' umbrellas, loungers,
// towels, boards stuck in the sand, life rings, net, sandcastles,
// starfish and shells; the Dreamcast-era beaches' white sand and bright
// cloth), group `Beach`, built fresh in the suite's own chunky style:
//   bcUmbrella      a beach umbrella: eight panels in two colours, a
//                   pointed valance, the pole with its tilt collar
//   bcUmbrellaStraw a straw umbrella: a thatch cone with a ragged fringe
//                   on a wooden pole, bound with rope at the top
//   bcDeckChair     a folding deck chair: wooden frame, a cloth sling in
//                   three bands
//   bcSunbed        a sun lounger: a slatted frame on four legs, its back
//                   raised, a cushion on it
//   bcTowel         a beach towel lying flat, striped across, one end
//                   rolled as a pillow
//   bcBlanket       a beach blanket: a big checked square with a border
//   bcSurfLong      a longboard stuck tail-down in the sand
//   bcSurfShort     a shortboard stuck nose-down, its swallow tail and
//                   three fins up
//   bcLifeRingPost  a life ring hanging on a post with its coiled line
//   bcLifeRing      a life ring lying on the sand
//   bcVolleyNet     a volleyball net: two posts with pads, the net's
//                   cords and bands, guy lines to pegs
//   bcSandcastle    a little sandcastle of bucket towers with a flag, its
//                   bucket and spade beside it
//   bcSandFort      a sand fort: walls with crenels, four corner towers
//                   and a keep, a flag, shells pressed in
//   bcStarfish      a starfish lying on the sand, its bumps in rows
//   bcShells        a few shells: a scallop, a spiral conch, a clam
//   bcCoconuts      fallen coconuts, one split open
// Covers (the towel, the blanket) lie along the ground (build.dart's
// drape). No words, logos or numbers anywhere: stripes, checks and bands.

// ------------------------------------------------------------- helpers

/// A flat sheet facing up at [y] from ([x0], [z0]) to ([x1], [z1]) in
/// [nx] × [nz] squares (small squares, so it can lie along the ground).
void _sheet(
  ShapeKit k,
  double x0,
  double z0,
  double x1,
  double z1,
  double y,
  int nx,
  int nz,
  int c,
  String tile, {
  double rep = 0.4,
}) {
  final g = AgGeo();
  final up = Vector3(0, 1, 0);
  for (var i = 0; i < nx; i++) {
    for (var j = 0; j < nz; j++) {
      final xa = x0 + (x1 - x0) * i / nx, xb = x0 + (x1 - x0) * (i + 1) / nx;
      final za = z0 + (z1 - z0) * j / nz, zb = z0 + (z1 - z0) * (j + 1) / nz;
      g.quad(
        Vector3(xa, y, za),
        Vector3(xb, y, za),
        Vector3(xb, y, zb),
        Vector3(xa, y, zb),
        (xa / rep, za / rep),
        (xb / rep, za / rep),
        (xb / rep, zb / rep),
        (xa / rep, zb / rep),
        up,
      );
    }
  }
  _geo(k, g, Matrix4.identity(), c, tile);
}

/// A square beam from [a] to [b], [r] out from its middle line.
void _beam(ShapeKit k, Vector3 a, Vector3 b, double r, int c, String tile) =>
    _tube(k, [a, b], r, c, tile, sides: 4);

/// Part of a ring round [centre] in the plane of units [u] and [v], [big]
/// out to its tube's middle, [r] thick, from angle [a0] to [a1].
void _arc(
  ShapeKit k,
  Vector3 centre,
  Vector3 u,
  Vector3 v,
  double big,
  double r,
  double a0,
  double a1,
  int c,
  String tile, {
  int steps = 3,
}) => _tube(
  k,
  [
    for (var s = 0; s <= steps; s++)
      () {
        final a = a0 + (a1 - a0) * s / steps;
        return centre + u * (math.cos(a) * big) + v * (math.sin(a) * big);
      }(),
  ],
  r,
  c,
  tile,
  caps: false,
);

/// A life ring round [centre] (its face along [n]): eight bands turn
/// about in [a] and [b].
void _lifeRing(ShapeKit k, Vector3 centre, Vector3 u, Vector3 v, int a, int b) {
  // (One torus cut in bands: every band's ends the same hexagon as its
  // neighbour's, so no faces cross at the joints.)
  const big = 0.25, r = 0.075, sides = 6, steps = 2;
  final n = u.cross(v)..normalize();
  Vector3 at(double t, double s) {
    final out = u * math.cos(t) + v * math.sin(t);
    return centre + out * (big + r * math.cos(s)) + n * (r * math.sin(s));
  }

  for (var i = 0; i < 8; i++) {
    final g = AgGeo();
    for (var j = 0; j < steps; j++) {
      final t0 = (i * steps + j) * math.pi / (4 * steps);
      final t1 = t0 + math.pi / (4 * steps);
      for (var q = 0; q < sides; q++) {
        final s0 = q * 2 * math.pi / sides, s1 = s0 + 2 * math.pi / sides;
        final tm = (t0 + t1) / 2, sm = (s0 + s1) / 2;
        final mid = centre + (u * math.cos(tm) + v * math.sin(tm)) * big;
        g.quad(
          at(t0, s0),
          at(t1, s0),
          at(t1, s1),
          at(t0, s1),
          (t0 * big, s0 * r),
          (t1 * big, s0 * r),
          (t1 * big, s1 * r),
          (t0 * big, s1 * r),
          at(tm, sm) - mid,
        );
      }
    }
    _geo(k, g, Matrix4.identity(), i.isEven ? a : b, 'plastic');
  }
}

// ------------------------------------------------------------- umbrellas

const _umA = 0xFFF2F0EA, _umB = 0xFFE8436A, _umPole = 0xFFF2F0EA;
const _umTop = 0xFF2E86C8;

/// The beach umbrella (the beach kits' striped umbrellas): eight panels
/// in two colours over the pole, a pointed valance round the rim, a
/// collar at the tilt joint and a knob on top.
void _umbrella(ShapeKit k) {
  const rim = 1.9, rise = 0.36, r = 1.05, flap = 0.1;
  _lathe(
    k,
    const [(0, 0), (0, 0.022), (rim + rise, 0.022), (rim + rise, 0)],
    _umPole,
    'enamel',
    seg: 6,
  );
  // (The tilt collar.)
  _lathe(
    k,
    const [(1.18, 0.022), (1.18, 0.034), (1.26, 0.034), (1.26, 0.022)],
    _umTop,
    'plastic',
    seg: 6,
  );
  final apex = Vector3(0, rim + rise, 0);
  final ga = AgGeo(), gb = AgGeo();
  for (var i = 0; i < 8; i++) {
    final g = i.isEven ? ga : gb;
    final a0 = i * math.pi / 4, a1 = (i + 1) * math.pi / 4;
    final p0 = Vector3(r * math.sin(a0), rim, r * math.cos(a0));
    final p1 = Vector3(r * math.sin(a1), rim, r * math.cos(a1));
    final am = (a0 + a1) / 2;
    final out = Vector3(math.sin(am), 0, math.cos(am));
    final up = Vector3(0, 1, 0) + out * (rise / r);
    // (Its top, and its underside 12 mm under it.)
    g.tri(apex, p0, p1, (0.5, 0), (0, 1), (1, 1), up);
    final dn = Vector3(0, -0.012, 0);
    g.tri(apex + dn, p0 + dn, p1 + dn, (0.5, 0), (0, 1), (1, 1), -up);
    // (The valance: a flap from the rim down to a point, both faces.)
    final low = Vector3(0, -flap, 0);
    final tip = (p0 + p1) * 0.5 + Vector3(0, -flap * 1.6, 0);
    for (final (o, side) in [(Vector3.zero(), out), (out * -0.008, -out)]) {
      g.quad(
        p0 + o,
        p1 + o,
        p1 + low + o,
        p0 + low + o,
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        side,
      );
      g.tri(p0 + low + o, p1 + low + o, tip + o, (0, 0), (1, 0), (
        0.5,
        1,
      ), side);
    }
  }
  _geo(k, ga, Matrix4.identity(), _umA, 'taffeta_smooth');
  _geo(k, gb, Matrix4.identity(), _umB, 'taffeta_smooth');
  _lathe(
    k,
    const [
      (rim + rise - 0.01, 0),
      (rim + rise - 0.01, 0.03),
      (rim + rise + 0.04, 0.04),
      (rim + rise + 0.09, 0),
    ],
    _umTop,
    'plastic',
    seg: 6,
  );
}

const _stThatch = 0xFFD8B46A, _stPole = 0xFF9A6A44, _stRope = 0xFFE8D2A0;

/// The straw umbrella (the island kit's thatched umbrella): a cone of
/// thatch with its fringe hanging in ragged points, its underside, a
/// wooden pole bound with rope under the cone.
void _umbrellaStraw(ShapeKit k) {
  const rim = 2.0, rise = 0.55, r = 1.15, n = 10;
  _lathe(
    k,
    const [(0, 0), (0, 0.06), (rim + 0.2, 0.05), (rim + 0.2, 0)],
    _stPole,
    'np_bark',
    seg: 6,
  );
  _lathe(
    k,
    const [(1.72, 0.05), (1.72, 0.068), (1.86, 0.068), (1.86, 0.05)],
    _stRope,
    'np_bark',
    seg: 6,
  );
  // The cone: up from the rim to its point, its underside 2 cm under it.
  _lathe(
    k,
    const [(rim, r), (rim + rise * 0.55, r * 0.5), (rim + rise, 0)],
    _stThatch,
    'np_thatch',
    seg: n,
  );
  _lathe(
    k,
    const [
      (rim + rise - 0.03, 0),
      (rim + 0.2, r * 0.62),
      (rim - 0.02, r - 0.02),
    ],
    _stThatch,
    'np_thatch',
    seg: n,
  );
  // The fringe: a ragged point down from each step of the rim, both
  // faces.
  final g = AgGeo();
  const steps = n * 2;
  for (var i = 0; i < steps; i++) {
    final a0 = i * 2 * math.pi / steps, a1 = (i + 1) * 2 * math.pi / steps;
    // (On the cone's rim: the lathe's own corners every other step.)
    Vector3 at(double a) {
      final f =
          math.cos(math.pi / n) /
          math.cos((a % (2 * math.pi / n)) - math.pi / n);
      return Vector3(r * f * math.cos(a), rim, r * f * math.sin(a));
    }

    final p0 = at(a0), p1 = at(a1);
    final am = (a0 + a1) / 2;
    final out = Vector3(math.cos(am), 0, math.sin(am));
    final drop = i % 3 == 0 ? 0.24 : (i.isEven ? 0.18 : 0.14);
    final tip = (p0 + p1) * 0.5 + out * 0.03 + Vector3(0, -drop, 0);
    g.tri(p0, p1, tip, (0, 0), (1, 0), (0.5, 1), out);
    final i0 = out * -0.006;
    g.tri(p0 + i0, p1 + i0, tip + i0, (0, 0), (1, 0), (0.5, 1), -out);
  }
  _geo(k, g, Matrix4.identity(), _stThatch, 'np_thatch');
}

// ------------------------------------------------------------- loungers

const _dcCloth = 0xFF2E86C8, _dcBand = 0xFFF2F0EA, _dcWood = 0xFFC8955A;

/// The folding deck chair (the beach kit's blue chairs): its frame of
/// square wooden rails (the long pair from the ground at the front up to
/// the top of the back, the back legs, the seat's front bar and legs)
/// and the cloth slung between its top bar and its front bar, in three
/// bands. Sat in facing +z.
void _deckChair(ShapeKit k) {
  const x = 0.27, r = 0.018;
  for (final s in const [-1.0, 1.0]) {
    // (The long rail; the back leg; the front leg up to the seat bar.)
    _beam(
      k,
      Vector3(s * x, 0.02 + r, 0.52),
      Vector3(s * x, 0.95 - r, -0.46),
      r,
      _dcWood,
      'board',
    );
    _beam(
      k,
      Vector3(s * (x - 0.04), 0.6, -0.2),
      Vector3(s * (x - 0.04), 0.02 + r, -0.56),
      r,
      _dcWood,
      'board',
    );
    _beam(
      k,
      Vector3(s * (x - 0.04), 0.02 + r, 0.24),
      Vector3(s * (x - 0.04), 0.42 - r - 0.001, 0.28),
      r,
      _dcWood,
      'board',
    );
  }
  // (Little feet under the three rails that reach the ground.)
  for (final s in const [-1.0, 1.0]) {
    for (final (fx, z) in const [
      (x, 0.52),
      (x - 0.04, -0.56),
      (x - 0.04, 0.24),
    ]) {
      _box(k, 0.045, 0.02, 0.06, _dcWood, s * fx, 0.01, z, tile: 'board');
    }
  }
  // The bars across: the top, the seat's front, a foot bar.
  for (final (y, z) in const [(0.93, -0.44), (0.42, 0.28), (0.1, 0.42)]) {
    _beam(
      k,
      Vector3(-x + 0.02, y, z),
      Vector3(x - 0.02, y, z),
      r,
      _dcWood,
      'board',
    );
  }
  // The sling: from the top bar's front down, sagging, to the seat bar's
  // back (touching them, never through them).
  final path = [
    Vector3(0, 0.93, -0.44 + r + 0.005),
    Vector3(0, 0.62, -0.3),
    Vector3(0, 0.3, -0.1),
    Vector3(0, 0.24, 0.08),
    Vector3(0, 0.42, 0.28 - r - 0.005),
  ];
  const w = 0.2;
  for (final (x0, x1, c) in const [
    (-w, -w / 3, _dcCloth),
    (-w / 3, w / 3, _dcBand),
    (w / 3, w, _dcCloth),
  ]) {
    final g = AgGeo();
    for (var i = 0; i + 1 < path.length; i++) {
      final a = path[i], b = path[i + 1];
      final along = b - a;
      final up = Vector3(0, along.z, -along.y)..normalize();
      if (up.y < 0) up.negate();
      for (final (o, side) in [(Vector3.zero(), up), (up * -0.008, -up)]) {
        g.quad(
          Vector3(x0, a.y, a.z) + o,
          Vector3(x1, a.y, a.z) + o,
          Vector3(x1, b.y, b.z) + o,
          Vector3(x0, b.y, b.z) + o,
          (x0 / 0.4, i / 2),
          (x1 / 0.4, i / 2),
          (x1 / 0.4, (i + 1) / 2),
          (x0 / 0.4, (i + 1) / 2),
          side,
        );
      }
    }
    _geo(k, g, Matrix4.identity(), c, 'denim_seam');
  }
}

const _sbFrame = 0xFFF2F0EA, _sbPad = 0xFF3AC0B4, _sbPipe = 0xFFF2A23A;
const _sbLeg = 0xFF8A9098;

/// The sun lounger (a resort's poolside and beach loungers): a frame of
/// side rails on four legs, slats across, its back raised, a cushion
/// along it with piping, lain on facing up the back.
void _sunbed(ShapeKit k) {
  const hw = 0.33, y = 0.3, back = -0.25;
  // The frame's rails and legs.
  for (final s in const [-1.0, 1.0]) {
    _box(k, 0.04, 0.06, 1.2, _sbFrame, s * hw, y, 0.35, tile: 'plastic');
    for (final z in const [0.88, -0.2]) {
      _box(
        k,
        0.05,
        y - 0.03,
        0.05,
        _sbLeg,
        s * (hw - 0.01),
        (y - 0.03) / 2,
        z,
        tile: 'silver_chrome',
      );
    }
  }
  _box(k, hw * 2 + 0.04, 0.06, 0.04, _sbFrame, 0, y, 0.97, tile: 'plastic');
  // The slats.
  for (var i = 0; i < 6; i++) {
    _box(
      k,
      hw * 2 - 0.04,
      0.02,
      0.1,
      _sbFrame,
      0,
      y + 0.04,
      0.88 - i * 0.2,
      tile: 'plastic',
    );
  }
  // The cushion on the flat part (clear of the back's), its piping along
  // the sides.
  _box(
    k,
    hw * 2 - 0.06,
    0.07,
    1.06,
    _sbPad,
    0,
    y + 0.085,
    0.41,
    tile: 'denim_seam',
  );
  for (final s in const [-1.0, 1.0]) {
    _box(
      k,
      0.02,
      0.02,
      1.06,
      _sbPipe,
      s * (hw - 0.02),
      y + 0.12,
      0.41,
      tile: 'plastic',
    );
  }
  // The raised back: its frame and its cushion, tilted up behind.
  const tilt = 0.85, len = 0.8;
  final cz = back - math.cos(tilt) * len / 2, cy = y + math.sin(tilt) * len / 2;
  final n = Vector3(0, math.cos(tilt), math.sin(tilt));
  // (Its rails hinged beside the flat rails, not into them; a prop leg
  // each side from the sand up beside the back rail.)
  const bx = hw + 0.041;
  for (final s in const [-1.0, 1.0]) {
    _box(
      k,
      0.04,
      0.05,
      len,
      _sbFrame,
      s * bx,
      cy,
      cz,
      tile: 'plastic',
      turnX: tilt,
    );
    final px = s * (bx + 0.038);
    final side = Vector3(px, cy, cz);
    _beam(k, Vector3(px, 0.015, -0.05), side, 0.015, _sbLeg, 'silver_chrome');
  }
  final pc = Vector3(0, cy, cz) + n * 0.065;
  _box(
    k,
    hw * 2 - 0.06,
    0.07,
    len - 0.04,
    _sbPad,
    pc.x,
    pc.y,
    pc.z,
    tile: 'denim_seam',
    turnX: tilt,
  );
  for (final s in const [-1.0, 1.0]) {
    final pp = Vector3(s * (hw - 0.02), cy, cz) + n * 0.1;
    _box(
      k,
      0.02,
      0.02,
      len - 0.04,
      _sbPipe,
      pp.x,
      pp.y,
      pp.z,
      tile: 'plastic',
      turnX: tilt,
    );
  }
}

// ------------------------------------------------------------- towels

const _twA = 0xFFF2789C, _twB = 0xFFFFE07A, _twEdge = 0xFF3AB0E0;

/// The beach towel lying flat (the beach kits' towels): 0.8 × 1.7 m,
/// striped across in two colours with a border band at each end, its
/// head end rolled into a pillow. A covering: it lies along the ground.
void _towel(ShapeKit k) {
  const hw = 0.4, z0 = -0.85, z1 = 0.62, y = 0.012;
  // The flat part: the foot's border band, then stripes.
  _sheet(k, -hw, 0.78, hw, z1 + 0.23, y, 3, 1, _twEdge, 'jersey_brushed_brown');
  const n = 7;
  const step = (0.78 - z0) / n;
  for (var i = 0; i < n; i++) {
    _sheet(
      k,
      -hw,
      z0 + i * step,
      hw,
      z0 + (i + 1) * step,
      y,
      3,
      1,
      i.isEven ? _twA : _twB,
      'jersey_brushed_brown',
    );
  }
  // The roll at the head end, lying across, on the towel.
  const rr = 0.07;
  final at =
      Matrix4.translation(Vector3(0, y + rr, z0 + rr)) *
      Matrix4.rotationZ(math.pi / 2);
  _lathe(
    k,
    const [(-hw, 0), (-hw, rr), (hw, rr), (hw, 0)],
    _twEdge,
    'jersey_brushed_brown',
    seg: 8,
    at: at,
  );
}

const _bkA = 0xFF6A4AB8, _bkB = 0xFF9EE6C8, _bkEdge = 0xFFF26A3A;

/// The beach blanket: a 1.6 m square checked in two colours (eight
/// squares a side) inside a border band. A covering.
void _blanket(ShapeKit k) {
  const h = 0.8, y = 0.012, b = 0.1;
  // The border: four bands round it.
  _sheet(k, -h, -h, h, -h + b, y, 8, 1, _bkEdge, 'denim_blue');
  _sheet(k, -h, h - b, h, h, y, 8, 1, _bkEdge, 'denim_blue');
  _sheet(k, -h, -h + b, -h + b, h - b, y, 1, 7, _bkEdge, 'denim_blue');
  _sheet(k, h - b, -h + b, h, h - b, y, 1, 7, _bkEdge, 'denim_blue');
  const n = 7, s = (2 * (h - b)) / n;
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      final x0 = -h + b + i * s, z0 = -h + b + j * s;
      _sheet(
        k,
        x0,
        z0,
        x0 + s,
        z0 + s,
        y,
        1,
        1,
        (i + j).isEven ? _bkA : _bkB,
        'denim_blue',
      );
    }
  }
}

// ------------------------------------------------------------- boards

const _sfDeck = 0xFF3AB0E0, _sfStripe = 0xFFF2F0EA, _sfNose = 0xFFF26A9C;

/// A board's half width at [t] of its length from its tail (0) to its
/// nose (1), [wide] at its widest: a round nose and a squared-off tail,
/// or for [swallow] a pointed nose and a wider tail.
double _boardHalf(double t, double wide, bool swallow) => swallow
    ? wide / 2 * math.pow(math.sin(math.pi * (0.16 + t * 0.84)), 0.7)
    : wide / 2 * math.pow(math.sin(math.pi * (0.22 + t * 0.78)), 0.5);

/// A board's outline standing up (x across, y up from its foot), [len]
/// long: its tail at the foot, or for [noseDown] its nose; a [swallow]
/// tail has its notch.
List<AgP> _boardOutline(
  double len,
  double wide, {
  bool swallow = false,
  bool noseDown = false,
}) {
  const n = 12;
  final side = <AgP>[
    for (var i = 0; i <= n; i++)
      (_boardHalf(i / n, wide, swallow), (noseDown ? 1 - i / n : i / n) * len),
  ];
  final pts = <AgP>[...side, for (final (x, y) in side.reversed) (-x, y)];
  if (swallow) {
    // (The swallow tail's notch, between its two points.)
    pts.insert(0, (0, noseDown ? len * 0.93 : len * 0.07));
  }
  // (No point twice: the nose's tip and a plain tail's middle.)
  final out = <AgP>[];
  for (final p in pts) {
    if (out.isEmpty ||
        (out.last.$1 - p.$1).abs() + (out.last.$2 - p.$2).abs() > 1e-6) {
      out.add(p);
    }
  }
  return out;
}

/// [o] with the part under [y0] cut away.
List<AgP> _clipAbove(List<AgP> o, double y0) {
  final out = <AgP>[];
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    final ain = a.$2 >= y0, bin = b.$2 >= y0;
    if (ain) out.add(a);
    if (ain != bin) {
      final t = (y0 - a.$2) / (b.$2 - a.$2);
      out.add((a.$1 + (b.$1 - a.$1) * t, y0));
    }
  }
  return out;
}

/// A board stuck in the sand (the owner's photo of boards standing in a
/// beach), [len] long with [buried] of it under the sand (cut off at
/// y = 0), leaning a little back, its deck facing +z: the board (its edge
/// bevelled), a stripe up its middle and a band across near its nose on
/// both faces; stuck [noseDown], its tail is up top with three fins on
/// its back.
void _board(
  ShapeKit k,
  double len,
  double wide,
  double buried, {
  bool swallow = false,
  bool noseDown = false,
}) {
  const thick = 0.07, lean = 0.12;
  // (Lifted so its back's foot edge, leaning, stays on the ground.)
  final at =
      Matrix4.translation(Vector3(0, thick / 2 * math.sin(lean), 0)) *
      Matrix4.rotationX(-lean);
  final o = _clipAbove([
    for (final (x, y) in _boardOutline(
      len,
      wide,
      swallow: swallow,
      noseDown: noseDown,
    ))
      (x, y - buried),
  ], 0);
  _geo(
    k,
    agPrism(o, -thick / 2, thick / 2, bevel: 0.015, back: true, rep: 0.4),
    at,
    _sfDeck,
    'enamel',
  );
  final top = len - buried;
  // (Its half width at height [y], in from the bevel.)
  double half(double y) {
    final t = (y + buried) / len;
    return _boardHalf(noseDown ? 1 - t : t, wide, swallow) - 0.02;
  }

  // The stripe and the nose band, on the deck and on the back, 2 mm off.
  final noseY = noseDown
      ? math.max(0.12, len * 0.14 - buried)
      : top - len * 0.2;
  final stripeTop = noseDown ? top - len * 0.1 : top - len * 0.08;
  for (final face in const [1.0, -1.0]) {
    final m =
        at *
        Matrix4.translation(Vector3(0, 0, face * (thick / 2 + 0.002))) *
        (face < 0 ? Matrix4.rotationY(math.pi) : Matrix4.identity());
    _mark(k, _rect(0, stripeTop / 2, 0.07, stripeTop), m, _sfStripe);
    _mark(
      k,
      _rect(0, noseY, half(noseY) * 2, 0.08),
      m * Matrix4.translation(Vector3(0, 0, 0.002)),
      _sfNose,
    );
  }
  if (noseDown) {
    // The fins near the tail, out of the back (-z): a middle one and two
    // smaller at the sides, swept toward the tail.
    for (final (x, s) in const [(0.0, 1.0), (-0.12, 0.8), (0.12, 0.8)]) {
      final fin = agPrism(
        [(0, -0.07 * s), (0, 0.07 * s), (0.11 * s, 0.11 * s)],
        -0.006,
        0.006,
        back: true,
        rep: 0.4,
      );
      _geo(
        k,
        fin,
        at *
            Matrix4.translation(Vector3(x, top - 0.22, -thick / 2)) *
            Matrix4.rotationY(math.pi / 2),
        _sfNose,
        'plastic',
      );
    }
  }
}

void _surfLong(ShapeKit k) => _board(k, 2.75, 0.56, 0.3);

void _surfShort(ShapeKit k) =>
    _board(k, 1.85, 0.5, 0.28, swallow: true, noseDown: true);

// ------------------------------------------------------------- life rings

const _lrA = 0xFFF2F0EA, _lrB = 0xFFE8434A, _lrPost = 0xFF2E86C8;
const _lrLine = 0xFFF2D27A;

/// The life ring on its post (the owner's beach photos: rings hung at
/// the water's edge): a square post with a cap, a hook and the ring
/// hanging on it, its line coiled over the hook.
void _lifeRingPost(ShapeKit k) {
  const top = 1.55;
  _box(k, 0.1, top, 0.1, _lrPost, 0, top / 2, -0.12, tile: 'enamel');
  _box(k, 0.14, 0.04, 0.14, _lrA, 0, top + 0.02, -0.12, tile: 'enamel');
  // The hook out of the post's front.
  _beam(
    k,
    Vector3(0, 1.32, -0.07),
    Vector3(0, 1.32, 0.02),
    0.015,
    _lrA,
    'silver_chrome',
  );
  // The ring hanging from it, face to the front.
  final c = Vector3(0, 1.32 - 0.25 - 0.075 + 0.015, 0.02 + 0.075 + 0.005);
  _lifeRing(k, c, Vector3(1, 0, 0), Vector3(0, 1, 0), _lrA, _lrB);
  // The line: a few loops over the hook, hanging behind the ring.
  for (var i = 0; i < 3; i++) {
    final r = 0.14 + i * 0.02;
    _arc(
      k,
      // (Over the hook, each loop clear of the next and of the ring.)
      Vector3(0, 1.344 - r, -0.03 + i * 0.018),
      Vector3(1, 0, 0),
      Vector3(0, 1, 0),
      r,
      0.008,
      0,
      2 * math.pi,
      _lrLine,
      'np_bark',
      steps: 10,
    );
  }
}

/// A life ring lying on the sand (its tube's flat underside on it).
void _lifeRingFlat(ShapeKit k) => _lifeRing(
  k,
  Vector3(0, 0.075 * 0.8660254, 0),
  Vector3(1, 0, 0),
  Vector3(0, 0, -1),
  _lrA,
  _lrB,
);

// ------------------------------------------------------------- net

const _vnPost = 0xFFF2F0EA, _vnPad = 0xFFE8436A, _vnNet = 0xFFF2F0EA;
const _vnBand = 0xFF2E86C8;

/// The volleyball net (the beach kit's net): two posts 7 m apart with
/// pads, the net's top band and side bands, its cords in a 25 cm mesh,
/// guy lines from each post's top to two pegs.
void _volleyNet(ShapeKit k) {
  const half = 3.5, top = 2.5, low = 1.55, r = 0.04;
  for (final s in const [-1.0, 1.0]) {
    // (The post below and above its pad: none of it inside the pad.)
    for (final p in const [
      [(0.0, r), (0.2, r)],
      [(1.4, r), (top, r), (top, 0.0)],
    ]) {
      _lathe(
        k,
        p,
        _vnPost,
        'enamel',
        seg: 6,
        at: Matrix4.translation(Vector3(s * half, 0, 0)),
      );
    }
    _lathe(
      k,
      const [(0.2, r), (0.2, 0.07), (1.4, 0.07), (1.4, r)],
      _vnPad,
      'plastic',
      seg: 6,
      at: Matrix4.translation(Vector3(s * half, 0, 0)),
    );
    // Guy lines from its top out to two pegs (inside its footprint).
    for (final z in const [-0.42, 0.42]) {
      final peg = Vector3(s * (half + 0.2), 0.02, z);
      // (From the post's side, not its middle.)
      final from = Vector3(s * half, top - 0.05, 0);
      final out = Vector3(peg.x - from.x, 0, peg.z - from.z)..normalize();
      final to = peg + Vector3(0, 0.028, 0);
      // (In five pieces: one long face sorts badly beside the pad.)
      final at = from + out * (r + 0.008);
      _tube(
        k,
        [for (var i = 0; i <= 5; i++) at + (to - at) * (i / 5)],
        0.006,
        _vnNet,
        'np_bark',
        sides: 4,
      );
      _box(k, 0.04, 0.04, 0.04, _vnPad, peg.x, 0.02, peg.z, tile: 'plastic');
    }
  }
  // The bands: along the top and the bottom, down each side.
  const x0 = -half + r + 0.1, x1 = half - r - 0.1;
  _box(k, x1 - x0, 0.07, 0.012, _vnBand, 0, top - 0.08, 0, tile: 'enamel');
  _box(k, x1 - x0, 0.03, 0.01, _vnBand, 0, low, 0, tile: 'enamel');
  for (final x in const [x0, x1]) {
    _box(
      k,
      0.03,
      top - 0.08 - low,
      0.01,
      _vnBand,
      x,
      (top - 0.08 + low) / 2,
      0,
      tile: 'enamel',
    );
  }
  // The cords: thin flat strips, both faces (one box each).
  const cell = 0.25;
  final nx = ((x1 - x0) / cell).floor();
  for (var i = 1; i < nx; i++) {
    final x = x0 + (x1 - x0) * i / nx;
    _box(
      k,
      0.008,
      top - 0.115 - low - 0.015,
      0.006,
      _vnNet,
      x,
      (top - 0.115 + low + 0.015) / 2,
      0,
      tile: 'mesh_white',
    );
  }
  for (var y = low + cell; y < top - 0.13; y += cell) {
    _box(k, x1 - x0 - 0.03, 0.008, 0.004, _vnNet, 0, y, 0, tile: 'mesh_white');
  }
}

// ------------------------------------------------------------- sand

const _sand = 0xFFF0DDB0, _bucket = 0xFFF2A23A, _spade = 0xFF3AB0E0;
const _flag = 0xFFE8436A;

/// A little flag [w] long, [h] tall, flying to +x from [at] (its top
/// corner on its stick), a face each side 2 mm off its middle.
void _pennant(ShapeKit k, Vector3 at, double w, double h) {
  _mark(
    k,
    [(0, 0), (w, -h / 2), (0, -h)],
    Matrix4.translation(at + Vector3(0, 0, 0.002)),
    _flag,
  );
  _mark(
    k,
    [(0, 0), (-w, -h / 2), (0, -h)],
    Matrix4.translation(at - Vector3(0, 0, 0.002)) * Matrix4.rotationY(math.pi),
    _flag,
  );
}

/// A bucket tower turned out of a bucket: wide at its foot (narrowing to
/// [taper] of it), its top ringed with the bucket's rim, at ([x], [z]) [h]
/// tall, [r] round.
void _bucketTower(
  ShapeKit k,
  double x,
  double z,
  double y0,
  double h,
  double r, {
  double taper = 0.8,
}) {
  _lathe(
    k,
    [
      (y0, 0),
      (y0, r),
      (y0 + h * 0.85, r * taper),
      (y0 + h * 0.85, r * (taper + 0.06)),
      (y0 + h, r * (taper + 0.06)),
      (y0 + h, 0),
    ],
    _sand,
    'plastic',
    seg: 7,
    at: Matrix4.translation(Vector3(x, 0, z)),
  );
}

/// The little sandcastle (the beach kits' sandcastles): a mound, three
/// bucket towers on it (the tallest with a flag on a stick), and its
/// bucket lying beside it with the spade.
void _sandcastle(ShapeKit k) {
  _lathe(
    k,
    const [(0, 0), (0, 0.31), (0.1, 0.28), (0.1, 0)],
    _sand,
    'plastic',
    seg: 8,
    at: Matrix4.translation(Vector3(-0.08, 0, -0.06)),
  );
  _bucketTower(k, -0.08, -0.06, 0.1, 0.2, 0.1);
  _bucketTower(k, 0.085, -0.125, 0.1, 0.16, 0.07);
  _bucketTower(k, -0.19, 0.1, 0.1, 0.13, 0.07);
  // The flag on the tallest.
  _beam(
    k,
    Vector3(-0.08, 0.3, -0.06),
    Vector3(-0.08, 0.46, -0.06),
    0.004,
    _dcWood,
    'board',
  );
  _pennant(k, Vector3(-0.076, 0.46, -0.06), 0.09, 0.05);
  // The bucket on its side, open toward +x, and the spade by it.
  final at =
      Matrix4.translation(Vector3(0.24, 0.085, 0.24)) *
      Matrix4.rotationZ(-math.pi / 2);
  _lathe(
    k,
    const [
      (0, 0),
      (0, 0.065),
      (0.15, 0.085),
      (0.15, 0.078),
      (0.012, 0.06),
      (0.012, 0),
    ],
    _bucket,
    'plastic',
    seg: 8,
    at: at,
  );
  // (Clear of the mound.)
  _box(
    k,
    0.03,
    0.012,
    0.26,
    _spade,
    -0.25,
    0.006,
    0.36,
    tile: 'plastic',
    turnY: 1.2,
  );
  _box(
    k,
    0.09,
    0.012,
    0.1,
    _spade,
    -0.418,
    0.006,
    0.425,
    tile: 'plastic',
    turnY: 1.2,
  );
}

/// The sand fort: walls round a square with crenels along their tops,
/// four round corner towers, a keep in the middle with a flag, shells
/// pressed into the walls' fronts.
void _sandFort(ShapeKit k) {
  const h = 0.62, wall = 0.22, th = 0.1, tower = 0.12;
  // (Each wall from tower to tower, its ends just clear of them: the
  // towers straight sided, so nothing runs into anything.)
  const run = 2 * (h - tower - 0.002);
  for (final (x, z, w, d) in const [
    (0.0, -h, run, th),
    (0.0, h, run, th),
    (-h, 0.0, th, run),
    (h, 0.0, th, run),
  ]) {
    _box(k, w, wall, d, _sand, x, wall / 2, z, tile: 'plastic');
    // (Crenels: blocks along its top.)
    final along = w > d;
    final len = along ? w : d;
    for (var t = -len / 2 + 0.09; t < len / 2 - 0.05; t += 0.14) {
      _box(
        k,
        along ? 0.07 : th,
        0.05,
        along ? th : 0.07,
        _sand,
        along ? x + t : x,
        wall + 0.025,
        along ? z : z + t,
        tile: 'plastic',
      );
    }
  }
  for (final (x, z) in const [(-h, -h), (h, -h), (-h, h), (h, h)]) {
    _bucketTower(k, x, z, 0, 0.34, tower, taper: 1);
  }
  // The keep.
  _box(k, 0.36, 0.36, 0.36, _sand, 0, 0.18, 0, tile: 'plastic');
  _bucketTower(k, 0, 0, 0.36, 0.2, 0.13);
  _beam(k, Vector3(0, 0.56, 0), Vector3(0, 0.74, 0), 0.005, _dcWood, 'board');
  _pennant(k, Vector3(0.005, 0.74, 0), 0.12, 0.06);
  // Shells pressed into the front wall.
  for (final x in const [-0.36, -0.12, 0.12, 0.36]) {
    _lathe(
      k,
      const [(0, 0), (0, 0.03), (0.012, 0)],
      _shellPink,
      'plastic',
      seg: 6,
      at:
          Matrix4.translation(Vector3(x, 0.12, h + th / 2 + 0.002)) *
          Matrix4.rotationX(math.pi / 2),
    );
  }
}

// ------------------------------------------------------------- shore finds

const _stBody = 0xFFF2783C, _stDots = 0xFFFFD08A;
const _shellPink = 0xFFF6B8C4, _shellCream = 0xFFF2E6CC;
const _shellSpiral = 0xFFE8A26A;

/// The starfish: five arms round a domed middle, lying flat, a row of
/// bumps along each arm.
void _starfish(ShapeKit k) {
  const arm = 0.16, inner = 0.05, thick = 0.03;
  final g = AgGeo();
  final mid = Vector3(0, thick, 0);
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5;
    final b0 = a - math.pi / 5, b1 = a + math.pi / 5;
    final tip = Vector3(math.sin(a) * arm, 0.006, math.cos(a) * arm);
    final l = Vector3(math.sin(b0) * inner, 0.006, math.cos(b0) * inner);
    final r = Vector3(math.sin(b1) * inner, 0.006, math.cos(b1) * inner);
    final ridge = Vector3(
      math.sin(a) * arm * 0.45,
      thick * 0.75,
      math.cos(a) * arm * 0.45,
    );
    final up = Vector3(0, 1, 0);
    g.tri(mid, l, ridge, (0, 0), (1, 0), (0.5, 1), up);
    g.tri(mid, ridge, r, (0, 0), (1, 0), (0.5, 1), up);
    g.tri(ridge, l, tip, (0, 0), (1, 0), (0.5, 1), up);
    g.tri(ridge, tip, r, (0, 0), (1, 0), (0.5, 1), up);
    // (Its edge down to the sand.)
    for (final (p, q) in [(l, tip), (tip, r)]) {
      g.quad(
        p,
        q,
        Vector3(q.x, 0, q.z),
        Vector3(p.x, 0, p.z),
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        Vector3(p.x + q.x, 0, p.z + q.z),
      );
    }
    // The bumps along the arm's ridge.
    for (final f in const [0.25, 0.5, 0.72]) {
      final y = thick * (1 - f * 0.55) + 0.004;
      _box(
        k,
        0.014,
        0.01,
        0.014,
        _stDots,
        math.sin(a) * arm * f,
        y,
        math.cos(a) * arm * f,
        tile: 'plastic',
        turnY: a,
      );
    }
  }
  _geo(k, g, Matrix4.identity(), _stBody, 'plastic');
}

/// A few shells: a ribbed scallop fan, a spiral conch lying on its side
/// and a small clam.
void _shells(ShapeKit k) {
  // The scallop: a fan of ribs from its hinge.
  final g = AgGeo();
  final hinge = Vector3(-0.08, 0.004, 0.06);
  const n = 7, r = 0.09;
  for (var i = 0; i < n; i++) {
    final a0 = -0.9 + 1.8 * i / n, a1 = -0.9 + 1.8 * (i + 1) / n;
    final am = (a0 + a1) / 2;
    final p0 = hinge + Vector3(math.sin(a0) * r, 0.004, -math.cos(a0) * r);
    final p1 = hinge + Vector3(math.sin(a1) * r, 0.004, -math.cos(a1) * r);
    final rib =
        hinge + Vector3(math.sin(am) * r * 0.9, 0.024, -math.cos(am) * r * 0.9);
    final up = Vector3(0, 1, 0);
    g.tri(hinge, p0, rib, (0, 0), (1, 0), (0.5, 1), up);
    g.tri(hinge, rib, p1, (0, 0), (1, 0), (0.5, 1), up);
    g.quad(
      p0,
      p1,
      Vector3(p1.x, 0, p1.z),
      Vector3(p0.x, 0, p0.z),
      (0, 0),
      (1, 0),
      (1, 1),
      (0, 1),
      Vector3(math.sin(am), 0, -math.cos(am)),
    );
    g.tri(p0, rib, p1, (0, 0), (0.5, 1), (
      1,
      0,
    ), Vector3(math.sin(am), 0.6, -math.cos(am)));
  }
  _geo(k, g, Matrix4.identity(), _shellPink, 'plastic');
  // The conch: a lathe lying along x, its spire stepped.
  _lathe(
    k,
    const [
      (0, 0),
      (0.0, 0.03),
      (0.05, 0.045),
      (0.09, 0.03),
      (0.11, 0.032),
      (0.14, 0.018),
      (0.16, 0.019),
      (0.19, 0),
    ],
    _shellSpiral,
    'plastic',
    seg: 7,
    at:
        Matrix4.translation(Vector3(-0.02, 0.045, -0.12)) *
        Matrix4.rotationY(0.3) *
        Matrix4.rotationZ(-math.pi / 2),
  );
  // The clam: a low dome.
  _lathe(
    k,
    const [(0, 0), (0, 0.045), (0.015, 0.035), (0.025, 0)],
    _shellCream,
    'plastic',
    seg: 7,
    at: Matrix4.translation(Vector3(0.12, 0, 0.1)),
  );
}

const _cnHusk = 0xFF7C4A32, _cnMeat = 0xFFF6F0E0, _cnShell = 0xFF4A2E22;

/// Fallen coconuts: two whole ones and one split open in two halves,
/// white inside.
void _coconuts(ShapeKit k) {
  void nut(double x, double z, double r, double turn) => _lathe(
    k,
    [
      (0, 0),
      (0, r * 0.6),
      (r * 0.5, r * 0.98),
      (r, r),
      (r * 1.5, r * 0.85),
      (r * 1.85, r * 0.4),
      (r * 1.9, 0),
    ],
    _cnHusk,
    'np_bark',
    seg: 7,
    a0: turn,
    at: Matrix4.translation(Vector3(x, 0, z)),
  );
  nut(-0.14, -0.1, 0.12, 0);
  nut(0.12, -0.16, 0.11, 0.6);
  // The split one: two cups open side up, white inside.
  for (final (x, z) in const [(-0.05, 0.2), (0.2, 0.14)]) {
    final at = Matrix4.translation(Vector3(x, 0, z));
    _lathe(
      k,
      const [(0, 0), (0, 0.06), (0.06, 0.11), (0.1, 0.12)],
      _cnShell,
      'np_bark',
      seg: 7,
      at: at,
    );
    // (The rim and the white meat inside, a cm in.)
    _lathe(
      k,
      const [(0.1, 0.12), (0.1, 0.105), (0.05, 0.09), (0.02, 0)],
      _cnMeat,
      'plastic',
      seg: 7,
      at: at,
    );
  }
}

// ------------------------------------------------------------- registry

RoomObjectType _bt(
  String id,
  String label,
  int w,
  int d,
  double height,
  void Function(ShapeKit) shape, {
  bool small = false,
  bool cover = false,
  RoomCrown? crown,
  RoomTags tags = const RoomTags(),
}) => RoomObjectType(
  id,
  label,
  'Beach',
  w,
  d,
  height,
  shape,
  small: small,
  cover: cover,
  crown: crown,
  tags: tags,
);

final _propTypes = <RoomObjectType>[
  _bt(
    'bcUmbrella',
    'Beach umbrella',
    1,
    1,
    2.35,
    _umbrella,
    crown: const RoomCrown(-1.06, -1.06, 1.06, 1.06, 1.73),
  ),
  _bt(
    'bcUmbrellaStraw',
    'Straw umbrella',
    1,
    1,
    2.55,
    _umbrellaStraw,
    crown: const RoomCrown(-1.2, -1.2, 1.2, 1.2, 1.75),
  ),
  _bt(
    'bcDeckChair',
    'Deck chair',
    2,
    3,
    0.95,
    _deckChair,
    tags: const RoomTags(seats: [SeatSpot(0, 0.28, 0.05)]),
  ),
  _bt(
    'bcSunbed',
    'Sun lounger',
    2,
    4,
    0.96,
    _sunbed,
    tags: const RoomTags(seats: [SeatSpot(0, 0.42, 0.3)]),
  ),
  _bt('bcTowel', 'Beach towel', 2, 4, 0.152, _towel, cover: true),
  _bt('bcBlanket', 'Beach blanket', 4, 4, 0.012, _blanket, cover: true),
  _bt('bcSurfLong', 'Longboard', 2, 2, 2.44, _surfLong),
  _bt('bcSurfShort', 'Shortboard', 2, 2, 1.57, _surfShort),
  _bt('bcLifeRingPost', 'Life ring post', 2, 1, 1.59, _lifeRingPost),
  _bt('bcLifeRing', 'Life ring', 2, 2, 0.13, _lifeRingFlat, small: true),
  _bt('bcVolleyNet', 'Volleyball net', 15, 2, 2.5, _volleyNet),
  _bt('bcSandcastle', 'Sandcastle', 2, 2, 0.47, _sandcastle, small: true),
  _bt('bcSandFort', 'Sand fort', 3, 3, 0.75, _sandFort),
  _bt('bcStarfish', 'Starfish', 1, 1, 0.035, _starfish, small: true),
  _bt('bcShells', 'Shells', 1, 1, 0.09, _shells, small: true),
  _bt('bcCoconuts', 'Coconuts', 2, 2, 0.23, _coconuts, small: true),
];

const _propCols = <String, _Cols>{
  'bcUmbrella': _Cols(body: _umA, trim: _umB, accent: _umTop, metal: _umPole),
  'bcUmbrellaStraw': _Cols(body: _stThatch, trim: _stPole, accent: _stRope),
  'bcDeckChair': _Cols(body: _dcCloth, accent: _dcBand, trim: _dcWood),
  'bcSunbed': _Cols(
    body: _sbPad,
    trim: _sbFrame,
    accent: _sbPipe,
    metal: _sbLeg,
  ),
  'bcTowel': _Cols(body: _twA, trim: _twB, accent: _twEdge),
  'bcBlanket': _Cols(body: _bkA, trim: _bkB, accent: _bkEdge),
  'bcSurfLong': _Cols(body: _sfDeck, trim: _sfStripe, accent: _sfNose),
  'bcSurfShort': _Cols(body: _sfDeck, trim: _sfStripe, accent: _sfNose),
  'bcLifeRingPost': _Cols(
    body: _lrB,
    trim: _lrA,
    accent: _lrPost,
    metal: _lrLine,
  ),
  'bcLifeRing': _Cols(body: _lrB, trim: _lrA),
  'bcVolleyNet': _Cols(body: _vnNet, accent: _vnPad, trim: _vnBand),
  'bcSandcastle': _Cols(
    body: _sand,
    trim: _bucket,
    accent: _flag,
    metal: _spade,
  ),
  'bcSandFort': _Cols(body: _sand, accent: _flag, trim: _shellPink),
  'bcStarfish': _Cols(body: _stBody, trim: _stDots),
  'bcShells': _Cols(body: _shellPink, trim: _shellSpiral, accent: _shellCream),
  'bcCoconuts': _Cols(body: _cnHusk, trim: _cnShell, accent: _cnMeat),
};

final _propWays = <String, List<RoomColourway>>{
  'bcUmbrella': [
    _way(
      'mintGrape',
      'Mint and grape',
      body: 0xFF9EE6C8,
      trim: 0xFF6A4AB8,
      accent: 0xFFF2F0EA,
      metal: 0xFF6A4AB8,
    ),
    _way(
      'lemonSky',
      'Lemon and sky',
      body: 0xFFFFE07A,
      trim: 0xFF3AB0E0,
      accent: 0xFFE8436A,
      metal: 0xFFF2F0EA,
    ),
    _way(
      'tangerineNavy',
      'Tangerine and navy',
      body: 0xFFF2783C,
      trim: 0xFF243A6E,
      accent: 0xFFF2F0EA,
      metal: 0xFF243A6E,
    ),
    _way(
      'sunbleached',
      'Sun-bleached',
      body: 0xFFE8E0CC,
      trim: 0xFF8CB4C4,
      accent: 0xFFC8B898,
      metal: 0xFFD8D4CC,
      muted: true,
    ),
  ],
  'bcUmbrellaStraw': [
    _way(
      'tiki',
      'Tiki pink',
      body: 0xFFF2A0B8,
      trim: 0xFF6A3A5A,
      accent: 0xFF3AC0B4,
    ),
    _way(
      'lime',
      'Lime straw',
      body: 0xFFC8E05C,
      trim: 0xFF4A6A8A,
      accent: 0xFFF2783C,
    ),
    _way(
      'night',
      'Night market',
      body: 0xFF8A7AD8,
      trim: 0xFF2A2838,
      accent: 0xFFFFD45C,
    ),
    _way(
      'weathered',
      'Weathered',
      body: 0xFFB8A888,
      trim: 0xFF7A6A58,
      accent: 0xFFC8BCA0,
      muted: true,
    ),
  ],
  'bcDeckChair': [
    _way(
      'coral',
      'Coral and cream',
      body: 0xFFF2786A,
      accent: 0xFFF6EED8,
      trim: 0xFFE8D2A8,
    ),
    _way(
      'limeGrape',
      'Lime and grape',
      body: 0xFFA8E04C,
      accent: 0xFF6A4AB8,
      trim: 0xFF3A3240,
    ),
    _way(
      'aqua',
      'Aqua and hot pink',
      body: 0xFF3AD8D0,
      accent: 0xFFF2508E,
      trim: 0xFFF2F0EA,
    ),
    _way(
      'canvas',
      'Plain canvas',
      body: 0xFFD8CCB0,
      accent: 0xFFB8A888,
      trim: 0xFF9A7A58,
      muted: true,
    ),
  ],
  'bcSunbed': [
    _way(
      'flamingo',
      'Flamingo',
      body: 0xFFF29AB8,
      trim: 0xFFF2F0EA,
      accent: 0xFF3AB0E0,
      metal: 0xFFD8DCE0,
    ),
    _way(
      'citrus',
      'Citrus',
      body: 0xFFFFD45C,
      trim: 0xFF2E86C8,
      accent: 0xFFF2783C,
      metal: 0xFF2E86C8,
    ),
    _way(
      'vapor',
      'Vapor',
      body: 0xFF9C7CEA,
      trim: 0xFF3AD8D0,
      accent: 0xFFF2F0EA,
      metal: 0xFF2A2838,
    ),
    _way(
      'teak',
      'Teak and linen',
      body: 0xFFE2D8C4,
      trim: 0xFFA8784C,
      accent: 0xFF8A6A4C,
      metal: 0xFF6A6460,
      muted: true,
    ),
  ],
  'bcTowel': [
    _way(
      'popsicle',
      'Popsicle',
      body: 0xFFF2783C,
      trim: 0xFFF2F0EA,
      accent: 0xFF9C7CEA,
    ),
    _way(
      'ocean',
      'Ocean bands',
      body: 0xFF2E86C8,
      trim: 0xFF9EE6C8,
      accent: 0xFFFFE07A,
    ),
    _way(
      'neon',
      'Neon',
      body: 0xFFB8F23A,
      trim: 0xFFF2508E,
      accent: 0xFF2A2838,
    ),
    _way(
      'hotel',
      'Hotel white',
      body: 0xFFF2F0EA,
      trim: 0xFFC8D4DC,
      accent: 0xFF6A8AA8,
      muted: true,
    ),
  ],
  'bcBlanket': [
    _way(
      'picnic',
      'Picnic red',
      body: 0xFFE8434A,
      trim: 0xFFF2F0EA,
      accent: 0xFF2E86C8,
    ),
    _way(
      'gingham',
      'Sky gingham',
      body: 0xFF3AB0E0,
      trim: 0xFFFFE07A,
      accent: 0xFFF2789C,
    ),
    _way(
      'melon',
      'Melon',
      body: 0xFF5CD08A,
      trim: 0xFFF2A0B8,
      accent: 0xFF2A2838,
    ),
    _way(
      'oat',
      'Oatmeal',
      body: 0xFFD8C8A8,
      trim: 0xFFEEE4D0,
      accent: 0xFF9A8468,
      muted: true,
    ),
  ],
  for (final id in const ['bcSurfLong', 'bcSurfShort'])
    id: [
      _way(
        'sunburst',
        'Sunburst',
        body: 0xFFFFD45C,
        trim: 0xFFF2783C,
        accent: 0xFFE8436A,
      ),
      _way(
        'grape',
        'Grape soda',
        body: 0xFF8A5AD8,
        trim: 0xFF3AD8D0,
        accent: 0xFFF2F0EA,
      ),
      _way(
        'mint',
        'Mint chip',
        body: 0xFF9EE6C8,
        trim: 0xFF3A2A2A,
        accent: 0xFFF2508E,
      ),
      _way(
        'vintage',
        'Vintage cream',
        body: 0xFFEEE2C4,
        trim: 0xFFB8483A,
        accent: 0xFF5A7A9A,
        muted: true,
      ),
    ],
  'bcLifeRingPost': [
    _way(
      'orange',
      'Rescue orange',
      body: 0xFFF2783C,
      trim: 0xFFF2F0EA,
      accent: 0xFF243A6E,
      metal: 0xFFF2D27A,
    ),
    _way(
      'pinkTeal',
      'Pink and teal',
      body: 0xFFF2508E,
      trim: 0xFF3AD8D0,
      accent: 0xFFF2F0EA,
      metal: 0xFFF2F0EA,
    ),
    _way(
      'lemon',
      'Lemon and sky',
      body: 0xFFFFD45C,
      trim: 0xFF3AB0E0,
      accent: 0xFF6A4AB8,
      metal: 0xFFF2783C,
    ),
    _way(
      'harbour',
      'Harbour',
      body: 0xFFC8483A,
      trim: 0xFFE8E0CC,
      accent: 0xFF6A6A66,
      metal: 0xFFC8B48A,
      muted: true,
    ),
  ],
  'bcLifeRing': [
    _way('orange', 'Rescue orange', body: 0xFFF2783C, trim: 0xFFF2F0EA),
    _way('pinkTeal', 'Pink and teal', body: 0xFFF2508E, trim: 0xFF3AD8D0),
    _way('lemon', 'Lemon and sky', body: 0xFFFFD45C, trim: 0xFF3AB0E0),
    _way('harbour', 'Harbour', body: 0xFFC8483A, trim: 0xFFE8E0CC, muted: true),
  ],
  'bcVolleyNet': [
    _way(
      'sunset',
      'Sunset',
      body: 0xFFF2F0EA,
      accent: 0xFFF2783C,
      trim: 0xFF6A4AB8,
    ),
    _way(
      'lime',
      'Lime',
      body: 0xFF2A2838,
      accent: 0xFFB8F23A,
      trim: 0xFFB8F23A,
    ),
    _way(
      'candy',
      'Candy',
      body: 0xFFF2F0EA,
      accent: 0xFFF2A0B8,
      trim: 0xFF3AD8D0,
    ),
    _way(
      'club',
      'Club navy',
      body: 0xFFE8E4DA,
      accent: 0xFF243A6E,
      trim: 0xFF243A6E,
      muted: true,
    ),
  ],
  'bcSandcastle': [
    _way(
      'pink',
      'Pink sand, toys',
      body: 0xFFF2C8B8,
      trim: 0xFF3AD8D0,
      accent: 0xFFFFD45C,
      metal: 0xFFF2508E,
    ),
    _way(
      'white',
      'White sand, toys',
      body: 0xFFF6EED8,
      trim: 0xFFE8434A,
      accent: 0xFF2E86C8,
      metal: 0xFFB8F23A,
    ),
    _way(
      'wet',
      'Wet sand, toys',
      body: 0xFFC0A070,
      trim: 0xFF9C7CEA,
      accent: 0xFFF2783C,
      metal: 0xFFFFD45C,
    ),
    _way(
      'golden',
      'Golden sand',
      body: 0xFFD6C08A,
      trim: 0xFFC8483A,
      accent: 0xFFE8E0CC,
      metal: 0xFF5A7A9A,
      muted: true,
    ),
  ],
  'bcSandFort': [
    _way(
      'pink',
      'Pink sand',
      body: 0xFFF2C8B8,
      accent: 0xFF3AD8D0,
      trim: 0xFFF2F0EA,
    ),
    _way(
      'white',
      'White sand',
      body: 0xFFF6EED8,
      accent: 0xFFE8434A,
      trim: 0xFFF2A0B8,
    ),
    _way(
      'wet',
      'Wet sand',
      body: 0xFFC0A070,
      accent: 0xFFFFD45C,
      trim: 0xFFF6EED8,
    ),
    _way(
      'golden',
      'Golden sand',
      body: 0xFFD6C08A,
      accent: 0xFFC8483A,
      trim: 0xFFE8E0CC,
      muted: true,
    ),
  ],
  'bcStarfish': [
    _way('violet', 'Violet', body: 0xFF8A5AD8, trim: 0xFFF2C8F0),
    _way('electric', 'Electric blue', body: 0xFF2E86C8, trim: 0xFFFFE07A),
    _way('candy', 'Candy pink', body: 0xFFF2508E, trim: 0xFFF2F0EA),
    _way('sun', 'Sun-dried', body: 0xFFD8A06A, trim: 0xFFEED8B4, muted: true),
  ],
  'bcShells': [
    _way(
      'pearl',
      'Pearl and lilac',
      body: 0xFFE8E0F8,
      trim: 0xFFB8A0E8,
      accent: 0xFFF2C8F0,
    ),
    _way(
      'sunset',
      'Sunset',
      body: 0xFFF2A23A,
      trim: 0xFFE8436A,
      accent: 0xFFFFE07A,
    ),
    _way(
      'lagoon',
      'Lagoon',
      body: 0xFF9EE6C8,
      trim: 0xFF3AB0E0,
      accent: 0xFFF2F0EA,
    ),
    _way(
      'beach',
      'Beachcombed',
      body: 0xFFE8D8C0,
      trim: 0xFFB8946A,
      accent: 0xFFD8CCB8,
      muted: true,
    ),
  ],
  'bcCoconuts': [
    _way(
      'green',
      'Young green',
      body: 0xFF7AB83A,
      trim: 0xFF4A7A2A,
      accent: 0xFFF6F8E8,
    ),
    _way(
      'golden',
      'Golden',
      body: 0xFFE0A83A,
      trim: 0xFF8A5A2A,
      accent: 0xFFFFF6E0,
    ),
    _way(
      'candy',
      'Candy-painted',
      body: 0xFFF2508E,
      trim: 0xFF6A4AB8,
      accent: 0xFFF2F0EA,
    ),
    _way(
      'dry',
      'Dry husk',
      body: 0xFF9A7A5A,
      trim: 0xFF5A4232,
      accent: 0xFFE8E0D0,
      muted: true,
    ),
  ],
};
