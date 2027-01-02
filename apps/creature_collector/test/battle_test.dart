import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/types.dart';
import 'package:creature_collector/src/world/clock.dart';
import 'package:flutter_test/flutter_test.dart';

int at(Monster m, String move) => m.moveIds.indexOf(move);

/// A test player: always its hardest hit.
int hardest(Battle b) => b.usable(Side.mine).reduce((x, y) {
  final m = b.monster(Side.mine), o = b.monster(Side.theirs);
  double worth(int i) {
    final v = moves[m.moveIds[i]]!;
    return v.power *
        strength(v.element, o.kind.elements) *
        (m.kind.elements.contains(v.element) ? 1.5 : 1);
  }

  return worth(y) > worth(x) ? y : x;
});

void main() {
  test('seventeen types, and the well-known strengths', () {
    expect(Element.values, hasLength(17));
    expect(strength(.fire, [.grass]), 2);
    expect(strength(.water, [.fire]), 2);
    expect(strength(.grass, [.water]), 2);
    expect(strength(.fire, [.water]), 0.5);
    expect(strength(.electric, [.ground]), 0);
    expect(strength(.normal, [.ghost]), 0);
    expect(strength(.ice, [.dragon, .flying]), 4);
    expect(strength(.grass, [.grass, .poison]), 0.25);
    expect(strength(.normal, [.fire]), 1);
    var strong = 0, weak = 0, none = 0;
    for (final a in Element.values) {
      for (final b in Element.values) {
        final k = strength(a, [b]);
        if (k == 2) strong++;
        if (k == 0.5) weak++;
        if (k == 0) none++;
      }
    }
    expect((strong, weak, none), (46, 57, 7));
  });

  test('every row holds together', () {
    for (final k in kinds.values) {
      expect(k.elements.length, inInclusiveRange(1, 2));
      for (final (_, m) in k.learns) {
        expect(moves, contains(m), reason: k.name);
      }
    }
    for (final m in moves.values) {
      expect(
        m.strikes || m.shift != null || m.leaves != null || m.odd != null,
        true,
        reason: m.name,
      );
    }
    for (final p in partners) {
      final m = Monster(p, 5);
      expect(m.moveIds, hasLength(4));
      // The rival's is the stronger type of the two.
      final mine = m.kind.elements, his = kinds[beats(p)]!.elements;
      expect(strength(his.first, mine), 2, reason: p);
      expect(strength(mine.first, his), 0.5, reason: p);
    }
  });

  test('damage goes by level, numbers, type and luck', () {
    final cat = Monster('fireCat', 5), shroom = Monster('poisonMushroom', 5);
    int by(
      String move,
      Monster a,
      Monster d, {
      int roll = 255,
      bool c = false,
    }) => damage(
      a,
      d,
      moves[move]!,
      attack: 10,
      defence: 10,
      roll: roll,
      critical: c,
    );
    expect(by('claw', cat, shroom), 5); // (4 x 40 / 50) + 2
    expect(by('cinder', cat, shroom), 14); // half as much again, twice over
    expect(by('creeper', shroom, cat), 3);
    expect(by('cinder', cat, shroom, roll: 217), 11);
    expect(by('claw', cat, shroom, c: true), 8);
  });

  test('the faster goes first; slowed or paralysed it does not', () {
    Side first(void Function(Monster mine) f) {
      final mine = Monster('fireCat', 5);
      f(mine);
      for (var seed = 0; ; seed++) {
        mine.rest();
        f(mine);
        final b = Battle(mine, Monster('waterCrab', 5), seed: seed);
        final h = b.turn(0, theirs: 0).first;
        if (h is Used) return h.side;
      }
    }

    expect(first((_) {}), Side.mine);
    expect(first((m) => m.status = Status.paralysed), Side.theirs);
  });

  test('numbers step up and down, and no further than six', () {
    final b = Battle(
      Monster('fireCat', 50, knows: ['claw', 'hiss']),
      Monster('waterCrab', 50, knows: ['pinch', 'shellUp']),
      seed: 1,
    );
    final crab = b.monster(Side.theirs);
    final all = <Happening>[];
    for (var i = 0; i < 7; i++) {
      all.addAll(b.turn(at(b.monster(Side.mine), 'hiss'), theirs: 1));
      crab.hp = crab.maxHp;
    }
    expect(b.step(Side.theirs, Stat.attack), -6);
    expect(b.step(Side.theirs, Stat.defence), 6);
    expect(all.whereType<NoUse>(), hasLength(2));
  });

  test('poison hurts each turn, and not a poison monster', () {
    for (var seed = 0; seed < 20; seed++) {
      final b = Battle(
        Monster('poisonMushroom', 5),
        Monster('waterCrab', 5),
        seed: seed,
      );
      final h = b.turn(at(b.monster(Side.mine), 'badSpores'), theirs: 1);
      final crab = b.monster(Side.theirs);
      if (h.whereType<Missed>().isNotEmpty) {
        expect(crab.status, null);
        continue;
      }
      expect(crab.status, Status.poisoned);
      // (Tucked in first or after, it still suffers once a turn.)
      final more = b.turn(0, theirs: 1).whereType<Hurt>();
      expect(more.where((x) => x.from == Status.poisoned), hasLength(1));
      final same = Battle(
        Monster('poisonMushroom', 5),
        Monster('poisonMushroom', 5),
        seed: seed,
      )..turn(1, theirs: 0);
      expect(same.monster(Side.theirs).status, null);
    }
  });

  test('asleep and frozen it cannot act; it wakes', () {
    final cat = Monster('fireCat', 5)..status = Status.frozen;
    var b = Battle(cat, Monster('waterCrab', 5), seed: 3);
    expect(b.turn(0, theirs: 1).whereType<Held>().single.side, Side.mine);
    cat
      ..rest()
      ..status = Status.asleep;
    b = Battle(cat, Monster('waterCrab', 5), seed: 3);
    expect(b.turn(0, theirs: 1).whereType<Freed>().single.side, Side.mine);
    expect(b.turn(0, theirs: 1).whereType<Used>(), hasLength(2));
  });

  test('used up, a move is gone; with none left it flails', () {
    final cat = Monster('fireCat', 5);
    for (var i = 0; i < 4; i++) {
      cat.left[i] = i == 0 ? 1 : 0;
    }
    final b = Battle(
      cat,
      Monster('waterCrab', 30, knows: ['pinch', 'shellUp']),
      seed: 4,
    );
    b.turn(0, theirs: 1);
    expect(b.usable(Side.mine), isEmpty);
    final h = b.turn(null, theirs: 1);
    expect(
      h.whereType<Used>().firstWhere((u) => u.side == Side.mine).move.name,
      'Flail',
    );
  });

  test('every fight with the rival ends, and either can win', () {
    final share = <String, double>{};
    for (final p in partners) {
      var won = 0, turns = 0;
      const n = 2000;
      for (var seed = 0; seed < n; seed++) {
        final b = Battle(
          Monster(p, 5),
          Monster(beats(p), 5),
          seed: seed,
          keen: false,
        );
        while (!b.over) {
          final out = b.turn(hardest(b));
          expect(b.turns, lessThan(300));
          if (b.over) expect(out.whereType<Fainted>(), isNotEmpty);
        }
        if (b.won == Side.mine) won++;
        turns += b.turns;
      }
      // ignore: avoid_print
      print(
        '$p: wins ${won * 100 ~/ n} in 100, ${(turns / n).toStringAsFixed(1)} '
        'turns',
      );
      share[p] = won / n;
    }
    expect(share.values, everyElement(inInclusiveRange(0.35, 0.85)));
  });

  test('the clock runs on from the time it was set to', () {
    var now = DateTime(2030, 5, 1, 22, 10);
    final c = GameClock(now: () => now)..set(7, 5);
    expect(c.said, '7:05 in the morning');
    now = now.add(const Duration(hours: 6, minutes: 30));
    expect(c.said, '1:35 in the afternoon');
    expect(c.hands.$1, closeTo((1 + 35 / 60) / 12, 1e-9));
    expect(GameClock(now: () => now, ahead: c.ahead).said, c.said);
    c.set(0, 0);
    expect(c.said, '12:00 at night');
    expect(c.daylight, 0);
    expect(GameClock.daylightAt(12), 1);
    expect(GameClock.daylightAt(6.5), inExclusiveRange(0, 1));
  });
}
