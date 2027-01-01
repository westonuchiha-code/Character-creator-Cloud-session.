/// The checks the dog and the cat share: one skeleton, two animals.
library;

// The dog (package:monster_kit): its registry (presets valid, complete
// and distinct, colourways complete, shuffles valid and varied), every
// option on every build building under budget and standing on its paws,
// its leg joints bending the right way (elbow back, knee forward, hock
// back), every move keeping it on the ground with loops closing, paws
// planted while they are down in the walk, trot, run and creep, and its
// .glb opening in engine3d with every option and every clip.
import 'dart:convert';
import 'dart:io';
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

/// Every corner of [m] posed by [world]: rigid pieces on their joint,
/// skinned ones blended (as engine3d's Skin does). [skinnedOnly]: only
/// the skinned pieces' corners.
Iterable<Vector3> vertices(
  MonsterModel m,
  Map<String, Matrix4> world, {
  bool skinnedOnly = false,
}) sync* {
  for (final p in m.pieces) {
    // (Not an element's flames: their feet stand inside the body, and
    // each move sizes them; element_test.dart checks them.)
    if (p.glow) continue;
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

/// Every option of every slot on every build, and every build at the
/// sliders' ends.
List<MonsterDesign> everyBase(MonsterType t, Map<String, double> sizes) {
  final out = <MonsterDesign>[];
  for (final b in t.slot('build')!.options) {
    final base = t.start.copyWith(
      parts: {...t.start.parts, 'build': b.id},
      sizes: {...t.start.sizes, 'size': sizes[b.id]!},
    );
    for (final s in t.slots) {
      if (s.id == 'build') continue;
      for (final o in s.options) {
        out.add(
          MonsterKit.repair(
            base.copyWith(
              name: '${b.id} ${s.id}=${o.id}',
              parts: {...base.parts, s.id: o.id},
            ),
          ),
        );
      }
    }
    for (final lo in const [true, false]) {
      out.add(
        MonsterKit.repair(
          base.copyWith(
            name: '${b.id} ${lo ? 'min' : 'max'}',
            sizes: {for (final z in t.sliders) z.id: lo ? z.min : z.max},
          ),
        ),
      );
    }
    // (One slider at a time to each end.)
    for (final z in t.sliders) {
      for (final lo in const [true, false]) {
        out.add(
          MonsterKit.repair(
            base.copyWith(
              name: '${b.id} ${z.id} ${lo ? 'min' : 'max'}',
              sizes: {...base.sizes, z.id: lo ? z.min : z.max},
            ),
          ),
        );
      }
    }
  }
  return out;
}

/// A kind these checks run on: [type], each build's own size ([sizes]),
/// its [moves] and the gait each steps by.
class Pet {
  Pet(this.type, this.sizes, this.moves, this.gait);
  final MonsterType type;
  final Map<String, double> sizes;
  final List<DogMove> moves;
  final DogGait? Function(String id) gait;

  /// Every design the checks go through, on every build.
  late final designs = everyBase(type, sizes);

  List<String> get builds => [
    for (final o in type.slot('build')!.options) o.id,
  ];
}

final dogPet = Pet(
  dogType,
  const {
    'standard': 0.55,
    'slender': 0.7,
    'heavy': 0.75,
    'longLow': 0.5,
    'small': 0.3,
  },
  dogMoves,
  dogGait,
);

final catPet = Pet(
  catType,
  const {
    'standard': 0.26,
    'slender': 0.28,
    'cobby': 0.25,
    'large': 0.34,
    'kitten': 0.15,
    'bigCat': 1.1,
  },
  catMoves,
  catGait,
);

/// The kind itself: its registry, and the poses every build shares.
void petKindChecks(Pet pet) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = pet.type, sizes = pet.sizes;

  test('the start and every preset are valid, complete and distinct', () {
    final all = [t.start, ...t.presets];
    for (final d in all) {
      expect(MonsterKit.validate(d), isEmpty, reason: d.name);
      expect(MonsterKit.repair(d), d, reason: d.name);
      for (final s in t.slots) {
        expect(d.parts[s.id], isNotNull, reason: '${d.name} ${s.id}');
      }
      for (final c in t.channels) {
        expect(d.colors[c.id], isNotNull, reason: '${d.name} ${c.id}');
      }
    }
    expect({for (final d in t.presets) d.name}.length, t.presets.length);
    expect(MonsterKit.types[t.id], same(t));
  });

  test('shuffle is repeatable, valid and varied; colourways complete', () {
    final seen = <String>{};
    for (var i = 0; i < 40; i++) {
      final a = MonsterKit.shuffle(t.start, null, i);
      final b = MonsterKit.shuffle(t.start, null, i);
      expect(a, b);
      expect(MonsterKit.validate(a), isEmpty);
      seen.add(a.parts.toString());
    }
    expect(seen.length, greaterThan(30));
    for (final w in t.colorways) {
      for (final c in t.channels) {
        expect(w.colors[c.id], isNotNull, reason: '${w.label} ${c.id}');
      }
    }
  });

  test('sat, its knees fold up in front; asleep, it is down, eyes shut', () {
    for (final b in t.slot('build')!.options) {
      final d = MonsterKit.repair(
        t.start.copyWith(
          parts: {...t.start.parts, 'build': b.id},
          sizes: {...t.start.sizes, 'size': sizes[b.id]!},
        ),
      );
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = DogSpec(d);
      final sit = clipWorld(m, m.clip('sit')!, 0);
      for (final side in const ['L', 'R']) {
        expect(
          sit['knee$side']!.getTranslation().z,
          greaterThan(sit['hip$side']!.getTranslation().z),
          reason: '${b.id} knee$side',
        );
      }
      final asleep = clipWorld(m, m.clip('sleep')!, 0);
      final trunk = MonsterModel(
        design: m.design,
        look: m.look,
        joints: m.joints,
        pieces: [
          for (final p in m.pieces)
            if (p.name == 'torso') p,
        ],
        page: m.page,
        pageSize: m.pageSize,
        clips: m.clips,
        attach: m.attach,
        facts: m.facts,
      );
      var low = double.infinity;
      for (final v in vertices(trunk, asleep)) {
        low = math.min(low, v.y);
      }
      expect(low, lessThan(0.2 * s.u), reason: '${b.id} hovers asleep');
      double lid(String move) =>
          m.clip(move)!.rotations['lidL']![3].abs(); // (w: 1 open.)
      expect(lid('idle'), greaterThan(0.99), reason: b.id);
      expect(lid('sleep'), lessThan(0.3), reason: b.id);
    }
  });

  test('every build has a test file, and together they miss nothing', () {
    for (final b in pet.builds) {
      expect(
        File('test/${t.id}_${b.toLowerCase()}_test.dart').existsSync(),
        isTrue,
        reason: b,
      );
      expect(pet.sizes[b], isNotNull, reason: b);
    }
    expect(
      [for (final b in pet.builds) ..._on(pet, b)].length,
      pet.designs.length,
    );
  });
}

/// [pet]'s designs on [build].
List<MonsterDesign> _on(Pet pet, String build) => [
  for (final d in pet.designs)
    if (d.parts['build'] == build) d,
];

/// [build] with several sliders at their ends at once: short legs under a
/// deep body, short legs and a long tail, all legs and length, and a big
/// head on the smallest body.
List<MonsterDesign> _ends(Pet pet, String build) {
  final t = pet.type;
  double end(String id, bool most) {
    final z = t.sliders.firstWhere((z) => z.id == id);
    return most ? z.max : z.min;
  }

  MonsterDesign at(String name, Map<String, bool> ends) => MonsterKit.repair(
    t.start.copyWith(
      name: '$build $name',
      parts: {...t.start.parts, 'build': build},
      sizes: {
        ...t.start.sizes,
        'size': pet.sizes[build]!,
        for (final e in ends.entries) e.key: end(e.key, e.value),
      },
    ),
  );
  return [
    at('short and deep', {'legs': false, 'bulk': true}),
    at('short, long tail', {'legs': false, 'tail': true}),
    at('leggy and long', {
      'legs': true,
      'length': true,
      'neck': true,
      'bulk': false,
    }),
    at('big head', {
      'size': false,
      'bulk': false,
      'length': false,
      'head': true,
      'muzzle': true,
      'ears': true,
    }),
  ];
}

/// Every option, size and move on one [build] (a file each, so that no
/// file takes long and they run side by side).
void petBuildChecks(Pet pet, String build) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = pet.type, moves = pet.moves, gait = pet.gait;
  final designs = _on(pet, build);
  // (Each is built once, for all the checks.)
  final built = <MonsterDesign, MonsterModel>{};
  MonsterModel modelOf(MonsterDesign d) =>
      built[d] ??= buildMonsterModel(d, FacetLook.ps1);

  test('every option builds, stands and fits its budget', () {
    var most = 0;
    for (final d in designs) {
      final m = modelOf(d);
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      final s = DogSpec(d);
      expect(lo.y, greaterThanOrEqualTo(-1e-6), reason: d.name);
      expect(lo.y, lessThan(0.02 * s.u), reason: d.name);
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      expect(m.facts['rig'], t.id);
      // The belly clears the ground on every build.
      final body = m.joint('body').bind;
      expect(
        body.y + s.trunk.point(0.3, math.pi).y,
        greaterThan(0.05 * s.u),
        reason: d.name,
      );
    }
    // ignore: avoid_print
    print('${designs.length} ${t.id}s, at most $most triangles');
  });

  test('legs bend the right way, standing and in every gait', () {
    for (final d in designs) {
      final m = modelOf(d);
      void check(Map<String, Vector3> at, String why) {
        for (final side in const ['L', 'R']) {
          Vector3 p(String j) => at['$j$side']!;
          // (How far the middle joint sits in front of the line from
          // the joint above it to the one below.)
          double fore(Vector3 a, Vector3 b, Vector3 c) {
            final k = ((b.y - a.y) / (c.y - a.y)).clamp(0.0, 1.0);
            return b.z - (a.z + (c.z - a.z) * k);
          }

          final u = DogSpec(d).u;
          // Front: the elbow behind the shoulder-wrist line.
          expect(
            fore(p('shoulder'), p('elbow'), p('wrist')),
            lessThan(0.002 * u),
            reason: '$why elbow',
          );
          // Hind: the knee in front, the hock behind.
          expect(
            fore(p('hip'), p('knee'), p('hock')),
            greaterThan(-0.002 * u),
            reason: '$why knee',
          );
          expect(
            fore(p('knee'), p('hock'), p('pawH')),
            lessThan(0.002 * u),
            reason: '$why hock',
          );
          // The knee up by the belly: above the hock, below the hip.
          expect(p('knee').y, greaterThan(p('hock').y), reason: '$why knee');
          expect(p('elbow').y, greaterThan(p('wrist').y), reason: why);
        }
      }

      final rest = {for (final j in m.joints) j.name: j.bind};
      check(rest, d.name);
      // In every gait each joint keeps bending the way it does standing
      // (never through straight and out the other side).
      // (Which way a joint is bent, seen from the side, and how far:
      // the cross of the bone above it and the bone below.)
      double bend(Map<String, Vector3> at, String a, String b, String c) =>
          (at[b]! - at[a]!).cross(at[c]! - at[b]!).x;
      const chains = [
        ('shoulder', 'elbow', 'wrist'),
        ('hip', 'knee', 'hock'),
        ('knee', 'hock', 'pawH'),
      ];
      final u = DogSpec(d).u;
      for (final id in const ['walk', 'trot', 'run', 'creep']) {
        final c = m.clip(id)!;
        for (var i = 0; i < c.times.length; i++) {
          final w = clipWorld(m, c, i);
          final at = {
            for (final e in w.entries) e.key: e.value.getTranslation(),
          };
          for (final side in const ['L', 'R']) {
            for (final (a, b, cc) in chains) {
              final r = bend(rest, '$a$side', '$b$side', '$cc$side');
              final now = bend(at, '$a$side', '$b$side', '$cc$side');
              expect(r.abs(), greaterThan(1e-3 * u * u));
              expect(
                now * r.sign,
                greaterThan(0.05 * r.abs()),
                reason:
                    '${d.name} $id ${c.times[i].toStringAsFixed(2)} $b$side',
              );
            }
          }
        }
      }
    }
  });

  test('paws stay planted while they are down', () {
    var worst = 0.0;
    for (final d in designs) {
      final m = modelOf(d);
      final s = DogSpec(d);
      for (final id in const ['walk', 'trot', 'run', 'creep']) {
        final c = m.clip(id)!;
        final g = gait(id)!;
        expect(c.rootSpeed!, closeTo(g.speed(s), 1e-9));
        expect(c.duration, closeTo(g.seconds(s), 1e-9));
        final n = c.times.length - 1;
        for (final (k, paw) in const [
          'pawHL',
          'pawFL',
          'pawHR',
          'pawFR',
        ].indexed) {
          // (The keys at which this paw is down, in its stride's order.)
          final down = <(double, Vector3)>[];
          for (var i = 0; i < n; i++) {
            final ph = (c.times[i] / c.duration - g.phase[k]) % 1.0;
            if (ph > g.duty) continue;
            final at = clipWorld(m, c, i)[paw]!.getTranslation();
            // (Where it is on the ground the dog is travelling over.)
            down.add((ph, at + Vector3(0, 0, c.rootSpeed! * ph * c.duration)));
          }
          expect(down.length, greaterThanOrEqualTo(2), reason: '${d.name} $id');
          down.sort((a, b) => a.$1.compareTo(b.$1));
          final first = down.first.$2;
          for (final (ph, at) in down) {
            final why = '${d.name} $id $paw at ${ph.toStringAsFixed(2)}';
            final slip = math.sqrt(
              math.pow(at.x - first.x, 2) + math.pow(at.z - first.z, 2),
            );
            worst = math.max(worst, slip / s.u);
            expect(slip, lessThan(0.004 * s.u), reason: why);
            expect(at.y, closeTo(first.y, 0.004 * s.u), reason: why);
          }
        }
      }
    }
    // ignore: avoid_print
    print('worst slip ${(worst * 100).toStringAsFixed(3)}% of the size');
  });

  test('no paw goes into the body, in any move', () {
    final made = [
      for (final p in t.presets)
        if (p.parts['build'] == build) p,
    ];
    for (final (d, most) in [
      // (Ready-made ones, every option and every slider at its ends, and
      // several sliders at their ends at once: shares of the size.)
      for (final d in made) (d, 0.05),
      for (final d in designs) (d, petPawRed),
      for (final d in _ends(pet, build)) (d, 0.09),
    ]) {
      petPawDepths(modelOf(d)).forEach((id, p) {
        expect(
          p.depth,
          lessThan(most),
          reason: '${d.name} $id ${p.paw} at ${p.at.toStringAsFixed(2)}',
        );
      });
    }
  });

  test('every move: on the ground, nothing through it, loops close', () {
    final some = [
      for (var i = 0; i < designs.length; i += 7) designs[i],
      for (final p in t.presets)
        if (p.parts['build'] == build) p,
      // (What hangs lowest: every coat, the longest fur at both ends of
      // every size, and the biggest ears.)
      for (final c in t.slot('coat')!.options)
        t.start.copyWith(
          name: '$build ${c.id} coat',
          parts: {...t.start.parts, 'build': build, 'coat': c.id},
        ),
      for (final lo in const [true, false])
        t.start.copyWith(
          name: '$build long coat ${lo ? 'min' : 'max'}',
          parts: {...t.start.parts, 'build': build, 'coat': 'long'},
          sizes: {for (final z in t.sliders) z.id: lo ? z.min : z.max},
        ),
      ..._ends(pet, build),
      t.start.copyWith(
        name: '$build biggest ears',
        parts: {
          ...t.start.parts,
          'build': build,
          'collar': 'bandana',
          'ears': t.id == 'dog' ? 'long' : 'catLarge',
        },
        sizes: {...t.start.sizes, 'head': 1.35, 'ears': 1.6, 'neck': 1.4},
      ),
    ];
    for (final d in some) {
      final m = modelOf(MonsterKit.repair(d));
      final s = DogSpec(m.design);
      expect([for (final c in m.clips) c.id], [for (final mv in moves) mv.id]);
      for (final c in m.clips) {
        for (var i = 0; i < c.times.length; i += 3) {
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          final why = '${d.name} ${c.id} at ${c.times[i].toStringAsFixed(2)}';
          expect(low, greaterThan(-0.012 * s.u), reason: why);
          // (Only a jump leaves the ground.)
          expect(low, lessThan(0.3 * s.u), reason: why);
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
      for (final id in const ['walk', 'trot', 'run', 'creep']) {
        expect(m.clip(id)!.rootSpeed, greaterThan(0));
      }
      // Every move the rat has but its own few, so a battle game that uses
      // the shared ones runs it unchanged.
      for (final mv in ratMoves) {
        if (ratOwnMoves.contains(mv.id)) continue;
        expect(m.clip(mv.id), isNotNull, reason: mv.id);
      }
    }
  });
}

/// The .glb: every option and move comes back from the file.
void petExportChecks(Pet pet) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = pet.type, sizes = pet.sizes, moves = pet.moves;

  // The exported file: every option of every slot is in one of these,
  // each on a different build.
  final exported = <MonsterDesign>[t.start, ...t.presets];
  {
    final builds = [for (final o in t.slot('build')!.options) o.id];
    var k = 0;
    final most = t.slots.map((s) => s.options.length).reduce(math.max);
    for (var i = 0; i < most; i++) {
      for (final b in builds) {
        if (k++ % builds.length != i % builds.length && i >= builds.length) {
          continue;
        }
        exported.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: 'option $i on $b',
              parts: {
                for (final s in t.slots)
                  s.id: s.options[i % s.options.length].id,
                'build': b,
              },
              sizes: {...t.start.sizes, 'size': sizes[b]!},
              colors: t.colorways[i % t.colorways.length].colors,
            ),
          ),
        );
      }
    }
  }

  // (And one of each whose short legs bring a paw into its body, so the
  // markers have something to say.)
  exported.add(_ends(pet, pet.builds[2]).first);

  test('the fit markers say where a paw meets the body', () {
    final said =
        petFitMarkers(buildMonsterModel(exported.last, FacetLook.ps1))['moves']!
            as Map;
    expect(
      (said['clips'] as Map).values.where(
        (c) => (c as Map)['marker'] != 'green',
      ),
      isNotEmpty,
    );
  });

  test('the exported files hold every option between them', () {
    for (final s in t.slots) {
      expect(
        {for (final d in exported) d.parts[s.id]},
        containsAll([for (final o in s.options) o.id]),
        reason: s.id,
      );
    }
  });

  for (final d in exported) {
    test('.glb: ${d.name}', () async {
      final fixed = MonsterKit.repair(d);
      final m = buildMonsterModel(fixed, FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], t.id);
      expect(extras['attachPoints'], [
        'mouth',
        'core',
        'head_top',
        'back',
        'tail_tip',
        'collar',
      ]);
      final fit = (extras['fitMarkers'] as Map)['moves'] as Map;
      expect(fit['blocks'], isFalse);
      expect((fit['clips'] as Map).keys, [for (final mv in moves) mv.id]);
      expect(jsonDecode(jsonEncode(petFitMarkers(m)['moves'])), fit);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in moves) mv.id]);
      // The design comes back whole: every slot, slider and colour.
      final back = MonsterDesign.fromJson(monsterGlbDesign(glb))!;
      expect(back, fixed);
      for (final s in t.slots) {
        expect(back.parts[s.id], fixed.parts[s.id]);
      }
      final g = await loadGltfModel(glb, name: d.name);
      expect(g.animations.keys.toSet(), names.toSet());
      // Every move plays: its keys are in the file, its length right.
      for (final c in m.clips) {
        expect(
          g.animations[c.id]!.duration,
          closeTo(c.duration, 1e-3),
          reason: c.id,
        );
      }
      var tris = 0;
      final nodes = <String>{};
      void count(Node n) {
        // (Its shadow is hidden, and no part of it.)
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        nodes.add(n.name);
        n.children.forEach(count);
      }

      count(g.node);
      expect(tris, m.triangles);
      // The skeleton a game drives: every joint by name.
      for (final j in m.joints) {
        expect(nodes, contains(j.name), reason: j.name);
      }
      if (fixed.parts['collar'] != 'none') {
        expect(m.pieces.any((p) => p.name == 'collar'), isTrue);
      }
    });
  }
}
