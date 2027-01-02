/// The dog: its slots, sliders, colours, colourways and ready-made dogs,
/// for the Monster Creator to list. One skeleton and one set of parts
/// make many dogs: the build, leg length and body length set its frame;
/// the head, muzzle, ears and tail its kind; the coat, pattern and points
/// its looks.
library;

import '../design.dart';
import '../elements.dart';
import '../registry.dart';
import 'moves.dart';

/// What a dog or a cat is made of instead of fur and skin: only painted
/// (dog/paint.dart), so the shape stays; left out of a design that has
/// none.
const dogFinishSlot = MonsterSlot(
  'finish',
  'Finish',
  [
    MonsterOption('none', 'None (fur)'),
    MonsterOption('porcelain', 'Cracked porcelain'),
    MonsterOption('ragdoll', 'Rag doll, stitched'),
    MonsterOption('xray', 'Bones showing through'),
    MonsterOption('goldLeaf', 'Gold leaf, flaking'),
    MonsterOption('verdigris', 'Green bronze'),
    MonsterOption('obsidian', 'Black glass'),
    MonsterOption('oilSlick', 'Oil slick'),
    MonsterOption('stainedGlass', 'Stained glass'),
    MonsterOption('tin', 'Tin toy, rusting'),
    MonsterOption('frost', 'Frosted glass'),
    MonsterOption('marble', 'Marble, mended with gold'),
    MonsterOption('neon', 'Neon veins'),
  ],
  area: 'colours',
  extra: true,
);

