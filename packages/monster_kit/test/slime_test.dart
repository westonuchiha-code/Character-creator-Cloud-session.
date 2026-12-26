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

  for (final d in [t.start, t.presets.first, t.presets.last]) {
    test('.glb: ${d.name}', () async {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], 'slime');
      expect(extras['attachPoints'], ['mouth', 'core', 'head_top', 'back']);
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
        tris += n.mesh?.triangleCount ?? 0;
        n.children.forEach(count);
      }

      count(g.node);
      expect(tris, m.triangles);
    });
  }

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
      final mat = (glbJson(glb)!['materials'] as List).last as Map;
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
