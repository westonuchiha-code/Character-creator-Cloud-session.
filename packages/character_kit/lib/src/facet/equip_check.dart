// The poke-through check of the garment pieces (equip plan, build step
// 3): posed, does a piece cover what is under it (the body's skin that
// shows, and the pieces of the layers under it), or does that come out
// through it?
//
// How: from each point of what is under, a line the way its own surface
// faces meets the outer piece (on the same bone or one next to it,
// facing much the same way, so an arm pressed against the side or a
// sleeve folded over the fore arm is not taken for it): anywhere in
// front of the point it covers it (a collar's or lining's inside behind
// the point does not count then); met only behind it, within a few
// centimetres, the point pokes through, by that much. Where the line meets nothing the piece does not
// reach over the point (an open front, past a hem): nothing to check.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import 'mesh.dart';

/// The joint [joint] hangs from (null: the hips).
int? jointParent(int joint) => switch (joint) {
  FJ.hips => null,
  FJ.upperArmL || 8 => FJ.chest,
  FJ.upperLegL || 14 => FJ.hips,
  _ => joint - 1,
};

/// Whether joints [a] and [b] are the same or next to each other.
bool jointsTouch(int a, int b) =>
    a == b || jointParent(a) == b || jointParent(b) == a;

/// The joint a corner [i] of a skinned mesh follows most.
int mainJoint(Uint16List joints, Float32List weights, int i) {
  var best = 0;
  for (var k = 1; k < 4; k++) {
    if (weights[i * 4 + k] > weights[i * 4 + best]) best = k;
  }
  final j = joints[i * 4 + best];
  return j < facetJoints.length ? j : FJ.hips;
}

/// A place, to half a millimetre, as one number (within 16 m of the
/// middle).
int _placeKey(double x, double y, double z) =>
    (((x * 2000).round() + 32768) << 32) |
    (((y * 2000).round() + 32768) << 16) |
    ((z * 2000).round() + 32768);

