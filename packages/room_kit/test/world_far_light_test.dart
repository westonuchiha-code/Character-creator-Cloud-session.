/// A lit town from near to far, read back from its files by day, at dusk
/// and at night: the same roofs and the same light on its walls in its
/// tiles, its far tiles and its far blocks, and no far file naming a
/// picture it does not draw with.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_files.dart';

const _times = ['day', 'dusk', 'night'];

/// A mean colour being added up, by area, in linear light.
class _Mean {
  final sum = [0.0, 0.0, 0.0];
  var area = 0.0;

  void add(ReadMesh m, List<int> corners, double size, List<double> tint) {
    for (var k = 0; k < 3; k++) {
      for (final i in corners) {
        sum[k] += size * m.colours[i * 4 + k] / 3 / 65535 * tint[k];
      }
    }
    area += size;
  }

  /// As seen on a screen, 0..255.
  List<double> get seen => [
    for (final s in sum)
      255 *
          switch (s / area) {
            <= 0.0031308 => s / area * 12.92,
            final v => 1.055 * math.pow(v, 1 / 2.4) - 0.055,
          },
  ];
}

double _linear(int v) {
  final x = v / 255;
  return x <= 0.04045
      ? x / 12.92
      : math.pow((x + 0.055) / 1.055, 2.4).toDouble();
}

