import re
b='lib/src/facet/realistic/'
def ed(f,rs):
    s=open(b+f).read()
    for a,c in rs:
        assert s.count(a)==1,(f,s.count(a),a); s=s.replace(a,c)
    open(b+f,'w').write(s)
ed('ps2_hair_pieces.dart',[
("    // (A round bubble has two at its widest.)\n    final per = s.lump >= 0.4 ? 3 : 2;","    // (A round bubble has one more on either side of its widest.)\n    final per = s.lump >= 0.4 ? 4 : 2;"),
("""      final waist = s.lumps == 0 || i % per != 0 ? 1.0 : 1 - s.lump;
""","""      final waist = s.lumps == 0
          ? 1.0
          : 1 - s.lump * (1 - math.sin(math.pi * (i % per) / per));
"""),
("    double radius(int i) {\n      final t = i / rows;\n      if (i == rows) return 0;","""    // (A thick end that stands up is round, not a long point.)
    if (s.hang == 0 && s.tip >= 0.4 && s.tip <= 1) {
      path[rows] = _add(
        path[rows - 1],
        _mul(_sub(path[rows], path[rows - 1]), 0.4),
      );
    }
    double radius(int i) {
      final t = i / rows;
      if (i == rows) return 0;"""),
("final w = r.wide * z * (0.35 + 0.65 * ends);","final w = r.wide * z * (0.08 + 0.92 * math.sqrt(ends));"),
])
p=b+'low_plain_hairs.dart'; s=open(p).read()
def r(a,c):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,c)
r("  void add(double az, double h) {\n    if (at >= wide) {\n      wide = 2 + rnd.nextInt(3);","  void add(double az, double h) {\n    final brow = chop > 0 && az.abs() < 42;\n    if (at >= wide) {\n      wide = 2 + rnd.nextInt(brow ? 2 : 3);")
r("""    cols.add((
      az,
      h + up * math.max(ragged * free, chop * front),
      at == 0 ? 0.0 : out,
    ));""","""    // (A fringe stays under the hairline: up there it would be drawn in to
    // the skin.)
    final to = h + up * math.max(ragged * free, chop * front);
    cols.add((
      az,
      brow ? math.min(to, math.max(h, 0.79)) : to,
      at == 0 ? 0.0 : out,
    ));""")
r("    final cuts = math.max(1, (apart / step).round());","    final fringe =\n        chop > 0 && ends[i].abs() <= 42 && ends[i + 2].abs() <= 42;\n    final cuts = math.max(1, (apart / (fringe ? 6 : step)).round());")
def block(id,f):
    global s
    i=s.index("'low_hair_"+id+"'"); j=s.index("\n  ),\n",i); n=f(s[i:j]); assert n!=s[i:j],id; s=s[:i]+n+s[j:]
def ends(id,front):
    def f(t):
        m=re.search(r"const \[\s*-180.*?\]",t,re.S); v=[float(x) for x in re.findall(r"-?\d+(?:\.\d+)?",re.sub(r"//","",m.group(0)))]
        pts=list(zip(v[::2],v[1::2])); L=[p for p in pts if p[0]<-62]; R=[p for p in pts if p[0]>62]
        new=L+[(-a,h) for a,h in front]+[(a,h) for a,h in reversed(front) if a>0]+R
        return t.replace(m.group(0),"const ["+", ".join(f"{a:g}, {h:.3g}" for a,h in new)+"]")
    block(id,f)
def arch(top,side):
    d=top-side
    return [(60,side),(54,side+.16*d),(49,side+.36*d),(44,side+.55*d),(38,side+.73*d),(30,side+.88*d),(16,top-.015),(0,top)]
for id,top,side,ch in [('loose_big_curls',.76,.02,.16),('afro_huge',.76,.03,.07),('afro_parted',.86,.1,0),('curls_fringe',.6,.03,.24),('mane',.77,-.02,.12),('bats_nest',.6,.03,.3),('teased_blond',.56,-.38,.28)]:
    ends(id,arch(top,side))
    if ch: block(id,lambda t:re.sub(r"chop: [\d.]+",f"chop: {ch}",t))
for id,ch in [('shaggy_mullet',.22),('soft_mullet',.2),('choppy_mullet',.16),('split_shag',.22),('kid_mullet',.14),('short_fringe_waves',.12),('big_fringe_waves',.18),('rock_layers',.2),('flick_mullet',.14)]: block(id,lambda t:re.sub(r"chop: [\d.]+",f"chop: {ch}",t))
sub=lambda *ps:(lambda t:[t:=re.sub(a,c,t,count=1) for a,c in ps][-1])
block('two_horns',sub((r"0\.86,","0.8,"),(r"thick: 0\.055","thick: 0.082"),(r"flat: 0\.8","flat: 0.55"),(r"tip: 0\.4,","tip: 0.45,"),(r"rows: 7","rows: 8")))
block('crescents',sub((r"wide: 0\.022","wide: 0.03"),(r"side: 0\.036","side: 0.04")))
block('three_buns',sub((r"24,(\s*)0\.86",r"36,\g<1>0.84"),(r"turn: 14","turn: 24")))
block('puff_chain',sub((r"thick: 0\.062","thick: 0.07"),(r"aim: 30","aim: 5"),(r"hang: 0\.55","hang: 0.8"),(r"tip: 0\.75","tip: 0.85"),(r"sides: 12","sides: 9")))
def sf(t):
    i=t.index("LowStem("); j=t.index("),",i)
    return t[:i]+"LowStem(0, 70, 0.7, long: 0.44, thick: 0.024, tip: 0.35, flat: 0.32, aim: -70, turn: 4, hang: 0.95, rows: 9, sides: 6, both: true,"+t[j:]
block('shaved_front',sf)
open(p,'w').write(s)
