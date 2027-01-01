// What the tests of the Room Creator's options share: its pages opened
// on a room, what its cursor and its hand do on them (an object put
// down, a brush's dab, a spot moved), and the rooms and areas the
// options are tried in. A room's export is every file the creator
// writes for it: its model, its skid marks, its other times of day and
// the cars standing in it.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart' show CarKit, DamageStage, sceneryCar;
import 'package:character_creator/src/game_pack/place_export.dart'
    show placeRoomJob;
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' show ItemKit, itemFamilies;
import 'package:room_kit/room_kit.dart';

import 'every_option_common.dart';

/// Every file of a room, by name, as the Room Creator writes them.
Map<String, Uint8List> roomFiles(Map<String, Object?> design) {
  final made = placeRoomJob((design, FacetLook.ps1.index));
  return {'.glb': made.glb, ...made.companions};
}

/// The rooms a door or an exit can lead to.
const roomNames = ['Hall', 'Cellar'];

/// The Item Creator's items, as if saved.
final List<SavedRoomItem> savedItems = [
  for (final f in itemFamilies)
    if (f.ready)
      for (final p in ItemKit.presetsOf(f.id))
        (name: p.name, item: ItemKit.repair(p).toJson(), picture: null),
];

/// The Car Creator's cars, wrecked as the Objects page offers them.
final List<SavedRoomItem> savedCars = [
  for (final c in CarKit.presets)
    (
      name: c.name,
      item: sceneryCar(c, stage: DamageStage.wrecked),
      picture: null,
    ),
];

/// A room in the creator: the design, and where the creator is in it
/// (its cursor, what is picked, its brush), which no file has.
class RoomAt {
  const RoomAt(
    this.d, {
    this.x = 0,
    this.z = 0,
    this.level = 0,
    this.building,
    this.window = 0,
    this.lining,
    this.thing,
    this.platform,
    this.mark,
    this.tool = TerrainTool.raise,
    this.size = 3,
    this.strength = 5,
    this.ground = 'phDirt',
  });

  RoomAt.of(RoomController c)
    : this(
        c.design,
        x: c.cursorX,
        z: c.cursorZ,
        level: c.cursorLevel,
        building: c.building,
        window: c.window,
        lining: c.lining,
        thing: c.logicPick,
        platform: c.platform,
        mark: c.chosenMark,
        tool: c.terrainTool,
        size: c.brushSize,
        strength: c.brushStrength,
        ground: c.paintGround,
      );

  final RoomDesign d;
  final int x, z, level, window;
  final String? building, lining, thing, platform;
  final int? mark;
  final TerrainTool tool;
  final double size;
  final int strength;
  final String ground;

  /// The creator there.
  RoomController get controller => RoomController(d)
    ..cursorX = x
    ..cursorZ = z
    ..cursorLevel = level
    ..building = building
    ..window = window
    ..lining = lining
    ..logicPick = thing
    ..platform = platform
    ..chosenMark = mark
    ..terrainTool = tool
    ..brushSize = size
    ..brushStrength = strength
    ..paintGround = ground;

  /// The kind of place it is.
  String get kind => !d.outdoor
      ? (d.rough
            ? 'cave'
            : d.crumbled
            ? 'ruin'
            : d.vaulted
            ? 'vault'
            : 'room')
      : d.terrain != null
      ? 'land'
      : 'area';
}

/// Puts what is in hand down in the first place it fits.
bool putDown(RoomController c) {
  final d = c.design;
  if (c.heldOpening != null) {
    for (var z = 0; z < d.depth; z++) {
      for (var x = 0; x < d.width; x++) {
        c
          ..cursorX = x
          ..cursorZ = z;
        if (c.openingCheck?.$1 != null) return c.place();
      }
    }
    return false;
  }
  if (c.held == null) return false;
  for (var turn = 0; turn < 4; turn++) {
    final (w, dp) = c.cursorSize;
    for (var z = 0; z + dp <= d.depth; z++) {
      for (var x = 0; x + w <= d.width; x++) {
        c
          ..cursorX = x
          ..cursorZ = z;
        if (c.check!.fits) return c.place();
      }
    }
    c.turn(1);
  }
  return false;
}

