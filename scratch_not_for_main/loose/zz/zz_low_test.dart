import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_dance.dart' show dancePlants;
import 'package:character_creator/src/moves_picker.dart' show rigOf;
import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('low', () async {
    for (final d in [junoDesign, keiDesign]) {
      final c = await instantiateFacet(FacetModel.build(d.toSpec(), FacetLook.ps1));
      final rig = rigOf(c);
      for (final (id, ts) in [('fallKneesHands', [0.7, 0.9, 1.0, 1.3, 1.9]), ('fallBuckle', [1.0, 1.3, 1.6, 2.0]), ('sadKneel', [5.0, 6.8, 7.5, 7.9])]) {
        final m = moveById(id)!, clip = buildClip(m, rig);
        for (final t in ts) {
          restPose(rig); clip.apply(t < m.duration ? t : m.duration - .01); updateSkins(c.root);
          final low = <String, double>{};
          for (final n in c.root.children) {
            final mesh = n.mesh, skin = n.skin; if (mesh == null || skin == null || !n.visible) continue;
            final per = skin.jointIndices.length ~/ mesh.vertexCount;
            for (var v = 0; v < mesh.vertexCount; v++) {
              var b = 0; for (var k = 1; k < per; k++) { if (skin.weights[v * per + k] > skin.weights[v * per + b]) b = k; }
              final j = '${n.name.replaceFirst('skin:', '')}/${boneAt(skin, v * per + b).name}', y = mesh.positions[v * 3 + 1];
              if (y < (low[j] ?? 9)) low[j] = y;
            }
          }
          final e = low.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
          print('${d.name} $id $t ${e.take(8).map((x) => '${x.key} ${(x.value * 100).toStringAsFixed(1)}').join('  ')}');
        }
      }
    }
  });
  test('sizes', () async {
    for (final d in [junoDesign, keiDesign]) {
      final c = await instantiateFacet(FacetModel.build(d.toSpec(), FacetLook.ps1));
      final rig = rigOf(c);
      restPose(rig);
      updateSkins(c.root);
      final w = <String, Vector3>{};
      c.root.visit(Matrix4.identity(), (n, x) {
        w[n.name] = x.getTranslation();
        if (n.mesh case final m? when n.name.contains('ead') || n.name.contains('hand') || n.name.contains('ace')) {
          var lo = Vector3.all(9), hi = Vector3.all(-9);
          for (var i = 0; i + 2 < m.positions.length; i += 3) { final q = x.transformed3(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2])); Vector3.min(lo, q, lo); Vector3.max(hi, q, hi); }
          print('SZ ${d.name} mesh ${n.name} $lo $hi');
        }
      });
      for (final j in ['chest', 'neck', 'head', 'upperArmR', 'lowerArmR', 'handR', 'upperArmL', 'lowerArmL', 'handL', 'upperLegL']) print('SZ ${d.name} $j ${w[j]}');
    }
  });
}
