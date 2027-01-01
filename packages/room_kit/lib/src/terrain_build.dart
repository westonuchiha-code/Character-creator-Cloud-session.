part of 'build.dart';

/// How a terrain (terrain.dart) is built: its ground cut in chunks of
/// [terrainChunk] squares a side, each ground's in one part, drawn with
/// that ground's varied sheet (ground_variety.dart: it repeats only
/// every 16 m or so). The squares a border between grounds runs in have
/// texels of their own ([terrainTexels] a metre, the grounds' own texel
/// size): each takes the ground that weighs most there, the weights
/// nudged texel by texel so the border frays into the other ground over
/// a metre or so (no blur: the ground stays banded pixel art) and never
/// runs straight. All of a block's ([terrainBlock]) lie on one picture,
/// one part ([_Blends]). Both read the sheets at the same place in the
/// world, so a square meets the next without a seam.
///
/// The old games' tricks for ground that is good to run round on: the
/// light per corner, plus a shade in each corner's colour (hollows a
/// little darker, and a broad, slow drift of tone so a big field is
/// never one even sheet); the terrain's edge closed with banks of earth
/// down to below its lowest point; and the fog (roomWalkFogRange).
const terrainChunk = 8, terrainTexels = 32;

/// How far (metres) a terrain's triangle sorts behind itself, into the
/// ground, in the Classic renderer (no depth buffer): the ground sorts
/// with what stands on it (RoomView), and this keeps a ground triangle
/// round a thing's foot behind the foot, while a hill in front still
/// draws over what is behind it. (The GPU renderer's depth buffer needs
/// none and ignores it.)
const terrainSortBack = 1.0;

