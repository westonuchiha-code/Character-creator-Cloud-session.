import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:flutter_test/flutter_test.dart';

/// Has [m] beat a [kind] at [level], and gives what came of it.
(Battle, List<Happening>) beat(
  Monster m,
  String kind,
  int level, {
  bool wild = true,
  List<Monster>? team,
}) {
  final b = Battle(
    m,
    Monster(kind, level)..hp = 1,
    seed: 3,
    wild: wild,
    team: team ?? [m],
  );
  final out = <Happening>[];
  while (!b.over) {
    out.addAll(
      b.turn(m.moveIds.indexWhere((i) => moves[i]!.power > 0), theirs: 1),
    );
  }
  return (b, out);
}

void main() {
  test('levels take more and more, the old way', () {
    expect(Monster.learntAt(1), 0);
    expect((Monster.learntAt(5), Monster.learntAt(6)), (135, 179));
    expect((Monster.learntAt(16), Monster.learntAt(100)), (2535, 1059860));
    for (var n = 2; n < 100; n++) {
      expect(Monster.learntAt(n + 1), greaterThan(Monster.learntAt(n)));
    }
  });

  test('what a fight teaches; half as much again from a Warden', () {
    final (_, wild) = beat(Monster('waterCrab', 5), 'fireCat', 5);
    expect(wild.whereType<Learnt>().single.by, 65 * 5 ~/ 7);
    final (_, his) = beat(Monster('waterCrab', 5), 'fireCat', 5, wild: false);
    expect(his.whereType<Learnt>().single.by, 65 * 5 ~/ 7 * 3 ~/ 2);
    expect(his.whereType<Rose>().single.level, 6);
  });

  test('a level up: every number the same or more, the hurt stays', () {
    final m = Monster('fireCat', 5)..hp = 7;
    final hurt = m.maxHp - m.hp;
    final (b, out) = beat(m, 'poisonMushroom', 12, wild: false);
    final rose = out.whereType<Rose>().toList();
    expect(m.level, 5 + rose.length);
    expect(rose.length, greaterThan(1));
    expect(b.rose, {m});
    expect(
      [for (final (_, _, by) in rose.last.numbers) by >= 0],
      [
        for (var i = 0; i < 6; i++) true, //
      ],
    );
    expect(rose.last.numbers.first.$2, m.maxHp);
    final since = out.whereType<Hurt>().where((h) => h.side == Side.mine);
    expect(m.maxHp - m.hp, hurt + since.fold(0, (n, h) => n + h.by));
  });

  test('all who faced it and stand share; those who did not get nothing', () {
    final a = Monster('fireCat', 9),
        c = Monster('waterCrab', 9, knows: ['stare', 'pinch']);
    final idle = Monster('poisonMushroom', 9);
    final b = Battle(
      a,
      Monster('poisonMushroom', 6)..hp = 1,
      seed: 1,
      wild: true,
      team: [a, c, idle],
    );
    final out = b.send(c);
    while (!b.over) {
      out.addAll(b.turn(1, theirs: 1));
    }
    final got = out.whereType<Learnt>().toList();
    expect([for (final l in got) l.monster], [a, c]);
    expect([for (final l in got) l.by], [64 ~/ 2 * 6 ~/ 7, 64 ~/ 2 * 6 ~/ 7]);
    expect(idle.learnt, Monster.learntAt(9));
  });

  test('caught or run from, it teaches nothing', () {
    final m = Monster('fireCat', 9);
    final b = Battle(m, Monster('waterCrab', 2), wild: true, team: [m])..flee();
    expect(b.fled, true);
    expect(m.learnt, Monster.learntAt(9));
  });

  test('room for a move: known at once; a fifth waits to be asked about', () {
    final m = Monster('waterCrab', 5, knows: ['pinch', 'stare'])
      ..learnt = Monster.learntAt(6) - 1;
    final (b, out) = beat(m, 'fireCat', 2);
    expect(out.whereType<Knows>().single.move.name, 'Froth');
    expect(b.wants, isEmpty);
    expect(m.moveIds, ['pinch', 'stare', 'froth']);

    final full = Monster('waterCrab', 5)..learnt = Monster.learntAt(6) - 1;
    final had = [...full.moveIds];
    final (b2, _) = beat(full, 'fireCat', 2);
    expect(b2.wants, [(full, 'froth')]);
    expect(full.moveIds, had);
    full.take('froth', 1);
    expect(full.moveIds, [had[0], 'froth', had[2], had[3]]);
    expect(full.left[1], moves['froth']!.uses);
  });

  test('each of the three changes at its level, for the better', () {
    for (final p in partners) {
      final (at, to) = kinds[p]!.becomes!;
      expect(Monster(p, at - 1).next, isNull);
      final m = Monster(p, at)..called = null;
      final was = [
        m.maxHp,
        m.attack,
        m.defence,
        m.speed,
        m.specialAttack,
        m.specialDefence,
      ];
      final knew = [...m.moveIds];
      m.hp -= 5;
      expect(m.next, to);
      m.change();
      expect((m.kindId, m.name, m.next), (to, kinds[to]!.name, null));
      final now = [
        m.maxHp,
        m.attack,
        m.defence,
        m.speed,
        m.specialAttack,
        m.specialDefence,
      ];
      for (var i = 0; i < 6; i++) {
        expect(now[i], greaterThan(was[i]));
      }
      expect(m.maxHp - m.hp, 5);
      expect(m.moveIds, knew);
    }
    final named = Monster('fireCat', 16)..called = 'Soot';
    named.change();
    expect(named.name, 'Soot');
  });

  test('every move and every change named is there', () {
    for (final k in kinds.values) {
      for (final (_, id) in k.learns) {
        expect(moves, contains(id));
      }
      if (k.becomes case (_, final to)) expect(kinds, contains(to));
    }
  });
}
