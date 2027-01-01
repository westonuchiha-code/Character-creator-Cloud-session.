// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
String h(Uint8List b) {
  var h = 0xcbf29ce484222325;
  for (final v in b) { h = ((h ^ v) * 0x100000001b3) & 0x7FFFFFFFFFFFFFFF; }
  return '${h.toRadixString(16)} ${b.length}';
}
void main() => test('h', () {
  final out = File(Platform.environment['HOUT']!)..writeAsStringSync('');
  for (final s in roomSamples) {
    if (!s.outdoor) continue;
    if (const ['Banger ground', 'Drained pool'].contains(s.name)) continue;
    for (final t in [null, DayTime.day, DayTime.dusk, DayTime.night, DayTime.dawn]) {
      final d = t == null ? s : withTimeOfDay(s, t);
      out.writeAsStringSync('${s.name} ${t?.name} ${h(exportRoomGlb(d))}\n', mode: FileMode.append);
    }
  }
}, timeout: const Timeout(Duration(minutes: 90)));