/// The parts of [d]'s terrain: the grounds' parts ('floor' for the base
/// ground, `ground_ID` for the rest), each block's borders
/// (`terrain_I_J`, material `terrain:I_J`) and the banks round
/// the edge ('terrain_edge'). Adds the pictures it uses to [textures]
/// (all but the base ground's 'floor'). [only]: just its chunks.
List<RoomPart> _terrainParts(
  RoomDesign d,
  RoomTerrain t,
  Map<String, (RoomFinish, Uint32List)> textures, [
  RoomRegion? only,
]) {
  final (ids, w) = _weights[d.land] ??= _groundWeights(d, t);
  final nx = t.nx, nz = t.nz;
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final finishes = [for (final id in ids) _groundOr(d, id)];
  final sheets = [for (final f in finishes) f.pixels()];

  // Each point: where it is, its normal, its shade.
  // (The land as graded: cut and filled under streets and paved paths.)
  // (And levelled where painted in a ground that may not bend, and
  // under buildings: their pads.)
  final graded =
      d.waters.isNotEmpty ||
      d.streets.isNotEmpty ||
      d.paths.isNotEmpty ||
      levelledPatches(d).isNotEmpty ||
      buildingPadsOf(d).isNotEmpty;
  // (Which chunks, and their points: all of them, or [only]'s.)
  int chunk(double at, double size, int most, {required bool end}) =>
      (end ? (at / size - 1e-6).ceil() : (at / size + 1e-6).floor()).clamp(
        0,
        most,
      );
  final cx = ((nx - 1) / terrainChunk).ceil(),
      cz = ((nz - 1) / terrainChunk).ceil();
  final r = only ?? RoomRegion.of(d);
  final ci0 = chunk(r.x0 + hw, terrainChunk * sx, cx, end: false);
  final ci1 = chunk(r.x1 + hw, terrainChunk * sx, cx, end: true);
  final cj0 = chunk(r.z0 + hd, terrainChunk * sz, cz, end: false);
  final cj1 = chunk(r.z1 + hd, terrainChunk * sz, cz, end: true);
  final pi0 = ci0 * terrainChunk, pi1 = math.min(nx - 1, ci1 * terrainChunk);
  final pj0 = cj0 * terrainChunk, pj1 = math.min(nz - 1, cj1 * terrainChunk);
  final row = math.max(0, pi1 - pi0 + 1);
  final rows = math.max(0, pj1 - pj0 + 1), np = row * rows;
  int at(int i, int j) => (j - pj0) * row + i - pi0;
  // (The land at each of them and two round: each asked for once.)
  final hi0 = math.max(0, pi0 - 2), hi1 = math.min(nx - 1, pi1 + 2);
  final hj0 = math.max(0, pj0 - 2), hj1 = math.min(nz - 1, pj1 + 2);
  final wide = math.max(0, hi1 - hi0 + 1), deep = math.max(0, hj1 - hj0 + 1);
  final heights = Float64List(wide * deep);
  for (var j = hj0, k = 0; j <= hj1; j++) {
    for (var i = hi0; i <= hi1; i++) {
      heights[k++] = graded
          ? soilAtGrid(d, i / (nx - 1) * d.width, j / (nz - 1) * d.depth)
          : t.at(i, j);
    }
  }
  double h(int i, int j) {
    final a = i < 0 ? 0 : (i >= nx ? nx - 1 : i);
    final b = j < 0 ? 0 : (j >= nz ? nz - 1 : j);
    return heights[(b - hj0) * wide + a - hi0];
  }

  final pos = Float32List(np * 3), nor = Float32List(np * 3);
  final shade = Uint32List(np);
  for (var j = pj0; j <= pj1; j++) {
    for (var i = pi0; i <= pi1; i++) {
      final p = at(i, j);
      final y = h(i, j);
      pos
        ..[p * 3] = i * sx - hw
        ..[p * 3 + 1] = y
        ..[p * 3 + 2] = j * sz - hd;
      final ddx = (h(i + 1, j) - h(i - 1, j)) / (2 * sx);
      final ddz = (h(i, j + 1) - h(i, j - 1)) / (2 * sz);
      final l = math.sqrt(ddx * ddx + 1 + ddz * ddz);
      nor
        ..[p * 3] = -ddx / l
        ..[p * 3 + 1] = 1 / l
        ..[p * 3 + 2] = -ddz / l;
      // (A hollow: lower than the ground round it, a little darker; and
      // the field's slow drift of tone.)
      var round = 0.0;
      for (final (a, b) in const [
        (-2, 0),
        (2, 0),
        (0, -2),
        (0, 2),
        (-1, -1),
        (1, 1),
        (-1, 1),
        (1, -1),
      ]) {
        round += h(i + a, j + b);
      }
      final hollow = (round / 8 - y).clamp(0.0, 0.5);
      final drift = _terrainNoise(pos[p * 3] / 11, pos[p * 3 + 2] / 11, 5);
      final k = ((0.95 + (drift - 0.5) * 0.1) * (1 - hollow * 0.3)).clamp(
        0.0,
        1.0,
      );
      final v = (255 * k).round();
      shade[p] = 0xFF000000 | v << 16 | v << 8 | v;
    }
  }

  final hide = _landHidden(d);
  // (Graded land bends faster than the 1 m points follow (a pad's bank,
  // two pads close together): those squares are cut finer, so the land
  // drawn is the ground's height everywhere, not only at the points.)
  // (In a big area some are drawn several as one: [FineLand.size].)
  final fine = terrainGraded(d) || d.limits.big ? fineLandOf(d) : null;
  final tops = <int, _TerrainMesh>{};
  final blends = _Blends(d, t, w, finishes, sheets);
  final parts = <RoomPart>[];
  for (var cj = cj0; cj < cj1; cj++) {
    for (var ci = ci0; ci < ci1; ci++) {
      final i0 = ci * terrainChunk, j0 = cj * terrainChunk;
      final i1 = math.min(nx - 1, i0 + terrainChunk);
      final j1 = math.min(nz - 1, j0 + terrainChunk);
      // (All one ground: its weight full at every point of the chunk.)
      int? pure;
      for (var l = 0; l < ids.length && pure == null; l++) {
        var all = true;
        for (var j = j0; j <= j1 && all; j++) {
          for (var i = i0; i <= i1 && all; i++) {
            if (w[l][j * nx + i] < 255) all = false;
          }
        }
        if (all) pure = l;
      }
      void plain(int l, int i0, int j0, int i1, int j1) {
        final f = finishes[l];
        (tops[l] ??= _TerrainMesh()).squares(
          pos,
          nor,
          shade,
          at,
          i0,
          i1,
          j0,
          j1,
          (p) {
            final x = pos[p * 3], z = pos[p * 3 + 2];
            return (x / f.metres, z / f.metres);
          },
          hide,
          fine,
        );
      }

      if (pure != null) {
        plain(pure, i0, j0, i1, j1);
        continue;
      }
      // (Grounds meet in it: its squares that still show one ground are
      // that ground's; the rest are their block's, below.)
      for (final (l, a0, b0, a1, b1) in blends.rectangles(
        i0,
        j0,
        i1,
        j1,
        fine,
        (i, j, n) => blends.plainAt(i, j, n),
      )) {
        plain(l, a0, b0, a1, b1);
      }
    }
  }
  // Where grounds meet: each block's border squares, on its one picture.
  for (var bj = cj0 * terrainChunk ~/ blends.side; ; bj++) {
    if (bj * blends.side >= pj1) break;
    for (var bi = ci0 * terrainChunk ~/ blends.side; ; bi++) {
      if (bi * blends.side >= pi1) break;
      final b = blends.block(bi, bj, hide, fine);
      if (b == null) continue;
      final m = _TerrainMesh();
      for (final r in b.pieces) {
        // (Only what is built of it.)
        final i0 = math.max(r.i0, pi0), i1 = math.min(r.i1, pi1);
        final j0 = math.max(r.j0, pj0), j1 = math.min(r.j1, pj1);
        if (i0 >= i1 || j0 >= j1) continue;
        m.squares(
          pos,
          nor,
          shade,
          at,
          i0,
          i1,
          j0,
          j1,
          (p) {
            final i = p % row + pi0, j = p ~/ row + pj0;
            return (
              (r.u + (i - r.i0) * terrainTexels) / b.size,
              (r.v + (j - r.j0) * terrainTexels) / b.size,
            );
          },
          hide,
          fine,
        );
      }
      if (m._i.isEmpty) continue;
      final px = blends.picture(b);
      final name = 'terrain:${bi}_$bj';
      textures[name] = (
        RoomFinish(
          'terrain_${bi}_$bj',
          'Terrain',
          const {FinishUse.floor},
          finishes[b.grounds.first].colour,
          (_) {},
          metres: b.size / terrainTexels,
          size: b.size,
          source: () => px,
          // (The terrain's own blend: it follows the land.)
          bends: true,
        ),
        px,
      );
      parts.add(
        RoomPart(
          'terrain_${bi}_$bj',
          mesh: m.build(sortBack: terrainSortBack),
          material: name,
          layer: -2,
          extras: {
            'ground': [for (final l in b.grounds) ids[l]],
          },
        ),
      );
    }
  }
  for (final e in tops.entries) {
    final id = ids[e.key];
    final mat = groundMaterial(d, id);
    if (mat != 'floor') textures[mat] = (finishes[e.key], sheets[e.key]);
    parts.insert(
      0,
      RoomPart(
        mat == 'floor' ? 'floor' : 'ground_$id',
        mesh: e.value.build(sortBack: terrainSortBack),
        material: mat,
        layer: -2,
        extras: {'ground': id},
      ),
    );
  }
  if (!tops.containsKey(0)) {
    // (The base ground's part is always there: it is the room's 'floor'.)
    parts.insert(
      0,
      RoomPart(
        'floor',
        mesh: MeshBuilder().build(),
        material: 'floor',
        layer: -2,
      ),
    );
  }

  // The banks round the edge, down to below the lowest point.
  final (lo, _) = t.span;
  final under = math.min(0.0, lo) - 1;
  final bank = groundBank(d.floor);
  final bf = _groundOr(d, bank, side: true);
  final edge = _TerrainMesh();
  // (Where the sea goes on past the edge: only what stands over it.)
  final coast = _SeaRim.of(d);
  void side(List<int> points, double nxv, double nzv) {
    // (Points along the edge, in an order whose faces look out.)
    for (var k = 0; k + 1 < points.length; k++) {
      final a = points[k], b = points[k + 1];
      double u(int p) => (nzv != 0 ? pos[p * 3] : pos[p * 3 + 2]) / bf.metres;
      final ya = pos[a * 3 + 1], yb = pos[b * 3 + 1];
      final s = edge._n;
      const dark = 0xFFB4B4B4;
      var bottom = under;
      if (coast != null &&
          coast.inland(
                (pos[a * 3] + pos[b * 3]) / 2 + nxv,
                (pos[a * 3 + 2] + pos[b * 3 + 2]) / 2 + nzv,
              ) <
              0) {
        if (ya <= coast.level && yb <= coast.level) continue;
        bottom = math.min(coast.level, math.min(ya, yb)) - 0.05;
      }
      edge
        .._vert(
          pos[a * 3],
          ya,
          pos[a * 3 + 2],
          nxv,
          0,
          nzv,
          u(a),
          -ya / bf.metres,
          dark,
        )
        .._vert(
          pos[b * 3],
          yb,
          pos[b * 3 + 2],
          nxv,
          0,
          nzv,
          u(b),
          -yb / bf.metres,
          dark,
        )
        .._vert(
          pos[a * 3],
          bottom,
          pos[a * 3 + 2],
          nxv,
          0,
          nzv,
          u(a),
          -bottom / bf.metres,
          dark,
        )
        .._vert(
          pos[b * 3],
          bottom,
          pos[b * 3 + 2],
          nxv,
          0,
          nzv,
          u(b),
          -bottom / bf.metres,
          dark,
        );
      edge._tri(s, s + 2, s + 1);
      edge._tri(s + 1, s + 2, s + 3);
    }
  }

  // (Each run goes the way that keeps its faces outward: checked by the
  // triangle's own normal in the test.)
  if (pj0 == 0) side([for (var i = pi1; i >= pi0; i--) at(i, 0)], 0, -1);
  if (pj1 == nz - 1) side([for (var i = pi0; i <= pi1; i++) at(i, pj1)], 0, 1);
  if (pi0 == 0) side([for (var j = pj0; j <= pj1; j++) at(0, j)], -1, 0);
  if (pi1 == nx - 1) side([for (var j = pj1; j >= pj0; j--) at(pi1, j)], 1, 0);
  final bm = groundSideMaterial(d, bank);
  if (bm != 'floor') textures[bm] = (bf, bf.pixels());
  parts.add(
    RoomPart(
      'terrain_edge',
      mesh: edge.build(),
      material: bm,
      extras: const {'ground': 'edge'},
    ),
  );
  parts.addAll(_waterParts(d, t, textures, only));
  // (The sea past the area's edge: with a region, the one at the area's
  // back left corner alone has it, whole: a world's first tile.)
  if (only == null || only.x0 <= -d.widthM / 2 && only.z0 <= -d.depthM / 2) {
    parts.addAll(_seaParts(d, textures));
  }
  return parts;
}

final _weights = Expando<(List<String>, List<Uint8List>)>();

