part of 'build.dart';

/// The cells where [inSet] holds as rectangles (cells: x0, z0, x1, z1,
/// the ends exclusive): runs along x, joined down z while they match.
List<(int, int, int, int)> cellRects(
  int width,
  int depth,
  bool Function(int x, int z) inSet,
) {
  List<(int, int)> runs(int z) {
    final out = <(int, int)>[];
    int? s;
    for (var x = 0; x <= width; x++) {
      final f = x < width && inSet(x, z);
      if (f && s == null) s = x;
      if (!f && s != null) {
        out.add((s, x));
        s = null;
      }
    }
    return out;
  }

  final out = <(int, int, int, int)>[];
  var open = <(int, int), int>{};
  for (var z = 0; z <= depth; z++) {
    final now = z < depth ? runs(z).toSet() : <(int, int)>{};
    final next = <(int, int), int>{};
    for (final e in open.entries) {
      if (now.contains(e.key)) {
        next[e.key] = e.value;
      } else {
        out.add((e.key.$1, e.value, e.key.$2, z));
      }
    }
    for (final r in now) {
      next.putIfAbsent(r, () => z);
    }
    open = next;
  }
  return out;
}

/// The material a ground finish [id] is drawn with in [d]: the room's
/// own 'floor' when it is the base ground, else `ground:<id>`.
String groundMaterial(RoomDesign d, String id) =>
    id == d.floor ? 'floor' : 'ground:$id';

/// The material a bank's or a step's face in ground [id] is drawn with:
/// [groundMaterial]'s; under snow one of its own (`ground:<id>~side`), as
/// a face only takes a dusting (snow_ground.dart).
String groundSideMaterial(RoomDesign d, String id) =>
    d.snowy ? 'ground:$id~side' : groundMaterial(d, id);

