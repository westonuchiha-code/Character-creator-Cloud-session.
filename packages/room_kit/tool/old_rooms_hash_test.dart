// The hash of every ready-made room's .glb and design (to hold the old
// rooms byte for byte the same while the builder grows):
//   flutter test --no-pub tool/old_rooms_hash_test.dart
//   (OUT=file writes them there, to compare with a run before the change)
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

String _hash(Uint8List b) {
  var h = 0xcbf29ce484222325;
  for (final v in b) {
    h = ((h ^ v) * 0x100000001b3) & 0x7FFFFFFFFFFFFFFF;
  }
  return '${h.toRadixString(16)} ${b.length}';
}

String _bare(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  final n = d.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
  for (final e in j['nodes'] as List) {
    final x = (e as Map)['extras'];
    if (x is Map) {
      x.remove('style');
      x.remove('otherStyles');
    }
  }
  return '${_hash(utf8.encode(jsonEncode(j)))} ${_hash(glb.sublist(20 + n))}';
}

void main() {
  test('hashes', () {
    final out = <String>[];
    for (final s in roomSamples) {
      if (s.limits.big) continue;
      for (final style in RoomStyle.values) {
        if (s.outdoor && style != RoomStyle.normal) continue;
        final d = s.copyWith(style: style);
        out.add(
          '${s.name} ${style.name} '
          '${_bare(exportRoomGlb(d, look: FacetLook.ps1))} '
          '${_hash(utf8.encode(jsonEncode(d.toJson())))}',
        );
      }
    }
    out.forEach(print);
    final to = Platform.environment['OUT'];
    if (to != null) File(to).writeAsStringSync('${out.join('\n')}\n');
  }, timeout: const Timeout(Duration(minutes: 60)));
}
