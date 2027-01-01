/// The fairy: her slots, sliders, colours, colourways and ready-made
/// fairies, for the Monster Creator to list. She is the Character
/// Creator's realistic woman made tiny, with wings; the kinds come from
/// the owner's photos: one of twisted roots and moss, a rotted one with
/// holed wings, a coal-black one with tall horns and burning eyes, and a
/// butterfly one.
library;

import '../design.dart';
import '../registry.dart';
import 'moves.dart';

final fairyType = MonsterType(
  id: 'fairy',
  label: 'Fairy',
  showMove: 'idle',
  areas: const [
    MonsterArea('head', 'Head', 'face'),
    MonsterArea('wings', 'Wings', 'back'),
    MonsterArea('body', 'Body', 'full'),
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('face', 'Face', [
      MonsterOption('fair', 'Fair'),
      MonsterOption('sharp', 'Sharp'),
      MonsterOption('hollow', 'Hollow-cheeked'),
      MonsterOption('crone', 'Old crone'),
      MonsterOption('hag', 'Hooked nose and chin'),
      MonsterOption('beast', 'Muzzle'),
      MonsterOption('skull', 'Skull'),
      MonsterOption('mantis', 'Mantis'),
    ], area: 'head'),
    MonsterSlot('eyes', 'Eyes', [
      MonsterOption('natural', 'Natural'),
      MonsterOption('burning', 'Burning'),
      MonsterOption('milky', 'Milky'),
      MonsterOption('black', 'Black holes'),
      MonsterOption('moon', 'Moon eyes'),
      MonsterOption('insect', 'Insect'),
      MonsterOption('goat', 'Goat'),
    ], area: 'head'),
    MonsterSlot('ears', 'Ears', [
      MonsterOption('pointed', 'Pointed'),
      MonsterOption('long', 'Long'),
      MonsterOption('round', 'Round'),
      MonsterOption('deer', 'Deer'),
      MonsterOption('bat', 'Bat'),
      MonsterOption('fin', 'Fins'),
      MonsterOption('none', 'None'),
    ], area: 'head'),
    MonsterSlot('hair', 'Hair', [
      MonsterOption('bob', 'Bob'),
      MonsterOption('long', 'Long'),
      MonsterOption('ragged', 'Ragged'),
      MonsterOption('twigs', 'Twigs'),
      MonsterOption('none', 'None'),
    ], area: 'head'),
    MonsterSlot('crown', 'Feelers and horns', [
      MonsterOption('none', 'None'),
      MonsterOption('feelers', 'Feelers'),
      MonsterOption('bent', 'Bent feelers'),
      MonsterOption('horns', 'Tall horns'),
      MonsterOption('antlers', 'Antlers'),
      MonsterOption('moth', 'Moth feathers'),
      MonsterOption('ram', 'Curled horns'),
      MonsterOption('stalks', 'Four soft horns'),
    ], area: 'head'),
    MonsterSlot('wings', 'Wings', [
      MonsterOption('butterfly', 'Butterfly'),
      MonsterOption('leaf', 'Leaf'),
      MonsterOption('dragonfly', 'Dragonfly'),
    ], area: 'wings'),
    MonsterSlot('wingWear', 'Wing wear', [
      MonsterOption('whole', 'Whole'),
      MonsterOption('torn', 'Torn'),
    ], area: 'wings'),
    MonsterSlot('skin', 'Skin', [
      MonsterOption('soft', 'Soft'),
      MonsterOption('rotted', 'Rotted'),
      MonsterOption('coal', 'Coal'),
      MonsterOption('root', 'Roots and moss'),
    ], area: 'body'),
    MonsterSlot('clothes', 'Clothes', [
      MonsterOption('petal', 'Petal dress'),
      MonsterOption('corset', 'Corset and ragged skirt'),
      MonsterOption('bark', 'Bark and leaves'),
      MonsterOption('shell', 'Shell and ragged wrap'),
    ], area: 'body'),
    MonsterSlot('hands', 'Arms and hands', [
      MonsterOption('soft', 'Soft'),
      MonsterOption('claws', 'Claws'),
      MonsterOption('long', 'Long, clawed'),
      MonsterOption('fur', 'Furred, clawed'),
      MonsterOption('mantis', 'Mantis hooks'),
    ], area: 'body'),
    MonsterSlot('legs', 'Legs', [
      MonsterOption('bare', 'Bare'),
      MonsterOption('stockings', 'Holed stockings'),
      MonsterOption('claws', 'Clawed feet'),
      MonsterOption('roots', 'Trailing roots'),
      MonsterOption('faun', 'Faun'),
      MonsterOption('bird', 'Bird'),
      MonsterOption('insect', 'Insect'),
    ], area: 'body'),
    MonsterSlot('tail', 'Tail', [
      MonsterOption('none', 'None'),
      MonsterOption('lion', 'Lion'),
      MonsterOption('whip', 'Whip'),
      MonsterOption('fox', 'Fox'),
      MonsterOption('newt', 'Newt'),
      MonsterOption('plume', 'Plumes'),
    ], area: 'body'),
  ],
  sliders: const [
    MonsterSlider(
      'size',
      'Height',
      min: 0.12,
      max: 0.6,
      start: 0.25,
      area: 'body',
      unit: 'm',
    ),
    MonsterSlider(
      'build',
      'Build',
      min: 0.85,
      max: 1.15,
      start: 0.95,
      area: 'body',
    ),
    MonsterSlider(
      'legs',
      'Leg length',
      min: 0.85,
      max: 1.15,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'head',
      'Head size',
      min: 0.85,
      max: 1.15,
      start: 1.08,
      area: 'head',
    ),
    MonsterSlider(
      'crown',
      'Feeler and horn size',
      min: 0.6,
      max: 1.4,
      start: 1.0,
      area: 'head',
    ),
    MonsterSlider(
      'wings',
      'Wing size',
      min: 0.7,
      max: 1.35,
      start: 1.0,
      area: 'wings',
    ),
  ],
  channels: const [
    MonsterChannel('skin', 'Skin', 0xFFE6B79C, [
      0xFFE6B79C, 0xFFB07A58, 0xFF6A4430, 0xFF8C9A62, 0xFF2A2828, //
      0xFF6E5238, 0xFF9A8CB0, 0xFF5E8A8C, 0xFFD8D4CC, 0xFF8A3A34,
    ], area: 'colours'),
    MonsterChannel('hair', 'Hair', 0xFF8A3E6A, [
      0xFF8A3E6A, 0xFF1E1A1C, 0xFFC87830, 0xFFE8D8A0, 0xFF4A7A40, //
      0xFF3E6AA8, 0xFFB03028, 0xFFD0D0D4, 0xFF5A3A24, 0xFFE880A8,
    ], area: 'colours'),
    MonsterChannel('eyes', 'Eyes', 0xFF4A9A70, [
      0xFF4A9A70, 0xFFFF6A18, 0xFFFFD040, 0xFFE02828, 0xFF50D8F0, //
      0xFFA050E0, 0xFFC8D0C0, 0xFF5A3A20, 0xFF60F080, 0xFFFF60B0,
    ], area: 'colours'),
    MonsterChannel('wing', 'Wings', 0xFFE87098, [
      0xFFE87098, 0xFF6A7A38, 0xFF3A343C, 0xFF8AA898, 0xFF3C70D0, //
      0xFFE89030, 0xFF7A48B0, 0xFF38A890, 0xFFE8E0C8, 0xFF9A2A2A,
    ], area: 'colours'),
    MonsterChannel('wingGlow', 'Wings, by the body', 0xFFFFD888, [
      0xFFFFD888, 0xFFA05038, 0xFFD84A18, 0xFFD8E0B0, 0xFF80E8F0, //
      0xFFF8F0E0, 0xFFE890E0, 0xFFB8E060, 0xFFF07040, 0xFF584860,
    ], area: 'colours'),
    MonsterChannel('wingEdge', 'Wing edges and veins', 0xFF1C1418, [
      0xFF1C1418, 0xFF7A1E1E, 0xFF3A2A1C, 0xFF101012, 0xFF2A1C48, //
      0xFFE8C860, 0xFF184038, 0xFFF0E8E0, 0xFF5A3018, 0xFF601848,
    ], area: 'colours'),
    MonsterChannel('cloth', 'Clothes', 0xFF7AA04A, [
      0xFF7AA04A, 0xFF4A2A3A, 0xFF5A4028, 0xFF1E1C20, 0xFFC04870, //
      0xFF2E5A6A, 0xFFD0B070, 0xFF6A3A80, 0xFFB04A20, 0xFFD8D0C8,
    ], area: 'colours'),
    MonsterChannel('trim', 'Skirt and trim', 0xFFF09AB8, [
      0xFFF09AB8, 0xFF8A8070, 0xFF6A8A38, 0xFFD85018, 0xFFF0D060, //
      0xFF58B0B8, 0xFFE8E0D0, 0xFFA870C8, 0xFF9A2830, 0xFF3A3A48,
    ], area: 'colours'),
    MonsterChannel('horn', 'Horns, feelers and claws', 0xFF4A2A34, [
      0xFF4A2A34, 0xFF1A181A, 0xFFB8A078, 0xFF5A4630, 0xFFE8E0D0, //
      0xFF6A2020, 0xFF3A4A2A, 0xFFE0B040, 0xFF384058, 0xFFA05028,
    ], area: 'colours'),
  ],
  colorways: _colorways,
  start: fairyStart,
  presets: fairyPresets,
  moves: [for (final m in fairyMoves) MonsterMoveInfo(m.id, m.label)],
);