/// The outdoor ground of [d] (ground.dart): the base ground and each
/// patch as faces over the cells they top (one part a finish, on the
/// floor's layer), the faces of the steps where cells meet at different
/// heights (sorted with the objects, so a ledge hides what is behind
/// it), and each path as a strip lying on the ground (the rugs' layer).
/// [g]: [meshGrain]. Adds the textures it uses to [textures].
List<RoomPart> _ground(
  RoomDesign d,
  double g,
  Map<String, (RoomFinish, Uint32List)> textures, [
  RoomRegion? only,
]) {
  // (A terrain, terrain_build.dart, in place of the patches; paths on
  // it.)
  final t = d.terrain;
  if (t != null) {
    final parts = _terrainParts(d, t, textures, only);
    final finishes = <String, RoomFinish>{};
    _landformParts(d, finishes, parts, only);
    _pathParts(d, finishes, parts, only);
    final roadsides = <_Roadside>[];
    _streetParts(d, finishes, parts, roadsides, only);
    _trackParts(d, finishes, parts, only);
    _edgeParts(d, finishes, parts, roadsides, only);
    _buildingParts(d, finishes, parts, only);
    for (final e in finishes.entries) {
      if (e.key == 'floor') continue;
      textures[e.key] ??= (e.value, e.value.pixels());
    }
    return parts;
  }
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final w = d.width, dp = d.depth;
  // (Each cell's owner: -2 no floor, -1 the base ground, else its patch.)
  final owner = Int32List(w * dp);
  for (var z = 0; z < dp; z++) {
    for (var x = 0; x < w; x++) {
      var o = d.isFloor(x, z) ? -1 : -2;
      if (o == -1) {
        for (var i = d.areas.length - 1; i >= 0; i--) {
          if (d.areas[i].covers(x, z)) {
            o = i;
            break;
          }
        }
      }
      owner[z * w + x] = o;
    }
  }
  int ownerAt(int x, int z) =>
      x < 0 || z < 0 || x >= w || z >= dp ? -2 : owner[z * w + x];
  double heightOf(int o, double gx, double gz) =>
      o < 0 ? 0 : d.areas[o].heightAt(gx, gz);
  String finishOf(int o) => o < 0 ? d.floor : d.areas[o].ground;

  final builders = <String, MeshBuilder>{};
  final finishes = <String, RoomFinish>{};
  MeshBuilder builderFor(String id) {
    final m = groundMaterial(d, id);
    finishes[m] ??= _groundOr(d, id);
    return builders[m] ??= MeshBuilder();
  }

  // The tops: each owner's cells in rectangles, on its plane.
  for (var o = -1; o < d.areas.length; o++) {
    final id = finishOf(o);
    final f = _groundOr(d, id);
    for (final (x0, z0, x1, z1) in cellRects(
      w,
      dp,
      (x, z) => owner[z * w + x] == o,
    )) {
      final b = builderFor(id);
      final mx0 = x0 * c - hw, mx1 = x1 * c - hw;
      final mz0 = z0 * c - hd, mz1 = z1 * c - hd;
      final h01 = heightOf(o, x0.toDouble(), z1.toDouble());
      _face(
        b,
        [mx0, h01, mz1],
        [mx1 - mx0, heightOf(o, x1.toDouble(), z1.toDouble()) - h01, 0],
        [0, heightOf(o, x0.toDouble(), z0.toDouble()) - h01, -(mz1 - mz0)],
        ((mx1 - mx0) / (0.5 * g)).ceil(),
        ((mz1 - mz0) / (0.5 * g)).ceil(),
        f.metres,
        u0: mx0,
        v0: -mz1,
      );
    }
  }
  // (The base ground's part is always there: it is the room's 'floor'.)
  builders.putIfAbsent('floor', MeshBuilder.new);
  finishes['floor'] ??= _groundOr(d, d.floor);

  // The steps: along each grid line, runs of edges between the same two
  // owners whose heights differ, cut every few metres (long faces sort
  // badly beside small things).
  final steps = <String, MeshBuilder>{};
  final stepFinish = <String, RoomFinish>{};
  final maxRun = math.max(4, g.round());
  void stepFace(bool alongX, int line, int from, int to, int a, int b) {
    // (a: the cell before the line, b: the one after.)
    (double, double) at(int k) => alongX
        ? (k.toDouble(), line.toDouble())
        : (line.toDouble(), k.toDouble());
    final (p0x, p0z) = at(from);
    final (p1x, p1z) = at(to);
    final ha0 = heightOf(a, p0x, p0z), ha1 = heightOf(a, p1x, p1z);
    final hb0 = heightOf(b, p0x, p0z), hb1 = heightOf(b, p1x, p1z);
    if ((ha0 - hb0).abs() < 1e-6 && (ha1 - hb1).abs() < 1e-6) return;
    final aHigh = ha0 + ha1 > hb0 + hb1;
    final high = aHigh ? a : b;
    final bank = groundBank(finishOf(high < -1 ? -1 : high));
    final m = groundSideMaterial(d, bank);
    stepFinish[m] ??= _groundOr(d, bank, side: true);
    final mb = steps[m] ??= MeshBuilder();
    final metres = stepFinish[m]!.metres;
    // (It faces the lower side: +z or +x when the cell before is higher.
    // Its start is where du runs from: du × up is its facing.)
    final forward = aHigh;
    // (du × up faces +z when du runs +x, but faces +x when du runs -z.)
    final (s0, s1) = forward == alongX ? (from, to) : (to, from);
    final (q0x, q0z) = at(s0);
    final (q1x, q1z) = at(s1);
    final top0 = math.max(heightOf(a, q0x, q0z), heightOf(b, q0x, q0z));
    final bot0 = math.min(heightOf(a, q0x, q0z), heightOf(b, q0x, q0z));
    final top1 = math.max(heightOf(a, q1x, q1z), heightOf(b, q1x, q1z));
    final bot1 = math.min(heightOf(a, q1x, q1z), heightOf(b, q1x, q1z));
    final x0 = q0x * c - hw, z0 = q0z * c - hd;
    final x1 = q1x * c - hw, z1 = q1z * c - hd;
    final (nx, nz) = alongX
        ? (0.0, forward ? 1.0 : -1.0)
        : (forward ? 1.0 : -1.0, 0.0);
    final u0 = (alongX ? x0 : z0) / metres;
    final du = (s1 - s0) * c / metres;
    final v0 = mb.vertex(x0, bot0, z0, nx, 0, nz, u0, 1 - bot0 / metres);
    final v1 = mb.vertex(x1, bot1, z1, nx, 0, nz, u0 + du, 1 - bot1 / metres);
    final v2 = mb.vertex(x0, top0, z0, nx, 0, nz, u0, 1 - top0 / metres);
    final v3 = mb.vertex(x1, top1, z1, nx, 0, nz, u0 + du, 1 - top1 / metres);
    if (top0 - bot0 > 1e-6) mb.triangle(v0, v1, v2);
    if (top1 - bot1 > 1e-6) mb.triangle(v1, v3, v2);
  }

  void scanLines(bool alongX) {
    final lines = alongX ? dp : w, along = alongX ? w : dp;
    for (var l = 0; l <= lines; l++) {
      int? start;
      var ka = -3, kb = -3;
      void flush(int end) {
        if (start != null) stepFace(alongX, l, start!, end, ka, kb);
        start = null;
      }

      for (var k = 0; k <= along; k++) {
        var a = -3, b = -3;
        if (k < along) {
          a = alongX ? ownerAt(k, l - 1) : ownerAt(l - 1, k);
          b = alongX ? ownerAt(k, l) : ownerAt(l, k);
        }
        final real = k < along && !(a == -2 && b == -2) && a != b;
        if (start != null &&
            (!real || a != ka || b != kb || k - start! >= maxRun)) {
          flush(k);
        }
        if (real && start == null) {
          start = k;
          ka = a;
          kb = b;
        }
      }
    }
  }

  if (d.areas.isNotEmpty) {
    scanLines(true);
    scanLines(false);
  }

  final parts = <RoomPart>[];
  for (final e in builders.entries) {
    final name = e.key == 'floor' ? 'floor' : 'ground_${e.key.substring(7)}';
    parts.add(
      RoomPart(name, mesh: e.value.build(), material: e.key, layer: -2),
    );
  }
  for (final e in steps.entries) {
    final id = e.key == 'floor' ? d.floor : e.key.substring(7);
    parts.add(
      RoomPart(
        'ground_steps_$id',
        mesh: e.value.build(),
        material: e.key,
        extras: {'ground': 'steps'},
      ),
    );
  }
  finishes.addAll(stepFinish);

  _pathParts(d, finishes, parts, only);
  final roadsides = <_Roadside>[];
  _streetParts(d, finishes, parts, roadsides, only);
  _trackParts(d, finishes, parts, only);
  _edgeParts(d, finishes, parts, roadsides, only);
  _buildingParts(d, finishes, parts, only);

  for (final e in finishes.entries) {
    if (e.key == 'floor') continue;
    textures[e.key] = (e.value, e.value.pixels());
  }
  return parts;
}

