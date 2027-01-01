exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
edit('lib/src/design.dart',[
("""    this.vaulted = false,
    this.snow = 0,""","""    this.vaulted = false,
    this.trim = WallTrim.none,
    this.snow = 0,"""),
("""  final bool vaulted;

  /// Snow lying""","""  final bool vaulted;

  /// Its walls' second finish and mouldings ([WallTrim]). Indoor rooms
  /// only.
  final WallTrim trim;

  /// Snow lying"""),
("""    bool? vaulted,
""","""    bool? vaulted,
    WallTrim? trim,
"""),
("""      vaulted: vaulted ?? this.vaulted,
""","""      vaulted: vaulted ?? this.vaulted,
      trim: trim ?? this.trim,
"""),
("""    if (vaulted && !outdoor) 'vaulted': true,
""","""    if (vaulted && !outdoor) 'vaulted': true,
    if (!trim.plain && !outdoor) 'wallTrim': trim.toJson(),
"""),
("""      vaulted: !outdoor && j['vaulted'] == true,
""","""      vaulted: !outdoor && j['vaulted'] == true,
      trim: outdoor ? WallTrim.none : WallTrim.fromJson(j['wallTrim']),
"""),
("""      other.vaulted == vaulted &&
""","""      other.vaulted == vaulted &&
      other.trim == trim &&
"""),
("""      vaulted,
      snow,
      wet,""","""      vaulted,
      trim,
      snow,
      wet,"""),
])
s=open('lib/src/design.dart').read()
import re
i=s.index('/// The runs of wall round [d]\'s floor') if "/// The runs of wall round [d]'s floor" in s else -1
assert i>0
key="/// The runs of wall round [d]'s floor"
edit('lib/src/design.dart',[(key,'''/// An indoor room's dressed walls: one side in a finish of its own, a
/// lower band in a second finish, a skirting and a cornice
/// (wall_trim_build.dart). [none]: the walls in one finish, as they are.
class WallTrim {
  const WallTrim({
    this.wall,
    this.wallFinish,
    this.band,
    this.bandHeight = 1.0,
    this.rail = true,
    this.skirting,
    this.cornice,
    this.colour,
  });
  static const none = WallTrim();

  /// The side whose walls are in [wallFinish] (every run of wall facing
  /// that way); null: none.
  final RoomWall? wall;
  final String? wallFinish;

  /// The lower band's finish (null: none), how high it reaches (metres),
  /// and whether a rail runs along its top.
  final String? band;
  final double bandHeight;
  final bool rail;

  /// The skirting's and the cornice's style ([skirtingStyles],
  /// [corniceStyles]; null: none), and the colour of both and the rail
  /// (null: [wallTrimColour]).
  final String? skirting, cornice;
  final int? colour;

  static const minBand = 0.4, maxBand = 2.0, bandStep = 0.1;
  static const skirtingStyles = [
    ('board', 'Plain board'),
    ('tall', 'Tall, stepped'),
    ('stone', 'Stone blocks'),
  ];
  static const corniceStyles = [
    ('cove', 'Curved'),
    ('stepped', 'Stepped'),
    ('blocks', 'Row of blocks'),
  ];

  /// Whether it changes nothing.
  bool get plain =>
      (wall == null || wallFinish == null) && band == null && !moulded;

  /// Whether it has a skirting, a rail or a cornice.
  bool get moulded =>
      skirting != null || cornice != null || (band != null && rail);

  /// The finishes it adds to the walls'.
  Set<String> get finishes => {if (wall != null) ?wallFinish, ?band};

  WallTrim copyWith({
    RoomWall? Function()? wall,
    String? Function()? wallFinish,
    String? Function()? band,
    double? bandHeight,
    bool? rail,
    String? Function()? skirting,
    String? Function()? cornice,
    int? Function()? colour,
  }) => WallTrim(
    wall: wall == null ? this.wall : wall(),
    wallFinish: wallFinish == null ? this.wallFinish : wallFinish(),
    band: band == null ? this.band : band(),
    bandHeight: bandHeight ?? this.bandHeight,
    rail: rail ?? this.rail,
    skirting: skirting == null ? this.skirting : skirting(),
    cornice: cornice == null ? this.cornice : cornice(),
    colour: colour == null ? this.colour : colour(),
  );

  Map<String, Object?> toJson() => {
    if (wall != null && wallFinish != null) ...{
      'wall': wall!.name,
      'wallFinish': wallFinish,
    },
    if (band != null) ...{
      'band': band,
      'bandHeight': bandHeight,
      if (!rail) 'rail': false,
    },
    'skirting': ?skirting,
    'cornice': ?cornice,
    if (colour != null) 'colour': colourHex(colour!),
  };

  static WallTrim fromJson(Object? j) {
    if (j is! Map) return none;
    String? one(List<(String, String)> styles, Object? id) =>
        styles.any((s) => s.$1 == id) ? id! as String : null;
    final wall = RoomWall.values.where((w) => w.name == j['wall']).firstOrNull;
    final own = j['wallFinish'], band = j['band'];
    final h = numOf(j['bandHeight'])?.toDouble() ?? 1.0;
    return WallTrim(
      wall: own is String ? wall : null,
      wallFinish: own is String && wall != null ? own : null,
      band: band is String ? band : null,
      bandHeight: (h.clamp(minBand, maxBand) * 10).round() / 10,
      rail: j['rail'] != false,
      skirting: one(skirtingStyles, j['skirting']),
      cornice: one(corniceStyles, j['cornice']),
      colour: colourFromHex(j['colour']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WallTrim &&
      other.wall == wall &&
      other.wallFinish == wallFinish &&
      other.band == band &&
      other.bandHeight == bandHeight &&
      other.rail == rail &&
      other.skirting == skirting &&
      other.cornice == cornice &&
      other.colour == colour;

  @override
  int get hashCode => Object.hash(
    wall,
    wallFinish,
    band,
    bandHeight,
    rail,
    skirting,
    cornice,
    colour,
  );
}

/// The skirting, rail and cornice unless they have a colour of their own.
const wallTrimColour = 0xFFF0E6D2;

'''+key)])
edit('lib/src/rules.dart',[("  if (out.outdoor && out.vaulted) out = out.copyWith(vaulted: false);\n","""  if (out.outdoor && out.vaulted) out = out.copyWith(vaulted: false);
  if (out.outdoor && !out.trim.plain) out = out.copyWith(trim: WallTrim.none);
""")])
edit('lib/src/deck_build.dart',[("""  /// Its parts, named [name].
  List<RoomPart> parts(String name) {""","""  /// Its parts, named [name] ([shape]: how each mesh is bent to where it
  /// is).
  List<RoomPart> parts(String name, [Mesh Function(Mesh)? shape]) {"""),
("kit.mesh(b.build(), colour, tex: tex, map: const TexMap(1, 1));","""final m = b.build();
      kit.mesh(
        shape == null ? m : shape(m),
        colour,
        tex: tex,
        map: const TexMap(1, 1),
      );""")])