void main() {
  final town = withTimeOfDay(
    roomSamples.firstWhere((s) => s.name == 'Town streets'),
    DayTime.day,
  );
  late final WorldFiles world;
  setUpAll(() {
    world = WorldFiles(town, tileSize: 32, times: const ['dusk', 'night']);
  });

  Uint8List at(String path, String time) {
    final day = world.files['$path.glb']!;
    return time == 'day'
        ? day
        : worldTileAt(day, world.files['$path.$time.glb']!);
  }

  /// The files of a sort, each with where its middle is.
  List<(String, double, double)> files(String sort) => [
    for (final e
        in (sort == 'block' ? world.map['farBlocks']! as List : world.tiles)
            .cast<Map>())
      (
        switch (sort) {
          'block' => 'far/${e['id']}',
          'far' => 'tiles/${e['id']}.far',
          _ => 'tiles/${e['id']}',
        },
        ((e['at'] as List)[0] as num).toDouble(),
        ((e['at'] as List)[2] as num).toDouble(),
      ),
  ];

  /// What is over the ground inside each building's own walls of a sort
  /// of file: every triangle with its corners, size and normal.
  void onBuildings(
    String sort,
    String time,
    void Function(
      String building,
      ReadMesh m,
      List<int> corners,
      double size,
      List<double> normal,
      double top,
    )
    take,
  ) {
    for (final (path, x, z) in files(sort)) {
      for (final m in readMeshes(at(path, time))) {
        if (m.hidden) continue;
        if (sort == 'tile' ? !m.top.startsWith('building_') : m.node != 'far') {
          continue;
        }
        for (var t = 0; t < m.triangles; t++) {
          final c = [for (var k = 0; k < 3; k++) m.indices[t * 3 + k]];
          double p(int i, int k) => m.positions[c[i] * 3 + k];
          final top = [for (var i = 0; i < 3; i++) p(i, 1)].reduce(math.max);
          final cx = (p(0, 0) + p(1, 0) + p(2, 0)) / 3 + x;
          final cz = (p(0, 2) + p(1, 2) + p(2, 2)) / 3 + z;
          for (final b in town.buildings) {
            final bx = (b.x + b.width / 2) * RoomDesign.cell - town.widthM / 2;
            final bz = (b.z + b.depth / 2) * RoomDesign.cell - town.depthM / 2;
            if ((cx - bx).abs() > b.width * RoomDesign.cell / 2 + 0.5 ||
                (cz - bz).abs() > b.depth * RoomDesign.cell / 2 + 0.5) {
              continue;
            }
            final u = [for (var k = 0; k < 3; k++) p(1, k) - p(0, k)];
            final v = [for (var k = 0; k < 3; k++) p(2, k) - p(0, k)];
            final n = [
              u[1] * v[2] - u[2] * v[1],
              u[2] * v[0] - u[0] * v[2],
              u[0] * v[1] - u[1] * v[0],
            ];
            final l = math.sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
            if (l < 1e-9) continue;
            take(b.id, m, c, l / 2, [for (final k in n) k / l], top);
          }
        }
      }
    }
  }

  test('its flat roofs are flat in the far files, a tank on them a box', () {
    for (final sort in ['far', 'block']) {
      final flat = <String, double>{}, sloped = <String, double>{};
      onBuildings(sort, 'day', (b, m, c, size, n, top) {
        // (Over the walls' top: a shop's canopy may slope. And a tank's own
        // sides may lean: no roof.)
        final b0 = town.buildings.firstWhere((e) => e.id == b);
        if (top < b0.floors * b0.storey - 0.1 || n[1].abs() < 0.3) return;
        final to = n[1].abs() > 0.99 ? flat : sloped;
        to[b] = (to[b] ?? 0) + size;
      });
      for (final b in town.buildings) {
        final floor = b.width * b.depth * RoomDesign.cell * RoomDesign.cell;
        expect(b.roof.name, 'flat');
        expect(flat[b.id], greaterThan(floor * 0.95), reason: '$sort ${b.id}');
        expect(
          sloped[b.id] ?? 0,
          lessThan(floor * 0.01),
          reason: '$sort ${b.id}',
        );
      }
    }
  });

  test('its walls are lit the same near and far, whatever the time', () {
    final textures = buildRoomModel(town, allLooks: true).textures;
    final means = <String, List<double>>{};
    List<double> tint(String material) => means[material] ??= () {
      final px = textures[material]?.$2;
      final c = px == null ? 0xFFFFFFFF : pictureMean(px);
      return [
        for (final s in const [16, 8, 0]) _linear(c >> s & 0xFF),
      ];
    }();
    for (final time in _times) {
      final of = <String, Map<String, _Mean>>{};
      for (final sort in ['tile', 'far', 'block']) {
        onBuildings(sort, time, (b, m, c, size, n, top) {
          if (n[1].abs() > 0.3 || m.material.startsWith('glow')) return;
          if (sort == 'tile' && !textures.containsKey(m.material)) return;
          ((of[sort] ??= {})[b] ??= _Mean()).add(
            m,
            c,
            size,
            sort == 'tile' ? tint(m.material) : const [1, 1, 1],
          );
        });
      }
      for (final b in town.buildings) {
        final [full, far, block] = [
          for (final sort in ['tile', 'far', 'block']) of[sort]![b.id]!.seen,
        ];
        for (var k = 0; k < 3; k++) {
          // (A wall's windows and trim are in its far colour's mean.)
          expect(far[k], closeTo(full[k], 16), reason: '$time ${b.id}');
          expect(block[k], closeTo(far[k], 8), reason: '$time ${b.id}');
        }
      }
    }
  });

  test('a far file lists the pictures it draws with, and no others', () {
    Set<String> drawn(Uint8List glb) {
      final j = jsonOf(glb);
      List<Map> all(String k) => (j[k] as List? ?? const []).cast<Map>();
      final out = <String>{};
      void find(Object? v) {
        if (v is Map) {
          for (final e in v.entries) {
            if ('${e.key}'.endsWith('Texture')) {
              final t = all('textures')[(e.value as Map)['index'] as int];
              out.add(all('images')[t['source'] as int]['uri'] as String);
            } else {
              find(e.value);
            }
          }
        }
      }

      for (final m in all('meshes')) {
        for (final p in (m['primitives'] as List).cast<Map>()) {
          find(all('materials')[p['material'] as int]);
        }
      }
      return {for (final u in out) u.split('/').last};
    }

    Set<String> listed(Object? pictures) => {
      for (final p in (pictures as List? ?? const []))
        '${p is Map ? p['file'] ?? p['uri'] : p}'.split('/').last,
    };

    for (final t in world.tiles) {
      final id = t['id'];
      expect(
        listed((t['far']! as Map)['pictures']),
        drawn(world.files['tiles/$id.far.glb']!),
        reason: 'far $id',
      );
    }
    for (final b in (world.map['farBlocks']! as List).cast<Map>()) {
      expect(
        listed(b['pictures']),
        drawn(world.files['far/${b['id']}.glb']!),
        reason: 'block ${b['id']}',
      );
    }
  });
}
