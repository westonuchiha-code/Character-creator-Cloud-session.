exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
edit('lib/src/design.dart',[
("""    this.finish,
    this.lip,
  });
  final String id;
  final int x, z, width, depth;""","""    this.finish,
    this.lip,
    this.columns,
    this.arches,
    this.rail,
    this.trim,
  });
  final String id;
  final int x, z, width, depth;"""),
("""  /// How high its parapet (or lip) stands over its top.
  double get parapetHeight => solid && lip != null ? lip! : parapet;
""","""  /// The style of its columns ([columnStyles]; null: slim square posts),
  /// the arches between them along its open edges ([archStyles]; null:
  /// none), what stands along those edges ([railStyles]; null: the solid
  /// parapet), and the colour of all three (null: [deckTrimColour], pale
  /// stone). A solid ledge has no columns or arches.
  final String? columns, arches, rail;
  final int? trim;

  /// The styles: (id, name).
  static const columnStyles = [
    ('pier', 'Stone piers'),
    ('round', 'Round columns'),
    ('twisted', 'Twisted columns'),
    ('blocks', 'Stacked blocks'),
  ];
  static const archStyles = [
    ('round', 'Round arches'),
    ('pointed', 'Pointed arches'),
    ('low', 'Low arches'),
  ];
  static const railStyles = [
    ('banister', 'Banister'),
    ('iron', 'Iron rail'),
    ('open', 'Nothing'),
  ];

  /// How high its parapet (or lip, or rail) stands over its top.
  double get parapetHeight => rail != null
      ? (rail == 'open' ? 0 : parapet)
      : solid && lip != null
      ? lip!
      : parapet;
"""),
("""    String? Function()? finish,
    double? Function()? lip,
  }) => RoomDeck(""","""    String? Function()? finish,
    double? Function()? lip,
    String? Function()? columns,
    String? Function()? arches,
    String? Function()? rail,
    int? Function()? trim,
  }) => RoomDeck("""),
("""    lip: lip == null ? this.lip : lip(),
  );""","""    lip: lip == null ? this.lip : lip(),
    columns: columns == null ? this.columns : columns(),
    arches: arches == null ? this.arches : arches(),
    rail: rail == null ? this.rail : rail(),
    trim: trim == null ? this.trim : trim(),
  );"""),
("""    if (solid && lip != null) 'lip': lip,
  };""","""    if (solid && lip != null) 'lip': lip,
    if (!solid) ...{'columns': ?columns, 'arches': ?arches},
    'rail': ?rail,
    if (trim != null) 'trim': colourHex(trim!),
  };"""),
("""          ? (j['lip'] as num).toDouble()
          : null,
    );""","""          ? (j['lip'] as num).toDouble()
          : null,
      columns: _styleIn(columnStyles, j['columns']),
      arches: _styleIn(archStyles, j['arches']),
      rail: _styleIn(railStyles, j['rail']),
      trim: colourFromHex(j['trim']),
    );"""),
("""      other.lip == lip &&
      _listEq(other.stairs, stairs);""","""      other.lip == lip &&
      other.columns == columns &&
      other.arches == arches &&
      other.rail == rail &&
      other.trim == trim &&
      _listEq(other.stairs, stairs);"""),
("""    solid,
    finish,
    lip,
  );""","""    solid,
    finish,
    lip,
    columns,
    arches,
    rail,
    trim,
  );"""),
("""class RoomDeck {
  const RoomDeck({""","""class RoomDeck {
  static String? _styleIn(List<(String, String)> styles, Object? id) =>
      styles.any((s) => s.$1 == id) ? id! as String : null;

  const RoomDeck({"""),
])
edit('lib/src/rules.dart',[("""          ? ((k.lip!.clamp(0.0, RoomDeck.parapet)) * 20).round() / 20
          : null,
""","""          ? ((k.lip!.clamp(0.0, RoomDeck.parapet)) * 20).round() / 20
          : null,
      columns: () => k.solid ? null : k.columns,
      arches: () => k.solid ? null : k.arches,
""")])
edit('lib/src/build.dart',[
("part 'halo_build.dart';","part 'deck_build.dart';\npart 'halo_build.dart';"),
("const deckShellColour = 0xFF8C8A86, deckRailColour = 0xFFC8D0DA;","const deckShellColour = 0xFF8C8A86, deckRailColour = 0xFFC8D0DA;\n\n/// A deck's dressed stone (its column, arch and rail styles) unless it\n/// has a colour of its own.\nconst deckTrimColour = 0xFFE4D6BE;"),
("""  for (final (cx, cz) in deckColumnCells(d, k)) {
    final (mx, mz) = d.cellCentre(cx, cz);
    kit.box(pc,""","""  final trim = _Trim();
  final dressed = k.columns != null || k.arches != null;
  if (dressed) {
    _deckColumns(
      trim,
      d,
      k,
      (side, a) => beyond(side, a) && !stairSpan[side]!.contains(a),
    );
  }
  for (final (cx, cz)
      in dressed ? const <(int, int)>[] : deckColumnCells(d, k)) {
    final (mx, mz) = d.cellCentre(cx, cz);
    kit.box(pc,"""),
("""  for (final side in RoomWall.values) {
    final l = k.edgeLine(side) * c;
    for (final (a, b) in spans(
      side,
      (a) => beyond(side, a) && !stairSpan[side]!.contains(a),
    )) {
      final ua = a * c - (side.alongX ? hw : hd);
      final ub = b * c - (side.alongX ? hw : hd);
      // (Rough rock:""","""  if (k.rail == 'banister' || k.rail == 'iron') {
    // (Not where another deck goes on at the same height.)
    bool goesOn(RoomWall side, int a) {
      final l = k.edgeLine(side);
      final (x, z) = switch (side) {
        RoomWall.back => (a, l - 1),
        RoomWall.front => (a, l),
        RoomWall.left => (l - 1, a),
        RoomWall.right => (l, a),
      };
      return d.deckAt(x, z)?.height == h;
    }

    _deckRail(trim, d, k, [
      for (final side in RoomWall.values)
        for (final (a, b) in spans(
          side,
          (a) =>
              beyond(side, a) &&
              !stairSpan[side]!.contains(a) &&
              !goesOn(side, a),
        ))
          (side, a, b),
    ]);
  }
  for (final side in RoomWall.values) {
    if (k.rail != null) break;
    final l = k.edgeLine(side) * c;
    for (final (a, b) in spans(
      side,
      (a) => beyond(side, a) && !stairSpan[side]!.contains(a),
    )) {
      final ua = a * c - (side.alongX ? hw : hd);
      final ub = b * c - (side.alongX ? hw : hd);
      // (Rough rock:"""),
("""        mesh: _merge(kit.parts, all: kit.parts, cull: [...kit.parts, slabBox]),
      ),
""","""        mesh: _merge(kit.parts, all: kit.parts, cull: [...kit.parts, slabBox]),
      ),
    ...trim.parts('deck_${k.id}_trim'),
"""),
("""    'parapet': k.parapetHeight,
""","""    'parapet': k.parapetHeight,
    'columnStyle': ?k.columns,
    'arches': ?k.arches,
    'rail': ?k.rail,
"""),
])
edit('lib/src/window_build.dart',[
("take(low + s0, e.height + e.parapetHeight + s0, null);","// (Through a banister or a rail it goes on.)\n          final wall = e.rail == null ? e.parapetHeight : 0.0;\n          take(low + s0, e.height + wall + s0, null);"),
])
edit('../../apps/character_creator/lib/src/rooms/room_tabs.dart',[
("""      if (k.stairs.length < RoomDeck.maxStairs) ...[
""","""      if (!k.solid) ...[
        _deckStyle(
          'Columns',
          'deckColumns:${k.id}',
          'Slim posts',
          RoomDeck.columnStyles,
          k.columns,
          (v) => change(k.copyWith(columns: () => v)),
        ),
        _deckStyle(
          'Arches',
          'deckArches:${k.id}',
          'None',
          RoomDeck.archStyles,
          k.arches,
          (v) => change(k.copyWith(arches: () => v)),
        ),
      ],
      _deckStyle(
        'Edge',
        'deckRail:${k.id}',
        k.solid ? 'Lip' : 'Solid parapet',
        RoomDeck.railStyles,
        k.rail,
        (v) => change(k.copyWith(rail: () => v)),
      ),
      if (k.columns != null ||
          k.arches != null ||
          (k.rail != null && k.rail != 'open'))
        ColourRow(
          'Stone colour',
          id: 'deckTrim:${k.id}',
          value: k.trim,
          palette: deckTrimColours,
          onPick: (v) => change(k.copyWith(trim: () => v)),
          allowNone: true,
          noneLabel: 'Its own',
          help: 'The columns, the arches and the rail',
        ),
      if (k.stairs.length < RoomDeck.maxStairs) ...[
"""),
("""/// A roll-up shutter's height: down, half up or up.
ChoiceRow""","""/// A deck's style row: [none], or one of [styles].
ChoiceRow _deckStyle(
  String label,
  String id,
  String none,
  List<(String, String)> styles,
  String? now,
  ValueChanged<String?> pick,
) => ChoiceRow(label, [
  Choice(none, selected: now == null, pick: () => pick(null)),
  for (final (style, name) in styles)
    Choice(name, selected: now == style, pick: () => pick(style)),
], id: id);

/// The colours a deck's columns, arches and rail are offered in.
const deckTrimColours = <(String, int)>[
  ('Pale stone', 0xFFF0E8D8),
  ('Slate', 0xFF7A8494),
  ('Coal', 0xFF4A4454),
  ('Rose', 0xFFE8A0B0),
  ('Terracotta', 0xFFD8784C),
  ('Brass', 0xFFE0B040),
  ('Moss', 0xFF7C9C5C),
  ('Teal', 0xFF3CA8A0),
  ('Cobalt', 0xFF3C64D0),
  ('Violet', 0xFF8C5CD8),
  ('Hot pink', 0xFFF04C98),
];

/// A roll-up shutter's height: down, half up or up.
ChoiceRow"""),
("      if (k.solid) ...[\n        ChoiceRow('Ledge sides', [","      if (k.solid) ...[\n        ChoiceRow('Ledge sides', ["),
("""        NumberRow(
          'Lip',""","""        if (k.rail == null)
          NumberRow(
          'Lip',"""),
])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
