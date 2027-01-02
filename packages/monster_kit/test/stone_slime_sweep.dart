// What slime_checks.dart holds every jelly slime of the sweep to, held to
// those made out of stones: cut in parts (one file each). What is not asked of
// stone, and why:
// - smooth shading: broken stone is flat-faced, and must look it;
// - a jaw on its skin, a flat body that heaps up into a lump: it has no skin
//   and is no jelly; its mouth is a break its top hinges up from, and it draws
//   itself up by its stones parting, each resting on another (stone_slime_*);
// - what floats inside being inside: bare rock has nothing inside (its file
//   names that as left out: stone_slime_export_test.dart).
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/slime/build.dart' show stoneHeap;

import 'slime_checks.dart';
import 'stone_slime_checks.dart';

/// Every stone slime of the sweep, and the ready-made ones.
List<MonsterDesign> everyStone() => [
  for (final d in [...slimeType.presets.map(MonsterKit.repair), ...allBase()])
    if (d.parts['elementSkin'] == 'rockMade') d,
];

void stoneSweep(int part, int of) {
  final all = everyStone();
  test('there are as many stone slimes as there should be', () {
    expect(all.length, greaterThan(80));
  });
  // (A test for each: one that fails hides none of the others.)
  for (final d in share(all, part, of)) {
    test('stone slimes, part $part of $of, ${d.name}: budget, on the ground '
        'at rest and in every move, loops close, attacks from the battle idle '
        'and back, no stone through another', () {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SlimeSpec(d), u = s.u;
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      expect(lo.y, greaterThanOrEqualTo(-1e-6), reason: d.name);
      expect(lo.y, lessThan(0.01 * u), reason: d.name);
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      expect(m.facts['rig'], 'slime');
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in slimeMoves) mv.id],
      );
      // (What only lies round its foot stays there when it leaps.)
      final round = {
        for (final c in stoneHeap(s, SlimeRig(s)).chunks)
          if (c.loose) c.joint,
      };
      final foot = [
        for (final p in m.pieces)
          if (!p.glow && !round.contains(p.joint)) p,
      ];
      for (final c in m.clips) {
        final mv = slimeMove(c.id)!, last = c.times.length - 1;
        for (var i = 0; i <= last; i += 2) {
          final why = '${d.name} ${c.id} $i/$last';
          final world = clipWorld(m, c, i);
          var low = double.infinity, stand = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          for (final v in vertices(m, world, only: foot)) {
            stand = math.min(stand, v.y);
          }
          // (Stones pressed down on each other: as stonesIn has it.)
          expect(low, greaterThan(-0.006 * u), reason: '$why: in the ground');
          final k = c.loop && i == last ? 0.0 : c.times[i] / c.duration;
          final lift = mv.lift?.call(s, k) ?? 0;
          expect(
            stand,
            lessThan(0.002 * u + lift + 0.01 * u),
            reason: '$why: off the ground',
          );
          // (In the air its lowest stones trail below the rest.)
          expect(stand, greaterThan(lift - 0.12 * u), reason: '$why: trails');
        }
        if (!c.loop) continue;
        for (final r in c.rotations.values) {
          var dot = 0.0;
          for (var q = 0; q < 4; q++) {
            dot += r[q] * r[last * 4 + q];
          }
          expect(dot.abs(), greaterThan(1 - 1e-6), reason: '${d.name} ${c.id}');
        }
        for (final x in [c.rootPlace, ...c.places.values]) {
          for (var q = 0; q < 3; q++) {
            expect(
              x[q],
              closeTo(x[last * 3 + q], 1e-5),
              reason: '${d.name} ${c.id}',
            );
          }
        }
      }
      // The battle moves start and end where the battle idle has every joint.
      final stood = clipWorld(m, m.clip('battleIdle')!, 0);
      for (final id in slimeAttacks) {
        final c = m.clip(id)!;
        for (final k in [0, c.times.length - 1]) {
          final world = clipWorld(m, c, k);
          for (final j in m.joints) {
            for (var q = 0; q < 16; q++) {
              expect(
                world[j.name]!.storage[q],
                closeTo(stood[j.name]!.storage[q], 1e-3 * math.max(1, u)),
                reason: '${d.name} $id key $k ${j.name}',
              );
            }
          }
        }
      }
      for (final id in const ['walk', 'run', 'creep']) {
        expect(m.clip(id)!.rootSpeed, greaterThan(0));
      }
      expect(m.clip('dodge')!.rootOffset, isNotNull);
      expect(stonesIn(d, d.name), isEmpty, reason: d.name);
    }, timeout: Timeout.none);
  }
}