final dogType = MonsterType(
  id: 'dog',
  label: 'Dog',
  showMove: 'idle',
  picturePose: null,
  areas: const [
    MonsterArea('head', 'Head', 'face'),
    MonsterArea('body', 'Body', 'side'),
    MonsterArea('tail', 'Legs and tail', 'back'),
    elementArea,
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('head', 'Head', [
      MonsterOption('standard', 'Standard'),
      MonsterOption('long', 'Long and narrow'),
      MonsterOption('blocky', 'Blocky'),
      MonsterOption('short', 'Short-nosed'),
      MonsterOption('fox', 'Pointed'),
    ], area: 'head'),
    MonsterSlot('ears', 'Ears', [
      MonsterOption('prick', 'Pricked'),
      MonsterOption('tipped', 'Tipped over'),
      MonsterOption('button', 'Button (folded forward)'),
      MonsterOption('rose', 'Rose (folded back)'),
      MonsterOption('drop', 'Drop'),
      MonsterOption('long', 'Long hanging'),
      MonsterOption('bat', 'Bat (big, upright)'),
    ], area: 'head'),
    MonsterSlot('eyes', 'Eyes', [
      MonsterOption('standard', 'Standard'),
      MonsterOption('small', 'Small'),
      MonsterOption('big', 'Big'),
      MonsterOption('round', 'Round'),
    ], area: 'head'),
    MonsterSlot('collar', 'Collar', [
      MonsterOption('none', 'None'),
      MonsterOption('plain', 'Collar'),
      MonsterOption('tag', 'Collar and tag'),
      MonsterOption('studded', 'Studded collar'),
      MonsterOption('chain', 'Chain collar'),
      MonsterOption('bandana', 'Bandana'),
    ], area: 'head'),
    MonsterSlot('build', 'Build', [
      MonsterOption('standard', 'Standard'),
      MonsterOption('slender', 'Slender'),
      MonsterOption('heavy', 'Heavy'),
      MonsterOption('longLow', 'Long and low'),
      MonsterOption('small', 'Small and round'),
    ], area: 'body'),
    MonsterSlot('coat', 'Coat', [
      MonsterOption('short', 'Short'),
      MonsterOption('medium', 'Medium'),
      MonsterOption('long', 'Long'),
      MonsterOption('wire', 'Wiry'),
      MonsterOption('curly', 'Curly'),
    ], area: 'body'),
    MonsterSlot('pattern', 'Pattern', [
      MonsterOption('solid', 'Solid'),
      MonsterOption('patches', 'Patches'),
      MonsterOption('saddle', 'Saddle'),
      MonsterOption('spots', 'Spots'),
      MonsterOption('brindle', 'Brindle'),
      MonsterOption('cap', 'Coloured head and ears'),
    ], area: 'body'),
    MonsterSlot('points', 'Points', [
      MonsterOption('none', 'None'),
      MonsterOption('socks', 'Socks'),
      MonsterOption('blaze', 'Blaze and chest'),
      MonsterOption('mask', 'Dark mask'),
      MonsterOption('tan', 'Tan points'),
      MonsterOption('frost', 'Greying muzzle'),
    ], area: 'body'),
    MonsterSlot('tail', 'Tail', [
      MonsterOption('otter', 'Straight'),
      MonsterOption('sickle', 'Sickle (carried up)'),
      MonsterOption('curled', 'Curled over the back'),
      MonsterOption('whip', 'Whip'),
      MonsterOption('plume', 'Plume'),
      MonsterOption('bob', 'Bobtail'),
      MonsterOption('screw', 'Corkscrew'),
    ], area: 'tail'),
    ...dogElementSlots,
    dogFinishSlot,
  ],
  sliders: const [
    MonsterSlider(
      'size',
      'Size',
      min: 0.18,
      max: 1.0,
      start: 0.55,
      area: 'body',
      unit: 'm',
    ),
    MonsterSlider(
      'bulk',
      'Body bulk',
      min: 0.75,
      max: 1.4,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'length',
      'Body length',
      min: 0.8,
      max: 1.3,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'neck',
      'Neck length',
      min: 0.7,
      max: 1.4,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'head',
      'Head size',
      min: 0.8,
      max: 1.35,
      start: 1.0,
      area: 'head',
    ),
    MonsterSlider(
      'muzzle',
      'Muzzle length',
      min: 0.6,
      max: 1.5,
      start: 1.0,
      area: 'head',
    ),
    MonsterSlider(
      'ears',
      'Ear size',
      min: 0.6,
      max: 1.6,
      start: 1.0,
      area: 'head',
    ),
    MonsterSlider(
      'legs',
      'Leg length',
      min: 0.7,
      max: 1.3,
      start: 1.0,
      area: 'tail',
    ),
    MonsterSlider(
      'tail',
      'Tail length',
      min: 0.5,
      max: 1.5,
      start: 1.0,
      area: 'tail',
    ),
    ...electricSliders,
  ],
  channels: const [
    ...electricChannels,
    MonsterChannel('coat', 'Coat', 0xFFB8763A, [
      0xFFB8763A, 0xFF2A2420, 0xFFF2EEE4, 0xFFE0B878, 0xFF6A4A32, //
      0xFF8A8C94, 0xFFD85A2A, 0xFF3A4668, 0xFF7A3A5A, 0xFF4A6A4A,
    ], area: 'colours'),
    MonsterChannel('pattern', 'Pattern', 0xFF2A2420, [
      0xFF2A2420, 0xFFF4F0E8, 0xFF6A4028, 0xFFE8B060, 0xFF8A8C94, //
      0xFFE0502A, 0xFF30B0C0, 0xFF8A50C0, 0xFFF0C8D8, 0xFF3A5A2A,
    ], area: 'colours'),
    MonsterChannel('under', 'Underside', 0xFFF0E4D0, [
      0xFFF0E4D0, 0xFFF8F4EC, 0xFFE8C898, 0xFFC89868, 0xFF4A4040, //
      0xFFB8C8E0, 0xFFA8E0C8, 0xFFF0C0D0, 0xFFE8E060, 0xFF8A7A68,
    ], area: 'colours'),
    MonsterChannel('points', 'Points', 0xFFF4F0E8, [
      0xFFF4F0E8, 0xFFD89048, 0xFF1E1A1A, 0xFFE8C898, 0xFF8A5A38, //
      0xFF40E0D0, 0xFFF06030, 0xFFE0D040, 0xFFF0A0C0, 0xFF6A7A90,
    ], area: 'colours'),
    MonsterChannel('nose', 'Nose and pads', 0xFF1E1A1C, [
      0xFF1E1A1C, 0xFF6A4038, 0xFFD88890, 0xFF4A3A40, 0xFF8A6A60, //
      0xFF303850, 0xFFB05A70, 0xFF2A3A2A, 0xFF7A2A3A, 0xFF9A8A90,
    ], area: 'colours'),
    MonsterChannel('eyes', 'Eyes', 0xFF6A4020, [
      0xFF6A4020, 0xFF2A1A10, 0xFFE0A030, 0xFF60B0E0, 0xFF70C060, //
      0xFFE04050, 0xFFB070E0, 0xFFF0E060, 0xFF30E0D0, 0xFF909098,
    ], area: 'colours'),
    MonsterChannel('claws', 'Claws', 0xFF3A302C, [
      0xFF3A302C, 0xFFE8DCC8, 0xFF141012, 0xFF8A7A68, 0xFFF0C8C0, //
      0xFF40E0D0, 0xFFE06090, 0xFFF0C030, 0xFF5A4A70, 0xFFC8C8D0,
    ], area: 'colours'),
    MonsterChannel('tongue', 'Tongue and mouth', 0xFFE07888, [
      0xFFE07888, 0xFFF09098, 0xFFC85A68, 0xFF7A6AB0, 0xFF3A3A60, //
      0xFFE85A80, 0xFFA03040, 0xFFF0A8A0, 0xFF60A090, 0xFFB86080,
    ], area: 'colours'),
    MonsterChannel('collar', 'Collar', 0xFFD8342C, [
      0xFFD8342C, 0xFF2A60D0, 0xFF30A050, 0xFFF0C030, 0xFF1E1A1C, //
      0xFFF060A0, 0xFF8A4A20, 0xFF30C0C0, 0xFF8040C0, 0xFFF4F0E8,
    ], area: 'colours'),
    MonsterChannel('tag', 'Tag and studs', 0xFFE8C040, [
      0xFFE8C040, 0xFFC8CCD4, 0xFFD08040, 0xFF40E0D0, 0xFFF06080, //
      0xFF30D060, 0xFF6080F0, 0xFFF4F0E8, 0xFF2A2A30, 0xFFE0A0F0,
    ], area: 'colours'),
  ],
  colorways: dogColorways,
  start: dogStart,
  presets: dogPresets,
  moves: [for (final m in dogMoves) MonsterMoveInfo(m.id, m.label)],
);