/// The grounds of terrain [t] (the base first) and how much of each lies
/// at each of its points (0..255), its waters' shores painted out.
(List<String>, List<Uint8List>) _groundWeights(RoomDesign d, RoomTerrain t) {
  final nx = t.nx, nz = t.nz, np = nx * nz;
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  // The grounds, each once (the base first), and each point's weights.
  final ids = <String>[d.floor];
  final layerOf = <int>[];
  for (final g in t.grounds) {
    var k = ids.indexOf(g);
    if (k < 0) {
      ids.add(g);
      k = ids.length - 1;
    }
    layerOf.add(k);
  }
  final w = List.generate(ids.length, (_) => Uint8List(np));
  for (var p = 0; p < np; p++) {
    var rest = 255;
    for (var l = 0; l < t.grounds.length; l++) {
      final v = t.paint[l * np + p];
      w[layerOf[l]][p] = math.min(255, w[layerOf[l]][p] + v);
      rest -= v;
    }
    w[0][p] = math.min(255, w[0][p] + math.max(0, rest));
  }
  // (Each water's shore painted out from its edge, over the paint, in
  // its shore's ground, then its wet band over that: water.dart.)
  for (final (ws, shore, beach) in [
    for (final ws in waterShapesOf(d)) ...[
      (ws, ws.water.shore, ws.water.beach),
      (ws, RoomWater.wetGround, ws.water.wet),
    ],
  ]) {
    if (shore.isEmpty || beach <= 0) continue;
    var k = ids.indexOf(shore);
    if (k < 0) {
      ids.add(shore);
      w.add(Uint8List(np));
      k = ids.length - 1;
    }
    final i0 = math.max(0, ((ws.x0 + hw) / sx).floor());
    final i1 = math.min(nx - 1, ((ws.x1 + hw) / sx).ceil());
    final j0 = math.max(0, ((ws.z0 + hd) / sz).floor());
    final j1 = math.min(nz - 1, ((ws.z1 + hd) / sz).ceil());
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        final p = j * nx + i;
        final o = ws.at(i * sx - hw, j * sz - hd).$1;
        final v = ((beach + 0.5 - o) / 1.0).clamp(0.0, 1.0);
        final target = (v * 255).round();
        if (target <= w[k][p]) continue;
        // (The other grounds share what is left as they did.)
        final others = 255 - w[k][p], rest = 255 - target;
        for (var l = 0; l < w.length; l++) {
          if (l == k) continue;
          w[l][p] = others <= 0 ? 0 : (w[l][p] * rest / others).round();
        }
        w[k][p] = target;
      }
    }
  }
  return (ids, w);
}

/// [d]'s lakes and rivers (water.dart): each a part `water_<id>`, its
/// surface over the terrain's squares where the land drawn lies under
/// it (cut along the shore), tinted darker where deeper, in material
/// `water:rrggbb` (the owner's ripple photo in its colour).
List<RoomPart> _waterParts(
  RoomDesign d,
  RoomTerrain t,
  Map<String, (RoomFinish, Uint32List)> textures, [
  RoomRegion? only,
]) {
  final shapes = waterShapesOf(d);
  if (shapes.isEmpty) return const [];
  final nx = t.nx, nz = t.nz;
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final fine = fineLandOf(d);
  final parts = <RoomPart>[];
  for (final ws in shapes) {
    final w = ws.water;
    if (only != null && !only.touches(ws.x0, ws.z0, ws.x1, ws.z1)) continue;
    // (Frozen over: ice in its colour, material `water:ice_rrggbb`.)
    final f = w.frozen ? iceFinish(w.colour) : waterFinish(w.colour);
    final name = w.frozen ? 'water:${f.id}' : 'water:${f.id.substring(6)}';
    textures[name] = (f, f.pixels());
    final b = only == null
        ? RoomRegion(ws.x0, ws.z0, ws.x1, ws.z1)
        : RoomRegion(
            math.max(ws.x0, only.x0),
            math.max(ws.z0, only.z0),
            math.min(ws.x1, only.x1),
            math.min(ws.z1, only.z1),
          );
    var i0 = math.max(0, ((b.x0 + hw) / sx).floor());
    var i1 = math.min(nx - 1, ((b.x1 + hw) / sx).ceil());
    var j0 = math.max(0, ((b.z0 + hd) / sz).floor());
    var j1 = math.min(nz - 1, ((b.z1 + hd) / sz).ceil());
    if (i1 <= i0 || j1 <= j0) continue;
    if (w.kind == WaterKind.sea) {
      // (Whole pieces of it, the same ones whatever region is built.)
      const n = _SeaSquares.size;
      i0 = i0 ~/ n * n;
      j0 = j0 ~/ n * n;
      i1 = math.min(nx - 1, (i1 + n - 1) ~/ n * n);
      j1 = math.min(nz - 1, (j1 + n - 1) ~/ n * n);
    }
    final m = _TerrainMesh();
    final cols = i1 - i0 + 1;
    // (A sea lies over the whole area: only the points of squares it
    // reaches; its deep, even water in bigger pieces.)
    final sea = w.kind == WaterKind.sea ? _SeaSquares(ws, fine) : null;
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        if (sea != null && !sea.near(i, j)) {
          m._vert(0, 0, 0, 0, 1, 0, 0, 0, 0);
          continue;
        }
        final x = i * sx - hw, z = j * sz - hd;
        final level = ws.levelAt(x, z);
        // (Darker where deeper: the bed showing through.)
        final deep = (level - fine.heightAt(x, z)).clamp(0.0, 3.0);
        final v = (255 * (1.0 - deep * 0.12)).round();
        m._vert(
          x,
          level,
          z,
          0,
          1,
          0,
          x / f.metres,
          z / f.metres,
          0xFF000000 | v << 16 | v << 8 | v,
        );
      }
    }
    // (Not where the land drawn stands over it, nor past its banks.)
    double dry(double x, double z) => math.max(
      fine.heightAt(x, z) - ws.levelAt(x, z),
      ws.at(x, z).$1 - ws.bank,
    );
    for (var j = 0; j < j1 - j0; j++) {
      for (var i = 0; i < i1 - i0; i++) {
        final a = j * cols + i, b = a + 1, c = a + cols, e = c + 1;
        if (sea != null) {
          if (!sea.reached(i0 + i, j0 + j)) continue;
          const n = _SeaSquares.size;
          final bi = (i0 + i) ~/ n, bj = (j0 + j) ~/ n;
          if (sea.whole(bi, bj)) {
            if (i % n == 0 && j % n == 0) {
              // (A fan from its middle: every point along a side it has
              // to a cut one, only the corners to another whole one.)
              final ring = [
                for (var k = 0; k < n; k++)
                  if (k == 0 || !sea.whole(bi, bj - 1)) a + k,
                for (var k = 0; k < n; k++)
                  if (k == 0 || !sea.whole(bi + 1, bj)) a + n + k * cols,
                for (var k = n; k > 0; k--)
                  if (k == n || !sea.whole(bi, bj + 1)) a + n * cols + k,
                for (var k = n; k > 0; k--)
                  if (k == n || !sea.whole(bi - 1, bj)) a + k * cols,
              ];
              final mid = a + (n ~/ 2) * cols + n ~/ 2;
              for (var k = 0; k < ring.length; k++) {
                m._tri(mid, ring[(k + 1) % ring.length], ring[k]);
              }
            }
            continue;
          }
        }
        // (Each triangle clipped whole, not split: its sides stay shared
        // with its neighbours', so no hairline gap opens on the water.)
        m
          .._cut(c, e, a, dry, depth: 0)
          .._cut(e, b, a, dry, depth: 0);
      }
    }
    final ws0 = ws.levels;
    parts.add(
      RoomPart(
        'water_${w.id}',
        mesh: m.build(sortBack: terrainSortBack),
        material: name,
        layer: -2,
        extras: {
          'water': w.toJson(),
          'surface': [for (final l in ws0) (l * 1000).round() / 1000],
          if (w.kind == WaterKind.lake)
            'outline': [
              for (final (x, z) in ws.outline())
                [(x * 1000).round() / 1000, (z * 1000).round() / 1000],
            ],
        },
      ),
    );
    // (No surf on ice.)
    if (w.foam && !w.frozen) parts.add(_foamPart(ws, textures, only));
  }
  return parts;
}

