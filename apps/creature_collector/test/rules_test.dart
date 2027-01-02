// Every kind of move and everything a monster can have with it, fought out.
import 'dart:math';

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/battle/telling.dart';
import 'package:creature_collector/src/battle/types.dart';
import 'package:flutter_test/flutter_test.dart';

Monster m(String kind, int level, List<String> knows, {String? held}) =>
    Monster(kind, level, knows: knows, held: held);

/// What came of the first fight (by its seed) in which [ok].
List<Happening> until(
  List<Happening> Function(int seed) play,
  bool Function(List<Happening>) ok,
) {
  for (var s = 0; s < 400; s++) {
    final h = play(s);
    if (ok(h)) return h;
  }
  fail('never');
}

bool said(List<Happening> h, Note n) =>
    h.whereType<Notes>().any((x) => x.what == n);

void main() {
  test(
    'any moves, anything held, any teams: it ends, and all of it is told',
    () {
      final ids = moves.keys.toList(), what = kinds.keys.toList();
      final held = [
        null,
        for (final MapEntry(:key, :value) in items.entries)
          if (value.holds != null) key,
      ];
      final used = <String>{}, notes = <Note>{};
      for (var seed = 0; seed < 6000; seed++) {
        final r = Random(seed);
        Monster any() => Monster(
          what[r.nextInt(what.length)],
          5 + r.nextInt(40),
          born: r.nextInt(65536),
          held: held[r.nextInt(held.length)],
          knows: ([...ids]..shuffle(r)).take(1 + r.nextInt(4)).toList(),
        );
        final mine = [any(), any()], theirs = [any(), any()];
        final b = Battle(
          mine.first,
          theirs.first,
          seed: seed,
          wild: seed.isEven,
          team: mine,
          others: seed.isEven ? const [] : [theirs.last],
          against: 'Warden',
        );
        var n = 0;
        while (!b.over) {
          expect(n++, lessThan(1500), reason: 'seed $seed');
          final now = b.monster(Side.mine);
          final can = b.usable(Side.mine);
          final h = b.mustSend
              ? b.send(mine.firstWhere((x) => x.up))
              : b.nextComes
              ? b.sendNext()
              : b.goesOn(Side.mine)
              ? b.turn(null)
              : b.canLeave(Side.mine) &&
                    r.nextInt(12) == 0 &&
                    mine.any((x) => x.up && x != now)
              ? b.send(mine.firstWhere((x) => x.up && x != now))
              : b.turn(can.isEmpty ? null : can[r.nextInt(can.length)]);
          for (final x in h) {
            for (final l in told(b, x)) {
              expect(l, isNot(contains('null')));
            }
            if (x is Used) used.add(x.move.name);
            if (x is Notes) notes.add(x.what);
          }
          for (final s in Side.values) {
            final x = b.monster(s);
            expect(x.hp, inInclusiveRange(0, x.maxHp));
            expect(x.left, everyElement(greaterThanOrEqualTo(0)));
          }
        }
        expect(b.won != null || b.fled, true);
      }
      expect(used, containsAll(moves.values.map((v) => v.name)));
      final missing = Note.values.toSet().difference(notes);
      // (What is only told where a game lets you try it.)
      expect(missing.difference({Note.noEscape, ..._byThings}), isEmpty);
    },
  );

  test('first to ready itself, then the blow; nothing reaches it below', () {
    final h = <Happening>[];
    final b = Battle(
      m('waterCrab', 30, ['burrow']),
      m('fireCat', 30, ['claw']),
      seed: 2,
    );
    h.addAll(b.turn(0));
    expect(said(h, Note.readies), true);
    expect(b.goesOn(Side.mine), true);
    h.addAll(b.turn(null));
    expect(h.whereType<Used>().map((u) => u.move.name), contains('Burrow'));
    expect(b.monster(Side.mine).left.single, moves['burrow']!.uses - 1);
  });

  test('sleeping it off: whole again, two turns gone', () {
    final a = m('waterCrab', 30, ['sleepOff', 'claw'])..hp = 9;
    final b = Battle(a, m('fireCat', 5, ['hiss']), seed: 1)..turn(0);
    expect((a.hp, a.status), (a.maxHp, Status.asleep));
    expect(b.turn(1).whereType<Held>(), isNotEmpty);
    expect(b.turn(1).whereType<Held>(), isNotEmpty);
    expect(b.turn(1).whereType<Freed>(), isNotEmpty);
  });

  test('braced, nothing gets through', () {
    for (var s = 0; s < 50; s++) {
      final a = m('fireCat', 20, ['guard']);
      final h = Battle(a, m('waterCrab', 50, ['brineJet']), seed: s).turn(0);
      expect(a.hp, a.maxHp);
      expect(said(h, Note.guarded), true);
    }
  });

  test('bad poison is worse each turn; thorns meet whoever comes', () {
    final v = m('waterCrab', 50, ['shellUp']);
    final b = Battle(
      m('poisonMushroom', 50, ['slowVenom', 'rootDown']),
      v,
      seed: 4,
    );
    while (v.status == null) {
      b.turn(0);
    }
    final by = [
      for (var i = 0; i < 3; i++)
        for (final h in b.turn(1).whereType<Hurt>())
          if (h.from != null) h.by,
    ];
    expect(by[1], greaterThan(by[0]));
    expect(by[2], greaterThan(by[1]));

    final next = m('fireCat', 30, ['claw']);
    final t = Battle(
      m('burningPanther', 60, ['thornField', 'claw']),
      m('fireCat', 5, ['hiss']),
      others: [next],
      seed: 1,
    )..turn(0);
    while (!t.nextComes) {
      t.turn(1);
    }
    expect(t.sendNext().whereType<Hurt>().single.cause, Cause.thorns);
  });

  test('rain is good for water, sun for fire', () {
    final a = Monster('waterCrab', 30), d = Monster('fireCat', 30);
    int by(Weather? w, String move) => damage(
      a,
      d,
      moves[move]!,
      attack: 50,
      defence: 50,
      weather: w, //
    );
    expect(by(Weather.rain, 'breaker'), greaterThan(by(null, 'breaker')));
    expect(by(Weather.sun, 'breaker'), lessThan(by(null, 'breaker')));
    expect(by(Weather.sun, 'coalBreath'), greaterThan(by(null, 'coalBreath')));
  });

  test('poison does nothing to steel, psychic nothing to dark', () {
    expect(strength(.poison, [.steel]), 0);
    expect(strength(.psychic, [.dark]), 0);
    expect(strength(.ghost, [.psychic]), 2);
    expect(strength(.bug, [.poison]), 0.5);
    expect(strength(.ice, [.fire]), 0.5);
  });

  test('girls and boys, rare ones, and what it was born with', () {
    final r = Random(1);
    var girls = 0, rare = 0;
    const n = 400000;
    for (var i = 0; i < n; i++) {
      final x = r.nextInt(65536);
      if ((x & 0xFFF) == 0xAAA && (x >> 12 & 2) != 0) rare++;
      if (i < 4000 && Monster('fireCat', 5, born: x).girl!) girls++;
    }
    expect(girls / 4000, closeTo(0.5, 0.03));
    expect(n / rare, inInclusiveRange(5000, 13000));
    expect(Monster('fireCat', 5, born: 0xAAAA).rare, true);
  });
}

/// Told only of things a monster has with it: tested once there are some.
final _byThings = items.values.any((i) => i.holds != null)
    ? <Note>{}
    : {Note.clings, Note.hurries, Note.ate, Note.mends};
