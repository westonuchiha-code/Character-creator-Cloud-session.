/// The rare colours of the ready-made scorpion crab monsters, by the monster's
/// name: the best first, then the alternates.
library;

import '../rare.dart';

/// Blue-and-white china: white glaze, cobalt where the crab was dark.
const _china = {
  'shell': 0xFFF4F2EA,
  'underside': 0xFFE8E6DC,
  'pattern': 0xFF1E3AA8,
  'claws': 0xFFF4F2EA,
  'clawTips': 0xFF16286E,
  'legs': 0xFFECEAE0,
  'legMarks': 0xFF16286E,
  'tail': 0xFFF4F2EA,
  'tip': 0xFF16286E,
  'spines': 0xFF2A3E9A,
  'spiral': 0xFFF4F2EA,
  'glow': 0xFFF0A030,
  'glowHot': 0xFFFFF0C0,
};

/// China printed in rose.
const _rose = {
  'shell': 0xFFF4F2EA,
  'underside': 0xFFE8E6DC,
  'pattern': 0xFFB81858,
  'claws': 0xFFF4F2EA,
  'clawTips': 0xFF8A1040,
  'legs': 0xFFECEAE0,
  'legMarks': 0xFF8A1040,
  'spines': 0xFFB81858,
  'spiral': 0xFFF4F2EA,
};

/// A tin toy's printed colours.
const _tin = {
  'shell': 0xFFD8241C,
  'underside': 0xFFF0E2B0,
  'pattern': 0xFFF8D020,
  'claws': 0xFF1C4AC8,
  'clawTips': 0xFFF8D020,
  'legs': 0xFFF0C81C,
  'legMarks': 0xFF1C4AC8,
  'tail': 0xFFD8241C,
  'tip': 0xFFF8D020,
  'spines': 0xFF1C4AC8,
  'spiral': 0xFF2A9A5A,
  'eyes': 0xFF101010,
};

/// Under flaking gold: black lacquer and red.
const _lacquer = {
  'shell': 0xFF141216,
  'underside': 0xFF5A1414,
  'pattern': 0xFFC02020,
  'claws': 0xFF1A161A,
  'clawTips': 0xFFC02020,
  'legs': 0xFF18141A,
  'legMarks': 0xFFC02020,
  'tail': 0xFF141216,
  'tip': 0xFFC02020,
  'spines': 0xFFC02020,
  'spiral': 0xFF1A161A,
};

/// Red-and-white sweet stripes, the sting sour green.
const _candy = {
  'shell': 0xFFF8F4EC,
  'underside': 0xFFF8D8DC,
  'pattern': 0xFFE01838,
  'claws': 0xFFE01838,
  'clawTips': 0xFF8CF030,
  'legs': 0xFFF8F4EC,
  'legMarks': 0xFFE01838,
  'tail': 0xFFF8F4EC,
  'tip': 0xFF8CF030,
  'eyes': 0xFF8CF030,
  'spines': 0xFFE01838,
};