/// Which of the terrain's squares a sea lies on ([_waterParts]).
class _SeaSquares {
  _SeaSquares(this.ws, this.fine)
    : _whole = Int8List((fine.nx ~/ size + 1) * (fine.nz ~/ size + 1));
  final WaterShape ws;
  final FineLand fine;

  /// Squares a side of a bigger piece of its water.
  static const size = 8;

  // (0: not looked at yet, 1: whole, -1: not.)
  final Int8List _whole;

  double _off(int i, int j) =>
      ws.at(i * fine.sx - fine.hw, j * fine.sz - fine.hd).$1;

  /// Whether any of square ([i], [j]) is no farther from its water than
  /// its banks.
  bool reached(int i, int j) =>
      _off(i, j) <= ws.bank ||
      _off(i + 1, j) <= ws.bank ||
      _off(i, j + 1) <= ws.bank ||
      _off(i + 1, j + 1) <= ws.bank;

  /// Whether point ([i], [j]) is a corner of such a square.
  bool near(int i, int j) {
    for (var b = math.max(0, j - 1); b <= math.min(fine.nz - 1, j + 1); b++) {
      for (var a = math.max(0, i - 1); a <= math.min(fine.nx - 1, i + 1); a++) {
        if (_off(a, b) <= ws.bank) return true;
      }
    }
    return false;
  }

  /// Whether the piece ([bi], [bj]) is all water, its bed as even as its
  /// corners and its middle show it.
  bool whole(int bi, int bj) {
    if (bi < 0 || bj < 0) return false;
    if ((bi + 1) * size >= fine.nx || (bj + 1) * size >= fine.nz) return false;
    final at = bj * (fine.nx ~/ size + 1) + bi;
    if (_whole[at] == 0) _whole[at] = _look(bi, bj) ? 1 : -1;
    return _whole[at] == 1;
  }

  bool _look(int bi, int bj) {
    final i0 = bi * size, j0 = bj * size, level = ws.levels.first;
    // (How deep it is at a point, as deep as its shade shows.)
    double deep(int i, int j) =>
        level -
        fine.heightAt(
          (i0 + i) * fine.sx - fine.hw,
          (j0 + j) * fine.sz - fine.hd,
        );
    double shown(int i, int j) => deep(i, j).clamp(0.0, 3.0);
    const h = size ~/ 2;
    final mid = shown(h, h);
    final corner = [
      shown(0, 0),
      shown(size, 0),
      shown(0, size),
      shown(size, size),
    ];
    for (var j = 0; j <= size; j++) {
      for (var i = 0; i <= size; i++) {
        if (deep(i, j) < 0.1 || _off(i0 + i, j0 + j) > -0.1) return false;
        if (i < size && j < size && fine.cut(i0 + i, j0 + j)) return false;
        // (On the fan: between the middle and the side it lies toward.)
        final u = (i - h) / h, v = (j - h) / h;
        final r = math.max(u.abs(), v.abs());
        var on = mid;
        if (r > 0) {
          final x = (u / r + 1) / 2, z = (v / r + 1) / 2;
          final side =
              (corner[0] * (1 - x) + corner[1] * x) * (1 - z) +
              (corner[2] * (1 - x) + corner[3] * x) * z;
          on = mid + (side - mid) * r;
        }
        if ((shown(i, j) - on).abs() > 0.12) return false;
      }
    }
    return true;
  }
}

/// A water's surf foam ([RoomWater.foam]): a band lying 2 cm over its
/// surface along every run of its edge, from a little under the shore
/// (the land rising from the water hides that side, so the foam meets
/// the shore exactly where the water does) out over the water, its outer
/// side scalloped so it never runs as a drawn line. Part `foam_<id>`,
/// material `foam:rrggbb` (foamFinish: thick at the shore, lace outward).
RoomPart _foamPart(
  WaterShape ws,
  Map<String, (RoomFinish, Uint32List)> textures, [
  RoomRegion? only,
]) {
  final w = ws.water;
  final f = foamFinish(w.colour);
  final name = 'foam:${f.id.substring(5)}';
  textures[name] = (f, f.pixels());
  final m = _TerrainMesh();
  // (Its own wobble, the same each time for the water's id.)
  final seed = w.id.codeUnits.fold(3, (h, c) => (h * 31 + c) & 0xFFF) / 0xFFF;
  void tri(int a, int b, int c) {
    // (Facing up.)
    double p(int i, int k) => m._p[i * 3 + k];
    final ux = p(b, 0) - p(a, 0), uz = p(b, 2) - p(a, 2);
    final vx = p(c, 0) - p(a, 0), vz = p(c, 2) - p(a, 2);
    if (uz * vx - ux * vz >= 0) {
      m._tri(a, b, c);
    } else {
      m._tri(a, c, b);
    }
  }

  for (final run in ws.edgeRuns(0.5)) {
    if (run.length < 2) continue;
    final first = m._n;
    for (final e in run) {
      final s = e.along;
      final out =
          RoomWater.foamWidth *
          (0.72 +
              0.16 * math.sin(s * 1.7 + seed * 6.3) +
              0.12 * math.sin(s * 4.1 + seed * 2.1));
      final y = e.level + 0.02;
      // (The shore side, then the open water's; v kept off the tile's
      // edges, so its far rows never bleed in round the wrap.)
      m
        .._vert(
          e.x + e.nx * 0.3,
          y,
          e.z + e.nz * 0.3,
          0,
          1,
          0,
          s / f.metres,
          0.03,
          0xFFFFFFFF,
        )
        .._vert(
          e.x - e.nx * out,
          y,
          e.z - e.nz * out,
          0,
          1,
          0,
          s / f.metres,
          0.97,
          0xFFFFFFFF,
        );
    }
    for (var k = 0; k + 1 < run.length; k++) {
      final a = first + k * 2;
      final p = run[k], q = run[k + 1];
      if (only != null && !only.grown(2).touches(p.x, p.z, q.x, q.z)) continue;
      tri(a, a + 1, a + 2);
      tri(a + 2, a + 1, a + 3);
    }
  }
  return RoomPart(
    'foam_${w.id}',
    mesh: m.build(sortBack: terrainSortBack * 0.5),
    material: name,
    layer: -2,
    extras: {'foam': w.id, 'width': RoomWater.foamWidth},
  );
}

/// The most squares a side one picture of borders covers: a world's
/// tile (worldTileSize), counted from the area's back left corner, so a
/// tile has one. An area up to 100 m a side has one for all of it.
const terrainBlock = 96;

/// The texels round each piece of a block's picture: the ground as it
/// goes on past the piece, so neither smooth texels nor their smaller
/// copies (three of them) take anything from the piece beside it.
const terrainGutter = 4;

/// The biggest rectangles of one value in [of] over squares [i0]..[i1]
/// by [j0]..[j1], each square in one of them (null: in none), in the
/// order of their back left squares.
Iterable<(int, int, int, int, int)> _rectangles(
  int i0,
  int j0,
  int i1,
  int j1,
  int? Function(int i, int j) of,
) sync* {
  final w = i1 - i0, h = j1 - j0;
  final left = List<int?>.filled(w * h, null);
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      left[j * w + i] = of(i0 + i, j0 + j);
    }
  }
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      final v = left[j * w + i];
      if (v == null) continue;
      bool all(int a0, int b0, int a1, int b1) {
        for (var b = b0; b < b1; b++) {
          for (var a = a0; a < a1; a++) {
            if (left[b * w + a] != v) return false;
          }
        }
        return true;
      }

      // (As wide as it goes, then as deep; or the other way about.)
      var a1 = i + 1, b1 = j + 1, a2 = i + 1, b2 = j + 1;
      while (a1 < w && all(a1, j, a1 + 1, j + 1)) {
        a1++;
      }
      while (b1 < h && all(i, b1, a1, b1 + 1)) {
        b1++;
      }
      while (b2 < h && all(i, b2, i + 1, b2 + 1)) {
        b2++;
      }
      while (a2 < w && all(a2, j, a2 + 1, b2)) {
        a2++;
      }
      if ((a2 - i) * (b2 - j) > (a1 - i) * (b1 - j)) (a1, b1) = (a2, b2);
      for (var b = j; b < b1; b++) {
        left.fillRange(b * w + i, b * w + a1, null);
      }
      yield (v, i0 + i, j0 + j, i0 + a1, j0 + b1);
    }
  }
}

