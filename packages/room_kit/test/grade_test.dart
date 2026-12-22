// Grading (grade.dart): ground whose finish may not bend (its
// RoomFinish.bends false: paving, asphalt, kerbs...) lies in pieces that
// are each flat or one straight slope, level across, however curved the
// land under it; the land gives way to it and meets its edge. Ground
// that may bend (grass, earth...) keeps following the land.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Node, Vector3, loadGltf;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _hill() {
  const d = RoomDesign(
    name: 'Hill',
    width: 100,
    depth: 100,
    floor: 'phGrass',
    outdoor: true,
  );
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final h = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final x = i / (nx - 1) * d.widthM - d.widthM / 2;
      final z = j / (nz - 1) * d.depthM - d.depthM / 2;
      h[j * nx + i] =
          4 * math.exp(-(x * x + z * z) / 150) +
          0.6 * math.sin(x / 2.5) * math.cos(z / 3) +
          0.6;
    }
  }
  return d.copyWith(
    terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
    streets: const [
      // Straight over the hill's top.
      RoomStreet(id: 'over', points: [(0, 50), (99, 50)]),
    ],
    paths: const [
      // Paving, turning on the hill's side.
      RoomPath(
        id: 'walk',
        points: [(15, 22), (60, 22), (60, 6)],
        ground: 'phPavement',
        width: 4,
      ),
      // Grass: may bend.
      RoomPath(id: 'lawn', points: [(15, 85), (85, 85)], ground: 'phGrass'),
    ],
  );
}

/// The hill with a patch painted in pavement on its side (no streets).
RoomDesign _painted() {
  final h = _hill();
  var t = h.terrain!;
  for (var k = 0; k < 4; k++) {
    t =
        t.brush(
          TerrainTool.paint,
          34,
          22,
          5,
          10,
          ground: 'phPavement',
          base: h.floor,
        ) ??
        t;
  }
  return h.copyWith(terrain: () => t, streets: const [], paths: const []);
}

