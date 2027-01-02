import 'dart:math' as math;

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/scene/world_view.dart' show placeFiles;
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/things.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  final medicines = {
    for (final MapEntry(key: k, value: i) in items.entries)
      if (i.medicine && i.restores == 0) k: i,
  };

  test('each medicine does what it says to whoever needs it, no more', () {
    // (As HOW_IT_PLAYS.md has them.)
    expect(
      {
        for (final e in medicines.entries)
          if (e.value.holds == null) e.key: e.value.price,
      },
      {
        'potion': 300, 'betterPotion': 700, 'bestPotion': 1200, //
        'fullPotion': 2500, 'reviver': 1500, 'antidote': 100,
        'paralysisCure': 200, 'sleepCure': 250, 'burnCure': 250,
        'freezeCure': 250, 'fullCure': 600,
      },
    );
    for (final MapEntry(key: id, value: item) in medicines.entries) {
      for (final level in [5, 40, 100]) {
        for (final status in [null, ...Status.values]) {
          for (final left in [0, 1, 30, 100000]) {
            final m = Monster('waterCrab', level);
            m
              ..hp = math.min(left, m.maxHp)
              ..status = status;
            final had = m.hp, moves = [...m.left];
            final why = '$id at $level, $had of ${m.maxHp}, $status';
            if (!item.helps(m)) {
              // Nothing it could have done.
              if (item.revives) expect(m.up, true, reason: why);
              if (m.up && item.heals > 0) expect(had, m.maxHp, reason: why);
              if (m.up) expect(item.cures, isNot(contains(status)));
              continue;
            }
            final (:by, :rid, :said) = item.treat(m);
            expect(m.hp, had + by, reason: why);
            if (item.revives) {
              expect((had, m.hp, m.status), (0, m.maxHp ~/ 2, null));
            } else {
              expect(had, greaterThan(0), reason: why);
              expect(
                m.hp,
                math.min(m.maxHp, had + item.heals),
                reason: why, //
              );
              expect(m.status, item.cures.contains(status) ? null : status);
              expect(rid, item.cures.contains(status) ? status : null);
            }
            expect(m.left, moves);
            expect(said, startsWith('Water Crab '));
          }
        }
      }
    }
  });

  test('in a fight it takes your go, for the one out or another', () {
    for (final out in [true, false]) {
      final a = Monster('waterCrab', 9), b = Monster('fireCat', 9);
      final m = out ? a : b;
      m
        ..hp = 5
        ..status = Status.burned;
      final f = Battle(
        a,
        Monster('fireCat', 3),
        team: [a, b],
        seed: 2,
        wild: true, //
      );
      final did = f.give(items['burnCure']!, m);
      final t = did[1] as Treated;
      expect((t.monster, t.rid, t.by, t.hpNow), (m, Status.burned, 0, 5));
      expect(m.status, isNull);
      expect(did.length, greaterThan(2), reason: 'theirs has its go');
    }
    // One that is down comes back, and can be sent out.
    final a = Monster('waterCrab', 9), b = Monster('fireCat', 9)..hp = 0;
    final f = Battle(a, Monster('fireCat', 3), team: [a, b], seed: 2);
    f.give(items['reviver']!, b);
    expect(b.hp, b.maxHp ~/ 2);
    f.send(b);
    expect(f.monster(Side.mine), b);
  });

  test('money is written with its commas', () {
    expect([0, 999, 3000, 12345, 1234567].map(dollars), [
      r'$0',
      r'$999',
      r'$3,000',
      r'$12,345',
      r'$1,234,567',
    ]);
  });

  group('out of a fight', () {
    late Map<String, Place> places;
    setUpAll(() async {
      if (!haveExports) return;
      places = {
        for (final id in placeFiles)
          id: Place.read(id, await exported('$id.glb')),
      };
    });

    void press(World w, Wish wish) {
      w.advance(1 / 30, wish);
      for (var i = 0; i < 400; i++) {
        if (w.box case final Saying b when b.whole) break;
        if (w.box is! Saying && !w.acting && w.black == 0) break;
        w.advance(1 / 30, const Wish());
      }
    }

    void pick(World w, String word) {
      final b = w.box! as Choosing;
      b.chosen = b.choices.indexOf(word);
      expect(b.chosen, isNot(-1), reason: '$word in ${b.choices}');
      press(w, const Wish(use: true));
    }

    String says(World w) => (w.box! as Saying).page;
    void read(World w) {
      while (w.box is Saying) {
        press(w, const Wish(use: true));
      }
    }

    void open(World w) {
      press(w, const Wish(menu: true));
      pick(w, World.bag);
    }

    World some() {
      final w = World(places)..story.you = 'Nico';
      press(w, const Wish());
      return w;
    }

    test('used, of no use, and nobody to use it on', () {
      final w = some();
      open(w);
      Listing list() => w.box! as Listing;
      expect(list().choices, [World.closes]);
      expect(list().tells(0), 'The bag is empty.\nMoney: \$3,000');
      press(w, const Wish(back: true));
      expect(w.box, isNull);

      // The one in the bedroom computer.
      final Thing t = w.place.thing(computer)!;
      w.you
        ..x = t.x
        ..z = t.z + 0.9
        ..facing = math.pi;
      for (var i = 0; i < 12 && w.before?.name != computer; i++) {
        w.you.facing += math.pi / 6;
      }
      expect(w.before?.name, computer);
      press(w, const Wish(use: true));
      read(w);
      expect((w.team.bag['potion'], w.story.potionFound), (1, true));
      open(w);
      pick(w, 'Potion');
      pick(w, 'Use');
      expect(says(w), 'You have no monster to use it on.');
      read(w);
      expect(list().chosen, 0);
      press(w, const Wish(back: true));

      final a = Monster('waterCrab', 9), b = Monster('fireCat', 9)..hp = 2;
      w.team
        ..mine.addAll([a, b])
        ..put('ball', 2);
      open(w);
      pick(w, 'Potion');
      pick(w, 'Use');
      expect(list().rows.map((r) => r.what), ['Water Crab L9', 'Fire Cat L9']);
      pick(w, 'Water Crab L9');
      expect(says(w), 'It would have no effect.');
      read(w);
      expect(w.team.bag['potion'], 1);
      pick(w, 'Fire Cat L9');
      expect(says(w), 'Fire Cat got 20 health back.');
      expect((b.hp, w.team.bag['potion']), (22, null));
      read(w);
      // Back in the bag.
      expect(list().choices, ['Ball', World.closes]);
      pick(w, 'Ball');
      pick(w, 'Use');
      expect(says(w), 'That is for a fight with a wild monster.');
      expect(w.team.bag['ball'], 2);
    }, skip: haveExports ? false : noExports);

    test('thrown away: as many as you say, and only when sure', () {
      final w = some()
        ..team.put('ball', 12)
        ..team.put('potion');
      open(w);
      pick(w, 'Ball');
      pick(w, 'Toss');
      final n = w.box! as Counting;
      press(w, const Wish(down: true));
      expect(n.n, 12);
      press(w, const Wish(up: true));
      press(w, const Wish(up: true));
      press(w, const Wish(up: true));
      expect(n.n, 3);
      press(w, const Wish(use: true));
      expect((w.box! as Choosing).question, 'Throw away 3 of the Ball?');
      pick(w, 'No');
      expect(w.team.bag['ball'], 12);
      pick(w, 'Ball');
      pick(w, 'Toss');
      press(w, const Wish(down: true));
      press(w, const Wish(use: true));
      pick(w, 'Yes');
      read(w);
      expect(w.team.bag.keys, ['potion']);
      pick(w, 'Potion');
      pick(w, 'Toss');
      expect((w.box! as Choosing).question, 'Throw away the Potion?');
      pick(w, 'Yes');
      read(w);
      expect((w.box! as Listing).choices, [World.closes]);
    }, skip: haveExports ? false : noExports);
  });
}
