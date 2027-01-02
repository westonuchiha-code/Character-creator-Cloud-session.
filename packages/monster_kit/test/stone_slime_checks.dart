// How the stones of a slime made out of them keep off each other, the ground
// and its eyes, in every move.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rock_body.dart' show eyeRoom, Stone;
import 'package:monster_kit/src/slime/build.dart' show stoneHeap;
import 'package:monster_kit/src/slime/stone.dart';

/// (SHAPE=block, MOVE=ko: only those; SHOW=true: how deep, move by move.)
const onlyShape = String.fromEnvironment('SHAPE');
const _move = String.fromEnvironment('MOVE');
const _show = bool.fromEnvironment('SHOW');

const shapes = [
  'block', 'squishy', 'cube', 'dome', 'mound', 'puddle', 'pyramid', 'jelly', //
  'tower', 'crest',
];

MonsterDesign stoneSlime(
  String shape,
  double? end, [
  Map<String, String>? more,
]) {
  final kind = MonsterKit.of('slime')!;
  final d = kind.presets.firstWhere((d) => d.name == 'Stone Cube');
  return d.copyWith(
    parts: {...d.parts, 'shape': shape, ...?more},
    sizes: {
      ...d.sizes,
      if (end != null)
        for (final z in kind.sliders) z.id: z.min + (z.max - z.min) * end,
    },
  );
}

/// Places all over a stone's edges and faces.
List<Vector3> _places(Stone s) => [
  for (final (f, _) in s.faces) ...[
    f.reduce((a, b) => a + b) / f.length.toDouble(),
    for (var k = 0; k < f.length; k++)
      for (var q = 0; q < 6; q++)
        f[k] + (f[(k + 1) % f.length] - f[k]) * (q / 6),
  ],
];

/// How far [p] is in [s] (nothing or less: it is not).
double _deep(Stone s, Vector3 p) {
  var least = double.infinity;
  for (final (_, c) in s.faces) {
    least = math.min(least, c.d - c.n.dot(p));
    if (least <= 0) return 0;
  }
  return least;
}

/// How far apart two stones are, near enough: the closest any place of one
/// comes to the other's faces.
double _apart(List<Vector3> a, Stone b) {
  var least = double.infinity;
  for (final p in a) {
    var out = double.negativeInfinity;
    for (final (_, c) in b.faces) {
      out = math.max(out, c.n.dot(p) - c.d);
      if (out >= least) break;
    }
    least = math.min(least, out);
  }
  return least;
}

/// The stones that no other carries, all the way down to the ground.
List<String> _afloat(
  List<(SlimeStone, List<(Stone, List<Vector3>)>)> all,
  List<Matrix4> at,
  double near,
) {
  final pts = [
    for (final (i, (c, own)) in all.indexed)
      [for (final p in own.first.$2) at[i].transformed3(p - c.at)],
  ];
  final held = <int>{
    for (final (i, p) in pts.indexed)
      if (p.any((p) => p.y < near)) i,
  };
  final todo = [...held];
  while (todo.isNotEmpty) {
    final i = todo.removeLast();
    final into = Matrix4.inverted(at[i]), ci = all[i].$1;
    for (var j = 0; j < all.length; j++) {
      if (held.contains(j)) continue;
      final back = Matrix4.inverted(at[j]), cj = all[j].$1;
      final d = math.min(
        _apart([
          for (final p in pts[j]) into.transformed3(p) + ci.at,
        ], ci.stone),
        _apart([
          for (final p in pts[i]) back.transformed3(p) + cj.at,
        ], cj.stone),
      );
      if (d > near) continue;
      held.add(j);
      todo.add(j);
    }
  }
  return [
    for (final (i, (c, _)) in all.indexed)
      if (!held.contains(i)) c.joint,
  ];
}