/// [d] with an object of each of [types] put down in it.
RoomDesign withThings(RoomDesign d, List<String> types) {
  final c = RoomController(d);
  for (final t in types) {
    c.hold(t);
    if (!putDown(c)) throw StateError('No room for $t');
  }
  return c.design;
}

/// The pages [want] takes, on the rooms [states] says.
class RoomOptions extends EveryOption<RoomAt> {
  RoomOptions(
    bool Function(String page) want,
    this._bases, {
    this.data = const {},
    this.lost = const {},
    this.looks = const {},
    this.more = const [],
  }) : cats = [
         for (final c in roomCategories)
           if (want(c.id)) c,
       ];
  final List<RoomCategory> cats;

  /// The rooms to start from; every row a choice in one of them opens up
  /// is found from there.
  final List<RoomAt> _bases;

  /// More states, not gone through for what they open up.
  final List<RoomAt> more;
  final Map<String, String> data, lost;
  final Map<String, (String, bool Function(Map<String, Object?>))> looks;

  @override
  late final bench = ExportBench(roomFiles);

  @override
  late final pages = [for (final c in cats) c.label];

  @override
  OpenPage<RoomAt> open(int page, RoomAt d) {
    final (:c, :ctx, :showed) = creator(page, d);
    return (
      rows: [
        for (final r in cats[page].rows(ctx))
          if (!_second(cats[page].id, r.id) && !_atAGlance(r.id)) r,
      ],
      design: () => _after(page, d, c),
      showed: showed,
    );
  }

  /// The creator on [page] of [d]: a door or an object picked is in its
  /// hand, a text asked for is [say].
  ({RoomController c, RoomCtx ctx, bool Function() showed}) creator(
    int page,
    RoomAt d, {
    String say = '',
  }) {
    final c = d.controller;
    var inside = false;
    return (
      c: c,
      ctx: RoomCtx(
        c,
        onHold: c.hold,
        onHoldOpening: (id) {
          // (As the creator's screen does; '': one already in hand.)
          if (id.isEmpty) return;
          id.startsWith('plain:')
              ? c.holdOpening(
                  null,
                  kind: id == 'plain:window'
                      ? OpeningKind.window
                      : OpeningKind.door,
                )
              : c.holdOpening(id);
        },
        inside: inside,
        onInside: (v) => inside = v,
        onPoint: () {},
        onShape: () {},
        onSculpt: () => c.sculptAt(1, 1),
        onSpots: () {},
        onBattleView: () => inside = true,
        onBattleCameraHere: () =>
            c.battleCameraFrom((3, 2, 3), (-0.6, -0.3, -0.6), 40),
        ask: (_, _, _) async => say,
        items: savedItems,
        cars: savedCars,
        rooms: roomNames,
        onHoldItem: c.holdItem,
        onHoldCar: c.holdCar,
        onHoldPlatform: c.holdPlatform,
      ),
      // (Something else picked, or the camera moved.)
      showed: () =>
          inside ||
          c.building != d.building ||
          c.window != d.window ||
          c.lining != d.lining ||
          c.logicPick != d.thing ||
          c.platform != d.platform ||
          c.chosenMark != d.mark ||
          c.showStyle != null,
    );
  }

  /// What was changed on [page], and what it is for done with it: what
  /// is in hand put down, the brush used, something put on the level.
  RoomAt _after(int page, RoomAt from, RoomController c) {
    if (c.held != null || c.heldOpening != null) {
      if (!putDown(c)) return from;
    } else if (c.terrainTool != from.tool ||
        c.brushSize != from.size ||
        c.brushStrength != from.strength ||
        c.paintGround != from.ground) {
      c.sculptAt(1, 1);
    } else if (c.cursorLevel != from.level) {
      c.hold('sfBollard');
      if (!c.place()) return from;
    }
    // (A new spot goes on the cursor's square: on to a free one.)
    while (c.markHere != null && c.cursorX + 2 < c.design.width) {
      c.cursorX += 2;
    }
    return RoomAt.of(c);
  }

