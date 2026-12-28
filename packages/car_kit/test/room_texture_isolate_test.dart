// What a car draws from pictures of its own (roof show parts, bed
// parts, art panels, armour) shows in the creator too: the app builds
// its cars on another isolate, and the pictures come back with them.
import 'dart:isolate';

import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show roomTextures;

CarModel _job(Map<String, Object?> d) => buildCarModel(CarDesign.fromJson(d));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a car built on another isolate keeps its own pictures', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final d = CarKit.repair(
        CarDesign(
          parts: {
            'body': 'hotHatch',
            'roofLoad': 'kayak',
            'armourDoors': 'bolted',
          },
        ),
      );
      final json = d.toJson();
      final m = await Isolate.run(() => _job(json));
      final ids = {
        for (final p in m.pieces)
          if (p.room?.startsWith('tex:') ?? false) p.room!.substring(4),
      };
      expect(ids, contains('car_armour_steel'));
      expect(ids, contains('car_roof_show'));
      final car = await instantiateCar(m);
      for (final id in ids) {
        expect(roomTextures, contains(id));
      }
      car.dispose();
    });
  });
}
