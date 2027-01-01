// The low-poly (PS2 look) figures' legs in the .glb a game gets: kneeling
// back on the heels the seat rests on the calves and is not sunk in them
// (its underside too, not only its back),
// and one shin is not inside the other where a step brings them together
// (`spaceLegs`; without it the kneeling hips are 9 cm from the heels and
// the man's shins 10 to 11 cm apart, bone to bone, in wide jeans).
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _kneeling = ['kneel', 'dogeza', 'seizaBow', 'emoGrief'];
const _stepping = ['emoStrainPucker', 'brooklynB', 'riverBow', 'nodPoint'];

const _hanging = ['idle', 'talk', 'nod', 'eshaku', 'keirei', 'shrug'];

void main() {
  for (final (sex, wears) in [
    for (final sex in RealisticSex.values) ...[
      (sex, ROutfit.of(sex)),
      (sex, ROutfit.stripedTee),
    ],
  ]) {
    test(
      '${sex.label}, ${wears.label}: legs keep off each other and off the seat',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final glb = realisticGlbJob((
          RealisticDesign(sex: sex, outfit: wears).toJson(),
          const [..._kneeling, ..._stepping],
          false,
          64,
        ));
        final file = await loadGltfModel(glb, name: sex.name);
        Map<String, Matrix4> places() {
          final out = <String, Matrix4>{};
          file.node.visit(
            Matrix4.identity(),
            (n, m) => out[n.name] = m.clone(),
          );
          return out;
        }

        Vector3 at(Map<String, Matrix4> w, String j) => w[j]!.getTranslation();
        double least(String id, double Function(Map<String, Matrix4>) of) {
          final clip = file.animations[id]!;
          final n = math.max(8, (clip.duration * 12).ceil());
          var low = double.infinity;
          for (var k = 0; k <= n; k++) {
            clip.apply(math.min(clip.duration * k / n, clip.duration - 1e-6));
            low = math.min(low, of(places()));
          }
          return low;
        }

        for (final id in _kneeling) {
          // From the hip joints down to the ankles, sitting back.
          final gap = least(id, (w) {
            final hip = (at(w, 'upperLegL') + at(w, 'upperLegR')) / 2;
            final heel = (at(w, 'footL') + at(w, 'footR')) / 2;
            return (hip - heel).length;
          });
          expect(
            gap,
            greaterThan(sex == RealisticSex.male ? 0.175 : 0.15),
            reason: '$id: the seat in the calves',
          );
        }
        for (final id in _stepping) {
          final gap = least(id, (w) {
            var low = double.infinity;
            for (final t in const [0.25, 0.5, 0.75, 1.0]) {
              final a = at(w, 'lowerLegL') * (1 - t) + at(w, 'footL') * t;
              for (final u in const [0.25, 0.5, 0.75, 1.0]) {
                final b = at(w, 'lowerLegR') * (1 - u) + at(w, 'footR') * u;
                low = math.min(low, (a - b).length);
              }
            }
            return low;
          });
          expect(
            gap,
            greaterThan(sex == RealisticSex.male ? 0.135 : 0.1),
            reason: '$id: a shin in the other',
          );
        }
      },
    );
  }

  test('a heavy body: the hands hang beside its hips, not in them', () async {
    final glb = realisticGlbJob((
      RealisticDesign.dressed(sex: RealisticSex.female)
          .copyWith(
            tweaks: BodyTweaks.fromJson(const {
              'hips': 0.6,
              'thighs': 0.7,
              'belly': 1.0,
              'waist': 0.9,
              'armWidth': 0.8,
            }),
          )
          .toJson(),
      _hanging,
      false,
      64,
    ));
    final file = await loadGltfModel(glb, name: 'heavy');
    for (final id in _hanging) {
      file.animations[id]!.apply(0);
      final w = <String, Matrix4>{};
      file.node.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
      // (Half the way from hand to hand: in `idle` the weight is on one leg
      // and the hips lie that much nearer one of them. That neither hand's
      // own skin is in the thigh there: `realistic_bends_test.dart`.)
      // (0.24 with the overlap at rest forgiven: the palm in the hip)
      expect(
        (w['handL']!.getTranslation().x - w['handR']!.getTranslation().x) / 2,
        greaterThan(0.252),
        reason: '$id: the hands in the hips',
      );
    }
  });
}
