// What a slime made out of stones carries (on its top, its skin, its foot, its
// tendrils, its eyes on stalks, crystals, geodes and cubes) goes through
// nothing in any move, on every shape: as made, smallest and biggest.
import 'package:flutter_test/flutter_test.dart';

import 'stone_slime_checks.dart';

/// (KIT=horned: one of them.)
const _only = String.fromEnvironment('KIT');

const kits = {
  'horned': {
    'top': 'horns',
    'tendrils': 'tentacles',
    'base': 'droplets',
    'elementParts': 'rockGeodes',
  },
  'stalked': {
    'top': 'cherry',
    'eyes': 'stalks',
    'base': 'pool',
    'elementParts': 'rockCrystals',
  },
  'spiked': {
    'top': 'spikes',
    'surface': 'spiny',
    'tendrils': 'nubs',
    'base': 'wetPool',
    'eyes': 'cyclops',
  },
  'leafy': {
    'top': 'leafcrown',
    'tendrils': 'arms',
    'mouth': 'none',
    'elementParts': 'rockGold',
  },
  'many-armed': {
    'top': 'feelers',
    'tendrils': 'many',
    'elementParts': 'electricLights',
    'eyes': 'round',
    'mouth': 'gape',
  },
  'snowed': {'top': 'snowcap', 'tendrils': 'nubs', 'eyes': 'beady'},
};

void partTests(Iterable<String> which) {
  for (final shape in which) {
    if (onlyShape.isNotEmpty && onlyShape != shape) continue;
    for (final e in kits.entries) {
      if (_only.isNotEmpty && e.key != _only) continue;
      for (final end in const [null, 0.0, 1.0]) {
        final name = '$shape, ${end ?? 'as made'}, ${e.key}';
        test('nothing it carries goes through another: $name', () {
          expect(stonesIn(stoneSlime(shape, end, e.value), name), isEmpty);
        }, timeout: const Timeout(Duration(minutes: 3)));
      }
    }
  }
}
