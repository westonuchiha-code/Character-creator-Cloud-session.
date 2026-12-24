// Bakes Car Creator bodies for the Room Creator's car arcade machines
// into packages/room_kit/lib/src/arcade_cars.g.dart (arcade_car_bake.dart
// says what and why). Run it again when a body's shape or paint changes
// (test/arcade_car_bake_test.dart says so when it has):
//
//   flutter test tool/arcade_car_bake_test.dart
// ignore_for_file: avoid_print
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'arcade_car_bake.dart';

void main() {
  test('bake the arcade cars', () {
    File(arcadeCarFile).writeAsStringSync(bakeArcadeCars(log: print));
  });
}
