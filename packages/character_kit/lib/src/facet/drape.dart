// How a figure's skin bends past what plain skinning does well, and how
// its long clothes hang: worked out each time it is posed, on the stage.
//
//  * The legs (the body and the trouser hems): where a point follows two
//    joints of the leg, one the other's parent (the hips and a thigh, a
//    thigh and its shin, a shin and its foot), it turns round the joint
//    between them by the blend of the two turns, instead of the blend of
//    the two places: a knee bent right up (kneeling) keeps its shape and
//    the trousers over it stay round, where plain skinning folds them
//    into slabs.
//  * Hanging clothes (a skirt, a coat's tail, the shade under their
//    hems): each point hangs from the hips down its own line, as the
//    skin carries it, but no part of that line goes through a thigh, a
//    shin or the floor: where the legs carry the cloth forward (kneeling,
//    sitting) it lies on them and then falls from the knees, and what
//    reaches the floor lies on it, spreading out from the figure.
// Standing and in ordinary moves nothing changes: the lines run clear of
// the legs and the floor, and the cloth is where the skin puts it.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'mesh.dart';
import 'spec.dart';

/// How a hanging piece of clothing of [spec] lies on the legs and the
/// floor: from [topY] (the hips, bind pose) down; the legs as round as
/// their rings (trousers and all), [thigh] from hip (0) to knee (1) and
/// [shin] from knee (0) to ankle (1), each (place, round).
class FacetDrape {
  const FacetDrape({
    required this.topY,
    required this.thigh,
    required this.shin,
    this.waist = (0.0, 0.0, 0.0, 0.0),
  });

  factory FacetDrape.of(FacetSpec spec) {
    final thigh = <(double, double)>[], shin = <(double, double)>[];
    for (final r in spec.leg) {
      final out = math.max(r.rx, r.rz) + math.sqrt(r.x * r.x + r.z * r.z);
      if (r.t <= 1.0) thigh.add((r.t.clamp(0.0, 1.0), out));
      if (r.t >= 1.0) shin.add(((r.t - 1).clamp(0.0, 1.0), out));
    }
    thigh.sort((a, b) => a.$1.compareTo(b.$1));
    shin.sort((a, b) => a.$1.compareTo(b.$1));
    // The body round the hips (half its width, front, back, its middle's
    // z): where hanging cloth comes down from.
    TorsoRing? hip;
    for (final r in spec.torso) {
      if (hip == null ||
          (r.y - spec.hipsY).abs() < (hip.y - spec.hipsY).abs()) {
        hip = r;
      }
    }
    return FacetDrape(
      topY: spec.hipsY,
      thigh: thigh,
      shin: shin,
      waist: hip == null ? (0, 0, 0, 0) : (hip.w, hip.front, hip.back, hip.z),
    );
  }

  final double topY;

  /// (half width, front, back, middle z) of the body round the hips.
  final (double, double, double, double) waist;
  final List<(double, double)> thigh, shin;

  /// How round [profile] ([thigh] or [shin]) is at [t] (0 to 1).
  static double round(List<(double, double)> profile, double t) {
    if (profile.isEmpty) return 0;
    if (t <= profile.first.$1) return profile.first.$2;
    for (var i = 1; i < profile.length; i++) {
      final (t1, r1) = profile[i];
      if (t <= t1) {
        final (t0, r0) = profile[i - 1];
        final f = t1 - t0 < 1e-9 ? 1.0 : (t - t0) / (t1 - t0);
        return r0 + (r1 - r0) * f;
      }
    }
    return profile.last.$2;
  }
}

/// How far cloth on the floor goes on along it, of its length: the rest
/// bunches up where it came down.
const _bunch = 0.15;

/// Where hanging cloth lies down by default, in the character's own
/// space: the floor under its feet.
const clothFloor = 0.003;

/// Sets where hanging cloth lies down ([FacetSkin.floorY]) on every part
/// under [root] (a character's root): [y] up in its own space. Seated in
/// a car it is the cabin floor, not the road; [clothFloor] puts it back.
void setClothFloor(Node root, double y) {
  final skin = root.skin;
  if (skin is FacetSkin) skin.floorY = y;
  for (final c in root.children) {
    setClothFloor(c, y);
  }
}

/// The leg joints' parents (by [FJ] number), for [FacetSkin]'s bends.
const _legParent = {11: 0, 12: 11, 13: 12, 14: 0, 15: 14, 16: 15};

