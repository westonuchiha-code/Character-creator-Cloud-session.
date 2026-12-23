part of 'build.dart';

// Fence runs built (fences.dart, fence_props.dart): each panel an object
// of its own (`obj_<run>_<n>`), the fence's panel built as long as it is
// laid, turned along its run, its parts lifted by the ground under each
// (posts upright, the infill following the slope; lying flat, on it), in
// its damage states; and, hidden, one of each loose piece the runs throw
// in each colourway they use (`fence_pieces`), for a game to copy.

/// [d]'s fence panels and loose pieces as parts.
List<RoomPart> _fenceParts(RoomDesign d) {
  final out = <RoomPart>[];
  final types = <String, RoomObjectType>{};
  final pieces = <(String, String?)>{};
  final up = Vector3(0, 1, 0);
  for (final run in fenceLayout(d)) {
    for (final p in run.panels) {
      final t =
          types['${p.object} ${p.length.toStringAsFixed(3)} '
              '${p.left} ${p.right}'] ??= fencePanelType(
            p.object,
            p.length,
            left: p.left,
            right: p.right,
          );
      final (mx, mz) = p.middle;
      final y = groundHeight(d, mx, mz);
      final o = PlacedObject(
        id: p.id,
        type: p.object,
        x: ((mx + d.widthM / 2) / RoomDesign.cell).floor(),
        z: ((mz + d.depthM / 2) / RoomDesign.cell).floor(),
        value: t.tags.startValue,
        colourway: run.fence.colourway,
      );
      final part = _object(t, o)
        ..position.setValues(mx, y, mz)
        ..rotation.setFrom(Quaternion.axisAngle(up, p.turn));
      part.extras['fence'] = run.fence.id;
      part.extras['fenceIndex'] = p.index;
      out.add(hasGround(d) ? _drape(d, part, y) : part);
      for (final b in t.tags.breaks?.pieces ?? const <BreakPiece>[]) {
        pieces.add((b.object, run.fence.colourway));
      }
    }
  }
  if (pieces.isEmpty) return out;
  out.add(
    RoomPart(
      'fence_pieces',
      children: [
        for (final (id, way) in pieces)
          if (roomObjectType(id) case final t?)
            () {
              final name = fencePieceNode(id, way);
              final p = _object(
                t,
                PlacedObject(id: name, type: id, x: 0, z: 0, colourway: way),
              );
              return RoomPart(
                name,
                children: p.children,
                extras: {
                  'fencePiece': id,
                  'colourway': way ?? 'original',
                  'label': t.label,
                },
              );
            }(),
      ],
      // (Not in the scene: a game copies them when a fence breaks.)
      extras: const {'visible': false, 'fencePieces': true},
    ),
  );
  return out;
}

/// The hidden node of fence piece [object] in colourway [way] (null: its
/// own look) in a room's file: `fencepiece_<object>_<colourway>`.
String fencePieceNode(String object, String? way) =>
    'fencepiece_${object}_${way ?? 'original'}';
