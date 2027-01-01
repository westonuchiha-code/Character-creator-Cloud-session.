// The junkyard snake (package:monster_kit): its registry; it builds with
// every piece on a joint of its own; every move keeps every corner on or
// above the ground, loops close, its body lies still while it idles; it
// slithers along its own track (each segment goes where the one in front
// went, never sideways); its death lets every piece go, its tyres roll as
// far as they turn, and all of it comes to lie still on the ground, clear
// of the rest; every option builds; and all of it is in the exported
// .glb, which engine3d opens and plays.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show glbJson;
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

void main() {
  final t = junkSnakeType;
  final model = buildMonsterModel(MonsterKit.repair(t.start));

  test('registry: its designs and colourways are valid and complete', () {
    expect(MonsterKit.of('junkSnake'), same(t));
    expect(t.presets.length, 3);
    expect([for (final s in t.slots) s.id], junkSnakeSlotStarts.keys.toSet());
    for (final s in t.slots) {
      expect(s.start, junkSnakeSlotStarts[s.id], reason: s.id);
    }
    for (final d in [t.start, ...t.presets]) {
      expect(MonsterKit.validate(d), isEmpty, reason: d.name);
    }
    for (final c in t.colorways) {
      expect(c.colors.keys.toSet(), {for (final ch in t.channels) ch.id});
    }
  });

  test('builds: boss-sized, every piece on its own joint', () {
    expect(model.facts['rig'], 'junkSnake');
    expect(model.facts['height'], inInclusiveRange(5.0, 9.0));
    expect(model.triangles, lessThan(10000));
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    expect(loose.length, loose.toSet().length);
    expect({for (final p in model.pieces) p.joint}, loose.toSet());
    expect((model.facts['rollingPieces'] as List).length, greaterThan(15));
  });

  test('moves: the ones it needs, cued for a game', () {
    final ids = [for (final c in model.clips) c.id];
    expect(ids, [for (final m in junkSnakeMoves) m.id]);
    expect(
      ids,
      containsAll([
        'idle', 'battleIdle', 'walk', 'castMagic', 'attack', //
        'attackTail', 'hit', 'ko', //
        'guard', 'stagger', 'staggered', 'staggerUp', 'victory',
      ]),
    );
    final at = {for (final a in model.attach) a.name};
    for (final c in model.clips) {
      for (final (time, _, where) in c.events) {
        expect(time, inInclusiveRange(0, c.duration), reason: c.id);
        expect(at, contains(where), reason: c.id);
      }
    }
  });

  test('every move keeps every corner on or above the ground', () {
    final worst = <String, (double, String)>{};
    for (final c in model.clips) {
      for (var i = 0; i < c.times.length; i++) {
        final world = clipWorld(model, c, i);
        for (final p in model.pieces) {
          final y = lowest(p, world[p.joint]!);
          if (y < (worst[c.id]?.$1 ?? -0.03)) {
            worst[c.id] = (y, '${p.name} at ${c.times[i]} s');
          }
        }
      }
    }
    expect(worst, isEmpty);
  });

  test('staggered, it is down: its head on the ground or nearly', () {
    final c = model.clip('staggered')!;
    for (var i = 0; i < c.times.length; i += 6) {
      final world = clipWorld(model, c, i);
      final y = [
        for (final p in model.pieces)
          if (const {'jaw_lip', 'jaw_bone', 'lip'}.contains(p.name))
            lowest(p, world[p.joint]!),
      ].reduce(math.min);
      expect(y, lessThan(0.5), reason: '${c.times[i]} s');
    }
    // It goes down into that, and gets up out of it.
    for (final (a, i, b, k) in [
      ('stagger', -1, 'staggered', 0),
      ('staggerUp', 0, 'staggered', 0),
      ('staggerUp', -1, 'battleIdle', 0),
    ]) {
      final x = model.clip(a)!, y = model.clip(b)!;
      final from = clipWorld(model, x, i < 0 ? x.times.length - 1 : i);
      final to = clipWorld(model, y, k);
      for (final j in model.joints) {
        expect(
          (from[j.name]!.getTranslation() - to[j.name]!.getTranslation())
              .length,
          lessThan(0.02),
          reason: '$a to $b: ${j.name}',
        );
      }
    }
  });

  test('loops close; idling, the body lies still', () {
    for (final c in model.clips.where((c) => c.loop)) {
      final n = c.times.length - 1;
      final a = clipWorld(model, c, 0), b = clipWorld(model, c, n);
      for (final j in model.joints) {
        for (final v in [Vector3.zero(), Vector3(1, 0, 0), Vector3(0, 0, 1)]) {
          expect(
            (a[j.name]!.transformed3(v) - b[j.name]!.transformed3(v)).length,
            lessThan(1e-3),
            reason: '${c.id}: ${j.name}',
          );
        }
      }
    }
    final idle = model.clip('idle')!;
    final first = clipWorld(model, idle, 0);
    final half = (snakeNeck + snakeLength) / 2;
    for (var i = 0; i < idle.times.length; i++) {
      final world = clipWorld(model, idle, i);
      for (final (k, s) in snakeSegments.indexed) {
        if (s < snakeNeck || s > half) continue;
        expect(
          (world['seg_$k']!.getTranslation() -
                  first['seg_$k']!.getTranslation())
              .length,
          lessThan(0.02),
          reason: 'seg_$k at ${idle.times[i]} s',
        );
      }
    }
  });

  test('it slithers: each segment goes the way its body points', () {
    final walk = model.clip('walk')!;
    final speed = walk.rootSpeed!;
    expect(speed, greaterThan(1));
    var sideways = 0.0, gone = 0.0, wave = 0.0;
    final rest = snakeFrame(junkSnakeMove('battleIdle')!.pose(0));
    for (var i = 0; i + 1 < walk.times.length; i++) {
      final a = clipWorld(model, walk, i), b = clipWorld(model, walk, i + 1);
      final dt = walk.times[i + 1] - walk.times[i];
      for (final (k, s) in snakeSegments.indexed) {
        if (s < snakeNeck) continue;
        final p = a['seg_$k']!.getTranslation();
        final step =
            b['seg_$k']!.getTranslation() - p + Vector3(0, 0, speed * dt);
        step.y = 0;
        final face =
            a['seg_$k']!.transformed3(
              quatTurn(rest.turn['seg_$k']!, Vector3(0, 0, 1)),
            ) -
            p;
        final side = Vector3(face.z, 0, -face.x)..normalize();
        sideways += step.dot(side).abs();
        gone += step.length;
        wave = math.max(wave, p.x.abs());
      }
    }
    expect(sideways / gone, lessThan(0.04));
    expect(wave, greaterThan(0.8));
  });

  test('death: all of it falls, the tyres roll, and it stays lying', () {
    final ko = model.clip('ko')!;
    expect(ko.loop, isFalse);
    final n = ko.times.length - 1;
    final all = [for (var i = 0; i <= n; i++) clipWorld(model, ko, i)];
    final rolls = (model.facts['rollingPieces'] as List).cast<String>();
    var top = 0.0;
    for (final p in model.pieces) {
      final y = lowest(p, all[n][p.joint]!);
      expect(y, inInclusiveRange(-0.001, 0.12), reason: p.name);
      for (final v in [Vector3.zero(), Vector3(1, 0, 0), Vector3(0, 1, 0)]) {
        expect(
          (all[n][p.joint]!.transformed3(v) -
                  all[n - 6][p.joint]!.transformed3(v))
              .length,
          lessThan(1e-3),
          reason: p.name,
        );
      }
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        top = math.max(
          top,
          all[n][p.joint]!
              .transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2]))
              .y,
        );
      }
    }
    expect(top, lessThan((model.facts['height'] as double) * 0.4));
    // No piece jumps from one key to the next.
    for (final p in model.pieces) {
      for (var i = 1; i <= n; i++) {
        expect(
          (all[i][p.joint]!.getTranslation() -
                  all[i - 1][p.joint]!.getTranslation())
              .length,
          lessThan(0.75),
          reason: '${p.name} at ${ko.times[i]} s',
        );
      }
    }
    // A tyre rolls well away and lies on its side; none lies in another.
    final ends = <(Vector3, double)>[];
    for (final j in rolls) {
      final went = all[n][j]!.getTranslation() - all[0][j]!.getTranslation();
      went.y = 0;
      expect(went.length, greaterThan(0.6), reason: j);
      final p = model.pieces.firstWhere((p) => p.joint == j);
      var r = 0.0;
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        r = math.max(r, Vector3(pos[i], pos[i + 1], pos[i + 2]).length);
      }
      ends.add((all[n][j]!.getTranslation(), r));
    }
    for (var a = 0; a < ends.length; a++) {
      for (var b = a + 1; b < ends.length; b++) {
        final d = ends[a].$1 - ends[b].$1
          ..y = 0;
        expect(
          d.length,
          greaterThan((ends[a].$2 + ends[b].$2) * 0.8),
          reason: '${rolls[a]} and ${rolls[b]}',
        );
      }
    }
  });

  test('every option and ready-made one builds, and changes something', () {
    for (final slot in t.slots) {
      final seen = <String>{};
      for (final o in slot.options) {
        final d = t.start.copyWith(parts: {...t.start.parts, slot.id: o.id});
        expect(MonsterKit.validate(d), isEmpty);
        final m = buildJunkSnakeModel(d, model.look, false);
        seen.add('${m.triangles} ${Object.hashAll(m.page)}');
      }
      expect(seen.length, slot.options.length, reason: slot.id);
    }
    final pages = {
      for (final d in t.presets)
        Object.hashAll(buildJunkSnakeModel(d, model.look, false).page),
    };
    expect(pages.length, 3);
  });

  test('.glb: all of it exports, and engine3d plays it back', () async {
    final glb = exportMonsterGlb(model);
    final extras = glbJson(glb)!['extras'] as Map;
    expect(extras['type'], 'junkSnake');
    expect(extras['rig'], 'junkSnake');
    final game = extras['game'] as Map;
    expect(game['boss'], isTrue);
    expect(game['loosePieces'], model.facts['loosePieces']);
    expect(game['rollingPieces'], model.facts['rollingPieces']);
    expect(extras['attachPoints'], [for (final a in model.attach) a.name]);
    expect(
      MonsterDesign.fromJson(monsterGlbDesign(glb)),
      MonsterKit.repair(t.start),
    );
    final g = await loadGltfModel(glb, name: 'snake');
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
    // Every joint of every move, read back from the file, is where the
    // built clip has it: at its start, on the way and at its end.
    final joints = {for (final j in model.joints) j.name};
    for (final c in model.clips) {
      final last = c.times.length - 1;
      for (final k in [0, last ~/ 3, last ~/ 2, last * 3 ~/ 4, last]) {
        g.animations[c.id]!
          ..loop = false
          ..apply(c.times[k]);
        final want = clipWorld(model, c, k);
        // (An attach point may carry its joint's name: the joint, above
        // it, comes first.)
        final seen = <String>{};
        g.node.visit(Matrix4.identity(), (n, world) {
          if (!joints.contains(n.name) || !seen.add(n.name)) return;
          for (final v in [
            Vector3.zero(),
            Vector3(1, 0, 0),
            Vector3(0, 1, 0),
          ]) {
            expect(
              (world.transformed3(v) - want[n.name]!.transformed3(v)).length,
              lessThan(4e-3),
              reason: '${c.id} at ${c.times[k]} s: ${n.name}',
            );
          }
        });
        expect(seen, joints);
      }
    }
  });
}
