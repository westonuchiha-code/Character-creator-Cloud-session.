// The bat: its registry (start, presets, colourways, shuffle), every part
// on every base (each head x ears x nose, every option at the sliders'
// ends) building under budget, every move above the ground (grounded
// moves on it), loops closing, wing skin staying out of the body, and
// its .glb opening in engine3d with every clip.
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
  final t = batType;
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
  final t = batType;

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'bat');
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
    expect(MonsterKit.types['bat'], same(t));
    expect([for (final m in t.moves) m.id], [for (final m in batMoves) m.id]);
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
    expect(
      t.colorways.where((w) => w.parts['membrane'] == 'sheer'),
      isNotEmpty,
    );
    var n = 1;
    for (final s in t.slots) {
      n *= s.options.length;
    }
    expect(n, greaterThan(1000000));
  });

  final designs = everyBase();

  test('every base builds, stands and fits its budget', () {
    var most = 0;
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      expect(lo.y, greaterThanOrEqualTo(-1e-6), reason: d.name);
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      final s = BatSpec(d);
      // As wide as its wingspan says.
      expect(hi.x - lo.x, closeTo(s.u, s.u * 0.12), reason: d.name);
      expect(m.facts['rig'], 'bat');
    }
    // ignore: avoid_print
    print('${designs.length} bats, at most $most triangles');
  });

  test('every move: above the ground, grounded moves on it, loops close, '
      'wing skin out of the body', () {
    final some = [
      for (var i = 0; i < designs.length; i += 9) designs[i],
      ...t.presets,
    ];
    for (final d in some) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = BatSpec(d);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in batMoves) mv.id],
      );
      for (final c in m.clips) {
        final mv = batMove(c.id)!;
        for (var i = 0; i < c.times.length; i += 3) {
          final at = c.times[i];
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          final why = '${d.name} ${c.id} at ${at.toStringAsFixed(2)}';
          expect(low, greaterThan(-0.02 * s.u), reason: why);
          final share = at / c.duration;
          if (mv.onGround?.call(share) ?? false) {
            expect(low, lessThan(0.02 * s.u), reason: '$why on the ground');
          }
          // The wings' skin never passes through the torso's core.
          final body = Matrix4.inverted(world['body']!);
          for (final v in vertices(m, world, skinnedOnly: true)) {
            final p = body.transformed3(v);
            expect(s.torso.contains(p, shrink: 0.6), isFalse, reason: why);
          }
        }
      }
      // Loops end turned as they start (a flip ends on the same turn
      // with the quaternion's sign flipped: the same rotation).
      for (final c in m.clips.where((c) => c.loop)) {
        final n = c.times.length - 1;
        for (final r in c.rotations.values) {
          var dot = 0.0;
          for (var k = 0; k < 4; k++) {
            dot += r[k] * r[n * 4 + k];
          }
          expect(dot.abs(), greaterThan(1 - 1e-6), reason: c.id);
        }
      }
      expect(m.clip('fly')!.rootSpeed, greaterThan(0));
      expect(m.clip('dodge')!.rootOffset, isNotNull);
    }
  });

  const attacks = [
    'swoop',
    'wingSlap',
    'gust',
    'dizzySong',
    'callColony',
    'darkFlare',
  ];

  // (In two halves, so each can run on its own.)
  for (var half = 0; half < 2; half++) {
    test(
      'the battle moves on every base, part ${half + 1}: from the battle idle and back to it, '
      'over the ground, wing skin out of the body',
      () {
        for (var at = half; at < designs.length; at += 2) {
          final d = designs[at];
          final m = buildMonsterModel(d, FacetLook.ps1);
          final s = BatSpec(d);
          final idle = m.clip('battleIdle')!;
          for (final id in attacks) {
            final c = m.clip(id)!;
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
            for (var i = 0; i <= n; i += 2) {
              final why =
                  '${d.name} $id at ${(c.times[i] / c.duration).toStringAsFixed(3)}';
              final world = clipWorld(m, c, i);
              final body = Matrix4.inverted(world['body']!);
              for (final v in vertices(m, world)) {
                expect(v.y, greaterThan(-0.005 * s.u), reason: why);
              }
              for (final v in vertices(m, world, skinnedOnly: true)) {
                expect(
                  s.torso.contains(body.transformed3(v), shrink: 0.6),
                  isFalse,
                  reason: why,
                );
              }
            }
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 20)),
    );
  }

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
        expect(cues('swoop'), ['hit foot_L']);
        expect(cues('wingSlap'), ['hit wing_L']);
        expect(cues('gust'), ['cast core', 'cast core', 'cast core']);
        expect(cues('dizzySong'), ['cast mouth', 'confusion mouth']);
        expect(cues('callColony'), ['call mouth']);
        expect(cues('darkFlare'), ['power core']);
        for (final id in attacks) {
          final x = clips[id] as Map;
          expect(x['loop'], isFalse);
          expect(x['group'], 'battle');
          expect(g.animations[id]!.duration, closeTo(x['duration'], 1e-3));
          for (final e in (x['events'] as List).cast<Map>()) {
            expect(e['time'], inExclusiveRange(0, x['duration']));
          }
        }
        final u = BatSpec(m.design).u;
        expect((clips['swoop'] as Map)['advances'], isTrue);
        expect((clips['swoop'] as Map)['range'], greaterThan(0.4 * u));
        expect((clips['wingSlap'] as Map)['range'], greaterThan(0.2 * u));
        expect((clips['gust'] as Map)['advances'], isFalse);
        expect((clips['gust'] as Map)['range'], isNull);
        expect((clips['dizzySong'] as Map)['range'], isNull);
        for (final id in const ['callColony', 'darkFlare']) {
          expect((clips[id] as Map)['advances'], isFalse);
          expect((clips[id] as Map)['range'], isNull);
        }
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
      expect(extras['type'], 'bat');
      expect(extras['attachPoints'], [
        'mouth', 'core', 'head_top', 'feet', //
        'wing_L', 'foot_L', 'wing_R', 'foot_R',
      ]);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      // (At rest it flies: its feet are off the ground under its origin.)
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in batMoves) mv.id]);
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
