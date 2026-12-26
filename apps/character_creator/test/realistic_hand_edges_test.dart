// The non-anime figures' hands are kept out of the body by their edges
// and finger tips, not only by the middle of the palm.
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/spacing.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.name}: no edge of a hand is deep in the body', () {
      final rig = realisticRig(
        RealisticBody.build(RealisticDesign.dressed(sex: sex)),
      );
      final bad = <String>[];
      for (final id in ['riverTwist', 'chainClub', 'riverTurn', 'rooftop']) {
        final clip = buildClip(moveById(id)!, rig);
        var worst = (0.0, '');
        for (var t = 0.0; t < clip.duration; t += 1 / 30) {
          restPose(rig);
          clip.apply(t);
          final (deep, where) = armOverlap(rig.root);
          if (deep > worst.$1)
            worst = (deep, '$id ${t.toStringAsFixed(2)} s $where');
        }
        // ignore: avoid_print
        print('EDGE ${(worst.$1 * 100).toStringAsFixed(1)} cm ${worst.$2}');
        if (worst.$1 > 0.02) bad.add(worst.$2);
      }
      expect(bad, isEmpty);
    });
  }
}
