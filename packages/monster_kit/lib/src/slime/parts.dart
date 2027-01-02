/// The slime: its slots, sliders, colours, colourways and ready-made
/// slimes, for the Monster Creator to list. The range comes from the
/// owner's photos: cute blobs of every type (an ice cube, a toxic
/// puddle, a sand pyramid, one carrying a sprout, a moulded jelly with
/// a cherry), colour-coded blobs, a glowing dome with things floating in
/// it, a mossy mound with red eyes, amber oozes rising in a wave, a
/// honeycomb mass, a clear cube with bones in it, drippy upright oozes,
/// a tentacled one and a black many-eyed one with a fanged maw.
library;

import '../design.dart';
import '../elements.dart';
import '../registry.dart';
import '../rock.dart';
import 'moves.dart';

const _swallowed = {'oldSkull', 'armour', 'arms', 'meal'};

String? _digestFits(MonsterDesign d, String option) =>
    option == 'whole' || _swallowed.contains(d.parts['inside'])
    ? null
    : 'Only what it has swallowed is digested: the old skull, armour, arms '
          'or the whole meal';

String? _jawFits(MonsterDesign d, String option) =>
    option == 'on' || const {'oldSkull', 'meal'}.contains(d.parts['inside'])
    ? null
    : 'Only the old skull has a lower jaw';

String? _insideFits(MonsterDesign d, String option) {
  if (option == 'none') return null;
  final finish = d.parts['finish'];
  return finish == 'solid'
      ? 'Only a see-through slime shows what is inside it'
      : null;
}