  @override
  List<(String, FutureOr<RoomAt> Function())>? asked(
    int page,
    RoomAt d,
    ActionRow row,
  ) {
    RoomAt on(void Function(RoomController c) change) {
      final c = d.controller;
      change(c);
      return RoomAt.of(c);
    }

    FutureOr<RoomAt> Function() saying(String text) => () async {
      final (:c, :ctx, showed: _) = creator(page, d, say: text);
      final r = cats[page].rows(ctx).firstWhere((r) => r.id == row.id);
      (r as ActionRow).run(rowContext);
      await Future<void>.delayed(Duration.zero);
      return RoomAt.of(c);
    };

    final id = row.id;
    if (id.startsWith('move:')) {
      return [
        (
          'moved',
          () => on((c) {
            c.moveOpening(id.substring(5));
            final (x, z) = (c.cursorX, c.cursorZ);
            for (var i = 1; i < c.design.width + c.design.depth; i++) {
              c
                ..cursorX = (x + i) % c.design.width
                ..cursorZ = x + i < c.design.width ? z : c.design.depth - 1;
              if (c.place()) return;
            }
          }),
        ),
      ];
    }
    return switch (id) {
      // (Cells taken out of the floor, one by one.)
      'shape' => [
        for (final (i, j) in [(0, 0), (d.d.width - 1, 0)])
          ('$i, $j out', () => on((c) => c.togglePlanCell(i, j))),
      ],
      // (The picked thing linked to each other thing.)
      'link' => [
        for (final to in [
          for (final o in d.d.objects) o.id,
          for (final o in d.d.openings) o.id,
        ])
          if (to != d.thing && linkable(d.d, to))
            (
              'to $to',
              () => on((c) => c.set(toggleLink(c.design, d.thing!, to).$1!)),
            ),
      ],
      'putTyped' || 'text' => [
        for (final s in ['Moon cheese', 'Turn left at the well'])
          (s, saying(s)),
      ],
      // (Each side's first spot a square along.)
      'moveSpots' => [
        for (final side in BattleSide.values)
          if (d.d.battle?.spotsOf(side) case [final s, ...])
            (
              side.label,
              () => on((c) {
                void to(double x, double z) => c
                  ..cursorX = ((x + c.design.widthM / 2) / RoomDesign.cell)
                      .floor()
                  ..cursorZ = ((z + c.design.depthM / 2) / RoomDesign.cell)
                      .floor();
                to(s.x, s.z);
                expect(c.spotAction(), isTrue);
                to(s.x, s.z + (s.z > 0 ? -1 : 1));
                expect(c.spotAction(), isTrue);
              }),
            ),
      ],
      'moveMarks' => [
        (
          'moved',
          () => on((c) {
            final m = c.design.marks.first;
            c
              ..cursorX = ((m.x + c.design.widthM / 2) / RoomDesign.cell)
                  .floor()
              ..cursorZ = ((m.z + c.design.depthM / 2) / RoomDesign.cell)
                  .floor();
            expect(c.markAction(), isTrue);
            c.cursorZ += 3;
            expect(c.markAction(), isTrue);
          }),
        ),
      ],
      _ => null,
    };
  }

  // ------------------------------------------------------- the states

  /// A second street's, patch's or wing's own rows, and a third point's
  /// or track piece's: the first ones' again.
  static bool _second(String page, String id) =>
      !_thingPages.contains(page) &&
      (RegExp(r':[a-z]*([2-9]|\d\d)(:|$)').hasMatch(id) ||
          RegExp(r'^wing[1-9]').hasMatch(id));

  /// Logic's list of every thing's state and look at once: the same rows
  /// as the picked thing's own (every_option_room_lists_test.dart).
  static bool _atAGlance(String id) =>
      id.startsWith('every:') || id.startsWith('alt:');
  static const _thingPages = {'objects', 'place', 'logic'};

  /// A row's id with its street's, patch's, point's number left out.
  static String plainId(String id) => id.replaceAll(RegExp(r'\d+'), '#');

