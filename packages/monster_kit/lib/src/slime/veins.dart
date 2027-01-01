/// Raised veins on a slime, whatever its shape and skin: trunks that climb
/// from its foot and fork, half sunk in it, standing out under the light.
/// They beat: joints strung along the trunks swell one after another
/// (`scales` in every clip), so a pulse runs up each.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import '../model.dart';
import 'maw.dart' show mixWeights;
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// One vein: its places on the skin (share up, angle), how thick it is at
/// each (metres), and for a trunk which beats run along it (the first's
/// number), or -1.
class SlimeVein {
  const SlimeVein(this.places, this.radii, this.beat);
  final List<(double, double)> places;
  final List<double> radii;
  final int beat;
}

/// How many trunks beat, and how many swellings each has.
const _trunksBeating = 4, _beatsEach = 2;

/// The veins of [s]: none unless it has them.
List<SlimeVein> slimeVeins(SlimeSpec s) {
  if (s.veins == 'none') return const [];
  // (By the way along its outline: over the edge and in across the top as
  // evenly as up the sides.)
  double up(double share) => s.skinT(1 - share);

  // (As thick for its size as the veins of a forearm, and lower down small
  // enough to stay off the ground.)
  final thick = 0.036 * math.sqrt(s.radius * math.min(s.height, 2 * s.radius));
  // (Starting high enough up that none of it is pressed into the ground.)
  var low = 0.05;
  while (low < 0.3 && s.rise(up(low)) * s.height < 3.4 * thick) {
    low += 0.01;
  }
  final bare = s.eyeKind == 'none' && s.mouth == 'none';
  bool clear(double t, double a) => bare || !s.onFace(t, a);
  final out = <SlimeVein>[];
  final starts = [1.05, -1.2, 2.35, -2.5, 1.75, -0.42, 0.3];
  final trunks = bare ? 7 : 5;
  var beat = 0;
  for (var v = 0; v < trunks; v++) {
    double h(int i) => slimeHash(v, i, 95);
    final a0 = starts[v];
    // A line from [share] up to [to], leaning [drift] as it goes, wandering.
    List<(double, double)> line(
      double share,
      double to,
      double a,
      double drift,
      int steps,
      int seed,
    ) {
      final path = <(double, double)>[];
      for (var i = 0; i <= steps; i++) {
        final f = i / steps;
        final t = up(share + (to - share) * f);
        final bend =
            0.13 * math.sin(f * 8 + 6 * slimeHash(v, seed, 96)) * f +
            0.03 * math.sin(f * 19 + 6 * slimeHash(v, seed, 97)) * f;
        final at = (t, a + drift * f + bend);
        if (!clear(at.$1, at.$2)) break;
        path.add(at);
      }
      return path;
    }

    List<double> taper(int k, double from, double to) => [
      for (var i = 0; i < k; i++)
        thick * (from + (to - from) * i / math.max(1, k - 1)),
    ];
    final top = 0.84 + 0.1 * h(1), lean = 0.5 * (h(2) - 0.5);
    final trunk = line(low, top, a0, lean, 18, 3);
    if (trunk.length < 4) continue;
    final beats = beat < _trunksBeating;
    out.add(
      SlimeVein(
        trunk,
        _drawnOut(taper(trunk.length, 1.0, 0.42), both: true),
        beats ? beat * _beatsEach : -1,
      ),
    );
    beat++;
    // Forks, each leaving at a narrow angle.
    for (final (at, side, long) in [
      (5 + (2 * h(4)).floor(), h(5) < 0.5 ? 1.0 : -1.0, 0.34),
      (10 + (2 * h(6)).floor(), h(5) < 0.5 ? -1.0 : 1.0, 0.3),
    ]) {
      if (at >= trunk.length - 1) continue;
      final (t, a) = trunk[at];
      final share = 1 - s.skinV(t);
      final fork = line(
        share,
        math.min(0.93, share + long),
        a,
        side * (0.55 + 0.25 * h(7 + at)),
        5,
        at,
      );
      if (fork.length < 3) continue;
      out.add(SlimeVein(fork, _drawnOut(taper(fork.length, 0.66, 0.22)), -1));
    }
  }
  return out;
}

