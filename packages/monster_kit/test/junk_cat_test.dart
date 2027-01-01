// The junkyard cat (package:monster_kit), plated in the Car Creator's own
// parts: its registry; it builds with every part a piece of its own on a
// joint of its own; every move keeps every corner on or above the ground
// and every paw that is down where it was put; loops close; its death
// lets every part go, each one falls, bounces or rolls and ends lying on
// the ground clear of the others; every option and ready-made one in
// every move; and all of it is in the exported .glb, which engine3d opens
// and plays.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// Every joint's matrix at key [i] of [c].
Map<String, Matrix4> clipWorld(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c.rotations[j.name];
    final q = r == null
        ? Quaternion.identity()
        : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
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

/// The lowest corner of piece [p] under [world].
double lowest(MonsterPiece p, Matrix4 world) {
  var y = double.infinity;
  final pos = p.mesh.positions;
  for (var i = 0; i + 2 < pos.length; i += 3) {
    y = math.min(
      y,
      world.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2])).y,
    );
  }
  return y;
}

const _paws = ['pawF_L', 'pawF_R', 'pawH_L', 'pawH_R'];

/// Checks [m] in every move: nothing under the ground, and each paw on
/// the ground staying put (moving back as fast as a game moves the cat
/// forward), with at least one down unless it is in the air.
void checkMoves(MonsterModel m, String who, {int step = 1}) {
  for (final c in m.clips) {
    Map<String, Vector3>? before;
    final down = {for (final p in _paws) p: 0};
    for (var i = 0; i < c.times.length; i += step) {
      final world = clipWorld(m, c, i);
      for (final p in m.pieces) {
        expect(
          lowest(p, world[p.joint]!),
          greaterThan(-0.02),
          reason: '$who: ${c.id} at ${c.times[i]} s: ${p.name}',
        );
      }
      if (c.id == 'ko') continue;
      final now = {for (final p in _paws) p: world[p]!.getTranslation()};
      if (before != null) {
        final dt = c.times[i] - c.times[i - step];
        for (final p in _paws) {
          final a = before[p]!, b = now[p]!;
          if (a.y > 0.004 || b.y > 0.004) continue;
          down[p] = down[p]! + 1;
          expect(
            (b - a + Vector3(0, 0, (c.rootSpeed ?? 0) * dt)).length,
            lessThan(0.012),
            reason: '$who: ${c.id} at ${c.times[i]} s: $p slides',
          );
        }
      }
      before = now;
    }
    if (c.id != 'ko') {
      for (final p in _paws) {
        expect(down[p], greaterThan(0), reason: '$who: ${c.id}: $p is down');
      }
    }
  }
}

/// The ground each part covers as it lies at the end of [ko]: its corners
/// seen from above, as a hull.
void checkHeap(MonsterModel m, String who) {
  final ko = m.clip('ko')!;
  expect(ko.loop, isFalse);
  final loose = (m.facts['loosePieces'] as List).cast<String>();
  final n = ko.times.length - 1;
  final end = clipWorld(m, ko, n), before = clipWorld(m, ko, n - 5);
  final boxes = <String, (double, double, double, double, double)>{};
  for (final p in m.pieces) {
    // Every part comes off, the frame too.
    expect(loose, contains(p.joint), reason: '$who: ${p.name}');
    expect(
      (end[p.joint]!.getTranslation() - before[p.joint]!.getTranslation())
          .length,
      lessThan(1e-3),
      reason: '$who: ${p.name} still moving',
    );
    if (p.clear) continue;
    final w = end[p.joint]!, pos = p.mesh.positions;
    expect(
      m.pieces
          .where((o) => o.joint == p.joint)
          .map((o) => lowest(o, w))
          .reduce(math.min),
      inInclusiveRange(-0.001, 0.05),
      reason: '$who: ${p.name}',
    );
    var x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9, top = 0.0;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final v = w.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
      x0 = math.min(x0, v.x);
      x1 = math.max(x1, v.x);
      z0 = math.min(z0, v.z);
      z1 = math.max(z1, v.z);
      top = math.max(top, v.y);
    }
    expect(top, lessThan(1.5), reason: '$who: ${p.name}');
    for (final MapEntry(key: other, value: o) in boxes.entries) {
      expect(
        x0 < o.$2 && o.$1 < x1 && z0 < o.$4 && o.$3 < z1,
        isFalse,
        reason: '$who: ${p.name} lies in $other',
      );
    }
    // Lying, not stood on end: no taller than it is wide or long.
    expect(
      top,
      lessThan(math.max(x1 - x0, z1 - z0) * 1.05),
      reason: '$who: ${p.name} stands on end',
    );
    boxes[p.name] = (x0, x1, z0, z1, top);
  }
}

