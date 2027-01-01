import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'ape_clash.dart';
void main() => test('d', () {
  final m = buildMonsterModel(junkApeType.start);
  final out = <String>[];
  for (final s in ['L', 'R']) {
    final d = [for (final p in m.pieces) if (!p.clear && p.name.startsWith('forearm_door') && p.name.endsWith(s)) p];
    List<double> c3(MonsterClip? c, int i) { final p = apePosed(d, apeWorld(m, c, i)); return [apeClash(p[0], p[1]), apeClash(p[1], p[2]), apeClash(p[0], p[2])]; }
    final rest = c3(null, 0);
    for (final c in m.clips) { if (c.id == 'ko' || c.id == 'phase2') continue;
      var w = 0.0; for (var i = 0; i < c.times.length; i += 2) { final x = c3(c, i); for (var k = 0; k < 3; k++) { w = math.max(w, x[k] - rest[k]); } }
      if (w > 0.05) out.add('${c.id} $s ${(w * 100).round()}'); }
  }
  print('DOORS ${out.length}: $out');
}, timeout: const Timeout(Duration(minutes: 3)));
