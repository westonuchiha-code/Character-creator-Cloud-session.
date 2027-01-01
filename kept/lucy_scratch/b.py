def ed(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,s.count(a),a)
        s=s.replace(a,b)
    open(p,'w').write(s)
ed('lib/src/build.dart',[
("part 'puddle_build.dart';\n","part 'puddle_build.dart';\npart 'sea_build.dart';\n"),
("""  // (What is in its sky: clouds""","""  // (The sea past its edge.)
  if (d.outdoor) root.children.addAll(_seaParts(d, textures));
  // (What is in its sky: clouds"""),
("""  final span = math.max(d.widthM, d.depthM);
  return (math.max(60.0, span * 3.5), math.max(90.0, span * 5.0));
""","""  final span = math.max(d.widthM, d.depthM);
  // (By the sea: its water clear to where the far sea takes over, seen to
  // its horizon.)
  final sea = areaSeaRadius(d);
  if (sea > 0) return (math.max(span * 3.5, sea * 0.55), sea * 1.3);
  return (math.max(60.0, span * 3.5), math.max(90.0, span * 5.0));
"""),
("""  if (d.terrain == null || span <= 40) return roomFogRange(d);
""","""  if (d.terrain == null || span <= 40 || seaOf(d) != null) {
    return roomFogRange(d);
  }
"""),
])
ed('lib/src/sky_build.dart',[
("double skyRadius(RoomDesign d) => areaBackdropRadii(d).$2 + 40;","""double skyRadius(RoomDesign d) =>
    math.max(areaBackdropRadii(d).$2 + 40, areaSeaRadius(d) * 1.2);"""),
])
ed('lib/src/area_backdrop_build.dart',[
("""  final lo = math.min(0.0, d.terrain?.span.$1 ?? 0);
""","""  // (By the sea: the land of its other sides, sea_build.dart's.)
  final coast = _SeaRim.of(d);
  final lo = coast != null
      ? coast.level + _SeaRim.farLand + 0.06
      : math.min(0.0, d.terrain?.span.$1 ?? 0);
"""),
("""  for (var i = 0; i < n; i++) {
    final a0 = i / n * 2 * math.pi, a1 = (i + 1) / n * 2 * math.pi;
    (double, double) edge""","""  for (var i = 0; i < (coast == null ? n : 0); i++) {
    final a0 = i / n * 2 * math.pi, a1 = (i + 1) / n * 2 * math.pi;
    (double, double) edge"""),
("""    var a = rnd.nextDouble();
    final end = a + 2 * math.pi;
    while (a < end) {
      final w = (wMin""","""    var a = rnd.nextDouble();
    final end = a + 2 * math.pi;
    while (a < end) {
      things.add(m._n);
      final w = (wMin"""),
("""    while (a < end) {
      switch (rnd.nextInt(5)) {""","""    while (a < end) {
      things.add(m._n);
      switch (rnd.nextInt(5)) {"""),
("""  void quad(
    double a0,""","""  // (Where each building, ship or crane starts in the mesh.)
  final things = <int>[];

  void quad(
    double a0,"""),
("""  return RoomPart(
    'area_backdrop',
    mesh: m.build(),""","""  return RoomPart(
    'area_backdrop',
    mesh: (coast == null ? m : _downToSea(m, coast, base, things)).build(),"""),
])
s=open('lib/src/area_backdrop_build.dart').read()
s+="""
/// A backdrop's rows [m] on the land's side of the coast only: hills,
/// woods and peaks run down to it from their foot at [base] and end
/// there; the [things] (each starting at that corner of the mesh:
/// buildings, ships, cranes) stand whole or not at all.
_TerrainMesh _downToSea(
  _TerrainMesh m,
  _SeaRim coast,
  double base,
  List<int> things,
) {
  final n = m._n;
  final keep = List.filled(n, true);
  final y = [for (var i = 0; i < n; i++) m._p[i * 3 + 1]];
  if (things.isEmpty) {
    for (var i = 0; i < n; i++) {
      final x = m._p[i * 3], z = m._p[i * 3 + 2];
      final r = math.sqrt(x * x + z * z);
      final t = ((coast.inland(x, z) - r * 0.05) / (r * 0.4)).clamp(0.0, 1.0);
      final s = t * t * (3 - 2 * t);
      keep[i] = s > 0;
      y[i] = base + (y[i] - base) * s;
    }
  } else {
    for (final (k, first) in things.indexed) {
      final end = k + 1 < things.length ? things[k + 1] : n;
      var dry = true;
      for (var i = first; i < end && dry; i++) {
        final x = m._p[i * 3], z = m._p[i * 3 + 2];
        dry = coast.inland(x, z) > 6 + math.sqrt(x * x + z * z) * 0.05;
      }
      for (var i = first; i < end; i++) {
        keep[i] = dry;
      }
    }
  }
  final out = _TerrainMesh();
  final at = <int, int>{};
  int corner(int i) => at[i] ??= () {
    out._vert(
      m._p[i * 3],
      y[i],
      m._p[i * 3 + 2],
      m._nm[i * 3],
      m._nm[i * 3 + 1],
      m._nm[i * 3 + 2],
      m._uv[i * 2],
      m._uv[i * 2 + 1],
      m._c[i],
    );
    return out._n - 1;
  }();
  for (var k = 0; k < m._i.length; k += 3) {
    final a = m._i[k], b = m._i[k + 1], c = m._i[k + 2];
    if (things.isEmpty ? keep[a] || keep[b] || keep[c] : keep[a]) {
      out._tri(corner(a), corner(b), corner(c));
    }
  }
  return out;
}
"""
open('lib/src/area_backdrop_build.dart','w').write(s)
ed('lib/src/terrain_build.dart',[
("""  final edge = _TerrainMesh();
  void side(""","""  final edge = _TerrainMesh();
  // (Where the sea goes on past the edge: only what stands over it.)
  final coast = _SeaRim.of(d);
  void side("""),
("""      final s = edge._n;
      const dark = 0xFFB4B4B4;
""","""      final s = edge._n;
      const dark = 0xFFB4B4B4;
      var bottom = under;
      if (coast != null &&
          coast.inland(
                (pos[a * 3] + pos[b * 3]) / 2 + nxv,
                (pos[a * 3 + 2] + pos[b * 3 + 2]) / 2 + nzv,
              ) <
              0) {
        if (ya <= coast.level && yb <= coast.level) continue;
        bottom = math.min(coast.level, math.min(ya, yb)) - 0.05;
      }
"""),
("  final bottom = math.min(0.0, lo) - 1;","  final under = math.min(0.0, lo) - 1;"),
])
ed('lib/src/glb_export.dart',[
("""      // (What is in the sky: its node (a game""","""      // (The open sea: its level, its sides, its nodes past the area's
      // edge, how far it is drawn from the area's middle, and the fog a
      // view needs to show its horizon.)
      if (seaOf(d) case final s?)
        'sea': {
          'id': s.water.id,
          'node': 'water_${s.water.id}',
          'level': round4(s.levels.first),
          'sides': [for (final w in s.water.sides.keys) w.name],
          'nodes': [
            for (final p in m.root.children)
              if (p.name.startsWith('area_sea')) p.name,
          ],
          'far': [for (final f in s.water.far) f.name],
          'radius': round4(areaSeaRadius(d)),
          'fog': {
            'near': round4(roomFogRange(d).$1),
            'far': round4(roomFogRange(d).$2),
          },
        },
      // (What is in the sky: its node (a game"""),
])