/// A piece of a block's picture: squares [i0]..[i1] by [j0]..[j1] of the
/// land, their back left corner at texel ([u], [v]).
class _BlendPiece {
  _BlendPiece(this.i0, this.j0, this.i1, this.j1);
  final int i0, j0, i1, j1;
  int u = 0, v = 0;

  /// Its texels across and down, its gutters too.
  int get wide => (i1 - i0) * terrainTexels + 2 * terrainGutter;
  int get deep => (j1 - j0) * terrainTexels + 2 * terrainGutter;
}

/// A block's border squares: its picture's pieces, side ([size] texels)
/// and grounds.
class _BlendBlock {
  _BlendBlock(this.pieces, this.size, this.grounds);
  final List<_BlendPiece> pieces;
  final int size;
  final List<int> grounds;
}

/// Where a terrain's grounds meet, square by square. A border is only a
/// metre or two wide: a square that shows one ground in every texel is
/// drawn with that ground's own sheet, and only the others have texels
/// of their own, a block's together on one picture.
class _Blends {
  _Blends(this.d, this.t, this.w, this.finishes, this.sheets)
    : side = math.max(t.nx, t.nz) - 1 <= RoomDesign.areaSize * RoomDesign.cell
          ? math.max(1, math.max(t.nx, t.nz) - 1)
          : terrainBlock,
      _key =
          '${[for (final f in finishes) f.id].join(',')}|${d.realistic}'
          '|${d.widthM},${d.depthM},${t.nx},${t.nz}|';

  final RoomDesign d;
  final RoomTerrain t;

  /// Each ground's weight at each point; the grounds; their sheets.
  final List<Uint8List> w;
  final List<RoomFinish> finishes;
  final List<Uint32List> sheets;

  /// Squares a block has a side.
  final int side;
  final String _key;

  /// The most the noise moves two grounds' weights apart.
  static const _most = 0.75;

  /// [_rectangles] of the land's pieces: those of several squares
  /// ([FineLand.size]) whole and together, then the single squares, each
  /// as [of] says of the piece of n squares a side from (i, j).
  Iterable<(int, int, int, int, int)> rectangles(
    int i0,
    int j0,
    int i1,
    int j1,
    FineLand? fine,
    int? Function(int i, int j, int n) of,
  ) sync* {
    for (final n in [
      if (fine != null) ...FineLand.coarse.map((c) => c.$1),
      1,
    ]) {
      for (final (l, a0, b0, a1, b1) in _rectangles(
        i0 ~/ n,
        j0 ~/ n,
        i1 ~/ n,
        j1 ~/ n,
        (a, b) =>
            (fine?.size(a * n, b * n) ?? 1) == n ? of(a * n, b * n, n) : null,
      )) {
        yield (l, a0 * n, b0 * n, a1 * n, b1 * n);
      }
    }
  }

  /// The one ground the [n] squares a side from ([i], [j]) show, or null
  /// where a border runs in them.
  int? plainAt(int i, int j, [int n = 1]) {
    final at = [
      for (var b = 0; b <= n; b++)
        for (var a = 0; a <= n; a++) (j + b) * t.nx + i + a,
    ];
    for (var l = 0; l < w.length; l++) {
      // (It weighs more than any other by more than the noise moves them
      // apart: [_most].)
      var wins = true;
      for (var o = 0; o < w.length && wins; o++) {
        if (o == l) continue;
        for (final q in at) {
          if (w[l][q] - w[o][q] <= _most * 255) wins = false;
        }
      }
      if (wins) return l;
    }
    return null;
  }

  /// Block ([bi], [bj])'s borders (null: none), the squares [hide]
  /// leaves nothing of not counted. The whole block's, whatever part of
  /// it is being built, so its picture is always the same one.
  _BlendBlock? block(
    int bi,
    int bj,
    double Function(double x, double z)? hide,
    FineLand? fine,
  ) {
    final made = _blocks[d.land] ??= {};
    return made.putIfAbsent((bi, bj), () {
      final i1 = math.min(t.nx - 1, (bi + 1) * side);
      final j1 = math.min(t.nz - 1, (bj + 1) * side);
      final grounds = <int>{};
      final pieces = [
        for (final (_, a0, b0, a1, b1) in rectangles(
          bi * side,
          bj * side,
          i1,
          j1,
          fine,
          (i, j, n) {
            // (Nothing hides any of a piece of several squares.)
            if (plainAt(i, j, n) != null ||
                n == 1 && !_shows(i, j, hide, fine)) {
              return null;
            }
            for (var b = 0; b <= n; b++) {
              for (var a = 0; a <= n; a++) {
                for (var l = 0; l < w.length; l++) {
                  if (w[l][(j + b) * t.nx + i + a] > 0) grounds.add(l);
                }
              }
            }
            return 0;
          },
        ))
          _BlendPiece(a0, b0, a1, b1),
      ];
      if (pieces.isEmpty) return null;
      final cut = _shorter(pieces);
      return _BlendBlock(cut, _pack(cut), grounds.toList()..sort());
    });
  }

  static final _blocks = Expando<Map<(int, int), _BlendBlock?>>();

  /// Whether any of square ([i], [j]) is drawn ([hide]).
  bool _shows(
    int i,
    int j,
    double Function(double x, double z)? hide,
    FineLand? fine,
  ) {
    if (hide == null) return true;
    final sx = d.widthM / (t.nx - 1), sz = d.depthM / (t.nz - 1);
    final m = _TerrainMesh()
      ..squares(
        Float32List.fromList([
          for (final (a, b) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) ...[
            (i + a) * sx - d.widthM / 2,
            0,
            (j + b) * sz - d.depthM / 2,
          ],
        ]),
        Float32List(12),
        Uint32List(4),
        (a, b) => (b - j) * 2 + a - i,
        i,
        i + 1,
        j,
        j + 1,
        (_) => (0, 0),
        hide,
        fine,
      );
    return m._i.isNotEmpty;
  }

  /// The most squares of land a side drawn as one.
  static final _wholeLand = FineLand.coarse.fold(
    1,
    (a, c) => math.max(a, c.$1),
  );

  /// [pieces], those longer than the side of a square that holds them all
  /// cut in two until none is: one long strip of border (the edge of a
  /// wood) would else make the whole picture as wide as it is long, most
  /// of it empty.
  static List<_BlendPiece> _shorter(List<_BlendPiece> pieces) {
    var out = pieces;
    while (true) {
      final area = out.fold(0, (a, p) => a + p.wide * p.deep);
      final side = math.max(8 * terrainTexels, math.sqrt(area).ceil());
      final next = <_BlendPiece>[];
      // (Never through land drawn several squares as one.)
      int middle(int a, int b) =>
          ((a + b) / 2 / _wholeLand).round() * _wholeLand;
      for (final p in out) {
        if (p.wide > side && p.wide >= p.deep) {
          final m = middle(p.i0, p.i1);
          next
            ..add(_BlendPiece(p.i0, p.j0, m, p.j1))
            ..add(_BlendPiece(m, p.j0, p.i1, p.j1));
        } else if (p.deep > side) {
          final m = middle(p.j0, p.j1);
          next
            ..add(_BlendPiece(p.i0, p.j0, p.i1, m))
            ..add(_BlendPiece(p.i0, m, p.i1, p.j1));
        } else {
          next.add(p);
        }
      }
      if (next.length == out.length) return out;
      out = next;
    }
  }

