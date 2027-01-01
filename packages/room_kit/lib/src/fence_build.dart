part of 'build.dart';

// Fence runs built (fences.dart, fence_props.dart): each panel an object
// of its own (`obj_<run>_<n>`), the fence's panel built as long as it is
// laid, turned along its run, its parts lifted by the ground under each
// (posts upright, the infill following the slope; lying flat, on it), in
// its damage states; and, hidden, one of each loose piece the runs throw
// in each colourway they use (`fence_pieces`), for a game to copy.

/// [d]'s fence panels and loose pieces as parts.
List<RoomPart> _fenceParts(RoomDesign d, [RoomRegion? only]) {
  final out = <RoomPart>[];
  final types = <String, RoomObjectType>{};
  final pieces = <(String, String?)>{};
  final up = Vector3(0, 1, 0);
  // (A yard's fence is the same few panels over and over: each kind is
  // built once, the rest are copies of it.)
  final built = <(RoomObjectType, String?), (String, RoomPart)>{};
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
      for (final b in t.tags.breaks?.pieces ?? const <BreakPiece>[]) {
        pieces.add((b.object, run.fence.colourway));
      }
      final (mx, mz) = p.middle;
      if (only != null && !only.holds(mx, mz, regionRound)) continue;
      final y = groundHeight(d, mx, mz);
      final o = PlacedObject(
        id: p.id,
        type: p.object,
        x: ((mx + d.widthM / 2) / RoomDesign.cell).floor(),
        z: ((mz + d.depthM / 2) / RoomDesign.cell).floor(),
        value: t.tags.startValue,
        colourway: run.fence.colourway,
      );
      // (In the realistic look painted here, once for its kind, before it
      // is bent to the slope: its copies then differ in where their
      // corners are and in nothing else, and a file holds the rest once.)
      final (first, panel) = built[(t, o.colourway)] ??= (
        o.id,
        d.realistic ? _realisticThing(_object(t, o), '') : _object(t, o),
      );
      final part = _copyOf(panel, first, o.id)
        ..position.setValues(mx, y, mz)
        ..rotation.setFrom(Quaternion.axisAngle(up, p.turn));
      part.extras['cell'] = [o.x, o.z];
      part.extras['fence'] = run.fence.id;
      part.extras['fenceIndex'] = p.index;
      out.add(hasGround(d) ? _drape(d, part, y) : part);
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

/// [part], built as object [from], again as object [to]: its own lists,
/// its nodes and what its extras say of them under the new name.
RoomPart _copyOf(RoomPart part, String from, String to) {
  Object? named(Object? v) => switch (v) {
    String() => v.replaceAll(from, to),
    List<String>() => [for (final e in v) e.replaceAll(from, to)],
    List<num>() => v,
    List() => [for (final e in v) named(e)],
    Map() => <String, Object?>{
      for (final e in v.entries) '${named(e.key)}': named(e.value),
    },
    _ => v,
  };
  RoomPart copy(RoomPart p) {
    final m = p.mesh;
    return RoomPart(
      p.name.replaceAll(from, to),
      mesh: m == null
          ? null
          : Mesh(
              positions: Float32List.fromList(m.positions),
              normals: Float32List.fromList(m.normals),
              uvs: Float32List.fromList(m.uvs),
              indices: Uint32List.fromList(m.indices),
              colors: m.colors == null ? null : Uint32List.fromList(m.colors!),
              sortOffsets: m.sortOffsets == null
                  ? null
                  : Float32List.fromList(m.sortOffsets!),
            ),
      material: p.material,
      position: p.position.clone(),
      rotation: p.rotation.clone(),
      children: [for (final c in p.children) copy(c)],
      extras: named(p.extras)! as Map<String, Object?>,
      layer: p.layer,
      visible: p.visible,
      wall: p.wall,
      run: p.run,
      stub: p.stub,
    );
  }

  return copy(part);
}

/// The hidden node of fence piece [object] in colourway [way] (null: its
/// own look) in a room's file: `fencepiece_<object>_<colourway>`.
String fencePieceNode(String object, String? way) =>
    'fencepiece_${object}_${way ?? 'original'}';