  /// What a row is checked again on: another kind of room for its
  /// surfaces and its ways in, another style of door, another object.
  @override
  String within(RoomAt d, String id) {
    final at = plainId(id);
    if (id.startsWith('finish:')) return d.kind;
    // (Outdoors a door is a gap in the fence, whatever its style.)
    if (id == 'addOpening') return d.d.outdoor ? 'room' : d.kind;
    if (RegExp(r'^(swing|hinge|lift|width|wall|at):').hasMatch(id)) {
      final o = d.d.opening(id.split(':').last);
      return o == null ? '' : '${o.kind.name} ${o.style}';
    }
    if (id == 'markFacing') return d.d.marks[d.mark!].kind.name;
    if (id == 'liningColourway' || id == 'liningHeight') {
      final l =
          d.d.linings.where((l) => l.id == d.lining).firstOrNull ??
          d.d.linings.firstOrNull;
      return l?.kind.name ?? '';
    }
    if (id == 'colourway') return d.controller.colourTarget?.type ?? '';
    if (at == 'state' || at == 'alt') {
      final o = d.thing == null ? null : d.d.object(d.thing!);
      return o?.type ?? '';
    }
    return '';
  }

  @override
  int get plain => _bases.length;

  final _on = <int>[];

  @override
  int statePage(int i) {
    states;
    return _on[i];
  }

  /// The bases, then every room that one choice in one of them (or in
  /// one of those, and so on) makes that shows a row not seen before:
  /// what a page opens up is tried however deep it lies.
  @override
  late final List<RoomAt> states = () {
    final out = [..._bases];
    _on.addAll([for (final _ in out) -1]);
    final seen = <(int, String, String)>{};
    List<(int, PageRow)> fresh(RoomAt d) => [
      for (var p = 0; p < pages.length; p++)
        for (final r in uniqueRows(open(p, d).rows))
          if (r.selectable &&
              seen.add((p, plainId(rowKey(r)), within(d, rowKey(r)))))
            (p, r),
    ];
    // (What each is to be gone through for.)
    final todo = [for (final (i, d) in out.indexed) (i, fresh(d))];
    for (var at = 0; at < todo.length; at++) {
      final (i, rows) = todo[at];
      final d = out[i];
      for (final (p, r) in rows) {
        if (r is ColourRow || _flat(r)) continue;
        for (final (_, make) in variants(p, d, r, rowKey(r))) {
          final FutureOr<RoomAt?> made;
          try {
            made = make();
          } on Object {
            continue;
          }
          if (made is! RoomAt) continue;
          final now = fresh(made);
          if (now.isEmpty) continue;
          out.add(made);
          _on.add(p);
          todo.add((out.length - 1, now));
        }
      }
    }
    out.addAll(more);
    _on.addAll([for (final _ in more) -1]);
    return out;
  }();

  /// A row of surfaces (each choice with its picture or its colour): it
  /// opens nothing up.
  static bool _flat(PageRow r) =>
      r is ChoiceRow &&
      r.kind == ChoiceKind.one &&
      r.choices.length > 7 &&
      r.choices.every((c) => c.picture != null);

  // (One name for all.)
  @override
  Map<String, Object?> json(RoomAt d) => d.d.copyWith(name: 'Room').toJson();

  @override
  Uint8List file(RoomAt d) => roomFiles(json(d))['.glb']!;

  @override
  Map<String, (String, bool Function(Map<String, Object?>))> get previews =>
      looks;

  @override
  Map<String, String> get dataOnly => data;

  @override
  Map<String, String> get missing => lost;

  /// Every choice the rows ever offer, by page and plain row id, numbers
  /// left out of both.
  late final Map<(String, String), Set<String>> offered = () {
    final out = <(String, String), Set<String>>{};
    for (final d in states) {
      for (var p = 0; p < pages.length; p++) {
        offers(p, d, out);
      }
    }
    return out;
  }();

  void offers(int page, RoomAt d, Map<(String, String), Set<String>> into) {
    for (final r in uniqueRows(open(page, d).rows)) {
      if (!r.selectable) continue;
      final at = into[(cats[page].id, plainId(rowKey(r)))] ??= {};
      if (r is ChoiceRow) {
        at.addAll([for (final c in r.choices) plainId(c.label)]);
      }
    }
  }

