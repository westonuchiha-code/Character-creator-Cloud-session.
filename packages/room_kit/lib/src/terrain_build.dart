part of 'build.dart';

/// How a terrain (terrain.dart) is built: its ground cut in chunks of
/// [terrainChunk] squares a side. A chunk all of one ground is drawn
/// with that ground's varied sheet (ground_variety.dart: it repeats only
/// every 16 m or so), the chunks of each ground in one part. A chunk
/// where grounds meet gets a picture of its own ([terrainTexels] texels
/// a metre, the grounds' own texel size): each texel takes the ground
/// that weighs most there, the weights nudged texel by texel so the
/// border frays into the other ground over a metre or so (no blur: the
/// ground stays banded pixel art) and never runs straight. Both read the
/// sheets at the same place in the world, so a chunk meets the next
/// without a seam.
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
/// ground, `ground_ID` for the rest), the blended chunks
/// (`terrain_I_J`, material `terrain:I_J`) and the banks round
/// the edge ('terrain_edge'). Adds the pictures it uses to [textures]
/// (all but the base ground's 'floor').
List<RoomPart> _terrainParts(
  RoomDesign d,
  RoomTerrain t,
  Map<String, (RoomFinish, Uint32List)> textures,
) {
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
  double h(int i, int j) => graded
      ? soilAtGrid(
          d,
          i.clamp(0, nx - 1) / (nx - 1) * d.width,
          j.clamp(0, nz - 1) / (nz - 1) * d.depth,
        )
      : t.at(i, j);
  final pos = Float32List(np * 3), nor = Float32List(np * 3);
  final shade = Uint32List(np);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final p = j * nx + i;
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
  final fine = terrainGraded(d) ? fineLandOf(d) : null;
  final tops = <int, _TerrainMesh>{};
  final parts = <RoomPart>[];
  final cx = ((nx - 1) / terrainChunk).ceil(),
      cz = ((nz - 1) / terrainChunk).ceil();
  for (var cj = 0; cj < cz; cj++) {
    for (var ci = 0; ci < cx; ci++) {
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
      if (pure != null) {
        final f = finishes[pure];
        final m = tops[pure] ??= _TerrainMesh();
        m.squares(
          pos,
          nor,
          shade,
          nx,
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
        continue;
      }
      // (Where grounds meet: a picture of its own.)
      const n = terrainChunk * terrainTexels;
      final x0 = i0 * sx - hw, z0 = j0 * sz - hd;
      final mx = terrainChunk * sx, mz = terrainChunk * sz;
      final m = _TerrainMesh()
        ..squares(
          pos,
          nor,
          shade,
          nx,
          i0,
          i1,
          j0,
          j1,
          (p) {
            final x = pos[p * 3], z = pos[p * 3 + 2];
            return (
              (0.5 + (x - x0) / mx * (n - 1)) / n,
              (0.5 + (z - z0) / mz * (n - 1)) / n,
            );
          },
          hide,
          fine,
        );
      // (By the finishes' own ids: a ground under snow is another.)
      final key = StringBuffer(
        '${[for (final f in finishes) f.id].join(',')}|$x0,$z0,$mx,$mz|',
      );
      final used = <int>{};
      for (var j = j0; j <= math.min(nz - 1, j0 + terrainChunk); j++) {
        for (var i = i0; i <= math.min(nx - 1, i0 + terrainChunk); i++) {
          for (var l = 0; l < ids.length; l++) {
            key.writeCharCode(w[l][j * nx + i] + 32);
            if (w[l][j * nx + i] > 0) used.add(l);
          }
        }
      }
      final px =
          _bakeCache.remove(key.toString()) ??
          _bake(t, w, ids.length, finishes, sheets, used, d, x0, z0, mx, mz);
      _bakeCache[key.toString()] = px;
      while (_bakeCache.length > _bakeKeep) {
        _bakeCache.remove(_bakeCache.keys.first);
      }
      final name = 'terrain:${ci}_$cj';
      textures[name] = (
        RoomFinish(
          'terrain_${ci}_$cj',
          'Terrain',
          const {FinishUse.floor},
          finishes[used.first].colour,
          (_) {},
          metres: mx,
          size: n,
          source: () => px,
          // (The terrain's own blend: it follows the land.)
          bends: true,
        ),
        px,
      );
      parts.add(
        RoomPart(
          'terrain_${ci}_$cj',
          mesh: m.build(sortBack: terrainSortBack),
          material: name,
          layer: -2,
          extras: {
            'ground': [for (final l in used) ids[l]],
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
  side([for (var i = nx - 1; i >= 0; i--) i], 0, -1); // back
  side([for (var i = 0; i < nx; i++) (nz - 1) * nx + i], 0, 1); // front
  side([for (var j = 0; j < nz; j++) j * nx], -1, 0); // left
  side([for (var j = nz - 1; j >= 0; j--) j * nx + nx - 1], 1, 0); // right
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
  parts.addAll(_waterParts(d, t, textures));
  // (The sea past the area's edge.)
  parts.addAll(_seaParts(d, textures));
  return parts;
}

/// [d]'s lakes and rivers (water.dart): each a part `water_<id>`, its
/// surface over the terrain's squares where the land drawn lies under
/// it (cut along the shore), tinted darker where deeper, in material
/// `water:rrggbb` (the owner's ripple photo in its colour).
List<RoomPart> _waterParts(
  RoomDesign d,
  RoomTerrain t,
  Map<String, (RoomFinish, Uint32List)> textures,
) {
  final shapes = waterShapesOf(d);
  if (shapes.isEmpty) return const [];
  final nx = t.nx, nz = t.nz;
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final fine = fineLandOf(d);
  final parts = <RoomPart>[];
  for (final ws in shapes) {
    final w = ws.water;
    // (Frozen over: ice in its colour, material `water:ice_rrggbb`.)
    final f = w.frozen ? iceFinish(w.colour) : waterFinish(w.colour);
    final name = w.frozen ? 'water:${f.id}' : 'water:${f.id.substring(6)}';
    textures[name] = (f, f.pixels());
    final i0 = math.max(0, ((ws.x0 + hw) / sx).floor());
    final i1 = math.min(nx - 1, ((ws.x1 + hw) / sx).ceil());
    final j0 = math.max(0, ((ws.z0 + hd) / sz).floor());
    final j1 = math.min(nz - 1, ((ws.z1 + hd) / sz).ceil());
    if (i1 <= i0 || j1 <= j0) continue;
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
          if (!sea.reached(i, j)) continue;
          const n = _SeaSquares.size;
          final bi = i ~/ n, bj = j ~/ n;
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
    if (w.foam && !w.frozen) parts.add(_foamPart(ws, textures));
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
  Map<String, (RoomFinish, Uint32List)> textures,
) {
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

/// Baked chunks kept (by their grounds, place and weights): a brush only
/// bakes again the chunks it changed.
final _bakeCache = <String, Uint32List>{};
const _bakeKeep = 160;

/// The picture of the chunk from ([x0], [z0]) [mx] × [mz] metres across:
/// each texel the ground ([used] of [w]'s layers) that weighs most
/// there, the weights nudged per ground by a fine wandering noise and
/// a per-texel scatter, so borders fray (a ground at full weight is
/// never broken into).
Uint32List _bake(
  RoomTerrain t,
  List<Uint8List> w,
  int layers,
  List<RoomFinish> finishes,
  List<Uint32List> sheets,
  Set<int> used,
  RoomDesign d,
  double x0,
  double z0,
  double mx,
  double mz,
) {
  const n = terrainChunk * terrainTexels;
  final out = Uint32List(n * n);
  final nx = t.nx, nz = t.nz;
  final ls = used.toList()..sort();
  final weights = Float64List(ls.length);
  for (var row = 0; row < n; row++) {
    final z = z0 + row * mz / (n - 1);
    final fz = ((z + d.depthM / 2) / d.depthM * (nz - 1)).clamp(0.0, nz - 1.0);
    final j = math.min(fz.floor(), nz - 2);
    final tz = fz - j;
    for (var col = 0; col < n; col++) {
      final x = x0 + col * mx / (n - 1);
      final fx = ((x + d.widthM / 2) / d.widthM * (nx - 1)).clamp(
        0.0,
        nx - 1.0,
      );
      final i = math.min(fx.floor(), nx - 2);
      final tx = fx - i;
      final p00 = j * nx + i, p10 = p00 + 1, p01 = p00 + nx, p11 = p01 + 1;
      var best = ls.first;
      var top = -1.0;
      // (The texel's place in the world, in texels: its own scatter.)
      final gx = (x * terrainTexels).round(), gz = (z * terrainTexels).round();
      for (final (k, l) in ls.indexed) {
        final wl = w[l];
        final v =
            ((wl[p00] * (1 - tx) + wl[p10] * tx) * (1 - tz) +
                (wl[p01] * (1 - tx) + wl[p11] * tx) * tz) /
            255;
        weights[k] = v;
        final jit = v <= 0
            ? -1.0
            : v >= 1
            ? 1.0
            : (_terrainNoise(x * 1.7, z * 1.7, l * 13 + 1) - 0.5) * 0.5 +
                  (_terrainHash(gx, gz, l * 7 + 3) - 0.5) * 0.25;
        final score = v + jit;
        if (score > top) {
          top = score;
          best = l;
        }
      }
      final f = finishes[best], s = sheets[best];
      final size = f.size;
      final u = x / f.metres, vv = z / f.metres;
      final c = ((u - u.floorToDouble()) * size).floor().clamp(0, size - 1);
      final r = ((vv - vv.floorToDouble()) * size).floor().clamp(0, size - 1);
      out[row * n + col] = s[r * size + c];
    }
  }
  return out;
}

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
    if (net != null && !net.isEmpty) v = -net.paved(x, z) - 0.1;
    // (Under a building: a little in from its walls.)
    for (final b in blocks) {
      v = math.max(v, buildingInsideAny(d, b, x, z) - 0.1);
    }
    for (final s in forms.shapes) {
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
    int nx,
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
        final p = j * nx + i;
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
        // (a back left, b back right, c front left, e front right.)
        if (fine == null || !fine.cut(i0 + i, j0 + j)) {
          tri(c, e, a);
          tri(e, b, a);
          continue;
        }
        _fineSquare(fine, i0 + i, j0 + j, [a, b, c, e], uv, tri);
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
    (double, double) Function(int p) uv,
    void Function(int a, int b, int c) tri,
  ) {
    final made = <int, int>{};
    final (u00, v00) = uv(i + j * fine.nx);
    final (u10, v10) = uv(i + 1 + j * fine.nx);
    final (u01, v01) = uv(i + (j + 1) * fine.nx);
    final (u11, v11) = uv(i + 1 + (j + 1) * fine.nx);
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
        for (var k = 0; k < 3; k++) {
          var s = 0.0;
          for (var c = 0; c < 3; c++) {
            s += _nm[_i[t + c] * 3 + k];
          }
          offsets[t + k] = -s / 3 * sortBack;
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
