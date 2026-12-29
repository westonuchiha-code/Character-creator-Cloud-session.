// An indoor room's lamps and its own light (RoomLamps): in the Creator's
// lights, in the .glb's baked colours and each lamp's data; a room that
// says nothing is as it was.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:room_kit/room_kit.dart';

import '../tool/lamps_sheet_test.dart' show lampRoom;

/// The middle of the floor's baked light (0..1), and node [name]'s
/// extras, of [d]'s .glb.
(double, Map) _read(RoomDesign d, String name) {
  final glb = exportRoomGlb(d);
  final j = glbJson(glb);
  final nodes = (j['nodes']! as List).cast<Map>();
  final floor = nodes.firstWhere((n) => n['name'] == 'floor');
  final prim =
      (((j['meshes']! as List)[floor['mesh'] as int] as Map)['primitives']
                  as List)
              .first
          as Map;
  final acc =
      (j['accessors']! as List)[(prim['attributes'] as Map)['COLOR_0'] as int]
          as Map;
  final view = (j['bufferViews']! as List)[acc['bufferView'] as int] as Map;
  final data = glb.buffer.asByteData(glb.offsetInBytes);
  final start = 20 + data.getUint32(12, Endian.little) + 8;
  final at =
      start +
      ((view['byteOffset'] ?? 0) as int) +
      ((acc['byteOffset'] ?? 0) as int);
  return (
    data.getUint16(at, Endian.little) / 65535,
    nodes.firstWhere((n) => n['name'] == name)['extras'] as Map,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const low = RoomLamps(daylight: 0.4, brightness: 0.5, reach: 0.6);

  test('the lamps in the room: brightness and reach times their own', () {
    for (final big in [false, true]) {
      final was = buildRoomModel(lampRoom(RoomLamps.standard, big: big)).lights;
      final now = buildRoomModel(lampRoom(low, big: big)).lights;
      expect(now, hasLength(3));
      for (final (i, l) in now.indexed) {
        expect(l.tag.power, closeTo(was[i].tag.power * 0.5, 1e-9));
        expect(l.tag.range, closeTo(was[i].tag.range * 0.6, 1e-9));
        expect(l.tag.colour, was[i].tag.colour);
      }
    }
  });

  test('switched on, a lamp comes back as the room has it', () async {
    final v = await instantiateRoom(buildRoomModel(lampRoom(low)));
    final lit = v.lights.first.intensity;
    expect(lit, closeTo(RoomView.lightIntensity * 0.5, 1e-9));
    v.setLight('l0', false);
    expect(v.lights.first.intensity, 0);
    v.setLight('l0', true);
    expect(v.lights.first.intensity, lit);
    v.dispose();
  });

  test('saved, and in the .glb: baked dimmer, each lamp with its light', () {
    final d = lampRoom(low);
    expect(d.lamps, low);
    expect(RoomDesign.fromJson(d.toJson()), d);
    final (plain, was) = _read(lampRoom(RoomLamps.standard), 'obj_l0');
    final (dim, now) = _read(d, 'obj_l0');
    expect(plain, closeTo(1, 0.001));
    expect(dim, lessThan(0.3));
    final l0 = (was['logic'] as Map)['light'] as Map;
    final l1 = (now['logic'] as Map)['light'] as Map;
    expect(l1['range'], closeTo((l0['range'] as num) * 0.6, 1e-9));
    expect(l1['power'], 0.5);
    final room = glbJson(exportRoomGlb(d));
    final extras = [
      room['extras'],
      for (final s in room['scenes'] as List? ?? const []) (s as Map)['extras'],
      (room['asset'] as Map)['extras'],
    ].whereType<Map>().firstWhere((e) => e['lamps'] != null);
    expect(extras['lamps'], low.toJson());
    expect((extras['light'] as Map)['onThings'], isNotNull);
  });

  test('an item in the room dims with it', () {
    final json = ItemKit.startOf(itemFamilies.first.id).toJson();
    final model = roomItemModel(json)!;
    final type = itemTypeFor(json)!;
    int brightest(RoomLamps l) {
      final (d, why) = placeObject(
        RoomDesign(name: 'Items', lamps: l),
        type,
        4,
        4,
        0,
        from: PlacedObject(id: '', type: type, x: 4, z: 4, item: json),
      );
      expect(why, isNull);
      var most = 0;
      for (final p in buildRoomModel(d!).root.all) {
        final how = itemMaterialOf(p.material)?.$2;
        // (A see-through part shows the dim room behind it.)
        if (how == null || itemClear(model, how) != null) continue;
        final m = p.mesh!;
        for (var i = 0; i < m.vertexCount; i++) {
          final c = m.colors?[i] ?? 0xFFFFFFFF;
          most = c & 0xFF > most ? c & 0xFF : most;
        }
      }
      return most;
    }

    // (Its colours by the room's own light: 0.4 of what they were.)
    final was = brightest(RoomLamps.standard);
    expect(was, greaterThan(200));
    expect(brightest(low), closeTo(was * 0.4, 2));
  });

  test('a plain room says none of it; outdoors has none', () {
    final d = lampRoom(RoomLamps.standard);
    expect(d.toJson().containsKey('lamps'), isFalse);
    expect(buildRoomModel(d).root.extras.containsKey('light'), isFalse);
    expect(
      repairRoom(const RoomDesign(name: 'Out', outdoor: true, lamps: low))
          .lamps,
      RoomLamps.standard,
    );
    // (Out of its range, or nonsense: put right.)
    expect(
      RoomLamps.fromJson({'brightness': 99, 'reach': 0, 'daylight': 'x'}),
      const RoomLamps(brightness: 3, reach: 0.3),
    );
  });
}
