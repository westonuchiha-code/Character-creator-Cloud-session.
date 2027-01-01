// The slime's .glb: its battle moves' cues and ranges, its corners' own
// normals.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'slime_checks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = slimeType;

  test(
    'the battle moves in the .glb: cues, range, whether they advance',
    () async {
      // (Those made out of stones too.)
      for (final d in [t.start, ...t.presets]) {
        final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
        final glb = exportMonsterGlb(m);
        final json = glbJson(glb)!;
        final clips = (json['extras'] as Map)['clips'] as Map;
        final g = await loadGltfModel(glb, name: d.name);
        List<String> cues(String id) => [
          for (final e in ((clips[id] as Map)['events'] as List).cast<Map>())
            '${e['event']} ${e['at']}',
        ];
        expect(cues('bodySlam'), ['hit core']);
        expect(cues('lash'), ['hit lash']);
        expect(cues('splash'), ['cast core', 'web core']);
        expect(cues('swellUp'), ['power core']);
        expect(cues('callBlobs'), ['call mouth']);
        for (final id in slimeAttacks) {
          final x = clips[id] as Map;
          expect(x['loop'], isFalse);
          expect(x['group'], 'battle');
          expect(g.animations[id]!.duration, closeTo(x['duration'], 1e-3));
          for (final e in (x['events'] as List).cast<Map>()) {
            expect(e['time'], inExclusiveRange(0, x['duration']));
          }
        }
        final s = SlimeSpec(m.design);
        expect((clips['bodySlam'] as Map)['advances'], isTrue);
        expect((clips['bodySlam'] as Map)['range'], greaterThan(0.5 * s.u));
        // (Whatever it lashes with lands out past its body.)
        expect((clips['lash'] as Map)['advances'], isFalse);
        expect(
          (clips['lash'] as Map)['range'],
          greaterThan(s.radius),
          reason: '${d.name} ${s.tendrils}',
        );
        expect((clips['splash'] as Map)['range'], isNull);
        expect((clips['swellUp'] as Map)['advances'], isFalse);
        expect((clips['callBlobs'] as Map)['advances'], isFalse);
        expect((clips['callBlobs'] as Map)['range'], isNull);
      }
    },
  );

  // Round, not cut: the file's own corners share their normals, so no face
  // shows by its shading in any other engine. (Broken stone is cut: not it.)
  test('.glb: smooth shading', () async {
    for (final d in [t.start, ...jelly(t.presets)]) {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final g = await loadGltfModel(exportMonsterGlb(m), name: d.name);
      var corners = 0, flat = 0;
      void count(Node n) {
        if (!n.visible) return;
        final mesh = n.mesh;
        if (mesh != null) {
          Vector3 v(List<double> of, int i) =>
              Vector3(of[i * 3], of[i * 3 + 1], of[i * 3 + 2]);
          final idx = mesh.indices;
          for (var i = 0; i + 2 < idx.length; i += 3) {
            final a = v(mesh.positions, idx[i]);
            final b = v(mesh.positions, idx[i + 1]) - a;
            final c = v(mesh.positions, idx[i + 2]) - a;
            final f = b.cross(c);
            if (f.length < 1e-10) continue;
            f.normalize();
            for (var q = 0; q < 3; q++) {
              final nrm = v(mesh.normals, idx[i + q]);
              expect(nrm.length, closeTo(1, 0.02), reason: d.name);
              corners++;
              if (nrm.dot(f) > 0.99999) flat++;
            }
          }
        }
        n.children.forEach(count);
      }

      count(g.node);
      expect(corners, greaterThan(3000), reason: d.name);
      // (What is flat: its foot, a sword's blade, coins' faces.)
      expect(flat / corners, lessThan(0.3), reason: d.name);
    }
  });
}
