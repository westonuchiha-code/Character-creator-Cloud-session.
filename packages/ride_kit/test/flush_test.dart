// Flush-surface check for every ride preset
// (package:engine3d/flush_check.dart): each drawn alone from 16 turns at
// 3 heights, the engine's order against a depth-buffered drawing of the
// same triangles. Wrong pixels per 10000 of the model's must stay under
// its limit below (a new preset gets [_newLimit]), and no two of its
// triangles may lie flat on each other (docs/MODEL_RULES.md).
// FLUSH_OUT=<file> writes the numbers (name, per 10000, worst view,
// coplanar cm²) there too.
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

/// Preset (type:name): wrong pixels per 10000, at most (measured
/// 2026-12-09 after the sort group, the flush fixes and the deck's
/// underside bias, with a fifth to spare).
const _limits = <String, int>{
  'skateboard:Bubblegum Pop': 3,
  'skateboard:Sidewalk Plank': 4,
  'skateboard:Honey Stripe': 5,
  'skateboard:Coral Fish': 3,
  'skateboard:Glass Swallow': 2,
  'skateboard:Cobalt Pig': 3,
  'skateboard:Night Hammer': 3,
  'skateboard:Tide Runner': 1,
  'skateboard:Sunny Mini': 2,
  'skateboard:Jade Pin': 2,
  'skateboard:Zorbo Loud': 3,
  'skateboard:Hypno Wing': 2,
  'skateboard:Nebula Coffin': 1,
  // (Measured 2026-12-21, the snowboards and the street mix.)
  'skateboard:Oak Twins': 2,
  'skateboard:Candy Twins': 2,
  'skateboard:Glacier Twins': 1,
  'skateboard:Fin Rider': 1,
  'skateboard:Powder Swallow': 1,
  'skateboard:Pin Drop': 2,
  'skateboard:Zebra Pipe': 1,
  'skateboard:Volt Grid': 1,
  'skateboard:Park Rat': 1,
  'skateboard:Timberline': 1,
  'skateboard:Snow Pup': 1,
  'skateboard:Pop on Snow': 1,
  'skateboard:Street Swallow': 4,
};

/// A preset not in [_limits].
const _newLimit = 15;

/// Coplanar overlapping area a preset may have (cm²).
const _coplanarLimits = <String, double>{};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every ride preset draws its layers in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final type in RideKit.types.values) {
      for (final d in type.presets) {
        for (final look in [FacetLook.ps1]) {
          final name = '${type.id}:${d.name}';
          final ride = await buildRide(d, look: look);
          final scene = Scene(sky: 0xFF000000)..root.add(ride.root);
          final r = flushCheck(name, scene, subject: ride.root);
          r.coplanar = coplanarLayers(ride.root).values
              .fold(0.0, (a, b) => a + b);
          out.writeln(
            '$name\t${r.per10k.toStringAsFixed(1)}\t'
            '${r.worst.toStringAsFixed(0)}\t'
            '${(r.coplanar * 1e4).toStringAsFixed(1)}',
          );
          if (r.per10k > (_limits[name] ?? _newLimit) ||
              r.coplanar * 1e4 > (_coplanarLimits[name] ?? 0.5)) {
            bad.add('$r');
          }
          ride.dispose();
        }
      }
    }
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
