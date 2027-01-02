// A scorpion or crab made out of stones: whatever part is picked for it is
// there in stone (or grows on it), or the file says it is left out and why;
// what stands on it is on its joints, and the file opens with all of it.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

final _start = scorpionCrabType.presets.firstWhere(
  (d) => d.name == 'Stone Scorpion',
);

MonsterDesign _but(Map<String, String> parts) =>
    MonsterKit.repair(_start.copyWith(parts: {..._start.parts, ...parts}));

MonsterModel _built(MonsterDesign d) => buildMonsterModel(d, FacetLook.ps1);

Map<String, Object?> _leftOut(MonsterModel m) =>
    (m.facts['leftOut'] as Map?)?.cast<String, Object?>() ?? const {};

/// What there is to see of it: every corner, and its picture.
List<num> _look(MonsterModel m) => [
  for (final p in m.pieces) ...p.mesh.positions,
  Object.hashAll(m.page),
];

void main() {
  test('every part there is changes it, or it says why not', () {
    for (final slot in scorpionCrabType.slots) {
      // (Another skin is another monster.)
      if (slot.id == 'elementSkin') continue;
      final looks = <String, List<num>>{};
      final dropped = <String>{};
      for (final o in slot.options) {
        final what = '${slot.id} ${o.id}', m = _built(_but({slot.id: o.id}));
        expect(m.triangles, lessThan(3200), reason: what);
        expect(m.facts['madeOf'], 'stone', reason: what);
        if (_leftOut(m)[slot.id] case final String why) {
          expect(why, isNotEmpty, reason: what);
          dropped.add(o.id);
        }
        // (An effect is drawn by itself, beside the body.)
        if (slot.id == 'elementEffect') continue;
        looks[o.id] = _look(m);
      }
      final seen = <String>[];
      for (final e in looks.entries) {
        if (dropped.contains(e.key)) continue;
        for (final o in seen) {
          expect(
            _same(e.value, looks[o]!),
            isFalse,
            reason: '${slot.id}: ${e.key} looks the same as $o',
          );
        }
        seen.add(e.key);
      }
    }
  });

  test('crystals, geodes, cubes and slabs grow out of its stones', () {
    for (final (parts, kind) in const [
      ('rockCrystals', 'crystal'),
      ('rockGeodes', 'geode'),
      ('rockGold', 'gold'),
      ('rockSlabs', 'slab'),
      ('rockSting', 'point'),
      ('rockCrystalAll', 'crystal'),
    ]) {
      for (final more in const [
        <String, String>{},
        {'shell': 'round', 'back': 'spiral', 'tail': 'none'},
        {'shell': 'wide', 'back': 'plate', 'claws': 'crusher'},
      ]) {
        final what = '$parts $more';
        final m = _built(_but({...more, 'elementParts': parts}));
        final on = ((m.facts['element']! as Map)['stones'] as List).cast<Map>();
        expect(on.map((s) => s['kind']), contains(kind), reason: what);
        final joints = {for (final j in m.joints) j.name};
        for (final s in on) {
          expect(joints, contains(s['on']), reason: what);
        }
        for (final p in m.pieces) {
          for (final v in p.mesh.uvs) {
            expect(v, inInclusiveRange(0, 1), reason: '$what ${p.name}');
          }
          // (Their pictures have a quarter of the page to themselves.)
          final uv = p.mesh.uvs;
          final grown =
              p.name.startsWith('rock_') || p.name.startsWith('crystal_');
          for (var i = 0; i < uv.length; i += 2) {
            expect(
              uv[i] > 0.4999 && uv[i + 1] > 0.4999,
              grown,
              reason: '$what ${p.name}',
            );
          }
        }
      }
    }
  });

  test('small spikes left off for want of triangles are said to be', () {
    const heavy = {
      'legCount': '10',
      'legType': 'stout',
      'eyes': 'compound',
      'feelers': 'whips',
      'back': 'segments',
      'claws': 'spiny',
      'tailTip': 'club',
      'plates': 'spines',
    };
    // (As made, and with no more on it than it has room for.)
    for (final parts in const [
      <String, String>{},
      {'plates': 'spines'},
    ]) {
      expect(_leftOut(_built(_but(parts))).keys, isNot(contains('ornaments')));
    }
    for (final e in ['rockCrystalAll', 'rockGeodes']) {
      final m = _built(_but({...heavy, 'elementParts': e}));
      expect(_leftOut(m)['ornaments'], contains('small spikes'), reason: e);
      final j = glbJson(exportMonsterGlb(m))!;
      final game = (j['extras'] as Map)['game'] as Map;
      expect((game['leftOut'] as Map)['ornaments'], isNotEmpty, reason: e);
    }
  });

  for (final (name, parts) in const [
    ('as it is ready-made', <String, String>{}),
    (
      'with everything on it',
      {
        'plates': 'cones',
        'tailTip': 'club',
        'jaws': 'mandibles',
        'legType': 'paddle',
        'elementParts': 'rockGeodes',
        'pattern': 'spots',
        'legMarks': 'bands',
        'legFinish': 'glass',
      },
    ),
  ]) {
    test('the file holds all of it, $name', () async {
      final d = _but(parts), m = buildMonsterModel(d, FacetLook.ps1);
      final glb = exportMonsterGlb(m), j = glbJson(glb)!;
      final game = ((j['extras'] as Map)['game'] as Map);
      expect(game['madeOf'], 'stone');
      expect(
        (game['leftOut'] as Map?)?.keys ?? const <String>[],
        unorderedEquals([
          // (The small ones of its eyes: it has the two big ones.)
          'eyes',
          if (parts.containsKey('pattern')) ...[
            'pattern',
            'legMarks',
            'legFinish',
          ],
        ]),
      );
      expect((j['animations'] as List).length, m.clips.length);
      final names = {for (final n in j['nodes'] as List) (n as Map)['name']};
      for (final joint in m.joints) {
        expect(names, contains(joint.name));
      }
      // (Each stone goes whole: no corner of one hangs on two joints.)
      final g = await loadGltfModel(glb, name: name);
      var tris = 0;
      void walk(Node n) {
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        if (n.skin case final skin?) {
          final w = skin.weights;
          for (var i = 0; i < w.length; i += 4) {
            expect(w[i], closeTo(1, 1e-6));
          }
        }
        n.children.forEach(walk);
      }

      walk(g.node);
      expect(tris, m.triangles);
      expect(g.animations.keys, containsAll(m.clips.map((c) => c.id)));
      expect(MonsterDesign.fromJson(monsterGlbDesign(glb)!), d);
    });
  }
}

bool _same(List<num> a, List<num> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
