import 'dart:math' as math;

import 'package:battle_test/src/battle.dart';
import 'package:flutter_test/flutter_test.dart';

Fighter _f(
  String id,
  Side side, {
  int hp = 100,
  int speed = 10,
  int atk = 20,
}) => Fighter(
  id: id,
  name: id,
  side: side,
  maxHp: hp,
  maxMp: 20,
  attack: atk,
  magic: 15,
  defense: 5,
  speed: speed,
  skill: const Skill('Zap', 10, SkillKind.damage, 1.5),
);

void main() {
  test('turn order: fastest first, each living fighter once a round', () {
    final b = demoBattle(seed: 1);
    final seen = <String>{};
    final firstRound = b.round;
    var last = 999;
    while (b.round == firstRound) {
      final f = b.current!;
      expect(seen.add(f.id), isTrue, reason: '${f.id} twice in a round');
      // (Speed rolls add at most 3.)
      expect(f.speed, lessThanOrEqualTo(last + 3));
      last = f.speed;
      if (f.side == Side.party) {
        b.act(Command.defend);
      } else {
        b.enemyTurn();
      }
    }
    expect(seen.length, 6);
    expect(b.round, firstRound + 1);
  });

  test('the knocked out lose their turns', () {
    final a = _f('a', Side.party, speed: 30, atk: 200);
    final x = _f('x', Side.enemy, speed: 20);
    final y = _f('y', Side.enemy, speed: 10);
    final b = Battle([a], [x, y], seed: 2);
    expect(b.current, a);
    final o = b.act(Command.attack, y);
    expect(o.knockedOut, isTrue);
    expect(y.alive, isFalse);
    expect(b.current, x);
    b.enemyTurn();
    // y is skipped: a new round, a first again.
    expect(b.current, a);
    expect(b.round, 2);
  });

  test('damage: attack less defence, a little either way, never below 1', () {
    for (var seed = 0; seed < 40; seed++) {
      final a = _f('a', Side.party, speed: 30);
      final x = _f('x', Side.enemy, hp: 1000);
      final b = Battle([a], [x], seed: seed);
      final o = b.act(Command.attack, x);
      final base = 20 * 2.0 - 5;
      final hi = base * 1.1 * (o.critical ? 1.5 : 1);
      final lo = base * 0.9 * (o.critical ? 1.5 : 1);
      expect(o.amount, inInclusiveRange(lo.floor(), hi.ceil()));
      expect(x.hp, 1000 - o.amount);
    }
    final weak = _f('w', Side.party, speed: 30, atk: 1);
    final x = _f('x', Side.enemy);
    expect(Battle([weak], [x]).act(Command.attack, x).amount, 1);
  });

  test('defending halves the hurt until the defender acts again', () {
    final a = _f('a', Side.party, speed: 30);
    final x = _f('x', Side.enemy, hp: 1000, speed: 20, atk: 40);
    final b = Battle([a], [x], seed: 5);
    b.act(Command.defend);
    expect(a.defending, isTrue);
    final o = b.act(Command.attack, a);
    expect(o.blocked, isTrue);
    expect(o.amount, lessThanOrEqualTo(((40 * 2 - 5) * 1.1 * 1.5 / 2).ceil()));
    // Its next turn: the guard is down.
    expect(b.current, a);
    expect(a.defending, isFalse);
  });

  test('skills cost MP; a heal never goes past full; potions run out', () {
    final b = demoBattle(seed: 4);
    final bo = b.party.firstWhere((f) => f.id == 'bo');
    final juno = b.party.firstWhere((f) => f.id == 'juno');
    juno.hp = 300;
    final heal = bo.skill;
    final mp = bo.mp;
    // Play until Bo's turn.
    while (b.current != bo) {
      b.current!.side == Side.party ? b.act(Command.defend) : b.enemyTurn();
      juno.hp = math.max(juno.hp, 1);
    }
    juno.hp = juno.maxHp - 5;
    final o = b.act(Command.skill, juno);
    expect(o.heal, isTrue);
    expect(o.amount, 5);
    expect(juno.hp, juno.maxHp);
    expect(bo.mp, mp - heal.cost);
    // Potions.
    b.potions = 1;
    while (b.current?.side != Side.party) {
      b.enemyTurn();
    }
    expect(b.allowed(Command.item), isTrue);
    b.act(Command.item, b.current);
    expect(b.potions, 0);
    while (b.current?.side != Side.party) {
      if (b.end != null) return;
      b.enemyTurn();
    }
    expect(b.allowed(Command.item), isFalse);
  });

  test('a skill with too little MP is refused', () {
    final a = _f('a', Side.party, speed: 30)..mp = 3;
    final x = _f('x', Side.enemy);
    final b = Battle([a], [x]);
    expect(b.allowed(Command.skill), isFalse);
    expect(() => b.act(Command.skill, x), throwsStateError);
  });

  test('heals aim at friends, attacks at foes still standing', () {
    final b = demoBattle(seed: 1);
    final bo = b.party.firstWhere((f) => f.id == 'bo');
    expect(b.targetsFor(bo, Command.skill), b.party);
    expect(b.targetsFor(bo, Command.attack), b.enemies);
    b.enemies.first.hp = 0;
    expect(b.targetsFor(bo, Command.attack), b.enemies.skip(1).toList());
    expect(b.targetsFor(bo, Command.defend), [bo]);
  });

  test('win and loss', () {
    final a = _f('a', Side.party, speed: 30, atk: 500);
    final x = _f('x', Side.enemy);
    final b = Battle([a], [x]);
    expect(b.end, isNull);
    b.act(Command.attack, x);
    expect(b.end, BattleEnd.won);
    expect(b.current, isNull);

    final weak = _f('w', Side.party, hp: 10);
    final big = _f('big', Side.enemy, speed: 40, atk: 100);
    final l = Battle([weak], [big]);
    l.enemyTurn();
    expect(l.end, BattleEnd.lost);
  });

  test('the demo fight always ends, either way, with the enemies on auto', () {
    for (var seed = 0; seed < 30; seed++) {
      final b = demoBattle(seed: seed);
      final rng = math.Random(seed);
      var turns = 0;
      while (b.end == null && turns < 500) {
        final f = b.current!;
        if (f.side == Side.enemy) {
          b.enemyTurn();
        } else {
          final cmds = [
            for (final c in Command.values)
              if (b.allowed(c)) c,
          ];
          final c = cmds[rng.nextInt(cmds.length)];
          final ts = b.targetsFor(f, c);
          b.act(c, ts[rng.nextInt(ts.length)]);
        }
        turns++;
      }
      expect(b.end, isNotNull, reason: 'seed $seed');
    }
  });
}
