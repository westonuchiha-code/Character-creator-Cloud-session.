// Seated in a car, a long skirt or a long coat hangs to the cabin floor and
// lies on it: none of it falls on through the floor to the road. The
// cloth's floor is set to the cabin floor (character_kit setClothFloor)
// for every seat of every body, the three base bodies; the seated clips
// in the export carry the same floor (their clothFloor).
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The lowest point of hanging cloth (what a drape hangs) under [root],
/// up in [root]'s parent's space (the car's).
double _lowestCloth(Node root) {
  updateSkins(root);
  var low = double.infinity;
  root.visit(Matrix4.identity(), (n, world) {
    final skin = n.skin;
    if (skin is! FacetSkin) return;
    final p = n.mesh!.positions;
    for (var i = 0; i < p.length; i += 3) {
      // (only the cloth: the feet are on the pedals or the floor)
      if (!skin.onCloth(i ~/ 3)) continue;
      final w = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
      if (w.y < low) low = w.y;
    }
  });
  return low;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seated, hanging cloth stops at the cabin floor', () async {
    final people = <(String, FacetCharacter)>[];
    for (final (n, d) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ]) {
      for (final (what, worn) in [
        ('long skirt', d.copyWith(bottom: 'skirt_long_flowy')),
        ('long coat', d.copyWith(outer: 'coat_long', outerOpen: false)),
      ]) {
        people.add((
          '$n $what',
          await instantiateFacet(
            FacetModel.holding(
              worn.toSpec(),
              FacetLook.ps1,
              left: true,
              right: true,
            ),
          ),
        ));
      }
    }
    var below = 0, checked = 0;
    for (final b in carBodies) {
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': b.id})),
      );
      final c = car.model.mounts.cabin, lift = car.model.lift;
      for (final seat in car.model.seats) {
        for (final (name, who) in people) {
          final why = '${b.id} ${seat.id}, $name';
          car.root.children.remove(who.root);
          seatCharacter(who, car, seat);
          // The cabin floor, up in the character's own space (its root
          // only turns about up: up stays up).
          setClothFloor(who.root, c.floorY + lift - who.root.position.y);
          who.animate(0);
          final low = _lowestCloth(who.root);
          checked++;
          if (low < c.floorY + lift - 0.002) below++;
          expect(
            low,
            greaterThanOrEqualTo(c.floorY + lift - 0.002),
            reason:
                '$why: cloth ${(c.floorY + lift - low) * 1000} mm '
                'under the cabin floor',
          );
          setClothFloor(who.root, clothFloor);
        }
      }
    }
    expect(checked, greaterThan(0));
    expect(below, 0);
  });
}
