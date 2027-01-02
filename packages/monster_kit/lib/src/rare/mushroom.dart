/// The rare colours of the ready-made mushroom monsters, by the
/// monster's name: the best first, then the alternates.
library;

import '../rare.dart';

const mushroomRares = <String, List<RareLook>>{
  // A mourning cap, black and bone, whose gills and veins fill with blood
  // as it grows; or a blue-and-white china ornament, bruised under its
  // glaze, that grows into one broken and mended with gold.
  'Poison Mushroom': [
    RareLook(
      'mourningCap',
      'Mourning Cap',
      colors: {
        'cap': 0xFF15121A,
        'pattern': 0xFFEDE6D2,
        'under': 0xFFF0A0A8,
        'stem': 0xFFEDE6D2,
        'limbs': 0xFF1E1A22,
        'tips': 0xFFEDE6D2,
        'eyes': 0xFFE83030,
        'drip': 0xFFC81E2D,
        'veil': 0xFF15121A,
        'elementGlow': 0xFFFF2038,
      },
      about: 'Black and bone, in mourning, its gills still pale.',
    ),    RareLook(
      'boneChina',
      'Bone China',
      colors: {
        'cap': 0xFF2444C8,
        'pattern': 0xFFF8F8F4,
        'under': 0xFFF0A0B8,
        'stem': 0xFFF4F0EA,
        'limbs': 0xFFC0CCE8,
        'tips': 0xFF1E2E8A,
        'eyes': 0xFFE83030,
        'drip': 0xFF2444C8,
        'veil': 0xFFF4F0EA,
        'elementGlow': 0xFF50B0FF,
      },
      parts: {'finish': 'porcelain'},
      about: 'A blue-and-white china ornament, bruised under its glaze.',
    ),

  ],
  'Thorny Giant': [
    RareLook(
      'funeralGiant',
      'Funeral Giant',
      colors: {
        'cap': 0xFF121016,
        'pattern': 0xFFEDE6D2,
        'under': 0xFFD01020,
        'stem': 0xFFEDE6D2,
        'limbs': 0xFF1A161C,
        'tips': 0xFFEDE6D2,
        'eyes': 0xFFE83030,
        'drip': 0xFFD01020,
        'veil': 0xFF121016,
        'elementGlow': 0xFFFF2038,
      },
      about: 'Black and bone, its gills gone blood red.',
    ),    RareLook(
      'mendedChina',
      'Mended China',
      colors: {
        'cap': 0xFF2444C8,
        'pattern': 0xFFF8F8F4,
        'under': 0xFFE86A90,
        'stem': 0xFFF4F0EA,
        'limbs': 0xFFC0CCE8,
        'tips': 0xFF1E2E8A,
        'eyes': 0xFFF0C030,
        'drip': 0xFFE8A820,
        'veil': 0xFFF4F0EA,
        'elementGlow': 0xFFFFC830,
      },
      parts: {'finish': 'kintsugi'},
      about: 'The china ornament grown huge, broken, and joined with gold.',
    ),

  ],
};