MonsterColorway _way(
  String label, {
  required int coat,
  required int pattern,
  required int under,
  required int points,
  int nose = 0xFF1E1A1C,
  int eyes = 0xFF6A4020,
  int claws = 0xFF3A302C,
  int tongue = 0xFFE07888,
  required int collar,
  int tag = 0xFFE8C040,
}) => MonsterColorway(label, {
  'coat': coat,
  'pattern': pattern,
  'under': under,
  'points': points,
  'nose': nose,
  'eyes': eyes,
  'claws': claws,
  'tongue': tongue,
  'collar': collar,
  'tag': tag,
  'glow': electricGlow,
  'glowHot': electricHot,
});

/// Ready-made colours: one plain tan dog, the rest bolder pairings.
final dogColorways = <MonsterColorway>[
  _way(
    'Biscuit',
    coat: 0xFFB8763A,
    pattern: 0xFF2A2420,
    under: 0xFFF0E4D0,
    points: 0xFFF4F0E8,
    collar: 0xFFD8342C,
  ),
  _way(
    'Golden',
    coat: 0xFFD89A4A,
    pattern: 0xFFB06A2A,
    under: 0xFFF0D8A8,
    points: 0xFFF8ECD0,
    eyes: 0xFF4A2A14,
    collar: 0xFF2A60D0,
  ),
  _way(
    'Black and Tan',
    coat: 0xFF1C1A1C,
    pattern: 0xFF0E0C0E,
    under: 0xFF242022,
    points: 0xFFB8642A,
    eyes: 0xFF4A2A14,
    claws: 0xFF141214,
    collar: 0xFFC8CCD4,
    tag: 0xFFC8CCD4,
  ),
  _way(
    'White',
    coat: 0xFFF2EEE8,
    pattern: 0xFF2A2624,
    under: 0xFFFBF8F2,
    points: 0xFFE8B8B0,
    eyes: 0xFF3A2414,
    claws: 0xFFE0D4C4,
    collar: 0xFF1E1A1C,
    tag: 0xFFC8CCD4,
  ),
  _way(
    'Yellow',
    coat: 0xFFE8D09A,
    pattern: 0xFFC8A060,
    under: 0xFFF6ECD0,
    points: 0xFFFFF6E0,
    nose: 0xFF8A5A50,
    eyes: 0xFF5A3418,
    collar: 0xFFD8342C,
  ),
  _way(
    'Old Black',
    coat: 0xFF1E1C20,
    pattern: 0xFF100E12,
    under: 0xFF2A282C,
    points: 0xFFB8B4B0,
    eyes: 0xFF3A2414,
    claws: 0xFF141214,
    collar: 0xFF2A2A30,
    tag: 0xFFC8CCD4,
  ),
  _way(
    'Midnight Teal',
    coat: 0xFF20242E,
    pattern: 0xFF2AA8B0,
    under: 0xFF3A4450,
    points: 0xFF60E0D8,
    eyes: 0xFFE0A030,
    collar: 0xFFF0C030,
    tag: 0xFFC8CCD4,
  ),
  _way(
    'Strawberry Milk',
    coat: 0xFFF4EEE6,
    pattern: 0xFFE8788A,
    under: 0xFFFFF8F0,
    points: 0xFFF0C0C8,
    nose: 0xFFB05A70,
    eyes: 0xFF60B0E0,
    claws: 0xFFE8DCC8,
    collar: 0xFF30C0C0,
  ),
  _way(
    'Rust and Slate',
    coat: 0xFF5A6474,
    pattern: 0xFFD85A2A,
    under: 0xFFC8CCD4,
    points: 0xFFE8A060,
    eyes: 0xFFE0A030,
    collar: 0xFF1E1A1C,
    tag: 0xFFD08040,
  ),
  _way(
    'Honey Plum',
    coat: 0xFFE0A840,
    pattern: 0xFF6A2A5A,
    under: 0xFFF8E8B8,
    points: 0xFFFFF0D0,
    nose: 0xFF4A3A40,
    collar: 0xFF8040C0,
  ),
  _way(
    'Moss and Cream',
    coat: 0xFF4A6A4A,
    pattern: 0xFFF0E8D0,
    under: 0xFFD8E0C0,
    points: 0xFFE8D060,
    eyes: 0xFF2A1A10,
    collar: 0xFFD8342C,
    tag: 0xFFF4F0E8,
  ),
  _way(
    'Cocoa Mint',
    coat: 0xFF5A3A2A,
    pattern: 0xFF8AD8B8,
    under: 0xFFE8D8C0,
    points: 0xFFA8E8D0,
    nose: 0xFF6A4038,
    eyes: 0xFF70C060,
    collar: 0xFF30A050,
  ),
  _way(
    'Snow and Ink',
    coat: 0xFFF2F0EC,
    pattern: 0xFF1E1C22,
    under: 0xFFFFFFFF,
    points: 0xFF2A2830,
    eyes: 0xFF60B0E0,
    collar: 0xFF2A60D0,
    tag: 0xFFC8CCD4,
  ),
];

