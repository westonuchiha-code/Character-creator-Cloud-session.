// The Room Creator's Spots page: adding start, exit, person and chest
// spots on the cursor's square, picking one up and putting it down,
// turning it, an exit's room, taking one away (undo), and the page's
// rows. (room_kit's marks_test checks the saved design and the .glb.)
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _field = RoomDesign(
  name: 'Field',
  width: 40,
  depth: 30,
  floor: 'grass',
  outdoor: true,
);

void main() {
  test('add, move, turn, lead somewhere, take away', () {
    final c = RoomController(_field)
      ..cursorX = 10
      ..cursorZ = 10;
    expect(c.addMark(MarkKind.start), isTrue);
    expect(c.addMark(MarkKind.exit), isFalse, reason: 'a spot is there');
    expect(c.problem, 'Another spot is there');
    c.cursorX = 20;
    expect(c.addMark(MarkKind.exit), isTrue);
    expect(c.chosenMark, 1);
    expect(markNames(c.design.marks), ['start_0', 'exit_0']);
    final (x, z) = c.design.cellCentre(20, 10);
    expect(c.design.marks[1].x, x);
    expect(c.design.marks[1].z, z);
    // (Picked up and put down elsewhere.)
    expect(c.markAction(), isTrue);
    expect(c.heldMark, 1);
    c.cursorZ = 4;
    expect(c.markAction(), isTrue);
    expect(c.heldMark, isNull);
    expect(c.design.marks[1].z, c.design.cellCentre(20, 4).$2);
    // (Turned an eighth at a time; set; leads to a room.)
    expect(c.turnMark(1), isTrue);
    expect(c.design.marks[1].facing, 45);
    c.setMarkFacing(270);
    expect(c.design.marks[1].facing, 270);
    c.setMarkTo('Street');
    expect(c.design.marks[1].to, 'Street');
    // (Only an exit leads anywhere.)
    c
      ..chooseMark(0)
      ..setMarkTo('Nowhere');
    expect(c.design.marks[0].to, '');
    // (Taken away; undo brings it back.)
    c.removeMark();
    expect(c.design.marks.map((m) => m.kind), [MarkKind.exit]);
    c.undo();
    expect(c.design.marks, hasLength(2));
    // (Nothing under the cursor: refused.)
    c
      ..cursorX = 30
      ..cursorZ = 25;
    expect(c.markAction(), isFalse);
    expect(c.problem, 'No spot here');
  });

  test('the Spots page: its rows, an exit\'s rooms', () {
    final page = roomCategories.firstWhere((x) => x.id == 'spots');
    final c = RoomController(_field);
    List<String> ids() => [
      for (final r in page.rows(
        RoomCtx(c, onHold: (_) {}, onSpots: () {}, rooms: const ['Inn']),
      ))
        if (r.selectable) r.id,
    ];
    expect(ids(), [
      'addMark_start',
      'addMark_exit',
      'addMark_npc',
      'addMark_chest',
      'addMark_shop',
      'addMark_bed',
      'addMark_vehicle',
    ]);
    c.addMark(MarkKind.exit);
    expect(ids(), [
      'addMark_start',
      'addMark_exit',
      'addMark_npc',
      'addMark_chest',
      'addMark_shop',
      'addMark_bed',
      'addMark_vehicle',
      'moveMarks',
      'chosenMark',
      'markFacing',
      'markTo',
      'removeMark',
    ]);
    c
      ..cursorX = 5
      ..addMark(MarkKind.chest);
    expect(ids(), isNot(contains('markTo')));
  });

  test('a shop counter, a bed and a parked vehicle: added, turned, saved', () {
    final c = RoomController(_field);
    for (final (i, k) in [
      MarkKind.shop,
      MarkKind.bed,
      MarkKind.vehicle,
    ].indexed) {
      c
        ..cursorX = 6 + i * 4
        ..cursorZ = 10;
      expect(c.addMark(k), isTrue, reason: k.name);
    }
    expect(markNames(c.design.marks), ['shop_0', 'bed_0', 'vehicle_0']);
    // (The one just added is chosen: it turns in steps of 45.)
    expect(c.turnMark(1), isTrue);
    expect(c.design.marks.last.kind, MarkKind.vehicle);
    expect(c.design.marks.last.facing, isNot(0));
    final back = RoomDesign.fromJson(c.design.toJson())!;
    expect(back.marks, c.design.marks);
    // (Only an exit leads somewhere.)
    final page = roomCategories.firstWhere((x) => x.id == 'spots');
    expect([
      for (final r in page.rows(
        RoomCtx(c, onHold: (_) {}, onSpots: () {}, rooms: const ['Inn']),
      ))
        if (r.selectable) r.id,
    ], isNot(contains('markTo')));
  });
}
