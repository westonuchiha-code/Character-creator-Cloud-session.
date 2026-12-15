// The Room Creator's bigger spaces: shaping the floor plan, decks with
// stairs and ramps, placing on a deck, outdoors, and the rows that do it.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('shaping the floor: cells go out and back, the floor stays whole', () {
    final c = RoomController(const RoomDesign(name: 'R', width: 10, depth: 8));
    expect(c.togglePlanCell(9, 7), isTrue);
    expect(c.design.isFloor(9, 7), isFalse);
    expect(c.design.wallRuns.length, 6);
    // (Cutting a corner cell off by its corner alone is refused.)
    expect(c.togglePlanCell(8, 6), isFalse);
    expect(c.problem, isNotNull);
    c.problem = null;
    expect(c.togglePlanCell(9, 7), isTrue);
    expect(c.design.rectangular, isTrue);
    // (Not under a door.)
    final door = c.design.copyWith(openings: startRoom.openings);
    c.load(door);
    final (x, z) = openingCells(c.design, c.design.openings.first).first;
    expect(c.togglePlanCell(x, z), isFalse);
    c.undo();
  });

  test('a deck with stairs and a ramp; things go on it at its height', () {
    final c = RoomController(const RoomDesign(name: 'R', width: 20, depth: 16));
    expect(c.addDeck(), isTrue);
    final k = c.design.decks.single;
    expect(c.design.height, greaterThanOrEqualTo(k.height + 2));
    expect(c.addStairs(k.id), isTrue);
    expect(c.addStairs(k.id, ramp: true), isTrue);
    expect(c.design.decks.single.stairs.length, 2);
    c.setLevel(1);
    c.hold('crate');
    c.cursorX = k.x + 5;
    c.cursorZ = k.z + 1;
    expect(c.check!.fits, isTrue);
    expect(c.check!.y, k.height);
    expect(c.place(), isTrue);
    final o = c.design.objects.single;
    expect(o.level, 1);
    expect(standHeight(c.design, o), k.height);
    expect(c.under?.id, o.id);
    c.setLevel(0);
    expect(c.under, isNull, reason: 'the floor level has nothing there');
  });

  test('the Room page has the plan, outdoors and the decks', () {
    final c = RoomController(yardSample);
    final ctx = RoomCtx(c, onHold: (_) {}, onShape: () {});
    final room = roomCategories.firstWhere((x) => x.id == 'room');
    final labels = [for (final r in room.rows(ctx)) r.label];
    expect(labels, containsAll(['Space', 'Fence', 'Sky', 'Ground']));
    expect(labels, contains('Shape the floor'));
    expect(labels, contains('Add a deck'));
    expect(labels, isNot(contains('Ceiling')));
    final m = RoomController(mezzanineSample);
    final mctx = RoomCtx(m, onHold: (_) {});
    final mlabels = [for (final r in room.rows(mctx)) r.label];
    expect(mlabels, containsAll(['Add stairs', 'Add a ramp', 'Remove deck']));
    final place = roomCategories.firstWhere((x) => x.id == 'place');
    expect([for (final r in place.rows(mctx)) r.label], contains('Level'));
  });

  test('outdoors the Room page has ground patches and paths', () {
    final room = roomCategories.firstWhere((x) => x.id == 'room');
    List<PageRow> rowsOf(RoomController c) =>
        room.rows(RoomCtx(c, onHold: (_) {}));
    final inside = RoomController(livingRoomSample);
    expect([
      for (final r in rowsOf(inside)) r.label,
    ], isNot(contains('Add a patch')));
    final c = RoomController(
      yardSample.copyWith(
        areas: const [GroundArea(id: 'area1', x: 2, z: 2, width: 4, depth: 4)],
        paths: const [
          RoomPath(id: 'path1', points: [(1, 12), (8, 12), (14, 4)]),
        ],
      ),
    );
    final labels = [for (final r in rowsOf(c)) r.label];
    expect(
      labels,
      containsAll([
        'Add a patch',
        'Slope',
        'Remove patch',
        'Add a path',
        'Point 3 across',
        'Add a point',
        'Remove the last point',
        'Remove path',
      ]),
    );
    final height = rowsOf(c)
        .whereType<NumberRow>()
        .firstWhere((r) => r.label == 'Height');
    height.onChanged(0.5);
    expect(c.design.areas.single.height, 0.5);
    final across = rowsOf(c)
        .whereType<NumberRow>()
        .firstWhere((r) => r.label == 'Point 2 across');
    across.onChanged(10);
    expect(c.design.paths.single.points[1], (10, 12));
    // (The width reaches past a room's on an outdoor area.)
    final width = rowsOf(c).whereType<NumberRow>().first;
    expect(width.max, RoomDesign.maxOutdoorSize);
  });
}
