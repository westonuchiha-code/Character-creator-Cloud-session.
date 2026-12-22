part of 'street_objects.dart';

// The beach town set's shore pieces (the owner's beach photos: the
// lifeguard huts on stilts with their ramps, the wooden pier on posts
// with ropes and nets hanging off it, the rowboat tied up by it):
//   bcLifeguard  a lifeguard tower: a hut on four stilts with cross
//                braces, a deck with railings round it, a ramp down
//                behind with its handrails, a life ring on the hut
//   bcJetty      a jetty section, 4 m: planks across on stringers and
//                bearers, four piles reaching down into the water, rope
//                rails sagging between their tops; sections laid end
//                to end run out as far as wanted
//   bcJettyEnd   the jetty's end, 3 m: the same, closed by a rope across
//                its end with a net hanging off it (cords, floats), a
//                mooring bollard, a coil of rope and a crab pot on deck
//   bcRowboat    a rowboat: its hull rising to the bow, a square stern,
//                a painted band, the inside, two seats, two oars on them
// The jetties and the boat are afloat (RoomTags.afloat): put on a lake
// or a river they stand on the water (a boat floating, a jetty's deck
// 0.6 m over the surface, its piles down to the bed); on land they stand
// on the ground. A jetty's deck is a surface: small things stand on it.

// ------------------------------------------------------------- tower

const _lgHut = 0xFF3AC0B4, _lgTrim = 0xFFF2F0EA, _lgBand = 0xFFF2786A;
const _lgWood = 0xFFC8955A, _lgGlass = 0xFF2A3A4A;

