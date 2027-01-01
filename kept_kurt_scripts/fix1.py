import re
b='lib/src/facet/realistic/'
def ed(f,rs):
    s=open(b+f).read()
    for a,c in rs:
        assert s.count(a)==1,(f,s.count(a),a); s=s.replace(a,c)
    open(b+f,'w').write(s)
ed('ps2_hair_pieces.dart',[
("            _stem(p, side);","            _stem(p, side, s);"),
("  void _stem(LowStem s, double side) {","  void _stem(LowStem s, double side, LowPlain on) {"),
("""    // (A thick one is closed at its root: it can be seen from under there.)
    if (s.thick > 0.03) {""","""    // What stands up grows out of the hair on the head: its foot spreads and
    // lies on it all round, however the head is shaped under it.
    if (s.hang == 0 && s.thick >= 0.012) {
      final level = path[1];
      rings[0] = [
        for (final p in rings[0])
          () {
            final wide = _add(path[0], _mul(_sub(p, path[0]), 1.3));
            // (Never up along its own way: under where it stands.)
            final foot = _add(wide, _mul(_sub(level, path[0]), -0.15));
            final h = _heightOf(foot);
            if (h < 0.62) {
              final az = math.atan2(foot.$1, foot.$3 - f.headZ);
              return _headAt(az * 180 / math.pi, math.max(h, 0.05), 0.002 * z);
            }
            final d = _unit(_sub(foot, _plainMid));
            return _add(
              _plainMid,
              _mul(d, _skullOut(d) + 0.6 * _off(on, d) - 0.001 * z),
            );
          }(),
      ];
    }
    // (A thick one is closed at its root: it can be seen from under there.)
    if (s.thick > 0.03) {"""),
])
ed('ps2_block_hair.dart',[
("    this.deep = false,\n","    this.deep = false,\n    this.even = false,\n"),
("  /// No two columns are further apart","""  /// Its picture keeps its strands' width where the hair is spread out over
  /// the shoulders.
  final bool even;

  /// No two columns are further apart"""),
("    final ids = List.filled((rows + 1) * cols, 0);\n","""    // (How far round each row is at each column, shared out from the face to
    // the back on either side, so the middle and the back stay put.)
    final face = [
      for (var j = 0; j < cols; j++) (all[j].$1.abs(), j),
    ].reduce((a, b) => a.$1 <= b.$1 ? a : b).$2;
    double roundAt(int i, int j) {
      final flat = wide[j] / wide.last;
      if (!b.even || i == 0) return flat;
      final (from, to) = j <= face ? (0, face) : (face, cols - 1);
      var own = 0.0, whole = 0.0;
      for (var c = from; c < to; c++) {
        final w = c == gap
            ? 0.004 * _size
            : _len(_sub(at[i * cols + c + 1], at[i * cols + c]));
        whole += w;
        if (c < j) own += w;
      }
      if (whole < 1e-6) return flat;
      final u0 = wide[from] / wide.last, u1 = wide[to] / wide.last;
      final on = rSmooth(0.3, -0.2, _heightOf(at[i * cols + j]));
      return _lerp(flat, u0 + (u1 - u0) * own / whole, 0.75 * on);
    }

    final ids = List.filled((rows + 1) * cols, 0);
"""),
("(0.004 + 0.992 * wide[j] / wide.last)","(0.004 + 0.992 * roundAt(i, j))"),
])
p=b+'low_plain_hairs.dart'; s=open(p).read()
a=s.index("  final cols = <(double, double, double)>[];\n  final rnd"); e=s.index("  for (var i = 0; i + 2 < ends.length; i += 2) {\n    final apart",a)
s=s[:a]+"""  final cols = <(double, double, double)>[];
  final rnd = math.Random(seed);
  // (In locks two to four columns wide, each its own length and rounded at
  // its end: never an even zigzag.)
  var wide = 0, at = 0;
  var own = 0.0, deep = 0.0;
  void add(double az, double h) {
    if (at >= wide) {
      wide = 2 + rnd.nextInt(3);
      at = 0;
      own = rnd.nextDouble();
      deep = 0.3 + 0.7 * rnd.nextDouble();
    }
    final t = 2 * (at + 0.5) / wide - 1;
    final up = 0.45 * own + 0.55 * deep * t * t;
    final front = ((58 - az.abs()) / 12).clamp(0.0, 1.0);
    final free = ((0.6 - h) / 0.2).clamp(0.0, 1.0);
    cols.add((
      az,
      h + up * math.max(ragged * free, chop * front),
      at == 0 ? 0.0 : out,
    ));
    at++;
  }

"""+s[e:]
def r(a,c,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,c)
r("  double ragged = 0.06,\n  double out = 0.004,","  double ragged = 0.06,\n  double chop = 0,\n  double out = 0.004,")
r("/// degrees, height, ... from -180 to 180): one at each turn of it and\n/// [step] degrees apart between, every other one [ragged] shorter where it\n/// hangs free.","/// degrees, height, ... from -180 to 180): one at each turn of it and\n/// [step] degrees apart between, in locks up to [ragged] shorter where it\n/// hangs free and [chop] over the brow (0: a blunt fringe).")
for fn in ("LowPart _round(","LowPart _loose("):
    i=s.index(fn); j=s.index("  int seed = 1,",i); s=s[:j]+"  double chop = 0,\n"+s[j:]
