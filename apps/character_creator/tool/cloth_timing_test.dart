// Timings for the cloth (docs/cloth_design.md): how long a character's
// game export takes and how big it is, and what posing and skinning one
// frame of a move costs on the stage, for a few outfits.
//
//   cd apps/character_creator && flutter test tool/cloth_timing_test.dart
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final outfits = [
    ('plain', junoDesign),
    ('long coat', junoDesign.copyWith(outer: 'coat_long', outerOpen: false)),
    ('long skirt', junoDesign.copyWith(bottom: 'skirt_long_flowy')),
  ];
  test('export and stage timings', () async {
    for (final (name, d) in outfits) {
      final job = (d.toJson(), FacetLook.ps1.index);
      final sw = Stopwatch()..start();
      final bytes = facetGlbJob(job);
      final ms = sw.elapsedMilliseconds;
      final model = buildModelJob(job);
      final c = await instantiateFacet(model);
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      final frame = <String, double>{};
      for (final id in ['run', 'kneel', 'ropeClimb']) {
        final clip = buildClip(moveById(id)!, rig);
        // (warm up)
        for (var k = 0; k < 10; k++) {
          restPose(rig);
          clip.apply(k / 30);
          updateSkins(c.root);
        }
        final s = Stopwatch()..start();
        const n = 120;
        for (var k = 0; k < n; k++) {
          restPose(rig);
          clip.apply((k / 30) % clip.duration);
          updateSkins(c.root);
        }
        frame[id] = s.elapsedMicroseconds / n / 1000;
      }
      c.dispose();
      // ignore: avoid_print
      print(
        '$name: game export $ms ms, ${(bytes.length / 1024).round()} KB; '
        'stage frame (pose + skins) '
        '${frame.entries.map((e) => '${e.key} ${e.value.toStringAsFixed(2)} ms').join(', ')}',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
