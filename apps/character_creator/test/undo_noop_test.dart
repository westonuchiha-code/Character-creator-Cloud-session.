import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// Choosing what is already chosen is no step: undo never does nothing,
/// and what was undone can still be redone.
void main() {
  for (final (name, make) in <(String, dynamic Function())>[
    ('character', CreatorController.new),
    ('ride', RideController.new),
    ('weapon', WeaponController.new),
    ('item', ItemController.new),
    ('vehicle', VehicleController.new),
    ('car', CarController.new),
    ('monster', MonsterController.new),
  ]) {
    test('$name: the same choice again is no undo step', () {
      final c = make();
      c.set(c.design.copyWith());
      expect(c.canUndo, isFalse);
      c.set(c.design.copyWith(name: 'Other'));
      c.undo();
      c.set(c.design.copyWith());
      expect(c.canRedo, isTrue);
      c.redo();
      expect(c.design.name, 'Other');
    });

    test('$name: undo, redo and load put a look at an option away', () {
      final c = make();
      c.set(c.design.copyWith(name: 'Other'));
      final seen = c.design.copyWith(name: 'Looking');
      for (final f in [c.undo, c.redo, () => c.load(c.design)]) {
        c.startPreview(seen);
        expect(c.shown.name, 'Looking');
        f();
        expect(c.shown.name, c.design.name);
      }
    });
  }
}
