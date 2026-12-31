// The junkyard bird (package:monster_kit): its registry; it builds with
// every piece on a joint of its own; every move keeps every corner on or
// above the ground, loops close, its feet stay where they stand; its
// wings really shut and spread; no part cuts into another in any move; its death lets every piece go, its tyres
// roll, and all of it comes to lie still on the ground; every option
// builds; and all of it is in the exported .glb, which engine3d opens
// and plays.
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

/// Whether the line from [p] to [q] goes through the triangle [t].
bool _through(Vector3 p, Vector3 q, List<Vector3> t) {
  final d = q - p, e1 = t[1] - t[0], e2 = t[2] - t[0];
  final h = d.cross(e2), det = e1.dot(h);
  if (det.abs() < 1e-9) return false;
  final s = p - t[0], u = s.dot(h) / det;
  if (u < 0 || u > 1) return false;
  final k = s.cross(e1), v = d.dot(k) / det;
  if (v < 0 || u + v > 1) return false;
  final at = e2.dot(k) / det;
  return at >= 0 && at <= 1;
}

/// What a piece is bolted to: pieces of one group never move against
/// each other.
String _bolted(String name) {
  for (final (group, names) in [
    ('body', 'frame|radiator|back|belly|rump|flank'),
    ('jaw', 'beak_low|tongue|jaw_hinge'),
    ('head', r'skull|crown|beak$|beak_top|eye|brow|crest'),
    ('foot', 'hub|toe|claw'),
    ('thigh', 'hip|thigh'),
    ('shin', 'heel|spring'),
    ('arm', 'shoulder|arm_'),
    ('fore', 'fore_'),
    ('neck', r'ruff|neck_rod$|neck_tyre_0'),
    ('neck2', 'neck_rod2|neck_tyre'),
  ]) {
    if (RegExp('^($names)').hasMatch(name)) {
      return {'foot', 'thigh', 'shin', 'arm', 'fore'}.contains(group)
          ? '$group${name[name.length - 1]}'
          : group;
    }
  }
  return name.replaceFirst('tip', 'quill').replaceFirst('_glass', '');
}

