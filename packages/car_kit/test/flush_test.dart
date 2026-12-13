// Flush-surface check for every body (package:engine3d/flush_check.dart):
// each car drawn alone (shut, and all open where it opens) from the
// standard views, the engine's order
// against a depth-buffered drawing of the same triangles. Wrong pixels
// per 10000 must stay under the limit (the plan's 15), and no two
// triangles may lie flat on each other (docs/MODEL_RULES.md).
// FLUSH_OUT=<file> writes the numbers (name, per 10000, worst view,
// coplanar cm²) there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every body draws its layers in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final b in carBodies) {
      for (final drive in Drive.values) {
        final d = CarKit.repair(
          CarDesign(parts: {'body': b.id, 'drive': drive.name}),
        );
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        // Shut, and (where the body has doors, a bonnet or a hatch that
        // open) with everything open.
        for (final pose in [
          CarPose.shut,
          if (car.model.movers.isNotEmpty) CarPose.allOpen,
        ]) {
          car.pose = pose;
          final name =
              '${b.id}.${drive.name}.${pose == CarPose.shut ? 'shut' : 'open'}';
          final r = flushCheck(name, scene, subject: car.root);
          r.coplanar = coplanarLayers(car.root).values
              .fold(0.0, (a, b) => a + b);
          out.writeln(
            '$name\t${r.per10k.toStringAsFixed(1)}\t'
            '${r.worst.toStringAsFixed(0)}\t'
            '${(r.coplanar * 1e4).toStringAsFixed(1)}',
          );
          if (r.per10k > _limit || r.coplanar * 1e4 > 0.5) bad.add('$r');
        }
        car.dispose();
      }
    }
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