/// Which triangles of a mesh ([positions], [normals], 3 a corner, and
/// [indices]) are at an open edge of it (a hem, a cuff, a collar, an
/// open front): next to an edge on one face only, or where the surface
/// folds back on itself (a hem turned up inside), and the faces touching
/// those (a hem's band is a row or two), and any with a corner [within]
/// metres of such an edge.
Uint8List rimTriangles(
  Float32List positions,
  Float32List normals,
  Uint32List indices, {
  double within = 0,
}) {
  final n = indices.length ~/ 3;
  final rim = Uint8List(n);
  int at(int i) =>
      _placeKey(positions[i * 3], positions[i * 3 + 1], positions[i * 3 + 2]);
  String edge(int a, int b) => a < b ? '$a $b' : '$b $a';
  // (An edge on one face only, or where the surface folds back on
  // itself, as a hem turned up inside.)
  final first = <String, int>{};
  double dot(int a, int b) {
    var sum = 0.0;
    for (var k = 0; k < 3; k++) {
      var x = 0.0, y = 0.0;
      for (var c = 0; c < 3; c++) {
        x += normals[indices[a * 3 + c] * 3 + k];
        y += normals[indices[b * 3 + c] * 3 + k];
      }
      sum += x * y;
    }
    return sum;
  }

  final shared = <String>{};
  for (var t = 0; t < n; t++) {
    for (var c = 0; c < 3; c++) {
      final a = at(indices[t * 3 + c]), b = at(indices[t * 3 + (c + 1) % 3]);
      // (A triangle squeezed to a line has an edge of no length: no edge.)
      if (a == b) continue;
      final e = edge(a, b);
      final o = first[e];
      if (o == null) {
        first[e] = t;
      } else {
        shared.add(e);
        if (dot(o, t) < 0) rim[o] = rim[t] = 1;
      }
    }
  }
  for (final e in first.keys) {
    if (!shared.contains(e)) rim[first[e]!] = 1;
  }
  // (Those within reach of the edge.)
  if (within > 0) {
    int cell(double v) => (v / within).floor();
    final near = <int, List<int>>{}; // cell -> corners on an edge
    for (var t = 0; t < n; t++) {
      if (rim[t] == 0) continue;
      for (var c = 0; c < 3; c++) {
        final i = indices[t * 3 + c];
        (near[_placeKey(
                  cell(positions[i * 3]) * 0.0005,
                  cell(positions[i * 3 + 1]) * 0.0005,
                  cell(positions[i * 3 + 2]) * 0.0005,
                )] ??=
                [])
            .add(i);
      }
    }
    final add = <int>[];
    for (var t = 0; t < n; t++) {
      if (rim[t] == 1) continue;
      var close = false;
      for (var c = 0; c < 3 && !close; c++) {
        final i = indices[t * 3 + c];
        final x = positions[i * 3], y = positions[i * 3 + 1];
        final z = positions[i * 3 + 2];
        for (var dx = -1; dx <= 1 && !close; dx++) {
          for (var dy = -1; dy <= 1 && !close; dy++) {
            for (var dz = -1; dz <= 1 && !close; dz++) {
              final list =
                  near[_placeKey(
                    (cell(x) + dx) * 0.0005,
                    (cell(y) + dy) * 0.0005,
                    (cell(z) + dz) * 0.0005,
                  )];
              if (list == null) continue;
              for (final j in list) {
                final ex = positions[j * 3] - x, ey = positions[j * 3 + 1] - y;
                final ez = positions[j * 3 + 2] - z;
                if (ex * ex + ey * ey + ez * ez <= within * within) {
                  close = true;
                  break;
                }
              }
            }
          }
        }
      }
      if (close) add.add(t);
    }
    for (final t in add) {
      rim[t] = 1;
    }
    return rim;
  }
  // (And the faces touching those: a hem's band is a row or two.)
  final onRim = <int>{
    for (var t = 0; t < n; t++)
      if (rim[t] == 1)
        for (var c = 0; c < 3; c++) at(indices[t * 3 + c]),
  };
  for (var t = 0; t < n; t++) {
    for (var c = 0; c < 3; c++) {
      if (onRim.contains(at(indices[t * 3 + c]))) rim[t] = 1;
    }
  }
  return rim;
}

/// A posed piece, ready to be looked through: its triangles' corners,
/// boxes and body parts.
class PosedSurface {
  /// [positions] (posed, 3 a corner) of the triangles [indices] of a
  /// mesh skinned with [joints]/[weights] (4 a corner). Its open edges
  /// ([rim]) reach [rimWithin] metres in from them (0: a row or two).
  factory PosedSurface(
    Float32List positions,
    Float32List normals,
    Uint32List indices,
    Uint16List joints,
    Float32List weights, {
    double rimWithin = 0,
  }) {
    final n = indices.length ~/ 3;
    final p = Float32List(n * 9);
    final joint = Uint8List(n);
    final nrm = Float32List(n * 3);
    final box = Float32List(n * 6);
    for (var t = 0; t < n; t++) {
      var r = -1;
      for (var c = 0; c < 3; c++) {
        final i = indices[t * 3 + c];
        for (var k = 0; k < 3; k++) {
          p[t * 9 + c * 3 + k] = positions[i * 3 + k];
        }
        r = r < 0 ? mainJoint(joints, weights, i) : r;
        for (var k = 0; k < 3; k++) {
          nrm[t * 3 + k] += normals[i * 3 + k];
        }
      }
      joint[t] = r;
      for (var k = 0; k < 3; k++) {
        final a = p[t * 9 + k], b = p[t * 9 + 3 + k], c = p[t * 9 + 6 + k];
        box[t * 6 + k] = math.min(a, math.min(b, c));
        box[t * 6 + 3 + k] = math.max(a, math.max(b, c));
      }
    }
    final grid = <int, List<int>>{};
    for (var t = 0; t < n; t++) {
      final o = t * 6;
      for (var x = _cell(box[o]); x <= _cell(box[o + 3]); x++) {
        for (var y = _cell(box[o + 1]); y <= _cell(box[o + 4]); y++) {
          for (var z = _cell(box[o + 2]); z <= _cell(box[o + 5]); z++) {
            (grid[_key(x, y, z)] ??= []).add(t);
          }
        }
      }
    }
    // (Its open edges: hems, cuffs, collars, an open front, where what
    // is under comes out from beneath it.)
    final rim = rimTriangles(positions, normals, indices, within: rimWithin);
    return PosedSurface._(p, nrm, joint, rim, box, grid);
  }

