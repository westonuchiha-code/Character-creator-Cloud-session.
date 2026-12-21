// Flush-surface check (package:engine3d/flush_check.dart) for every
// chassis with every body, and every ready-made vehicle: each drawn alone
// from 16 turns at 3 heights (48 views), the engine's order against a
// depth-buffered drawing of the same triangles. Wrong pixels per 10000
// must stay under [_limit], and no two triangles may lie flat on each
// other (docs/MODEL_RULES.md).
// FLUSH_OUT=<file> writes the numbers (name, per 10000, worst view,
// coplanar cm²) there too.
import 'dart:io';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

/// Wrong pixels per 10000 a vehicle may have (as rides and weapons).
const _limit = 15;

/// Every chassis with every body, with a full set of parts on.
Iterable<VehicleDesign> everyCombo() sync* {
  for (final c in chassisIds) {
    for (final b in bodyIds) {
      yield VehicleKit.repair(
        VehicleDesign(
          name: '$c+$b',
          parts: {
            'chassis': c,
            'body': b,
            'spoiler': 'wing',
            'exhaust': 'twin',
            'bumperF': 'bar',
            'bumperR': 'bar',
            'antenna': 'flag',
            'rack': 'rails',
            'screen': 'low',
            'motor': c == 'boat' ? 'outboard' : 'blower',
          },
        ),
      );
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'every chassis and body, and the ready-made ones, draw in order',
    () async {
      final out = StringBuffer();
      final bad = <String>[];
      for (final d in [...everyCombo(), ...vehiclePresets]) {
        final v = await buildVehicleNode(d);
        final scene = Scene(sky: 0xFF000000)..root.add(v.root);
        final r = flushCheck(d.name, scene, subject: v.root);
        r.coplanar = coplanarLayers(v.root).values.fold(0.0, (a, b) => a + b);
        out.writeln(
          '${d.name}\t${r.per10k.toStringAsFixed(1)}\t'
          '${r.worst.toStringAsFixed(0)}\t'
          '${(r.coplanar * 1e4).toStringAsFixed(1)}',
        );
        if (r.per10k > _limit || r.coplanar * 1e4 > 0.5) bad.add('$r');
        v.dispose();
      }
      final path = Platform.environment['FLUSH_OUT'];
      if (path != null) File(path).writeAsStringSync(out.toString());
      expect(bad, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
