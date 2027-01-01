// Turning on the way (moves_turning.dart), read back from the exported
// file: carried round at the clip's own speed and turn, a planted foot
// stays where it stands; the loops close; the turns back start and end in
// the walk and the run; and the straight walk and run are laid by the same steps.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_gait.dart';
import 'package:character_creator/src/moves/moves_turning.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _joints = ['hips', 'head', 'handL', 'handR', 'footL', 'footR'];

void main() {
  test('on a straight line it is the walk and the run', () {
    for (final (id, gait) in const [('walk', walkGait), ('run', runGait)]) {
      final own = moveById(id)!;
      final laid = gaitAlong(
        id,
        '',
        gait,
        GaitPath(
          from: 0,
          to: 1,
          seconds: (p) => p * own.duration,
          along: (p) => p * gait.speed,
          heading: (_) => 0,
          onSpot: true,
        ),
      );
      for (final (i, (_, pose)) in own.keys.indexed) {
        for (final MapEntry(key: j, value: v) in pose.entries) {
          final w = laid.keys[i].$2[j]!;
          expect(w.$1, closeTo(v.$1, 0.2), reason: '$id $j');
          expect(w.$2, closeTo(v.$2, 0.2), reason: '$id $j');
          expect(w.$3, closeTo(v.$3, 0.2), reason: '$id $j');
        }
      }
    }
  });

  for (final sex in RealisticSex.values) {
    test('${sex.label}: the exported file turns on its feet', () async {
      final glb = realisticGlbJob((
        RealisticDesign.dressed(sex: sex).toJson(),
        const ['walk', 'run', ...turningIds],
        false,
        64,
      ));
      final length = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + length)),
      ) as Map;
      final extras = {
        for (final a in (json['animations'] as List).cast<Map>())
          a['name'] as String: a['extras'] as Map,
      };
      final file = await loadGltfModel(glb, name: sex.name);
      Map<String, Vector3> at(String id, double t) {
        final clip = file.animations[id]!;
        clip.apply(math.min(t, clip.duration - 1e-6));
        final out = <String, Vector3>{};
        file.node.visit(Matrix4.identity(), (n, w) {
          if (_joints.contains(n.name)) out[n.name] = w.getTranslation();
        });
        return out;
      }

      Vector3 spun(Vector3 p, double degrees) =>
          Matrix4.rotationY(degrees * math.pi / 180).transformed3(p);

      for (final MapEntry(key: id, value: rate) in turningRates.entries) {
        final e = extras[id]!, d = file.animations[id]!.duration;
        final straight = id.startsWith('run') ? 'run' : 'walk';
        expect(e['loop'], isTrue);
        expect(e['rootTurnRate'], rate);
        // The same loop length: a game blends the two in step.
        expect(d, closeTo(file.animations[straight]!.duration, 1e-6));
        final speed = (e['rootSpeed'] as num).toDouble();
        expect(
          speed,
          closeTo((extras[straight]!['rootSpeed'] as num).toDouble(), 0.12),
          reason: id,
        );
        final w = rate * math.pi / 180, round = speed / w;
        Vector3 world(double t, String j) =>
            spun(at(id, t)[j]!, rate * t) +
            Vector3(round * (1 - math.cos(w * t)), 0, round * math.sin(w * t));
        for (final (foot, land) in const [('footL', 0.1), ('footR', 0.6)]) {
          final long = id.startsWith('run') ? 0.1 : 0.2;
          final slid = world(d * (land + long), foot) - world(d * land, foot);
          expect(
            math.sqrt(slid.x * slid.x + slid.z * slid.z),
            lessThan(0.04),
            reason: '$id $foot slides',
          );
        }
        final first = at(id, 0), last = at(id, d);
        for (final j in _joints) {
          expect(
            (first[j]! - last[j]!).length,
            lessThan(0.008),
            reason: '$id $j jumps where the loop closes',
          );
        }
      }

      for (final MapEntry(key: id, value: turn) in turningBack.entries) {
        final e = extras[id]!, d = file.animations[id]!.duration;
        final join = turningJoins[id]!;
        expect(e['loop'], isFalse);
        expect(e['rootTurnDegrees'], turn);
        expect(e['from'], {'clip': join.from.$1, 'at': join.from.$2});
        expect(e['next'], {'clip': join.next.$1, 'at': join.next.$2});
        final by = (e['rootOffset'] as List).cast<num>();
        final start = at(id, 0), end = at(id, d);
        final before = at(join.from.$1, join.from.$2);
        final after = at(join.next.$1, join.next.$2);
        for (final j in _joints) {
          expect(
            (start[j]! - before[j]!).length,
            lessThan(0.03),
            reason: '$id $j: out of the ${join.from.$1}',
          );
          final next =
              spun(after[j]!, turn) +
              Vector3(by[0].toDouble(), 0, by[1].toDouble());
          expect(
            (end[j]! - next).length,
            lessThan(0.03),
            reason: '$id $j: into the ${join.next.$1}',
          );
        }
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
