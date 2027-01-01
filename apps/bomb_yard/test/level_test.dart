import 'package:bomb_yard/src/sim/level.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final rules in levels) {
    test('${rules.name}: 2000 layouts keep its rules and can be finished', () {
      for (var seed = 0; seed < 2000; seed++) {
        final l = Level.shuffled(rules, seed);
        for (final s in Level.clear) {
          expect(l.at(s), Cell.floor, reason: 'seed $seed: start corner');
          expect(l.cores, isNot(contains(s)));
        }
        final reach = l.steps(Level.start);
        expect(l.at(l.exit), Cell.soft, reason: 'seed $seed');
        expect(l.hidden, isNot(contains(l.exit)));
        expect(reach, contains(l.exit));
        for (final s in l.hidden.keys) {
          expect(l.at(s), Cell.soft);
          expect(reach, contains(s));
        }
        for (final what in PowerUp.values) {
          expect(
            l.hidden.values.where((p) => p == what).length,
            rules.powerUps[what] ?? 0,
          );
        }
        expect(l.cores.length, rules.cores);
        for (final c in l.cores) {
          expect(Level.around(c).any(reach.containsKey), isTrue);
        }
        final first = l.steps(Level.start, throughCrates: false);
        for (final MapEntry(key: kind, value: n) in rules.enemies.entries) {
          expect(l.enemies.where((e) => e.kind == kind).length, n);
        }
        for (final e in l.enemies) {
          expect(reach[e.at], greaterThanOrEqualTo(6));
          expect(first, isNot(contains(e.at)));
        }
        expect({for (final e in l.enemies) e.at}.length, l.enemies.length);
      }
    });
  }

  test('the same number gives the same level, another a different one', () {
    final a = Level.shuffled(levels[2], 7), b = Level.shuffled(levels[2], 7);
    expect(a.cells, b.cells);
    expect(a.exit, b.exit);
    expect(a.enemies, b.enemies);
    expect(Level.shuffled(levels[2], 8).cells, isNot(a.cells));
  });
}
