// The Room Creator's Buildings page (outdoor areas): adding a building
// from a starting type, choosing which one to change, then its place,
// size, form, floors, parts, finishes, colours, style and extras, the
// room each door leads to, its wings, and removing it.
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import '../rows.dart';
import 'room_controller.dart';
import 'room_tabs.dart';

/// Metres, short ('3m', '2.5m').
String _m(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? '${r.round()}m' : '${r}m';
}

/// The colours a building's parts can take: every colourway's.
final List<(String, int)> _palette = () {
  final seen = <int>{};
  return [
    for (final w in buildingColourways)
      for (final c in [w.wall, w.trim, w.accent, w.roof])
        if (seen.add(c)) ('', c),
  ];
}();

/// A choice from an enum's values.
ChoiceRow _pick<T extends Enum>(
  String label,
  String id,
  List<T> values,
  T now,
  String Function(T) name,
  void Function(T) set,
) => ChoiceRow(label, [
  for (final v in values)
    Choice(name(v), selected: v == now, pick: () => set(v)),
], id: id);

/// A ready sign as its board has it, five cells long.
class ShopSignPicture extends StatelessWidget {
  const ShopSignPicture(this.sign, {super.key});
  final ShopSign sign;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: signCells * signCellW / signCellH,
      child: CustomPaint(painter: _SignPainter(sign)),
    ),
  );
}

class _SignPainter extends CustomPainter {
  const _SignPainter(this.sign);
  final ShopSign sign;

