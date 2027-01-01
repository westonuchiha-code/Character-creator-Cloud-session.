// The walking mushroom (package:monster_kit), a kind whose parts all swap
// with each other: its registry (presets valid, complete and distinct,
// colourways complete, shuffles valid and varied); every base (each cap
// x stem x legs x arms, every pair of options of every two slots, and
// every option at the sliders' ends) building under budget, standing on
// its feet, its face under the cap's rim, a veil clear of the face and
// the arms, the arms clear of the body, cap and ground; every move on or
// above the ground (the bending stem's skin too) with loops closing and
// the legs in reach; and every option of every slot in the exported
// .glb, which engine3d opens with every clip.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, readExportBounds;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

final t = mushroomType;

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
    // (Creepers gather up as they reach the ground.)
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

/// Every cap x stem x legs x arms; every pair of options of every two
/// slots (the rest moved along); every option at the sliders' ends.
List<MonsterDesign> everyBase() {
  final out = <MonsterDesign>[];
  var k = 0;
  for (final a in t.slot('cap')!.options) {
    for (final b in t.slot('stem')!.options) {
      for (final c in t.slot('legs')!.options) {
        for (final d in t.slot('arms')!.options) {
          out.add(
            _make('${a.id}/${b.id}/${c.id}/${d.id}', {
              'cap': a.id,
              'stem': b.id,
              'legs': c.id,
              'arms': d.id,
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the start and every preset are valid, complete and distinct', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.type, 'mushroom');
      expect(r.parts.length, t.slots.length);
      expect(r.sizes.length, t.sliders.length);
      expect(r.colors.length, t.channels.length);
      final back = MonsterDesign.fromJson(jsonDecode(jsonEncode(r.toJson())));
      expect(back, r);
    }
    // Each its own creature: no two the same build, and between them
    // every cap, stem, leg type, leg count and arm type.
    final parts = [for (final p in t.presets) MonsterKit.repair(p).parts];
    expect({for (final p in parts) jsonEncode(p)}.length, t.presets.length);
    expect({for (final p in t.presets) p.name}.length, t.presets.length);
    for (final id in const ['cap', 'stem', 'legs', 'legCount', 'arms']) {
      expect(
        {for (final p in parts) p[id]},
        {for (final o in t.slot(id)!.options) o.id},
        reason: id,
      );
    }
    expect(
      {
        for (final p in parts)
          '${p['cap']}/${p['stem']}/${p['legs']}/${p['legCount']}/${p['arms']}',
      }.length,
      greaterThanOrEqualTo(t.presets.length - 1),
    );
    expect(t.presets.length, greaterThanOrEqualTo(16));
    expect(MonsterKit.types['mushroom'], same(t));
    expect(
      [for (final m in t.moves) m.id],
      [for (final m in mushroomMoves) m.id],
    );
    for (final id in const [
      'idle',
      'battleIdle',
      'walk',
      'run',
      'attack',
      'castMagic',
      'hit',
      'guard',
      'dodge',
      'ko',
      'victory',
      'sprout',
      'capSpin',
    ]) {
      expect(mushroomMove(id), isNotNull, reason: id);
    }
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
      final m = buildMushroomModel(d, FacetLook.ps1, moves: false);
      final s = MushroomSpec(d);
      final rig = MushroomRig(s);
      final u = s.u;
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      // Standing: nothing through the ground, its feet on it, the stem's
      // foot off it.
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
      expect(lo.y, lessThan(0.02 * u), reason: d.name);
      expect(s.yLow, greaterThan(0), reason: d.name);
      expect(s.legs.length, int.parse(d.parts['legCount']!));
      for (final l in s.legs) {
        final x = l.suffix;
        // Each leg reaches its foot with a bent knee, the foot on the
        // ground under it.
        final hip = rig.bind['thigh$x']!, knee = rig.bind['shin$x']!;
        final ankle = rig.bind['foot$x']!;
        expect((knee - hip).length, closeTo(l.l1, 1e-6), reason: d.name);
        expect((ankle - knee).length, closeTo(l.l2, 1e-6), reason: d.name);
        expect(ankle.y, closeTo(l.footH, 1e-6), reason: '${d.name} foot $x');
        expect(
          (ankle - hip).length,
          lessThan(0.99 * l.total),
          reason: '${d.name} leg $x straight',
        );
        final foot = m.pieces.firstWhere((p) => p.name == 'foot$x');
        var low = double.infinity;
        final pos = foot.mesh.positions;
        for (var k = 1; k < pos.length; k += 3) {
          low = math.min(low, pos[k] + ankle.y);
        }
        expect(low, closeTo(0, 0.02 * u), reason: '${d.name} foot $x');
      }
      // The face: eyes over the mouth, under the cap's rim; a veil
      // outside them, its hem over the arms.
      final hem = s.hemY;
      for (final e in s.eyes.where((e) => !e.onCap)) {
        expect(e.at.y + e.radius, lessThan(s.rimLow), reason: d.name);
        if (s.mouth != 'none') {
          expect(
            e.at.y - e.radius,
            greaterThan(s.yMouth + 0.1 * s.stemR(s.yMouth)),
            reason: '${d.name} eye over the mouth',
          );
        }
        expect(e.radius, greaterThan(0.035 * u), reason: '${d.name} eye');
        if (hem != null) {
          final out = math.sqrt(e.at.x * e.at.x + e.at.z * e.at.z);
          expect(out + 0.75 * e.radius, lessThan(s.veilR), reason: d.name);
        }
      }
      expect(s.eyes.length, switch (s.eyeKind) {
        'none' => 0,
        'cyclops' || 'cap' => 1,
        'cluster' => 5,
        _ => 2,
      });
      expect(s.rimLow, greaterThan(s.yMouth + 0.05 * u), reason: d.name);
      if (hem != null) {
        expect(hem, lessThan(s.rimLow - 0.15 * u), reason: d.name);
        expect(s.hemR, greaterThan(s.bodyR(hem)), reason: d.name);
      }
      final collar = s.yCollar;
      if (collar != null) {
        expect(collar, lessThan(s.yTop + 1e-9), reason: d.name);
        for (final e in s.eyes.where((e) => !e.onCap)) {
          expect(collar, greaterThan(e.at.y + e.radius), reason: d.name);
        }
      }
      // Arms: both there or neither, hanging clear of the body, a veil
      // and the ground; and clear in every pose a move asks for.
      expect(s.arms.length, s.armKind == 'none' ? 0 : 2);
      for (final a in s.arms) {
        final (_, _, hand) = a.points(ArmPose.rest);
        expect(s.armFits(a, ArmPose.rest), isTrue, reason: '${d.name} arm');
        expect(a.side * hand.x, greaterThan(0), reason: d.name);
        var moved = 0;
        for (final pose in const [
          ArmPose(raise: 0.15, swing: 1.0, bend: 1.5),
          ArmPose(raise: 2.3, swing: 0.1, bend: 0.3),
          ArmPose(raise: 0.5, swing: -1.1, bend: 0.2),
          ArmPose(raise: 1.35, bend: 0.1),
          ArmPose(swing: 0.9, bend: 1.2),
        ]) {
          final safe = s.safeArm(a, pose);
          expect(s.armFits(a, safe), isTrue, reason: '${d.name} arm posed');
          if (safe.raise != 0 || safe.swing != 0 || safe.bend != 0) moved++;
        }
        // (It can move: not every pose is held back to hanging.)
        expect(moved, greaterThanOrEqualTo(2), reason: '${d.name} arm stuck');
      }
      // The parts are there.
      final names = {for (final p in m.pieces) p.name};
      expect(names.containsAll(['stem', 'cap']), isTrue);
      expect(names.contains('veil'), s.ring == 'veil', reason: d.name);
      expect(names.contains('armL'), s.armKind != 'none', reason: d.name);
      expect(names.contains('handR'), s.armKind != 'none', reason: d.name);
      expect(names.contains('sprout1'), s.topper == 'sprouts');
      expect(m.cutOut, s.ring == 'veil', reason: d.name);
      expect(m.facts['rig'], 'mushroom');
      expect(m.facts['legs'], s.legs.length);
      // The stem's skin: every corner on the body, stem and neck only,
      // its weights adding to one.
      final skin = m.pieces.firstWhere((p) => p.name == 'stem').skin!;
      expect(skin.joints.toSet().difference({'body', 'stem', 'neck'}), isEmpty);
      for (var k = 0; k < skin.weight.length; k += 4) {
        expect(
          skin.weight[k] +
              skin.weight[k + 1] +
              skin.weight[k + 2] +
              skin.weight[k + 3],
          closeTo(1, 1e-5),
        );
      }
    }
    // ignore: avoid_print
    print('${designs.length} builds, at most $most triangles');
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('every move: on or above the ground, legs in reach, loops close', () {
    final some = [
      for (var i = 0; i < designs.length; i += 53) designs[i],
      ...t.presets,
    ];
    for (final d in some) {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final s = MushroomSpec(MonsterKit.repair(d));
      final rig = MushroomRig(s);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in mushroomMoves) mv.id],
      );
      for (final c in m.clips) {
        for (var i = 0; i < c.times.length; i += 3) {
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          final why = '${d.name} ${c.id} at ${c.times[i].toStringAsFixed(2)}';
          expect(low, greaterThan(-0.01 * s.u), reason: why);
          // No leg pulled out longer than it is.
          for (final l in s.legs) {
            final hip = world['thigh${l.suffix}']!.getTranslation();
            final ankle = world['foot${l.suffix}']!.getTranslation();
            expect(
              (ankle - hip).length,
              lessThan(l.total * 1.001),
              reason: '$why leg ${l.suffix}',
            );
          }
        }
      }
      // Standing moves: every foot stays flat on its spot.
      for (final id in const [
        'idle',
        'battleIdle',
        'attack',
        'capSpin',
        'castMagic',
        'hit',
        'guard',
      ]) {
        final c = m.clip(id)!;
        for (var i = 0; i < c.times.length; i += 2) {
          final world = clipWorld(m, c, i);
          for (final l in s.legs) {
            final at = world['foot${l.suffix}']!.getTranslation();
            expect(
              (at - l.restAnkle).length,
              lessThan(0.012 * s.u),
              reason: '${d.name} $id foot ${l.suffix} moved',
            );
          }
        }
      }
      // A walk and a run: each foot on the ground while it carries, and
      // not sliding against the speed the clip gives.
      for (final id in const ['walk', 'run']) {
        final mv = mushroomMove(id)!;
        final g = id == 'walk' ? mushWalkGait(s) : mushRunGait(s);
        expect(m.clip(id)!.rootSpeed, closeTo(g.speed, 1e-9));
        expect(g.speed, greaterThan(0), reason: '${d.name} $id');
        expect(mv.duration, closeTo(g.period, 1e-9), reason: '${d.name} $id');
        for (final l in s.legs) {
          const n = 40;
          for (var i = 0; i < n; i++) {
            final t0 = mv.duration * i / n;
            if (g.phase(l, t0) >= g.duty - 0.06 || g.phase(l, t0) < 0.02) {
              continue;
            }
            final a = rig.world(mv.pose(rig, t0))['foot${l.suffix}']!;
            final b = rig.world(mv.pose(rig, t0 + 0.01))['foot${l.suffix}']!;
            final pa = a.getTranslation(), pb = b.getTranslation();
            expect(pa.y, closeTo(l.footH, 0.02 * s.u), reason: '${d.name} $id');
            expect(
              (pa.z - pb.z) / 0.01,
              closeTo(g.speed, 0.02 * g.speed + 1e-6),
              reason: '${d.name} $id foot ${l.suffix} slides',
            );
          }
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
        for (var k = 0; k < 3; k++) {
          expect(c.rootPlace[k], closeTo(c.rootPlace[n * 3 + k], 1e-5));
          for (final p in c.places.values) {
            expect(p[k], closeTo(p[n * 3 + k], 1e-5), reason: c.id);
          }
        }
      }
      // The stem squashes and stretches: its joints move along it.
      expect(m.clip('castMagic')!.places.keys.toSet(), {'stem', 'neck'});
      final neck = m.clip('castMagic')!.places['neck']!;
      var lo = double.infinity, hi = -double.infinity;
      for (var k = 1; k < neck.length; k += 3) {
        lo = math.min(lo, neck[k]);
        hi = math.max(hi, neck[k]);
      }
      expect(hi - lo, greaterThan(0.1 * (s.yTop - s.yMid)), reason: d.name);
      expect(m.clip('dodge')!.rootOffset, isNotNull);
      // The cap spins twice round on its own joint, the stem not
      // twisting with it; it ends as it began.
      final spin = m.clip('capSpin')!;
      final cap = spin.rotations['cap']!;
      var turned = 0.0;
      for (var i = 1; i < spin.times.length; i++) {
        var dot = 0.0;
        for (var k = 0; k < 4; k++) {
          dot += cap[(i - 1) * 4 + k] * cap[i * 4 + k];
        }
        turned += 2 * math.acos(dot.abs().clamp(0.0, 1.0));
      }
      expect(turned, greaterThan(4 * math.pi), reason: d.name);
      for (final c in m.clips.where((c) => c.id != 'capSpin')) {
        final r = c.rotations['cap']!;
        for (var i = 0; i < c.times.length; i++) {
          expect(r[i * 4 + 3].abs(), greaterThan(0.95), reason: c.id);
        }
      }
      // Knocked out, it ends wilted: its cap lower than half as high as
      // it stands (a veil can hold it up), nothing through the ground.
      final ko = m.clip('ko')!;
      final end = clipWorld(m, ko, ko.times.length - 1);
      final capY = end['cap']!.getTranslation().y;
      expect(capY, lessThan(s.capJoint.y), reason: d.name);
      // (As far as it goes: till the cap is well down, or rests on the
      // ground.)
      var capLow = double.infinity;
      final capOnly = MonsterModel(
        design: m.design,
        look: m.look,
        joints: m.joints,
        pieces: [
          for (final p in m.pieces)
            if (const {'cap', 'veil', 'branch'}.contains(p.name)) p,
        ],
        page: m.page,
        pageSize: m.pageSize,
        clips: const [],
        attach: const [],
        facts: {},
      );
      for (final v in vertices(capOnly, end)) {
        capLow = math.min(capLow, v.y);
      }
      expect(
        capY < 0.8 * s.capJoint.y || capLow < 0.05 * s.u,
        isTrue,
        reason: '${d.name} wilt: cap at $capY of ${s.capJoint.y}, low $capLow',
      );
      // Sprouting starts planted (its foot on the ground) and ends
      // standing.
      final sprout = m.clip('sprout')!;
      // (As low as its legs fold under it.)
      expect(
        sprout.rootPlace[1],
        lessThan(s.y0 - 0.3 * s.yLow),
        reason: d.name,
      );
      final last = (sprout.times.length - 1) * 3;
      expect(sprout.rootPlace[last + 1], closeTo(s.y0, 0.02 * s.u));
      expect({for (final e in sprout.events) e.$2}, {'emerge'});
      expect(
        {for (final e in m.clip('castMagic')!.events) e.$2},
        {'cast', 'spores'},
      );
    }
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('every option of every slot is in the exported .glb', () {
    for (final base in [
      MonsterKit.repair(t.start),
      MonsterKit.repair(t.presets.firstWhere((p) => p.name == 'Veiled Lady')),
      MonsterKit.repair(t.presets.firstWhere((p) => p.name == 'Root Crawler')),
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
          expect(extras['type'], 'mushroom', reason: why);
          expect(MonsterDesign.fromJson(monsterGlbDesign(glb)), d, reason: why);
          expect(extras['joints'], [for (final j in m.joints) j.name]);
          final nodes = {
            for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
          };
          for (final j in m.joints) {
            expect(nodes.contains(j.name), isTrue, reason: '$why ${j.name}');
          }
          // An option the base already has changes nothing; every other
          // changes the file's meshes, picture or clips.
          expect(
            _same(_content(glb), own),
            o.id == base.parts[s.id],
            reason: why,
          );
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a net veil is cut out of the page, in the file too', () {
    final d = MonsterKit.repair(
      t.presets.firstWhere((p) => p.name == 'Veiled Lady'),
    );
    final m = buildMonsterModel(d, FacetLook.ps1);
    expect(m.cutOut, isTrue);
    final json = glbJson(exportMonsterGlb(m))!;
    final mat = (json['materials'] as List).cast<Map>().firstWhere(
      (x) => x['name'] == 'monster',
    );
    expect(mat['alphaMode'], 'MASK');
    // Without one the page is solid and the material plain, as every
    // other kind's is.
    final plain = buildMonsterModel(MonsterKit.repair(t.start), FacetLook.ps1);
    expect(plain.cutOut, isFalse);
    final mat2 = (glbJson(exportMonsterGlb(plain))!['materials'] as List)
        .cast<Map>()
        .firstWhere((x) => x['name'] == 'monster');
    expect(mat2.containsKey('alphaMode'), isFalse);
    for (final other in MonsterKit.types.values.where((x) => x != t)) {
      final o = buildMonsterModel(
        MonsterKit.repair(other.start),
        FacetLook.ps1,
      );
      // (The fairy's wings and torn hems are cut out too, and say so.)
      final cut = other.id == 'fairy';
      expect(o.cutOut, cut, reason: other.id);
      final om = (glbJson(exportMonsterGlb(o))!['materials'] as List)
          .cast<Map>()
          .firstWhere((x) => x['name'] == 'monster');
      expect(om['alphaMode'], cut ? 'MASK' : isNull, reason: other.id);
    }
  });

  for (final d in [t.start, ...t.presets]) {
    test('.glb: ${d.name}', () async {
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1);
      final glb = exportMonsterGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      expect(extras['kind'], 'monster');
      expect(extras['type'], 'mushroom');
      expect(extras['rig'], 'mushroom');
      expect(extras['attachPoints'], [
        'mouth',
        'core',
        'head_top',
        'back',
        'hand_L',
        'hand_R',
        'cap_front',
      ]);
      final (lo, _) = readExportBounds(extras['bounds'])!;
      expect(lo[1], closeTo(m.bounds.$1.y, 1e-3));
      final names = [for (final c in m.clips) c.id];
      expect(names, [for (final mv in mushroomMoves) mv.id]);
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
