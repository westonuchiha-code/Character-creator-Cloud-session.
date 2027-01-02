// Measures every stone slime of the sweep: under the ground at rest and in
// moves (and what), how far its attacks start and end from its battle idle,
// and how deep its stones are in each other. Lines start DBG; FROM=, EACH=:
// every so manieth; ONLY=: those whose names hold it.
import 'dart:io';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'package:monster_kit/src/slime/build.dart' show stoneHeap;

import '../test/slime_checks.dart';
import '../test/stone_slime_checks.dart';

void main() {
  test('stone ground', () {
    final env = Platform.environment;
    final all = [
      for (final d in allBase())
        if (d.parts['elementSkin'] == 'rockMade' &&
            d.name.contains(env['ONLY'] ?? ''))
          d,
    ];
    print('DBG ${all.length} stone slimes');
    final from = int.parse(env['FROM'] ?? '0');
    final each = int.parse(env['EACH'] ?? '1');
    for (var n = from; n < all.length; n += each) {
      final d = all[n], watch = Stopwatch()..start();
      final m = buildMonsterModel(d, FacetLook.ps1);
      final ms = watch.elapsedMilliseconds;
      final s = SlimeSpec(d), u = s.u;
      final o = StringBuffer(
        'DBG ${d.name} u ${u.toStringAsFixed(2)} ${m.triangles} tri $ms ms',
      );
      final idle = clipWorld(m, m.clip('battleIdle')!, 0);
      var jump = 0.0, jumps = '', under = 0.0, unders = '';
      for (final p in m.pieces) {
        var lo = double.infinity;
        for (var i = 1; i < p.mesh.positions.length; i += 3) {
          lo = math.min(lo, p.mesh.positions[i] + m.joint(p.joint).bind.y);
        }
        if (lo < -1e-6) {
          o.write(' REST ${p.name}@${p.joint} ${(lo / u).toStringAsFixed(4)}');
        }
      }
      // (Its foot, and not what only lies round it.)
      final round = {
        for (final c in stoneHeap(s, SlimeRig(s)).chunks)
          if (c.loose) c.joint,
      };
      var hang = 0.0, hangs = '';
      var off = 0.0, offs = '';
      for (final c in m.clips) {
        final last = c.times.length - 1, mv = slimeMove(c.id)!;
        if (slimeAttacks.contains(c.id)) {
          for (final k in [0, last]) {
            final w = clipWorld(m, c, k);
            for (final j in m.joints) {
              for (var q = 0; q < 16; q++) {
                final e = (w[j.name]!.storage[q] - idle[j.name]!.storage[q])
                    .abs();
                if (e > jump) (jump, jumps) = (e, '${c.id} $k ${j.name}');
              }
            }
          }
        }
        for (var i = 0; i <= last; i += 2) {
          final w = clipWorld(m, c, i);
          var low = double.infinity, what = '';
          for (final p in m.pieces) {
            for (final v in vertices(m, w, only: [p])) {
              if (v.y < low) (low, what) = (v.y, '${p.name}@${p.joint}');
            }
          }
          if (-low / u > under)
            (under, unders) = (-low / u, '${c.id} $i $what');
          final lift =
              mv.lift?.call(
                s,
                c.loop && i == last ? 0 : c.times[i] / c.duration,
              ) ??
              0;
          low = double.infinity;
          for (final p in m.pieces) {
            if (round.contains(p.joint) || p.glow) continue;
            for (final v in vertices(m, w, only: [p])) {
              if (v.y < low) (low, what) = (v.y, '${p.name}@${p.joint}');
            }
          }
          if ((lift - low) / u > hang) {
            (hang, hangs) = ((lift - low) / u, '${c.id} $i/$last $what');
          }
          final e = (low - lift) / u;
          if (e > off) {
            off = e;
            offs =
                '${c.id} $i/$last $what low ${(low / u).toStringAsFixed(3)} lift ${(lift / u).toStringAsFixed(3)}';
          }
        }
      }
      o.write(' JUMP ${jump.toStringAsFixed(4)} $jumps');
      o.write(' UNDER ${under.toStringAsFixed(4)} $unders');
      o.write(' OFF ${off.toStringAsFixed(4)} $offs');
      o.write(' HANG ${hang.toStringAsFixed(4)} $hangs');
      final bad = stonesIn(d, d.name);
      if (bad.isNotEmpty) o.write(' BAD $bad');
      print(o);
    }
  }, timeout: Timeout.none);
}
