// The Room Creator's arcade cars (room_kit arcade_cars.g.dart) are baked
// from the Car Creator's bodies, since room_kit cannot build a car
// itself. Here each is built again through car_kit as it stands: the
// baked file must be what that gives, so a changed body or paint never
// leaves the arcade machines showing an old car.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/arcade_car_bake.dart';

void main() {
  test('the baked arcade cars are the Car Creator\'s cars as they stand', () {
    expect(
      File(arcadeCarFile).readAsStringSync() == bakeArcadeCars(),
      isTrue,
      reason:
          'packages/room_kit/lib/src/arcade_cars.g.dart is stale: a car '
          'body or its paint changed. Run in apps/character_creator: '
          'flutter test tool/arcade_car_bake_test.dart',
    );
  });
}
