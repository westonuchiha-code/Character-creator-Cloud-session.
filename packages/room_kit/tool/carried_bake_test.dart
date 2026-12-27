// Writes packages/item_kit/lib/src/carried.g.dart (carried_bake.dart says
// what and why). Run it again when one of those objects changes
// (test/carried_test.dart says so when it has), in packages/room_kit:
//
//   flutter test tool/carried_bake_test.dart
// ignore_for_file: avoid_print
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'carried_bake.dart';

void main() {
  test('bake the pocket things', () {
    File(carriedFile).writeAsStringSync(bakeCarried(log: print));
  });
}
