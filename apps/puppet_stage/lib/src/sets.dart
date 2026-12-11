import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

/// The places a movie can happen.
enum StageSet {
  studio('Studio'),
  street('Street'),
  park('Park'),
  room('Living room'),
  rooftop('Rooftop at night'),
  dojo('Dojo (chess floor)'),
  spotlight('Dark stage, one light');

  const StageSet(this.label);
  final String label;
}

/// Builds [set] into a scene (floor and scenery; actors are added later).
Future<Scene> buildSet(StageSet set) async {
  final scene = Scene(
    sky: 0xFF2E3442,
    ambient: 0xFF60646E,
    sunDirection: Vector3(-0.35, -1, -0.5),
    sunColor: 0xFFE8E0D0,
    fogNear: 25,
    fogFar: 60,
  );
  final root = scene.root;
  Node add(
    Mesh m,
    Surface s,
    double x,
    double y,
    double z, {
    double turn = 0,
    int layer = 0,
  }) => root.add(
    Node(
      mesh: m,
      material: s,
      position: Vector3(x, y, z),
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
      layer: layer,
    ),
  );

  switch (set) {
    case StageSet.studio:
      scene
        ..sky = 0xFF1E2028
        ..fogColor = 0xFF1E2028;
      final floor = await checkerTexture(
        0xFF8E8A82,
        0xFF86827A,
        size: 16,
        cells: 2,
      );
      add(
        planeMesh(60, 36, split: 30, tile: 2),
        Surface(texture: floor),
        0,
        0,
        12,
        layer: -2,
      );
      // Curved backdrop (a "cyc" wall), wide and tall enough that no shot
      // (low and wide, or from the side) sees past its edges.
      final b = MeshBuilder();
      const w = 60.0, segs = 6, r = 2.5;
      for (var k = 0; k <= segs; k++) {
        final a = k / segs * math.pi / 2;
        final y = r - r * math.cos(a), z = -6 - r * math.sin(a);
        final ny = math.cos(a), nz = math.sin(a);
        b.vertex(-w / 2, y, z, 0, ny, nz, 0, 0);
        b.vertex(w / 2, y, z, 0, ny, nz, 1, 0);
      }
      b.vertex(-w / 2, 16, -6 - r, 0, 0, 1, 0, 1);
      b.vertex(w / 2, 16, -6 - r, 0, 0, 1, 1, 1);
      for (var k = 0; k <= segs; k++) {
        final a = k * 2;
        b.triangle(a, a + 1, a + 2);
        b.triangle(a + 1, a + 3, a + 2);
      }
      add(b.build(), Surface(color: 0xFFB8B4AC), 0, 0, 0, layer: -1);
      for (final x in [-5.0, 5.0]) {
        add(
          cylinderMesh(0.05, 2.6, segments: 6),
          Surface(color: 0xFF2A2A2A),
          x,
          0,
          -3,
        );
        add(boxMesh(0.5, 0.35, 0.4), Surface(color: 0xFF303030), x, 2.7, -3);
      }
      scene.lights.add(
        PointLight(
          position: Vector3(0, 3.5, 2),
          color: 0xFFFFF0D8,
          range: 9,
          intensity: 0.9,
        ),
      );
    case StageSet.street:
      // A shopping street: road with markings, curbs, paved sidewalks, one
      // unbroken row of shops (windows painted into the walls, so nothing
      // flat sits on a wall to mis-sort), taller blocks behind it.
      scene
        ..sky = 0xFF7DA7D9
        ..skyHorizon = 0xFFD6E6F4
        ..fogColor = 0xFFC8DAEC
        ..ambient = 0xFF707888;
      add(
        planeMesh(80, 8, split: 40, tile: 4),
        Surface(texture: await _asphalt()),
        0,
        0,
        0,
        layer: -2,
      );
      final paving = await _slabs(0xFFB2AEA6, 0xFF97938B);
      for (final z in [-5.55, 5.55]) {
        add(
          planeMesh(80, 3.1, split: 40, tile: 1.5),
          Surface(texture: paving),
          0,
          0.12,
          z,
          layer: -1,
        );
        add(
          boxMesh(80, 0.12, 0.2, split: 20),
          Surface(color: 0xFFC6C2BA),
          0,
          0.06,
          z > 0 ? 4 : -4,
          layer: -1,
        );
      }
      // Road markings, flat on the road: edge lines, a dashed middle line
      // and a zebra crossing.
      final paint = MeshBuilder();
      for (final z in [-3.6, 3.6]) {
        for (var x = -40.0; x < 40; x += 4) {
          _flat(paint, x, z - 0.06, x + 4, z + 0.06);
        }
      }
      const cross = -5.5;
      for (var x = -40.0; x < 40; x += 4) {
        if ((x + 1 - cross).abs() < 3) continue;
        _flat(paint, x, -0.06, x + 2, 0.06);
      }
      for (var z = -3.3; z < 3.3; z += 0.9) {
        _flat(paint, cross - 1.5, z, cross + 1.5, z + 0.45);
      }
      add(paint.build(), Surface(color: 0xFFE8E4D8), 0, 0.005, 0, layer: -1);
      // The shops, side by side with no gaps.
      final rnd = math.Random(4);
      const colours = [
        0xFFB06A4A,
        0xFF8A9AB0,
        0xFFC8B48A,
        0xFF7A8A6A,
        0xFFA07A9A,
        0xFFB8A48C,
      ];
      const awnings = [0xFFC03A30, 0xFF2E6A8E, 0xFF3A7A4A, 0xFFD0A030];
      final row = <(double, int, int)>[]; // (left x, bays, floors)
      for (var x = -30.0; x < 30;) {
        final bays = 3 + rnd.nextInt(3);
        row.add((x, bays, 2 + rnd.nextInt(3)));
        x += bays * 2.0;
      }
      for (final (i, (x, bays, floors)) in row.indexed) {
        final c = colours[(i * 2 + rnd.nextInt(2)) % colours.length];
        final tex = await _facade(
          c,
          awning: awnings[rnd.nextInt(awnings.length)],
          seed: i,
        );
        final w = bays * 2.0, h = floors * 3.0;
        double side(int j) => j < 0 || j >= row.length ? 0 : row[j].$3 * 3.0;
        add(
          _building(
            w,
            h,
            6,
            bay: 2,
            floor: 3,
            leftFrom: side(i - 1),
            rightFrom: side(i + 1),
            back: false,
          ),
          Surface(texture: tex),
          x + w / 2,
          0,
          -10.1,
          layer: -3,
        );
        root.add(
          Node(
            mesh: boxMesh(w, 0.3, 0.3, split: bays),
            material: Surface(color: _shade(c, 0.72)),
            position: Vector3(x + w / 2, h - 0.15, -7.0),
            layer: -3,
            depthBias: 0.3,
          ),
        );
      }
      // Taller blocks further back, so no sky shows between roofs.
      final far = math.Random(9);
      for (var x = -48.0; x < 48;) {
        final bays = 3 + far.nextInt(4);
        final floors = 5 + far.nextInt(4);
        final c = colours[far.nextInt(colours.length)];
        add(
          _building(bays * 2.5, floors * 3.2, 8, bay: 2.5, floor: 3.2),
          Surface(
            texture: await _facade(
              _shade(c, 0.82),
              seed: 40 + far.nextInt(20),
              shops: false,
            ),
          ),
          x + bays * 1.25,
          0,
          -26,
          layer: -4,
        );
        x += bays * 2.5;
      }
      // Street lamps on the curb (a foot, a post, an arm over the road),
      // a hydrant and a bin, all on the sidewalk.
      final iron = Surface(color: 0xFF303438);
      for (final x in [-25.0, -9.0, 7.0, 23.0]) {
        add(boxMesh(0.3, 0.3, 0.3, split: 1), iron, x, 0.27, -4.5);
        add(cylinderMesh(0.07, 3.5, segments: 6), iron, x, 0.42, -4.5);
        add(boxMesh(0.08, 0.08, 1.0, split: 1), iron, x, 3.88, -4.05);
        add(
          boxMesh(0.32, 0.14, 0.4),
          Surface(color: 0xFFFFF0B0, lit: false),
          x,
          3.78,
          -3.6,
        );
      }
      add(
        cylinderMesh(0.13, 0.5, segments: 8),
        Surface(color: 0xFFC0302A),
        -7.6,
        0.12,
        -4.6,
      );
      add(
        sphereMesh(0.13, segments: 8, rings: 4),
        Surface(color: 0xFFC0302A),
        -7.6,
        0.62,
        -4.6,
      );
      add(
        cylinderMesh(0.26, 0.75, segments: 8),
        Surface(color: 0xFF3A5A40),
        5.2,
        0.12,
        -6.4,
      );
    case StageSet.park:
      scene
        ..sky = 0xFF6FA6E0
        ..skyHorizon = 0xFFDCEAF6
        ..fogColor = 0xFFCADFEE
        ..ambient = 0xFF6C7868;
      final grass = await checkerTexture(
        0xFF5E8E40,
        0xFF588838,
        size: 16,
        cells: 4,
      );
      final path = await _gravel(0xFFC4AC86, 5);
      add(
        planeMesh(50, 50, split: 25, tile: 3),
        Surface(texture: grass),
        0,
        0,
        0,
        layer: -2,
      );
      add(
        planeMesh(3, 50, split: 25, tile: 2),
        Surface(texture: path),
        0,
        0.01,
        0,
        layer: -1,
      );
      final rnd = math.Random(7);
      for (var k = 0; k < 14; k++) {
        final side = k.isEven ? 1 : -1;
        final x = side * (4 + rnd.nextDouble() * 14),
            z = -18 + rnd.nextDouble() * 30;
        final h = 2 + rnd.nextDouble() * 1.5;
        add(
          cylinderMesh(0.18, h, segments: 6),
          Surface(color: 0xFF6A4A30),
          x,
          0,
          z,
        );
        add(
          sphereMesh(1.2 + rnd.nextDouble() * 0.8, segments: 7, rings: 5),
          Surface(color: 0xFF3E7A34),
          x,
          h + 0.8,
          z,
        );
      }
      // A bench beside the path.
      add(
        boxMesh(1.8, 0.08, 0.5, split: 2),
        Surface(color: 0xFF8A5A34),
        2.4,
        0.48,
        -1,
        turn: math.pi / 2,
      );
      add(
        boxMesh(1.8, 0.5, 0.06, split: 2),
        Surface(color: 0xFF8A5A34),
        2.65,
        0.8,
        -1,
        turn: math.pi / 2,
      );
      for (final dz in [-0.8, 0.8]) {
        add(
          boxMesh(0.4, 0.48, 0.06, split: 1),
          Surface(color: 0xFF303030),
          2.4,
          0.24,
          -1 + dz,
          turn: math.pi / 2,
        );
      }
      add(
        cylinderMesh(3, 0.02, segments: 14),
        Surface(color: 0xFF3A6A9A),
        -6,
        0.01,
        4,
      );
    case StageSet.room:
      scene
        ..sky = 0xFF201C18
        ..fogColor = 0xFF201C18
        ..ambient = 0xFF6A6058;
      final boards = await checkerTexture(
        0xFF9A6E44,
        0xFF8E643C,
        size: 16,
        cells: 4,
      );
      add(
        planeMesh(10, 8, split: 10, tile: 1),
        Surface(texture: boards),
        0,
        0,
        0,
        layer: -2,
      );
      add(
        planeMesh(4, 2.6, split: 4, tile: 10),
        Surface(color: 0xFF8A3A3A),
        0,
        0.01,
        0.6,
        layer: -1,
      ); // rug
      final wall = Surface(color: 0xFFD8CCB4);
      add(boxMesh(10, 3, 0.2, split: 4), wall, 0, 1.5, -4);
      add(boxMesh(0.2, 3, 8, split: 4), wall, -5, 1.5, 0);
      add(boxMesh(0.2, 3, 8, split: 4), wall, 5, 1.5, 0);
      // Sofa, table, lamp, picture.
      final sofa = Surface(color: 0xFF4A6A8A);
      add(boxMesh(2.4, 0.45, 0.9, split: 2), sofa, 0, 0.32, -3.2);
      add(boxMesh(2.4, 0.6, 0.25, split: 2), sofa, 0, 0.75, -3.6);
      for (final x in [-1.3, 1.3]) {
        add(boxMesh(0.25, 0.65, 0.9, split: 1), sofa, x, 0.42, -3.2);
      }
      add(
        boxMesh(1.2, 0.08, 0.6, split: 2),
        Surface(color: 0xFF6A4A2E),
        0,
        0.42,
        -1.6,
      );
      for (final (x, z) in [
        (-0.5, -1.85),
        (0.5, -1.85),
        (-0.5, -1.35),
        (0.5, -1.35),
      ]) {
        add(
          boxMesh(0.06, 0.4, 0.06, split: 1),
          Surface(color: 0xFF5A3E26),
          x,
          0.2,
          z,
        );
      }
      add(
        cylinderMesh(0.04, 1.5, segments: 6),
        Surface(color: 0xFF2A2A2A),
        3.6,
        0,
        -3.3,
      );
      add(
        cylinderMesh(0.3, 0.35, segments: 8),
        Surface(color: 0xFFF0E0B0, lit: false),
        3.6,
        1.5,
        -3.3,
      );
      add(
        boxMesh(1.4, 0.9, 0.05, split: 1),
        Surface(color: 0xFF5A7A9A),
        -2,
        1.8,
        -3.88,
      );
      scene.lights.add(
        PointLight(
          position: Vector3(3.6, 1.6, -3.0),
          color: 0xFFFFD8A0,
          range: 6,
          intensity: 1.2,
        ),
      );
    case StageSet.rooftop:
      // A tar roof at night: parapet, water tower, the city's windows.
      scene
        ..sky = 0xFF0A1020
        ..skyHorizon = 0xFF2A2440
        ..ambient = 0xFF4A5470
        ..sunColor = 0xFF7A88C8
        ..sunDirection = Vector3(0.4, -1, 0.3)
        ..fogColor = 0xFF1A1A2C
        ..fogNear = 30
        ..fogFar = 90;
      final tar = await checkerTexture(0xFF2E2E34, 0xFF34343A, cells: 4);
      add(
        planeMesh(16, 12, split: 12, tile: 2),
        Surface(texture: tar),
        0,
        0,
        0,
        layer: -1,
      );
      for (final (x, z, w, d) in [
        (0.0, -6.0, 16.0, 0.3),
        (0.0, 6.0, 16.0, 0.3),
        (-8.0, 0.0, 0.3, 12.0),
        (8.0, 0.0, 0.3, 12.0),
      ]) {
        add(
          boxMesh(w, 0.9, d, split: 2),
          Surface(color: 0xFF6A3A30),
          x,
          0.45,
          z,
        );
      }
      // Water tower on legs.
      for (final (x, z) in [
        (-5.6, -4.2),
        (-4.4, -4.2),
        (-5.6, -3.0),
        (-4.4, -3.0),
      ]) {
        add(
          boxMesh(0.12, 2.4, 0.12, split: 1),
          Surface(color: 0xFF3A3028),
          x,
          1.2,
          z,
        );
      }
      add(
        cylinderMesh(1.0, 1.8, segments: 10),
        Surface(color: 0xFF6A4A30),
        -5,
        2.4,
        -3.6,
      );
      add(
        cylinderMesh(1.1, 0.3, segments: 10),
        Surface(color: 0xFF4A3424),
        -5,
        4.2,
        -3.6,
      );
      // A skyline all round: solid towers, their lit windows painted into
      // the walls (a see-through window texture let the sky through), far
      // ones first so near ones always cover them.
      const nightWalls = [0xFF1E2230, 0xFF262836, 0xFF20262E, 0xFF2A2630];
      final rnd = math.Random(11);
      for (var i = 0; i < 22; i++) {
        final a = i / 22 * math.pi * 2;
        final dist = 26 + rnd.nextDouble() * 14;
        final bays = 2 + rnd.nextInt(3);
        final floors = 3 + rnd.nextInt(6);
        final w = bays * 2.5;
        add(
          _building(w, floors * 3.2, w, bay: 2.5, floor: 3.2),
          Surface(
            texture: await _facade(
              nightWalls[i % nightWalls.length],
              seed: 100 + i,
              shops: false,
              night: true,
            ),
            lit: false,
          ),
          math.cos(a) * dist,
          -6,
          math.sin(a) * dist,
          turn: -math.pi / 2 - a,
          layer: dist > 33 ? -3 : -2,
        );
      }
      // The moon.
      add(
        sphereMesh(2.4, segments: 10, rings: 6),
        Surface(color: 0xFFF0ECD8, lit: false, fogged: false),
        18,
        26,
        -40,
      );
      scene.lights.add(
        PointLight(
          position: Vector3(2, 2.5, 2),
          color: 0xFFFFB060,
          range: 9,
          intensity: 1.1,
        ),
      );
    case StageSet.dojo:
      // Wooden hall, a giant chess board on the floor, paper screens and
      // lanterns.
      scene
        ..sky = 0xFF140E0A
        ..ambient = 0xFF4A3A30
        ..sunColor = 0xFFB09070
        ..fogColor = 0xFF140E0A
        ..fogNear = 14
        ..fogFar = 34;
      final boards = await checkerTexture(0xFF7A5232, 0xFF6E4A2C, cells: 8);
      add(
        planeMesh(18, 18, split: 12, tile: 3),
        Surface(texture: boards),
        0,
        0,
        0,
        layer: -2,
      );
      // 8×8 chess board, 0.6 m squares.
      final b = MeshBuilder();
      for (var j = 0; j < 8; j++) {
        for (var i = 0; i < 8; i++) {
          if ((i + j).isOdd) continue;
          final x0 = -2.4 + i * 0.6, z0 = -2.4 + j * 0.6;
          final v0 = b.vertex(x0, 0.01, z0, 0, 1, 0, 0, 0);
          final v1 = b.vertex(x0 + 0.6, 0.01, z0, 0, 1, 0, 1, 0);
          final v2 = b.vertex(x0, 0.01, z0 + 0.6, 0, 1, 0, 0, 1);
          final v3 = b.vertex(x0 + 0.6, 0.01, z0 + 0.6, 0, 1, 0, 1, 1);
          b.triangle(v0, v2, v1);
          b.triangle(v1, v2, v3);
        }
      }
      add(
        planeMesh(4.8, 4.8, split: 4, tile: 10),
        Surface(color: 0xFF1A1614),
        0,
        0.005,
        0,
        layer: -1,
      );
      add(b.build(), Surface(color: 0xFFE8E0D0), 0, 0, 0, layer: -1);
      // Paper screens and posts.
      for (var k = -3; k <= 3; k++) {
        add(
          boxMesh(2.0, 2.6, 0.06, split: 2),
          Surface(color: 0xFFE8DCC0),
          k * 2.2,
          1.3,
          -7,
        );
        add(
          boxMesh(0.14, 3.0, 0.14, split: 1),
          Surface(color: 0xFF2A1A14),
          k * 2.2 + 1.1,
          1.5,
          -7,
        );
      }
      for (final x in [-7.0, 7.0]) {
        add(
          boxMesh(0.06, 2.6, 12, split: 2),
          Surface(color: 0xFFD8CCB0),
          x,
          1.3,
          -1,
        );
      }
      for (final (x, z) in [
        (-3.5, -4.5),
        (3.5, -4.5),
        (-3.5, 3.5),
        (3.5, 3.5),
      ]) {
        add(
          sphereMesh(0.3, segments: 8, rings: 5),
          Surface(color: 0xFFE05A30, lit: false),
          x,
          2.6,
          z,
        );
        scene.lights.add(
          PointLight(
            position: Vector3(x, 2.4, z),
            color: 0xFFFF9050,
            range: 5,
            intensity: 0.9,
          ),
        );
      }
    case StageSet.spotlight:
      // Black, a smoky floor, one hard light from above: the avant-garde
      // stage.
      scene
        ..sky = 0xFF050505
        ..ambient = 0xFF24242A
        ..sunColor = 0xFF202024
        ..fogColor = 0xFF050505
        ..fogNear = 6
        ..fogFar = 20;
      // The pool of light on the floor (bright middle, black edge).
      final pool = MeshBuilder();
      const rings = 6, segs = 24;
      final centre = pool.vertex(0, 0.01, 0, 0, 1, 0, 0, 0);
      final ringIdx = <List<int>>[];
      for (var r = 1; r <= rings; r++) {
        final rad = r * 0.6;
        ringIdx.add([
          for (var k = 0; k < segs; k++)
            pool.vertex(
              math.cos(k / segs * math.pi * 2) * rad,
              0.01,
              math.sin(k / segs * math.pi * 2) * rad,
              0,
              1,
              0,
              0,
              0,
            ),
        ]);
      }
      for (var k = 0; k < segs; k++) {
        pool.triangle(centre, ringIdx[0][(k + 1) % segs], ringIdx[0][k]);
        for (var r = 1; r < rings; r++) {
          final a = ringIdx[r - 1][k], b2 = ringIdx[r - 1][(k + 1) % segs];
          final c = ringIdx[r][k], d = ringIdx[r][(k + 1) % segs];
          pool.triangle(a, b2, c);
          pool.triangle(b2, d, c);
        }
      }
      final m = pool.build();
      final colors = Uint32List(m.vertexCount);
      for (var v = 0; v < m.vertexCount; v++) {
        final x = m.positions[v * 3], z = m.positions[v * 3 + 2];
        final d = math.sqrt(x * x + z * z) / (rings * 0.6);
        final l = (1 - d * d).clamp(0.0, 1.0);
        final g = (20 + 200 * l).round();
        colors[v] = 0xFF000000 | (g << 16) | (g << 8) | g;
      }
      add(
        planeMesh(40, 40, split: 4, tile: 40),
        Surface(color: 0xFF070707),
        0,
        0,
        0,
        layer: -2,
      );
      add(
        Mesh(
          positions: m.positions,
          normals: m.normals,
          uvs: m.uvs,
          indices: m.indices,
          colors: colors,
        ),
        Surface(lit: false),
        0,
        0,
        0,
        layer: -1,
      );
      // The light's cone, faint, from above.
      add(
        cylinderMesh(0.2, 0.3, segments: 8),
        Surface(color: 0xFF303034),
        0,
        7,
        0,
      );
      // Hard light from above and in front: faces lit, the rest black.
      scene.lights.add(
        PointLight(
          position: Vector3(0, 3.8, 2.4),
          color: 0xFFFFFFF0,
          range: 9,
          intensity: 2.2,
        ),
      );
  }
  return scene;
}

