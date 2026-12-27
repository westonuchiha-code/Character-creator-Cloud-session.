// What the dance check (test/dance_room_test.dart) and its tool
// (tool/dance_body_scan_test.dart) share: the bodies, and how deep one
// part of a posed figure's skin is in another.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';

import 'equip_fit_common.dart' show equipBases;


/// The bodies the dances are looked at on.
Map<String, Character Function()> danceBodies() => {
  for (final d in facetBaseDesigns)
    d.name: () =>
        facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true),
  for (final (name, d) in equipBases)
    if (name.startsWith('Extreme'))
      name: () =>
          facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true),
  for (final sex in RealisticSex.values)
    'Realistic ${sex.name}': () => realisticRig(
      RealisticBody.build(RealisticDesign(name: sex.label, sex: sex)),
    ),
};

const _group = {
  'hips': 'torso', 'spine': 'torso', 'chest': 'torso', 'neck': 'torso', //
  'head': 'head',
  'lowerArmL': 'armL', 'handL': 'armL', 'lowerArmR': 'armR', 'handR': 'armR',
  'upperLegL': 'thighL', 'upperLegR': 'thighR',
  'lowerLegL': 'shinL', 'footL': 'shinL', 'lowerLegR': 'shinR',
  'footR': 'shinR',
};
const _pairs = [
  ('armL', 'torso'), ('armR', 'torso'), ('armL', 'head'), ('armR', 'head'), //
  ('armL', 'thighL'), ('armL', 'thighR'), ('armR', 'thighL'),
  ('armR', 'thighR'), ('armL', 'armR'), ('armR', 'armL'),
  ('shinL', 'shinR'), ('shinR', 'shinL'), ('shinL', 'thighR'),
  ('shinR', 'thighL'),
];

/// A figure's skin cut into groups, read as it is posed.
class DanceBody {
  DanceBody(this.c) {
    for (final n in c.root.children) {
      final skin = n.skin, mesh = n.mesh;
      if (skin == null || mesh == null || n.name.contains('hair')) continue;
      String? of(int v) {
        var best = 0;
        for (var k = 1; k < 4; k++) {
          if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
        }
        return _group[boneAt(skin, v * 4 + best).name];
      }

      final seen = <String>{};
      for (var v = 0; v < mesh.positions.length ~/ 3; v++) {
        final g = of(v);
        final p = skin.bindPositions;
        final at = '${p[v * 3]},${p[v * 3 + 1]},${p[v * 3 + 2]}';
        if (g != null && seen.add(at)) (points[g] ??= []).add((mesh, v));
      }
      for (var t = 0; t + 2 < mesh.indices.length; t += 3) {
        final i = [for (var k = 0; k < 3; k++) mesh.indices[t + k]];
        final g = of(i[0]);
        if (g != null && of(i[1]) == g && of(i[2]) == g) {
          (tris[g] ??= []).add((mesh, i[0], i[1], i[2]));
        }
      }
    }
    restPose(c);
    updateSkins(c.root);
    for (final (a, b) in _pairs) {
      standing['$a>$b'] = _depths(a, b);
    }
  }

  final Character c;
  final points = <String, List<(Mesh, int)>>{};
  final tris = <String, List<(Mesh, int, int, int)>>{};
  final standing = <String, List<double>>{};

  /// The deepest point of each pair as posed now, in metres.
  Map<String, double> check() {
    updateSkins(c.root);
    final out = <String, double>{};
    for (final (a, b) in _pairs) {
      final now = _depths(a, b), was = standing['$a>$b']!;
      var worst = 0.0;
      for (var i = 0; i < now.length; i++) {
        worst = math.max(worst, now[i] - was[i]);
      }
      if (worst > 0) out['$a in $b'] = worst;
    }
    return out;
  }

  List<double> _depths(String a, String b) {
    final ps = points[a] ?? const [], ts = tris[b] ?? const [];
    final out = List.filled(ps.length, 0.0);
    if (ts.isEmpty) return out;
    final v = Float64List(ts.length * 9);
    final lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
    for (final (i, (m, x, y, z)) in ts.indexed) {
      for (final (j, n) in [x, y, z].indexed) {
        for (var k = 0; k < 3; k++) {
          final q = m.positions[n * 3 + k];
          v[i * 9 + j * 3 + k] = q;
          lo[k] = math.min(lo[k], q);
          hi[k] = math.max(hi[k], q);
        }
      }
    }
    for (final (i, (m, n)) in ps.indexed) {
      final p = [for (var k = 0; k < 3; k++) m.positions[n * 3 + k]];
      if ([0, 1, 2].any((k) => p[k] < lo[k] || p[k] > hi[k])) continue;
      if (_winding(v, p).abs() < 0.5) continue;
      out[i] = _distance(v, p);
    }
    return out;
  }
}

