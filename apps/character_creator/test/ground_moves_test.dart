// Slopes and stairs (moves_ground.dart), read back from the exported file:
// carried along the ground's line at the clip's own speed, a foot that is
// down stands still on the ground, and nothing of a foot goes into it.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/moves/moves_gait.dart';
import 'package:character_creator/src/moves/moves_ground.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: feet stand still on slopes and stairs', () async {
      final glb = realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        ['walk', ...groundGaits.keys],
        false,
        64,
      ));
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      final file = await loadGltfModel(glb, name: sex.name);
      final bad = <String>[];
      var flat = 0.0;
      for (final a in (json['animations'] as List).cast<Map>()) {
        final id = a['name'] as String, extras = a['extras'] as Map;
        final onFloor = groundGaits[id]?.onFloor ?? walkGait.onFloor;
        double of(Map m, String k) => (m[k] as num).toDouble();
        final v = of(extras, 'rootSpeed'),
            c = of({'rootClimb': 0, ...extras}, 'rootClimb');
        final ground = extras['ground'] as Map? ?? const {};
        final stairs = ground['kind'] == 'stairs';
        double at(double z) {
          if (!stairs) return z * c / v;
          final run = of(ground, 'run'), rise = of(ground, 'rise');
          final near = of(ground, 'stepAhead');
          final k = ((z - near) / run + 1e-6).floor();
          return (near + (rise > 0 ? k : k + 1) * run) * rise / run;
        }

        final clip = file.animations[id]!, d = clip.duration;
        final skinned = <Node>[];
        void pose(double t) {
          clip.apply(math.min(t, d - 1e-6));
          skinned.clear();
          file.node.visit(Matrix4.identity(), (n, _) {
            if (n.skin != null) skinned.add(n);
          });
        }

        var where = '', high = '';
        var slid = 0.0, off = 0.0, under = 0.0;
        // (What of each shoe touches from one moment to the next, the
        // stillest of it: a foot may roll, never slide.)
        for (final (side, lands) in const [(1, 0.0), (-1, 0.5)]) {
          var was = <int, Vector3>{}, sum = 0.0;
          for (var i = 1; i < 24; i++) {
            final q = onFloor * i / 24, gone = (lands + q) * d;
            pose((lands + q) % 1 * d);
            updateSkins(file.node);
            final now = <int, Vector3>{};
            for (final (j, n) in skinned.indexed) {
              final p = n.mesh!.positions;
              for (var k = 0; k < p.length; k += 3) {
                if (p[k] * side < 0) continue;
                final at0 = Vector3(
                  p[k],
                  p[k + 1] + c * gone,
                  p[k + 2] + v * gone,
                );
                if ((at0.y - at(at0.z)).abs() < 0.008) {
                  now[j * 1000000 + k] = at0;
                }
              }
            }
            var still = double.infinity;
            for (final e in now.entries) {
              final w = was[e.key];
              if (w != null) still = math.min(still, (e.value - w).length);
            }
            if (still.isFinite) sum += still;
            was = now;
          }
          slid = math.max(slid, sum);
        }
        for (var i = 0; i < 40; i++) {
          final t = d * i / 40;
          pose(t);
          updateSkins(file.node);
          var low = double.infinity, deep = 0.0;
          for (final n in skinned) {
            final p = n.mesh!.positions;
            for (var k = 0; k < p.length; k += 3) {
              // (the shoes: the lowest of the figure)
              if (p[k + 1] + c * t > at(p[k + 2] + v * t) + 0.25) continue;
              final over = p[k + 1] + c * t - at(p[k + 2] + v * t);
              low = math.min(low, over);
              var into = -over;
              if (stairs) {
                // (or out past the step's edge, whichever is nearer)
                final run = of(ground, 'run');
                final z = p[k + 2] + v * t - of(ground, 'stepAhead');
                final along = z - (z / run).floor() * run;
                into = math.min(into, c > 0 ? along : run - along);
              }
              if (into > under && into > deep) {
                where =
                    '${(t / d).toStringAsFixed(2)} ${p[k].toStringAsFixed(2)} ${p[k + 1].toStringAsFixed(3)} ${p[k + 2].toStringAsFixed(3)} (${n.name})';
              }
              deep = math.max(deep, into);
            }
          }
          if (low > off) high = (t / d).toStringAsFixed(2);
          off = math.max(off, low);
          under = math.max(under, deep);
        }
        // ignore: avoid_print
        print(
          '${sex.name} $id: slid ${(slid * 1000).toStringAsFixed(1)} mm, '
          'highest over ${(off * 1000).toStringAsFixed(1)} at $high, '
          'deepest in ${(under * 1000).toStringAsFixed(1)} at $where',
        );
        // (The walk on the flat, measured the same way, is the yardstick.)
        if (id == 'walk') {
          flat = slid;
          continue;
        }
        bad.addAll([
          if (slid > flat + 0.008) '$id slides',
          if (off > 0.018) '$id floats',
          if (under > 0.012) '$id sinks',
        ]);
      }
      expect(bad, isEmpty);
    });
  }
}