MonsterColorway _way(
  String label, {
  required int skin,
  required int hair,
  required int eyes,
  required int wing,
  required int glow,
  required int edge,
  required int cloth,
  required int trim,
  required int horn,
}) => MonsterColorway(label, {
  'skin': skin,
  'hair': hair,
  'eyes': eyes,
  'wing': wing,
  'wingGlow': glow,
  'wingEdge': edge,
  'cloth': cloth,
  'trim': trim,
  'horn': horn,
});

final _colorways = <MonsterColorway>[
  _way(
    'Sherbet Meadow',
    skin: 0xFFE6B79C,
    hair: 0xFF8A3E6A,
    eyes: 0xFF4A9A70,
    wing: 0xFFE87098,
    glow: 0xFFFFD888,
    edge: 0xFF1C1418,
    cloth: 0xFF7AA04A,
    trim: 0xFFF09AB8,
    horn: 0xFF4A2A34,
  ),
  _way(
    'Grave Moss',
    skin: 0xFF7F8C62,
    hair: 0xFF3A4A58,
    eyes: 0xFFD8D8B0,
    wing: 0xFF6E7038,
    glow: 0xFFA05038,
    edge: 0xFF7A1E1E,
    cloth: 0xFF4A2A3A,
    trim: 0xFF8A8070,
    horn: 0xFF2E2A20,
  ),
  _way(
    'Forest Floor',
    skin: 0xFF6E5238,
    hair: 0xFF5A3E26,
    eyes: 0xFFFFC030,
    wing: 0xFF8AA078,
    glow: 0xFFD8C080,
    edge: 0xFF3A2A1C,
    cloth: 0xFF5A4028,
    trim: 0xFF6A8A38,
    horn: 0xFF5A4630,
  ),
  _way(
    'Last Coal',
    skin: 0xFF2A2728,
    hair: 0xFF141214,
    eyes: 0xFFFF6A18,
    wing: 0xFF3A343A,
    glow: 0xFFC84818,
    edge: 0xFF101012,
    cloth: 0xFF1E1C20,
    trim: 0xFFD85018,
    horn: 0xFF1A181A,
  ),
  _way(
    'Blue Morpho',
    skin: 0xFF6A4430,
    hair: 0xFF1E1A1C,
    eyes: 0xFF50D8F0,
    wing: 0xFF2C62D8,
    glow: 0xFF80E8F0,
    edge: 0xFF101018,
    cloth: 0xFFD88A28,
    trim: 0xFF2E5A6A,
    horn: 0xFFE0B040,
  ),
  _way(
    'Tangerine Dusk',
    skin: 0xFFB07A58,
    hair: 0xFFE8D8A0,
    eyes: 0xFF5A3A20,
    wing: 0xFFE87820,
    glow: 0xFFF8E070,
    edge: 0xFF2A1C48,
    cloth: 0xFF6A3A80,
    trim: 0xFFF07040,
    horn: 0xFF2A1C48,
  ),
  _way(
    'Pond Light',
    skin: 0xFF5E8A8C,
    hair: 0xFFD0D0D4,
    eyes: 0xFFFFD040,
    wing: 0xFF38A890,
    glow: 0xFFD8F0B0,
    edge: 0xFF184038,
    cloth: 0xFF2E5A6A,
    trim: 0xFFC04870,
    horn: 0xFFE8E0D0,
  ),
  _way(
    'Bone Lilac',
    skin: 0xFFD8D4CC,
    hair: 0xFFB03028,
    eyes: 0xFFA050E0,
    wing: 0xFFB8A8D0,
    glow: 0xFFF8F0E0,
    edge: 0xFF601848,
    cloth: 0xFF9A2830,
    trim: 0xFF3A3A48,
    horn: 0xFFB8A078,
  ),
  _way(
    'Fox Hollow',
    skin: 0xFFB88A68,
    hair: 0xFFA8501E,
    eyes: 0xFFE8B030,
    wing: 0xFFB8682A,
    glow: 0xFFF0D088,
    edge: 0xFF3A2016,
    cloth: 0xFF3E5A3A,
    trim: 0xFF7A9A48,
    horn: 0xFF4A3A2E,
  ),
  _way(
    'Meadow Hunter',
    skin: 0xFF7E9A4A,
    hair: 0xFF2E4A2A,
    eyes: 0xFFC83A58,
    wing: 0xFF8AD0A8,
    glow: 0xFFF8D8E0,
    edge: 0xFF2A4A2A,
    cloth: 0xFF4E6A2E,
    trim: 0xFFE07890,
    horn: 0xFF4A6A2A,
  ),
  _way(
    'Magpie Grave',
    skin: 0xFF8E90A8,
    hair: 0xFF1A1C2A,
    eyes: 0xFF70E0E8,
    wing: 0xFF2E5AA0,
    glow: 0xFFD8E8F0,
    edge: 0xFF0E1018,
    cloth: 0xFF24222E,
    trim: 0xFF8A3A6A,
    horn: 0xFF2A2A34,
  ),
];

