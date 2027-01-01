p='lib/src/dark_woods.dart'
s=open(p).read()
a=s.index("// ------------------------------------------------------------- tall grass")
b=s.index("// ------------------------------------------------------------- registry")
new=r'''// ------------------------------------------------------------- grass

/// 4 x 4 m of grass standing [high] m, its clumps set out by [seed]
/// ([grid] of them a side, [rim] tufts along each side): one family at
/// every height, knee high, waist high or head high, the same dark at
/// its roots, the same blades and the same sides, so a field steps up
/// from one to the next with no seam. [plumes]: seed heads on thin
/// stalks, standing over the blades.
void _dwGrass(
  ShapeKit k,
  int seed, {
  double high = 0.95,
  int grid = 8,
  int rim = 8,
  int plumes = 0,
}) {
  final n = NtKit(k);
  final q = _DwRand(seed * 101 + 5);
  const size = 4.0, half = size / 2;
  final f = high / 0.95;
  // (Short grass has thinner blades, tall grass broader ones.)
  final broad = 0.5 + 0.5 * f;
  // Down among the roots, the grass's own dark: low, so the ground
  // never shows between the blades. Its outline is ragged, and each
  // side the next patch's turned about: they lock together.
  const jag = [0.0, 0.08, -0.06, 0.1, -0.07, 0.0, 0.07, -0.1, 0.06, -0.08, 0.0];
  void under(Vector3 a, Vector3 b, Vector3 c) => n.tri(
    a,
    b,
    c,
    _dwRoot,
    tex: 'nt_frond',
    ua: (a.x, a.z),
    ub: (b.x, b.z),
    uc: (c.x, c.z),
  );
  const inner = 1.45;
  final ring = [
    for (final (x, z) in const [(1, 1), (1, -1), (-1, -1), (-1, 1)])
      Vector3(x * inner, math.min(0.15, high * 0.2), z * inner),
  ];
  under(ring[0], ring[1], ring[2]);
  under(ring[0], ring[2], ring[3]);
  for (var e = 0; e < 4; e++) {
    final from = ring[e], to = ring[(e + 1) % 4];
    final along = (to - from).normalized();
    final out = Vector3(-along.z, 0, along.x);
    final start = (from + to) * 0.5 + out * (half - inner) - along * half;
    final edge = [
      for (var i = 0; i <= 10; i++)
        start + along * (size * i / 10) + out * jag[i]
          ..y = 0.02,
    ];
    for (var i = 0; i < 10; i++) {
      under(i < 5 ? from : to, edge[i], edge[i + 1]);
    }
    under(from, edge[5], to);
  }

  // A blade from [foot] to [tip], [across] its foot either way, a face
  // each side; [knee]: bent there, its tip hanging over.
  void blade(
    Vector3 foot,
    Vector3 tip,
    Vector3 across,
    int c, {
    Vector3? knee,
  }) {
    final l = foot - across, r = foot + across;
    void two(Vector3 a, Vector3 b, Vector3 e, double v0, double v1) {
      const m = 0.7;
      final ua = (0.2, v0 / m), ub = (0.8, v0 / m), ue = (0.5, v1 / m);
      n.tri(a, b, e, c, tex: 'nt_frond', ua: ua, ub: ub, uc: ue);
      n.tri(b, a, e, c, tex: 'nt_frond', ua: ub, ub: ua, uc: ue);
    }

    if (knee == null) {
      two(l, r, tip, 0, tip.y);
    } else {
      final kl = knee - across * 0.6, kr = knee + across * 0.6;
      two(l, r, kr, 0, knee.y);
      two(l, kr, kl, 0, knee.y);
      two(kl, kr, tip, knee.y, knee.y + 0.3);
    }
  }

  // The grass: clumps all over with no order to them, each a fan of
  // tall blades from one root leaning out their own ways, a short dark
  // one at their feet; some bent over, some dry.
  void clump(double x, double z, double top, int count) {
    final turn = q.of(0, 6.28);
    final dry = q.next() < 0.14;
    for (var b = 0; b < count; b++) {
      final a = turn + b * 2.4 + q.of(-0.5, 0.5);
      final way = Vector3(math.cos(a), 0, math.sin(a));
      final face = a + math.pi / 2 + q.of(-0.9, 0.9);
      final short = count > 3 && b == count - 1;
      final tall = short ? top * q.of(0.45, 0.62) : top * q.of(0.78, 1.0);
      final wide = (short ? q.of(0.1, 0.14) : q.of(0.06, 0.095)) * broad;
      final across = Vector3(math.cos(face), 0, math.sin(face)) * wide;
      final foot = Vector3(x, 0, z) + way * q.of(0.02, 0.14);
      final lean = (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall;
      final pick = q.next();
      final c = short
          ? _dwBladeDark
          : dry && pick < 0.7 || pick > 0.95
          ? _dwBladeDry
          : pick < 0.3
          ? _dwBladeDark
          : _dwBlade;
      if (!short && q.next() < 0.05) {
        final knee = foot + way * (lean * 0.7) + Vector3(0, tall * 0.84, 0);
        final over = Vector3(0, q.of(-0.2, -0.02) * f, 0);
        blade(
          foot,
          knee + way * (q.of(0.2, 0.36) * f) + over,
          across,
          c,
          knee: knee,
        );
      } else {
        blade(foot, foot + way * lean + Vector3(0, tall, 0), across, c);
      }
    }
  }

  // (Spread evenly, then each moved its own way: no gaps, no rows.)
  for (var i = 0; i < grid; i++) {
    for (var j = 0; j < grid; j++) {
      clump(
        -half + size * (i + q.of(0.0, 1.0)) / grid,
        -half + size * (j + q.of(0.0, 1.0)) / grid,
        high * q.of(0.84, 1.0),
        (i * 3 + j * 5) % 3 == 0 ? 4 : 5,
      );
    }
  }
  // (The rim: rooted along each side and leaning out over it, straw at
  // the foot, further here than there: they cover the dark's own edge,
  // and where another patch stands they are lost in its grass.)
  for (var e = 0; e < 4; e++) {
    for (var t = 0; t < rim; t++) {
      final along = -half + size * (t + q.of(0.0, 1.0)) / rim;
      final at = half + q.of(-0.16, 0.14);
      final (x, z, ox, oz) = switch (e) {
        0 => (at, along, 1.0, 0.0),
        1 => (-at, along, -1.0, 0.0),
        2 => (along, at, 0.0, 1.0),
        _ => (along, -at, 0.0, -1.0),
      };
      final far = (q.next() < 0.3 ? q.of(0.3, 0.5) : q.of(0.1, 0.3)) * broad;
      for (var b = 0; b < 3; b++) {
        final slew = q.of(-0.8, 0.8);
        final way = Vector3(
          ox * math.cos(slew) - oz * math.sin(slew),
          0,
          oz * math.cos(slew) + ox * math.sin(slew),
        );
        final foot = Vector3(x, 0, z) + Vector3(oz, 0, ox) * q.of(-0.12, 0.12);
        final tall = (b == 0 ? q.of(0.55, 0.8) : q.of(0.3, 0.55)) * f;
        blade(
          foot,
          foot + way * (far * q.of(0.7, 1.2)) + Vector3(0, tall, 0),
          Vector3(-way.z, 0, way.x) * (q.of(0.06, 0.1) * broad),
          b == 2 || q.next() < 0.35 ? _dwBladeDry : _dwBladeDark,
        );
      }
    }
  }
  // (Seed heads: a thin stalk over the blades, its plume leaning the
  // way the wind has it.)
  for (var i = 0; i < plumes; i++) {
    final foot = Vector3(q.of(-1.8, 1.8), 0, q.of(-1.8, 1.8));
    final wind = Vector3(0.9 + q.of(-0.2, 0.2), 0, 0.35 + q.of(-0.3, 0.3));
    final top = foot + wind * q.of(0.1, 0.25) + Vector3(0, high * q.of(1.02, 1.2), 0);
    final a = q.of(0, 3.14);
    blade(foot, top, Vector3(math.cos(a), 0, math.sin(a)) * 0.025, _dwBladeDry);
    _dwLimb(
      n,
      [
        top - Vector3(0, 0.06, 0),
        top + wind * 0.09 + Vector3(0, 0.14, 0),
        top + wind * q.of(0.26, 0.36) + Vector3(0, q.of(0.2, 0.32), 0),
      ],
      [0.012, q.of(0.04, 0.055), 0],
      3,
      i.isEven ? _dwPlume : _dwPlumeDark,
      tex: 'nt_frond',
    );
  }
  n.done();
}

// ------------------------------------------------------------- by water

/// A long leaf from [foot] by [mid] to its point [tip], [w0] and [w1]
/// either way [side] at its foot and middle; [low] below, [high] above.
void _dwLeaf(
  NtKit n,
  Vector3 foot,
  Vector3 mid,
  Vector3 tip,
  Vector3 side,
  double w0,
  double w1,
  int low,
  int high,
) {
  n.strip([foot, mid], [w0, w1], side, low, tex: 'nt_frond', m: 0.7);
  n.strip([mid, tip], [w1, 0], side, high, tex: 'nt_frond', m: 0.7);
}

/// Cattails standing between ([x0], [z0]) and ([x1], [z1]): [leaves]
/// long stiff leaves up to [high] m in [clusters] bunches, some dry and
/// broken over, and [heads] brown heads on their own stalks among them.
void _dwCattailStand(
  NtKit n,
  _DwRand q,
  double x0,
  double z0,
  double x1,
  double z1, {
  required int leaves,
  required int heads,
  required int clusters,
  double high = 2.1,
}) {
  final at = [
    for (var c = 0; c < clusters; c++)
      Vector3(
        x0 + (x1 - x0) * (c + q.of(0.1, 0.9)) / clusters,
        0,
        q.of(z0, z1),
      ),
  ];
  Vector3 spot() {
    final a = q.of(0, 6.28);
    return at[(q.next() * clusters).floor() % clusters] +
        Vector3(math.cos(a), 0, math.sin(a)) * q.of(0, 0.2);
  }

  for (var i = 0; i < leaves; i++) {
    final foot = spot();
    final a = q.of(0, 6.28), b = a + 1.57 + q.of(-0.8, 0.8);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final side = Vector3(math.cos(b), 0, math.sin(b));
    final tall = high * q.of(0.55, 1.0), lean = tall * q.of(0.04, 0.24);
    final dry = q.next() < 0.2;
    final mid = foot + way * (lean * 0.4) + Vector3(0, tall * 0.62, 0);
    // (A dry one is broken over at its middle.)
    final tip = dry && q.next() < 0.6
        ? mid + way * q.of(0.3, 0.55) + Vector3(0, q.of(-0.35, 0.05), 0)
        : foot + way * lean + Vector3(0, tall, 0);
    final pick = q.next();
    _dwLeaf(
      n,
      foot,
      mid,
      tip,
      side,
      0.034,
      0.027,
      dry ? _dwBladeDry : _dwBladeDark,
      dry
          ? _dwBladeDry
          : pick < 0.6
          ? _dwBlade
          : _dwBladeDark,
    );
  }
  for (var i = 0; i < heads; i++) {
    final foot = spot();
    final lean = Vector3(q.of(-0.08, 0.08), 1, q.of(-0.08, 0.08)).normalized();
    final from = foot + lean * (high * q.of(0.6, 0.84));
    final long = q.of(0.16, 0.24);
    n.strip([foot, from], const [0.014, 0.01], Vector3(1, 0, 0), _dwBlade);
    n.strip([foot, from], const [0.014, 0.01], Vector3(0, 0, 1), _dwBlade);
    _dwLimb(
      n,
      [
        from,
        from + lean * 0.02,
        from + lean * long,
        from + lean * (long + 0.16),
      ],
      const [0.012, 0.034, 0.03, 0],
      4,
      _dwCattail,
    );
  }
}

/// A clump of cattails, as at a pond's edge.
void _dwCattails(ShapeKit k) {
  final n = NtKit(k);
  final q = _DwRand(211);
  n.skin(
    [
      NtRing(-0.3, 0.6, _dwRoot, tex: 'nt_frond'),
      NtRing(0.05, 0.52, _dwRoot, rough: 0.15, tex: 'nt_frond'),
    ],
    6,
    seed: 3,
    apex: 0.09,
  );
  _dwCattailStand(
    n,
    q,
    -0.38,
    -0.38,
    0.38,
    0.38,
    leaves: 58,
    heads: 11,
    clusters: 6,
  );
  n.done();
}

/// 4 m of cattails along a bank (its length along x), low broad leaves
/// at their feet: set end to end they are one stand along a shore.
void _dwCattailBank(ShapeKit k) {
  final n = NtKit(k);
  final q = _DwRand(223);
  // (The dark at their roots: the same at both ends, so the pieces join.)
  const wide = [0.3, 0.42, 0.34, 0.45, 0.3];
  for (var i = 0; i < 4; i++) {
    final a = -2.0 + i, b = a + 1;
    for (final sgn in const [-1.0, 1.0]) {
      final m0 = Vector3(a, 0.06, 0), m1 = Vector3(b, 0.06, 0);
      final e0 = Vector3(a, 0.0, sgn * wide[i]);
      final e1 = Vector3(b, 0.0, sgn * wide[i + 1]);
      if (sgn > 0) {
        n.tri(m0, e0, e1, _dwRoot, tex: 'nt_frond');
        n.tri(m0, e1, m1, _dwRoot, tex: 'nt_frond');
      } else {
        n.tri(m0, e1, e0, _dwRoot, tex: 'nt_frond');
        n.tri(m0, m1, e1, _dwRoot, tex: 'nt_frond');
      }
    }
  }
  _dwCattailStand(
    n,
    q,
    -2,
    -0.3,
    2,
    0.3,
    leaves: 76,
    heads: 13,
    clusters: 11,
    high: 1.9,
  );
  // (Broad leaves low at the water's edge, a few to a plant.)
  for (var r = 0; r < 7; r++) {
    final c = Vector3(-2 + 4 * (r + q.of(0.2, 0.8)) / 7, 0, q.of(0.25, 0.5));
    final turn = q.of(0, 6.28);
    for (var l = 0; l < 4; l++) {
      final a = turn + l * 1.6 + q.of(-0.3, 0.3);
      final way = Vector3(math.cos(a), 0, math.sin(a));
      final side = Vector3(-way.z, 0, way.x);
      final long = q.of(0.24, 0.36);
      final foot = c + Vector3(0, 0.03, 0);
      final mid = c + way * (long * 0.55) + Vector3(0, q.of(0.12, 0.2), 0);
      final tip = c + way * long + Vector3(0, q.of(0.06, 0.16), 0);
      final tone = l.isEven ? _dwBroad : _dwBladeDark;
      for (final sgn in const [-1.0, 1.0]) {
        final e = mid + side * (sgn * long * 0.3) - Vector3(0, 0.03, 0);
        n.tri(foot, sgn > 0 ? e : tip, sgn > 0 ? tip : e, tone, tex: 'nt_leaf');
        n.tri(foot, sgn > 0 ? tip : e, sgn > 0 ? e : tip, tone, tex: 'nt_leaf');
      }
    }
  }
  n.done();
}

/// A clump of tall reeds: stems straw below and green above, their
/// leaves standing off them, feathery heads hanging over at the top and
/// last year's dead blades fallen about their feet.
void _dwReedClump(ShapeKit k) {
  final n = NtKit(k);
  final q = _DwRand(239);
  n.skin(
    [
      NtRing(-0.3, 0.85, _dwBladeDry, tex: 'nt_frond'),
      NtRing(0.07, 0.72, _dwBladeDry, rough: 0.18, tex: 'nt_frond'),
    ],
    7,
    seed: 5,
    apex: 0.14,
  );
  Vector3 spot() {
    final a = q.of(0, 6.28), r = 0.66 * math.sqrt(q.next());
    return Vector3(math.cos(a) * r, 0, math.sin(a) * r);
  }

  for (var i = 0; i < 44; i++) {
    final foot = spot();
    // (Out from the clump's middle, more the nearer its edge.)
    final way = (foot + Vector3(q.of(-0.3, 0.3), 0, q.of(-0.3, 0.3)))
      ..y = 0;
    final out = way.length < 1e-3 ? Vector3(1, 0, 0) : way.normalized();
    final b = q.of(0, 6.28);
    final side = Vector3(math.cos(b), 0, math.sin(b));
    final tall = q.of(1.5, 2.15), lean = tall * (0.03 + 0.2 * foot.length);
    final mid = foot + out * (lean * 0.35) + Vector3(0, tall * q.of(0.4, 0.52), 0);
    final tip = foot + out * lean + Vector3(0, tall, 0);
    final green = q.next() < 0.6 ? _dwReed : _dwBladeDark;
    _dwLeaf(n, foot, mid, tip, side, 0.028, 0.03, _dwBladeDry, green);
    // (A leaf or two off the stem, out and up.)
    for (var l = 0; l < 2; l++) {
      final from = mid + (tip - mid) * q.of(0.05, 0.6);
      final a = q.of(0, 6.28);
      final off = Vector3(math.cos(a), 0, math.sin(a));
      final end = from + off * q.of(0.3, 0.5) + Vector3(0, q.of(0.05, 0.4), 0);
      final w = Vector3(-off.z, 0, off.x) * 0.03;
      n.tri(from - w, from + w, end, green, tex: 'nt_frond', uc: (0.5, 1));
      n.tri(from + w, from - w, end, green, tex: 'nt_frond', uc: (0.5, 1));
    }
  }
  for (var i = 0; i < 18; i++) {
    final foot = spot();
    final a = q.of(0, 6.28);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final top = foot + way * q.of(0.1, 0.45) + Vector3(0, q.of(2.1, 2.6), 0);
    n.strip([foot, top], const [0.012, 0.009], Vector3(-way.z, 0, way.x), _dwBladeDry);
    // (The head: out, over and hanging.)
    n.strip(
      [
        top,
        top + way * 0.16 + Vector3(0, 0.07, 0),
        top + way * q.of(0.32, 0.42) + Vector3(0, q.of(-0.14, -0.02), 0),
      ],
      const [0.014, 0.06, 0],
      Vector3(-way.z, 0.4, way.x),
      i % 3 == 0 ? _dwPlumeDark : _dwPlume,
      tex: 'nt_frond',
    );
  }
  for (var i = 0; i < 26; i++) {
    final a = q.of(0, 6.28);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final foot = way * q.of(0.3, 0.7);
    final end = foot + way * q.of(0.35, 0.6) + Vector3(0, q.of(0.08, 0.5), 0);
    final w = Vector3(-way.z, 0, way.x) * 0.035;
    n.tri(foot - w, foot + w, end, _dwBladeDry, tex: 'nt_frond', uc: (0.5, 1));
    n.tri(foot + w, foot - w, end, _dwBladeDry, tex: 'nt_frond', uc: (0.5, 1));
  }
  n.done();
}

'''
s=s[:a]+new+s[b:]
def rep(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a))
    s=s.replace(a,b)
