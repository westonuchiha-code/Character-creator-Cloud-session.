// The spider's battle moves (leg spear, leg jab, leg scythe, venom spray,
// drum for help) on every option of every slot at the sliders' ends and every
// leg count: each starts and ends in the battle idle, keeps above the
// ground, never slides a standing foot, keeps its legs out of its body,
// and comes back out of the .glb with its cues, range and advance.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const attacks = {
  'legSpear': (['hit'], true),
  'legJab': (['hit'], true),
  'legScythe': (['hit', 'hit'], null),
  'venomSpray': (['cast', 'poison', 'poison', 'poison'], null),
  'drumCall': (['call'], null),
};

List<MonsterDesign> everyOption() {
  final t = spiderType;
  return [
    ...t.presets,
    for (final s in t.slots)
      for (final o in s.options)
        for (final lo in const [true, false])
          MonsterKit.repair(
            t.start.copyWith(
              name: '${s.id}=${o.id} ${lo ? 'min' : 'max'}',
              parts: {...t.start.parts, s.id: o.id},
              sizes: {for (final z in t.sliders) z.id: lo ? z.min : z.max},
            ),
          ),
    // Every leg count with every stance and front leg.
    for (final n in t.slot('legCount')!.options)
      for (final st in t.slot('stance')!.options)
        for (final f in t.slot('frontLegs')!.options)
          MonsterKit.repair(
            t.start.copyWith(
              name: '${n.id} legs ${st.id} ${f.id}',
              parts: {
                ...t.start.parts,
                'legCount': n.id,
                'stance': st.id,
                'frontLegs': f.id,
              },
            ),
          ),
  ];
}

