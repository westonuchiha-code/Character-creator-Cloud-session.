// The junkyard snake's guard, stagger and victory moves cut no part
// deeper into another than its first moves do. (It is built of
// overlapping scales, threaded tyres and hinged plates, so some of its
// parts always run into the next: for each pair of parts, the deepest an
// edge of one goes through a face of the other in the first moves is the
// limit, and a pair clear there must stay clear, to 3 cm.) Its death is
// left out: how that lies is checked in junk_snake_test.dart.
//
//   flutter test test/junk_snake_clash_test.dart [--dart-define=TOP=40]
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _top = int.fromEnvironment('TOP', defaultValue: 12);

/// The moves held to what the others do.
const _checked = {'guard', 'stagger', 'staggered', 'staggerUp', 'victory'};

/// How far apart the moments looked at are (keys, 30 a second).
const _step = 5;

Map<String, Matrix4> _world(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c.rotations[j.name], up = j.parent, moved = c.places[j.name];
    final q = r == null
        ? Quaternion.identity()
        : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
    final p = up == null ? c.rootPlace : moved;
    final pos = p != null
        ? Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])
        : j.bind - bind[up]!;
    final local = Matrix4.compose(pos, q, Vector3.all(1));
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

/// How deep the edge from [a] to [b] goes through triangle [t].
double _poke(Vector3 a, Vector3 b, List<Vector3> t) {
  final n = (t[1] - t[0]).cross(t[2] - t[0]);
  final len = n.length;
  if (len < 1e-9) return 0;
  n.scale(1 / len);
  final da = (a - t[0]).dot(n), db = (b - t[0]).dot(n);
  if (da * db >= 0) return 0;
  final hit = a + (b - a) * (da / (da - db));
  for (var k = 0; k < 3; k++) {
    final p = t[k], q = t[(k + 1) % 3];
    if ((q - p).cross(hit - p).dot(n) < 0) return 0;
  }
  return math.min(da.abs(), db.abs());
}

typedef _Posed = ({List<List<Vector3>> tris, Vector3 lo, Vector3 hi});

_Posed _pose(MonsterPiece p, Matrix4 w) {
  final pos = p.mesh.positions, idx = p.mesh.indices;
  final at = [
    for (var i = 0; i + 2 < pos.length; i += 3)
      w.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2])),
  ];
  final lo = at.first.clone(), hi = at.first.clone();
  for (final v in at) {
    Vector3.min(lo, v, lo);
    Vector3.max(hi, v, hi);
  }
  return (
    tris: [
      for (var i = 0; i + 2 < idx.length; i += 3)
        [at[idx[i]], at[idx[i + 1]], at[idx[i + 2]]],
    ],
    lo: lo,
    hi: hi,
  );
}

double _depth(_Posed a, _Posed b) {
  final lo = Vector3.zero(), hi = Vector3.zero();
  Vector3.max(a.lo, b.lo, lo);
  Vector3.min(a.hi, b.hi, hi);
  if (lo.x > hi.x || lo.y > hi.y || lo.z > hi.z) return 0;
  // (Only the triangles where their boxes meet.)
  bool out(List<Vector3> t) => [
    0,
    1,
    2,
  ].any((x) => t.every((v) => v[x] < lo[x]) || t.every((v) => v[x] > hi[x]));
  final s = [
    for (final t in a.tris)
      if (!out(t)) t,
  ];
  final u = [
    for (final t in b.tris)
      if (!out(t)) t,
  ];
  var worst = 0.0;
  for (final (x, y) in [(s, u), (u, s)]) {
    for (final e in x) {
      for (final t in y) {
        for (var k = 0; k < 3; k++) {
          worst = math.max(worst, _poke(e[k], e[(k + 1) % 3], t));
        }
      }
    }
  }
  return worst;
}

void main() {
  for (final d in junkSnakeType.presets) {
    test('${d.name}: its newer moves cut nothing deeper', () {
      final m = buildMonsterModel(MonsterKit.repair(d));
      final parent = {for (final j in m.joints) j.name: j.parent};
      final pieces = m.pieces;
      final before = <(int, int), double>{};
      final after = <(int, int), (double, String)>{};
      for (final c in m.clips) {
        if (c.id == 'ko') continue;
        for (var k = 0; k < c.times.length; k += _step) {
          final world = _world(m, c, k);
          final at = [for (final p in pieces) _pose(p, world[p.joint]!)];
          for (var i = 0; i < at.length; i++) {
            for (var j = i + 1; j < at.length; j++) {
              if (parent[pieces[i].joint] == parent[pieces[j].joint]) continue;
              final x = _depth(at[i], at[j]);
              if (x == 0) continue;
              if (!_checked.contains(c.id)) {
                before[(i, j)] = math.max(before[(i, j)] ?? 0, x);
              } else if (x > (after[(i, j)]?.$1 ?? 0)) {
                after[(i, j)] = (x, '${c.id} at ${c.times[k]} s');
              }
            }
          }
        }
      }
      final worse = [
        for (final e in after.entries)
          if (e.value.$1 > (before[e.key] ?? 0) + 0.03)
            (
              e.value.$1 - (before[e.key] ?? 0),
              '${pieces[e.key.$1].name} x ${pieces[e.key.$2].name}: '
                  '${(e.value.$1 * 100).round()} cm in ${e.value.$2}, was '
                  '${((before[e.key] ?? 0) * 100).round()} cm',
            ),
      ]..sort((a, b) => b.$1.compareTo(a.$1));
      expect([for (final w in worse.take(_top)) w.$2], isEmpty);
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
