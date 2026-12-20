// The Room Creator's Terrain page: making a terrain (from the ground as
// it is), the brush (a stroke is one step to undo), painting, erosion,
// things standing on it kept, and the page's rows.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _yard = RoomDesign(
  name: 'Yard',
  width: 40,
  depth: 30,
  floor: 'grass',
  outdoor: true,
  areas: [
    GroundArea(
      id: 'a1',
      x: 4,
      z: 4,
      width: 8,
      depth: 8,
      height: 1,
      ground: 'phDirt',
    ),
  ],
);

void main() {
  test('a terrain is made from the ground as it is', () {
    final c = RoomController(_yard);
    c.makeTerrain();
    final d = c.design;
    expect(d.terrain, isNotNull);
    expect(d.areas, isEmpty);
    expect(groundHeight(d, -6, -5), closeTo(1, 1e-6));
    expect(groundFinishHere(d, -6, -5), 'phDirt');
    c.undo();
    expect(c.design, repairRoom(_yard));
    // (Indoors, it goes outdoors first.)
    final r = RoomController(const RoomDesign(name: 'R', width: 12, depth: 10));
    r.makeTerrain();
    expect(r.design.outdoor, isTrue);
    expect(r.design.terrain, isNotNull);
  });

  test('a drag is one stroke: one step to undo', () {
    final c = RoomController(_yard)..makeTerrain();
    final flat = c.design;
    c.setTool(tool: TerrainTool.raise, size: 3, strength: 10);
    expect(c.sculptAt(5, 5), isTrue);
    expect(c.sculptAt(6, 5, stroke: true), isTrue);
    expect(c.sculptAt(7, 5, stroke: true), isTrue);
    c.endStroke();
    expect(groundHeight(c.design, 6, 5), greaterThan(1));
    c.undo();
    expect(c.design, flat);
    c.redo();
    // (A new dab is a step of its own.)
    final once = c.design;
    expect(c.sculptAt(-8, 8), isTrue);
    c.undo();
    expect(c.design, once);
  });

  test('flatten holds one level for the stroke; paint blends', () {
    final c = RoomController(_yard)..makeTerrain();
    c.setTool(tool: TerrainTool.flatten, size: 4, strength: 10);
    // (Starting on the raised dirt: the stroke levels toward 1 m.)
    c.sculptAt(-6, -5);
    expect(c.sculptAt(-3, -5, stroke: true), isTrue);
    c.endStroke();
    expect(groundHeight(c.design, -2.5, -5), greaterThan(0.3));
    c.setTool(tool: TerrainTool.paint, ground: 'phSand', strength: 10);
    expect(c.sculptAt(6, 6), isTrue);
    expect(groundFinishHere(c.design, 6, 6), 'phSand');
    expect(c.design.terrain!.grounds, contains('phSand'));
  });

  test('a brush that would lose something standing there is refused', () {
    final c = RoomController(_yard)..makeTerrain();
    c
      ..cursorX = 30
      ..cursorZ = 20
      ..hold('sofa');
    expect(c.place(), isTrue);
    final (x, z) = c.design.cellCentre(31, 20);
    c.setTool(tool: TerrainTool.raise, size: 1, strength: 10);
    var refused = false;
    for (var k = 0; k < 6 && !refused; k++) {
      refused = !c.sculptAt(x + 0.5, z);
    }
    expect(refused, isTrue);
    expect(c.problem, contains('no longer fit'));
    expect(c.design.objects, hasLength(1));
  });

  test('erosion weathers it; back to flat ground', () {
    final c = RoomController(_yard)..makeTerrain();
    c.setTool(tool: TerrainTool.raise, size: 6, strength: 10);
    for (var k = 0; k < 4; k++) {
      c.sculptAt(4, 4);
    }
    final hill = c.design.terrain!;
    expect(c.erodeTerrain(), isTrue);
    expect(c.design.terrain, isNot(hill));
    c.dropTerrain();
    expect(c.design.terrain, isNull);
  });

  test('the Terrain page: make one, then the brush rows', () {
    final page = roomCategories.firstWhere((x) => x.id == 'terrain');
    final c = RoomController(_yard);
    var sculpt = 0;
    List<String> ids() => [
      for (final r in page.rows(
        RoomCtx(c, onHold: (_) {}, onSculpt: () => sculpt++),
      ))
        if (r.selectable) r.id,
    ];
    expect(ids(), ['makeTerrain']);
    c.makeTerrain();
    expect(ids(), [
      'sculpt',
      'terrainTool',
      'brushSize',
      'brushStrength',
      'paintGround',
      'erode',
      'dropTerrain',
      'addLevel',
      'addRamp',
      'addLake',
      'addRiver',
    ]);
    // (A ramp added: its rows, with the ramp's own.)
    c.set(
      c.design.copyWith(
        landforms: const [
          RoomLandform(id: 'ramp1', x: 2, z: 2, kind: LandformKind.ramp),
        ],
      ),
    );
    expect(
      ids(),
      containsAll([
        'formKind:ramp1',
        'formLow:ramp1',
        'formRise:ramp1',
        'formEdge:ramp1',
        'formTrim:ramp1',
        'formCap:ramp1',
        'removeForm:ramp1',
      ]),
    );
    // (The Room page hides the patches: the terrain has the ground.)
    final room = roomCategories.firstWhere((x) => x.id == 'room');
    final labels = [
      for (final r in room.rows(RoomCtx(c, onHold: (_) {}))) r.label,
    ];
    expect(labels, isNot(contains('Add a patch')));
    expect(labels, contains('Add a path'));
  });
}
