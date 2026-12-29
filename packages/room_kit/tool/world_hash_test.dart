// The hashes of the areas' own .glb files (to hold them unchanged):
//   flutter test --no-pub tool/world_hash_test.dart
// ignore_for_file: avoid_print
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

String _hash(Uint8List b) {
  var h = 0xcbf29ce484222325;
  for (final v in b) {
    h = ((h ^ v) * 0x100000001b3) & 0x7FFFFFFFFFFFFFFF;
  }
  return '${h.toRadixString(16)} ${b.length}';
}

void main() {
  test('hashes', () {
    for (final want in const [
      'Town streets',
      'Interchange',
      'Cedar pass',
      'Beach town',
      'The works',
      'Road network',
      'Meadow hollow',
      'Living room',
    ]) {
      final d = roomSamples.firstWhere((s) => s.name == want);
      print('$want ${_hash(exportRoomGlb(d))}');
    }
    final t = withTimeOfDay(
      roomSamples.firstWhere((s) => s.name == 'Beach town'),
      DayTime.day,
    );
    print('Beach town day ${_hash(exportRoomGlb(t))}');
    for (final e in roomTimeOfDayFiles(t).entries) {
      print('Beach town ${e.key} ${_hash(e.value)}');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