/// What is wrong with [d] (nothing: none of its stones goes through another,
/// into the ground or into an eye, in any move).
List<String> stonesIn(MonsterDesign d, String name) {
  final watch = Stopwatch()..start();
  final m = buildMonsterModel(d, FacetLook.ps1);
  if (_show) {
    // ignore: avoid_print
    print('$name: ${m.triangles} triangles, ${watch.elapsed}');
  }
  expect(m.triangles, lessThan(3200));
  final spec = SlimeSpec(d), h = math.min(spec.height, spec.radius * 2);
  final heap = stoneHeap(spec, SlimeRig(spec));
  final all = [
    for (final c in heap.chunks)
      (c, [for (final s in c.solid) (s, _places(s))]),
  ];
  // (A ball round each of them: those apart are not looked at further.)
  final balls = [
    for (final (c, own) in all)
      [
        for (final (s, _) in own)
          () {
            final pts = s.corners.toList();
            final m = pts.reduce((a, b) => a + b) / pts.length.toDouble();
            return (
              m - c.at,
              pts.fold(0.0, (r, p) => math.max(r, (p - m).length)),
            );
          }(),
      ],
  ];
  final bad = <String>[];
  // (The room each eye takes, and which stone carries it.)
  final eyes = [
    for (final (i, at, n, r, _) in heap.eyes)
      (i, eyeRoom(at, n, r, spare: 1), r, at),
  ];
  var worst = 0.0, blind = '';
  for (final c in m.clips) {
    if (_move.isNotEmpty && _move != c.id) continue;
    var deep = 0.0, low = 0.0;
    var what = '';
    final n = c.times.length - 1, steps = math.min(40, 2 * n);
    for (var f = 0; f <= steps; f++) {
      // (Between its keys as well.)
      final t = c.duration * f / steps;
      final at = [for (final (c0, _) in all) _stands(m, c, c0.joint, t)];
      // (Opened out, every stone still rests on another.)
      if (c.id == 'threat') {
        final off = _afloat(all, at, 0.03 * h);
        if (off.isNotEmpty) bad.add('threat $f: $off float');
      }
      for (var i = 0; i < all.length; i++) {
        for (final (_, pts) in all[i].$2) {
          for (final p in pts) {
            final w = at[i].transformed3(p - all[i].$1.at);
            low = math.min(low, w.y);
          }
        }
        for (var j = 0; j < all.length; j++) {
          if (i == j) continue;
          final back = Matrix4.inverted(at[j]) * at[i] as Matrix4;
          for (final (a, (_, pts)) in all[i].$2.indexed) {
            final (ma, ra) = balls[i][a];
            final mid = back.transformed3(ma);
            final near = [
              for (final (b, (s, _)) in all[j].$2.indexed)
                if ((balls[j][b].$1 - mid).length < ra + balls[j][b].$2) s,
            ];
            if (near.isEmpty) continue;
            for (final p in pts) {
              final q = back.transformed3(p - all[i].$1.at) + all[j].$1.at;
              for (final s in near) {
                final k = _deep(s, q) / h;
                if (k > deep) {
                  deep = k;
                  what = '${all[i].$1.joint} in ${all[j].$1.joint} $f';
                }
              }
            }
          }
        }
      }
    }
    worst = math.max(worst, deep);
    for (final (i, room, r, middle) in eyes) {
      if (blind.isNotEmpty) break;
      for (var f = 0; f <= steps && blind.isEmpty; f++) {
        final t = c.duration * f / steps;
        final at = [for (final (c0, _) in all) _stands(m, c, c0.joint, t)];
        for (var j = 0; j < all.length; j++) {
          final back = Matrix4.inverted(at[j]) * at[i] as Matrix4;
          for (final p in room) {
            final q = back.transformed3(p - all[i].$1.at) + all[j].$1.at;
            for (final s in all[j].$1.solid) {
              // (It is set in a flat of that one.)
              if (i == j && s.out(middle).abs() < 0.01 * r) continue;
              final k = _deep(s, q) / r;
              if (k > 0.05) {
                blind =
                    '${c.id} $f ${all[j].$1.joint} ${k.toStringAsFixed(2)} in the eye on ${all[i].$1.joint}';
              }
            }
          }
        }
      }
    }
    if (_show && deep > 0.01) {
      // ignore: avoid_print
      print(
        '$name ${c.id} ${deep.toStringAsFixed(4)} $what, low ${(low / h).toStringAsFixed(4)}',
      );
    }
    // (At the very worst: while it falls apart, between two keys.)
    if (deep > 0.025) bad.add('${c.id} ${deep.toStringAsFixed(3)} $what');
    if (low / h < -0.006) bad.add('${c.id} in the ground ${low / h}');
  }
  if (blind.isNotEmpty) bad.add(blind);
  return bad;
}

/// Where [joint] stands in the world, [t] seconds into [c].
Matrix4 _stands(MonsterModel m, MonsterClip c, String joint, double t) {
  final n = c.times.length - 1;
  final x = (t / c.duration * n).clamp(0.0, n.toDouble());
  final i = math.min(n - 1, x.floor()), k = x - i;
  Vector3 v(List<double> of) => Vector3(
    of[i * 3] + (of[i * 3 + 3] - of[i * 3]) * k,
    of[i * 3 + 1] + (of[i * 3 + 4] - of[i * 3 + 1]) * k,
    of[i * 3 + 2] + (of[i * 3 + 5] - of[i * 3 + 2]) * k,
  );
  Quaternion q(List<double> r) => Quaternion(
    r[i * 4] + (r[i * 4 + 4] - r[i * 4]) * k,
    r[i * 4 + 1] + (r[i * 4 + 5] - r[i * 4 + 1]) * k,
    r[i * 4 + 2] + (r[i * 4 + 6] - r[i * 4 + 2]) * k,
    r[i * 4 + 3] + (r[i * 4 + 7] - r[i * 4 + 3]) * k,
  )..normalize();
  final one = Vector3.all(1);
  return Matrix4.compose(v(c.rootPlace), q(c.rotations['body']!), one) *
          Matrix4.compose(v(c.places[joint]!), q(c.rotations[joint]!), one)
      as Matrix4;
}
