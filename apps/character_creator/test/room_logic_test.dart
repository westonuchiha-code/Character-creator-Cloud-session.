// The Room Creator's logic: links made with the cursor, kept when a
// thing is moved, turned or copied, gone with a thing deleted; the Logic
// page's rows for a picked switch, chest and note.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomController _room() {
  var d = const RoomDesign(
    name: 'Logic',
    width: 10,
    depth: 8,
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 3,
      ),
    ],
  );
  for (final (type, x, z) in const [
    ('floorLamp', 6, 1),
    ('lgSwitch', 3, 0),
    ('crate', 7, 5),
    ('lgLever', 1, 1),
    ('lgNote', 4, 6),
  ]) {
    d = placeObject(d, type, x, z, 0).$1!;
  }
  return RoomController(d);
}

void main() {
  test('pointing the cursor at a thing links to it, again unlinks', () {
    final c = _room();
    c.pickThing('lgSwitch1');
    c
      ..cursorX = 6
      ..cursorZ = 1;
    expect(c.thingHere, 'floorLamp1');
    expect(c.linkHere(), isTrue);
    expect(c.design.object('lgSwitch1')!.links, [const RoomLink('floorLamp1')]);
    // A door beside the cursor is a target too.
    c
      ..cursorX = 0
      ..cursorZ = 3;
    expect(c.thingHere, 'door1');
    expect(c.linkHere(), isTrue);
    expect(c.design.object('lgSwitch1')!.links, hasLength(2));
    expect(c.linkHere(), isTrue);
    expect(c.design.object('lgSwitch1')!.links, hasLength(1));
    // Not to itself, not to nothing.
    c
      ..cursorX = 3
      ..cursorZ = 0;
    expect(c.linkHere(), isFalse);
    c
      ..cursorX = 5
      ..cursorZ = 4;
    expect(c.linkHere(), isFalse);
    c.undo();
    expect(c.design.object('lgSwitch1')!.links, hasLength(2), reason: 'undo');
  });

  test('links stay through a move and a copy; go with a delete', () {
    final c = _room();
    c.pickThing('lgSwitch1');
    c
      ..cursorX = 6
      ..cursorZ = 1;
    c.linkHere();
    c.pickThing('lgLever1');
    c
      ..cursorX = 0
      ..cursorZ = 3;
    c.linkHere();
    // The lamp picked up and put down elsewhere: still linked.
    c
      ..cursorX = 6
      ..cursorZ = 1;
    expect(c.pickUp(), isTrue);
    expect(c.design.linksTo('floorLamp1'), isEmpty, reason: 'in hand');
    c
      ..cursorX = 8
      ..cursorZ = 2;
    expect(c.place(), isTrue);
    expect(c.design.linksTo('floorLamp1').single.$1, 'lgSwitch1');
    // The door moved: still linked from the lever.
    c.moveOpening('door1');
    c
      ..cursorX = 0
      ..cursorZ = 5;
    expect(c.place(), isTrue);
    expect(c.design.linksTo('door1').single.$1, 'lgLever1');
    // The switch turned where it stands, and copied: both linked.
    c
      ..cursorX = 3
      ..cursorZ = 0;
    expect(c.duplicate(), isTrue);
    c
      ..cursorX = 5
      ..cursorZ = 0;
    expect(c.place(), isTrue);
    expect(c.design.linksTo('floorLamp1'), hasLength(2));
    // The lamp picked up and let go of: gone, and its links with it.
    c
      ..cursorX = 8
      ..cursorZ = 2;
    expect(c.pickUp(), isTrue);
    c.drop();
    expect(c.design.object('floorLamp1'), isNull);
    expect(c.design.linksTo('floorLamp1'), isEmpty);
    expect(c.design.object('lgSwitch1')!.links, isEmpty);
  });

  test('a chest copied or turned keeps what is in it and its state', () {
    final c = _room();
    c.set(withValue(c.design, 'crate1', 'locked'));
    c.set(addItem(c.design, 'crate1', RoomItem.named('Coins', 5)).$1!);
    c
      ..cursorX = 7
      ..cursorZ = 5;
    expect(c.duplicate(), isTrue);
    c
      ..cursorX = 8
      ..cursorZ = 6;
    expect(c.place(), isTrue);
    final copy = c.design.objects.last;
    expect(copy.id, isNot('crate1'));
    expect(copy.value, 'locked');
    expect(copy.contents.single.count, 5);
    // Turned where it stands: the same.
    c
      ..cursorX = 7
      ..cursorZ = 5;
    c.turn(1);
    expect(c.design.object('crate1')!.turn, 1);
    expect(c.design.object('crate1')!.contents.single.count, 5);
    expect(c.design.object('crate1')!.value, 'locked');
  });

  test('the Logic page: a thing picked shows its state, links, contents, '
      'text', () async {
    final c = _room();
    var pointed = 0;
    final ctx = RoomCtx(
      c,
      onHold: (_) {},
      onPoint: () => pointed++,
      ask: (title, initial, max) async => 'Hello there',
    );
    final page = roomCategories.firstWhere((p) => p.id == 'logic');
    List<PageRow> rows() => page.rows(ctx);
    PageRow row(String id) => rows().firstWhere((r) => rowKey(r) == id);

    final thing = row('logic:pick') as ChoiceRow;
    expect(thing.choices.map((ch) => ch.label), [
      'Floor lamp',
      'Wall switch',
      'Crate',
      'Lever',
      'Note',
      'Door 1 (left wall)',
    ]);
    // Pick the lamp: its state steps off, on, broken.
    thing.choices.first.pick();
    final state = row('state') as ChoiceRow;
    expect(state.choices.map((ch) => ch.label), ['Off', 'On', 'Broken']);
    expect(state.step(1), isTrue);
    expect(c.design.object('floorLamp1')!.value, 'broken');
    expect(c.design.object('floorLamp1')!.flag('on'), isFalse);
    // Pick the switch: Link to starts pointing; a link's action steps.
    c.pickThing('lgSwitch1');
    (row('link') as ActionRow).run(_FakeContext());
    expect(pointed, 1);
    c
      ..cursorX = 6
      ..cursorZ = 1;
    c.linkHere();
    final act = row('act:floorLamp1') as ChoiceRow;
    expect(act.choices.map((ch) => ch.label), [
      'Toggle',
      'Switch on',
      'Switch off',
    ]);
    act.step(1);
    expect(c.design.object('lgSwitch1')!.links.single.action, 'on');
    (row('unlink:floorLamp1') as ActionRow).run(_FakeContext());
    expect(c.design.object('lgSwitch1')!.links, isEmpty);
    // The chest: put things in, count them, take them out.
    c.pickThing('crate1');
    final put = row('put') as ChoiceRow;
    put.choices.first.pick();
    put.choices.first.pick();
    expect(c.design.object('crate1')!.contents.single.count, 2);
    final count = row('count:coins') as NumberRow;
    count.step(1);
    expect(c.design.object('crate1')!.contents.single.count, 3);
    await (row('putTyped') as ActionRow).run(_FakeContext());
    expect(c.design.object('crate1')!.contents.last.name, 'Hello there');
    (row('out:coins') as ActionRow).run(_FakeContext());
    expect(c.design.object('crate1')!.contents.map((i) => i.id), [
      'hello_there',
    ]);
    // The note: its text.
    c.pickThing('lgNote1');
    await (row('text') as ActionRow).run(_FakeContext());
    expect(c.design.object('lgNote1')!.text, 'Hello there');
    // Every state at the end, the door's too.
    expect(rowKey(rows().last), 'every:door1');
  });
}

class _FakeContext extends Fake implements BuildContext {}