i=s.index("LowPart _round("); j=s.index("  ragged: ragged,",i); s=s[:j]+"  chop: chop,\n"+s[j:]
r("      round: _ends(ends, step: step, ragged: ragged, seed: seed),\n    ),\n  ),\n);\n\n// How low","      even: true,\n      round: _ends(ends, step: step, ragged: ragged, chop: chop, seed: seed),\n    ),\n  ),\n);\n\n// How low")
i=s.index("LowPart _loose("); j=s.index("    full: full,",i); s=s[:j]+"    full: _framed(full),"+s[j+len("    full: full,"):]
r("/// Loose hair as one block, from a parting","""/// How thick hair is all round ([full]), but thin where it frames the face:
/// big hair swells out behind that, and no thick wall of it stands beside
/// the cheeks.
List<double> _framed(List<double> full) {
  if (full.first < 0 || full.length < 4 || rTab(full, 48) <= 0.03) return full;
  return [
    for (var i = 0; i < full.length; i += 2)
      if (full[i] <= 34) ...[full[i], full[i + 1]],
    34, rTab(full, 34) * 0.8, 46, 0.02, 56, 0.03, //
    72, rTab(full, 72) * 0.85,
    for (var i = 0; i < full.length; i += 2)
      if (full[i] > 72) ...[full[i], full[i + 1]],
  ];
}

/// Loose hair as one block, from a parting""")
def block(id,f):
    global s
    i=s.index("'low_hair_"+id+"'"); j=s.index("\n  ),\n",i); n=f(s[i:j]); assert n!=s[i:j],id; s=s[:i]+n+s[j:]
def ends(id,front):   # front: list for +side from 60 down to 0
    def f(t):
        m=re.search(r"const \[\s*-180.*?\]",t,re.S); v=[float(x) for x in re.findall(r"-?\d+(?:\.\d+)?",re.sub(r"//","",m.group(0)))]
        pts=list(zip(v[::2],v[1::2])); out=[p for p in pts if p[0]<=-65 or p[0]==-60 and False]
        L=[p for p in pts if p[0]<-62]; R=[p for p in pts if p[0]>62]
        new=L+[(-a,h) for a,h in front]+[(a,h) for a,h in reversed(front) if a>0]+R
        return t.replace(m.group(0),"const ["+", ".join(f"{a:g}, {h:g}" for a,h in new)+"]")
    block(id,f)
def add(id,line): block(id,lambda t:t+"\n    "+line)
arch=lambda top,side:[(60,side),(54,side+.12),(49,side+.3*(top-side)+.08),(44,side+.62*(top-side)),(38,side+.83*(top-side)),(28,top-.04),(14,top-.005),(0,top)]
for id,top,side,ch in [('loose_big_curls',.8,.02,.07),('afro_huge',.8,.03,.05),('afro_parted',.86,.1,0),('curls_fringe',.68,.03,.1),('mane',.86,-.02,0),('bats_nest',.7,.03,.16),('teased_blond',.62,-.38,.14)]:
    ends(id,arch(top,side)); 
    if ch: add(id,f"chop: {ch},")
for id,ch in [('shaggy_mullet',.12),('soft_mullet',.12),('choppy_mullet',.1),('split_shag',.12),('kid_mullet',.08),('short_fringe_waves',.07),('big_fringe_waves',.1),('rock_layers',.1),('flick_mullet',.08)]: add(id,f"chop: {ch},")
for id in ['flat_top_high','flat_top','flat_top_tower','quiff_shaved']:
    block(id,lambda t:t.replace("close: 0.5,","close: 1,\n    folds: 0.45,").replace("close: const [-180, 0.5, 180, 0.5],","close: const [-180, 1, 180, 1],"))
i=s.index("LowPart _round("); j=s.index("  double close = 0.35,",i); s=s[:j]+"  double folds = 0.62,\n"+s[j:]
r("  closeFrom: const [0, 0.62],\n","  closeFrom: [0, folds],\n")
block('afro_line_up',lambda t:t.replace("close: 0.5,","close: 0.95,\n    folds: 0.4,"))
block('collar_waves',lambda t:t.replace("sides: [(-64, -40, 1), (40, 64, 1)]","sides: [(-64, 64, 1)]").replace("shades: [(0, 0), (0.3, 0), (1, 1)]","shades: [(0, 0), (0.12, 0), (1, 1)]"))
block('puff_chain',lambda t:t.replace("lumps: 6,","lumps: 5,").replace("lump: 0.5,","lump: 0.42,").replace("sides: 10","sides: 12").replace("tip: 0.8","tip: 0.75"))
block('three_buns',lambda t:t.replace("aim: 25","aim: 0").replace("turn: 30, //\n        hang: 0.5","turn: 14, //\n        hang: 0.92"))
block('shaved_front',lambda t:re.sub(r"LowStem\(\s*0,\s*66,\s*0\.62,","LowStem(\n 0,\n 90,\n 0.82,",t).replace("aim: -40","aim: -50,\n turn: -30").replace("long: 0.3","long: 0.42").replace("tip: 0.4","tip: 0.15").replace("thick: 0.014","thick: 0.017"))
open(p,'w').write(s)
