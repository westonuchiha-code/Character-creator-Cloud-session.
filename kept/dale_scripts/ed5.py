p='lib/src/world/area.dart'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b,c)
r('''///    `solids` stops nothing.''','''///    `solids` stops nothing.''') if False else None
r('''          clipped(
            p.middle,
            const [],
''','''          clipped(
            p.middle,
            [for (final q in p.middle) q.y - b.deckDepth],
''')
r('''          _line(p.middle, WallKind.bridge, b.id, p.thickness / 2, p.height);
''','''          _line(
            p.middle,
            WallKind.bridge,
            b.id,
            p.thickness / 2,
            p.height,
            lowest: [for (final q in p.middle) q.y - b.deckDepth],
          );
''')
r('''    for (final r in glb.roots) {
      _visit(r, _Role.none, '');
    }
''','''    for (final r in [...roads, ...?worldRoads]) {
      for (final b in r.bridges) {
        if (b.parapets.isEmpty) continue;
        _parapetFeet[b.id] = [
          for (final p in b.parapets)
            for (final q in p.points)
              if (q.x - atX >= minX - 4 &&
                  q.x - atX <= maxX + 4 &&
                  q.z - atZ >= minZ - 4 &&
                  q.z - atZ <= maxZ + 4)
                Vec3(q.x - atX, q.y, q.z - atZ),
        ];
      }
    }
    for (final r in glb.roots) {
      _visit(r, _Role.none, '');
    }
''')
r('''  /// The nodes of the jump ramps''','''  /// By bridge, the feet of the parapets whose lines are walls (in this
  /// area's space): their concrete is not a second wall.
  final _parapetFeet = <String, List<Vec3>>{};

  /// Whether a face of [bridge]'s concrete reaching up to [top] at
  /// ([x], [z]) is its parapet's: over the deck's road there.
  bool _isParapet(String bridge, double x, double z, double top) {
    final feet = _parapetFeet[bridge];
    if (feet == null || feet.isEmpty) return false;
    var best = double.infinity, y = 0.0;
    for (final p in feet) {
      final d = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
      if (d < best) {
        best = d;
        y = p.y;
      }
    }
    return top > y + 0.1;
  }

  /// The nodes of the jump ramps''')
r('''      final kind = switch (role) {
        _Role.bridge''','''      if (role == _Role.bridge &&
          _isParapet(
            source,
            (ax + bx + cx) / 3,
            (az + bz + cz) / 3,
            math.max(ay, math.max(by, cy)),
          )) {
        return;
      }
      final kind = switch (role) {
        _Role.bridge''')
open(p,'w').write(s)
p='lib/src/world/roads.dart'; s=open(p).read()
r('''      parapet = ((raw['deck']''','''      deckDepth = ((raw['deck']! as Json)['depth'] as num?)?.toDouble() ?? 0.6,
      parapet = ((raw['deck']''')
r('''  /// Its road's height, and its parapets' height over it.
  final double deckLowest, deckHighest, parapet;''','''  /// Its road's height, how thick the deck is under it, and its
  /// parapets' height over it.
  final double deckLowest, deckHighest, deckDepth, parapet;''')
open(p,'w').write(s)
