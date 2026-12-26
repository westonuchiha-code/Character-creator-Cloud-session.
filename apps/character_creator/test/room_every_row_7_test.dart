import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'room_rows.dart';

// The scrapyard's things and a wrecked car, the cursor on each.
void main() {
  walkRooms(
    const {},
    which: (c) => const {'objects', 'place', 'logic'}.contains(c),
    more: () => [
      for (final id in const ['spHeapBig', 'spHeap', 'spPanels', 'spTyres'])
        yardWith(id),
      _wreck(),
    ],
  );

  test('every colourway of the scrapyard\'s things looks its own', () {
    for (final id in const ['spHeapBig', 'spHeap', 'spPanels', 'spTyres']) {
      final d = yardWith(id);
      final seen = <int, String>{};
      for (final w in colourwaysOf(roomObjectType(id)!)) {
        final look = roomLook(
          d.withObject(d.objects.single.copyWith(colourway: () => w.id)),
        );
        expect(seen[look], isNull, reason: '$id: ${w.label}');
        seen[look] = w.label;
      }
      expect(seen.length, greaterThan(1), reason: id);
    }
  });
}

RoomDesign _wreck() {
  final c = RoomController(
    const RoomDesign(name: 'Wreck', width: 32, depth: 32, outdoor: true),
  );
  expect(
    c.holdCar(sceneryCar(CarKit.presets.first, stage: DamageStage.wrecked)),
    isTrue,
  );
  c
    ..cursorX = 10
    ..cursorZ = 10
    ..place();
  expect(c.design.objects, hasLength(1));
  return c.design;
}
