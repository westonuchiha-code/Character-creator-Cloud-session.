// The low-poly (PS2 look) figures' hands on their heads in the .glb a game
// gets: the whole hand follows the head's round, the finger tips on the
// hair or the hat like the palm (`_onRound`; laid flat at the temple the
// tips stood up past the top of the head).
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The hands on the head, and how far a finger tip's middle may be from the
/// nearest corner of it (metres).
const _moves = {
  'poseHandInHair': (['R'], 0.085),
  'poseHandsBehindHead': (['L', 'R'], 0.056),
  'emoPanic': (['L', 'R'], 0.061),
};

void main() {
  for (final sex in RealisticSex.values) {
    test(
      '${sex.label}: a hand on the head lies along it',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final glb = realisticGlbJob((
          RealisticDesign.dressed(sex: sex).toJson(),
          [..._moves.keys],
          false,
          64,
        ));
        final file = await loadGltfModel(glb, name: sex.name);
        Map<String, Matrix4> places() {
          final w = <String, Matrix4>{};
          file.node.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
          return w;
        }

        final rest = places();
        final inv = Matrix4.inverted(rest['head']!);
        // The head and what is on it, and how long the hand is.
        final head = <Vector3>[];
        var tip = double.infinity;
        file.node.visit(Matrix4.identity(), (n, _) {
          final mesh = n.mesh, skin = n.skin;
          if (mesh == null || skin == null) return;
          final per = skin.jointIndices.length ~/ mesh.vertexCount;
          for (var v = 0; v < mesh.vertexCount; v++) {
            for (var k = 0; k < per; k++) {
              if (skin.weights[v * per + k] < 0.6) continue;
              final j = skin.joints[skin.jointIndices[v * per + k]].name;
              final p = Vector3(
                skin.bindPositions[v * 3],
                skin.bindPositions[v * 3 + 1],
                skin.bindPositions[v * 3 + 2],
              );
              if (j == 'head') head.add(inv.transformed3(p));
              if (j == 'handR') tip = math.min(tip, p.y);
            }
          }
        });
        final long = rest['handR']!.getTranslation().y - tip;
        expect(head.length, greaterThan(50));
        expect(long, inInclusiveRange(0.1, 0.25));
        for (final MapEntry(key: id, value: (sides, most)) in _moves.entries) {
          final clip = file.animations[id]!;
          for (var k = 0; k < 6; k++) {
            clip.apply(clip.duration * k / 6);
            final w = places();
            final back = Matrix4.inverted(w['head']!);
            for (final s in sides) {
              final end = back.transformed3(
                w['hand$s']!.transformed3(Vector3(0, -long * 0.95, 0)),
              );
              final gap = head.map((p) => (p - end).length).reduce(math.min);
              expect(gap, lessThan(most), reason: '${sex.label}, $id, $s');
            }
          }
        }
      },
    );
  }
}
