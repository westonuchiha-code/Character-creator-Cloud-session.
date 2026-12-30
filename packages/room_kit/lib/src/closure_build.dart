part of 'build.dart';

// Closed roads built (closures.dart): each piece across the road an
// object of its own (`obj_<closure>_<n>`), panels built as long as they
// are laid, in their damage states; and, hidden, one of each loose chunk
// they throw in each colourway they use (`closure_pieces`), for a game
// to copy.

/// The catalogue object closure piece [p] is (a panel built to its
/// length, with the posts it has).
RoomObjectType? closurePieceType(ClosurePiece p) => switch (p.object) {
  'cbHoarding' => hoardingPanelType(p.length, left: p.left, right: p.right),
  'fcChain' || 'fcChainGate' => fencePanelType(
    p.object,
    p.length,
    left: p.left,
    right: p.right,
  ),
  _ => roomObjectType(p.object),
};

/// [d]'s closures' pieces and loose chunks as parts.
List<RoomPart> _closureParts(RoomDesign d, [RoomRegion? only]) {
  final out = <RoomPart>[];
  final chunks = <(String, String?)>{};
  final up = Vector3(0, 1, 0);
  for (final c in closureLayout(d)) {
    for (final p in c.pieces) {
      final t = closurePieceType(p);
      if (t == null) continue;
      final way = colourwaysOf(t).any((w) => w.id == c.closure.colourway)
          ? c.closure.colourway
          : null;
      for (final b in t.tags.breaks?.pieces ?? const <BreakPiece>[]) {
        chunks.add((b.object, way));
      }
      if (only != null && !only.holds(p.x, p.z, regionRound)) continue;
      final o = PlacedObject(
        id: p.id,
        type: p.object,
        x: ((p.x + d.widthM / 2) / RoomDesign.cell).floor(),
        z: ((p.z + d.depthM / 2) / RoomDesign.cell).floor(),
        value: t.tags.startValue,
        colourway: way,
      );
      final part = _object(t, o)
        ..position.setValues(p.x, p.y, p.z)
        ..rotation.setFrom(
          p.lean == 0
              ? Quaternion.axisAngle(up, p.turn)
              : Quaternion.axisAngle(up, p.turn) *
                    Quaternion.axisAngle(
                      Vector3(0, 0, 1),
                      p.lean * math.pi / 180,
                    ),
        );
      part.extras['closure'] = c.closure.id;
      out.add(part);
    }
  }
  if (chunks.isEmpty) return out;
  out.add(
    RoomPart(
      'closure_pieces',
      children: [
        for (final (id, way) in chunks)
          if (roomObjectType(id) case final t?)
            () {
              final name = closurePieceNode(id, way);
              final p = _object(
                t,
                PlacedObject(id: name, type: id, x: 0, z: 0, colourway: way),
              );
              return RoomPart(
                name,
                children: p.children,
                extras: {
                  'closurePiece': id,
                  'colourway': way ?? 'original',
                  'label': t.label,
                },
              );
            }(),
      ],
      // (Not in the scene: a game copies them when a closure breaks.)
      extras: const {'visible': false, 'closurePieces': true},
    ),
  );
  return out;
}

/// The hidden node of closure chunk [object] in colourway [way] (null:
/// its own look) in a room's file: `closurepiece_<object>_<colourway>`.
String closurePieceNode(String object, String? way) =>
    'closurepiece_${object}_${way ?? 'original'}';
