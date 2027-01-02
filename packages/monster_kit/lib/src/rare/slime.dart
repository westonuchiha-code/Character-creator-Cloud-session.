/// The rare colours of the ready-made slime monsters, by the monster's
/// name: the best first, then the alternates.
library;

import '../rare.dart';

const slimeRares = <String, List<RareLook>>{
  // The flesh cubes: out of a cabinet of cold white precious things. The
  // meat is carved marble that still bleeds; what it grows into is fired
  // and glazed, and mended with gold.
  'Meat Cube': [
    RareLook(
      'marble',
      'Bleeding Marble',
      parts: {'material': 'marble'},
      colors: {
        'jelly': 0xFFC01828,
        'deep': 0xFF5A0A18,
        'fat': 0xFFF8F0E8,
        'vein': 0xFF2436B8,
      },
      about: 'Carved white marble with cobalt veins, in a pool of blood.',
    ),
    RareLook(
      'tinned',
      'Tinned',
      colors: {
        'jelly': 0xFFEE9AA6,
        'deep': 0xFFA8788A,
        'fat': 0xFFF6F2DC,
        'vein': 0xFF3458C8,
      },
      about: 'Pressed pink tinned meat, grey at the edges, blue veins.',
    ),
  ],
  'Mouth Cube': [
    RareLook(
      'porcelain',
      'Gold Tooth',
      parts: {'material': 'porcelain'},
      colors: {
        'jelly': 0xFFE8E4F4,
        'deep': 0xFF2C3FA8,
        'fat': 0xFFFFFFFF,
        'vein': 0xFF2C3FA8,
        'gum': 0xFF9A1428,
        'mouth': 0xFF2A0410,
        'teeth': 0xFFF0B820,
        'gold': 0xFFF0B820,
      },
      about: 'Cracked white porcelain mended with gold, gold teeth in '
          'blood-red gums.',
    ),
    RareLook(
      'tinned',
      'Tinned',
      colors: {
        'jelly': 0xFFEE9AA6,
        'deep': 0xFFA8788A,
        'fat': 0xFFF6F2DC,
        'vein': 0xFF3458C8,
        'gum': 0xFF8A7AB8,
        'mouth': 0xFF2A1E48,
        'teeth': 0xFFD8E0E8,
      },
      about: 'Pressed pink tinned meat with a cold violet mouth.',
    ),
  ],
  'Brain Cube': [
    RareLook(
      'porcelain',
      'Phrenology',
      parts: {'material': 'porcelain'},
      colors: {
        'jelly': 0xFFE8E4F4,
        'deep': 0xFF2C3FA8,
        'fat': 0xFFFFFFFF,
        'vein': 0xFF2C3FA8,
        'eyes': 0xFFF0B820,
        'gold': 0xFFF0B820,
      },
      about: 'A porcelain study head\'s brain, cobalt in its folds, mended '
          'with gold, a gold eye.',
    ),
    RareLook(
      'pickled',
      'Pickled',
      colors: {
        'jelly': 0xFFCCDC8C,
        'deep': 0xFF3E6A3A,
        'fat': 0xFFF0F4B8,
        'vein': 0xFF1E8A78,
        'eyes': 0xFFD8E4D0,
      },
      about: 'Kept too long in a jar: yellow-green, teal vessels, a milky '
          'eye.',
    ),
  ],
  'Toxic Puddle': [
    RareLook(
      'oilslick',
      'Oil Slick',
      parts: {'material': 'oilslick'},
      colors: {
        'jelly': 0xFF3A3448,
        'deep': 0xFF08080E,
        'eyes': 0xFFFFD020,
        'mouth': 0xFF050508,
      },
      about: 'Black oil with every colour swimming on it, yellow eyes.',
    ),
    RareLook(
      'mercury',
      'Quicksilver',
      colors: {
        'jelly': 0xFFE4E8F0,
        'deep': 0xFF5A6478,
        'eyes': 0xFFE01828,
        'mouth': 0xFF1A1E2A,
      },
      about: 'Spilled mercury, red eyes.',
    ),
  ],
  'Ice Cube': [
    RareLook(
      'blackIce',
      'Black Ice',
      parts: {'material': 'frozen'},
      colors: {
        'jelly': 0xFF2E3A5C,
        'deep': 0xFF04060E,
        'eyes': 0xFFF02030,
        'mouth': 0xFF05060A,
        'vein': 0xFFE01424,
        'top': 0xFFF4F8FF,
      },
      about: 'Black ice under its snow, something red frozen in the '
          'middle of it.',
    ),
    RareLook(
      'amber',
      'Amber',
      parts: {'material': 'frozen'},
      colors: {
        'jelly': 0xFFF8A818,
        'deep': 0xFFA04008,
        'eyes': 0xFF2A1004,
        'mouth': 0xFF4A1A04,
        'vein': 0xFF2A1206,
        'top': 0xFFF8E8B8,
      },
      about: 'A block of amber with a dark thing caught in it.',
    ),
  ],
};
