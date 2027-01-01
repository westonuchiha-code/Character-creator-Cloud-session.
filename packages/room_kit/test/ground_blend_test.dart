// Where painted grounds meet (terrain_build.dart): only the squares a
// border runs in have texels of their own, a block's on one picture, and
// they join the ground round them without a seam. And ground that may
// not bend, painted over a hill, moves neither the hill nor its road.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'track_areas.dart';
import 'world_files.dart';

/// The parts of [m] that draw its land.
List<RoomPart> _land(RoomModel m) => [
  for (final p in m.root.all)
    if (p.mesh != null &&
        p.mesh!.indices.isNotEmpty &&
        p.layer == -2 &&
        (p.name == 'floor' ||
            p.name.startsWith('ground_') ||
            p.name.startsWith('terrain_') && p.name != 'terrain_edge'))
      p,
];

/// The texel each metre square of [m]'s land shows at its middle, by
/// (texel x, texel z) in the world, for every texel of the first
/// triangle pair of squares drawn whole.
int _texel(RoomModel m, RoomPart p, double u, double v) {
  final (f, px) = m.textures[p.material]!;
  final c = ((u - u.floorToDouble()) * f.size).floor() % f.size;
  final r = ((v - v.floorToDouble()) * f.size).floor() % f.size;
  return px[r * f.size + c];
}

/// Every triangle of the land's top: its part, and where a point of it
/// (by its corners' shares) is and what texel it shows.
Iterable<(RoomPart, double, double, double, double)> _points(
  RoomModel m,
  List<(double, double, double)> shares,
) sync* {
  for (final p in _land(m)) {
    final mesh = p.mesh!, ix = mesh.indices;
    for (var t = 0; t < ix.length; t += 3) {
      for (final (a, b, c) in shares) {
        double of(List<double> l, int n, int k) =>
            l[ix[t] * n + k] * a +
            l[ix[t + 1] * n + k] * b +
            l[ix[t + 2] * n + k] * c;
        yield (
          p,
          of(mesh.positions, 3, 0),
          of(mesh.positions, 3, 2),
          of(mesh.uvs, 2, 0),
          of(mesh.uvs, 2, 1),
        );
      }
    }
  }
}

