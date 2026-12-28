// The junkyard ape's forearm doors keep out of its hands, arms, chest
// and head as it moves (doors.dart), on every ready-made one and with
// every option of every part, and the .glb holds the same moves.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/junk_ape/doors.dart';

import 'ape_clash.dart';
import 'ape_doors.dart';

typedef _Cut = ({double line, double deep});

/// The worst each door cuts each other piece in each move of [m], and
/// all of the lines together (m, over every key).
(Map<String, _Cut>, double) _cuts(MonsterModel m) {
  final parts = apeParts(m);
  final bind = apeWorld(m, null, 0);
  final doors = [
    for (final p in parts)
      if (isForearmDoor(p.name)) p,
  ];
  // (Two doors are looked at once.)
  bool once(ApePart d, ApePart o) =>
      !isForearmDoor(o.name) || d.name.compareTo(o.name) < 0;
  final rest = {
    for (final d in doors)
      for (final o in parts)
        if (once(d, o))
          (d.name, o.name): cutLine(
            d.tris.under(bind[d.joint]!),
            o.tris.under(bind[o.joint]!),
          ),
  };
  final worst = <String, _Cut>{};
  var all = 0.0;
  for (final c in m.clips) {
    if (c.id == 'ko') continue;
    for (var k = 0; k < c.times.length; k++) {
      final world = apeWorld(m, c, k);
      final posed = {
        for (final p in parts) p.name: p.tris.under(world[p.joint]!),
      };
      for (final d in doors) {
        for (final o in parts) {
          if (!once(d, o)) continue;
          final l = cutLine(posed[d.name]!, posed[o.name]!);
          all += math.max(0, l - rest[(d.name, o.name)]!);
          if (l <= rest[(d.name, o.name)]! + 1e-6) continue;
          final id = '${c.id}: ${d.name} x ${o.name}';
          final was = worst[id];
          worst[id] = (
            line: math.max(was?.line ?? 0, l),
            deep: math.max(was?.deep ?? 0, cutDepth),
          );
        }
      }
    }
  }
  return (worst, all);
}

/// The only two that go deeper than with the slide alone, by a few cm
/// (each along a shorter line than before).
const _known = {
  'attackSweep: forearm_door_in_L x upper_arm_L': 0.06,
  'attackPound: forearm_door_top_L x upper_arm_wing_L': 0.05,
};

void main() {
  final type = junkApeType;
  // (The other options change nothing near the doors.)
  final apes = <String, MonsterDesign>{
    for (final d in type.presets) d.name: d,
    for (final (s, o) in [('shoulders', 'bare'), ('knuckles', 'bumper')])
      '$s $o': type.start.copyWith(parts: {s: o}),
  };

  test('the forearm doors keep out of the way, and none cuts worse', () {
    addTearDown(() => apeDoorsSwing = true);
    for (final MapEntry(key: name, value: design) in apes.entries) {
      apeDoorsSwing = false;
      final (was, before) = _cuts(buildMonsterModel(design));
      apeDoorsSwing = true;
      final (now, after) = _cuts(buildMonsterModel(design));
      // (All the lines cut in all the moves: 3292 m to 634 m on the
      // first one, 174 pairs of pieces to 92.)
      expect(after, lessThan(before * 0.22), reason: name);
      expect(now.length, lessThan(was.length * 0.6), reason: name);
      for (final e in now.entries) {
        final o = was[e.key] ?? (line: 0.0, deep: 0.0);
        expect(e.value.line, lessThan(o.line + 0.05), reason: '$name ${e.key}');
        expect(
          e.value.deep,
          lessThan(math.max(o.deep, 0.03) + 0.01 + (_known[e.key] ?? 0)),
          reason: '$name ${e.key}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('they never snap, and stand still where moves meet', () {
    for (final kind in ['wheels', 'bumper']) {
      for (final mv in junkApeMoves) {
        for (final door in [
          'in_L',
          'in_R',
          'out_L',
          'out_R',
          'top_L',
          'top_R',
        ]) {
          ApeDoorPlace? at(String move, num key) =>
              apeDoorPlace(kind, move, 'p_forearm_door_$door', key.toDouble());
          final why = '$kind ${mv.id} $door';
          if (mv.id == 'ko') {
            expect(at('ko', 0), isNull, reason: why);
            continue;
          }
          final n = (mv.duration * monsterClipFps).ceil();
          for (var k = 1; k <= n; k++) {
            final (a, b) = (at(mv.id, k - 1)!, at(mv.id, k)!);
            expect((b.$1 - a.$1).abs(), lessThan(0.301), reason: why);
            expect((b.$2 - a.$2).abs(), lessThan(0.601), reason: why);
            expect((b.$3 - a.$3).abs(), lessThan(0.601), reason: why);
          }
          final (first, last) = (at(mv.id, 0)!, at(mv.id, n)!);
          if (mv.loop) {
            expect(last, first, reason: why);
          } else {
            final down = at('staggered', 0)!;
            const still = (0.0, 0.0, 0.0);
            expect(first, mv.id == 'staggerUp' ? down : still, reason: why);
            expect(last, mv.id == 'stagger' ? down : still, reason: why);
          }
        }
      }
    }
  });

  test('.glb: the doors are where they were built, in every move', () async {
    for (final name in ['Knuckle Wrecker', 'Showroom Bruiser']) {
      final m = buildMonsterModel(apes[name]!);
      final g = await loadGltfModel(exportMonsterGlb(m), name: 'ape');
      final kind = name == 'Knuckle Wrecker' ? 'wheels' : 'bumper';
      var swung = 0;
      for (final c in m.clips) {
        for (var k = 0; k < c.times.length; k += 4) {
          g.animations[c.id]!
            ..loop = false
            ..apply(c.times[k]);
          final built = apeWorld(m, c, k);
          var seen = 0;
          g.node.visit(Matrix4.identity(), (n, world) {
            if (!n.name.startsWith('p_forearm_door')) return;
            seen++;
            final p = apeDoorPlace(kind, c.id, n.name, k.toDouble());
            if (p != null && (p.$2 != 0 || p.$3 != 0)) swung++;
            for (final v in [
              Vector3.zero(),
              Vector3(1, 0, 0),
              Vector3(0, 1, 0),
            ]) {
              expect(
                (world.transformed3(v) - built[n.name]!.transformed3(v)).length,
                lessThan(4e-3),
                reason: '$name ${c.id} $k ${n.name}',
              );
            }
          });
          expect(seen, 6);
        }
      }
      expect(swung, greaterThan(300));
    }
  });
}
