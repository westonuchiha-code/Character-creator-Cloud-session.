// Proof that ordinary monsters stay as they were: a line for every
// ready-made monster of TYPES (comma list; default: the kinds with rare
// colours) with a hash of its exported .glb, written to F. Run it before
// and after a change and compare the two files.
//
//   flutter test tool/rare_same_test.dart --dart-define=F=/tmp/now.txt \
//     --dart-define=TYPES=cat,dog
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  test('hashes', () {
    const types = String.fromEnvironment(
      'TYPES',
      defaultValue: 'cat,dog,scorpionCrab,spider,rat,mushroom,slime,fairy',
    );
    final o = StringBuffer();
    for (final k in types.split(',')) {
      for (final d in MonsterKit.of(k)!.presets) {
        for (final look in [FacetLook.clean, FacetLook.ps1]) {
          final glb = exportMonsterGlb(
            buildMonsterModel(MonsterKit.repair(d), look),
          );
          var h = 0xcbf29ce484222325;
          for (final b in glb) {
            h = ((h ^ b) * 0x100000001b3) & 0x7FFFFFFFFFFFFFFF;
          }
          o.writeln('$k ${d.name} ${look.name} ${glb.length} $h');
        }
      }
    }
    File(const String.fromEnvironment('F')).writeAsStringSync('$o');
  }, timeout: Timeout.none);
}