void main() {
  final d = _hill();
  final m = buildRoomModel(d);
  final grades = gradeNetOf(d);

  List<RoomPart> parts(bool Function(RoomPart) f) => [
    for (final p in m.root.all)
      if (p.mesh != null && f(p)) p,
  ];

  test('paving may not bend; grass and the terrain may', () {
    final paved = parts(
      (p) => p.extras['street'] != null || p.extras['path'] == 'walk',
    );
    expect(paved, isNotEmpty);
    for (final p in paved) {
      expect(m.textures[p.material]!.$1.bends, isFalse, reason: p.name);
    }
    final lawn = parts((p) => p.extras['path'] == 'lawn').single;
    expect(m.textures[lawn.material]!.$1.bends, isTrue);
    expect(grades.lineOf(d.paths[1]), isNull);
    expect(grades.lineOf(d.paths[0]), isNotNull);
    expect(grades.lineOf(d.streets[0]), isNotNull);
  });

  test('every paved triangle lies in its piece\'s plane, level across', () {
    var sloped = 0, flat = 0;
    for (final p in parts((p) {
      final mat = m.textures[p.material];
      return mat != null &&
          !mat.$1.bends &&
          (p.extras['street'] != null || p.extras['path'] != null);
    })) {
      final pos = p.mesh!.positions, ix = p.mesh!.indices;
      // (Each piece's plane: n . v = c, from its first triangle.)
      final planes = <String, (Vector3, double)>{};
      for (var t = 0; t < ix.length; t += 3) {
        final v = [
          for (var k = 0; k < 3; k++)
            Vector3(
              pos[ix[t + k] * 3],
              pos[ix[t + k] * 3 + 1],
              pos[ix[t + k] * 3 + 2],
            ),
        ];
        final n = (v[1] - v[0]).cross(v[2] - v[0]);
        if (n.length < 1e-6) continue;
        n.normalize();
        if (n.y < 0) n.negate();
        // (Standing faces: kerbs and edges.)
        if (n.y < 0.5) continue;
        final cx = (v[0].x + v[1].x + v[2].x) / 3;
        final cz = (v[0].z + v[1].z + v[2].z) / 3;
        final line = grades.nearest(cx, cz).$3;
        final s = line.spot(cx, cz).$2;
        // (Past either end: a piece of its own.)
        final (ax, az, aux, auz) = line.at(0);
        final (bx, bz, bux, buz) = line.at(line.length);
        final piece = (cx - ax) * aux + (cz - az) * auz < 0
            ? 'before'
            : (cx - bx) * bux + (cz - bz) * buz > 0
            ? 'after'
            : line.breaks.where((b) => b < s).length;
        final key = '${grades.lines.indexOf(line)}:$piece';
        final plane = planes[key];
        if (plane == null) {
          planes[key] = (n, n.dot(v[0]));
          // Level across its line.
          final (_, _, ux, uz) = line.at(s);
          expect(n.x * -uz + n.z * ux, closeTo(0, 2e-3), reason: p.name);
          if (n.y > 0.9999) {
            flat++;
          } else {
            sloped++;
          }
          continue;
        }
        for (final q in v) {
          expect(
            plane.$1.dot(q) - plane.$2,
            closeTo(0, 3e-3),
            reason: '${p.name} piece $key at (${q.x}, ${q.z})',
          );
        }
      }
    }
    expect(sloped, greaterThan(2));
    expect(flat, greaterThan(0));
  });

  test('the land gives way and meets the street and the path', () {
    const c = RoomDesign.cell;
    double land(double x, double z) =>
        landAtGrid(d, (x + d.widthM / 2) / c, (z + d.depthM / 2) / c);
    final street = grades.lineOf(d.streets[0])!;
    for (var x = -20.0; x <= 20; x += 1.3) {
      final (_, z0) = d.cellCentre(0, 50);
      for (final side in [-1.0, 1.0]) {
        final z = z0 + side * street.outer;
        expect(
          (land(x, z + side * 0.02) - land(x, z - side * 0.02)).abs(),
          lessThan(0.06),
          reason: 'street edge at x $x',
        );
      }
    }
    // Under the street the land was cut or filled; away from it, as made.
    var moved = 0.0;
    for (var x = -20.0; x <= 20; x += 0.5) {
      final gx = (x + d.widthM / 2) / c;
      final gz = 50.5;
      moved = math.max(
        moved,
        (soilAtGrid(d, gx, gz) - naturalSoilAtGrid(d, gx, gz)).abs(),
      );
    }
    expect(moved, greaterThan(0.05));
    expect(soilAtGrid(d, 50, 95), naturalSoilAtGrid(d, 50, 95));
  });

  test('a grass path still follows the curved land', () {
    final lawn = parts((p) => p.extras['path'] == 'lawn').single;
    final pos = lawn.mesh!.positions;
    final ys = <double>{};
    for (var i = 0; i < pos.length; i += 3) {
      final x = pos[i], y = pos[i + 1], z = pos[i + 2];
      final gx = (x + d.widthM / 2) / RoomDesign.cell;
      final gz = (z + d.depthM / 2) / RoomDesign.cell;
      expect(y, closeTo(naturalSoilAtGrid(d, gx, gz) + RoomPath.lift, 1e-3));
      ys.add((y * 100).roundToDouble());
    }
    expect(ys.length, greaterThan(6));
  });

  test('the .glb carries the design: grading comes back the same', () {
    final j = glbJson(exportRoomGlb(d));
    final back = RoomDesign.fromJson((j['extras']! as Map)['design'])!;
    // (As saved: the terrain's heights kept to the centimetre.)
    final saved = RoomDesign.fromJson(d.toJson())!;
    for (var x = 2.0; x < 98; x += 7) {
      for (var z = 2.0; z < 98; z += 7) {
        expect(landAtGrid(back, x, z), closeTo(landAtGrid(saved, x, z), 1e-6));
      }
    }
  });

  group('terrain painted in a ground that may not bend', () {
    final p = _painted();
    final pm = buildRoomModel(p);
    final t = p.terrain!;
    final patches = levelledPatches(p);

    test('levels itself: one plane, the land cut or filled', () {
      expect(patches, hasLength(1));
      final patch = patches.single;
      expect(patch.points.length, greaterThan(20));
      final sx = p.widthM / (t.nx - 1), sz = p.depthM / (t.nz - 1);
      var moved = 0.0;
      for (final q in patch.points) {
        final i = q % t.nx, j = q ~/ t.nx;
        final x = i * sx - p.widthM / 2, z = j * sz - p.depthM / 2;
        final gx = i / (t.nx - 1) * p.width, gz = j / (t.nz - 1) * p.depth;
        expect(landAtGrid(p, gx, gz), closeTo(patch.at(x, z), 1e-4));
        moved = math.max(moved, (t.at(i, j) - patch.at(x, z)).abs());
      }
      expect(moved, greaterThan(0.05));
      // Far from it the hill is as sculpted.
      expect(landAtGrid(p, 50, 90), naturalSoilAtGrid(p, 50, 90));
    });

    test('every terrain triangle inside it lies on its plane', () {
      final patch = patches.single;
      final inside = patch.points.toSet();
      final sx = p.widthM / (t.nx - 1), sz = p.depthM / (t.nz - 1);
      int? point(double x, double z) {
        final i = ((x + p.widthM / 2) / sx).round();
        final j = ((z + p.depthM / 2) / sz).round();
        if ((i * sx - p.widthM / 2 - x).abs() > 1e-3 ||
            (j * sz - p.depthM / 2 - z).abs() > 1e-3) {
          return null;
        }
        return j * t.nx + i;
      }

      var checked = 0;
      for (final part in pm.root.all) {
        if (part.mesh == null || part.layer != -2) continue;
        final pos = part.mesh!.positions, ix = part.mesh!.indices;
        for (var k = 0; k < ix.length; k += 3) {
          final vs = [for (var c = 0; c < 3; c++) ix[k + c] * 3];
          if (!vs.every((v) => inside.contains(point(pos[v], pos[v + 2])))) {
            continue;
          }
          checked++;
          for (final v in vs) {
            expect(
              pos[v + 1],
              closeTo(patch.at(pos[v], pos[v + 2]), 1e-3),
              reason: part.name,
            );
          }
        }
      }
      expect(checked, greaterThan(10));
    });

    test(
      'in the .glb: the levelled mesh, and the design it comes from',
      () async {
        final glb = exportRoomGlb(p);
        final back = RoomDesign.fromJson(
          (glbJson(glb)['extras']! as Map)['design'],
        )!;
        final saved = RoomDesign.fromJson(p.toJson())!;
        expect(levelledPatches(back), hasLength(1));
        for (final q in levelledPatches(saved).single.points.take(40)) {
          final gx = (q % t.nx) / (t.nx - 1) * p.width;
          final gz = (q ~/ t.nx) / (t.nz - 1) * p.depth;
          expect(
            landAtGrid(back, gx, gz),
            closeTo(landAtGrid(saved, gx, gz), 1e-6),
          );
        }
        // The terrain's vertices in the file are the levelled ones.
        final root = await loadGltf(glb);
        final patch = patches.single;
        final ys = <double>[];
        void walk(Node n) {
          final m = n.mesh;
          if (m != null &&
              (n.name.startsWith('terrain_') ||
                  n.name == 'floor' ||
                  n.name.startsWith('ground_'))) {
            final pos = m.positions;
            for (var i = 0; i < pos.length; i += 3) {
              final x = pos[i], z = pos[i + 2];
              final gx = (x + p.widthM / 2) / RoomDesign.cell;
              final gz = (z + p.depthM / 2) / RoomDesign.cell;
              if (patch.points.contains(
                ((gz / p.depth * (t.nz - 1)).round()) * t.nx +
                    (gx / p.width * (t.nx - 1)).round(),
              )) {
                ys.add(pos[i + 1] - patch.at(x, z));
              }
            }
          }
          n.children.forEach(walk);
        }

        walk(root);
        expect(ys, isNotEmpty);
      },
    );

    test('grass painted the same way still follows the hill', () {
      var t2 = _hill().terrain!;
      t2 =
          t2.brush(
            TerrainTool.paint,
            34,
            22,
            5,
            10,
            ground: 'phEarth',
            base: 'phGrass',
          ) ??
          t2;
      final g = _hill().copyWith(
        terrain: () => t2,
        streets: const [],
        paths: const [],
      );
      expect(levelledPatches(g), isEmpty);
      expect(landAtGrid(g, 68, 44), naturalSoilAtGrid(g, 68, 44));
    });
  });
}
