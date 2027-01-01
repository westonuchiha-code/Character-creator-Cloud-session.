// The scorpion / crab (package:monster_kit), one kind whose parts all
// swap with each other: its registry (presets valid, complete and
// distinct, a library of scorpions, crabs and mixes, colourways
// complete, shuffles valid and varied); every base (each shell x back x
// tail x claws, every pair of options of every two slots, and every
// option at the sliders' ends) building under budget, standing with its
// feet on the ground, each claw its own side of the middle and off the
// ground, a segmented tail clear of the body, a spiral shell wrapped
// round the body's back end (no gap); every move on or above the ground
// with loops closing; and every option of every slot in the exported
// .glb, which engine3d opens with every clip.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, readExportBounds;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

final t = scorpionCrabType;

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
    // (Weed gathers up as it reaches the ground.)
    final by = c.scales[j.name];
    final k = by == null || by.length == 3 ? 0 : i * 3;
    final local = Matrix4.compose(
      pos,
      q,
      by == null ? Vector3.all(1) : Vector3(by[k], by[k + 1], by[k + 2]),
    );
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

/// [parts] set, every other slot and slider moved along by [k].
MonsterDesign _make(String name, Map<String, String> parts, int k) {
  final others = {
    for (final s in t.slots)
      if (!parts.containsKey(s.id))
        s.id: s.options[(k * 7 + s.id.length) % s.options.length].id,
  };
  return MonsterKit.repair(
    t.start.copyWith(
      name: name,
      parts: {...others, ...parts},
      sizes: {
        for (final z in t.sliders)
          z.id:
              z.min + (z.max - z.min) * ((k * 0.37 + z.id.length * 0.11) % 1.0),
      },
    ),
  );
}

