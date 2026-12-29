part of 'build.dart';

// Where grounds meet (ground_edges.dart, master list 10j9), built:
//   edge_road_*   the roadside: a strip along every stretch of road edge
//                 that has no pavement, from 0.2 m on the asphalt out a
//                 ragged metre or so over the land, in the roadside's
//                 picture (crumbled asphalt, gravel, earth, tufts)
//   edge_path_*   a loose path's frayed sides and ends: ragged tongues
//                 of its own ground out over the land beside it
//   edge_mouth_*  where a loose path runs onto a road: its ground washed
//                 out over the asphalt, furthest along the two wheel
//                 lines (and the path itself stops at the road's edge:
//                 [_pathOffRoads])
//   edge_tracks_* the tyre tracks down the path's first metres from the
//                 road
// Every one is an opaque piece on the ground's layer lying a hair over
// what it covers, as a puddle does, so it draws the same in both
// renderers and is in the exported file as it is in the Creator. None
// under snow (the snow lies over the edges itself).

/// A stretch of road edge with no pavement: from [a] to [b], street [k]
/// the nearest.
typedef _Roadside = (_Pt a, _Pt b, int k);

/// How far the edge pieces lie over the road and over the land.
const edgeOverRoad = 0.012, edgeOverLand = 0.03;

double _edgeHash(double x, double z, int seed) =>
    _terrainHash((x * 100).round(), (z * 100).round(), seed);

/// A mesh of up-facing triangles, each corner its own picture place.
class _EdgeMesh {
  final b = MeshBuilder();
  var count = 0;

  int vert(double x, double y, double z, double u, double v) =>
      b.vertex(x, y, z, 0, 1, 0, u, v);
}

/// A fan or strip being gathered: corners, then triangles.
class _EdgeRun {
  _EdgeRun(this.m);
  final _EdgeMesh m;
  final p = <double>[];
  final ids = <int>[];

  int add(double x, double y, double z, double u, double v) {
    ids.add(m.vert(x, y, z, u, v));
    p.addAll([x, y, z]);
    return ids.length - 1;
  }

  void tri(int i, int j, int k) {
    final ax = p[i * 3], ay = p[i * 3 + 1], az = p[i * 3 + 2];
    final bx = p[j * 3], by = p[j * 3 + 1], bz = p[j * 3 + 2];
    final cx = p[k * 3], cy = p[k * 3 + 1], cz = p[k * 3 + 2];
    if (!_hasArea(ax, ay, az, bx, by, bz, cx, cy, cz)) return;
    final up = (bz - az) * (cx - ax) - (bx - ax) * (cz - az);
    if (up >= 0) {
      m.b.triangle(ids[i], ids[j], ids[k]);
    } else {
      m.b.triangle(ids[i], ids[k], ids[j]);
    }
    m.count++;
  }

  void quad(int a, int b, int c, int e) {
    tri(a, b, c);
    tri(a, c, e);
  }
}

/// How far ([x], [z]) is from path [p]'s middle line, and how far along
/// it.
(double, double) _toPath(RoomDesign d, RoomPath p, double x, double z) {
  var best = double.infinity, at = 0.0, run = 0.0;
  for (var i = 0; i + 1 < p.points.length; i++) {
    final (ax, az) = d.cellCentre(p.points[i].$1, p.points[i].$2);
    final (bx, bz) = d.cellCentre(p.points[i + 1].$1, p.points[i + 1].$2);
    final dx = bx - ax, dz = bz - az;
    final len2 = dx * dx + dz * dz;
    if (len2 < 1e-9) continue;
    final t = (((x - ax) * dx + (z - az) * dz) / len2).clamp(0.0, 1.0);
    final px = ax + dx * t, pz = az + dz * t;
    final dd = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
    final len = math.sqrt(len2);
    if (dd < best) {
      best = dd;
      at = run + len * t;
    }
    run += len;
  }
  return (best, at);
}

/// The ground an edge at ([x], [z]) lies on: a loose path's if one runs
/// there, else the land's.
String _edgeGround(RoomDesign d, double x, double z) {
  for (final p in d.paths) {
    if (p.points.length < 2) continue;
    if (_toPath(d, p, x, z).$1 <= p.width * RoomDesign.cell / 2) {
      return p.ground;
    }
  }
  return groundFinishHere(d, x, z);
}

/// Whether [d] gets edge pieces at all.
bool _edged(RoomDesign d) => d.outdoor && !d.snowy;

