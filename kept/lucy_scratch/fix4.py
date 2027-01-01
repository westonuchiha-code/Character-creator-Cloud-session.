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
import re
# remove probe (whatever the formatter made of it)
s,n1=re.subn(r"  for \(final q in pts\) \{\s*if \(q\.y > dwTopProbe\) (\{\s*)?dwTopProbe = q\.y;\s*(\}\s*)?\}\n","",s); assert n1==1
s,n1=re.subn(r"var dwTopProbe = 0\.0;\n\n?","",s); assert n1==1
rep("  dwTopProbe = 0;\n","")
rep("  print('DEADTOP $kind $dwTopProbe');\n","")
# 1. the wood's dark
rep("_dwShade = 0xFF0E1211;","_dwShade = 0xFF0B1316;")
rep("  // (No needles to it: it is the shadow under the trees.)\n  k.mesh(wood.build(Matrix4.identity()), _dwShade);","  // (A blue-black: the realistic look brings every green up to a leaf's\n  // green, and this is the shadow under the trees.)\n  _frNature(k, wood, Matrix4.identity(), _dwShade, 'nt_needle');")
rep("  (2.1, 5.6, 0.7),\n  (3.0, 6.6, 1.0),\n  (3.7, 4.0, 0.3),","  (2.1, 4.3, 0.6),\n  (3.0, 4.9, 1.0),\n  (3.7, 3.6, 0.3),")
rep("final top = rag * (3.4 * _flHash(q.i, 31 + seed * 13) - 0.8);","final top = rag * (1.6 * _flHash(q.i, 31 + seed * 13) - 0.4);")
# 2. back row
cut("    // (Far back in the wood's dark only an outline is seen","  n.done();\n\n  // The wood behind them, one dark mass",r'''    // (Far back in the wood's dark only an outline is seen: a stem and
    // hanging boughs, each a flat spray turned its own way, long and
    // short, some gone.)
    final foot = Vector3(x, y + tall * 0.2, z);
    const tiers = 9;
    for (var t = 0; t < tiers; t++) {
      final u = t / tiers;
      for (var b = 0; b < 3; b++) {
        double g(int i) => _flHash(m * 64 + t * 4 + b, seed * 7 + 50 + i);
        if (g(0) < 0.2 && t > 0) continue;
        final a = 6.28 * (b / 3 + g(1) * 0.3 + t * 0.21);
        final side = Vector3(math.cos(a), 0, math.sin(a));
        final lo = foot + Vector3(0, tall * 0.8 * (u + 0.07 * g(2)), 0);
        final hi = lo + Vector3(0, tall * 0.8 / tiers * (0.7 + 0.9 * g(3)), 0);
        final reach = (1.7 - 1.45 * u) * s * (0.45 + 0.75 * g(4));
        final tip =
            lo + side * reach - Vector3(0, reach * (0.3 + 0.6 * g(5)), 0);
        final c = g(6) < 0.5 ? _dwNeedleDark : _dwNeedle;
        n.tri(lo, hi, tip, c, tex: 'nt_needle', ub: (0, 1), uc: (1, 0));
        n.tri(hi, lo, tip, c, tex: 'nt_needle', ua: (0, 1), uc: (1, 0));
      }
    }
    final crown = foot + Vector3(0, tall * 0.8, 0);
    _dwLimb(n, [foot, crown], [0.07 * s, 0], 3, _dwBarkDark);
  });
''')
# 3. dead tree tops run into their limbs
rep('''      ring(fork * 0.9, neck * 1.25, _dwDeadDark, turn: 0.5),
      ring(fork, neck * 1.05, _dwDead),
    ],
    6,
    seed: 5 + kind,
    apex: fork + neck * 0.5,''','''      if (kind == 0) ...[
        ring(fork * 0.9, neck * 1.25, _dwDeadDark, turn: 0.5),
        ring(fork, neck * 1.05, _dwDead),
      ] else ...[
        // (No flat top: the trunk draws in and goes on up into its
        // leading limb, the others leaving through its shoulders.)
        ring(fork * 0.84, neck * 1.3, _dwDeadDark, turn: 0.5),
        ring(fork + 0.15, neck * 0.95, _dwDead, lead: 0.1),
        ring(fork + 0.6, neck * 0.5, _dwDeadDark, turn: 0.5, lead: 0.36),
      ],
    ],
    6,
    seed: 5 + kind,
    apex: fork + (kind == 0 ? neck * 0.5 : 0.95),''')
rep("  NtRing ring(double y, double r, int c, {double lobe = 0, double turn = 0}) {\n    final (cx, cz) = mid(y);","  // (The way its leading limb goes.)\n  final (lx, lz) = const [(0.0, 0.0), (0.96, 0.3), (0.99, 0.1)][kind];\n  NtRing ring(\n    double y,\n    double r,\n    int c, {\n    double lobe = 0,\n    double turn = 0,\n    double lead = 0,\n  }) {\n    final (mx, mz) = mid(y);\n    final cx = mx + lx * lead, cz = mz + lz * lead;")
rep("  final top = Vector3(cx, fork - 0.15, cz);","  final top = Vector3(cx, fork - (kind == 0 ? 0.15 : 0.4), cz);")
rep("neck * (len > 3 ? 0.9 : 0.6),","neck * (len > 3 ? 0.95 : 0.7),")
rep("          neck * 0.8,\n          0,\n          curl: Vector3(0.1, 0.3, 0),","          neck * (len > 2.8 ? 0.95 : 0.8),\n          0,\n          curl: Vector3(0.1, 0.3, 0),")
rep("('ntdDeadLean', 'Dead tree, leaning', 2, 5,","('ntdDeadLean', 'Dead tree, leaning', 2, 5.3,")
open(p,'w').write(s)
