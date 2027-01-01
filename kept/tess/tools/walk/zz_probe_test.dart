import 'dart:math' as math;

import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/walker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() => test('x', () async {
  final p = Place.read('road_1', await exported('road_1.glb'));
  for (final (i, b) in p.banks.indexed) {
    if (((b.a.$1 + 2.5).abs() < 3 && (b.a.$3 - 63).abs() < 4) || i == 47)
      print('$i ${b.a} ${b.b} ${b.back}');
  }
  final you = Walker(p.solids, x: -2.0, y: 1.2, z: 64.09);
  print('start ${you.y}');
  for (var i = 0; i < 60; i++) {
    you.advance(1 / 60, -0.7, -0.7);
    if (i % 6 == 0)
      print(
        '${you.x.toStringAsFixed(2)} ${you.y.toStringAsFixed(2)} ${you.z.toStringAsFixed(2)}',
      );
  }
  final b = p.banks[47];
  final (bx, bz) = b.back;
  for (var d = 3.4; d > -2; d -= 0.2) {
    final x = (b.a.$1 + b.b.$1) / 2 + bx * d,
        z = (b.a.$3 + b.b.$3) / 2 + bz * d;
    print(
      'd ${d.toStringAsFixed(1)} ${p.solids.floorBelow(x, z, b.a.$4 + 1)?.y}',
    );
  }
});