/// A [Skin] that bends the legs round their joints ([legs]) and hangs
/// clothes ([drape]) as the notes at the top of this file say.
class FacetSkin extends Skin {
  FacetSkin({
    required super.joints,
    required super.inverseBind,
    required super.jointIndices,
    required super.weights,
    required super.mesh,
    this.legs = false,
    this.drape,
    this.hangs,
  }) {
    final n = bindPositions.length ~/ 3;
    _pair = Int32List(n)..fillRange(0, n, -1);
    if (legs) {
      for (var i = 0; i < n; i++) {
        // The two joints it follows most.
        var a = -1, b = -1;
        var wa = 0.0, wb = 0.0;
        for (var k = 0; k < 4; k++) {
          final w = weights[i * 4 + k];
          final j = jointIndices[i * 4 + k];
          if (w > wa) {
            b = a;
            wb = wa;
            a = j;
            wa = w;
          } else if (w > wb) {
            b = j;
            wb = w;
          }
        }
        if (b < 0 || wb < 0.02 || wa + wb < 0.98) continue;
        if (_legParent[a] == b) {
          _pair[i] = a;
        } else if (_legParent[b] == a) {
          _pair[i] = b;
        }
      }
    }
  }

  final bool legs;
  final FacetDrape? drape;

  /// Which points [drape] hangs (1), if not all ([FacetMesh.hangs]).
  final Uint8List? hangs;

  /// Where hanging cloth lies down, up in the character's own space
  /// ([setClothFloor]).
  double floorY = clothFloor;

  /// Per point: the child joint of the leg pair it bends between, or -1.
  late final Int32List _pair;

  @override
  void update(Mesh mesh, Matrix4 meshWorld, Map<Node, Matrix4> worlds) {
    super.update(mesh, meshWorld, worlds);
    if (!legs && drape == null) return;
    final inv = Matrix4.inverted(meshWorld);
    final mats = [
      for (var j = 0; j < joints.length; j++)
        inv * (worlds[joints[j]] ?? Matrix4.identity()) * inverseBind[j]
            as Matrix4,
    ];
    if (legs) _bend(mesh, mats);
    final d = drape;
    if (d != null) _hang(mesh, mats, inv, worlds, d);
  }

  void _bend(Mesh mesh, List<Matrix4> mats) {
    final p = mesh.positions;
    for (var i = 0; i < _pair.length; i++) {
      final child = _pair[i];
      if (child < 0) continue;
      final parent = _legParent[child]!;
      double w = 0;
      for (var k = 0; k < 4; k++) {
        if (jointIndices[i * 4 + k] == child) w += weights[i * 4 + k];
      }
      // The joint between them, where both put it, and the point from it
      // as each turns it: the point goes round the arc between the two.
      final pivotBind = -inverseBind[child].getTranslation();
      final pivot = mats[child].transformed3(pivotBind.clone());
      final b = Vector3(
        bindPositions[i * 3],
        bindPositions[i * 3 + 1],
        bindPositions[i * 3 + 2],
      );
      final ra = mats[parent].transformed3(b.clone())..sub(pivot);
      final rb = mats[child].transformed3(b.clone())..sub(pivot);
      final la = ra.length, lb = rb.length;
      final Vector3 r;
      if (la < 1e-6 || lb < 1e-6) {
        r = ra * (1 - w) + rb * w;
      } else {
        final c = (ra.dot(rb) / (la * lb)).clamp(-1.0, 1.0);
        final angle = math.acos(c);
        if (angle < 1e-3) {
          r = ra * (1 - w) + rb * w;
        } else {
          final sn = math.sin(angle);
          final u = ra / la, v = rb / lb;
          final dir =
              u * (math.sin((1 - w) * angle) / sn) +
              v * (math.sin(w * angle) / sn);
          r = dir * (la + (lb - la) * w);
        }
      }
      r.add(pivot);
      p[i * 3] = r.x;
      p[i * 3 + 1] = r.y;
      p[i * 3 + 2] = r.z;
    }
  }

