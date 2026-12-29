// The Room Creator's pits and joined ledges as the editor makes them:
// adding a pit or a pool where the cursor is, every row that changes one,
// stairs down, stairs from deck to deck, what is refused and why, and
// undo.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

List<PageRow> _rows(RoomController c) => roomCategories
    .firstWhere((x) => x.id == 'room')
    .rows(RoomCtx(c, onHold: (_) {}));

T _row<T extends PageRow>(RoomController c, String id) =>
    _rows(c).whereType<T>().firstWhere((r) => r.id == id);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  RoomController room() => RoomController(
    const RoomDesign(name: 'R', width: 20, depth: 16, height: 4),
  );

  test('a pit goes where the cursor is, and undo fills it again', () {
    final c = room();
    c.cursorX = 12;
    c.cursorZ = 9;
    expect(c.addPit(), isTrue);
    final p = c.design.pits.single;
    expect(p.covers(12, 9), isTrue);
    expect(p.lands, 'floor');
    c.undo();
    expect(c.design.pits, isEmpty);
    c.redo();
    expect(c.design.pits.single, p);
    expect(c.addPit(liquid: PitLiquid.water), isTrue);
    expect(c.design.pits.last.lands, 'water');
    expect(c.design.pits.last.touches(p), isFalse);
  });

  test('every row changes what it says', () {
    final c = room()
      ..cursorX = 10
      ..cursorZ = 8
      ..addPit();
    String id() => c.design.pits.single.id;
    RoomPit pit() => c.design.pits.single;
    void number(String key, double v, Object Function() now, Object want) {
      _row<NumberRow>(c, '$key:${id()}').onChanged(v);
      expect(now(), want, reason: '$key (${c.problem})');
    }

    number('pitX', 5, () => pit().x, 5);
    number('pitZ', 3, () => pit().z, 3);
    number('pitW', 6, () => pit().width, 6);
    number('pitD', 8, () => pit().depth, 8);
    number('pitDeep', 3.52, () => pit().deep, 3.5);
    c.addPitStairs(id());
    expect(pit().stairs, isEmpty, reason: 'too deep for its length');
    expect(c.problem, contains('too short'));
    number('pitDeep', 1.5, () => pit().deep, 1.5);
    expect(c.addPitStairs(id()), isTrue);
    expect(pit().stairs.length, 1);
    final s = pit().stairs.single.id;
    _row<NumberRow>(c, 'pitStairW:$s').onChanged(1);
    expect(pit().stairs.single.width, 1);
    _row<NumberRow>(c, 'pitStairAt:$s').onChanged(8);
    expect(pit().stairs.single.at, 8);
    _row<ChoiceRow>(
      c,
      'pitStairSide:$s',
    ).choices.firstWhere((x) => x.label == RoomWall.back.label).pick();
    expect(pit().stairs.single.side, RoomWall.back);

    _row<ChoiceRow>(
      c,
      'pitLiquid:${id()}',
    ).choices.firstWhere((x) => x.label == 'Water').pick();
    expect(pit().liquid, PitLiquid.water);
    number('pitLevel', 0.2, () => pit().level, 0.2);
    _row<ColourRow>(c, 'pitColour:${id()}').onPick(0xFF123456);
    expect(pit().colour, 0xFF123456);
    // Shallower than its water's surface was: the surface goes down with
    // it, never under its floor.
    number('pitLevel', 1.4, () => pit().level, 1.4);
    number('pitDeep', 0.5, () => pit().deep, 0.5);
    expect(pit().level, lessThan(0.5));

    for (final (key, now) in [
      ('pitWalls', () => pit().walls),
      ('pitFloor', () => pit().floor),
    ]) {
      final choices = _row<ChoiceRow>(c, '$key:${id()}').choices;
      expect(choices.length, greaterThan(10));
      choices[5].pick();
      expect(now(), isNotNull, reason: key);
      _row<ChoiceRow>(c, '$key:${id()}').choices.first.pick();
      expect(now(), isNull, reason: key);
    }
    for (final e in PitEdge.values) {
      _row<ChoiceRow>(
        c,
        'pitEdge:${id()}',
      ).choices.firstWhere((x) => x.label == e.label).pick();
      expect(pit().edge, e);
    }
    _row<ChoiceRow>(c, 'pitEdge:${id()}').choices.first.pick();
    _row<ColourRow>(c, 'pitEdgeColour:${id()}').onPick(0xFF2A9D8F);
    expect(pit().edgeColour, 0xFF2A9D8F);

    _row<SwitchRow>(c, 'pitBottomless:${id()}').onChanged(true);
    expect(pit().bottomless, isTrue);
    expect(pit().stairs, isEmpty);
    expect(pit().lands, 'fall');
    // What it all was goes into the file.
    expect(RoomDesign.fromJson(c.design.toJson()), c.design);
  });

  test('refused with the reason; the room left as it was', () {
    final c = room()
      ..cursorX = 4
      ..cursorZ = 4
      ..addPit();
    final (d, _) = placeObject(c.design, 'avChest', 12, 8, 0);
    c.set(d!);
    final before = c.design;
    final p = before.pits.single;
    expect(c.changePit(p.copyWith(x: 11, z: 7)), isFalse);
    expect(c.problem, 'Something stands there');
    expect(c.design, before);
    // Its chest stays: a new pit goes beside it.
    c
      ..cursorX = 12
      ..cursorZ = 8;
    expect(c.addPit(), isTrue);
    expect(c.design.objects.length, 1);
    // Not outdoors.
    final yard = RoomController(yardSample);
    expect(yard.addPit(), isFalse);
    expect([for (final r in _rows(yard)) r.id], isNot(contains('addPit')));
  });

  test('stairs join a deck to the lower one beside it', () {
    final c = RoomController(
      const RoomDesign(
        name: 'R',
        width: 20,
        depth: 20,
        height: 8,
        decks: [
          RoomDeck(id: 'low', x: 0, z: 8, width: 20, depth: 12, height: 1.6),
          RoomDeck(id: 'high', x: 0, z: 0, width: 20, depth: 8, height: 3.2),
        ],
      ),
    );
    expect(c.addStairs('high'), isTrue);
    expect(c.design.deck('high')!.stairs.single.base, 1.6);
    // The lower deck raised: the stairs come down to it still.
    _row<NumberRow>(c, 'deckH:low').onChanged(2.0);
    expect(c.design.deck('low')!.height, 2.0);
    expect(c.design.deck('high')!.stairs.single.base, 2.0);
    final heads = [for (final r in _rows(c).whereType<HeadingRow>()) r.label];
    expect(heads.where((h) => h.contains('down to a deck')).length, 1);
    c.undo();
    expect(c.design.deck('high')!.stairs.single.base, 1.6);
  });

  test('a room up to 30 m high, with more than four decks', () {
    final c = RoomController(
      const RoomDesign(name: 'R', width: 40, depth: 40, height: 4),
    );
    _rows(c)
        .whereType<NumberRow>()
        .firstWhere((r) => r.label == 'Height')
        .onChanged(30);
    expect(c.design.height, 30);
    for (var i = 0; i < 8; i++) {
      expect(c.addDeck(), isTrue, reason: '$i');
    }
    final id = c.design.decks.last.id;
    _row<NumberRow>(c, 'deckH:$id').onChanged(20);
    expect(c.design.decks.last.height, 20);
  });

  group('a walled yard', () {
    void space(RoomController c, String label) => _row<ChoiceRow>(
      c,
      'space',
    ).choices.firstWhere((x) => x.label == label).pick();
    String on(RoomController c) => _row<ChoiceRow>(
      c,
      'space',
    ).choices.singleWhere((x) => x.selected).label;

    test('chosen, its sky set, and back', () {
      final c = room()..addPit();
      expect(on(c), 'Indoors');
      space(c, 'Walled yard');
      expect(on(c), 'Walled yard');
      expect(c.design.openSky, isTrue);
      expect(c.design.pits, hasLength(1));
      _row<ChoiceRow>(
        c,
        'time',
      ).choices.firstWhere((x) => x.label == DayTime.dusk.label).pick();
      expect(c.design.time, DayTime.dusk);
      expect(c.design.skyFade, isNotNull);
      _row<ChoiceRow>(c, 'sky').choices.first.pick();
      expect(c.design.time, isNull);
      final ids = [for (final r in _rows(c)) r.id];
      expect(ids, containsAll(['sky', 'horizon', 'rough', 'crumbled']));
      for (final gone in ['fence', 'snow', 'vaulted', 'finish:Ceiling']) {
        expect(ids, isNot(contains(gone)));
      }
      space(c, 'Outdoors');
      expect((c.design.outdoor, c.design.openSky), (true, false));
      c.undo();
      expect(on(c), 'Walled yard');
      space(c, 'Indoors');
      expect(on(c), 'Indoors');
      expect(c.design.hasSky, isFalse);
    });

    test('what hung from the ceiling goes, and is said', () {
      final lamp = roomObjects.firstWhere((t) => t.mount == RoomMount.ceiling);
      final (d, _) = placeObject(room().design, lamp.id, 4, 4, 0);
      final c = RoomController(d!);
      space(c, 'Walled yard');
      expect(c.design.objects, isEmpty);
      c.undo();
      expect(c.design.objects, hasLength(1));
    });
  });
}
