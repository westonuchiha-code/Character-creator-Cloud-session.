/// The rare colours of the ready-made fairy monsters, by the monster's
/// name: the best first, then the alternates.
library;

import '../rare.dart';

const fairyRares = <String, List<RareLook>>{
  'Butterfly Fairy': [
    RareLook(
      'stainedGlass',
      'Stained Glass',
      parts: {'finish': 'glass'},
      colors: {
        'skin': 0xFFCFC8DA,
        'hair': 0xFF18141E,
        'eyes': 0xFF40D0F0,
        'wing': 0xFFC81030,
        'wingGlow': 0xFFF8B020,
        'wingEdge': 0xFF121016,
        'cloth': 0xFF108A50,
        'trim': 0xFF2444C8,
        'horn': 0xFF121016,
      },
      about: 'Wings of leaded church glass lit from behind, on a grey '
          'stone saint.',
    ),
    RareLook(
      'deathsHead',
      'Death\'s-head',
      colors: {
        'skin': 0xFFE8DFC8,
        'hair': 0xFF1A1618,
        'eyes': 0xFFE0A020,
        'wing': 0xFF2A2426,
        'wingGlow': 0xFFD8A838,
        'wingEdge': 0xFFE8DFC8,
        'cloth': 0xFF3A3436,
        'trim': 0xFFC89830,
        'horn': 0xFFE8DFC8,
      },
      about: 'A death\'s-head moth: soot wings veined in bone, ochre by '
          'the body.',
    ),
  ],
  'Root Fairy': [
    RareLook(
      'birch',
      'Bleeding Birch',
      parts: {'finish': 'birch'},
      colors: {
        'skin': 0xFFF0ECE0,
        'hair': 0xFF241E22,
        'eyes': 0xFFFF2030,
        'wing': 0xFFE8E4DC,
        'wingGlow': 0xFFF05A6A,
        'wingEdge': 0xFF4A0A14,
        'cloth': 0xFF26222A,
        'trim': 0xFFD01424,
        'horn': 0xFF1E1A1C,
      },
      about: 'White birch bark with black marks, red sap running and red '
          'moss.',
    ),
    RareLook(
      'verdigris',
      'Verdigris',
      colors: {
        'skin': 0xFF3E9A88,
        'hair': 0xFFB86A30,
        'eyes': 0xFFFFE060,
        'wing': 0xFF9AD8C8,
        'wingGlow': 0xFFF0C890,
        'wingEdge': 0xFF7A3A18,
        'cloth': 0xFFA85A28,
        'trim': 0xFFE89048,
        'horn': 0xFF6A3A1C,
      },
      about: 'Old copper gone green, bright where it still shows through.',
    ),
  ],
  'Rotten Fairy': [
    RareLook(
      'sugar',
      'Spun Sugar',
      colors: {
        'skin': 0xFFF8C4DA,
        'hair': 0xFF8AE8DC,
        'eyes': 0xFFFFF0A0,
        'wing': 0xFFB0F0D4,
        'wingGlow': 0xFFFFF0B0,
        'wingEdge': 0xFFF0589C,
        'cloth': 0xFFB494F0,
        'trim': 0xFFFFF4F8,
        'horn': 0xFFF0589C,
      },
      about: 'Sweet-shop pink, mint and lilac, and still rotting under '
          'it.',
    ),
    RareLook(
      'brokenDoll',
      'Broken Doll',
      parts: {'finish': 'porcelain'},
      colors: {
        'skin': 0xFFF4EEE8,
        'hair': 0xFF1A1418,
        'eyes': 0xFF70B8E8,
        'wing': 0xFFE8E0D8,
        'wingGlow': 0xFFF0B0BC,
        'wingEdge': 0xFF2A4AA0,
        'cloth': 0xFF2A4AA0,
        'trim': 0xFFE8D8B0,
        'horn': 0xFFD8A830,
      },
      about: 'A china doll, crazed and chipped, in willow-pattern blue.',
    ),
  ],
  'Coal Fairy': [
    RareLook(
      'ash',
      'White Ash',
      colors: {
        'skin': 0xFFE0DCD4,
        'eyes': 0xFFFF3010,
        'wing': 0xFFC4BEB6,
        'wingGlow': 0xFFFF7020,
        'wingEdge': 0xFF8A8480,
        'cloth': 0xFFA8A29A,
        'trim': 0xFFFF5A10,
        'horn': 0xFFF4F0E8,
      },
      about: 'Burnt right out to white ash, the last embers in her '
          'cracks.',
    ),
    RareLook(
      'gasFlame',
      'Gas Flame',
      colors: {
        'skin': 0xFF16161C,
        'eyes': 0xFF60E0FF,
        'wing': 0xFF1A2438,
        'wingGlow': 0xFF30A0FF,
        'wingEdge': 0xFF0A0C14,
        'cloth': 0xFF101218,
        'trim': 0xFF30B8FF,
        'horn': 0xFF0C0C10,
      },
      about: 'Black coal burning the blue of a gas ring.',
    ),
  ],
  'Lantern Fairy': [
    RareLook(
      'blackLight',
      'Black Light',
      colors: {
        'skin': 0xFF2C1A50,
        'hair': 0xFFD0FF40,
        'eyes': 0xFFFF40E0,
        'wing': 0xFF3A18A0,
        'wingGlow': 0xFFC040FF,
        'wingEdge': 0xFF50FFB0,
        'cloth': 0xFFE8FFF8,
        'trim': 0xFF40FFA0,
        'horn': 0xFFFF40C0,
      },
      about: 'Under an ultraviolet lamp: violet dark, her veins, hair and '
          'silk lit acid green.',
    ),
    RareLook(
      'coldLamp',
      'Cold Lamp',
      colors: {
        'skin': 0xFFB8C8D8,
        'hair': 0xFF0E1A3A,
        'eyes': 0xFFE8F8FF,
        'wing': 0xFF18305A,
        'wingGlow': 0xFF70E0FF,
        'wingEdge': 0xFF0A1428,
        'cloth': 0xFF3A5A8A,
        'trim': 0xFFE0F0FF,
        'horn': 0xFF8AB8E8,
      },
      about: 'Her light gone cold: drowned blue, lit ice-white.',
    ),
  ],
};
