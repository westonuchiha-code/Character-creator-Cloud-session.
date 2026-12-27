// The low-poly (PS2 look) figures' folded arms in the .glb a game gets:
// the elbows hang at the sides, each hand lies on the other arm, and no
// wrist is bent back to get there (`_foldClose`; laid out as on the other
// bodies the fore arms stood off over the fullest part of the chest and the
// wrists were bent more than a right angle).
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _folded = ['poseArmsFolded', 'emoContempt', 'leanWall'];

void main() {
  final bodies = <String, RealisticDesign>{
    for (final sex in RealisticSex.values)
      sex.label: RealisticDesign.dressed(sex: sex),
    for (final sex in RealisticSex.values)
      '${sex.label}, striped tee': RealisticDesign(
        sex: sex,
        outfit: ROutfit.stripedTee,
      ),
  };
  for (final MapEntry(key: name, value: design) in bodies.entries) {
    test(
      '$name: folded arms lie on each other, the wrists straight',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final glb = realisticGlbJob((design.toJson(), _folded, false, 64));
        final file = await loadGltfModel(glb, name: name);
        for (final id in _folded) {
          final clip = file.animations[id]!;
          for (var k = 0; k < 8; k++) {
            clip.apply(clip.duration * k / 8);
            final w = <String, Matrix4>{};
            file.node.visit(
              Matrix4.identity(),
              (n, m) => w[n.name] = m.clone(),
            );
            Vector3 at(String j) => w[j]!.getTranslation();
            for (final (s, o) in [('L', 'R'), ('R', 'L')]) {
              final shoulder = at('upperArm$s'), elbow = at('lowerArm$s');
              final wrist = at('hand$s');
              final long = (elbow - shoulder).length + (wrist - elbow).length;
              // The hand's own way (it hangs down its joint's -y).
              final along = w['hand$s']!.transform3(Vector3(0, -1, 0)) - wrist;
              final fore = wrist - elbow;
              final bend = math.acos(
                (along.dot(fore) / (along.length * fore.length)).clamp(-1, 1),
              );
              // Its middle, to the line of the other arm.
              final hand = wrist + along.normalized() * (long * 0.17);
              final a = at('upperArm$o'), b = at('lowerArm$o');
              final ab = b - a;
              final t = ((hand - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
              final off = (hand - (a + ab * t)).length / long;
              final why = '$name, $id, $s arm';
              expect(
                (shoulder.y - elbow.y) / long,
                greaterThan(0.36),
                reason: '$why: the elbow hangs down',
              );
              expect(
                bend * 180 / math.pi,
                lessThan(62),
                reason: '$why: the wrist',
              );
              // (The right hand lies over both sleeves: thick ones hold it
              // further off the other arm's middle than bare arms do.
              // Never further than it is today.)
              final far = s == 'L'
                  ? 0.24
                  : switch ((design.sex, design.outfit)) {
                      (RealisticSex.male, ROutfit.stripedTee) => 0.36,
                      (RealisticSex.male, _) => 0.52,
                      (_, ROutfit.stripedTee) => 0.25,
                      _ => 0.24,
                    };
              expect(off, lessThan(far), reason: '$why: on the other arm');
            }
          }
        }
      },
    );
  }
}
