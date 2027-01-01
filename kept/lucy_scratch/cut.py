import sys
src,dst=sys.argv[1:3]
s=open(src).read()
def rep(o,n,c=1):
    global s
    assert s.count(o)==c,(s.count(o),o[:80]); s=s.replace(o,n)
rep("  bool get isEmpty => idx.isEmpty;\n","""  bool get isEmpty => idx.isEmpty;

  /// This with the strip from [y0] to [y1] taken out and what is above
  /// it moved down to close the gap: shorter, nothing squashed.
  _Geo without(double y0, double y1) {
    final out = _Geo();
    List<double> corner(int i) => [
      ...p.sublist(i * 3, i * 3 + 3),
      ...n.sublist(i * 3, i * 3 + 3),
      ...uv.sublist(i * 2, i * 2 + 2),
    ];
    // (What is left of face [f] on one side of [y], in its own order.)
    List<List<double>> side(List<List<double>> f, double y, bool above) {
      bool keeps(List<double> c) => above ? c[1] >= y : c[1] <= y;
      final kept = <List<double>>[];
      for (var i = 0; i < f.length; i++) {
        final a = f[i], b = f[(i + 1) % f.length];
        if (keeps(a)) kept.add(a);
        if (keeps(a) != keeps(b) && a[1] != y && b[1] != y) {
          final k = (y - a[1]) / (b[1] - a[1]);
          kept.add([for (var j = 0; j < 8; j++) a[j] + (b[j] - a[j]) * k]);
        }
      }
      return kept;
    }

    void add(List<List<double>> f, double down) {
      if (f.length < 3) return;
      final first = out.p.length ~/ 3;
      for (final c in f) {
        out.p.addAll([c[0], c[1] - down, c[2]]);
        out.n.addAll(c.sublist(3, 6));
        out.uv.addAll(c.sublist(6));
      }
      for (var k = 1; k + 1 < f.length; k++) {
        out.idx.addAll([first, first + k, first + k + 1]);
      }
    }

    for (var t = 0; t < idx.length; t += 3) {
      final f = [for (var k = 0; k < 3; k++) corner(idx[t + k])];
      add(side(f, y0, false), 0);
      add(side(f, y1, true), y1 - y0);
    }
    return out;
  }
""")
rep("    return (solid, glass);\n  }();","""    if (_cuts[kind] case (final y0, final y1)?) {
      return (
        solid.without(y0 - mid.y, y1 - mid.y),
        glass.without(y0 - mid.y, y1 - mid.y),
      );
    }
    return (solid, glass);
  }();""")
rep("bool _isOf(String name, List<String> prefixes) =>","""/// A part cut shorter: the strip (heights on the car) taken out of it.
/// A forearm's door loses plain panel between its sill and its handle.
const _cutCm = int.fromEnvironment('CUT', defaultValue: 0);
const _cuts = <String, (double, double)>{
  if (_cutCm > 0) 'doorShort': (0.66 - _cutCm / 100, 0.66),
};

bool _isOf(String name, List<String> prefixes) =>""")
rep("  'bonnet': ['bonnet'],\n","  'doorShort': ['door.right', 'glass.door.right'],\n  'bonnet': ['bonnet'],\n")
for d in ['out','top','in']:
    i=s.index("'forearm_door_%s_$s'"%d); j=s.index("'door',",i); s=s[:j]+"'doorShort',"+s[j+7:]
open(dst,'w').write(s)
