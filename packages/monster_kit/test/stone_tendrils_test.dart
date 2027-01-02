// The stone slime whose tendrils curled past each other, ready for battle, and
// stayed caught in each other through its blows: each keeps to its own side
// now, in the file as in the model.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'slime_checks.dart';
import 'stone_slime_checks.dart';
import 'stone_slime_sweep.dart' show everyStone;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('two tendrils of a stone pyramid never curl past each other', () async {
    final d = everyStone().firstWhere((d) => d.name == 'pyramid/angry/maw');
    final m = buildMonsterModel(d, FacetLook.ps1);
    final glb = await loadGltfModel(exportMonsterGlb(m), name: d.name);
    // (The ends of the two across from each other, left and right.)
    const left = 'stone35', right = 'stone38';
    expect(m.joint(left).bind.x - m.joint(right).bind.x, greaterThan(1));
    for (final id in const ['battleIdle', 'bodySlam', 'splash', 'swellUp']) {
      final c = m.clip(id)!;
      for (var i = 0; i < c.times.length; i++) {
        final w = clipWorld(m, c, i);
        final off = w[left]!.getTranslation().x - w[right]!.getTranslation().x;
        expect(off, greaterThan(0.2), reason: '$id $i');
      }
      // (The same keys in its file.)
      for (final j in const [left, right]) {
        final read = glb.animations[id]!.channels.singleWhere(
          (q) => q.target.name == j && q.path == AnimPath.translation,
        );
        final at = c.places[j]!;
        expect(read.values.length, at.length, reason: '$id $j');
        for (var i = 0; i < at.length; i++) {
          expect(read.values[i], closeTo(at[i], 1e-4), reason: '$id $j');
        }
      }
    }
    expect(stonesIn(d, d.name), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
