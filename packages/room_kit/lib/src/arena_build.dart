part of 'build.dart';

// What stands on an area's arenas built (arena_data.dart's
// [arenaThings]): each piece of a ring wall and each gate an object of
// its own (`obj_<arena>_wall_<n>`, `obj_<arena>_arch_<n>`,
// `obj_<arena>_shut_<n>_<k>`), and, hidden, one of each loose chunk they
// throw in each colourway they use (`arena_pieces`), for a game to copy.
// (The floor and its banks are in the terrain itself, arena.dart.)

/// [d]'s arenas' things and loose chunks as parts.
List<RoomPart> _arenaParts(RoomDesign d, [RoomRegion? only]) {
  final out = <RoomPart>[];
  final chunks = <(String, String?)>{};
  final up = Vector3(0, 1, 0);
  // (A ring is the same piece over and over: built once, then copied.)
  final built = <String, (String, RoomPart)>{};
  for (final (s, things) in arenaThings(d)) {
    for (final p in things) {
      final way = colourwaysOf(p.type).any((w) => w.id == p.colourway)
          ? p.colourway
          : null;
      for (final b in p.type.tags.breaks?.pieces ?? const <BreakPiece>[]) {
        chunks.add((b.object, way));
      }
      if (only != null && !only.holds(p.x, p.z, regionRound)) continue;
      final o = PlacedObject(
        id: p.id,
        type: p.type.id,
        x: ((p.x + d.widthM / 2) / RoomDesign.cell).floor(),
        z: ((p.z + d.depthM / 2) / RoomDesign.cell).floor(),
        value: p.type.tags.startValue,
        colourway: way,
      );
      final key = p.part == ArenaPart.wall
          ? '${p.type.id} $way'
          : '${p.type.id} $way ${p.id}';
      final (first, made) = built[key] ??= (o.id, _object(p.type, o));
      final part = _copyOf(made, first, o.id)
        ..position.setValues(p.x, p.y, p.z)
        ..rotation.setFrom(Quaternion.axisAngle(up, p.turn));
      part.extras['cell'] = [o.x, o.z];
      part.extras['arena'] = s.arena.id;
      part.extras['arenaPart'] = p.part.name;
      out.add(part);
    }
  }
  if (chunks.isEmpty) return out;
  out.add(
    RoomPart(
      'arena_pieces',
      children: [
        for (final (id, way) in chunks)
          if (roomObjectType(id) case final t?)
            () {
              // (Its wall's colourway where it has the same one.)
              final own = colourwaysOf(t).any((w) => w.id == way) ? way : null;
              final name = arenaPieceNode(id, way);
              final p = _object(
                t,
                PlacedObject(id: name, type: id, x: 0, z: 0, colourway: own),
              );
              return RoomPart(
                name,
                children: p.children,
                extras: {
                  'arenaPiece': id,
                  'colourway': way ?? 'original',
                  'label': t.label,
                },
              );
            }(),
      ],
      // (Not in the scene: a game copies them when a wall gives way.)
      extras: const {'visible': false, 'arenaPieces': true},
    ),
  );
  return out;
}

/// The hidden node of arena chunk [object] in colourway [way] (null: its
/// own look) in a room's file: `arenapiece_<object>_<colourway>`.
String arenaPieceNode(String object, String? way) =>
    'arenapiece_${object}_${way ?? 'original'}';
