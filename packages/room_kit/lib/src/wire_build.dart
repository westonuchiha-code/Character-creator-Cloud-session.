part of 'build.dart';

// Wires from pole to pole (RoomDesign.wires, pole_wires.dart): every
// pole that ties wires is joined to the pole nearest it and to the
// nearest one the other way, so a row of poles down a street carries
// its wires on; each wire hangs in a curve between the two poles' ties.
// One node, `pole_wires`, for a game to hide or sway.

/// The furthest apart two poles are joined, and the nearest.
const poleWireReach = 45.0, _poleWireNear = 4.0;

/// The pairs of [d]'s poles that are joined (their objects' ids), and
/// each pair's wires (lines of points in the room).
List<((String, String), List<List<Vector3>>)> poleWireLinks(RoomDesign d) {
  final poles = <(PlacedObject, Vector3, Quaternion)>[];
  final up = Vector3(0, 1, 0);
  for (final o in d.objects) {
    if (!poleWirePoints.containsKey(o.type)) continue;
    final (x, y, z, turn) = objectPlacement(d, o);
    poles.add((o, Vector3(x, y, z), Quaternion.axisAngle(up, turn)));
  }
  const r = poleWireReach;
  final near = BoxGrid([
    for (final (_, p, _) in poles) (p.x - r, p.z - r, p.x + r, p.z + r),
  ], cell: 32);
  final pairs = <(int, int)>{};
  for (var i = 0; i < poles.length; i++) {
    final at = poles[i].$2;
    int? nearest(bool Function(Vector3 to) ok) {
      int? best;
      var bestD = poleWireReach;
      for (final j in near.at(at.x, at.z)) {
        if (j == i) continue;
        final to = poles[j].$2 - at;
        final l = math.sqrt(to.x * to.x + to.z * to.z);
        if (l < _poleWireNear || l >= bestD || !ok(to)) continue;
        // (Not through a building.)
        var clear = true;
        for (var q = 1; q < 8 && clear; q++) {
          final px = at.x + to.x * q / 8, pz = at.z + to.z * q / 8;
          for (final b in buildingsNear(d, px, pz)) {
            if (buildingInsideAny(d, b, px, pz) > 0) clear = false;
          }
        }
        if (!clear) continue;
        best = j;
        bestD = l;
      }
      return best;
    }

    final a = nearest((_) => true);
    if (a == null) continue;
    pairs.add(i < a ? (i, a) : (a, i));
    final first = poles[a].$2 - at;
    final b = nearest((to) => to.x * first.x + to.z * first.z < 0);
    if (b != null) pairs.add(i < b ? (i, b) : (b, i));
  }
  final out = <((String, String), List<List<Vector3>>)>[];
  for (final (i, j)
      in pairs.toList()..sort((a, b) {
        final c = a.$1.compareTo(b.$1);
        return c != 0 ? c : a.$2.compareTo(b.$2);
      })) {
    final (oa, pa, qa) = poles[i];
    final (ob, pb, qb) = poles[j];
    final along = (pb - pa)..y = 0;
    final len = along.length;
    final side = Vector3(-along.z, 0, along.x)..normalize();
    // (Each pole's ties from one side of the way to the other, so the
    // wires do not cross.)
    List<Vector3> ties(PlacedObject o, Vector3 p, Quaternion q) => [
      for (final (x, y, z) in poleWirePoints[o.type]!)
        p + q.rotated(Vector3(x, y, z)),
    ]..sort((u, v) => (u - p).dot(side).compareTo((v - p).dot(side)));
    final ta = ties(oa, pa, qa), tb = ties(ob, pb, qb);
    final sag = 0.12 + len * 0.028;
    out.add((
      (oa.id, ob.id),
      [
        for (var w = 0; w < math.min(ta.length, tb.length); w++)
          [
            for (var s = 0; s <= 10; s++)
              () {
                final t = s / 10;
                return ta[w] * (1 - t) +
                    tb[w] * t -
                    Vector3(0, sag * 4 * t * (1 - t), 0);
              }(),
          ],
      ],
    ));
  }
  return out;
}

/// [d]'s pole wires as a part (null: none to hang).
final _wireLinks = Expando<List<((String, String), List<List<Vector3>>)>>();

RoomPart? _wirePart(RoomDesign d, [RoomRegion? only]) {
  final links = [
    for (final l in _wireLinks[d] ??= poleWireLinks(d))
      if (only == null ||
          l.$2.any(
            (w) => [
              for (var i = 0; i + 1 < w.length; i++)
                only.grown(1).touches(w[i].x, w[i].z, w[i + 1].x, w[i + 1].z),
            ].any((v) => v),
          ))
        l,
  ];
  if (links.isEmpty) return null;
  RoomPart built(String id, List<List<Vector3>> wires) {
    final t = poleWiresType(wires);
    return _object(t, PlacedObject(id: id, type: t.id, x: 0, z: 0));
  }

  // (In a big area each pair of poles' wires are a part of their own,
  // `wires_<pole>_<pole>`: a region of it builds only its own.)
  final kids = d.limits.big
      ? [
          for (final ((a, b), ws) in links)
            RoomPart(
              'wires_${a}_$b',
              children: built('w_${a}_$b', ws).children,
            ),
        ]
      : built('wires', [for (final (_, ws) in links) ...ws]).children;
  return RoomPart(
    'pole_wires',
    children: kids,
    extras: {
      'wires': true,
      'links': [
        for (final ((a, b), _) in links) ['obj_$a', 'obj_$b'],
      ],
    },
  );
}