Map<String, Matrix4> clipWorld(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c.rotations[j.name]!;
    final up = j.parent;
    final local = Matrix4.compose(
      up == null
          ? Vector3(
              c.rootPlace[i * 3],
              c.rootPlace[i * 3 + 1],
              c.rootPlace[i * 3 + 2],
            )
          : j.bind - bind[up]!,
      Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
      Vector3.all(1),
    );
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

/// How deep [p] is in [l] (1 on its surface, 0 its middle; >1 outside).
double depth(Lofted l, Vector3 p) {
  final q = p - l.centre;
  final cp = math.cos(l.pitch), sp = math.sin(l.pitch);
  final y = q.y * cp + q.z * sp, z = -q.y * sp + q.z * cp;
  final s = z / (l.length / 2);
  if (s.abs() >= 1) return 9;
  final w = l.width / 2 * l.wp(s), h = l.height / 2 * l.hp(s);
  if (w <= 0 || h <= 0) return 9;
  final x = q.x / w, yy = y / (y >= 0 ? h : h * l.bottom);
  return math.sqrt(x * x + yy * yy);
}

/// The least room between [m]'s striking front legs and every other leg
/// in clip [id]: how far apart their middles come, over how thick the two
/// are (1: they touch). Their first halves, side by side at the body,
/// don't count against each other.
double legRoom(MonsterModel m, SpiderSpec s, SpiderRig rig, String id) {
  double apart(Vector3 p, Vector3 q, Vector3 a, Vector3 b) {
    final d = b - a;
    var least = double.infinity;
    for (var i = 0; i <= 8; i++) {
      final x = p + (q - p) * (i / 8);
      final k = ((x - a).dot(d) / d.length2).clamp(0.0, 1.0);
      least = math.min(least, (x - (a + d * k)).length);
    }
    return least;
  }

  final c = m.clip(id)!;
  final front = s.legs.first.feeler ? 1 : 0;
  var room = double.infinity;
  for (var i = 0; i < c.times.length; i++) {
    final world = clipWorld(m, c, i);
    final at = {
      for (final l in s.legs)
        l: () {
          final x = l.suffix;
          final p = [
            for (final j in const ['thigh', 'shin', 'foot'])
              world['$j$x']!.getTranslation(),
            world['foot$x']!.transformed3(
              rig.restFoot[x]! - rig.bind['foot$x']!,
            ),
          ];
          p[0] = (p[0] + p[1]) / 2;
          return p;
        }(),
    };
    for (final a in s.legs.where((l) => l.pair == front)) {
      for (final b in s.legs) {
        if (identical(a, b)) continue;
        for (var x = 0; x < 3; x++) {
          for (var y = 0; y < 3; y++) {
            if (x == 0 && y == 0) continue;
            final gap = apart(
              at[a]![x],
              at[a]![x + 1],
              at[b]![y],
              at[b]![y + 1],
            );
            room = math.min(room, gap / (a.radius + b.radius));
          }
        }
      }
    }
  }
  return room;
}

void main() {
  test('every attack fits every spider', () {
    // (Every fault, not only the first.)
    final faults = <String>[];
    void check(bool ok, String what) {
      if (!ok) faults.add(what);
    }

    for (final d in everyOption()) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SpiderSpec(d);
      final rig = SpiderRig(s);
      final ready = m.clip('battleIdle')!;
      final points = {
        for (final p in m.pieces)
          p: {
            for (var i = 0; i + 2 < p.mesh.positions.length; i += 3)
              (
                p.mesh.positions[i],
                p.mesh.positions[i + 1],
                p.mesh.positions[i + 2],
              ),
          },
      };
      // The scythe's sweeping legs pass clear of the others.
      final room = legRoom(m, s, rig, 'legScythe');
      check(
        room > math.min(1, legRoom(m, s, rig, 'battleIdle') - 0.02),
        '${d.name} legScythe: legs run into each other ${room.toStringAsFixed(2)}',
      );
      for (final id in attacks.keys) {
        final c = m.clip(id)!;
        final why = '${d.name} $id';
        final n = c.times.length - 1;
        for (final i in [0, n]) {
          for (var a = 0; a < 3; a++) {
            check(
              (c.rootPlace[i * 3 + a] - ready.rootPlace[a]).abs() < 2e-3 * s.u,
              '$why key $i of $n',
            );
          }
          for (final e in c.rotations.entries) {
            final r = ready.rotations[e.key]!;
            var dot = 0.0;
            for (var a = 0; a < 4; a++) {
              dot += e.value[i * 4 + a] * r[a];
            }
            check(dot.abs() > 0.99999, '$why ${e.key} key $i of $n');
          }
        }
        final was = <String, Vector3>{};
        for (var i = 0; i <= n; i++) {
          final world = clipWorld(m, c, i);
          final at = '$why at ${c.times[i].toStringAsFixed(2)}';
          var low = double.infinity;
          points.forEach((p, vs) {
            final w = world[p.joint]!.storage;
            for (final (x, y, z) in vs) {
              low = math.min(low, w[1] * x + w[5] * y + w[9] * z + w[13]);
            }
          });
          check(low > -0.02 * s.u, '$at below the ground by ${-low / s.u} u');
          final abdomen = Matrix4.inverted(world['abdomen']!);
          for (final l in s.legs) {
            final x = l.suffix;
            final toeAt = rig.restFoot[x]! - rig.bind['foot$x']!;
            final toe = world['foot$x']!.transformed3(toeAt);
            final p = [
              world['thigh$x']!.getTranslation(),
              world['shin$x']!.getTranslation(),
              world['foot$x']!.getTranslation(),
              toe,
            ];
            for (var k = 0; k < 3; k++) {
              for (var f = 0.2; f <= 1.0; f += 0.2) {
                final q = p[k] + (p[k + 1] - p[k]) * f;
                final deep = depth(s.abdomen, abdomen.transformed3(q));
                check(
                  deep > 0.8,
                  '$at leg $x in the abdomen ${deep.toStringAsFixed(2)}',
                );
              }
            }
            if (l.feeler) continue;
            final before = was[x];
            final ground = l.toeLift + 0.004 * s.u;
            if (before != null && before.y < ground && toe.y < ground) {
              final slid = math.sqrt(
                math.pow(before.x - toe.x, 2) + math.pow(before.z - toe.z, 2),
              );
              check(
                slid < 0.03 * s.u,
                '$at foot $x slides ${(slid / s.u).toStringAsFixed(3)} u',
              );
            }
            was[x] = toe;
          }
        }
      }
    }
    expect(
      faults,
      isEmpty,
      reason: '${faults.length}: ${faults.take(60).join('\n')}',
    );
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('the .glb has every attack, with its cues, range and advance', () async {
    for (final d in spiderType.presets) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final clips = (json['extras'] as Map)['clips'] as Map;
      final g = await loadGltfModel(glb, name: d.name);
      for (final MapEntry(key: id, value: (cues, advances))
          in attacks.entries) {
        final why = '${d.name} $id';
        final x = clips[id] as Map;
        expect(x['loop'], isFalse, reason: why);
        expect(x['group'], 'battle', reason: why);
        final events = (x['events'] as List).cast<Map>();
        expect([for (final e in events) e['event']], cues, reason: why);
        for (final e in events) {
          expect(e['time'], inInclusiveRange(0.1, x['duration'] as num));
          expect((json['extras'] as Map)['attachPoints'], contains(e['at']));
        }
        if (cues.contains('hit')) {
          // (Out past its own mouth.)
          final mouth = m.attach.firstWhere((a) => a.name == 'mouth');
          expect(x['range'], greaterThan(mouth.offset.z), reason: why);
        }
        if (advances != null) expect(x['advances'], advances, reason: why);
        expect(
          g.animations[id]!.duration,
          closeTo(m.clip(id)!.duration, 1e-3),
          reason: why,
        );
      }
      // The first attack says how far it reaches too.
      expect((clips['attack'] as Map)['range'], greaterThan(0));
    }
  });
}