final slimeType = MonsterType(
  id: 'slime',
  label: 'Slime',
  showMove: 'idle',
  picturePose: null,
  areas: const [
    MonsterArea('body', 'Body', 'side'),
    MonsterArea('face', 'Face', 'face'),
    MonsterArea('extras', 'Tendrils and top', 'full'),
    MonsterArea('inside', 'Inside', 'side'),
    elementArea,
    MonsterArea('colours', 'Colours', 'full'),
  ],
  slots: const [
    MonsterSlot('shape', 'Shape', [
      MonsterOption('dome', 'Dome'),
      MonsterOption('mound', 'Mound'),
      MonsterOption('puddle', 'Puddle'),
      MonsterOption('cube', 'Cube'),
      MonsterOption('block', 'Jelly cube'),
      MonsterOption('squishy', 'Jelly cube, rounded'),
      MonsterOption('pyramid', 'Pyramid'),
      MonsterOption('jelly', 'Moulded jelly'),
      MonsterOption('tower', 'Tower'),
      MonsterOption('crest', 'Wave crest'),
    ], area: 'body'),
    MonsterSlot('surface', 'Surface', [
      MonsterOption('smooth', 'Smooth'),
      MonsterOption('lumpy', 'Lumpy'),
      MonsterOption('drippy', 'Drippy'),
      MonsterOption('bubbly', 'Bubbly'),
      MonsterOption('honeycomb', 'Honeycomb'),
      MonsterOption('mossy', 'Mossy'),
      MonsterOption('spiny', 'Spiny, veined'),
      MonsterOption('seeded', 'Seeded, like a strawberry'),
      MonsterOption('meat', 'Raw meat, marbled'),
      MonsterOption('brain', 'Brain, folded'),
      MonsterOption('raw', 'Bare flesh, wet'),
    ], area: 'body'),
    MonsterSlot('veins', 'Veins', [
      MonsterOption('none', 'None'),
      MonsterOption('raised', 'Raised, beating'),
    ], area: 'body'),
    MonsterSlot('finish', 'Finish', [
      MonsterOption('clear', 'Clear jelly'),
      MonsterOption('cloudy', 'Cloudy'),
      MonsterOption('glow', 'Glowing'),
      MonsterOption('solid', 'Solid'),
    ], area: 'body'),
    MonsterSlot('base', 'Foot', [
      MonsterOption('none', 'Plain'),
      MonsterOption('pool', 'Spreading pool'),
      MonsterOption('wetPool', 'Thick wet pool'),
      MonsterOption('droplets', 'Droplets'),
    ], area: 'body'),
    MonsterSlot('eyes', 'Eyes', [
      MonsterOption('round', 'Round'),
      MonsterOption('dots', 'Dots'),
      MonsterOption('sleepy', 'Sleepy'),
      MonsterOption('angry', 'Angry'),
      MonsterOption('glow', 'Glowing'),
      MonsterOption('beady', 'Beady'),
      MonsterOption('cyclops', 'One big eye'),
      MonsterOption('bloodshot', 'One big eye, bloodshot'),
      MonsterOption('many', 'Many eyes'),
      MonsterOption('stalks', 'On stalks'),
      MonsterOption('none', 'None'),
    ], area: 'face'),
    MonsterSlot('mouth', 'Mouth', [
      MonsterOption('smile', 'Smile'),
      MonsterOption('cat', 'Cat mouth'),
      MonsterOption('small', 'Small, round'),
      MonsterOption('frown', 'Frown'),
      MonsterOption('gape', 'Gaping'),
      MonsterOption('fanged', 'Fanged maw'),
      MonsterOption('maw', 'Big mouth, teeth and gums'),
      MonsterOption('none', 'None'),
    ], area: 'face'),
    MonsterSlot('tendrils', 'Tendrils', [
      MonsterOption('none', 'None'),
      MonsterOption('nubs', 'Two nubs'),
      MonsterOption('arms', 'Two arms'),
      MonsterOption('tentacles', 'Four tentacles'),
      MonsterOption('many', 'Six tentacles'),
    ], area: 'extras'),
    MonsterSlot('top', 'On top', [
      MonsterOption('none', 'Nothing'),
      MonsterOption('sprout', 'Sprout'),
      MonsterOption('cherry', 'Cherry'),
      MonsterOption('leafcrown', 'Leaves and a stalk'),
      MonsterOption('snowcap', 'Snow cap'),
      MonsterOption('feelers', 'Feelers'),
      MonsterOption('horns', 'Horns'),
      MonsterOption('spikes', 'Spike ridge'),
    ], area: 'extras'),
    MonsterSlot(
      'inside',
      'Inside',
      [
        MonsterOption('none', 'Nothing'),
        MonsterOption('bubbles', 'Bubbles'),
        MonsterOption('nucleus', 'Nucleus'),
        MonsterOption('bones', 'Bones'),
        MonsterOption('skull', 'A skull'),
        MonsterOption('remains', 'Skull and bones'),
        MonsterOption('coins', 'Coins'),
        MonsterOption('sword', 'A sword'),
        MonsterOption('hoard', 'Coins and a sword'),
        MonsterOption('oldSkull', 'Swallowed: an old skull'),
        MonsterOption('armour', 'Swallowed: rusty armour'),
        MonsterOption('arms', 'Swallowed: sword and shield'),
        MonsterOption('meal', 'Swallowed: skull, armour and arms'),
      ],
      area: 'inside',
      fits: _insideFits,
    ),
    MonsterSlot(
      'digest',
      'Digested',
      [
        MonsterOption('whole', 'Still whole'),
        MonsterOption('part', 'Part eaten away'),
        MonsterOption('most', 'Mostly gone'),
        MonsterOption('mixed', 'Some more than others'),
      ],
      area: 'inside',
      fits: _digestFits,
    ),
    MonsterSlot(
      'skullJaw',
      'Skull\'s lower jaw',
      [MonsterOption('on', 'On'), MonsterOption('off', 'Gone')],
      area: 'inside',
      fits: _jawFits,
    ),
    // What it is painted as, over its own look (a rare colour's material):
    // paint only, the shape stays.
    MonsterSlot('material', 'Material', [
      MonsterOption('none', 'Its own'),
      MonsterOption('marble', 'Veined marble'),
      MonsterOption('porcelain', 'Cracked porcelain, mended with gold'),
      MonsterOption('oilslick', 'Oil slick'),
      MonsterOption('frozen', 'Something frozen inside'),
    ], area: 'body', extra: true),
    ...slimeElementSlots,
  ],
  sliders: const [
    MonsterSlider(
      'size',
      'Size',
      min: 0.1,
      max: 3.0,
      start: 0.5,
      area: 'body',
      unit: 'm',
    ),
    MonsterSlider(
      'height',
      'Height',
      min: 0.7,
      max: 1.4,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'width',
      'Width',
      min: 0.7,
      max: 1.5,
      start: 1.0,
      area: 'body',
    ),
    MonsterSlider(
      'face',
      'Face height',
      min: 0.35,
      max: 0.9,
      start: 0.58,
      area: 'face',
    ),
    MonsterSlider(
      'eyeSize',
      'Eye size',
      min: 0.6,
      max: 1.7,
      start: 1.0,
      area: 'face',
    ),
    MonsterSlider(
      'eyeGap',
      'Eye spacing',
      min: 0.6,
      max: 1.6,
      start: 1.0,
      area: 'face',
    ),
    MonsterSlider(
      'mouthSize',
      'Mouth size',
      min: 0.6,
      max: 1.6,
      start: 1.0,
      area: 'face',
    ),
    MonsterSlider(
      'tendrilLength',
      'Tendril length',
      min: 0.5,
      max: 1.6,
      start: 1.0,
      area: 'extras',
    ),
    MonsterSlider(
      'insideSize',
      'Size of what is inside',
      min: 0.6,
      max: 1.3,
      start: 1.0,
      area: 'inside',
    ),
    ...elementPartSliders,
  ],
  channels: const [
    MonsterChannel('jelly', 'Jelly', 0xFF58D068, [
      0xFF58D068, 0xFF8A4AE0, 0xFFF06A2A, 0xFFA8F0E8, 0xFFF0A020, //
      0xFF2A2830, 0xFFC8F020, 0xFFF890C8, 0xFF2A3A9A, 0xFF20F0D0,
    ], area: 'colours'),
    MonsterChannel('deep', 'Deep colour', 0xFF1E6A48, [
      0xFF1E6A48, 0xFF2A1060, 0xFF8A1A20, 0xFF3A8AB0, 0xFF8A4A10, //
      0xFF0A0A10, 0xFF4A6A10, 0xFFC83A88, 0xFF0A1040, 0xFFF0A020,
    ], area: 'colours'),
    MonsterChannel('eyes', 'Eyes', 0xFF1A1420, [
      0xFF1A1420, 0xFFE02020, 0xFFF0F040, 0xFF40F0E0, 0xFFFF40C0, //
      0xFF2A60E0, 0xFFF08A20, 0xFF7AF040, 0xFF8A40E0, 0xFFF4F0E8,
    ], area: 'colours'),
    MonsterChannel('mouth', 'Mouth', 0xFF5A1830, [
      0xFF5A1830, 0xFF2A0A10, 0xFF8A2A6A, 0xFF1A3A2A, 0xFFC84A3A, //
      0xFF3A1A5A, 0xFF6A4A10, 0xFFE06A8A, 0xFF0A0A0A, 0xFF2A4A8A,
    ], area: 'colours'),
    MonsterChannel('teeth', 'Teeth and fangs', 0xFFF0EAD8, [
      0xFFF0EAD8, 0xFFE8D890, 0xFFB8F0C8, 0xFFF8F8F8, 0xFFE0C8F0, //
      0xFF9AE040, 0xFFF0C040, 0xFFC8C0B0, 0xFFF08A8A, 0xFF60F0E0,
    ], area: 'colours'),
    MonsterChannel('bone', 'Bones', 0xFFE8DCC0, [
      0xFFE8DCC0, 0xFFF4F0E8, 0xFFC8B088, 0xFFB8C8A0, 0xFFE8C8D8, //
      0xFF8A7A6A, 0xFFD0E0F0, 0xFFF0D890, 0xFF6A6A70, 0xFFC0F0E0,
    ], area: 'colours'),
    MonsterChannel('gold', 'Gold', 0xFFE8B830, [
      0xFFE8B830, 0xFFC8C8D0, 0xFFC87A3A, 0xFFF0D870, 0xFF9AE0C8, //
      0xFFE87AB0, 0xFF6A6A78, 0xFFB0F040, 0xFF8A60E0, 0xFFF0F0F0,
    ], area: 'colours'),
    MonsterChannel('steel', 'Steel', 0xFFB8C4D0, [
      0xFFB8C4D0, 0xFF8A8A90, 0xFFD8B8A0, 0xFF6A8AB0, 0xFFE0E8F0, //
      0xFF3A3A44, 0xFFC0A0E0, 0xFF90C8B0, 0xFFE8C860, 0xFFB06A4A,
    ], area: 'colours'),
    MonsterChannel('top', 'Topping', 0xFF60B040, [
      0xFF60B040, 0xFFE02040, 0xFFF4F8FF, 0xFFE8C880, 0xFF3A2A2A, //
      0xFFF0A0C8, 0xFF40E0F0, 0xFFF08A20, 0xFF8A4AE0, 0xFFC8F020,
    ], area: 'colours'),
    // What a fleshy one is made of beside its own two colours.
    MonsterChannel('fat', 'Fat', 0xFFF2D2BC, [
      0xFFF2D2BC, 0xFFF4E0A0, 0xFFF8F0E8, 0xFFF0A8B8, 0xFFC8E0B0, //
      0xFFB8D0F0, 0xFFE0B070, 0xFFD8B8E8, 0xFF8A6A60, 0xFFF0F060,
    ], area: 'colours'),
    MonsterChannel('gum', 'Gums and tongue', 0xFFD0606A, [
      0xFFD0606A, 0xFFA83848, 0xFFE88A90, 0xFF6A3A6A, 0xFF3A2A34, //
      0xFF5A8A50, 0xFFE07A40, 0xFF4A6AB0, 0xFFF0A0C8, 0xFF8A5A40,
    ], area: 'colours'),
    MonsterChannel('vein', 'Veins', 0xFF8A2440, [
      0xFF8A2440, 0xFFB01820, 0xFF4A3A7A, 0xFF2A4A8A, 0xFF2A1420, //
      0xFF3A7A4A, 0xFFE05A20, 0xFF40E0F0, 0xFFC8F020, 0xFFE07AB0,
    ], area: 'colours'),
    ...electricChannels,
    rockOreChannel,
  ],
  colorways: _colorways,
  start: slimeStart,
  presets: slimePresets,
  moves: [for (final m in slimeMoves) MonsterMoveInfo(m.id, m.label)],
);

