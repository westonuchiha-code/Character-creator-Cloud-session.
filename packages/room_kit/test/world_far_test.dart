// The light versions of a world's tiles (WORLD_FORMAT.md): a far tile
// beside every tile and a far block for every square of tiles, read back
// from the files. A far tile has every point of its tile's edges, so it
// meets the tile next to it at full detail or far alike; its top is the
// tile's own; it is within its triangles; its colours are the tile's
// from far off; a far file with another time's file on it is that
// time's far file.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart'
    show Matrix4, Mesh, MeshBuilder, Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';
import 'world_files.dart';

// (A land part, or its triangles under a strong light: `<name>_lit`,
// under it.)
bool _land(ReadMesh m) =>
    (m.top == m.node || m.node == '${m.top}_lit') &&
    m.top != 'terrain_edge' &&
    (m.top == 'floor' ||
        m.top.startsWith('ground_') ||
        m.top.startsWith('terrain_'));

// (The ground: the land, and the streets laid in it.)
bool _ground(ReadMesh m) =>
    _land(m) ||
    ((m.top == m.node || m.node == '${m.top}_lit') &&
        m.top.startsWith('street_ground_') &&
        !m.top.endsWith('_shine'));

double _lin(int v) {
  final c = v / 255;
  return c <= 0.04045
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

void main() {
  // (208 m a side in 48 m tiles: five each way, the last 16 m wide; two
  // far blocks each way.)
  final d = withTimeOfDay(worldArea(416, 416, block: 128), DayTime.day);
  late WorldFiles world, night;
  late WorldGrid grid;

  setUpAll(() {
    world = WorldFiles(d, tileSize: 48, times: const ['night']);
    night = WorldFiles(
      withTimeOfDay(d, DayTime.night),
      tileSize: 48,
      times: const [],
    );
    grid = WorldGrid(d.widthM, d.depthM, 48);
  });

  // A tile's ground in its own metres: x0, z0, x1, z1.
  List<double> boxOf(int i) {
    final at = grid.at(i);
    return [
      -24,
      -24,
      math.min(24.0, d.widthM / 2 - at.x),
      math.min(24.0, d.depthM / 2 - at.z),
    ];
  }

  test('a far tile has every point of its tile\'s edges, and its top', () {
    var points = 0, most = 0, least = 1 << 30;
    for (final (i, t) in world.tiles.indexed) {
      final id = t['id']! as String;
      final far = t['far']! as Map;
      expect(far['file'], 'tiles/$id.far.glb');
      final glb = world.files[far['file']]!;
      expect(far['bytes'], glb.length);
      final meshes = readMeshes(glb);
      final land = meshes.firstWhere((m) => m.node == 'far');
      final triangles = meshes
          .where((m) => !m.hidden)
          .fold(0, (a, m) => a + m.triangles);
      expect(far['triangles'], triangles, reason: '$id: its count');
      // (Its triangles: the things in it always have their share, so a
      // tile whose land is heavy goes that much over.)
      expect(
        triangles,
        lessThanOrEqualTo(farBudget * (1 + farThingsShare)),
        reason: id,
      );
      most = math.max(most, triangles);
      least = math.min(least, triangles);

      // The tile's own land points on its edges, by place.
      final box = boxOf(i);
      bool onEdge(double x, double z) =>
          (x - box[0]).abs() < 1e-4 ||
          (x - box[2]).abs() < 1e-4 ||
          (z - box[1]).abs() < 1e-4 ||
          (z - box[3]).abs() < 1e-4;
      final own = <String, double>{};
      var top = -double.infinity;
      for (final m in readMeshes(world.glb(id)).where(_ground)) {
        for (var v = 0; v < m.positions.length; v += 3) {
          final x = m.positions[v], y = m.positions[v + 1];
          final z = m.positions[v + 2];
          top = math.max(top, y);
          if (!onEdge(x, z)) continue;
          final key = '${(x * 2000).round()}_${(z * 2000).round()}';
          own[key] = math.max(own[key] ?? y, y);
        }
      }
      expect(own.length, greaterThan(40), reason: '$id: its edge points');
      // The far land's points on the edges: the very same ones.
      final count =
          ((jsonOf(glb)['nodes']! as List).firstWhere(
                (n) => (n as Map)['name'] == 'far',
              ) as Map)['extras']
              as Map;
      final landTriangles = count['land']! as int;
      final has = <String, double>{};
      var farTop = -double.infinity;
      for (var k = 0; k < landTriangles * 3; k++) {
        final v = land.indices[k] * 3;
        final x = land.positions[v], y = land.positions[v + 1];
        final z = land.positions[v + 2];
        farTop = math.max(farTop, y);
        if (!onEdge(x, z)) continue;
        has['${(x * 2000).round()}_${(z * 2000).round()}'] = y;
      }
      // (No other, but for a corner of the tile where it has no ground
      // of its own: on a building's plot.)
      final corners = {
        for (final x in [box[0], box[2]])
          for (final z in [box[1], box[3]])
            '${(x * 2000).round()}_${(z * 2000).round()}',
      };
      expect(
        has.keys.toSet().difference(own.keys.toSet()).difference(corners),
        isEmpty,
        reason: '$id: edge points the tile has not',
      );
      expect(
        own.keys.toSet().difference(has.keys.toSet()),
        isEmpty,
        reason: '$id: edge points of the tile left out',
      );
      for (final e in own.entries) {
        expect(has[e.key], e.value, reason: '$id: the height at ${e.key}');
      }
      points += own.length;
      // (Every stretch of the edge between two points next to each
      // other is a side of one far triangle: nothing bridges a point.)
      final sides = <String>{};
      String keyOf(int v) =>
          '${(land.positions[v * 3] * 2000).round()}_'
          '${(land.positions[v * 3 + 2] * 2000).round()}';
      for (var k = 0; k < landTriangles * 3; k += 3) {
        for (var e = 0; e < 3; e++) {
          final a = land.indices[k + e], b = land.indices[k + (e + 1) % 3];
          final ka = keyOf(a), kb = keyOf(b);
          if (own.containsKey(ka) && own.containsKey(kb)) {
            sides.add(ka.compareTo(kb) < 0 ? '$ka $kb' : '$kb $ka');
          }
        }
      }
      for (final (axis, at) in [
        (0, box[0]),
        (0, box[2]),
        (1, box[1]),
        (1, box[3]),
      ]) {
        final line =
            [
              for (final k in own.keys)
                if (((int.parse(k.split('_')[axis]) / 2000) - at).abs() < 1e-3)
                  k,
            ]..sort(
              (a, b) =>
                  int.parse(a.split('_')[1 - axis])
                      .compareTo(int.parse(b.split('_')[1 - axis])),
            );
        for (var k = 0; k + 1 < line.length; k++) {
          final a = line[k], b = line[k + 1];
          expect(
            sides,
            contains(a.compareTo(b) < 0 ? '$a $b' : '$b $a'),
            reason: '$id: the edge between $a and $b',
          );
        }
      }
      // (Its top is the tile's own: the skyline does not change.)
      expect(farTop, closeTo(top, 1e-4), reason: '$id: its top');
    }
    expect(points, greaterThan(2000));
    // ignore: avoid_print
    print('far tiles: $least..$most triangles');
  });

  test('a far tile shows the tile\'s land colours, roads and buildings', () {
    // (The same world with no streets, in four tiles: a far tile's land
    // is then its tile's land and no more. One built alone, for its
    // materials' pictures.)
    final d = withTimeOfDay(
      worldArea(416, 416, block: 128).copyWith(streets: const []),
      DayTime.day,
    );
    final plain = WorldFiles(d, tileSize: 104, times: const []);
    const tileId = '0_0';
    final at = WorldGrid(d.widthM, d.depthM, 104).at(0);
    final model = buildRoomModel(
      d,
      allLooks: true,
      region: RoomRegion.round(at.x, at.z, 104),
    );
    final full = readMeshes(plain.glb(tileId));
    final far = readMeshes(plain.files['tiles/$tileId.far.glb']!);
    final land = far.firstWhere((m) => m.node == 'far');
    final landTriangles =
        (((jsonOf(plain.files['tiles/$tileId.far.glb']!)['nodes']! as List)
                        .firstWhere((n) => (n as Map)['name'] == 'far')
                    as Map)['extras']
                as Map)['land']!
            as int;
    expect(
      land.triangles,
      greaterThan(landTriangles),
      reason: 'more than land',
    );
    // The land's mean colour, as light, by its size: the tile's own
    // (its baked colours times its pictures' means) and the far one's.
    List<double> mean(ReadMesh m, int triangles, List<double> tint) {
      final sum = [0.0, 0.0, 0.0, 0.0];
      for (var t = 0; t < triangles * 3; t += 3) {
        final a = m.indices[t], b = m.indices[t + 1], c = m.indices[t + 2];
        double p(int v, int k) => m.positions[v * 3 + k];
        final ux = p(b, 0) - p(a, 0), uz = p(b, 2) - p(a, 2);
        final vx = p(c, 0) - p(a, 0), vz = p(c, 2) - p(a, 2);
        final area = (ux * vz - uz * vx).abs() / 2;
        for (var k = 0; k < 3; k++) {
          sum[k] +=
              (m.colours[a * 4 + k] +
                  m.colours[b * 4 + k] +
                  m.colours[c * 4 + k]) /
              3 /
              65535 *
              tint[k] *
              area;
        }
        sum[3] += area;
      }
      return sum;
    }

    final own = [0.0, 0.0, 0.0, 0.0];
    final nodes = (jsonOf(plain.glb(tileId))['nodes']! as List).cast<Map>();
    for (final m in full.where(_land)) {
      // (Under a strong light: the same picture, `gain` times as bright.)
      final lit = m.node != m.top;
      final gain = lit
          ? ((nodes.firstWhere((n) => n['name'] == m.node)['extras']
                        as Map)['gain']!
                    as num)
                .toDouble()
          : 1.0;
      final name = m.material.replaceAll('~lit', '');
      final c = pictureMean(
        (model.textures[name] ?? model.textures['floor']!).$2,
      );
      int up(int v) => math.min(255, (v * gain).round());
      final s = mean(m, m.triangles, [
        _lin(up(c >> 16 & 0xFF)),
        _lin(up(c >> 8 & 0xFF)),
        _lin(up(c & 0xFF)),
      ]);
      for (var k = 0; k < 4; k++) {
        own[k] += s[k];
      }
    }
    final seen = mean(land, landTriangles, [1, 1, 1]);
    // (The far land is under the roads too.)
    expect(seen[3], closeTo(104 * 104, 104 * 104 * 0.01), reason: 'the ground');
    for (var k = 0; k < 3; k++) {
      expect(
        seen[k] / seen[3],
        closeTo(own[k] / own[3], own[k] / own[3] * 0.1),
        reason: 'channel $k',
      );
    }
    // Lit windows: hidden by day, shown at night, in some tile.
    var windows = 0;
    for (final t in world.tiles) {
      final id = t['id']! as String;
      final path = 'tiles/$id.far';
      for (final m in readMeshes(world.files['$path.glb']!)) {
        if (!m.node.startsWith('far_windows') || m.node.endsWith('_off')) {
          continue;
        }
        expect(m.hidden, isTrue, reason: '$id: windows lit by day');
        final lit = readMeshes(night.files['$path.glb']!)
            .firstWhere((n) => n.node == m.node);
        expect(lit.hidden, isFalse, reason: '$id: windows dark at night');
        windows++;
      }
    }
    expect(windows, greaterThan(0));
  });

  test('buildings are as wide as they are at every height', () {
    final model = buildRoomModel(d);
    final h = d.widthM / 2;
    final far = buildFarTile(
      parts: [
        for (final p in model.root.children)
          if (p.name == 'floor' ||
              p.name.startsWith('building_') ||
              p.name.startsWith('obj_'))
            p,
      ],
      textures: model.textures,
      box: [-h, -h, h, h],
      step: 8,
      heightAt: (x, z) => 0,
      budget: 1000000,
    );
    final byName = <String, RoomPart>{};
    for (final p in model.root.all) {
      // (A building of pieces: the main body has the building's name too,
      // and comes after it.)
      byName[p.name] = p;
    }
    var buildings = 0;
    for (final m in far.bits.masses.where((m) => m.building)) {
      buildings++;
      final sides = <(Vector3, Vector3)>[];
      void go(RoomPart q, Matrix4 at) {
        if (!q.visible || q.stub || q.layer != 0) return;
        if (q.extras['shadow'] == true || q.extras['ground'] != null) return;
        if (q.material.startsWith('glow') || q.material.startsWith('shade:')) {
          return;
        }
        if (q.material == 'halo') return;
        final here =
            at * Matrix4.compose(q.position, q.rotation, Vector3.all(1));
        if (q.mesh case final g?) {
          Vector3 p(int i) => here.transformed3(
            Vector3(
              g.positions[g.indices[i] * 3],
              g.positions[g.indices[i] * 3 + 1],
              g.positions[g.indices[i] * 3 + 2],
            ),
          );
          for (var t = 0; t + 2 < g.indices.length; t += 3) {
            final a = p(t), b = p(t + 1), c = p(t + 2);
            sides.addAll([(a, b), (b, c), (c, a)]);
          }
        }
        for (final c in q.children) {
          go(c, here);
        }
      }

      for (final c in byName[m.name]!.children) {
        go(c, Matrix4.identity());
      }
      var off = 0.0;
      for (var k = 0; k < 40; k++) {
        final y = m.rings.first[0] + m.height * (k + 0.5) / 40;
        final has = m.extentAt(y);
        final own = [1e9, 1e9, -1e9, -1e9];
        for (final (a, b) in sides) {
          if (a.y == b.y || (a.y - y) * (b.y - y) > 0) continue;
          final q = a + (b - a) * ((y - a.y) / (b.y - a.y));
          own[0] = math.min(own[0], q.x);
          own[1] = math.min(own[1], q.z);
          own[2] = math.max(own[2], q.x);
          own[3] = math.max(own[3], q.z);
        }
        var most = 0.0;
        for (var i = 0; i < 4; i++) {
          most = math.max(most, (own[i] - has[i]).abs());
        }
        off += most / 40;
      }
      expect(off, lessThan(0.6), reason: '${m.name}: metres off its shape');
      expect(m.triangles, lessThanOrEqualTo(80), reason: m.name);
    }
    expect(buildings, greaterThan(5));
  });

  test('trees made one mass stand upright, no slab between them', () {
    // (Two unlike trees 6 m apart, and few triangles to show them with.)
    void box(MeshBuilder b, double x, double w, double y, double h) {
      for (final (o, u, v) in [
        ([x - w, y, w], [2 * w, 0.0, 0.0], [0.0, h, 0.0]),
        ([x + w, y, -w], [-2 * w, 0.0, 0.0], [0.0, h, 0.0]),
        ([x + w, y, w], [0.0, 0.0, -2 * w], [0.0, h, 0.0]),
        ([x - w, y, -w], [0.0, 0.0, 2 * w], [0.0, h, 0.0]),
        ([x - w, y + h, w], [2 * w, 0.0, 0.0], [0.0, 0.0, -2 * w]),
      ]) {
        b.grid(o, u, v, 1, 1);
      }
    }

    RoomPart tree(String name, double x, double trunk, double crown) {
      final b = MeshBuilder();
      box(b, x, trunk, 0, 3);
      box(b, x, crown, 3, 3);
      return RoomPart(name, children: [RoomPart('all', mesh: b.build())]);
    }

    final land = MeshBuilder()
      ..grid([-48, 0, 48], [96, 0, 0], [0, 0, -96], 12, 12);
    FarTile at(int budget) => buildFarTile(
      parts: [
        RoomPart('floor', mesh: land.build(), material: 'floor', layer: -2),
        tree('obj_a', 1, 0.8, 0.8),
        tree('obj_b', 7, 0.2, 2),
      ],
      textures: const {},
      box: const [-48, -48, 48, 48],
      step: 8,
      heightAt: (x, z) => 0,
      budget: budget,
    );
    final apart = at(100000).parts.first;
    // (What things may always have is a share of it: room for one.)
    final one = at(80).parts.first;
    int of(RoomPart p) => p.mesh!.triangleCount - (p.extras['land']! as int);
    expect(of(one), inInclusiveRange(1, of(apart) - 1));
    final m = one.mesh!, land0 = one.extras['land']! as int;
    // At each height, its middle and its two widths.
    final by = <int, List<double>>{};
    for (final i in m.indices.skip(land0 * 3)) {
      final x = m.positions[i * 3], z = m.positions[i * 3 + 2];
      final e = by[(m.positions[i * 3 + 1] * 100).round()] ??= [x, x, z, z];
      e[0] = math.min(e[0], x);
      e[1] = math.max(e[1], x);
      e[2] = math.min(e[2], z);
      e[3] = math.max(e[3], z);
    }
    final mids = [for (final e in by.values) (e[0] + e[1]) / 2];
    expect(mids.reduce(math.max) - mids.reduce(math.min), lessThan(1.2));
    for (final e in by.values) {
      expect((e[1] - e[0]) / (e[3] - e[2]), inInclusiveRange(0.4, 2.5));
    }
  });

  test('a tank on a flat roof stands on it: no slope up from the walls', () {
    Mesh box(double w, double h, double y) {
      final b = MeshBuilder();
      for (final (o, u, v) in [
        ([-w, y, w], [2 * w, 0.0, 0.0], [0.0, h, 0.0]),
        ([w, y, -w], [-2 * w, 0.0, 0.0], [0.0, h, 0.0]),
        ([w, y, w], [0.0, 0.0, -2 * w], [0.0, h, 0.0]),
        ([-w, y, -w], [0.0, 0.0, 2 * w], [0.0, h, 0.0]),
        ([-w, y + h, w], [2 * w, 0.0, 0.0], [0.0, 0.0, -2 * w]),
      ]) {
        b.grid(o, u, v, 1, 1);
      }
      return b.build();
    }

    final land = MeshBuilder()
      ..grid([-48, 0, 48], [96, 0, 0], [0, 0, -96], 12, 12);
    final far = buildFarTile(
      parts: [
        RoomPart('floor', mesh: land.build(), material: 'floor', layer: -2),
        RoomPart(
          'building_hall',
          children: [
            RoomPart('walls', mesh: box(6, 9, 0)),
            RoomPart('tank', mesh: box(1, 3, 9)),
          ],
        ),
      ],
      textures: const {},
      box: const [-48, -48, 48, 48],
      step: 8,
      heightAt: (x, z) => 0,
    );
    final mesh = far.parts.first.mesh!, pos = mesh.positions;
    var high = 0, wide = 0;
    for (var t = 0; t < mesh.indices.length; t += 3) {
      final c = [for (var k = 0; k < 3; k++) mesh.indices[t + k] * 3];
      final top = c.map((i) => pos[i + 1]).reduce(math.max);
      if (top < 9.5) {
        if (top > 8.5) wide++;
        continue;
      }
      high++;
      for (final i in c) {
        expect(pos[i].abs(), lessThan(1.2));
        expect(pos[i + 2].abs(), lessThan(1.2));
      }
    }
    expect(high, 10);
    expect(wide, greaterThanOrEqualTo(10));
  });

  test('a far file with another time\'s on it is that time\'s far file', () {
    final paths = [
      for (final t in world.tiles) 'tiles/${t['id']}.far',
      for (final b in (world.map['farBlocks']! as List).cast<Map>())
        (b['file']! as String).replaceAll('.glb', ''),
    ];
    for (final path in paths) {
      final (json, bin) = worldGlbParts(
        worldTileAt(world.files['$path.glb']!, world.files['$path.night.glb']!),
      );
      final (wantJson, wantBin) = worldGlbParts(night.files['$path.glb']!);
      expect(json, wantJson, reason: '$path at night: its JSON');
      expect(bin, wantBin, reason: '$path at night: its lists');
    }
  });

  test('the far blocks: every tile in one, no gap between two', () {
    final blocks = (world.map['farBlocks']! as List).cast<Map>();
    expect(blocks, hasLength(4));
    final all = <String>[];
    final edges = <String, Map<String, double>>{};
    final light = <String, Map<String, List<int>>>{};
    for (final b in blocks) {
      final id = b['id']! as String;
      expect(b['file'], 'far/$id.glb');
      final glb = world.files[b['file']]!;
      expect(b['bytes'], glb.length);
      expect(b['pictures'], isA<List>());
      final time = (b['times']! as Map)['night']! as Map;
      expect(time['file'], 'far/$id.night.glb');
      expect(time['bytes'], world.files[time['file']]!.length);
      expect(time['triangles'], isA<int>());
      expect(time['pictures'], isA<List>());
      all.addAll((b['tiles']! as List).cast<String>());
      final meshes = readMeshes(glb);
      final triangles = meshes
          .where((m) => !m.hidden)
          .fold(0, (a, m) => a + m.triangles);
      expect(b['triangles'], triangles);
      expect(
        triangles,
        lessThanOrEqualTo(farBlockBudget * (1 + farThingsShare)),
      );
      expect(triangles, greaterThan(5));
      // Its top: the highest land of its tiles.
      final at = (b['at']! as List).cast<num>();
      final land = meshes.firstWhere((m) => m.node == 'far');
      final landTriangles =
          (((jsonOf(glb)['nodes']! as List).firstWhere(
                    (n) => (n as Map)['name'] == 'far',
                  ) as Map)['extras']
                  as Map)['land']!
              as int;
      var top = -double.infinity, own = -double.infinity;
      final points = edges[id] = {};
      final dark = readMeshes(worldTileAt(glb, world.files[time['file']]!))
          .firstWhere((m) => m.node == 'far');
      final lit = light[id] = {};
      for (var k = 0; k < landTriangles * 3; k++) {
        final v = land.indices[k] * 3;
        top = math.max(top, land.positions[v + 1]);
        // (Where it is in the world, to hold against the block next
        // to it.)
        final key =
            '${((land.positions[v] + at[0]) * 100).round()}_'
            '${((land.positions[v + 2] + at[2]) * 100).round()}';
        // (The edge's own points, not the skirt's under them.)
        if (land.positions[v + 1] > (points[key] ?? -double.infinity)) {
          final c = land.indices[k] * 4;
          lit[key] = dark.colours.sublist(c, c + 3);
        }
        points[key] = math.max(
          points[key] ?? -double.infinity,
          land.positions[v + 1],
        );
      }
      for (final t in (b['tiles']! as List).cast<String>()) {
        for (final m in readMeshes(world.glb(t)).where(_ground)) {
          for (var v = 1; v < m.positions.length; v += 3) {
            own = math.max(own, m.positions[v]);
          }
        }
      }
      expect(top, closeTo(own, 1e-3), reason: 'block $id: its top');
    }
    expect(all..sort(), [for (final t in world.tiles) t['id']]..sort());
    // Two blocks side by side: the same points along their edge, as light.
    var shared = 0;
    for (final (a, b, axis) in [
      ('0_0', '1_0', 0),
      ('0_1', '1_1', 0),
      ('0_0', '0_1', 1),
      ('1_0', '1_1', 1),
    ]) {
      // (192 m blocks from the world's corner at -104: their line.)
      const line = (-104 + 192) * 100;
      for (final e in edges[a]!.entries) {
        if (int.parse(e.key.split('_')[axis]) != line) continue;
        // (The blocks' own corners, every 16 m from the world's corner:
        // a top of the land kept on the edge is one block's alone, and
        // the skirt is under it.)
        if ((int.parse(e.key.split('_')[1 - axis]) + 10400) % 1600 != 0) {
          continue;
        }
        expect(edges[b]![e.key], e.value, reason: '$a and $b at ${e.key}');
        // (And at night the lamps' light on them, a lamp of either.)
        for (var k = 0; k < 3; k++) {
          expect(
            light[b]![e.key]![k],
            closeTo(light[a]![e.key]![k], 400),
            reason: '$a and $b at night at ${e.key}',
          );
        }
        shared++;
      }
    }
    expect(shared, greaterThan(20));
  });
}
