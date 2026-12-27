/// The families after potions: keys, coins and gems (books: books.dart). Their slots,
/// colours, sliders and ready-made items (the rules are [ItemKit]'s).
library;

import 'design.dart';
import 'registry.dart';

const _none = ItemOption('none', 'None');

// ------------------------------------------------------------ keys

/// House-key and plastic heads (a flat blade and cut teeth by default).
const modernBows = {'plastic', 'house', 'househex', 'housenotch'};

final List<ItemSlot> keySlots = [
  const ItemSlot(
    'bow',
    'Bow',
    [
      ItemOption('ring', 'Round ring'),
      ItemOption('oval', 'Oval ring'),
      ItemOption('heart', 'Heart'),
      ItemOption('clover', 'Clover'),
      ItemOption('crown', 'Crown'),
      ItemOption('fleur', 'Fleur scroll'),
      ItemOption('wings', 'Wings'),
      ItemOption('flower', 'Flower'),
      ItemOption('wheel', 'Wheel'),
      ItemOption('hexagon', 'Hexagon'),
      ItemOption('coin', 'Stamped coin disc'),
      ItemOption('twist', 'Twisted loops', note: 'Two wires woven round'),
      ItemOption('plastic', 'Rubber-capped head'),
      ItemOption('house', 'House key, round'),
      ItemOption('househex', 'House key, hex'),
      ItemOption('housenotch', 'House key, notched'),
    ],
    area: 'bow',
    family: 'key',
  ),
  const ItemSlot(
    'bowCover',
    'Bow finish',
    [
      ItemOption('metal', 'Same metal'),
      ItemOption('plastic', 'Coloured plastic'),
      ItemOption('clear', 'Translucent plastic'),
      ItemOption('glow', 'Glow in the dark'),
    ],
    area: 'bow',
    family: 'key',
  ),
  const ItemSlot(
    'collar',
    'Collar',
    [
      ItemOption('none', 'Plain'),
      ItemOption('rings', 'Rings'),
      ItemOption('beads', 'Beads'),
      ItemOption('twist', 'Twist'),
      ItemOption('neck', 'Flared neck'),
    ],
    area: 'stem',
    family: 'key',
  ),
  const ItemSlot(
    'shaft',
    'Shaft',
    [
      ItemOption('round', 'Round barrel'),
      ItemOption('pipe', 'Hollow pipe'),
      ItemOption('blade', 'Flat blade'),
      ItemOption('twisted', 'Twisted'),
    ],
    area: 'stem',
    family: 'key',
  ),
  ItemSlot(
    'bit',
    'Bit',
    const [
      ItemOption('flagL', 'L flag'),
      ItemOption('notched', 'Notched flag'),
      ItemOption('stepped', 'Stepped flag'),
      ItemOption('heart', 'Heart cut-out'),
      ItemOption('teeth', 'Modern cut teeth'),
      ItemOption('comb', 'Big comb'),
      ItemOption('tubular', 'Tubular', note: 'A hollow tube end'),
    ],
    area: 'bit',
    family: 'key',
    allowed: (d) => d.part('shaft') == 'blade'
        ? const ['flagL', 'notched', 'stepped', 'heart', 'teeth', 'comb']
        : const [
            'flagL',
            'notched',
            'stepped',
            'heart',
            'teeth',
            'comb',
            'tubular',
          ],
  ),
  const ItemSlot(
    'keyFinish',
    'Metal',
    [
      ItemOption('brass', 'Brass'),
      ItemOption('bronze', 'Bronze'),
      ItemOption('rusty', 'Rusty iron'),
      ItemOption('chrome', 'Chrome'),
      ItemOption('worn', 'Worn, green patina'),
    ],
    area: 'finish',
    family: 'key',
  ),
  const ItemSlot(
    'keyExtra',
    'Extra',
    [
      _none,
      ItemOption('ring', 'Key ring, three keys'),
      ItemOption('tag', 'Ring and tag'),
      ItemOption('charm', 'Ring and star charm'),
      ItemOption('fob', 'Ring and plastic fob'),
      ItemOption('card', 'Ring and keycard'),
    ],
    area: 'extra',
    family: 'key',
  ),
];

