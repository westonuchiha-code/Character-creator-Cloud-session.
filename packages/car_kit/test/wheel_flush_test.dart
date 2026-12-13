// Flush check for the wheels (package:engine3d/flush_check.dart) on the
// Hot Hatch: every rim with every tyre at each of a set of extremes
// (size, width, offset, camber, ride height, brakes), right-hand drive,
// and every rim at each extreme left-hand drive. Each car is judged
// whole and close round its front right wheel (in its arch, the brake
// behind the spokes); no two triangles may lie flat on each other.
// FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

/// The extremes each rim and tyre is tried at (repaired to fit).
const extremes = <String, Map<String, String>>{
  'stock': {},
  'small': {'wheelSize': '12', 'tyreWidth': '135', 'offset': 'in20'},
  'big': {'wheelSize': '17', 'tyreWidth': '195', 'offset': 'out10'},
  'slammed': {
    'ride': 'slammed',
    'wheelSize': '14',
    'camber': 'stance',
    'offset': 'out10',
  },
  'lifted': {'ride': 'lifted', 'wheelSize': '15'},
  'camber': {'camber': 'extreme', 'offset': 'out20', 'wheelSize': '14'},
  'brakes': {
    'brakes': 'big',
    'wheelSize': '15',
    'ride': 'lowered',
    'camber': 'mild',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every rim and tyre draws in order at the extremes', () async {
    final out = StringBuffer();
    final bad = <String>[];
    final seen = <CarDesign>{};
    for (final drive in Drive.values) {
      for (final rim in RimStyle.values) {
        for (final tyre in TyreKind.values) {
          // (Left-hand drive: the wheels are the same; one tyre each.)
          if (drive == Drive.lhd && tyre != TyreKind.street) continue;
          for (final e in extremes.entries) {
            final d = CarKit.repair(
              CarDesign(
                parts: {
                  'body': 'hotHatch',
                  'drive': drive.name,
                  'rim': rim.name,
                  'tyre': tyre.name,
                  ...e.value,
                },
              ),
            );
            if (!seen.add(d)) continue;
            final car = await buildCar(d);
            final scene = Scene(sky: 0xFF000000)..root.add(car.root);
            final wheel = car.root.byName()['wheel.front.right']!;
            final name = '${drive.name}.${rim.name}.${tyre.name}.${e.key}';
            final whole = flushCheck(name, scene, subject: car.root);
            final close = flushCheck(
              '$name.close',
              scene,
              subject: wheel,
              views: flushViews(pitches: const [-0.3, 0.0], turns: 8),
            );
            final cop = coplanarLayers(car.root).values
                .fold(0.0, (a, b) => a + b);
            out.writeln(
              '$name\t${whole.per10k.toStringAsFixed(1)}\t'
              '${close.per10k.toStringAsFixed(1)}\t'
              '${(cop * 1e4).toStringAsFixed(2)}',
            );
            if (whole.per10k > _limit) bad.add('$whole');
            if (close.per10k > _limit) bad.add('$close');
            if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
            car.dispose();
          }
        }
      }
    }
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
