/// The glow round a car's lit lamp (EXPORTS.md, Cars: Lamp halos): a
/// soft round patch of its light's colour, added over what is behind it,
/// so a lamp seen from in front at night is a light and not a flat
/// bright patch. One fan of triangles across the way the lamp shines,
/// laid just clear of the bodywork round it (so the body never cuts it
/// with a hard edge), seen from the side the lamp shines to only. A lamp
/// wider than it is high (a bar, a strip) has a long one.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Clear, Mesh, Quaternion, Vector3;

import 'lights.dart';
import 'model.dart';
import 'parts/kit.dart' show lampLidsId;

/// The halo's material, as a street lamp's: unlit, its colours added to
/// what is behind (black adds nothing).
const carHaloMaterial = 'halo';

/// How it is drawn: all of it where it faces the view, none edge on.
const carHaloClear = Clear(tint: 0, cover: 1, edge: -1, shine: 0, glow: true);

/// How far a [kind] lamp's halo reaches past the lamp itself (metres;
/// null: it has none: the dials, the glow lamps, a sign, a beacon).
/// [part]: the lamp's own part of its name ('head', 'day', 'strip'...).
double? lampHaloReach(LampKind kind, String part) => switch (kind) {
  LampKind.head => part == 'head' ? 0.3 : 0.1,
  LampKind.high => 0.32,
  LampKind.fog => part == 'pods' ? 0.28 : 0.2,
  LampKind.roof => 0.28,
  LampKind.tail => 0.16,
  LampKind.reverse => 0.16,
  LampKind.indicator => 0.15,
  _ => null,
};

/// A halo's rings: how far out (0 the lamp's middle, 1 the rim) and how
/// much of its light's colour each adds.
const _rings = [(0.18, 0.5), (0.42, 0.2), (0.7, 0.06), (1.0, 0.0)];
const _heart = 0.85;

/// How strong a [kind] lamp's halo is: the small lamps' less, so that a
/// red one stays red with those beside it lit too.
double _strength(LampKind kind) => switch (kind) {
  LampKind.tail || LampKind.reverse || LampKind.indicator => 0.55,
  _ => 1,
};

/// How far in front of what is under it a halo lies (metres), and the
/// farthest thing in front of its lamp it is laid over: more for a pop-up
/// lamp, whose light lies along the bonnet before it.
const _clear = 0.02, _overBumper = 0.3, _overBonnet = 0.7;

/// A halo as built: [mesh] about its own middle, [centre] (both in the
/// car's space as its lamp's piece stands there, a pop-up lamp's down),
/// [shines] the middle as the lamp shines (a pop-up lamp's up), [radius]
/// its reach up and down, [width] from end to end.
class LampHalo {
  const LampHalo(this.mesh, this.centre, this.shines, this.radius, this.width);
  final Mesh mesh;
  final Vector3 centre, shines;
  final double radius, width;
}

/// The bodywork halos are laid over: the pieces as the car is drawn.
class HaloBody {
  HaloBody(this.model, Iterable<CarPiece> pieces)
    : _pieces = [
        for (final p in pieces)
          if (p.mesh.indices.isNotEmpty) p,
      ];
  final CarModel model;
  final List<CarPiece> _pieces;

  /// The pop-up lids, if what is on the part [mover] rides on them: its
  /// lamps shine with them up. (On a hatch or a door: as it is, shut.)
  CarMover? _rides(String? mover) {
    if (mover == null) return null;
    final own = model.movers.where((v) => v.id == mover).firstOrNull;
    if (own?.id != lampLidsId && own?.on != lampLidsId) return null;
    return model.movers.where((v) => v.id == lampLidsId).firstOrNull;
  }

