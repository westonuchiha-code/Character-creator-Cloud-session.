// The fairy: her registry (start, presets, colourways, shuffle), every
// option on every base (each wings x skin x clothes, and every option in
// every dress at the sliders' ends) building under budget, always dressed,
// her wings joined to her back, every move over the ground (lying on it
// only when knocked out), loops closing, battle moves starting and ending
// in her battle hover, and her .glb opening in engine3d with her wings,
// parts, clips and effects. Her grown parts: every option shows, the
// heaviest of all together stays under budget, a new tail sways in every move
// and in the file, and a torn wing is one piece with no loose scraps.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, readExportBounds;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/fairy/figure.dart' show keepLast;

import 'pet_checks.dart' show clipWorld, vertices;

const _wings = ['wing_L', 'wing_low_L', 'wing_R', 'wing_low_R'];

List<MonsterDesign> everyBase() {
  final t = fairyType;
  final out = <MonsterDesign>[];
  var k = 0;
  const base = {'wings', 'skin', 'clothes'};
  final others = [
    for (final s in t.slots)
      if (!base.contains(s.id)) s,
  ];
  for (final w in t.slot('wings')!.options) {
    for (final s in t.slot('skin')!.options) {
      for (final c in t.slot('clothes')!.options) {
        out.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: '${w.id}/${s.id}/${c.id}',
              parts: {
                'wings': w.id,
                'skin': s.id,
                'clothes': c.id,
                for (final (i, o) in others.indexed)
                  o.id: o.options[(k * (i + 1) + i) % o.options.length].id,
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
      for (final c in t.slot('clothes')!.options) {
        for (final lo in const [true, false]) {
          out.add(
            MonsterKit.repair(
              t.start.copyWith(
                name: '${s.id}=${o.id} ${c.id} ${lo ? 'min' : 'max'}',
                parts: {...t.start.parts, 'clothes': c.id, s.id: o.id},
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

/// The corners of the pieces of [m] named [names], in [world].
List<Vector3> _of(
  MonsterModel m,
  Map<String, Matrix4> world,
  Iterable<String> names,
) => vertices(
  MonsterModel(
    design: m.design,
    look: m.look,
    joints: m.joints,
    pieces: [
      for (final p in m.pieces)
        if (names.contains(p.name)) p,
    ],
    page: m.page,
    pageSize: m.pageSize,
    clips: const [],
    attach: const [],
    facts: const {},
  ),
  world,
).toList();

double _near(List<Vector3> a, List<Vector3> b) {
  var best = double.infinity;
  for (final p in a) {
    for (final q in b) {
      best = math.min(best, p.distanceToSquared(q));
    }
  }
  return math.sqrt(best);
}

/// How many corners of the file's drawn mesh lean most on each joint.
Map<String, int> _cornersOnJoints(Uint8List glb) {
  final json = glbJson(glb)!;
  final bin = ByteData.sublistView(
    glb,
    20 + ByteData.sublistView(glb).getUint32(12, Endian.little) + 8,
  );
  List<num> read(int accessor) {
    final a = (json['accessors'] as List)[accessor] as Map;
    final v = (json['bufferViews'] as List)[a['bufferView'] as int] as Map;
    final at = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final n = (a['count'] as int) * 4;
    final kind = a['componentType'] as int;
    final size = const {5121: 1, 5123: 2, 5126: 4}[kind]!;
    final stride = v['byteStride'] as int? ?? 4 * size;
    return [
      for (var i = 0; i < n; i++)
        switch ((kind, at + (i ~/ 4) * stride + (i % 4) * size)) {
          (5121, final p) => bin.getUint8(p),
          (5123, final p) => bin.getUint16(p, Endian.little),
          (_, final p) => bin.getFloat32(p, Endian.little),
        },
    ];
  }

  final nodes = json['nodes'] as List;
  final joints = ((json['skins'] as List).first as Map)['joints'] as List;
  final out = <String, int>{};
  final seen = <int>{};
  final mesh = (json['meshes'] as List).first as Map;
  for (final p in mesh['primitives'] as List) {
    final at = (p as Map)['attributes'] as Map;
    if (!seen.add(at['JOINTS_0'] as int)) continue;
    final j = read(at['JOINTS_0'] as int), w = read(at['WEIGHTS_0'] as int);
    for (var i = 0; i < j.length; i += 4) {
      var best = 0;
      for (var q = 1; q < 4; q++) {
        if (w[i + q] > w[i + best]) best = q;
      }
      final node = nodes[joints[j[i + best].toInt()] as int] as Map;
      out.update(node['name'] as String, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return out;
}

Map<String, int> _cornersOfPieces(MonsterModel m) {
  final out = <String, int>{};
  void add(String j, int n) => out.update(j, (o) => o + n, ifAbsent: () => n);
  for (final p in m.pieces) {
    final skin = p.skin;
    if (skin == null) {
      add(p.joint, p.mesh.vertexCount);
      continue;
    }
    for (var i = 0; i < p.mesh.vertexCount; i++) {
      var best = 0;
      for (var q = 1; q < 4; q++) {
        if (skin.weight[i * 4 + q] > skin.weight[i * 4 + best]) best = q;
      }
      add(skin.joints[skin.index[i * 4 + best]], 1);
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = fairyType;

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'fairy');
      expect(r.parts.length, t.slots.length);
      expect(r.sizes.length, t.sliders.length);
      expect(r.colors.length, t.channels.length);
      expect(MonsterDesign.fromJson(jsonDecode(jsonEncode(r.toJson()))), r);
    }
    expect(
      {for (final p in t.presets) jsonEncode(MonsterKit.repair(p).parts)}
          .length,
      t.presets.length,
    );
    expect({for (final p in t.presets) p.name}.length, t.presets.length);
    expect(MonsterKit.types['fairy'], same(t));
    expect([for (final m in t.moves) m.id], [for (final m in fairyMoves) m.id]);
    // She is always dressed, and always has her wings.
    for (final id in const ['clothes', 'wings']) {
      expect(t.slot(id)!.options.map((o) => o.id), isNot(contains('none')));
    }
    // The moves every monster has, for a battle to call.
    expect(
      fairyMoves.map((m) => m.id),
      containsAll(const [
        'idle', 'battleIdle', 'attack', 'castMagic', 'hit', 'guard', //
        'dodge', 'ko', 'victory',
      ]),
    );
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
    final keys = {for (final c in t.channels) c.id};
    final cs = <String>{};
    for (final w in t.colorways) {
      expect(w.colors.keys.toSet(), keys, reason: w.label);
      expect(cs.add(jsonEncode(w.colors)), isTrue, reason: w.label);
    }
  });

  test('her eyes are painted where each of her faces has them', () {
    for (final o in t.slot('face')!.options) {
      final f = FairySpec(t.start.copyWith(parts: {'face': o.id})).figure;
      for (final (i, (x, y, _)) in f.findEyes().indexed) {
        // (Within about half a texel of her 512 picture: her hair's shade on her
        // face moves what is found a little.)
        expect(f.eyes()[i].$1, closeTo(x, 1.2e-3), reason: o.id);
        expect(f.eyes()[i].$2, closeTo(y, 1.2e-3), reason: o.id);
      }
    }
  });

  final designs = everyBase();

  test('every base builds under budget and has her wings joined to '
      'her back', () {
    var most = 0;
    var gap = 0.0;
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final h = d.sizes['size']!;
      final (lo, hi) = m.bounds;
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      // (Its bones' own pose stands on the ground; every move floats.)
      expect(lo.y, closeTo(0, 0.01 * h), reason: d.name);
      expect(m.facts['bodyHeight'], closeTo(h, 1e-6), reason: d.name);
      final names = {for (final p in m.pieces) p.name};
      expect(names, containsAll(['body', ..._wings]), reason: d.name);
      final rest = {
        for (final j in m.joints) j.name: Matrix4.translation(j.bind),
      };
      final body = _of(m, rest, const ['body']);
      for (final w in _wings) {
        final g = _near(_of(m, rest, [w]), body) / h;
        gap = math.max(gap, g);
        expect(g, lessThan(0.03), reason: '${d.name} $w');
      }
    }
    // ignore: avoid_print
    print(
      '${designs.length} fairies, at most $most triangles; '
      'wings within ${gap.toStringAsFixed(4)} of her height of a body corner',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('every move: over the ground, down on it only when knocked out; '
      'loops close; battle moves start and end in her battle hover', () {
    final some = [
      for (var i = 0; i < designs.length; i += 9) designs[i],
      ...t.presets.map(MonsterKit.repair),
    ];
    for (final d in some) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final h = d.sizes['size']!;
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in fairyMoves) mv.id],
      );
      final stood = clipWorld(m, m.clip('battleIdle')!, 0);
      for (final c in m.clips) {
        final n = c.times.length - 1;
        var low = double.infinity;
        for (var i = 0; i <= n; i += (i + 2 > n && i != n) ? 1 : 2) {
          final why = '${d.name} ${c.id} at ${c.times[i].toStringAsFixed(2)}';
          var at = double.infinity;
          for (final v in vertices(m, clipWorld(m, c, i))) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            at = math.min(at, v.y);
          }
          expect(at, greaterThan(-1e-3 * h), reason: why);
          // (Worn out, her toes may brush it.)
          if (c.id != 'ko' && c.id != 'rest') {
            expect(at, greaterThan(0.05 * h), reason: '$why: she floats');
          }
          low = at;
        }
        if (c.id == 'ko') {
          expect(low, lessThan(0.02 * h), reason: '${d.name}: down at last');
        }
        if (c.loop) {
          for (final MapEntry(key: j, value: r) in c.rotations.entries) {
            var dot = 0.0;
            for (var k = 0; k < 4; k++) {
              dot += r[k] * r[n * 4 + k];
            }
            expect(dot.abs(), greaterThan(1 - 1e-5), reason: '${c.id} $j');
          }
          for (var a = 0; a < 3; a++) {
            expect(
              c.rootPlace[a],
              closeTo(c.rootPlace[n * 3 + a], 1e-4 * h),
              reason: c.id,
            );
          }
          continue;
        }
        for (final k in [0, if (c.id != 'ko') n]) {
          final world = clipWorld(m, c, k);
          for (final j in m.joints) {
            for (var q = 0; q < 16; q++) {
              expect(
                world[j.name]!.storage[q],
                closeTo(stood[j.name]!.storage[q], 2e-2),
                reason: '${d.name} ${c.id} key $k ${j.name}',
              );
            }
          }
        }
      }
      expect(m.clip('fly')!.rootSpeed, greaterThan(0));
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('only the last few things made for her are kept', () {
    final kept = <String, int>{};
    for (var i = 0; i < 500; i++) {
      keepLast(kept, '${i % 3 == 0 ? 0 : i}', () => i, most: 6);
      expect(kept.length, lessThanOrEqualTo(6));
    }
    // (What is asked for again and again stays.)
    expect(kept['0'], 0);
    expect(keepLast(kept, '499', () => -1, most: 6), 499);
  });

  test('every option of every slot shows: no two build the same fairy', () {
    for (final s in t.slots) {
      final seen = <String, String>{};
      for (final o in s.options) {
        final m = buildMonsterModel(
          MonsterKit.repair(
            t.start.copyWith(parts: {...t.start.parts, s.id: o.id}),
          ),
          FacetLook.ps1,
        );
        final key = [
          Object.hashAll(m.page),
          for (final p in m.pieces)
            '${p.name} ${Object.hashAll(p.mesh.positions)}',
        ].join('|');
        expect(seen[key], isNull, reason: '${s.id}: ${o.id} as ${seen[key]}');
        seen[key] = o.id;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('the heaviest option of every slot together is under budget', () {
    final heavy = <String, String>{};
    for (final s in t.slots) {
      var most = -1;
      for (final o in s.options) {
        final n = buildMonsterModel(
          MonsterKit.repair(
            t.start.copyWith(parts: {...t.start.parts, s.id: o.id}),
          ),
          FacetLook.ps1,
        ).triangles;
        if (n > most) {
          most = n;
          heavy[s.id] = o.id;
        }
      }
    }
    final m = buildMonsterModel(
      MonsterKit.repair(t.start.copyWith(parts: heavy)),
      FacetLook.ps1,
    );
    expect(m.triangles, lessThan(3200), reason: '$heavy');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a torn wing is one piece: no scrap floats loose past a tear', () {
    for (final w in t.slot('wings')!.options) {
      for (final look in [FacetLook.ps1, FacetLook.clean]) {
        final m = buildMonsterModel(
          MonsterKit.repair(
            t.start.copyWith(
              parts: {...t.start.parts, 'wings': w.id, 'wingWear': 'torn'},
            ),
          ),
          look,
        );
        final n = m.pageSize, k = n / fairyPageTexels;
        for (final r in const [FairyTex.wing, FairyTex.hindWing]) {
          final x0 = (r.x * k).round(), y0 = (r.y * k).round();
          final wide = (r.w * k).round(), high = (r.h * k).round();
          final left = {
            for (var y = 0; y < high; y++)
              for (var x = 0; x < wide; x++)
                if (m.page[(y0 + y) * n + x0 + x] >>> 24 != 0) y * wide + x,
          };
          expect(left.length, greaterThan(wide * high * 0.08));
          var pieces = 0;
          while (left.isNotEmpty) {
            pieces++;
            final next = [left.first];
            left.remove(next.first);
            while (next.isNotEmpty) {
              final i = next.removeLast(), x = i % wide;
              for (final o in [
                if (x > 0) i - 1,
                if (x < wide - 1) i + 1,
                i - wide,
                i + wide,
              ]) {
                if (left.remove(o)) next.add(o);
              }
            }
          }
          expect(pieces, 1, reason: '${w.id} ${look.name} at ${r.x},${r.y}');
        }
      }
    }
  });

  test(
    'a fox, newt or plume tail sways in every move, and in the file',
    () async {
      // (The lion's and the whip move only where a move of hers swings them.)
      const swaying = {'fox', 'newt', 'plume'};
      for (final o in t.slot('tail')!.options) {
        if (!swaying.contains(o.id)) continue;
        final m = buildMonsterModel(
          MonsterKit.repair(
            t.start.copyWith(parts: {...t.start.parts, 'tail': o.id}),
          ),
          FacetLook.ps1,
        );
        expect(m.facts['tail'], o.id);
        final tail = m.pieces.singleWhere((p) => p.name == 'tail');
        expect(tail.skin!.joints, containsAll(['tail1', 'tail2', 'tail3']));
        final g = await loadGltfModel(exportMonsterGlb(m), name: o.id);
        for (final c in m.clips) {
          for (final j in const ['tail1', 'tail2', 'tail3']) {
            final r = c.rotations[j]!;
            var turn = 0.0;
            for (var i = 4; i < r.length; i += 4) {
              var dot = 0.0;
              for (var q = 0; q < 4; q++) {
                dot += r[q] * r[i + q];
              }
              turn = math.max(turn, 2 * math.acos(dot.abs().clamp(0.0, 1.0)));
            }
            expect(turn, greaterThan(0.03), reason: '${o.id} ${c.id} $j');
          }
          // Read back: the end of her tail turns against its root there too.
          final clip = g.animations[c.id]!..loop = false;
          List<double> at(double time) {
            clip.apply(time);
            late List<double> out;
            g.node.visit(Matrix4.identity(), (n, _) {
              if (n.name == 'tail2') {
                final q = n.rotation;
                out = [q.x, q.y, q.z, q.w];
              }
            });
            return out;
          }

          final a = at(0);
          var turn = 0.0;
          for (var i = 1; i < 12; i++) {
            final b = at(c.duration * i / 12);
            var dot = 0.0;
            for (var q = 0; q < 4; q++) {
              dot += a[q] * b[q];
            }
            turn = math.max(turn, 2 * math.acos(dot.abs().clamp(0.0, 1.0)));
          }
          expect(
            turn,
            greaterThan(0.02),
            reason: '${o.id} ${c.id} in the file',
          );
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test('what grows on her starts inside her skin', () {
    for (final (slot, options, piece) in const [
      ('legs', ['faun', 'bird', 'insect'], 'lower_legs'),
      ('hands', ['fur', 'mantis'], 'arms'),
      ('ears', ['deer', 'bat', 'fin'], 'ears'),
      ('eyes', ['moon', 'insect'], 'eyes'),
      ('face', ['beast'], 'nose'),
      ('face', ['mantis'], 'jaws'),
      ('tail', ['fox', 'newt', 'plume'], 'tail'),
    ]) {
      for (final o in options) {
        final d = MonsterKit.repair(
          t.start.copyWith(parts: {...t.start.parts, slot: o, 'hair': 'none'}),
        );
        final m = buildMonsterModel(d, FacetLook.ps1);
        final rest = {
          for (final j in m.joints) j.name: Matrix4.translation(j.bind),
        };
        final grown = _of(m, rest, [piece]);
        expect(grown, isNotEmpty, reason: '$slot $o');
        expect(
          _near(grown, _of(m, rest, const ['body'])) / d.sizes['size']!,
          lessThan(0.03),
          reason: '$slot $o',
        );
      }
    }
  });

  for (final d in [t.start, ...t.presets]) {
    test('.glb: ${d.name}', () async {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final extras = glbJson(glb)!['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], 'fairy');
      expect(extras['attachPoints'], [
        'mouth', 'core', 'head_top', 'feet', //
        'hand_L', 'wing_L', 'hand_R', 'wing_R',
      ]);
      final (lo, hi) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      expect(hi[1], closeTo(m.bounds.$2.y, 1e-3));
      expect(
        MonsterDesign.fromJson(monsterGlbDesign(glb)),
        MonsterKit.repair(d),
      );
      final game = extras['game'] as Map;
      expect(game['rig'], 'fairy');
      expect(game['floats'], isTrue);
      expect(
        game['bodyHeight'],
        closeTo(MonsterKit.repair(d).sizes['size']!, 1e-3),
      );
      final g = await loadGltfModel(glb, name: d.name);
      expect(g.animations.keys.toSet(), {for (final mv in fairyMoves) mv.id});
      var tris = 0;
      final nodes = <String>{};
      void count(Node n) {
        nodes.add(n.name);
        // (Her shadow is hidden, and no part of her.)
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        n.children.forEach(count);
      }

      count(g.node);
      expect(tris, m.triangles);
      expect(nodes, containsAll([for (final j in m.joints) j.name]));
      // Her wings beat in the file: each wing's joint turns in the hover.
      final idle = g.animations['idle']!;
      Matrix4 wing(double at, String j) {
        idle.apply(at);
        late Matrix4 out;
        g.node.visit(Matrix4.identity(), (n, w) {
          if (n.name == j) out = w.clone();
        });
        return out;
      }

      for (final p in m.pieces.where((p) => _wings.contains(p.name))) {
        final j = p.skin?.joints.first ?? p.joint;
        final a = wing(0, j);
        var turn = 0.0;
        for (var k = 1; k < 5; k++) {
          final b = wing(k / 30, j);
          for (var q = 0; q < 12; q++) {
            turn = math.max(turn, (a.storage[q] - b.storage[q]).abs());
          }
        }
        expect(turn, greaterThan(0.2), reason: '${p.name} ($j) beats');
      }
      // One mesh in the file, each corner on the joints of its part: as many
      // on her wings, feelers and tail there as she was built with.
      expect(_cornersOnJoints(glb), _cornersOfPieces(m));
      // The sparks from her palm are named for a game to play.
      expect(jsonEncode(extras), contains('interact_sparkle'));
      expect(jsonEncode(extras), contains('crit_star_burst'));
    });
  }
}
