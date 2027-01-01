// The rat (package:monster_kit): its registry (presets valid, complete
// and distinct, colourways complete, shuffles valid and varied), every
// base (each head x ears x nose, and every option at the sliders' ends)
// building under budget and standing on the ground, every move on the
// ground (or hopping above it), loops closing, and its .glb opening in
// engine3d with every clip.
import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, readExportBounds;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// Every joint's matrix at key [i] of [c].
Map<String, Matrix4> clipWorld(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c.rotations[j.name]!;
    final q = Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
    final up = j.parent;
    final pos = up == null
        ? Vector3(
            c.rootPlace[i * 3],
            c.rootPlace[i * 3 + 1],
            c.rootPlace[i * 3 + 2],
          )
        : j.bind - bind[up]!;
    final local = Matrix4.compose(pos, q, Vector3.all(1));
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

/// Every corner of [m] posed by [world]: rigid pieces on their joint,
/// skinned ones blended (as engine3d's Skin does). [skinnedOnly]: only
/// the skinned pieces' corners.
Iterable<Vector3> vertices(
  MonsterModel m,
  Map<String, Matrix4> world, {
  bool skinnedOnly = false,
}) sync* {
  for (final p in m.pieces) {
    final pos = p.mesh.positions;
    final skin = p.skin;
    if (skin == null) {
      if (skinnedOnly) continue;
      final w = world[p.joint]!;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        yield w.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
      }
      continue;
    }
    final at = m.joint(p.joint).bind;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final v = Vector3(pos[i], pos[i + 1], pos[i + 2]) + at;
      final out = Vector3.zero();
      final k = i ~/ 3;
      for (var q = 0; q < 4; q++) {
        final wt = skin.weight[k * 4 + q];
        if (wt <= 0) continue;
        final j = skin.joints[skin.index[k * 4 + q]];
        out.add(world[j]!.transformed3(v - m.joint(j).bind) * wt);
      }
      yield out;
    }
  }
}