/// Loose path [p]'s mesh [m] with what lies on a road left out: the
/// path stops at the road's edge (its ground washes on over it as a
/// mouth, [_edgeParts]). [m] itself where it touches no road.
Mesh _pathOffRoads(RoomDesign d, RoomPath p, Mesh m) {
  if (!_edged(d) || d.streets.isEmpty || !looseGround(p.ground)) return m;
  final net = streetNetOf(d);
  if (net.isEmpty) return m;
  final pos = m.positions, uv = m.uvs, ix = m.indices;
  final f = [
    for (var i = 0; i < m.vertexCount; i++)
      net.road(pos[i * 3], pos[i * 3 + 2], past: 0),
  ];
  if (!f.any((v) => v < 0.5)) return m;
  // (Long pieces first cut to 1 m, so the cut follows a road's curve.)
  final out = _EdgeMesh();
  void piece(List<List<double>> t, int depth) {
    // (Each corner: x, y, z, u, v.)
    double side(int i, int j) {
      final dx = t[i][0] - t[j][0], dz = t[i][2] - t[j][2];
      return dx * dx + dz * dz;
    }

    final l = [side(0, 1), side(1, 2), side(2, 0)];
    final longest = l.indexOf(l.reduce(math.max));
    if (l[longest] > 1.0 && depth < 12) {
      final a = t[longest], b = t[(longest + 1) % 3], c = t[(longest + 2) % 3];
      final mid = [for (var q = 0; q < 5; q++) (a[q] + b[q]) / 2];
      piece([a, mid, c], depth + 1);
      piece([mid, b, c], depth + 1);
      return;
    }
    final fs = [for (final c in t) net.road(c[0], c[2]) + 0.04];
    if (fs.every((v) => v <= 0)) return;
    // (Kept where it is off the road: cut along the edge.)
    var poly = <List<double>>[];
    for (var i = 0; i < 3; i++) {
      final a = t[i], b = t[(i + 1) % 3];
      final fa = fs[i], fb = fs[(i + 1) % 3];
      if (fa > 0) poly.add(a);
      if ((fa > 0) != (fb > 0)) {
        final k = fa / (fa - fb);
        poly.add([for (var q = 0; q < 5; q++) a[q] + (b[q] - a[q]) * k]);
      }
    }
    if (poly.length < 3) return;
    final run = _EdgeRun(out);
    for (final c in poly) {
      run.add(c[0], c[1], c[2], c[3], c[4]);
    }
    for (var i = 1; i + 1 < poly.length; i++) {
      run.tri(0, i, i + 1);
    }
  }

  for (var t = 0; t < ix.length; t += 3) {
    piece([
      for (var c = 0; c < 3; c++)
        [
          pos[ix[t + c] * 3],
          pos[ix[t + c] * 3 + 1],
          pos[ix[t + c] * 3 + 2],
          uv[ix[t + c] * 2],
          uv[ix[t + c] * 2 + 1],
        ],
    ], f[ix[t]] < 3 || f[ix[t + 1]] < 3 || f[ix[t + 2]] < 3 ? 0 : 99);
  }
  return out.b.build();
}

