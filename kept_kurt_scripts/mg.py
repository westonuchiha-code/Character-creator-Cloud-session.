import re
def sides(s,n):
    """list of conflict blocks (start,end,ours,theirs)"""
    out=[];
    for m in re.finditer(r'<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',s,re.S): out.append(m)
    assert len(out)==n,(len(out),n); return out
def res(p,news):
    s=open(p).read(); ms=sides(s,len(news))
    for m,n in reversed(list(zip(ms,news))):
        s=s[:m.start()]+(n(m[1],m[2]) if callable(n) else n)+s[m.end():]
    return s
def rep(s,a,b,c=1):
    assert s.count(a)==c,(s.count(a),a); return s.replace(a,b)
B='lib/src/build.dart'
def wall(o,t):
    o=rep(o,"""  void build(
    List<(double, double, RoomOpening?)> cols,
    double low,
    double h, {
    bool whole = true,
  }) {""","""  // ([first]: from the run's very start.)
  void build(
    List<(double, double, RoomOpening?)> cols,
    double low,
    double h, {
    bool whole = true,
    bool first = true,
  }) {""")
    o=rep(o,"""          right: nextOpen,
          top: true,
          bottom: false,
        );""","""          right: nextOpen,
          top: true,
          bottom: false,
          first: i == 0 && first,
          leftHoles: prevOpen ? holesOf(cols[i - 1], u0, low, h) : null,
          rightHoles: nextOpen ? holesOf(cols[i + 1], u1, low, h) : null,
        );""")
    o=rep(o,"level == 0 ? 0 : cut,","level == 0 ? low : cut,")
    o=rep(o,"            whole: false,\n","            whole: false,\n            first: i == 0 && first,\n")
    o=rep(o,"final foot = d.floorOf(o);","final up = d.floorOf(o);")
    o=rep(o,"""      if (y0 > low) {""","""      // (A yard has the sky behind it: over an arch the wall laps a hair
      // down past the pieces round it, so no line of sky shows there.)
      final lap = yard && shape != null ? 0.002 : 0.0;
      if (y0 > math.max(low, 0)) {""")
    o=rep(o,"""TallShape.round) != TallShape.round,
          bottom: false,
""","""TallShape.round) != TallShape.round,
          bottom: false,
          first: i == 0 && first,
""")
    o=rep(o,"          u1,\n          y1,\n          h,\n","          u1,\n          y1 - lap,\n          h,\n")
    o=rep(o,"          bottom: shape == null,\n","          bottom: shape == null,\n          first: i == 0 && first,\n")
    o=rep(o,"          finish.metres,\n        );","          finish.metres,\n          depth: t,\n          shellMetres: yard ? sm : null,\n        );")
    return o
