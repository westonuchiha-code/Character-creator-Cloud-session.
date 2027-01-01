p='lib/src/world/area.dart'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b,c)
r('''    if (e['object'] != null) {
      // A Room Creator object: solid unless it breaks.
''','''    if (e['object'] != null && _ramps.contains(name)) {
      role = _Role.ground; // driven on, by its mesh
    } else if (e['object'] != null) {
      // A Room Creator object: solid unless it breaks.
''')
r('''  Area build() {
''','''  /// The nodes of the jump ramps (EXPORTS.md, `extras.ramps`).
  late final _ramps = {
    for (final r in (glb.extras['ramps'] as List?) ?? const [])
      if (r is Json) r['node'],
  };

  Area build() {
''')
r('''///  * things that break (cones''','''///  * ramps to jump (`extras.ramps`) are ground, by their mesh.
///  * things that break (cones''')
open(p,'w').write(s)

p='lib/src/exports/world_files.dart'; s=open(p).read()
r('''  final Map<int, TileEntry> _byCell;
''','''  /// How far a tile's `box` counts beyond what it says when the squares
  /// it reaches are worked out: a car's length, the most anything asks
  /// round a point ([overCell]), metres.
  static const reachMargin = 5.0;

  /// The most any tile sticks out over its own square, metres, and how
  /// many tiles over that (with [reachMargin]) can touch. (Worked out
  /// from every tile's `box` as the world opens: a long bridge or a big
  /// building may reach more than one tile over.)
  late final double overhang = tiles.fold(0.0, (m, e) {
    final (x0, z0, x1, z1) = reachOf(e);
    final h = tileSize / 2;
    return [m, e.atX - h - x0, e.atZ - h - z0, x1 - e.atX - h, z1 - e.atZ - h]
        .reduce(math.max);
  });
  late final int tilesOver = ((overhang + reachMargin) / tileSize).ceil();

  /// The tiles that reach to within [reachMargin] of each square, its
  /// own first; squares off the map's sides count too ([tilesOver] of
  /// them all round).
  late final Map<int, List<TileEntry>> _over = () {
    final out = <int, List<TileEntry>>{};
    for (final t in tiles) {
      (out[_overKey(t.column, t.row)] ??= []).add(t);
    }
    const by = reachMargin;
    for (final t in tiles) {
      final (x0, z0, x1, z1) = reachOf(t);
      for (var r = rowOf(z0 - by); r <= rowOf(z1 + by); r++) {
        for (var c = columnOf(x0 - by); c <= columnOf(x1 + by); c++) {
          if (c == t.column && r == t.row) continue;
          (out[_overKey(c, r)] ??= []).add(t);
        }
      }
    }
    return out;
  }();
  int _overKey(int c, int r) =>
      (r + tilesOver + 1) * (columns + 2 * tilesOver + 2) + c + tilesOver + 1;

  /// The tiles whose reach comes within [reachMargin] of the square at
  /// [column], [row]: its own first, then the others, however far off
  /// their own squares are.
  List<TileEntry> overCell(int column, int row) =>
      column < -tilesOver ||
          column >= columns + tilesOver ||
          row < -tilesOver ||
          row >= rows + tilesOver
      ? const []
      : _over[_overKey(column, row)] ?? const [];

  final Map<int, TileEntry> _byCell;
''')
r('''  /// The tile at [column], [row] (null: none there, or off the map).
  /// How far tile''','''  /// How far tile''')
r('''  TileEntry? tileAt(int column, int row) =>
      column < 0 || column >= columns''','''  /// The tile at [column], [row] (null: none there, or off the map).
  TileEntry? tileAt(int column, int row) =>
      column < 0 || column >= columns''')
open(p,'w').write(s)

p='lib/src/world/tiled/tiled_world.dart'; s=open(p).read()
r('''    final c = map.columnOf(x), r = map.rowOf(z);
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final e = map.tileAt(c + dc, r + dr);
        if (e == null || _tiles.containsKey(_key(c + dc, r + dr))) continue;
        if (dc == 0 && dr == 0) return false;
        final (x0, z0, x1, z1) = map.reachOf(e);
        const by = _readyReach;
        if (x >= x0 - by && x <= x1 + by && z >= z0 - by && z <= z1 + by) {
          return false;
        }
      }
    }
    return true;
  }

  /// How near a point a neighbouring tile must reach to be waited for.
  static const _readyReach = 5.0;
''','''    for (final e in map.overCell(map.columnOf(x), map.rowOf(z))) {
      if (_tiles.containsKey(_key(e.column, e.row))) continue;
      final (x0, z0, x1, z1) = map.reachOf(e);
      const by = WorldMap.reachMargin;
      if (x >= x0 - by && x <= x1 + by && z >= z0 - by && z <= z1 + by) {
        return false;
      }
    }
    return true;
  }
''')
r('''its tile is here (or there is none there to wait for), and so is
  /// every tile round it, corners too, that reaches to within a car's
  /// length of the point (a building on a seam and the ground under it
  /// are in one of the two tiles only).''','''its tile is here (or there is none there to wait for), and so is
  /// every other tile that reaches to within a car's length of the
  /// point, however many tiles off it stands (what stands on a seam and
  /// the ground under it are in one tile only).''')
r('''    // (The point's own tile and any of the eight round it that reaches
    // over it: what stands on a seam is whole in one of them.)
    final c0 = map.columnOf(x), r0 = map.rowOf(z);
''','''    // (The point's own tile and any other that reaches over it: what
    // stands on a seam is whole in one of them.)
''')
open(p,'w').write(s)
