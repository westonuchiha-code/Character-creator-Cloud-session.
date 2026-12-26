import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import 'pet_checks.dart';

void main() {
  petChecks(
    catType,
    const {
      'standard': 0.26,
      'slender': 0.28,
      'cobby': 0.25,
      'large': 0.34,
      'kitten': 0.15,
    },
    catMoves,
    catGait,
  );

  test('a cat has its own moves, and its pounce lands where it says', () {
    final m = buildMonsterModel(catType.start, FacetLook.ps1);
    for (final id in const ['loaf', 'stretch', 'groom', 'meow', 'pounce']) {
      expect(m.clip(id), isNotNull, reason: id);
      expect(dogMove(id), isNull, reason: id);
    }
    final c = m.clip('pounce')!;
    final n = c.times.length - 1;
    expect(c.rootOffset![1], closeTo(c.rootPlace[n * 3 + 2], 1e-3));
    // Hissing, its back is arched well over its shoulders and hips.
    final w = clipWorld(m, m.clip('threat')!, 0);
    double y(String j) => w[j]!.getTranslation().y;
    expect(y('loin'), greaterThan(y('body') + 0.1 * 0.26));
    expect(y('loin'), greaterThan(y('chest')));
  });
}