  @override
  void paint(Canvas canvas, Size size) {
    final img = roomTextureImage(shopSignsTexture);
    if (img == null) return;
    final wide = signCells * signCellW / signCellH;
    for (final r in shopSignRun(sign, wide, 1)) {
      canvas.drawImageRect(
        img,
        Rect.fromLTRB(
          r.u0 * img.width,
          r.v0 * img.height,
          r.u1 * img.width,
          r.v1 * img.height,
        ),
        Rect.fromLTRB(r.x0 * size.width, 0, r.x1 * size.width, size.height),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  }

  @override
  bool shouldRepaint(_SignPainter old) => old.sign != sign;
}

/// The building being changed (the one picked, else the first).
AreaBuilding? pickedBuilding(RoomCtx ctx) {
  final all = ctx.d.buildings;
  if (all.isEmpty) return null;
  return all.where((b) => b.id == ctx.controller.building).firstOrNull ??
      all.first;
}

/// The page's rows.
List<PageRow> buildingRows(RoomCtx ctx) {
  final d = ctx.d;
  // (Nothing standing is lost on the way: a tree in front of a door.)
  bool keep(RoomDesign next) => ctx.controller.setKeeping(
    next,
    'Something stands where the building or its doorway would be',
  );
  if (!d.outdoor) {
    return [
      HeadingRow('Buildings'),
      NoteRow(
        'Buildings stand in outdoor areas. Make the space outdoors (Room) '
        'or make a terrain (Terrain) first.',
      ),
    ];
  }
  final c = ctx.controller;
  final rows = <PageRow>[HeadingRow('Buildings')];
  if (d.buildings.length < maxBuildings) {
    rows.add(
      ChoiceRow(
        'Add a building',
        [
          for (final t in BuildingType.values)
            Choice(
              t.label,
              selected: false,
              pick: () {
                final id = d.freeId('building');
                var b = t.make(id, 0, 0);
                final (cx, cz) = b.cells;
                b = b.copyWith(
                  x: ((d.width - cx) ~/ 2).clamp(0, d.width),
                  z: ((d.depth - cz) ~/ 2).clamp(0, d.depth),
                );
                if (keep(d.copyWith(buildings: [...d.buildings, b]))) {
                  c.pickBuilding(id);
                }
              },
            ),
        ],
        id: 'addBuilding',
        kind: ChoiceKind.add,
        gridTitle: 'ADD A BUILDING',
      ),
    );
  }
  final b = pickedBuilding(ctx);
  if (b == null) {
    rows.add(
      NoteRow(
        'A building from a starting type: a house, shops, a stall, a '
        'garage, flats, towers, an inn, an adobe house, a walled fort, a '
        'dome house... then change anything about it.',
      ),
    );
    return rows;
  }
  void setB(AreaBuilding n) => keep(
    d.copyWith(buildings: [for (final x in d.buildings) x.id == b.id ? n : x]),
  );
  final (cx, cz) = b.cells;
  rows.addAll([
    if (d.buildings.length > 1)
      ChoiceRow('Building', [
        for (final (i, x) in d.buildings.indexed)
          Choice(
            '${i + 1} · ${x.form.label}, ${x.floors} '
            '${x.floors == 1 ? 'floor' : 'floors'}',
            selected: x.id == b.id,
            pick: () => c.pickBuilding(x.id),
          ),
      ], id: 'building'),
    HeadingRow(
      '${b.form.label} · ${b.floors} ${b.floors == 1 ? 'floor' : 'floors'}'
      ' · ${_m(b.width * RoomDesign.cell)} × ${_m(b.depth * RoomDesign.cell)}',
    ),
    _styleRow(b, setB),
    _colourRow(b, setB),
    NumberRow(
      'Across',
      id: 'buildingX',
      value: b.x.toDouble(),
      min: 0,
      max: (d.width - cx).toDouble().clamp(0, d.width.toDouble()),
      steps: (d.width - cx).clamp(1, d.width),
      format: (v) => _m(v * RoomDesign.cell),
      onChanged: (v) => setB(b.copyWith(x: v.round())),
    ),
    NumberRow(
      'Back to front',
      id: 'buildingZ',
      value: b.z.toDouble(),
      min: 0,
      max: (d.depth - cz).toDouble().clamp(0, d.depth.toDouble()),
      steps: (d.depth - cz).clamp(1, d.depth),
      format: (v) => _m(v * RoomDesign.cell),
      onChanged: (v) => setB(b.copyWith(z: v.round())),
    ),
    ..._sizeRows('building', b, setB),
    _pick(
      'Faces',
      'buildingFacing',
      BuildingFacing.values,
      b.facing,
      (v) => v.label,
      (v) => setB(b.copyWith(facing: v)),
    ),
    ..._partRows('building', b, setB),
    ..._windowRows('building', b, setB, c),
    if (b.form.fronted)
      NumberRow(
        'Terraced houses',
        id: 'buildingUnits',
        value: b.units.toDouble(),
        min: 1,
        max: maxUnits.toDouble(),
        steps: maxUnits - 1,
        format: (v) => v.round() == 1 ? 'off' : '${v.round()}',
        onChanged: (v) => v.round() * AreaBuilding.minSize > b.width
            ? c.refuse('Not wide enough for ${v.round()} houses')
            : setB(b.copyWith(units: v.round())),
      ),
    NumberRow(
      'Pavement round its lot',
      id: 'buildingPaving',
      value: b.paving,
      min: 0,
      max: AreaBuilding.maxPaving,
      steps: (AreaBuilding.maxPaving * 2).round(),
      format: (v) => v == 0 ? 'none' : _m(v),
      onChanged: (v) => setB(b.copyWith(paving: v)),
    ),
    if (b.paving > 0)
      SwitchRow(
        'Only across its front',
        id: 'buildingPavingFront',
        value: b.pavingFront,
        onChanged: (v) => setB(b.copyWith(pavingFront: v)),
      ),
    if (b.paving > 0 && d.streets.isEmpty)
      NoteRow('Its pavement is laid with the streets: add a street.'),
    ...fenceRows(ctx, building: b.id),
    _pick(
      'Walls that break',
      'buildingBreakWalls',
      BreakWalls.values,
      b.breakWalls,
      (v) => v.label,
      (v) => setB(b.copyWith(breakWalls: v)),
    ),
    if (b.breakWalls != BreakWalls.none && !b.form.fronted)
      NoteRow(
        'A ${b.form.label.toLowerCase()}\'s walls are curved or solid: '
        'none of them break (marked in the export).',
      ),
    SwitchRow(
      'Windows lit (night)',
      id: 'buildingLit',
      value: b.lit,
      onChanged: (v) => setB(b.copyWith(lit: v)),
    ),
  ]);
  for (final (prefix, side) in missingDoors(b)) {
    rows.add(
      NoteRow(
        '${prefix.isEmpty ? 'No' : 'Wing ${prefix.substring(1, prefix.length - 1)}: no'} '
        'wall for a ${side.name} door: a wing or stairs are there, or it '
        'is too short or low (marked in the export).',
      ),
    );
  }
  // Where each door leads.
  final keys = buildingDoorKeys(b);
  if (keys.isNotEmpty) {
    rows.add(HeadingRow('Doors'));
    for (final k in keys) {
      final now = b.rooms[k];
      void link(String? room) => setB(
        b.copyWith(
          rooms: {
            for (final e in b.rooms.entries)
              if (e.key != k) e.key: e.value,
            k: ?room,
          },
        ),
      );
      rows.add(
        ChoiceRow('${_doorName(k)} leads to', [
          Choice('No room', selected: now == null, pick: () => link(null)),
          for (final r in {...ctx.rooms, ?now})
            Choice(r, selected: r == now, pick: () => link(r)),
        ], id: 'buildingRoom:$k'),
      );
    }
    rows.add(
      NoteRow(
        'A door leads to a saved room: a game loads that room when '
        'someone goes in (the .glb marks each door).',
      ),
    );
  }
  // Its wings.
  rows.add(HeadingRow('Wings'));
  for (final (i, w) in b.wings.indexed) {
    void setW(BuildingWing n) => setB(
      b.copyWith(wings: [for (final (j, x) in b.wings.indexed) j == i ? n : x]),
    );
    final p = w.part;
    void setP(AreaBuilding n) => setW(w.copyWith(part: n));
    final id = 'wing$i';
    rows.addAll([
      HeadingRow('Wing ${i + 1} · ${w.side.label} · ${p.form.label}'),
      _pick(
        'Joins',
        '$id:side',
        WingSide.values,
        w.side,
        (v) => v.label,
        (v) => setW(w.copyWith(side: v)),
      ),
      NumberRow(
        w.side == WingSide.left || w.side == WingSide.right
            ? 'Back from the front'
            : 'Along to the right',
        id: '$id:along',
        value: w.along.toDouble(),
        min: -40,
        max: 40,
        steps: 80,
        format: (v) => _m(v * RoomDesign.cell),
        onChanged: (v) => setW(w.copyWith(along: v.round())),
      ),
      if (w.side == WingSide.top)
        NumberRow(
          'Back from the middle',
          id: '$id:back',
          value: w.back.toDouble(),
          min: -40,
          max: 40,
          steps: 80,
          format: (v) => _m(v * RoomDesign.cell),
          onChanged: (v) => setW(w.copyWith(back: v.round())),
        ),
      ..._sizeRows(id, p, setP),
      ..._partRows(id, p, setP),
      ..._windowRows(id, p, setP, ctx.controller),
      ActionRow(
        'Remove wing ${i + 1}',
        id: '$id:remove',
        icon: Icons.remove_circle_outline,
        run: (_) => setB(
          b.copyWith(
            wings: [
              for (final (j, x) in b.wings.indexed)
                if (j != i) x,
            ],
          ),
        ),
      ),
    ]);
  }
  if (b.wings.length < maxWings) {
    rows.add(
      ActionRow(
        'Add a wing',
        id: 'addWing',
        icon: Icons.add_business_outlined,
        run: (_) => setB(
          b.copyWith(
            wings: [
              ...b.wings,
              BuildingWing(
                side: WingSide.right,
                part: AreaBuilding(
                  id: '',
                  x: 0,
                  z: 0,
                  width: 10,
                  depth: (b.depth * 0.6).round().clamp(
                    AreaBuilding.minSize,
                    AreaBuilding.maxSize,
                  ),
                  floors: (b.floors - 1).clamp(1, AreaBuilding.maxFloors),
                  storey: b.storey,
                  ground: GroundFloor.plain,
                  upper: b.upper,
                  roof: b.roof,
                  wall: b.wall,
                  wallColour: b.wallColour,
                  trim: b.trim,
                  accent: b.accent,
                  roofColour: b.roofColour,
                  roofFinish: b.roofFinish,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  rows.add(
    NoteRow(
      'A wing is a piece of its own joined at a side, the back or on the '
      'roof: a tower beside a wing, a dome on a box.',
    ),
  );
  rows.add(
    ActionRow(
      'Remove building',
      id: 'removeBuilding',
      icon: Icons.delete_outline,
      run: (_) => ctx.set(
        d.copyWith(
          buildings: [
            for (final x in d.buildings)
              if (x.id != b.id) x,
          ],
        ),
      ),
    ),
  );
  return rows;
}

/// The Style row: the style [b] and its wings are in, "Mixed" when its
/// pieces are in different styles, "Custom" when any is changed by hand.
ChoiceRow _styleRow(AreaBuilding b, void Function(AreaBuilding) set) {
  BuildingStyle? of(AreaBuilding part) {
    final p = part.copyWith(wings: const []);
    for (final s in BuildingStyle.values) {
      if (s.on(p) == p) return s;
    }
    return null;
  }

  final styles = [of(b), for (final w in b.wings) of(w.part)];
  final now = styles.every((s) => s != null && s == styles.first)
      ? styles.first
      : null;
  final other = now != null
      ? null
      : styles.every((s) => s != null)
      ? 'Mixed'
      : 'Custom';
  return ChoiceRow(
    'Style',
    [
      if (other != null) Choice(other, selected: true, pick: () {}),
      for (final s in BuildingStyle.values)
        Choice(s.label, selected: s == now, pick: () => set(s.on(b))),
    ],
    id: 'buildingStyle',
    grid: false,
  );
}

/// The Colours row: the colourway [b] (and its wings) is in, or
/// "Custom" when its colours were chosen by hand.
ChoiceRow _colourRow(AreaBuilding b, void Function(AreaBuilding) set) {
  bool isIn(BuildingColourway w, AreaBuilding p) =>
      p.colour == w.wall &&
      p.trim == w.trim &&
      p.accent == w.accent &&
      p.roofColour == w.roof;
  AreaBuilding on(BuildingColourway w) => w
      .on(b)
      .copyWith(
        wings: [for (final g in b.wings) g.copyWith(part: w.on(g.part))],
      );
  final now = buildingColourways
      .where((w) => isIn(w, b) && b.wings.every((g) => isIn(w, g.part)))
      .firstOrNull;
  return ChoiceRow('Colours', [
    if (now == null)
      Choice('Custom', selected: true, swatch: b.colour, pick: () {}),
    for (final w in buildingColourways)
      Choice(
        w.label,
        selected: w == now,
        swatch: w.wall,
        pick: () => set(on(w)),
      ),
  ], id: 'buildingColours');
}

/// A door's key in words: 'door' → 'Door', 'w1_door' → 'Wing 1 door',
/// 'u2_door' → 'House 2 door', 'flat_201' → 'Flat 201'.
String _doorName(String key) {
  final m = RegExp(r'^([wu])(\d+)_(.*)$').firstMatch(key);
  if (m != null) {
    final who = m[1] == 'w' ? 'Wing' : 'House';
    return '$who ${m[2]} ${_doorName(m[3]!).toLowerCase()}';
  }
  if (key.startsWith('flat_')) return 'Flat ${key.substring(5)}';
  final name = key.replaceAll('_', ' ');
  return name[0].toUpperCase() + name.substring(1);
}

/// Width, depth, floors and their height.
List<PageRow> _sizeRows(
  String id,
  AreaBuilding b,
  void Function(AreaBuilding) set,
) => [
  NumberRow(
    'Width',
    id: '$id:width',
    value: b.width.toDouble(),
    min: AreaBuilding.minSize.toDouble(),
    max: AreaBuilding.maxSize.toDouble(),
    steps: AreaBuilding.maxSize - AreaBuilding.minSize,
    format: (v) => _m(v * RoomDesign.cell),
    onChanged: (v) => set(b.copyWith(width: v.round())),
  ),
  NumberRow(
    'Depth',
    id: '$id:depth',
    value: b.depth.toDouble(),
    min: AreaBuilding.minSize.toDouble(),
    max: AreaBuilding.maxSize.toDouble(),
    steps: AreaBuilding.maxSize - AreaBuilding.minSize,
    format: (v) => _m(v * RoomDesign.cell),
    onChanged: (v) => set(b.copyWith(depth: v.round())),
  ),
  NumberRow(
    'Floors',
    id: '$id:floors',
    value: b.floors.toDouble(),
    min: 1,
    max: AreaBuilding.maxFloors.toDouble(),
    steps: AreaBuilding.maxFloors - 1,
    format: (v) => '${v.round()}',
    onChanged: (v) => set(b.copyWith(floors: v.round())),
  ),
  NumberRow(
    'Floor height',
    id: '$id:storey',
    value: b.storey,
    min: AreaBuilding.minStorey,
    max: AreaBuilding.maxStorey,
    steps: ((AreaBuilding.maxStorey - AreaBuilding.minStorey) * 10).round(),
    format: _m,
    onChanged: (v) => set(b.copyWith(storey: (v * 10).round() / 10)),
  ),
];

/// Form, floors' parts, roof, finishes, colours and extras (a
/// building's or a wing's).
List<PageRow> _partRows(
  String id,
  AreaBuilding b,
  void Function(AreaBuilding) set,
) {
  final fronted = b.form.fronted;
  final walled = b.form == BuildingForm.walled;
  SwitchRow flag(
    String label,
    String key,
    bool v,
    AreaBuilding Function(bool) to,
  ) => SwitchRow(label, id: '$id:$key', value: v, onChanged: (v) => set(to(v)));
  ColourRow colour(
    String label,
    String key,
    int? v,
    AreaBuilding Function(int?) to, {
    bool none = false,
  }) => ColourRow(
    label,
    id: '$id:$key',
    value: v,
    palette: _palette,
    allowNone: none,
    noneLabel: 'Its own',
    noneShows: none ? b.wall.colour : null,
    onPick: (c) => set(to(c)),
  );
  return [
    _pick(
      'Form',
      '$id:form',
      BuildingForm.values,
      b.form,
      (v) => v.label,
      (v) => set(b.copyWith(form: v)),
    ),
    if (!walled)
      _pick(
        'Ground floor',
        '$id:ground',
        GroundFloor.values,
        b.ground,
        (v) => v.label,
        (v) => set(b.copyWith(ground: v)),
      ),
    if (!walled && b.floors > 1)
      _pick(
        'Upper floors',
        '$id:upper',
        UpperFloors.values,
        b.upper,
        (v) => v.label,
        (v) => set(b.copyWith(upper: v)),
      ),
    if (fronted)
      _pick(
        'Roof',
        '$id:roof',
        BuildingRoof.values,
        b.roof,
        (v) => v.label,
        (v) => set(b.copyWith(roof: v)),
      ),
    if (!walled)
      _pick(
        'Roof finish',
        '$id:roofFinish',
        RoofFinish.values,
        b.roofFinish,
        (v) => v.label,
        (v) => set(b.copyWith(roofFinish: v)),
      ),
    _pick(
      'Walls',
      '$id:wall',
      WallFinish.values,
      b.wall,
      (v) => v.label,
      (v) => set(b.copyWith(wall: v)),
    ),
    colour(
      'Wall colour',
      'wallColour',
      b.wallColour,
      (c) => b.copyWith(wallColour: () => c),
      none: true,
    ),
    colour('Trim', 'trim', b.trim, (c) => b.copyWith(trim: c ?? b.trim)),
    colour(
      'Doors and frames',
      'accent',
      b.accent,
      (c) => b.copyWith(accent: c ?? b.accent),
    ),
    colour(
      'Roof colour',
      'roofColour',
      b.roofColour,
      (c) => b.copyWith(roofColour: c ?? b.roofColour),
    ),
    _pick(
      walled
          ? 'Gate'
          : fronted && b.ground == GroundFloor.entrance
          ? 'Front doors'
          : 'Shutter',
      '$id:shutter',
      ShutterState.values,
      b.shutter,
      (v) => v.label,
      (v) => set(b.copyWith(shutter: v)),
    ),
    if (fronted &&
        (b.ground == GroundFloor.entrance || BuildingPlan(b).clockTower))
      NumberRow(
        'Doors along the front',
        id: '$id:doorsAlong',
        value: b.doorsAlong.toDouble().clamp(-b.width / 2, b.width / 2),
        min: -b.width / 2,
        max: b.width / 2,
        steps: b.width,
        format: (v) => v == 0
            ? 'Middle'
            : '${_m(v.abs() * RoomDesign.cell)} ${v < 0 ? 'left' : 'right'}',
        onChanged: (v) => set(b.copyWith(doorsAlong: v.round())),
      ),
    if (walled)
      flag(
        'Corner towers',
        'corners',
        b.corners,
        (v) => b.copyWith(corners: v),
      ),
    for (final (side, label, to) in [
      (DoorSide.back, 'Back', (bool v) => b.copyWith(backDoor: v)),
      (DoorSide.left, 'Left side', (bool v) => b.copyWith(leftDoor: v)),
      (DoorSide.right, 'Right side', (bool v) => b.copyWith(rightDoor: v)),
    ])
      flag(
        '$label ${walled ? 'gate' : 'door'}',
        '${side.name}Door',
        b.doorOn(side),
        to,
      ),
    flag('Sign board', 'sign', b.sign, (v) => b.copyWith(sign: v)),
    if (b.hasSignBoard)
      ChoiceRow(
        'Sign picture',
        [
          Choice(
            'Blank',
            selected: b.signPicture == null,
            pick: () => set(b.copyWith(signPicture: () => null)),
          ),
          for (final s in shopSigns)
            Choice(
              s.label,
              selected: b.signPicture == s.id,
              picture: () => ShopSignPicture(s),
              pick: () => set(b.copyWith(signPicture: () => s.id)),
            ),
        ],
        id: '$id:signPicture',
        grid: true,
        gridTitle: 'SIGN PICTURES',
      ),
    flag(
      'Rooftop clutter',
      'clutter',
      b.clutter,
      (v) => b.copyWith(clutter: v),
    ),
    if (fronted) ...[
      flag('Awning', 'awning', b.awning, (v) => b.copyWith(awning: v)),
      flag('Arched doors', 'arches', b.arches, (v) => b.copyWith(arches: v)),
      flag('Deck along the front', 'deck', b.deck, (v) => b.copyWith(deck: v)),
      flag('Beam ends', 'beams', b.beams, (v) => b.copyWith(beams: v)),
      flag(
        'Timber framing',
        'timbered',
        b.timbered,
        (v) => b.copyWith(timbered: v),
      ),
      flag(
        'Air-conditioning units',
        'acUnits',
        b.acUnits,
        (v) => b.copyWith(acUnits: v),
      ),
      flag(
        'Fire escape',
        'fireEscape',
        b.fireEscape,
        (v) => b.copyWith(fireEscape: v),
      ),
      flag('Big screen', 'screen', b.screen, (v) => b.copyWith(screen: v)),
      flag(
        'Side stairs to the walkways',
        'stairs',
        b.stairs,
        (v) => b.copyWith(stairs: v),
      ),
      flag(
        'Stairs up to the roof',
        'roofStairs',
        b.roofStairs,
        (v) => b.copyWith(roofStairs: v),
      ),
      flag(
        'Lit band round the roof',
        'crown',
        b.crown,
        (v) => b.copyWith(crown: v),
      ),
      if (b.form == BuildingForm.box) ...[
        // (Only where one can stand: a small building has no room for it.)
        if (BuildingPlan(b.copyWith(clockTower: true)).clockTower)
          flag(
            'Clock tower',
            'clockTower',
            b.clockTower,
            (v) => b.copyWith(clockTower: v),
          ),
        flag(
          'Fence round the roof',
          'roofFence',
          b.roofFence,
          (v) => b.copyWith(roofFence: v),
        ),
      ],
    ],
  ];
}

/// A window's name: its number, side and floor ('3 · front, floor 1').
String _paneName(BuildingPane p, AreaBuilding b) {
  final side = p.out.z.abs() >= p.out.x.abs()
      ? (p.out.z >= 0 ? 'front' : 'back')
      : (p.out.x >= 0 ? 'right' : 'left');
  final floor = (p.at.y / b.storey).floor().clamp(0, b.floors - 1);
  return '${p.n + 1} · $side, ${floor == 0 ? 'ground floor' : 'floor $floor'}';
}

/// How a building's (or a wing's) windows look, then one window's own
/// choices.
List<PageRow> _windowRows(
  String id,
  AreaBuilding b,
  void Function(AreaBuilding) set,
  RoomController c,
) {
  if (b.form == BuildingForm.walled) return const [];
  final ws = b.windows;
  void put(BuildingWindows w) => set(b.copyWith(windows: w));
  final panes = ws.isPlain ? const <BuildingPane>[] : buildingPanes(b);
  final now = panes.isEmpty ? null : panes[c.window.clamp(0, panes.length - 1)];
  final pick = now == null
      ? const WindowPick()
      : ws.picks[now.n] ?? const WindowPick();
  void own(WindowPick p) => put(ws.withPick(now!.n, p));
  return [
    HeadingRow('Windows'),
    for (final k in WindowLook.values)
      SwitchRow(
        k.label,
        id: '$id:look:${k.name}',
        value: ws.looks.contains(k),
        onChanged: (v) => put(
          ws.copyWith(
            looks: [
              for (final x in WindowLook.values)
                if (x == k ? v : ws.looks.contains(x)) x,
            ],
          ),
        ),
      ),
    if (ws.isPlain)
      NoteRow(
        'None on: lit windows show the older painted rooms. With more than '
        'one on, the windows are shared among them.',
      )
    else ...[
      ColourRow(
        'Curtains and blinds',
        id: '$id:cloth',
        value: ws.cloth,
        palette: _palette,
        onPick: (v) => put(ws.copyWith(cloth: v ?? ws.cloth)),
      ),
      NumberRow(
        'Lit at night',
        id: '$id:share',
        value: ws.share,
        min: 0,
        max: 1,
        steps: 20,
        format: (v) => '${(v * 100).round()}%',
        onChanged: (v) => put(ws.copyWith(share: (v * 20).round() / 20)),
      ),
    ],
    if (now != null) ...[
      ChoiceRow('One window', [
        for (final p in panes)
          Choice(
            _paneName(p, b),
            selected: p.n == now.n,
            pick: () => c.pickWindow(p.n),
          ),
      ], id: '$id:window'),
      ChoiceRow('Its look', [
        Choice(
          'As the building',
          selected: pick.look == null,
          pick: () => own(pick.copyWith(look: () => null)),
        ),
        for (final k in WindowLook.values)
          Choice(
            k.label,
            selected: pick.look == k,
            pick: () => own(pick.copyWith(look: () => k)),
          ),
      ], id: '$id:windowLook'),
      ChoiceRow('Its light at night', [
        for (final (label, v) in const [
          ('As the building', null),
          ('Always lit', true),
          ('Always dark', false),
        ])
          Choice(
            label,
            selected: pick.lit == v,
            pick: () => own(pick.copyWith(lit: () => v)),
          ),
      ], id: '$id:windowLit'),
      SwitchRow(
        'Boarded over',
        id: '$id:windowBoards',
        value: pick.boards,
        onChanged: (v) => own(pick.copyWith(boards: v)),
      ),
    ],
  ];
}
