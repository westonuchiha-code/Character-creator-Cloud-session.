import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/battle/wild.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

/// Giving, taking, teaching and changing, from the menu.
void main() {
  test('what is in the bag does what it says, and is gone for it', () async {
    final v = await WorldView.load(exported);
    final w = v.world
      ..story.momCalled = true
      ..goTo('lab_inside', 'start_0')
      ..picked('fireCat')
      ..story.won = true;
    void press(Wish wish) {
      for (var i = 0; w.black > 0 && i < 90; i++) {
        w.advance(1 / 30, const Wish());
      }
      w.advance(1 / 30, wish);
    }

    void pick(String what) {
      final b = w.box! as Choosing;
      final at = b.choices.indexWhere((c) => c.startsWith(what));
      expect(at, isNot(-1), reason: '$what of ${b.choices}');
      b.chosen = at;
      press(const Wish(use: true));
    }

    List<String> read() {
      final all = [...(w.box! as Saying).pages];
      for (var i = 0; w.box is Saying && i < 60; i++) {
        press(const Wish(use: true));
      }
      return all;
    }

    void bag(String thing, String does) {
      w.box = null;
      press(const Wish(menu: true));
      pick(World.bag);
      pick(items[thing]!.name);
      pick(does);
    }

    final m = w.team.mine.first;
    w.team
      ..put('fastWatch')
      ..put('luckyDice')
      ..put('floppy_headbutt', 2)
      ..put('disc_frostBeam')
      ..put('battery');

    // Given; another for it: the first is back in the bag.
    bag('fastWatch', 'Give');
    pick(m.name);
    expect(read(), ['${m.name} has the Fast Watch now.']);
    expect((m.held, w.team.bag['fastWatch']), ('fastWatch', null));
    bag('luckyDice', 'Give');
    pick(m.name);
    expect(read().first, 'You took back the Fast Watch.');
    expect((m.held, w.team.bag['fastWatch']), ('luckyDice', 1));
    // Taken back.
    w.box = null;
    press(const Wish(menu: true));
    pick(World.mine);
    pick(m.name);
    pick('Take');
    read();
    expect((m.held, w.team.bag['luckyDice']), (null, 1));

    // Taught, for one it had; the disk is used up.
    final had = [...m.moveIds];
    bag('floppy_headbutt', 'Use');
    pick(m.name);
    if (had.length == Monster.movesMost) {
      (w.box! as Choosing).chosen = 1;
      press(const Wish(use: true));
    }
    read();
    expect(m.moveIds, contains('headbutt'));
    expect(w.team.bag['floppy_headbutt'], 1);
    // Nothing for one that can't, or that knows it.
    bag('floppy_headbutt', 'Use');
    pick(m.name);
    expect(read().single, contains('knows it already'));
    bag('disc_frostBeam', 'Use');
    pick(m.name);
    expect(read().single, contains("can't learn"));
    expect(w.team.bag['disc_frostBeam'], 1);

    // One that changes with a thing, and one that does not.
    w.team.mine.add(Monster('scruffyTerrier', 8));
    bag('battery', 'Use');
    pick(m.name);
    read();
    expect(w.team.bag['battery'], 1);
    w.team.mine.last.held = 'statuette';
    bag('battery', 'Use');
    pick('Scruffy Terrier');
    read();
    expect(w.team.mine.last.kindId, 'scruffyTerrier');
    w.team.mine.last.held = null;
    bag('battery', 'Use');
    pick('Scruffy Terrier');
    read();
    expect(w.team.mine.last.kindId, 'lightningHound');
    expect(w.team.bag['battery'], null);
    expect(w.journal.caught, contains('lightningHound'));
    expect(w.box, isA<Looking>());
  }, skip: haveExports ? false : noExports);

  test('others come out at night', () {
    final a = areas['road_1']!;
    final day = {for (final (k, _) in a.lives) k};
    final night = {for (final (k, _) in a.atNight) k};
    expect(night.difference(day).length, greaterThan(4));
    expect(day.difference(night).length, greaterThan(4));
  });
}