  PosedSurface._(
    this.p,
    this.normal,
    this.joint,
    this.rim,
    this.box,
    this._grid,
  );

  /// Whether each triangle is at an open edge of the surface (a hem, a
  /// cuff, a collar, an open front).
  final Uint8List rim;

  final Float32List p, box;

  /// Each triangle's outward direction (its corners' normals summed).
  final Float32List normal;

  /// The joint each triangle follows most.
  final Uint8List joint;
  final Map<int, List<int>> _grid;

  static const _size = 0.04;
  static int _cell(double v) => (v / _size).floor();
  static int _key(int x, int y, int z) =>
      ((x & 0x3FF) << 20) | ((y & 0x3FF) << 10) | (z & 0x3FF);

  /// How far [q] is past the outside of this surface (negative: inside
  /// it): along the line through [q] the way its own surface faces
  /// ([facing]), this surface's triangles it meets (on joint [bone] or
  /// one next to it, facing much the same way): any in front of [q]
  /// (within [cover] metres) cover it (minus the nearest's distance);
  /// else the nearest behind it (within [reach]) is how far it pokes
  /// out past it, but at the surface's open edges ([rim]: there what is
  /// under comes out from beneath it; how it meets the edge is the equip
  /// plan's step 4). Null: none: the surface does not reach over [q], as
  /// at an open front or past a hem.
  double? outside(
    Vector3 q,
    int bone,
    Vector3 facing, {
    double reach = 0.03,
    double cover = 0.1,
  }) {
    double? front, behind;
    int? behindAt;
    final seen = <int>{};
    // (The cells the line passes through, from [reach] behind to [cover]
    // in front.)
    final cells = <int>{};
    for (var a = -reach; a <= cover + 1e-9; a += _size / 4) {
      final o = q + facing * a;
      cells.add(_key(_cell(o.x), _cell(o.y), _cell(o.z)));
    }
    for (final cell in cells) {
      for (final t in _grid[cell] ?? const <int>[]) {
        if (!seen.add(t) || !jointsTouch(joint[t], bone)) continue;
        final n = Vector3(normal[t * 3], normal[t * 3 + 1], normal[t * 3 + 2]);
        if (n.length2 < 1e-12) continue;
        n.normalize();
        if (n.dot(facing) < facingAgree) continue;
        final along = _meets(q, facing, t);
        if (along == null) continue;
        if (along >= 0) {
          if (along <= cover && (front == null || along < front)) {
            front = along;
          }
        } else if (rim[t] == 0 &&
            -along <= reach &&
            (behind == null || -along < behind)) {
          behind = -along;
          behindAt = t;
        }
      }
    }
    lastHit = front != null ? null : behindAt;
    return front != null ? -front : behind;
  }

  /// The triangle the last [outside] found [q] poking out past (null if
  /// it was covered, or met nothing).
  int? lastHit;