/// The lifeguard tower (the owner's photos of huts on stilts and the
/// beach kit's tower): front (+z, its big window) to the water.
void _lifeguard(ShapeKit k) {
  const deck = 1.9, z0 = 0.6, z1 = 3.2, hx = 1.3;
  // The stilts and their braces.
  const sx = 1.15, sa = 0.76, sb = 3.04;
  for (final x in const [-sx, sx]) {
    for (final z in const [sa, sb]) {
      _box(
        k,
        0.16,
        deck - 0.12,
        0.16,
        _lgWood,
        x,
        (deck - 0.12) / 2,
        z,
        tile: 'board',
      );
    }
    // (A cross on each side, clear of the stilts.)
    final xo = x + (x < 0 ? -0.118 : 0.118);
    _beam(
      k,
      Vector3(xo, 0.2, sa + 0.1),
      Vector3(xo, deck - 0.3, sb - 0.1),
      0.035,
      _lgWood,
      'board',
    );
    _beam(
      k,
      Vector3(xo + (x < 0 ? -0.072 : 0.072), 0.2, sb - 0.1),
      Vector3(xo + (x < 0 ? -0.072 : 0.072), deck - 0.3, sa + 0.1),
      0.035,
      _lgWood,
      'board',
    );
  }
  // (A cross under the front, clear of the stilts.)
  _beam(
    k,
    Vector3(-sx + 0.1, 0.2, sb + 0.112),
    Vector3(sx - 0.1, deck - 0.3, sb + 0.112),
    0.03,
    _lgWood,
    'board',
  );
  _beam(
    k,
    Vector3(-sx + 0.1, deck - 0.3, sb + 0.173),
    Vector3(sx - 0.1, 0.2, sb + 0.173),
    0.03,
    _lgWood,
    'board',
  );
  // The deck.
  _box(
    k,
    hx * 2,
    0.12,
    z1 - z0,
    _lgWood,
    0,
    deck - 0.06,
    (z0 + z1) / 2,
    tile: 'board',
  );
  // The hut: its walls, a band round them, the windows, the door.
  const hw = 1.0, hz0 = 1.15, hz1 = 2.85, hh = 1.75;
  const hc = (hz0 + hz1) / 2, hd = hz1 - hz0;
  _box(k, hw * 2, hh, hd, _lgHut, 0, deck + hh / 2, hc, tile: 'enamel');
  // (The band: four boards 4 mm out from the walls.)
  for (final (x, z, w, d) in [
    (0.0, hz1 + 0.006, hw * 2 + 0.024, 0.008),
    (0.0, hz0 - 0.006, hw * 2 + 0.024, 0.008),
    (hw + 0.006, hc, 0.008, hd),
    (-hw - 0.006, hc, 0.008, hd),
  ]) {
    _box(k, w, 0.16, d, _lgBand, x, deck + 0.32, z, tile: 'enamel');
  }
  // (The windows: dark glass in a frame, 6 mm out.)
  void window(double x, double z, double w, double h, double y, bool side) {
    _box(
      k,
      side ? 0.012 : w + 0.08,
      h + 0.08,
      side ? w + 0.08 : 0.012,
      _lgTrim,
      x,
      y,
      z,
      tile: 'enamel',
    );
    _box(
      k,
      side ? 0.016 : w,
      h,
      side ? w : 0.016,
      _lgGlass,
      x + (side ? (x > 0 ? 0.004 : -0.004) : 0),
      y,
      z + (side ? 0 : 0.004),
      tile: 'acrylic',
    );
  }

  window(0, hz1 + 0.006, 1.6, 0.66, deck + 1.12, false);
  window(hw + 0.006, hc, 1.1, 0.56, deck + 1.12, true);
  window(-hw - 0.006, hc, 1.1, 0.56, deck + 1.12, true);
  // (The door at the back, over the ramp, 12 mm out over the band.)
  _box(
    k,
    0.72,
    1.42,
    0.012,
    _lgBand,
    -0.45,
    deck + 0.75,
    hz0 - 0.016,
    tile: 'enamel',
  );
  _box(
    k,
    0.06,
    0.06,
    0.03,
    _lgTrim,
    -0.19,
    deck + 0.75,
    hz0 - 0.02,
    tile: 'silver_chrome',
  );
  // The roof: a slab with its eaves out over the walkway.
  _box(k, 2.5, 0.1, 2.2, _lgTrim, 0, deck + hh + 0.05, hc, tile: 'enamel');
  _box(k, 2.3, 0.06, 2.0, _lgBand, 0, deck + hh + 0.13, hc, tile: 'enamel');
  // The railing round the deck's front and sides.
  final rail = [
    (Vector3(-hx + 0.04, 0, z0 + 0.04), Vector3(-hx + 0.04, 0, z1 - 0.04)),
    (Vector3(-hx + 0.04, 0, z1 - 0.04), Vector3(hx - 0.04, 0, z1 - 0.04)),
    (Vector3(hx - 0.04, 0, z1 - 0.04), Vector3(hx - 0.04, 0, z0 + 0.04)),
  ];
  for (final (a, b) in rail) {
    final n = math.max(2, ((b - a).length / 0.62).ceil());
    for (var i = 0; i <= n; i++) {
      final p = a + (b - a) * (i / n);
      _box(k, 0.05, 0.96, 0.05, _lgTrim, p.x, deck + 0.48, p.z, tile: 'enamel');
    }
    // (The rails from post to post, their ends on the posts' faces.)
    final dir = (b - a)..normalize();
    for (var i = 0; i < n; i++) {
      final p0 = a + (b - a) * (i / n) + dir * 0.026;
      final p1 = a + (b - a) * ((i + 1) / n) - dir * 0.026;
      for (final y in const [0.5, 0.92]) {
        _beam(
          k,
          p0 + Vector3(0, deck + y, 0),
          p1 + Vector3(0, deck + y, 0),
          0.025,
          _lgTrim,
          'enamel',
        );
      }
    }
  }
  // The ramp down behind: a slab from the deck's back edge to the sand,
  // battens across it, posts and handrails along it.
  const slope = 0.474;
  final len = (deck - 0.06 * math.cos(slope)) / math.sin(slope);
  final run = len * math.cos(slope);
  final cz = z0 - run / 2;
  final cy = len / 2 * math.sin(slope) + 0.03 * math.cos(slope);
  _box(k, 0.9, 0.06, len, _lgWood, 0, cy, cz, tile: 'board', turnX: -slope);
  final along = Vector3(0, math.sin(slope), math.cos(slope));
  final up = Vector3(0, math.cos(slope), -math.sin(slope));
  for (var i = 1; i < 8; i++) {
    final p = Vector3(0, cy, cz) + along * (len * (i / 8 - 0.5)) + up * 0.05;
    _box(
      k,
      0.84,
      0.04,
      0.05,
      _lgTrim,
      p.x,
      p.y,
      p.z,
      tile: 'enamel',
      turnX: -slope,
    );
  }
  for (final x in const [-0.42, 0.42]) {
    final low = Vector3(x, 0, z0 - run + 0.15);
    final high = Vector3(x, deck, z0 - 0.04);
    for (final f in const [0.0, 0.5, 1.0]) {
      final p = low + (high - low) * f;
      // (Each post from the sand up under the handrail.)
      _box(
        k,
        0.05,
        0.92 + p.y,
        0.05,
        _lgTrim,
        x + (x < 0 ? -0.06 : 0.06),
        (0.92 + p.y) / 2,
        p.z,
        tile: 'enamel',
      );
    }
    _beam(
      k,
      Vector3(x + (x < 0 ? -0.06 : 0.06), 0.965, low.z),
      Vector3(x + (x < 0 ? -0.06 : 0.06), deck + 0.965, high.z),
      0.025,
      _lgTrim,
      'enamel',
    );
  }
  // The life ring on the hut's back wall, beside the door, over the band.
  _lifeRing(
    k,
    Vector3(0.6, deck + 1.0, hz0 - 0.01 - 0.004 - 0.075),
    Vector3(1, 0, 0),
    Vector3(0, 1, 0),
    _lgBand,
    _lgTrim,
  );
}

