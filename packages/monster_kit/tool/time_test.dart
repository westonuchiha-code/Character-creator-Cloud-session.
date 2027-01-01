// How long builds of stone take (TYPE=slime; PAIR=true: two slots changed).
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  test('time', () {
    const type = String.fromEnvironment('TYPE', defaultValue: 'scorpionCrab');
    final kind = MonsterKit.of(type)!;
    final rows = <(int, String, int)>[];
    final made = [
      for (final d in kind.presets)
        if (d.parts['elementSkin'] == 'rockMade') d,
    ];
    void time(MonsterDesign d, String what) {
      final w = Stopwatch()..start();
      final m = buildMonsterModel(d, FacetLook.ps1);
      rows.add((w.elapsedMilliseconds, what, m.triangles));
    }

    for (final d in made) {
      time(d, 'warm');
    }
    rows.clear();
    for (final d in made) {
      time(d, d.name);
      for (final s in kind.slots) {
        if (s.id == 'elementSkin') continue;
        for (final o in s.options) {
          time(
            MonsterKit.repair(d.copyWith(parts: {...d.parts, s.id: o.id})),
            '${s.id}:${o.id}',
          );
        }
      }
    }
    final r = math.Random(5);
    for (var i = 0; i < 60; i++) {
      final d = MonsterKit.shuffle(made.first, null, i);
      time(
        MonsterKit.repair(
          d.copyWith(
            parts: {
              ...d.parts,
              'elementSkin': 'rockMade',
              'elementParts': const [
                'none',
                'rockGeodes',
                'rockCrystalAll',
                'rockGold',
                'rockSlabs', //
                'waterAll',
              ][r.nextInt(6)],
            },
          ),
        ),
        'shuffle $i',
      );
    }
    final ms = [for (final e in rows) e.$1]..sort();
    // ignore: avoid_print
    print(
      'T ${rows.length} builds, half under ${ms[ms.length ~/ 2]} ms, nine in '
      'ten under ${ms[ms.length * 9 ~/ 10]}, worst ${ms.last}',
    );
    rows.sort((a, b) => b.$1 - a.$1);
    for (final e in rows.take(14)) {
      // ignore: avoid_print
      print('T ${e.$1} ms ${e.$2} ${e.$3} triangles');
    }
    for (final e in rows.where((e) => made.any((d) => d.name == e.$2))) {
      // ignore: avoid_print
      print('T ready-made ${e.$1} ms ${e.$2}');
    }
  }, timeout: Timeout.none);
}
