// No stone stands in an eye of a body made out of stones, nor up in front of
// it: every eyes, on every shell, as made, smallest and biggest, in every
// move.
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'stone_clip_checks.dart';

void main() {
  final kind = MonsterKit.of('scorpionCrab')!;
  final start = kind.presets.firstWhere((d) => d.name == 'Stone Scorpion');
  MonsterDesign but(Map<String, String> parts, [Map<String, double>? sizes]) =>
      MonsterKit.repair(
        start.copyWith(
          parts: {...start.parts, ...parts},
          sizes: {...start.sizes, ...?sizes},
        ),
      );
  Map<String, double> all(double Function(MonsterSlider s) of) => {
    for (final s in kind.sliders) s.id: of(s),
  };

  test('the ready-made stone scorpion has its two eyes, and no more', () {
    final s = ScorpionCrabSpec(MonsterKit.repair(start));
    expect(s.eyeKind, 'scorpion');
    expect(s.eyes, hasLength(2));
  });

  final backs = kind.slot('back')!.options;
  var n = 0;
  for (final e in kind.slot('eyes')!.options) {
    test('no stone in any eye: ${e.label}', () {
      final bad = <String>[];
      for (final h in kind.slot('shell')!.options) {
        for (final size in const ['as made', 'smallest', 'biggest']) {
          final back = backs[n++ % backs.length].id;
          final r = walkStones(
            but(
              {'eyes': e.id, 'shell': h.id, 'back': back},
              switch (size) {
                'smallest' => all((s) => s.min),
                'biggest' => all((s) => s.max),
                _ => null,
              },
            ),
            every: 6,
            eyesOnly: true,
          );
          if (StoneReport.worst(r.eyes) < 0.02) continue;
          final w = r.eyes.entries.reduce(
            (a, b) => a.value.far > b.value.far ? a : b,
          );
          bad.add(
            '${e.id} ${h.id}/$back $size: ${w.key} '
            '${w.value.far.toStringAsFixed(2)} ${w.value.when}',
          );
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
