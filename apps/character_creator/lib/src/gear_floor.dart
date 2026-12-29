// What a falling character holds does not go through the floor. A fall is
// posed with empty hands in mind: a fist put down on the floor would have a
// gun's barrel or a blade standing half a metre under it. There the thing
// gives way in the fist: it is turned, only as far as it takes, towards
// lying on its flat side the way it points. It is written on the attach
// node (`grip_R`, `grip_L`), so whatever a game hangs there follows by
// itself. EXPORTS.md, "Falling with something in the hand".
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetClip;
import 'package:engine3d/engine3d.dart';

import 'moves/rig.dart';

/// The groups of clips (`extras.group`) that go down to the floor.
const gearFloorGroups = {'damage', 'knockback', 'down', 'fall'};

/// Something held: [mesh], in a hand joint's frame.
class HeldThing {
  HeldThing(this.side, this.mesh, this.at, this.seat, this.scale)
    : points = _hull(mesh),
      along = _long(mesh);

  /// `L` or `R`.
  final String side;
  final Mesh mesh;
  final Vector3 at;
  final Quaternion seat;
  final double scale;

  /// Its outermost points, and the way it is longest, in its own axes.
  final List<Vector3> points;
  final Vector3 along;

  // (The furthest points in a few hundred directions: which of its points is
  // lowest, however it is turned, to a millimetre or so.)
  static List<Vector3> _hull(Mesh mesh) {
    final p = mesh.positions, best = <int>{};
    const n = 400;
    for (var i = 0; i < n; i++) {
      final y = 1 - 2 * (i + 0.5) / n, r = math.sqrt(1 - y * y);
      final a = i * math.pi * (3 - math.sqrt(5));
      final x = r * math.cos(a), z = r * math.sin(a);
      var most = double.negativeInfinity, at = 0;
      for (var v = 0; v < p.length; v += 3) {
        final d = p[v] * x + p[v + 1] * y + p[v + 2] * z;
        if (d > most) {
          most = d;
          at = v;
        }
      }
      best.add(at);
    }
    return [for (final v in best) Vector3(p[v], p[v + 1], p[v + 2])];
  }

  // (A thing is flat across its x: a gun's sides, a blade's.)
  static Vector3 _long(Mesh mesh) {
    final p = mesh.positions;
    var far = Vector3(0, 0, 1);
    for (var v = 0; v < p.length; v += 3) {
      final q = Vector3(0, p[v + 1], p[v + 2]);
      if (q.length2 > far.length2 || v == 0) far = q;
    }
    return far.normalized();
  }
}

double _lowest(HeldThing g, Vector3 at, Quaternion turn) {
  // (Only the height: the turn's own second row.)
  final x = turn.x, y = turn.y, z = turn.z, w = turn.w;
  final a = 2 * (x * y + z * w), b = 1 - 2 * (x * x + z * z);
  final c = 2 * (y * z - x * w);
  var low = double.infinity;
  for (final p in g.points) {
    low = math.min(low, p.x * a + p.y * b + p.z * c);
  }
  return at.y + low * g.scale;
}

Quaternion _frame(Vector3 x, Vector3 y, Vector3 z) => Quaternion.fromRotation(
  Matrix4(
    x.x,
    x.y,
    x.z,
    0, //
    y.x,
    y.y,
    y.z,
    0,
    z.x,
    z.y,
    z.z,
    0,
    0,
    0,
    0,
    1,
  ).getRotation(),
)..normalize();

double _dot(Quaternion a, Quaternion b) =>
    a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;

/// [clip], baked for [rig], with what is [held] kept out of the floor. The
/// attach node of every held thing is keyed in every clip, at rest where
/// nothing turns it: a game that goes from a fall to another clip then has
/// the thing back in the fist as it was.
FacetClip gearOffFloor(FacetClip clip, Character rig, List<HeldThing> held) {
  if (held.isEmpty) return clip;
  final n = clip.times.length;
  final down = gearFloorGroups.contains(clip.extras['group'])
      ? _downTurns(clip, rig, held)
      : const <String, Float32List>{};
  return FacetClip(
    name: clip.name,
    times: clip.times,
    rotations: clip.rotations,
    hips: clip.hips,
    scales: clip.scales,
    attachRotations: {
      ...clip.attachRotations,
      for (final g in held)
        'grip_${g.side}':
            down['grip_${g.side}'] ??
            Float32List.fromList([
              for (var k = 0; k < n; k++) ...[
                g.seat.x,
                g.seat.y,
                g.seat.z,
                g.seat.w,
              ],
            ]),
    },
    attachTranslations: clip.attachTranslations,
    extras: {
      ...clip.extras,
      if (down.isNotEmpty) 'gripTurns': [...down.keys],
    },
    clothFloor: clip.clothFloor,
  );
}