const scorpionCrabRares = <String, List<RareLook>>{
  // A line: a china ornament, then the same one dropped and mended.
  'Water Crab': [
    RareLook(
      'willow',
      'Willow Pattern',
      colors: _china,
      parts: {'finish': 'china'},
      about: 'Blue-and-white china, its lights gone candle yellow.',
    ),
    RareLook(
      'oilSpill',
      'Oil Spill',
      colors: {'glow': 0xFFFF40A0, 'glowHot': 0xFFFFE0F0, 'eyes': 0xFFFF40A0},
      parts: {'finish': 'oilSlick'},
      about: 'Black, with the colours of oil on water.',
    ),
  ],
  'Giant Armoured Crab': [
    RareLook(
      'mended',
      'Mended China',
      colors: _china,
      parts: {'finish': 'chinaMended'},
      about: 'The china crab grown, broken and put together with gold.',
    ),
    RareLook(
      'blackTide',
      'Black Tide',
      colors: {'glow': 0xFFFF40A0, 'glowHot': 0xFFFFE0F0, 'eyes': 0xFFFF40A0},
      parts: {'finish': 'oilSlick'},
      about: 'Black, with the colours of oil on water.',
    ),
  ],
  // A line: a tin toy left out in the rain, then one rusted through.
  'Fiddler Crab': [
    RareLook(
      'tinToy',
      'Tin Toy',
      colors: _tin,
      parts: {'finish': 'rust'},
      about: 'A printed tin toy, the rust coming through.',
    ),
    RareLook(
      'gilt',
      'Gilt',
      colors: _lacquer,
      parts: {'finish': 'goldLeaf'},
      about: 'Gold leaf flaking off black lacquer.',
    ),
  ],
  'King Crab': [
    RareLook(
      'scrapKing',
      'Scrapyard King',
      colors: _tin,
      parts: {'finish': 'rustDeep'},
      about: 'The tin toy grown and rusted through.',
    ),
    RareLook(
      'giltKing',
      'Tarnished Crown',
      colors: _lacquer,
      parts: {'finish': 'goldLeaf'},
      about: 'Gold leaf flaking off black lacquer.',
    ),
  ],
  'Hermit Crab': [
    RareLook(
      'teaCup',
      'Tea Cup',
      colors: _rose,
      parts: {'finish': 'china'},
      about: 'Rose-printed china; it lives in the cup.',
    ),
    RareLook(
      'kiln',
      'Kiln',
      colors: {'pattern': 0xFF20D8C0, 'eyes': 0xFF20D8C0},
      parts: {'finish': 'molten', 'eyeLook': 'jewel'},
      about: 'Black glass out of the kiln, its seams turquoise.',
    ),
  ],
  'Ghost Crab': [
    RareLook(
      'xray',
      'X-ray',
      colors: {'eyes': 0xFFFF3020, 'legs': 0xFFA8E0FF},
      parts: {'finish': 'xray'},
      about: 'A photograph of its own insides.',
    ),
    RareLook(
      'shade',
      'Shade',
      colors: {
        'shell': 0xFF121016,
        'underside': 0xFF2A2430,
        'pattern': 0xFF9CF030,
        'claws': 0xFF16141A,
        'clawTips': 0xFF9CF030,
        'legs': 0xFF2A2830,
        'legMarks': 0xFF9CF030,
        'eyes': 0xFF9CF030,
        'spines': 0xFF9CF030,
      },
      about: 'The ghost of a ghost: black, its eyes sour green.',
    ),
  ],
  'Geode Crab': [
    RareLook(
      'bismuth',
      'Bismuth',
      colors: {'glow': 0xFF20D8B0, 'glowHot': 0xFFFFF0A0, 'eyes': 0xFFFFD040},
      parts: {'finish': 'oilSlick'},
      about: 'Rainbow metal, its geodes gone sea green.',
    ),
    RareLook(
      'gilded',
      'Gilded',
      colors: {..._lacquer, 'glow': 0xFFD81830, 'glowHot': 0xFFFFD0C0},
      parts: {'finish': 'goldLeaf'},
      about: 'Gold leaf over black, garnets in its geodes.',
    ),
  ],
  // A line: black glass cooling, then black glass white-hot inside.
  'Desert Scorpion': [
    RareLook(
      'ember',
      'Ember',
      colors: {'pattern': 0xFFE03A10, 'eyes': 0xFFFF8020, 'tip': 0xFFFF8020},
      parts: {'finish': 'molten', 'eyeLook': 'glow'},
      about: 'Black glass with red seams still warm.',
    ),
    RareLook(
      'candy',
      'Candy Cane',
      colors: _candy,
      about: 'Sweet-shop stripes and a sour green sting.',
    ),
  ],
  'Emperor Scorpion': [
    RareLook(
      'magma',
      'Magma',
      colors: {'pattern': 0xFFFFB020, 'eyes': 0xFFFFE080, 'tip': 0xFFFFE080},
      parts: {'finish': 'molten', 'eyeLook': 'glow'},
      about: 'Black glass, its seams gone yellow-hot.',
    ),
    RareLook(
      'candy',
      'Candy Cane',
      colors: _candy,
      parts: {'pattern': 'bands', 'legMarks': 'bands'},
      about: 'Sweet-shop stripes and a sour green sting.',
    ),
  ],
  'Stone Scorpion': [
    RareLook(
      'mossy',
      'Moss and Mould',
      colors: {'eyes': 0xFFF0D020},
      parts: {'finish': 'moss'},
      about: 'Left in the damp: cushions of moss, blooms of mould.',
    ),
    RareLook(
      'mended',
      'Mended',
      colors: {'shell': 0xFF2C2A34, 'eyes': 0xFFF2C84A},
      parts: {'finish': 'kintsugi'},
      about: 'Black stones cracked and joined again with gold.',
    ),
  ],
  'Storm Scorpion': [
    RareLook(
      'negative',
      'Negative',
      colors: {
        'shell': 0xFFF2EEE6,
        'underside': 0xFFC8C0D8,
        'pattern': 0xFF0A0810,
        'claws': 0xFFE8E4DC,
        'clawTips': 0xFF2A2436,
        'legs': 0xFFE0DCD4,
        'tail': 0xFFF2EEE6,
        'tip': 0xFF2A2436,
        'eyes': 0xFF0A0810,
        'spines': 0xFF3A3448,
        'glow': 0xFF3A1470,
        'glowHot': 0xFF08040E,
      },
      about: 'White where it was dark, and its lightning black.',
    ),
    RareLook(
      'teslaCoil',
      'Tesla Coil',
      colors: {
        'shell': 0xFFC86A28,
        'underside': 0xFF5A2C14,
        'pattern': 0xFF40D8A8,
        'claws': 0xFFD87A30,
        'clawTips': 0xFF40D8A8,
        'legs': 0xFFB85A20,
        'tail': 0xFFC86A28,
        'tip': 0xFF40D8A8,
        'eyes': 0xFF80FFD8,
        'spines': 0xFF40D8A8,
        'glow': 0xFF30E8B0,
        'glowHot': 0xFFE8FFF4,
      },
      parts: {'finish': 'rust'},
      about: 'Old copper gone green at the edges, its spark mint.',
    ),
  ],
  'Blue Crystal Stinger': [
    RareLook(
      'bloodAmber',
      'Blood Amber',
      colors: {'glow': 0xFFC82410, 'glowHot': 0xFFFFB840, 'eyes': 0xFFC82410},
      parts: {'finish': 'bone'},
      about: 'Bone, with blood-red amber grown through it.',
    ),
    RareLook(
      'uranium',
      'Uranium Glass',
      colors: {'glow': 0xFF8CF020, 'glowHot': 0xFFF4FFC0, 'eyes': 0xFF8CF020},
      parts: {'finish': 'oilSlick'},
      about: 'Oil-black, its crystals a sick bright green.',
    ),
  ],
};