/// Every shell x back x tail x claws; every pair of options of every two
/// slots (the rest moved along); every option at the sliders' ends.
List<MonsterDesign> everyBase() {
  final out = <MonsterDesign>[];
  var k = 0;
  for (final a in t.slot('shell')!.options) {
    for (final b in t.slot('back')!.options) {
      for (final c in t.slot('tail')!.options) {
        for (final d in t.slot('claws')!.options) {
          out.add(
            _make('${a.id}/${b.id}/${c.id}/${d.id}', {
              'shell': a.id,
              'back': b.id,
              'tail': c.id,
              'claws': d.id,
            }, k++),
          );
        }
      }
    }
  }
  for (var i = 0; i < t.slots.length; i++) {
    for (var j = i + 1; j < t.slots.length; j++) {
      final si = t.slots[i], sj = t.slots[j];
      for (final a in si.options) {
        for (final b in sj.options) {
          out.add(
            _make('${si.id}=${a.id} ${sj.id}=${b.id}', {
              si.id: a.id,
              sj.id: b.id,
            }, k++),
          );
        }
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

/// The binary chunk of a .glb (its meshes, pictures and clips).
Uint8List _bin(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return glb.sublist(20 + len + 8);
}

/// What a .glb shows: its meshes, pictures, clips and materials, and the
/// effects that stay on it (not its other notes, which always hold the
/// design).
Uint8List _content(Uint8List glb) {
  final json = Map<String, Object?>.of(glbJson(glb)!.cast<String, Object?>());
  final effects = (json.remove('extras') as Map)['effects'];
  return Uint8List.fromList([
    ...utf8.encode(jsonEncode(json)),
    ...utf8.encode(jsonEncode(effects)),
    ..._bin(glb),
  ]);
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Whether the spiral shell of [s] wraps the shell's back end: every
/// point of its top and sides behind the mouth is inside a ring.
String? spiralGap(ScorpionCrabSpec s) {
  for (
    var sv = -0.95;
    sv <= ScorpionCrabSpec.spiralMouthAt + 1e-9;
    sv += 0.05
  ) {
    for (var a = -math.pi / 2; a <= math.pi / 2 + 1e-9; a += math.pi / 12) {
      final p = s.shell.point(sv, a);
      if (!s.inSpiral(p, 0)) {
        return 'shell point at ${sv.toStringAsFixed(2)}, '
            '${(a * 180 / math.pi).round()} deg shows outside its spiral';
      }
    }
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'scorpionCrab');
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
    expect(MonsterKit.types['scorpionCrab'], same(t));
    expect(
      [for (final m in t.moves) m.id],
      [for (final m in scorpionCrabMoves) m.id],
    );
    // A library of plain scorpions, plain crabs and mixes.
    final parts = [for (final p in t.presets) MonsterKit.repair(p).parts];
    expect(
      parts.where((p) => p['shell'] == 'scorpion' && p['back'] == 'segments'),
      hasLength(greaterThanOrEqualTo(5)),
    );
    expect(
      parts.where((p) => p['shell'] != 'scorpion' && p['tail'] == 'none'),
      hasLength(greaterThanOrEqualTo(8)),
    );
    expect(
      parts.where(
        (p) =>
            p['shell'] != 'scorpion' &&
            (p['tail'] == 'curled' || p['tail'] == 'straight'),
      ),
      hasLength(greaterThanOrEqualTo(3)),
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

  test('every base builds, stands, fits its budget, parts in place', () {
    var most = 0;
    for (final d in designs) {
      final m = buildScorpionCrabModel(d, FacetLook.ps1, moves: false);
      final s = ScorpionCrabSpec(d);
      final rig = ScorpionCrabRig(s);
      final u = s.u;
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      // Standing: nothing through the ground, its lowest point on it.
      if (lo.y < -1e-4 * u) {
        final low = <String>[];
        for (final p in m.pieces) {
          final pos = p.mesh.positions;
          final y0 = m.joint(p.joint).bind.y;
          for (var k = 1; k < pos.length; k += 3) {
            if (pos[k] + y0 < -1e-4 * u) {
              low.add('${p.name} ${(pos[k] + y0).toStringAsFixed(5)}');
              break;
            }
          }
        }
        fail('${d.name} below the ground: $low');
      }
      expect(lo.y, lessThan(0.06 * u), reason: d.name);
      // Every foot on the ground.
      for (final l in s.legs) {
        final toe = rig.legPoints(l, rig.restAngles[l.suffix]!)[3];
        expect(
          toe.y + s.height,
          closeTo(l.toeLift, 0.03 * u),
          reason: '${d.name} foot ${l.suffix}',
        );
      }
      // Each claw its own side of the middle, off the ground.
      for (final c in s.claws) {
        for (final (p, r) in c.handSamples(c.rest)) {
          expect(
            c.side * p.x - r,
            greaterThan(-1e-6 * u),
            reason: '${d.name} claw',
          );
          expect(p.y - r + s.height, greaterThan(0), reason: d.name);
        }
      }
      // A fiddler's huge claw goes by the body, the small one well under.
      if (s.clawKind == 'fiddler') {
        final big = s.claws.firstWhere((c) => c.side > 0);
        final small = s.claws.firstWhere((c) => c.side < 0);
        expect(
          big.palmLength,
          lessThanOrEqualTo(0.45 * s.shell.width + 1e-9),
          reason: d.name,
        );
        expect(small.palmRadius, lessThan(big.palmRadius * 0.7));
      }
      // A segmented tail is clear of the body, the back and the spiral.
      final tail = s.tail;
      if (tail != null && tail.points.length == 7) {
        for (var i = 1; i < 6; i++) {
          expect(
            s.inBody(tail.points[i + 1], tail.radii[i] * 0.5),
            isFalse,
            reason: '${d.name} tail $i',
          );
        }
      }
      // A spiral shell wraps the body's back end, no gap.
      if (s.backKind == 'spiral') {
        expect(spiralGap(s), isNull, reason: d.name);
      }
      // The parts are there.
      final names = {for (final p in m.pieces) p.name};
      expect(names.contains('shell'), isTrue);
      expect(names.contains('back'), s.backKind != 'tucked', reason: d.name);
      expect(names.contains('armL'), s.clawKind != 'none', reason: d.name);
      expect(names.contains('tail1'), s.tailKind != 'none', reason: d.name);
      expect(
        names.contains('tailTip'),
        s.tailKind == 'curled' || s.tailKind == 'straight',
      );
      expect(
        names.contains('eyeL'),
        s.eyeKind == 'stalks' || s.eyeKind == 'tall',
      );
      expect(names.contains('whipTipL'), s.feelerKind == 'whips');
      expect(names.contains('antennaL'), s.feelerKind == 'antennae');
      expect(s.legs.length, int.parse(d.parts['legCount']!));
      expect(m.facts['rig'], 'scorpionCrab');
    }
    // ignore: avoid_print
    print('${designs.length} builds, at most $most triangles');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a spiral shell wraps every shell at every size', () {
    for (final shell in t.slot('shell')!.options) {
      for (final bk in const [0.5, 1.0, 1.6]) {
        for (final sh in const [0.7, 1.0, 1.5]) {
          for (final size in const [0.1, 0.7, 3.0]) {
            final d = MonsterKit.repair(
              t.start.copyWith(
                parts: {...t.start.parts, 'shell': shell.id, 'back': 'spiral'},
                sizes: {
                  ...t.start.sizes,
                  'back': bk,
                  'shell': sh,
                  'size': size,
                },
              ),
            );
            final s = ScorpionCrabSpec(d);
            final why = '${shell.id} back $bk shell $sh size $size';
            expect(spiralGap(s), isNull, reason: why);
            // The mouth rings the body: its middle is inside the shell's
            // height there, and the coil is no more than 2.6 times as
            // wide as tall at its mouth.
            final top = s.shell.point(ScorpionCrabSpec.spiralMouthAt, 0).y;
            final bot = s.shell
                .point(ScorpionCrabSpec.spiralMouthAt, math.pi)
                .y;
            expect(
              s.spiralPath.first.y,
              inInclusiveRange(bot, top),
              reason: why,
            );
            expect(s.spiralWide.first, lessThanOrEqualTo(2.6), reason: why);
          }
        }
      }
    }
  });

  test('every move: on or above the ground, loops close', () {
    final some = [
      for (var i = 0; i < designs.length; i += 41) designs[i],
      ...t.presets,
    ];
    for (final d in some) {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final s = ScorpionCrabSpec(d);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in scorpionCrabMoves) mv.id],
      );
      for (final c in m.clips) {
        for (var i = 0; i < c.times.length; i += 3) {
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final p in m.pieces) {
            final w = world[p.joint]!;
            final pos = p.mesh.positions;
            for (var k = 0; k + 2 < pos.length; k += 3) {
              final v = w.transformed3(Vector3(pos[k], pos[k + 1], pos[k + 2]));
              expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
              low = math.min(low, v.y);
            }
          }
          final why = '${d.name} ${c.id} at ${c.times[i].toStringAsFixed(2)}';
          expect(low, greaterThan(-0.01 * s.u), reason: why);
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
      for (final id in const ['walk', 'run']) {
        expect(m.clip(id)!.rootSpeed, greaterThan(0));
      }
      expect(m.clip('dodge')!.rootOffset, isNotNull);
      final at = {for (final e in m.clip('sting')!.events) e.$3};
      expect(at.contains('tail_tip'), s.tail != null, reason: d.name);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('every option of every slot is in the exported .glb', () {
    for (final base in [
      MonsterKit.repair(t.start),
      MonsterKit.repair(t.presets.firstWhere((p) => p.name == 'Red Rock Crab')),
    ]) {
      final own = _content(
        exportMonsterGlb(buildMonsterModel(base, FacetLook.ps1)),
      );
      for (final s in t.slots) {
        for (final o in s.options) {
          final d = MonsterKit.repair(
            base.copyWith(parts: {...base.parts, s.id: o.id}),
          );
          final m = buildMonsterModel(d, FacetLook.ps1);
          final glb = exportMonsterGlb(m);
          final why = '${base.name}: ${s.id}=${o.id}';
          final json = glbJson(glb)!;
          final extras = json['extras'] as Map;
          expect(extras['type'], 'scorpionCrab', reason: why);
          expect(MonsterDesign.fromJson(monsterGlbDesign(glb)), d, reason: why);
          expect(extras['joints'], [for (final j in m.joints) j.name]);
          final nodes = {
            for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
          };
          for (final j in m.joints) {
            expect(nodes.contains(j.name), isTrue, reason: '$why ${j.name}');
          }
          // An option the base already has changes nothing; every other
          // changes the file's meshes, picture or clips. (A tail tip on a
          // build with no segmented tail is kept in the design for when
          // it gets one.)
          final idle =
              o.id == base.parts[s.id] ||
              s.id == 'tailTip' &&
                  base.parts['tail'] != 'curled' &&
                  base.parts['tail'] != 'straight';
          expect(_same(_content(glb), own), idle, reason: why);
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  for (final d in [t.start, ...t.presets]) {
    test('.glb: ${d.name}', () async {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], 'scorpionCrab');
      expect(extras['rig'], 'scorpionCrab');
      expect(extras['attachPoints'], [
        'mouth',
        'core',
        'head_top',
        'back',
        'tail_tip',
        'claw_L',
        'claw_R',
        'leg_L',
        'leg_R',
      ]);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in scorpionCrabMoves) mv.id]);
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
