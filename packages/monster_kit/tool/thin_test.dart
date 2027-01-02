import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/scorpion_crab/stone.dart';
import 'package:monster_kit/src/scorpion_crab/rig.dart';
import 'package:monster_kit/src/scorpion_crab/spec.dart';

void main() {
  test('thin', () {
    final kind = MonsterKit.of('scorpionCrab')!;
    final start = kind.presets.firstWhere((d) => d.name == 'Stone Scorpion');
    for (final more in const [
      {'elementParts': 'none'},
      {'elementParts': 'rockGeodes'},
      {'back': 'spiral'},
    ]) {
      final d = MonsterKit.repair(
        start.copyWith(parts: {...start.parts, ...more}),
      );
      final s = ScorpionCrabSpec(d), rig = ScorpionCrabRig(s);
      final (_, each) = stoneParts(s, rig, most: 2850);
      final rows = <(double, String)>[];
      for (final (i, (j, q)) in each.indexed) {
        var thin = double.infinity;
        final c = q.corners.toList();
        for (final (_, k) in q.faces) {
          final lo = c.fold(double.infinity, (m, p) => math.min(m, k.n.dot(p)));
          thin = math.min(thin, k.d - lo);
        }
        final mid = c.reduce((a, b) => a + b) / c.length.toDouble();
        final wide = c.fold(0.0, (m, p) => math.max(m, (p - mid).length)) * 2;
        rows.add((
          thin / wide,
          '$i $j thin ${(thin / s.u).toStringAsFixed(4)} '
              'wide ${(wide / s.u).toStringAsFixed(3)} at ${(mid / s.u)} '
              'faces ${q.faces.length}',
        ));
      }
      rows.sort((a, b) => a.$1.compareTo(b.$1));
      // ignore: avoid_print
      print(
        '$more ${each.length}\n${rows.take(9).map((r) => '${r.$1.toStringAsFixed(3)} ${r.$2}').join('\n')}',
      );
    }
  });
}