  void close() {
    // ignore: avoid_print
    print('${bench.files} rooms compared, ${states.length} tried');
    bench.close();
  }
}

/// A square of floor [cells] across, as high as a room goes.
RoomDesign emptyRoom(int cells, {double height = 2.6}) =>
    RoomDesign(name: 'Room', width: cells, depth: cells, height: height);

/// An object of [type] alone in the smallest room it fits in, the cursor
/// on it (null: nowhere).
RoomAt? alone(String type, {bool outdoor = false}) {
  for (final cells in [8, 16, 30, 60]) {
    final c = RoomController(
      emptyRoom(
        cells,
        height: cells == 8 ? 2.6 : RoomDesign.maxHeight,
      ).copyWith(outdoor: outdoor, fence: outdoor ? 1 : 0),
    );
    // (Too big for this one.)
    final (w, dp) = roomObjectType(type)!.footprint(0);
    if (math.max(w, dp) > cells) continue;
    c.hold(type);
    if (!putDown(c)) continue;
    final o = c.design.objects.single;
    final (x, z) = objectCells(o).first;
    return RoomAt(c.design, x: x, z: z, thing: o.id);
  }
  return null;
}

/// Hills and hollows, some sand painted over them.
RoomTerrain hills(RoomDesign d) {
  final c = RoomController(d)..makeTerrain();
  final t = c.design.terrain!;
  return RoomTerrain(
    nx: t.nx,
    nz: t.nz,
    heights: Float32List.fromList([
      for (var j = 0; j < t.nz; j++)
        for (var i = 0; i < t.nx; i++)
          (0.4 * math.sin(i * 0.9) * math.cos(j * 0.7) * 20).round() / 20,
    ]),
    grounds: const ['phSand'],
    paint: Uint8List(t.nx * t.nz)..fillRange(0, t.nx * t.nz, 90),
  );
}

/// Grass, a fence round it, a lamp and two utility poles far enough
/// apart for their wires.
RoomDesign area(int cells) {
  final d = withThings(
    emptyRoom(cells).copyWith(outdoor: true, fence: 1, floor: 'phGrass'),
    ['sfUtilityPole', 'sfLampPost'],
  );
  final c = RoomController(d)..hold('sfUtilityPole');
  final (first, w) = (d.objects.first, c.cursorSize.$1);
  c.cursorZ = first.z;
  for (var x = cells - w; x > first.x + 8; x--) {
    c.cursorX = x;
    if (c.check!.fits) break;
  }
  if (!c.place()) throw StateError('No room for the second pole');
  return c.design;
}

