// Knocked out, every monster ends lying on the ground: its own body rests
// there, not held up in the air by a limp tail, an ear or a whisker, and
// nothing of it goes through the ground; read back from the exported .glb
// too. (The junkyard bosses fall to pieces: their own tests check that
// every piece comes to lie on the ground.)
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'pet_checks.dart' show clipWorld, vertices;

/// The pieces that are its body (by the start of their names), and how far
/// off the ground the lowest corner of them may end, in the monster's own
/// standing height: a round body lies on its shoulder, its hip or its head
/// as well, and a thick coat keeps it a little higher.
const _bodies = {
  // (One with a fan or horns lies partly on those.)
  'spider': (['abdomen', 'front'], 0.22),
  // (Flat on its back between its head, its wings and its feet.)
  'bat': (['body'], 0.36),
  // (A round one lies on its chest, its thigh and its coat.)
  'rat': (['torso', 'thigh', 'fur'], 0.13),
  'dog': (['torso'], 0.15),
  'cat': (['torso'], 0.13),
  'slime': (['body'], 0.08),
  // (On its back it lies on the stones that grow there, as on its thorns.)
  'scorpionCrab': (['shell', 'back', 'rock', 'crystal'], 0.02),
  'mushroom': (['stem', 'thigh'], 0.12),
  // (On her front, wrapped in her skirt.)
  'fairy': (['body', 'skirt'], 0.03),
};

/// The lowest corner of [m]'s pieces that are [of], in [world].
double _low(
  MonsterModel m,
  Map<String, Matrix4> world,
  bool Function(String) of,
) {
  final some = MonsterModel(
    design: m.design,
    look: m.look,
    joints: m.joints,
    pieces: [
      for (final p in m.pieces)
        if (of(p.name)) p,
    ],
    page: m.page,
    pageSize: m.pageSize,
    clips: const [],
    attach: const [],
    facts: const {},
  );
  var lo = double.infinity;
  for (final v in vertices(some, world)) {
    lo = math.min(lo, v.y);
  }
  return lo;
}

void main() {
  test('every kind of monster is checked', () {
    expect({
      for (final id in MonsterKit.types.keys)
        if (!id.startsWith('junk')) id,
    }, _bodies.keys.toSet());
  });

  for (final MapEntry(key: id, value: (names, most)) in _bodies.entries) {
    final type = MonsterKit.types[id]!;
    test('$id: knocked out, its body ends on the ground', () {
      final faults = <String>[];
      for (final d in [
        ...type.presets,
        for (var k = 1; k <= 60; k++)
          MonsterKit.shuffle(
            type.start,
            null,
            k * 31,
          ).copyWith(name: 'mix ${k * 31}'),
      ]) {
        final m = buildMonsterModel(d, FacetLook.ps1);
        final ko = m.clip('ko')!;
        final (lo, hi) = m.bounds;
        final tall = hi.y - lo.y;
        final n = ko.times.length - 1;
        final end = clipWorld(m, ko, n);
        final body = _low(m, end, (p) => names.any(p.startsWith)) / tall;
        if (body > most) {
          faults.add(
            '${d.name}: body ${body.toStringAsFixed(3)} of its height up',
          );
        }
        final low = _low(m, end, (_) => true) / tall;
        if (low < -0.012 || low > 0.03) {
          faults.add('${d.name}: lowest at ${low.toStringAsFixed(3)}');
        }
        // It falls: nothing snaps from one key to the next. (A mushroom's
        // arms may spring out as it sits down on them.)
        if (id == 'mushroom') continue;
        ko.rotations.forEach((j, r) {
          for (var i = 1; i <= n; i++) {
            var dot = 0.0;
            for (var q = 0; q < 4; q++) {
              dot += r[(i - 1) * 4 + q] * r[i * 4 + q];
            }
            final turn = 2 * math.acos(dot.abs().clamp(0.0, 1.0));
            if (turn > 1.0) {
              faults.add(
                '${d.name}: $j snaps ${turn.toStringAsFixed(2)} at $i',
              );
            }
          }
        });
      }
      expect(faults, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 8)));
  }

  for (final (id, name) in const [
    ('cat', 'Fire Cat'),
    ('cat', 'Burning Panther'),
    ('dog', 'Golden Dog'),
    ('bat', 'Long-eared Bat'),
    ('scorpionCrab', 'Emperor Scorpion'),
    ('scorpionCrab', 'Blue Crystal Stinger'),
    ('slime', 'Quartz Jelly'),
    ('spider', 'Golden Weaver'),
    ('fairy', 'Coal Fairy'),
    ('fairy', 'Faun Fairy'),
    ('fairy', 'Lantern Fairy'),
    ('fairy', 'Beetle Knight Fairy'),
    ('fairy', 'Ink Fairy'),
  ]) {
    test('$name lies on the ground in the exported file too', () async {
      final d = MonsterKit.types[id]!.presets.firstWhere((d) => d.name == name);
      final m = buildMonsterModel(d, FacetLook.ps1);
      final ko = m.clip('ko')!;
      final want = clipWorld(m, ko, ko.times.length - 1);
      final g = await loadGltfModel(exportMonsterGlb(m), name: name);
      g.animations['ko']!
        ..loop = false
        ..apply(ko.duration);
      final read = <String, Matrix4>{};
      g.node.visit(Matrix4.identity(), (n, world) {
        // (An attachment point may share its joint's name: it is inside it.)
        if (want.containsKey(n.name)) {
          read.putIfAbsent(n.name, world.clone);
        }
      });
      expect(read.keys.toSet(), want.keys.toSet());
      final (lo, hi) = m.bounds;
      final (names, most) = _bodies[id]!;
      final body = _low(m, read, (p) => names.any(p.startsWith));
      expect(body / (hi.y - lo.y), lessThan(most));
      for (final j in want.keys) {
        expect(
          (read[j]!.getTranslation() - want[j]!.getTranslation()).length,
          lessThan(2e-3 * (hi.y - lo.y)),
          reason: j,
        );
      }
    });
  }
}