// ------------------------------------------------------------- jetty

const _jtPlank = 0xFFB8875A, _jtPile = 0xFF6A4A3A, _jtRope = 0xFFE8D2A0;
const _jtIron = 0xFF3A3A44, _jtFloat = 0xFFF2783C;

/// How high a jetty's deck is over its foot (y = 0), and how far its
/// piles reach down under it.
const jettyDeck = 0.7, jettyPiles = 2.6;

/// A jetty's deck from [za] to [zb]: planks across (1.7 m wide) on two
/// stringers on bearers, piles at [piles] (x, z) from [jettyPiles] down
/// to 0.55 m over the deck, each with a rope lashing at its top.
void _jettyDeck(
  ShapeKit k,
  double za,
  double zb,
  List<(double, double)> piles,
) {
  // (The planks stop short of the piles.)
  const hw = 0.82, plank = 0.18, gap = 0.02;
  final n = ((zb - za + gap) / (plank + gap)).floor();
  final pz = (zb - za - n * (plank + gap) + gap) / 2;
  for (var i = 0; i < n; i++) {
    final z = za + pz + plank / 2 + i * (plank + gap);
    _box(
      k,
      hw * 2,
      0.05,
      plank,
      _jtPlank,
      0,
      jettyDeck - 0.025,
      z,
      tile: 'np_boards',
    );
  }
  for (final x in const [-0.6, 0.6]) {
    _box(
      k,
      0.1,
      0.15,
      zb - za - 0.04,
      _jtPile,
      x,
      jettyDeck - 0.05 - 0.075,
      (za + zb) / 2,
      tile: 'np_bark',
    );
  }
  for (final (_, z) in piles) {
    _box(
      k,
      hw * 2,
      0.12,
      0.1,
      _jtPile,
      0,
      jettyDeck - 0.2 - 0.06,
      z,
      tile: 'np_bark',
    );
  }
  for (final (x, z) in piles) {
    final at = Matrix4.translation(Vector3(x, 0, z));
    // (Under y = 0, in the water or the ground, one long piece: nothing
    // small stands against it there.)
    _geo(
      k,
      agLathe(
        const [(-jettyPiles, 0), (-jettyPiles, 0.075), (0, 0.075)],
        seg: 7,
        rep: 0.4,
      ),
      at * Matrix4.rotationX(-math.pi / 2),
      _jtPile,
      'np_bark',
    );
    _lathe(
      k,
      const [
        (0, 0.075),
        (jettyDeck + 0.5, 0.075),
        (jettyDeck + 0.55, 0.05),
        (jettyDeck + 0.55, 0),
      ],
      _jtPile,
      'np_bark',
      seg: 7,
      at: at,
    );
    _lathe(
      k,
      const [
        (jettyDeck + 0.34, 0.075),
        (jettyDeck + 0.34, 0.088),
        (jettyDeck + 0.42, 0.088),
        (jettyDeck + 0.42, 0.075),
      ],
      _jtRope,
      'np_bark',
      seg: 7,
      at: at,
    );
  }
}