final List<ItemChannel> keyChannels = [
  ItemChannel(
    'keyCap',
    'Cap colour',
    0xFFFF3EA5,
    area: 'bow',
    family: 'key',
    when: (d) => d.part('bowCover') != 'metal',
  ),
  ItemChannel(
    'keyCharm',
    'Tag / charm',
    0xFF19D3F0,
    area: 'extra',
    family: 'key',
    when: (d) =>
        const {'tag', 'charm', 'fob', 'card'}.contains(d.part('keyExtra')),
  ),
];

final List<ItemSlider> keySliders = [
  const ItemSlider('keySize', 'Overall size', area: 'stem', family: 'key'),
  const ItemSlider('shaftLen', 'Shaft length', area: 'stem', family: 'key'),
  const ItemSlider('keyCut', 'Cut pattern', area: 'bit', family: 'key'),
];

// ------------------------------------------------------------ coins

/// Our own stamped icons and pixel pictures (paint.dart draws them).
const coinIcons = <ItemOption>[
  ItemOption('star', 'Star'),
  ItemOption('heart', 'Heart'),
  ItemOption('crown', 'Crown'),
  ItemOption('moon', 'Moon'),
  ItemOption('bolt', 'Lightning'),
  ItemOption('skull', 'Skull'),
  ItemOption('cat', 'Cat face'),
  ItemOption('ghost', 'Ghost'),
  ItemOption('flame', 'Flame'),
  ItemOption('gem', 'Gem'),
  ItemOption('key', 'Key'),
  ItemOption('sun', 'Sun'),
];

final List<ItemSlot> coinSlots = [
  const ItemSlot(
    'coinShape',
    'Shape',
    [
      ItemOption('round', 'Round'),
      ItemOption('scallop', 'Scalloped'),
      ItemOption('square', 'Square'),
      ItemOption('holed', 'Holed'),
      ItemOption('hex', 'Hexagonal'),
      ItemOption('pog', 'POG milk cap', note: 'Thin printed card'),
      ItemOption('slammer', 'Slammer', note: 'Thick and heavy'),
    ],
    area: 'coin',
    family: 'coin',
  ),
  ItemSlot(
    'rim',
    'Rim',
    const [
      ItemOption('plain', 'Plain'),
      ItemOption('milled', 'Milled edge'),
      ItemOption('beaded', 'Beaded'),
      ItemOption('stepped', 'Stepped'),
    ],
    area: 'coin',
    family: 'coin',
    allowed: (d) => d.part('coinShape') == 'pog'
        ? const ['plain', 'beaded']
        : const ['plain', 'milled', 'beaded', 'stepped'],
  ),
  ItemSlot(
    'coinFinish',
    'Material',
    const [
      ItemOption('gold', 'Gold'),
      ItemOption('silver', 'Silver'),
      ItemOption('copper', 'Copper'),
      ItemOption('brass', 'Brass'),
      ItemOption('bimetal', 'Two metals'),
      ItemOption('iron', 'Dark iron'),
      ItemOption('plastic', 'Plastic'),
      ItemOption('card', 'Milk-cap card'),
    ],
    area: 'material',
    family: 'coin',
    allowed: (d) => d.part('coinShape') == 'pog'
        ? const ['card', 'plastic']
        : const [
            'gold',
            'silver',
            'copper',
            'brass',
            'bimetal',
            'iron',
            'plastic',
          ],
  ),
  const ItemSlot(
    'faceStyle',
    'Art',
    [
      ItemOption('stamped', 'Stamped relief'),
      ItemOption('printed', 'Printed'),
      ItemOption('holo', 'Holographic foil'),
    ],
    area: 'faces',
    family: 'coin',
  ),
  const ItemSlot(
    'faceFront',
    'Front',
    [
      ...coinIcons,
      ItemOption('value', 'Value number'),
      ItemOption('plain', 'Plain'),
    ],
    area: 'faces',
    family: 'coin',
  ),
  const ItemSlot(
    'faceBack',
    'Back',
    [
      ItemOption('value', 'Value number'),
      ...coinIcons,
      ItemOption('plain', 'Plain'),
    ],
    area: 'faces',
    family: 'coin',
  ),
  const ItemSlot(
    'faceBg',
    'Background',
    [
      ItemOption('plain', 'Plain'),
      ItemOption('burst', 'Sunburst'),
      ItemOption('spiral', 'Spiral'),
      ItemOption('checker', 'Checkers'),
      ItemOption('rings', 'Rings'),
      ItemOption('stars', 'Starfield'),
    ],
    area: 'faces',
    family: 'coin',
  ),
  const ItemSlot(
    'coinValue',
    'Value',
    [
      ItemOption('1', '1'),
      ItemOption('5', '5'),
      ItemOption('10', '10'),
      ItemOption('25', '25'),
      ItemOption('50', '50'),
      ItemOption('100', '100'),
    ],
    area: 'faces',
    family: 'coin',
  ),
  const ItemSlot(
    'coinExtra',
    'Extra',
    [
      _none,
      ItemOption('stack', 'Stack of coins'),
      ItemOption('token', 'Arcade token'),
      ItemOption('ticket', 'Prize tickets'),
    ],
    area: 'extra',
    family: 'coin',
  ),
];