/// The turns of the attach nodes in a clip that goes down to the floor, by
/// node name (none for a thing that never gets near it).
Map<String, Float32List> _downTurns(
  FacetClip clip,
  Character rig,
  List<HeldThing> held,
) {
  final turns = <String, Float32List>{};
  final worlds = {for (final g in held) g.side: <Matrix4>[]};
  final n = clip.times.length;
  final was = {
    for (final e in rig.joints.entries) e.key: e.value.rotation.clone(),
  };
  final hips = rig.joints['hips']!, stood = hips.position.clone();
  for (var k = 0; k < n; k++) {
    for (final e in clip.rotations.entries) {
      final v = e.value;
      rig.joints[e.key]?.rotation = Quaternion(
        v[k * 4],
        v[k * 4 + 1],
        v[k * 4 + 2],
        v[k * 4 + 3],
      );
    }
    hips.position = Vector3(
      clip.hips[k * 3],
      clip.hips[k * 3 + 1],
      clip.hips[k * 3 + 2],
    );
    rig.root.visit(Matrix4.identity(), (node, w) {
      if (node.name == 'handL') worlds['L']?.add(w.clone());
      if (node.name == 'handR') worlds['R']?.add(w.clone());
    });
  }
  for (final e in was.entries) {
    rig.joints[e.key]!.rotation = e.value;
  }
  hips.position = stood;
  for (final g in held) {
    final keys = _layDown(g, worlds[g.side]!);
    if (keys != null) turns['grip_${g.side}'] = keys;
  }
  return turns;
}

