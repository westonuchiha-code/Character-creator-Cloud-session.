// An area a little over a whole number of tiles (WORLD_FORMAT.md,
// Places): no sliver of a tile at its right and front, the last tiles
// that much wider, everything of the area in them.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';
import 'world_files.dart';

void main() {
  // (208 m: three tiles of 64 and 16 left over.)
  final d = withTimeOfDay(worldArea(416, 416, block: 128), DayTime.day);
  late WorldFiles world;
  setUpAll(() => world = WorldFiles(d, tileSize: 64, times: const []));

  test('the last tiles are wider, and say so', () {
    expect([world.map['columns'], world.map['rows']], [3, 3]);
    expect(world.tile('1_1').containsKey('ground'), isFalse);
    expect(world.tile('2_1')['ground'], [80, 64]);
    expect(world.tile('1_2')['ground'], [64, 80]);
    expect(world.tile('2_2')['ground'], [80, 80]);
    expect((world.tile('2_1')['at']! as List).first, 56);
    expect(world.tile('2_1')['neighbours'], isNot(contains('right')));
  });

  test('all of the land and every thing is in them, near and far', () {
    // (Every thing once.)
    final names = <String>[
      for (final t in world.tiles)
        for (final n in world.nodeNames(t['id']! as String))
          if (n.startsWith('obj_')) n,
    ];
    final whole = {
      for (final p in buildRoomModel(d).root.all)
        if (p.name.startsWith('obj_')) p.name,
    };
    expect(names.toSet(), whole);
    expect(names, hasLength(whole.length));
    for (final t in world.tiles) {
      final id = t['id']! as String;
      final at = (t['at']! as List).cast<num>();
      final ground = (t['ground'] as List?)?.cast<num>() ?? [64, 64];
      final right = -32 + ground[0], front = -32 + ground[1];
      // The far version's ground: as far as the tile's own.
      final far = readMeshes(world.files['tiles/$id.far.glb']!);
      var x = -1e9, z = -1e9;
      for (final m in far.where((m) => m.node.startsWith('far'))) {
        for (var i = 0; i < m.positions.length; i += 3) {
          if (m.positions[i] > x) x = m.positions[i];
          if (m.positions[i + 2] > z) z = m.positions[i + 2];
        }
      }
      expect(x, greaterThanOrEqualTo(right - 0.01), reason: id);
      expect(z, greaterThanOrEqualTo(front - 0.01), reason: id);
      // Its heights, to the area's edge.
      final land = (jsonOf(world.glb(id))['extras']! as Map)['terrain'] as Map;
      final n = (land['grid'] as List).cast<num>();
      final from = (land['origin'] as List).cast<num>();
      final step = (land['spacing'] as List).cast<num>();
      expect(from[0] + (n[0] - 1) * step[0], closeTo(right, 0.01));
      expect(from[1] + (n[1] - 1) * step[1], closeTo(front, 0.01));
      expect(at[0] + right, lessThanOrEqualTo(104));
    }
    expect(world.map['farBlocks'], hasLength(1));
  });

  test('a tile built alone is the same as cut from the whole', () {
    // (Its own square and the third of a tile more.)
    final alone = <String, List<int>>{};
    exportRoomWorld(
      d,
      tileSize: 64,
      times: const [],
      merge: false,
      only: {'2_2'},
      write: (p, b) => alone[p] = b,
      read: (p) => (alone[p] ?? world.files[p])! as dynamic,
    );
    expect(alone['tiles/2_2.glb'], world.glb('2_2'));
  });
}
