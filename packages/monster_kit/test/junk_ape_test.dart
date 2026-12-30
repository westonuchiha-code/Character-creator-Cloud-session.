// The junkyard ape (package:monster_kit), a boss plated in the Car
// Creator's own parts: its registry; it builds with every plate a piece
// of its own on a joint of its own; every move keeps every corner on or
// above the ground, loops close, its fists and feet stay planted while
// it idles; its death lets every loose piece go and lays each one down
// on the ground, its frame going away under them (`f_` joints shrunk to
// nothing); its second phase bursts only its outer armour off and
// bares its heart; its parts list covers every loose piece; a knock back
// ends where it says; and all of it is in
// the exported .glb, which engine3d opens and plays.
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

/// Whether joint [name] is shrunk to nothing at the end of [c].
bool _gone(MonsterClip c, String name) =>
    c.scales[name]?.skip(c.scales[name]!.length - 3).every((v) => v == 0) ??
    false;

/// Going from [a] (at its key [from]) to [b]'s start as a game fades one
/// into the other over [frames] frames, both playing on: the farthest a
/// corner goes in one frame, and the lowest one goes. The root and the
/// joints in [cut] are not faded, and the [cut] ones not looked at.
(double, double) fade(
  MonsterModel m,
  MonsterClip a,
  int from,
  MonsterClip b,
  int frames, [
  Set<String> cut = const {},
]) {
  final bind = {for (final j in m.joints) j.name: j.bind};
  (Vector3, Quaternion) at(MonsterClip c, MonsterJoint j, int i) {
    final n = c.times.length - 1, k = c.loop ? i % n : math.min(i, n);
    final r = c.rotations[j.name];
    final v = j.parent == null ? c.rootPlace : c.places[j.name];
    return (
      v == null
          ? j.bind - bind[j.parent]!
          : Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]),
      r == null
          ? Quaternion.identity()
          : Quaternion(r[k * 4], r[k * 4 + 1], r[k * 4 + 2], r[k * 4 + 3]),
    );
  }

  var far = 0.0, low = 0.0;
  List<Vector3>? last;
  // (Frame -1 is still all [a].)
  for (var f = -1; f <= frames; f++) {
    final world = <String, Matrix4>{};
    for (final j in m.joints) {
      final whole = j.parent == null || cut.contains(j.name) || frames == 0;
      final k = f < 0 ? 0.0 : (whole ? 1.0 : f / frames);
      final (pa, qa) = at(a, j, from + math.max(f, 0));
      final (pb, qb) = at(b, j, math.max(f, 0));
      final near = qa.x * qb.x + qa.y * qb.y + qa.z * qb.z + qa.w * qb.w < 0
          ? -k
          : k;
      final q = Quaternion(
        qa.x * (1 - k) + qb.x * near,
        qa.y * (1 - k) + qb.y * near,
        qa.z * (1 - k) + qb.z * near,
        qa.w * (1 - k) + qb.w * near,
      )..normalize();
      final l = Matrix4.compose(pa + (pb - pa) * k, q, Vector3.all(1));
      world[j.name] = j.parent == null ? l : world[j.parent]! * l;
    }
    final now = [
      for (final p in m.pieces)
        if (!cut.contains(p.joint))
          for (var i = 0; i + 2 < p.mesh.positions.length; i += 9)
            world[p.joint]!.transformed3(
              Vector3(
                p.mesh.positions[i],
                p.mesh.positions[i + 1],
                p.mesh.positions[i + 2],
              ),
            ),
    ];
    for (final (i, v) in now.indexed) {
      low = math.min(low, v.y);
      if (last != null) far = math.max(far, (v - last[i]).length);
    }
    last = now;
  }
  return (far, low);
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
  final t = junkApeType;
  final model = buildMonsterModel(MonsterKit.repair(t.start), FacetLook.ps1);

  test('registry: its start and colourways are valid and complete', () {
    expect(MonsterKit.of('junkApe'), same(t));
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

  test('builds: boss-sized, every plate its own piece on its own joint', () {
    expect(model.facts['rig'], 'junkApe');
    expect(model.facts['boss'], isTrue);
    expect(model.facts['height'], inInclusiveRange(7.5, 10.5));
    expect(model.triangles, lessThan(9000));
    final (lo, _) = model.bounds;
    expect(lo.y, inInclusiveRange(-0.02, 0.05));
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    expect(loose.length, greaterThan(60));
    expect(loose.toSet().length, loose.length);
    for (final j in loose) {
      final own = [
        for (final p in model.pieces)
          if (p.joint == j) p,
      ];
      expect(own, isNotEmpty, reason: j);
      // (A door and its glass share the door's joint, nothing else does.)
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

  test('moves: the ones a boss needs, cued for a game', () {
    final ids = [for (final c in model.clips) c.id];
    expect(ids, [for (final m in junkApeMoves) m.id]);
    expect(
      ids,
      containsAll([
        'idle',
        'battleIdle',
        'idleWeak',
        'idleBuffed',
        'attack',
        'attackSwipe',
        'attackBite',
        'hit',
        'knockback',
        'ko',
        'walk',
        'entrance',
        'castMagic',
        'guard',
        'stagger',
        'staggered',
        'staggerUp',
        'victory',
        'phase2',
      ]),
    );
    // It walks on the spot, a game moving it; it lands where it stands;
    // going down ends where being down begins.
    final walk = model.clip('walk')!;
    expect(walk.loop, isTrue);
    expect(walk.group, 'field');
    expect(walk.rootSpeed, inInclusiveRange(1.0, 3.0));
    final enter = model.clip('entrance')!;
    expect(enter.rootPlace[1], greaterThan(10));
    expect(enter.rootPlace[(enter.times.length - 1) * 3 + 1], closeTo(0, 1e-6));
    final down = model.clip('stagger')!, held = model.clip('staggered')!;
    final a = clipWorld(model, down, down.times.length - 1);
    final b = clipWorld(model, held, 0);
    for (final j in model.joints) {
      expect(
        (a[j.name]!.getTranslation() - b[j.name]!.getTranslation()).length,
        lessThan(1e-3),
        reason: j.name,
      );
    }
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
    expect(model.clip('knockback')!.rootOffset, [0, -2.5]);
    final kb = model.clip('knockback')!;
    final last = kb.times.length - 1;
    expect(kb.rootPlace[last * 3 + 2], closeTo(-2.5, 1e-6));
    expect(kb.rootPlace[2], closeTo(0, 1e-6));
  });

  test('more attacks: a pound, a throw, a charge, a power-up, a sweep', () {
    MonsterClip clip(String id) => model.clips.firstWhere((c) => c.id == id);
    final points = {for (final a in model.attach) a.name};
    final cues = {
      'attackPound': ['hit', 'shock'],
      'attackThrow': ['throw', 'hit'],
      'attackCharge': ['hit'],
      'powerUp': ['roar', 'buff'],
      'attackSweep': ['hit'],
    };
    for (final e in cues.entries) {
      final c = clip(e.key);
      expect(c.loop, isFalse, reason: e.key);
      expect([for (final ev in c.events) ev.$2], e.value, reason: e.key);
      for (final ev in c.events) {
        expect(points, contains(ev.$3), reason: '${e.key} ${ev.$2}');
        // (A wind-up a player can read before anything lands.)
        expect(ev.$1, greaterThan(0.6), reason: '${e.key} ${ev.$2}');
        expect(ev.$1, lessThan(c.duration - 0.4), reason: e.key);
      }
      // Each starts and ends as the idle stands (root and every joint).
      final n = c.times.length - 1;
      final idle = clip('idle');
      for (final i in [0, n]) {
        expect(c.rootPlace.sublist(i * 3, i * 3 + 3), [0, 0, 0]);
        final w = clipWorld(model, c, i), w0 = clipWorld(model, idle, 0);
        for (final j in ['fist_L', 'fist_R', 'foot_L', 'foot_R', 'head']) {
          expect(
            (w[j]!.getTranslation() - w0[j]!.getTranslation()).length,
            lessThan(0.12),
            reason: '${e.key} key $i: $j',
          );
        }
      }
    }
    // The pound leaves the ground; the charge goes in and comes back.
    double rootMax(String id, int axis) {
      final r = clip(id).rootPlace;
      var m = 0.0;
      for (var i = axis; i < r.length; i += 3) {
        m = math.max(m, r[i]);
      }
      return m;
    }

    expect(rootMax('attackPound', 1), greaterThan(2.5));
    expect(rootMax('attackCharge', 2), greaterThan(6));
    // The sweep crosses the whole front, low: its right fist from out on
    // its right to out on its left, its wrist within 0.8 m of the height
    // it rests at (1.4 m).
    final sweep = clip('attackSweep');
    var lo = double.infinity, hi = -double.infinity;
    for (var i = 0; i < sweep.times.length; i++) {
      if (sweep.times[i] < 0.6 || sweep.times[i] > 1.05) continue;
      final p = clipWorld(model, sweep, i)['fist_R']!.getTranslation();
      lo = math.min(lo, p.x);
      hi = math.max(hi, p.x);
      expect(p.y, lessThan(2.2));
    }
    expect(lo, lessThan(-4));
    expect(hi, greaterThan(4));
    // The thrown lump: stowed inside the chest in every other clip, in
    // the fist at the release, on the ground where the data says at the
    // landing.
    final thrown = model.facts['thrown'] as Map;
    expect(thrown['piece'], 'p_scrap_lump');
    final t = clip('attackThrow');
    int key(num s) => (s * monsterClipFps).round();
    final rest = clipWorld(model, clip('idle'), 0);
    final home =
        rest['p_scrap_lump']!.getTranslation() -
        rest['chest']!.getTranslation();
    for (final c in model.clips) {
      if (c.id == 'attackThrow' || c.id == 'ko') continue;
      expect(c.places.keys, contains('p_scrap_lump'), reason: c.id);
      for (final i in [0, c.times.length ~/ 2, c.times.length - 1]) {
        final w = clipWorld(model, c, i);
        final off =
            w['p_scrap_lump']!.getTranslation() - w['chest']!.getTranslation();
        expect(off.length, closeTo(home.length, 1e-3), reason: c.id);
      }
    }
    final atRelease = clipWorld(model, t, key(thrown['release'] as num));
    expect(
      (atRelease['p_scrap_lump']!.getTranslation() -
              atRelease['fist_R']!.getTranslation())
          .length,
      lessThan(1.6),
    );
    final landed = clipWorld(
      model,
      t,
      key(thrown['land'] as num),
    )['p_scrap_lump']!.getTranslation();
    final to = (thrown['landsAt'] as List).cast<double>();
    expect(landed.x, closeTo(to[0], 0.05));
    expect(landed.z, closeTo(to[1], 0.05));
    expect(landed.y, lessThan(1.2));
  });

  test('every move keeps every corner on or above the ground', () {
    for (final c in model.clips) {
      for (var i = 0; i < c.times.length; i++) {
        final world = clipWorld(model, c, i);
        for (final p in model.pieces) {
          expect(
            lowest(p, world[p.joint]!),
            greaterThan(-0.03),
            reason: '${c.id} at ${c.times[i]} s: ${p.name}',
          );
        }
      }
    }
  });

  test('loops close; idling, its fists and feet stay where they stand', () {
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
      for (final j in ['fist_L', 'fist_R', 'foot_L', 'foot_R']) {
        expect(
          (world[j]!.getTranslation() - model.joint(j).bind).length,
          lessThan(0.02),
          reason: '$j at ${idle.times[i]} s',
        );
      }
    }
  });

  test('walking, its feet hold the ground at the speed a game moves it', () {
    final walk = model.clip('walk')!;
    for (final j in ['foot_L', 'foot_R']) {
      final at = [
        for (var i = 0; i < walk.times.length; i++)
          clipWorld(model, walk, i)[j]!.getTranslation(),
      ];
      final floor = at.map((v) => v.y).reduce(math.min);
      var down = 0;
      for (var i = 1; i < at.length; i++) {
        if (at[i].y > floor + 0.005 || at[i - 1].y > floor + 0.005) continue;
        down++;
        final dt = walk.times[i] - walk.times[i - 1];
        final slide = (at[i].z - at[i - 1].z) / dt + walk.rootSpeed!;
        expect(slide.abs(), lessThan(0.02), reason: '$j ${walk.times[i]}');
      }
      expect(down, greaterThan(15), reason: j);
    }
  });

  test('a hit can go straight into its death: nothing jumps', () {
    final hit = model.clip('hit')!, ko = model.clip('ko')!;
    final a = clipWorld(model, hit, hit.times.length - 1);
    final b = clipWorld(model, ko, 0);
    for (final p in model.pieces) {
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
        expect(
          (a[p.joint]!.transformed3(v) - b[p.joint]!.transformed3(v)).length,
          lessThan(0.03),
          reason: p.name,
        );
      }
    }
  });

  // (What EXPORTS.md tells a game: fade into a move made once over 0.1 s,
  // into a loop over 0.2 s; stagger, staggered and staggerUp, and hit and
  // ko, follow on with no fade; ko's last frame stays.)
  test('from move to move: the fades EXPORTS.md gives', () {
    final idle = model.clip('battleIdle')!;
    final shed = (model.facts['phase2Pieces'] as List).cast<String>().toSet();
    for (final c in model.clips) {
      if (c.id == 'battleIdle') continue;
      // Into it, from anywhere in the battle idle.
      if (c.id != 'entrance') {
        for (var i = 0; i < idle.times.length - 1; i += 15) {
          final (far, low) = fade(model, idle, i, c, c.loop ? 6 : 3);
          expect(far, lessThan(c.loop ? 2.2 : 1.6), reason: '${c.id} $i');
          expect(low, greaterThan(-0.2), reason: '${c.id} $i');
        }
      }
      // And back out of the ones that end standing.
      if (c.loop || {'ko', 'stagger', 'knockback'}.contains(c.id)) continue;
      final cut = switch (c.id) {
        'attackThrow' => {'p_scrap_lump'},
        'phase2' => shed,
        _ => <String>{},
      };
      final end = c.times.length - 1;
      final (far, low) = fade(model, c, end, idle, 6, cut);
      expect(far, lessThan(0.15), reason: c.id);
      expect(low, greaterThan(-0.03), reason: c.id);
      expect(fade(model, c, end, idle, 0, cut).$1, greaterThan(0.5));
    }
    for (final (a, b) in [
      ('stagger', 'staggered'),
      ('staggered', 'staggerUp'),
      ('hit', 'ko'),
    ]) {
      final from = model.clip(a)!;
      final (far, _) = fade(
        model,
        from,
        from.times.length - 1,
        model.clip(b)!,
        0,
      );
      expect(far, lessThan(0.1), reason: '$a to $b');
    }
    // What it leaves is a low heap: nothing of its frame stands in it.
    final ko = model.clip('ko')!;
    final end = clipWorld(model, ko, ko.times.length - 1);
    var top = 0.0;
    for (final p in model.pieces) {
      if (_gone(ko, p.joint)) continue;
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
        top = math.max(top, end[p.joint]!.transformed3(v).y);
      }
    }
    expect(top, inInclusiveRange(1.0, 1.9));
  });

  test('death: every loose piece lets go and comes to lie on the ground', () {
    final ko = model.clip('ko')!;
    expect(ko.loop, isFalse);
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    final n = ko.times.length - 1;
    final first = clipWorld(model, ko, 0), end = clipWorld(model, ko, n);
    final before = clipWorld(model, ko, n - 8);
    final bind = {for (final j in model.joints) j.name: j.bind};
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
      expect(y, inInclusiveRange(-0.001, 0.25), reason: p.name);
      // Lying still by the end.
      expect(
        (end[p.joint]!.getTranslation() - before[p.joint]!.getTranslation())
            .length,
        lessThan(1e-4),
        reason: p.name,
      );
      final at = end[p.joint]!.getTranslation();
      spread = math.max(spread, math.sqrt(at.x * at.x + at.z * at.z));
      // Off the body: no longer where the collapsed frame would hold it.
      expect(ko.places[p.joint], isNotNull, reason: p.name);
    }
    expect(spread, greaterThan(5));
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
    expect(top, lessThan((model.facts['height'] as double) * 0.7));
  });

  for (final d in {
    for (final d in [t.start, ...t.presets]) d.name: d,
  }.values) {
    test('death: the dark frame goes away in mist, read back from the .glb '
        '(${d.name})', () async {
      final m = buildMonsterModel(MonsterKit.repair(d));
      final frame = {
        for (final p in m.pieces)
          if (p.joint.startsWith('f_') && p.joint != 'f_heart') p.joint,
      };
      expect(frame, hasLength(greaterThan(10)), reason: d.name);
      final ko = m.clip('ko')!;
      // All of what does not fall is in the frame, and every bit of it goes.
      final loose = (m.facts['loosePieces'] as List).toSet();
      for (final p in m.pieces) {
        if (loose.contains(p.joint) || p.joint == 'f_heart') continue;
        expect(_gone(ko, p.joint), isTrue, reason: '${d.name} ${p.name}');
      }
      final glb = exportMonsterGlb(m);
      final clips = (glbJson(glb)!['extras'] as Map)['clips'] as Map;
      final mists = ((clips['ko'] as Map)['effects'] as List).cast<Map>();
      expect(mists, isNotEmpty);
      final g = await loadGltfModel(glb, name: d.name);
      Map<String, Matrix4> at(String id, double time) {
        g.animations[id]!
          ..loop = false
          ..apply(time);
        final out = <String, Matrix4>{};
        g.node.visit(Matrix4.identity(), (n, w) => out[n.name] = w.clone());
        return out;
      }

      double size(Matrix4 w) =>
          (w.transformed3(Vector3(1, 0, 0)) - w.getTranslation()).length;
      final whole = at('ko', 0), end = at('ko', ko.duration);
      for (final j in frame) {
        expect(size(whole[j]!), closeTo(1, 1e-3), reason: j);
        expect(size(end[j]!), lessThan(1e-4), reason: '${d.name} $j');
      }
      // Its parts and its heart stay as big as they were, on the ground.
      for (final p in m.pieces) {
        if (frame.contains(p.joint)) continue;
        expect(size(end[p.joint]!), closeTo(1, 1e-3), reason: p.name);
        expect(
          lowest(p, end[p.joint]!),
          inInclusiveRange(-0.03, 0.25),
          reason: '${d.name} ${p.name}',
        );
      }
      // Each mist is on a part of the frame that is there, and has begun
      // before that part starts to go.
      for (final e in mists) {
        final j = e['at'] as String, time = (e['time'] as num).toDouble();
        expect(e['effect'], 'shadow_mist');
        expect(frame, contains(j));
        expect(time, inInclusiveRange(0.5, ko.duration));
        expect(e['metres'], inInclusiveRange(2, 14));
        expect(size(at('ko', time + 0.1)[j]!), closeTo(1, 1e-3), reason: j);
      }
      // Whatever plays after it, the frame is whole again.
      for (final c in m.clips) {
        if (c.id == 'ko') continue;
        expect(c.effects, isEmpty, reason: c.id);
        at('ko', ko.duration);
        final back = at(c.id, c.duration / 2);
        for (final j in frame) {
          expect(size(back[j]!), closeTo(1, 1e-3), reason: '${c.id} $j');
        }
      }
    });
  }

  test('second phase: the outer armour bursts off and bares its heart', () {
    final c = model.clip('phase2')!;
    expect(c.loop, isFalse);
    final shed = (model.facts['phase2Pieces'] as List).cast<String>().toSet();
    final loose = (model.facts['loosePieces'] as List).cast<String>().toSet();
    expect(shed, isNotEmpty);
    expect(loose.containsAll(shed), isTrue);
    expect(shed.length, lessThan(loose.length ~/ 2));
    final n = c.times.length - 1;
    final first = clipWorld(model, c, 0), end = clipWorld(model, c, n);
    final bind = {for (final j in model.joints) j.name: j.bind};
    for (final p in model.pieces) {
      if (!loose.contains(p.joint)) continue;
      final up = model.joint(p.joint).parent!;
      final held = end[up]!.transformed3(bind[p.joint]! - bind[up]!);
      final off = (end[p.joint]!.getTranslation() - held).length;
      if (shed.contains(p.joint)) {
        // Thrown clear of it, lying on the ground.
        expect(off, greaterThan(2), reason: p.name);
        expect(
          lowest(p, end[p.joint]!),
          inInclusiveRange(-0.001, 0.25),
          reason: p.name,
        );
      } else {
        // Everything else stays bolted on.
        expect(off, lessThan(1e-4), reason: p.name);
      }
      expect(
        (first[p.joint]!.getTranslation() -
                first[up]!.transformed3(bind[p.joint]! - bind[up]!))
            .length,
        lessThan(1e-4),
        reason: p.name,
      );
    }
    // Its heart is on its chest, a point to aim at, with nothing left in
    // front of it but what was shed.
    expect(model.facts['weakPoint'], 'weak_point');
    final at = model.attach.firstWhere((a) => a.name == 'weak_point');
    expect(at.joint, 'chest');
    expect(model.pieces.where((p) => p.name == 'heart_glow'), hasLength(1));
    final heart = model.pieces.firstWhere((p) => p.name == 'heart_glow');
    // (On a joint of its own there: its death lets it go.)
    expect(model.joint(heart.joint).parent, 'chest');
    // (It glows: full brightness whichever way it faces.)
    expect(heart.mesh.colors!.toSet(), {0xFFFFFFFF});
  });

  test('parts a game can knock off: every loose piece is in one', () {
    final parts = (model.facts['parts'] as List).cast<Map>();
    expect(
      [for (final p in parts) p['id']],
      ['head', 'chest', 'back', 'arm_L', 'arm_R', 'leg_L', 'leg_R'],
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
      (parts.firstWhere((p) => p['id'] == 'arm_L')['pieces'] as List).length,
      (parts.firstWhere((p) => p['id'] == 'arm_R')['pieces'] as List).length,
    );
  });

  test('swappable parts: every option builds, fits every move and '
      'exports', () async {
    final t = junkApeType;
    expect([for (final s in t.slots) s.id], junkApeSlotStarts.keys.toSet());
    for (final s in t.slots) {
      expect(s.start, junkApeSlotStarts[s.id], reason: s.id);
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
              greaterThan(-0.03),
              reason: '${d.name}: ${c.id} at ${c.times[i]} s: ${p.name}',
            );
          }
        }
      }
      // Its second phase sheds only pieces it has; death drops them all.
      final shed = (m.facts['phase2Pieces'] as List).cast<String>();
      expect(loose.toSet().containsAll(shed), isTrue, reason: d.name);
      expect(shed, isNotEmpty, reason: d.name);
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
    expect(extras['type'], 'junkApe');
    expect(extras['rig'], 'junkApe');
    expect((extras['game'] as Map)['height'], closeTo(model.bounds.$2.y, 1e-3));
    expect((extras['game'] as Map)['boss'], isTrue);
    expect(
      (extras['game'] as Map)['phase2Pieces'],
      model.facts['phase2Pieces'],
    );
    expect((extras['game'] as Map)['parts'], model.facts['parts']);
    expect((extras['game'] as Map)['weakPoint'], 'weak_point');
    expect(extras['attachPoints'], [for (final a in model.attach) a.name]);
    expect(
      MonsterDesign.fromJson(monsterGlbDesign(glb)),
      MonsterKit.repair(t.start),
    );
    final g = await loadGltfModel(glb, name: 'ape');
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
    final a = clipWorld(model, model.clip('idleBuffed')!, 0)['body']!;
    final b = clipWorld(model, model.clip('idleWeak')!, 0)['body']!;
    expect((a.getTranslation() - b.getTranslation()).length, greaterThan(0.1));
  });
}