  /// The halo of lamp piece [p] in its light's [colour] (null: a lamp
  /// with none).
  LampHalo? of(CarPiece p, int colour) {
    final kind = p.lamp?.kind;
    if (kind == null) return null;
    final reach = lampHaloReach(
      kind,
      p.name.split('.').elementAtOrNull(1) ?? '',
    );
    if (reach == null) return null;
    final rides = _rides(p.mover);
    final turn = rides == null
        ? Quaternion(0, 0, 0, 1).asRotationMatrix()
        // (As the live car's pose turns the part's node.)
        : Quaternion.axisAngle(
            rides.axis.normalized(),
            rides.angle,
          ).asRotationMatrix();
    final back = turn.transposed();
    final pivot = rides?.pivot ?? Vector3.zero();
    Vector3 up(Vector3 v) => turn.transformed(v - pivot) + pivot;
    Vector3 down(Vector3 v) => back.transformed(v - pivot) + pivot;

    // The way it shines, level; across it to its right; up.
    final m = p.mesh;
    final face = Vector3.zero();
    for (var i = 0; i < m.normals.length; i += 3) {
      face.add(Vector3(m.normals[i], m.normals[i + 1], m.normals[i + 2]));
    }
    final out = turn.transformed(face);
    if (kind != LampKind.indicator) out.z = 0;
    out.y = 0;
    if (out.length < 1e-3) out.setValues(1, 0, 0);
    out.normalize();
    final over = Vector3(0, 1, 0), side = over.cross(out);

    // The lamp's own reach across, up and out.
    var s0 = 1e9, s1 = -1e9, y0 = 1e9, y1 = -1e9, front = -1e9;
    for (var i = 0; i < m.positions.length; i += 3) {
      final v = up(
        Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]) +
            p.position,
      );
      final s = v.dot(side), o = v.dot(out);
      s0 = math.min(s0, s);
      s1 = math.max(s1, s);
      y0 = math.min(y0, v.y);
      y1 = math.max(y1, v.y);
      front = math.max(front, o);
    }
    final sm = (s0 + s1) / 2, ym = (y0 + y1) / 2;
    final r = reach + (y1 - y0) / 2;
    // (Longer than high: its ends that far from its middle.)
    final half = math.max(0.0, (s1 - s0 - (y1 - y0)) / 2);

    // What is round it, as (across, up, out) triangles.
    final ahead = rides == null ? _overBumper : _overBonnet;
    final near = <(Vector3, Vector3, Vector3)>[];
    for (final q in _pieces) {
      if (q.cabin || q.engine) continue;
      // (What rides on the same part goes up with it.)
      final same = rides != null && _rides(q.mover)?.id == rides.id;
      final ps = q.mesh.positions, ix = q.mesh.indices;
      Vector3 at(int k) {
        final i = ix[k] * 3;
        final v = Vector3(ps[i], ps[i + 1], ps[i + 2]) + q.position;
        final w = same ? up(v) : v;
        return Vector3(w.dot(side) - sm, w.y - ym, w.dot(out));
      }

      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = at(t), b = at(t + 1), c = at(t + 2);
        if (math.max(a.z, math.max(b.z, c.z)) < front - 0.6 ||
            math.min(a.z, math.min(b.z, c.z)) > front + ahead ||
            math.max(a.x, math.max(b.x, c.x)) < -half - r ||
            math.min(a.x, math.min(b.x, c.x)) > half + r ||
            math.max(a.y, math.max(b.y, c.y)) < -r ||
            math.min(a.y, math.min(b.y, c.y)) > r) {
          continue;
        }
        near.add((a, b, c));
      }
    }
    // How far out the bodywork reaches at (s, y), if past the lamp.
    double outAt(double s, double y) {
      var far = front - 0.6;
      for (final (a, b, c) in near) {
        final den = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
        if (den.abs() < 1e-10) continue;
        final u = ((b.y - c.y) * (s - c.x) + (c.x - b.x) * (y - c.y)) / den;
        final v = ((c.y - a.y) * (s - c.x) + (a.x - c.x) * (y - c.y)) / den;
        if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
        final z = u * a.z + v * b.z + (1 - u - v) * c.z;
        if (z > far && z < front + ahead) far = z;
      }
      return math.max(far, front) + _clear;
    }

    // The farthest of a few places round (s, y), [by] apart: nothing
    // between a halo's corners pokes through it.
    double clearAt(double s, double y, double by) {
      var far = outAt(s, y);
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        for (final f in const [0.5, 1.0]) {
          far = math.max(
            far,
            outAt(s + math.cos(a) * by * f, y + math.sin(a) * by * f),
          );
        }
      }
      return far;
    }

    // Its corners: a row of middles, then the rings round them.
    const turns = 12;
    final posts = half < 0.02 ? 1 : 2 + (half * 2 / 0.35).floor();
    double postAt(int k) => posts == 1 ? 0 : -half + 2 * half * k / (posts - 1);
    // Round it: each corner's middle and its way from there.
    final round = <(int, double, double)>[
      for (var i = 0; i <= turns ~/ 2; i++)
        (
          posts - 1,
          math.sin(i * 2 * math.pi / turns),
          math.cos(i * 2 * math.pi / turns),
        ),
      for (var k = posts - 2; k > 0; k--) (k, 0, -1),
      for (var i = turns ~/ 2; i <= turns; i++)
        (
          0,
          math.sin(i * 2 * math.pi / turns),
          math.cos(i * 2 * math.pi / turns),
        ),
      for (var k = 1; k < posts - 1; k++) (k, 0, 1),
    ];
    // (A round lamp's two halves meet: each of those corners once.)
    if (posts == 1) {
      round.removeAt(turns ~/ 2 + 1);
      round.removeLast();
    }
    final middleOut = clearAt(0, 0, r * 0.1);
    final shines = side * sm + over * ym + out * middleOut;
    final centre = down(shines);
    final pos = <double>[], nor = <double>[], cols = <int>[], idx = <int>[];
    final n = back.transformed(out);
    final strong = _strength(kind);
    void corner(double s, double y, double k, double by) {
      final v = down(
        side * (sm + s) + over * (ym + y) + out * clearAt(s, y, by),
      );
      pos.addAll([v.x - centre.x, v.y - centre.y, v.z - centre.z]);
      nor.addAll([n.x, n.y, n.z]);
      int ch(int c) => ((colour >> c & 255) * k * strong).round().clamp(0, 255);
      cols.add(0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0));
    }

    for (var k = 0; k < posts; k++) {
      corner(postAt(k), 0, _heart, r * 0.1);
    }
    for (final (f, k) in _rings) {
      for (final (post, s, y) in round) {
        corner(postAt(post) + s * f * r, y * f * r, k, r * (0.08 + f * 0.2));
      }
    }
    final c = round.length;
    // (Round from the top by its side: seen from where it shines, the
    // other way than the hands of a clock.)
    for (var i = 0; i < c; i++) {
      final j = (i + 1) % c;
      final a = round[i].$1, b = round[j].$1;
      idx.addAll([a, posts + j, posts + i]);
      if (a != b) idx.addAll([a, b, posts + j]);
      for (var k = 0; k + 1 < _rings.length; k++) {
        final p0 = posts + k * c, p1 = p0 + c;
        idx.addAll([p0 + i, p0 + j, p1 + j, p0 + i, p1 + j, p1 + i]);
      }
    }
    // Each the way round that has its front where the lamp shines.
    for (var t = 0; t < idx.length; t += 3) {
      Vector3 v(int q) {
        final i = idx[t + q] * 3;
        return Vector3(pos[i], pos[i + 1], pos[i + 2]);
      }

      if ((v(1) - v(0)).cross(v(2) - v(0)).dot(n) < 0) {
        final was = idx[t + 1];
        idx[t + 1] = idx[t + 2];
        idx[t + 2] = was;
      }
    }
    return LampHalo(
      Mesh(
        positions: Float32List.fromList(pos),
        normals: Float32List.fromList(nor),
        uvs: Float32List(pos.length ~/ 3 * 2),
        indices: Uint32List.fromList(idx),
        colors: Uint32List.fromList(cols),
      ),
      centre,
      shines,
      r,
      2 * (half + r),
    );
  }
}