/// A flat rectangle on y = 0 from (x0, z0) to (x1, z1), facing up.
void _flat(MeshBuilder b, double x0, double z0, double x1, double z1) {
  final a = b.vertex(x0, 0, z1, 0, 1, 0, 0, 0);
  final c = b.vertex(x1, 0, z1, 0, 1, 0, 1, 0);
  final d = b.vertex(x0, 0, z0, 0, 1, 0, 0, 1);
  final e = b.vertex(x1, 0, z0, 0, 1, 0, 1, 1);
  b
    ..triangle(a, c, d)
    ..triangle(c, e, d);
}

/// One face of [_building], split into [nu]×[nv] cells (small cells keep
/// the affine texture warp and the depth sort tidy), its texture running
/// [u1] across and from [v0] to [v1] up.
void _face(
  MeshBuilder b,
  List<double> o,
  List<double> du,
  List<double> dv,
  int nu,
  int nv,
  double u1,
  double v0,
  double v1,
) {
  final nx = du[1] * dv[2] - du[2] * dv[1],
      ny = du[2] * dv[0] - du[0] * dv[2],
      nz = du[0] * dv[1] - du[1] * dv[0];
  final len = math.sqrt(nx * nx + ny * ny + nz * nz);
  var base = -1;
  for (var j = 0; j <= nv; j++) {
    for (var i = 0; i <= nu; i++) {
      final s = i / nu, t = j / nv;
      final at = b.vertex(
        o[0] + du[0] * s + dv[0] * t,
        o[1] + du[1] * s + dv[1] * t,
        o[2] + du[2] * s + dv[2] * t,
        nx / len,
        ny / len,
        nz / len,
        s * u1,
        v0 + (v1 - v0) * t,
      );
      if (base < 0) base = at;
    }
  }
  for (var j = 0; j < nv; j++) {
    for (var i = 0; i < nu; i++) {
      final v00 = base + j * (nu + 1) + i, v10 = v00 + 1;
      final v01 = v00 + nu + 1, v11 = v01 + 1;
      b
        ..triangle(v00, v10, v01)
        ..triangle(v10, v11, v01);
    }
  }
}