  void _hang(
    Mesh mesh,
    List<Matrix4> mats,
    Matrix4 inv,
    Map<Node, Matrix4> worlds,
    FacetDrape d,
  ) {
    Vector3? at(int j) {
      if (j >= joints.length) return null;
      return inv.transformed3(
        (worlds[joints[j]] ?? Matrix4.identity()).getTranslation(),
      );
    }

    // The legs, in the mesh's space: (from, to, round).
    final bones = <(Vector3, Vector3, List<(double, double)>)>[];
    for (final (hip, knee, foot) in const [(11, 12, 13), (14, 15, 16)]) {
      final h = at(hip), k = at(knee), f = at(foot);
      if (h == null || k == null || f == null) continue;
      bones.add((h, k, d.thigh));
      bones.add((k, f, d.shin));
    }
    final hips = at(FJ.hips) ?? Vector3.zero();
    final p = mesh.positions;
    final n = _pair.length;
    // (Points at one place in the bind pose hang alike: their facets stay
    // joined.)
    final done = <int, Vector3>{};
    for (var i = 0; i < n; i++) {
      final bx = bindPositions[i * 3],
          by = bindPositions[i * 3 + 1],
          bz = bindPositions[i * 3 + 2];
      final drop = d.topY - by;
      if (drop < 0.02) continue;
      if (hangs != null && hangs![i] == 0) continue;
      final key =
          ((bx * 2000).round() * 73856093) ^
          ((by * 2000).round() * 19349663) ^
          ((bz * 2000).round() * 83492791) ^
          _weightKey(i);
      final seen = done[key];
      if (seen != null) {
        p[i * 3] = seen.x;
        p[i * 3 + 1] = seen.y;
        p[i * 3 + 2] = seen.z;
        continue;
      }
      // Its line in the bind pose: from the body round the hips, straight
      // above it at most, down to the point (a skirt flaring out comes
      // down from the waist, not from out in the air).
      final (ww, wf, wb, wz) = d.waist;
      var ax = bx, az = bz;
      final dz = bz - wz;
      final reach = math.sqrt(bx * bx + dz * dz);
      if (ww > 0 && reach > 1e-6) {
        final ex = bx / reach, ez = dz / reach;
        final rz = ez >= 0 ? wf : wb;
        // (the waist ellipse's radius that way)
        final rw = 1 / math.sqrt(ex * ex / (ww * ww) + ez * ez / (rz * rz));
        if (rw < reach) {
          ax = ex * rw;
          az = wz + ez * rw;
        }
      }
      final line = Vector3(bx - ax, -drop, bz - az);
      final length = line.length;
      // (how far from straight down it already hangs, standing)
      final slant = math.acos((drop / length).clamp(-1.0, 1.0));
      // Where the skin puts a point [q] (0 at the hips .. 1 the point) of
      // its line: following the hips at the top, the point's own joints
      // further down.
      Vector3 skinned(double q) {
        final s = Vector3(ax, d.topY, az)..add(line * q);
        final f = q * q;
        final out = mats[FJ.hips].transformed3(s.clone())..scale(1 - f);
        for (var k = 0; k < 4; k++) {
          final w = weights[i * 4 + k];
          if (w == 0) continue;
          out.add(
            mats[jointIndices[i * 4 + k]].transformed3(s.clone())..scale(w * f),
          );
        }
        return out;
      }

      final steps = (length / 0.035).ceil().clamp(1, 12);
      final seg = length / steps;
      var was = skinned(0), now = was.clone();
      var lying = false;
      for (var k = 1; k <= steps; k++) {
        final next = skinned(k / steps);
        var dir = next - was;
        was = next;
        if (dir.length2 < 1e-12) dir = Vector3(0, -1, 0);
        dir.normalize();
        // Cloth the skin carries out sideways falls: the further from
        // straight down, the more (none within 35 degrees); resting on a
        // leg, a little (it lies along it, then falls off its end).
        final from = math.acos((-dir.y).clamp(-1.0, 1.0)) - slant;
        final u = ((from - 0.61) / (1.31 - 0.61)).clamp(0.0, 1.0);
        var g = 4 * u * u * (3 - 2 * u);
        if (lying) g = math.min(g, 0.6);
        if (g > 0) dir = (dir + Vector3(0, -g, 0))..normalize();
        var q = now + dir * seg;
        lying = false;
        // Out of the legs.
        for (final (a, b, profile) in bones) {
          final ab = b - a;
          final t = ((q - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
          final c = a + ab * t;
          final r = FacetDrape.round(profile, t) + 0.006;
          final off = q - c;
          final l = off.length;
          if (l >= r) continue;
          final out = l < 1e-6 ? Vector3(0, 1, 0) : off / l;
          q = c + out * r;
          // (on it, not against its side or under it)
          if (out.y > 0.5) lying = true;
        }
        // On the floor: what is left of this step goes on along it, away
        // from the figure, bunching up (most of it).
        final floor = floorY;
        if (q.y < floor) {
          var flat = Vector3(q.x - now.x, 0, q.z - now.z);
          if (flat.length2 < 1e-10) {
            flat = Vector3(q.x - hips.x, 0, q.z - hips.z);
          }
          if (flat.length2 < 1e-10) flat = Vector3(0, 0, -1);
          flat.normalize();
          final dy = math.max(0.0, now.y - floor);
          final left = math.sqrt(math.max(0.0, seg * seg - dy * dy));
          q = Vector3(now.x, floor, now.z) + flat * (left * _bunch);
        }
        now = q;
      }
      done[key] = now;
      p[i * 3] = now.x;
      p[i * 3 + 1] = now.y;
      p[i * 3 + 2] = now.z;
    }
  }

  int _weightKey(int i) {
    var h = 0;
    for (var k = 0; k < 4; k++) {
      h =
          h * 31 +
          jointIndices[i * 4 + k] * 1000 +
          (weights[i * 4 + k] * 997).round();
    }
    return h;
  }
}