const dogStart = MonsterDesign(
  type: 'dog',
  name: 'Dog',
  parts: {
    'head': 'standard',
    'ears': 'drop',
    'eyes': 'standard',
    'collar': 'none',
    'build': 'standard',
    'coat': 'short',
    'pattern': 'solid',
    'points': 'none',
    'tail': 'otter',
    'elementSkin': 'none',
    'elementParts': 'none',
    'elementEffect': 'none',
  },
  sizes: {
    'size': 0.55,
    'bulk': 1.0,
    'length': 1.0,
    'neck': 1.0,
    'head': 1.0,
    'muzzle': 1.0,
    'ears': 1.0,
    'legs': 1.0,
    'tail': 1.0,
    'elementSize': 1.0,
  },
  colors: {
    'coat': 0xFFB8763A,
    'pattern': 0xFF2A2420,
    'under': 0xFFF0E4D0,
    'points': 0xFFF4F0E8,
    'nose': 0xFF1E1A1C,
    'eyes': 0xFF6A4020,
    'claws': 0xFF3A302C,
    'tongue': 0xFFE07888,
    'collar': 0xFFD8342C,
    'tag': 0xFFE8C040,
    'glow': electricGlow,
    'glowHot': electricHot,
  },
);

MonsterDesign _preset(
  String name,
  String colorway,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
  Map<String, int> colors = const {},
]) {
  final way = dogColorways.firstWhere((w) => w.label == colorway);
  final base = way.applyTo(dogStart);
  return base.copyWith(
    name: name,
    parts: {...base.parts, ...parts},
    sizes: {...base.sizes, ...sizes},
    colors: {...base.colors, ...colors},
  );
}