edit('lib/src/build.dart',[
("part 'window_build.dart';","part 'wall_trim_build.dart';\npart 'window_build.dart';"),
("_wall(d, run, walls);","_wall(d, run, wallFinishOf(d, run.side));"),
("""            roomFinish(f, FinishUse.walls).pixels(),
          ),
""","""            roomFinish(f, FinishUse.walls).pixels(),
          ),
      // (The walls' second finishes: [WallTrim].)
      if (!d.outdoor)
        for (final f in d.trim.finishes)
          ledgeMaterial(f): (
            roomFinish(f, FinishUse.walls),
            roomFinish(f, FinishUse.walls).pixels(),
          ),
"""),
("""      RoomPart(
        '${name}_inside',
        mesh: onGround(inner.build()),
        material: 'walls',
      ),
""","""      ..._wallInsides(d, wall, '${name}_inside', inner.build(), onGround),
"""),
("""        material: 'shell',
      ),
      ...doors,
    ],""","""        material: 'shell',
      ),
      ..._wallMouldings(d, run, f, onGround),
      ...doors,
    ],"""),
("""      RoomPart(
        '${stubName}_inside',
        mesh: onGround(stubB.build()),
        material: 'walls',
      ),
""","""      ..._wallInsides(d, wall, '${stubName}_inside', stubB.build(), onGround),
"""),
])
edit('lib/src/glb_export.dart',[("""            'ceiling': d.ceiling,
""","""            'ceiling': d.ceiling,
            // (The wall that differs, the lower band and the mouldings.)
            if (!d.trim.plain) 'wallTrim': d.trim.toJson(),
""")])
edit('lib/src/window_build.dart',[
("final wallTint = tint(roomFinish(d.walls, FinishUse.walls).colour, 0.8);","int wallTint(RoomWall side) => tint(wallFinishOf(d, side).colour, 0.8);")])
edit('../../apps/character_creator/lib/src/rooms/room_tabs.dart',[
("    // (Wall styles for any room: a cave's rock, a ruin's broken tops.)\n","    if (!d.outdoor) ..._wallTrimRows(ctx),\n    // (Wall styles for any room: a cave's rock, a ruin's broken tops.)\n"),
("/// A deck's style row: [none], or one of [styles].\nChoiceRow _deckStyle(",'''/// The walls' second finish and mouldings ([WallTrim]).
List<PageRow> _wallTrimRows(RoomCtx ctx) {
  final d = ctx.d, t = d.trim;
  void set(WallTrim n) => ctx.set(d.copyWith(trim: n));
  final other = finishesFor(
    FinishUse.walls,
  ).firstWhere((f) => f.id != d.walls).id;
  // (Boards and tiles of the floors' make good panels too.)
  final bands = {
    ...finishesFor(FinishUse.walls),
    ...finishesFor(FinishUse.floor),
  };
  return [
    HeadingRow('Wall details'),
    ChoiceRow('One wall different', [
      Choice(
        'None',
        selected: t.wall == null,
        pick: () => set(t.copyWith(wall: () => null, wallFinish: () => null)),
      ),
      for (final w in RoomWall.values)
        Choice(
          w.label,
          selected: t.wall == w,
          pick: () => set(
            t.copyWith(
              wall: () => w,
              wallFinish: () => t.wallFinish ?? other,
            ),
          ),
        ),
    ], id: 'ownWall'),
    if (t.wall != null)
      _finishRow(
        ctx,
        'That wall',
        FinishUse.walls,
        t.wallFinish ?? d.walls,
        (id) => d.copyWith(trim: t.copyWith(wallFinish: () => id)),
      ),
    ChoiceRow('Lower band', [
      Choice(
        'None',
        selected: t.band == null,
        pick: () => set(t.copyWith(band: () => null)),
      ),
      for (final f in bands)
        Choice(
          f.label,
          selected: f.id == t.band,
          swatch: f.colour,
          pick: () => set(t.copyWith(band: () => f.id)),
          picture: () => FinishPicture(f),
        ),
    ], id: 'band'),
    if (t.band != null) ...[
      NumberRow(
        'Band height',
        id: 'bandHeight',
        value: t.bandHeight,
        min: WallTrim.minBand,
        max: WallTrim.maxBand,
        steps: ((WallTrim.maxBand - WallTrim.minBand) / WallTrim.bandStep)
            .round(),
        format: _metres,
        onChanged: (v) =>
            set(t.copyWith(bandHeight: (v * 10).round() / 10)),
      ),
      SwitchRow(
        'Rail along the band',
        id: 'bandRail',
        value: t.rail,
        onChanged: (v) => set(t.copyWith(rail: v)),
      ),
    ],
    _deckStyle(
      'Skirting',
      'skirting',
      'None',
      WallTrim.skirtingStyles,
      t.skirting,
      (v) => set(t.copyWith(skirting: () => v)),
    ),
    if (!d.crumbled)
      _deckStyle(
        'Cornice',
        'cornice',
        'None',
        WallTrim.corniceStyles,
        t.cornice,
        (v) => set(t.copyWith(cornice: () => v)),
      ),
    if (t.moulded)
      ColourRow(
        'Moulding colour',
        id: 'mouldColour',
        value: t.colour,
        palette: deckTrimColours,
        onPick: (v) => set(t.copyWith(colour: () => v)),
        allowNone: true,
        noneLabel: 'Cream',
        help: 'The skirting, the rail and the cornice',
      ),
  ];
}

/// A row of styles: [none], or one of [styles].
ChoiceRow _deckStyle('''),
("/// The colours a deck's columns, arches and rail are offered in.","/// The colours a deck's columns, arches and rail, and the walls'\n/// mouldings, are offered in."),
])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
