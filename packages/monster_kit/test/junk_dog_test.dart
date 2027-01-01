// The junkyard dog (package:monster_kit), built of the Car Creator's own
// parts: its registry; it builds with every part a piece of its own on a
// joint of its own; every move keeps every corner on or above the
// ground, loops close, its paws stay where they stand while it idles and
// keep the ground's pace while it walks and runs; its death lets every
// part go and brings each one to rest on the ground; its parts list
// covers every loose piece; every option goes through all of it; and all
// of it is in the exported .glb, which engine3d opens and plays.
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

void main() {
  final t = junkDogType;
  final model = buildMonsterModel(MonsterKit.repair(t.start), FacetLook.ps1);

  test('registry: its start and colourways are valid and complete', () {
    expect(MonsterKit.of('junkDog'), same(t));
    expect(MonsterKit.validate(t.start), isEmpty);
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

  test('builds: a big dog, every part its own piece on its own joint', () {
    expect(model.facts['rig'], 'junkDog');
    expect(model.facts['boss'], isFalse);
    expect(model.facts['height'], inInclusiveRange(1.3, 1.6));
    expect(model.triangles, lessThan(5000));
    final (lo, _) = model.bounds;
    expect(lo.y, inInclusiveRange(-0.02, 0.05));
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    expect(loose.length, greaterThan(55));
    // (Nothing is left standing: every piece of it is on one.)
    expect({for (final p in model.pieces) p.joint}, loose.toSet());
    expect(loose.toSet().length, loose.length);
    for (final j in loose) {
      final own = [
        for (final p in model.pieces)
          if (p.joint == j) p,
      ];
      expect(own, isNotEmpty, reason: j);
      // (A door and its glass share the door's joint, an eye and its glow
      // the eye's, nothing else does.)
      expect(own.length, lessThanOrEqualTo(2), reason: j);
    }
    final names = [for (final p in model.pieces) p.name];
    expect(names.toSet().length, names.length);
    // The same every time.
    final again = buildMonsterModel(MonsterKit.repair(t.start), FacetLook.ps1);
    expect(monsterSameShape(model, again), isTrue);
  });

  test('the three paints repaint it', () {
    final other = buildMonsterModel(
      MonsterKit.repair(t.colorways[1].applyTo(t.start)),
      FacetLook.ps1,
    );
    var changed = 0;
    for (var i = 0; i < model.page.length; i++) {
      if (model.page[i] != other.page[i]) changed++;
    }
    expect(changed, greaterThan(model.page.length ~/ 20));
  });

  test('moves: the ones a game needs, cued for it', () {
    final ids = [for (final c in model.clips) c.id];
    expect(ids, [for (final m in junkDogMoves) m.id]);
    expect(
      ids,
      containsAll([
        'idle',
        'battleIdle',
        'idleWeak',
        'walk',
        'run',
        'attack',
        'attackPounce',
        'castMagic',
        'hit',
        'knockback',
        'guard',
        'victory',
        'ko',
      ]),
    );
    // It walks and runs on the spot, a game moving it: a planted paw
    // slides back under it at just the speed the file says.
    for (final (id, lo, hi) in [('walk', 0.5, 1.2), ('run', 2.5, 4.5)]) {
      final c = model.clip(id)!;
      expect(c.loop, isTrue);
      expect(c.group, 'field');
      expect(c.rootSpeed, inInclusiveRange(lo, hi));
      var planted = 0;
      for (var i = 0; i + 1 < c.times.length; i++) {
        final a = clipWorld(model, c, i), b = clipWorld(model, c, i + 1);
        for (final paw in junkDogJoints.map((j) => j.$1)) {
          if (!paw.startsWith('paw')) continue;
          final p = a[paw]!.getTranslation(), q = b[paw]!.getTranslation();
          final rest = model.joint(paw).bind.y;
          if ((p.y - rest).abs() > 1e-4 || (q.y - rest).abs() > 1e-4) continue;
          planted++;
          final dt = c.times[i + 1] - c.times[i];
          expect(
            (p.z - q.z) / dt,
            closeTo(c.rootSpeed!, 0.03),
            reason: '$id $paw at ${c.times[i]} s',
          );
        }
      }
      expect(planted, greaterThan(c.times.length), reason: id);
    }
    // The pounce lands where it began.
    final leap = model.clip('attackPounce')!;
    final end = (leap.times.length - 1) * 3;
    expect(leap.rootPlace[end + 2], closeTo(0, 1e-6));
    expect(leap.rootPlace[end + 1], closeTo(0, 1e-6));
    final points = {for (final a in model.attach) a.name};
    expect(
      points,
      containsAll([
        'core',
        'head_top',
        'mouth',
        'back',
        'feet',
        'hips',
        'chest',
        'head',
        'castPoint',
      ]),
    );
    for (final c in model.clips) {
      if (c.id.startsWith('attack')) {
        expect(c.events.where((e) => e.$2 == 'hit'), isNotEmpty, reason: c.id);
      }
      for (final e in c.events) {
        expect(points, contains(e.$3), reason: c.id);
        expect(e.$1, inInclusiveRange(0, c.duration), reason: c.id);
      }
    }
    expect(model.clip('knockback')!.rootOffset, [0, -0.9]);
    final kb = model.clip('knockback')!;
    final last = kb.times.length - 1;
    expect(kb.rootPlace[last * 3 + 2], closeTo(-0.9, 1e-6));
    expect(kb.rootPlace[2], closeTo(0, 1e-6));
  });

  test('every move keeps every corner on or above the ground', () {
    for (final c in model.clips) {
      for (var i = 0; i < c.times.length; i++) {
        final world = clipWorld(model, c, i);
        for (final p in model.pieces) {
          expect(
            lowest(p, world[p.joint]!),
            greaterThan(-0.005),
            reason: '${c.id} at ${c.times[i]} s: ${p.name}',
          );
        }
      }
    }
  });

  test('loops close; idling, its paws stay where they stand', () {
    for (final c in model.clips.where((c) => c.loop)) {
      final n = c.times.length - 1;
      final a = clipWorld(model, c, 0), b = clipWorld(model, c, n);
      for (final j in model.joints) {
        expect(
          (a[j.name]!.getTranslation() - b[j.name]!.getTranslation()).length,
          lessThan(1e-4),
          reason: '${c.id}: ${j.name}',
        );
      }
    }
    final idle = model.clip('idle')!;
    for (var i = 0; i < idle.times.length; i++) {
      final world = clipWorld(model, idle, i);
      for (final j in [
        'paw_front_L',
        'paw_front_R',
        'paw_back_L',
        'paw_back_R',
      ]) {
        expect(
          (world[j]!.getTranslation() - model.joint(j).bind).length,
          lessThan(0.005),
          reason: '$j at ${idle.times[i]} s',
        );
      }
    }
  });

  test('death: every loose piece lets go and comes to lie on the ground', () {
    final ko = model.clip('ko')!;
    expect(ko.loop, isFalse);
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    final n = ko.times.length - 1;
    final first = clipWorld(model, ko, 0), end = clipWorld(model, ko, n);
    final before = clipWorld(model, ko, n - 6);
    final bind = {for (final j in model.joints) j.name: j.bind};
    final own = {
      for (final p in model.pieces)
        if (!p.name.endsWith('_glass') && !p.name.endsWith('_glow')) p.name,
    };
    var spread = 0.0;
    for (final p in model.pieces) {
      if (!loose.contains(p.joint)) continue;
      // It starts whole: every piece where its body joint holds it.
      final up = model.joint(p.joint).parent!;
      final hold = first[up]!.transformed3(bind[p.joint]! - bind[up]!);
      expect(
        (first[p.joint]!.getTranslation() - hold).length,
        lessThan(1e-4),
        reason: p.name,
      );
      final y = lowest(p, end[p.joint]!);
      // (A door's window and an eye's glow lie as the rest of it does.)
      expect(
        y,
        inInclusiveRange(-0.001, own.contains(p.name) ? 0.02 : 0.12),
        reason: p.name,
      );
      // Lying still by the end.
      expect(
        (end[p.joint]!.getTranslation() - before[p.joint]!.getTranslation())
            .length,
        lessThan(2e-3),
        reason: p.name,
      );
      final at = end[p.joint]!.getTranslation();
      spread = math.max(spread, math.sqrt(at.x * at.x + at.z * at.z));
      // Off the body: no longer where the collapsed frame would hold it.
      expect(ko.places[p.joint], isNotNull, reason: p.name);
    }
    expect(spread, greaterThan(1.2));
    // What is left of it is a low heap.
    var top = 0.0;
    for (final p in model.pieces) {
      final w = end[p.joint]!;
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        top = math.max(
          top,
          w.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2])).y,
        );
      }
    }
    expect(top, lessThan((model.facts['height'] as double) * 0.35));
  });

  test('parts a game can knock off: every loose piece is in one', () {
    final parts = (model.facts['parts'] as List).cast<Map>();
    expect(
      [for (final p in parts) p['id']],
      [
        'head',
        'body',
        'tail',
        'leg_front_L',
        'leg_front_R',
        'leg_back_L',
        'leg_back_R',
      ],
    );
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    final all = [
      for (final p in parts) ...(p['pieces'] as List).cast<String>(),
    ];
    expect(all.toSet().length, all.length);
    expect(all.toSet(), loose.toSet());
    final points = {for (final a in model.attach) a.name};
    for (final p in parts) {
      expect(p['pieces'], isNotEmpty, reason: '${p['id']}');
      expect(points, contains(p['at']), reason: '${p['id']}');
    }
    expect(
      (parts.firstWhere((p) => p['id'] == 'leg_back_L')['pieces'] as List)
          .length,
      (parts.firstWhere((p) => p['id'] == 'leg_back_R')['pieces'] as List)
          .length,
    );
  });

  test('swappable parts: every option builds, fits every move and '
      'exports', () async {
    final t = junkDogType;
    expect([for (final s in t.slots) s.id], junkDogSlotStarts.keys.toSet());
    for (final s in t.slots) {
      expect(s.start, junkDogSlotStarts[s.id], reason: s.id);
    }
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
      // (As the creator saves it: every slot and colour written out.)
      final d = MonsterKit.repair(raw);
      expect(MonsterKit.validate(raw), isEmpty, reason: d.name);
      final m = buildMonsterModel(d);
      // (Each option really changes what is built or painted.)
      final sum = [
        for (final p in m.pieces)
          '${p.name}:${Object.hashAll([for (final v in p.mesh.positions) (v * 100).round()])}',
        Object.hashAll(m.page),
      ].join(',');
      expect(seen.add(sum), isTrue, reason: '${d.name} looks like another');
      // Every loose piece is in a part a game can knock off, once.
      final loose = (m.facts['loosePieces'] as List).cast<String>();
      final inParts = [
        for (final p in (m.facts['parts'] as List).cast<Map>())
          ...(p['pieces'] as List).cast<String>(),
      ];
      expect(inParts.toSet(), loose.toSet(), reason: d.name);
      expect(inParts.length, loose.length, reason: d.name);
      // Nothing under the ground in any move.
      for (final c in m.clips) {
        for (var i = 0; i < c.times.length; i += 3) {
          final world = clipWorld(m, c, i);
          for (final p in m.pieces) {
            expect(
              lowest(p, world[p.joint]!),
              greaterThan(-0.005),
              reason: '${d.name}: ${c.id} at ${c.times[i]} s: ${p.name}',
            );
          }
        }
      }
      // Its death drops them all.
      final ko = m.clips.firstWhere((c) => c.id == 'ko');
      expect(ko.places.keys.toSet().containsAll(loose), isTrue, reason: d.name);
      // The file carries the design back, with every joint and clip.
      final bytes = exportMonsterGlb(m);
      expect(
        MonsterDesign.fromJson(monsterGlbDesign(bytes))!.toJson(),
        d.toJson(),
        reason: d.name,
      );
      final json = glbJson(bytes)!;
      final names = {
        for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
      };
      expect(names.containsAll(loose), isTrue, reason: d.name);
      expect(
        (json['animations'] as List).length,
        m.clips.length,
        reason: d.name,
      );
    }
  });

  test('.glb: all of it exports, and engine3d plays it back', () async {
    final glb = exportMonsterGlb(model);
    final json = glbJson(glb)!;
    final extras = json['extras'] as Map;
    expect(extras['kind'], 'monster');
    expect(extras['type'], 'junkDog');
    expect(extras['rig'], 'junkDog');
    expect((extras['game'] as Map)['height'], closeTo(model.bounds.$2.y, 1e-3));
    expect((extras['game'] as Map)['boss'], isFalse);
    expect((extras['game'] as Map)['parts'], model.facts['parts']);
    expect(extras['attachPoints'], [for (final a in model.attach) a.name]);
    expect(
      MonsterDesign.fromJson(monsterGlbDesign(glb)),
      MonsterKit.repair(t.start),
    );
    final g = await loadGltfModel(glb, name: 'dog');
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
    // The death, read back from the file (one skinned mesh, each corner
    // on its piece's joint): at its end every loose piece's joint is
    // where the built clip lays it on the ground, turned the same way.
    final ko = g.animations['ko']!;
    // (engine3d's clips wrap round unless told not to: a game reads
    // `loop` from the file's clip data.)
    ko.loop = false;
    ko.apply(ko.duration);
    final loose = (model.facts['loosePieces'] as List).cast<String>().toSet();
    final built = model.clip('ko')!;
    final end = clipWorld(model, built, built.times.length - 1);
    var seen = 0;
    g.node.visit(Matrix4.identity(), (n, world) {
      if (!loose.contains(n.name)) return;
      seen++;
      for (final v in [Vector3.zero(), Vector3(1, 0, 0), Vector3(0, 1, 0)]) {
        expect(
          (world.transformed3(v) - end[n.name]!.transformed3(v)).length,
          lessThan(2e-3),
          reason: n.name,
        );
      }
    });
    expect(seen, loose.length);
    // The hips' own movement is in the file too: where the built clips
    // put them, in every move.
    for (final c in model.clips) {
      final k = c.times.length ~/ 2;
      g.animations[c.id]!
        ..loop = false
        ..apply(c.times[k]);
      Vector3? hips;
      g.node.visit(Matrix4.identity(), (n, world) {
        if (n.name == 'body') hips = world.getTranslation();
      });
      final want = clipWorld(model, c, k)['body']!.getTranslation();
      expect((hips! - want).length, lessThan(2e-3), reason: c.id);
    }
    final a = clipWorld(model, model.clip('battleIdle')!, 0)['body']!;
    final b = clipWorld(model, model.clip('idleWeak')!, 0)['body']!;
    expect((a.getTranslation() - b.getTranslation()).length, greaterThan(0.03));
  });
}
