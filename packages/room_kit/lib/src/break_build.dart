part of 'build.dart';

// The pieces of what smashes (break_pieces.dart), hidden in the file:
// under `break_pieces`, one of each piece of each thing in each
// colourway and look it is in here, for a game to copy when it breaks.

final _smashed = <(String, String?, int), List<SmashPiece>>{};

/// The pieces a [t] painted [colourway], in its look [look], comes apart
/// into (empty: it does not).
List<SmashPiece> smashPiecesOf(
  RoomObjectType t, {
  String? colourway,
  int look = 0,
}) {
  final smash = smashes[t.id];
  if (smash == null) return const [];
  final way = colourwayOf(t, colourway);
  final id = way.isOriginal ? null : way.id;
  return _smashed[(t.id, id, look)] ??= smashInto([
    // (Round things in fewer sides: a dozen of them are in the air.)
    for (final p in lowDetail(() => _inLook(colouredShape(t, id), look)).parts)
      if (!_stays(t, p))
        if (p.group != 'glow' && !p.lit)
          _asLook(p, look)
        else if (smash.glass case final c?)
          ShapePart('body', p.mesh, c, p.transform),
  ], smash);
}

/// Whether a [t] that shows its own `broken` state still has [p] in it,
/// or only then (what is left standing: none of it flies off).
bool _stays(RoomObjectType t, ShapePart p) =>
    t.tags.breaks!.stages.any((s) => s.state == 'broken') &&
    (p.inStates?.contains('broken') ?? true);

/// [p] with the texture it has in look [look] as its own.
ShapePart _asLook(ShapePart p, int look) => ShapePart(
  p.group,
  p.mesh,
  p.colour,
  p.transform,
  tex: switch (look) {
    0 => p.tex,
    1 => p.altTex ?? p.tex,
    _ => switch (p.lookTex) {
      final l? when look - 2 < l.length => l[look - 2],
      _ => p.tex,
    },
  },
  map: p.map,
);

/// The hidden node of piece [i] of a [object] painted [way] (null: its
/// own look) in look [look]: `breakpiece_<object>_<colourway>_<i>`, with
/// `_look<n>` before the number for a look past the first.
String breakPieceNode(String object, String? way, int look, int i) =>
    'breakpiece_${object}_${way ?? 'original'}'
    '${look == 0 ? '' : '_look$look'}_$i';

String? _wayOf(RoomObjectType t, PlacedObject o) {
  final w = colourwayOf(t, o.colourway);
  return w.isOriginal ? null : w.id;
}

/// How [o] gives way, for a file: its [BreakTag], and what it comes
/// apart into with the effect that goes with it.
Map<String, Object?>? breaksJson(RoomObjectType t, PlacedObject o) {
  final b = t.tags.breaks;
  if (b == null) return null;
  final smash = smashes[t.id];
  if (smash == null) return b.toJson();
  final way = _wayOf(t, o), look = lookIndex(o.state);
  final pieces = smashPiecesOf(t, colourway: way, look: look);
  return BreakTag(
      b.kind,
      speed: b.speed,
      blast: b.blast,
      stages: b.stages,
      mass: smash.mass,
      pieces: [
        for (final (i, p) in pieces.indexed)
          BreakPiece(
            t.id,
            (p.at.x, p.at.y, p.at.z),
            math.max((p.mass * 1000).round(), 1) / 1000,
            centre: (p.at.x, p.at.y, p.at.z),
            node: breakPieceNode(t.id, way, look, i),
            what: p.what,
            goneIn: [for (final s in b.stages) s.state],
          ),
      ],
    ).toJson()
    ..['effect'] = {
      'effect': smash.effect,
      'at': [0, (t.height * 500).round() / 1000, 0],
      if (smash.tinted) 'tint': _argb(_mainColour(pieces)),
    };
}

String _argb(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// The colour most of [pieces] is.
int _mainColour(List<SmashPiece> pieces) {
  final n = <int, double>{};
  for (final q in pieces) {
    for (final p in q.parts) {
      final m = p.mesh, x = m.positions;
      Vector3 at(int k) => Vector3(x[k * 3], x[k * 3 + 1], x[k * 3 + 2]);
      for (var i = 0; i < m.indices.length; i += 3) {
        final a = at(m.indices[i]);
        final area = (at(m.indices[i + 1]) - a)
            .cross(at(m.indices[i + 2]) - a)
            .length;
        n[p.colour] = (n[p.colour] ?? 0) + area;
      }
    }
  }
  return n.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// The hidden pieces of what smashes in [d], or null if nothing does.
RoomPart? _breakParts(RoomDesign d) {
  final kinds = <(String, String?, int)>{
    for (final o in d.objects)
      if (smashes.containsKey(o.type))
        if (roomObjectType(o.type) case final t?)
          (o.type, _wayOf(t, o), lookIndex(o.state)),
  };
  if (kinds.isEmpty) return null;
  return RoomPart(
    'break_pieces',
    children: [
      for (final (id, way, look) in kinds)
        for (final (i, p) in smashPiecesOf(
          roomObjectType(id)!,
          colourway: way,
          look: look,
        ).indexed)
          () {
            final name = breakPieceNode(id, way, look, i);
            final t = RoomObjectType(
              name,
              p.what,
              'Pieces',
              1,
              1,
              1,
              (k) => k.parts.addAll(p.parts),
            );
            return RoomPart(
              name,
              children: _object(
                t,
                PlacedObject(id: name, type: name, x: 0, z: 0),
              ).children,
              extras: {
                'breakPiece': id,
                'what': p.what,
                'colourway': way ?? 'original',
                if (look > 0) 'look': look,
              },
            );
          }(),
    ],
    // (Not in the scene: a game copies them when the thing breaks.)
    extras: const {'visible': false, 'breakPieces': true},
  );
}
