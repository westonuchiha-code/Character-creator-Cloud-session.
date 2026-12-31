// The slime's jelly cubes and what a slime digests: every size of them under
// budget, what they swallowed inside them at rest and in every move, each of
// it eaten away in three stages, their jelly swinging on after it stops (a
// small one faster than a big one), a face sitting on their flat front, and
// all of it in the .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/slime/moves.dart';
import 'package:monster_kit/src/slime/relics.dart';

MonsterDesign _cube(
  Map<String, String> parts, {
  Map<String, double> sliders = const {},
}) {
  final d = MonsterKit.of('slime')!.presets
      .firstWhere((d) => d.name == 'Jelly Cube');
  return MonsterKit.repair(
    d.copyWith(parts: {...d.parts, ...parts}, sizes: {...d.sizes, ...sliders}),
  );
}

/// Every joint's matrix at key [i] of [c], its size too.
Map<String, Matrix4> _world(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  Vector3 three(Float32List f) => Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]);
  for (final j in m.joints) {
    final r = c.rotations[j.name]!, up = j.parent;
    final moved = c.places[j.name], size = c.scales[j.name];
    final local = Matrix4.compose(
      up == null
          ? three(c.rootPlace)
          : (moved != null ? three(moved) : j.bind - m.joint(up).bind),
      Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
      size == null ? Vector3.all(1) : three(size),
    );
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

List<Vector3> _posed(
  MonsterModel m,
  Map<String, Matrix4> world,
  MonsterPiece p,
) {
  final pos = p.mesh.positions, skin = p.skin;
  final at = m.joint(p.joint).bind;
  return [
    for (var i = 0; i + 2 < pos.length; i += 3)
      if (skin == null)
        world[p.joint]!.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2]))
      else
        [
          for (var q = 0; q < 4; q++)
            if (skin.weight[i ~/ 3 * 4 + q] > 0)
              world[skin.joints[skin.index[i ~/ 3 * 4 + q]]]!.transformed3(
                    Vector3(pos[i], pos[i + 1], pos[i + 2]) +
                        at -
                        m.joint(skin.joints[skin.index[i ~/ 3 * 4 + q]]).bind,
                  ) *
                  skin.weight[i ~/ 3 * 4 + q],
        ].reduce((a, b) => a + b),
  ];
}