/// Each path of [d] as a part in [parts] (its finish added to
/// [finishes]).
void _pathParts(
  RoomDesign d,
  Map<String, RoomFinish> finishes,
  List<RoomPart> parts, [
  RoomRegion? only,
]) {
  const c = RoomDesign.cell;
  for (final p in d.paths) {
    if (!_pathNear(d, p, only)) continue;
    final m = groundMaterial(d, p.ground);
    final f = finishes[m] ??= _groundOr(d, p.ground);
    final whole = pathMesh(d, p, f.metres);
    if (whole == null) continue;
    // (A loose path stops at a road's edge: edge_build.dart.)
    final mesh = _pathOffRoads(d, p, whole);
    if (mesh.indices.isEmpty) continue;
    parts.add(
      RoomPart(
        'path_${p.id}',
        mesh: mesh,
        material: m,
        layer: -1,
        extras: {
          'path': p.id,
          'ground': p.ground,
          'width': p.width * c,
          'points': [
            for (final (x, z) in p.points)
              () {
                final (px, pz) = d.cellCentre(x, z);
                return [round4(px), round4(pz)];
              }(),
          ],
        },
      ),
    );
  }
}

/// Whether path [p] of [d] comes by [only] (null: always).
bool _pathNear(RoomDesign d, RoomPath p, RoomRegion? only) {
  if (only == null) return true;
  final at = only.grown(p.width * RoomDesign.cell + 4);
  for (var i = 0; i + 1 < p.points.length; i++) {
    final (ax, az) = d.cellCentre(p.points[i].$1, p.points[i].$2);
    final (bx, bz) = d.cellCentre(p.points[i + 1].$1, p.points[i + 1].$2);
    if (at.touches(ax, az, bx, bz)) return true;
  }
  return false;
}

