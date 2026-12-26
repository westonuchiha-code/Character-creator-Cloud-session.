// The scorpion / crab's battle moves (whirl, claw swipe, toxic spray,
// clack for help) on every shell x back x tail x claws and every option
// of every slot at the sliders' ends: each starts and ends in the battle
// idle, keeps above the ground, never slides a standing foot, keeps its
// tail out of its back and each claw its own side, and comes back out of
// the .glb with its cues, range and advance.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const attacks = ['whirl', 'clawSwipe', 'toxicSpray', 'clackCall'];
final t = scorpionCrabType;

MonsterDesign _make(
  String name,
  Map<String, String> parts,
  int k,
) => MonsterKit.repair(
  t.start.copyWith(
    name: name,
    parts: {
      for (final s in t.slots)
        s.id:
            parts[s.id] ??
            s.options[(k * 7 + s.id.length) % s.options.length].id,
    },
    sizes: {
      for (final z in t.sliders)
        z.id: z.min + (z.max - z.min) * ((k * 0.37 + z.id.length * 0.11) % 1.0),
    },
  ),
);

List<MonsterDesign> everyOption() {
  var k = 0;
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
    for (final a in t.slot('shell')!.options)
      for (final b in t.slot('back')!.options)
        for (final c in t.slot('tail')!.options)
          for (final d in t.slot('claws')!.options)
            _make('${a.id}/${b.id}/${c.id}/${d.id}', {
              'shell': a.id,
              'back': b.id,
              'tail': c.id,
              'claws': d.id,
            }, k++),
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

void main() {
  test('every attack fits every scorpion / crab', () {
    // (Every fault, not only the first.)
    final faults = <String>[];
    void check(bool ok, String what) {
      if (!ok) faults.add(what);
    }

    for (final d in everyOption()) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = ScorpionCrabSpec(d);
      final rig = ScorpionCrabRig(s);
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
      for (final id in attacks) {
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
          final toBody = Matrix4.inverted(world['body']!);
          // The tail's joints from the third on, out of the shell, the
          // back and the spiral.
          final tail = s.tail;
          for (var k = 2; tail != null && k < rig.tailJoints.length; k++) {
            final q = toBody.transformed3(
              world[rig.tailJoints[k]]!.getTranslation(),
            );
            check(!s.inBody(q, 0), '$at tail joint $k in the body');
          }
          // Each claw its own side of the middle.
          for (final c in s.claws) {
            final hand = 'hand${c.suffix}';
            final p = c.points(c.rest);
            for (final (v, r) in [
              (p.wrist, c.armRadius),
              (p.knuckle, c.palmRadius * 0.9),
              (p.fixed.last, c.fingerRadius),
            ]) {
              final q = toBody.transformed3(
                world[hand]!.transformed3(v + rig.bodyRest - rig.bind[hand]!),
              );
              check(c.side * q.x - r > -0.01 * s.u, '$at claw across');
            }
          }
          for (final l in s.legs) {
            final x = l.suffix;
            final toeAt = rig.restFoot[x]! - rig.bind['foot$x']!;
            final toe = world['foot$x']!.transformed3(toeAt);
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
    for (final d in [
      ...t.presets,
      for (final tail in t.slot('tail')!.options)
        for (final claws in t.slot('claws')!.options)
          _make('${tail.id}/${claws.id}', {
            'tail': tail.id,
            'claws': claws.id,
          }, 3),
    ]) {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final s = ScorpionCrabSpec(d);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      final clips = extras['clips'] as Map;
      final g = await loadGltfModel(glb, name: d.name);
      final claw = s.claws.isEmpty ? 'leg_L' : 'claw_L';
      final spray = s.tail == null ? 'mouth' : 'tail_tip';
      for (final (id, cues) in [
        ('whirl', [('hit', s.tail == null ? claw : 'tail_tip')]),
        ('clawSwipe', [('hit', s.claws.isEmpty ? 'mouth' : 'claw_L')]),
        ('toxicSpray', [('cast', spray), ('poison', spray)]),
        ('clackCall', [('call', 'core')]),
      ]) {
        final why = '${d.name} $id';
        final x = clips[id] as Map;
        expect(x['loop'], isFalse, reason: why);
        expect(x['group'], 'battle', reason: why);
        final events = (x['events'] as List).cast<Map>();
        expect(
          [for (final e in events) (e['event'], e['at'])],
          cues,
          reason: why,
        );
        for (final e in events) {
          expect(e['time'], inInclusiveRange(0.1, x['duration'] as num));
          expect(extras['attachPoints'], contains(e['at']));
        }
        if (cues.first.$1 == 'hit') {
          // (Out past the front of its shell.)
          expect(x['range'], greaterThan(s.shell.length / 2), reason: why);
        }
        expect(x['advances'], isA<bool>(), reason: why);
        expect(
          g.animations[id]!.duration,
          closeTo(m.clip(id)!.duration, 1e-3),
          reason: why,
        );
      }
      expect((clips['attack'] as Map)['range'], greaterThan(0));
      // The whirl lands in front of it.
      final whirl = m.clip('whirl')!;
      final (time, _, where) = whirl.events.single;
      final world = clipWorld(m, whirl, (time * 30).round());
      final a = m.attach.firstWhere((a) => a.name == where);
      final at = world[a.joint]!.transformed3(a.offset);
      expect(at.z, greaterThan(at.x.abs()), reason: '${d.name} whirl at $at');
    }
  });
}