/// Whether [p] is inside the closed skin [at], [idx]: a line up from it comes
/// out once.
bool _inside(Vector3 p, List<Vector3> at, List<int> idx) {
  var out = 0;
  for (var i = 0; i + 2 < idx.length; i += 3) {
    final a = at[idx[i]], b = at[idx[i + 1]], c = at[idx[i + 2]];
    final d = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z);
    if (d.abs() < 1e-14) continue;
    final u = ((p.x - a.x) * (c.z - a.z) - (c.x - a.x) * (p.z - a.z)) / d;
    final v = ((b.x - a.x) * (p.z - a.z) - (p.x - a.x) * (b.z - a.z)) / d;
    if (u < 0 || v < 0 || u + v > 1) continue;
    if (a.y + (b.y - a.y) * u + (c.y - a.y) * v > p.y) out++;
  }
  return out.isOdd;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = MonsterKit.of('slime')!;
  const meals = ['oldSkull', 'armour', 'arms', 'meal'];
  const cubes = ['block', 'squishy'];

  test('every size and proportion of a jelly cube, whatever is in it, fits '
      'its budget and holds what it swallowed', () {
    for (final (n, (shape, inside)) in [
      for (final s in cubes)
        for (final i in meals) (s, i),
    ].indexed) {
      for (final end in [0.0, 0.5, 1.0]) {
        final d = _cube(
          {
            'shape': shape,
            'inside': inside,
            'digest': const ['whole', 'part', 'most', 'mixed'][n % 4],
            'eyes': 'cyclops',
            'mouth': 'fanged',
            'tendrils': 'many',
          },
          sliders: {
            for (final s in t.sliders) s.id: s.min + (s.max - s.min) * end,
          },
        );
        final m = buildMonsterModel(d, FacetLook.ps1), s = SlimeSpec(d);
        final why = '$shape $inside $end';
        expect(m.triangles, lessThan(3200), reason: why);
        expect(s.relics, hasLength(inside == 'meal' ? 6 : greaterThan(0)));
        for (final r in s.relics) {
          for (final p in s.thingHull(r)) {
            expect(s.contains(p, 0.02), isTrue, reason: '$why ${r.kind}');
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('what it swallowed stays inside it in every move', () {
    for (final (shape, inside, size) in [
      ('block', 'meal', 2.6),
      ('squishy', 'armour', 0.3),
      ('dome', 'arms', 0.6),
      ('block', 'oldSkull', 0.5),
    ]) {
      final m = buildMonsterModel(
        _cube({'shape': shape, 'inside': inside}, sliders: {'size': size}),
        FacetLook.ps1,
      );
      final body = m.pieces.firstWhere((p) => p.name == 'body');
      final held = m.pieces.where((p) => p.name.startsWith('relic'));
      expect(held, isNotEmpty);
      final poking = <String>[];
      for (final c in m.clips) {
        for (var i = 0; i < c.times.length; i += 5) {
          final world = _world(m, c, i);
          final skin = _posed(m, world, body);
          for (final p in held.where((p) => !p.clear)) {
            final at = _posed(m, world, p);
            var out = 0, all = 0;
            for (var q = 0; q < at.length; q += 11, all++) {
              // (Tried a hair to each side too: a line up along an edge of the
              // skin meets both its faces, or neither.)
              if (![
                for (final d in const [0.0, 1.3e-4, -0.9e-4])
                  _inside(
                    at[q] + Vector3(d, 0, d * 0.7),
                    skin,
                    body.mesh.indices,
                  ),
              ].contains(true)) {
                out++;
              }
            }
            if (out > 0) {
              poking.add('$shape $inside ${c.id} key $i: ${p.name} $out/$all');
            }
          }
        }
      }
      expect(poking, isEmpty);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test(
    'each thing is eaten away in three stages, to an edge in its picture',
    () {
      for (final e in relicPatches.entries) {
        final r = Relic.of(e.key);
        expect(r.triangles, inInclusiveRange(60, 600), reason: e.key);
        final w = (e.value.w * 2).round(), h = (e.value.h * 2).round();
        final left = [
          for (var s = 0; s < 3; s++)
            r
                .paint(w, h, s, bone: 0xFFE0CC9C, steel: 0xFFB8C0C8)
                .where((c) => c != 0)
                .length,
        ];
        expect(left[0], w * h, reason: '${e.key}: whole');
        expect(left[1], lessThan(left[0]), reason: e.key);
        expect(left[2], lessThan(left[1]), reason: e.key);
        expect(left[2], greaterThan(0), reason: e.key);
        expect(r.kept(2).length, lessThan(r.kept(0).length), reason: e.key);
      }
      final skull = Relic.of('oldSkull');
      expect(
        skull.kept(0, withJaw: false).length,
        lessThan(skull.kept(0).length),
      );
    },
  );

  test('a jelly cube swings on after a landing, less each time; a small one '
      'faster than a big one', () {
    final turns = <double>[];
    for (final size in [0.3, 2.6]) {
      final rig = SlimeRig(SlimeSpec(_cube({}, sliders: {'size': size})));
      final mv = slimeMove('happy')!;
      final length = mv.duration(rig.spec), pose = slimeJelly(rig, mv);
      // (Once the move itself has let go of it.)
      final swing = [
        for (var i = 0; i <= 600; i++)
          pose(length * (0.47 + 0.52 * i / 600)).squash,
      ];
      final peaks = <double>[];
      var last = 0;
      for (var i = 1; i < 600; i++) {
        final a = swing[i] - swing[i - 1], b = swing[i + 1] - swing[i];
        if (a * b < 0) {
          peaks.add(swing[i].abs());
          if (last > 0 && turns.length < (size < 1 ? 1 : 2)) {
            turns.add((i - last) * length * 0.52 / 600);
          }
          last = i;
        }
      }
      expect(peaks.length, greaterThan(2), reason: '$size');
      for (var i = 1; i < peaks.length; i++) {
        expect(peaks[i], lessThan(peaks[i - 1]), reason: '$size: $peaks');
      }
    }
    expect(turns[0], lessThan(turns[1] * 0.6));
    // (Every other slime's moves are as they were.)
    final dome = SlimeRig(SlimeSpec(_cube({'shape': 'dome'})));
    final idle = slimeMove('idle')!;
    final a = slimeJelly(dome, idle)(0.7);
    final b = idle.pose(dome, 0.7, idle.duration(dome.spec));
    expect([a.squash, a.tilt, a.roll], [b.squash, b.tilt, b.roll]);
  });

  test('eyes sit on its flat front, clear of its edges', () {
    for (final shape in cubes) {
      for (final eyes in [
        'round',
        'dots',
        'angry',
        'cyclops',
        'beady',
        'glow',
      ]) {
        for (final gap in [0.0, 1.0]) {
          final slider = t.slider('eyeGap')!, high = t.slider('face')!;
          final s = SlimeSpec(
            _cube(
              {'shape': shape, 'eyes': eyes, 'mouth': 'smile'},
              sliders: {
                'eyeGap': slider.min + (slider.max - slider.min) * gap,
                'face': high.max,
              },
            ),
          );
          for (final e in s.eyes) {
            expect(e.normal.z, greaterThan(0.75), reason: '$shape $eyes $gap');
            expect(e.at.x.abs(), lessThan(0.75 * s.radius));
          }
        }
      }
    }
  });

  test('.glb: what it digests, its bubbles, its holes and its moves', () async {
    final m = buildMonsterModel(
      _cube({'inside': 'meal', 'digest': 'mixed'}, sliders: {'size': 2.6}),
      FacetLook.ps1,
    );
    final glb = exportMonsterGlb(m), json = glbJson(glb)!;
    final names = [for (final n in json['nodes'] as List) (n as Map)['name']];
    expect(names, containsAll(SlimeSpec.relicJoints));
    expect(names, containsAll(SlimeSpec.fizzJoints));
    // (Eaten edges are cut out by the picture's own alpha.)
    final modes = [
      for (final x in json['materials'] as List)
        if ((x as Map)['name'] == 'monster') x['alphaMode'],
    ];
    expect(modes, ['MASK']);
    for (final a in json['animations'] as List) {
      final paths = {
        for (final c in (a as Map)['channels'] as List)
          (
            names[((c as Map)['target'] as Map)['node'] as int],
            (c['target'] as Map)['path'],
          ),
      };
      for (final j in [...SlimeSpec.relicJoints, ...SlimeSpec.fizzJoints]) {
        expect(paths, contains((j, 'translation')), reason: '${a['name']}');
        expect(paths, contains((j, 'scale')), reason: '${a['name']}');
      }
    }
    final g = await loadGltfModel(glb, name: 'cube');
    expect(g.animations.keys.toSet(), {for (final c in m.clips) c.id});
    var tris = 0;
    void count(Node n) {
      if (!n.visible) return;
      tris += n.mesh?.triangleCount ?? 0;
      n.children.forEach(count);
    }

    count(g.node);
    expect(tris, m.triangles);
    final swallowed = m.facts['swallowed'] as List;
    expect(
      [for (final x in swallowed) (x as Map)['thing']],
      [
        'oldSkull',
        'helmet',
        'breastplate',
        'shield',
        'relicSword',
        'greave', //
      ],
    );
    // Bubbles rise: up from what they come off, then again.
    final idle = m.clip('idle')!, up = idle.places['fizz1']!;
    var most = 0.0;
    for (var i = 0; i < idle.times.length; i++) {
      most = math.max(most, up[i * 3 + 1] - up[1]);
    }
    expect(most, greaterThan(0.2 * SlimeSpec(m.design).height));
  });
}