/// [radii] drawn out to a point at the far end (and the near one: [both], not
/// where it leaves another).
List<double> _drawnOut(List<double> radii, {bool both = false}) => [
  for (final (i, r) in radii.indexed)
    r *
        math.min(
          const [0.14, 0.55, 0.85].elementAtOrNull(radii.length - 1 - i) ?? 1.0,
          both ? const [0.14, 0.6, 0.88].elementAtOrNull(i) ?? 1.0 : 1.0,
        ),
];

/// The joints its veins beat on.
List<String> beatJoints(SlimeSpec s) => [
  for (var i = 0; i < s.beats.length; i++) 'pulse${i + 1}',
];

/// Where they are on its skin (share up, angle).
List<(double, double)> beatPlaces(List<SlimeVein> veins) => [
  for (final v in veins)
    if (v.beat >= 0)
      for (final f in const [0.3, 0.66])
        v.places[(f * (v.places.length - 1)).round()],
];

/// [mesh]'s faces, ready to be met by many lines: each one's own way out (as
/// long as twice its size), its first corner, its two sides, its middle and
/// how far its corners are from there.
List<Float64List> _facesOf(Mesh mesh) {
  final pos = mesh.positions, idx = mesh.indices;
  final out = <Float64List>[];
  for (var t = 0; t + 2 < idx.length; t += 3) {
    Vector3 at(int c) => Vector3(
      pos[idx[t + c] * 3],
      pos[idx[t + c] * 3 + 1],
      pos[idx[t + c] * 3 + 2],
    );
    final a = at(0), u = at(1) - a, v = at(2) - a, n = u.cross(v);
    final mid = a + (u + v) / 3;
    final far = [
      (a - mid).length,
      (a + u - mid).length,
      (a + v - mid).length,
    ].reduce(math.max);
    out.add(
      Float64List.fromList([
        ...[n.x, n.y, n.z, a.x, a.y, a.z, u.x, u.y, u.z, v.x, v.y, v.z],
        ...[mid.x, mid.y, mid.z, far],
      ]),
    );
  }
  return out;
}

/// How far the skin of [faces] is from [p] along [n] (either way), the
/// nearest, and where on it that is: a face, and its second and third
/// corners' shares; null where it is nowhere near ([most]).
({double k, int face, double f, double g})? _skinAlong(
  List<Float64List> faces,
  Vector3 p,
  Vector3 n,
  double most,
) {
  ({double k, int face, double f, double g})? best;
  for (var t = 0; t < faces.length; t++) {
    final o = faces[t];
    final mx = o[12] - p.x, my = o[13] - p.y, mz = o[14] - p.z;
    final reach = most + o[15];
    if (mx * mx + my * my + mz * mz > reach * reach) continue;
    final nx = o[0], ny = o[1], nz = o[2];
    final d = nx * n.x + ny * n.y + nz * n.z;
    // (Only skin that faces the way it does.)
    if (d <= 1e-12) continue;
    final ax = o[3] - p.x, ay = o[4] - p.y, az = o[5] - p.z;
    final k = (nx * ax + ny * ay + nz * az) / d;
    if (k.abs() > (best?.k.abs() ?? most)) continue;
    final ux = o[6], uy = o[7], uz = o[8];
    final vx = o[9], vy = o[10], vz = o[11];
    final qx = n.x * k - ax, qy = n.y * k - ay, qz = n.z * k - az;
    final l = nx * nx + ny * ny + nz * nz;
    final f =
        (nx * (qy * vz - qz * vy) +
            ny * (qz * vx - qx * vz) +
            nz * (qx * vy - qy * vx)) /
        l;
    final g =
        (nx * (uy * qz - uz * qy) +
            ny * (uz * qx - ux * qz) +
            nz * (ux * qy - uy * qx)) /
        l;
    if (f < -1e-4 || g < -1e-4 || f + g > 1.0001) continue;
    best = (k: k, face: t * 3, f: f, g: g);
  }
  return best;
}