void main() {
  final d = switchbackTrack();
  final m = buildRoomModel(d);
  final t = d.terrain!;
  final borders = [
    for (final p in _land(m))
      if (p.material.startsWith('terrain:')) p,
  ];

  test('one part and one picture a 96 m block, of the borders only', () {
    expect(borders, hasLength(lessThanOrEqualTo(16)));
    expect(borders.map((p) => p.material).toSet(), hasLength(borders.length));
    var texels = 0;
    for (final p in borders) {
      final f = m.textures[p.material]!.$1;
      expect(f.size % 64, 0);
      texels += f.size * f.size;
      // (Its squares are inside its own block.)
      final [_, bi, bj] = p.name.split('_');
      final pos = p.mesh!.positions;
      for (var i = 0; i < pos.length; i += 3) {
        final x = pos[i] + d.widthM / 2 - int.parse(bi) * terrainBlock;
        final z = pos[i + 2] + d.depthM / 2 - int.parse(bj) * terrainBlock;
        expect(x, inInclusiveRange(-1e-3, terrainBlock + 1e-3));
        expect(z, inInclusiveRange(-1e-3, terrainBlock + 1e-3));
      }
    }
    // (A picture for every 8 m square with a border in it was 59.6
    // million texels here. Land drawn 2 m a piece ([FineLand.size]) is on
    // the picture a whole piece at a time.)
    expect(texels, lessThan(20e6));
  });

  test('every texel is a ground\'s own, where that ground lies there', () {
    final grounds = [d.floor, ...t.grounds];
    final sheets = {
      for (final g in grounds) g: (groundFinish(g), groundFinish(g).pixels()),
    };
    var border = 0, seen = 0;
    for (final (p, x, z, u, v) in _points(m, const [
      (0.34, 0.33, 0.33),
      (0.7, 0.2, 0.1),
      (0.1, 0.15, 0.75),
    ])) {
      final got = _texel(m, p, u, v);
      if (p.material.startsWith('terrain:')) border++;
      // (Not on a line between two texels: either is right.)
      final fx = x * terrainTexels, fz = z * terrainTexels;
      if ((fx - fx.round()).abs() < 0.02 || (fz - fz.round()).abs() < 0.02) {
        continue;
      }
      seen++;
      final gx = x + d.widthM / 2, gz = z + d.depthM / 2;
      final i = gx.floor(), j = gz.floor();
      final near = <String>{
        for (final (a, b) in const [(0, 0), (1, 0), (0, 1), (1, 1)])
          for (var g = -1; g < t.grounds.length; g++)
            if (t.weight(g, i + a, j + b) > 0) grounds[g + 1],
      };
      expect(
        near.any((g) {
          final (f, px) = sheets[g]!;
          final su = x / f.metres, sv = z / f.metres;
          final c = ((su - su.floorToDouble()) * f.size).floor();
          final r = ((sv - sv.floorToDouble()) * f.size).floor();
          return px[r * f.size + c] == got;
        }),
        isTrue,
        reason: '${p.name} at $x, $z',
      );
    }
    expect(border, greaterThan(10000));
    expect(seen, greaterThan(100000));
  });

  test('round each piece the picture goes on as the land does', () {
    // (A smooth reader takes texels just past a piece's edge: they are
    // the ones next to it on the land, whichever part draws them.)
    final at = <(int, int), int>{};
    void each(void Function(int gx, int gz, RoomPart p, int c, int r) f) {
      for (final p in borders) {
        final size = m.textures[p.material]!.$1.size;
        final mesh = p.mesh!, ix = mesh.indices;
        for (var k = 0; k < ix.length; k += 3) {
          var x = 0.0, z = 0.0, u = 0.0, v = 0.0;
          for (var c = 0; c < 3; c++) {
            x += mesh.positions[ix[k + c] * 3] / 3;
            z += mesh.positions[ix[k + c] * 3 + 2] / 3;
            u += mesh.uvs[ix[k + c] * 2] / 3;
            v += mesh.uvs[ix[k + c] * 2 + 1] / 3;
          }
          // (The back left texel of its square, in the world and in the
          // picture.)
          final sx = (x + d.widthM / 2).floor();
          final sz = (z + d.depthM / 2).floor();
          final du = (x + d.widthM / 2 - sx) * terrainTexels;
          final dv = (z + d.depthM / 2 - sz) * terrainTexels;
          f(
            sx * terrainTexels,
            sz * terrainTexels,
            p,
            (u * size - du).round(),
            (v * size - dv).round(),
          );
        }
      }
    }

    each((gx, gz, p, c, r) {
      final (f, px) = m.textures[p.material]!;
      for (var b = 0; b < terrainTexels; b++) {
        for (var a = 0; a < terrainTexels; a++) {
          at[(gx + a, gz + b)] = px[(r + b) * f.size + c + a];
        }
      }
    });
    var joined = 0;
    each((gx, gz, p, c, r) {
      final (f, px) = m.textures[p.material]!;
      for (var a = 0; a < terrainTexels; a++) {
        for (var g = 1; g <= terrainGutter; g++) {
          for (final (dx, dz) in [
            (-g, a),
            (terrainTexels - 1 + g, a),
            (a, -g),
            (a, terrainTexels - 1 + g),
          ]) {
            final next = at[(gx + dx, gz + dz)];
            if (next == null) continue;
            joined++;
            if (px[(r + dz) * f.size + c + dx] != next) {
              fail('${p.name}: texel $dx, $dz past square $gx, $gz');
            }
          }
        }
      }
    });
    expect(joined, greaterThan(100000));
  });

  test('the land is all there, each square metre once', () {
    double area(RoomModel m) {
      var sum = 0.0;
      for (final p in _land(m)) {
        final pos = p.mesh!.positions, ix = p.mesh!.indices;
        for (var k = 0; k < ix.length; k += 3) {
          final a = ix[k] * 3, b = ix[k + 1] * 3, c = ix[k + 2] * 3;
          sum +=
              ((pos[b + 2] - pos[a + 2]) * (pos[c] - pos[a]) -
                  (pos[b] - pos[a]) * (pos[c + 2] - pos[a + 2])) /
              2;
        }
      }
      return sum;
    }

    final bare = d.copyWith(
      terrain: () => RoomTerrain(nx: t.nx, nz: t.nz, heights: t.heights),
    );
    expect(area(m), closeTo(area(buildRoomModel(bare)), 0.5));
  });

  test('in the realistic look a border is of the grounds beside it', () {
    final small = RoomDesign(
      name: 'Yard',
      width: 64,
      depth: 64,
      floor: 'phGrass',
      outdoor: true,
      style: RoomStyle.realistic,
    );
    final r = buildRoomModel(
      small.copyWith(
        terrain: () => terrainFrom(
          small,
          (x, z) => 0,
          (x, z) => x + z > 0 ? 'phEarth' : 'phGrass',
        ),
      ),
    );
    final (_, px) = r.textures['terrain:0_0']!;
    final own = {
      ...r.textures['floor']!.$2,
      ...r.textures['ground:phEarth']!.$2,
    };
    final mine = px.toSet();
    expect(mine.where(own.contains).length, greaterThan(mine.length * 0.9));
  });

  test(
    'a border picture is in the .glb with a palette, texel for texel',
    () async {
      final small = RoomDesign(
        name: 'Yard',
        width: 64,
        depth: 64,
        floor: 'phGrass',
        outdoor: true,
      );
      final yard = small.copyWith(
        terrain: () => terrainFrom(
          small,
          (x, z) => 0,
          (x, z) => x + z > 0 ? 'phEarth' : 'phGrass',
        ),
      );
      final glb = exportRoomGlb(yard);
      final j = glbJson(glb);
      final image = (j['images']! as List).cast<Map>().firstWhere(
        (i) => i['name'] == 'terrain:0_0',
      );
      final view =
          (j['bufferViews']! as List)[image['bufferView'] as int] as Map;
      final head = glb.buffer.asByteData(glb.offsetInBytes);
      final start =
          20 +
          head.getUint32(12, Endian.little) +
          8 +
          (view['byteOffset'] as int? ?? 0);
      final png = Uint8List.sublistView(
        glb,
        start,
        start + (view['byteLength'] as int),
      );
      expect(png[25], 3, reason: 'a palette PNG');
      final codec = await ui.instantiateImageCodec(png);
      final read = (await codec.getNextFrame()).image;
      final got = (await read.toByteData())!;
      final (f, px) = buildRoomModel(yard).textures['terrain:0_0']!;
      expect((read.width, read.height), (f.size, f.size));
      for (var k = 0; k < px.length; k++) {
        final c = got.getUint32(k * 4);
        if (0xFF000000 | c >>> 8 != px[k]) fail('texel $k');
      }
    },
  );

  test('a world\'s tiles show the same grounds on both sides of an edge, and '
      'the ones the whole area shows', () async {
    // (As a game gets it: each tile built from its own region, its
    // meshes merged.)
    final area = switchbackTrack();
    final world = WorldFiles(area, times: const ['day'], merge: true);
    final whole = buildRoomModel(area);
    // What the whole area shows at texel (gx, gz) of the world.
    final cells = <(int, int), List<(RoomPart, int)>>{};
    for (final p in _land(whole)) {
      final pos = p.mesh!.positions, ix = p.mesh!.indices;
      for (var t = 0; t < ix.length; t += 3) {
        final xs = [for (var k = 0; k < 3; k++) pos[ix[t + k] * 3]];
        final zs = [for (var k = 0; k < 3; k++) pos[ix[t + k] * 3 + 2]];
        for (
          var j = zs.reduce(math.min).floor();
          j < zs.reduce(math.max);
          j++
        ) {
          for (
            var i = xs.reduce(math.min).floor();
            i < xs.reduce(math.max);
            i++
          ) {
            (cells[(i, j)] ??= []).add((p, t));
          }
        }
      }
    }
    // (The uv of a triangle's point, or null outside it.)
    (double, double)? uvAt(
      List<double> pos,
      List<double> uvs,
      List<int> ix,
      int t,
      double x,
      double z,
    ) {
      final a = ix[t], b = ix[t + 1], c = ix[t + 2];
      final e1x = pos[b * 3] - pos[a * 3],
          e1z = pos[b * 3 + 2] - pos[a * 3 + 2];
      final e2x = pos[c * 3] - pos[a * 3],
          e2z = pos[c * 3 + 2] - pos[a * 3 + 2];
      final det = e1x * e2z - e2x * e1z;
      if (det.abs() < 1e-9) return null;
      final dx = x - pos[a * 3], dz = z - pos[a * 3 + 2];
      final u = (dx * e2z - e2x * dz) / det, v = (e1x * dz - dx * e1z) / det;
      if (u < 0 || v < 0 || u + v > 1) return null;
      double of(int k) =>
          uvs[a * 2 + k] +
          (uvs[b * 2 + k] - uvs[a * 2 + k]) * u +
          (uvs[c * 2 + k] - uvs[a * 2 + k]) * v;
      return (of(0), of(1));
    }

    final pictures = <String, (int, ByteData)>{};
    var checked = 0, blended = 0, off = 0;
    final tiles = <String>{};
    for (final tile in world.tiles) {
      final id = tile['id']! as String;
      final at = (tile['at']! as List).cast<num>();
      final json = jsonOf(world.glb(id));
      final materials = (json['materials']! as List).cast<Map>();
      for (final m in readMeshes(world.glb(id))) {
        // (The land's: a road's asphalt is not painted ground.)
        final border = m.material.startsWith('terrain:');
        if (!border &&
            m.material != 'floor' &&
            !area.terrain!.grounds.any((g) => m.material == 'ground:$g')) {
          continue;
        }
        if (m.top == 'terrain_edge') continue;
        final material = materials.firstWhere((o) => o['name'] == m.material);
        final texture =
            ((material['pbrMetallicRoughness'] as Map)['baseColorTexture']
                    as Map)['index']
                as int;
        final uri =
            ((json['images']! as List)[((json['textures']! as List)[texture]
                            as Map)['source']
                        as int]
                    as Map)['uri']!
                as String;
        if (!pictures.containsKey(uri)) {
          final codec = await ui.instantiateImageCodec(
            world.files[uri.replaceFirst('../', '')]!,
          );
          final image = (await codec.getNextFrame()).image;
          pictures[uri] = (image.width, (await image.toByteData())!);
        }
        final (size, px) = pictures[uri]!;
        for (var t = 0; t < m.indices.length; t += 3) {
          var x = 0.0, z = 0.0;
          for (var k = 0; k < 3; k++) {
            x += m.positions[m.indices[t + k] * 3] / 3;
            z += m.positions[m.indices[t + k] * 3 + 2] / 3;
          }
          // (Only by an edge between two tiles; at a texel's middle.)
          double edge(double v, double half) {
            final o = (v + half) % worldTileSize;
            return math.min(o, worldTileSize - o);
          }

          final wx = ((x + at[0]) * terrainTexels).floor() + 0.5;
          final wz = ((z + at[2]) * terrainTexels).floor() + 0.5;
          final gx = wx / terrainTexels, gz = wz / terrainTexels;
          if (edge(gx, area.widthM / 2) > 2 && edge(gz, area.depthM / 2) > 2) {
            continue;
          }
          final uv = uvAt(
            m.positions,
            m.uvs,
            m.indices,
            t,
            gx - at[0],
            gz - at[2],
          );
          if (uv == null) continue;
          final hits = [
            for (final (p, k)
                in cells[(gx.floor(), gz.floor())] ?? const <(RoomPart, int)>[])
              if (uvAt(
                    p.mesh!.positions,
                    p.mesh!.uvs,
                    p.mesh!.indices,
                    k,
                    gx,
                    gz,
                  )
                  case final o?)
                _texel(whole, p, o.$1, o.$2),
          ];
          if (hits.isEmpty) continue;
          int place(double v) =>
              ((v - v.floorToDouble()) * size).floor() % size;
          final got =
              0xFF000000 |
              px.getUint32((place(uv.$2) * size + place(uv.$1)) * 4) >>> 8;
          checked++;
          if (border) {
            blended++;
            tiles.add(id);
          }
          if (!hits.contains(got)) off++;
        }
      }
    }
    // ignore: avoid_print
    print('tile edges: $checked places, $blended on borders, $off off');
    expect(checked, greaterThan(2000));
    expect(blended, greaterThan(100));
    expect(tiles.length, greaterThan(4));
    expect(off, 0);
    // (It exports a whole track and builds it again.)
  }, timeout: const Timeout(Duration(minutes: 5)));

  group('paving painted over a mountain', () {
    test('a world\'s tiles say where, each in its own metres', () {
      final d = ridgeTrack(rock: 'phConcrete');
      final hilly = hillyPatches(d);
      expect(hilly, isNotEmpty);
      final world = WorldFiles(d, times: const []);
      final said = <(String, double, double)>{};
      for (final t in world.tiles) {
        final at = (t['at']! as List).cast<num>();
        final j = jsonOf(world.glb(t['id']! as String));
        final terrain =
            ((j['asset']! as Map)['extras'] as Map? ??
                    j['extras']! as Map)['terrain']!
                as Map;
        for (final p
            in (terrain['bentOverHills'] as List? ?? const []).cast<Map>()) {
          final [x, z] = (p['middle']! as List).cast<num>();
          said.add((
            p['ground']! as String,
            ((x + at[0]) * 100).roundToDouble(),
            ((z + at[2]) * 100).roundToDouble(),
          ));
        }
      }
      expect(said, {
        for (final p in hilly)
          (
            p.ground,
            (p.middle(d).$1 * 100).roundToDouble(),
            (p.middle(d).$2 * 100).roundToDouble(),
          ),
      });
    }, timeout: const Timeout(Duration(minutes: 5)));

    List<double> road(RoomDesign d) {
      final line = gradeNetOf(d).lineOf(d.streets.first)!;
      return [
        for (var s = 0.0; s < line.length; s += 5)
          () {
            final (x, z, _, _) = line.at(s);
            return groundHeight(d, x, z);
          }(),
      ];
    }

    test('moves no road, and no land over the most it may', () {
      final plain = road(ridgeTrack());
      for (final rock in ['dgCaveOchre', 'phConcrete', 'phSlabs']) {
        final d = ridgeTrack(rock: rock);
        final got = road(d);
        var most = 0.0;
        for (var k = 0; k < got.length; k++) {
          most = math.max(most, (got[k] - plain[k]).abs());
        }
        expect(most, lessThanOrEqualTo(levelledMostByRoad), reason: rock);
        for (final p in levelledPatches(d)) {
          expect(p.strays, lessThanOrEqualTo(levelledMost));
        }
      }
    });

    test('says so before it is painted, and after, and in the .glb', () {
      expect(groundBends('dgCaveOchre'), isTrue, reason: 'rock, not paving');
      expect(paintedGroundNote('dgCaveOchre'), isNull);
      expect(paintedGroundNote('phGrass'), isNull);
      expect(paintedGroundNote('phConcrete'), contains('follows the hill'));
      final base = RoomDesign(
        name: 'Hill',
        width: 80,
        depth: 80,
        floor: 'phGrass',
        outdoor: true,
      );
      RoomDesign hill(double high) => base.copyWith(
        terrain: () => terrainFrom(
          base,
          (x, z) => high * math.cos(x / 8) * math.cos(z / 8),
          (x, z) => x.abs() < 12 && z.abs() < 12 ? 'phConcrete' : 'phGrass',
        ),
      );
      final low = hill(0.5), steep = hill(6);
      expect(levelledPatches(low), hasLength(1));
      expect(hillyPatchNotes(low), isEmpty);
      expect(levelledPatches(steep), isEmpty);
      expect(hillyPatches(steep).single.ground, 'phConcrete');
      expect(hillyPatchNotes(steep).single, contains('Concrete'));
      expect(landAtGrid(steep, 40, 40), naturalSoilAtGrid(steep, 40, 40));
      Map terrain(RoomDesign d) =>
          (glbJson(exportRoomGlb(d))['extras']! as Map)['terrain']! as Map;
      expect(terrain(low).containsKey('bentOverHills'), isFalse);
      final said = (terrain(steep)['bentOverHills']! as List).single as Map;
      expect(said['ground'], 'phConcrete');
      expect(said['offFlat'], greaterThan(levelledMost));
    });
  });
}