final List<ItemChannel> coinChannels = [
  ItemChannel(
    'coinColor',
    'Plastic / card',
    0xFFF4EFE2,
    area: 'material',
    family: 'coin',
    when: (d) => const {'plastic', 'card'}.contains(d.part('coinFinish')),
  ),
  const ItemChannel(
    'coinInk',
    'Print colour',
    0xFFFF3EA5,
    area: 'faces',
    family: 'coin',
  ),
  const ItemChannel(
    'coinInk2',
    'Print colour 2',
    0xFF2E3A6E,
    area: 'faces',
    family: 'coin',
  ),
];

final List<ItemSlider> coinSliders = [
  const ItemSlider('coinSize', 'Size', area: 'coin', family: 'coin'),
  const ItemSlider('coinThick', 'Thickness', area: 'coin', family: 'coin'),
  ItemSlider(
    'stackCount',
    'Coins in the stack',
    area: 'extra',
    family: 'coin',
    min: 2,
    max: 12,
    rest: 6,
    whole: true,
    when: (d) => d.part('coinExtra') == 'stack',
  ),
];

// ------------------------------------------------------------ gems

/// Gem colours: stones, then the world's brights.
const gemSwatches = <int>[
  0xFFE8304E,
  0xFF8B0F1E,
  0xFF3460F4,
  0xFF59B8FF,
  0xFF2CB868,
  0xFF5FE07A,
  0xFFA060F0,
  0xFFC7B3F0,
  0xFFF4A420,
  0xFFFFE36E,
  0xFFF0FAFF,
  0xFF26262B,
  0xFFFF3EA5,
  0xFFA8E61D,
  0xFF19D3F0,
  0xFFFF8A1F,
  0xFF2AA39A,
  0xFFF58BB4,
];

final List<ItemSlot> gemSlots = [
  const ItemSlot(
    'cut',
    'Cut',
    [
      ItemOption('round', 'Round brilliant'),
      ItemOption('emerald', 'Emerald (step cut)'),
      ItemOption('princess', 'Princess'),
      ItemOption('pear', 'Pear'),
      ItemOption('marquise', 'Marquise'),
      ItemOption('oval', 'Oval'),
      ItemOption('heart', 'Heart'),
      ItemOption('trillion', 'Trillion'),
      ItemOption('cabochon', 'Cabochon', note: 'Smooth dome'),
      ItemOption('cluster', 'Raw crystal cluster'),
    ],
    area: 'cut',
    family: 'gem',
  ),
  const ItemSlot(
    'gemClarity',
    'Clarity',
    [
      ItemOption('clear', 'Clear'),
      ItemOption('translucent', 'Bright see-through'),
      ItemOption('cloudy', 'Cloudy'),
      ItemOption('opaque', 'Opaque'),
    ],
    area: 'colour',
    family: 'gem',
  ),
  const ItemSlot(
    'gemGlow',
    'Glow',
    [ItemOption('off', 'Off'), ItemOption('on', 'Inner glow')],
    area: 'colour',
    family: 'gem',
  ),
  ItemSlot(
    'setting',
    'Setting',
    const [
      _none,
      ItemOption('prong', 'Prongs'),
      ItemOption('bezel', 'Bezel cup'),
    ],
    area: 'setting',
    family: 'gem',
    allowed: (d) => d.part('cut') == 'cluster'
        ? const ['none']
        : const ['none', 'prong', 'bezel'],
  ),
  ItemSlot(
    'setFinish',
    'Setting metal',
    const [
      ItemOption('gold', 'Gold'),
      ItemOption('silver', 'Silver'),
      ItemOption('rose', 'Rose gold'),
      ItemOption('bronze', 'Bronze'),
      ItemOption('black', 'Black metal'),
    ],
    area: 'setting',
    family: 'gem',
    when: (d) => d.part('setting') != 'none',
  ),
];