/// The veins into [m] (a skinned piece), half sunk in [body], its skin drawn
/// up round them (not one you can see through: [see]), every [each]th place
/// along them (one that carries a lot has its veins cut coarser).
void buildVeins(
  Mesher m,
  SlimeSpec s,
  MonsterPiece body, {
  required bool see,
  int each = 1,
}) {
  final beats = [for (final (t, a) in s.beats) s.point(t, a)];
  // (The body's own corners, from its joint.)
  final from = m.origin;
  final mesh = body.mesh, bones = body.skin!;
  final faces = _facesOf(mesh);
  // A place on its skin as it is cut, and how that follows the skeleton: so
  // they lie on it in every move.
  (Vector3, Map<String, double>) onSkin(double t, double a, Vector3 up) {
    final p = s.point(t, a);
    final most = math.min(0.14 * s.radius, 0.3 * s.height);
    final hit = _skinAlong(faces, p - from, up, most);
    if (hit == null) return (p, s.skinWeights(t, a));
    final w = <String, double>{};
    final shares = [1 - hit.f - hit.g, hit.f, hit.g];
    for (var c = 0; c < 3; c++) {
      final i = mesh.indices[hit.face + c] * 4;
      for (var q = 0; q < 4; q++) {
        final much = bones.weight[i + q] * shares[c];
        if (much <= 0) continue;
        w.update(
          bones.joints[bones.index[i + q]],
          (v) => v + much,
          ifAbsent: () => much,
        );
      }
    }
    return (p + up * hit.k, w);
  }

  final skin = SlimeTex.bodyOf(s);
  for (final whole in s.veinList) {
    final end = whole.places.length - 1;
    final keep = [for (var i = 0; i < end; i += each) i, end];
    final places = [for (final i in keep) whole.places[i]];
    final radii = [for (final i in keep) whole.radii[i]];
    final ups = [for (final (t, a) in places) s.normal(t, a)];
    final n = places.length;
    final held = [
      for (var i = 0; i < n; i++) onSkin(places[i].$1, places[i].$2, ups[i]),
    ];
    final on = [for (final (p, _) in held) p];
    // (Over a groove, not down into it.)
    final pts = [
      for (var i = 0; i < n; i++)
        () {
          if (i == 0 || i == n - 1) return on[i];
          final low = ((on[i - 1] + on[i + 1]) / 2 - on[i]).dot(ups[i]);
          return on[i] + ups[i] * (0.6 * low.clamp(0.0, radii[i]));
        }(),
    ];
    final fine = each == 1;
    final rows = <List<Vector3>>[], ws = <List<Map<String, double>>>[];
    final flank = <List<(double, double)>>[];
    for (var i = 0; i < n; i++) {
      final way = (pts[math.min(n - 1, i + 1)] - pts[math.max(0, i - 1)])
          .normalized();
      final out = ups[i], across = way.cross(out).normalized();
      final r = radii[i];
      // (It comes up out of the flesh, and goes back down into it.)
      final tip = i == 0 || i == n - 1;
      final up = tip ? -0.6 : 1.0, slim = tip ? 0.8 : 1.0;
      final (t, a) = places[i];
      // Its place on the skin [x] across from its middle.
      const e = 1e-3;
      final t0 = math.min(t, 1 - e);
      final da =
          (s.fleshAt(t0, a + e) - s.fleshAt(t0, a - e)) * (0.25 * s.u / e);
      final dt = (s.fleshAt(t0 + e, a) - s.fleshAt(t0, a)) * (0.5 * s.u / e);
      (double, double) beside(double x) => (
        (t + across.dot(dt) * x / math.max(dt.length2, 1e-9)).clamp(0.0, 0.997),
        a + across.dot(da) * x / math.max(da.length2, 1e-9),
      );
      final wide = see ? 1.25 : 2.3;
      final sides = [beside(wide * r), beside(-wide * r)];
      final beds = [
        for (final (t1, a1) in sides) onSkin(t1, a1, s.normal(t1, a1)),
      ];
      final foot = [
        for (final (p, _) in beds) p - out * ((see ? 0.3 : 0.12) * r),
      ];
      Vector3 ridge(double x, double y) =>
          pts[i] + across * (x * r * slim) + out * (y * r * up);
      rows.add([
        foot[0],
        if (fine) ...[ridge(0.84, 0.24), ridge(0, 0.62), ridge(-0.84, 0.24)],
        if (!fine) ...[ridge(0.7, 0.45), ridge(-0.7, 0.45)],
        foot[1],
      ]);
      // (On a flat one it is all but on the ground: nothing goes under it.)
      for (final p in rows.last) {
        p.y = math.max(p.y, 0.003 * s.u);
      }
      final inner = fine ? 0.84 : 0.7;
      flank.add([
        sides[0],
        beside(inner * slim * r),
        beside(-inner * slim * r),
        sides[1],
      ]);
      var w = held[i].$2;
      if (whole.beat >= 0) {
        for (var b = whole.beat; b < whole.beat + _beatsEach; b++) {
          final d =
              (pts[i] - beats[b]).length / (3.4 * whole.radii.reduce(math.max));
          w = mixWeights(w, {'pulse${b + 1}': 1.0}, 0.9 * math.exp(-d * d));
        }
      }
      ws.add([
        beds[0].$2,
        for (var q = 2; q < rows.last.length; q++) w,
        beds[1].$2,
      ]);
    }
    final across = rows.first.length - 1;
    for (var i = 0; i + 1 < n; i++) {
      // (Where its skin's picture is, on one side of the join at its back.)
      final turn =
          ((places[i].$2 + places[i + 1].$2) / 2 + math.pi) / (2 * math.pi);
      final whole0 = turn.floorToDouble();
      (double, double) skinUv((double, double) at) => skin.at(
        (at.$2 / (2 * math.pi) + 0.5 - whole0).clamp(0.002, 0.998),
        (s.isFlesh ? s.skinV(at.$1) : 1 - at.$1).clamp(0.004, 0.996),
      );
      for (var q = 0; q < across; q++) {
        final mid = (pts[i] + pts[i + 1]) / 2;
        final side = q == 0 || q == across - 1;
        final List<(double, double)> uv;
        if (side && !see) {
          final c = q == 0 ? 0 : 2;
          final at = [
            flank[i][c],
            flank[i][c + 1],
            flank[i + 1][c + 1],
            flank[i + 1][c],
          ];
          final top = s.hasCrown && at.every((p) => p.$1 >= s.crownFrom);
          uv = [
            for (final p in at)
              if (top)
                () {
                  final (u, v) = s.crownUv(p.$1, p.$2);
                  return SlimeTex.crown.at(u, v);
                }()
              else
                skinUv(p),
          ];
        } else {
          final first = see ? 0 : 1, span = see ? across : across - 2;
          final u0 = (q - first) / span, u1 = (q + 1 - first) / span;
          uv = [
            SlimeTex.vein.at(u0, i / (n - 1)),
            SlimeTex.vein.at(u1, i / (n - 1)),
            SlimeTex.vein.at(u1, (i + 1) / (n - 1)),
            SlimeTex.vein.at(u0, (i + 1) / (n - 1)),
          ];
        }
        m.face(
          [rows[i][q], rows[i][q + 1], rows[i + 1][q + 1], rows[i + 1][q]],
          uv,
          inside:
              mid - (ups[i] + ups[i + 1]) * whole.radii.reduce(math.max) * 2,
          // (Over the skin it lies in, its ridge over its sides.)
          sort: (ups[i] + ups[i + 1]) * ((side ? 0.08 : 0.1) * s.radius),
          weights: [ws[i][q], ws[i][q + 1], ws[i + 1][q + 1], ws[i + 1][q]],
        );
      }
    }
  }
}

