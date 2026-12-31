// A monster's .glb (EXPORTS.md): kind 'monster', facing +Z, its real
// size and bounds, every joint, attach point and named clip, and its
// design inside; engine3d's reader opens it with every animation.
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, glbMeshBox, readExportBounds;
import 'package:flutter_test/flutter_test.dart';
import 'package:engine3d/engine3d.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final designs = [
    ...spiderType.presets,
    for (final n in spiderLegCounts)
      MonsterKit.repair(
        spiderType.start.copyWith(
          name: 'legs $n',
          parts: {...spiderType.start.parts, 'legCount': n},
        ),
      ),
  ];
  for (final d in designs) {
    for (final look in [FacetLook.ps1, FacetLook.clean]) {
      final why = '${d.name} ${look.name}';
      test(why, () async {
        final m = buildMonsterModel(d, look);
        final glb = exportMonsterGlb(m);
        _colour16(glb, why);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;
        expect(extras['kind'], 'monster');
        expect(extras['type'], 'spider');
        expect(extras['forward'], '+Z');
        expect(extras['up'], '+Y');
        expect(extras['triangles'], m.triangles);

        // Size and bounds: the file's own triangles, and the model's.
        final real = glbMeshBox(glb);
        final (lo, hi) = readExportBounds(extras['bounds'])!;
        final size = (extras['size'] as List).cast<num>();
        final (mlo, mhi) = m.bounds;
        for (var a = 0; a < 3; a++) {
          expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
          expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
          expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: why);
          expect(lo[a], closeTo(mlo[a], 1e-3), reason: '$why model $a');
          expect(hi[a], closeTo(mhi[a], 1e-3), reason: '$why model $a');
        }
        expect(
          lo[1],
          closeTo(0, 0.01 * (MonsterKit.repair(d).sizes['size'] ?? 1)),
          reason: why,
        );

        // Joints, attach points and clips, by name.
        expect(extras['joints'], [for (final j in m.joints) j.name]);
        expect(extras['attachPoints'], [
          'mouth',
          'core',
          'head_top',
          'spinnerets',
          'leg_L',
          'leg_R',
        ]);
        final names = [for (final c in m.clips) c.id];
        expect(names, [for (final mv in spiderMoves) mv.id]);
        expect((extras['clips'] as Map).keys, names);
        final anims = (json['animations'] as List).cast<Map>();
        expect([for (final a in anims) a['name']], names);

        // The design comes back out.
        final back = MonsterDesign.fromJson(monsterGlbDesign(glb));
        expect(back, MonsterKit.repair(d), reason: why);

        // engine3d reads it, with every clip.
        final g = await loadGltfModel(glb, name: d.name);
        expect(g.animations.keys.toSet(), names.toSet(), reason: why);
        var tris = 0;
        void count(Node n) {
          // (Its shadow is hidden, and no part of it.)
          if (!n.visible) return;
          tris += n.mesh?.triangleCount ?? 0;
          n.children.forEach(count);
        }

        count(g.node);
        expect(tris, m.triangles, reason: why);
        for (final c in g.animations.values) {
          expect(c.duration, greaterThan(0));
        }
      });
    }
  }
}

/// Baked light (`COLOR_0`) in 16 bits, as every export: linear light in
/// 8 rounds the dark shades to a few sRGB steps.
void _colour16(Uint8List glb, String why) {
  final json = glbJson(glb)!;
  final accessors = (json['accessors'] as List).cast<Map>();
  var seen = 0;
  for (final mesh in (json['meshes'] as List).cast<Map>()) {
    for (final p in (mesh['primitives'] as List).cast<Map>()) {
      final i = (p['attributes'] as Map)['COLOR_0'] as int?;
      if (i == null) continue;
      seen++;
      expect(accessors[i]['componentType'], 5123, reason: why);
      expect(accessors[i]['normalized'], isTrue, reason: why);
    }
  }
  expect(seen, greaterThan(0), reason: why);
}
