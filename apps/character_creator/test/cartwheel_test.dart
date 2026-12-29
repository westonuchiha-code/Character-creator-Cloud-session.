// The cartwheel (moves_wheel.dart, hand_wheel.dart) as a game gets it: each
// palm and foot that is down stays on its spot, on the floor, and the hands
// go down one after the other.
import 'dart:math' as math;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_wheel.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dance_body_common.dart';
import 'npc_bodies.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final MapEntry(key: name, value: make) in danceBodies().entries) {
    bodyTest(name, '$name: what is down in a cartwheel stays put', () {
      final c = DanceBody(make()).c, clip = buildClip(moveById(wheelId)!, c);
      final bad = <String>[];
      final spots = <String, Vector3>{};
      for (final (joint, keys, from, to) in [
        ('handR', wheelHandR, 1.04, 1.34),
        ('handL', wheelHandL, 1.18, 1.52),
        ('footR', wheelFootR, 0.62, 0.92),
        ('footL', wheelFootL, 1.70, 1.80),
        ('footR', wheelFootR, 1.93, 2.2),
      ]) {
        expect(wheelAt(keys, from), closeTo(1, 0.01), reason: joint);
        Vector3? first;
        var slid = 0.0, rose = 0.0;
        for (var t = from; t <= to; t += 1 / 60) {
          restPose(c);
          clip.apply(t);
          final at = <String, Vector3>{};
          for (final n in c.root.children) {
            n.visit(
              Matrix4.identity(),
              (n, w) => at[n.name] = w.getTranslation(),
            );
          }
          final p = at[c.joints[joint]!.name]!;
          first ??= p.clone();
          slid = math.max(
            slid,
            math.sqrt(math.pow(p.x - first.x, 2) + math.pow(p.z - first.z, 2)),
          );
          rose = math.max(rose, (p.y - first.y).abs());
        }
        spots['$joint $from'] = first!;
        if (slid > 0.02 || rose > 0.02) {
          bad.add(
            '$joint from $from s: slides ${(slid * 100).toStringAsFixed(1)} '
            'cm, rises ${(rose * 100).toStringAsFixed(1)} cm',
          );
        }
      }
      // (foot, hand, hand, foot: on along the floor)
      final z = [
        for (final k in ['footR 0.62', 'handR 1.04', 'handL 1.18', 'footL 1.7'])
          spots[k]!.z,
      ];
      for (var i = 1; i < z.length; i++) {
        if (z[i] < z[i - 1] + 0.1) bad.add('no way made: $z');
      }
      expect(bad, isEmpty);
    });
  }
}
