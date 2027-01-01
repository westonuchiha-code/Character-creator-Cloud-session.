// The walking mushroom's battle moves (quake, cap swat, sleepy spores,
// stamps for help) on every cap x stem, legs x arms and every option of
// every slot at the sliders' ends: each starts and ends in the battle
// idle, keeps above the ground, never slides a standing foot or pulls a
// leg longer than it is, keeps its cap's rim out of its stem, and comes
// back out of the .glb with its cues, range and advance.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const attacks = ['quake', 'capSwat', 'sleepSpores', 'stampCall'];
final t = mushroomType;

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
    for (final (x, y) in const [('cap', 'stem'), ('legs', 'arms')])
      for (final a in t.slot(x)!.options)
        for (final b in t.slot(y)!.options)
          for (var n = 0; n < 2; n++)
            _make('${a.id}/${b.id} $n', {x: a.id, y: b.id}, k++),
  ];
}

Map<String, Matrix4> clipWorld(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c.rotations[j.name]!;
    final q = Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
    final up = j.parent;
    final moved = c.places[j.name];
    final pos = up == null
        ? Vector3(
            c.rootPlace[i * 3],
            c.rootPlace[i * 3 + 1],
            c.rootPlace[i * 3 + 2],
          )
        : moved != null
        ? Vector3(moved[i * 3], moved[i * 3 + 1], moved[i * 3 + 2])
        : j.bind - bind[up]!;
    final by = c.scales[j.name];
    final k = i * 3;
    final local = Matrix4.compose(
      pos,
      q,
      by == null ? Vector3.all(1) : Vector3(by[k], by[k + 1], by[k + 2]),
    );
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

void main() {
  test('every attack fits every mushroom', () {
    // (Every fault, not only the first.)
    final faults = <String>[];
    void check(bool ok, String what) {
      if (!ok) faults.add(what);
    }

    for (final d in everyOption()) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = MushroomSpec(d);
      final rig = MushroomRig(s);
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
          check(low > -0.01 * s.u, '$at below the ground by ${-low / s.u} u');
          // The rim stays out of the stem.
          final foot = world['body']!.getTranslation();
          final top = world['neck']!.getTranslation();
          final mid = world['stem']!.getTranslation();
          for (var a = 0; a < 24; a++) {
            final p = world['cap']!.transformed3(
              s.rimAt(2 * math.pi * a / 24) - rig.bind['cap']!,
            );
            for (final (q, w, y0, y1) in [
              (foot, mid, s.y0, s.yMid),
              (mid, top, s.yMid, s.yTop - 0.1 * s.u),
            ]) {
              final along = w - q;
              final k = (p - q).dot(along) / along.length2;
              if (k < 0 || k > 1) continue;
              final out = (p - (q + along * k)).length;
              final r = s.stemR(y0 + (y1 - y0) * k);
              check(
                out > 0.85 * r,
                '$at rim $a in the stem: ${(out / r).toStringAsFixed(2)}',
              );
            }
          }
          for (final l in s.legs) {
            final x = l.suffix;
            final hip = world['thigh$x']!.getTranslation();
            final ankle = world['foot$x']!.getTranslation();
            check((ankle - hip).length < 1.001 * l.total, '$at leg $x pulled');
            final before = was[x];
            final ground = l.footH + 0.004 * s.u;
            if (before != null && before.y < ground && ankle.y < ground) {
              final slid = math.sqrt(
                math.pow(before.x - ankle.x, 2) +
                    math.pow(before.z - ankle.z, 2),
              );
              check(
                slid < 0.01 * s.u,
                '$at foot $x slides ${(slid / s.u).toStringAsFixed(3)} u',
              );
            }
            check(
              ankle.y > l.footH - 0.01 * s.u,
              '$at foot $x sinks ${(l.footH - ankle.y) / s.u} u',
            );
            was[x] = ankle;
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

  // (A test for the ready-made ones and one for each cap: there are too many
  // mushrooms for one test's time.)
  for (final (which, designs) in [
    ('ready-made', t.presets),
    for (final cap in t.slot('cap')!.options)
      (
        cap.id,
        [
          for (final arms in t.slot('arms')!.options)
            _make('${cap.id}/${arms.id}', {'cap': cap.id, 'arms': arms.id}, 3),
        ],
      ),
  ]) {
    test(
      'the .glb has every attack, with its cues, range and advance: '
      '$which',
      () => _exported(designs),
    );
  }
}

Future<void> _exported(List<MonsterDesign> designs) async {
  for (final d in designs) {
    final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
    final s = MushroomSpec(d);
    final glb = exportMonsterGlb(m);
    final json = glbJson(glb)!;
    final extras = json['extras'] as Map;
    final clips = extras['clips'] as Map;
    final g = await loadGltfModel(glb, name: d.name);
    for (final (id, cues) in [
      ('quake', [('hit', 'cap_front')]),
      ('capSwat', [('hit', 'cap_front')]),
      (
        'sleepSpores',
        [
          ('cast', 'cap_front'),
          for (var i = 0; i < 3; i++) ('sleep', 'cap_front'),
        ],
      ),
      ('stampCall', [('call', 'core')]),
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
        // (Out past the front of its stem.)
        expect(x['range'], greaterThan(s.stemR(s.yMid)), reason: why);
      }
      expect(x['advances'], isA<bool>(), reason: why);
      expect(
        g.animations[id]!.duration,
        closeTo(m.clip(id)!.duration, 1e-3),
        reason: why,
      );
    }
    expect((clips['attack'] as Map)['range'], greaterThan(0));
  }
}