MonsterColorway _way(
  String label, {
  required int jelly,
  required int deep,
  required int eyes,
  required int mouth,
  int teeth = 0xFFF0EAD8,
  int bone = 0xFFE8DCC0,
  int gold = 0xFFE8B830,
  int steel = 0xFFB8C4D0,
  required int top,
  int fat = 0xFFF2D2BC,
  int gum = 0xFFD0606A,
  int vein = 0xFF8A2440,
}) => MonsterColorway(label, {
  'jelly': jelly,
  'deep': deep,
  'eyes': eyes,
  'mouth': mouth,
  'teeth': teeth,
  'bone': bone,
  'gold': gold,
  'steel': steel,
  'top': top,
  'fat': fat,
  'gum': gum,
  'vein': vein,
  // (Its element's light, the same on every one.)
  'glow': electricGlow,
  'glowHot': electricHot,
  'ore': rockOre,
});

/// What fleshy ones come in.
final _fleshWays = <MonsterColorway>[
  _way(
    'Butcher\'s Window',
    jelly: 0xFFB82630,
    deep: 0xFF5E0C18,
    eyes: 0xFF6A8AA0,
    mouth: 0xFF5A0E18,
    teeth: 0xFFEADCB8,
    top: 0xFFE8D0B0,
    vein: 0xFF6E2A44,
  ),
  _way(
    'Grey Matter',
    jelly: 0xFFE0A89C,
    deep: 0xFF6E2A30,
    eyes: 0xFF7A8FA8,
    mouth: 0xFF4A1420,
    teeth: 0xFFE6D8B4,
    top: 0xFF9A3040,
    fat: 0xFFEED8C0,
    vein: 0xFFA8202C,
  ),
  _way(
    'Cold Cut',
    jelly: 0xFF8A4A7A,
    deep: 0xFF2E1038,
    eyes: 0xFFE8C030,
    mouth: 0xFF24081E,
    teeth: 0xFFD8D8A0,
    top: 0xFF40C0B0,
    fat: 0xFFA8D8C8,
    gum: 0xFF6A4A8A,
    vein: 0xFF2AA0A0,
  ),
];

