import 'dart:math';

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/wild.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many of [n] throws at such a one keep it.
int kept(Ball ball, {int hp = 1000, Status? status, int n = 4000}) {
  final item = items.values.firstWhere((i) => i.ball == ball);
  var got = 0;
  for (var i = 0; i < n; i++) {
    final m = Monster('fireCat', 5);
    m
      ..hp = min(hp, m.maxHp)
      ..status = status;
    final b = Battle(Monster('waterCrab', 5), m, seed: i, wild: true);
    final t = b.throwBall(item).first as Thrown;
    expect(t.kept, b.caught);
    expect(t.shakes, inInclusiveRange(0, 3));
    if (b.caught) got++;
  }
  return got;
}

void main() {
  test('what lives in the grass comes out as often as it should', () {
    final r = Random(1);
    for (final a in areas.values) {
      expect(a.lives, hasLength(10));
      var met = 0;
      final kindsMet = <(String, int), int>{};
      for (var i = 0; i < 40000; i++) {
        final m = a.step(r);
        if (m == null) continue;
        met++;
        kindsMet.update((m.kindId, m.level), (n) => n + 1, ifAbsent: () => 1);
      }
      expect(met / 40000, closeTo(a.often / 256, 0.01));
      for (final one in a.lives.toSet()) {
        var of = 0;
        for (final (i, l) in a.lives.indexed) {
          if (l == one) of += WildNumbers.share[i];
        }
        expect(kindsMet[one]! / met, closeTo(of / 256, 0.03), reason: '$one');
      }
      expect(kindsMet.keys.toSet(), a.lives.toSet());
    }
  });

  test('weaker, asleep, or a better ball: easier to catch', () {
    final whole = kept(Ball.basic), weak = kept(Ball.basic, hp: 1);
    expect(whole, greaterThan(0));
    expect(weak, greaterThan(whole * 2));
    expect(kept(Ball.basic, hp: 1, status: Status.asleep), greaterThan(weak));
    expect(kept(Ball.better, hp: 1), greaterThan(weak));
    expect(kept(Ball.best, hp: 1), greaterThan(kept(Ball.better, hp: 1)));
  });

  test('missed, it has its go; caught, the fight is over', () {
    for (var seed = 0; seed < 200; seed++) {
      final b = Battle(
        Monster('waterCrab', 5),
        Monster('fireCat', 3),
        seed: seed,
        wild: true,
      );
      final out = b.throwBall(items['ball']!);
      expect(b.over, b.caught);
      expect(out.length > 1, !b.caught);
      expect(b.won, isNull);
    }
  });

  test('the faster always gets away, the slower sooner or later', () {
    final fast = Battle(
      Monster('fireCat', 5),
      Monster('waterCrab', 3),
      seed: 1,
      wild: true, //
    );
    fast.flee();
    expect((fast.fled, fast.over), (true, true));
    var stayed = 0;
    for (var seed = 0; seed < 300; seed++) {
      final b = Battle(
        Monster('poisonMushroom', 2),
        Monster('fireCat', 9), //
        seed: seed,
        wild: true,
      );
      while (!b.over) {
        b.flee();
        if (!b.over) stayed++;
      }
    }
    expect(stayed, greaterThan(0));
  });

  test('yours down, another takes its place; none left, it is lost', () {
    for (var seed = 0; seed < 100; seed++) {
      final team = [Monster('fireCat', 2), Monster('waterCrab', 2)];
      final b = Battle(
        team.first,
        Monster('poisonMushroom', 12), //
        seed: seed,
        wild: true,
        team: team,
      );
      while (!b.over) {
        if (b.mustSend) {
          expect(team.where((m) => m.up), hasLength(1));
          b.send(team.last);
          expect(b.monster(Side.mine), team.last);
        } else {
          b.turn(b.usable(Side.mine).firstOrNull);
        }
      }
      if (b.won == Side.theirs) expect(team.any((m) => m.up), false);
    }
  });

  test('a potion heals no further than whole, and takes your go', () {
    final m = Monster('waterCrab', 5)..hp = 3;
    final b = Battle(m, Monster('fireCat', 2), seed: 4, wild: true);
    final out = b.give(items['potion']!, m);
    expect((out[1] as Treated).hpNow, min(23, m.maxHp));
    expect(out.length, greaterThan(2));
  });

  test('six come with you, the rest go to storage; the bag has its end', () {
    final t = Team();
    for (var i = 0; i < 6; i++) {
      expect(t.add(Monster('fireCat', 2)), true);
    }
    expect(t.add(Monster('waterCrab', 2)), false);
    expect((t.mine.length, t.storage.length), (6, 1));
    expect(t.put('ball', 99), true);
    expect(t.put('ball'), false);
    t.take('ball');
    expect(t.bag['ball'], 98);
    for (var i = 1; i < Team.kindsMost; i++) {
      expect(t.put('$i'), true);
    }
    expect(t.put('one more'), false);
  });
}
