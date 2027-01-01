// Every fault of the jelly slimes of the sweep against the ground, not only
// the first (slime_checks.dart): to OUT. Writes the designs to DUMP, or reads
// them from LOAD, for two versions of the code to measure the same ones.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import '../test/slime_checks.dart';

void main() {
  test('jelly ground', () {
    final env = Platform.environment;
    final load = env['LOAD'];
    final all = load == null
        ? everyBase()
        : [
            for (final j in jsonDecode(File(load).readAsStringSync()) as List)
              MonsterKit.repair(
                MonsterDesign.fromJson(j as Map<String, dynamic>)!,
              ),
          ];
    if (env['DUMP'] case final to?) {
      File(to).writeAsStringSync(jsonEncode([for (final d in all) d.toJson()]));
    }
    final part = int.parse(env['PART'] ?? '1'),
        of = int.parse(env['OF'] ?? '1');
    final out = StringBuffer();
    for (final d in share(all, part, of)) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SlimeSpec(d), u = s.u;
      final found = <String, (double, String)>{};
      void bad(String what, double much, String where) {
        if (much > (found[what]?.$1 ?? 0)) found[what] = (much, where);
      }

      if (m.bounds.$1.y < -1e-6) bad('REST', -m.bounds.$1.y / u, '');
      for (final c in m.clips) {
        final mv = slimeMove(c.id)!, last = c.times.length - 1;
        for (var i = 0; i <= last; i++) {
          final w = clipWorld(m, c, i);
          var low = double.infinity, what = '';
          for (final p in m.pieces) {
            for (final v in vertices(m, w, only: [p])) {
              if (v.y < low) (low, what) = (v.y, p.name);
            }
          }
          final k = c.loop && i == last ? 0.0 : c.times[i] / c.duration;
          final lift = mv.lift?.call(s, k) ?? 0;
          final off = (low - 0.002 * u - lift).abs() / u;
          final foot = (c.rootPlace[i * 3 + 1] - low) / u;
          final at = '${c.id} $i/$last $what';
          if (off > 0.01) bad('OFF', off, at);
          if (foot > 0.02) bad('FOOT', foot, at);
        }
      }
      if (found.isNotEmpty) {
        out.writeln('${d.name} u ${u.toStringAsFixed(2)} $found');
      }
    }
    File(env['OUT']!).writeAsStringSync('$out');
  }, timeout: Timeout.none);
}
