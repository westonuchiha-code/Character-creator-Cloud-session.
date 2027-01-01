import 'dart:math' as math;
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () {
    for (final (name, d) in equipBases) {
      final rig = facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true);
      final c = bakeGlbClip('sadKneel', rig);
      for (final j in ['lowerArmL','upperArmL']) {
        final r = c.rotations[j]!; var best = 0.0, at = 0;
        for (var i = 1; i < r.length ~/ 4; i++) {
          var dot = 0.0; for (var a = 0; a < 4; a++) { dot += r[i*4+a]*r[i*4-4+a]; }
          final t = 2*math.acos(dot.abs().clamp(0.0,1.0))*180/math.pi;
          if (t > best) { best = t; at = i; }
        }
        print('SK $name $j ${best.toStringAsFixed(0)} deg at ${(at/30).toStringAsFixed(2)}');
      }
    }
  });
}
