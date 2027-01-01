def edit(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,a[:70],s.count(a))
        s=s.replace(a,b)
    open(p,'w').write(s)
edit('lib/src/window_build.dart',[
("      x += ix;\n      z += iz;","      x += ix.toInt();\n      z += iz.toInt();"),
("""      if (k != null)
        take(k.height + s0, k.height + s1, (y: k.height, wall: null, s: 0));
""","""      if (k != null) {
        take(k.height + s0, k.height + s1, (y: k.height, wall: null, s: 0));
      }
"""),
])
edit('lib/src/windows.dart',[("""    if (!pointed)
      return 1 / math.sqrt(x * x / half / half + y * y / head / head);
""","""    if (!pointed) {
      return 1 / math.sqrt(x * x / half / half + y * y / head / head);
    }
""")])
edit('lib/src/rules.dart',[
("""    final width = tall
        ? o.width.clamp(style!.minCells, math.min(style.maxCells, len - 2))""","""    final int width = tall
        ? o.width.clamp(style!.minCells, math.min(style.maxCells, len - 2))"""),
])
