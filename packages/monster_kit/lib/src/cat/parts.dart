/// What a cat is made of: its slots and options, sliders, colours and
/// ready-made cats. It stands on the dog's skeleton with a cat's own
/// proportions (DogSpec) and moves (cat/moves.dart).
library;

import '../design.dart';
import '../dog/moves.dart';
import '../dog/parts.dart' show dogFinishSlot;
import '../elements.dart';
import '../registry.dart';

final catType = MonsterType(
  id: 'cat',
  label: 'Cat',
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
      MonsterOption('wedge', 'Wedge (narrow)'),
      MonsterOption('round', 'Round'),
      MonsterOption('flat', 'Flat-faced'),
      MonsterOption('broad', 'Broad, big cheeks'),
      MonsterOption('bigCat', 'Big cat'),
    ], area: 'head'),
    MonsterSlot('ears', 'Ears', [
      MonsterOption('cat', 'Upright'),
      MonsterOption('catLarge', 'Large'),
      MonsterOption('catSmall', 'Small'),
      MonsterOption('tufted', 'Tufted tips'),
      MonsterOption('folded', 'Folded forward'),
      MonsterOption('curled', 'Curled back'),
      MonsterOption('catRound', 'Small and round'),
    ], area: 'head'),
    MonsterSlot('eyes', 'Eyes', [
      MonsterOption('slit', 'Slit pupils'),
      MonsterOption('wide', 'Wide, big pupils'),
      MonsterOption('sleepy', 'Half shut'),
      MonsterOption('wild', 'Narrow, wild'),
    ], area: 'head'),
    MonsterSlot('collar', 'Collar', [
      MonsterOption('none', 'None'),
      MonsterOption('plain', 'Collar'),
      MonsterOption('tag', 'Collar and tag'),
      MonsterOption('studded', 'Studded collar'),
      MonsterOption('bandana', 'Bandana'),
    ], area: 'head'),
    MonsterSlot('build', 'Build', [
      MonsterOption('standard', 'Standard'),
      MonsterOption('slender', 'Slender'),
      MonsterOption('cobby', 'Round and low'),
      MonsterOption('large', 'Large'),
      MonsterOption('kitten', 'Kitten'),
      MonsterOption('bigCat', 'Big cat (heavy shoulders)'),
    ], area: 'body'),
    MonsterSlot('coat', 'Coat', [
      MonsterOption('short', 'Short'),
      MonsterOption('medium', 'Medium'),
      MonsterOption('long', 'Long'),
      MonsterOption('curly', 'Curly'),
    ], area: 'body'),
    MonsterSlot('pattern', 'Pattern', [
      MonsterOption('solid', 'Solid'),
      MonsterOption('tabby', 'Tabby stripes'),
      MonsterOption('spots', 'Spots'),
      MonsterOption('tortie', 'Tortoiseshell'),
      MonsterOption('colourpoint', 'Colourpoint'),
      MonsterOption('patches', 'Patches'),
    ], area: 'body'),
    MonsterSlot('points', 'White markings', [
      MonsterOption('none', 'None'),
      MonsterOption('socks', 'Socks and tail tip'),
      MonsterOption('bib', 'Chin and bib'),
      MonsterOption('piebald', 'White below'),
    ], area: 'body'),
    MonsterSlot('tail', 'Tail', [
      MonsterOption('catLong', 'Long'),
      MonsterOption('catUp', 'Carried up'),
      MonsterOption('fluffy', 'Fluffy'),
      MonsterOption('catBob', 'Bobtail'),
      MonsterOption('catThick', 'Long and thick'),
    ], area: 'tail'),
    ...elementSlots,
    dogFinishSlot,
  ],
  sliders: const [
    MonsterSlider(
      'size',
      'Size',
      min: 0.12,
      max: 1.4,
      rollMax: 0.9,
      start: 0.26,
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
    MonsterSlider(
      'muscle',
      'Shoulders and thighs',
      min: 0.8,
      max: 1.5,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'paws',
      'Paw size',
      min: 0.8,
      max: 1.5,
      start: 1.0,
      area: 'tail',
    ),
    ...elementSliders,
  ],
  channels: const [
    MonsterChannel('coat', 'Coat', 0xFF26242A, [
      0xFF26242A, 0xFFD98A3E, 0xFFA08A70, 0xFF8A929E, 0xFFEEE0C4, //
      0xFFF6F2EA, 0xFF5A4030, 0xFF6A5A9A, 0xFF3A8A8A, 0xFFE07A98,
    ], area: 'colours'),
    MonsterChannel('pattern', 'Pattern', 0xFF141216, [
      0xFF141216, 0xFFA8541C, 0xFF3A2E28, 0xFF4A505C, 0xFF6A4632, //
      0xFFE8A050, 0xFFF4F0E8, 0xFF30205A, 0xFFF0D040, 0xFF14504A,
    ], area: 'colours'),
    MonsterChannel('under', 'Underside', 0xFF302E34, [
      0xFF302E34, 0xFFF4D8B0, 0xFFD8C8B0, 0xFFA8B0BA, 0xFFFAF4E6, //
      0xFFFFFFFF, 0xFF8A6A50, 0xFFC8B8F0, 0xFFB0F0E0, 0xFFFFD8E0,
    ], area: 'colours'),
    MonsterChannel('points', 'White markings', 0xFFF8F6F2, [
      0xFFF8F6F2, 0xFFF0DCC0, 0xFFB8B4B0, 0xFF1E1A1C, 0xFFE8A860, //
      0xFFF0A0C0, 0xFF60E0D0, 0xFFE8E060, 0xFF8070C0, 0xFFE06030,
    ], area: 'colours'),
    MonsterChannel('nose', 'Nose and pads', 0xFF1E1A1C, [
      0xFF1E1A1C, 0xFFE09098, 0xFFB06A60, 0xFF6A5A64, 0xFF5A3A34, //
      0xFFF0B0B0, 0xFF303850, 0xFF8A50A0, 0xFF2A6A60, 0xFFD04060,
    ], area: 'colours'),
    MonsterChannel('eyes', 'Eyes', 0xFFC8D030, [
      0xFFC8D030, 0xFFE89020, 0xFF60B8F0, 0xFF60C060, 0xFFF0C830, //
      0xFFB87030, 0xFFE04050, 0xFFB070E0, 0xFF30E0D0, 0xFFD8D8E0,
    ], area: 'colours'),
    MonsterChannel('claws', 'Claws', 0xFFE8DCD0, [
      0xFFE8DCD0, 0xFF3A3236, 0xFFF8F4F0, 0xFFC8A888, 0xFF141012, //
      0xFF40E0D0, 0xFFE06090, 0xFFF0C030, 0xFF6A5A90, 0xFFB8BCC8,
    ], area: 'colours'),
    MonsterChannel('tongue', 'Tongue and mouth', 0xFFE88898, [
      0xFFE88898, 0xFFF4A8A8, 0xFFC85A68, 0xFF7A6AB0, 0xFF3A3A60, //
      0xFFE85A80, 0xFFA03040, 0xFFF0B8B0, 0xFF60A090, 0xFFB86080,
    ], area: 'colours'),
    MonsterChannel('collar', 'Collar', 0xFFD8342C, [
      0xFFD8342C, 0xFF2A60D0, 0xFF30A050, 0xFFF0C030, 0xFF1E1A1C, //
      0xFFF060A0, 0xFF8A4A20, 0xFF30C0C0, 0xFF8040C0, 0xFFF4F0E8,
    ], area: 'colours'),
    MonsterChannel('tag', 'Tag and studs', 0xFFE8C040, [
      0xFFE8C040, 0xFFC8CCD4, 0xFFD08040, 0xFF40E0D0, 0xFFF06080, //
      0xFF30D060, 0xFF6080F0, 0xFFF4F0E8, 0xFF2A2A30, 0xFFE0A0F0,
    ], area: 'colours'),
    ...elementChannels,
  ],
  colorways: catColorways,
  start: catStart,
  presets: catPresets,
  moves: [for (final m in catMoves) MonsterMoveInfo(m.id, m.label)],
);

