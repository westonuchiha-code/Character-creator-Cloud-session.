// The lighting look a car is shown in (EXPORTS.md, Lighting): kept by its
// design (through a repair too), saved in its JSON, and named in its
// .glb's extras, read back from the file, on every body.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbDesign, glbJson;
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a design without a look saves as before', () {
    final d = plainCar(carBodies.first.id);
    expect(d.lighting, isNull);
    expect(d.toJson().containsKey('lighting'), isFalse);
    expect(CarDesign.fromJson(d.toJson()), d);
  });

  test('the look stays with the design', () {
    final d = plainCar(carBodies.first.id).withLighting('showroom');
    expect(d.toJson()['lighting'], 'showroom');
    expect(CarDesign.fromJson(d.toJson()), d);
    expect(CarKit.repair(d).lighting, 'showroom');
    expect(d.withPart('drive', Drive.lhd.name).lighting, 'showroom');
    expect(d.withLighting(null).lighting, isNull);
    expect(d == d.withLighting('moonlight'), isFalse);
  });

  for (final b in carBodies) {
    test('${b.id}: the .glb names the look, read back', () {
      final d = plainCar(b.id).withLighting('sunsetBacklight');
      final glb = exportCarGlb(buildCarModel(d));
      expect((glbJson(glb)!['extras'] as Map)['lighting'], 'sunsetBacklight');
      expect(CarDesign.fromJson(glbDesign(glb)).lighting, 'sunsetBacklight');
    });
  }

  test('no look: no key in the .glb', () {
    final glb = exportCarGlb(buildCarModel(plainCar(carBodies.first.id)));
    expect((glbJson(glb)!['extras'] as Map).containsKey('lighting'), isFalse);
  });
}