final List<ItemChannel> gemChannels = [
  const ItemChannel(
    'gem',
    'Gem colour',
    0xFFE8304E,
    area: 'colour',
    family: 'gem',
    swatches: gemSwatches,
  ),
];

final List<ItemSlider> gemSliders = [
  const ItemSlider('gemSize', 'Size', area: 'cut', family: 'gem'),
];

// ------------------------------------------------------------ defaults

/// A slot's choice when a design has none (or one it may not take).
String? familyDefault(String slot, GameItemDesign d) {
  final bow = d.part('bow', 'ring');
  final modern = modernBows.contains(bow);
  final pog = d.part('coinShape', 'round') == 'pog';
  return switch (slot) {
    'bowCover' => bow == 'plastic' ? 'plastic' : 'metal',
    'shaft' => modern ? 'blade' : 'round',
    'bit' => modern ? 'teeth' : 'flagL',
    'collar' => modern ? 'none' : 'rings',
    'keyFinish' => modern ? 'chrome' : 'brass',
    'coinFinish' => pog ? 'card' : 'gold',
    'faceStyle' => pog ? 'printed' : 'stamped',
    'faceBg' => pog ? 'burst' : 'plain',
    _ =>
      bookDefault(slot, d) ??
          spikeDefault(slot, d) ??
          orbDefault(slot, d) ??
          mushDefault(slot, d) ??
          chestDefault(slot, d),
  };
}

/// Parts that follow the main one: changing a key's bow, a coin's
/// shape or a gem's cut drops these so they fit the new one.
const followMain = <String, List<String>>{
  'key': ['bowCover', 'shaft', 'bit', 'collar', 'keyFinish'],
  'coin': ['coinFinish', 'faceStyle', 'faceBg', 'rim'],
  'gem': ['setting'],
  'book': bookFollowMain,
  'box': boxFollowMain,
  'spikeball': spikeFollowMain,
  'orb': orbFollowMain,
  'mushroom': mushFollowMain,
  'desk': deskFollowMain,
  'chest': chestFollowMain,
  'potion': ['cap', 'material'],
};

// ------------------------------------------------------------ presets

GameItemDesign _d(
  String family,
  String name,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: family,
  parts: parts,
  colors: colors,
  sliders: sliders,
);