MonsterColorway _way(
  String label, {
  required int coat,
  required int pattern,
  required int under,
  required int points,
  required int nose,
  required int eyes,
  required int collar,
}) => MonsterColorway(label, {
  'coat': coat,
  'pattern': pattern,
  'under': under,
  'points': points,
  'nose': nose,
  'eyes': eyes,
  'claws': 0xFFE8DCD0,
  'tongue': 0xFFE88898,
  'collar': collar,
  'tag': 0xFFE8C040,
  'glow': elementGlow,
  'glowHot': elementHot,
});

/// Ready-made colours: the usual cats, then bolder ones.
final catColorways = <MonsterColorway>[
  _way(
    'Midnight',
    coat: 0xFF26242A,
    pattern: 0xFF141216,
    under: 0xFF302E34,
    points: 0xFFF8F6F2,
    nose: 0xFF1E1A1C,
    eyes: 0xFFC8D030,
    collar: 0xFFD8342C,
  ),
  _way(
    'Marmalade',
    coat: 0xFFD98A3E,
    pattern: 0xFFA8541C,
    under: 0xFFF4D8B0,
    points: 0xFFF8F6F2,
    nose: 0xFFE09098,
    eyes: 0xFFE89020,
    collar: 0xFF2A60D0,
  ),
  _way(
    'Brown Tabby',
    coat: 0xFFA08A70,
    pattern: 0xFF3A2E28,
    under: 0xFFD8C8B0,
    points: 0xFFF8F6F2,
    nose: 0xFFB06A60,
    eyes: 0xFFC8D030,
    collar: 0xFF30A050,
  ),
  _way(
    'Calico',
    coat: 0xFFD98A3E,
    pattern: 0xFF26242A,
    under: 0xFFFFFFFF,
    points: 0xFFF8F6F2,
    nose: 0xFFE09098,
    eyes: 0xFFC8D030,
    collar: 0xFFF060A0,
  ),
  _way(
    'Slate',
    coat: 0xFF8A929E,
    pattern: 0xFF4A505C,
    under: 0xFFA8B0BA,
    points: 0xFFF8F6F2,
    nose: 0xFF6A5A64,
    eyes: 0xFFE89020,
    collar: 0xFFF0C030,
  ),
  _way(
    'Cream',
    coat: 0xFFEEE0C4,
    pattern: 0xFF6A4632,
    under: 0xFFFAF4E6,
    points: 0xFFFFFFFF,
    nose: 0xFFE09098,
    eyes: 0xFF60B8F0,
    collar: 0xFF8040C0,
  ),
  _way(
    'Violet Hour',
    coat: 0xFF6A5A9A,
    pattern: 0xFF30205A,
    under: 0xFFC8B8F0,
    points: 0xFFF0A0C0,
    nose: 0xFF303850,
    eyes: 0xFFF0C830,
    collar: 0xFF30C0C0,
  ),
  _way(
    'Lagoon',
    coat: 0xFF3A8A8A,
    pattern: 0xFF14504A,
    under: 0xFFB0F0E0,
    points: 0xFFE06030,
    nose: 0xFF2A6A60,
    eyes: 0xFFE04050,
    collar: 0xFFF0C030,
  ),
  _way(
    'Bubblegum',
    coat: 0xFFE07A98,
    pattern: 0xFFF4F0E8,
    under: 0xFFFFD8E0,
    points: 0xFF60E0D0,
    nose: 0xFFD04060,
    eyes: 0xFF30E0D0,
    collar: 0xFF1E1A1C,
  ),
  _way(
    'Ember',
    coat: 0xFF26242A,
    pattern: 0xFFE86A20,
    under: 0xFF5A2A20,
    points: 0xFFE8A860,
    nose: 0xFFD04060,
    eyes: 0xFFF0C830,
    collar: 0xFFF4F0E8,
  ),
  _way(
    'Soot',
    coat: 0xFF2E2422,
    pattern: 0xFF141012,
    under: 0xFF3E2C28,
    points: 0xFF8A7A70,
    nose: 0xFF181214,
    eyes: 0xFFFFA020,
    collar: 0xFF6A1410,
  ),
];

