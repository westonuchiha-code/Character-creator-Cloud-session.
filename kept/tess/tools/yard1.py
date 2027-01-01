import re
def ed(path, reps):
    s=open(path).read()
    for a,b,*n in reps:
        n=n[0] if n else 1
        c=s.count(a)
        assert c==n, (path,a[:70],c)
        s=s.replace(a,b)
    open(path,'w').write(s)
L='lib/src/'
ed(L+'design.dart',[
("    this.crumbled = false,\n","    this.crumbled = false,\n    this.openSky = false,\n"),
("  final bool crumbled;\n","""  final bool crumbled;

  /// A walled yard: an indoor room with no ceiling, its walls whole to
  /// their full [height] and thick enough to have a top
  /// ([roomWallDepth], build.dart), under a [sky] with its light and
  /// [time] of day as an outdoor area has. Everything else is as in any
  /// room (its finishes, doors, decks, [pits]); [rough] and [crumbled]
  /// walls stay so.
  final bool openSky;

  /// Whether it stands under a [sky]: outdoors, or a yard ([openSky]).
  bool get hasSky => outdoor || openSky;
"""),
("    bool? crumbled,\n","    bool? crumbled,\n    bool? openSky,\n"),
("      crumbled: crumbled ?? this.crumbled,\n","      crumbled: crumbled ?? this.crumbled,\n      openSky: openSky ?? this.openSky,\n"),
("    if (outdoor && skyFade != null) 'skyFade': skyFade!.toJson(),\n    if (outdoor && time != null) 'time': time!.name,\n",
 "    if (openSky && !outdoor) ...{'openSky': true, 'sky': colourHex(sky)},\n    if (hasSky && skyFade != null) 'skyFade': skyFade!.toJson(),\n    if (hasSky && time != null) 'time': time!.name,\n"),
("      other.crumbled == crumbled &&\n","      other.crumbled == crumbled &&\n      other.openSky == openSky &&\n"),
("      crumbled,\n","      crumbled,\n      openSky,\n"),
("    final outdoor = j['outdoor'] == true;\n","    final outdoor = j['outdoor'] == true;\n    final openSky = !outdoor && j['openSky'] == true;\n"),
("      sky: outdoor ? colourFromHex(j['sky']) ?? defaultSky : defaultSky,\n      skyFade: outdoor ?","      sky: outdoor || openSky\n          ? colourFromHex(j['sky']) ?? defaultSky\n          : defaultSky,\n      skyFade: outdoor || openSky ?"),
("      time: outdoor\n","      time: outdoor || openSky\n"),
("      crumbled: !outdoor && j['crumbled'] == true,\n","      crumbled: !outdoor && j['crumbled'] == true,\n      openSky: openSky,\n"),
])
ed(L+'rules.dart',[
("    skyFade: () => d.outdoor ? d.skyFade : null,\n","    openSky: d.openSky && !d.outdoor,\n    skyFade: () => d.hasSky ? d.skyFade : null,\n"),
("    // (A sky's fade and streets are outdoors only.)\n","    // (A sky's fade is for what has a sky; streets are outdoors only.)\n"),
("  if (out.outdoor && out.vaulted) out","  if (out.hasSky && out.vaulted) out"),
("    if (d.outdoor) return const PlaceCheck.no('There is no ceiling');","    if (d.hasSky) return const PlaceCheck.no('There is no ceiling');"),
("      final top = ((d.height - RoomDeck.headroom) * 5 + 1e-6).floor() / 5;","      // (A yard has nothing over it: up to its walls' tops.)\n      final over = d.openSky ? 0 : RoomDeck.headroom;\n      final top = ((d.height - over) * 5 + 1e-6).floor() / 5;"),
])
ed(L+'vault.dart',[("d.outdoor || d.rough","d.hasSky || d.rough")])
ed(L+'room_sky.dart',[
("  if (!d.outdoor) return 0;","  if (!d.hasSky) return 0;"),
("  if (!d.outdoor) return (roomAmbient","  if (!d.hasSky) return (roomAmbient"),
])
ed(L+'time_of_day.dart',[
("  if (!d.outdoor) return d;","  if (!d.hasSky) return d;"),
("now == null || !d.outdoor","now == null || !d.hasSky"),
])
ed(L+'glb_export.dart',[
("now == null || !d.outdoor","now == null || !d.hasSky"),
("m.design.outdoor && (pools","m.design.hasSky && (pools"),
("            if (d.outdoor) ...{'fence': d.fence, 'sky': colourHex(d.sky)},\n","            if (d.outdoor) ...{'fence': d.fence, 'sky': colourHex(d.sky)},\n            // (A walled yard: no ceiling, whole walls this thick, a sky.)\n            if (d.openSky) ...{\n              'openSky': true,\n              'sky': colourHex(d.sky),\n              'wallThickness': roomWallDepth(d),\n            },\n"),
("            if (d.outdoor && d.skyFade != null)","            if (d.hasSky && d.skyFade != null)"),
("            if (d.outdoor) ...{\n              // (The light","            if (d.hasSky) ...{\n              // (The light"),
])
ed(L+'heights.dart',[
("    !d.outdoor &&\n    (d.pits","    !d.outdoor &&\n    (d.openSky ||\n        d.pits"),
("/// Whether [d] is an indoor room with pits,","/// Whether [d] is a yard, or an indoor room with pits,"),
("  const c = RoomDesign.cell, t = wallThickness;","  const c = RoomDesign.cell;\n  final t = roomWallDepth(d);"),
("    var from = run.from * c;\n","    // (A yard's walls have tops to stand on: the corner's square, which\n    // the run reaches over, is solid too.)\n    final reach = d.openSky && run.convexStart(d) ? t : 0.0;\n    final low = run.side == RoomWall.back || run.side == RoomWall.right;\n    var from = run.from * c - (low ? reach : 0);\n"),
("    wall(run.name, from, run.to * c, 0, h);","    wall(run.name, from, run.to * c + (low ? 0 : reach), 0, h);"),
("  // The ceiling: flat, or an arch in strips across its span.\n  if (!d.crumbled) {","  // The ceiling: flat, or an arch in strips across its span.\n  if (!d.crumbled && !d.openSky) {"),
])
ed(L+'build.dart',[
("  const c = RoomDesign.cell, t = wallThickness;\n  final hw = d.widthM / 2, hd = d.depthM / 2;\n  final f = _wallFrame(d, own);",
 "  const c = RoomDesign.cell;\n  final t = roomWallDepth(d);\n  final hw = d.widthM / 2, hd = d.depthM / 2;\n  final f = _wallFrame(d, own);"),
("        world(hinge + s * ux - h * uw, -t / 2 +","        world(hinge + s * ux - h * uw, -wallThickness / 2 +"),
("const wallThickness = 0.12, stubHeight = 0.12;\n","""const wallThickness = 0.12, stubHeight = 0.12;

/// How thick a yard's walls are ([RoomDesign.openSky]): their tops are
/// seen, and stood on.
const yardWallThickness = 0.48;

/// How thick [d]'s walls are (metres, out from their inside faces): a
/// yard's [yardWallThickness], or as thick as there is room for between
/// two walls back to back; any other room's [wallThickness]. (A doorway
/// right at an inner corner would open into the next wall's thickness:
/// there they stay thin.)
double roomWallDepth(RoomDesign d) {
  if (!d.openSky || d.outdoor) return wallThickness;
  var most = yardWallThickness;
  for (final r in d.wallRuns) {
    final (nx, nz) = r.side.inward;
    for (var a = r.from; a < r.to; a++) {
      final (x, z) = r.insideCell(a);
      // (One cell out is not floor; the next one is: a wall between.)
      if (d.isFloor(x - 2 * nx.round(), z - 2 * nz.round())) {
        most = math.min(most, RoomDesign.cell / 2 - 0.01);
      }
    }
    if (r.convexStart(d)) continue;
    final f = _wallFrame(d, r);
    for (final o in d.openings) {
      if (o.wall != r.side || d.runOf(o) != r) continue;
      if (math.min(f.u(o.at), f.u(o.at + o.width)) < most) {
        return wallThickness;
      }
    }
  }
  return most;
}
"""),
("      // (Outdoors: the light under its sky, dimmer and cooler at dusk.)\n      if (d.outdoor)","      // (Under a sky: its light, dimmer and cooler at dusk.)\n      if (d.hasSky)"),
("  // (A crumbled ruin is open to the sky: no ceiling.)\n  if (!d.outdoor && !d.crumbled) {","  // (A crumbled ruin and a yard are open to the sky: no ceiling.)\n  if (!d.hasSky && !d.crumbled) {"),
("      // (Outdoors: the halo round its lamp,","      // (Under a sky: the halo round its lamp,"),
("      if (d.outdoor) {\n        RoomPart? glow;","      if (d.hasSky) {\n        RoomPart? glow;"),
("  if (d.outdoor) root.children.add(_skyPart(d));","  if (d.hasSky) root.children.add(_skyPart(d));"),
# wall
("  const t = wallThickness;\n  final convex","  // (A yard's walls: thick, and in their finish all round, since their\n  // tops and outsides are seen.)\n  final yard = d.openSky && !d.outdoor;\n  final t = roomWallDepth(d);\n  final sm = yard ? finish.metres : 1.0;\n  final convex"),
("    final iu0 = u0 < t + 1e-6 &&","    final iu0 = yard\n        ? (u0 == cols.first.$1 ? 0.0 : u0)\n        : u0 < t + 1e-6 &&"),
("      (hh / g).ceil(),\n      1,\n      cuts: knots(u1, u0),","      (hh / g).ceil(),\n      sm,\n      u0: yard ? -u1 : 0,\n      v0: yard ? y0 : 0,\n      cuts: knots(u1, u0),"),
("        [0, 0, -t],\n        (l / 1).ceil(),\n        1,\n        1,\n        cuts: knots(u0, u1),","        [0, 0, -t],\n        (l / 1).ceil(),\n        1,\n        sm,\n        u0: yard ? u0 : 0,\n        cuts: knots(u0, u1),"),
("_face(shell, [u0, y0, -t], [l, 0, 0], [0, 0, t], (l / 1).ceil(), 1, 1);","_face(shell, [u0, y0, -t], [l, 0, 0], [0, 0, t], (l / 1).ceil(), 1, sm);"),
("_face(shell, [u1, y0, 0], [0, 0, -t], [0, hh, 0], 1, (hh / 1).ceil(), 1);","_face(\n        shell,\n        [u1, y0, 0],\n        [0, 0, -t],\n        [0, hh, 0],\n        1,\n        (hh / 1).ceil(),\n        sm,\n        v0: yard ? y0 : 0,\n      );"),
("_face(shell, [u0, y0, -t], [0, 0, t], [0, hh, 0], 1, (hh / 1).ceil(), 1);","_face(\n        shell,\n        [u0, y0, -t],\n        [0, 0, t],\n        [0, hh, 0],\n        1,\n        (hh / 1).ceil(),\n        sm,\n        v0: yard ? y0 : 0,\n      );"),
("        y1,\n        finish.metres,\n      );","        y1,\n        finish.metres,\n        depth: t,\n        shellMetres: yard ? sm : null,\n      );"),
("        mesh: _coloured(onGround(shell.build()), edge),\n        material: 'shell',","        mesh: yard\n            ? onGround(shell.build())\n            : _coloured(onGround(shell.build()), edge),\n        material: yard ? 'walls' : 'shell',"),
("    'height': h,\n    if (d.outdoor) 'fence': true,","    'height': h,\n    if (yard) 'thickness': t,\n    if (d.outdoor) 'fence': true,"),
])
s=open(L+'openings.dart').read()
i=s.index('void _shapedWall('); j=s.index('/// A flat convex outline')
b=s[i:j]
b=b.replace("  double metres,\n) {\n  const t = wallThickness;","  double metres, {\n  double depth = wallThickness,\n  double? shellMetres,\n}) {\n  final t = depth;")
b=b.replace("  bool onEdge(","  // (A yard's outside face is in the finish too, running on the other\n  // way: it is seen from behind.)\n  (double, double) backUv((double, double) p) =>\n      (-p.$1 / shellMetres!, 1 - p.$2 / shellMetres);\n  bool onEdge(",1)
b=b.replace("uv: w ? [uv(p), uv(q), uv(hq)] : const [(0, 0), (1, 0), (1, 1)],","uv: w\n            ? [uv(p), uv(q), uv(hq)]\n            : shellMetres != null\n            ? [backUv(p), backUv(q), backUv(hq)]\n            : const [(0, 0), (1, 0), (1, 1)],")
b=b.replace("uv: w ? [uv(p), uv(hq), uv(hp)] : const [(0, 0), (1, 0), (1, 1)],","uv: w\n            ? [uv(p), uv(hq), uv(hp)]\n            : shellMetres != null\n            ? [backUv(p), backUv(hq), backUv(hp)]\n            : const [(0, 0), (1, 0), (1, 1)],")
b=b.replace("    _tri(shell, a0, a1, b1, n);\n    _tri(shell, a0, b1, b0, n);","    if (shellMetres case final m?) {\n      // (Round the reveal: along the cut, and in.)\n      final along = math.sqrt(ex * ex + ey * ey) / m, deep = t / m;\n      _tri(shell, a0, a1, b1, n, uv: [(0, 0), (along, 0), (along, deep)]);\n      _tri(shell, a0, b1, b0, n, uv: [(0, 0), (along, deep), (0, deep)]);\n      continue;\n    }\n    _tri(shell, a0, a1, b1, n);\n    _tri(shell, a0, b1, b0, n);")
assert b.count('backUv')==7 and 'depth = wall' in b and 'deep = t' in b, b.count('backUv')
s=s[:i]+b+s[j:]
open(L+'openings.dart','w').write(s)
A='../../apps/character_creator/lib/src/rooms/'
ed(A+'room_stage.dart',[("        if (d.outdoor) {\n          roomSkyOn","        if (d.hasSky) {\n          roomSkyOn")])
ed(A+'room_walk.dart',[("        if (d.outdoor) {\n          roomSkyOn","        if (d.hasSky) {\n          roomSkyOn"),
("    if (!d.outdoor) {\n      final (cx, cz)","    if (!d.hasSky) {\n      final (cx, cz)")])
