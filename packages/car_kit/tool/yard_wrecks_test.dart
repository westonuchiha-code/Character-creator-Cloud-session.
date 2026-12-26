// Writes room_kit's yard_wrecks.g.dart: the wrecked cars that stand in
// the ready-made scrapyard (junkyard_sample.dart; room_kit cannot build
// a car itself). Each is a whole Car Creator design, wrecked. Run it
// again when a car's sizes or damage change:
//
//   flutter test tool/yard_wrecks_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';

/// A body and its paint, one a wreck spot.
const _cars = [
  ('keiVan', 0xFFE8742A),
  ('tallWagon', 0xFF3AA89A),
  ('hotHatch', 0xFFE0508C),
  ('keiTruck', 0xFFF0E4C4),
  ('kei4x4', 0xFF8ACC2E),
  ('retroCoupe', 0xFF6A48A8),
];

void main() {
  test('yard wrecks', () {
    // ignore: avoid_print
    print('BODIES ${[for (final b in carBodies) b.id]}');
    final ids = {for (final b in carBodies) b.id};
    final out = StringBuffer('''
// Written by car_kit's tool/yard_wrecks_test.dart: do not edit.

/// The scrapyard's wrecked cars, one a wreck spot: each one's object
/// type (its size) and its Car Creator design (JSON).
const yardWrecks = <(String, String)>[
''');
    for (final (body, paint) in _cars) {
      expect(ids, contains(body));
      final json = sceneryCar(
        CarKit.repair(
          CarDesign(
            name: 'Yard wreck',
            parts: {'body': body},
            colors: {'paint': paint},
          ),
        ),
        stage: DamageStage.wrecked,
      );
      out.writeln("  ('${carTypeFor(json)}', r'''${jsonEncode(json)}'''),");
      // ignore: avoid_print
      print('CAR $body ${carTypeFor(json)} ${jsonEncode(json).length}');
    }
    out.writeln('];');
    File('../room_kit/lib/src/yard_wrecks.g.dart')
        .writeAsStringSync(out.toString());
  });
}