  /// How far along [dir] from [q] the line meets triangle [t] (a
  /// little past its edges counts, so a point does not slip between two
  /// faces at a fold), or null.
  double? _meets(Vector3 q, Vector3 dir, int t) {
    const slack = 0.05;
    final i = t * 9;
    final a = Vector3(p[i], p[i + 1], p[i + 2]);
    final e1 = Vector3(p[i + 3], p[i + 4], p[i + 5]) - a;
    final e2 = Vector3(p[i + 6], p[i + 7], p[i + 8]) - a;
    final h = dir.cross(e2);
    final det = e1.dot(h);
    if (det.abs() < 1e-12) return null;
    final f = 1 / det, s = q - a;
    final u = f * s.dot(h);
    if (u < -slack || u > 1 + slack) return null;
    final qq = s.cross(e1);
    final v = f * dir.dot(qq);
    if (v < -slack || u + v > 1 + slack) return null;
    return f * e2.dot(qq);
  }
}

/// How much a point's surface and the face over it must agree on the
/// way they face (the cosine of the angle between them) to be taken as
/// one over the other.
const facingAgree = 0.3;

/// What came through a piece.
class PokeResult {
  const PokeResult(this.points, this.poked, this.deepest, [this.where]);

  /// Points of what is under that it covers, and how many of them come
  /// through it by more than the tolerance; the deepest (metres), and
  /// where.
  final int points, poked;
  final double deepest;
  final Vector3? where;

  static const none = PokeResult(0, 0, 0);

  PokeResult operator +(PokeResult o) => PokeResult(
    points + o.points,
    poked + o.poked,
    math.max(deepest, o.deepest),
    o.deepest > deepest ? o.where : where,
  );
}

/// The points of a posed inner surface: its corners (each place once),
/// the joint each follows most.
class PosedPoints {
  PosedPoints(
    Float32List positions,
    Uint16List joints,
    Float32List weights,
    Float32List normals, {
    bool Function(int corner)? only,
    String? Function(int corner)? zoneOf,
  }) {
    final seen = <int, int>{};
    for (var i = 0; i < positions.length ~/ 3; i++) {
      if (only != null && !only(i)) continue;
      final x = positions[i * 3], y = positions[i * 3 + 1];
      final z = positions[i * 3 + 2];
      final key = _placeKey(x, y, z);
      final was = seen[key];
      if (was != null) {
        facing[was].add(
          Vector3(normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2]),
        );
        continue;
      }
      seen[key] = at.length;
      at.add(Vector3(x, y, z));
      facing.add(
        Vector3(normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2]),
      );
      joint.add(mainJoint(joints, weights, i));
      zone.add(zoneOf?.call(i));
    }
    for (final f in facing) {
      if (f.length2 > 1e-12) f.normalize();
    }
  }

  final at = <Vector3>[];
  final joint = <int>[];

  /// The way each point's surface faces (its corners' normals together).
  final facing = <Vector3>[];

  /// The zone each point is in (null: not said).
  final zone = <String?>[];
}

/// How [under] comes through [outer]; points further out than
/// [tolerance] metres count; points in the zones [skip] (those [outer]
/// covers, where what is under is hidden) are left out. The points
/// that come through are added to [collect], and counted by zone in
/// [byZone].
PokeResult pokeThrough(
  PosedSurface outer,
  PosedPoints under, {
  double tolerance = 0.002,
  Set<String> skip = const {},
  List<Vector3>? collect,
  Map<String?, int>? byZone,
}) {
  var points = 0, poked = 0;
  var deepest = 0.0;
  Vector3? where;
  for (var i = 0; i < under.at.length; i++) {
    if (skip.contains(under.zone[i])) continue;
    final p = under.at[i];
    final side = outer.outside(p, under.joint[i], under.facing[i]);
    if (side == null) continue;
    points++;
    if (side > tolerance) {
      poked++;
      collect?.add(p);
      if (byZone != null) {
        byZone[under.zone[i]] = (byZone[under.zone[i]] ?? 0) + 1;
      }
      if (side > deepest) {
        deepest = side;
        where = p;
      }
    }
  }
  return PokeResult(points, poked, deepest, where);
}
