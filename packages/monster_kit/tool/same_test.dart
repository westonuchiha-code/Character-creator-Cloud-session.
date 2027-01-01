import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:monster_kit/monster_kit.dart';

void main() {
  test('n', () {
    final o = StringBuffer();
    for (final k in ['scorpionCrab', 'slime']) {
      final kind = MonsterKit.of(k)!;
      final ps = [
        for (final d in kind.presets)
          if (d.parts['elementSkin'] == 'rockMade') d,
      ];
      final l = [
        for (final d in ps) ...[
          d,
          for (final s in kind.slots)
            if (const {
              'back',
              'plates',
              'claws',
              'tail',
              'tailTip',
              'legType',
              'jaws',
              'shell',
              'elementParts',
              'shape',
            }.contains(s.id))
              for (final op in s.options)
                MonsterKit.repair(d.copyWith(parts: {...d.parts, s.id: op.id})),
        ],
      ];
      for (final d in l) {
        final m = buildMonsterModel(d, FacetLook.ps1);
        num a = 0;
        for (final p in m.pieces) {
          var i = 0;
          for (final v in p.mesh.positions) {
            i = (i + 1) % 97;
            a += (v * 1e4).roundToDouble() * (i + 1);
          }
        }
        o.writeln(
          '${d.parts.entries.where((e) => ps.first.parts[e.key] != e.value)} ${m.triangles} ${a.toStringAsFixed(0)}',
        );
      }
    }
    File(const String.fromEnvironment('F')).writeAsStringSync('$o');
  }, timeout: Timeout.none);
}
