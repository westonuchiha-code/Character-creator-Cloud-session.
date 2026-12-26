// What is offered shows: a roof rack only where one goes on (a dome has
// no place for it), and the flag's colour only on an antenna that has it
// (the flag itself is a black and white check).
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  VehicleDesign make(String body, Map<String, String> parts) =>
      VehicleKit.repair(
        VehicleDesign(
          name: 'Test',
          parts: {'chassis': 'car', 'body': body, ...parts},
        ),
      );
  VehicleModel build(VehicleDesign d) => buildVehicleModel(d, FacetLook.r480);
  bool samePage(VehicleModel a, VehicleModel b) {
    for (var i = 0; i < a.page.length; i++) {
      if (a.page[i] != b.page[i]) return false;
    }
    return true;
  }

  test('a roof rack is offered on the bodies it goes on', () {
    final slot = VehicleKit.slot('rack')!;
    for (final o in VehicleKit.slot('body')!.options) {
      final bare = make(o.id, const {}), racked = make(o.id, {'rack': 'rails'});
      expect(
        slot.when!(bare),
        build(racked).triangleCount != build(bare).triangleCount,
        reason: o.label,
      );
    }
  });

  test('the flag colour is offered where it shows', () {
    final ch = VehicleKit.channel('flag')!;
    for (final o in VehicleKit.slot('antenna')!.options) {
      final d = make('van', {'antenna': o.id});
      final m = build(d);
      final other = build(
        d.copyWith(colors: {...d.colors, 'flag': 0xFF123456}),
      );
      // (Painted on the page always; only these antennas wear it.)
      final drawn = o.id != 'none' && !samePage(m, other);
      expect(ch.when!(d), drawn, reason: o.label);
    }
  });
}
