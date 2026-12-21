// The snowy town's own things (winter_props.dart, group `Winter`) and
// the log cabin: each one built, standing on the ground, in its
// colourways, and in the .glb with its colourway and (the lights) its
// glow; the cabin's log walls a finish of their own, frosted under snow.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/nature_photos.dart' show buildingFinish;

RoomDesign _plot({double snow = 0.7}) {
  final d = RoomDesign(
    name: 'Plot',
    width: 40,
    depth: 40,
    floor: 'phGrass',
    outdoor: true,
    snow: snow,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d));
}

void main() {
  test('every winter object is in the catalogue, group Winter', () {
    expect(winterObjects, hasLength(11));
    for (final t in winterObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.group, 'Winter');
      final b = visibleBounds(objectNode(t))!;
      expect(b[1], closeTo(0, 0.02), reason: '${t.id} stands on y = 0');
      expect(b[4], closeTo(t.height, t.height * 0.12), reason: t.id);
    }
  });

  test('colourways: bright ones, one plain; drifts and logs none', () {
    for (final t in winterObjects) {
      final ways = colourwaysOf(t);
      if (const {'wnDrift', 'wnDriftBank', 'wnLogPile'}.contains(t.id)) {
        expect(ways, hasLength(1), reason: t.id);
        continue;
      }
      expect(ways.length, greaterThanOrEqualTo(4), reason: t.id);
      expect(ways.where((w) => w.muted), hasLength(1), reason: t.id);
    }
  });

  test('placed in a snowy area, each exports with its colourway', () {
    for (final t in winterObjects) {
      final (next, problem) = placeObject(
        _plot(),
        t.id,
        20 - t.w ~/ 2,
        20 - t.d ~/ 2,
        0,
      );
      expect(next, isNotNull, reason: '${t.id}: $problem');
      final o = next!.objects.last;
      final way = colourwaysOf(t).last;
      final d = next.withObject(o.copyWith(colourway: () => way.id));
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes']! as List).cast<Map>();
      final node = nodes.firstWhere((n) => n['name'] == 'obj_${o.id}');
      final e = node['extras']! as Map;
      expect(e['object'], t.id);
      if (way.id != originalColourway.id) {
        expect(e['colourway'], way.id, reason: t.id);
      }
    }
  });

  test('the string lights glow: a light, lit parts in the file', () {
    final t = roomObjectType('wnStringLights')!;
    expect(t.tags.light, isNotNull);
    expect(t.shape().parts.where((p) => p.group == 'glow'), isNotEmpty);
  });

  test('the log cabin: log walls, a finish of its own, frosted', () {
    final cabin = BuildingType.cabin.make('c1', 10, 10);
    expect(cabin.wall, WallFinish.logs);
    final f = buildingFinish('logs', 0xFF9A6238);
    expect(f.id, 'bd_logs_9a6238');
    expect(f.source!(), hasLength(f.size * f.size));
    final d = repairRoom(_plot(snow: 0).copyWith(buildings: [cabin]));
    final m = buildRoomModel(d);
    final logs = m.textures.keys.where((k) => k.contains('logs')).toList();
    expect(logs, isNotEmpty);
    // (Under snow its log walls frost in their seams.)
    final s = buildRoomModel(d.copyWith(snow: 1));
    final (_, plain) = m.textures[logs.first]!;
    final (_, frosted) = s.textures[logs.first]!;
    expect(frosted, isNot(equals(plain)));
    // (And it saves and loads.)
    expect(AreaBuilding.fromJson(cabin.toJson())!.wall, WallFinish.logs);
  });
}