/// Ready-made dogs: a spread of frames, so every build is one tap away.
final dogPresets = <MonsterDesign>[
  _preset(
    'Golden Dog',
    'Golden',
    {'coat': 'long', 'tail': 'plume', 'points': 'none'},
    {'size': 0.6, 'bulk': 1.12},
  ),
  _preset(
    'Black and Tan Guard',
    'Black and Tan',
    {
      'build': 'heavy',
      'head': 'blocky',
      'points': 'tan',
      'tail': 'bob',
      'collar': 'chain',
    },
    {'size': 0.66},
  ),
  _preset(
    'White Bulldog',
    'White',
    {
      'build': 'heavy',
      'head': 'short',
      'ears': 'rose',
      'tail': 'whip',
      'collar': 'tag',
    },
    {'size': 0.56, 'legs': 0.9},
  ),
  _preset(
    'White Pup',
    'White',
    {'ears': 'tipped', 'eyes': 'small', 'tail': 'whip'},
    {'size': 0.42, 'head': 1.15, 'bulk': 1.1, 'muzzle': 1.15},
  ),
  _preset(
    'Old Black Dog',
    'Old Black',
    {'head': 'blocky', 'ears': 'rose', 'points': 'frost', 'collar': 'plain'},
    {'size': 0.48, 'bulk': 1.15},
  ),
  _preset('Yellow Dog', 'Yellow', {'tail': 'otter'}, {'size': 0.58}),
  _preset(
    'Scruffy Terrier',
    'White',
    {
      'build': 'small',
      'ears': 'button',
      'coat': 'wire',
      'pattern': 'cap',
      'tail': 'sickle',
      'collar': 'plain',
    },
    {'size': 0.3},
  ),
  _preset(
    'Lean Runner',
    'Rust and Slate',
    {
      'build': 'slender',
      'head': 'long',
      'ears': 'rose',
      'tail': 'whip',
      'pattern': 'brindle',
    },
    {'size': 0.72},
  ),
  _preset(
    'Low Rider',
    'Honey Plum',
    {
      'build': 'longLow',
      'ears': 'long',
      'pattern': 'saddle',
      'collar': 'plain',
    },
    {'size': 0.5},
  ),
  _preset(
    'Pocket Pup',
    'Strawberry Milk',
    {
      'build': 'small',
      'head': 'short',
      'ears': 'bat',
      'eyes': 'round',
      'tail': 'screw',
      'pattern': 'patches',
      'collar': 'studded',
    },
    {'size': 0.3},
  ),
  _preset(
    'Snow Fox Dog',
    'Snow and Ink',
    {
      'head': 'fox',
      'ears': 'prick',
      'coat': 'long',
      'tail': 'curled',
      'points': 'mask',
    },
    {'size': 0.5},
  ),
  _preset(
    'Spotted Coach Dog',
    'Snow and Ink',
    {'pattern': 'spots', 'tail': 'sickle', 'collar': 'bandana'},
    {'size': 0.6},
  ),
  _preset(
    'Woolly Water Dog',
    'Moss and Cream',
    {'ears': 'tipped', 'coat': 'curly', 'tail': 'plume', 'pattern': 'patches'},
    {'size': 0.58},
  ),
  // Struck by lightning, and it never quite left.
  _preset(
    'Lightning Hound',
    'Old Black',
    {
      'build': 'slender',
      'head': 'long',
      'ears': 'prick',
      'eyes': 'small',
      'coat': 'short',
      'tail': 'whip',
      'elementSkin': 'electricScars',
      'elementParts': 'electricBite',
    },
    {'size': 0.75, 'bulk': 0.9},
    {
      'coat': 0xFF34303A,
      'under': 0xFF5A5058,
      'points': 0xFF6A6068,
      'pattern': 0xFF1C1A20,
      'eyes': 0xFFFFD42A,
      'glow': 0xFF4A8CFF,
      'glowHot': 0xFFFFF8C8,
    },
  ),
];
