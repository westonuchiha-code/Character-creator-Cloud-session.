import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/car_export.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import '/home/user/Character-creator-Cloud-session./apps/test_track/test/support/exports.dart';

void main() {
  test('probe', () {
    for (final id in ['car_hotHatch','car_keiTruck','car_keiVan','car_tallWagon','car_roadster','car_gullwingCoupe','car_microVan','car_retroCoupe','car_kei4x4']) {
      final spec = readCarSpec(id, exportBytes(id));
      String run(String name, double kmh, double secs, CarControls Function(double t, CarBody c) f) {
        final g = FlatGround();
        final c = CarBody(spec)..placeOn(g, 0, 0, 0);
        c.velocity = c.forward * (kmh / 3.6);
        final n = {for (final s in WheelSlip.values) s: 0.0};
        var tot = 0.0, maxA = 0.0, maxSl = 0.0, dr = 0.0, sum=0.0, cnt=0;
        final lastSpin = <double>[];
        for (var i = 0; i < secs * 120; i++) {
          c.controls = f(i / 120, c);
          c.step(1 / 120, g);
          if (i < 12) continue;
          if (c.drifting) dr += 1/120;
          maxSl = math.max(maxSl, c.slideAngle.abs());
          for (final w in c.wheels) {
            tot += 1 / 480;
            if (w.slip == WheelSlip.none || w.slide > .08) n[w.slip] = n[w.slip]! + 1 / 480;
            if (w.slip == WheelSlip.spinning) lastSpin.add(c.speedKmh);
            final a = w.slipLat.abs() / math.max(c.velocity.length, 3);
            maxA = math.max(maxA, a); sum+=a; cnt++;
          }
        }
        return '$name: side ${n[WheelSlip.sideways]!.toStringAsFixed(2)} spin ${n[WheelSlip.spinning]!.toStringAsFixed(2)} lock ${n[WheelSlip.locked]!.toStringAsFixed(2)} of ${tot.toStringAsFixed(1)}s maxSlip ${maxA.toStringAsFixed(2)} mean ${(sum/cnt).toStringAsFixed(2)} body ${(maxSl*57.3).toStringAsFixed(0)}deg drift ${dr.toStringAsFixed(1)}s spinTo ${lastSpin.isEmpty ? '-' : lastSpin.reduce(math.max).toStringAsFixed(0)}';
      }
      print('== $id');
      print(run('launch full', 0, 4, (t, c) => const CarControls(throttle: 1)));
      for (final v in [40.0, 80.0]) for (final s in [.3, .6, 1.0])
        print(run('turn $s @${v.toInt()}', v, 3, (t, c) => CarControls(throttle: 1, steer: s)));
      print(run('tap 1.0/.3s @60', 60, 2, (t, c) => CarControls(throttle: 1, steer: t < .4 ? 1 : 0)));
      print(run('drift @60', 60, 3, (t, c) => CarControls(throttle: 1, steer: 1, handbrake: t < .5 ? 1 : 0)));
      print(run('brake @80', 80, 2, (t, c) => const CarControls(brake: 1)));
    }
  });
}