/// Colourways: one plain green jelly, the rest bolder pairings.
final _colorways = <MonsterColorway>[
  _way(
    'Lime Jelly',
    jelly: 0xFF58D068,
    deep: 0xFF1E6A48,
    eyes: 0xFF1A1420,
    mouth: 0xFF5A1830,
    top: 0xFF60B040,
  ),
  _way(
    'Grape Soda',
    jelly: 0xFF8A4AE0,
    deep: 0xFF2A1060,
    eyes: 0xFFF0F040,
    mouth: 0xFF1A0A30,
    teeth: 0xFFE8F0A0,
    gold: 0xFFF0D870,
    top: 0xFFC8F020,
  ),
  _way(
    'Blood Orange',
    jelly: 0xFFF06A2A,
    deep: 0xFF8A1A20,
    eyes: 0xFF1A0A0A,
    mouth: 0xFF3A0A10,
    bone: 0xFFF4F0E8,
    top: 0xFF3A2A2A,
  ),
  _way(
    'Glacier Mint',
    jelly: 0xFFA8F0E8,
    deep: 0xFF3A8AB0,
    eyes: 0xFF2A60E0,
    mouth: 0xFF2A4A8A,
    steel: 0xFFE0E8F0,
    top: 0xFFF4F8FF,
  ),
  _way(
    'Amber Honey',
    jelly: 0xFFF0A020,
    deep: 0xFF8A4A10,
    eyes: 0xFF3A1A0A,
    mouth: 0xFF6A2A10,
    bone: 0xFFC8B088,
    gold: 0xFFF0D870,
    top: 0xFF3A2A2A,
  ),
  _way(
    'Tar Pit',
    jelly: 0xFF2A2830,
    deep: 0xFF0A0A10,
    eyes: 0xFFE02020,
    mouth: 0xFF0A0A0A,
    teeth: 0xFF9AE040,
    bone: 0xFF8A7A6A,
    steel: 0xFF6A8AB0,
    top: 0xFF8A4AE0,
  ),
  _way(
    'Toxic Waste',
    jelly: 0xFFC8F020,
    deep: 0xFF4A6A10,
    eyes: 0xFFFF40C0,
    mouth: 0xFF3A1A5A,
    teeth: 0xFFE0C8F0,
    top: 0xFFFF40C0,
  ),
  _way(
    'Bubblegum',
    jelly: 0xFFF890C8,
    deep: 0xFFC83A88,
    eyes: 0xFF2A1A3A,
    mouth: 0xFF8A2A6A,
    gold: 0xFF9AE0C8,
    top: 0xFFE02040,
  ),
  _way(
    'Midnight Ink',
    jelly: 0xFF2A3A9A,
    deep: 0xFF0A1040,
    eyes: 0xFF40F0E0,
    mouth: 0xFF0A0A1A,
    teeth: 0xFF60F0E0,
    bone: 0xFFD0E0F0,
    top: 0xFF40E0F0,
  ),
  _way(
    'Lava Lamp',
    jelly: 0xFFFF4A70,
    deep: 0xFFF0A020,
    eyes: 0xFF2A0A30,
    mouth: 0xFF6A1030,
    gold: 0xFFC8C8D0,
    top: 0xFF8A4AE0,
  ),
  _way(
    'Sea Glass',
    jelly: 0xFF6AB8A0,
    deep: 0xFF2A5A6A,
    eyes: 0xFF1A2A2A,
    mouth: 0xFF1A3A2A,
    bone: 0xFFB8C8A0,
    top: 0xFF7AD040,
  ),
  _way(
    'Swamp Moss',
    jelly: 0xFF5A7A30,
    deep: 0xFF2A3A18,
    eyes: 0xFFE02020,
    mouth: 0xFF1A1A0A,
    teeth: 0xFFE8D890,
    top: 0xFF3A2A2A,
  ),
  _way(
    'Pumpkin Spice',
    jelly: 0xFFE87820,
    deep: 0xFF6A2A10,
    eyes: 0xFF1A0A0A,
    mouth: 0xFF3A1008,
    top: 0xFF60B040,
  ),
  _way(
    'Ghost Milk',
    jelly: 0xFFE8F0F0,
    deep: 0xFF9AA8C8,
    eyes: 0xFF3A2A5A,
    mouth: 0xFF5A4A7A,
    steel: 0xFF4A4A58,
    top: 0xFFF0A0C8,
  ),
  _way(
    'Cherry Cola',
    jelly: 0xFF8A1A2A,
    deep: 0xFF3A0A10,
    eyes: 0xFFF0C040,
    mouth: 0xFF1A0408,
    teeth: 0xFFF8F8F8,
    top: 0xFFE02040,
  ),
  _way(
    'Neon Teal',
    jelly: 0xFF20F0D0,
    deep: 0xFF1A40A0,
    eyes: 0xFFFF40C0,
    mouth: 0xFF0A1A4A,
    gold: 0xFFE87AB0,
    top: 0xFFF08A20,
  ),
  _way(
    'Sunset Duo',
    jelly: 0xFFF8C840,
    deep: 0xFFE04A8A,
    eyes: 0xFF2A0A3A,
    mouth: 0xFF8A1A4A,
    top: 0xFF8A4AE0,
  ),
  _way(
    'Rust Ooze',
    jelly: 0xFFB85A2A,
    deep: 0xFF3A2A2A,
    eyes: 0xFFF0F040,
    mouth: 0xFF1A0A0A,
    bone: 0xFF6A6A70,
    steel: 0xFFB06A4A,
    top: 0xFF40E0F0,
  ),
  _way(
    'Acid Pool',
    jelly: 0xFFB0E020,
    deep: 0xFF3A5A10,
    eyes: 0xFF1A0A2A,
    mouth: 0xFF2A0A1A,
    teeth: 0xFFF0E890,
    top: 0xFFFF40C0,
  ),
  _way(
    'Dune',
    jelly: 0xFFE8C880,
    deep: 0xFFA07840,
    eyes: 0xFF2A1A10,
    mouth: 0xFF6A3A1A,
    top: 0xFF60B040,
  ),
  ..._fleshWays,
];

