// Pop-up lamp lids follow their lamps: up whenever the head lamps are
// lit, in the car as built (CarInstance) and in the car read back from
// its .glb (CarGlbSwitches), on every body; shut again with the lamps
// off; a pose may still raise them with the lamps off.
import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final b in carBodies) {
    test('${b.id}: the lids rise with the lamps', () async {
      final d = CarKit.repair(
        CarDesign(parts: {'body': b.id, 'headlights': 'popUp'}),
      );
      expect(d.parts['headlights'], 'popUp');
      final car = await buildCar(d);
      final mover = car.model.movers.firstWhere((m) => m.id == lampLidsId);
      final node = car.root.byName()[lampLidsId]!;
      bool up(Node n) => n.rotation.w.abs() < 0.9999;

      // Shut with the lamps off.
      car.pose = CarPose.shut;
      expect(car.openOf(lampLidsId), 0);
      expect(up(node), isFalse);
      // Lit: up, by the lamps alone and by a pose's lights.
      for (final beam in [Beam.low, Beam.high]) {
        car.lights = CarLights(beam: beam);
        expect(car.openOf(lampLidsId), 1, reason: '$beam');
        expect(up(node), isTrue, reason: '$beam');
        expect(
          node.rotation.w,
          closeTo(Quaternion.axisAngle(mover.axis, mover.angle).w, 1e-6),
        );
        car.lights = CarLights.off;
        expect(up(node), isFalse);
      }
      car.pose = const CarPose({}, CarLights(beam: Beam.low));
      expect(up(node), isTrue);
      // (Other lights leave them down.)
      car.pose = const CarPose({}, CarLights(brake: true));
      expect(up(node), isFalse);
      // A pose may raise them with the lamps off.
      car.pose = const CarPose({lampLidsId: 1});
      expect(up(node), isTrue);
      car.pose = CarPose.shut;
      expect(up(node), isFalse);

      // The same car from its file.
      final glb = exportCarGlb(car.model);
      final loaded = await loadGltfModel(glb, name: b.id);
      final sw = CarGlbSwitches(loaded.node, glb);
      final lids = loaded.node.byName()[lampLidsId]!;
      final shut = lids.rotation.clone();
      expect(sw.lampLidsUp, isFalse);
      sw.lights = const CarLights(beam: Beam.low);
      expect(sw.lampLidsUp, isTrue);
      final turned = lids.rotation * shut.conjugated();
      expect(
        turned.w.abs(),
        closeTo(Quaternion.axisAngle(mover.axis, mover.angle).w.abs(), 1e-4),
      );
      sw.lights = CarLights.off;
      expect(sw.lampLidsUp, isFalse);
      expect((lids.rotation.w - shut.w).abs(), lessThan(1e-9));
      car.dispose();
    });
  }

  test('a car without lids: nothing to raise', () async {
    final car = await buildCar(CarKit.repair(const CarDesign()));
    car.lights = const CarLights(beam: Beam.low);
    expect(car.openOf(lampLidsId), 1);
    expect(car.model.movers.any((m) => m.id == lampLidsId), isFalse);
    final glb = exportCarGlb(car.model);
    final loaded = await loadGltfModel(glb, name: 'plain');
    final sw = CarGlbSwitches(loaded.node, glb)
      ..lights = const CarLights(beam: Beam.low);
    expect(sw.lampLidsUp, isFalse);
    car.dispose();
  });
}
