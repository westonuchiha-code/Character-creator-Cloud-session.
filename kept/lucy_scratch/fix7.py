import re
p='lib/src/dark_woods.dart'
s=open(p).read()
def rep(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a))
    s=s.replace(a,b)
def cut(a,b,new):
    global s
    i=s.index(a); j=s.index(b,i)
    s=s[:i]+new+s[j:]
# 8. leaning pine: needles to the tip
rep("        snags: 6,\n        dead: true,\n","        snags: 6,\n")
# 7/3. the base: low, the ground's own green, a ragged outline
rep("const _dwBladeDry = 0xFF7C7350, _dwRoot = 0xFF1E241A;","const _dwBladeDry = 0xFF7C7350, _dwRoot = 0xFF9CCB84;")
cut("  // Down among the roots, the grass's own dark","  // A blade from [foot] to [tip]",r'''  // Under the blades a mat lying on the ground, the green of a lawn:
  // whatever the ground is, it is grass between the blades. Its outline
  // is ragged, and each side the next patch's turned about: they lock
  // together, and a field's own edge is no line.
  const jag = [0.0, 0.26, -0.1, 0.2, -0.24, 0.0, 0.24, -0.2, 0.1, -0.26, 0.0];
  void under(Vector3 a, Vector3 b, Vector3 c) => n.tri(
    a,
    b,
    c,
    _dwRoot,
    tex: 'nt_leaf',
    ua: (a.x / 3, a.z / 3),
    ub: (b.x / 3, b.z / 3),
    uc: (c.x / 3, c.z / 3),
  );
  const inner = 1.45;
  final ring = [
    for (final (x, z) in const [(1, 1), (1, -1), (-1, -1), (-1, 1)])
      Vector3(x * inner, 0.03, z * inner),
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
          ..y = 0.015,
    ];
    for (var i = 0; i < 10; i++) {
      under(i < 5 ? from : to, edge[i], edge[i + 1]);
    }
    under(from, edge[5], to);
  }

''')
# 2. the blades' picture runs along them
cut("    void two(Vector3 a, Vector3 b, Vector3 e, double v0, double v1) {","    if (knee == null) {",r'''    // (A narrow strip of the leaf picture, drawn out along the blade:
    // its marks run from root to tip.)
    final u = q.next();
    void two(Vector3 a, Vector3 b, Vector3 e, double v0, double v1) {
      const m = 6.0;
      final ua = (u - 0.03, v0 / m), ub = (u + 0.03, v0 / m);
      final ue = (u, v1 / m);
      n.tri(a, b, e, c, tex: 'nt_frond', ua: ua, ub: ub, uc: ue);
      n.tri(b, a, e, c, tex: 'nt_frond', ua: ub, ub: ua, uc: ue);
    }

''')
rep("  n.strip([foot, mid], [w0, w1], side, low, tex: 'nt_frond', m: 0.7);\n  n.strip([mid, tip], [w1, 0], side, high, tex: 'nt_frond', m: 0.7);","  // (The leaf picture drawn out along it: its marks run root to tip.)\n  n.strip([foot, mid], [w0, w1], side, low, tex: 'nt_frond', m: 6);\n  n.strip([mid, tip], [w1, 0], side, high, tex: 'nt_frond', m: 6);")
# rim: third blade low and long, straw
rep("        final tall = (b == 0 ? q.of(0.55, 0.8) : q.of(0.3, 0.55)) * f;","        final tall =\n            (b == 0\n                ? q.of(0.55, 0.8)\n                : b == 1\n                ? q.of(0.3, 0.55)\n                : q.of(0.1, 0.22)) *\n            f;")
rep("          foot + way * (far * q.of(0.7, 1.2)) + Vector3(0, tall, 0),","          foot +\n              way * (b == 2 ? q.of(0.38, 0.6) : far * q.of(0.7, 1.2)) +\n              Vector3(0, tall, 0),")
rep("      final lean = (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall;","      final lean =\n          (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall * (thin ? 1.7 : 1);")
# 3. knee: many small clumps all over
rep("            ? ((i + j).isEven ? 3 : 4)","            ? ((i + j).isEven ? 2 : 3)")
rep("(k) => _dwGrass(k, 3, high: 0.5, rim: 5, thin: true),","(k) => _dwGrass(k, 3, high: 0.5, grid: 10, rim: 4, thin: true),")
rep("(k) => _dwGrass(k, 4, high: 0.5, rim: 5, thin: true),","(k) => _dwGrass(k, 4, high: 0.5, grid: 10, rim: 4, thin: true),")
# 4. plumes
cut("  // (Seed heads: a thin stalk over the blades","  n.done();\n}\n\n// ------------------------------------------------------------- by water",r'''  // (Seed heads, all leaning the way the wind has them: a thin stalk,
  // and down its top a fan of thin slips out to one side, each to its
  // own point and hanging a little. Most stand over the blades, some
  // low among them.)
  for (var i = 0; i < plumes; i++) {
    final foot = Vector3(q.of(-1.8, 1.8), 0, q.of(-1.8, 1.8));
    final wa = 0.4 + q.of(-0.25, 0.25);
    final wind = Vector3(math.cos(wa), 0, math.sin(wa));
    final up = high * (i % 3 == 2 ? q.of(0.72, 0.92) : q.of(1.04, 1.24));
    final top = foot + wind * q.of(0.1, 0.25) + Vector3(0, up, 0);
    final a = q.of(0, 3.14);
    blade(foot, top, Vector3(math.cos(a), 0, math.sin(a)) * 0.022, _dwBladeDry);
    for (var sl = 0; sl < 5; sl++) {
      final from = top - Vector3(0, 0.07 * sl, 0);
      final tilt = 0.35 + 0.22 * sl + q.of(-0.1, 0.1);
      final sa = wa + q.of(-0.35, 0.35);
      final long = q.of(0.3, 0.48) * (1 - 0.08 * sl);
      final tip =
          from +
          Vector3(math.cos(sa), 0, math.sin(sa)) * (long * math.sin(tilt)) +
          Vector3(0, long * math.cos(tilt) - long * 0.22, 0);
      final w = Vector3(0, 0.035, 0);
      final c = (i + sl).isEven ? _dwPlume : _dwPlumeDark;
      n.tri(from - w, from + w, tip, c, tex: 'nt_frond', uc: (0.05, 0.1));
      n.tri(from + w, from - w, tip, c, tex: 'nt_frond', uc: (0.05, 0.1));
    }
  }
''')
# 1/5/6. cattails
rep("  required int clusters,\n  double high = 2.1,\n}) {","  required int clusters,\n  double high = 2.1,\n  double least = 0.55,\n  int fill = 0,\n  int feet = 0,\n}) {")
rep("    final tall = high * q.of(0.55, 1.0), lean = tall * q.of(0.04, 0.24);","    final tall = high * q.of(least, 1.0), lean = tall * q.of(0.04, 0.24);")
cut("  for (var i = 0; i < heads; i++) {\n    final foot = spot();","/// A clump of cattails, as at a pond's edge.",r'''  // (Plain blades among them, and short ones leaning out round the
  // foot: they stand in the ground, or in the water.)
  for (var i = 0; i < fill + feet; i++) {
    final low = i >= fill;
    final foot = spot();
    final a = q.of(0, 6.28), b = a + 1.57 + q.of(-0.8, 0.8);
    final way = Vector3(math.cos(a), 0, math.sin(a));
    final w = Vector3(math.cos(b), 0, math.sin(b)) * (low ? 0.03 : 0.036);
    final tall = low ? q.of(0.2, 0.45) : high * q.of(0.3, 0.8);
    final tip =
        foot + way * (low ? q.of(0.25, 0.5) : tall * q.of(0.05, 0.3)) +
        Vector3(0, tall, 0);
    final c = low && i.isEven || q.next() < 0.2 ? _dwBladeDry : _dwBladeDark;
    final u = q.next();
    final ua = (u - 0.03, 0.0), ub = (u + 0.03, 0.0), ue = (u, tall / 6);
    n.tri(foot - w, foot + w, tip, c, tex: 'nt_frond', ua: ua, ub: ub, uc: ue);
    n.tri(foot + w, foot - w, tip, c, tex: 'nt_frond', ua: ub, ub: ua, uc: ue);
  }
  // (The heads: each a plain sausage, as thick all its length and blunt
  // at both ends, on a stalk of its own, a thin spike standing out of
  // its top.)
  for (var i = 0; i < heads; i++) {
    final foot = spot();
    final lean = Vector3(q.of(-0.08, 0.08), 1, q.of(-0.08, 0.08)).normalized();
    final from = foot + lean * (high * q.of(0.6, 0.84));
    final long = q.of(0.2, 0.28);
    final a = q.of(0, 3.14);
    n.strip(
      [foot, from],
      const [0.014, 0.011],
      Vector3(math.cos(a), 0, math.sin(a)),
      _dwBlade,
    );
    final end = from + lean * long;
    _dwLimb(
      n,
      [from, from + lean * 0.022, end - lean * 0.022, end],
      const [0.014, 0.033, 0.033, 0.014],
      4,
      _dwCattail,
    );
    _dwLimb(n, [end, end + lean * q.of(0.1, 0.16)], const [0.008, 0], 3, _dwBlade);
  }
}

''')
# clump: no slab
s,n=re.subn(r"  n\.skin\(\s*\[\s*NtRing\(-0\.3, 0\.62, _dwRoot, tex: 'nt_frond'\),.*?apex: 0\.07,\s*\);\n","",s,flags=re.S); assert n==1
rep("    leaves: 58,\n    heads: 11,\n    clusters: 6,\n","    leaves: 54,\n    heads: 10,\n    clusters: 6,\n    feet: 14,\n")
# reed: no slab
s,n=re.subn(r"  n\.skin\(\s*\[\s*NtRing\(-0\.3, 0\.86, _dwBladeDry, tex: 'nt_frond'\),.*?apex: 0\.1,\s*\);\n","",s,flags=re.S); assert n==1
# bank: no strip, thicker, past its ends
cut("  // (The dark at their roots: the same at both ends, so the pieces join.)","  _dwCattailStand(\n    n,\n    q,\n    -2,","")
rep("  _dwCattailStand(\n    n,\n    q,\n    -2,\n    -0.3,\n    2,\n    0.3,\n    leaves: 66,\n    heads: 13,\n    clusters: 11,\n    high: 1.9,\n  );","  // (Its bunches go on a little past both ends, into the next piece's.)\n  _dwCattailStand(\n    n,\n    q,\n    -2.15,\n    -0.3,\n    2.15,\n    0.3,\n    leaves: 56,\n    heads: 9,\n    clusters: 13,\n    high: 1.95,\n    least: 0.42,\n    fill: 64,\n    feet: 12,\n  );")
rep("  for (var r = 0; r < 7; r++) {\n    final c = Vector3(-2 + 4 * (r + q.of(0.2, 0.8)) / 7, 0, q.of(0.25, 0.5));","  for (var r = 0; r < 5; r++) {\n    final c = Vector3(-2 + 4 * (r + q.of(0.2, 0.8)) / 5, 0, q.of(0.25, 0.5));")
rep("      final long = q.of(0.24, 0.36);","      final long = q.of(0.3, 0.45);")
# doc comment of grass
rep("/// every height, knee high, waist high or head high, the same dark at\n/// its roots, the same blades and the same sides,","/// every height, knee high, waist high or head high, the same mat\n/// under it, the same blades and the same sides,")
open(p,'w').write(s)