  /// Lays [pieces] out on the smallest square picture they fit (steps of
  /// 64 texels: its smaller copies stay on the grounds' own texels), each
  /// where it reaches least far down, and returns the picture's side.
  static int _pack(List<_BlendPiece> pieces) {
    // (Every piece is a whole number of these across and down.)
    const step = 2 * terrainGutter;
    // (The deepest first, the widest, the longest either way: whichever
    // fits the smallest picture.)
    List<int> by(int Function(_BlendPiece p) size) =>
        [for (var k = 0; k < pieces.length; k++) k]..sort((a, b) {
          final p = pieces[a], q = pieces[b];
          final c = size(q) - size(p);
          if (c != 0) return c;
          final e = q.wide * q.deep - p.wide * p.deep;
          return e != 0 ? e : a - b;
        });
    final orders = [
      by((p) => p.deep),
      by((p) => p.wide),
      by((p) => math.max(p.wide, p.deep)),
    ];
    var area = 0, longest = 0;
    for (final p in pieces) {
      area += p.wide * p.deep;
      longest = math.max(longest, math.max(p.wide, p.deep));
    }
    var n = (math.max(longest, math.sqrt(area).ceil()) / 64).ceil() * 64;
    for (; ; n += 64) {
      for (final order in orders) {
        if (_fits(pieces, order, n, step)) return n;
      }
    }
  }

  /// Whether [pieces] fit a picture [n] texels a side, laid in [order].
  static bool _fits(
    List<_BlendPiece> pieces,
    List<int> order,
    int n,
    int step,
  ) {
    // (How far down each column is filled.)
    final down = List<int>.filled(n ~/ step, 0);
    for (final k in order) {
      final p = pieces[k];
      final across = p.wide ~/ step;
      var best = -1, top = n;
      for (var c = 0; c + across <= down.length; c++) {
        var y = 0;
        for (var i = c; i < c + across && y < top; i++) {
          y = math.max(y, down[i]);
        }
        if (y < top) {
          top = y;
          best = c;
        }
      }
      if (best < 0 || top + p.deep > n) return false;
      p
        ..u = best * step + terrainGutter
        ..v = top + terrainGutter;
      down.fillRange(best, best + across, top + p.deep);
    }
    return true;
  }

  /// Block [b]'s picture.
  Uint32List picture(_BlendBlock b) {
    const n = terrainTexels, g = terrainGutter;
    final size = b.size;
    final out = Uint32List(
      size * size,
    )..fillRange(0, size * size, 0xFF000000 | finishes[b.grounds.first].colour);
    for (final p in b.pieces) {
      final rows = (p.j1 - p.j0) * n, cols = (p.i1 - p.i0) * n;
      for (var j = p.j0 - 1; j <= p.j1; j++) {
        for (var i = p.i0 - 1; i <= p.i1; i++) {
          final s = texels(i, j);
          // (Its texels in the piece: all, or its gutter's.)
          final u = (i - p.i0) * n, v = (j - p.j0) * n;
          final c0 = math.max(0, -g - u), c1 = math.min(n, cols + g - u);
          final r0 = math.max(0, -g - v), r1 = math.min(n, rows + g - v);
          for (var r = r0; r < r1; r++) {
            final to = (p.v + v + r) * size + p.u + u;
            out.setRange(to + c0, to + c1, s, r * n + c0);
          }
        }
      }
    }
    fewColours[out] = true;
    return out;
  }

  /// Square ([i], [j])'s texels, [terrainTexels] a side, each the ground
  /// that weighs most there, the weights nudged (see [terrainChunk]).
  /// Past the area's edge: the ground there, going on.
  Uint32List texels(int i, int j) {
    const n = terrainTexels;
    final nx = t.nx, nz = t.nz;
    final pi0 = i.clamp(0, nx - 1), pi1 = (i + 1).clamp(0, nx - 1);
    final pj0 = j.clamp(0, nz - 1), pj1 = (j + 1).clamp(0, nz - 1);
    final p00 = pj0 * nx + pi0, p10 = pj0 * nx + pi1;
    final p01 = pj1 * nx + pi0, p11 = pj1 * nx + pi1;
    final key = StringBuffer('$_key$i,$j|');
    final used = <int>[];
    for (var l = 0; l < w.length; l++) {
      final o = w[l];
      for (final p in [p00, p10, p01, p11]) {
        key.writeCharCode(o[p] + 32);
      }
      if (o[p00] + o[p10] + o[p01] + o[p11] > 0) used.add(l);
    }
    final k = key.toString();
    final kept = _squareCache.remove(k);
    if (kept != null) return _squareCache[k] = kept;
    final out = Uint32List(n * n);
    final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
    for (var row = 0; row < n; row++) {
      final tz = (row + 0.5) / n;
      final z = (j + tz) * sz - d.depthM / 2;
      final gz = (z * n).floor();
      for (var col = 0; col < n; col++) {
        final tx = (col + 0.5) / n;
        final x = (i + tx) * sx - d.widthM / 2;
        // (The texel's place in the world, in texels: its own scatter.)
        final gx = (x * n).floor();
        var best = used.first;
        var top = double.negativeInfinity;
        if (used.length > 1) {
          for (final l in used) {
            final o = w[l];
            final v =
                ((o[p00] * (1 - tx) + o[p10] * tx) * (1 - tz) +
                    (o[p01] * (1 - tx) + o[p11] * tx) * tz) /
                255;
            final score = v <= 0
                ? -1.0
                : v +
                      (_terrainNoise(x * 1.7, z * 1.7, l * 13 + 1) - 0.5) *
                          0.5 +
                      (_terrainHash(gx, gz, l * 7 + 3) - 0.5) * 0.25;
            if (score > top) {
              top = score;
              best = l;
            }
          }
        }
        final f = finishes[best], s = sheets[best];
        final size = f.size;
        final u = x / f.metres, v = z / f.metres;
        final c = ((u - u.floorToDouble()) * size).floor().clamp(0, size - 1);
        final r = ((v - v.floorToDouble()) * size).floor().clamp(0, size - 1);
        final px = s[r * size + c];
        out[row * n + col] = d.realistic
            ? realisticGroundTexel(px, c / size, r / size)
            : px;
      }
    }
    _squareCache[k] = out;
    while (_squareCache.length > _squareKeep) {
      _squareCache.remove(_squareCache.keys.first);
    }
    return out;
  }
}

/// The squares' texels, by their grounds, weights and place (a brush dab
/// on a big terrain works out only the ones it changed), the last
/// [_squareKeep] of them.
final _squareCache = <String, Uint32List>{};
const _squareKeep = 10000;