/// A rope sagging from [a] to [b] ([sag] down at its middle).
void _rope(ShapeKit k, Vector3 a, Vector3 b, double sag) => _tube(
  k,
  [
    for (var i = 0; i <= 8; i++)
      a + (b - a) * (i / 8) - Vector3(0, sag * 4 * (i / 8) * (1 - i / 8), 0),
  ],
  0.016,
  _jtRope,
  'np_bark',
  sides: 5,
  caps: false,
);

/// The jetty section: 4 m of deck on four piles, a rope rail each side.
void _jetty(ShapeKit k) {
  const px = 0.9, pz = 1.75;
  _jettyDeck(k, -2, 2, const [(-px, -pz), (px, -pz), (-px, pz), (px, pz)]);
  for (final x in const [-px, px]) {
    _rope(
      k,
      Vector3(x, jettyDeck + 0.38, -pz + 0.09),
      Vector3(x, jettyDeck + 0.38, pz - 0.09),
      0.18,
    );
  }
}

/// The jetty's end: 2.9 m of deck, its end closed by a rope with a net
/// hanging off it over the water, a bollard, a coil of rope and a crab
/// pot on the deck.
void _jettyEnd(ShapeKit k) {
  const px = 0.9, za = -1.45, zb = 1.45, back = -1.25, front = 1.33;
  _jettyDeck(k, za, zb, const [
    (-px, back),
    (px, back),
    (-px, front),
    (px, front),
  ]);
  const ry = jettyDeck + 0.38;
  for (final x in const [-px, px]) {
    _rope(k, Vector3(x, ry, back + 0.09), Vector3(x, ry, front - 0.09), 0.14);
  }
  _rope(k, Vector3(-px + 0.09, ry, front), Vector3(px - 0.09, ry, front), 0.12);
  // The net: hanging from the end rope down over the water, in front of
  // the deck's end, cords in a 15 cm mesh, floats along its foot.
  const nz = zb + 0.012, top = ry - 0.13, foot = 0.08;
  for (var i = 0; i <= 10; i++) {
    final x = -0.7 + 1.4 * i / 10;
    // (Each cord from the rope's curve there, over the deck's end and
    // down.)
    final t = (x + px) / (2 * px);
    final ty = ry - 0.12 * 4 * t * (1 - t) - 0.016;
    final by = foot + 0.08 * math.sin(i * 1.3);
    _tube(
      k,
      [
        Vector3(x, ty, front + 0.02),
        Vector3(x, ty - 0.06, nz),
        Vector3(x + 0.03, by, nz),
      ],
      0.004,
      _jtRope,
      'np_bark',
      sides: 4,
      // (Cords 8 mm across: their ends never show.)
      caps: false,
    );
    if (i.isEven) {
      _lathe(
        k,
        const [(0, 0), (0, 0.03), (0.05, 0.03), (0.05, 0)],
        _jtFloat,
        'plastic',
        seg: 6,
        at: Matrix4.translation(Vector3(x + 0.03, by - 0.051, nz)),
      );
    }
  }
  for (var y = foot + 0.15; y < top - 0.1; y += 0.15) {
    _tube(
      k,
      [Vector3(-0.7, y, nz + 0.011), Vector3(0.73, y, nz + 0.011)],
      0.004,
      _jtRope,
      'np_bark',
      sides: 4,
      caps: false,
    );
  }
  // The bollard.
  _lathe(
    k,
    const [
      (jettyDeck, 0),
      (jettyDeck, 0.12),
      (jettyDeck + 0.03, 0.12),
      (jettyDeck + 0.05, 0.07),
      (jettyDeck + 0.22, 0.07),
      (jettyDeck + 0.24, 0.11),
      (jettyDeck + 0.3, 0.1),
      (jettyDeck + 0.32, 0),
    ],
    _jtIron,
    'gunmetal',
    seg: 8,
    at: Matrix4.translation(Vector3(0.48, 0, 0.55)),
  );
  // The coil of rope, flat on the deck.
  for (var i = 0; i < 3; i++) {
    _arc(
      k,
      Vector3(-0.42, jettyDeck + 0.018 + i * 0.03, 0.45),
      Vector3(1, 0, 0),
      Vector3(0, 0, 1),
      0.2 - i * 0.025,
      0.016,
      0,
      2 * math.pi,
      _jtRope,
      'np_bark',
      steps: 10,
    );
  }
  // The crab pot: a frame of slats with cords between, its round mouth.
  const cx = -0.35, cz = -0.6, w = 0.5, d = 0.4, h = 0.36;
  for (final (x, z) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
    _box(
      k,
      0.03,
      h,
      0.03,
      _jtPile,
      cx + x * (w / 2 - 0.015),
      jettyDeck + h / 2,
      cz + z * (d / 2 - 0.015),
      tile: 'np_bark',
    );
  }
  for (final y in const [0.015, h - 0.015]) {
    _box(
      k,
      w,
      0.03,
      0.03,
      _jtPile,
      cx,
      jettyDeck + y,
      cz - d / 2 + 0.015,
      tile: 'np_bark',
    );
    _box(
      k,
      w,
      0.03,
      0.03,
      _jtPile,
      cx,
      jettyDeck + y,
      cz + d / 2 - 0.015,
      tile: 'np_bark',
    );
    _box(
      k,
      0.03,
      0.03,
      d - 0.06,
      _jtPile,
      cx - w / 2 + 0.015,
      jettyDeck + y,
      cz,
      tile: 'np_bark',
    );
    _box(
      k,
      0.03,
      0.03,
      d - 0.06,
      _jtPile,
      cx + w / 2 - 0.015,
      jettyDeck + y,
      cz,
      tile: 'np_bark',
    );
  }
  for (final f in const [-0.25, 0.0, 0.25]) {
    for (final s in const [-1.0, 1.0]) {
      _beam(
        k,
        Vector3(cx + f * w, jettyDeck + 0.03, cz + s * (d / 2 - 0.005)),
        Vector3(cx + f * w, jettyDeck + h - 0.03, cz + s * (d / 2 - 0.005)),
        0.004,
        _jtRope,
        'np_bark',
      );
    }
  }
  _box(
    k,
    w - 0.02,
    0.012,
    d - 0.02,
    _jtRope,
    cx,
    jettyDeck + h - 0.006,
    cz,
    tile: 'mesh_white',
  );
  _arc(
    k,
    Vector3(cx, jettyDeck + h / 2, cz + d / 2 + 0.008),
    Vector3(1, 0, 0),
    Vector3(0, 1, 0),
    0.08,
    0.008,
    0,
    2 * math.pi,
    _jtFloat,
    'plastic',
    steps: 8,
  );
}

