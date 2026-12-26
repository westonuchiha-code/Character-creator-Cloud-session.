import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/catalog.dart' show Shuffle;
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

  // A page with few choices lands on the ones it has more often than not:
  // the press then looked broken (and is no undo step).
  for (final (name, make, areas)
      in <(String, dynamic Function(), List<Object?>)>[
        (
          'character',
          CreatorController.new,
          [
            // (Not the prints: a character may wear none.)
            for (final a in Shuffle.values)
              if (a != Shuffle.prints) a,
          ],
        ),
        (
          'ride',
          RideController.new,
          [
            null, 'deck', 'graphic', 'grip', 'trucks', 'wheels', //
          ],
        ),
        (
          'item',
          ItemController.new,
          [
            null, 'container', 'shape', 'cap', 'liquid', 'label', //
          ],
        ),
        (
          'vehicle',
          VehicleController.new,
          [
            null,
            'chassis',
            'body',
            'cockpit',
            'front',
            'back',
            'top',
            'paint', //
          ],
        ),
        (
          'car',
          CarController.new,
          [
            null, ['rear'], ['front'], ['paint'], //
          ],
        ),
        ('monster', MonsterController.new, [null]),
      ]) {
    test('$name: a shuffle always changes something', () {
      for (final a in areas) {
        final c = make();
        var same = 0;
        for (var i = 0; i < 30; i++) {
          final was = c.design;
          c.randomise(a);
          if (identical(was, c.design)) same++;
        }
        expect(same, lessThan(2), reason: '$a');
      }
    });
  }
}