/// A block [w] wide, [h] tall and [d] deep, standing on y = 0, its front
/// facing +z at z = d / 2, wearing a [_facade] texture: one window bay
/// every [bay] metres, one storey every [floor]. The sides start at
/// [leftFrom] / [rightFrom] (a neighbour's height: below it they are
/// hidden); [back] adds the back. No roof (seen from the street, never
/// seen).
Mesh _building(
  double w,
  double h,
  double d, {
  required double bay,
  required double floor,
  double leftFrom = 0,
  double rightFrom = 0,
  bool back = true,
}) {
  final b = MeshBuilder();
  final x0 = -w / 2, x1 = w / 2, zf = d / 2, zb = -d / 2;
  // (The texture is 4 bays across and 8 storeys up, the street level at its
  // bottom; v runs negative so it is read upwards from there.)
  double v(double y) => -y / floor / 8;
  int cells(double len, double size) => math.max(1, (len / size).round());
  _face(
    b,
    [x0, 0, zf],
    [w, 0, 0],
    [0, h, 0],
    cells(w, bay),
    cells(h, floor),
    w / bay / 4,
    v(0),
    v(h),
  );
  if (back) {
    _face(
      b,
      [x1, 0, zb],
      [-w, 0, 0],
      [0, h, 0],
      cells(w, bay),
      cells(h, floor),
      w / bay / 4,
      v(0),
      v(h),
    );
  }
  if (rightFrom < h) {
    final s = h - rightFrom;
    _face(
      b,
      [x1, rightFrom, zf],
      [0, 0, -d],
      [0, s, 0],
      cells(d, bay),
      cells(s, floor),
      d / bay / 4,
      v(rightFrom),
      v(h),
    );
  }
  if (leftFrom < h) {
    final s = h - leftFrom;
    _face(
      b,
      [x0, leftFrom, zb],
      [0, 0, d],
      [0, s, 0],
      cells(d, bay),
      cells(s, floor),
      d / bay / 4,
      v(leftFrom),
      v(h),
    );
  }
  return b.build();
}

