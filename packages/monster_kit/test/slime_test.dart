// The slime (package:monster_kit): its registry (presets valid, complete
// and distinct, colourways complete, shuffles valid and varied), flat
// ones heaping up, its finishes, and its .glb opening in engine3d with
// every clip. In files of their own (slime_checks.dart): every base (each
// shape x eyes x mouth, and every option at the sliders' ends) building
// under budget and standing on the ground with what floats inside it inside
// (slime_bases_*), every move on the ground or hopping above it with nothing
// lifting its foot off it, loops closing (slime_moves_*), the battle moves
// on every base (slime_battle_*), and in the .glb (slime_export_test).
import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, glbJsonWithoutShadow, readExportBounds;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'slime_checks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = slimeType;

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'slime');
      expect(r.parts.length, t.slots.length);
      expect(r.sizes.length, t.sliders.length);
      expect(r.colors.length, t.channels.length);
      final back = MonsterDesign.fromJson(jsonDecode(jsonEncode(r.toJson())));
      expect(back, r);
    }
    final builds = {
      for (final p in t.presets) jsonEncode(MonsterKit.repair(p).parts),
    };
    expect(builds.length, t.presets.length);
    expect({for (final p in t.presets) p.name}.length, t.presets.length);
    expect(MonsterKit.types['slime'], same(t));
    expect([for (final m in t.moves) m.id], [for (final m in slimeMoves) m.id]);
  });

  test('shuffle is repeatable, valid and varied; colourways complete', () {
    final seen = <String>{};
    for (var i = 0; i < 200; i++) {
      final a = MonsterKit.shuffle(t.start, null, i);
      expect(MonsterKit.shuffle(t.start, null, i), a);
      expect(MonsterKit.validate(a), isEmpty);
      seen.add(jsonEncode(a.parts));
    }
    expect(seen.length, greaterThan(190));
    expect(t.colorways.length, greaterThanOrEqualTo(16));
    final keys = {for (final c in t.channels) c.id};
    final cs = <String>{};
    for (final w in t.colorways) {
      expect(w.colors.keys.toSet(), keys, reason: w.label);
      expect(cs.add(jsonEncode(w.colors)), isTrue, reason: w.label);
    }
    var n = 1;
    for (final s in t.slots) {
      n *= s.options.length;
    }
    expect(n, greaterThan(1000000));
  });

  test(
    'a flat body heaps up and throws a raised lump, its jaw on its skin',
    () {
      var flat = 0;
      for (final d in [
        ...everyBase(),
        ...jelly(t.presets).map(MonsterKit.repair),
      ]) {
        final s = SlimeSpec(d);
        // (Nearly tall enough: its own height does most of it.)
        if (s.heapRoom < 0.15 * s.radius) continue;
        flat++;
        final m = buildMonsterModel(d, FacetLook.ps1);
        final body = [
          for (final p in m.pieces)
            if (p.name == 'body') p,
        ];
        (double, double) tall(String id, double share) {
          final c = m.clip(id)!;
          final i = (share * (c.times.length - 1)).round();
          final world = clipWorld(m, c, i);
          var top = 0.0, front = 0.0;
          for (final v in vertices(m, world, only: body)) {
            top = math.max(top, v.y);
            if (v.z > s.radius * 1.1) front = math.max(front, v.y);
          }
          return (top, front);
        }

        final rest = tall('battleIdle', 0).$1;
        for (final k in const [0.7, 0.84]) {
          expect(tall('swellUp', k).$1, greaterThan(rest * 2), reason: d.name);
        }
        if (!s.lashes) {
          expect(tall('lash', 0.42).$2, greaterThan(rest), reason: d.name);
        }
      }
      expect(flat, greaterThan(10));
    },
  );

  for (final d in [t.start, t.presets.first, t.presets.last]) {
    test('.glb: ${d.name}', () async {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], 'slime');
      expect(extras['attachPoints'], [
        'mouth', 'core', 'head_top', 'back', 'lash', //
      ]);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in slimeMoves) mv.id]);
      expect(
        MonsterDesign.fromJson(monsterGlbDesign(glb)),
        MonsterKit.repair(d),
      );
      final g = await loadGltfModel(glb, name: d.name);
      expect(g.animations.keys.toSet(), names.toSet());
      var tris = 0;
      void count(Node n) {
        // (Its shadow is hidden, and no part of it.)
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        n.children.forEach(count);
      }

      count(g.node);
      expect(tris, m.triangles);
    });
  }

  // Each finish as it is on the stage: the look's numbers in the file and
  // read back, and cloudy jelly thicker than clear in any other engine.
  test('.glb: the finishes', () async {
    final alpha = <String, double>{};
    for (final o in t.slot('finish')!.options) {
      final m = buildMonsterModel(
        MonsterKit.repair(t.start.copyWith(parts: {'finish': o.id})),
        FacetLook.ps1,
      );
      final glb = exportMonsterGlb(m);
      final mat =
          (glbJsonWithoutShadow(glbJson(glb)!)['materials'] as List).last
              as Map;
      expect(mat['name'], 'monster_clear');
      final say = (mat['extras'] as Map?)?['clear'] as Map?;
      if (o.id == 'solid') {
        expect(say, isNull);
        continue;
      }
      final look = monsterClear(m);
      expect(say, {
        'tint': look.tint,
        'cover': look.cover,
        'edge': look.edge,
        'shine': look.shine,
      });
      alpha[o.id] =
          (((mat['pbrMetallicRoughness'] as Map)['baseColorFactor'] as List)[3]
                  as num)
              .toDouble();
      Surface? read;
      void find(Node n) {
        for (final s in [
          ?n.material,
          for (final p in n.parts ?? const []) p.$3,
        ]) {
          if (s.name == 'monster_clear') read = s;
        }
        n.children.forEach(find);
      }

      find((await loadGltfModel(glb, name: o.id)).node);
      expect(read?.clear?.cover, look.cover, reason: o.id);
    }
    expect(alpha['cloudy'], greaterThan(alpha['clear']!));
  });
}
