// How deep two of the junkyard ape's pieces cut into each other in a
// pose, by their own triangles: shared by junk_ape_test.dart and
// tool/junk_ape_clip_test.dart.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:monster_kit/monster_kit.dart';

/// Where every joint of [m] stands at key [i] of [c] (null: at rest).
Map<String, Matrix4> apeWorld(MonsterModel m, MonsterClip? c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c?.rotations[j.name];
    final q = r == null
        ? Quaternion.identity()
        : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
    final up = j.parent;
    final moved = c?.places[j.name];
    final pos = up == null
        ? (c == null
              ? j.bind
              : Vector3(
                  c.rootPlace[i * 3],
                  c.rootPlace[i * 3 + 1],
                  c.rootPlace[i * 3 + 2],
                ))
        : moved != null
        ? Vector3(moved[i * 3], moved[i * 3 + 1], moved[i * 3 + 2])
        : j.bind - bind[up]!;
    final local = Matrix4.compose(pos, q, Vector3.all(1));
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

double _poke(Vector3 a, Vector3 b, Vector3 t0, Vector3 t1, Vector3 t2) {
  final n = (t1 - t0).cross(t2 - t0);
  final len = n.length;
  if (len < 1e-9) return 0;
  n.scale(1 / len);
  final da = (a - t0).dot(n), db = (b - t0).dot(n);
  if (da * db >= 0) return 0;
  final hit = a + (b - a) * (da / (da - db));
  for (final (p, q) in [(t0, t1), (t1, t2), (t2, t0)]) {
    if ((q - p).cross(hit - p).dot(n) < 0) return 0;
  }
  return math.min(da.abs(), db.abs());
}

/// A piece's triangles where they stand, and the box round them.
typedef ApePosed = ({List<Vector3> p, Vector3 lo, Vector3 hi});

/// [pieces] as they stand with their joints at [world].
List<ApePosed> apePosed(
  List<MonsterPiece> pieces,
  Map<String, Matrix4> world,
) => [
  for (final p in pieces)
    () {
      final w = world[p.joint]!;
      final pos = p.mesh.positions;
      final pts = <Vector3>[];
      final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
      for (final i in p.mesh.indices) {
        final v = w.transformed3(
          Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]),
        );
        pts.add(v);
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
      return (p: pts, lo: lo, hi: hi);
    }(),
];

/// How deep an edge of [a] or [b] goes through a face of the other.
double apeClash(ApePosed a, ApePosed b) {
  if (a.lo.x > b.hi.x ||
      b.lo.x > a.hi.x ||
      a.lo.y > b.hi.y ||
      b.lo.y > a.hi.y ||
      a.lo.z > b.hi.z ||
      b.lo.z > a.hi.z) {
    return 0;
  }
  var worst = 0.0;
  for (final (e, t) in [(a.p, b.p), (b.p, a.p)]) {
    for (var x = 0; x < e.length; x += 3) {
      for (var y = 0; y < t.length; y += 3) {
        for (var k = 0; k < 3; k++) {
          worst = math.max(
            worst,
            _poke(e[x + k], e[x + (k + 1) % 3], t[y], t[y + 1], t[y + 2]),
          );
        }
      }
    }
  }
  return worst;
}