/// A heart's beat at [x] (turns): a strong one, a weaker one, a rest.
double _thump(double x) {
  final f = x - x.floor();
  double one(double at, double w) => math.exp(-math.pow((f - at) / w, 2));
  return one(0.14, 0.075) + 0.55 * one(0.4, 0.075);
}

/// Where its veins' joints are at [at] of a move [duration] long, its other
/// joints at [world]: on the skin, as it moves, swelling as the pulse goes
/// by ([scaled]). [fast]: in a fight.
void beatVeins(
  SlimeRig rig,
  double at,
  double duration,
  bool fast,
  Map<String, Matrix4> world,
  Map<String, Vector3> places,
  int key,
  int last,
  Map<String, Float32List> scaled,
) {
  final s = rig.spec;
  if (s.beats.isEmpty) return;
  final back = world['body']!.clone()..invert();
  final rounds = math.max(1, (duration / (fast ? 0.8 : 1.2)).round());
  for (final (i, j) in beatJoints(s).indexed) {
    final (t, a) = s.beats[i];
    final at0 = rig.bind[j]!;
    final on = Vector3.zero();
    s
        .weightsAt(t, a)
        .forEach(
          (b, w) => on.add(world[b]!.transformed3(at0 - rig.bind[b]!) * w),
        );
    places[j] = back.transformed3(on);
    final late = 0.16 * (i % _beatsEach) + 0.05 * (i ~/ _beatsEach);
    final z = 1 + 0.55 * _thump(at / duration * rounds - late);
    final o = scaled.putIfAbsent(j, () => Float32List((last + 1) * 3));
    o[key * 3] = o[key * 3 + 1] = o[key * 3 + 2] = z;
  }
}