rep("const _dwBladeDry = 0xFF7C7350, _dwRoot = 0xFF1E241A;","""const _dwBladeDry = 0xFF7C7350, _dwRoot = 0xFF1E241A;
const _dwReed = 0xFF4C5C38, _dwBroad = 0xFF3C5030;
const _dwPlume = 0xFFA89C7C, _dwPlumeDark = 0xFF857858;
const _dwCattail = 0xFF3C281C;""")
rep("""        ('ntdGrassDeep', 'Deep grass', 8, 1.1, (k) => _dwGrass(k, 1)),
        ('ntdGrassDeep2', 'Deep grass, another', 8, 1.1, (k) => _dwGrass(k, 2)),
""","""        (
          'ntdGrassKnee',
          'Grass, knee high',
          8,
          0.55,
          (k) => _dwGrass(k, 3, high: 0.5, grid: 7, rim: 5),
        ),
        (
          'ntdGrassKnee2',
          'Grass, knee high, another',
          8,
          0.55,
          (k) => _dwGrass(k, 4, high: 0.5, grid: 7, rim: 5),
        ),
        ('ntdGrassDeep', 'Grass, waist high', 8, 1.0, (k) => _dwGrass(k, 1)),
        (
          'ntdGrassDeep2',
          'Grass, waist high, another',
          8,
          1.0,
          (k) => _dwGrass(k, 2),
        ),
        (
          'ntdGrassHead',
          'Grass, head high',
          8,
          2.0,
          (k) => _dwGrass(k, 5, high: 1.6, rim: 6, plumes: 9),
        ),
        (
          'ntdGrassHead2',
          'Grass, head high, another',
          8,
          2.0,
          (k) => _dwGrass(k, 6, high: 1.6, rim: 6, plumes: 6),
        ),
        ('ntdCattails', 'Cattails, a clump', 3, 2.3, _dwCattails),
        ('ntdReedClump', 'Reeds, a tall clump', 4, 2.7, _dwReedClump),
""")
rep("""  RoomObjectType(
    'ntdPineWall',""","""  RoomObjectType(
    'ntdCattailBank',
    'Cattails, 4 m of bank',
    'Forest',
    8,
    2,
    2.1,
    _dwCattailBank,
    tags: _frPhoto,
  ),
  RoomObjectType(
    'ntdPineWall',""")
