// The 25 km road world (road_world.dart) measured: what one 96 m tile of
// it costs, built by itself, its triangles and draws by road, land and
// the rest, and the heaviest tile, 3 x 3 and 5 x 5 of them.
//
//   flutter test --no-pub tool/road_world_time_test.dart
//     --dart-define=SIZE=4032   cells a side (4032: 2016 m)
//     --dart-define=STEP=7      every so many tiles (1: all, about 10
//                               minutes, and the groups too)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_world.dart';

const _size = int.fromEnvironment('SIZE', defaultValue: 4032);
const _step = int.fromEnvironment('STEP', defaultValue: 7);

/// What a part is counted as.
String _kind(RoomPart p) =>
    p.name.startsWith('street') || p.name.startsWith('edge_')
    ? 'road'
    : p.name == 'floor' || p.name.startsWith(RegExp('ground_|terrain_'))
    ? 'land'
    : 'rest';

void main() {
  test('the road world, a tile at a time', () {
    void say(String s) => stdout.writeln(s);
    final clock = Stopwatch()..start();
    final d = roadWorld(size: _size);
    say('made in ${clock.elapsedMilliseconds} ms');
    say('saved: ${jsonEncode(d.toJson()).length} bytes');
    const tile = 96.0;
    final n = (d.widthM / tile).ceil();
    final tris = <(int, int), Map<String, int>>{};
    final draws = <(int, int), int>{};
    var slowest = 0;
    clock.reset();
    for (var k = 0; k < n * n; k += _step) {
      final c = k % n, r = k ~/ n;
      final t0 = clock.elapsedMilliseconds;
      final x = c * tile - d.widthM / 2, z = r * tile - d.depthM / 2;
      final m = buildRoomModel(d, region: RoomRegion(x, z, x + tile, z + tile));
      slowest = math.max(slowest, clock.elapsedMilliseconds - t0);
      final by = <String, int>{'road': 0, 'land': 0, 'rest': 0};
      void walk(RoomPart p, String? of) {
        if (!p.visible || p.extras['visible'] == false) return;
        final kind = of ?? (identical(p, m.root) ? null : _kind(p));
        if (p.mesh case final mesh? when mesh.indices.isNotEmpty) {
          final k = kind ?? 'rest';
          by[k] = by[k]! + mesh.indices.length ~/ 3;
          draws[(c, r)] = (draws[(c, r)] ?? 0) + 1;
        }
        for (final q in p.children) {
          walk(q, kind);
        }
      }

      walk(m.root, null);
      tris[(c, r)] = by;
    }
    say(
      '${tris.length} tiles, ${clock.elapsedMilliseconds ~/ tris.length} ms '
      'each, the slowest $slowest ms; '
      '${ProcessInfo.currentRss >> 20} MB held',
    );
    int all(Iterable<Map<String, int>> of, [String? kind]) => of.fold(
      0,
      (a, m) =>
          a + (kind == null ? m.values.fold(0, (x, y) => x + y) : m[kind]!),
    );
    String line(Iterable<(int, int)> at) {
      final of = [for (final k in at) tris[k]!];
      return '${all(of)} triangles (road ${all(of, 'road')}, '
          'land ${all(of, 'land')}, rest ${all(of, 'rest')}), '
          '${at.fold(0, (a, k) => a + (draws[k] ?? 0))} draws';
    }

    say(
      'these tiles: ${line(tris.keys)}; ${all(tris.values) ~/ tris.length} each',
    );
    for (final w in [1, 3, 5]) {
      if (w > 1 && _step > 1) break;
      List<(int, int)>? worst;
      for (final (c, r) in tris.keys) {
        final group = [
          for (var j = 0; j < w; j++)
            for (var i = 0; i < w; i++) (c + i, r + j),
        ];
        if (!group.every(tris.containsKey)) continue;
        if (worst == null ||
            all(group.map((k) => tris[k]!)) > all(worst.map((k) => tris[k]!))) {
          worst = group;
        }
      }
      if (worst != null) {
        say('heaviest $w x $w (from ${worst.first}): ${line(worst)}');
      }
    }
    expect(all(tris.values), greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 40)));
}