final List<GameItemDesign> keyPresets = [
  _d(
    'key',
    'Castle Key',
    {
      'bow': 'crown', 'collar': 'rings', 'shaft': 'round', 'bit': 'comb', //
      'keyFinish': 'brass',
    },
    sliders: {'keyCut': 0.3},
  ),
  _d(
    'key',
    'Heart Key',
    {
      'bow': 'heart', 'collar': 'beads', 'shaft': 'round', 'bit': 'heart', //
      'keyFinish': 'chrome', 'bowCover': 'plastic', 'keyExtra': 'charm',
    },
    colors: {'keyCap': 0xFFFF3EA5, 'keyCharm': 0xFFF2E26B},
  ),
  _d(
    'key',
    'Dungeon Key',
    {
      'bow': 'ring', 'collar': 'none', 'shaft': 'pipe', 'bit': 'flagL', //
      'keyFinish': 'rusty',
    },
    sliders: {'shaftLen': 0.4, 'keySize': 0.2},
  ),
  _d(
    'key',
    'House Key',
    {
      'bow': 'house', 'shaft': 'blade', 'bit': 'teeth', 'keyFinish': 'brass', //
      'keyExtra': 'ring',
    },
    sliders: {'keyCut': -0.4},
  ),
  _d(
    'key',
    'Locker Key',
    {
      'bow': 'plastic',
      'shaft': 'blade',
      'bit': 'teeth',
      'keyFinish': 'chrome', //
      'bowCover': 'plastic', 'keyExtra': 'fob',
    },
    colors: {'keyCap': 0xFF2AA39A, 'keyCharm': 0xFFFF8A1F},
    sliders: {'keyCut': 0.7},
  ),
  _d(
    'key',
    'Glow Fairy Key',
    {
      'bow': 'wings',
      'collar': 'twist',
      'shaft': 'twisted',
      'bit': 'stepped', //
      'keyFinish': 'worn', 'bowCover': 'glow',
    },
    colors: {'keyCap': 0xFFA9E6C9},
  ),
  _d(
    'key',
    'Clover Key',
    {
      'bow': 'clover', 'collar': 'neck', 'shaft': 'round', 'bit': 'notched', //
      'keyFinish': 'chrome', 'bowCover': 'clear', 'keyExtra': 'tag',
    },
    colors: {'keyCap': 0xFF19D3F0, 'keyCharm': 0xFFF4EFE2},
  ),
  _d('key', 'Clockwork Key', {
    'bow': 'wheel', 'collar': 'rings', 'shaft': 'round', 'bit': 'tubular', //
    'keyFinish': 'bronze',
  }),
  _d(
    'key',
    'Serpent Key',
    {
      'bow': 'twist', 'collar': 'beads', 'shaft': 'twisted', 'bit': 'comb', //
      'keyFinish': 'worn',
    },
    sliders: {'shaftLen': 0.3},
  ),
  _d(
    'key',
    'Arcade Keycard',
    {
      'bow': 'househex',
      'shaft': 'blade',
      'bit': 'teeth',
      'keyFinish': 'chrome', //
      'bowCover': 'plastic', 'keyExtra': 'card',
    },
    colors: {'keyCap': 0xFF8A4BFF, 'keyCharm': 0xFF2E3A6E},
  ),
];

final List<GameItemDesign> coinPresets = [
  _d('coin', 'Gold Coin', {
    'coinShape': 'round', 'rim': 'milled', 'coinFinish': 'gold', //
    'faceStyle': 'stamped',
    'faceFront': 'star',
    'faceBack': 'value',
    'coinValue': '1',
  }),
  _d('coin', 'Silver Moon', {
    'coinShape': 'round', 'rim': 'beaded', 'coinFinish': 'silver', //
    'faceStyle': 'stamped',
    'faceFront': 'moon',
    'faceBack': 'value',
    'coinValue': '5',
  }),
  _d(
    'coin',
    'Copper Bit',
    {
      'coinShape': 'holed', 'rim': 'plain', 'coinFinish': 'copper', //
      'faceStyle': 'stamped',
      'faceFront': 'sun',
      'faceBack': 'value',
      'coinValue': '10',
    },
    sliders: {'coinSize': -0.3},
  ),
  _d('coin', 'Crown Scallop', {
    'coinShape': 'scallop', 'rim': 'stepped', 'coinFinish': 'brass', //
    'faceStyle': 'stamped',
    'faceFront': 'crown',
    'faceBack': 'value',
    'coinValue': '25',
  }),
  _d('coin', 'Hex Gem Coin', {
    'coinShape': 'hex', 'rim': 'plain', 'coinFinish': 'bimetal', //
    'faceStyle': 'stamped',
    'faceFront': 'gem',
    'faceBack': 'value',
    'coinValue': '50',
  }),
  _d(
    'coin',
    'Skull POG',
    {
      'coinShape': 'pog',
      'rim': 'beaded',
      'coinFinish': 'card',
      'faceStyle': 'printed', //
      'faceFront': 'skull', 'faceBack': 'star', 'faceBg': 'burst',
    },
    colors: {
      'coinColor': 0xFFF2E26B,
      'coinInk': 0xFFFF3EA5,
      'coinInk2': 0xFF26262B,
    },
  ),
  _d(
    'coin',
    'Holo Ghost POG',
    {
      'coinShape': 'pog',
      'rim': 'plain',
      'coinFinish': 'card',
      'faceStyle': 'holo', //
      'faceFront': 'ghost', 'faceBack': 'moon', 'faceBg': 'spiral',
    },
    colors: {
      'coinColor': 0xFFC7B3F0,
      'coinInk': 0xFF19D3F0,
      'coinInk2': 0xFF8A4BFF,
    },
  ),
  _d(
    'coin',
    'Chrome Slammer',
    {
      'coinShape': 'slammer', 'rim': 'stepped', 'coinFinish': 'silver', //
      'faceStyle': 'holo',
      'faceFront': 'bolt',
      'faceBack': 'flame',
      'faceBg': 'checker',
    },
    colors: {'coinInk': 0xFFA8E61D, 'coinInk2': 0xFF26262B},
  ),
  _d(
    'coin',
    'Gold Stack',
    {
      'coinShape': 'round', 'rim': 'milled', 'coinFinish': 'gold', //
      'faceStyle': 'stamped',
      'faceFront': 'crown',
      'faceBack': 'value',
      'coinValue': '100',
      'coinExtra': 'stack',
    },
    sliders: {'stackCount': 8},
  ),
  _d(
    'coin',
    'Prize Token',
    {
      'coinShape': 'round', 'rim': 'milled', 'coinFinish': 'plastic', //
      'faceStyle': 'printed',
      'faceFront': 'cat',
      'faceBack': 'heart',
      'faceBg': 'stars',
      'coinExtra': 'ticket',
    },
    colors: {
      'coinColor': 0xFF2AA39A,
      'coinInk': 0xFFF58BB4,
      'coinInk2': 0xFFF4EFE2,
    },
  ),
];