MonsterColorway fairyColorway(String label) =>
    _colorways.firstWhere((c) => c.label == label);

/// A new fairy.
const fairyStart = MonsterDesign(
  type: 'fairy',
  name: 'Fairy',
  parts: {
    'face': 'fair',
    'eyes': 'natural',
    'ears': 'pointed',
    'hair': 'bob',
    'crown': 'none',
    'wings': 'butterfly',
    'wingWear': 'whole',
    'skin': 'soft',
    'clothes': 'petal',
    'hands': 'soft',
    'legs': 'bare',
    'tail': 'none',
  },
);

MonsterDesign _preset(
  String name,
  String colorway,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
]) {
  final base = fairyColorway(colorway).applyTo(fairyStart);
  return base.copyWith(
    name: name,
    parts: {...base.parts, ...parts},
    sizes: sizes,
  );
}

/// The four first ones, each as unlike the others as she can be.
final fairyPresets = <MonsterDesign>[
  _preset(
    'Butterfly Fairy',
    'Sherbet Meadow',
    {'hair': 'long', 'crown': 'feelers'},
    {'size': 0.22, 'wings': 1.1},
  ),
  _preset(
    'Root Fairy',
    'Forest Floor',
    {
      'face': 'crone',
      'eyes': 'burning',
      'ears': 'long',
      'hair': 'twigs',
      'wings': 'dragonfly',
      'wingWear': 'torn',
      'skin': 'root',
      'clothes': 'bark',
      'hands': 'claws',
      'legs': 'roots',
    },
    {'size': 0.3, 'build': 0.88},
  ),
  _preset(
    'Rotten Fairy',
    'Grave Moss',
    {
      'face': 'hollow',
      'eyes': 'milky',
      'ears': 'pointed',
      'hair': 'ragged',
      'crown': 'bent',
      'wings': 'leaf',
      'wingWear': 'torn',
      'skin': 'rotted',
      'clothes': 'corset',
      'legs': 'stockings',
    },
    {'size': 0.25, 'build': 0.9, 'wings': 1.1},
  ),
  _preset(
    'Coal Fairy',
    'Last Coal',
    {
      'face': 'sharp',
      'eyes': 'burning',
      'ears': 'long',
      'hair': 'none',
      'crown': 'horns',
      'wings': 'dragonfly',
      'skin': 'coal',
      'clothes': 'shell',
      'hands': 'claws',
      'legs': 'claws',
      'tail': 'whip',
    },
    {'size': 0.36, 'crown': 1.2, 'wings': 1.15},
  ),
  _preset(
    'Faun Fairy',
    'Fox Hollow',
    {
      'face': 'beast',
      'eyes': 'goat',
      'ears': 'deer',
      'hair': 'none',
      'crown': 'ram',
      'wings': 'leaf',
      'clothes': 'bark',
      'hands': 'fur',
      'legs': 'faun',
      'tail': 'fox',
    },
    {'size': 0.28, 'crown': 1.1},
  ),
  _preset(
    'Mantis Fairy',
    'Meadow Hunter',
    {
      'face': 'mantis',
      'eyes': 'insect',
      'ears': 'none',
      'hair': 'none',
      'crown': 'moth',
      'wings': 'dragonfly',
      'hands': 'mantis',
      'legs': 'insect',
    },
    {'size': 0.24, 'build': 0.87, 'wings': 1.1},
  ),
  _preset(
    'Bone Fairy',
    'Magpie Grave',
    {
      'face': 'skull',
      'eyes': 'moon',
      'ears': 'long',
      'hair': 'long',
      'crown': 'stalks',
      'wingWear': 'torn',
      'clothes': 'corset',
      'hands': 'long',
      'legs': 'bird',
      'tail': 'plume',
    },
    {'size': 0.32, 'build': 0.88},
  ),
];
