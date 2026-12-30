part of 'build.dart';

// Linings built (linings.dart, forest_linings.dart): each span a node of
// its own (`lining_<id>_<n>`), shaped along its line in the room, each
// column of it standing on the land under it, in its colourway.

/// [d]'s linings' spans as parts.
List<RoomPart> _liningParts(RoomDesign d, [RoomRegion? only]) {
  final out = <RoomPart>[];
  for (final run in liningLayout(d)) {
    final l = run.lining;
    for (final s in run.spans) {
      if (only != null && !only.holds(s.x, s.z, regionRound)) continue;
      final t = liningSpanType(
        l.kind.object,
        s.points,
        height: l.tall,
        capStart: s.first,
        capEnd: s.last,
        seed: l.id.codeUnits.fold(0, (a, c) => (a * 31 + c) & 0xff),
      );
      final p = _object(
        t,
        PlacedObject(
          id: s.id,
          type: l.kind.object,
          x: 0,
          z: 0,
          colourway: l.colourway,
        ),
      );
      out.add(
        RoomPart(
          liningNode(s.id),
          position: Vector3(s.x, 0, s.z),
          children: [
            ...p.children,
            // (The shade along its foot: shadow_build.dart.)
            if (d.outdoor && hasGround(d)) ?_liningShadow(d, s, l.kind),
          ],
          extras: {
            'lining': l.id,
            'liningIndex': s.index,
            'kind': l.kind.name,
            'colourway': l.colourway ?? 'original',
          },
        ),
      );
    }
  }
  return out;
}