// ------------------------------------------------------------- rowboat

const _rbHull = 0xFFF2F0EA, _rbBand = 0xFFE8436A, _rbWood = 0xFFC8955A;

/// How far along the rowboat ([s] 0 at the stern, 1 at the bow) its
/// half width, its gunwale and its keel are.
(double, double, double) _rbAt(double s) {
  final b = s <= 0.4
      ? 0.62 - (0.4 - s) * 0.25
      : 0.62 * (1 - math.pow((s - 0.4) / 0.6, 2));
  final g = 0.55 + 0.12 * s * s * s;
  final keel = s > 0.72 ? (s - 0.72) / 0.28 * 0.34 : 0.0;
  return (b.toDouble(), g, keel);
}

/// A point round a rowboat's section ([t] 0 the port gunwale, 0.5 the
/// keel, 1 the starboard gunwale) [b] wide, from [keel] up to [g].
Vector3 _rbPoint(double t, double z, double b, double g, double keel) {
  final a = t * math.pi;
  return Vector3(
    -b * math.cos(a),
    keel + (g - keel) * math.pow(1 - math.sin(a), 0.8),
    z,
  );
}

/// The rowboat (the owner's photos: the rowboat tied up by the pier,
/// the beach kit's boat): its hull from a square stern rising to its bow,
/// a band painted under the gunwale, its inside, the gunwale's rim, two
/// seats across and two oars lying on them. Bow +z.
void _rowboat(ShapeKit k) {
  const z0 = -1.6, z1 = 1.65, n = 10, m = 8;
  double zOf(double s) => z0 + (z1 - z0) * s;
  final hull = AgGeo(), band = AgGeo(), inner = AgGeo(), rim = AgGeo();
  // (Each station's points round, outside and in.)
  List<Vector3> outside(double s) {
    final (b, g, keel) = _rbAt(s);
    return [for (var j = 0; j <= m; j++) _rbPoint(j / m, zOf(s), b, g, keel)];
  }

  List<Vector3> inside(double s) {
    final (b, g, keel) = _rbAt(s);
    // (3.5 cm in; its bow end a line inside the stem.)
    final bi = s >= 0.97 ? 0.0 : math.max(0.0, b - 0.035);
    return [
      for (var j = 0; j <= m; j++)
        _rbPoint(j / m, zOf(s), bi, g, math.min(g, keel + 0.05)),
    ];
  }

  final ss = [for (var i = 0; i <= n; i++) i / n];
  final si = [0.012, for (var i = 1; i < n; i++) i / n * 0.97, 0.97];
  for (var i = 0; i < n; i++) {
    final a = outside(ss[i]), b = outside(ss[i + 1]);
    final ia = inside(si[i]), ib = inside(si[i + 1]);
    for (var j = 0; j < m; j++) {
      final mid = (a[j] + a[j + 1] + b[j] + b[j + 1]) * 0.25;
      final out = Vector3(mid.x, mid.y - 0.45, 0)..normalize();
      final g = j == 0 || j == m - 1 ? band : hull;
      g.quad(
        a[j],
        a[j + 1],
        b[j + 1],
        b[j],
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        out,
      );
      final imid = (ia[j] + ia[j + 1] + ib[j] + ib[j + 1]) * 0.25;
      inner.quad(
        ia[j],
        ia[j + 1],
        ib[j + 1],
        ib[j],
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        -Vector3(imid.x, imid.y - 0.45, 0),
      );
    }
    // (The rim along each side, from outside to inside, facing up.)
    for (final j in [0, m]) {
      rim.quad(
        a[j],
        b[j],
        ib[j],
        ia[j],
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        Vector3(0, 1, 0),
      );
    }
  }
  // (The stern: the transom outside, inside and its rim.)
  final st = outside(0), sti = inside(si[0]);
  final c = Vector3(0, (st.first.y + st[m ~/ 2].y) / 2, z0);
  for (var j = 0; j < m; j++) {
    hull.tri(c, st[j], st[j + 1], (0, 0), (1, 0), (1, 1), Vector3(0, 0, -1));
    final ci = Vector3(0, c.y + 0.03, sti[0].z);
    inner.tri(ci, sti[j], sti[j + 1], (0, 0), (1, 0), (1, 1), Vector3(0, 0, 1));
  }
  rim.quad(
    st[0],
    st[m],
    sti[m],
    sti[0],
    (0, 0),
    (1, 0),
    (1, 1),
    (0, 1),
    Vector3(0, 1, 0),
  );
  _geo(k, hull, Matrix4.identity(), _rbHull, 'enamel');
  _geo(k, band, Matrix4.identity(), _rbBand, 'enamel');
  _geo(k, inner, Matrix4.identity(), _rbBand, 'enamel');
  _geo(k, rim, Matrix4.identity(), _rbWood, 'board');
  // The seats: boards across, their ends just inside the hull.
  for (final s in const [0.22, 0.55]) {
    const y = 0.36;
    final (b, g, keel) = _rbAt(s);
    // (The inside's half width at the seat's height.)
    var t = 0.0;
    for (var q = 0; q < 40; q++) {
      final p = _rbPoint(q / 80, 0, b - 0.035, g, keel + 0.05);
      if (p.y >= y) t = -p.x;
    }
    _box(k, t * 2 - 0.03, 0.04, 0.24, _rbWood, 0, y, zOf(s), tile: 'board');
  }
  // The oars, lying on the seats, blades to the stern.
  for (final sgn in const [-1.0, 1.0]) {
    final a = Vector3(sgn * 0.26, 0.405, -1.05);
    final b = Vector3(sgn * 0.12, 0.405, 0.85);
    _tube(k, [a, b], 0.022, _rbWood, 'board', sides: 6);
    final dir = (b - a)..normalize();
    final bc = a - dir * 0.24;
    _box(
      k,
      0.13,
      0.016,
      0.46,
      _rbWood,
      bc.x,
      0.39,
      bc.z,
      tile: 'board',
      turnY: math.atan2(dir.x, dir.z),
    );
  }
}

