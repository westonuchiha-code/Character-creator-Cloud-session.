import re
p='lib/src/dark_woods.dart'
s=open(p).read()
def rep(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a))
    s=s.replace(a,b)
# wall
rep("  (2.1, 4.3, 0.6),\n  (3.0, 4.9, 1.0),\n  (3.7, 3.6, 0.3),","  (2.1, 5.0, 0.6),\n  (3.0, 5.7, 1.0),\n  (3.7, 3.8, 0.3),")
rep("  row(0.6, 1.3, (m, arc) {","  row(0.6, 1.1, (m, arc) {")
rep("    const tiers = 9;\n    for (var t = 0; t < tiers; t++) {\n      final u = t / tiers;","    const tiers = 8;\n    for (var t = 0; t < tiers; t++) {\n      final u = t / tiers;")
# grass: blade breadth, bent share, underlay pulled in
rep("  final broad = 0.5 + 0.5 * f;","  final broad = f < 1 ? 0.92 : 1.0;")
rep("  int plumes = 0,\n}) {","  int plumes = 0,\n  double bent = 0.05,\n}) {")
rep("if (!short && q.next() < 0.05) {","if (!short && q.next() < bent) {")
rep("    final start = (from + to) * 0.5 + out * (half - inner) - along * half;","    // (Pulled in under the blades: the rim's cover it.)\n    final start =\n        (from + to) * 0.5 + out * (half - 0.2 - inner) - along * half;")
rep("      final at = half + q.of(-0.16, 0.14);","      final at = half + q.of(-0.3, 0.08);")
# plumes: paler, longer, slimmer
rep("const _dwPlume = 0xFFA89C7C, _dwPlumeDark = 0xFF857858;","const _dwPlume = 0xFFD2C8A8, _dwPlumeDark = 0xFFAA9E7E;")
i=s.index("    _dwLimb(\n      n,\n      [\n        top - Vector3(0, 0.06, 0),")
j=s.index("  n.done();",i)
s=s[:i]+r'''    final long = q.of(0.42, 0.6);
    _dwLimb(
      n,
      [
        top - Vector3(0, 0.05, 0),
        top + wind * (long * 0.3) + Vector3(0, long * 0.42, 0),
        top + wind * (long * 0.75) + Vector3(0, long * 0.62, 0),
        top + wind * (long * 1.15) + Vector3(0, long * 0.56, 0),
      ],
      [0.01, q.of(0.036, 0.048), 0.028, 0],
      3,
      i.isEven ? _dwPlume : _dwPlumeDark,
      tex: 'nt_frond',
    );
  }
'''+s[j:]
# registry
rep("(k) => _dwGrass(k, 3, high: 0.5, grid: 7, rim: 5),","(k) => _dwGrass(k, 3, high: 0.5, rim: 5, thin: true),")
rep("(k) => _dwGrass(k, 4, high: 0.5, grid: 7, rim: 5),","(k) => _dwGrass(k, 4, high: 0.5, rim: 5, thin: true),")
rep("(k) => _dwGrass(k, 5, high: 1.6, rim: 6, plumes: 9),","(k) => _dwGrass(k, 5, high: 1.6, grid: 7, rim: 6, plumes: 8, bent: 0.14),")
rep("(k) => _dwGrass(k, 6, high: 1.6, rim: 6, plumes: 6),","(k) => _dwGrass(k, 6, high: 1.6, grid: 7, rim: 6, plumes: 5, bent: 0.14),")
rep("  double bent = 0.05,\n}) {","  double bent = 0.05,\n  bool thin = false,\n}) {")
rep("        (i * 3 + j * 5) % 3 == 0 ? 4 : 5,\n","        thin\n            ? ((i + j).isEven ? 3 : 4)\n            : (i * 3 + j * 5) % 3 == 0\n            ? 4\n            : 5,\n")
rep("/// stalks, standing over the blades.","/// stalks, standing over the blades. [bent]: how many of its blades\n/// hang over at the tip; [thin]: fewer blades to a clump (short grass).")
# tuffets flatter
rep("      NtRing(-0.3, 0.6, _dwRoot, tex: 'nt_frond'),\n      NtRing(0.05, 0.52, _dwRoot, rough: 0.15, tex: 'nt_frond'),\n    ],\n    6,\n    seed: 3,\n    apex: 0.09,","      NtRing(-0.3, 0.62, _dwRoot, tex: 'nt_frond'),\n      NtRing(0, 0.6, _dwRoot, rough: 0.15, tex: 'nt_frond'),\n    ],\n    6,\n    seed: 3,\n    apex: 0.07,")
rep("      NtRing(-0.3, 0.85, _dwBladeDry, tex: 'nt_frond'),\n      NtRing(0.07, 0.72, _dwBladeDry, rough: 0.18, tex: 'nt_frond'),\n    ],\n    7,\n    seed: 5,\n    apex: 0.14,","      NtRing(-0.3, 0.86, _dwBladeDry, tex: 'nt_frond'),\n      NtRing(0, 0.84, _dwBladeDry, rough: 0.18, tex: 'nt_frond'),\n    ],\n    7,\n    seed: 5,\n    apex: 0.1,")
rep("    leaves: 76,","    leaves: 66,")
# reed heads slimmer, hanging
s,nn=re.subn(r"top \+ way \* 0\.16 \+ Vector3\(0, 0\.07, 0\),\s*top \+ way \* q\.of\(0\.32, 0\.42\) \+ Vector3\(0, q\.of\(-0\.14, -0\.02\), 0\),\s*\],\s*const \[0\.014, 0\.06, 0\],","top + way * 0.2 + Vector3(0, 0.05, 0),\n        top + way * q.of(0.42, 0.55) + Vector3(0, q.of(-0.26, -0.1), 0),\n      ],\n      const [0.012, 0.042, 0],",s); assert nn==1
open(p,'w').write(s)