i=s.index("  'ntdGrassDeep': [")
j=s.index("};",i)
s=s[:i]+"""  'ntdGrassKnee': _dwGrassSlots,
  'ntdGrassKnee2': _dwGrassSlots,
  'ntdGrassDeep': _dwGrassSlots,
  'ntdGrassDeep2': _dwGrassSlots,
  'ntdGrassHead': _dwGrassPlumeSlots,
  'ntdGrassHead2': _dwGrassPlumeSlots,
  'ntdCattails': _dwCattailSlots,
  'ntdCattailBank': _dwCattailSlots,
  'ntdReedClump': [
    ColourSlot('body', [_dwReed, _dwBladeDark, _dwBladeDry]),
    ColourSlot('trim', [_dwPlume, _dwPlumeDark]),
  ],
"""+s[j:]
rep("const _darkWoodsSlots = <String, List<ColourSlot>>{","""const _dwGrassSlots = [
  ColourSlot('body', [_dwBlade, _dwBladeDark, _dwBladeDry, _dwRoot]),
];
const _dwGrassPlumeSlots = [
  ColourSlot('body', [_dwBlade, _dwBladeDark, _dwBladeDry, _dwRoot]),
  ColourSlot('trim', [_dwPlume, _dwPlumeDark]),
];
const _dwCattailSlots = [
  ColourSlot('body', [_dwBlade, _dwBladeDark, _dwBladeDry, _dwRoot, _dwBroad]),
  ColourSlot('trim', [_dwCattail]),
];
const _darkWoodsSlots = <String, List<ColourSlot>>{""")
# header comment
i=s.index("//   ntdGrassDeep, ntdGrassDeep2")
j=s.index("\n\nconst _dwNeedle")
s=s[:i]+"""//   ntdGrassKnee(2), ntdGrassDeep(2),        4 x 4 m of thick grass, knee
//   ntdGrassHead(2)                            high (0.5 m), waist high
//                                              (0.95 m) and head high
//                                              (1.6 m, plumes over it):
//                                              one family, any of them
//                                              meeting any other with no
//                                              gap
//   ntdCattails, ntdCattailBank                cattails for the water's
//                                              edge: a clump, and 4 m of
//                                              bank that joins end to end
//   ntdReedClump                               tall reeds, feathery heads"""+s[j:]
open(p,'w').write(s)

