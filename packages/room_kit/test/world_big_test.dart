// A world past 100 m a side as a world's files (WORLD_FORMAT.md): it is
// never built whole; each tile's own square of it is built, and cut and
// sorted as a small area's is. The files read back are held against the
// same area built and exported whole: the same edges on both sides of
// every tile line, nothing dropped or doubled, the same lights, and a
// tile with another time's file on it is that time's whole tile.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';
import 'world_export_test.dart' show expectEdgesMatch, expectNothingLost;
import 'world_files.dart';

void main() {
  // (208 m a side: two tiles each way, the last with the 16 m left over.)
  final d = withTimeOfDay(worldArea(416, 416, block: 128), DayTime.day);

  test('a world is cut from its tiles\' own squares, as from the whole', () {
    expect(d.limits.big, isTrue);
    final world = WorldFiles(d, times: const ['night']);
    expect([world.map['columns'], world.map['rows']], [2, 2]);
    final whole = buildRoomModel(d, allLooks: true);
    final area = readMeshes(exportRoomModelGlb(whole));
    final (sides, _) = expectEdgesMatch(world, area);
    expect(sides, greaterThan(1000));
    final (things, cut) = expectNothingLost(world, area, d);
    expect(things, greaterThan(40));
    expect(cut, greaterThan(10));

    // The lights, from the design alone, are the whole build's.
    final lights = worldLights(d);
    expect(lights, hasLength(whole.lights.length));
    for (final (i, l) in lights.indexed) {
      final w = whole.lights[i];
      expect(l.objectId, w.objectId);
      expect(l.position, w.position);
      expect(l.on, w.on);
      expect(l.tag, same(w.tag));
    }

    // The map's lists are the whole area's.
    final extras = jsonOf(exportRoomModelGlb(whole))['extras']! as Map;
    for (final k in const ['roads', 'fenceRuns', 'linings', 'poleWires']) {
      expect(world.map[k], extras[k], reason: 'the map\'s $k');
    }
    expect(world.files.keys, contains('sky.glb'));

    // Another time: the tile with its file on it is that time's tile.
    final night = WorldFiles(withTimeOfDay(d, DayTime.night), times: const []);
    for (final path in [
      for (final t in world.tiles) 'tiles/${t['id']}',
      'sky',
    ]) {
      final (json, bin) = worldGlbParts(
        worldTileAt(world.files['$path.glb']!, world.files['$path.night.glb']!),
      );
      final (wantJson, wantBin) = worldGlbParts(night.files['$path.glb']!);
      expect(json, wantJson, reason: '$path at night: its JSON');
      expect(bin, wantBin, reason: '$path at night: its lists');
    }
    expectEdgesMatch(night, area);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