/// The rooms and areas the pages that shape a place start from: each kind
/// of room, a hall with a deck, an area bare and with streets, a track, a
/// terrain and a river, and a battle filmed from its own spot.
List<RoomAt> placeBases() {
  final room = emptyRoom(10), yard = area(24);
  // (Nothing standing on it that a change of the ground would drop.)
  final land = emptyRoom(30).copyWith(outdoor: true, floor: 'phGrass');
  final town = area(44);
  return [
    RoomAt(room),
    RoomAt(room.copyWith(rough: true)),
    RoomAt(room.copyWith(crumbled: true)),
    RoomAt(room.copyWith(vaulted: true, height: 4)),
    RoomAt(
      emptyRoom(24, height: 6).copyWith(
        decks: const [
          RoomDeck(id: 'deck1', x: 8, z: 9, width: 8, depth: 6, height: 2.4),
        ],
      ),
    ),
    // (A low one: a ramp has room.)
    RoomAt(
      emptyRoom(24, height: 6).copyWith(
        decks: const [
          RoomDeck(id: 'deck1', x: 2, z: 2, width: 20, depth: 4, height: 1),
        ],
      ),
    ),
    // (A climbing road under a retaining wall, a mural on it, then a banked
    // bend.)
    RoomAt(
      RoomController(
        emptyRoom(300).copyWith(
          outdoor: true,
          floor: 'phGrass',
          streets: [
            const RoomStreet(
              id: 'street1',
              points: [(150, 20)],
              walk: 0,
              pieces: [
                RoadPiece(
                  length: 60,
                  rise: 4,
                  hill: RoadHill(
                    up: HillFace.wall,
                    side: HillSide.right,
                    high: 8,
                  ),
                ),
                RoadPiece(
                  kind: RoadPieceKind.curve,
                  radius: 50,
                  angle: 60,
                  bank: 6,
                  bankEase: 10,
                  hill: RoadHill(
                    up: HillFace.wall,
                    side: HillSide.right,
                    high: 8,
                  ),
                ),
              ],
              murals: [RoadMural(20, 32)],
            ).fitted,
          ],
        ),
      ).design,
    ),
    // (A tall hall: a deck as high as they go.)
    RoomAt(
      emptyRoom(24, height: RoomDesign.maxHeight).copyWith(
        decks: const [
          RoomDeck(id: 'deck1', x: 8, z: 9, width: 8, depth: 6, height: 2.4),
        ],
      ),
    ),
    // (A shallow pit with stairs down, and a pool.)
    RoomAt(
      emptyRoom(24, height: 4).copyWith(
        pits: const [
          RoomPit(
            id: 'pit1',
            x: 4,
            z: 5,
            width: 12,
            depth: 10,
            deep: 1,
            stairs: [RoomStair(id: 'stairs1', side: RoomWall.back, at: 6)],
          ),
        ],
      ),
    ),
    RoomAt(
      emptyRoom(24, height: 4).copyWith(
        pits: const [
          RoomPit(
            id: 'pit1',
            x: 4,
            z: 5,
            width: 6,
            depth: 6,
            deep: 2,
            liquid: PitLiquid.water,
          ),
        ],
      ),
    ),
    // (A walled yard under the sky, a pit in it and a deck at its walls'
    // tops.)
    RoomAt(
      emptyRoom(24, height: 6).copyWith(
        openSky: true,
        skyFade: () => const SkyFade(0xFFF2C47C, glow: 0x80FFB060),
        pits: const [RoomPit(id: 'pit1', x: 10, z: 8, deep: 2)],
        decks: const [
          RoomDeck(id: 'deck1', x: 0, z: 0, width: 6, depth: 4, height: 6),
        ],
      ),
    ),
    RoomAt(yard),
    RoomAt(land.copyWith(terrain: () => hills(land))),
    RoomAt(
      land.copyWith(
        terrain: () => hills(land),
        waters: const [
          RoomWater(
            id: 'river1',
            kind: WaterKind.river,
            points: [(3, 15), (14, 15)],
            width: 2,
            depth: 0.6,
          ),
        ],
      ),
    ),
    // (A crossroads, a house with its pavement on one corner.)
    RoomAt(
      town.copyWith(
        streets: const [
          RoomStreet(id: 'street1', points: [(0, 22), (43, 22)]),
          RoomStreet(id: 'street2', points: [(22, 0), (22, 43)]),
        ],
        buildings: [
          BuildingType.hut.make('building1', 2, 32).copyWith(paving: 1),
        ],
      ),
    ),
    // (An off-ramp laid in pieces beside a street.)
    RoomAt(
      emptyRoom(120).copyWith(
        outdoor: true,
        floor: 'phGrass',
        streets: [
          const RoomStreet(
            id: 'street1',
            points: [(60, 20)],
            pieces: [
              RoadPiece(length: 30),
              RoadPiece(kind: RoadPieceKind.curve, radius: 15, angle: 40),
            ],
            slip: RoadSlip(street: 'street2'),
          ).fitted,
          const RoomStreet(id: 'street2', points: [(60, 0), (60, 119)]),
        ],
      ),
    ),
    // (An arena with all it can have, and one drawn by its corners.)
    for (final a in const [
      RoomArena(
        id: 'arena1',
        x: 60,
        z: 60,
        width: 30,
        length: 26,
        gateTurn: 60,
        patches: 'phMud',
        rim: 'phGravel',
        crest: 4,
        drops: 1,
        dropWidth: 6,
        dropLow: 0.5,
        middle: ArenaMiddle.mound,
        middleSize: 8,
        starts: 4,
      ),
      RoomArena(
        id: 'arena1',
        x: 60,
        z: 60,
        outline: ArenaOutline.drawn,
        points: [(36, 36), (84, 38), (88, 60), (82, 84), (38, 82)],
        starts: 4,
      ),
    ])
      () {
        final field = emptyRoom(120).copyWith(outdoor: true, floor: 'phGrass');
        return RoomAt(
          field.copyWith(terrain: () => RoomTerrain.flat(field), arenas: [a]),
        );
      }(),
    // (A mountain road: a hill cut into on its left, a drop with a rail
    // on its right, a banked bend, then a viaduct high over the land, a gap
    // in its barriers.)
    RoomAt(
      RoomController(
        emptyRoom(300).copyWith(
          outdoor: true,
          floor: 'phGrass',
          streets: [
            const RoomStreet(
              id: 'street1',
              points: [(200, 20)],
              pieces: [
                RoadPiece(
                  length: 60,
                  rise: 8,
                  hill: RoadHill(side: HillSide.left),
                ),
                RoadPiece(
                  kind: RoadPieceKind.curve,
                  radius: 50,
                  angle: 60,
                  bank: 6,
                  bankEase: 10,
                  hill: RoadHill(side: HillSide.left),
                ),
                RoadPiece(length: 60, bridge: true),
              ],
              viaduct: ViaductLook(),
              railGaps: [RailGap(130, 140)],
            ).fitted,
          ],
        ),
      ).design,
    ),
    // (A track that climbs and comes down again, its sides unlike.)
    RoomAt(
      area(80).copyWith(
        tracks: const [
          RoomTrack(
            id: 'track1',
            x: 16,
            z: 24,
            left: TrackSide.concrete,
            right: TrackSide.none,
            pieces: [
              TrackPiece(length: 14, rise: 1.5),
              TrackPiece(kind: TrackPieceKind.curve, radius: 10, angle: 90),
              TrackPiece(length: 14, rise: -1.5),
            ],
          ),
        ],
      ),
    ),
    // (The creator's own track: a loop, its grid and its barriers.)
    RoomAt(
      emptyRoom(120).copyWith(
        outdoor: true,
        floor: 'phGrass',
        tracks: [
          RoomTrack(
            id: 'track1',
            x: 40,
            z: 60,
            pieces: [
              for (var i = 0; i < 2; i++) ...const [
                TrackPiece(length: 20),
                TrackPiece(kind: TrackPieceKind.curve, radius: 11, angle: 180),
              ],
            ],
          ),
        ],
      ),
    ),
    // (A road with guardrails, open in one place.)
    RoomAt(
      town.copyWith(
        streets: const [
          RoomStreet(
            id: 'street1',
            points: [(0, 22), (43, 22)],
            rails: StreetRails.both,
            railGaps: [RailGap(6, 12)],
          ),
        ],
      ),
    ),
    // (A track in the sky, not in its look's own colours: those are its
    // first colourway.)
    RoomAt(
      area(80).copyWith(
        tracks: const [
          RoomTrack(
            id: 'track1',
            x: 40,
            z: 20,
            floats: true,
            pieces: [TrackPiece(length: 15), TrackPiece(length: 15)],
            sky: TrackSky(deck: 0xFF336699),
          ),
        ],
      ),
    ),
    // (A battle outdoors: its backdrop.)
    RoomAt(land.copyWith(battle: () => RoomBattle.standard(land))),
    RoomAt(
      room.copyWith(
        battle: () => RoomBattle.standard(room).copyWith(
          camera: () => const BattleCamera((2, 2, 2), (0, 0.8, 0), fov: 50),
        ),
      ),
    ),
  ];
}

