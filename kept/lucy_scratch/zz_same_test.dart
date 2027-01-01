import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
int h(Iterable<num> l) { var x = 17; for (final v in l) { x = (x * 1000003 ^ (v * 100000).round()) & 0x3FFFFFFFFFFFFF; } return x; }
void main() => test('x', () {
  final out = File(const String.fromEnvironment('OUT')).openWrite();
  final all = {for (final d in [...roomSamples, ...battlePlaces]) if (d.outdoor) d.name: d};
  for (final d in all.values) {
    final n = <String,int>{};
    for (final p in buildRoomModel(d).root.all) { final m = p.mesh; if (m == null) continue;
      final k = n[p.name] = (n[p.name] ?? 0) + 1;
      out.writeln('${d.name}|${p.name}#$k|${h(m.positions)}|${h(m.uvs)}|${m.indices.length ~/ 3}');
    }
  }
  return out.close();
}, timeout: const Timeout(Duration(minutes: 20)));