t='tool/dark_woods_sheet_test.dart'
s=open(t).read()
rep("""    Future<ui.Image> shot(
      RoomDesign d,
      double dist,
      double up,
      double h,
    ) async {""","""    Future<ui.Image> shot(
      RoomDesign d,
      double dist,
      double up,
      double h, {
      List<Node> extra = const [],
    }) async {""")
rep("      s.root.add(view.root);\n","      s.root.add(view.root);\n      extra.forEach(s.root.add);\n")
rep("    if (_only == '' && _scene != 'edge') {\n      var d = land(100);","""    if (_only == '' && (_scene == '' || _scene == 'steps')) {
      // (The three heights of grass side by side, a 1.7 m post in each.)
      var d = land(100);
      for (final (i, id) in const [
        'ntdGrassKnee', 'ntdGrassDeep', 'ntdGrassHead', //
      ].indexed) {
        d = put(d, id, 38 + i * 8, 46);
        d = put(d, '${id}2', 38 + i * 8, 38, 1);
      }
      await sheet('steps', [
        (
          'knee, waist, head; posts 1.7 m',
          await shot(
            d,
            11,
            1.7,
            0.8,
            extra: [
              for (final x in const [-4.0, 0.0, 4.0])
                Node(
                  mesh: boxMesh(0.1, 1.7, 0.1),
                  material: Surface(color: 0xFFE8E0D0),
                  position: Vector3(x, 0.85, 1.5),
                ),
            ],
          ),
        ),
      ]);
    }
    if (_only == '' && (_scene == '' || _scene == 'grass')) {
      var d = land(100);""")
rep("    if (_only == '' && _scene != 'grass') {","    if (_only == '' && (_scene == '' || _scene == 'edge')) {")
rep("//   (ONLY=ntdPineTall: one piece, or SCENE=edge / SCENE=grass)","//   (ONLY=ntdPineTall: one piece, or SCENE=edge / SCENE=grass /\n//   SCENE=steps: the three heights of grass side by side)")
open(t,'w').write(s)