void main() {
  final t = junkCatType;
  final model = buildMonsterModel(MonsterKit.repair(t.start), FacetLook.ps1);

  test('registry: its start, colourways and ready-made ones are valid', () {
    expect(MonsterKit.of('junkCat'), same(t));
    expect(MonsterKit.validate(t.start), isEmpty);
    expect(t.presets, hasLength(3));
    expect([for (final s in t.slots) s.id], junkCatSlotStarts.keys);
    for (final s in t.slots) {
      expect(s.start, junkCatSlotStarts[s.id], reason: s.id);
    }
    for (final c in t.colorways) {
      expect(c.colors.keys.toSet(), {for (final ch in t.channels) ch.id});
      expect(MonsterKit.validate(c.applyTo(t.start)), isEmpty);
    }
    for (var seed = 0; seed < 20; seed++) {
      expect(
        MonsterKit.validate(MonsterKit.shuffle(t.start, null, seed)),
        isEmpty,
      );
    }
  });

  test('builds: smaller than the ape, long and low, every part loose', () {
    expect(model.facts['rig'], 'junkCat');
    final ape = buildMonsterModel(MonsterKit.repair(junkApeType.start));
    final h = model.facts['height'] as double;
    expect(h, lessThan((ape.facts['height'] as double) * 0.65));
    expect(model.facts['length'] as double, greaterThan(h * 1.8));
    expect(model.triangles, lessThan(9000));
    final names = [for (final p in model.pieces) p.name];
    expect(names.toSet().length, names.length);
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    expect(loose.toSet().length, loose.length);
    expect(loose.toSet(), {for (final p in model.pieces) p.joint});
    // Its headlamps are on whichever way they face.
    for (final s in ['L', 'R']) {
      final eye = model.pieces.firstWhere((p) => p.name == 'eye_$s');
      expect(eye.mesh.colors!, contains(0xFFFFFFFF));
    }
    final again = buildMonsterModel(MonsterKit.repair(t.start), FacetLook.ps1);
    expect(monsterSameShape(model, again), isTrue);
    // Every part is in one a game can knock off, once.
    final parts = (model.facts['parts'] as List).cast<Map>();
    final all = [
      for (final p in parts) ...(p['pieces'] as List).cast<String>(),
    ];
    expect(all.length, loose.length);
    expect(all.toSet(), loose.toSet());
    final points = {for (final a in model.attach) a.name};
    for (final p in parts) {
      expect(p['pieces'], isNotEmpty, reason: '${p['id']}');
      expect(points, contains(p['at']), reason: '${p['id']}');
    }
  });

  test('moves: the ones it needs, cued for a game; loops close', () {
    expect(
      [for (final c in model.clips) c.id],
      [
        'idle',
        'battleIdle',
        'stalk',
        'run',
        'attack',
        'attackPounce',
        'hit',
        'ko',
      ],
    );
    expect(model.clip('stalk')!.rootSpeed, inInclusiveRange(0.4, 1.5));
    expect(model.clip('run')!.rootSpeed, greaterThan(8));
    final leap = model.clip('attackPounce')!, n = leap.times.length - 1;
    expect(leap.rootPlace[n * 3 + 2], closeTo(leap.rootOffset![1], 1e-4));
    final points = {for (final a in model.attach) a.name};
    for (final c in model.clips) {
      if (c.id.startsWith('attack')) {
        expect(c.events.where((e) => e.$2 == 'hit'), isNotEmpty, reason: c.id);
      }
      for (final e in c.events) {
        expect(points, contains(e.$3), reason: c.id);
        expect(e.$1, inInclusiveRange(0, c.duration), reason: c.id);
      }
      if (!c.loop) continue;
      final a = clipWorld(model, c, 0);
      final b = clipWorld(model, c, c.times.length - 1);
      for (final j in model.joints) {
        expect(
          (a[j.name]!.getTranslation() - b[j.name]!.getTranslation()).length,
          lessThan(1e-4),
          reason: '${c.id}: ${j.name}',
        );
      }
    }
    // It stalks lower than it stands.
    double back(String id) =>
        clipWorld(model, model.clip(id)!, 0)['body']!.getTranslation().y;
    expect(back('stalk'), lessThan(back('idle') - 0.5));
  });

  test('every move: nothing under the ground, no paw slides', () {
    checkMoves(model, 'start');
  });

  test('death: it starts whole; every part ends lying clear of the rest', () {
    checkHeap(model, 'start');
    final ko = model.clip('ko')!;
    final first = clipWorld(model, ko, 0);
    final bind = {for (final j in model.joints) j.name: j.bind};
    for (final p in model.pieces) {
      final up = model.joint(p.joint).parent!;
      expect(
        (first[p.joint]!.getTranslation() -
                first[up]!.transformed3(bind[p.joint]! - bind[up]!))
            .length,
        lessThan(0.03),
        reason: p.name,
      );
    }
    // Things bounce: after it first lands, a door comes up again; and a
    // tyre rolls on along the ground well past where it came down.
    final ys = <double>[], zs = <Vector3>[];
    for (var i = 0; i < ko.times.length; i++) {
      final w = clipWorld(model, ko, i);
      ys.add(
        lowest(
          model.pieces.firstWhere((p) => p.name == 'rib_door_L'),
          w['p_rib_door_L']!,
        ),
      );
      zs.add(w['p_shoulder_tyre_L']!.getTranslation());
    }
    final land = ys.indexWhere((y) => y < 0.03);
    expect(land, greaterThan(0));
    expect(ys.skip(land).reduce(math.max), greaterThan(0.05));
    final touch = zs.indexWhere((v) => v.y < 0.55);
    expect(((zs.last - zs[touch])..y = 0).length, greaterThan(0.8));
  });

  test('every option and ready-made one: moves, death and its file', () {
    final designs = <MonsterDesign>[
      for (final slot in t.slots)
        for (final o in slot.options.skip(1))
          t.start.copyWith(
            name: '${slot.id} ${o.id}',
            parts: {...t.start.parts, slot.id: o.id},
          ),
      ...t.presets,
    ];
    final seen = <String>{};
    for (final raw in designs) {
      final d = MonsterKit.repair(raw);
      expect(MonsterKit.validate(raw), isEmpty, reason: d.name);
      final m = buildMonsterModel(d);
      final sum = [
        for (final p in m.pieces)
          '${p.name}:${Object.hashAll([for (final v in p.mesh.positions) (v * 100).round()])}',
        Object.hashAll(m.page),
      ].join(',');
      expect(seen.add(sum), isTrue, reason: '${d.name} looks like another');
      checkMoves(m, d.name, step: 2);
      checkHeap(m, d.name);
      final bytes = exportMonsterGlb(m);
      expect(
        MonsterDesign.fromJson(monsterGlbDesign(bytes))!.toJson(),
        d.toJson(),
        reason: d.name,
      );
    }
  });

  test('.glb: all of it exports, and engine3d plays it back', () async {
    final glb = exportMonsterGlb(model);
    final extras = glbJson(glb)!['extras'] as Map;
    expect(extras['kind'], 'monster');
    expect(extras['type'], 'junkCat');
    expect(extras['rig'], 'junkCat');
    final game = extras['game'] as Map;
    expect(game['parts'], model.facts['parts']);
    expect(game['loosePieces'], model.facts['loosePieces']);
    expect(extras['attachPoints'], [for (final a in model.attach) a.name]);
    final g = await loadGltfModel(glb, name: 'cat');
    expect(g.animations.keys.toSet(), {for (final c in model.clips) c.id});
    var tris = 0;
    void count(Node n) {
      // (Its shadow is hidden, and no part of it.)
      if (!n.visible) return;
      tris += n.mesh?.triangleCount ?? 0;
      n.children.forEach(count);
    }

    count(g.node);
    expect(tris, model.triangles);
    // Every joint where the built clip has it, in every move: halfway,
    // and at the end (the death's parts lying on the ground).
    for (final c in model.clips) {
      for (final k in [c.times.length ~/ 2, c.times.length - 1]) {
        g.animations[c.id]!
          ..loop = false
          ..apply(c.times[k]);
        final want = clipWorld(model, c, k);
        final seen = <String>{};
        g.node.visit(Matrix4.identity(), (n, world) {
          // (An attach point may carry the name of the joint it is on:
          // the joint comes first.)
          final w = want[n.name];
          if (w == null || !seen.add(n.name)) return;
          for (final v in [Vector3.zero(), Vector3(1, 0, 0)]) {
            expect(
              (world.transformed3(v) - w.transformed3(v)).length,
              lessThan(3e-3),
              reason: '${c.id} at ${c.times[k]} s: ${n.name}',
            );
          }
        });
        expect(seen.length, model.joints.length, reason: c.id);
      }
    }
  });
}
