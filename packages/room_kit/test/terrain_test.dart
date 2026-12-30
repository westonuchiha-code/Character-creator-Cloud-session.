// The outdoor terrain (room file version 5, terrain.dart): a sculpted
// height field painted with blended grounds. Brushes, erosion, resizing,
// reading back, building (the drawn ground is the ground things stand
// on, the blended chunks hold both grounds, the edge banks face out),
// things sitting on the slope, walking, and the .glb.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A 30 × 24 m area with a flat terrain.
RoomDesign _area() {
  const d = RoomDesign(
    name: 'Hills',
    width: 60,
    depth: 48,
    floor: 'grass',
    outdoor: true,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d));
}

/// [d] with a hill raised round point (16, 12) and dirt painted west of
/// it, sand to the south.
RoomDesign _sculpted() {
  final d = _area();
  var t = d.terrain!;
  for (var k = 0; k < 2; k++) {
    t = t.brush(TerrainTool.raise, 16, 12, 8, 10)!;
  }
  t = t.brush(
    TerrainTool.paint,
    6,
    12,
    4,
    10,
    ground: 'phDirt',
    base: 'grass',
  )!;
  t = t.brush(
    TerrainTool.paint,
    6,
    12,
    4,
    10,
    ground: 'phDirt',
    base: 'grass',
  )!;
  t = t.brush(
    TerrainTool.paint,
    16,
    22,
    3,
    10,
    ground: 'phSand',
    base: 'grass',
  )!;
  t = t.brush(
    TerrainTool.paint,
    16,
    22,
    3,
    10,
    ground: 'phSand',
    base: 'grass',
  )!;
  return d.copyWith(terrain: () => t);
}