/// How many times the surface [v] (9 numbers a triangle) goes round [p]
/// (1 inside, 0 outside; between them near an open end).
double _winding(Float64List v, List<double> p) {
  var sum = 0.0;
  for (var i = 0; i < v.length; i += 9) {
    final ax = v[i] - p[0], ay = v[i + 1] - p[1], az = v[i + 2] - p[2];
    final bx = v[i + 3] - p[0], by = v[i + 4] - p[1], bz = v[i + 5] - p[2];
    final cx = v[i + 6] - p[0], cy = v[i + 7] - p[1], cz = v[i + 8] - p[2];
    final a = math.sqrt(ax * ax + ay * ay + az * az);
    final b = math.sqrt(bx * bx + by * by + bz * bz);
    final c = math.sqrt(cx * cx + cy * cy + cz * cz);
    final det =
        ax * (by * cz - bz * cy) -
        ay * (bx * cz - bz * cx) +
        az * (bx * cy - by * cx);
    final den =
        a * b * c +
        (ax * bx + ay * by + az * bz) * c +
        (bx * cx + by * cy + bz * cz) * a +
        (cx * ax + cy * ay + cz * az) * b;
    sum += 2 * math.atan2(det, den);
  }
  return sum / (4 * math.pi);
}

/// How far [p] is from the surface [v].
double _distance(Float64List v, List<double> p) {
  final q = Vector3(p[0], p[1], p[2]);
  var best = double.infinity;
  for (var i = 0; i < v.length; i += 9) {
    Vector3 at(int k) => Vector3(v[i + k], v[i + k + 1], v[i + k + 2]);
    final a = at(0), b = at(3), c = at(6);
    final ab = b - a, ac = c - a, n = ab.cross(ac);
    final nn = n.length2;
    if (nn < 1e-14) continue;
    final ap = q - a;
    final s = ap.cross(ac).dot(n) / nn, t = ab.cross(ap).dot(n) / nn;
    if (s >= 0 && t >= 0 && s + t <= 1) {
      best = math.min(best, ap.dot(n).abs() / math.sqrt(nn));
      continue;
    }
    for (final (e, f) in [(a, b), (b, c), (c, a)]) {
      final d = f - e;
      final k = ((q - e).dot(d) / d.length2).clamp(0.0, 1.0);
      best = math.min(best, (q - (e + d * k)).length);
    }
  }
  return best;
}

/// How [clip] moves [body] at 60 frames a second: the lowest point of the
/// shoes, how far feet that are down travel, and the worst jolt with its
/// joint.
(double, double, double, String) danceMotion(
  DanceBody body,
  AnimationClip clip,
) {
  final c = body.c, n = (clip.duration * 60).round();
  const limbs = ['upperArm', 'lowerArm', 'upperLeg', 'lowerLeg'];
  final turns = <String, List<Quaternion>>{};
  final soles = <String, List<Vector3>>{};
  var low = double.infinity;
  for (var i = 0; i < n; i++) {
    restPose(c);
    clip.apply(clip.duration * i / n);
    final w = <String, Matrix4>{};
    c.root.visit(Matrix4.identity(), (node, m) {
      if (node.name.isNotEmpty) w[node.name] = m.clone();
    });
    for (final side in ['L', 'R']) {
      for (final l in limbs) {
        (turns['$l$side'] ??= []).add(
          Quaternion.fromRotation(w['$l$side']!.getRotation())..normalize(),
        );
      }
      (soles[side] ??= []).add(w['foot$side']!.getTranslation());
    }
    if (i % 6 == 0) {
      updateSkins(c.root);
      for (final g in ['shinL', 'shinR']) {
        for (final (m, v) in body.points[g]!) {
          low = math.min(low, m.positions[v * 3 + 1]);
        }
      }
    }
  }
  var slide = 0.0;
  for (final l in soles.values) {
    final floor = l.map((v) => v.y).reduce(math.min);
    for (var i = 1; i < n; i++) {
      if (l[i].y < floor + 0.012 && l[i - 1].y < floor + 0.012) {
        final d = l[i] - l[i - 1];
        slide += math.sqrt(d.x * d.x + d.z * d.z);
      }
    }
  }
  var jolt = 0.0, where = '';
  for (final e in turns.entries) {
    Vector3 step(int i) {
      final q = e.value[(i + 1) % n] * e.value[i].inverted();
      final v = Vector3(q.x, q.y, q.z) * (q.w < 0 ? -2.0 : 2.0);
      return v;
    }

    for (var i = 0; i < n; i++) {
      final d = (step((i + 1) % n) - step(i)).length * 180 / math.pi;
      if (d > jolt) {
        jolt = d;
        where = '${e.key} ${(i / 60).toStringAsFixed(2)}';
      }
    }
  }
  return (low * 100, slide * 100, jolt, where);
}
