// The auto shop (master list 10j3): a building type with an office and
// service bays (GroundFloor.bays). Each bay is a door a car fits through,
// its roll-up door exported both ways (shut, open, open and lit) with the
// one its shutter and the time say shown; the sign band's picture slot,
// lamps lit at night, its walls breaking where there is plain wall (and
// marked: the bay doors don't); all in the .glb, read back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show loadGltf;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

const _lot = RoomDesign(
  name: 'Lot',
  width: 60,
  depth: 60,
  floor: 'phConcrete',
  outdoor: true,
);

RoomDesign _shop({
  ShutterState shutter = ShutterState.open,
  bool lit = false,
  BreakWalls breaks = BreakWalls.none,
}) {
  final b = BuildingType.autoShop
      .make('shop', 16, 20)
      .copyWith(shutter: shutter, lit: lit, breakWalls: breaks);
  return repairRoom(_lot.copyWith(buildings: [b]));
}

void main() {
  test('three bays and the office, each a door', () {
    final b = BuildingType.autoShop.make('shop', 0, 0);
    expect(b.ground, GroundFloor.bays);
    final doors = buildingDoors(b);
    expect([for (final d in doors) d.key], ['door', 'bay_1', 'bay_2', 'bay_3']);
    final (x0, x1, _, _) = BuildingPlan(b).body(0);
    for (final d in doors.skip(1)) {
      // (Wide enough for every car, 1.48 m, with room; inside the front.)
      expect(d.width, BuildingPlan.bayWidth);
      expect(d.x - d.width / 2, greaterThan(x0 + 2.8));
      expect(d.x + d.width / 2, lessThan(x1));
    }
    for (var k = 2; k < doors.length; k++) {
      expect(doors[k].x - doors[k - 1].x, greaterThan(BuildingPlan.bayWidth));
    }
    // (High enough for the tallest car, 2 m with a roof box, and under the
    // sign band.)
    expect(BuildingPlan.bayHeight(b.storey), greaterThan(2.6));
  });

  test('each bay shut and open, the shown one by its shutter and the time', () {
    for (final (shutter, lit) in [
      (ShutterState.open, false),
      (ShutterState.open, true),
      (ShutterState.closed, false),
      (ShutterState.closed, true),
    ]) {
      final m = buildRoomModel(_shop(shutter: shutter, lit: lit));
      final parts = {for (final p in m.root.all) p.name: p};
      for (var k = 1; k <= 3; k++) {
        final shut = parts['shop_bay_${k}_shut']!;
        final open = parts['shop_bay_${k}_open']!;
        final openLit = parts['shop_bay_${k}_open_lit']!;
        bool shown(RoomPart p) => p.extras['visible'] != false;
        final isOpen = shutter == ShutterState.open;
        expect(shown(shut), !isOpen);
        expect(shown(open), isOpen && !lit);
        expect(shown(openLit), isOpen && lit);
        for (final p in [shut, open, openLit]) {
          expect(p.extras['door'], 'bay_$k');
          expect(p.mesh!.triangleCount, greaterThan(0));
        }
        expect(openLit.material, 'glow');
      }
      expect(parts['shop_sign']!.extras['picture'], 'sign');
    }
  });

  test('its walls break where they are plain, the bay doors marked', () {
    final m = buildRoomModel(_shop(breaks: BreakWalls.all));
    final marks = [
      for (final p in m.root.all)
        if (p.extras['breakMarks'] case final List l) ...l.cast<Map>(),
    ];
    expect(marks.any((x) => x['kind'] == 'bayDoors'), isTrue);
    expect(m.root.all.where((p) => p.extras['breakWall'] != null), isNotEmpty);
  });

  test(
    'in the .glb: the bays, their doors\' parts, the sign, read back',
    () async {
      final glb = exportRoomGlb(_shop(lit: true));
      await loadGltf(glb);
      final nodes = (_json(glb)['nodes']! as List).cast<Map>();
      Map extrasOf(String name) =>
          nodes.firstWhere((n) => n['name'] == name)['extras'] as Map;
      for (var k = 1; k <= 3; k++) {
        final door = extrasOf('shop_door_bay_$k');
        expect(door['kind'], 'bay');
        expect(door['width'], BuildingPlan.bayWidth);
        expect(door['open'], isTrue);
        expect(door['shutPart'], 'shop_bay_${k}_shut');
        for (final name in [
          door['shutPart'] as String,
          ...(door['openParts'] as List).cast<String>(),
        ]) {
          final ex = extrasOf(name);
          expect(ex['door'], 'bay_$k');
          expect(ex['state'], 'open');
        }
        expect(extrasOf('shop_bay_${k}_open_lit')['litWhen'], isTrue);
      }
      expect(extrasOf('shop_sign')['picture'], 'sign');
      final building = nodes.firstWhere(
        (n) => (n['extras'] as Map?)?['building'] != null,
      );
      expect(
        ((building['extras'] as Map)['building'] as Map)['ground'],
        'bays',
      );
    },
  );
}
