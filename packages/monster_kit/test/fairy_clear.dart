/// Measures whether things worn on a fairy, and her hands, stay outside
/// her skirt in every move.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:monster_kit/monster_kit.dart';

/// A fairy's corners as her moves bend them.
class FairyClear {
  FairyClear(this.m, {this.step = 3}) {
    final skirt = piece('skirt');
    if (skirt == null) return;
    // (Each square of a skirt is four triangles: two seen from outside,
    // then the same two from inside.)
    final ix = skirt.mesh.indices;
    _faces = [
      for (var t = 0; t < ix.length; t += 12)
        for (var q = 0; q < 6; q += 3)
          [ix[t + q], ix[t + q + 1], ix[t + q + 2]],
    ];
  }
  final MonsterModel m;

  /// Every how many keys of a move.
  final int step;
  List<List<int>> _faces = const [];

  MonsterPiece? piece(String name) {
    for (final p in m.pieces) {
      if (p.name == name) return p;
    }
    return null;
  }

  Map<String, Matrix4> _world(MonsterClip c, int key) {
    final out = <String, Matrix4>{};
    for (final j in m.joints) {
      final r = c.rotations[j.name];
      final q = r == null
          ? Quaternion.identity()
          : Quaternion(
              r[key * 4],
              r[key * 4 + 1],
              r[key * 4 + 2],
              r[key * 4 + 3],
            );
      final up = j.parent;
      final at = up == null
          ? Vector3(
              c.rootPlace[key * 3],
              c.rootPlace[key * 3 + 1],
              c.rootPlace[key * 3 + 2],
            )
          : j.bind - m.joint(up).bind;
      final l = Matrix4.compose(at, q, Vector3.all(1));
      out[j.name] = up == null ? l : out[up]! * l;
    }
    return out;
  }

  Vector3 _bent(MonsterPiece p, int i, Map<String, Matrix4> world) {
    final skin = p.skin!, pos = p.mesh.positions;
    final v =
        Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]) +
        m.joint(p.joint).bind;
    final out = Vector3.zero();
    for (var q = 0; q < 4; q++) {
      final w = skin.weight[i * 4 + q];
      if (w == 0) continue;
      final j = skin.joints[skin.index[i * 4 + q]];
      out.add(world[j]!.transformed3(v - m.joint(j).bind) * w);
    }
    return out;
  }

  /// How deep inside her skirt the corners [of] piece [p] go at their
  /// worst, in shares of her height, in each of [moves] (none: all): the
  /// move, and how deep (0: never inside). [solid]: inside that closed
  /// piece, not the skirt (which has faces inside too: leave it out); [between]: along the edges between those corners too.
  Map<String, double> inside(
    MonsterPiece p,
    List<int> of, {
    Set<String>? moves,
    MonsterPiece? solid,
    bool between = false,
  }) {
    final tall = m.facts['bodyHeight']! as double;
    final skirt = solid ?? piece('skirt')!;
    final ix = solid?.mesh.indices;
    final faces = ix == null
        ? _faces
        : [
            for (var t = 0; t < ix.length; t += 3)
              [ix[t], ix[t + 1], ix[t + 2]],
          ];
    final out = <String, double>{};
    for (final c in m.clips) {
      if (moves != null && !moves.contains(c.id)) continue;
      var worst = 0.0;
      for (var key = 0; key < c.times.length; key += step) {
        final world = _world(c, key);
        final s = [
          for (var i = 0; i < skirt.mesh.vertexCount; i++)
            _bent(skirt, i, world),
        ];
        final at = {for (final i in of) i: _bent(p, i, world)};
        for (final v in at.values) {
          worst = math.max(worst, _deep(v, s, faces));
        }
        if (!between) continue;
        final ix = p.mesh.indices;
        for (var t = 0; t < ix.length; t++) {
          // (Along each edge.)
          final a = at[ix[t]], b = at[ix[t - t % 3 + (t + 1) % 3]];
          if (a == null || b == null) continue;
          for (final q in const [0.25, 0.5, 0.75]) {
            worst = math.max(worst, _deep(a + (b - a) * q, s, faces));
          }
        }
      }
      out[c.id] = worst / tall;
    }
    return out;
  }

  /// How far [v] is behind the nearest place of the skirt [s] (0: in
  /// front of it, or nearest its edge: past its top or foot).
  double _deep(Vector3 v, List<Vector3> s, List<List<int>> faces) {
    var near = double.infinity, side = 0.0;
    var rim = false;
    for (final f in faces) {
      final a = s[f[0]], b = s[f[1]], c = s[f[2]];
      final (p, on) = _nearest(v, a, b, c);
      final d = (v - p).length;
      if (d >= near - 1e-9 && !(d < near + 1e-9 && on)) continue;
      near = math.min(near, d);
      final n = (b - a).cross(c - a).normalized();
      side = (v - p).dot(n);
      // (Nearest an edge with the way to it not square on: outside.)
      rim = !on && side.abs() < d * 0.6;
    }
    return side < 0 && !rim ? near : 0;
  }

  static (Vector3, bool) _nearest(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
    final ab = b - a, ac = c - a, ap = p - a;
    final d1 = ab.dot(ap), d2 = ac.dot(ap);
    if (d1 <= 0 && d2 <= 0) return (a, false);
    final bp = p - b;
    final d3 = ab.dot(bp), d4 = ac.dot(bp);
    if (d3 >= 0 && d4 <= d3) return (b, false);
    final vc = d1 * d4 - d3 * d2;
    if (vc <= 0 && d1 >= 0 && d3 <= 0) {
      return (a + ab * (d1 / (d1 - d3)), false);
    }
    final cp = p - c;
    final d5 = ab.dot(cp), d6 = ac.dot(cp);
    if (d6 >= 0 && d5 <= d6) return (c, false);
    final vb = d5 * d2 - d1 * d6;
    if (vb <= 0 && d2 >= 0 && d6 <= 0) {
      return (a + ac * (d2 / (d2 - d6)), false);
    }
    final va = d3 * d6 - d5 * d4;
    if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
      return (b + (c - b) * ((d4 - d3) / (d4 - d3 + d5 - d6)), false);
    }
    final k = 1 / (va + vb + vc);
    return (a + ab * (vb * k) + ac * (vc * k), true);
  }

  /// The corners of [p] that go with any of [joints] (more than half).
  List<int> onJoints(MonsterPiece p, Set<String> joints) => [
    for (var i = 0; i < p.mesh.vertexCount; i++)
      if ([
            for (var q = 0; q < 4; q++)
              if (joints.contains(p.skin!.joints[p.skin!.index[i * 4 + q]]))
                p.skin!.weight[i * 4 + q],
          ].fold(0.0, (a, b) => a + b) >
          0.5)
        i,
  ];
}
