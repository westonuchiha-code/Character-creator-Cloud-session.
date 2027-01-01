import re
p='lib/src/world/area.dart'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b,c)
r('''///  * walls from the export's own collision lines: guardrails
///    (`roads[].rails`) and track barriers (`tracks[].barriers`).
///  * walls from the meshes, where the export gives no line: a bridge's
///    concrete (parapets, piers), a track's gantry, buildings, fences
///    and walls, and every object that does not break. The undersides
///    of a bridge's deck and a gantry's beam are ceilings: solid from
///    below.
''','''///  * walls from the export's own collision lines: guardrails
///    (`roads[].rails`), bridge parapets (`roads[].bridges[].parapets`,
///    as many runs a side as there are) and track barriers
///    (`tracks[].barriers`).
///  * walls from the export's own simple shapes (`solids`, upright
///    blocks): buildings, and every object that does not break. One
///    without `solids` stops nothing.
///  * walls from the meshes, where the export gives neither: a bridge's
///    concrete (piers, the deck's faces), a track's gantry, fences and
///    walls. The undersides of a bridge's deck and a gantry's beam are
///    ceilings: solid from below.
''')
r('''    final (minX, minY, minZ) = jsonXyz(bounds['min'], '$id: bounds.min');
    final (maxX, maxY, maxZ) = jsonXyz(bounds['max'], '$id: bounds.max');
''','''    var (minX, minY, minZ) = jsonXyz(bounds['min'], '$id: bounds.min');
    var (maxX, maxY, maxZ) = jsonXyz(bounds['max'], '$id: bounds.max');
    // (A whole area's `bounds` take in its far backdrop too: its ground
    // is `width` by `depth` round its middle.)
    if ((x['width'], x['depth']) case (final num w, final num d)) {
      (minX, maxX) = (-w / 2, w / 2);
      (minZ, maxZ) = (-d / 2, d / 2);
    }
''')
r('''  /// The box round the area.
  final Vec3''','''  /// The box round the area: its ground's sides, its lowest and
  /// highest point (a tile's: round everything in it).
  final Vec3''')
r('''          rail.height,
        );
      }
    }
    for (final t in worldTracks''','''          rail.height,
        );
      }
      for (final b in r.bridges) {
        for (final p in b.parapets) {
          clipped(
            p.middle,
            const [],
            WallKind.bridge,
            b.id,
            p.thickness / 2,
            p.height,
          );
        }
      }
    }
    for (final t in worldTracks''')
r('''          lowest: rail.ground,
        );
      }
    }
''','''          lowest: rail.ground,
        );
      }
      for (final b in r.bridges) {
        for (final p in b.parapets) {
          _line(
            p.middle,
            WallKind.bridge,
            b.id,
            p.thickness / 2,
            p.height,
          );
        }
      }
    }
''')
r('''    if (role != _Role.none && role != _Role.skip) _mesh(node, role, source);
''','''    if (role == _Role.object || role == _Role.building) {
      // (Their meshes may be joined with others' in a world's tile:
      // never asked.)
      _solids(node, e['solids'], role, source);
    } else if (role != _Role.none && role != _Role.skip) {
      _mesh(node, role, source);
    }
''')
r('''  void _mesh(int node, _Role role, String source) {
''','''  /// The simple shapes of a building's or an object's node (EXPORTS.md,
  /// Solids): each an outline seen from above, in the node's own space,
  /// from its bottom to its top.
  void _solids(int node, Object? solids, _Role role, String source) {
    if (solids is! List || solids.isEmpty) return;
    final src = _sourceOf(source);
    final kind = role == _Role.building ? WallKind.building : WallKind.object;
    final m = glb.worldMatrices[node];
    for (final s in solids) {
      if (s is! Json) continue;
      final outline = s['outline'];
      if (outline is! List) continue;
      final bottom = (s['bottom']! as num).toDouble();
      final top = (s['top']! as num).toDouble();
      // (A node stands upright: turned round +Y, moved, sized.)
      final y0 = m[5] * bottom + m[13], y1 = m[5] * top + m[13];
      final at = [
        for (final p in outline)
          (
            m[0] * ((p as List)[0] as num) + m[8] * (p[1] as num) + m[12],
            m[2] * (p[0] as num) + m[10] * (p[1] as num) + m[14],
          ),
      ];
      for (var i = 0; i < at.length; i++) {
        final (ax, az) = at[i];
        final (bx, bz) = at[(i + 1) % at.length];
        _piece(ax, az, bx, bz, y0, y1, 0, kind, src);
      }
    }
  }

  void _mesh(int node, _Role role, String source) {
''')
r('''        _Role.building => WallKind.building,
        _Role.fence => WallKind.fence,
        _ => WallKind.object,
''','''        _ => WallKind.fence,
''')
open(p,'w').write(s)
p='lib/src/world/roads.dart'; s=open(p).read()
r('''      parapet = ((raw['deck']! as Json)['parapet']! as num).toDouble();
''','''      parapet = ((raw['deck']! as Json)['parapet']! as num).toDouble(),
      parapets = [
        for (final e in (raw['parapets'] as List?) ?? const [])
          RoadParapet._(e as Json),
      ];
''')
r('''  /// The streets it crosses over: each''','''  /// Its walls: one a side, or more where a slip road joins it on the
  /// deck (there is none across the mouth).
  final List<RoadParapet> parapets;

  /// The streets it crosses over: each''')
r('''/// A bridge of a street: a deck on piers.
''','''/// A run of a bridge's parapet, along one side of its deck.
class RoadParapet {
  RoadParapet._(Json raw)
    : left = raw['side'] == 'left',
      height = (raw['height']! as num).toDouble(),
      thickness = (raw['thickness']! as num).toDouble(),
      points = _points(raw['points'], 'parapet points');

  /// On the left of the way the street is laid.
  final bool left;

  /// Its top over its foot, and how thick it is, outward.
  final double height, thickness;

  /// The foot of its inner face (what a car on the bridge hits), about
  /// every metre, the way the street is laid.
  final List<Vec3> points;

  /// The line along its middle: [points] half its thickness outward.
  late final List<Vec3> middle = [
    for (var i = 0; i < points.length; i++)
      () {
        final a = points[i > 0 ? i - 1 : i];
        final b = points[i + 1 < points.length ? i + 1 : i];
        final d = Vec3(b.x - a.x, 0, b.z - a.z).normalized(Vec3.unitZ);
        final out = left ? thickness / 2 : -thickness / 2;
        return points[i] + Vec3(d.z, 0, -d.x) * out;
      }(),
  ];
}

/// A bridge of a street: a deck on piers.
''')
open(p,'w').write(s)
