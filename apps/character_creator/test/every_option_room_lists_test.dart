// The Room Creator's lists and what is chosen outside its pages: every
// object, colour, surface, door, building, spot... it has is offered by
// one of its pages (so the tests of its options try it), its samples and
// dungeons have no row those tests do not try, and the light, the look,
// the name and a dungeon's number are in the files.
import 'package:character_creator/src/game_pack/place_export.dart'
    show placeRoomJob;
import 'package:character_creator/src/rooms/room_tabs.dart'
    show logicThings, styledName;
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart' show lightingChoices;
import 'package:room_kit/room_kit.dart';

import 'every_option_common.dart';
import 'every_option_rooms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final places = RoomOptions(
    (p) => !const {'objects', 'place', 'logic'}.contains(p),
    placeBases(),
    more: builtAreas(),
  );
  final things = RoomOptions(
    (p) => const {'objects', 'place', 'logic'}.contains(p),
    thingBases(),
  );

  /// The choices of the row [id] of [page] on [d].
  Set<String> choices(RoomOptions of, String page, String id, RoomAt d) {
    final p = of.cats.indexWhere((c) => c.id == page);
    return {
      for (final r in uniqueRows(of.open(p, d).rows))
        if (rowKey(r) == id && r is ChoiceRow)
          for (final c in r.choices) c.label,
    };
  }

  test('every object, colour and state is offered', () {
    final room = thingBases().first;
    final add = choices(things, 'objects', 'Add', room);
    expect([
      for (final t in roomObjects)
        if (!add.contains(styledName(t))) '${t.id}: ${styledName(t)}',
    ], isEmpty);
    expect(
      choices(things, 'objects', 'items', room),
      containsAll([for (final i in savedItems) i.name]),
    );
    expect(
      choices(things, 'objects', 'wrecks', room),
      containsAll([for (final c in savedCars) c.name]),
    );
    final nowhere = <String>[];
    for (final t in roomObjects) {
      final d = alone(t.id);
      if (d == null) {
        nowhere.add(t.id);
        continue;
      }
      if (colourwaysOf(t) case final ways when ways.length > 1) {
        expect(
          choices(things, 'place', 'colourway', d),
          containsAll([for (final w in ways) w.label]),
          reason: t.id,
        );
      }
      expect(
        choices(things, 'logic', 'state', d),
        hasLength(t.tags.states.length),
        reason: t.id,
      );
    }
    expect(nowhere, isEmpty);
  });

  test('every surface, door, building and spot is offered', () {
    final all = {for (final e in places.offered.entries) e.key: e.value};
    bool offered(Iterable<String> labels) {
      final want = {for (final l in labels) RoomOptions.plainId(l)};
      return all.values.any((have) => have.containsAll(want));
    }

    final lists = <String, Iterable<String>>{
      for (final u in FinishUse.values)
        'finishes ${u.name}': finishesFor(u).map((f) => f.label),
      'openings': openingStyles.map((s) => s.label),
      'BuildingType': BuildingType.values.map((v) => v.label),
      'BuildingForm': BuildingForm.values.map((v) => v.label),
      'BuildingFacing': BuildingFacing.values.map((v) => v.label),
      'BuildingStyle': BuildingStyle.values.map((v) => v.label),
      'buildingColourways': buildingColourways.map((v) => v.label),
      'GroundFloor': GroundFloor.values.map((v) => v.label),
      'UpperFloors': UpperFloors.values.map((v) => v.label),
      'BuildingRoof': BuildingRoof.values.map((v) => v.label),
      'WallFinish': WallFinish.values.map((v) => v.label),
      'RoofFinish': RoofFinish.values.map((v) => v.label),
      'ShutterState': ShutterState.values.map((v) => v.label),
      'BreakWalls': BreakWalls.values.map((v) => v.label),
      'WingSide': WingSide.values.map((v) => v.label),
      'LiningKind': LiningKind.values.map((v) => v.label),
      'AreaBackdrop': AreaBackdrop.values.map((v) => v.label),
      'BattleBackdrop': BattleBackdrop.values.map((v) => v.label),
      'TrackPieceKind': TrackPieceKind.values.map((v) => v.label),
      'TrackSide': TrackSide.values.map((v) => v.label),
      'TrackKerbs': TrackKerbs.values.map((v) => v.label),
      'TrackBanner': TrackBanner.values.map((v) => v.label),
      'ClosureKind': ClosureKind.values.map((v) => v.label),
      'FenceKind': FenceKind.values.map((v) => v.label),
      'FenceSides': FenceSides.values.map((v) => v.label),
      'LandformKind': LandformKind.values.map((v) => v.label),
      'LandEdge': LandEdge.values.map((v) => v.label),
      'RampRise': RampRise.values.map((v) => v.label),
      'StreetStyle': StreetStyle.values.map((v) => '${v.label} streets\' road'),
      'StreetLine': StreetLine.values.map((v) => v.label),
      'DriveSide': DriveSide.values.map((v) => v.label),
      'RoadPieceKind': RoadPieceKind.values.map((v) => v.label),
      'StreetRails': StreetRails.values.map((v) => v.label),
      'DayTime': DayTime.values.map((v) => v.label),
      'TerrainTool': TerrainTool.values.map((v) => v.label),
      'RoomWall': RoomWall.values.map((v) => v.label),
    };
    expect([
      for (final e in lists.entries)
        if (!offered(e.value)) e.key,
    ], isEmpty);
    // (Named in the page's own words: as many as there are.)
    expect(
      all[('room', 'streetStyle:street#')],
      hasLength(StreetStyle.values.length),
    );
    expect(
      all[('room', 'streetSlip:street#')],
      hasLength(greaterThan(SlipKind.values.length)),
    );
    // (Those with a button each.)
    for (final k in MarkKind.values) {
      expect(all, contains(('spots', 'addMark_${k.name}')));
    }
    for (final k in WaterKind.values) {
      // (The sea has no button: it is on the sides switched on.)
      if (k == WaterKind.sea) {
        for (final w in RoomWall.values) {
          expect(all, contains(('surround', 'sea:${w.name}')));
        }
        continue;
      }
      final name = '${k.name[0].toUpperCase()}${k.name.substring(1)}';
      expect(all, contains(('terrain', 'add$name')));
    }
  });

  test('open and closed look different where something moves', () {
    for (final t in roomObjects) {
      if (!t.tags.states.toSet().containsAll({'open', 'closed'})) continue;
      final d = alone(t.id)!;
      int drawn(String state) {
        final c = d.controller..setValue(d.thing!, state);
        return printOfFiles(roomFiles(c.design.toJson())).drawn;
      }

      expect(
        drawn('open') == drawn('closed'),
        stillBoxes.contains(t.id) || drivenByGame.contains(t.id),
        reason: t.id,
      );
    }
  });

  test('every state at a glance is the picked thing\'s own row', () {
    final d = thingBases()[1].d;
    final logic = things.cats.indexWhere((c) => c.id == 'logic');

    /// What each choice of the row [id] makes with [thing] picked.
    Map<String, String> made(String thing, String id) {
      (RoomController, PageRow?) row() {
        final (:c, :ctx, showed: _) = things.creator(
          logic,
          RoomAt(d, thing: thing),
        );
        final rows = things.cats[logic].rows(ctx);
        return (c, rows.where((r) => r.id == id).firstOrNull);
      }

      String after(void Function(PageRow r) change) {
        final (c, r) = row();
        change(r!);
        return '${c.design.toJson()}';
      }

      return switch (row().$2) {
        final ChoiceRow r => {
          for (final (i, c) in r.choices.indexed)
            c.label: after((r) => (r as ChoiceRow).choices[i].pick()),
        },
        SwitchRow() => {
          'switched': after((r) => (r as SwitchRow).onChanged(!r.value)),
        },
        _ => {},
      };
    }

    var seen = 0;
    for (final id in logicThings(d)) {
      for (final (all, own) in [('every:$id', 'state'), ('alt:$id', 'alt')]) {
        final at = made(id, all);
        expect(at, made(id, own), reason: all);
        seen += at.length;
      }
    }
    expect(seen, greaterThan(8));
  });

  test('the samples and dungeons show no row that is not tried', () {
    // (A door's own rows end in its name, a sample's as any other's.)
    String kind(String id) => RegExp('^(finish|building|wing#):').hasMatch(id)
        ? id
        : id.split(':').first;
    final known = {
      for (final of in [places, things])
        for (final (page, id) in of.offered.keys) (page, kind(id)),
    };
    final fresh = <String>{};
    for (final d in [
      ...roomSamples,
      for (final b in [apartmentBuilding, ...dungeonBuildings])
        for (final r in b.rooms) r.design,
    ]) {
      final logic = logicThings(d);
      final at = RoomAt(d, thing: logic.firstOrNull);
      // (One creator for all the pages: a big area takes a while to open.)
      final (c: _, :ctx, showed: _) = places.creator(0, at);
      for (final of in [places, things]) {
        for (final page in of.cats) {
          for (final r in uniqueRows(page.rows(ctx))) {
            final id = RoomOptions.plainId(rowKey(r));
            // (An object's own rows go by its id: its type's are tried
            // on every type.)
            if (!r.selectable ||
                RegExp('^(every|alt|act|unlink):').hasMatch(id)) {
              continue;
            }
            if (!known.contains((page.id, kind(id)))) {
              fresh.add('${page.id}/$id (${d.name})');
            }
          }
        }
      }
    }
    expect(fresh, isEmpty);
  });

  test('the light, the look, the name and the number are in the files', () {
    final d = roomSamples.first;
    GlbPrint of(RoomDesign d, [FacetLook look = FacetLook.ps1]) {
      final made = placeRoomJob((d.toJson(), look.index));
      return printOfFiles({'.glb': made.glb, ...made.companions});
    }

    expect(of(d), of(d), reason: 'the same room is the same file');
    void allApart(Map<String, GlbPrint> files) {
      final seen = <(int, int), String>{};
      for (final MapEntry(key: name, value: p) in files.entries) {
        final other = seen[(p.drawn, p.data)];
        expect(other, isNull, reason: '$name is like $other');
        seen[(p.drawn, p.data)] = name;
      }
    }

    allApart({
      for (final l in lightingChoices)
        '${l?.id}': of(d.copyWith(lighting: () => l?.id)),
    });
    // (Where a thing stands and the way it is turned.)
    allApart({
      for (final (x, z, turn) in [
        for (var t = 0; t < 4; t++) (4, 4, t),
        (5, 4, 0),
        (4, 5, 0),
      ])
        '$x $z $turn': () {
          final c = RoomController(emptyRoom(10))
            ..hold('sfBollard')
            ..turn(turn)
            ..cursorX = x
            ..cursorZ = z;
          expect(c.place(), isTrue);
          return of(c.design);
        }(),
    });
    allApart({for (final l in FacetLook.values) l.name: of(d, l)});
    allApart({
      for (final n in ['Hall', 'Cellar']) n: of(d.copyWith(name: n)),
    });
    allApart({
      for (final k in dungeonKinds)
        for (final n in [1, 2])
          '$k $n': of(freshDungeon(k, n).rooms.first.design),
    });
  }, timeout: const Timeout(Duration(minutes: 5)));

  tearDownAll(() {
    places.close();
    things.close();
  });
}