const catStart = MonsterDesign(
  type: 'cat',
  name: 'Cat',
  parts: {
    'head': 'standard',
    'ears': 'cat',
    'eyes': 'slit',
    'collar': 'none',
    'build': 'standard',
    'coat': 'short',
    'pattern': 'solid',
    'points': 'none',
    'tail': 'catLong',
    'elementSkin': 'none',
    'elementParts': 'none',
    'elementEffect': 'none',
  },
  sizes: {
    'size': 0.26,
    'bulk': 1.0,
    'length': 1.0,
    'neck': 1.0,
    'head': 1.0,
    'muzzle': 1.0,
    'ears': 1.0,
    'legs': 1.0,
    'tail': 1.0,
    'muscle': 1.0,
    'paws': 1.0,
    'elementSize': 1.0,
  },
  colors: {
    'coat': 0xFF26242A,
    'pattern': 0xFF141216,
    'under': 0xFF302E34,
    'points': 0xFFF8F6F2,
    'nose': 0xFF1E1A1C,
    'eyes': 0xFFC8D030,
    'claws': 0xFFE8DCD0,
    'tongue': 0xFFE88898,
    'collar': 0xFFD8342C,
    'tag': 0xFFE8C040,
    'glow': elementGlow,
    'glowHot': elementHot,
  },
);