/// Path [p] of [d] as a strip lying on the ground (null: too short):
/// through its points' middles, mitred at the turns, sampled every half
/// metre so it follows slopes and steps, the samples that add nothing
/// (the ground straight under them) left out. A path whose ground may
/// not bend ([RoomFinish.bends] false) is graded in straight pieces
/// (grade.dart) and sampled on each crease between them, so each piece
/// lies flat or on one slope. Its texture ([metres] a repeat) runs along
/// each straight piece of it, square to it, and is cut across at the
/// turns, as paving is; a loose path's ([looseGround]) lies as the land's
/// and its own frayed border's do (edge_build.dart), by where it is.
Mesh? pathMesh(RoomDesign d, RoomPath p, double metres) {
  final pts = [for (final (x, z) in p.points) d.cellCentre(x, z)];
  if (pts.length < 2) return null;
  final half = p.width * RoomDesign.cell / 2;
  (double, double) unit(double x, double z) {
    final l = math.sqrt(x * x + z * z);
    return l < 1e-9 ? (0, 0) : (x / l, z / l);
  }

  // (Each point's side vector: the mitre of the two segments' rights.)
  final dirs = [
    for (var i = 0; i + 1 < pts.length; i++)
      unit(pts[i + 1].$1 - pts[i].$1, pts[i + 1].$2 - pts[i].$2),
  ];
  (double, double) right((double, double) f) => (-f.$2, f.$1);
  final sides = <(double, double)>[];
  for (var i = 0; i < pts.length; i++) {
    final a = right(dirs[math.max(0, i - 1)]);
    final b = right(dirs[math.min(dirs.length - 1, i)]);
    final (mx, mz) = unit(a.$1 + b.$1, a.$2 + b.$2);
    final k = 1 / math.max(0.35, mx * b.$1 + mz * b.$2);
    sides.add((mx * k, mz * k));
  }
  // (A path that may not bend: graded in straight pieces, grade.dart;
  // a sample on each crease between them, square across.)
  final graded = groundBends(p.ground) ? null : gradeNetOf(d).lineOf(p);
  final creases = graded?.breaks ?? const <double>[];
  // Samples: (x, z, side x, side z, length along, kept).
  final samples = <(double, double, double, double, double, bool)>[];
  // (The straight piece each sample starts or is on.)
  final piece = <int>[];
  var along = 0.0;
  for (var i = 0; i + 1 < pts.length; i++) {
    final (ax, az) = pts[i];
    final (bx, bz) = pts[i + 1];
    final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
    final n = math.max(1, (len / 0.5).ceil());
    final ts = <(double, bool)>[
      for (var j = 0; j < n; j++) (j / n, j == 0),
      for (final s in creases)
        if (s > along + 1e-6 && s < along + len - 1e-6)
          ((s - along) / len, true),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (t, must) in ts) {
      // (The side vector turns from one point's to the next's; on a
      // graded path square across between its points.)
      var sx = sides[i].$1 + (sides[i + 1].$1 - sides[i].$1) * t;
      var sz = sides[i].$2 + (sides[i + 1].$2 - sides[i].$2) * t;
      if (graded != null && t > 0) {
        (sx, sz) = right(dirs[i]);
      }
      samples.add((
        ax + (bx - ax) * t,
        az + (bz - az) * t,
        sx,
        sz,
        along + len * t,
        must,
      ));
      piece.add(i);
    }
    along += len;
  }
  final (lx, lz) = pts.last;
  samples.add((lx, lz, sides.last.$1, sides.last.$2, along, true));
  piece.add(dirs.length - 1);
  // Each sample's two edge points and their heights.
  final edges = [
    for (final (x, z, sx, sz, _, _) in samples)
      (
        x - sx * half,
        z - sz * half,
        groundHeight(d, x - sx * half, z - sz * half) + RoomPath.lift,
        x + sx * half,
        z + sz * half,
        groundHeight(d, x + sx * half, z + sz * half) + RoomPath.lift,
      ),
  ];
  // Keep the turns and the ends, and a sample wherever leaving it out
  // would lift the strip off the ground or sink it (a slope's foot, a
  // step).
  bool straight(int from, int to) {
    final l0 = samples[from].$5, l1 = samples[to].$5;
    for (var i = from + 1; i < to; i++) {
      final t = (samples[i].$5 - l0) / math.max(1e-9, l1 - l0);
      for (final k in const [2, 5]) {
        final h0 = k == 2 ? edges[from].$3 : edges[from].$6;
        final h1 = k == 2 ? edges[to].$3 : edges[to].$6;
        final h = k == 2 ? edges[i].$3 : edges[i].$6;
        if ((h0 + (h1 - h0) * t - h).abs() > 0.01) return false;
      }
    }
    return true;
  }

  final keep = <int>[0];
  for (var i = 1; i < samples.length; i++) {
    final must = i == samples.length - 1 || samples[i].$6;
    if (must || !straight(keep.last, i + 1)) keep.add(i);
  }
  final b = MeshBuilder();
  final loose = looseGround(p.ground);
  // Sample [i]'s two corners as the end or the start of piece [k].
  (int, int) corners(int i, int k) {
    final (x0, z0, h0, x1, z1, h1) = edges[i];
    if (loose) {
      return (
        b.vertex(x0, h0, z0, 0, 1, 0, x0 / metres, z0 / metres),
        b.vertex(x1, h1, z1, 0, 1, 0, x1 / metres, z1 / metres),
      );
    }
    // (How far along the piece each lies, and across: at a turn the two
    // sides are not as far.)
    final (_, _, sx, sz, at, _) = samples[i];
    final (fx, fz) = dirs[k];
    final (rx, rz) = right(dirs[k]);
    final on = (sx * fx + sz * fz) * half, by = (sx * rx + sz * rz) * half;
    return (
      b.vertex(
        x0,
        h0,
        z0,
        0,
        1,
        0,
        (half - by) / metres,
        1 - (at - on) / metres,
      ),
      b.vertex(
        x1,
        h1,
        z1,
        0,
        1,
        0,
        (half + by) / metres,
        1 - (at + on) / metres,
      ),
    );
  }

  int? prevL, prevR;
  for (final i in keep) {
    // (A turn's sample ends one piece and starts the next.)
    final before = i == 0 ? 0 : piece[i - 1];
    var (l, r) = corners(i, before);
    if (prevL != null) {
      // (Up: (left, right, next left) as a floor's (o, o + du, o + dv).)
      b.triangle(prevL, prevR!, l);
      b.triangle(prevR, r, l);
    }
    if (!loose && piece[i] != before) {
      final (ax, az) = dirs[before];
      final (bx, bz) = dirs[piece[i]];
      if ((ax * bz - az * bx).abs() > 1e-6) (l, r) = corners(i, piece[i]);
    }
    prevL = l;
    prevR = r;
  }
  return b.build();
}
