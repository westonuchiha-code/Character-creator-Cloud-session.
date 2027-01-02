// A slime made out of stones, read back from its file: every stone, every
// move, and every option either shows or is named as left out, with why.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'stone_slime_checks.dart';
import 'stone_slime_parts.dart';
import 'stone_slime_sweep.dart' show everyStone;

/// All that shows of [m]: where every corner is and what is painted on it.
int _look(MonsterModel m) => Object.hashAll([
  for (final p in m.pieces) ...[
    p.joint,
    Object.hashAll(p.mesh.positions),
    Object.hashAll(p.mesh.uvs),
    Object.hashAll(p.mesh.colors ?? const []),
  ],
  Object.hashAll(m.page),
  Object.hashAll(m.glowPage ?? const []),
  Object.hashAll(m.glowMap ?? const []),
]);

Map _game(Object glb) => (glb as Map)['extras'] as Map;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final shape in shapes) {
    test('every stone and every move is in its file: $shape', () async {
      for (final e in {'bare': <String, String>{}, ...kits}.entries) {
        final why = '$shape ${e.key}';
        final d = MonsterKit.repair(stoneSlime(shape, null, e.value));
        final m = buildMonsterModel(d, FacetLook.ps1);
        final glb = exportMonsterGlb(m), json = glbJson(glb)!;
        expect(MonsterDesign.fromJson(monsterGlbDesign(glb)), d, reason: why);

        // What a game reads of it.
        final facts = _game(json)['game'] as Map;
        expect(facts['madeOf'], 'stone', reason: why);
        expect(facts['leftOut'], m.facts['leftOut'], reason: why);
        final nodes = (json['nodes'] as List).cast<Map>();
        final names = {for (final n in nodes) n['name']};
        final stones = {
          for (final p in m.pieces)
            if (RegExp(r'^stone\d+$').hasMatch(p.joint)) p.joint,
        };
        expect(stones.length, greaterThan(4), reason: why);
        expect(names, containsAll(stones), reason: why);
        const kinds = {
          'rockCrystals': 'crystal',
          'rockGeodes': 'geode',
          'rockGold': 'gold',
        };
        if (kinds[e.value['elementParts']] case final kind?) {
          final set = ((facts['element'] as Map)['stones'] as List).cast<Map>();
          expect(set, isNotEmpty, reason: why);
          for (final s in set) {
            expect(s['kind'], kind, reason: why);
            expect(stones, contains(s['on']), reason: why);
            expect(s['metres'], greaterThan(0), reason: why);
          }
        }

        // Every triangle, and every joint's way in every move.
        final g = await loadGltfModel(glb, name: why);
        var tris = 0;
        void count(Node n) {
          if (!n.visible) return;
          tris += n.mesh?.triangleCount ?? 0;
          n.children.forEach(count);
        }

        count(g.node);
        expect(tris, m.triangles, reason: why);
        expect(tris, lessThan(3200), reason: why);
        expect(g.animations.keys.toSet(), {for (final c in m.clips) c.id});
        for (final c in m.clips) {
          final read = g.animations[c.id]!;
          expect(read.duration, closeTo(c.duration, 1e-3), reason: why);
          for (final joint in stones) {
            final turned = read.channels.where(
              (q) => q.target.name == joint && q.path == AnimPath.rotation,
            );
            expect(
              turned.isNotEmpty,
              c.rotations.containsKey(joint),
              reason: '$why ${c.id} $joint',
            );
            final moved = read.channels.where(
              (q) => q.target.name == joint && q.path == AnimPath.translation,
            );
            final at = c.places[joint];
            expect(moved.isNotEmpty, at != null, reason: '$why ${c.id} $joint');
            if (at == null) continue;
            final rest = m.joints.firstWhere((j) => j.name == joint);
            expect(rest.name, joint);
            final v = moved.single.values;
            expect(v.length, at.length, reason: '$why ${c.id} $joint');
            var off = 0.0;
            for (var i = 0; i < v.length; i++) {
              final d = (v[i] - at[i]).abs();
              if (d > off) off = d;
            }
            expect(off, lessThan(1e-4), reason: '$why ${c.id} $joint');
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 15)));
  }

  test(
    'the biggest dome and crest with gold have it where it was approved',
    () {
      // (Every corner and every texel of them, as tool/finger_test.dart adds
      // them up: the two whose cubes lie on the ground to a billionth, and were
      // moved by that once. From tool/fingerprints/ten_shapes_3106b59d.txt.)
      for (final (shape, approved) in const [
        ('dome', 5578769055991950857),
        ('crest', 4206669983681231541),
      ]) {
        final m = buildMonsterModel(
          stoneSlime(shape, 1, {'elementParts': 'rockGold'}),
          FacetLook.ps1,
        );
        var h = 7;
        void add(Iterable<num> of) {
          for (final v in of) {
            h = (h ^ v.hashCode) * 0x100000001b3;
          }
        }

        for (final p in m.pieces) {
          add(p.mesh.positions);
          add(p.mesh.uvs);
          add(p.mesh.indices);
        }
        add(m.page);
        expect(h, approved, reason: shape);
        expect(m.bounds.$1.y, greaterThanOrEqualTo(-1e-6), reason: shape);
      }
    },
  );

  test('the one with the most on it keeps its geodes and its triangles', () {
    final d = everyStone().firstWhere((d) => d.name == 'block/many/none');
    final m = buildMonsterModel(d, FacetLook.ps1);
    expect(m.triangles, lessThan(3200));
    final facts = _game(glbJson(exportMonsterGlb(m))!)['game'] as Map;
    // (As many as it had before it was brought under the limit: nothing that
    // was picked is left off.)
    expect((facts['element'] as Map)['stones'] as List, hasLength(7));
    expect((facts['leftOut'] as Map).containsKey('elementParts'), isFalse);
  });

  test('every option of a stone slime shows, or its file says why not', () {
    final bad = <String>[];
    for (final slot in slimeType.slots) {
      // (What it is made of; what rises off it is no shape.)
      if (slot.id == 'elementSkin' || slot.id == 'elementEffect') continue;
      final looks = <int, String>{};
      // (What goes in a clear one only: in one that is to be clear.)
      final needs = <String, String>{
        if (slot.area == 'inside') 'finish': 'clear',
        if (slot.id == 'digest' || slot.id == 'skullJaw') 'inside': 'meal',
      };
      for (final o in slot.options) {
        final m = buildMonsterModel(
          stoneSlime('cube', null, {...needs, slot.id: o.id}),
          FacetLook.ps1,
        );
        // (None that the creator itself turns away.)
        expect(
          m.design.parts[slot.id] ?? MonsterKit.repair(m.design).parts[slot.id],
          o.id,
        );
        final glb = glbJson(exportMonsterGlb(m))!;
        final out = (_game(glb)['game'] as Map)['leftOut'] as Map?;
        final same = looks[_look(m)];
        if (out?[slot.id] is String) continue;
        if (same != null) bad.add('${slot.id}: ${o.id} is as $same');
        looks[_look(m)] = o.id;
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
