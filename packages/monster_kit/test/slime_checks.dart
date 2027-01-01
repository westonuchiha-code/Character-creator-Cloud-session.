// What the slime tests share, and the long ones cut in parts: each part is
// a file of its own, so they run side by side.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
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
    // (What a clip makes smaller, a light or a thing swallowed, is.)
    final size = c.scales[j.name];
    final local = Matrix4.compose(
      pos,
      q,
      size == null
          ? Vector3.all(1)
          : Vector3(size[i * 3], size[i * 3 + 1], size[i * 3 + 2]),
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
  List<MonsterPiece>? only,
}) sync* {
  for (final p in only ?? m.pieces) {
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

/// Those not made out of stones: what is held to here is jelly's. (The rest:
/// stone_slime_sweep.dart, the same checks but for what stone cannot be.)
bool _jelly(MonsterDesign d) => d.parts['elementSkin'] != 'rockMade';
List<MonsterDesign> jelly(Iterable<MonsterDesign> of) => [...of.where(_jelly)];
List<MonsterDesign> everyBase() => jelly(allBase());
List<MonsterDesign> allBase() {
  final t = slimeType;
  final out = <MonsterDesign>[];
  var k = 0;
  const base = {'shape', 'eyes', 'mouth'};
  final others = [
    for (final s in t.slots)
      if (!base.contains(s.id)) s,
  ];
  for (final h in t.slot('shape')!.options) {
    for (final e in t.slot('eyes')!.options) {
      for (final n in t.slot('mouth')!.options) {
        out.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: '${h.id}/${e.id}/${n.id}',
              parts: {
                'shape': h.id,
                'eyes': e.id,
                'mouth': n.id,
                for (final s in others)
                  s.id: s.options[(k * 7 + s.id.length) % s.options.length].id,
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
      for (final shape in t.slot('shape')!.options) {
        for (final lo in const [true, false]) {
          out.add(
            MonsterKit.repair(
              t.start.copyWith(
                name: '${s.id}=${o.id} ${shape.id} ${lo ? 'min' : 'max'}',
                parts: {...t.start.parts, 'shape': shape.id, s.id: o.id},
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

/// Part [part] (from 1) of [of] of [all]: together, every one of them.
List<T> share<T>(List<T> all, int part, int of) => [
  for (var i = part - 1; i < all.length; i += of) all[i],
];

const slimeAttacks = ['bodySlam', 'lash', 'splash', 'swellUp', 'callBlobs'];

void slimeBases(int part, int of) {
  test('every base builds, stands on the ground and fits its budget, '
      'part $part of $of', () {
    final designs = share(everyBase(), part, of);
    var most = 0;
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      most = math.max(most, m.triangles);
      expect(m.triangles, lessThan(3200), reason: d.name);
      final (lo, hi) = m.bounds;
      final s = SlimeSpec(d);
      // (Standing: its foot on the ground, none through it.)
      expect(lo.y, greaterThanOrEqualTo(-1e-6), reason: d.name);
      expect(lo.y, lessThan(0.01 * s.u), reason: d.name);
      for (var a = 0; a < 3; a++) {
        expect(lo[a].isFinite && hi[a].isFinite, isTrue, reason: d.name);
      }
      expect(m.facts['rig'], 'slime');
      // What floats inside is inside.
      for (final p in m.pieces.where((p) => p.joint == 'inside')) {
        final at = m.joint('inside').bind;
        final pos = p.mesh.positions;
        for (var i = 0; i + 2 < pos.length; i += 3) {
          final v = Vector3(pos[i], pos[i + 1], pos[i + 2]) + at;
          expect(s.contains(v, 0.02), isTrue, reason: '${d.name} $v');
        }
      }
    }
    // ignore: avoid_print
    print('${designs.length} slimes, at most $most triangles');
  });
}

void slimeMovesCheck(int part, int of) {
  final t = slimeType;
  test('every move: on the ground (or hopping above it), loops close, '
      'part $part of $of', () {
    final designs = everyBase();
    final some = share(
      [
        for (var i = 0; i < designs.length; i += 9) designs[i],
        ...jelly(t.presets),
      ],
      part,
      of,
    );
    var worst = 0.0;
    for (final d in some) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SlimeSpec(d);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in slimeMoves) mv.id],
      );
      for (final c in m.clips) {
        final mv = slimeMove(c.id)!;
        for (var i = 0; i < c.times.length; i += 3) {
          final at = c.times[i];
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          final why = '${d.name} ${c.id} at ${at.toStringAsFixed(2)}';
          final share = c.loop && i == c.times.length - 1
              ? 0.0
              : at / c.duration;
          final lift = mv.lift?.call(s, share) ?? 0;
          expect(low, closeTo(0.002 * s.u + lift, 0.01 * s.u), reason: why);
          // (Its foot on the ground: nothing else holds it up.)
          worst = math.max(worst, c.rootPlace[i * 3 + 1] - low);
          expect(
            c.rootPlace[i * 3 + 1] - low,
            lessThan(0.02 * s.u),
            reason: '$why: foot lifted',
          );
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
      for (final id in const ['walk', 'run', 'creep']) {
        expect(m.clip(id)!.rootSpeed, greaterThan(0));
      }
      expect(m.clip('dodge')!.rootOffset, isNotNull);
    }
    // ignore: avoid_print
    print('foot at most ${worst.toStringAsFixed(4)} m off the ground');
  });
}

void slimeBattle(int part, int of) {
  test(
    'the battle moves on every base, part $part of $of: from the battle idle '
    'and back to it, over the ground, standing where it stood but for the leap',
    () {
      for (final d in share(everyBase(), part, of)) {
        final m = buildMonsterModel(d, FacetLook.ps1);
        final s = SlimeSpec(d);
        final idle = m.clip('battleIdle')!;
        final stood = clipWorld(m, idle, 0);
        for (final id in slimeAttacks) {
          final c = m.clip(id)!, mv = slimeMove(id)!;
          final n = c.times.length - 1;
          for (final k in [0, n]) {
            final world = clipWorld(m, c, k);
            for (final j in m.joints) {
              for (var q = 0; q < 16; q++) {
                expect(
                  world[j.name]!.storage[q],
                  closeTo(stood[j.name]!.storage[q], 1e-3 * math.max(1, s.u)),
                  reason: '${d.name} $id key $k ${j.name}',
                );
              }
            }
          }
          for (var i = 0; i <= n; i++) {
            final share = c.times[i] / c.duration;
            final why = '${d.name} $id at ${share.toStringAsFixed(3)}';
            final world = clipWorld(m, c, i);
            var low = double.infinity;
            for (final v in vertices(m, world)) {
              low = math.min(low, v.y);
            }
            final lift = mv.lift?.call(s, share) ?? 0;
            expect(low, greaterThan(-1e-3 * s.u), reason: why);
            expect(low, closeTo(0.002 * s.u + lift, 0.01 * s.u), reason: why);
            expect(
              c.rootPlace[i * 3 + 1] - low,
              lessThan(0.02 * s.u),
              reason: '$why: foot lifted',
            );
            expect(c.rootPlace[i * 3], closeTo(0, 1e-6), reason: why);
            // (It only gets along while it is in the air.)
            if (id != 'bodySlam') {
              expect(c.rootPlace[i * 3 + 2], closeTo(0, 1e-6), reason: why);
            } else if (i > 0 && lift == 0) {
              final before = c.times[i - 1] / c.duration;
              if ((mv.lift!(s, before)) == 0) {
                expect(
                  c.rootPlace[i * 3 + 2],
                  closeTo(c.rootPlace[i * 3 - 1], 0.005 * s.u),
                  reason: '$why slid',
                );
              }
            }
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