/// The turn of [g]'s attach node at each key (none: it never gets near the
/// floor).
Float32List? _layDown(HeldThing g, List<Matrix4> hand) {
  final n = hand.length;
  const clear = 0.004;
  final own = <Quaternion>[], at = <Vector3>[], turned = <Quaternion>[];
  for (final w in hand) {
    final h = Quaternion.fromRotation(w.getRotation())..normalize();
    turned.add(h);
    own.add((h * g.seat)..normalize());
    at.add(w.transformed3(g.at.clone()));
  }
  final low = [for (var k = 0; k < n; k++) _lowest(g, at[k], own[k])];
  if (low.every((v) => v >= -clear)) return null;
  final out = Float32List(n * 4);
  final now = [...own];
  for (final (from, to) in _times(low, clear)) {
    // How it comes to lie, once for all of a time it is down: pointing as it
    // does along the floor meanwhile, on the flat side that goes deepest
    // under the least (a jar on a gun's side is up), or that it is nearer to.
    final way = Vector3.zero();
    for (var k = from; k < to; k++) {
      final a = own[k].asRotationMatrix().transform(g.along.clone());
      // (Straight down it points nowhere.)
      way.add(Vector3(a.x, 0, a.z) * (low[k] < -clear ? 1 : 0.01));
    }
    if (way.length < 1e-3) way.setValues(0, 0, 1);
    way.normalize();
    Quaternion lying(double side, double roll, double pitch) {
      final x = Vector3(0, side, 0), y = way.cross(x)..normalize();
      final b = g.along.cross(Vector3(1, 0, 0))..normalize();
      return (Quaternion.axisAngle(Vector3(0, 1, 0).cross(way), pitch) *
            Quaternion.axisAngle(way, roll) *
            _frame(x, y, way) *
            _frame(Vector3(1, 0, 0), b, g.along).conjugated())
        ..normalize();
    }

    // (Rolled or tipped a little off its side where something wide on it, a
    // box of rounds, would still be under.)
    final ways = <(double, Quaternion)>[];
    for (final side in const [1.0, -1.0]) {
      for (final roll in const [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8]) {
        for (final pitch in const [0.0, 0.12, -0.12]) {
          final q = lying(side, roll, pitch);
          var under = 0.0, near = 0.0;
          for (var k = from; k < to; k++) {
            under = math.max(under, -clear - _lowest(g, at[k], q));
            near += _dot(own[k], q).abs() / (to - from);
          }
          final c =
              100 * math.max(0, under - 0.003) +
              (roll.abs() + 2 * pitch.abs()) * 0.3 +
              0.5 * (1 - near);
          ways.add((c, q));
        }
      }
    }
    ways.sort((a, b) => a.$1.compareTo(b.$1));
    // From how it is held to lying: one way round all along.
    const ease = 5;
    final start = math.max(0, from - 4 * ease);
    final end = math.min(n, to + 4 * ease);
    List<Quaternion> laid(Quaternion flat) {
      final out = own.sublist(start, end);
      final path = <Quaternion>[];
      for (var k = start; k < end; k++) {
        final q = (own[k].conjugated() * flat)..normalize();
        path.add(
          path.isNotEmpty && _dot(path.last, q) < 0
              ? Quaternion(-q.x, -q.y, -q.z, -q.w)
              : q,
        );
      }
      // (The way round that is the shorter while it is down.)
      var short = 0.0;
      for (var k = from; k < to; k++) {
        if (low[k] < -clear) short += path[k - start].w;
      }
      if (short < 0) {
        for (final q in path) {
          q.setValues(-q.x, -q.y, -q.z, -q.w);
        }
      }
      Quaternion part(int k, double by) =>
          (own[k] * _share(path[k - start], by))..normalize();
      // How much of the way there: as little as clears the floor.
      double enough(int k) {
        // (From lying back to how it is held: every part of the way that it
        // goes on through is clear.)
        final end = _lowest(g, at[k], part(k, 1));
        final floor = math.min(-clear, end) - 1e-6;
        for (var i = 39; i >= 0; i--) {
          if (_lowest(g, at[k], part(k, i / 40)) < floor) return (i + 1) / 40;
        }
        return 0;
      }

      final need = [
        for (var k = start; k < end; k++) low[k] >= -clear ? 0.0 : enough(k),
      ];
      double get(List<double> v, int i) => v[i.clamp(0, v.length - 1)];
      for (var pass = 0; pass < 6; pass++) {
        final most = [
          for (var i = 0; i < need.length; i++)
            [for (var j = -ease; j <= ease; j++) get(need, i + j)]
                .reduce(math.max),
        ];
        var again = false;
        for (var i = 0; i < need.length; i++) {
          var by = 0.0;
          for (var j = -ease; j <= ease; j++) {
            by += get(most, i + j) / (2 * ease + 1);
          }
          out[i] = part(start + i, by);
          // (Clear as it is held, and under on its way to lying down: it has
          // to be further on that way.)
          if (_lowest(g, at[start + i], out[i]) < -2 * clear) {
            final more = enough(start + i);
            if (more > need[i]) {
              need[i] = more;
              again = true;
            }
          }
        }
        if (!again) break;
      }
      return out;
    }

    // (The best of them that never whips it round quicker than the hand
    // does by itself.)
    double whip(List<Quaternion> laid) {
      final v = [if (start > 0) now[start - 1], ...laid, if (end < n) own[end]];
      var most = 0.0;
      for (var i = 1; i < v.length; i++) {
        most = math.max(
          most,
          2 * math.acos(_dot(v[i - 1], v[i]).abs().clamp(0.0, 1.0)),
        );
      }
      return most;
    }

    final limit = whip(own.sublist(start, end)) + 0.2;
    List<Quaternion>? best;
    for (final (_, flat) in ways) {
      final v = laid(flat);
      if (best == null || whip(v) < whip(best)) best = v;
      if (whip(best) <= limit) break;
    }
    now.setAll(start, best!);
  }
  Quaternion? last;
  for (var k = 0; k < n; k++) {
    var q = (turned[k].conjugated() * now[k])..normalize();
    if (last != null && _dot(last, q) < 0) {
      q = Quaternion(-q.x, -q.y, -q.z, -q.w);
    }
    last = q;
    out.setAll(k * 4, [q.x, q.y, q.z, q.w]);
  }
  return out;
}

/// When it is under the floor, from and to key: times close to each other
/// are one.
List<(int, int)> _times(List<double> low, double clear) {
  final out = <(int, int)>[];
  for (var k = 0; k < low.length; k++) {
    if (low[k] >= -clear) continue;
    if (out.isNotEmpty && k - out.last.$2 < 40) {
      out.last = (out.last.$1, k + 1);
    } else {
      out.add((k, k + 1));
    }
  }
  return out;
}

/// The part [by] (0 to 1) of turn [q], the way round its sign says.
Quaternion _share(Quaternion q, double by) {
  final sin = math.sqrt(q.x * q.x + q.y * q.y + q.z * q.z);
  if (by <= 0 || sin < 1e-6) return Quaternion.identity();
  final half = math.atan2(sin, q.w) * by, k = math.sin(half) / sin;
  return Quaternion(q.x * k, q.y * k, q.z * k, math.cos(half));
}
