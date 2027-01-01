import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

int h(List<int> b) {
  var x = 0xcbf29ce484222325;
  for (final v in b) {
    x = (x ^ v) * 0x100000001b3;
  }
  return x;
}

void main() {
  test('hashes', () {
    final part = int.parse(Platform.environment['PART'] ?? '0');
    final files = [
      for (final f in Directory('samples').listSync(recursive: true))
        if (f.path.endsWith('.room.json') && (part == 9 ? f.path.contains('sunken_hall') : !f.path.contains('sunken_hall') && !f.path.contains('castle_yard'))) f as File,
    ]..sort((a, b) => a.path.compareTo(b.path));
    final out = <String>[];
    for (final (i, f) in files.indexed) {
      if (part != 9 && i % 3 != part) continue;
      final d = repairRoom(RoomDesign.fromJson(jsonDecode(f.readAsStringSync()))!);
      final j = utf8.encode(jsonEncode(d.toJson()));
      out.add('${f.path} ${h(j)} ${h(exportRoomGlb(d))}');
      if (!d.outdoor) {
        for (final (n, v) in [
          ('rough', d.copyWith(rough: true)),
          ('vault', d.copyWith(vaulted: true)),
          ('real', d.copyWith(style: RoomStyle.realistic)),
        ]) {
          final r = repairRoom(v);
          out.add('${f.path} $n ${h(exportRoomGlb(r))}');
        }
      }
    }
    File(Platform.environment['OUT']!).writeAsStringSync('${out.join('\n')}\n');
  }, timeout: const Timeout(Duration(minutes: 60)));
}
