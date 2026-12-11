// Which pieces of a ride preset make its flush-check misses
// (test/flush_test.dart): the wrong pixels by the piece shown and the
// piece really in front, worst first, and its flat layers.
//
//   RIDES="Bubblegum Pop,Zorbo Loud" flutter test tool/flush_blame_test.dart
import 'dart:io';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('blame', () async {
    final only = Platform.environment['RIDES']?.split(',');
    for (final type in RideKit.types.values) {
      for (final d in type.presets) {
        if (only != null && !only.contains(d.name)) continue;
        final ride = await buildRide(d);
        final scene = Scene(sky: 0xFF000000)..root.add(ride.root);
        final pairs = <String, int>{};
        final r = flushCheck(
          d.name,
          scene,
          subject: ride.root,
          blame: (s, n) {
            final k = '${s.node.name} <- ${n.node.name}';
            pairs[k] = (pairs[k] ?? 0) + 1;
          },
        );
        final b = StringBuffer('== $r\n');
        for (final e
            in (pairs.entries.toList()
                  ..sort((a, c) => c.value.compareTo(a.value)))
                .take(12)) {
          b.writeln('  px ${e.value}\t${e.key}');
        }
        for (final e in coplanarLayers(ride.root).entries) {
          b.writeln(
            '  flat ${(e.value * 1e4).toStringAsFixed(1)} cm2\t${e.key}',
          );
        }
        // ignore: avoid_print
        print(b);
        ride.dispose();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