/// An area with a building of each type, then one of each form with a
/// wing of that form, all of four floors in colours of their own, a house
/// with a fence round it, one with walkways, and two buildings between
/// two walls.
List<RoomAt> builtAreas() {
  RoomAt lot(AreaBuilding b, {List<RoomFence> fences = const []}) => RoomAt(
    emptyRoom(80).copyWith(
      outdoor: true,
      floor: 'phGrass',
      buildings: [b],
      fenceRuns: fences,
    ),
  );
  final house = BuildingType.house.make('building1', 24, 24);
  return [
    for (final t in BuildingType.values) lot(t.make('building1', 24, 24)),
    for (final f in BuildingForm.values)
      () {
        final b = house.copyWith(
          form: f,
          width: 18,
          depth: 18,
          floors: 4,
          wallColour: () => 0xFF336699,
        );
        return lot(
          b.copyWith(
            wings: [BuildingWing(along: 2, part: b.copyWith(width: 14))],
          ),
        );
      }(),
    lot(
      house,
      fences: [const RoomFence(id: 'fence1', building: 'building1')],
    ),
    // (In a colourway already, its floors and its wing's with walkways and
    // the stairs up to them.)
    () {
      final b = buildingColourways.first.on(
        house.copyWith(
          width: 20,
          depth: 18,
          floors: 3,
          upper: UpperFloors.walkways,
        ),
      );
      return lot(
        b.copyWith(
          wings: [BuildingWing(side: WingSide.left, part: b)],
        ),
      );
    }(),
    // (Curtains in every window, its wing's too, all of them lit at night;
    // and dark glass, where their colour and light show nothing.)
    for (final look in [WindowLook.curtains, WindowLook.glass])
      () {
        final b = house.copyWith(
          width: 18,
          depth: 18,
          windows: BuildingWindows(looks: [look], share: 1),
        );
        return lot(
          b.copyWith(
            wings: [BuildingWing(along: 2, part: b.copyWith(width: 14))],
          ),
        );
      }(),
    // (Two of each, to pick from.)
    RoomAt(
      emptyRoom(80).copyWith(
        outdoor: true,
        floor: 'phGrass',
        buildings: [house, BuildingType.hut.make('building2', 56, 24)],
        linings: const [
          RoomLining(id: 'lining1', points: [(4, 6), (70, 6)]),
          RoomLining(id: 'lining2', points: [(4, 72), (70, 72)]),
        ],
      ),
    ),
  ];
}