final List<GameItemDesign> gemPresets = [
  _d(
    'gem',
    'Ruby',
    {'cut': 'round', 'gemClarity': 'translucent'},
    colors: {'gem': 0xFFE8304E},
  ),
  _d(
    'gem',
    'Sapphire',
    {'cut': 'oval', 'gemClarity': 'translucent'},
    colors: {'gem': 0xFF3460F4},
  ),
  _d(
    'gem',
    'Emerald',
    {'cut': 'emerald', 'gemClarity': 'translucent'},
    colors: {'gem': 0xFF2CB868},
  ),
  _d(
    'gem',
    'Diamond Stone',
    {
      'cut': 'princess',
      'gemClarity': 'clear',
      'setting': 'prong',
      'setFinish': 'gold', //
    },
    colors: {'gem': 0xFFF0FAFF},
  ),
  _d(
    'gem',
    'Amethyst Heart',
    {
      'cut': 'heart', 'gemClarity': 'translucent', 'setting': 'bezel', //
      'setFinish': 'silver',
    },
    colors: {'gem': 0xFFA060F0},
  ),
  _d(
    'gem',
    'Topaz Pear',
    {
      'cut': 'pear',
      'gemClarity': 'clear',
      'setting': 'prong',
      'setFinish': 'rose', //
    },
    colors: {'gem': 0xFFF4A420},
  ),
  _d(
    'gem',
    'Lime Marquise',
    {'cut': 'marquise', 'gemClarity': 'translucent', 'gemGlow': 'on'},
    colors: {'gem': 0xFFA8E61D},
  ),
  _d(
    'gem',
    'Aqua Trillion',
    {'cut': 'trillion', 'gemClarity': 'clear'},
    colors: {'gem': 0xFF19D3F0},
  ),
  _d(
    'gem',
    'Moonstone',
    {
      'cut': 'cabochon',
      'gemClarity': 'cloudy',
      'setting': 'bezel',
      'setFinish': 'silver', //
    },
    colors: {'gem': 0xFFC7B3F0},
  ),
  _d(
    'gem',
    'Crystal Cluster',
    {'cut': 'cluster', 'gemClarity': 'translucent', 'gemGlow': 'on'},
    colors: {'gem': 0xFFFF3EA5},
  ),
];