// ------------------------------------------------------------- registry

/// The shore pieces' ids (beach_sheet: the tower, the jetties, the boat).
const beachShoreIds = {'bcLifeguard', 'bcJetty', 'bcJettyEnd', 'bcRowboat'};

/// Every beach town object (master list step 10b): the props, then the
/// shore pieces. Their palms are the nature set's (nature_objects.dart).
final beachObjects = <RoomObjectType>[
  ..._propTypes,
  _bt('bcLifeguard', 'Lifeguard tower', 6, 13, 3.81, _lifeguard),
  _bt(
    'bcJetty',
    'Jetty',
    4,
    8,
    jettyDeck + 0.55,
    _jetty,
    tags: const RoomTags(surfaceTop: jettyDeck, afloat: 0.1),
  ),
  _bt(
    'bcJettyEnd',
    'Jetty end',
    4,
    6,
    jettyDeck + 0.55,
    _jettyEnd,
    tags: const RoomTags(surfaceTop: jettyDeck, afloat: 0.1),
  ),
  _bt(
    'bcRowboat',
    'Rowboat',
    3,
    7,
    0.68,
    _rowboat,
    tags: const RoomTags(afloat: 0.2, seats: [SeatSpot(0, 0.38, -0.88)]),
  ),
];

const _beachCols = <String, _Cols>{
  ..._propCols,
  'bcLifeguard': _Cols(
    body: _lgHut,
    trim: _lgTrim,
    accent: _lgBand,
    metal: _lgWood,
  ),
  'bcJetty': _Cols(body: _jtPlank, trim: _jtPile, accent: _jtRope),
  'bcJettyEnd': _Cols(
    body: _jtPlank,
    trim: _jtPile,
    accent: _jtRope,
    metal: _jtFloat,
  ),
  'bcRowboat': _Cols(body: _rbHull, accent: _rbBand, trim: _rbWood),
};

