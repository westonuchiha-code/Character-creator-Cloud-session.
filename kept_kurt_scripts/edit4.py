f='lib/src/facet/weapons_brush.dart'
s=open(f).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r("""  // (Its corners stand out past""","""  // (On a fatter ferrule an eye's sides go as deep as on a crimped one:
  // where the ferrule narrows under it, no gap shows.)
  final foot = -math.min(mx, my) * (fat - 1.14);
  // (Its corners stand out past""")
r("disc(r * 1.2), 0, rim, at","disc(r * 1.2), foot, rim, at")
r("b.prism(disc(r), 0, h, at","b.prism(disc(r), foot, h, at")
open(f,'w').write(s)