/// [d]'s edge pieces as parts in [parts] (their finishes added to
/// [finishes]): the roadsides along [roadsides], and each loose path's
/// frayed sides, ends, mouths and tyre tracks.
void _edgeParts(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts,
  List<_Roadside> roadsides, [
  RoomRegion? only,
]) {
  if (!_edged(d)) return;
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final net = d.streets.isEmpty ? null : streetNetOf(d);
  final tracks = trackLinesOf(d);
  double land(double x, double z) => landAtGrid(d, (x + hw) / c, (z + hd) / c);
  double onLand(double x, double z) => land(x, z) + edgeOverLand;
  double onRoad(double x, double z) =>
      land(x, z) + math.max(streetLift, streetRaise(d, x, z)) + edgeOverRoad;
  bool inside(double x, double z) =>
      x > -hw + 0.02 && x < hw - 0.02 && z > -hd + 0.02 && z < hd - 0.02;
  // (Nothing over water, under a building or on a race track.)
  bool free(double x, double z) {
    if (!inside(x, z)) return false;
    if (d.waters.isNotEmpty && waterEdge(d, x, z).$1 < 0.3) return false;
    for (final b in buildingsNear(d, x, z)) {
      if (buildingInsideAny(d, b, x, z) > -0.2) return false;
    }
    for (final l in tracks) {
      if (l.surfaceAt(x, z) != null) return false;
    }
    return true;
  }

  // ------------------------------------------------------- roadsides
  final meshes = <String, _EdgeMesh>{};
  final info = <String, (String, String)>{};
  // (How far out the strip reaches at a point: a slow wander and each
  // point's own jitter.)
  double reach(double x, double z) =>
      0.7 +
      0.4 * _terrainNoise(x * 0.9, z * 0.9, 71) +
      0.15 * _edgeHash(x, z, 73);
  // One stretch of a road's or a track's edge from [a] to [b], the way
  // out from it at each end ([na], [nb]) and how far along the road each
  // is ([sa], [sb], metres); [roadId] its surface, [band] which run of
  // the picture; [inn]: how far the strip lies on the surface; [top]:
  // the surface's height there.
  void stretch(
    _Pt a,
    _Pt b,
    Vector3 na,
    Vector3 nb,
    double sa,
    double sb,
    String roadId,
    int band,
    double inn,
    double Function(double x, double z) top,
  ) {
    final mx = (a.$1 + b.$1) / 2, mz = (a.$2 + b.$2) / 2;
    final nm = (na + nb)..normalize();
    final px = mx + nm.x * 0.8, pz = mz + nm.z * 0.8;
    if (!free(px, pz) || !free(mx + nm.x * 0.2, mz + nm.z * 0.2)) return;
    // (A road's pavement or a paved lot there: no shoulder.)
    if (net != null && net.paved(px, pz, past: 0) < 0.3) return;
    final ground = _edgeGround(d, px, pz);
    if (shoulderKind(ground) == null) return;
    final mat = roadEdgeMaterial(roadId, ground);
    finishes[mat] ??= roadEdgeFinish(roadId, ground);
    info[mat] = (roadId, ground);
    final mesh = meshes[mat] ??= _EdgeMesh();
    final ua = sa / roadEdgeAlong, ub = sb / roadEdgeAlong;
    // (Its picture's run: [dist] metres out from the road's edge.)
    double v(double dist) =>
        (band + ((dist + roadEdgeIn) / roadEdgeAcross).clamp(0.01, 0.99)) /
        roadEdgeBands;
    final run = _EdgeRun(mesh);
    // Each end: on the road, at its edge, half way out, at its reach.
    final rows = <List<int>>[];
    final outer = <(double, double, double)>[];
    for (final ((x, z), n, u) in [(a, na, ua), (b, nb, ub)]) {
      final w = reach(x, z);
      final row = <int>[];
      for (final dist in [-inn, 0.0, w * 0.5, w]) {
        final qx = x + n.x * dist, qz = z + n.z * dist;
        row.add(
          run.add(
            qx,
            dist <= 0 ? top(qx, qz) + edgeOverRoad : onLand(qx, qz),
            qz,
            u,
            v(dist),
          ),
        );
      }
      rows.add(row);
      outer.add((x + n.x * w, z + n.z * w, w));
    }
    for (var s = inn > 0 ? 0 : 1; s < 3; s++) {
      run.quad(rows[0][s], rows[1][s], rows[1][s + 1], rows[0][s + 1]);
    }
    // (A tooth out from its outer edge: the land's side never runs
    // straight.)
    final t = 0.1 + 0.3 * _edgeHash(mx, mz, 77);
    final wm = (outer[0].$3 + outer[1].$3) / 2;
    final tx = (outer[0].$1 + outer[1].$1) / 2 + nm.x * t;
    final tz = (outer[0].$2 + outer[1].$2) / 2 + nm.z * t;
    if (free(tx, tz)) {
      final apex = run.add(tx, onLand(tx, tz), tz, (ua + ub) / 2, v(wm + t));
      run.tri(rows[0][3], rows[1][3], apex);
    }
  }

  if (net != null && roadsides.isNotEmpty) {
    double road(double x, double z) => net.road(x, z, past: 0);
    final lines = [for (var i = 0; i < net.streets.length; i++) net.line(i)];
    for (final (a, b, k) in roadsides) {
      final mx = (a.$1 + b.$1) / 2, mz = (a.$2 + b.$2) / 2;
      final (across, along) = _alongLine(lines[k], mx, mz);
      if (net.isOffLand(k, along)) continue;
      // (Across a tunnel's mouth its road goes on.)
      if (net.tunnels(k).any((t) => along > t.$1 - 0.3 && along < t.$2 + 0.3)) {
        continue;
      }
      stretch(
        a,
        b,
        -_down(road, a.$1, a.$2),
        -_down(road, b.$1, b.$2),
        _alongLine(lines[k], a.$1, a.$2).$2,
        _alongLine(lines[k], b.$1, b.$2).$2,
        streetFinishes(net.streets[k].style).$1,
        (k * 2 + (across >= 0 ? 1 : 0)) % roadEdgeBands,
        roadEdgeIn,
        (x, z) => land(x, z) + math.max(streetLift, streetRaise(d, x, z)),
      );
    }
  }
  // A race track's edges, where it lies on the land (not up a ramp or
  // a bank): past its shoulder if it has one; from its very edge where
  // a painted kerb runs along it.
  for (final (ti, l) in tracks.indexed) {
    final t = l.track;
    if (shoulderKind(t.surface) != null) continue;
    final q = l.samples;
    final n = q.length;
    for (var i = 0; i + 1 < n + (l.joined ? 1 : 0); i++) {
      final a = q[i], b = q[(i + 1) % n];
      if (a.gap || b.gap) continue;
      // (Up in the air: nothing under it.)
      if (a.float || b.float) continue;
      final kerbs =
          a.piece >= 0 &&
          t.pieces[a.piece].kind == TrackPieceKind.curve &&
          t.kerbs != TrackKerbs.none;
      for (final right in const [false, true]) {
        final sgn = right ? 1.0 : -1.0;
        final shoulder = l.sideAt(a.piece, right: right).solid
            ? trackShoulder
            : 0.0;
        final oa = sgn * (a.width / 2 + shoulder);
        final ob = sgn * (b.width / 2 + shoulder);
        final (ax, ay, az) = a.at(oa);
        final (bx, by, bz) = b.at(ob);
        if (ay - a.base > 0.08 || by - b.base > 0.08) continue;
        if (a.bank != 0 || b.bank != 0) continue;
        final (arx, arz) = a.right;
        final (brx, brz) = b.right;
        stretch(
          (ax, az),
          (bx, bz),
          Vector3(arx * sgn, 0, arz * sgn),
          Vector3(brx * sgn, 0, brz * sgn),
          a.s,
          // (Round a loop's join: on from the last.)
          b.s > a.s ? b.s : a.s + _dist((ax, az), (bx, bz)),
          t.surface,
          (ti * 2 + (right ? 1 : 0) + 1) % roadEdgeBands,
          kerbs && shoulder == 0 ? 0 : roadEdgeIn,
          (x, z) => l.surfaceAt(x, z) ?? land(x, z) + streetLift,
        );
      }
    }
  }
  for (final e in meshes.entries) {
    if (e.value.count == 0) continue;
    final (roadId, ground) = info[e.key]!;
    parts.add(
      RoomPart(
        'edge_road_${roadId}_$ground',
        mesh: e.value.b.build(),
        material: _wetOrDry(d, finishes, e.key),
        layer: -1,
        extras: {
          'edge': 'road',
          'road': roadId,
          'ground': ground,
          ..._wetLooks(d, finishes, e.key),
        },
      ),
    );
  }

  // ------------------------------------------------------- paths
  for (final p in d.paths) {
    if (p.points.length < 2 || !looseGround(p.ground)) continue;
    if (!_pathNear(d, p, only)) continue;
    final half = p.width * c / 2;
    final mat = groundMaterial(d, p.ground);
    final f = finishes[mat] ??= _groundOr(d, p.ground);
    final pts = [for (final (x, z) in p.points) d.cellCentre(x, z)];
    final seed = p.id.hashCode & 0xFFF;
    double pathY(double x, double z) => groundHeight(d, x, z) + RoomPath.lift;
    bool onRoadAt(double x, double z) =>
        net != null && net.road(x, z, past: 0) < 0.15;
    // (Its middle line every half metre: where, which way it runs.)
    final line = <(double, double, double, double)>[];
    for (var i = 0; i + 1 < pts.length; i++) {
      final (ax, az) = pts[i];
      final (bx, bz) = pts[i + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      if (len < 1e-6) continue;
      final n = math.max(1, (len / 0.5).ceil());
      for (var j = i == 0 ? 0 : 1; j <= n; j++) {
        final t = j / n;
        line.add((
          ax + (bx - ax) * t,
          az + (bz - az) * t,
          (bx - ax) / len,
          (bz - az) / len,
        ));
      }
    }
    if (line.length < 2) continue;

    // Its sides: from just inside its edge out a ragged way.
    final fray = _EdgeMesh();
    (double, double) uvOf(double x, double z) => (x / f.metres, z / f.metres);
    for (final side in const [-1.0, 1.0]) {
      int? prevIn, prevOut;
      _EdgeRun? run;
      for (var i = 0; i < line.length; i++) {
        final (x, z, fx, fz) = line[i];
        // (To its right: (-fz, fx).)
        final sx = -fz * side, sz = fx * side;
        final ex = x + sx * half, ez = z + sz * half;
        final out =
            0.12 +
            0.5 * _terrainNoise(ex * 1.1, ez * 1.1, seed + 3) +
            (i.isEven ? 0.3 : 0.0) * _edgeHash(ex, ez, seed + 5);
        final ox = ex + sx * out, oz = ez + sz * out;
        final ok =
            free(ox, oz) &&
            !onRoadAt(ox, oz) &&
            !onRoadAt(ex, ez) &&
            groundFinishHere(d, ox, oz) != p.ground;
        if (!ok) {
          prevIn = prevOut = null;
          run = null;
          continue;
        }
        run ??= _EdgeRun(fray);
        final ix = ex - sx * 0.12, iz = ez - sz * 0.12;
        final (u0, v0) = uvOf(ix, iz);
        final (u1, v1) = uvOf(ox, oz);
        final a = run.add(ix, pathY(ix, iz) + 0.006, iz, u0, v0);
        final b = run.add(ox, onLand(ox, oz), oz, u1, v1);
        if (prevIn != null) run.quad(prevIn, a, b, prevOut!);
        prevIn = a;
        prevOut = b;
      }
    }

    // Its ends: off a road, a ragged end; on one, a mouth.
    final wash = _EdgeMesh(), ruts = _EdgeMesh();
    final mouths = <List<double>>[];
    for (final first in const [true, false]) {
      var (x, z, fx, fz) = first ? line.first : line.last;
      if (first) (fx, fz) = (-fx, -fz);
      final rx = -fz, rz = fx;
      const steps = 0.25;
      final n = math.max(2, (2 * half / steps).round());
      if (net == null || net.road(x, z, past: 0) > 0.6) {
        // (Its end pushed on a ragged way, least at its corners.)
        if (groundFinishHere(d, x + fx * 0.6, z + fz * 0.6) == p.ground) {
          continue;
        }
        final run = _EdgeRun(fray);
        int? pa, pb;
        for (var j = 0; j <= n; j++) {
          final t = -half + 2 * half * j / n;
          final bx = x + rx * t - fx * 0.1, bz = z + rz * t - fz * 0.1;
          final round = math.sqrt(math.max(0, 1 - (t / half) * (t / half)));
          final g =
              0.1 +
              round *
                  (0.25 +
                      0.5 * _terrainNoise(bx * 1.3, bz * 1.3, seed + 9) +
                      (j.isEven ? 0.25 : 0.0) * _edgeHash(bx, bz, seed + 11));
          final ox = bx + fx * g, oz = bz + fz * g;
          if (!free(ox, oz)) {
            pa = pb = null;
            continue;
          }
          final (u0, v0) = uvOf(bx, bz);
          final (u1, v1) = uvOf(ox, oz);
          final a = run.add(bx, pathY(bx, bz) + 0.006, bz, u0, v0);
          final b = run.add(ox, onLand(ox, oz), oz, u1, v1);
          if (pa != null) run.quad(pa, a, b, pb!);
          pa = a;
          pb = b;
        }
        continue;
      }
      // A mouth: across its width (and a little wider), from the road's
      // edge on over the asphalt, furthest down the wheel lines.
      double? edgeAt(double t) {
        // (Back along the path from its end to where the road stops.)
        double fAt(double s) =>
            net.road(x + rx * t - fx * s, z + rz * t - fz * s);
        var lo = -2.0;
        if (fAt(lo) > 0) return null;
        for (var s = lo + 0.2; s < 14; s += 0.2) {
          if (fAt(s) > 0) {
            var hi = s;
            lo = s - 0.2;
            for (var q = 0; q < 12; q++) {
              final mid = (lo + hi) / 2;
              if (fAt(mid) > 0) {
                hi = mid;
              } else {
                lo = mid;
              }
            }
            return (lo + hi) / 2;
          }
        }
        return null;
      }

      final mid = edgeAt(0);
      if (mid == null) continue;
      final wide = half + 0.35;
      final m = math.max(4, (2 * wide / steps).round());
      final run = _EdgeRun(wash);
      int? pa, pb;
      for (var j = 0; j <= m; j++) {
        final t = -wide + 2 * wide * j / m;
        final s = edgeAt(t);
        if (s == null) {
          pa = pb = null;
          continue;
        }
        final round = math.sqrt(math.max(0, 1 - (t / wide) * (t / wide)));
        // (The wheel lines: 0.75 m either side of the middle, where the
        // path is wide enough for a car.)
        var wheel = 0.0;
        if (half >= 1.0) {
          for (final w in const [-0.75, 0.75]) {
            wheel = math.max(wheel, 1 - (t - w).abs() / 0.34);
          }
        }
        final bx = x + rx * t - fx * (s + 0.25),
            bz = z + rz * t - fz * (s + 0.25);
        final g =
            0.25 +
            round *
                (0.35 +
                    0.55 * _terrainNoise(bx * 1.6, bz * 1.6, seed + 13) +
                    (j.isEven ? 0.3 : 0.0) * _edgeHash(bx, bz, seed + 15) +
                    math.max(0.0, wheel) *
                        (1.3 + 0.9 * _edgeHash(bx, bz, seed + 17)));
        final ox = bx + fx * g, oz = bz + fz * g;
        final (u0, v0) = uvOf(bx, bz);
        final (u1, v1) = uvOf(ox, oz);
        final a = run.add(bx, onLand(bx, bz), bz, u0, v0);
        final b = run.add(ox, onRoad(ox, oz) + 0.004, oz, u1, v1);
        if (pa != null) run.quad(pa, a, b, pb!);
        pa = a;
        pb = b;
      }
      final ex = x - fx * mid, ez = z - fz * mid;
      mouths.add([round4(ex), round4(pathY(ex, ez)), round4(ez)]);
      // The tyre tracks: back along the path from the road's edge.
      if (half < 1.0) continue;
      final back = first ? line : line.reversed.toList();
      final tr = _EdgeRun(ruts);
      final tw = math.min(half - 0.04, pathMouthMetres / 2 - 0.05);
      int? ta, tb;
      var gone = -0.35;
      var (lx, lz) = (ex + fx * 0.35, ez + fz * 0.35);
      void row(double cx, double cz, double dx, double dz) {
        // ((dx, dz): the way back along the path.)
        final sx = dz, sz = -dx;
        final v = ((gone + 0.35) / pathMouthMetres).clamp(0.0, 0.995);
        final ax = cx - sx * tw, az = cz - sz * tw;
        final bx = cx + sx * tw, bz = cz + sz * tw;
        final a = tr.add(
          ax,
          pathY(ax, az) + 0.012,
          az,
          0.5 - tw / pathMouthMetres,
          v,
        );
        final b = tr.add(
          bx,
          pathY(bx, bz) + 0.012,
          bz,
          0.5 + tw / pathMouthMetres,
          v,
        );
        if (ta != null) tr.quad(ta!, a, b, tb!);
        ta = a;
        tb = b;
      }

      row(lx, lz, -fx, -fz);
      for (final (qx, qz, qfx, qfz) in back) {
        // (Only what lies back from the road's edge.)
        final along = (ex - qx) * fx + (ez - qz) * fz;
        if (along <= 0.1) continue;
        final step = math.sqrt((qx - lx) * (qx - lx) + (qz - lz) * (qz - lz));
        if (gone + step > pathMouthMetres - 0.4) break;
        gone += step;
        final sgn = first ? 1.0 : -1.0;
        row(qx, qz, qfx * sgn, qfz * sgn);
        (lx, lz) = (qx, qz);
      }
    }

    void part(
      String name,
      _EdgeMesh m,
      String material,
      Map<String, Object?> x,
    ) {
      if (m.count == 0) return;
      parts.add(
        RoomPart(
          name,
          mesh: m.b.build(),
          material: material,
          layer: -1,
          extras: {'path': p.id, 'ground': p.ground, ...x},
        ),
      );
    }

    part('edge_path_${p.id}', fray, mat, {'edge': 'path'});
    part('edge_mouth_${p.id}', wash, mat, {'edge': 'mouth', 'mouths': mouths});
    if (ruts.count > 0) {
      final tm = pathMouthMaterial(p.ground);
      finishes[tm] ??= pathMouthFinish(p.ground);
      part('edge_tracks_${p.id}', ruts, tm, {'edge': 'tracks'});
    }
  }
}