/// 0..1 from whole numbers ([a], [b]) and a [seed], the same each time.
double _terrainHash(int a, int b, int seed) {
  var h = (a * 374761393 + b * 668265263 + seed * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 65536;
}

/// Smooth value noise 0..1 at ([x], [z]) (one lattice cell a unit).
double _terrainNoise(double x, double z, int seed) {
  final i = x.floor(), j = z.floor();
  var tx = x - i, tz = z - j;
  tx = tx * tx * (3 - 2 * tx);
  tz = tz * tz * (3 - 2 * tz);
  final a = _terrainHash(i, j, seed), b = _terrainHash(i + 1, j, seed);
  final c = _terrainHash(i, j + 1, seed), e = _terrainHash(i + 1, j + 1, seed);
  final top = a + (b - a) * tx, bottom = c + (e - c) * tx;
  return top + (bottom - top) * tz;
}

/// Where [d]'s land is covered (over 0) by its streets (a little inside
/// their outer edge), its buildings, or its levels and ramps (where they
/// stand over the land): it is not drawn there, so nothing lies hidden under them
/// (without a depth buffer it would show through). Null: none.
double Function(double x, double z)? _landHidden(RoomDesign d) {
  final net = d.streets.isEmpty ? null : streetNetOf(d);
  final forms = landformsOf(d);
  final blocks = d.buildings;
  final waters = waterShapesOf(d);
  if ((net == null || net.isEmpty) &&
      forms.isEmpty &&
      blocks.isEmpty &&
      waters.isEmpty) {
    return null;
  }
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double soil(double x, double z) => soilAtGrid(d, (x + hw) / c, (z + hd) / c);
  return (x, z) {
    var v = double.negativeInfinity;
    if (net != null && !net.isEmpty) v = -net.paved(x, z, past: 0) - 0.1;
    // (Behind a tunnel's mouth's wall, where the land steps up.)
    if (net != null && net.hasTunnels) {
      v = math.max(v, tunnelMouthAt(d, net, x, z));
    }
    // (Under a building: a little in from its walls.)
    for (final b in buildingsNear(d, x, z)) {
      v = math.max(v, buildingInsideAny(d, b, x, z) - 0.1);
    }
    for (final i in forms.near(x, z)) {
      final s = forms.shapes[i];
      final below = soil(x, z);
      if (s.slope.isInfinite) {
        // (A wall's edge is sharp: by the distance in from it.)
        final inside = math.min(
          math.min(x - s.x0, s.x1 - x),
          math.min(z - s.z0, s.z1 - z),
        );
        v = math.max(v, math.min(inside - 0.1, s.topAt(x, z) - below - 0.05));
      } else {
        v = math.max(v, s.heightAt(x, z) - below - 0.05);
      }
    }
    // (Under water, deeper than a hand's width: the water covers it.)
    if (waters.isNotEmpty) {
      final (o, ws) = waterEdge(d, x, z);
      if (ws != null && o < 0.5) {
        final land = fineLandOf(d).heightAt(x, z);
        v = math.max(v, ws.levelAt(x, z) - land - 0.12);
      }
    }
    // (Nothing over it at all: shown.)
    return v.isFinite ? v : -1.0;
  };
}

/// A terrain mesh being built: corners with their colours (the shade).
class _TerrainMesh {
  final _p = <double>[], _nm = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[];
  int get _n => _c.length;

  void _vert(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    double u,
    double v,
    int colour,
  ) {
    _p.addAll([x, y, z]);
    _nm.addAll([nx, ny, nz]);
    _uv.addAll([u, v]);
    _c.add(colour);
  }

  void _tri(int a, int b, int c) {
    // (One with no area covers nothing: left out.)
    if (!_hasArea(
      _p[a * 3],
      _p[a * 3 + 1],
      _p[a * 3 + 2],
      _p[b * 3],
      _p[b * 3 + 1],
      _p[b * 3 + 2],
      _p[c * 3],
      _p[c * 3 + 1],
      _p[c * 3 + 2],
    )) {
      return;
    }
    _i.addAll([a, b, c]);
  }

  /// The squares from point ([i0], [j0]) to ([i1], [j1]), each as two
  /// triangles split from its back left corner to its front right (as
  /// RoomTerrain.heightAtPoint), facing up; [uv] gives each point's.
  /// Where [hide] is over 0 (covered by a street or a level) the land is
  /// cut away.
  void squares(
    Float32List pos,
    Float32List nor,
    Uint32List shade,
    int Function(int i, int j) at,
    int i0,
    int i1,
    int j0,
    int j1,
    (double, double) Function(int p) uv, [
    double Function(double x, double z)? hide,
    FineLand? fine,
  ]) {
    final base = _n, w = i1 - i0 + 1;
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        final p = at(i, j);
        final (u, v) = uv(p);
        _vert(
          pos[p * 3],
          pos[p * 3 + 1],
          pos[p * 3 + 2],
          nor[p * 3],
          nor[p * 3 + 1],
          nor[p * 3 + 2],
          u,
          v,
          shade[p],
        );
      }
    }
    void tri(int a, int b, int c) =>
        hide == null ? _tri(a, b, c) : _cut(a, b, c, hide);
    for (var j = 0; j < j1 - j0; j++) {
      for (var i = 0; i < i1 - i0; i++) {
        final a = base + j * w + i, b = a + 1, c = a + w, e = c + 1;
        // (Part of a bigger piece: drawn once, from its back left.)
        final n = fine?.size(i0 + i, j0 + j) ?? 1;
        if (n > 1) {
          if ((i0 + i) % n != 0 || (j0 + j) % n != 0) continue;
          int v(int pi, int pj) => base + (pj - j0) * w + pi - i0;
          final ring = fine!.bigRing(i0 + i, j0 + j, n);
          if (ring.length == 4) {
            final b = a + n, c = a + n * w, e = c + n;
            tri(c, e, a);
            tri(e, b, a);
            continue;
          }
          final m = a + (n ~/ 2) * w + n ~/ 2;
          for (var k = 0; k < ring.length; k++) {
            final (px, pz) = ring[k];
            final (qx, qz) = ring[(k + 1) % ring.length];
            tri(m, v(qx, qz), v(px, pz));
          }
          continue;
        }
        // (a back left, b back right, c front left, e front right.)
        if (fine == null || !fine.cut(i0 + i, j0 + j)) {
          tri(c, e, a);
          tri(e, b, a);
          continue;
        }
        _fineSquare(
          fine,
          i0 + i,
          j0 + j,
          [a, b, c, e],
          (i, j) => uv(at(i, j)),
          tri,
        );
      }
    }
  }

  /// Square ([i], [j]) cut finer ([FineLand]): each of its pieces drawn
  /// as two triangles, or, where a finer piece next to it (in this
  /// square or the next) puts corners along its sides, as a fan from its
  /// middle through every one of them, so no crack opens between them.
  /// [corner] are the square's four points (back left, back right, front
  /// left, front right).
  void _fineSquare(
    FineLand fine,
    int i,
    int j,
    List<int> corner,
    (double, double) Function(int i, int j) uv,
    void Function(int a, int b, int c) tri,
  ) {
    final made = <int, int>{};
    final (u00, v00) = uv(i, j);
    final (u10, v10) = uv(i + 1, j);
    final (u01, v01) = uv(i, j + 1);
    final (u11, v11) = uv(i + 1, j + 1);
    int point(int qx, int qz) {
      if (qx == 0 && qz == 0) return corner[0];
      if (qx == FineLand.n && qz == 0) return corner[1];
      if (qx == 0 && qz == FineLand.n) return corner[2];
      if (qx == FineLand.n && qz == FineLand.n) return corner[3];
      return made[qx * 64 + qz] ??= () {
        final fx = qx / FineLand.n, fz = qz / FineLand.n;
        double mix(double a, double b, double c, double e) =>
            (a * (1 - fx) + b * fx) * (1 - fz) + (c * (1 - fx) + e * fx) * fz;
        int shade(int s) => mix(
          (_c[corner[0]] >> s & 255).toDouble(),
          (_c[corner[1]] >> s & 255).toDouble(),
          (_c[corner[2]] >> s & 255).toDouble(),
          (_c[corner[3]] >> s & 255).toDouble(),
        ).round().clamp(0, 255);
        final (x, y, z) = fine.at(i, j, qx, qz);
        final (nx, ny, nz) = fine.normal(x, z);
        _vert(
          x,
          y,
          z,
          nx,
          ny,
          nz,
          mix(u00, u10, u01, u11),
          mix(v00, v10, v01, v11),
          0xFF000000 | shade(16) << 16 | shade(8) << 8 | shade(0),
        );
        return _n - 1;
      }();
    }

    for (final (x0, z0, s) in fine.pieces(i, j)) {
      final ring = fine.ring(i, j, x0, z0, s);
      if (ring.length == 4) {
        final a = point(x0, z0), b = point(x0 + s, z0);
        final c = point(x0, z0 + s), e = point(x0 + s, z0 + s);
        tri(c, e, a);
        tri(e, b, a);
        continue;
      }
      // (Its middle, then round it the way the two triangles face.)
      final m = point(x0 + s ~/ 2, z0 + s ~/ 2);
      for (var k = 0; k < ring.length; k++) {
        final (px, pz) = ring[k];
        final (qx, qz) = ring[(k + 1) % ring.length];
        tri(m, point(qx, qz), point(px, pz));
      }
    }
  }

  /// Triangle ([a], [b], [c]) where [hide] is not over 0: whole, none,
  /// or the part of it kept (its corners' heights, normals, pictures and
  /// shades in between theirs). Where [hide] changes inside it, it is
  /// cut in quarters (twice: to a quarter of a square) before clipping,
  /// so a wall thinner than a square, or the notch where a wall meets
  /// its tower, is followed rather than cut straight across.
  void _cut(
    int a,
    int b,
    int c,
    double Function(double x, double z) hide, {
    int? depth,
  }) {
    double x(int v) => _p[v * 3];
    double z(int v) => _p[v * 3 + 2];
    final ha = hide(x(a), z(a)), hb = hide(x(b), z(b)), hc = hide(x(c), z(c));
    if (ha <= 0 && hb <= 0 && hc <= 0) {
      _tri(a, b, c);
      return;
    }
    final kept = <List<(double, double)>>[];
    void split(
      (double, double) p0,
      (double, double) p1,
      (double, double) p2,
      int depth,
    ) {
      (double, double) mid((double, double) p, (double, double) q) =>
          ((p.$1 + q.$1) / 2, (p.$2 + q.$2) / 2);
      final m01 = mid(p0, p1), m12 = mid(p1, p2), m20 = mid(p2, p0);
      final pts = [p0, p1, p2, m01, m12, m20];
      var shown = 0;
      for (final (px, pz) in pts) {
        if (hide(px, pz) <= 0) shown++;
      }
      if (shown == 0) return;
      if (shown == pts.length) {
        kept.add([p0, p1, p2]);
        return;
      }
      if (depth == 0) {
        final k = _clipTo([p0, p1, p2], hide);
        if (k.isNotEmpty) kept.add(k);
        return;
      }
      split(p0, m01, m20, depth - 1);
      split(m01, p1, m12, depth - 1);
      split(m20, m12, p2, depth - 1);
      split(m01, m12, m20, depth - 1);
    }

    // (Down to a quarter of a square's side: a finer piece's triangle
    // (FineLand) is cut less.)
    final side = math.max(
      math.max((x(b) - x(a)).abs(), (z(b) - z(a)).abs()),
      math.max((x(c) - x(a)).abs(), (z(c) - z(a)).abs()),
    );
    split((x(a), z(a)), (x(b), z(b)), (
      x(c),
      z(c),
    ), depth ?? (side > 0.6 ? 2 : (side > 0.3 ? 1 : 0)));
    if (kept.isEmpty) return;
    // (Each new corner from its place in the triangle.)
    final x0 = x(a), z0 = z(a);
    final e1x = x(b) - x0, e1z = z(b) - z0, e2x = x(c) - x0, e2z = z(c) - z0;
    final det = e1x * e2z - e2x * e1z;
    if (det.abs() < 1e-12) return;
    for (final poly in kept) {
      final ix = <int>[];
      for (final (px, pz) in poly) {
        final u = ((px - x0) * e2z - e2x * (pz - z0)) / det;
        final v = (e1x * (pz - z0) - (px - x0) * e1z) / det;
        final wa = 1 - u - v;
        double mix(List<double> l, int k, int n) =>
            l[a * n + k] * wa + l[b * n + k] * u + l[c * n + k] * v;
        int shade(int s) =>
            ((_c[a] >> s & 255) * wa +
                    (_c[b] >> s & 255) * u +
                    (_c[c] >> s & 255) * v)
                .round()
                .clamp(0, 255);
        _vert(
          px,
          mix(_p, 1, 3),
          pz,
          mix(_nm, 0, 3),
          mix(_nm, 1, 3),
          mix(_nm, 2, 3),
          mix(_uv, 0, 2),
          mix(_uv, 1, 2),
          0xFF000000 | shade(16) << 16 | shade(8) << 8 | shade(0),
        );
        ix.add(_n - 1);
      }
      for (var k = 1; k + 1 < ix.length; k++) {
        _tri(ix[0], ix[k], ix[k + 1]);
      }
    }
  }

  /// The mesh; [sortBack] > 0: each triangle sorts that far behind
  /// itself, into the ground ([terrainSortBack]).
  Mesh build({double sortBack = 0}) {
    Float32List? offsets;
    if (sortBack > 0) {
      offsets = Float32List(_i.length);
      for (var t = 0; t < _i.length; t += 3) {
        // (A triangle over more than a square: further, by its size.)
        double span(int k) {
          final a = _p[_i[t] * 3 + k], b = _p[_i[t + 1] * 3 + k];
          final c = _p[_i[t + 2] * 3 + k];
          return math.max(a, math.max(b, c)) - math.min(a, math.min(b, c));
        }

        final wide = math.max(span(0), span(2));
        final back = wide > 1.5 ? sortBack * wide * 0.7 : sortBack;
        for (var k = 0; k < 3; k++) {
          var s = 0.0;
          for (var c = 0; c < 3; c++) {
            s += _nm[_i[t + c] * 3 + k];
          }
          offsets[t + k] = -s / 3 * back;
        }
      }
    }
    final (keep, ix) = _usedVertices(_i, _n);
    return Mesh(
      positions: _pick(_p, keep, 3),
      normals: _pick(_nm, keep, 3),
      uvs: _pick(_uv, keep, 2),
      indices: ix,
      colors: Uint32List.fromList([for (final v in keep) _c[v]]),
      sortOffsets: offsets,
    );
  }
}

