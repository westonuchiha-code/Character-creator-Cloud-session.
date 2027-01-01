import re
p='lib/src/world/tiled/tiled_world.dart'; s=open(p).read()
lines=s.split('\n'); out=[]; i=0
while i<len(lines):
    l=lines[i]
    if l=='    for (var r = r0 - 1; r <= r0 + 1; r++) {':
        out.append('    for (final e in map.overCell(map.columnOf(x), map.rowOf(z))) {')
        out.append('      final p = _tiles[_key(e.column, e.row)];')
        assert 'tileAt' in lines[i+2]
        i+=3
        while lines[i]!='      }': out.append(lines[i][2:]); i+=1
        assert lines[i+1]=='    }'; out.append('    }'); i+=2; continue
    if l=='    final c0 = map.columnOf(x), r0 = map.rowOf(z);': i+=1; continue
    out.append(l); i+=1
open(p,'w').write('\n'.join(out))
p='lib/src/scene/world/world_streamer.dart'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b,c)
r('''  /// The keys of the tiles round [e] that reach''','''  /// The keys of the other tiles that reach''')
a=s.index('    for (var dr = -1; dr <= 1; dr++) {',s.index('_leansOn(TileEntry e) {')); b=s.index('    return out ?? const [];',a)
s=s[:a]+'''    for (final n in map.overCell(e.column, e.row)) {
      if (identical(n, e)) continue;
      final (x0, z0, x1, z1) = map.reachOf(n);
      if (x0 < e.atX + half &&
          x1 > e.atX - half &&
          z0 < e.atZ + half &&
          z1 > e.atZ - half) {
        (out ??= []).add(_key(n.column, n.row));
      }
    }
'''+s[b:]
r('''    // block's width past the far ring.)
    final reach =
        math.max(b.farRadius, b.noFarRadius) + b.keepMargin + map.blockSpan;''','''    // block's width past the far ring; and as far again as a tile may
    // stick out over its square.)
    final reach =
        math.max(b.farRadius, b.noFarRadius) +
        b.keepMargin +
        math.max(map.blockSpan, map.overhang);''')
# block swap: all at once
r('''    for (final cell in _cells.values) {
      final full = cell.full, far = cell.far;
      final whole = _up(cell);
      if (full != null) tile(full, whole);
      if (far != null) tile(far, !whole);
    }
    // A far block shows until every tile it stands in for is on screen
    // itself.
''','''    // A far block shows until every tile it stands in for can show
    // itself; then they all change over at once (never both: the
    // block's land lies a little over or under theirs).
''')
r('''      tile(view, !covered);
    }
''','''      tile(view, !covered);
      block.shown = view.shown && !covered;
    }
    for (final cell in _cells.values) {
      final full = cell.full, far = cell.far;
      final whole = _up(cell), mine = !(cell.block?.shown ?? false);
      if (full != null) tile(full, mine && whole);
      if (far != null) tile(far, mine && !whole);
    }
''')
r('''  bool want = false, near = false;
  int seen = -1;''','''  bool want = false, near = false;

  /// It is what shows now, in place of all its tiles.
  bool shown = false;
  int seen = -1;''')
open(p,'w').write(s)