/// [c] darker (below 1) or lighter.
int _shade(int c, double k) {
  int ch(int s) => (((c >> s) & 0xFF) * k).round().clamp(0, 255);
  return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

/// A building's walls with their windows painted in: 4 bays across, 8
/// storeys up (16×16 pixels each), shop fronts (an awning, glass, a door)
/// along the bottom unless [shops] is false. At [night] the walls are dark
/// and many windows lit.
Future<ui.Image> _facade(
  int wall, {
  int awning = 0xFFC03A30,
  int seed = 0,
  bool shops = true,
  bool night = false,
}) {
  const w = 64, h = 128;
  final px = Uint32List(w * h);
  final rnd = math.Random(seed);
  final trim = _shade(wall, 0.78), light = _shade(wall, 1.18);
  void fill(int x0, int y0, int x1, int y1, int c) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        px[y * w + x] = c;
      }
    }
  }

  fill(0, 0, w - 1, h - 1, wall);
  for (var f = 0; f < 8; f++) {
    final top = f * 16;
    final street = f == 7;
    for (var k = 0; k < 4; k++) {
      final left = k * 16;
      if (street && shops) {
        fill(left, top, left + 15, top + 1, trim);
        for (var x = 0; x < 16; x++) {
          final c = (x ~/ 2).isEven ? awning : 0xFFF0ECE0;
          fill(left + x, top + 2, left + x, top + 4, c);
        }
        if (k == 1) {
          fill(left + 4, top + 5, left + 11, top + 15, trim);
          fill(left + 5, top + 6, left + 10, top + 15, 0xFF4A3426);
          px[(top + 11) * w + left + 9] = 0xFFD8C070;
        } else {
          fill(left + 1, top + 6, left + 14, top + 15, trim);
          final glass = night
              ? (rnd.nextDouble() < 0.6 ? 0xFFF0D080 : 0xFF1A2430)
              : 0xFF2E4450;
          fill(left + 2, top + 7, left + 13, top + 15, glass);
          if (!night) fill(left + 2, top + 7, left + 13, top + 7, 0xFF5A7484);
        }
        continue;
      }
      // A floor band, then a framed window with a sill.
      fill(left, top + 15, left + 15, top + 15, trim);
      fill(left + 4, top + 3, left + 11, top + 12, trim);
      final r = rnd.nextDouble();
      final glass = night
          ? (r < 0.45 ? 0xFFF2D27A : 0xFF141A24)
          : (r < 0.3 ? 0xFF8FB0CC : (r < 0.45 ? 0xFFC8B89A : 0xFF2B3A4C));
      fill(left + 5, top + 4, left + 10, top + 11, glass);
      if (!night && glass == 0xFF2B3A4C) {
        fill(left + 5, top + 4, left + 10, top + 4, 0xFF4A5C70);
      }
      fill(left + 3, top + 12, left + 12, top + 12, night ? trim : light);
    }
  }
  return imageFromArgb(px, w, h);
}

/// Asphalt: one calm grey, a few specks and darker patches.
Future<ui.Image> _asphalt() {
  const n = 32;
  final px = Uint32List(n * n)..fillRange(0, n * n, 0xFF4A4A4F);
  final rnd = math.Random(3);
  for (var k = 0; k < 40; k++) {
    px[rnd.nextInt(n * n)] = rnd.nextBool() ? 0xFF55555A : 0xFF424246;
  }
  return imageFromArgb(px, n, n);
}

/// Square paving slabs: [fill] with [grout] lines along two edges.
Future<ui.Image> _slabs(int fill, int grout) {
  const n = 16;
  final px = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      px[y * n + x] = x == 0 || y == 0 ? grout : fill;
    }
  }
  return imageFromArgb(px, n, n);
}

/// Gravel or sand: [base] with sparse lighter and darker pebbles.
Future<ui.Image> _gravel(int base, int seed) {
  const n = 32;
  final px = Uint32List(n * n)..fillRange(0, n * n, base);
  final rnd = math.Random(seed);
  for (var k = 0; k < 36; k++) {
    px[rnd.nextInt(n * n)] = _shade(base, rnd.nextBool() ? 1.1 : 0.86);
  }
  return imageFromArgb(px, n, n);
}