List<MonsterDesign> everyBase() {
  final t = ratType;
  final out = <MonsterDesign>[];
  var k = 0;
  const base = {'head', 'ears', 'nose'};
  final others = [
    for (final s in t.slots)
      if (!base.contains(s.id)) s,
  ];
  for (final h in t.slot('head')!.options) {
    for (final e in t.slot('ears')!.options) {
      for (final n in t.slot('nose')!.options) {
        out.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: '${h.id}/${e.id}/${n.id}',
              parts: {
                'head': h.id,
                'ears': e.id,
                'nose': n.id,
                for (final s in others)
                  s.id: s.options[(k * 7 + s.id.length) % s.options.length].id,
              },
              sizes: {
                for (final z in t.sliders)
                  z.id:
                      z.min +
                      (z.max - z.min) * ((k * 0.37 + z.id.length * 0.11) % 1.0),
              },
            ),
          ),
        );
        k++;
      }
    }
  }
  for (final s in t.slots) {
    for (final o in s.options) {
      for (final lo in const [true, false]) {
        out.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: '${s.id}=${o.id} ${lo ? 'min' : 'max'}',
              parts: {...t.start.parts, s.id: o.id},
              sizes: {for (final z in t.sliders) z.id: lo ? z.min : z.max},
            ),
          ),
        );
      }
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = ratType;

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'rat');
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
    expect(MonsterKit.types['rat'], same(t));
    expect([for (final m in t.moves) m.id], [for (final m in ratMoves) m.id]);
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

  final designs = everyBase();

  test('every base builds, stands on the ground and fits its budget', () {
    var most = 0;
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      final s = RatSpec(d);
      // (Standing: its lowest point on the ground, none through it.)
      expect(lo.y, greaterThanOrEqualTo(-1e-6), reason: d.name);
      expect(lo.y, lessThan(0.04 * s.u), reason: d.name);
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      final len = m.facts['bodyLength'] as double;
      expect(len, closeTo(s.u, s.u * 0.4), reason: d.name);
      expect(m.facts['rig'], 'rat');
    }
    // ignore: avoid_print
    print('${designs.length} rats, at most $most triangles');
  });

  test('every move: on the ground (or hopping above it), loops close', () {
    final some = [
      for (var i = 0; i < designs.length; i += 9) designs[i],
      ...t.presets,
    ];
    for (final d in some) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = RatSpec(d);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in ratMoves) mv.id],
      );
      for (final c in m.clips) {
        final mv = ratMove(c.id)!;
        for (var i = 0; i < c.times.length; i += 3) {
          final at = c.times[i];
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          final why = '${d.name} ${c.id} at ${at.toStringAsFixed(2)}';
          final share = c.loop && i == c.times.length - 1
              ? 0.0
              : at / c.duration;
          final lift = mv.lift?.call(s, share) ?? 0;
          expect(low, closeTo(0.002 * s.u + lift, 0.01 * s.u), reason: why);
        }
      }
      for (final c in m.clips.where((c) => c.loop)) {
        final n = c.times.length - 1;
        for (final r in c.rotations.values) {
          var dot = 0.0;
          for (var k = 0; k < 4; k++) {
            dot += r[k] * r[n * 4 + k];
          }
          expect(dot.abs(), greaterThan(1 - 1e-6), reason: c.id);
        }
        expect(
          c.rootPlace[1],
          closeTo(c.rootPlace[n * 3 + 1], 1e-5),
          reason: c.id,
        );
      }
      for (final id in const ['walk', 'run', 'creep']) {
        expect(m.clip(id)!.rootSpeed, greaterThan(0));
      }
      expect(m.clip('dodge')!.rootOffset, isNotNull);
    }
  });

  const attacks = ['pounce', 'scratch', 'filthShake', 'callPack'];

  test('its own moves are named, and on every rat', () {
    // (Those are the moves a dog or a cat need not have.)
    expect(ratOwnMoves, attacks.toSet());
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      for (final mv in ratMoves) {
        expect(m.clip(mv.id), isNotNull, reason: '${d.name} ${mv.id}');
      }
      for (final id in ratOwnMoves) {
        expect(m.clip(id), isNotNull, reason: '${d.name} $id');
      }
    }
  });

  test('the battle moves on every base: from the battle idle and back to it, '
      'over the ground, the planted paws still', () {
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = RatSpec(d);
      final idle = m.clip('battleIdle')!;
      final stood = clipWorld(m, idle, 0);
      for (final id in attacks) {
        final c = m.clip(id)!, mv = ratMove(id)!;
        final n = c.times.length - 1;
        for (final k in [0, n]) {
          final why = '${d.name} $id key $k';
          for (final j in m.joints) {
            final a = c.rotations[j.name]!, b = idle.rotations[j.name]!;
            var dot = 0.0;
            for (var q = 0; q < 4; q++) {
              dot += a[k * 4 + q] * b[q];
            }
            expect(dot.abs(), closeTo(1, 1e-6), reason: '$why ${j.name}');
          }
          for (var a = 0; a < 3; a++) {
            expect(
              c.rootPlace[k * 3 + a],
              closeTo(idle.rootPlace[a], 1e-3 * s.u),
              reason: why,
            );
          }
        }
        for (var i = 0; i <= n; i++) {
          final share = c.times[i] / c.duration;
          final why = '${d.name} $id at ${share.toStringAsFixed(3)}';
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            low = math.min(low, v.y);
          }
          expect(low, greaterThan(-1e-4 * s.u), reason: why);
          expect(
            low,
            closeTo(0.002 * s.u + (mv.lift?.call(s, share) ?? 0), 0.01 * s.u),
            reason: why,
          );
          final f = mv.stand!(s, share);
          for (final (paw, w) in [
            ('handL', f.handL),
            ('handR', f.handR),
            ('footL', f.footL),
            ('footR', f.footR),
          ]) {
            if (w < 1) continue;
            final slid =
                world[paw]!.getTranslation() - stood[paw]!.getTranslation();
            expect(slid.x, closeTo(0, 0.01 * s.u), reason: '$why $paw');
            expect(slid.z, closeTo(f.along, 0.01 * s.u), reason: '$why $paw');
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test(
    'the battle moves in the .glb: cues, range, whether they advance',
    () async {
      for (final d in [t.start, ...t.presets]) {
        final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
        final glb = exportMonsterGlb(m);
        final json = glbJson(glb)!;
        final clips = (json['extras'] as Map)['clips'] as Map;
        final g = await loadGltfModel(glb, name: d.name);
        List<String> cues(String id) => [
          for (final e in ((clips[id] as Map)['events'] as List).cast<Map>())
            '${e['event']} ${e['at']}',
        ];
        expect(cues('pounce'), ['hit mouth']);
        expect(cues('scratch'), ['hit hand_R', 'hit hand_L']);
        expect(cues('filthShake'), ['cast core', 'poison core']);
        expect(cues('callPack'), ['call mouth']);
        for (final id in attacks) {
          final x = clips[id] as Map;
          expect(x['loop'], isFalse);
          expect(x['group'], 'battle');
          expect(g.animations[id]!.duration, closeTo(x['duration'], 1e-3));
          for (final e in (x['events'] as List).cast<Map>()) {
            expect(e['time'], inExclusiveRange(0, x['duration']));
          }
        }
        expect((clips['pounce'] as Map)['advances'], isTrue);
        expect((clips['filthShake'] as Map)['advances'], isFalse);
        expect((clips['callPack'] as Map)['advances'], isFalse);
        expect((clips['callPack'] as Map)['range'], isNull);
        final reach = [
          for (final id in ['scratch', 'attack', 'pounce'])
            (clips[id] as Map)['range'] as double,
        ];
        // (It leaps on a foe much further off than it bites one.)
        expect(reach[2], greaterThan(reach[1] * 1.3), reason: d.name);
        expect(reach[0], greaterThan(0), reason: d.name);
        // The file's own keys put the bite where `range` says.
        final hit = ((clips['pounce'] as Map)['events'] as List).first as Map;
        // (At the baked key nearest the cue.)
        final key = ((hit['time'] as num) * monsterClipFps).round();
        g.animations['pounce']!.apply(key / monsterClipFps);
        var at = Vector3.zero();
        g.node.visit(Matrix4.identity(), (n, world) {
          if (n.name == 'mouth') at = world.getTranslation();
        });
        final u = RatSpec(MonsterKit.repair(d)).u;
        expect(
          math.sqrt(at.x * at.x + at.z * at.z),
          closeTo(reach[2], 0.03 * u),
          reason: d.name,
        );
      }
    },
  );

  for (final d in [t.start, t.presets.first, t.presets.last]) {
    test('.glb: ${d.name}', () async {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], 'rat');
      expect(extras['attachPoints'], [
        'mouth',
        'core',
        'head_top',
        'back',
        'tail_tip',
        'hand_L',
        'hand_R',
      ]);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in ratMoves) mv.id]);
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
}