/// The first object type that [has] something.
String _first(bool Function(RoomTags t) has) =>
    roomObjects.firstWhere((t) => has(t.tags) && t.w < 4).id;

/// The rooms the pages of things start from: a big empty one, one with a
/// deck, and one with doors and one of each kind of thing with logic (a
/// lamp, a switch, a chest, a note, something with a second look), each
/// of them picked in turn.
List<RoomAt> thingBases() {
  // Doors and one of each kind of thing with logic: a lamp, a switch, a
  // chest, a note, something with a second look.
  final lamp = _first((t) => t.light != null && t.states.isNotEmpty);
  final busy = withThings(
    emptyRoom(16).copyWith(
      openings: [
        RoomOpening.of('door1', null, RoomWall.back, 4),
        RoomOpening.of('door2', openingStyle('shutter'), RoomWall.left, 4),
      ],
    ),
    [
      lamp,
      _first((t) => t.trigger != null),
      _first((t) => t.holds && t.states.isNotEmpty),
      _first((t) => t.readable != null),
      _first((t) => t.swap != null),
    ],
  );
  final deck = (RoomController(emptyRoom(16))..addDeck()).design;
  return [
    RoomAt(emptyRoom(60, height: RoomDesign.maxHeight)),
    RoomAt(busy),
    RoomAt(deck, x: 3, z: 1),
    for (final o in busy.objects) RoomAt(busy, thing: o.id),
  ];
}

/// Things whose moving part stands as built in the file whatever their
/// state: its node says how it moves and where each state is
/// (`Movable`, `at`; EXPORTS.md, "Dungeon workings"), and a game drives
/// it. (Not the doors: set to open, they stand open.)
final drivenByGame = [
  'shWindmill',
  for (final t in roomObjects)
    if (t.id.startsWith('dw') &&
        t.tags.states.isNotEmpty &&
        !const {
          'dwPortcullis', 'dwStoneDoor', 'dwHatch', 'dwCellDoor', //
        }.contains(t.id))
      t.id,
];

/// Things that open and close with nothing on them that moves.
const stillBoxes = [
  'skBox',
  'ktFridge',
  'grLockers',
  'agCdTower',
  'agCdDrawers',
  'apBasket',
];
