import re
p='lib/src/dark_woods.dart'
s=open(p).read()
def rep(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a))
    s=s.replace(a,b)
s,n=re.subn(r"    // \(Pulled in under the blades: the rim's cover it\.\)\n    final start =\s*\(from \+ to\) \* 0\.5 \+ out \* \(half - 0\.2 - inner\) - along \* half;","    final start = (from + to) * 0.5 + out * (half - inner) - along * half;",s); assert n==1
# rim: the third blade lies low and long, straw over the dark's edge
rep("        final tall = (b == 0 ? q.of(0.55, 0.8) : q.of(0.3, 0.55)) * f;","        final tall =\n            (b == 0\n                ? q.of(0.55, 0.8)\n                : b == 1\n                ? q.of(0.3, 0.55)\n                : q.of(0.1, 0.22)) *\n            f;")
rep("          foot + way * (far * q.of(0.7, 1.2)) + Vector3(0, tall, 0),","          foot +\n              way * (b == 2 ? q.of(0.38, 0.6) : far * q.of(0.7, 1.2)) +\n              Vector3(0, tall, 0),")
rep("      final at = half + q.of(-0.3, 0.08);","      final at = half + q.of(-0.22, 0.1);")
# short grass fans out wider
rep("      final lean = (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall;","      final lean =\n          (b == 0 ? q.of(0, 0.08) : q.of(0.12, 0.42)) * tall * (thin ? 1.8 : 1);")
# wall: tops of the trees beyond, standing on the wood's dark
rep("  _frNature(k, wood, Matrix4.identity(), _dwShade, 'nt_needle');\n}","""  // (And out of it the tops of the trees beyond, dark and flat, close
  // together and no two alike: between the crowns in front there is
  // more wood, never the sky down low or the mass's own top.)
  row(0.2, 0.55, (m, arc) {
    double h(int i) => _flHash(m, seed * 7 + 80 + i);
    final (x, y, z, fx, fz) = stand(arc, 2.9 + 0.5 * h(1), 0);
    final side = Vector3(-fz, 0, fx);
    final foot = Vector3(x, y + 3.5 * s, z);
    final tall = height * (0.55 + 0.42 * h(2));
    final wide = (0.5 + 0.4 * h(3)) * s;
    final knee = foot + side * (wide * (h(4) - 0.5)) + Vector3(0, tall * 0.55, 0);
    final tip = Vector3(x + side.x * 0.3 * (h(5) - 0.5), y + tall, z);
    for (final (a, b, c) in [
      (foot - side * wide, foot + side * wide, knee),
      (knee - side * (wide * 0.6), knee + side * (wide * 0.6) - Vector3(0, 0.5, 0), tip),
    ]) {
      wood.tris.clear();
      wood.tri(a, b, c, (0, 0), (1, 0), (0.5, 1), Vector3(fx, 0, fz));
      wood.tri(a, b, c, (0, 0), (1, 0), (0.5, 1), Vector3(-fx, 0, -fz));
      tops.tris.addAll(wood.tris);
    }
  });
  _frNature(k, tops, Matrix4.identity(), _dwShade, 'nt_needle');
}""")
rep("  _frNature(k, wood, Matrix4.identity(), _dwShade, 'nt_needle');\n  // (And out of it","  _frNature(k, wood, Matrix4.identity(), _dwShade, 'nt_needle');\n  final tops = AgGeo();\n  // (And out of it")
open(p,'w').write(s)