s=res(B,["""      // (Under a sky: its light, dimmer and cooler at dusk; indoors: a
      // room's own that is not the plain daylight.)
      if (d.hasSky || d.lamps.daylight != 1)
""",
lambda o,t: rep(o,"  const pc = 0.3;\n","  const pc = deckColumn;\n"),
wall])
s=rep(s,"      if (foot > 0) {\n        part.position.y = foot;\n        part.extras['floor'] = round4(foot);","      if (up > 0) {\n        part.position.y = up;\n        part.extras['floor'] = round4(up);")
s=rep(s,"  build(cols, 0, h);","  build(cols, foot, h);")
s=rep(s,"""              _roomOver(d, run, o, u0, u1),
              doorSwingLimit(d, o),
""","""              _roomOver(d, run, o, u0, u1),
              doorSwingLimit(d, o),
              t,
""")
i=s.index("  (double, double)? holeOf((double, double, RoomOpening?) c) =>"); j=s.index("  final doors = <RoomPart>[];",i)
s=s[:i]+"""  // ([u]: that side; [low], [high]: how far up the wall it is built.
  // Openings over one another: each that reaches it.)
  List<(double, double)>? holesOf(
    (double, double, RoomOpening?) c,
    double u,
    double low,
    double high,
  ) {
    final o = c.$3;
    if (o == null || !yard) return null;
    return [
      for (final (o, a, b) in stacked[o] ?? [(o, c.$1, c.$2)])
        if ((a - u).abs() < 1e-6 || (b - u).abs() < 1e-6)
          if (_spanOver(d, run, o, a, b) case final (double, double) s
              when s.$1 < high && s.$2 > low)
            s,
    ];
  }

"""+s[j:]
s=rep(s,"    (double, double)? leftHole,\n    (double, double)? rightHole,\n","    List<(double, double)>? leftHoles,\n    List<(double, double)>? rightHoles,\n")
i=s.index("    if (right) {\n      _face(\n        shell,\n        [u1, rightHole"); j=s.index("  // (A yard's walls go a little into the ground",i)
s=s[:i]+"""    if (right) {
      for (final (a, b) in rightHoles ?? [(y0, y1)]) {
        _face(
          shell,
          [u1, a, 0],
          [0, 0, -t],
          [0, b - a, 0],
          1,
          (hh / 1).ceil(),
          sm,
          v0: yard ? a : 0,
          rows: rowsOf(a, b),
        );
      }
    }
    if (left) {
      for (final (a, b) in leftHoles ?? [(y0, y1)]) {
        _face(
          shell,
          [u0, a, -t],
          [0, 0, t],
          [0, b - a, 0],
          1,
          (hh / 1).ceil(),
          sm,
          v0: yard ? a : 0,
          rows: rowsOf(a, b),
        );
      }
    }
  }

"""+s[j:]
a=s.index("                ...() {\n                  final (a, b) = o.style == null"); b=s.index("                }(),\n",a)+len("                }(),\n")
s=s[:a]+"""                ...() {
                  final (a, b) = _spanOver(
                    d,
                    r,
                    o,
                    0,
                    o.width * RoomDesign.cell - 2 * openingInset,
                  );
                  return [a, b, d.floorOf(o)];
                }(),
          if (d.trim.band != null) d.trim.bandHeight,
"""+s[b:]
s=rep(s,"        material: yard ? 'walls' : 'shell',\n","""        // (The wall that differs is its own finish outside too.)
        material: !yard
            ? 'shell'
            : d.trim.wall == wall && d.trim.wallFinish != null
            ? ledgeMaterial(d.trim.wallFinish!)
            : 'walls',
""")
# rails follow parapetAt
i=s.index("    // (Not where another deck goes on at the same height.)\n    bool goesOn"); j=s.index("  for (final side in RoomWall.values) {\n    if (k.rail != null) break;",i)
s=s[:i]+"""    // (Where a parapet would be: not where a like deck goes on, nor where
    // a higher one's stairs come down.)
    _deckRail(trim, d, k, [
      for (final side in RoomWall.values)
        for (final (a, b) in spans(side, (a) => parapetAt(d, k, side, a)))
          (side, a, b),
    ]);
  }
"""+s[j:]
open(B,'w').write(s)
P='lib/src/room_sky.dart'
s=res(P,[lambda o,t: rep(o,"if (!d.outdoor) {","if (!d.hasSky) {")]); open(P,'w').write(s)
P='lib/src/rules.dart'
s=res(P,["""  if (out.hasSky && out.vaulted) out = out.copyWith(vaulted: false);
  if (out.outdoor && !out.trim.plain) out = out.copyWith(trim: WallTrim.none);
  if (out.outdoor && out.lamps != RoomLamps.standard) {
    out = out.copyWith(lamps: RoomLamps.standard);
  }
  // (A yard's own light is its sky's; its lamps are as any room's.)
  if (out.openSky && out.lamps.daylight != 1) {
    out = out.copyWith(lamps: out.lamps.copyWith(daylight: 1));
  }
""", lambda o,t:o+"  }\n"+t])
s=rep(s,"""  return k.height + raisedHeadroom > d.wallHeight + 1e-6
      ? 'The ceiling is too low up there'
      : null;""","""  if (k.height + raisedHeadroom > d.wallHeight + 1e-6) {
    return 'The ceiling is too low up there';
  }
  // (A higher deck's flight comes down on this one there.)
  return o.kind == OpeningKind.door &&
          doorCells(
            d.copyWith(openings: [o]),
            1,
          ).any(deckStairCells(d).contains)
      ? 'Stairs come down there'
      : null;""")
open(P,'w').write(s)
P='lib/src/sky_build.dart'; s=open(P).read()
s=rep(s,"  if (!d.outdoor) {\n    return {\n      'multiply'","  if (!d.hasSky) {\n    return {\n      'multiply'"); open(P,'w').write(s)
# trims
P='lib/src/wall_trim_build.dart'; s=open(P).read()
s=rep(s,"final top = e.height * (1 - from / s.length(e.height));","final rise = s.riseOf(e);\n          final top = s.base + rise * (1 - from / s.length(rise));")
s=rep(s,"          if (y0 < top - 1e-6) out.add(cellSpan(a));\n        }\n      }\n","          // (Down on a lower deck: under that, the way is clear.)\n          if (y0 < top - 1e-6 && y1 > s.base - 1e-6) out.add(cellSpan(a));\n        }\n      }\n      // (Over a pit there is no floor for a skirting to stand on.)\n      if (y0 < 0.01 && d.pits.isNotEmpty && d.pitAt(x, z) != null) {\n        out.add(cellSpan(a));\n      }\n")
s=rep(s,"mould(line, top, a, b, tex, capped: rise > 0);","mould(line, top, a, b, tex, capped: rise > 0 || d.openSky);")
s=rep(s,"    // (Under an arched ceiling: where the arch springs, all round.)\n","    // (Under an arched ceiling: where the arch springs, all round; a\n    // yard's: round the top of its walls.)\n")
open(P,'w').write(s)
# rails down flights with a base
P='lib/src/deck_build.dart'; s=open(P).read()
s=rep(s,"    final len = s.length(h) * c, o = s.side.alongX ? hw : hd;","    final rise = s.riseOf(k);\n    final len = s.length(rise) * c, o = s.side.alongX ? hw : hd;")
s=rep(s,"""        if (s.ramp) return h * (1 - w / len);
        final j = (w / s.run(h)).floor().clamp(0, s.steps(h) - 1);
        return h - j * s.rise(h);""","""        if (s.ramp) return s.base + rise * (1 - w / len);
        final j = (w / s.run(rise)).floor().clamp(0, s.steps(rise) - 1);
        return h - j * s.rise(rise);""")