void main() {
  test('a point a metre; the ground between is the drawn triangles', () {
    final d = _area();
    final t = d.terrain!;
    expect((t.nx, t.nz), (31, 25));
    expect(t.blank, isTrue);
    final hill = _sculpted().terrain!;
    // (Corners exact; inside a square, on one of its two triangles.)
    for (var j = 0; j < hill.nz - 1; j += 3) {
      for (var i = 0; i < hill.nx - 1; i += 3) {
        expect(hill.heightAtPoint(i + 0.0, j + 0.0), hill.at(i, j));
        final a = hill.at(i, j), b = hill.at(i + 1, j);
        final c = hill.at(i, j + 1), e = hill.at(i + 1, j + 1);
        // (On the diagonal: between the back left and front right.)
        expect(
          hill.heightAtPoint(i + 0.5, j + 0.5),
          closeTo((a + e) / 2, 1e-6),
        );
        // (Near the back right corner: the back right triangle.)
        expect(
          hill.heightAtPoint(i + 0.75, j + 0.25),
          closeTo(a + (b - a) * 0.75 + (e - b) * 0.25, 1e-6),
        );
        expect(
          hill.heightAtPoint(i + 0.25, j + 0.75),
          closeTo(a + (c - a) * 0.75 + (e - c) * 0.25, 1e-6),
        );
      }
    }
  });

  test('brushes: raise, lower, smooth, flatten, each round its middle', () {
    final t = _area().terrain!;
    final up = t.brush(TerrainTool.raise, 10, 10, 4, 10)!;
    expect(up.at(10, 10), closeTo(RoomTerrain.fullLift, 0.011));
    expect(up.at(12, 10), greaterThan(0));
    expect(up.at(12, 10), lessThan(up.at(10, 10)));
    expect(up.at(15, 10), 0, reason: 'outside the brush, untouched');
    final gentle = t.brush(TerrainTool.raise, 10, 10, 4, 2)!;
    expect(gentle.at(10, 10), closeTo(0.2, 0.011));
    final down = up.brush(TerrainTool.lower, 10, 10, 4, 10)!;
    expect(down.at(10, 10), closeTo(0, 0.011));
    // Smooth: the peak comes down, its foot comes up.
    var spike = t;
    for (var k = 0; k < 3; k++) {
      spike = spike.brush(TerrainTool.raise, 10, 10, 1, 10)!;
    }
    final smooth = spike.brush(TerrainTool.smooth, 10, 10, 3, 10)!;
    expect(smooth.at(10, 10), lessThan(spike.at(10, 10)));
    expect(smooth.at(11, 10), greaterThan(spike.at(11, 10)));
    // Flatten: toward the height asked for.
    final flat = up.brush(TerrainTool.flatten, 10, 10, 3, 10, level: 0.4)!;
    expect(flat.at(10, 10), closeTo(0.4, 0.011));
    // (A brush that changes nothing gives nothing.)
    expect(
      t.brush(TerrainTool.lower, 10, 10, 3, 10)!.at(10, 10),
      closeTo(-1, 0.011),
    );
    expect(t.brush(TerrainTool.smooth, 10, 10, 3, 10), isNull);
    // Heights stay in whole centimetres, inside the limits.
    var high = t;
    for (var k = 0; k < 40; k++) {
      high = high.brush(TerrainTool.raise, 10, 10, 3, 10)!;
    }
    expect(high.at(10, 10), RoomTerrain.maxHeight);
    for (final h in up.heights) {
      expect((h * 100).round() / 100, closeTo(h, 1e-5));
    }
  });

  test('paint: a ground toward full in the middle, blended at the edge', () {
    final t = _sculpted().terrain!;
    expect(t.grounds, ['phDirt', 'phSand']);
    final dirt = t.grounds.indexOf('phDirt');
    expect(t.weight(dirt, 6, 12), 255);
    expect(t.weight(-1, 6, 12), 0, reason: 'the base ground is painted out');
    // (Part way out: some of each.)
    final w = t.weight(dirt, 9, 12);
    expect(w, inExclusiveRange(0, 255));
    expect(t.weight(-1, 9, 12), 255 - w);
    expect(t.weight(dirt, 20, 12), 0);
    // Painting the base ground takes the others away.
    final back = t.brush(
      TerrainTool.paint,
      6,
      12,
      5,
      10,
      base: 'grass',
      ground: 'grass',
    )!;
    expect(back.weight(-1, 6, 12), 255);
    // Painting over a blend: never more than 255 together.
    final over = t.brush(
      TerrainTool.paint,
      7,
      12,
      4,
      6,
      ground: 'phSand',
      base: 'grass',
    )!;
    for (var j = 0; j < t.nz; j++) {
      for (var i = 0; i < t.nx; i++) {
        var sum = 0;
        for (var g = 0; g < over.grounds.length; g++) {
          sum += over.weight(g, i, j);
        }
        expect(sum, lessThanOrEqualTo(255));
      }
    }
    // Six grounds over the base at most; a ground painted out makes room.
    var many = _area().terrain!;
    const six = [
      'phDirt',
      'phSand',
      'phGravel',
      'phMeadow',
      'asphalt',
      'paving',
    ];
    for (final (k, g) in six.indexed) {
      many = many.brush(
        TerrainTool.paint,
        3.0 + k * 4,
        5,
        1.5,
        10,
        ground: g,
        base: 'grass',
      )!;
    }
    expect(many.grounds, six);
    expect(
      many.brush(
        TerrainTool.paint,
        20,
        20,
        2,
        10,
        ground: 'concrete',
        base: 'grass',
      ),
      isNull,
    );
    var room = many;
    for (var k = 0; k < 6; k++) {
      room =
          room.brush(
            TerrainTool.paint,
            3,
            5,
            3,
            10,
            ground: 'grass',
            base: 'grass',
          ) ??
          room;
    }
    final seventh = room.brush(
      TerrainTool.paint,
      20,
      20,
      2,
      10,
      ground: 'concrete',
      base: 'grass',
    )!;
    expect(seventh.grounds, [...six.skip(1), 'concrete']);
  });

  test('erosion weathers it: peaks wear down, the size stays', () {
    var t = _area().terrain!;
    for (var k = 0; k < 6; k++) {
      t = t.brush(TerrainTool.raise, 15, 12, 8, 10)!;
    }
    final e = t.eroded(seed: 3);
    expect((e.nx, e.nz), (t.nx, t.nz));
    expect(e, isNot(t));
    var moved = 0.0;
    for (var p = 0; p < t.heights.length; p++) {
      moved += (e.heights[p] - t.heights[p]).abs();
    }
    expect(moved, greaterThan(1), reason: 'the rain moved soil');
    expect(e.span.$2, lessThanOrEqualTo(t.span.$2 + 0.05));
  });

  test('reads back (version 5), repaired, resized and indoors', () {
    final d = _sculpted();
    final j = jsonDecode(jsonEncode(d.toJson())) as Map;
    expect(j['version'], 5);
    expect(RoomDesign.fromJson(j), d);
    expect(repairRoom(d), d);

    // (A bigger area: the hill stays where it was, in the middle.)
    final big = repairRoom(d.copyWith(width: 80));
    expect(big.terrain!.nx, 41);
    expect(
      groundHeight(big, 16 - 15 + 0.0, 12 - 12 + 0.0),
      closeTo(groundHeight(d, 1, 0), 1e-6),
    );
    // (Indoors: no terrain; a terrain has no patches.)
    expect(repairRoom(d.copyWith(outdoor: false)).terrain, isNull);
    final both = d.copyWith(
      areas: const [GroundArea(id: 'a1', x: 2, z: 2, height: 1)],
    );
    expect(repairRoom(both).areas, isEmpty);
    // (Old rooms without one read as before.)
    expect(
      RoomDesign.fromJson(jsonDecode(jsonEncode(yardSample.toJson()))),
      yardSample,
    );
  });

  test('a terrain from the patches keeps their heights and grounds', () {
    const d = RoomDesign(
      name: 'Yard',
      width: 30,
      depth: 30,
      floor: 'grass',
      outdoor: true,
      areas: [
        GroundArea(
          id: 'a1',
          x: 4,
          z: 4,
          width: 10,
          depth: 10,
          height: 1,
          ground: 'phDirt',
        ),
      ],
    );
    final t = terrainFrom(
      d,
      (x, z) => groundHeight(d, x, z),
      (x, z) => groundFinishHere(d, x, z),
    );
    final n = d.copyWith(terrain: () => t, areas: const []);
    expect(groundHeight(n, -3, -3), closeTo(1, 1e-6));
    expect(groundHeight(n, 6, 6), 0);
    expect(groundFinishHere(n, -3, -3), 'phDirt');
    expect(groundFinishHere(n, 6, 6), 'grass');
  });

  test('built: the drawn ground is the ground, blends hold both grounds', () {
    final d = _sculpted();
    final m = buildRoomModel(d);
    final parts = m.root.all.toList();
    final tops = [
      for (final p in parts)
        if (p.name == 'floor' ||
            p.name.startsWith('ground_') ||
            p.name.startsWith('terrain_') && p.name != 'terrain_edge')
          p,
    ];
    expect(tops.any((p) => p.name == 'floor'), isTrue);
    final blended = [
      for (final p in tops)
        if (p.material.startsWith('terrain:')) p,
    ];
    expect(blended, isNotEmpty);
    // (Every corner of the top lies on the ground as it is measured.)
    for (final p in tops) {
      final pos = p.mesh!.positions;
      for (var i = 0; i < pos.length; i += 3) {
        expect(
          groundHeight(d, pos[i], pos[i + 2]),
          closeTo(pos[i + 1], 1e-4),
          reason: p.name,
        );
      }
      expect(p.mesh!.colors, isNotNull, reason: 'shaded per corner');
    }
    // (Triangles face up, and their middles are on the ground too.)
    for (final p in tops) {
      final mesh = p.mesh!;
      final pos = mesh.positions, idx = mesh.indices;
      for (var t = 0; t < idx.length; t += 3) {
        final a = idx[t] * 3, b = idx[t + 1] * 3, c = idx[t + 2] * 3;
        final ux = pos[b] - pos[a],
            uy = pos[b + 1] - pos[a + 1],
            uz = pos[b + 2] - pos[a + 2];
        final vx = pos[c] - pos[a],
            vy = pos[c + 1] - pos[a + 1],
            vz = pos[c + 2] - pos[a + 2];
        expect(uz * vx - ux * vz, greaterThan(0), reason: 'faces up');
        final mx = (pos[a] + pos[b] + pos[c]) / 3,
            mz = (pos[a + 2] + pos[b + 2] + pos[c + 2]) / 3;
        final my = (pos[a + 1] + pos[b + 1] + pos[c + 1]) / 3;
        expect(groundHeight(d, mx, mz), closeTo(my, 1e-4));
        expect(vy.isFinite && uy.isFinite, isTrue);
      }
    }
    // (A blended chunk's picture has texels of both grounds' sheets.)
    final grass = groundFinish('grass').pixels().toSet();
    final dirt = groundFinish('phDirt').pixels().toSet();
    var both = false;
    for (final p in blended) {
      final (f, px) = m.textures[p.material]!;
      // (Only the border's squares: far fewer texels than the area's.)
      expect(f.size % 64, 0);
      expect(px.length, f.size * f.size);
      expect(px.length, lessThan(30 * 24 * terrainTexels * terrainTexels));
      final g = px.where(grass.contains).length;
      final dd = px.where(dirt.contains).length;
      if (g > px.length * 0.05 && dd > px.length * 0.05) both = true;
    }
    expect(both, isTrue);
    // (The edge's banks face out of the area.)
    final edge = parts.firstWhere((p) => p.name == 'terrain_edge').mesh!;
    final pos = edge.positions, idx = edge.indices;
    for (var t = 0; t < idx.length; t += 3) {
      final a = idx[t] * 3, b = idx[t + 1] * 3, c = idx[t + 2] * 3;
      final ux = pos[b] - pos[a],
          uy = pos[b + 1] - pos[a + 1],
          uz = pos[b + 2] - pos[a + 2];
      final vx = pos[c] - pos[a],
          vy = pos[c + 1] - pos[a + 1],
          vz = pos[c + 2] - pos[a + 2];
      final nx = uy * vz - uz * vy, nz = ux * vy - uy * vx;
      final mx = (pos[a] + pos[b] + pos[c]) / 3,
          mz = (pos[a + 2] + pos[b + 2] + pos[c + 2]) / 3;
      if (nx * nx + nz * nz < 1e-12) continue;
      expect(nx * mx + nz * mz, greaterThan(0), reason: 'faces out');
    }
  });

  test('the same chunk is not baked twice', () {
    final d = _sculpted();
    buildRoomModel(d);
    final w = Stopwatch()..start();
    buildRoomModel(d);
    final again = w.elapsedMilliseconds;
    expect(again, lessThan(2000));
  });

  test('things sit on the slope: settled into it, never standing off it', () {
    var d = _sculpted();
    // (On the hill's flank, a tree, a stone and a bench.)
    for (final (type, x, z) in [
      ('ntTreeRound', 36, 20),
      ('ntRockBoulder', 26, 30),
      ('ntRockSmall', 30, 18),
    ]) {
      final (next, why) = placeObject(d, type, x, z, 0);
      expect(next, isNotNull, reason: '$type: $why');
      d = next!;
    }
    for (final o in d.objects) {
      final cells = objectCells(o);
      final (lo, hi) = groundSpan(d, cells);
      final y = objectPlacement(d, o).$2;
      expect(y, closeTo(lo, 1e-9), reason: o.type);
      expect(hi, greaterThan(lo), reason: '${o.type} is on a slope');
    }
    // (Too steep for a sofa where a tree still goes.)
    var steep = _area();
    var t = steep.terrain!;
    for (var k = 0; k < 8; k++) {
      t = t.brush(TerrainTool.raise, 15, 12, 3, 10)!;
    }
    steep = steep.copyWith(terrain: () => t);
    final spot = (32, 22);
    final sofa = checkPlace(steep, 'sofa', spot.$1, spot.$2, 0);
    expect(sofa.fits, isFalse);
    expect(sofa.problem, contains('steep'));
    // (Walking: on the ground, up the slope.)
    final map = WalkMap(d);
    // (Step by step from the foot of the hill to its top.)
    var y = map.standAt(-12, 0, 0)!;
    for (var x = -12.0; x <= 1; x += 0.25) {
      final next = map.standAt(x, 0, y);
      expect(next, isNotNull, reason: 'walked up to x = $x');
      y = next!;
      expect(y, closeTo(groundHeight(d, x, 0), 1e-9));
    }
    expect(y, greaterThan(1.5));
  });

  test('the .glb carries the terrain and loads back as the design', () {
    var d = _sculpted();
    d = placeObject(d, 'ntTreeRound', 36, 20, 0).$1!;
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final x = j['extras']! as Map;
    expect(x['kind'], 'room');
    final t = x['terrain']! as Map;
    expect(t['grid'], [31, 25]);
    expect(t['grounds'], ['grass', 'phDirt', 'phSand']);
    expect(RoomDesign.fromJson(x['design']), d);
    final sizes = (x['textureSizes']! as Map).keys;
    expect(sizes.any((k) => '$k'.startsWith('terrain:')), isTrue);
    // (The box: the hill's top inside it.)
    final b = x['bounds']! as Map;
    expect((b['max'] as List)[1], greaterThanOrEqualTo(d.terrain!.span.$2));
    expect(math.max(0, 1), 1);
  });
}
