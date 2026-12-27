// The low-poly (PS2 look) figures' hands on their cheeks in the .glb a
// game gets: both stay on the face all through the move, as near on the
// one side as on the other (`_taperChest`; with the chest measured as wide
// as the ribs all the way up to the hood, the man's hands were pushed off
// his face).
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final sex in RealisticSex.values) {
    test(
      '${sex.label}: both hands stay on the cheeks',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final glb = realisticGlbJob((
          RealisticDesign.dressed(sex: sex).toJson(),
          ['emoAdoration'],
          false,
          64,
        ));
        final file = await loadGltfModel(glb, name: sex.name);
        Map<String, Matrix4> places() {
          final w = <String, Matrix4>{};
          file.node.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
          return w;
        }

        final inv = Matrix4.inverted(places()['head']!);
        final head = <Vector3>[];
        file.node.visit(Matrix4.identity(), (n, _) {
          final mesh = n.mesh, skin = n.skin;
          if (mesh == null || skin == null) return;
          final per = skin.jointIndices.length ~/ mesh.vertexCount;
          for (var v = 0; v < mesh.vertexCount; v++) {
            for (var k = 0; k < per; k++) {
              if (skin.weights[v * per + k] < 0.6) continue;
              if (skin.joints[skin.jointIndices[v * per + k]].name != 'head') {
                continue;
              }
              head.add(
                inv.transformed3(
                  Vector3(
                    skin.bindPositions[v * 3],
                    skin.bindPositions[v * 3 + 1],
                    skin.bindPositions[v * 3 + 2],
                  ),
                ),
              );
            }
          }
        });
        expect(head.length, greaterThan(50));
        final clip = file.animations['emoAdoration']!;
        for (var k = 0; k < 12; k++) {
          clip.apply(clip.duration * k / 12);
          final w = places();
          final back = Matrix4.inverted(w['head']!);
          final at = <double>[];
          for (final s in ['L', 'R']) {
            // (the middle of the hand)
            final p = back.transformed3(
              w['hand$s']!.transformed3(Vector3(0, -0.08, 0)),
            );
            final gap = head.map((q) => (q - p).length).reduce(math.min);
            final why = '${sex.label}, key $k, $s hand';
            expect(gap, lessThan(0.066), reason: '$why: on the face');
            expect(p.z, greaterThan(0), reason: '$why: at the front of it');
            at.add(p.x.abs());
          }
          expect(
            (at[0] - at[1]).abs(),
            lessThan(0.02),
            reason: '${sex.label}, key $k: as near on both sides',
          );
        }
      },
    );
  }
}
