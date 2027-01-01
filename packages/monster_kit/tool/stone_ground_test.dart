// Measures every stone slime of the sweep: under the ground at rest, in moves,
// and how far its attacks start from its battle idle. (Lines: DBG.)
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/slime/moves.dart';

import '../test/slime_checks.dart';

void main() {
  test('s', () {
    for (final d in allBase()) {
      if (d.parts['elementSkin'] != 'rockMade') continue;
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SlimeSpec(d);
      final u = s.u;
      final sb = StringBuffer('DBG ${d.name} u ${u.toStringAsFixed(2)} ');
      for (final p in m.pieces) {
        var lo = 9.0;
        final at = m.joint(p.joint).bind.y;
        for (var i = 1; i < p.mesh.positions.length; i += 3)
          lo = math.min(lo, p.mesh.positions[i] + at);
        if (lo < -1e-6 || lo.isNaN)
          sb.write(
            ' REST ${p.name}@${p.joint} ${(lo / u).toStringAsFixed(4)}u',
          );
      }
      sb.write(
        ' lo ${(m.bounds.$1.y / u).toStringAsFixed(4)} top ${m.facts['leftOut']}',
      );
      final idle = m.clip('battleIdle')!;
      final stood = clipWorld(m, idle, 0);
      var jump = 0.0;
      var w = '';
      for (final id in slimeAttacks) {
        final c = m.clip(id)!;
        for (final k in [0, c.times.length - 1]) {
          final x = clipWorld(m, c, k);
          for (final j in m.joints) {
            if (!j.name.startsWith('stone')) continue;
            final a =
                (x[j.name]!.getTranslation() - stood[j.name]!.getTranslation())
                    .length /
                u;
            if (a > jump) {
              jump = a;
              w = '$id $k ${j.name}';
            }
          }
        }
      }
      var under = 0.0, over = 0.0, wu = '', wo = '';
      for (final c in m.clips) {
        final mv = slimeMove(c.id)!;
        for (var i = 0; i < c.times.length; i += 2) {
          final world = clipWorld(m, c, i);
          var low = 9.0;
          for (final v in vertices(m, world)) low = math.min(low, v.y);
          final lift =
              mv.lift?.call(
                s,
                c.loop && i == c.times.length - 1 ? 0 : c.times[i] / c.duration,
              ) ??
              0;
          final e = low / u;
          if (-e > under) {
            under = -e;
            wu = '${c.id} $i';
          }
          final o = (low - lift) / u;
          if (o.abs() > over && lift == 0) {
            over = o.abs();
            wo = '${c.id} $i';
          }
        }
      }
      sb.write(
        ' JUMP ${jump.toStringAsFixed(4)} $w UNDER ${under.toStringAsFixed(4)} $wu OVER ${over.toStringAsFixed(4)} $wo',
      );
      print(sb);
    }
  }, timeout: Timeout.none);
}