open(P,'w').write(s)
# window light and pits, thick walls
P='lib/src/window_build.dart'; s=open(P).read()
s=rep(s,"  WindowOutline line,\n) {\n  const w = tallInset, t = wallThickness, proud = 0.05;","  WindowOutline line, [\n  double t = wallThickness,\n]) {\n  const w = tallInset, proud = 0.05;")
s=rep(s,"    RoomDeck? on;\n    for (var n = 0;","    RoomDeck? on;\n    RoomPit? pit;\n    for (var n = 0;")
s=rep(s,"      on = k;\n      if (!floor) {","""      on = k;
      // (Out of a pit: what is still under the floor falls on its side.)
      final p = floor && d.pits.isNotEmpty ? d.pitAt(x, z) : null;
      if (pit != null && p != pit) {
        take(double.negativeInfinity, s0, null);
      }
      pit = p;
      if (!floor) {""")
s=rep(s,"      if (k == null || !k.solid) take(s0, s1, (y: 0, wall: null, s: 0));\n","""      if (p != null) {
        // (Down into it: on its floor, or on what stands in it.)
        if (!p.bottomless) {
          final y = p.wet ? -p.level : -p.deep;
          take(y + s0, y + s1, (y: y, wall: null, s: 0));
        }
      } else if (k == null || !k.solid) {
        take(s0, s1, (y: 0, wall: null, s: 0));
      }
""")
s=rep(s,"""              : e.y > 0
              ? 'deck'
              : 'floor',""","""              : e.y > 0
              ? 'deck'
              : e.y < 0
              ? 'pit'
              : 'floor',""")
s=rep(s,"        layer: wall == null ? -1 : 0,","        // (In a pit: over its floor, under the room's.)\n        layer: wall != null\n            ? 0\n            : e.y < 0\n            ? pitLayer\n            : -1,")
open(P,'w').write(s)
P='lib/src/openings.dart'; s=open(P).read()
s=rep(s,"""  double h, [
  double maxOpen = doorOpenAngle,
]) {
  final s = o.styleInfo!;""","""  double h, [
  double maxOpen = doorOpenAngle,
  double depth = wallThickness,
]) {
  final s = o.styleInfo!;""")
s=rep(s,"      _tallFrame(frame, shape, l, y0, y1, line);","      // (A yard's thick wall: its outside surround on its outside.)\n      _tallFrame(frame, shape, l, y0, y1, line, depth);")
open(P,'w').write(s)
# solids
P='lib/src/heights.dart'; s=open(P).read()
i=s.index("    var from = run.from * c - (low ? reach : 0);\n"); j=s.index("    wall(run.name, from, run.to * c + (low ? 0 : reach), 0, h);",i)
s=s[:i]+"""    var from = run.from * c - (low ? reach : 0);
    (double, double) across(RoomOpening o) {
      final inset = openingInsetOf(o);
      return (o.at * c + inset, (o.at + o.width) * c - inset);
    }

    for (var i = 0; i < holes.length;) {
      // (Openings over one another, off a deck and under it: together,
      // piece by piece along the wall.)
      final group = [holes[i]];
      var (a, b) = across(holes[i]);
      for (i++; i < holes.length && across(holes[i]).$1 < b - 1e-6; i++) {
        group.add(holes[i]);
        b = math.max(b, across(holes[i]).$2);
      }
      wall(run.name, from, a, 0, h);
      final cuts = {
        for (final o in group) ...[across(o).$1, across(o).$2],
      }.toList()..sort();
      for (var j = 0; j + 1 < cuts.length; j++) {
        final u0 = cuts[j], u1 = cuts[j + 1], m = (u0 + u1) / 2;
        final here = [
          for (final o in group)
            if (across(o).$1 < m && across(o).$2 > m) (o, openingHole(d, o.id)!),
        ]..sort((p, q) => p.$2.bottom.compareTo(q.$2.bottom));
        var y = 0.0;
        for (final (_, g) in here) {
          wall(run.name, u0, u1, y, g.bottom);
          y = g.top;
        }
        wall(run.name, u0, u1, y, h);
        for (final (o, g) in here) {
          if (o.kind == OpeningKind.window) {
            wall('window_${o.id}', u0, u1, g.bottom, g.top);
          }
        }
      }
      from = b;
    }
"""+s[j:]
open(P,'w').write(s)
P='../../apps/character_creator/lib/src/rooms/room_tabs.dart'; s=open(P).read()
a=s.index("    row(\n      'Room light',"); 
s=s[:a]+"    // (A yard's own light is its sky's.)\n    if (!d.openSky)\n"+s[a:]
open(P,'w').write(s)
