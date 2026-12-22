// The way into a building stays clear: nothing stands in front of its
// ground-floor doors (a tree, a rock), whichever way it faces.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('nothing stands in front of a building\'s door', () {
    final type = natureObjects.first;
    for (final facing in BuildingFacing.values) {
      final house = BuildingType.house
          .make('house', 24, 24)
          .copyWith(facing: facing);
      final d = repairRoom(
        meadowHollowSample.copyWith(buildings: [house], objects: const []),
      );
      expect(d.buildings, hasLength(1));
      final door = buildingDoors(house).single;
      final (dx, _, dz) = buildingToRoom(d, house, 0, door.x, 0, door.z + 0.7);
      final cx = ((dx + d.widthM / 2) / RoomDesign.cell).floor();
      final cz = ((dz + d.depthM / 2) / RoomDesign.cell).floor();
      expect(inDoorway(d, dx, dz), isTrue, reason: facing.name);
      final c = checkPlace(d, type.id, cx, cz, 0);
      expect(c.problem, 'The way into a building is there');
      // (Two metres out: fine.)
      final (fx, _, fz) = buildingToRoom(d, house, 0, door.x, 0, door.z + 3);
      expect(inDoorway(d, fx, fz), isFalse);
      // (A tree already there when the house goes up: not kept by
      // repair, so the Room Creator refuses the change.)
      final placed = PlacedObject(id: 'tree', type: type.id, x: cx, z: cz);
      final before = repairRoom(
        meadowHollowSample.copyWith(objects: [placed], buildings: const []),
      );
      expect(before.objects, hasLength(1));
      final after = repairRoom(before.copyWith(buildings: [house]));
      expect(after.objects, isEmpty);
    }
  });
}