MonsterDesign _preset(
  String name,
  String colorway,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
]) {
  final way = catColorways.firstWhere((w) => w.label == colorway);
  final base = way.applyTo(catStart);
  return base.copyWith(
    name: name,
    parts: {...base.parts, ...parts},
    sizes: {...base.sizes, ...sizes},
  );
}

/// Ready-made cats, every build among them.
final catPresets = <MonsterDesign>[
  _preset('Black Cat', 'Midnight', {
    'ears': 'catLarge',
    'build': 'slender',
  }, {}),
  _preset(
    'Marmalade Tom',
    'Marmalade',
    {'pattern': 'tabby', 'points': 'bib', 'head': 'broad'},
    {'size': 0.29, 'bulk': 1.1},
  ),
  _preset('Ginger and White', 'Marmalade', {
    'pattern': 'tabby',
    'points': 'piebald',
    'tail': 'catUp',
  }, {}),
  _preset(
    'Brown Tabby',
    'Brown Tabby',
    {
      'pattern': 'tabby',
      'build': 'large',
      'coat': 'long',
      'tail': 'fluffy',
      'ears': 'tufted',
      'collar': 'tag',
    },
    {'size': 0.32},
  ),
  _preset('Calico', 'Calico', {
    'pattern': 'tortie',
    'points': 'piebald',
    'coat': 'long',
    'tail': 'fluffy',
  }, {}),
  _preset('Round Grey', 'Slate', {
    'build': 'cobby',
    'head': 'round',
    'ears': 'catSmall',
    'eyes': 'wide',
  }, {}),
  _preset('Cream Longhair', 'Cream', {
    'coat': 'long',
    'tail': 'fluffy',
    'head': 'flat',
    'ears': 'catSmall',
    'build': 'cobby',
  }, {}),
  _preset(
    'Tabby Kitten',
    'Brown Tabby',
    {'build': 'kitten', 'pattern': 'tabby', 'eyes': 'wide'},
    {'size': 0.15},
  ),
  _preset('Temple Cat', 'Cream', {
    'pattern': 'colourpoint',
    'build': 'slender',
    'head': 'wedge',
    'ears': 'catLarge',
  }, {}),
  _preset('Folded Ears', 'Slate', {
    'ears': 'folded',
    'head': 'round',
    'pattern': 'tabby',
    'collar': 'plain',
  }, {}),
  _preset(
    'Alley Boss',
    'Violet Hour',
    {
      'head': 'broad',
      'build': 'large',
      'pattern': 'patches',
      'collar': 'studded',
      'tail': 'catBob',
      'eyes': 'sleepy',
    },
    {'size': 0.34, 'bulk': 1.2},
  ),
  _preset(
    'Ember Prowler',
    'Ember',
    {'pattern': 'tabby', 'build': 'large', 'ears': 'tufted'},
    {'size': 0.75, 'bulk': 1.15},
  ),
  _preset('Curly Cat', 'Bubblegum', {
    'coat': 'curly',
    'ears': 'curled',
    'collar': 'bandana',
  }, {}),
  // (A cat that burns, and what it grows into.)
  _preset(
    'Fire Cat',
    'Soot',
    {
      'head': 'wedge',
      'eyes': 'wild',
      'build': 'slender',
      'coat': 'medium',
      'elementSkin': 'fireEmbers',
      'elementParts': 'fireTail',
      'elementEffect': 'fireEmbers',
    },
    {'size': 0.27},
  ),
  _preset(
    'Burning Panther',
    'Soot',
    {
      'head': 'bigCat',
      'ears': 'catRound',
      'eyes': 'wild',
      'build': 'bigCat',
      'tail': 'catThick',
      'elementSkin': 'fireCracks',
      'elementParts': 'fireBackTail',
      'elementEffect': 'fireEmbers',
    },
    {'size': 1.15},
  ),
];