/// Graded land ([surface], room space) over a terrain's 1 m squares
/// (their points [pos], [nx] by [nz], [sx] by [sz] metres apart, the
/// first at (-[hw], -[hd])): each square where the land bends faster
/// than its two triangles follow (by more than [tolerance] anywhere) is
/// cut in four, and each piece again, down to an eighth of a square
/// ([n] steps a side). Pieces are in steps of an eighth from the
/// square's back left point.
/// A fence's mesh [m] (its wall space: along +x from [at], turned [turn]
/// about +y) set on the ground: each corner lifted by the ground under
/// it, the foot a little into the ground so no gap shows where the
/// ground bends between the corners. ('height' stays over the ground.)
Mesh _fenceOnGround(Mesh m, RoomDesign d, Vector3 at, double turn) {
  final c = math.cos(turn), s = math.sin(turn);
  final p = Float32List.fromList(m.positions);
  for (var v = 0; v < p.length; v += 3) {
    final u = p[v], y = p[v + 1], w = p[v + 2];
    final x = at.x + u * c + w * s, z = at.z - u * s + w * c;
    p[v + 1] = y + groundHeight(d, x, z) - (y < 1e-4 ? fenceSink : 0);
  }
  return Mesh(
    positions: p,
    normals: m.normals,
    uvs: m.uvs,
    indices: m.indices,
    colors: m.colors,
    sortOffsets: m.sortOffsets,
  );
}

/// How far a fence on uneven ground reaches into it (metres).
const fenceSink = 0.04;