/// The bones, sockets and hinges: they run into each other where they
/// join (and a tyre is threaded on the neck's rod).
final _bone = RegExp(
  r'^(frame|collar|hip|thigh_[LR]|spring|heel|hub|toe|claw|neck_rod|skull|'
  r'arm_[LR]|fore_[LR]|wrist|shoulder|jaw_hinge)',
);
bool _joined(String a, String b) =>
    (_bone.hasMatch(a) && _bone.hasMatch(b)) ||
    (a.startsWith('neck_rod') && b.startsWith('neck_tyre')) ||
    // (Its tongue's root and its jaw's pins, in its throat.)
    ({'skull', 'beak'}.contains(a) && {'tongue', 'jaw_hinge'}.contains(b));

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
  final t = junkBirdType;
  final model = buildMonsterModel(MonsterKit.repair(t.start));

  test('registry: its designs and colourways are valid and complete', () {
    expect(MonsterKit.of('junkBird'), same(t));
    expect(t.presets.length, 3);
    expect([for (final s in t.slots) s.id], junkBirdSlotStarts.keys.toSet());
    for (final s in t.slots) {
      expect(s.start, junkBirdSlotStarts[s.id], reason: s.id);
    }
    for (final d in [t.start, ...t.presets]) {
      expect(MonsterKit.validate(d), isEmpty, reason: d.name);
    }
    for (final c in t.colorways) {
      expect(c.colors.keys.toSet(), {for (final ch in t.channels) ch.id});
    }
  });

  test('builds: boss-sized, every piece on its own joint', () {
    expect(model.facts['rig'], 'junkBird');
    expect(model.facts['height'], inInclusiveRange(6.0, 10.0));
    expect(model.triangles, lessThan(10000));
    final loose = (model.facts['loosePieces'] as List).cast<String>();
    expect(loose.length, loose.toSet().length);
    expect({for (final p in model.pieces) p.joint}, loose.toSet());
    expect((model.facts['rollingPieces'] as List).length, greaterThan(12));
  });

  test('moves: the ones it needs, cued for a game', () {
    final ids = [for (final c in model.clips) c.id];
    expect(ids, [for (final m in junkBirdMoves) m.id]);
    expect(
      ids,
      containsAll([
        'idle', 'battleIdle', 'walk', 'fly', 'castMagic', 'attack', //
        'attackClaw', 'hit', 'ko', //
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

  test(
    'loops close; idling and as it hops, its feet stay where they stand',
    () {
      for (final c in model.clips.where((c) => c.loop)) {
        final n = c.times.length - 1;
        final a = clipWorld(model, c, 0), b = clipWorld(model, c, n);
        for (final j in model.joints) {
          for (final v in [
            Vector3.zero(),
            Vector3(1, 0, 0),
            Vector3(0, 0, 1),
          ]) {
            expect(
              (a[j.name]!.transformed3(v) - b[j.name]!.transformed3(v)).length,
              lessThan(1e-3),
              reason: '${c.id}: ${j.name}',
            );
          }
        }
      }
      for (final id in ['idle', 'battleIdle', 'castMagic', 'hit', 'attack']) {
        final c = model.clip(id)!;
        for (var i = 0; i < c.times.length; i++) {
          final world = clipWorld(model, c, i);
          for (final j in ['foot_L', 'foot_R']) {
            expect(
              (world[j]!.getTranslation() - model.joint(j).bind).length,
              lessThan(0.02),
              reason: '$id: $j at ${c.times[i]} s',
            );
          }
        }
      }
      // A foot on the ground goes back as fast as a game moves it on.
      final hop = model.clip('walk')!;
      var down = 0;
      for (var i = 0; i + 1 < hop.times.length; i++) {
        final a = clipWorld(model, hop, i), b = clipWorld(model, hop, i + 1);
        for (final j in ['foot_L', 'foot_R']) {
          final p = a[j]!.getTranslation(), q = b[j]!.getTranslation();
          if (p.y > birdAnkle + 0.01 || q.y > birdAnkle + 0.01) continue;
          down++;
          final slid =
              q.z - p.z + hop.rootSpeed! * (hop.times[i + 1] - hop.times[i]);
          expect(slid.abs(), lessThan(0.01), reason: '$j at ${hop.times[i]} s');
        }
      }
      expect(down, greaterThan(15));
    },
  );

  test('its feathers slide over each other, never through', () {
    // Each big feather is a flat layer of its own hand or arm: along
    // the way they all face, no two are ever in the same place.
    final rest = junkBirdMove('battleIdle')!.frame(0);
    for (final c in model.clips) {
      if (c.id == 'ko') continue;
      for (var i = 0; i < c.times.length; i += 3) {
        final world = clipWorld(model, c, i);
        for (final set in [
          for (final s in ['L', 'R']) ...[
            ['feather_0$s', 'feather_1$s'],
            ['feather_2$s', 'feather_3$s', 'feather_4$s'],
            [for (var k = 0; k < birdHandFeathers; k++) 'quill_$k$s'],
          ],
        ]) {
          Vector3? facing;
          final spans = <(double, double)>[];
          for (final n in set) {
            final p = model.pieces.firstWhere((p) => p.name == n);
            final m = world[p.joint]!;
            final joint = model.joint(p.joint).parent!;
            facing ??=
                (m.transformed3(quatTurn(rest.turn[joint]!, Vector3(0, 1, 0))) -
                      m.getTranslation())
                  ..normalize();
            var lo = double.infinity, hi = -double.infinity;
            final pos = p.mesh.positions;
            for (var v = 0; v + 2 < pos.length; v += 3) {
              final d = m
                  .transformed3(Vector3(pos[v], pos[v + 1], pos[v + 2]))
                  .dot(facing);
              lo = math.min(lo, d);
              hi = math.max(hi, d);
            }
            spans.add((lo, hi));
          }
          spans.sort((a, b) => a.$1.compareTo(b.$1));
          for (var k = 0; k + 1 < spans.length; k++) {
            expect(
              spans[k + 1].$1,
              greaterThan(spans[k].$2),
              reason: '${c.id} at ${c.times[i]} s: $set',
            );
          }
        }
      }
    }
  });

  test('no part cuts into another, in any move', () {
    final ps = [
      for (final p in model.pieces)
        if (!p.name.endsWith('_lit')) p,
    ];
    final clash = <String, Set<String>>{};
    for (final c in model.clips) {
      if (c.id == 'ko') continue;
      final step = math.max(1, (c.times.length / 14).round());
      for (var i = 0; i < c.times.length; i += step) {
        final world = clipWorld(model, c, i);
        final pts = <List<Vector3>>[], lo = <Vector3>[], hi = <Vector3>[];
        for (final p in ps) {
          final pos = p.mesh.positions;
          final at = [
            for (var k = 0; k + 2 < pos.length; k += 3)
              world[p.joint]!.transformed3(
                Vector3(pos[k], pos[k + 1], pos[k + 2]),
              ),
          ];
          final a = at.first.clone(), b = at.first.clone();
          for (final v in at) {
            Vector3.min(a, v, a);
            Vector3.max(b, v, b);
          }
          pts.add(at);
          lo.add(a);
          hi.add(b);
        }
        for (var a = 0; a < ps.length; a++) {
          for (var b = a + 1; b < ps.length; b++) {
            final l = Vector3.zero(), h = Vector3.zero();
            Vector3.max(lo[a], lo[b], l);
            Vector3.min(hi[a], hi[b], h);
            if (l.x > h.x || l.y > h.y || l.z > h.z) continue;
            final na = ps[a].name, nb = ps[b].name;
            if (_bolted(na) == _bolted(nb)) continue;
            if (_joined(na, nb) || _joined(nb, na)) continue;
            // (Only the triangles where their boxes meet.)
            List<List<Vector3>> near(int n) {
              final idx = ps[n].mesh.indices;
              final out = <List<Vector3>>[];
              for (var k = 0; k + 2 < idx.length; k += 3) {
                final t = [for (var e = 0; e < 3; e++) pts[n][idx[k + e]]];
                if ([0, 1, 2].any(
                  (x) =>
                      t.every((v) => v[x] < l[x]) ||
                      t.every((v) => v[x] > h[x]),
                )) {
                  continue;
                }
                out.add(t);
              }
              return out;
            }

            final ta = near(a), tb = near(b);
            if (ta.any(
              (s) => tb.any(
                (t) => [0, 1, 2].any(
                  (e) =>
                      _through(s[e], s[(e + 1) % 3], t) ||
                      _through(t[e], t[(e + 1) % 3], s),
                ),
              ),
            )) {
              (clash['$na x $nb'] ??= {}).add(c.id);
            }
          }
        }
      }
    }
    expect(clash, isEmpty);
  });

  test('staggered, it is down: its head on the ground or nearly', () {
    final c = model.clip('staggered')!;
    for (var i = 0; i < c.times.length; i += 6) {
      final world = clipWorld(model, c, i);
      final y = [
        for (final p in model.pieces)
          if (const {'beak', 'beak_low'}.contains(p.name))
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

  test('its wings shut to its sides and spread wide', () {
    double wide(String id) {
      final world = clipWorld(model, model.clip(id)!, 0);
      var w = 0.0;
      for (final p in model.pieces) {
        final pos = p.mesh.positions;
        for (var i = 0; i + 2 < pos.length; i += 3) {
          w = math.max(
            w,
            world[p.joint]!
                .transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2]))
                .x,
          );
        }
      }
      return w;
    }

    expect(wide('idle'), lessThan(3.8));
    // Shut, no feather is in the body or the thighs.
    final shut = clipWorld(model, model.clip('idle')!, 0);
    for (final p in model.pieces) {
      if (!RegExp('^(feather|quill|tip)').hasMatch(p.name)) continue;
      final pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final v = shut[p.joint]!.transformed3(
          Vector3(pos[i], pos[i + 1], pos[i + 2]),
        );
        expect(v.x.abs(), greaterThan(1.3), reason: p.name);
      }
    }
    expect(wide('battleIdle'), greaterThan(7.5));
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
        final m = buildJunkBirdModel(d, model.look, false);
        seen.add(
          '${m.triangles} ${Object.hashAll(m.page)} '
          '${Object.hashAll([for (final p in m.pieces) ...p.mesh.positions])}',
        );
      }
      expect(seen.length, slot.options.length, reason: slot.id);
    }
    final pages = {
      for (final d in t.presets)
        Object.hashAll(buildJunkBirdModel(d, model.look, false).page),
    };
    expect(pages.length, 3);
  });

  test('.glb: all of it exports, and engine3d plays it back', () async {
    final glb = exportMonsterGlb(model);
    final extras = glbJson(glb)!['extras'] as Map;
    expect(extras['type'], 'junkBird');
    expect(extras['rig'], 'junkBird');
    final game = extras['game'] as Map;
    expect(game['boss'], isTrue);
    expect(game['loosePieces'], model.facts['loosePieces']);
    expect(game['rollingPieces'], model.facts['rollingPieces']);
    expect(extras['attachPoints'], [for (final a in model.attach) a.name]);
    expect(
      MonsterDesign.fromJson(monsterGlbDesign(glb)),
      MonsterKit.repair(t.start),
    );
    final g = await loadGltfModel(glb, name: 'bird');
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