MonsterColorway slimeColorway(String label) =>
    _colorways.firstWhere((c) => c.label == label);

/// A new slime: a plain green blob.
const slimeStart = MonsterDesign(
  type: 'slime',
  name: 'Slime',
  parts: {
    'shape': 'dome',
    'surface': 'smooth',
    'veins': 'none',
    'finish': 'clear',
    'base': 'none',
    'eyes': 'round',
    'mouth': 'smile',
    'tendrils': 'none',
    'top': 'none',
    'inside': 'none',
    'digest': 'whole',
    'skullJaw': 'on',
    'elementSkin': 'none',
    'elementParts': 'none',
    'elementEffect': 'none',
  },
);

MonsterDesign _preset(
  String name,
  String colorway,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
  Map<String, int> colors = const {},
]) {
  final base = slimeColorway(colorway).applyTo(slimeStart);
  return base.copyWith(
    name: name,
    parts: {...base.parts, ...parts},
    sizes: sizes,
    colors: {...base.colors, ...colors},
  );
}

/// Ready-made slimes, from cute blobs to horror oozes: each a different
/// build, so the range shows.
final slimePresets = <MonsterDesign>[
  _preset('Green Blob', 'Lime Jelly', {}, {'size': 0.4}),
  _preset(
    'Ice Cube',
    'Glacier Mint',
    {'shape': 'cube', 'top': 'snowcap', 'mouth': 'small', 'eyes': 'dots'},
    {'size': 0.35},
  ),
  _preset(
    'Toxic Puddle',
    'Acid Pool',
    {
      'shape': 'puddle',
      'surface': 'bubbly',
      'base': 'pool',

      'mouth': 'frown',
      'inside': 'bubbles',
    },
    {'size': 0.6, 'face': 0.6, 'eyeSize': 1.7, 'mouthSize': 1.4},
  ),
  _preset(
    'Sand Pyramid',
    'Dune',
    {
      'shape': 'pyramid',
      'surface': 'lumpy',
      'finish': 'solid',
      'eyes': 'sleepy',
      'mouth': 'cat',
    },
    {'size': 0.45},
  ),
  _preset(
    'Sprout Slime',
    'Sea Glass',
    {'top': 'sprout', 'mouth': 'cat', 'finish': 'cloudy'},
    {'size': 0.35, 'height': 1.1},
  ),
  _preset(
    'Cherry Jelly',
    'Bubblegum',
    {'shape': 'jelly', 'top': 'cherry', 'mouth': 'small', 'eyes': 'dots'},
    {'size': 0.35},
  ),
  _preset(
    'Bone Cube',
    'Sea Glass',
    {'shape': 'cube', 'eyes': 'none', 'mouth': 'none', 'inside': 'remains'},
    {'size': 2.4},
  ),
  _preset(
    'Treasure Cube',
    'Amber Honey',
    {
      'shape': 'cube',
      'eyes': 'none',
      'mouth': 'none',
      'inside': 'hoard',
      'surface': 'lumpy',
    },
    {'size': 1.6},
  ),
  _preset(
    'Moss Mound',
    'Swamp Moss',
    {
      'shape': 'mound',
      'surface': 'mossy',
      'finish': 'solid',
      'eyes': 'beady',
      'mouth': 'frown',
    },
    {'size': 1.4, 'eyeSize': 1.3},
  ),
  _preset(
    'Glow Dome',
    'Toxic Waste',
    {
      'finish': 'glow',
      'eyes': 'glow',
      'mouth': 'none',
      'inside': 'nucleus',
      'base': 'pool',
    },
    {'size': 0.9, 'width': 1.2},
  ),
  _preset(
    'Amber Wave',
    'Amber Honey',
    {
      'shape': 'crest',
      'surface': 'drippy',
      'finish': 'cloudy',
      'eyes': 'none',
      'mouth': 'none',
      'inside': 'bubbles',
      'base': 'pool',
    },
    {'size': 1.8},
  ),
  _preset(
    'Honeycomb Mass',
    'Pumpkin Spice',
    {
      'shape': 'mound',
      'surface': 'honeycomb',
      'finish': 'cloudy',
      'eyes': 'none',
      'mouth': 'none',
      'top': 'spikes',
    },
    {'size': 1.5, 'width': 1.4, 'height': 0.75},
  ),
  _preset(
    'Ooze Brute',
    'Rust Ooze',
    {
      'shape': 'tower',
      'surface': 'drippy',
      'tendrils': 'arms',
      'eyes': 'angry',
      'mouth': 'gape',
      'base': 'pool',
    },
    {'size': 1.3},
  ),
  _preset(
    'Tentacle Ooze',
    'Toxic Waste',
    {
      'shape': 'mound',
      'surface': 'drippy',
      'finish': 'glow',
      'tendrils': 'many',
      'eyes': 'beady',
      'mouth': 'gape',
      'inside': 'skull',
    },
    {'size': 2.0},
  ),
  _preset(
    'Tar Maw',
    'Tar Pit',
    {
      'shape': 'tower',
      'surface': 'drippy',
      'finish': 'solid',
      'eyes': 'many',
      'mouth': 'fanged',
      'base': 'pool',
    },
    {'size': 1.6, 'width': 1.3, 'face': 0.55, 'mouthSize': 1.5},
  ),
  _preset(
    'Sludge Horror',
    'Midnight Ink',
    {
      'shape': 'tower',
      'surface': 'spiny',
      'eyes': 'stalks',
      'mouth': 'fanged',
      'tendrils': 'tentacles',
      'inside': 'bones',
    },
    {'size': 1.4},
  ),
  _preset(
    'Bubble Buddy',
    'Grape Soda',
    {
      'surface': 'bubbly',
      'eyes': 'stalks',
      'mouth': 'cat',
      'inside': 'bubbles',
    },
    {'size': 0.4},
  ),
  _preset(
    'Lava Blob',
    'Lava Lamp',
    {
      'surface': 'lumpy',
      'finish': 'glow',
      'eyes': 'angry',
      'mouth': 'frown',
      'top': 'horns',
    },
    {'size': 0.7},
  ),
  _preset(
    'Cyclops Jelly',
    'Sunset Duo',
    {'shape': 'jelly', 'eyes': 'cyclops', 'mouth': 'smile', 'finish': 'cloudy'},
    {'size': 0.5},
  ),
  _preset(
    'Sword Swallower',
    'Ghost Milk',
    {'eyes': 'sleepy', 'mouth': 'small', 'inside': 'sword'},
    {'size': 0.9, 'width': 1.2},
  ),
  _preset(
    'Bone Puddle',
    'Blood Orange',
    {
      'shape': 'puddle',
      'eyes': 'many',
      'mouth': 'none',
      'inside': 'bones',
      'base': 'pool',
    },
    {'size': 1.4, 'height': 1.4, 'insideSize': 1.3},
  ),
  _preset(
    'Feeler Blob',
    'Bubblegum',
    {'top': 'feelers', 'tendrils': 'nubs', 'mouth': 'cat'},
    {'size': 0.45, 'height': 1.15},
  ),
  _preset(
    'Thorn Jelly',
    'Cherry Cola',
    {
      'surface': 'spiny',
      'top': 'horns',
      'eyes': 'angry',
      'mouth': 'fanged',
      'inside': 'coins',
    },
    {'size': 0.8},
  ),
  _preset(
    'Ghost Ooze',
    'Ghost Milk',
    {
      'shape': 'crest',
      'finish': 'cloudy',
      'eyes': 'sleepy',
      'mouth': 'frown',
      'base': 'droplets',
    },
    {'size': 0.9},
  ),
  _preset(
    'Blue Blob',
    'Midnight Ink',
    {'eyes': 'glow', 'mouth': 'small', 'base': 'droplets', 'inside': 'coins'},
    {'size': 0.5},
  ),
  // The jelly cubes.
  _preset(
    'Jelly Cube',
    'Lime Jelly',
    {'shape': 'block', 'eyes': 'none', 'mouth': 'none'},
    {'size': 0.5},
    {'jelly': 0xFF9AE838, 'deep': 0xFF2F9A2C},
  ),
  _preset(
    'Dungeon Cube',
    'Sea Glass',
    {
      'shape': 'block',
      'eyes': 'none',
      'mouth': 'none',
      'inside': 'meal',
      'digest': 'mixed',
    },
    {'size': 2.6},
    {'jelly': 0xFF8FE0C8, 'deep': 0xFF1E8A64, 'bone': 0xFFE0CC9C},
  ),
  _preset(
    'Black Jelly',
    'Tar Pit',
    {'shape': 'block', 'eyes': 'none', 'mouth': 'none', 'finish': 'cloudy'},
    {'size': 0.7, 'height': 0.85},
    {'jelly': 0xFF24100C, 'deep': 0xFF040203},
  ),
  _preset(
    'Squishy Cube',
    'Bubblegum',
    {'shape': 'squishy', 'eyes': 'dots', 'mouth': 'cat'},
    {'size': 0.3, 'eyeSize': 1.15},
    {'jelly': 0xFFFF74BC, 'deep': 0xFFD0307F},
  ),
  _preset(
    'Strawberry Cube',
    'Bubblegum',
    {
      'shape': 'squishy',
      'eyes': 'none',
      'mouth': 'none',
      'surface': 'seeded',
      'finish': 'solid',
      'top': 'leafcrown',
    },
    {'size': 0.45},
    {
      'jelly': 0xFFE02A30,
      'deep': 0xFF9A0E1E,
      'top': 0xFF5AA038,
      'bone': 0xFFF4E0A0,
    },
  ),
  // Made of broken rock through and through.
  _preset(
    'Stone Cube',
    'Tar Pit',
    {
      'shape': 'block',
      'eyes': 'angry',
      'mouth': 'fanged',
      'finish': 'solid',
      'inside': 'none',
      'base': 'none',
      'elementSkin': 'rockMade',
    },
    {'size': 0.8},
    {'jelly': 0xFF7C766C, 'deep': 0xFF3A3632},
  ),
  // Stone ones: a block of rock broken open on its crystals, and quartz
  // grown through black jelly.
  _preset(
    'Geode Cube',
    'Tar Pit',
    {
      'shape': 'block',
      'eyes': 'none',
      'mouth': 'none',
      'finish': 'solid',
      'elementSkin': 'rockBoulder',
      'elementParts': 'rockGeodes',
    },
    {'size': 0.8},
    {
      'jelly': 0xFF6A6660,
      'deep': 0xFF3A3632,
      'glow': 0xFFC4561C,
      'glowHot': 0xFFF8DCB0,
    },
  ),
  _preset(
    'Quartz Jelly',
    'Tar Pit',
    {
      'shape': 'squishy',
      'eyes': 'none',
      'mouth': 'none',
      'finish': 'cloudy',
      'elementParts': 'rockCrystals',
    },
    {'size': 0.7},
    {
      'jelly': 0xFF3A3048,
      'deep': 0xFF100C18,
      'glow': 0xFF8A8C98,
      'glowHot': 0xFFF6F4F8,
    },
  ),
  // Flesh: a cut of meat with a pulse, a brain that looks back, a mouth on
  // its own.
  _preset(
    'Meat Cube',
    'Butcher\'s Window',
    {
      'shape': 'block',
      'eyes': 'none',
      'mouth': 'none',
      'surface': 'meat',
      'veins': 'raised',
      'finish': 'solid',
      'base': 'wetPool',
    },
    {'size': 0.9},
  ),
  _preset(
    'Brain Cube',
    'Grey Matter',
    {
      'shape': 'squishy',
      'eyes': 'bloodshot',
      'mouth': 'none',
      'surface': 'brain',
      'finish': 'solid',
    },
    {'size': 0.7, 'face': 0.5},
  ),
  _preset(
    'Mouth Cube',
    'Butcher\'s Window',
    {
      'shape': 'squishy',
      'eyes': 'none',
      'mouth': 'maw',
      'surface': 'raw',
      'finish': 'solid',
    },
    {'size': 1.1},
    {'jelly': 0xFFD08878, 'deep': 0xFF7A2E34, 'mouth': 0xFF5A0E18},
  ),
  // Something that came up from where there is no light but its own.
  _preset(
    'Deep Light',
    'Midnight Ink',
    {
      'shape': 'dome',
      'eyes': 'many',
      'mouth': 'fanged',
      'tendrils': 'many',
      'elementSkin': 'electricNerves',
      'elementParts': 'electricLights',
      'elementEffect': 'electricMotes',
    },
    {'size': 0.8, 'height': 1.2, 'tendrilLength': 1.2},
    {
      'jelly': 0xFF2C3C78,
      'deep': 0xFF0C1030,
      'eyes': 0xFFE8FFF8,
      'glow': 0xFF3A7CFF,
      'glowHot': 0xFF9CFFF0,
    },
  ),
];
