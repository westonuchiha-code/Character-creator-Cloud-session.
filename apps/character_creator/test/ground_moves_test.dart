// Slopes and stairs (moves_ground.dart), read back from the exported file:
// carried along the ground's line at the clip's own speed, a foot that is
// down stands still on the ground, and nothing of a foot goes into it.
// Standing on a slope both shoes lie on it and stay there. And the file
// says which clips a game mixes for the slope it has: two of them mixed
// at the same part of their round walk the slope between theirs.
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
        ['walk', 'run', ...groundGaits.keys],
        false,
        64,
      ));
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      final file = await loadGltfModel(glb, name: sex.name);
      final bad = <String>[];
      var flat = 0.0, flatRun = 0.0;
      for (final a in (json['animations'] as List).cast<Map>()) {
        final id = a['name'] as String, extras = a['extras'] as Map;
        final runs = id.startsWith('run');
        final onFloor =
            groundGaits[id]?.onFloor ?? (runs ? runGait : walkGait).onFloor;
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
        var slid = 0.0, off = 0.0, under = 0.0, air = 0.0;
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
          // (running, only while a foot is down; between, it is in the air,
          // though never leaping)
          final q = (t / d) % 0.5;
          if (runs && (q > onFloor - 0.01 || q < 0.01)) {
            air = math.max(air, low);
          } else {
            if (low > off) high = (t / d).toStringAsFixed(2);
            off = math.max(off, low);
          }
          under = math.max(under, deep);
        }
        // ignore: avoid_print
        print(
          '${sex.name} $id: slid ${(slid * 1000).toStringAsFixed(1)} mm, '
          'highest over ${(off * 1000).toStringAsFixed(1)} at $high, '
          'deepest in ${(under * 1000).toStringAsFixed(1)} at $where, '
          'in the air ${(air * 1000).toStringAsFixed(1)}',
        );
        // (The walk on the flat, measured the same way, is the yardstick.)
        if (id == 'walk') {
          flat = slid;
          continue;
        }
        if (id == 'run') {
          flatRun = slid;
          continue;
        }
        bad.addAll([
          if (slid > (runs ? flatRun : flat) + 0.008) '$id slides',
          if (off > 0.018) '$id floats',
          if (under > 0.012) '$id sinks',
          if (air > 0.1) '$id leaps',
          if (runs && air < 0.01) '$id never leaves the ground',
        ]);
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: stands with both shoes on a slope', () async {
      final glb = realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        groundStands.keys.toList(),
        false,
        64,
      ));
      final file = await loadGltfModel(glb, name: sex.name);
      final bad = <String>[];
      for (final MapEntry(key: id, value: g) in groundStands.entries) {
        final clip = file.animations[id]!;
        final feet = <String, List<Vector3>>{};
        var off = 0.0, under = 0.0;
        for (var i = 0; i < 24; i++) {
          clip.apply(clip.duration * i / 24);
          updateSkins(file.node);
          final low = {1: double.infinity, -1: double.infinity};
          file.node.visit(Matrix4.identity(), (n, w) {
            if (n.name == 'footL' || n.name == 'footR') {
              (feet[n.name!] ??= []).add(w.getTranslation());
            }
            if (n.skin == null) return;
            final p = n.mesh!.positions;
            final skin = n.skin!;
            final per = skin.jointIndices.length * 3 ~/ p.length;
            // (the shoe: a flared hem hangs from the shin over it)
            bool shoe(int v) {
              for (var q = v * per; q < (v + 1) * per; q++) {
                if (skin.weights[q] > 0.5) {
                  return skin.joints[skin.jointIndices[q]].name!.startsWith(
                    'foot',
                  );
                }
              }
              return false;
            }

            for (var k = 0; k < p.length; k += 3) {
              if (!shoe(k ~/ 3)) continue;
              final over = p[k + 1] - p[k] * g.left - p[k + 2] * g.ahead;
              if (over > 0.25) continue;
              final side = p[k] > 0 ? 1 : -1;
              low[side] = math.min(low[side]!, over);
            }
          });
          for (final v in low.values) {
            off = math.max(off, v);
            under = math.max(under, -v);
          }
        }
        final moved = [
          for (final f in feet.values)
            for (final p in f) (p - f.first).length,
        ].reduce(math.max);
        // ignore: avoid_print
        print(
          '${sex.name} $id: off ${(off * 1000).toStringAsFixed(1)}, '
          'in ${(under * 1000).toStringAsFixed(1)}, '
          'feet move ${(moved * 1000).toStringAsFixed(1)} mm',
        );
        bad.addAll([
          if (off > 0.012) '$id floats',
          if (under > 0.012) '$id sinks',
          if (moved > 0.004) '$id shifts its feet',
        ]);
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: the slopes and the phone are both in clipSet', () {
      final glb = realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        ['walk', 'walkUpSlope', 'phoneTalk'],
        false,
        64,
      ));
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      final set = (json['extras'] as Map)['clipSet'] as Map;
      expect((set['ground'] as Map).keys, contains('slope'));
      expect((set['props'] as Map).keys, contains('phoneHandset'));
    });

    test('${sex.label}: two slopes mixed walk the one between', () async {
      final glb = realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        ['walk', 'run', ...groundGaits.keys],
        false,
        64,
      ));
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      final file = await loadGltfModel(glb, name: sex.name);
      final set = ((json['extras'] as Map)['clipSet'] as Map)['ground'] as Map;
      final extras = {
        for (final a in (json['animations'] as List).cast<Map>())
          a['name'] as String: a['extras'] as Map,
      };
      final joints = <Node>[];
      file.node.visit(Matrix4.identity(), (n, _) => joints.add(n));
      for (final gait in ['walk', 'run']) {
        final list = ((set['slope'] as Map)[gait] as List).cast<Map>();
        expect(list, hasLength(5));
        for (var i = 0; i + 1 < list.length; i++) {
          final a = list[i], b = list[i + 1];
          double of(String k) =>
              ((extras[a['clip']]![k] ?? 0) as num).toDouble() / 2 +
              ((extras[b['clip']]![k] ?? 0) as num).toDouble() / 2;
          final ca = file.animations[a['clip']]!;
          final cb = file.animations[b['clip']]!;
          final v = of('rootSpeed'), d = (ca.duration + cb.duration) / 2;
          final grade = of('rootClimb') / v;
          final want = math.tan(
            ((a['degrees'] as num) + (b['degrees'] as num)) / 2 * math.pi / 180,
          );
          var off = 0.0, under = 0.0;
          for (var k = 0; k < 24; k++) {
            final p = k / 24;
            ca.apply(p * ca.duration);
            final was = [
              for (final n in joints) (n.rotation.clone(), n.position.clone()),
            ];
            cb.apply(p * cb.duration);
            for (final (j, n) in joints.indexed) {
              var q = was[j].$1;
              final w = n.rotation;
              final dot = q.x * w.x + q.y * w.y + q.z * w.z + q.w * w.w;
              if (dot < 0) q = Quaternion(-q.x, -q.y, -q.z, -q.w);
              n
                ..rotation = (Quaternion(
                  q.x + w.x,
                  q.y + w.y,
                  q.z + w.z,
                  q.w + w.w,
                )..normalize())
                ..position = (was[j].$2 + n.position) * 0.5;
            }
            updateSkins(file.node);
            var low = double.infinity;
            file.node.visit(Matrix4.identity(), (n, _) {
              if (n.skin == null) return;
              final pos = n.mesh!.positions;
              for (var k = 0; k < pos.length; k += 3) {
                low = math.min(low, pos[k + 1] - pos[k + 2] * want);
              }
            });
            under = math.max(under, -low);
            if (gait == 'walk') off = math.max(off, low);
          }
          // ignore: avoid_print
          print(
            '${sex.name} ${a['clip']} + ${b['clip']}: grade '
            '${grade.toStringAsFixed(3)} for ${want.toStringAsFixed(3)}, '
            '${d.toStringAsFixed(2)} s, over ${(off * 1000).toStringAsFixed(1)},'
            ' in ${(under * 1000).toStringAsFixed(1)} mm',
          );
          expect(off, lessThan(0.035));
          expect(under, lessThan(0.035));
          expect((grade - want).abs(), lessThan(0.03));
        }
      }
    });
  }
}
