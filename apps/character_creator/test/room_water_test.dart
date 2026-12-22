// The Room Creator's Terrain page: its Water rows add a lake and a
// river, change them (place, size, colour, shore, points) and take them
// away. (room_kit's water_test checks the land dug, the levels and the
// .glb.)
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _field = RoomDesign(
  name: 'Field',
  width: 60,
  depth: 60,
  floor: 'phGrass',
  outdoor: true,
);

void main() {
  test('add a lake and a river, change them, take them away', () {
    final page = roomCategories.firstWhere((x) => x.id == 'terrain');
    final c = RoomController(_field);
    List<PageRow> rows() => page.rows(RoomCtx(c, onHold: (_) {}));
    PageRow row(String id) => rows().firstWhere((r) => r.id == id);
    void act(String id) => (row(id) as ActionRow).run(_FakeContext());
    void number(String id, double v) => (row(id) as NumberRow).onChanged(v);
    void choose(String id, String label) => (row(id) as ChoiceRow).choices
        .firstWhere((x) => x.label == label)
        .pick();

    // (Without a terrain: no water rows.)
    expect(rows().any((r) => r.id == 'addLake'), isFalse);
    act('makeTerrain');
    act('addLake');
    act('addRiver');
    final d = c.design;
    expect(d.waters.map((w) => w.id), ['lake1', 'river1']);
    expect(d.waters.last.points, hasLength(2));

    number('waterX:lake1', 20);
    number('waterW:lake1', 14);
    choose('waterColour:lake1', 'Tropical');
    choose('waterShore:lake1', 'Sand');
    number('waterBeach:lake1', 3);
    final lake = c.design.waters.first;
    expect(lake.points.single.$1, 20);
    expect(lake.width, 14);
    expect(lake.colour, 0xFF2EA6B4);
    expect(lake.shore, 'phSand');
    expect(lake.beach, 3);
    // (A beach: white sand, flat, a wet band and surf foam.)
    void flip(String id, bool v) => (row(id) as SwitchRow).onChanged(v);
    choose('waterShore:lake1', 'White sand');
    flip('waterFlat:lake1', true);
    number('waterWet:lake1', 1);
    flip('waterFoam:lake1', true);
    final beach = c.design.waters.first;
    expect(beach.shore, 'phSandWhite');
    expect((beach.flat, beach.wet, beach.foam), (true, 1.0, true));

    act('addWaterPoint:river1');
    expect(c.design.waters.last.points, hasLength(3));
    number('waterPZ:river1:1', 10);
    expect(c.design.waters.last.points[1].$2, 10);
    act('removeWaterPoint:river1');
    expect(c.design.waters.last.points, hasLength(2));
    // (The land's own ground: no shore width.)
    choose('waterShore:river1', 'The land\'s own');
    expect(rows().any((r) => r.id == 'waterBeach:river1'), isFalse);
    expect(rows().any((r) => r.id == 'waterFlat:river1'), isFalse);

    act('removeWater:lake1');
    expect(c.design.waters.map((w) => w.id), ['river1']);
    c.undo();
    expect(c.design.waters, hasLength(2));
    // (Built: a water part each.)
    final m = buildRoomModel(c.design);
    final names = {for (final p in m.root.all) p.name};
    expect(names, containsAll(['water_lake1', 'water_river1', 'foam_lake1']));
  });
}

class _FakeContext extends Fake implements BuildContext {}
