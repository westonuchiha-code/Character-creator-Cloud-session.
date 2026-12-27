// Every row and choice of the Vehicle Creator changes the model, or its page
// says why it does not (row_walk.dart).
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/vehicles/vehicle_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:vehicle_kit/vehicle_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

void main() {
  test('every row changes the model or says why', () {
    final c = VehicleController();
    final ctx = VehicleCtx(
      c,
      FacetLook.values.first,
      VehicleThumbs(VehicleFactory(), enabled: false),
    );
    walkRows<VehicleDesign>(
      designs: [for (final d in vehiclePresets) (d.name, d)],
      load: c.load,
      design: () => c.design,
      pages: () => [
        for (final cat in vehicleCategories)
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
      ],
      json: (d) => d.toJson(),
      look: (d) => glbLook(vehicleGlbJob((d.toJson(), 0))),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
