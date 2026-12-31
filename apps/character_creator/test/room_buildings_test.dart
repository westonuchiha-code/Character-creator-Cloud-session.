// The Room Creator's Buildings page: adding a building from a type,
// picking which one to change, its rows changing it, a door linked to a
// room (and in the .glb), wings added and removed, and indoors a note.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _area = RoomDesign(
  name: 'Town',
  width: 80,
  depth: 60,
  floor: 'phGrass',
  outdoor: true,
);

void main() {
  final page = roomCategories.firstWhere((x) => x.id == 'buildings');
  List<PageRow> rows(RoomController c) =>
      page.rows(RoomCtx(c, onHold: (_) {}, rooms: const ['Hall', 'Shop']));
  T row<T extends PageRow>(RoomController c, String id) =>
      rows(c).firstWhere((r) => r.id == id) as T;
  Choice choice(RoomController c, String id, String label) =>
      row<ChoiceRow>(c, id).choices.firstWhere((x) => x.label == label);

  test('indoors: only a note', () {
    final c = RoomController(const RoomDesign(name: 'R', width: 10, depth: 8));
    expect([
      for (final r in rows(c))
        if (r.selectable) r.id,
    ], isEmpty);
  });

  test('windows: looks, colour, one window of its own, in the .glb', () {
    final c = RoomController(_area);
    choice(c, 'addBuilding', BuildingType.house.label).pick();
    expect(c.design.buildings.first.windows.isPlain, isTrue);
    row<SwitchRow>(c, 'building:look:curtains').onChanged(true);
    row<SwitchRow>(c, 'building:look:blinds').onChanged(true);
    row<ColourRow>(c, 'building:cloth').onPick(0xFF884444);
    row<NumberRow>(c, 'building:share').onChanged(0.5);
    row<ChoiceRow>(c, 'building:window').choices[1].pick();
    choice(c, 'building:windowLook', WindowLook.dirty.label).pick();
    choice(c, 'building:windowLit', 'Always lit').pick();
    row<SwitchRow>(c, 'building:windowBoards').onChanged(true);
    expect(
      c.design.buildings.first.windows,
      const BuildingWindows(
        looks: [WindowLook.curtains, WindowLook.blinds],
        cloth: 0xFF884444,
        share: 0.5,
        picks: {1: WindowPick(look: WindowLook.dirty, lit: true, boards: true)},
      ),
    );
    final glb = glbJson(exportRoomGlb(c.design));
    expect(
      (glb['materials']! as List).any(
        (m) => (m as Map)['name'] == windowPanesMaterial,
      ),
      isTrue,
    );
    final ids = [
      for (final r in rows(c))
        if (r.selectable) r.id,
    ];
    expect(ids.toSet().length, ids.length);
  });

  test('add from every type; pick one; change it', () {
    final c = RoomController(_area);
    for (final t in [BuildingType.house, BuildingType.fort]) {
      choice(c, 'addBuilding', t.label).pick();
    }
    final d = c.design;
    expect(d.buildings, hasLength(2));
    // (The one just added is the one being changed.)
    expect(c.building, d.buildings.last.id);
    expect(
      row<ChoiceRow>(
        c,
        'building:form',
      ).choices.firstWhere((x) => x.selected).label,
      BuildingForm.walled.label,
    );
    choice(c, 'building', '1 · Boxy, 2 floors').pick();
    row<NumberRow>(c, 'building:floors').onChanged(5);
    expect(c.design.buildings.first.floors, 5);
    row<SwitchRow>(c, 'building:awning').onChanged(true);
    expect(c.design.buildings.first.awning, isTrue);
    choice(c, 'buildingStyle', BuildingStyle.adobe.label).pick();
    expect(c.design.buildings.first.wall, WallFinish.cob);
    choice(c, 'buildingBreakWalls', BreakWalls.all.label).pick();
    expect(c.design.buildings.first.breakWalls, BreakWalls.all);
    expect(
      ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['breakables']
              as List)
          .any((b) => (b as Map)['object'] == 'buildingWall'),
      isTrue,
    );
    row<NumberRow>(c, 'buildingUnits').onChanged(3);
    expect(c.design.buildings.first.units, 3);
    // Every row's id is unique.
    final ids = [
      for (final r in rows(c))
        if (r.selectable) r.id,
    ];
    expect(ids.toSet().length, ids.length);
    row<ActionRow>(c, 'removeBuilding').run(_NoContext());
    expect(c.design.buildings, hasLength(1));
  });

  test('a clock tower is offered only where one can stand', () {
    final c = RoomController(_area);
    bool offered() => rows(c).any((r) => r.id == 'building:clockTower');
    choice(c, 'addBuilding', BuildingType.school.label).pick();
    expect(offered(), isTrue);
    choice(c, 'addBuilding', BuildingType.house.label).pick();
    expect(offered(), isFalse);
  });

  test('a door leads to a room, in the design and the .glb', () {
    final c = RoomController(
      _area.copyWith(buildings: [BuildingType.house.make('h', 10, 10)]),
    );
    choice(c, 'buildingRoom:door', 'Hall').pick();
    final b = c.design.buildings.single;
    expect(b.rooms, {'door': 'Hall'});
    final glb = exportRoomGlb(c.design);
    final nodes = glbJson(glb)['nodes']! as List;
    final door = nodes.firstWhere((n) => (n as Map)['name'] == 'h_door_door');
    expect(((door as Map)['extras'] as Map)['room'], 'Hall');
    choice(c, 'buildingRoom:door', 'No room').pick();
    expect(c.design.buildings.single.rooms, isEmpty);
  });

  test(
    'a back door: switched on, linked, in the .glb; a note when covered',
    () {
      final c = RoomController(
        _area.copyWith(buildings: [BuildingType.house.make('h', 10, 10)]),
      );
      row<SwitchRow>(c, 'building:backDoor').onChanged(true);
      expect(c.design.buildings.single.backDoor, isTrue);
      choice(c, 'buildingRoom:back_door', 'Hall').pick();
      final nodes = glbJson(exportRoomGlb(c.design))['nodes']! as List;
      final door = nodes.firstWhere(
        (n) => (n as Map)['name'] == 'h_door_back_door',
      );
      expect(((door as Map)['extras'] as Map)['room'], 'Hall');
      bool noted() => rows(c).any(
        (r) => r is NoteRow && r.label.startsWith('No wall for a back door'),
      );
      expect(noted(), isFalse);
      row<ActionRow>(c, 'addWing').run(_NoContext());
      choice(c, 'wing0:side', WingSide.back.label).pick();
      expect(noted(), isTrue);
    },
  );

  test('wings: added, changed, their doors linked, removed', () {
    final c = RoomController(
      _area.copyWith(buildings: [BuildingType.house.make('h', 10, 10)]),
    );
    final add = row<ActionRow>(c, 'addWing');
    add.run(_NoContext());
    expect(c.design.buildings.single.wings, hasLength(1));
    choice(c, 'wing0:side', WingSide.top.label).pick();
    choice(c, 'wing0:form', BuildingForm.dome.label).pick();
    final w = c.design.buildings.single.wings.single;
    expect(w.side, WingSide.top);
    expect(w.part.form, BuildingForm.dome);
    expect(rows(c).any((r) => r.id == 'wing0:back'), isTrue);
    choice(c, 'wing0:side', WingSide.left.label).pick();
    choice(c, 'wing0:ground', GroundFloor.house.label).pick();
    choice(c, 'buildingRoom:w1_door', 'Shop').pick();
    expect(c.design.buildings.single.rooms['w1_door'], 'Shop');
    row<ActionRow>(c, 'wing0:remove').run(_NoContext());
    expect(c.design.buildings.single.wings, isEmpty);
    // (Its door gone: its link too.)
    expect(c.design.buildings.single.rooms, isEmpty);
  });
}

class _NoContext extends Fake implements BuildContext {}
