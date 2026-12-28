import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Arms hung by hand take the shoulders' helper bones with them, just as a
/// clip does: both stand at the same share of the arm's turn.
void main() {
  test('hung arms turn the shoulder helpers as the clips do', () async {
    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.dressed(name: sex.label, sex: sex);
      final e = exportRealisticBody(d, picture: 64, faces: false);
      final m = await loadGltfModel(e.glb, name: 'm');
      final rest = {
        for (final a in ['upperArmL', 'upperArmR'])
          for (final (b, k) in [
            (a, 1.0),
            ('bend_${a}_50', 0.5),
            ('bend_${a}_75', 0.75),
          ])
            b: (m.node.find(b)!.rotation.clone(), k),
      };
      // (As the file is bound, the arms are out by the same angle for all.)
      final out = rest['upperArmL']!.$1.radians * 180 / 3.141592653589793;
      hangArms(m.node, out);
      for (final MapEntry(key: b, value: (was, _)) in rest.entries) {
        final now = m.node.find(b)!.rotation;
        for (var i = 0; i < 4; i++) {
          expect(now.storage[i], closeTo(was.storage[i], 1e-3), reason: b);
        }
      }
      hangArms(m.node, 8);
      for (final MapEntry(key: b, value: (_, k)) in rest.entries) {
        expect(
          m.node.find(b)!.rotation.radians * 180 / 3.141592653589793,
          closeTo(8 * k, 0.01),
          reason: b,
        );
      }
    }
  });
}