/// Each beach object's colour slots (as [streetSlots]).
final beachSlots = <String, List<ColourSlot>>{
  for (final e in _beachCols.entries)
    e.key: [
      for (final s in colourSlots)
        if (e.value.bySlot[s] case final c?) ColourSlot(s, [c]),
    ],
};

/// The beach objects' colourways: bold Y2K pairings, one faithful each.
final beachColourways = <String, List<RoomColourway>>{
  ..._propWays,
  'bcLifeguard': [
    _way(
      'bubblegum',
      'Bubblegum',
      body: 0xFFF2A0B8,
      trim: 0xFFF2F0EA,
      accent: 0xFF3AB0E0,
      metal: 0xFFE8D2A8,
    ),
    _way(
      'grape',
      'Grape and lime',
      body: 0xFF6A4AB8,
      trim: 0xFFB8F23A,
      accent: 0xFFF2F0EA,
      metal: 0xFF4A3A5A,
    ),
    _way(
      'sunshine',
      'Sunshine',
      body: 0xFFFFD45C,
      trim: 0xFF243A6E,
      accent: 0xFFE8434A,
      metal: 0xFFC8955A,
    ),
    _way(
      'classic',
      'Classic white and red',
      body: 0xFFE8E4DA,
      trim: 0xFFC8483A,
      accent: 0xFFC8483A,
      metal: 0xFF9A7A5A,
      muted: true,
    ),
  ],
  'bcJetty': [
    _way(
      'driftwood',
      'Driftwood and coral',
      body: 0xFFD8CCB8,
      trim: 0xFF8A8A84,
      accent: 0xFFF2786A,
    ),
    _way(
      'painted',
      'Painted sky',
      body: 0xFF3AB0E0,
      trim: 0xFFF2F0EA,
      accent: 0xFFFFD45C,
    ),
    _way(
      'sunset',
      'Sunset stain',
      body: 0xFFD8783A,
      trim: 0xFF4A2A4A,
      accent: 0xFFF2C8F0,
    ),
    _way(
      'tarred',
      'Tarred',
      body: 0xFF8A6A4C,
      trim: 0xFF3A322C,
      accent: 0xFFC8B48A,
      muted: true,
    ),
  ],
  'bcJettyEnd': [
    _way(
      'driftwood',
      'Driftwood and coral',
      body: 0xFFD8CCB8,
      trim: 0xFF8A8A84,
      accent: 0xFFF2786A,
      metal: 0xFF3AD8D0,
    ),
    _way(
      'painted',
      'Painted sky',
      body: 0xFF3AB0E0,
      trim: 0xFFF2F0EA,
      accent: 0xFFFFD45C,
      metal: 0xFFE8436A,
    ),
    _way(
      'sunset',
      'Sunset stain',
      body: 0xFFD8783A,
      trim: 0xFF4A2A4A,
      accent: 0xFFF2C8F0,
      metal: 0xFFB8F23A,
    ),
    _way(
      'tarred',
      'Tarred',
      body: 0xFF8A6A4C,
      trim: 0xFF3A322C,
      accent: 0xFFC8B48A,
      metal: 0xFFE8E0CC,
      muted: true,
    ),
  ],
  'bcRowboat': [
    _way(
      'mint',
      'Mint and tangerine',
      body: 0xFF9EE6C8,
      accent: 0xFFF2783C,
      trim: 0xFFE8D2A8,
    ),
    _way(
      'grape',
      'Grape and lemon',
      body: 0xFF6A4AB8,
      accent: 0xFFFFD45C,
      trim: 0xFFC8955A,
    ),
    _way(
      'sky',
      'Sky and hot pink',
      body: 0xFF3AB0E0,
      accent: 0xFFF2508E,
      trim: 0xFFF2F0EA,
    ),
    _way(
      'fisher',
      'Fisherman blue',
      body: 0xFF5A7A9A,
      accent: 0xFFE8E0CC,
      trim: 0xFF8A6A4C,
      muted: true,
    ),
  ],
};
