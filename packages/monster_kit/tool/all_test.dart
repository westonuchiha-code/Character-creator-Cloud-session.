// Every ready-made monster with a fingerprint of its .glb, to OUT=file, to
// compare two versions of the code.
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  test('all', () {
    final o = StringBuffer();
    for (final t in MonsterKit.types.values) {
      for (final d in [t.start, ...t.presets]) {
        final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
        var h = 0xcbf29ce484222325;
        final glb = exportMonsterGlb(m);
        for (final b in glb) {
          h = (h ^ b) * 0x100000001b3;
        }
        o.writeln('${t.id}|${d.name}|${m.triangles}|${glb.length}|$h');
      }
    }
    File(Platform.environment['OUT']!).writeAsStringSync('$o');
  }, timeout: Timeout.none);
}
