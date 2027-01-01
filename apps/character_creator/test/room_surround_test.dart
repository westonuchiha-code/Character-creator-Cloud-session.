// The Room Creator's Surroundings page: the far backdrop, the open sea,
// the pole wires and the walls of trees and rock picked with its rows, saved in
// the room's file, and in the exported .glb as a game reads them; indoors
// only a note.
import 'dart:convert';

import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  final page = roomCategories.firstWhere((x) => x.id == 'surround');
  List<PageRow> rows(RoomController c) => page.rows(RoomCtx(c, onHold: (_) {}));
  T row<T extends PageRow>(RoomController c, String id) =>
      rows(c).firstWhere((r) => r.id == id) as T;
  bool has(RoomController c, String id) => rows(c).any((r) => r.id == id);
  Choice choice(RoomController c, String id, String label) =>
      row<ChoiceRow>(c, id).choices.firstWhere((x) => x.label == label);
  Map extras(RoomDesign d) => glbJson(exportRoomGlb(d))['extras']! as Map;
  List<String> nodes(RoomDesign d) => [
    for (final n in glbJson(exportRoomGlb(d))['nodes']! as List)
      '${(n as Map)['name']}',
  ];

  // An outdoor area with a road through it and two utility poles.
  RoomDesign area() {
    var d = const RoomDesign(
      name: 'Pass',
      width: 80,
      depth: 60,
      floor: 'phGrass',
      outdoor: true,
    );
    d = d.copyWith(
      streets: [
        RoomStreet(id: 'street1', points: [(0, 30), (79, 30)]),
        RoomStreet(id: 'street2', points: [(40, 0), (40, 20)]),
      ],
    );
    for (final x in [10, 40]) {
      d = placeObject(d, 'sfUtilityPole', x, 50, 0).$1!;
    }
    return d;
  }

  test('indoors: only a note', () {
    final c = RoomController(const RoomDesign(name: 'R', width: 10, depth: 8));
    expect([
      for (final r in rows(c))
        if (r.selectable) r.id,
    ], isEmpty);
  });

  test('the page is a tab of the Room Creator', () {
    expect(page.label, 'Surroundings');
    expect(
      roomCategories.map((c) => c.id).toSet().length,
      roomCategories.length,
    );
  });

  test('the open sea: its sides, how far in, level, far shapes and look '
      'picked, saved and exported', () {
    // (On flat ground with a patch of its own: the ground stays as it is.)
    final c = RoomController(
      const RoomDesign(
        name: 'Beach',
        width: 60,
        depth: 60,
        floor: 'phGrass',
        outdoor: true,
        areas: [GroundArea(id: 'patch', x: 4, z: 4)],
      ),
    );
    expect(seaOf(c.design), isNull);
    expect(nodes(c.design), isNot(contains('area_sea')));
    expect(has(c, 'seaLevelKind'), isFalse);
    row<SwitchRow>(c, 'sea:front').onChanged(true);
    expect(c.problem, isNull);
    expect(c.design.terrain, isNotNull);
    expect(groundFinishHere(c.design, -11.5, -11.5), 'phDirt');
    row<NumberRow>(c, 'seaIn:front').onChanged(9);
    row<SwitchRow>(c, 'sea:right').onChanged(true);
    choice(c, 'seaLevelKind', 'Set').pick();
    row<NumberRow>(c, 'seaLevel').onChanged(-0.5);
    for (final s in SeaShape.values) {
      row<SwitchRow>(c, 'seaFar:${s.name}').onChanged(true);
    }
    row<SwitchRow>(c, 'seaFar:ships').onChanged(false);
    final id = seaOf(c.design)!.water.id;
    choice(c, 'waterShore:$id', 'White sand').pick();
    final w = seaOf(c.design)!.water;
    expect(w.sides.keys, {RoomWall.front, RoomWall.right});
    expect(w.sides[RoomWall.front], 9);
    expect(w.level, -0.5);
    expect(w.far, {SeaShape.islets, SeaShape.headland});
    expect(w.shore, 'phSandWhite');
    expect(roomFromBytes(roomBytes(c.design)).waters, [w]);
    // A game: which sides, how high, its nodes.
    final sea = extras(c.design)['sea'] as Map;
    expect(sea['sides'], unorderedEquals(['front', 'right']));
    expect(sea['level'], -0.5);
    expect(nodes(c.design), containsAll((sea['nodes'] as List).cast<String>()));
    // (The Terrain page says where it is, and still has its lakes.)
    final terrain = roomCategories.firstWhere((x) => x.id == 'terrain');
    final there = terrain.rows(RoomCtx(c, onHold: (_) {}));
    expect(there.any((r) => r.id == 'addLake'), isTrue);
    expect(there.any((r) => r.id == 'waterW:$id'), isFalse);
    // Off again, side by side: no sea.
    row<SwitchRow>(c, 'sea:front').onChanged(false);
    row<SwitchRow>(c, 'sea:right').onChanged(false);
    expect(c.design.waters, isEmpty);
    expect(extras(c.design)['sea'], isNull);
  });

  test('the open sea on from a lake that reaches the side: its height and '
      'colour', () {
    var d = const RoomDesign(
      name: 'Lake',
      width: 60,
      depth: 60,
      floor: 'phGrass',
      outdoor: true,
    );
    d = d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      waters: const [
        RoomWater(
          id: 'lake',
          points: [(30, 58)],
          width: 20,
          length: 14,
          colour: 0xFF204060,
        ),
      ],
    );
    final c = RoomController(d);
    final level = waterShapesOf(c.design).single.levels.single;
    row<SwitchRow>(c, 'sea:front').onChanged(true);
    final sea = seaOf(c.design)!;
    expect(sea.water.sides, {RoomWall.front: 0.0});
    expect(sea.water.colour, 0xFF204060);
    expect(sea.levels.single, level);
    expect(c.design.waters.length, 2);
  });

  test('the far backdrop: every kind picked, saved and exported', () {
    final c = RoomController(area());
    expect(c.design.backdrop, AreaBackdrop.none);
    expect(nodes(c.design), isNot(contains('area_backdrop')));
    for (final b in AreaBackdrop.values.skip(1)) {
      choice(c, 'areaBackdrop', b.label).pick();
      expect(c.design.backdrop, b);
      expect(choice(c, 'areaBackdrop', b.label).selected, isTrue);
      final back = roomFromBytes(roomBytes(c.design));
      expect(back.backdrop, b);
    }
    // A game: the file says which, and the node is there.
    expect(
      (extras(c.design)['backdrop'] as Map)['kind'],
      c.design.backdrop.name,
    );
    expect(nodes(c.design), contains('area_backdrop'));
    c.undo();
    expect(c.design.backdrop, isNot(AreaBackdrop.values.last));
    choice(c, 'areaBackdrop', AreaBackdrop.none.label).pick();
    expect(extras(c.design).containsKey('backdrop'), isFalse);
  });

  test('pole wires: on and off, saved and exported', () {
    final c = RoomController(area());
    expect(nodes(c.design), isNot(contains('pole_wires')));
    choice(c, 'poleWires', 'On').pick();
    expect(c.design.wires, isTrue);
    expect(roomFromBytes(roomBytes(c.design)).wires, isTrue);
    expect(nodes(c.design), contains('pole_wires'));
    choice(c, 'poleWires', 'Off').pick();
    expect(c.design.wires, isFalse);
    expect(nodes(c.design), isNot(contains('pole_wires')));
  });

  test('walls: added, picked, changed, removed; in the file and the .glb', () {
    final c = RoomController(area());
    expect(has(c, 'liningKind'), isFalse);
    choice(c, 'addLining', LiningKind.cedars.label).pick();
    choice(c, 'addLining', LiningKind.rock.label).pick();
    var d = c.design;
    expect(d.linings, hasLength(2));
    // (The first on the first street's left; the next on its right; the
    // one just added is the one being changed.)
    expect(d.linings[0].street, 'street1');
    expect(d.linings[0].right, isFalse);
    expect(d.linings[1].street, 'street1');
    expect(d.linings[1].right, isTrue);
    expect(c.lining, d.linings[1].id);
    expect(
      row<ChoiceRow>(
        c,
        'liningKind',
      ).choices.firstWhere((x) => x.selected).label,
      LiningKind.rock.label,
    );
    // Its rows change it.
    row<NumberRow>(c, 'liningHeight').onChanged(6);
    row<NumberRow>(c, 'liningOut').onChanged(3);
    row<NumberRow>(c, 'liningFrom').onChanged(0.25);
    row<NumberRow>(c, 'liningTo').onChanged(0.75);
    choice(c, 'liningSide', 'Left').pick();
    choice(c, 'liningStreet', 'Street 2').pick();
    final rock = c.design.linings[1];
    expect(rock.kind, LiningKind.rock);
    expect(rock.tall, 6);
    expect(rock.out, 3);
    expect((rock.from, rock.to), (0.25, 0.75));
    expect(rock.right, isFalse);
    expect(rock.street, 'street2');
    // From past To takes To with it (never an upside-down stretch).
    row<NumberRow>(c, 'liningFrom').onChanged(0.9);
    expect(c.design.linings[1].to, greaterThanOrEqualTo(0.9));
    row<NumberRow>(c, 'liningFrom').onChanged(0.25);
    row<NumberRow>(c, 'liningTo').onChanged(0.75);
    // The first one picked: its colourway.
    final first = c.design.linings[0];
    row<ChoiceRow>(c, 'lining').choices.first.pick();
    expect(c.lining, first.id);
    final ways = row<ChoiceRow>(c, 'liningColourway').choices;
    expect(ways.length, greaterThan(1));
    ways.last.pick();
    expect(c.design.linings[0].colourway, isNotNull);
    ways.first.pick();
    expect(c.design.linings[0].colourway, isNull);
    // Every row's id is unique.
    final ids = [
      for (final r in rows(c))
        if (r.selectable) r.id,
    ];
    expect(ids.toSet().length, ids.length);
    // Saved and read back the same.
    d = c.design;
    final back = roomFromBytes(roomBytes(d));
    expect(
      jsonEncode(back.toJson()['linings']),
      jsonEncode(d.toJson()['linings']),
    );
    // A game: each wall in the file's extras, its spans nodes of the .glb.
    final listed = (extras(d)['linings'] as List).cast<Map>();
    expect(
      {for (final l in listed) l['id']},
      {for (final l in d.linings) l.id},
    );
    final names = nodes(d);
    for (final l in listed) {
      expect(l['solid'], isTrue);
      final spans = (l['spans'] as List).cast<Map>();
      expect(spans, isNotEmpty, reason: '${l['id']}');
      for (final s in spans) {
        expect(names, contains(s['node']), reason: '${l['id']}');
      }
    }
    expect(listed.firstWhere((l) => l['id'] == rock.id)['height'], 6);
    // Removed: gone from the design and the export; the other stays.
    choice(c, 'lining', row<ChoiceRow>(c, 'lining').choices.last.label).pick();
    row<ActionRow>(c, 'removeLining').run(_NoContext());
    expect(c.design.linings.map((l) => l.id), [first.id]);
    expect(
      nodes(c.design).where((n) => n.startsWith('lining_${rock.id}_')),
      isEmpty,
    );
    c.undo();
    expect(c.design.linings, hasLength(2));
  });

  test('no street: a note, and walls already there can still be changed', () {
    final c = RoomController(
      const RoomDesign(
        name: 'Field',
        width: 40,
        depth: 40,
        floor: 'phGrass',
        outdoor: true,
      ),
    );
    expect(has(c, 'addLining'), isFalse);
    expect(has(c, 'areaBackdrop'), isTrue);
    expect(has(c, 'poleWires'), isTrue);
    // A wall drawn as its own line (no street) still has its rows, but
    // none that belong to a street.
    c.load(
      c.design.copyWith(
        linings: const [
          RoomLining(id: 'l1', points: [(5, 5), (30, 5)]),
        ],
      ),
    );
    expect(has(c, 'liningKind'), isTrue);
    expect(has(c, 'liningHeight'), isTrue);
    expect(has(c, 'removeLining'), isTrue);
    expect(has(c, 'liningSide'), isFalse);
    expect(has(c, 'addLining'), isFalse);
    row<NumberRow>(c, 'liningHeight').onChanged(10);
    expect(c.design.linings.single.tall, 10);
    expect(c.design.linings.single.points, hasLength(2));
  });
}

class _NoContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
