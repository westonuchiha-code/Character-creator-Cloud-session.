import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_buildings.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/saves.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show FacetLook, junoDesign;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadButton;
import 'package:room_kit/room_kit.dart';

import 'name_answer.dart';

/// Room Creator faults found by the bug check, each with the case that
/// showed it.
void main() {
  final area = repairRoom(
    const RoomDesign(name: 'Area', width: 40, depth: 40, outdoor: true),
  );

  test('a thing bigger than the room goes in hand and says it does not '
      'fit', () {
    final c = RoomController(
      const RoomDesign(name: 'Cupboard', width: 6, depth: 6),
    );
    final big = [
      for (final t in roomObjects)
        if (t.footprint(0).$1 > 6 || t.footprint(0).$2 > 6) t,
    ];
    expect(big, isNotEmpty);
    for (final t in big) {
      c.hold(t.id);
      c
        ..moveCursor(1, 0)
        ..turn(1)
        ..moveCursor(0, -1);
      expect(c.check!.fits, isFalse, reason: t.id);
      c.drop();
    }
  });

  test('a load or an undo leaves nothing of the other room in hand', () {
    final c = RoomController(area);
    c
      ..cursorX = 30
      ..cursorZ = 30;
    expect(c.addMark(MarkKind.start), isTrue);
    expect(c.markAction(), isTrue);
    expect(c.heldMark, 0);
    c.load(const RoomDesign(name: 'Small', width: 8, depth: 8));
    expect((c.heldMark, c.chosenMark), (null, null));
    expect((c.cursorX, c.cursorZ), (7, 7), reason: 'in the room');

    // A smaller room, and an undo back to one: the cursor stays in it.
    c.set(c.design.copyWith(width: 16));
    c.cursorX = 15;
    c.undo();
    expect(c.cursorX, 7);
    c.redo();
    c.cursorX = 15;
    c.set(c.design.copyWith(width: 8));
    expect(c.cursorX, 7);

    // A spot in hand, then undo: it is not put down in the other step.
    c
      ..load(area)
      ..addMark(MarkKind.start)
      ..cursorX = 20
      ..addMark(MarkKind.exit)
      ..markAction();
    expect(c.heldMark, 1);
    c.undo();
    expect(c.heldMark, isNull);
  });

  test('a brush stroke ends with an undo: the next dab can be undone', () {
    final c = RoomController(area)..makeTerrain();
    final flat = c.design;
    expect(c.sculptAt(0, 0), isTrue);
    c.undo();
    expect(c.design, flat);
    // (The finger still down: the drag goes on.)
    expect(c.sculptAt(0.5, 0, stroke: true), isTrue);
    expect(c.canUndo, isTrue);
    c.undo();
    expect(c.design, flat);
  });

  test('every track piece\'s width can be stepped to with left and '
      'right', () {
    final c = RoomController(
      area.copyWith(
        width: 200,
        depth: 200,
        tracks: const [
          RoomTrack(id: 'track1', x: 60, z: 60, pieces: [TrackPiece()]),
        ],
      ),
    );
    NumberRow row() => roomCategories.first
        .rows(RoomCtx(c, onHold: (_) {}))
        .whereType<NumberRow>()
        .firstWhere((r) => r.id == 'trackPieceW:track1:0');
    double? width() => c.design.tracks.single.pieces.single.width;
    expect(width(), isNull);
    expect(row().text, 'as before');
    row().step(1);
    expect(width(), RoomTrack.minWidth);
    row().step(1);
    expect(width(), RoomTrack.minWidth + 0.5);
    while (row().step(1)) {}
    expect(width(), RoomTrack.maxWidth);
    while (row().step(-1)) {}
    expect(width(), isNull);
  });

  test('a wrong value in a room file costs only itself; what is no room is a '
      'FormatException, never another error', () {
    Uint8List bytes(Object? j) => utf8.encode(jsonEncode(j));
    final whole = livingRoomSample.toJson();
    for (final (key, v) in const [
      ('width', 'wide'),
      ('height', 'tall'),
      (
        'objects',
        [
          {'type': 3, 'x': 'a'},
        ],
      ),
      (
        'openings',
        [
          {'id': 1, 'at': 'x', 'wall': 4},
        ],
      ),
      (
        'decks',
        [
          {'id': 'd', 'height': 'x'},
        ],
      ),
    ]) {
      final b = bytes({...whole, key: v});
      expect(isRoomBytes(b), isTrue);
      // (Only the wrong value is lost: the rest of the room is kept.)
      final d = roomFromBytes(b);
      expect(d.name, livingRoomSample.name, reason: key);
      expect(d.walls, livingRoomSample.walls, reason: key);
      if (key != 'objects') expect(d.objects, isNotEmpty, reason: key);
    }
    // What is no room at all, or cut short, is told as that.
    final cut = bytes(whole);
    for (final b in [
      cut.sublist(0, cut.length ~/ 2),
      bytes({...whole, 'kind': 'car'}),
      bytes(const {}),
    ]) {
      expect(() => roomFromBytes(b), throwsFormatException);
    }
  });

  test('an arched ceiling never takes a thing on the wall away unsaid', () {
    final garage = garageSample;
    final c = RoomController(garage);
    roomCategories.first
        .rows(RoomCtx(c, onHold: (_) {}))
        .whereType<SwitchRow>()
        .firstWhere((r) => r.id == 'vaulted')
        .step(1);
    expect(c.design.objects.length, garage.objects.length);
    expect(c.problem, isNotNull, reason: 'told why not');
  });

  test('rough rock and broken walls never take a thing away unsaid', () {
    SwitchRow row(RoomController c, String id) => roomCategories.first
        .rows(RoomCtx(c, onHold: (_) {}))
        .whereType<SwitchRow>()
        .firstWhere((r) => r.id == id);
    for (final id in const ['rough', 'crumbled']) {
      // On, in every indoor ready-made room: nothing goes.
      for (final d in roomSamples.where((d) => !d.outdoor)) {
        final c = RoomController(d);
        final had = c.design;
        if (!row(c, id).value) row(c, id).step(1);
        expect(c.design.objects.length, had.objects.length, reason: d.name);
        expect(c.design.openings.length, had.openings.length, reason: d.name);
      }
      // Off again, where the arch under it would come back and take what
      // was put high on the walls since: told why not, all kept.
      final c = RoomController(
        garageSample.copyWith(
          vaulted: true,
          rough: id == 'rough',
          crumbled: id == 'crumbled',
        ),
      );
      final had = c.design;
      expect(had.objects.length, garageSample.objects.length);
      row(c, id).step(-1);
      expect(c.problem, isNotNull, reason: '$id: told why not');
      expect(c.design, had);
    }
  });

  /// What [d] holds that a person put there (its ids).
  Set<String> made(RoomDesign d) => {
    for (final o in d.openings) 'opening ${o.id}',
    for (final o in d.objects) 'object ${o.id}',
    for (final k in d.decks) 'deck ${k.id}',
    for (final k in d.decks)
      for (final s in k.stairs) 'stairs ${k.id} ${s.id}',
    if (d.terrain == null)
      for (final a in d.areas) 'patch ${a.id}',
    for (final p in d.paths) 'path ${p.id}',
    for (final s in d.streets) 'street ${s.id}',
    for (final t in d.tracks) 'track ${t.id}',
    for (final a in d.arenas) 'arena ${a.id}',
    for (final b in d.buildings) 'building ${b.id}',
    for (final f in d.fenceRuns) 'fence ${f.id}',
    for (final c in d.closures) 'closure ${c.id}',
    for (final l in d.linings) 'lining ${l.id}',
    for (final f in d.landforms) 'level ${f.id}',
    for (final w in d.waters) 'water ${w.id}',
    for (var i = 0; i < d.marks.length; i++) 'mark $i',
    if (d.battle != null) 'battle',
    if (d.terrain != null) 'terrain',
    if (d.cut.isNotEmpty) 'plan',
  };

  test('a choice that takes something away says what, and undo brings it '
      'back', () {
    final said = <String>{};
    // (An outdoor area with one of everything that ground carries.)
    var all = repairRoom(
      const RoomDesign(name: 'All', width: 80, depth: 80, outdoor: true),
    );
    {
      final c = RoomController(all)..makeTerrain();
      c.set(
        c.design.copyWith(
          waters: const [
            RoomWater(id: 'lake1', kind: WaterKind.lake, points: [(20, 60)]),
          ],
          streets: const [
            RoomStreet(id: 'street1', points: [(0, 10), (79, 10)]),
          ],
          closures: const [RoomClosure(id: 'closure1', street: 'street1')],
          buildings: [BuildingType.house.make('b1', 50, 40)],
          arenas: const [
            RoomArena(id: 'arena1', x: 60, z: 62, width: 20, length: 20),
          ],
        ),
      );
      all = c.design;
      expect(all.waters, isNotEmpty);
      expect(all.closures, isNotEmpty);
      expect(all.arenas, isNotEmpty);
    }
    for (final d in [
      livingRoomSample,
      garageSample,
      mezzanineSample,
      lShapedSample,
      yardSample,
      boatPondSample,
      dungeonBuildings.first.rooms.first.design,
      all,
    ]) {
      final c = RoomController(d);
      final had = c.design;
      List<PageRow> rows() => [
        for (final k in roomCategories)
          if (const {'room', 'terrain', 'openings', 'buildings'}.contains(k.id))
            ...k.rows(RoomCtx(c, onHold: (_) {})),
      ];
      void check(String what) {
        final gone = made(had).difference(made(c.design));
        if (gone.isNotEmpty) {
          expect(c.notice, isNotNull, reason: '${d.name}, $what: $gone');
          said.add(what);
        }
        while (c.canUndo) {
          c.undo();
        }
        expect(c.design, had, reason: '${d.name}, $what undone');
        c
          ..problem = null
          ..notice = null;
      }

      for (final r in rows()) {
        switch (r) {
          case ChoiceRow():
            if (r.choices.length > 12) continue; // (Finishes and colours.)
            // (Its "No" asks for exactly that one thing to go.)
            if (r.id.startsWith('closure:')) continue;
            for (final ch in r.choices) {
              ch.pick();
              check('${r.id} ${ch.label}');
            }
          case NumberRow():
            for (final v in [r.min, (r.min + r.max) / 2]) {
              r.onChanged(v);
              check('${r.id} $v');
            }
          case SwitchRow():
            r.step(r.value ? -1 : 1);
            check(r.id);
          default:
        }
      }
      c.makeTerrain();
      check('makeTerrain');
    }
    expect(
      said,
      containsAll([
        'space Outdoors',
        'space Indoors',
        'fence None',
        'makeTerrain',
      ]),
    );
  });

  test('a building too narrow for one more terraced house says so', () {
    final c = RoomController(
      repairRoom(
        area.copyWith(
          buildings: [BuildingType.house.make('building1', 10, 10)],
        ),
      ),
    );
    var n = 0;
    while (c.problem == null && n++ < 10) {
      buildingRows(RoomCtx(c, onHold: (_) {}))
          .whereType<NumberRow>()
          .firstWhere((r) => r.id == 'buildingUnits')
          .step(1);
    }
    expect(c.problem, startsWith('Not wide enough for'));
    final b = c.design.buildings.single;
    expect(b.units, b.width ~/ AreaBuilding.minSize);
  });

  test('a street with no room for lamps along it says so', () {
    final c = RoomController(
      repairRoom(
        area.copyWith(
          streets: const [
            RoomStreet(id: 'street1', points: [(0, 0), (39, 0)], walk: 0),
            RoomStreet(id: 'street2', points: [(0, 1), (39, 1)], walk: 0),
          ],
        ),
      ),
    );
    final d = c.design;
    // (Every place along it taken: the row is run until none is left.)
    for (var i = 0; i < 40; i++) {
      final row = roomCategories.first
          .rows(RoomCtx(c, onHold: (_) {}))
          .whereType<ActionRow>()
          .firstWhere((r) => r.id == 'streetLine:street1:sfLampTall');
      final before = c.design;
      row.run(_NoContext());
      if (c.design == before) break;
    }
    expect(c.problem, contains('no room for street lamps'), reason: '$d');
  });

  /// The Room Creator on [d], on page [page].
  Future<(RoomHomeState, RoomLibrary, ShellServices)> pump(
    WidgetTester tester,
    RoomDesign d, {
    String page = 'room',
    List<RoomDesign> saved = const [],
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_fixes');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final lib = RoomLibrary(services.storage);
    await tester.runAsync(() async {
      for (final r in saved) {
        await lib.save(r);
      }
    });
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            startSubject: SubjectKind.rooms,
            startCategory: roomCategories.indexWhere((c) => c.id == page),
            roomController: RoomController(d),
            roomLibrary: lib,
          ),
        ),
      ),
    );
    await answerName(tester, '', ask: false);
    return (tester.state<RoomHomeState>(find.byType(RoomHome)), lib, services);
  }

  /// [f]'s answer, pumping while it is made.
  Future<T> done<T>(WidgetTester tester, Future<T> f) async {
    T? v;
    var ready = false;
    unawaited(
      f.then((x) {
        v = x;
        ready = true;
      }),
    );
    for (var i = 0; i < 200 && !ready; i++) {
      await answerName(tester, '', ask: false);
    }
    expect(ready, isTrue);
    return v as T;
  }

  testWidgets('the ready-made rooms are made in the background', (
    tester,
  ) async {
    final make = ReadyRooms.make;
    addTearDown(() {
      ReadyRooms.make = make;
      ReadyRooms.inline = true;
      ReadyRooms.forget();
    });
    ReadyRooms.make = _whereMade;
    ReadyRooms.inline = false;
    ReadyRooms.forget();
    final (r, _, _) = await pump(tester, bedroomSample);
    final load = r.openLoad();
    await answerName(tester, '', ask: false);
    final dialog = tester.state<LoadDialogState<(RoomDesign?, bool, String?)>>(
      find.byType(LoadDialog<(RoomDesign?, bool, String?)>),
    );
    final made = dialog.widget.tabs.first.tiles.single.name;
    expect(made, startsWith('Made in '));
    expect(made, isNot('Made in ${Isolate.current.hashCode}'));
    await tester.tap(find.text(made));
    await answerName(tester, '', ask: false);
    await load;
    expect(r.ctl.design.name, made);
  });

  testWidgets('Load opens on My rooms when there are some', (tester) async {
    final (r, _, _) = await pump(
      tester,
      bedroomSample,
      saved: [livingRoomSample.copyWith(name: 'Zebra room')],
    );
    final load = r.openLoad();
    await answerName(tester, '', ask: false);
    final dialog = tester.state<LoadDialogState<(RoomDesign?, bool, String?)>>(
      find.byType(LoadDialog<(RoomDesign?, bool, String?)>),
    );
    expect(dialog.widget.tabs[dialog.tab].label, 'My rooms');
    expect(find.text('MY ROOMS 1'), findsOneWidget);
    expect(find.text('Zebra room'), findsOneWidget);
    await tester.tap(find.text('Zebra room'));
    await answerName(tester, '', ask: false);
    await load;
    expect(r.ctl.design.name, 'Zebra room');
    expect(r.s.savedId, isNotNull);
  });

  testWidgets('the room\'s picture has none of the editor\'s marks', (
    tester,
  ) async {
    var d = area.copyWith(
      buildings: [BuildingType.house.make('building1', 12, 12)],
      marks: const [RoomMark(MarkKind.start, 3, 6)],
    );
    d = repairRoom(d);
    d = d.copyWith(battle: () => RoomBattle.standard(d));
    final (r, _, _) = await pump(tester, d);
    final stage = tester.state<RoomStageState>(find.byType(RoomStage));
    Future<Uint8List> shot(String page) async {
      r.goCategory(roomCategories.indexWhere((c) => c.id == page));
      // (One and the same camera on every page.)
      r.cam
        ..focusOn(null)
        ..battleView = false
        ..go('corner');
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      r.cam.focusOn(null);
      for (var i = 0; i < 60; i++) {
        r.cam.update(0.1);
      }
      for (var i = 0; i < 100 && stage.shown == null; i++) {
        await answerName(tester, '', ask: false);
      }
      expect(stage.shown, isNotNull);
      return (await done<Uint8List?>(tester, r.picture(96)))!;
    }

    final plain = await shot('objects');
    expect(await shot('objects'), plain, reason: 'pictures repeat');
    expect(await shot('spots'), plain, reason: 'the marked spots\' rings');
    expect(await shot('battle'), plain, reason: 'the battle\'s rings');
    expect(await shot('buildings'), plain, reason: 'the building\'s box');
  });

  testWidgets('a save\'s picture is of the room as it is, not the one '
      'before it', (tester) async {
    final (r, _, _) = await pump(tester, bedroomSample);
    final stage = tester.state<RoomStageState>(find.byType(RoomStage));
    expect(stage.built?.name, bedroomSample.name);
    r.ctl.load(kitchenSample);
    await done(tester, r.picture(64));
    expect(stage.built, r.ctl.design);
    // (A new name alone builds nothing again.)
    final view = stage.shown;
    r.ctl.rename('Another name');
    await done(tester, r.picture(64));
    expect(stage.built, r.ctl.design);
    expect(stage.shown, same(view));
  });

  testWidgets('going outdoors: the screen says the windows go', (tester) async {
    final (r, _, _) = await pump(tester, livingRoomSample, page: 'room');
    final had = r.ctl.design;
    final space = roomCategories.first
        .rows(r.roomCtx)
        .whereType<ChoiceRow>()
        .firstWhere((x) => x.id == 'space');
    space.choices.last.pick();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(r.ctl.design.outdoor, isTrue);
    expect(find.textContaining('window'), findsWidgets);
    expect(find.textContaining('Undo brings it all back'), findsOneWidget);
    r.ctl.undo();
    expect(r.ctl.design, had);
  });

  testWidgets('a mode ends when what it works on is gone', (tester) async {
    final land = (RoomController(area)..makeTerrain()).design;
    final (r, _, _) = await pump(tester, land, page: 'terrain');
    r.startSculpting();
    expect(r.sculpting, isTrue);
    r.ctl.load(bedroomSample);
    await tester.pump();
    expect((r.sculpting, padScopes.isEmpty), (false, true));

    r.goCategory(roomCategories.indexWhere((c) => c.id == 'battle'));
    r.ctl.setUpBattle();
    r.startSpotting();
    expect(r.spotting, isTrue);
    r.ctl.undo();
    await tester.pump();
    expect((r.spotting, padScopes.isEmpty), (false, true));

    // Walking off while the spots are moved: the buttons are the walk's.
    r.ctl.setUpBattle();
    r.startSpotting();
    unawaited(r.startWalk(junoDesign));
    await tester.pump();
    expect((r.spotting, padScopes.isEmpty), (false, true));
    r.stopWalk();
    // (Its making finishes here, not in a later test's time.)
    for (var i = 0; i < 12; i++) {
      await answerName(tester, '', ask: false);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('walking into another room of the building: saving is a new '
      'save', (tester) async {
    final flat = apartmentBuilding.rooms.firstWhere((x) => x.role == 'studio');
    final (r, lib, _) = await pump(tester, bedroomSample, saved: [flat.design]);
    r.ctl
      ..load(lib.items.single)
      ..startSlot(lib.idOf(lib.items.single));
    unawaited(r.startWalk(junoDesign));
    for (var i = 0; i < 100 && !(r.walk?.ready ?? false); i++) {
      await answerName(tester, '', ask: false);
    }
    final w = r.walk!;
    final door = w.design.openings.firstWhere(
      (o) => buildingTrip(w.design, o.id) != null,
    );
    w.actions = [WalkAction(door.id, 'go', 'Go')];
    w.act(0);
    await answerName(tester, '', ask: false);
    r.stopWalk();
    expect(r.ctl.design.name, isNot(flat.design.name));
    expect(r.s.savedId, isNull);
    r.ctl.undo();
    expect(r.s.savedId, lib.idOf(lib.items.single));
  });

  testWidgets('a controller can put things on a deck', (tester) async {
    const deck = RoomDeck(id: 'deck1', x: 0, z: 0, width: 6, depth: 6);
    final (r, _, _) = await pump(
      tester,
      const RoomDesign(
        name: 'Loft',
        width: 12,
        depth: 12,
        height: 5,
        decks: [deck],
      ),
      page: 'place',
    );
    r.setInputMode(InputMode.pad);
    r.ctl
      ..cursorX = 2
      ..cursorZ = 2
      ..hold('table');
    r.dispatch(PadButton.west);
    expect(r.ctl.level, 1);
    r.dispatch(PadButton.south);
    expect(r.ctl.design.objects.single.level, 1);
    // (On it, X copies it; beside it, X goes down to the floor.)
    r.ctl
      ..cursorX = 5
      ..cursorZ = 5;
    r.dispatch(PadButton.west);
    expect(r.ctl.level, 0);
    expect(r.ctl.held, isNull);
  });

  testWidgets('walking by touch: the prompt is tapped, and a button goes '
      'back', (tester) async {
    final (r, _, _) = await pump(tester, bedroomSample);
    r.setInputMode(InputMode.touch);
    unawaited(r.startWalk(junoDesign));
    for (var i = 0; i < 100 && !(r.walk?.ready ?? false); i++) {
      await answerName(tester, '', ask: false);
    }
    final w = r.walk!;
    final door = w.design.openings.firstWhere(
      (o) => o.kind == OpeningKind.door,
    );
    // (Beside the door, facing it.)
    w.x = w.design.widthM / 2 - 0.6;
    w.z = (door.at + door.width / 2) * RoomDesign.cell - w.design.depthM / 2;
    for (final f in [0.0, 1.57, 3.14, 4.71]) {
      if (w.actions.isNotEmpty) break;
      w.facing = f;
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(w.actions, isNotEmpty);
    final before = w.design;
    await tester.tap(find.text(w.actions.first.label));
    await tester.pump();
    expect(w.design, isNot(before));
    await tester.tap(find.byKey(const Key('walkExit')));
    await answerName(tester, '', ask: false);
    expect(r.walk, isNull);
  });

  testWidgets('a lamp switched off while walking stays off under a '
      'lighting look', (tester) async {
    final lamps = [
      for (final t in roomObjects)
        if (t.tags.light != null &&
            t.mount == RoomMount.floor &&
            t.tags.states.contains('off') &&
            t.tags.ride == null &&
            t.tags.container == null)
          t,
    ];
    final (d, _) = placeObject(
      const RoomDesign(name: 'Lit', width: 12, depth: 12),
      lamps.first.id,
      2,
      2,
      0,
      id: 'lamp',
    );
    for (final look in ['torchlight', 'cosyLamp', null]) {
      final w = RoomWalk(
        withValue(d!, 'lamp', 'on').copyWith(lighting: () => look),
        junoDesign,
      );
      final factory = ModelFactory(inline: true);
      await tester.runAsync(() async {
        await w.load(await factory.build(junoDesign, _ps1));
      });
      final room = w.scene.lights
          .where((l) => (l.position.x + 1.75).abs() < 1.2)
          .toList();
      expect(room, isNotEmpty);
      final lamp = room.first;
      expect(lamp.intensity, greaterThan(0));
      w.actions = [const WalkAction('lamp', 'use', 'Switch off')];
      w.act(0);
      expect(valueOf(w.design, 'lamp'), 'off');
      for (var i = 0; i < 30; i++) {
        // (Walked a way off: the look is set out again round them.)
        w.x += 0.05;
        w
          ..step(1 / 30)
          ..lightStep();
      }
      expect(lamp.intensity, 0, reason: 'under $look');
      w.dispose();
    }
  });

  testWidgets('walk mode left while it is being built keeps nothing', (
    tester,
  ) async {
    final factory = ModelFactory(inline: true);
    await tester.runAsync(() async {
      final model = await factory.build(junoDesign, _ps1);
      final w = RoomWalk(bedroomSample, junoDesign);
      final loading = w.load(model);
      w.dispose();
      await loading;
      expect(w.ready, isFalse);
      expect(w.char, isNull);
      expect(w.scene.root.children, isEmpty);
    });
  });
}

class _NoContext extends Fake implements BuildContext {}

const _ps1 = FacetLook.ps1;

/// One room, named after the isolate that made it.
List<RoomDesign> _whereMade(int _) => [
  RoomDesign(name: 'Made in ${Isolate.current.hashCode}', width: 8, depth: 8),
];
