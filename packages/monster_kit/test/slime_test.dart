// The slime (package:monster_kit): its registry (presets valid, complete
// and distinct, colourways complete, shuffles valid and varied), every
// base (each shape x eyes x mouth, and every option at the sliders'
// ends) building under budget and standing on the ground with what
// floats inside it inside, every move on the ground (or hopping above
// it) with nothing lifting its foot off it, loops closing, and its .glb
// opening in engine3d with every clip.
import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, glbJsonWithoutShadow, readExportBounds;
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
    // (What a clip makes smaller, a light or a thing swallowed, is.)
    final size = c.scales[j.name];
    final local = Matrix4.compose(
      pos,
      q,
      size == null
          ? Vector3.all(1)
          : Vector3(size[i * 3], size[i * 3 + 1], size[i * 3 + 2]),
    );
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
  List<MonsterPiece>? only,
}) sync* {
  for (final p in only ?? m.pieces) {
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
  final t = slimeType;
  final out = <MonsterDesign>[];
  var k = 0;
  const base = {'shape', 'eyes', 'mouth'};
  final others = [
    for (final s in t.slots)
      if (!base.contains(s.id)) s,
  ];
  for (final h in t.slot('shape')!.options) {
    for (final e in t.slot('eyes')!.options) {
      for (final n in t.slot('mouth')!.options) {
        out.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: '${h.id}/${e.id}/${n.id}',
              parts: {
                'shape': h.id,
                'eyes': e.id,
                'mouth': n.id,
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
      for (final shape in t.slot('shape')!.options) {
        for (final lo in const [true, false]) {
          out.add(
            MonsterKit.repair(
              t.start.copyWith(
                name: '${s.id}=${o.id} ${shape.id} ${lo ? 'min' : 'max'}',
                parts: {...t.start.parts, 'shape': shape.id, s.id: o.id},
                sizes: {for (final z in t.sliders) z.id: lo ? z.min : z.max},
              ),
            ),
          );
        }
      }
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = slimeType;

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'slime');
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
    expect(MonsterKit.types['slime'], same(t));
    expect([for (final m in t.moves) m.id], [for (final m in slimeMoves) m.id]);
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
      final s = SlimeSpec(d);
      // (Standing: its foot on the ground, none through it.)
      expect(lo.y, greaterThanOrEqualTo(-1e-6), reason: d.name);
      expect(lo.y, lessThan(0.01 * s.u), reason: d.name);
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      expect(m.facts['rig'], 'slime');
      // What floats inside is inside.
      for (final p in m.pieces.where((p) => p.joint == 'inside')) {
        final at = m.joint('inside').bind;
        final pos = p.mesh.positions;
        for (var i = 0; i + 2 < pos.length; i += 3) {
          final v = Vector3(pos[i], pos[i + 1], pos[i + 2]) + at;
          expect(s.contains(v, 0.02), isTrue, reason: '${d.name} $v');
        }
      }
    }
    // ignore: avoid_print
    print('${designs.length} slimes, at most $most triangles');
  });

  test('every move: on the ground (or hopping above it), loops close', () {
    final some = [
      for (var i = 0; i < designs.length; i += 9) designs[i],
      ...t.presets,
    ];
    var worst = 0.0;
    for (final d in some) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SlimeSpec(d);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in slimeMoves) mv.id],
      );
      for (final c in m.clips) {
        final mv = slimeMove(c.id)!;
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
          // (Its foot on the ground: nothing else holds it up.)
          worst = math.max(worst, c.rootPlace[i * 3 + 1] - low);
          expect(
            c.rootPlace[i * 3 + 1] - low,
            lessThan(0.02 * s.u),
            reason: '$why: foot lifted',
          );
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
    // ignore: avoid_print
    print('foot at most ${worst.toStringAsFixed(4)} m off the ground');
  });

  const attacks = ['bodySlam', 'lash', 'splash', 'swellUp', 'callBlobs'];

  // (In two halves, so they can run side by side.)
  for (var half = 0; half < 2; half++) {
    test(
      'the battle moves on every base, part ${half + 1}: from the battle idle and back to it, '
      'over the ground, standing where it stood but for the leap',
      () {
        for (var at = half; at < designs.length; at += 2) {
          final d = designs[at];
          final m = buildMonsterModel(d, FacetLook.ps1);
          final s = SlimeSpec(d);
          final idle = m.clip('battleIdle')!;
          final stood = clipWorld(m, idle, 0);
          for (final id in attacks) {
            final c = m.clip(id)!, mv = slimeMove(id)!;
            final n = c.times.length - 1;
            for (final k in [0, n]) {
              final world = clipWorld(m, c, k);
              for (final j in m.joints) {
                for (var q = 0; q < 16; q++) {
                  expect(
                    world[j.name]!.storage[q],
                    closeTo(stood[j.name]!.storage[q], 1e-3 * math.max(1, s.u)),
                    reason: '${d.name} $id key $k ${j.name}',
                  );
                }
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
              final lift = mv.lift?.call(s, share) ?? 0;
              expect(low, greaterThan(-1e-3 * s.u), reason: why);
              expect(low, closeTo(0.002 * s.u + lift, 0.01 * s.u), reason: why);
              expect(
                c.rootPlace[i * 3 + 1] - low,
                lessThan(0.02 * s.u),
                reason: '$why: foot lifted',
              );
              expect(c.rootPlace[i * 3], closeTo(0, 1e-6), reason: why);
              // (It only gets along while it is in the air.)
              if (id != 'bodySlam') {
                expect(c.rootPlace[i * 3 + 2], closeTo(0, 1e-6), reason: why);
              } else if (i > 0 && lift == 0) {
                final before = c.times[i - 1] / c.duration;
                if ((mv.lift!(s, before)) == 0) {
                  expect(
                    c.rootPlace[i * 3 + 2],
                    closeTo(c.rootPlace[i * 3 - 1], 0.005 * s.u),
                    reason: '$why slid',
                  );
                }
              }
            }
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 20)),
    );
  }

  test(
    'a flat body heaps up and throws a raised lump, its jaw on its skin',
    () {
      var flat = 0;
      for (final d in [...designs, ...t.presets.map(MonsterKit.repair)]) {
        final s = SlimeSpec(d);
        // (Nearly tall enough: its own height does most of it.)
        if (s.heapRoom < 0.15 * s.radius) continue;
        flat++;
        final m = buildMonsterModel(d, FacetLook.ps1);
        final body = [
          for (final p in m.pieces)
            if (p.name == 'body') p,
        ];
        (double, double) tall(String id, double share) {
          final c = m.clip(id)!;
          final i = (share * (c.times.length - 1)).round();
          final world = clipWorld(m, c, i);
          var top = 0.0, front = 0.0;
          for (final v in vertices(m, world, only: body)) {
            top = math.max(top, v.y);
            if (v.z > s.radius * 1.1) front = math.max(front, v.y);
          }
          return (top, front);
        }

        final rest = tall('battleIdle', 0).$1;
        for (final k in const [0.7, 0.84]) {
          expect(tall('swellUp', k).$1, greaterThan(rest * 2), reason: d.name);
        }
        if (!s.lashes) {
          expect(tall('lash', 0.42).$2, greaterThan(rest), reason: d.name);
        }
      }
      expect(flat, greaterThan(10));
    },
  );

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
        expect(cues('bodySlam'), ['hit core']);
        expect(cues('lash'), ['hit lash']);
        expect(cues('splash'), ['cast core', 'web core']);
        expect(cues('swellUp'), ['power core']);
        expect(cues('callBlobs'), ['call mouth']);
        for (final id in attacks) {
          final x = clips[id] as Map;
          expect(x['loop'], isFalse);
          expect(x['group'], 'battle');
          expect(g.animations[id]!.duration, closeTo(x['duration'], 1e-3));
          for (final e in (x['events'] as List).cast<Map>()) {
            expect(e['time'], inExclusiveRange(0, x['duration']));
          }
        }
        final s = SlimeSpec(m.design);
        expect((clips['bodySlam'] as Map)['advances'], isTrue);
        expect((clips['bodySlam'] as Map)['range'], greaterThan(0.5 * s.u));
        // (Whatever it lashes with lands out past its body.)
        expect((clips['lash'] as Map)['advances'], isFalse);
        expect(
          (clips['lash'] as Map)['range'],
          greaterThan(s.radius),
          reason: '${d.name} ${s.tendrils}',
        );
        expect((clips['splash'] as Map)['range'], isNull);
        expect((clips['swellUp'] as Map)['advances'], isFalse);
        expect((clips['callBlobs'] as Map)['advances'], isFalse);
        expect((clips['callBlobs'] as Map)['range'], isNull);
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
      expect(extras['type'], 'slime');
      expect(extras['attachPoints'], [
        'mouth', 'core', 'head_top', 'back', 'lash', //
      ]);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in slimeMoves) mv.id]);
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

  // Round, not cut: the file's own corners share their normals, so no face
  // shows by its shading in any other engine.
  test('.glb: smooth shading', () async {
    for (final d in [t.start, ...t.presets]) {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final g = await loadGltfModel(exportMonsterGlb(m), name: d.name);
      var corners = 0, flat = 0;
      void count(Node n) {
        if (!n.visible) return;
        final mesh = n.mesh;
        if (mesh != null) {
          Vector3 v(List<double> of, int i) =>
              Vector3(of[i * 3], of[i * 3 + 1], of[i * 3 + 2]);
          final idx = mesh.indices;
          for (var i = 0; i + 2 < idx.length; i += 3) {
            final a = v(mesh.positions, idx[i]);
            final b = v(mesh.positions, idx[i + 1]) - a;
            final c = v(mesh.positions, idx[i + 2]) - a;
            final f = b.cross(c);
            if (f.length < 1e-10) continue;
            f.normalize();
            for (var q = 0; q < 3; q++) {
              final nrm = v(mesh.normals, idx[i + q]);
              expect(nrm.length, closeTo(1, 0.02), reason: d.name);
              corners++;
              if (nrm.dot(f) > 0.99999) flat++;
            }
          }
        }
        n.children.forEach(count);
      }

      count(g.node);
      expect(corners, greaterThan(3000), reason: d.name);
      // (What is flat: its foot, a sword's blade, coins' faces.)
      expect(flat / corners, lessThan(0.3), reason: d.name);
    }
  });

  // Each finish as it is on the stage: the look's numbers in the file and
  // read back, and cloudy jelly thicker than clear in any other engine.
  test('.glb: the finishes', () async {
    final alpha = <String, double>{};
    for (final o in t.slot('finish')!.options) {
      final m = buildMonsterModel(
        MonsterKit.repair(t.start.copyWith(parts: {'finish': o.id})),
        FacetLook.ps1,
      );
      final glb = exportMonsterGlb(m);
      final mat =
          (glbJsonWithoutShadow(glbJson(glb)!)['materials'] as List).last
              as Map;
      expect(mat['name'], 'monster_clear');
      final say = (mat['extras'] as Map?)?['clear'] as Map?;
      if (o.id == 'solid') {
        expect(say, isNull);
        continue;
      }
      final look = monsterClear(m);
      expect(say, {
        'tint': look.tint,
        'cover': look.cover,
        'edge': look.edge,
        'shine': look.shine,
      });
      alpha[o.id] =
          (((mat['pbrMetallicRoughness'] as Map)['baseColorFactor'] as List)[3]
                  as num)
              .toDouble();
      Surface? read;
      void find(Node n) {
        for (final s in [
          ?n.material,
          for (final p in n.parts ?? const []) p.$3,
        ]) {
          if (s.name == 'monster_clear') read = s;
        }
        n.children.forEach(find);
      }

      find((await loadGltfModel(glb, name: o.id)).node);
      expect(read?.clear?.cover, look.cover, reason: o.id);
    }
    expect(alpha['cloudy'], greaterThan(alpha['clear']!));
  });
}
