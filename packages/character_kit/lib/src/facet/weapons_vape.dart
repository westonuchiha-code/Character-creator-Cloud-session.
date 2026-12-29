part of 'weapons.dart';

// Vape wands: the magic weapon of a Y2K console RPG. A wand is a body (the
// battery: a slim pen, a square stick, a box mod, a pebble, a twin-slot box,
// a cup with a straw, a banana, an electric
// guitar, a box mod on its side, a flip-top box...), one to three glass
// cartridges (their
// count is the wand's slots, which a game can use like materia slots), a
// mouthpiece on each cartridge on top, buttons, a charging port, a screen
// and small details (screws, a light strip). Held in the right fist like a
// sword: the body runs along +z through the fist (its middle at the
// origin).
//
// The ray gun (a pistol grip, its barrel along +y) is not a wand (the
// owner, 2026-12-20: not a usable item): no design, part or saved file
// makes one. It is built only as a desk toy for the Item Creator
// ([buildDeskRayGun]).
//
// The painted face is shared: its top half is the body's pattern (carbon
// fibre, marble...), its lower left quarter the picture on the glass, its
// lower right the screen.

// ---- colourways (ids are saved in files: never change one)

const _vapeSteel = WeaponColors(
  'steel',
  'Steel',
  main: 0xFFB8C2CC,
  second: 0xFF3A6EC8,
  metal: 0xFFE4E8EE,
  wrap: 0xFF2A2A30,
  gem: 0xFF38E8FF,
);
const _vapePearl = WeaponColors(
  'pearl',
  'Y2K pearl',
  main: 0xFFEDEAF4,
  second: 0xFF8C5CE8,
  metal: 0xFFC9D2DC,
  wrap: 0xFFFF7EC8,
  gem: 0xFF9CFF4A,
);
const _vapeGunmetal = WeaponColors(
  'gunmetal',
  'Gunmetal',
  main: 0xFF4A4E58,
  second: 0xFFE87A2A,
  metal: 0xFF9AA2AE,
  wrap: 0xFF1C1C22,
  gem: 0xFFFF3A3A,
);
const _vapeCandy = WeaponColors(
  'candy',
  'Candy',
  main: 0xFFFF8CC6,
  second: 0xFF5AC8FF,
  metal: 0xFFE8B730,
  wrap: 0xFFF6F2FA,
  gem: 0xFFFF40E0,
);
const _vapeGold = WeaponColors(
  'gold',
  'Gold rush',
  main: 0xFFE2B33C,
  second: 0xFF2A2A30,
  metal: 0xFFF4E3A0,
  wrap: 0xFF3A2A1C,
  gem: 0xFFFFB020,
);
const _vapeOcean = WeaponColors(
  'ocean',
  'Ocean',
  main: 0xFF2A8CA8,
  second: 0xFF1E3A6E,
  metal: 0xFFD8E2EA,
  wrap: 0xFF14283C,
  gem: 0xFF40FFD0,
);

// (The all-in-ones' colourways: bold, as the shop shelves have them.)
const _vapeMidnight = WeaponColors(
  'midnight',
  'Black and gold',
  main: 0xFF141418,
  second: 0xFF34343C,
  metal: 0xFFE8C04A,
  wrap: 0xFF1C1C20,
  gem: 0xFFFFB43A,
);
const _vapeSunset = WeaponColors(
  'sunsetFade',
  'Lime to pink',
  main: 0xFF5FD35A,
  second: 0xFFFF4FA3,
  metal: 0xFFE8C04A,
  wrap: 0xFF2A2A30,
  gem: 0xFFFFC23A,
);
const _vapePastel = WeaponColors(
  'pastel',
  'Pastel',
  main: 0xFF9FD8FF,
  second: 0xFFC9A6FF,
  metal: 0xFFF2F2F6,
  wrap: 0xFF6A5ACD,
  gem: 0xFFFFE066,
);
const _vapeLemon = WeaponColors(
  'lemon',
  'White and lemon',
  main: 0xFFF6F6F2,
  second: 0xFFFFD43A,
  metal: 0xFFE0C060,
  wrap: 0xFF2A2A30,
  gem: 0xFFFFD02A,
);
const _vapeGrape = WeaponColors(
  'grape',
  'Grape soda',
  main: 0xFF7A3CE0,
  second: 0xFF27D3C3,
  metal: 0xFFD8DCE4,
  wrap: 0xFF1E1430,
  gem: 0xFFFF6AD5,
);
const _vapeCherry = WeaponColors(
  'cherry',
  'Cherry orange',
  main: 0xFFE8323C,
  second: 0xFFFF9A3C,
  metal: 0xFFF0F0F0,
  wrap: 0xFF2A0E12,
  gem: 0xFFFFD84A,
);

const _vapeDesigns = <WeaponType>[
  WeaponType('steelPen', 'Steel pen', WeaponCarry.rightHand, [
    _vapeSteel,
    _vapeGunmetal,
    _vapeGold,
    _vapePearl,
  ], vape: true),
  WeaponType('clearBox', 'Clear box', WeaponCarry.rightHand, [
    _vapePearl,
    _vapeSteel,
    _vapeCandy,
    _vapeOcean,
  ], vape: true),
  WeaponType('twinSlot', 'Twin slot', WeaponCarry.rightHand, [
    _vapeGunmetal,
    _vapeOcean,
    _vapePearl,
    _vapeCandy,
  ], vape: true),
  WeaponType('pebble', 'Pebble', WeaponCarry.rightHand, [
    _vapeCandy,
    _vapeOcean,
    _vapePearl,
    _vapeGold,
  ], vape: true),
  WeaponType('carbonStick', 'Carbon stick', WeaponCarry.rightHand, [
    _vapeGunmetal,
    _vapeSteel,
    _vapeOcean,
  ], vape: true),
  WeaponType('bobaCup', 'Boba cup', WeaponCarry.rightHand, [
    _vapeCandy,
    _vapePearl,
    _vapeOcean,
  ], vape: true),
  WeaponType('axeWand', 'Axe wand', WeaponCarry.rightHand, [
    _vapeGunmetal,
    _vapeGold,
    _vapeCandy,
  ], vape: true),
  WeaponType('skullBox', 'Skull box', WeaponCarry.rightHand, [
    _vapeGunmetal,
    _vapeOcean,
    _vapePearl,
  ], vape: true),
  WeaponType('goldPill', 'Gold pill', WeaponCarry.rightHand, [
    _vapeMidnight,
    _vapeGrape,
    _vapeSunset,
    _vapePastel,
  ], vape: true),
  WeaponType('fadeTower', 'Fade tower', WeaponCarry.rightHand, [
    _vapeSunset,
    _vapePastel,
    _vapeCherry,
    _vapeGrape,
  ], vape: true),
  WeaponType('whiteStick', 'White stick', WeaponCarry.rightHand, [
    _vapeLemon,
    _vapeCherry,
    _vapePastel,
    _vapeMidnight,
  ], vape: true),
  WeaponType('pastelPod', 'Pastel pod', WeaponCarry.rightHand, [
    _vapePastel,
    _vapeGrape,
    _vapeCherry,
    _vapeLemon,
  ], vape: true),
];

// ---- the parts and their options

const _vSize = WeaponOption('size', 'Size', min: 0.7, max: 2.2, value: 1);
const _vLength = WeaponOption('length', 'Length', min: 0.7, max: 1.4, value: 1);
const _vWidth = WeaponOption('width', 'Width', min: 0.7, max: 1.5, value: 1);

/// The body's finishes: the first two are the metal's own (brushed,
/// polished), the rest painted patterns in the body's colours.
const vapeFinishes = [
  'Brushed',
  'Polished',
  'Matte',
  'Carbon fibre',
  'Rainbow',
  'Splatter',
  'Marble',
  'Resin swirl',
  'Wood grain',
  'Flames',
  'Fade',
];
const _vFinish = WeaponOption.choice('finish', 'Finish', vapeFinishes);
const _vMaterial = WeaponOption.material('material', 'Material');
const _vRings = WeaponOption(
  'rings',
  'Knurled rings',
  min: 0,
  max: 4,
  value: 2,
  unit: WeaponUnit.count,
  steps: 4,
);
const _vVents = WeaponOption(
  'vents',
  'Vent holes',
  min: 0,
  max: 6,
  value: 3,
  unit: WeaponUnit.count,
  steps: 6,
);
const _vCap = WeaponOption.choice('cap', 'End cap', [
  'Flat',
  'Domed',
  'Knurled',
]);

const _vBodyOpts = [_vSize, _vLength, _vWidth, _vFinish, _vMaterial, _vVents];

const _vapeBodies = <WeaponPart>[
  WeaponPart(
    'pen',
    'Slim pen',
    WeaponSlot.body,
    'pen',
    options: [..._vBodyOpts, _vRings, _vCap],
  ),
  WeaponPart('stick', 'Stick', WeaponSlot.body, 'stick', options: _vBodyOpts),
  WeaponPart(
    'boxRound',
    'Box mod (rounded)',
    WeaponSlot.body,
    'boxRound',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'boxSharp',
    'Box mod (sharp)',
    WeaponSlot.body,
    'boxSharp',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'pebble',
    'Pebble',
    WeaponSlot.body,
    'pebble',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'twinBox',
    'Twin-slot box',
    WeaponSlot.body,
    'twinBox',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'saber',
    'Light saber',
    WeaponSlot.body,
    'saber',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'dome',
    'Glass dome',
    WeaponSlot.body,
    'dome',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'cup',
    'Cup and straw',
    WeaponSlot.body,
    'cup',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'banana',
    'Banana',
    WeaponSlot.body,
    'banana',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'guitar',
    'Electric guitar',
    WeaponSlot.body,
    'guitar',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'boxSide',
    'Sideways box mod',
    WeaponSlot.body,
    'boxSide',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'flip',
    'Flip-top box',
    WeaponSlot.body,
    'flip',
    options: [
      ..._vBodyOpts,
      WeaponOption.choice('lid', 'Lid', ['Open', 'Closed']),
    ],
  ),
  // All-in-ones: the oil sits in the body behind a window (the
  // cartridge's glass and fill), the mouthpiece on the body's top; more
  // slots hang more cartridges at its sides.
  WeaponPart(
    'pill',
    'Rounded pill all-in-one',
    WeaponSlot.body,
    'pill',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'tallSquare',
    'Tall square all-in-one',
    WeaponSlot.body,
    'tallSquare',
    options: _vBodyOpts,
  ),
  WeaponPart(
    'slimFlat',
    'Slim flat throwaway',
    WeaponSlot.body,
    'slimFlat',
    options: _vBodyOpts,
  ),
  // A pod of the cartridge's glass slid down into the battery's top.
  WeaponPart('pod', 'Pod system', WeaponSlot.body, 'pod', options: _vBodyOpts),
];

/// How many cartridges a wand carries: its slots.
const vapeSlotsOption = WeaponOption(
  'count',
  'Slots',
  min: 1,
  max: 3,
  value: 1,
  unit: WeaponUnit.count,
  steps: 2,
);

/// The glass a cartridge can be: these see-through materials
/// ([clearTints] ids), in this order.
const _glassIds = [
  'glass.clear',
  'glass.smoke',
  'glass.cobalt',
  'glass.emerald',
  'glass.ruby',
  'glass.amber',
  'plastic.clear',
  'plastic.purple',
  'plastic.green',
  'plastic.blue',
  'plastic.orange',
  'plastic.pink',
];
const _vGlass = WeaponOption.choice('glass', 'Glass', [
  'Clear glass',
  'Smoked glass',
  'Cobalt glass',
  'Emerald glass',
  'Ruby glass',
  'Amber glass',
  'Clear plastic',
  'Atomic purple',
  'Jungle green',
  'Berry blue',
  'Tangerine',
  'Strawberry',
]);
const _vDecal = WeaponOption.choice('decal', 'Picture', [
  'None',
  'Stripes',
  'Stars',
  'Hearts',
  'Flames',
  'Bubbles',
  'Pixel cat',
]);
const _vCrack = WeaponOption.choice('crack', 'Glass state', [
  'Whole',
  'Cracked',
]);
const _vFill = WeaponOption('fill', 'Fill', min: 0.05, max: 1, value: 0.7);
const _vCartOpts = [
  vapeSlotsOption,
  WeaponOption('length', 'Length', min: 0.6, max: 1.6, value: 1),
  WeaponOption('width', 'Width', min: 0.7, max: 1.5, value: 1),
  _vFill,
  _vGlass,
  _vDecal,
  _vCrack,
  WeaponOption.material('material', 'Fittings material'),
];

const _vCartMore = [
  ..._vCartOpts,
  WeaponOption.choice('surface', 'Surface', [
    'Smooth',
    'Faceted',
    'Ribbed',
    'Stained glass',
  ]),
  WeaponOption.choice('inside', 'Inside', [
    'Liquid',
    'Glowing filament',
    'Glass beads',
    'Little flower',
    'Nothing',
    'Bubbly liquid',
  ]),
  WeaponOption.choice('metalFinish', 'Fittings finish', [
    'Plain',
    'Rainbow anodised',
  ]),
];

const _vapeCarts = <WeaponPart>[
  WeaponPart(
    'tube',
    'Straight tube',
    WeaponSlot.cart,
    'tube',
    options: _vCartMore,
  ),
  WeaponPart(
    'bulb',
    'Fat bubble',
    WeaponSlot.cart,
    'bulb',
    options: _vCartMore,
  ),
  WeaponPart('tank', 'Tank', WeaponSlot.cart, 'tank', options: _vCartMore),
  WeaponPart(
    'capsule',
    'Capsule',
    WeaponSlot.cart,
    'capsule',
    options: _vCartMore,
  ),
  WeaponPart(
    'sleeve',
    'Sleeve on a core',
    WeaponSlot.cart,
    'sleeve',
    options: _vCartMore,
  ),
  WeaponPart('jar', 'Round jar', WeaponSlot.cart, 'jar', options: _vCartMore),
  WeaponPart(
    'mushroom',
    'Mushroom',
    WeaponSlot.cart,
    'mushroom',
    options: _vCartMore,
  ),
  WeaponPart(
    'vase',
    'Vase bottle',
    WeaponSlot.cart,
    'vase',
    options: _vCartMore,
  ),
  WeaponPart(
    'bottle',
    'Bottle neck',
    WeaponSlot.cart,
    'bottle',
    options: _vCartMore,
  ),
  WeaponPart(
    'flask',
    'Lab flask',
    WeaponSlot.cart,
    'flask',
    options: _vCartMore,
  ),
  WeaponPart('globe', 'Globe', WeaponSlot.cart, 'globe', options: _vCartMore),
  WeaponPart(
    'aBulb',
    'Classic bulb',
    WeaponSlot.cart,
    'aBulb',
    options: _vCartMore,
  ),
  WeaponPart(
    'skull',
    'Skull bottle',
    WeaponSlot.cart,
    'skull',
    options: _vCartMore,
  ),
  WeaponPart(
    'heart',
    'Heart bottle',
    WeaponSlot.cart,
    'heart',
    options: _vCartMore,
  ),
  WeaponPart(
    'clearo',
    'Clearomiser',
    WeaponSlot.cart,
    'clearo',
    options: _vCartMore,
  ),
  WeaponPart(
    'bubble',
    'Bubble-glass sub-ohm',
    WeaponSlot.cart,
    'bubble',
    options: _vCartMore,
  ),
  WeaponPart(
    'rebuild',
    'Rebuildable (coil deck)',
    WeaponSlot.cart,
    'rebuild',
    options: _vCartMore,
  ),
  WeaponPart(
    'caged',
    'Rubber cage',
    WeaponSlot.cart,
    'caged',
    options: _vCartMore,
  ),
];

/// How much wider than the glass a cartridge's foot and top collar are
/// (a tank's, a sub-ohm's).
double _cartRim(String id) => switch (id) {
  'tank' => 1.2,
  'sleeve' => 1.1,
  'bubble' => 1.3,
  'caged' || 'rebuild' => 1.15,
  _ => 1.0,
};

const _vTipOpts = [
  WeaponOption('length', 'Length', min: 0.6, max: 1.6, value: 1),
  WeaponOption('width', 'Width', min: 0.7, max: 1.5, value: 1),
  WeaponOption.material('material', 'Material'),
  WeaponOption.choice('finish', 'Finish', [
    'Plain',
    'Rainbow anodised',
    'Resin swirl',
  ]),
];
const _vapeTips = <WeaponPart>[
  WeaponPart(
    'duckbill',
    'Flat duckbill',
    WeaponSlot.tip,
    'duckbill',
    options: _vTipOpts,
  ),
  WeaponPart('round', 'Round', WeaponSlot.tip, 'round', options: _vTipOpts),
  WeaponPart('cone', 'Tall cone', WeaponSlot.tip, 'cone', options: _vTipOpts),
  WeaponPart(
    'drip',
    'Wide drip tip',
    WeaponSlot.tip,
    'drip',
    options: _vTipOpts,
  ),
  WeaponPart('wood', 'Wood', WeaponSlot.tip, 'wood', options: _vTipOpts),
  WeaponPart(
    'knurled',
    'Knurled metal',
    WeaponSlot.tip,
    'knurled',
    options: _vTipOpts,
  ),
  WeaponPart(
    'ceramic',
    'Ceramic round',
    WeaponSlot.tip,
    'ceramic',
    options: _vTipOpts,
  ),
  WeaponPart(
    'slim',
    'Slim bottle neck',
    WeaponSlot.tip,
    'slim',
    options: _vTipOpts,
  ),
];

/// What a mouthpiece is made of as made (null: the colourway's wrap
/// colour): wood is wood, knurled metal the metal colour, ceramic bone.
int? _tipOwn(String id) => switch (id) {
  'wood' => _cork,
  'knurled' => _metal,
  'ceramic' => 11,
  _ => null,
};

/// While a part is built with a fancy finish: which of its colours
/// ([_fancyOn]) is drawn as rainbow anodised metal (1) or resin swirl (2)
/// instead, face by face.
var _fancy = 0;
var _fancyOn = -1;

/// Where a corner at [t] (0 to 1) up a part and [a] round it lies down
/// the current [_fancy]'s column ([_fancyX]): anodised metal's bands
/// running round the part at a gentle slant, or resin's swirled pours.
double _fancyAt(double t, double a) => _fancy == 1
    ? 0.1 + t * 0.55 + 0.06 * math.sin(a)
    : (math.sin(a * 2 + t * 7 + 1.4 * math.sin(a * 3 - t * 5)) + 1) / 2;

/// The current [_fancy]'s column, its corners [ta] (t up the part, a
/// round it) placed down it: a face's strip (see [_Builder.face]).
(int, List<double>) _fancyStrip(List<(double, double)> ta) => (
  _fancy == 1 ? _fancyX.anodised : _fancyX.resin,
  [for (final (t, a) in ta) _fancyAt(t, a)],
);

/// [f] built with finish [fancy] on colour [on].
void _withFancy(int fancy, int on, void Function() f) {
  final was = _fancy, wasOn = _fancyOn;
  _fancy = fancy;
  _fancyOn = on;
  try {
    f();
  } finally {
    _fancy = was;
    _fancyOn = wasOn;
  }
}

const _vPlace = WeaponOption.choice('place', 'Placement', ['Front', 'Side']);
const _vButtonOpts = [
  WeaponOption('size', 'Size', min: 0.6, max: 1.6, value: 1),
  WeaponOption(
    'count',
    'Count',
    min: 1,
    max: 3,
    value: 1,
    unit: WeaponUnit.count,
    steps: 2,
  ),
  _vPlace,
  WeaponOption.material('material', 'Material'),
];
const _vapeButtons = <WeaponPart>[
  WeaponPart(
    'circle',
    'Circle',
    WeaponSlot.buttons,
    'circle',
    options: _vButtonOpts,
  ),
  WeaponPart(
    'triangle',
    'Triangle',
    WeaponSlot.buttons,
    'triangle',
    options: _vButtonOpts,
  ),
  WeaponPart(
    'square',
    'Square',
    WeaponSlot.buttons,
    'square',
    options: _vButtonOpts,
  ),
  WeaponPart(
    'hex',
    'Hexagon',
    WeaponSlot.buttons,
    'hex',
    options: _vButtonOpts,
  ),
  WeaponPart(
    'bars',
    'Small bars',
    WeaponSlot.buttons,
    'bars',
    options: _vButtonOpts,
  ),
];

const _vPortOpts = [
  WeaponOption.choice('place', 'Placement', ['Bottom', 'Side']),
  WeaponOption.material('material', 'Material'),
];
const _vapePorts = <WeaponPart>[
  WeaponPart(
    'usbC',
    'USB-C slot',
    WeaponSlot.port,
    'usbC',
    options: _vPortOpts,
  ),
  WeaponPart('micro', 'Micro', WeaponSlot.port, 'micro', options: _vPortOpts),
  WeaponPart(
    'barrel',
    'Round barrel',
    WeaponSlot.port,
    'barrel',
    options: _vPortOpts,
  ),
];

const _vScreenOpts = [
  WeaponOption.choice('show', 'Shows', [
    'Numbers',
    'Battery bars',
    'Pixel pet',
  ]),
  WeaponOption.material('material', 'Frame material'),
];
const _vapeScreens = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.screen, 'none'),
  WeaponPart(
    'small',
    'Small',
    WeaponSlot.screen,
    'small',
    options: _vScreenOpts,
  ),
  WeaponPart(
    'large',
    'Large',
    WeaponSlot.screen,
    'large',
    options: _vScreenOpts,
  ),
];

const _vapeTrims = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.trim, 'none'),
  WeaponPart(
    'screws',
    'Corner screws',
    WeaponSlot.trim,
    'screws',
    options: [WeaponOption.material('material', 'Screw material')],
  ),
  WeaponPart(
    'strip',
    'Light strip',
    WeaponSlot.trim,
    'strip',
    options: [WeaponOption.material('material', 'Glow material')],
  ),
  WeaponPart(
    'both',
    'Screws and light strip',
    WeaponSlot.trim,
    'both',
    options: [WeaponOption.material('material', 'Glow material')],
  ),
];

/// The colourway colour a vape part's own material changes.
int _vapeOwn(WeaponPart p) => switch (p.slot) {
  WeaponSlot.body => _main,
  WeaponSlot.cart || WeaponSlot.port => _metal,
  WeaponSlot.trim => p.id == 'screws' ? _metal : _gem,
  _ => _wrap,
};

// ---- the ray gun: a desk toy, not a wand

const _rayGunType = WeaponType('rayGun', 'Ray gun', WeaponCarry.rightHand, [
  _vapePearl,
  _vapeCandy,
  _vapeGunmetal,
  _vapeSteel,
], vape: true);

const _rayGunBody = WeaponPart(
  'rayGun',
  'Ray gun',
  WeaponSlot.body,
  'rayGun',
  options: _vBodyOpts,
);

const _rayGunParts = {
  'body': 'rayGun',
  'cart': 'tube',
  'tip': 'round',
  'buttons': 'circle',
  'port': 'micro',
  'screen': 'small',
  'trim': 'screws',
};

const _rayGunOptions = {
  'body.finish': 4.0,
  'cart.length': 1.3,
  'buttons.count': 3.0,
  'cart.glass': 8.0,
};

/// The ray gun desk toy's colourways (the Item Creator's; the first is
/// the default).
const deskRayGunColourways = <WeaponColors>[
  _vapePearl,
  _vapeCandy,
  _vapeGunmetal,
  _vapeSteel,
];

/// The ray gun as it was made, in [colourway] (an id of
/// [deskRayGunColourways]; unknown: the first), as the wands are built
/// (the fist's frame: the grip along z, the barrel along +y): a desk toy
/// for the Item Creator. It is no weapon: [weaponType] and
/// [WeaponDesign.fromJson] know no ray gun, and no wand takes its body.
WeaponModel buildDeskRayGun([String colourway = '']) => _buildModel(
  _rayGunType,
  WeaponDesign('rayGun', colourway, '', _rayGunParts, _rayGunOptions),
);

/// The ray gun's own body, for the desk toy only ([buildDeskRayGun]):
/// no other design finds it.
WeaponPart? _deskPart(String type, WeaponSlot slot, String? id) =>
    type == _rayGunType.id && slot == WeaponSlot.body && id == _rayGunBody.id
    ? _rayGunBody
    : null;

const _vapePresets = <String, _Preset>{
  'steelPen': _Preset({
    'body': 'pen',
    'cart': 'tube',
    'tip': 'cone',
    'buttons': 'circle',
    'port': 'usbC',
    'screen': 'small',
    'trim': 'strip',
  }),
  'clearBox': _Preset(
    {
      'body': 'boxRound',
      'cart': 'tank',
      'tip': 'drip',
      'buttons': 'square',
      'port': 'usbC',
      'screen': 'large',
      'trim': 'screws',
    },
    // (Its body clear plastic: the battery, wires and board show.)
    {'body.material': 14, 'cart.decal': 2, 'cart.glass': 2},
  ),
  'twinSlot': _Preset(
    {
      'body': 'twinBox',
      'cart': 'bulb',
      'tip': 'duckbill',
      'buttons': 'triangle',
      'port': 'barrel',
      'screen': 'large',
      'trim': 'both',
    },
    {
      'cart.count': 2,
      'body.finish': 3,
      'screen.show': 2,
      'buttons.count': 2,
      'cart.glass': 4,
    },
  ),
  'pebble': _Preset(
    {
      'body': 'pebble',
      'cart': 'bulb',
      'tip': 'duckbill',
      'buttons': 'circle',
      'port': 'usbC',
      'screen': 'small',
      'trim': 'strip',
    },
    {'body.finish': 6, 'screen.show': 1, 'cart.decal': 3, 'cart.glass': 11},
  ),
  'carbonStick': _Preset(
    {
      'body': 'stick',
      'cart': 'tube',
      'tip': 'round',
      'buttons': 'square',
      'port': 'barrel',
      'screen': 'small',
      'trim': 'both',
    },
    {'body.finish': 3, 'cart.count': 3, 'cart.crack': 1, 'cart.glass': 1},
  ),
  'bobaCup': _Preset(
    {
      'body': 'cup',
      'cart': 'capsule',
      'tip': 'round',
      'buttons': 'circle',
      'port': 'usbC',
      'screen': 'small',
      'trim': 'strip',
    },
    {'cart.inside': 5, 'cart.glass': 11, 'body.finish': 2, 'screen.show': 2},
  ),
  'axeWand': _Preset(
    {
      'body': 'guitar',
      'cart': 'tube',
      'tip': 'cone',
      'buttons': 'circle',
      'port': 'barrel',
      'screen': 'small',
      'trim': 'screws',
    },
    {
      'body.finish': 9,
      'buttons.count': 2,
      'buttons.size': 1.3,
      'cart.glass': 10,
    },
  ),
  'skullBox': _Preset(
    {
      'body': 'boxSide',
      'cart': 'skull',
      'tip': 'drip',
      'buttons': 'bars',
      'port': 'usbC',
      'screen': 'large',
      'trim': 'strip',
    },
    {'buttons.count': 2, 'cart.glass': 1, 'body.finish': 3, 'screen.show': 1},
  ),
  // (The all-in-ones are made 1.4 times their size: a pocket-sized one
  // would vanish in a game character's big fist.)
  'goldPill': _Preset(
    {
      'body': 'pill',
      'cart': 'tube',
      'tip': 'round',
      'buttons': 'circle',
      'port': 'usbC',
      'screen': 'none',
      'trim': 'none',
    },
    {'body.finish': 1, 'cart.fill': 0.8, 'body.size': 1.4},
  ),
  'fadeTower': _Preset(
    {
      'body': 'tallSquare',
      'cart': 'tube',
      'tip': 'duckbill',
      'buttons': 'circle',
      'port': 'usbC',
      'screen': 'none',
      'trim': 'none',
    },
    {'body.finish': 10, 'cart.fill': 0.75, 'body.size': 1.4},
  ),
  'whiteStick': _Preset(
    {
      'body': 'slimFlat',
      'cart': 'tube',
      'tip': 'duckbill',
      'buttons': 'circle',
      'port': 'usbC',
      'screen': 'none',
      'trim': 'none',
    },
    {'body.finish': 2, 'cart.fill': 0.9, 'body.size': 1.4},
  ),
  'pastelPod': _Preset(
    {
      'body': 'pod',
      'cart': 'tube',
      'tip': 'duckbill',
      'buttons': 'circle',
      'port': 'usbC',
      'screen': 'small',
      'trim': 'strip',
    },
    {
      'body.finish': 10,
      'cart.glass': 9,
      'cart.fill': 0.6,
      'screen.show': 1,
      'body.size': 1.4,
    },
  ),
};

// ---- building

/// A frame: an origin and three axes (a cartridge's: z along it).
class _VFrame {
  _VFrame(this.o, this.ex, this.ey, this.ez);
  final Vector3 o, ex, ey, ez;
  Vector3 at(double x, double y, double z) => o + ex * x + ey * y + ez * z;
  _VFrame up(double dz) => _VFrame(at(0, 0, dz), ex, ey, ez);

  /// Turned [a] round its z.
  _VFrame turned(double a) => _VFrame(
    o,
    ex * math.cos(a) + ey * math.sin(a),
    ey * math.cos(a) - ex * math.sin(a),
    ez,
  );
  double along(Vector3 p) => (p - o).dot(ez);
  double across(Vector3 p) => (p - o).dot(ex);
}

/// A flat patch of a body's surface things are set on: its middle [c],
/// its outward normal [n], its long way [u] and across [v], and how far
/// each reaches either side.
class _Panel {
  _Panel(this.c, this.n, this.u, this.v, this.hu, this.hv);
  final Vector3 c, n, u, v;
  final double hu, hv;
  Vector3 at(double a, double b, double d) => c + u * a + v * b + n * d;
}

/// What a body tells the other parts: where the cartridges go (and
/// whether each gets a mouthpiece), the front and side panels, the
/// bottom, the lit band round a round body, and whether it is round.
class _VBody {
  _VBody({
    required this.mounts,
    required this.front,
    required this.side,
    required this.bottom,
    required this.round,
    this.ring,
    this.tipAt,
    this.cart = 1,
    this.cartLen = 1,
    this.straw,
    this.roundScreen = false,
    this.ownCart = false,
  });

  /// Whether the body holds its first slot's oil itself (an all-in-one's
  /// window, a pod): its mounts are the second and third slots.
  final bool ownCart;
  final List<(_VFrame, bool)> mounts;

  /// How much longer than made its cartridges' glass is (a guitar's is
  /// its neck).
  final double cartLen;

  /// Where a straw stands, the body's own mouthpiece (a cup's).
  final _VFrame? straw;

  /// Whether its screen is round.
  final bool roundScreen;

  /// A mouthpiece of the body's own (a glass dome's), not a cartridge's.
  final _VFrame? tipAt;

  /// How big its cartridges are (a dome's stand thin inside it).
  final double cart;
  final _Panel front, side, bottom;
  final bool round;

  /// A round body's light band (frame and radius).
  final (_VFrame, double)? ring;
}

/// A surface of revolution round [f]'s z: [prof] is (z, radius) from the
/// bottom up, [sx] and [sy] squash it.
void _vLathe(
  _Builder b,
  _VFrame f,
  List<(double, double)> prof,
  int sides,
  int slot, {
  double sx = 1,
  double sy = 1,
  bool capLo = true,
  bool capHi = true,
  _Project? paint,
  double tone = 0.4,
  bool knurl = false,
  bool checker = false,
  double round = 1,
}) => b.piece('prism', () {
  // (fewer sides when a wand is built leaner to fit the budget)
  sides = math.min(sides, _lathSides);
  // (round under 1: squarer, a superellipse, flat to the front and back)
  double sp(double c) =>
      round == 1 ? c : c.sign * math.pow(c.abs(), round).toDouble();
  Vector3 pt(double z, double r, double a) =>
      f.at(r * sx * sp(math.cos(a)), r * sy * sp(math.sin(a)), z);
  double ang(num k) => (k + 0.5) * 2 * math.pi / sides;
  // (A fancy finish needs more rings to show its pattern.)
  final fancy = _fancy != 0 && slot == _fancyOn;
  if (fancy && _lean < 5) {
    prof = [
      for (var i = 0; i < prof.length; i++) ...[
        if (i > 0)
          for (final t in const [1 / 3, 2 / 3])
            (
              prof[i - 1].$1 + (prof[i].$1 - prof[i - 1].$1) * t,
              prof[i - 1].$2 + (prof[i].$2 - prof[i - 1].$2) * t,
            ),
        prof[i],
      ],
    ];
  }
  for (var i = 0; i + 1 < prof.length; i++) {
    final (z0, r0) = prof[i];
    final (z1, r1) = prof[i + 1];
    final dz = z1 - z0, dr = r1 - r0;
    for (var k = 0; k < sides; k++) {
      final a0 = ang(k), a1 = ang(k + 1), am = ang(k + 0.5);
      final pts = [
        pt(z0, r0, a0),
        pt(z0, r0, a1),
        pt(z1, r1, a1),
        pt(z1, r1, a0),
      ];
      final mid = (pts[0] + pts[1] + pts[2] + pts[3])..scale(0.25);
      final out =
          f.ex * (math.cos(am) * dz * sy) +
          f.ey * (math.sin(am) * dz * sx) +
          f.ez * (-dr * sx * sy);
      if (out.length2 < 1e-16) continue;
      out.normalize();
      final zr = prof.last.$1 - prof.first.$1;
      double tz(double z) => (z - prof.first.$1) / (zr == 0 ? 1 : zr);
      b.face(
        pts,
        slot,
        strip: fancy
            ? _fancyStrip([
                (tz(z0), a0),
                (tz(z0), a1),
                (tz(z1), a1),
                (tz(z1), a0),
              ])
            : null,
        inside: mid - out * 0.002,
        tone: knurl ? ((checker ? k + i : k).isEven ? 0.2 : 0.65) : tone,
        paint: paint,
      );
    }
  }
  final (zl, rl) = prof.first;
  final (zh, rh) = prof.last;
  if (capLo && rl > 1e-6) {
    b.face(
      [for (var k = 0; k < sides; k++) pt(zl, rl, ang(k))],
      slot,
      strip: fancy
          ? _fancyStrip([for (var k = 0; k < sides; k++) (0, ang(k))])
          : null,
      inside: f.at(0, 0, zl + 0.01),
      tone: tone + 0.15,
      paint: paint,
    );
  }
  if (capHi && rh > 1e-6) {
    b.face(
      [for (var k = 0; k < sides; k++) pt(zh, rh, ang(k))],
      slot,
      strip: fancy
          ? _fancyStrip([for (var k = 0; k < sides; k++) (1, ang(k))])
          : null,
      inside: f.at(0, 0, zh - 0.01),
      tone: tone - 0.1,
      paint: paint,
    );
  }
});

/// A convex outline [poly] (along, across) on [p], from [lo] to [hi] out
/// of it.
void _onPanel(
  _Builder b,
  _Panel p,
  List<(double, double)> poly,
  double lo,
  double hi,
  int slot, {
  double tone = 0.4,
  _Project? paint,
}) => b.prism(
  poly,
  // (It stands on the surface, not sunk into it: a foot inside a body
  // sorts through it.)
  math.max(lo, 0.0),
  hi,
  (a, c, d) => p.at(a, c, d),
  slot,
  tone: tone,
  paint: paint,
  // (Its foot lies in the surface it stands on: never seen.)
  capLo: false,
);

List<(double, double)> _rect(double a, double b) => [
  (-a, -b),
  (a, -b),
  (a, b),
  (-a, b),
];

/// A rounded rectangle (half sizes [a], [b], corners of radius [r]).
List<(double, double)> _roundRect(double a, double b, double r, [int seg = 3]) {
  r = math.min(r, math.min(a, b) * 0.95);
  final out = <(double, double)>[];
  for (final (cx, cy, from) in [
    (a - r, b - r, 0.0),
    (-a + r, b - r, 0.5),
    (-a + r, -b + r, 1.0),
    (a - r, -b + r, 1.5),
  ]) {
    for (var k = 0; k <= seg; k++) {
      final t = (from + 0.5 * k / seg) * math.pi;
      out.add((cx + r * math.cos(t), cy + r * math.sin(t)));
    }
  }
  return out;
}

List<(double, double)> _ngon(int n, double r, [double turn = 0]) => [
  for (var k = 0; k < n; k++)
    (
      r * math.cos(turn + k * 2 * math.pi / n),
      r * math.sin(turn + k * 2 * math.pi / n),
    ),
];

/// How far toward the wrist (metres, +y from the grip) a body held flat
/// across the fist may reach before it would go into the fore arm.
const _wristClear = 0.021;

/// The most triangles a vape wand is built with, whatever its parts: a
/// wand that would have more is built leaner ([_lean]) until it fits.
const vapeTriangleBudget = 800;

/// How much leaner the wand being built is (0: as designed). Each step
/// keeps the ones before it:
///  1. the second and third cartridges with fewer sides, their insides
///     plain liquid;
///  2. those two bare glass (no liquid, no post, no skull's face, no
///     capsule's cap or flask's side necks), fewer sides still;
///  3. every cartridge with at most 8 sides (ribbed glass smooth), its
///     insides plain liquid;
///  4. the body's vents, knurled rings and knurled cap left off, and a
///     see-through body's insides;
///  5. on: every round part with fewer sides, a step at a time, and from
///     7 the second and third cartridges plain tubes.
var _lean = 0;
const _leanMost = 9;

/// The most sides any round part has at the current [_lean].
int get _lathSides => switch (_lean) {
  <= 4 => 99,
  5 => 8,
  6 => 6,
  7 => 5,
  _ => 4,
};

/// The most sides cartridge [i] (0: the first) has at the current
/// [_lean].
int _cartSides(int i) {
  var n = _lean >= 3 ? 8 : 99;
  if (_lean >= 5) n = 6;
  if (i > 0 && _lean >= 1) n = math.min(n, _lean >= 2 ? 5 : 6);
  return n;
}

/// Cartridge [i]'s inside [inside] at the current [_lean]: bubbles, beads
/// and a flower become plain liquid when it is built leaner.
int _plainInside(int i, int inside) {
  final plain = _lean >= 3 || (i > 0 && _lean >= 1);
  return plain && (inside == 2 || inside == 3 || inside == 5) ? 0 : inside;
}

/// [d] with the body's own small details off, from [_lean] 4.
WeaponDesign _leaner(WeaponDesign d) => _lean < 4
    ? d
    : WeaponDesign(d.type, d.colourway, d.name, d.parts, {
        ...d.options,
        'body.vents': 0,
        'body.rings': 0,
        'body.cap': 0,
      });

/// Builds the vape wand [d] into [b], as lean as it must be to stay in
/// [vapeTriangleBudget] (a dry build counts first).
(_Paint?, bool, WeaponColors) _buildVape(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  var lean = 0;
  try {
    late Mesh dry;
    for (; ; lean++) {
      _lean = lean;
      final by = _Builder()
        ..design = b.design
        ..zones = b.zones;
      _buildVapeAt(by, _leaner(d), colors);
      dry = by.build();
      if (lean == _leanMost) break;
      if (dry.indices.length ~/ 3 <= vapeTriangleBudget) break;
    }
    late (_Paint?, bool, WeaponColors) out;
    final (seat, slid) = _cupSeat(dry);
    b
      ..slid = slid
      ..with_(() => out = _buildVapeAt(b, _leaner(d), colors), warp: seat);
    return out;
  } finally {
    _lean = 0;
  }
}

/// How far a wand is turned back in the hand from the slant a sword's
/// grip has there ([swordSeat], how whatever is on a figure's `grip_R` is
/// turned): all of it, so the wand runs straight along the cup hand's C,
/// lying in it from the little finger to the first.
const _cupTurn = swordSeat;

/// The most (degrees) a wand is leant over in the cup hand to stand off
/// the arm.
const _cupLeanMost = 60;

/// The furthest (metres, for a hand 10.5 cm wide) a wand's mouthpiece is
/// from the point a fist closes round: a longer one is held that much
/// further up its body, not by its lower end, or no arm is long enough to
/// bring it to the lips but stretched out straight along it.
const _tipMost = 0.34;

/// How far out of the palm the wrist and the sleeve reach at height [y]
/// (metres from the point a fist closes round, +y up the arm, for a hand
/// 10.5 cm wide), a little room kept: a wand tall enough to stand up
/// beside them stays outside this.
double _armSide(double y) => y < 0.08
    ? double.negativeInfinity
    : math.min(0.034, 0.022 + (y - 0.08) * 0.55);

/// Lays the wand built as [m] (about the point a fist closes round) in
/// the cup hand: turned to run along the C ([_cupTurn]), then down and in
/// as far as it goes, until it lies on two of the C's faces (the palm,
/// the fingers, the tips: [cupInside]) and stands through none of them,
/// whatever its body's thickness; one longer than [_tipMost] is slid along
/// it. So on a figure's `grip_R` a slim pen and a big box both sit in the
/// cup, in the creator, in every clip and in a game. With it, how far it
/// was slid along itself ([WeaponModel.slid]).
(Vector3 Function(Vector3), double) _cupSeat(Mesh m) {
  Vector3 turned(Vector3 p, double a) {
    final c = math.cos(a), s = math.sin(a);
    return Vector3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
  }

  var up = 0.0;
  for (var i = 0; i + 2 < m.positions.length; i += 3) {
    final p = Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]);
    up = math.max(up, turned(p, swordSeat - _cupTurn).z - _tipMost);
  }

  // What of it is between the hand's edges, seen along the C.
  const wide = 0.105 * 0.54;
  // (and between the sleeve's edges)
  const armWide = 0.065;
  final beside = <(double, double)>[];
  final pts = <(double, double)>[];
  Vector3 at(int c) {
    final i = m.indices[c] * 3;
    return turned(
      Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
      swordSeat - _cupTurn,
    )..z -= up;
  }

  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    for (var k = 0; k < 3; k++) {
      final a = at(t + k), e = at(t + (k + 1) % 3);
      if (a.z.abs() <= wide) pts.add((a.x, a.y));
      if (a.z.abs() <= armWide) beside.add((a.x, a.y));
      for (final (z, to) in [
        (-wide, pts),
        (wide, pts),
        (-armWide, beside),
        (armWide, beside),
      ]) {
        if ((a.z - z) * (e.z - z) >= 0) continue;
        final p = a + (e - a) * ((z - a.z) / (e.z - a.z));
        to.add((p.x, p.y));
      }
    }
  }
  // (standing up beside the wrist and the sleeve, it stays off them:
  // moved out along the finger tips, and leant over about its own length
  // when that keeps it deeper in the C)
  var best = (cost: double.infinity, lean: 0.0, x: 0.0, y: 0.0);
  for (var deg = 0; deg <= _cupLeanMost; deg += 2) {
    final lean = deg * math.pi / 180;
    final c = math.cos(lean), s = math.sin(lean);
    List<(double, double)> leant(List<(double, double)> of) => [
      for (final (x, y) in of) (x * c + y * s, y * c - x * s),
    ];
    final (dx, dy, out) = cupRestOff(leant(pts), leant(beside), _armSide);
    final cost = out + deg * 0.0001;
    if (cost < best.cost) best = (cost: cost, lean: lean, x: dx, y: dy);
    if (out == 0) break;
  }
  final c = math.cos(best.lean), s = math.sin(best.lean);
  return (
    (p) {
      final q = turned(p, swordSeat - _cupTurn)..z -= up;
      return turned(
        Vector3(q.x * c + q.y * s + best.x, q.y * c - q.x * s + best.y, q.z),
        -swordSeat,
      );
    },
    up,
  );
}

/// How a body sits in the fist (the fist closes round z at the origin,
/// about 5.5 cm either way along it; +z is out of its top, the thumb's
/// side; +y is toward the wrist): where each of its points goes from
/// where the body is made. A short, wide body made about the origin
/// (a box mod, a pebble, a cup, a dome, a guitar, a flip-top) would be
/// all but out of sight in the fist, only its cartridge showing: it is
/// held by its lower end instead, as an all-in-one is ([_vapeAio]), the
/// rest of it and the mouthpiece up out of the top of the fist. A
/// sideways box mod is made lying along the hand, its mouthpiece
/// pointing along the fore arm (no arm can bring that to the lips with
/// a straight wrist): it is stood on its end in the fist, so its
/// mouthpiece comes out of the top of the fist too.
Vector3 Function(Vector3) _vapeSeat(String body) => switch (body) {
  'boxRound' || 'boxSharp' || 'twinBox' || 'dome' => (p) => p..z += 0.045,
  'pebble' || 'cup' => (p) => p..z += 0.042,
  'guitar' => (p) => p..z += 0.07,
  'flip' => (p) => p..z += 0.03,
  // (what was toward the finger tips, -y, is up: +z)
  'boxSide' => (p) => p..setValues(p.x, p.z, 0.035 - p.y),
  _ => (p) => p,
};

(_Paint?, bool, WeaponColors) _buildVapeAt(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  final body = d.partAt(WeaponSlot.body)!;
  final cart = d.partAt(WeaponSlot.cart)!;
  final tip = d.partAt(WeaponSlot.tip)!;
  final buttons = d.partAt(WeaponSlot.buttons)!;
  final port = d.partAt(WeaponSlot.port)!;
  final screen = d.partAt(WeaponSlot.screen)!;
  final trim = d.partAt(WeaponSlot.trim)!;
  final bo = _Opts(d, WeaponSlot.body, body);
  final co = _Opts(d, WeaponSlot.cart, cart);
  final finish = bo.i('finish');
  final mat = bo.material();
  final bodySlot = b.zones['body']?[_main] ?? mat;
  final clearBody = bodySlot != null && _clearOf(bodySlot) != null;
  final count = co.i('count').clamp(1, 3);
  final size = bo['size'];
  // A body held flat across the fist (a guitar, a flip-top) reaches out
  // either side of it, toward the wrist too, and so does a round one
  // grown fat (a slim pen, its knurled rings the widest; a pebble): made
  // big, it sits off the wrist's side, its edge that way kept where a
  // small one's is.
  final towardWrist = switch (body.id) {
    'guitar' => 0.018 * bo['width'],
    'flip' => 0.0192 * bo['width'],
    'pen' => 0.0115 * 1.07 * bo['width'],
    'pebble' => 0.028 * bo['width'],
    'pill' => 0.02 * bo['width'],
    'tallSquare' => 0.017 * bo['width'],
    'pod' => 0.016 * bo['width'],
    _ => null,
  };
  final offWrist = towardWrist == null
      ? 0.0
      : math.max(0.0, towardWrist * size - _wristClear);
  final glassAt = co.i('glass').clamp(0, _glassIds.length - 1);
  final tint = clearTint(_glassIds[glassAt])!;
  final glassSlot = _clearBase + clearTints.indexOf(tint);
  final oil = (glass: glassSlot, fill: co['fill']);
  final decal = co.i('decal'), crack = co.i('crack');
  final surface = co.i('surface');
  final show = screen.id == 'none'
      ? -1
      : _Opts(d, WeaponSlot.screen, screen).i('show');

  final seat = _vapeSeat(body.id);
  late _VBody frame;
  b.with_(
    () {
      // The body, its pattern painted when it has one (a see-through body
      // shows its insides instead).
      final pattern = !clearBody && finish >= 2;
      b.with_(
        () => b.tagged(
          WeaponSlot.body,
          () => frame = _vapeBody(
            b,
            body.id,
            bo,
            count,
            pattern,
            clearBody && _lean < 4,
            oil,
          ),
        ),
        remap: _as(_main, mat),
      );
      // The cartridges.
      final cr = 0.0085 * co['width'] * frame.cart;
      final glassLen = 0.04 * co['length'] * frame.cart * frame.cartLen;
      final to = _Opts(d, WeaponSlot.tip, tip);
      void mouthpiece(_VFrame at, double r, [double? capR]) => b.with_(
        () => b.tagged(
          WeaponSlot.tip,
          () => _withFancy(
            to.i('finish'),
            _wrap,
            () => _vapeTip(
              b,
              at,
              tip.id,
              r,
              to['length'],
              to['width'],
              capR ?? r,
            ),
          ),
        ),
        remap: _as(_wrap, to.material() ?? _tipOwn(tip.id)),
      );
      // (An all-in-one's first slot is its own window: the mounts carry
      // the rest.)
      final skip = frame.ownCart ? 1 : 0;
      for (final (i, (f, hasTip)) in frame.mounts.indexed) {
        if (i + skip >= count) break;
        late _VFrame top;
        b.with_(
          () => _withFancy(
            co.i('metalFinish'),
            _metal,
            () => b.tagged(
              WeaponSlot.cart,
              () => top = _vapeCart(
                b,
                f,
                i + skip > 0 && _lean >= 7 ? 'tube' : cart.id,
                cr,
                glassLen,
                co['fill'],
                glassSlot,
                decal > 0 || crack > 0 || surface == 3,
                closed: !hasTip,
                surface: surface,
                inside: _plainInside(i + skip, co.i('inside')),
                cap: _cartSides(i + skip),
                bare: i + skip > 0 && _lean >= 2,
              ),
            ),
          ),
          remap: _as(_metal, co.material()),
        );
        if (hasTip) {
          // (The collar on its top is as wide as the glass, or wider.)
          final id = i + skip > 0 && _lean >= 7 ? 'tube' : cart.id;
          mouthpiece(top, cr, cr * _cartRim(id));
        }
      }
      final own = frame.tipAt;
      if (own != null) mouthpiece(own, 0.0085 * co['width']);
      final straw = frame.straw;
      if (straw != null) {
        b.with_(
          () => b.tagged(
            WeaponSlot.tip,
            () => _vapeStraw(b, straw, to['length'], to['width']),
          ),
          remap: _as(_wrap, to.material()),
        );
      }
      // Screen, buttons, port and details on the panels, sorted a little
      // out from the body they sit on.
      final fr = frame.front;
      final so = show < 0 ? null : _Opts(d, WeaponSlot.screen, screen);
      var screenLo = fr.hu * 0.9;
      if (so != null) {
        final large = screen.id == 'large';
        final round = frame.roundScreen;
        var w = large ? fr.hv * 0.92 : math.min(fr.hv * 0.8, 0.008);
        var h = math.min(
          large ? fr.hu * 0.45 : fr.hu * 0.28,
          w * (large ? 1.5 : 1.1),
        );
        if (round) w = h = math.min(fr.hv, fr.hu) * (large ? 0.7 : 0.45);
        final at = fr.hu * 0.88 - h;
        screenLo = at - h;
        b.with_(
          () => b.tagged(
            WeaponSlot.screen,
            () => round
                ? _vapeRoundScreen(b, fr, at, w)
                : _vapeScreen(b, fr, at, w, h),
            lift: (fr.n, 0.012),
          ),
          remap: _as(_wrap, so.material()),
        );
      }
      final uo = _Opts(d, WeaponSlot.buttons, buttons);
      final onSide = uo.i('place') == 1;
      b.with_(
        () => b.tagged(
          WeaponSlot.buttons,
          () => _vapeButtonRow(
            b,
            onSide ? frame.side : fr,
            buttons.id,
            uo['size'],
            uo.i('count'),
            onSide ? fr.hu * 0.5 : screenLo - 0.002,
          ),
          lift: ((onSide ? frame.side : fr).n, 0.012),
        ),
        remap: _as(_wrap, uo.material()),
      );
      final po = _Opts(d, WeaponSlot.port, port);
      final portPanel = po.i('place') == 1
          ? _Panel(
              frame.side.at(-frame.side.hu * 0.85, 0, 0),
              frame.side.n,
              frame.side.u,
              frame.side.v,
              0.004,
              0.003,
            )
          : frame.bottom;
      b.with_(
        () => b.tagged(
          WeaponSlot.port,
          () => _vapePort(b, portPanel, port.id),
          lift: (portPanel.n, 0.01),
        ),
        remap: _as(_metal, po.material()),
      );
      if (trim.id != 'none') {
        final ro = _Opts(d, WeaponSlot.trim, trim);
        b.with_(
          () => b.tagged(
            WeaponSlot.trim,
            () => _vapeTrim(b, frame, trim.id),
            lift: (null, 0.01),
          ),
          remap: _as(trim.id == 'screws' ? _metal : _gem, ro.material()),
        );
      }
    },
    warp: (p) => seat(p)
      ..scale(size)
      ..y -= offWrist,
  );

  final pc = mat == null
      ? colors
      : _recolor(colors, main: _slotColor(colors, mat));
  return (
    (x, y, c) => _vapePaint(
      x,
      y,
      c,
      finish,
      surface == 3 ? -1 : decal,
      crack,
      tint,
      show,
    ),
    false,
    pc,
  );
}

// ---- the bodies

/// Where on the painted face a body point shows (the top half).
_Project _bodyProject(double hw, double z0, double z1, {bool alongY = false}) =>
    (p) {
      final t = alongY ? p.y : p.z;
      final s = alongY ? p.z : p.y;
      return (
        ((s + p.x * 0.6) / hw * 0.9).clamp(-0.97, 0.97),
        0.06 + 0.9 * ((t - z0) / (z1 - z0)).clamp(0.0, 1.0),
      );
    };

_VBody _vapeBody(
  _Builder b,
  String id,
  _Opts o,
  int count,
  bool pattern,
  bool clear,
  _Oil oil,
) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ez = Vector3(0, 0, 1), ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0);
  _VFrame axis(double x, double y, double z) =>
      _VFrame(Vector3(x, y, z), ex, ey, ez);
  switch (id) {
    case 'pen':
    case 'pebble':
      final pen = id == 'pen';
      final z0 = (pen ? -0.06 : -0.055) * len, z1 = (pen ? 0.09 : 0.07) * len;
      final rm = (pen ? 0.0115 : 0.028) * wid;
      final sx = pen ? 1.0 : 0.55;
      final f = axis(0, 0, 0);
      final paint = pattern ? _bodyProject(rm, z0, z1) : null;
      final List<(double, double)> prof;
      double rAt(double z) => rm;
      var capH = 0.0;
      // (A pen's knurled rings: the body stops at each and goes on past
      // it, never under it: a ring sunk into the body cuts through it.)
      final gaps = <(double, double)>[];
      if (pen) {
        capH = 0.012 * len;
        prof = [(z0 + capH, rm), (z1 - 0.003, rm), (z1, rm * 0.86)];
        // The end cap.
        final cap = o.i('cap');
        _vLathe(
          b,
          f,
          cap == 1
              ? [
                  (z0, rm * 0.25),
                  (z0 + 0.003, rm * 0.75),
                  (z0 + capH * 0.6, rm * 0.98),
                  (z0 + capH, rm * 0.98),
                ]
              : [
                  (z0, rm * 0.85),
                  (z0 + 0.002, rm * 1.0),
                  (z0 + capH, rm * 1.0),
                ],
          12,
          _metal,
          capHi: false,
          knurl: cap == 2,
        );
        // Knurled rings round the grip.
        final rings = o.i('rings');
        for (var k = 0; k < rings; k++) {
          final zr = z0 + capH + 0.01 + k * 0.012 * len;
          if (zr + 0.006 > z1 - 0.03) break;
          gaps.add((zr, zr + 0.006));
          _vLathe(
            b,
            f,
            [
              (zr, rm),
              (zr + 0.0005, rm * 1.07),
              (zr + 0.0055, rm * 1.07),
              (zr + 0.006, rm),
            ],
            12,
            _metal,
            capLo: false,
            capHi: false,
            knurl: true,
          );
        }
      } else {
        prof = [
          for (final (t, k) in const [
            (0.0, 0.5),
            (0.05, 0.82),
            (0.2, 1.0),
            (0.42, 0.97),
            (0.65, 0.78),
            (0.85, 0.52),
            (1.0, 0.4),
          ])
            (z0 + (z1 - z0) * t, rm * k),
        ];
      }
      if (gaps.isEmpty) {
        _vLathe(b, f, prof, 12, _main, sx: sx, paint: paint);
      } else {
        var from = prof.first;
        for (final (lo, hi) in gaps) {
          _vLathe(
            b,
            f,
            [from, (lo, rm)],
            12,
            _main,
            sx: sx,
            paint: paint,
            capLo: from == prof.first,
            capHi: false,
          );
          from = (hi, rm);
        }
        _vLathe(
          b,
          f,
          [from, ...prof.skip(1)],
          12,
          _main,
          sx: sx,
          paint: paint,
          capLo: false,
        );
      }
      final top = prof.last.$2;
      if (clear) {
        _vapeInsides(b, f, z0 + capH + 0.004, z1 - 0.004, rm * sx * 0.8);
      }
      // Vent holes round the top.
      final zv = z1 - 0.01 * len;
      final rv = pen ? rm : rm * 0.62;
      for (var k = 0; k < vents; k++) {
        final a = (k - (vents - 1) / 2) * 0.45 + math.pi;
        final n = Vector3(math.cos(a), math.sin(a), 0);
        final p = _Panel(
          Vector3(rv * sx * math.cos(a), rv * math.sin(a), zv),
          n,
          ez,
          Vector3(-math.sin(a), math.cos(a), 0),
          0,
          0,
        );
        _onPanel(b, p, _rect(0.0028, 0.0008), -0.0004, 0.0003, _black);
      }
      final zf = pen ? z1 - 0.032 * len : z0 + (z1 - z0) * 0.3;
      final hv = pen ? rm * 0.6 : rm * 0.45;
      // (A pen's flat face lies on the twelve-sided body's ridge, not
      // sunk into its facets.)
      final xf = pen ? rm : sx * rm * 0.9;
      final hu = pen ? 0.026 * len : (z1 - z0) * 0.22;
      // (A pebble's extra cartridges hang at its sides; a pen's too.)
      final side = pen ? rm : rm * 0.75;
      final cr = 0.0085 * 1.2;
      return _VBody(
        mounts: [
          (axis(0, 0, z1), true),
          (axis(0, side + cr, z1 - 0.06 * len), false),
          (axis(0, -side - cr, z1 - 0.06 * len), false),
        ],
        front: _Panel(Vector3(xf, 0, zf), ex, ez, ey, hu, hv),
        side: _Panel(
          Vector3(0, rAt(zf) * (pen ? 1 : 0.9), zf),
          ey,
          ez,
          -ex,
          hu,
          hv,
        ),
        bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, rm * 0.5, rm * 0.5),
        round: true,
        ring: (axis(0, 0, z1 - 0.006 * len), pen ? rm : top * 1.0),
      );
    case 'stick':
    case 'boxRound':
    case 'boxSharp':
    case 'twinBox':
      final stick = id == 'stick', twin = id == 'twinBox';
      final z0 = (stick ? -0.06 : -0.06) * len;
      final z1 = (stick ? 0.09 : 0.072) * len;
      final hx =
          (stick
              ? 0.0115
              : twin
              ? 0.016
              : 0.0135) *
          wid;
      final hy = stick
          ? hx
          : twin
          ? math.max(0.024, count * 0.0115 + 0.004) * wid
          : 0.026 * wid;
      final poly = switch (id) {
        'boxRound' => _roundRect(hx, hy, hx * 0.8),
        'stick' => _roundRect(hx, hy, hx * 0.3, 1),
        _ => _roundRect(hx, hy, 0.002, 1),
      };
      b.prism(
        poly,
        z0,
        z1,
        (x, y, z) => Vector3(x, y, z),
        _main,
        paint: pattern ? _bodyProject(hy + hx * 0.6, z0, z1) : null,
      );
      var top = z1;
      if (twin) {
        // A raised plate the cartridges stand on.
        b.prism(
          _roundRect(hx * 0.85, hy * 0.94, 0.002, 1),
          z1,
          z1 + 0.004,
          (x, y, z) => Vector3(x, y, z),
          _metal,
          capLo: false,
        );
        top = z1 + 0.004;
      }
      if (clear) {
        final cells = hy > 0.02 ? 2 : 1;
        for (var k = 0; k < cells; k++) {
          final y = cells == 1 ? 0.0 : (k == 0 ? -1 : 1) * hy * 0.45;
          _vapeInsides(
            b,
            axis(-hx * 0.15, y, 0),
            z0 + 0.005,
            z1 - 0.02,
            math.min(hx * 0.7, hy * 0.42),
            board: k == 0,
          );
        }
      }
      final hu = (z1 - z0) * (stick ? 0.18 : 0.3);
      final zf = stick ? z1 - 0.032 * len : z1 - hu - 0.008;
      // Vents in a row high on the side.
      final sideP = _Panel(Vector3(0, hy, zf), ey, ez, -ex, hu, hx * 0.8);
      for (var k = 0; k < vents; k++) {
        final p = _Panel(
          sideP.at(sideP.hu * 0.9 - k * 0.0035, 0, 0),
          ey,
          ez,
          -ex,
          0,
          0,
        );
        _onPanel(b, p, _rect(0.0008, hx * 0.5), -0.0004, 0.0003, _black);
      }
      final cr = 0.0085 * 1.2;
      final mounts = <(_VFrame, bool)>[];
      if (twin) {
        for (var k = 0; k < count; k++) {
          mounts.add((axis(0, (k - (count - 1) / 2) * 0.023 * wid, top), true));
        }
      } else {
        mounts.addAll([
          (axis(0, 0, top), true),
          (axis(0, hy + cr, z1 - 0.065 * len), false),
          (axis(0, -hy - cr, z1 - 0.065 * len), false),
        ]);
      }
      return _VBody(
        mounts: mounts,
        front: _Panel(Vector3(hx, 0, zf), ex, ez, ey, hu, hy * 0.8),
        side: sideP,
        bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, hy * 0.5, hx * 0.5),
        round: false,
      );
    case 'saber':
      // A ribbed metal hilt (held), an emitter, and a tall tube glowing
      // in the glow colour; the cartridge stands on its top.
      final z0 = -0.065 * len, z1 = 0.05 * len, top = 0.2 * len;
      final r = 0.0125 * wid;
      final f = axis(0, 0, 0);
      _vLathe(
        b,
        f,
        [(z0, r * 0.9), (z0 + 0.004, r * 1.05), (z0 + 0.012, r * 1.05)],
        12,
        _metal,
      );
      _vLathe(
        b,
        f,
        [(z0 + 0.012, r), (z1, r)],
        12,
        _main,
        knurl: !pattern,
        paint: pattern ? _bodyProject(r, z0, z1) : null,
        capLo: false,
      );
      _vLathe(
        b,
        f,
        [(z1, r * 1.1), (z1 + 0.012, r * 1.25), (z1 + 0.016, r * 1.0)],
        12,
        _metal,
      );
      _vLathe(
        b,
        f,
        [(z1 + 0.016, r * 0.8), (top - 0.004, r * 0.8), (top, r * 0.6)],
        10,
        _gem,
        tone: 0.15,
        capLo: false,
      );
      return _VBody(
        mounts: [
          (axis(0, 0, top), true),
          (axis(0, r * 1.9, z1 - 0.06 * len), false),
          (axis(0, -r * 1.9, z1 - 0.06 * len), false),
        ],
        front: _Panel(
          Vector3(r * 0.97, 0, z1 - 0.022),
          ex,
          ez,
          ey,
          0.018,
          r * 0.5,
        ),
        side: _Panel(Vector3(0, r, z1 - 0.022), ey, ez, -ex, 0.018, r * 0.5),
        bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, r * 0.5, r * 0.5),
        round: true,
        ring: (axis(0, 0, z1 + 0.008), r * 1.2),
      );
    case 'dome':
      // A short battery base (held) under a tall glass dome; thin
      // cartridges stand inside it, the mouthpiece on the dome's top.
      final z0 = -0.06 * len, z1 = 0.05 * len;
      final r = 0.024 * wid;
      final f = axis(0, 0, 0);
      _vLathe(
        b,
        f,
        [(z0, r * 0.9), (z0 + 0.004, r), (z1 - 0.004, r), (z1, r * 0.94)],
        12,
        _main,
        paint: pattern ? _bodyProject(r, z0, z1) : null,
      );
      if (clear) _vapeInsides(b, f, z0 + 0.004, z1 - 0.004, r * 0.6);
      final top = z1 + 0.15 * len;
      _vLathe(
        b,
        f,
        [(z1, r * 0.96), (z1 + 0.003, r * 1.0), (z1 + 0.009, r * 1.0)],
        12,
        _metal,
        capLo: false,
      );
      _vLathe(
        b,
        f,
        [
          (z1 + 0.009, r * 0.92),
          (top - 0.02, r * 0.92),
          (top - 0.006, r * 0.7),
          (top, r * 0.35),
        ],
        12,
        _clearBase + 7,
        capLo: false,
        capHi: false,
      );
      _vLathe(
        b,
        f,
        [(top - 0.001, r * 0.38), (top + 0.004, r * 0.38)],
        10,
        _metal,
        capLo: false,
      );
      return _VBody(
        mounts: [
          for (var k = 0; k < 3; k++)
            (
              axis(
                r * 0.45 * math.cos(k * 2.1 + 0.4),
                r * 0.45 * math.sin(k * 2.1 + 0.4),
                z1 + 0.009,
              ),
              false,
            ),
        ],
        tipAt: axis(0, 0, top + 0.004),
        cart: 0.6,
        front: _Panel(
          Vector3(r * 0.92, 0, (z0 + z1) / 2),
          ex,
          ez,
          ey,
          (z1 - z0) * 0.4,
          r * 0.4,
        ),
        side: _Panel(
          Vector3(0, r * 0.92, (z0 + z1) / 2),
          ey,
          ez,
          -ex,
          (z1 - z0) * 0.4,
          r * 0.4,
        ),
        bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, r * 0.5, r * 0.5),
        round: true,
        ring: (axis(0, 0, z0 + 0.008), r),
      );
    case 'cup':
      return _vapeCup(b, o, pattern, clear);
    case 'banana':
      return _vapeBanana(b, o, pattern);
    case 'guitar':
      return _vapeGuitar(b, o, pattern);
    case 'boxSide':
      return _vapeSideBox(b, o, count, pattern, clear);
    case 'flip':
      return _vapeFlip(b, o, pattern, clear);
    case 'pill' || 'tallSquare' || 'slimFlat' || 'pod':
      return _vapeAio(b, id, o, pattern, clear, oil);
    default:
      return _vapeRayGun(b, o, count, pattern, clear);
  }
}

_VFrame _vAxis(double x, double y, double z) => _VFrame(
  Vector3(x, y, z),
  Vector3(1, 0, 0),
  Vector3(0, 1, 0),
  Vector3(0, 0, 1),
);

/// A cup held round its middle: a dome lid of clear plastic on top with
/// the cartridges standing small inside it, and a bendy straw out of the
/// lid's top for a mouthpiece.
_VBody _vapeCup(_Builder b, _Opts o, bool pattern, bool clear) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
  final z0 = -0.055 * len, z1 = 0.058 * len;
  final rb = 0.019 * wid, rt = 0.023 * wid;
  double rAt(double z) => rb + (rt - rb) * (z - z0) / (z1 - z0);
  final f = _vAxis(0, 0, 0);
  _vLathe(
    b,
    f,
    [(z0, rb * 0.92), (z0 + 0.003, rb), (z1, rt)],
    12,
    _main,
    paint: pattern ? _bodyProject(rt, z0, z1) : null,
  );
  if (clear) _vapeInsides(b, f, z0 + 0.004, z1 - 0.006, rb * 0.6);
  // The lid's rim and the clear dome.
  final lid = z1 + 0.004;
  _vLathe(
    b,
    f,
    [(z1 - 0.001, rt * 1.0), (z1, rt * 1.06), (lid, rt * 1.06)],
    12,
    _second,
    capLo: false,
  );
  final dome = clearTints.indexOf(clearTint('plastic.clear')!) + _clearBase;
  final top = lid + 0.028 * len;
  _vLathe(
    b,
    f,
    [
      (lid, rt * 0.98),
      (lid + 0.008 * len, rt * 0.92),
      (lid + 0.018 * len, rt * 0.66),
      (top, rt * 0.2),
    ],
    10,
    dome,
    capLo: false,
  );
  // Little vents round the cup's top: a ring of dark slits.
  for (var k = 0; k < vents; k++) {
    final a = (k - (vents - 1) / 2) * 0.4 + math.pi;
    final n = Vector3(math.cos(a), math.sin(a), 0);
    final z = z1 - 0.012 * len;
    _onPanel(
      b,
      _Panel(n * (rAt(z) * 0.97) + ez * z, n, ez, Vector3(-n.y, n.x, 0), 0, 0),
      _rect(0.0028, 0.0008),
      -0.0004,
      0.0003,
      _black,
    );
  }
  final zf = (z0 + z1) / 2 + 0.006;
  final hu = (z1 - z0) * 0.3;
  final rf = rAt(zf) * math.cos(math.pi / 12);
  return _VBody(
    mounts: [
      for (final (x, y) in const [(0.0, 0.0), (-0.45, 0.5), (-0.45, -0.5)])
        (_vAxis(x * rt, y * rt, lid), false),
    ],
    cart: 0.42,
    straw: _vAxis(0, 0, top - 0.002),
    front: _Panel(Vector3(rf, 0, zf), ex, ez, ey, hu, rf * 0.45),
    side: _Panel(Vector3(0, rf, zf), ey, ez, -ex, hu, rf * 0.45),
    bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, rb * 0.5, rb * 0.5),
    round: true,
    ring: (_vAxis(0, 0, z1 - 0.006 * len), rAt(z1 - 0.006 * len)),
  );
}

/// A banana held round its middle, bowed (its middle out to the front,
/// its ends back), five-sided as a real one; a dark nub at the bottom,
/// the cartridge on its narrow stalk at the top.
_VBody _vapeBanana(_Builder b, _Opts o, bool pattern) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ey = Vector3(0, 1, 0);
  final total = 0.17 * len, bend = 1.1;
  final rr = total / bend;
  final rm = 0.0145 * wid;
  // Along it, s from -0.5 (the bottom) to 0.5 (the stalk).
  double th(double s) => s * bend;
  Vector3 spine(double s) =>
      Vector3(rr * math.cos(th(s)) - rr, 0, rr * math.sin(th(s)));
  Vector3 tangent(double s) => Vector3(-math.sin(th(s)), 0, math.cos(th(s)));
  Vector3 out(double s) => Vector3(math.cos(th(s)), 0, math.sin(th(s)));
  _VFrame at(double s) => _VFrame(spine(s), out(s), ey, tangent(s));
  const stations = [
    (-0.5, 0.22),
    (-0.47, 0.62),
    (-0.38, 0.9),
    (-0.18, 1.0),
    (0.08, 1.0),
    (0.27, 0.9),
    (0.38, 0.68),
    (0.44, 0.55),
    (0.5, 0.55),
  ];
  final zLo = spine(-0.5).z, zHi = spine(0.5).z;
  final paint = pattern ? _bodyProject(rm, zLo, zHi) : null;
  for (var k = 0; k + 1 < stations.length; k++) {
    final (s0, k0) = stations[k];
    final (s1, k1) = stations[k + 1];
    // (Each stretch its own short lathe on the bend: the nub dark.)
    final f0 = at(s0), f1 = at(s1);
    _vSweep(
      b,
      f0,
      f1,
      rm * k0,
      rm * k1,
      5,
      k == 0 ? _black : _main,
      paint: k == 0 ? null : paint,
      capLo: k == 0,
      capHi: k + 2 == stations.length,
    );
  }
  // Vent slits along the outer side near the stalk.
  for (var k = 0; k < vents; k++) {
    final s = 0.3 - k * 0.035;
    final f = at(s);
    final r = rm * 0.95 * math.cos(math.pi / 5);
    _onPanel(
      b,
      _Panel(f.o + f.ex * r, f.ex, f.ez, f.ey, 0, 0),
      _rect(0.0008, rm * 0.35),
      -0.0004,
      0.0003,
      _black,
    );
  }
  const sf = 0.1;
  final ff = at(sf);
  final face = rm * math.cos(math.pi / 5);
  // The faces either side of the outer one, a fifth of a turn round.
  final sideN =
      ff.ex * math.cos(2 * math.pi / 5) + ff.ey * math.sin(2 * math.pi / 5);
  final cr = 0.0085 * 1.2;
  final sm = at(0.22);
  return _VBody(
    mounts: [
      (at(0.5), true),
      (_VFrame(sm.o + ey * (rm + cr), sm.ex, sm.ey, sm.ez), false),
      (_VFrame(sm.o - ey * (rm + cr), sm.ex, sm.ey, sm.ez), false),
    ],
    front: _Panel(
      ff.o + ff.ex * face,
      ff.ex,
      ff.ez,
      ff.ey,
      0.018 * len,
      rm * 0.5,
    ),
    side: _Panel(
      ff.o + sideN * face,
      sideN,
      ff.ez,
      sideN.cross(ff.ez),
      0.016 * len,
      rm * 0.4,
    ),
    bottom: _Panel(
      spine(-0.5),
      -tangent(-0.5),
      ey,
      out(-0.5),
      rm * 0.2,
      rm * 0.2,
    ),
    round: false,
  );
}

/// A tube from frame [a] to frame [b] ([sides] round, radius [r0] to
/// [r1]), each end's ring across its own frame (a stretch of a bent
/// body).
void _vSweep(
  _Builder b,
  _VFrame a,
  _VFrame c,
  double r0,
  double r1,
  int sides,
  int slot, {
  _Project? paint,
  bool capLo = false,
  bool capHi = false,
}) => b.piece('prism', () {
  double ang(num k) => (k + 0.5) * 2 * math.pi / sides;
  Vector3 pt(_VFrame f, double r, num k) =>
      f.at(r * math.cos(ang(k)), r * math.sin(ang(k)), 0);
  final mid = (a.o + c.o)..scale(0.5);
  for (var k = 0; k < sides; k++) {
    b.face(
      [pt(a, r0, k), pt(a, r0, k + 1), pt(c, r1, k + 1), pt(c, r1, k)],
      slot,
      inside: mid,
      tone: 0.25 + 0.3 * (0.5 - 0.5 * math.cos(ang(k + 0.5))),
      paint: paint,
    );
  }
  if (capLo) {
    b.face(
      [for (var k = 0; k < sides; k++) pt(a, r0, k)],
      slot,
      inside: mid,
      tone: 0.5,
      paint: paint,
    );
  }
  if (capHi) {
    b.face(
      [for (var k = 0; k < sides; k++) pt(c, r1, k)],
      slot,
      inside: mid,
      tone: 0.3,
      paint: paint,
    );
  }
});

/// An electric guitar's body (held, flat across the fist): two bouts
/// and two horns, a speaker grille on the lower bout; the cartridge is
/// its long neck, the mouthpiece its head.
_VBody _vapeGuitar(_Builder b, _Opts o, bool pattern) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
  final hx = 0.0105 * wid;
  List<(double, double)> oval(
    double cy,
    double cz,
    double ry,
    double rz,
    int n, [
    double lean = 0,
  ]) => [
    for (var k = 0; k < n; k++)
      () {
        final a = (k + 0.5) * 2 * math.pi / n;
        final y = ry * math.cos(a), z = rz * math.sin(a);
        return (
          cy + y * math.cos(lean) - z * math.sin(lean),
          cz + y * math.sin(lean) + z * math.cos(lean),
        );
      }(),
  ];
  final lowZ = -0.022 * len, upZ = 0.012 * len;
  final lowRy = 0.027 * wid, lowRz = 0.03 * len;
  final z0 = lowZ - lowRz, z1 = 0.05 * len;
  final paint = pattern ? _bodyProject(lowRy + hx, z0, z1) : null;
  // (Set a little to the fist's far side, off the wrist.)
  final dy = -0.009 * wid;
  Vector3 at(double y, double z, double x) => Vector3(x, y + dy, z);
  // The lower bout, the narrower upper one, a long horn and a short one
  // either side of the neck. (Each piece a hair thinner than the one
  // under it: their faces never lie in one plane.)
  // (The outline is cut up into pieces that touch and never cross: the
  // lower bout up to where the two ovals are as wide as each other, the
  // upper one from there on, each horn from the line through where its
  // outline crosses the upper bout's; their faces against each other
  // left out.)
  final upRy = 0.02 * wid, upRz = 0.022 * len;
  var zlo = upZ - upRz, zhi = lowZ + lowRz;
  for (var i = 0; i < 40; i++) {
    final zm = (zlo + zhi) / 2;
    final w1 =
        lowRy * math.sqrt(math.max(0.0, 1 - math.pow((zm - lowZ) / lowRz, 2)));
    final w2 =
        upRy * math.sqrt(math.max(0.0, 1 - math.pow((zm - upZ) / upRz, 2)));
    if (w1 > w2) {
      zlo = zm;
    } else {
      zhi = zm;
    }
  }
  final zj = (zlo + zhi) / 2;
  final upper = oval(0, upZ, upRy, upRz, 10);
  void piece(
    List<(double, double)> poly,
    double th,
    double Function((double, double)) side,
  ) {
    final (cut, open) = _clipTo(poly, side);
    if (cut.length >= 3) {
      b.prism(cut, -th, th, at, _main, paint: paint, open: open);
    }
  }

  piece(oval(0, lowZ, lowRy, lowRz, 12), hx, (p) => p.$2 - zj);
  piece(upper, hx * 0.97, (p) => zj - p.$2);
  for (final (y, z, ry, rz, lean) in [
    (-0.016 * wid, 0.03 * len, 0.0065 * wid, 0.02 * len, 0.3),
    (0.015 * wid, 0.024 * len, 0.006 * wid, 0.013 * len, -0.3),
  ]) {
    final horn = oval(y, z, ry, rz, 8, lean);
    // The chord: where the horn's outline crosses the upper bout's.
    final hits = <(double, double)>[];
    for (var i = 0; i < horn.length; i++) {
      final a = horn[i], c = horn[(i + 1) % horn.length];
      for (var j = 0; j < upper.length; j++) {
        final d = upper[j], e = upper[(j + 1) % upper.length];
        final r = (c.$1 - a.$1, c.$2 - a.$2), s = (e.$1 - d.$1, e.$2 - d.$2);
        final den = r.$1 * s.$2 - r.$2 * s.$1;
        if (den.abs() < 1e-12) continue;
        final t = ((d.$1 - a.$1) * s.$2 - (d.$2 - a.$2) * s.$1) / den;
        final u = ((d.$1 - a.$1) * r.$2 - (d.$2 - a.$2) * r.$1) / den;
        if (t >= 0 && t < 1 && u >= 0 && u < 1) {
          hits.add((a.$1 + r.$1 * t, a.$2 + r.$2 * t));
        }
      }
    }
    if (hits.length < 2) {
      piece(horn, hx * 0.94, (_) => -1);
      continue;
    }
    final (p0, p1) = (hits.first, hits.last);
    // The side of the chord away from the upper bout's middle.
    var nx = -(p1.$2 - p0.$2), ny = p1.$1 - p0.$1;
    if (nx * (0 - p0.$1) + ny * (upZ - p0.$2) > 0) {
      nx = -nx;
      ny = -ny;
    }
    piece(horn, hx * 0.94, (p) => nx * (p0.$1 - p.$1) + ny * (p0.$2 - p.$2));
  }
  // The speaker grille: a metal ring, the dark cloth, bars across.
  // (Sorted a little out from the face they sit on, as a screen is.)
  b.tagged(
    WeaponSlot.body,
    () {
      final g = _Panel(Vector3(hx, dy, lowZ - 0.004 * len), ex, ez, ey, 0, 0);
      final gr = math.min(0.016 * wid, 0.02 * len);
      _onPanel(b, g, _ngon(10, gr), -0.0005, 0.0009, _metal, tone: 0.3);
      // (The cloth stands a millimetre off the ring's face: its face and
      // the ring's never lie in one plane.)
      _onPanel(b, g, _ngon(10, gr * 0.84), 0.0009, 0.0018, _black);
      for (var k = -2; k <= 2; k++) {
        final w = gr * 0.8 * math.sqrt(1 - (k / 3) * (k / 3));
        _onPanel(
          b,
          _Panel(g.at(k * gr * 0.3, 0, 0), ex, ez, ey, 0, 0),
          _rect(0.0006, w),
          0.0018,
          0.0021,
          _metal,
        );
      }
      // A pickup just under the neck's foot.
      _onPanel(
        b,
        _Panel(Vector3(hx * 0.97, dy, upZ + 0.015 * len), ex, ez, ey, 0, 0),
        _rect(0.0018, 0.006 * wid),
        -0.0004,
        0.0012,
        _metal,
      );
    },
    role: 'grille',
    lift: (ex, 0.012),
  );
  // Vents: slits low on the lower bout's side.
  final sideP = _Panel(
    Vector3(0, dy + lowRy * math.cos(math.pi / 12), lowZ),
    ey,
    ez,
    -ex,
    0.012 * len,
    hx * 0.7,
  );
  for (var k = 0; k < vents; k++) {
    _onPanel(
      b,
      _Panel(sideP.at(sideP.hu * 0.9 - k * 0.0035, 0, 0), ey, ez, -ex, 0, 0),
      _rect(0.0008, hx * 0.5),
      -0.0004,
      0.0003,
      _black,
    );
  }
  final top = upZ + 0.022 * len;
  final cr = 0.0085 * 1.2;
  return _VBody(
    mounts: [
      (_vAxis(0, dy, top - 0.002), true),
      (_vAxis(0, dy - lowRy - cr, lowZ + 0.01), false),
      (_vAxis(0, dy - lowRy - cr * 3.1, lowZ + 0.01), false),
    ],
    cartLen: 1.8,
    // (Screen and knobs on the upper bout, beside the neck's foot.)
    front: _Panel(
      Vector3(hx * 0.97, dy - 0.011 * wid, upZ - 0.004),
      ex,
      ez,
      ey,
      0.012 * len,
      0.008 * wid,
    ),
    side: sideP,
    bottom: _Panel(Vector3(0, dy, z0), -ez, ey, ex, hx * 0.5, hx * 0.5),
    round: false,
  );
}

/// A box mod lying on its side (long along y, held at its +y end): the
/// cartridges out of its far end, a big round screen on its face, a hex
/// fire button on top.
_VBody _vapeSideBox(_Builder b, _Opts o, int count, bool pattern, bool clear) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
  final hx = 0.0125 * wid;
  final y0 = -0.068 * len, y1 = 0.01;
  final zl = -0.026 * wid, zh = 0.03 * wid;
  final yc = (y0 + y1) / 2, zc = (zl + zh) / 2;
  final hy = (y1 - y0) / 2, hz = (zh - zl) / 2;
  b.prism(
    [for (final (y, z) in _roundRect(hy, hz, hz * 0.45)) (yc + y, zc + z)],
    -hx,
    hx,
    (y, z, x) => Vector3(x, y, z),
    _main,
    paint: pattern ? _bodyProject(hz + hx, y0, y1, alongY: true) : null,
  );
  if (clear) {
    _vapeInsides(
      b,
      _VFrame(Vector3(-hx * 0.2, y1 - 0.006, zc), ex, ez, -ey),
      0,
      (y1 - y0) - 0.012,
      math.min(hx * 0.65, hz * 0.6),
    );
  }
  // The hex fire button on top, toward the hand.
  final topP = _Panel(Vector3(0, yc, zh), ez, -ey, ex, hy * 0.8, hx * 0.8);
  b.tagged(
    WeaponSlot.body,
    () => _onPanel(
      b,
      _Panel(topP.at(-hy * 0.45, 0, 0), ez, -ey, ex, 0, 0),
      _ngon(6, hx * 0.62, math.pi / 6),
      -0.0004,
      0.0024,
      _second,
      tone: 0.3,
    ),
    role: 'fire',
    lift: (ez, 0.012),
  );
  // Vents along the top toward the far end.
  for (var k = 0; k < vents; k++) {
    _onPanel(
      b,
      _Panel(topP.at(topP.hu * 0.9 - k * 0.0035, 0, 0), ez, -ey, ex, 0, 0),
      _rect(0.0008, hx * 0.5),
      -0.0004,
      0.0003,
      _black,
    );
  }
  final n = count.clamp(1, 3);
  final gap = math.min(0.021, (hz * 2 - 0.004) / n);
  return _VBody(
    mounts: [
      for (var k = 0; k < 3; k++)
        (
          _VFrame(Vector3(0, y0, zc + (k - (n - 1) / 2) * gap), ex, ez, -ey),
          true,
        ),
    ],
    roundScreen: true,
    front: _Panel(
      Vector3(hx, yc + 0.002, zc),
      ex,
      -ey,
      ez,
      hy * 0.85,
      hz * 0.85,
    ),
    side: topP,
    bottom: _Panel(Vector3(0, yc, zl), -ez, ey, ex, hy * 0.5, hx * 0.5),
    round: false,
  );
}

/// A flip-top box (held): a hinged lid on its back edge, open (the lid
/// swung back, the cartridge standing in a windscreen with a striker
/// wheel) or closed (nothing shows but the box).
_VBody _vapeFlip(_Builder b, _Opts o, bool pattern, bool clear) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final open = o.i('lid') == 0;
  final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
  final hx = 0.0085 * wid, hy = 0.019 * wid;
  final z0 = -0.04 * len, z1 = 0.016 * len, lh = 0.02 * len;
  final poly = _roundRect(hx, hy, hx * 0.45, 2);
  final paint = pattern ? _bodyProject(hy + hx, z0, z1 + lh) : null;
  b.prism(poly, z0, z1, (x, y, z) => Vector3(x, y, z), _main, paint: paint);
  if (clear) _vapeInsides(b, _vAxis(0, 0, 0), z0 + 0.004, z1 - 0.004, hx * 0.7);
  // The lid, turned on its hinge along x at the back top edge.
  final phi = open ? 1.95 : 0.0;
  Vector3 lid(double x, double y, double z) {
    final dy = y + hy, dz = z - z1;
    return Vector3(
      x,
      -hy + dy * math.cos(phi) - dz * math.sin(phi),
      z1 + dy * math.sin(phi) + dz * math.cos(phi),
    );
  }

  b.prism(
    _roundRect(hx * 1.01, hy * 1.01, hx * 0.45, 2),
    z1 + 0.0004,
    z1 + lh,
    lid,
    _main,
    paint: open ? null : paint,
    tone: 0.35,
  );
  // The hinge.
  b.rod(
    Vector3(-hx * 0.8, -hy - 0.0008, z1),
    Vector3(hx * 0.8, -hy - 0.0008, z1),
    0.0016,
    _metal,
    sides: 6,
  );
  // A seam round the body under the lid's edge.
  _vLathe(
    b,
    _vAxis(0, 0, 0),
    [(z1 - 0.0016, 1.0), (z1 - 0.0006, 1.0)],
    8,
    _black,
    sx: hx * 1.04 / math.cos(math.pi / 8),
    sy: hy * 1.03 / math.cos(math.pi / 8),
    capLo: false,
    capHi: false,
  );
  final cr = 0.0085 * 1.2;
  if (open) {
    // The windscreen: two walls beside the cartridge, holes in them,
    // and the striker wheel on the front one.
    for (final s in const [-1.0, 1.0]) {
      final y = s * (cr * 1.35 + 0.001);
      b.prism(
        _rect(hx * 0.8, 0.0006),
        z1,
        z1 + 0.017,
        (x, yy, z) => Vector3(x, y + yy, z),
        _metal,
        capLo: false,
      );
      for (var k = 0; k < 2; k++) {
        _onPanel(
          b,
          _Panel(
            Vector3(0, y + s * 0.0006, z1 + 0.006 + k * 0.006),
            ey * s,
            ez,
            ex,
            0,
            0,
          ),
          _ngon(6, 0.0011),
          -0.0003,
          0.0002,
          _black,
        );
      }
    }
    final wy = cr * 1.35 + 0.004;
    _vLathe(
      b,
      _VFrame(Vector3(-hx * 0.5, wy, z1 + 0.012), ey, ez, ex),
      [(0, 0.0035), (hx, 0.0035)],
      8,
      _metal,
      knurl: true,
    );
  }
  // Vents in a row on the side.
  final zf = z1 - (z1 - z0) * 0.3 - 0.006;
  final sideP = _Panel(
    Vector3(0, hy, zf),
    ey,
    ez,
    -ex,
    (z1 - z0) * 0.3,
    hx * 0.7,
  );
  for (var k = 0; k < vents; k++) {
    _onPanel(
      b,
      _Panel(sideP.at(sideP.hu * 0.9 - k * 0.0035, 0, 0), ey, ez, -ex, 0, 0),
      _rect(0.0008, hx * 0.5),
      -0.0004,
      0.0003,
      _black,
    );
  }
  return _VBody(
    mounts: open
        ? [
            (_vAxis(0, 0, z1), true),
            (_vAxis(0, -hy - cr, z1 - 0.068 * len), false),
            (_vAxis(0, -hy - cr * 3.1, z1 - 0.068 * len), false),
          ]
        : const [],
    front: _Panel(Vector3(hx, 0, zf), ex, ez, ey, (z1 - z0) * 0.3, hy * 0.75),
    side: sideP,
    bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, hy * 0.5, hx * 0.5),
    round: false,
  );
}

/// The oil an all-in-one or a pod shows: the cartridge's glass and how
/// full it is.
typedef _Oil = ({int glass, double fill});

/// An outline (across, up) from [y0] to [y1] across and [z0] to [z1] up,
/// its bottom corners rounded [rb] and its top ones [rt].
List<(double, double)> _slab(
  double y0,
  double y1,
  double z0,
  double z1,
  double rb,
  double rt,
) {
  final out = <(double, double)>[];
  void corner(double cy, double cz, double r, double from) {
    if (r <= 1e-6) {
      out.add((cy, cz));
      return;
    }
    for (var k = 0; k <= 3; k++) {
      final t = (from + 0.5 * k / 3) * math.pi;
      out.add((cy + r * math.cos(t), cz + r * math.sin(t)));
    }
  }

  corner(y1 - rt, z1 - rt, rt, 0);
  corner(y0 + rt, z1 - rt, rt, 0.5);
  corner(y0 + rb, z0 + rb, rb, 1);
  corner(y1 - rb, z0 + rb, rb, 1.5);
  return out;
}

/// An oil window on [p] ([hw] up and down, [vw] across): a metal frame,
/// the oil [oil]'s fill up it, dark above, the glass over it. (Each layer
/// a millimetre off the one under it: never in one plane.)
void _oilWindow(_Builder b, _Panel p, double hw, double vw, _Oil oil) =>
    b.tagged(
      WeaponSlot.body,
      () {
        const e = 0.001;
        for (final (a, v, ha, hv) in [
          (hw + e / 2, 0.0, e / 2, vw + e),
          (-hw - e / 2, 0.0, e / 2, vw + e),
          (0.0, vw + e / 2, hw, e / 2),
          (0.0, -vw - e / 2, hw, e / 2),
        ]) {
          _onPanel(
            b,
            _Panel(p.at(a, v, 0), p.n, p.u, p.v, 0, 0),
            _rect(ha, hv),
            0,
            0.0028,
            _metal,
            tone: 0.35,
          );
        }
        // (A hair inside the frame: their sides never lie on its bars'.)
        final iw = hw - 0.0002, iv = vw - 0.0002;
        final lvl = -iw + 2 * iw * oil.fill.clamp(0.05, 1.0);
        final full = iw - lvl <= 1e-4;
        b.prism(
          _rect((lvl + iw) / 2, iv),
          0,
          0.001,
          (a, c, d) => p.at((-iw + lvl) / 2 + a, c, d),
          _gem,
          tone: 0.3,
          capLo: false,
          // (Its sides hidden behind the frame's bars and the dark above:
          // left out.)
          open: const {0, 1, 2, 3},
        );
        if (!full) {
          b.prism(
            _rect((iw - lvl) / 2, iv),
            0,
            0.001,
            (a, c, d) => p.at((iw + lvl) / 2 + a, c, d),
            _black,
            tone: 0.55,
            capLo: false,
            open: const {0, 1, 2, 3},
          );
        }
        b.prism(
          _rect(iw, iv),
          0.0019,
          0.0021,
          (a, c, d) => p.at(a, c, d),
          oil.glass,
          open: const {0, 1, 2, 3},
          capLo: false,
        );
      },
      role: 'window',
      lift: (p.n, 0.012),
    );

/// A prism like [_Builder.prism], its sides painted too (a body's
/// pattern or fade runs round its edges as well as its faces).
void _vSlab(
  _Builder b,
  List<(double, double)> poly,
  double lo,
  double hi,
  Vector3 Function(double a, double c, double d) at,
  int slot, {
  _Project? paint,
  Set<int> open = const {},
  double tone = 0.5,
}) {
  if (paint == null) {
    b.prism(poly, lo, hi, at, slot, paint: paint, open: open, tone: tone);
    return;
  }
  b.piece('prism', () {
    var ca = 0.0, cb = 0.0;
    for (final (a, c) in poly) {
      ca += a / poly.length;
      cb += c / poly.length;
    }
    final inside = at(ca, cb, (lo + hi) / 2);
    for (var k = 0; k < poly.length; k++) {
      if (open.contains(k)) continue;
      final (a0, b0) = poly[k];
      final (a1, b1) = poly[(k + 1) % poly.length];
      b.face(
        [at(a0, b0, hi), at(a1, b1, hi), at(a1, b1, lo), at(a0, b0, lo)],
        slot,
        inside: inside,
        tone: tone,
        paint: paint,
      );
    }
    for (final d in [lo, hi]) {
      b.face(
        [for (final (a, c) in poly) at(a, c, d)],
        slot,
        inside: inside,
        tone: tone,
        paint: paint,
      );
    }
  });
}

/// [prof] (up, radius) cut at [z]: the part below it and the part above.
(List<(double, double)>, List<(double, double)>) _cutProfile(
  List<(double, double)> prof,
  double z,
) {
  final lo = <(double, double)>[], hi = <(double, double)>[];
  for (var k = 0; k < prof.length; k++) {
    final (z1, r1) = prof[k];
    if (k > 0) {
      final (z0, r0) = prof[k - 1];
      if (z0 < z && z1 > z) {
        final at = (z, r0 + (r1 - r0) * (z - z0) / (z1 - z0));
        lo.add(at);
        hi.add(at);
      }
    }
    if (z1 <= z) lo.add(prof[k]);
    if (z1 >= z) hi.add(prof[k]);
  }
  return (lo, hi);
}

/// An all-in-one throwaway, held with its faces to the front and back: a
/// rounded pill (a flattened capsule, round all the way round and at
/// both ends, with a metal mouthpiece cap and an oil window), a tall
/// square (a battery under a clear oil tank as its whole top, the
/// mouthpiece rising out of it) or a slim flat stick (a little oil
/// window high on it). It holds its own oil: no more cartridges hang on
/// it.
_VBody _vapeAio(
  _Builder b,
  String id,
  _Opts o,
  bool pattern,
  bool clear,
  _Oil oil,
) {
  // Held by its bottom end: only that in the fist, the rest (and the
  // mouthpiece) up out of the thumb's side. Gripped at its middle like a
  // sword, a body this short goes all but out of sight in the fist.
  final dz =
      (switch (id) {
        'slimFlat' => 0.06,
        'pod' => 0.05,
        _ => 0.055,
      }) *
      o['length'];
  late _VBody v;
  b.with_(
    () => v = id == 'pod'
        ? _vapePod(b, o, pattern, clear, oil)
        : _vapeAioAt(b, id, o, pattern, clear, oil),
    warp: (p) => p..z += dz,
  );
  final up = Vector3(0, 0, dz);
  _Panel moved(_Panel p) => _Panel(p.c + up, p.n, p.u, p.v, p.hu, p.hv);
  return _VBody(
    ownCart: true,
    mounts: const [],
    tipAt: v.tipAt!.up(dz),
    front: moved(v.front),
    side: moved(v.side),
    bottom: moved(v.bottom),
    round: false,
  );
}

_VBody _vapeAioAt(
  _Builder b,
  String id,
  _Opts o,
  bool pattern,
  bool clear,
  _Oil oil,
) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
  final pill = id == 'pill', square = id == 'tallSquare';
  final hx =
      (pill
          ? 0.0105
          : square
          ? 0.012
          : 0.0055) *
      wid;
  final hy =
      (pill
          ? 0.019
          : square
          ? 0.017
          : 0.0095) *
      wid;
  final hz =
      (pill
          ? 0.068
          : square
          ? 0.07
          : 0.075) *
      len;
  final r = square ? 0.004 * wid : hy * 0.45;
  final paint = pattern ? _bodyProject(hy + hx, -hz, hz) : null;
  Vector3 at(double y, double z, double x) => Vector3(x, y, z);
  var top = hz;
  var zw = 0.0;
  if (pill) {
    // A capsule: round at the bottom, a shoulder up to the flat top the
    // mouthpiece stands on; its top a metal cap.
    final rt = hy * 0.5, rz = hy * 0.7;
    final prof = <(double, double)>[
      for (var k = 0; k <= 4; k++)
        (
          -hz + hy * (1 - math.cos(k / 4 * math.pi / 2)),
          hy * math.sin(k / 4 * math.pi / 2),
        ),
      for (var k = 0; k <= 3; k++)
        (
          hz - rz + rz * math.sin(k / 3 * math.pi / 2),
          rt + (hy - rt) * math.cos(k / 3 * math.pi / 2),
        ),
    ];
    final (lo, hi) = _cutProfile(prof, hz - 0.024 * len);
    final f = _vAxis(0, 0, 0);
    _vLathe(
      b,
      f,
      lo,
      16,
      _main,
      sx: hx / hy,
      round: 0.7,
      paint: paint,
      capLo: false,
      capHi: false,
    );
    _vLathe(
      b,
      f,
      hi,
      16,
      _metal,
      sx: hx / hy,
      round: 0.7,
      capLo: false,
      tone: 0.35,
    );
    zw = -hz * 0.3;
    _oilWindow(
      b,
      _Panel(Vector3(hx * 0.985, 0, zw), ex, ez, ey, 0, 0),
      hz * 0.24,
      hy * 0.36,
      oil,
    );
  } else if (square) {
    // The battery, the clear tank on it (its foot left out), the oil and
    // the chimney in it, a metal plate on top.
    final zt = hz - 0.04 * len;
    _vSlab(
      b,
      _slab(-hy, hy, -hz, zt, r, 0.0008),
      -hx,
      hx,
      at,
      _main,
      paint: paint,
    );
    const e = 0.0006;
    final tank = _slab(-hy + e, hy - e, zt + 0.0003, hz, 0.0005, r);
    b.prism(tank, -hx + e, hx - e, at, oil.glass, open: const {11});
    final lvl = zt + 0.002 + (hz - zt - 0.005) * oil.fill.clamp(0.05, 1.0);
    b.prism(
      [
        (-hy * 0.8, zt + 0.0015),
        (hy * 0.8, zt + 0.0015),
        (hy * 0.8, lvl),
        (-hy * 0.8, lvl),
      ],
      -hx * 0.78,
      hx * 0.78,
      at,
      _gem,
      tone: 0.3,
    );
    b.rod(
      Vector3(0, 0, lvl),
      Vector3(0, 0, hz - 0.0005),
      0.0016,
      _metal,
      sides: 6,
    );
    top = hz + 0.004;
    b.prism(
      _roundRect(hx * 0.7, hy * 0.55, 0.002, 1),
      hz,
      top,
      (x, y, z) => Vector3(x, y, z),
      _metal,
      tone: 0.35,
      capLo: false,
    );
  } else {
    _vSlab(b, _roundRect(hy, hz, r), -hx, hx, at, _main, paint: paint);
    zw = hz * 0.6;
    _oilWindow(
      b,
      _Panel(Vector3(hx, 0, zw), ex, ez, ey, 0, 0),
      hz * 0.2,
      hy * 0.42,
      oil,
    );
  }
  if (clear) {
    _vapeInsides(
      b,
      _vAxis(-hx * 0.1, 0, 0),
      -hz + 0.006,
      (square ? hz - 0.04 * len : hz) - 0.012,
      math.min(hx * 0.7, hy * 0.5),
    );
  }
  final (zf, hu) = pill
      ? (hz * 0.22, hz * 0.18)
      : square
      ? (-hz * 0.15, hz * 0.3)
      : (hz * 0.05, hz * 0.3);
  final sideY = pill ? hy * 0.99 : hy;
  final sideP = _Panel(Vector3(0, sideY, zf), ey, ez, -ex, hu, hx * 0.6);
  for (var k = 0; k < vents; k++) {
    _onPanel(
      b,
      _Panel(sideP.at(sideP.hu * 0.9 - k * 0.0035, 0, 0), ey, ez, -ex, 0, 0),
      _rect(0.0008, hx * 0.4),
      -0.0004,
      // (standing a millimetre proud: never in one plane with the side)
      0.0009,
      _black,
    );
  }
  return _VBody(
    ownCart: true,
    mounts: const [],
    tipAt: _vAxis(0, 0, top),
    front: _Panel(
      Vector3(pill ? hx * 0.985 : hx, 0, zf),
      ex,
      ez,
      ey,
      hu,
      (hy - r * 0.3) * (pill ? 0.6 : 0.8),
    ),
    side: sideP,
    bottom: _Panel(
      Vector3(0, 0, -hz),
      -ez,
      ey,
      ex,
      hy * (pill ? 0.15 : 0.4),
      hx * (pill ? 0.15 : 0.5),
    ),
    round: false,
  );
}

/// A pod system: a flat battery (held, its faces to the front and back)
/// with a pod of the cartridge's glass slid down between two ears on its
/// top, the oil and the chimney showing through, the mouthpiece on the
/// pod's top.
_VBody _vapePod(_Builder b, _Opts o, bool pattern, bool clear, _Oil oil) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0), ez = Vector3(0, 0, 1);
  final hx = 0.0105 * wid, hy = 0.016 * wid;
  final z0 = -0.062 * len, z1 = 0.04 * len;
  Vector3 at(double y, double z, double x) => Vector3(x, y, z);
  _vSlab(
    b,
    _slab(-hy, hy, z0, z1, hy * 0.6, 0.0015),
    -hx,
    hx,
    at,
    _main,
    paint: pattern ? _bodyProject(hy + hx, z0, z1 + 0.012 * len) : null,
  );
  if (clear) {
    _vapeInsides(
      b,
      _vAxis(-hx * 0.1, 0, 0),
      z0 + 0.005,
      z1 - 0.004,
      math.min(hx * 0.7, hy * 0.5),
    );
  }
  // The ears either side the pod slides down between (their feet on the
  // battery's top, left out).
  final earH = 0.012 * len, ew = 0.0028 * wid;
  for (final s in const [-1.0, 1.0]) {
    final poly = [
      (s * (hy - ew), z1),
      (s * hy, z1),
      (s * hy, z1 + earH - 0.0018),
      (s * (hy - 0.0018), z1 + earH),
      (s * (hy - ew), z1 + earH),
    ];
    _vSlab(
      b,
      s > 0 ? poly : poly.reversed.toList(),
      -hx * 0.96,
      hx * 0.96,
      at,
      _main,
      paint: pattern ? _bodyProject(hy + hx, z0, z1 + 0.012 * len) : null,
      open: {s > 0 ? 0 : 3},
    );
  }
  // The pod.
  // (A millimetre clear of the ears: the clear pod's faces never in
  // one plane with theirs.)
  final py = hy - ew - 0.001, px = hx * 0.86;
  final zp = z1 + 0.034 * len;
  final podLo = z1 + 0.0003;
  b.prism(
    _slab(-py, py, podLo, zp, 0.0006, 0.0035),
    -px,
    px,
    at,
    oil.glass,
    // (Its foot on the battery's top: left out.)
    open: const {11},
  );
  // Its oil and its chimney.
  final top = podLo + 0.0015 + (zp - podLo - 0.006) * oil.fill.clamp(0.05, 1.0);
  b.prism(
    [
      (-py * 0.82, podLo + 0.0015),
      (py * 0.82, podLo + 0.0015),
      (py * 0.82, top),
      (-py * 0.82, top),
    ],
    -px * 0.78,
    px * 0.78,
    at,
    _gem,
    tone: 0.3,
  );
  b.rod(
    Vector3(0, 0, top),
    Vector3(0, 0, zp - 0.002),
    0.0014,
    _metal,
    sides: 6,
  );
  // Vents low on the side; the light on the front.
  final zf = (z0 + z1) / 2 + 0.004;
  final hu = (z1 - z0) * 0.3;
  final sideP = _Panel(Vector3(0, hy, zf), ey, ez, -ex, hu, hx * 0.8);
  for (var k = 0; k < vents; k++) {
    _onPanel(
      b,
      _Panel(sideP.at(-sideP.hu * 0.9 + k * 0.0035, 0, 0), ey, ez, -ex, 0, 0),
      _rect(0.0008, hx * 0.5),
      -0.0004,
      // (standing a millimetre proud: never in one plane with the side)
      0.0009,
      _black,
    );
  }
  return _VBody(
    ownCart: true,
    mounts: const [],
    tipAt: _vAxis(0, 0, zp),
    front: _Panel(Vector3(hx, 0, zf), ex, ez, ey, hu, hy * 0.7),
    side: sideP,
    bottom: _Panel(Vector3(0, 0, z0), -ez, ey, ex, hy * 0.3, hx * 0.5),
    round: false,
  );
}

/// A bendy straw standing on [f]: up, a ribbed bend, then out along -y.
void _vapeStraw(_Builder b, _VFrame f, double len, double wid) {
  final r = 0.0026 * wid;
  final up = 0.044 * len, bendR = 0.006;
  b.rod(f.at(0, 0, -0.004), f.at(0, 0, up), r, _wrap, sides: 6, caps: false);
  Vector3 arc(double t) =>
      f.at(0, -bendR * (1 - math.cos(t)), up + bendR * math.sin(t));
  const steps = 4, turn = 1.1;
  for (var k = 0; k < steps; k++) {
    final a = arc(turn * k / steps), c = arc(turn * (k + 1) / steps);
    b.rod(
      a,
      c,
      k.isEven ? r * 1.2 : r,
      _wrap,
      sides: 6,
      tone: k.isEven ? 0.2 : 0.5,
      caps: k.isEven,
    );
  }
  final end = arc(turn);
  final dir = f.ey * -math.sin(turn) + f.ez * math.cos(turn);
  b.rod(end, end + dir * (0.022 * len), r, _wrap, sides: 6);
}

/// A ray gun: a raked pistol grip (held), a housing on it along +y, a
/// light bar on top, a trigger and its guard, a fin; the cartridge is
/// the barrel.
_VBody _vapeRayGun(_Builder b, _Opts o, int count, bool pattern, bool clear) {
  final len = o['length'], wid = o['width'];
  final vents = o.i('vents');
  final ez = Vector3(0, 0, 1), ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0);
  const g0 = -0.078, g1 = 0.045;
  double rake(double z) => (z - g1) * 0.25;
  final gx = 0.012 * wid, gy = 0.017;
  final hx = 0.016 * wid;
  const h0 = 0.04, h1 = 0.1;
  // (The grip ends 2 mm under the housing, its top closed: it went on up
  // into the housing, through it in the sort. Its top is left in, a
  // missing one changes how the wand is fitted to the fist.)
  final housing = _roundRect(hx, (h1 - h0) / 2, hx * 0.7);
  b.prism(
    _roundRect(gx, gy, gx * 0.6),
    g0,
    h0 - 0.002,
    (x, y, z) => Vector3(x, y + rake(z), z),
    _main,
    paint: pattern ? _bodyProject(gy + gx, g0, g1) : null,
  );
  // The housing, along +y.
  final y0 = -0.05, y1 = 0.075 * len;
  b.prism(
    housing,
    y0,
    y1,
    (x, z, y) => Vector3(x, y, (h0 + h1) / 2 + z),
    _main,
    paint: pattern
        ? _bodyProject(hx + (h1 - h0) / 2, y0, y1, alongY: true)
        : null,
  );
  // The light bar on top, and its end blocks (standing on the housing's
  // flat top, not sunk into it).
  b.prism(
    _rect(0.004, 0.004),
    y0 + 0.02,
    y1 - 0.015,
    (x, z, y) => Vector3(x, y, h1 + 0.004 + z),
    _gem,
    tone: 0.2,
    // (Its underside on the housing, its ends on the blocks: left out.)
    capLo: false,
    capHi: false,
    open: {0},
  );
  for (final y in [y0 + 0.014, y1 - 0.009]) {
    b.prism(
      _rect(0.0045, 0.006),
      y - 0.006,
      y + 0.006,
      (x, z, yy) => Vector3(x, yy, h1 + 0.006 + z),
      _metal,
      open: {0},
    );
  }
  // The fin at the back: behind the back block and over it, not through
  // it or the light bar (two pieces, their faces against the block and
  // each other left out).
  const fb = 0.008, ft = 0.012;
  double fin(double dy) => h1 + 0.028 * (1 - dy / 0.03);
  final fy = 0.03 * (1 - ft / 0.028);
  for (final (poly, open) in [
    ([(y0, h1), (y0 + fb, h1), (y0 + fb, fin(fb)), (y0, h1 + 0.028)], {0, 1}),
    ([(y0 + fb, h1 + ft), (y0 + fy, h1 + ft), (y0 + fb, fin(fb))], {0, 2}),
  ]) {
    b.prism(
      poly,
      -0.002,
      0.002,
      (y, z, x) => Vector3(x, y, z),
      _second,
      open: open,
    );
  }
  // The trigger guard and the trigger, tucked up under the housing just
  // in front of the grip: a small loop the fist's fore finger goes
  // through, never reaching out toward the wrist (the fore arm runs that
  // way, +y and down) however big the wand is made.
  const gz = 0.02;
  b.bar(
    [
      Vector3(0, gy + 0.013, h0 + 0.001),
      Vector3(0, gy + 0.014, gz + 0.004),
      Vector3(0, gy + 0.009, gz),
      Vector3(0, gy + rake(gz) - 0.001, gz),
    ],
    0.0018,
    _metal,
    // (Its end on the grip's front, not inside the grip.)
    seatLast: (Vector3(0, gy + rake(gz), gz), Vector3(0, 1, -0.25)),
  );
  b.prism(
    _rect(0.0035, 0.0025),
    gz + 0.004,
    h0,
    (y, x, z) => Vector3(x, gy + 0.005 + y + (z - gz) * 0.15, z),
    _wrap,
  );
  if (clear) {
    // The cell in the grip, the board in the housing.
    b.with_(() {
      b.rod(
        Vector3(0, rake(g0 + 0.008), g0 + 0.008),
        Vector3(0, rake(g1 - 0.01), g1 - 0.01),
        0.008,
        _second,
        sides: 8,
      );
      b.prism(
        _rect(0.002, 0.012),
        -0.02,
        0.05,
        (x, z, y) => Vector3(x - hx * 0.4, y, 0.07 + z),
        15,
      );
      b.bar(
        [
          Vector3(0, rake(g1 - 0.01), g1 - 0.01),
          Vector3(-hx * 0.3, 0.0, 0.06),
          Vector3(-hx * 0.4, 0.02, 0.07),
        ],
        0.0008,
        _gem,
      );
    });
  }
  // Vents along the housing's side.
  final sideP = _Panel(
    Vector3(-hx, (y0 + y1) / 2, (h0 + h1) / 2),
    -ex,
    ey,
    ez,
    (y1 - y0) / 2 * 0.8,
    (h1 - h0) / 2 * 0.7,
  );
  for (var k = 0; k < vents; k++) {
    final p = _Panel(
      sideP.at(-sideP.hu * 0.9 + k * 0.0045, sideP.hv * 0.4, 0),
      -ex,
      ey,
      ez,
      0,
      0,
    );
    // (Each slat stands over a millimetre proud of the housing's side,
    // never in one plane with it.)
    _onPanel(b, p, _rect(0.0009, 0.006), 0, 0.0014, _black);
  }
  final cr = 0.0085 * 1.2;
  final barrel = _VFrame(Vector3(0, y1, (h0 + h1) / 2), ex, ez, ey);
  return _VBody(
    mounts: [
      (barrel, true),
      (_VFrame(Vector3(-hx - cr, y0 + 0.008, h0 + 0.012), ex, ez, ey), false),
      (_VFrame(Vector3(0, y0 + 0.008, h0 - cr), ex, ez, ey), false),
    ],
    front: _Panel(
      Vector3(hx, (y0 + y1) / 2 + 0.01, (h0 + h1) / 2),
      ex,
      ey,
      ez,
      (y1 - y0) / 2 * 0.75,
      (h1 - h0) / 2 * 0.75,
    ),
    side: sideP,
    // (Half a millimetre below the grip's end: the port's plate stands
    // clear of it, no face flush on the grip's (docs/MODEL_RULES.md).)
    bottom: _Panel(
      Vector3(0, rake(g0), g0 - 0.0005),
      -ez,
      ey,
      ex,
      gy * 0.5,
      gx * 0.5,
    ),
    round: false,
  );
}

/// A see-through body's insides: a battery cell (its wrap the second
/// colour, its top metal), a little green board and two wires.
void _vapeInsides(
  _Builder b,
  _VFrame f,
  double z0,
  double z1,
  double r, {
  bool board = true,
}) => b.tagged(WeaponSlot.body, () {
  final cellTop = z0 + (z1 - z0) * (board ? 0.72 : 0.9);
  _vLathe(
    b,
    f,
    [(z0, r * 0.95), (z0 + 0.002, r), (cellTop - 0.003, r)],
    8,
    _second,
  );
  _vLathe(
    b,
    f,
    [(cellTop - 0.003, r), (cellTop, r * 0.6), (cellTop + 0.002, r * 0.25)],
    8,
    _metal,
    capLo: false,
  );
  if (!board) return;
  final bz = cellTop + 0.006;
  b.prism(
    _rect(r * 0.9, 0.0012),
    bz,
    math.max(bz + 0.004, z1 - 0.002),
    (y, x, z) => f.at(x, y, z),
    15,
  );
  b.bar(
    [f.at(0, r * 0.3, cellTop + 0.002), f.at(0.0015, r * 0.5, bz + 0.002)],
    0.0007,
    _black,
  );
  b.bar(
    [f.at(0, -r * 0.3, cellTop + 0.002), f.at(0.0015, -r * 0.5, bz + 0.002)],
    0.0007,
    _gem,
  );
}, role: 'insides');

// ---- the cartridges

/// One cartridge on [f] (its foot on f's origin, along its z): a metal
/// foot, the glass ([glassSlot]; [pictured]: with the picture or cracks
/// on it), the liquid in it [fill] full, the post up its middle and a
/// metal collar on top (closed: a capped end, for one without a
/// mouthpiece). Gives the frame on its top, where the mouthpiece goes.
_VFrame _vapeCart(
  _Builder b,
  _VFrame f,
  String id,
  double cr,
  double glassLen,
  double fill,
  int glassSlot,
  bool pictured, {
  bool closed = false,
  int surface = 0,
  int inside = 0,
  int cap = 99,
  bool bare = false,
}) {
  // (On a wand it is the cartridge, its filling a piece by itself; a gun
  // takes it as a piece of its own, whole.)
  final own = b.slot ?? WeaponSlot.cart;
  final filled = own == WeaponSlot.cart ? 'liquid' : b.role;
  // (Faceted: few broad flat sides; ribbed: many, light and dark by
  // turns.)
  final sides = math.min(
    math.min(
      id == 'skull' && surface == 0
          ? 8
          : switch (surface) {
              1 => 6,
              2 => 14,
              _ => 8,
            },
      cap,
    ),
    _lathSides,
  );
  final tank = id == 'tank';
  final rr = cr * _cartRim(id);
  final foot = tank ? 0.009 : 0.007;
  // (Its underside, on the body, is left out: two faces flat on each
  // other.)
  _vLathe(
    b,
    f,
    [(0, rr * 0.9), (0.0015, rr * 1.12), (foot, rr * 1.12)],
    sides,
    _metal,
    capLo: false,
    // (A sub-ohm's foot is its knurled airflow ring.)
    knurl: id == 'bubble',
  );
  final g0 = foot, g1 = foot + glassLen;
  // Each glass is a profile: (how far up it, 0 to 1; its radius).
  final List<(double, double)> shape = switch (id) {
    'bulb' => [
      for (var k = 0; k <= 4; k++)
        (k / 4, 0.8 + 0.55 * math.sin(math.pi * k / 4)),
    ],
    'capsule' => const [(0, 1), (0.8, 1), (0.93, 0.85), (1, 0.55)],
    'jar' => const [(0, 1.1), (0.06, 1.5), (0.82, 1.5), (0.9, 1.15), (1, 1.15)],
    'mushroom' => const [
      (0, 0.6),
      (0.42, 0.6),
      (0.5, 1.8),
      (0.72, 1.6),
      (0.9, 0.95),
      (1, 0.5),
    ],
    'vase' => const [(0, 0.6), (0.35, 1.5), (0.6, 1.4), (0.8, 0.55), (1, 0.7)],
    'bottle' => const [(0, 1), (0.58, 1), (0.74, 0.45), (1, 0.45)],
    'flask' => const [
      (0, 1.1),
      (0.1, 1.7),
      (0.42, 1.75),
      (0.62, 0.5),
      (1, 0.5),
    ],
    'globe' => [
      for (var k = 0; k <= 6; k++)
        (k / 6, math.max(0.55, 1.65 * math.sin(math.pi * k / 6))),
    ],
    'aBulb' => const [(0, 0.7), (0.3, 0.8), (0.65, 1.6), (0.85, 1.5), (1, 0.6)],
    // A skull: the jaw, the cheeks, the round crown, its neck on top.
    'skull' => _skullShape,
    // (A heart is flat, built apart: this is only what stands inside.)
    'heart' => const [(0, 0.75), (1, 0.75)],
    // A clearomiser: a long tinted bottle narrowing to its neck.
    'clearo' => const [(0, 1.0), (0.5, 1.08), (0.8, 0.95), (1, 0.62)],
    // A sub-ohm's bubble glass, much wider than its ends.
    'bubble' => const [
      (0, 1.05),
      (0.15, 1.42),
      (0.5, 1.6),
      (0.85, 1.42),
      (1, 1.05),
    ],
    _ => [(0, rr / cr), (1, rr / cr)],
  };
  final prof = [for (final (t, k) in shape) (g0 + glassLen * t, cr * k)];
  // The liquid, then the post up the middle.
  // (A rebuildable's coil sits in a deck at the bottom of the glass, its
  // oil above the deck's plate.)
  final deck = id == 'rebuild' && !bare ? g0 + glassLen * 0.3 : null;
  final top = deck == null
      ? g0 + (g1 - g0) * fill.clamp(0.05, 1.0)
      : deck + 0.003 + (g1 - deck - 0.003) * fill.clamp(0.05, 1.0);
  final liquid = <(double, double)>[];
  if (deck != null) {
    liquid.addAll([(deck + 0.001, rr * 0.84), (top, rr * 0.84)]);
  }
  for (var k = 0; deck == null && k < prof.length; k++) {
    final (z, r) = prof[k];
    if (z <= top) {
      liquid.add((z + (k == 0 ? 0.0005 : 0), r * 0.84));
    } else {
      final (zp, rp) = prof[k - 1];
      final t = (top - zp) / (z - zp);
      liquid.add((top, (rp + (r - rp) * t) * 0.84));
      break;
    }
  }
  final lo = prof.map((e) => e.$2).reduce(math.min);
  final heart = id == 'heart';
  // (a bare cartridge, built leaner: the glass alone)
  if (bare) inside = 4;
  switch (inside) {
    case 0 || 5:
      if (heart) {
        b.tagged(
          own,
          () => _heartLiquid(b, f, cr, g0, glassLen, top),
          role: filled,
        );
      } else if (liquid.length >= 2) {
        b.tagged(
          own,
          // (Its bottom, on the foot, left out.)
          () => _vLathe(
            b,
            f,
            liquid,
            math.min(sides, id == 'skull' ? 6 : 8),
            _gem,
            tone: 0.3,
            capLo: deck != null,
          ),
          role: filled,
        );
      }
      if (inside == 5) {
        // Bubbles rising up the glass's side through the liquid (white:
        // they show on any liquid).
        b.tagged(own, () {
          for (var k = 0; k < 4; k++) {
            final z = g0 + (top - g0) * (0.18 + 0.2 * k);
            final r = heart ? cr * 0.6 : _radiusAt(prof, z) * 0.84;
            final a = 0.3 + k * 2.2;
            final s = cr * (0.16 + 0.05 * (k % 3));
            b.ball(
              heart
                  ? f.at(cr * 0.62, r * math.cos(a), z)
                  : f.at(r * math.cos(a), r * math.sin(a), z),
              s,
              6,
            );
          }
        }, role: filled);
      }
    case 1:
      // A glowing filament up the middle.
      b.tagged(
        own,
        () => b.rod(
          f.at(0, 0, g0 + 0.002),
          f.at(0, 0, g1 - 0.003),
          lo * 0.3,
          _gem,
          sides: 6,
          tone: 0.15,
        ),
        role: filled,
      );
    case 2:
      // Glass beads heaped in the bottom.
      b.tagged(own, () {
        for (var k = 0; k < 5; k++) {
          final a = k * 2.4;
          final r = lo * 0.32;
          b.ball(
            f.at(
              lo * 0.45 * math.cos(a),
              lo * 0.45 * math.sin(a),
              g0 + r + k * r * 0.9,
            ),
            r,
            k.isEven ? _gem : _second,
          );
        }
      }, role: filled);
    case 3:
      // A little flower on a stem.
      b.tagged(own, () {
        final head = g0 + (g1 - g0) * 0.6;
        b.rod(f.at(0, 0, g0), f.at(0, 0, head), 0.0007, 15, sides: 4);
        b.rod(
          f.at(0, 0, g0 + (head - g0) * 0.4),
          f.at(lo * 0.4, 0, g0 + (head - g0) * 0.6),
          0.0012,
          15,
          r2: 0.0002,
          sides: 3,
        );
        b.jewel(
          f.at(0, 0, head),
          f.ez * (lo * 0.25),
          f.ex * (lo * 0.6),
          f.ey * (lo * 0.6),
          _second,
        );
        b.ball(f.at(0, 0, head + lo * 0.2), lo * 0.18, _gem);
      }, role: filled);
  }
  if (deck != null) _rebuildDeck(b, f, cr, g0, deck, g1, sides);
  if (inside != 1 && inside != 3 && !heart && !bare && deck == null) {
    b.rod(
      f.at(0, 0, g0),
      f.at(0, 0, g1),
      id == 'sleeve' ? cr * 0.45 : cr * 0.18,
      _metal,
      sides: id == 'sleeve' ? 8 : 4,
    );
  }
  // A tank's cage: three bars and a band round its middle.
  if (tank) {
    for (var k = 0; k < 3; k++) {
      final a = k * 2 * math.pi / 3 + 0.5;
      final x = rr * 1.14 * math.cos(a), y = rr * 1.14 * math.sin(a);
      b.rod(f.at(x, y, g0), f.at(x, y, g1), 0.0011, _metal, sides: 4);
    }
    final zm = (g0 + g1) / 2;
    _vLathe(
      b,
      f,
      [(zm - 0.002, rr * 1.12), (zm + 0.002, rr * 1.12)],
      sides,
      _metal,
      capLo: false,
      capHi: false,
    );
  }
  // The glass (the picture or cracks on it painted on its faces).
  final was = b.plain;
  if (pictured) b.plain = glassSlot;
  try {
    if (heart) {
      _heartGlass(
        b,
        f,
        cr,
        g0,
        glassLen,
        glassSlot,
        pictured
            ? (p) {
                final x = (p - f.o).dot(f.ey) / (cr * 2.2);
                final z = (f.along(p) - g0) / (g1 - g0);
                return (-0.5 + 0.44 * x, -0.92 + 0.84 * z.clamp(0.0, 1.0));
              }
            : null,
      );
    } else {
      _vLathe(
        b,
        // (A skull's frame turned half a side: a flat face either side of
        // the front for its eyes.)
        id == 'skull' ? f.turned(math.pi / sides) : f,
        prof,
        sides,
        glassSlot,
        capLo: false,
        capHi: false,
        knurl: surface == 2,
        paint: pictured
            ? (p) {
                final x = f.across(p) / (rr * 1.4);
                final z = (f.along(p) - g0) / (g1 - g0);
                return (-0.5 + 0.44 * x, -0.92 + 0.84 * z.clamp(0.0, 1.0));
              }
            : null,
      );
    }
  } finally {
    b.plain = was;
  }
  switch (bare ? '' : id) {
    case 'skull':
      _skullFace(b, f, prof, sides);
    case 'clearo':
      // A metal band round the bottle low down.
      final zb = g0 + glassLen * 0.14;
      _vLathe(
        b,
        f,
        [(zb, cr * 1.2), (zb + 0.0035, cr * 1.2)],
        sides,
        _metal,
        capLo: false,
        capHi: false,
      );
    case 'bubble':
      // The airflow slots in the knurled ring.
      for (var k = 0; k < 2; k++) {
        final a = k * math.pi;
        final n = f.ex * math.cos(a) + f.ey * math.sin(a);
        final v = f.ey * math.cos(a) - f.ex * math.sin(a);
        _onPanel(
          b,
          _Panel(
            f.o + f.ez * (foot * 0.55) + n * (rr * 1.12),
            n,
            f.ez,
            v,
            0,
            0,
          ),
          _rect(0.0013, rr * 0.45),
          -0.0004,
          0.0004,
          _black,
        );
      }
    case 'caged':
      // A rubber cage over the glass: a band at each end, four bars
      // between its long windows.
      for (final (lo, hi) in [
        (g0, g0 + glassLen * 0.16),
        (g1 - glassLen * 0.16, g1),
      ]) {
        _vLathe(
          b,
          f,
          [
            (lo, rr * 1.04),
            (lo + 0.0008, rr * 1.18),
            (hi - 0.0008, rr * 1.18),
            (hi, rr * 1.04),
          ],
          math.min(sides, 8),
          _second,
          capLo: false,
          capHi: false,
          tone: 0.3,
        );
      }
      for (var k = 0; k < 4; k++) {
        final a = k * math.pi / 2 + math.pi / 4;
        final n = f.ex * math.cos(a) + f.ey * math.sin(a);
        final v = f.ey * math.cos(a) - f.ex * math.sin(a);
        b.prism(
          _rect(glassLen * 0.34 + 0.0004, rr * 0.32),
          rr * 1.03,
          rr * 1.16,
          (u, w, d) => f.o + f.ez * ((g0 + g1) / 2 + u) + v * w + n * d,
          _second,
          tone: 0.3,
          capLo: false,
        );
      }
    case 'capsule':
      // Its own soft cap, in the second colour, over the round top.
      _vLathe(
        b,
        f,
        [
          (g0 + 0.66 * glassLen, cr * 1.02),
          (g0 + 0.7 * glassLen, cr * 1.1),
          (g0 + 0.86 * glassLen, cr * 1.1),
          (g0 + 0.95 * glassLen, cr * 0.92),
          (g1 + 0.001, cr * 0.66),
        ],
        sides,
        _second,
        capLo: false,
        tone: 0.3,
      );
    case 'flask':
      // Two side necks off its neck, angled up and out, each with a lip.
      for (final s in const [-1.0, 1.0]) {
        final a = f.at(0, s * cr * 0.4, g0 + glassLen * 0.7);
        final dir = (f.ey * s + f.ez * 0.75)..normalize();
        final e = a + dir * (cr * 2.3);
        b.rod(a, e, cr * 0.3, glassSlot, sides: 5, caps: false);
        b.rod(e - dir * 0.0008, e + dir * 0.0008, cr * 0.38, _metal, sides: 5);
      }
  }
  if (heart) {
    // A narrow neck out of the heart's dip, and a cork in it.
    _vLathe(
      b,
      f,
      [(g0 + glassLen * 0.7, cr * 0.42), (g1 + 0.005, cr * 0.42)],
      8,
      glassSlot,
      capLo: false,
      capHi: false,
    );
    final c1 = g1 + 0.012;
    _vLathe(
      b,
      f,
      [(g1 + 0.003, cr * 0.4), (g1 + 0.004, cr * 0.5), (c1, cr * 0.62)],
      8,
      _cork,
      tone: 0.25,
    );
    return f.up(c1);
  }
  final c1 = g1 + (tank ? 0.007 : 0.005);
  _vLathe(
    b,
    f,
    closed
        ? [(g1, rr * 1.08), (c1, rr * 1.08), (c1 + 0.002, rr * 0.7)]
        : [(g1, rr * 1.08), (c1, rr * 1.0)],
    sides,
    _metal,
  );
  return f.up(c1);
}

/// A rebuildable's deck in [f], under its plate at [deck]: two posts, a
/// copper coil wound between them, the cotton wick through it with its
/// tails hanging, and the chimney from the plate up to the top.
void _rebuildDeck(
  _Builder b,
  _VFrame f,
  double cr,
  double g0,
  double deck,
  double g1,
  int sides,
) {
  // The plate.
  _vLathe(b, f, [(deck - 0.001, cr * 1.0), (deck, cr * 1.0)], sides, _metal);
  final py = cr * 0.62, zc = g0 + (deck - g0) * 0.5;
  for (final s in const [-1.0, 1.0]) {
    b.rod(f.at(0, s * py, g0), f.at(0, s * py, zc + 0.0016), 0.0009, _metal);
  }
  // The coil: a helix along y between the posts (copper: bronze).
  const turns = 4, steps = 10;
  final rc = cr * 0.24;
  Vector3 coil(double t) {
    final a = t * turns * 2 * math.pi;
    return f.at(
      rc * math.cos(a),
      -py * 0.7 + t * py * 1.4,
      zc + rc * math.sin(a),
    );
  }

  for (var k = 0; k < steps; k++) {
    b.rod(
      coil(k / steps),
      coil((k + 1) / steps),
      0.00045,
      10,
      sides: 3,
      caps: false,
    );
  }
  // The wick through it, its tails bent down at each end (bone: cotton).
  b.rod(
    f.at(0, -py * 0.85, zc),
    f.at(0, py * 0.85, zc),
    rc * 0.75,
    11,
    sides: 4,
  );
  for (final s in const [-1.0, 1.0]) {
    b.rod(
      f.at(0, s * py * 0.85, zc),
      f.at(0, s * py * 1.15, g0 + 0.0015),
      rc * 0.7,
      11,
      sides: 4,
      caps: false,
    );
  }
  // The chimney.
  // (No ends: its foot on the plate, its top under the collar.)
  b.rod(
    f.at(0, 0, deck),
    f.at(0, 0, g1),
    cr * 0.3,
    _metal,
    sides: 6,
    caps: false,
  );
}

/// A cork's colour: the wood material's page slot.
const _cork = 13;

/// The skull bottle's profile (how far up it, 0 to 1; its radius).
const _skullShape = [
  (0.0, 0.85),
  (0.24, 1.0),
  (0.32, 1.35),
  (0.58, 1.68),
  (0.82, 1.45),
  (0.94, 0.85),
  (1.0, 0.5),
];

/// [prof]'s radius at height [z].
double _radiusAt(List<(double, double)> prof, double z) {
  if (z <= prof.first.$1) return prof.first.$2;
  for (var k = 1; k < prof.length; k++) {
    final (z1, r1) = prof[k];
    if (z <= z1) {
      final (z0, r0) = prof[k - 1];
      return r0 + (r1 - r0) * (z - z0) / math.max(1e-9, z1 - z0);
    }
  }
  return prof.last.$2;
}

/// A skull bottle's face on its front ([f]'s +x): two dark eye
/// sockets, a nose and teeth, each on a flat face of the glass ([sides]
/// round, turned half a side).
void _skullFace(_Builder b, _VFrame f, List<(double, double)> prof, int sides) {
  final z0 = prof.first.$1, h = prof.last.$1 - z0;
  final half = math.pi / sides;
  _Panel on(double a, double z) {
    final r = _radiusAt(prof, z) * math.cos(half);
    final n = f.ex * math.cos(a) + f.ey * math.sin(a);
    final v = f.ey * math.cos(a) - f.ex * math.sin(a);
    return _Panel(f.o + f.ez * z + n * r, n, f.ez, v, 0, 0);
  }

  final ze = z0 + h * 0.56, zt = z0 + h * 0.17;
  final re = _radiusAt(prof, ze), rt = _radiusAt(prof, zt);
  for (final s in const [-1.0, 1.0]) {
    _onPanel(b, on(s * half, ze), _ngon(6, re * 0.24), -0.0004, 0.0004, _black);
    // A gap in the teeth either side of the middle.
    _onPanel(
      b,
      on(s * half, zt),
      _rect(rt * 0.09, rt * 0.16),
      -0.0004,
      0.0004,
      _black,
    );
  }
  // The nose: a small dark triangle on the edge between the eyes' faces.
  final zn = z0 + h * 0.4;
  final rn = _radiusAt(prof, zn);
  _onPanel(
    b,
    _Panel(
      f.o + f.ez * zn + f.ex * (rn * math.cos(half)),
      f.ex,
      f.ez,
      f.ey,
      0,
      0,
    ),
    [(rn * 0.14, 0), (-rn * 0.1, rn * 0.12), (-rn * 0.1, -rn * 0.12)],
    -0.0004,
    0.0006,
    _black,
  );
}

/// Half a heart's outline (across, up: up 0 at its point, 1 at the top
/// of its lobes), from the dip at the top round the lobe to the point;
/// [s] -1 for the left half. Each half is convex.
List<(double, double)> _heartHalf(double s) => [
  for (var k = 0; k <= 8; k++)
    () {
      final t = math.pi * k / 8;
      final x = 16 * math.pow(math.sin(t), 3).toDouble();
      final y =
          13 * math.cos(t) -
          5 * math.cos(2 * t) -
          2 * math.cos(3 * t) -
          math.cos(4 * t);
      return (s * x / 16, (y + 17) / 29);
    }(),
];

/// A flat heart-shaped glass on [f], its faces looking along f's x.
void _heartGlass(
  _Builder b,
  _VFrame f,
  double cr,
  double g0,
  double len,
  int slot,
  _Project? paint,
) {
  final w = cr * 2.1, d = cr * 0.85;
  for (final s in const [1.0, -1.0]) {
    b.prism(
      [for (final (x, y) in _heartHalf(s)) (x * w, g0 + y * len)],
      -d,
      d,
      (a, z, x) => f.at(x, a, z),
      slot,
      paint: paint,
      // (The halves meet down the middle: no wall there.)
      open: {8},
    );
  }
}

/// The liquid in a heart glass, up to [top].
void _heartLiquid(
  _Builder b,
  _VFrame f,
  double cr,
  double g0,
  double len,
  double top,
) {
  final w = cr * 2.1 * 0.84, d = cr * 0.85 * 0.8;
  final mid = g0 + len * 0.5;
  for (final s in const [1.0, -1.0]) {
    final cut = _clipBelow([
      for (final (x, y) in _heartHalf(s))
        (x * w, mid + (g0 + y * len - mid) * 0.84),
    ], top);
    if (cut.length < 3) continue;
    b.prism(cut, -d, d, (a, z, x) => f.at(x, a, z), _gem, tone: 0.3);
  }
}

/// The part of convex [poly] where [side] is not positive (<= 0 stays),
/// and which of its edges (k: from point k to the next) lie on the cut.
(List<(double, double)>, Set<int>) _clipTo(
  List<(double, double)> poly,
  double Function((double, double)) side,
) {
  final out = <(double, double)>[];
  final on = <int>{};
  final cutAt = <int>[];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], c = poly[(i + 1) % poly.length];
    final sa = side(a), sc = side(c);
    if (sa <= 0) out.add(a);
    if ((sa <= 0) != (sc <= 0)) {
      final t = sa / (sa - sc);
      out.add((a.$1 + (c.$1 - a.$1) * t, a.$2 + (c.$2 - a.$2) * t));
      cutAt.add(out.length - 1);
    }
  }
  // (The cut edge runs from the point where the outline leaves to the
  // one where it comes back: the two new points.)
  if (cutAt.length == 2) {
    final (i, j) = (cutAt[0], cutAt[1]);
    if (side(poly[0]) <= 0) {
      // Starts inside: leaves at the first, comes back at the second.
      on.add(i);
    } else {
      // Starts outside: the cut edge is the one from the second to the first.
      on.add(j);
    }
  }
  return (out, on);
}

/// The part of convex [poly] (across, up) below [top].
List<(double, double)> _clipBelow(List<(double, double)> poly, double top) {
  final out = <(double, double)>[];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], c = poly[(i + 1) % poly.length];
    final ina = a.$2 <= top, inc = c.$2 <= top;
    if (ina) out.add(a);
    if (ina != inc) {
      final t = (top - a.$2) / (c.$2 - a.$2);
      out.add((a.$1 + (c.$1 - a.$1) * t, top));
    }
  }
  return out;
}

// ---- the mouthpieces

void _vapeTip(
  _Builder b,
  _VFrame f,
  String id,
  double cr,
  double len,
  double wid, [
  double? capR,
]) {
  final r = cr * wid;
  // (Its underside, on the cartridge's top, is left out where the top
  // is as wide: two faces flat on each other.)
  bool under(double k) => r * k > (capR ?? cr);
  switch (id) {
    case 'duckbill':
      _vLathe(
        b,
        f,
        [
          (0, r * 0.9),
          (0.006 * len, r * 1.0),
          (0.02 * len, r * 0.95),
          (0.026 * len, r * 0.7),
        ],
        8,
        _wrap,
        sy: 0.5,
        capLo: under(0.9),
      );
      b.prism(
        _rect(r * 0.4, r * 0.08),
        0.026 * len,
        0.0265 * len,
        (x, y, z) => f.at(x, y, z),
        _black,
        capLo: false,
      );
    case 'round':
      _vLathe(
        b,
        f,
        [
          (0, r * 0.85),
          (0.008 * len, r * 0.95),
          (0.015 * len, r * 0.8),
          (0.02 * len, r * 0.45),
          (0.022 * len, r * 0.15),
        ],
        8,
        _wrap,
        capLo: under(0.85),
      );
    case 'cone':
      _vLathe(
        b,
        f,
        [(0, r * 0.95), (0.003, r * 0.95), (0.032 * len, r * 0.32)],
        8,
        _wrap,
        capLo: under(0.95),
      );
      _vLathe(
        b,
        f,
        [(0.032 * len, r * 0.2), (0.0325 * len, r * 0.2)],
        6,
        _black,
        capLo: false,
      );
    case 'wood':
      // A tall flat wooden paddle, its slit on top.
      _vLathe(
        b,
        f,
        [
          (0, r * 0.95),
          (0.004 * len, r * 1.02),
          (0.03 * len, r * 0.84),
          (0.037 * len, r * 0.62),
        ],
        8,
        _wrap,
        sy: 0.55,
        capLo: under(0.95),
        tone: 0.45,
      );
      b.prism(
        _rect(r * 0.36, r * 0.07),
        0.037 * len,
        0.0375 * len,
        (x, y, z) => f.at(x, y, z),
        _black,
        capLo: false,
      );
    case 'knurled':
      // A knurled metal barrel with a rounded top round its bore.
      final h = 0.019 * len;
      _vLathe(
        b,
        f,
        [
          (0, r * 0.98),
          (0.0015, r * 1.06),
          for (var k = 1; k <= 5; k++)
            (0.0015 + (h - 0.0015) * k / 5, r * 1.06),
        ],
        12,
        _wrap,
        capLo: under(0.98),
        capHi: false,
        knurl: true,
        checker: true,
      );
      _vLathe(
        b,
        f,
        [(h, r * 1.06), (h + 0.0025, r * 0.9), (h + 0.0035, r * 0.55)],
        12,
        _wrap,
        capLo: false,
      );
      _vLathe(
        b,
        f,
        [(h + 0.0035, r * 0.4), (h + 0.0045, r * 0.4)],
        8,
        _black,
        capLo: false,
      );
    case 'ceramic':
      // A dark stem and a round ceramic head on it.
      final s0 = 0.011 * len;
      _vLathe(
        b,
        f,
        [(0, r * 0.85), (s0, r * 0.85)],
        8,
        _black,
        capLo: under(0.85),
        capHi: false,
      );
      _vLathe(
        b,
        f,
        [
          (s0, r * 0.88),
          (s0 + 0.004 * len, r * 1.05),
          (s0 + 0.013 * len, r * 1.02),
          (s0 + 0.019 * len, r * 0.72),
          (s0 + 0.022 * len, r * 0.25),
        ],
        10,
        _wrap,
        tone: 0.55,
      );
    case 'slim':
      // A clearomiser's long narrow neck, flared at its foot.
      _vLathe(
        b,
        f,
        [
          (0, r * 0.95),
          (0.003, r * 0.95),
          (0.011 * len, r * 0.52),
          (0.032 * len, r * 0.47),
          (0.035 * len, r * 0.36),
        ],
        8,
        _wrap,
        capLo: under(0.95),
      );
    default:
      // A wide drip tip: a short broad cup with its bore dark.
      final h = 0.015 * len;
      _vLathe(
        b,
        f,
        [
          (0, r * 1.05),
          (0.003, r * 1.35),
          (h, r * 1.35),
          (h + 0.002, r * 1.15),
        ],
        8,
        _wrap,
        capLo: under(1.05),
      );
      // (Its bore stands a millimetre off the cup's top: never in one
      // plane with it.)
      _vLathe(
        b,
        f,
        [(h + 0.002, r * 0.7), (h + 0.0031, r * 0.7)],
        10,
        _black,
        capLo: false,
      );
  }
}

// ---- the screen, buttons, port and details

void _vapeScreen(_Builder b, _Panel p, double at, double w, double h) {
  final c = _Panel(p.at(at, 0, 0), p.n, p.u, p.v, h, w);
  // (A bezel of four bars round the display: a whole plate behind it
  // would sort through it.)
  const e = 0.0012;
  for (final (a, v, ha, hv) in [
    (h + e / 2, 0.0, e / 2, w + e),
    (-h - e / 2, 0.0, e / 2, w + e),
    (0.0, w + e / 2, h, e / 2),
    (0.0, -w - e / 2, h, e / 2),
  ]) {
    _onPanel(
      b,
      _Panel(c.at(a, v, 0), c.n, c.u, c.v, 0, 0),
      _rect(ha, hv),
      -0.0006,
      0.0014,
      _wrap,
    );
  }
  // The display: painted (the lower right of the painted face).
  b.face(
    [for (final (a, v) in _rect(h, w)) c.at(a, v, 0.0011)],
    _black,
    inside: c.at(0, 0, -0.002),
    tone: 0.3,
    paint: (q) {
      final a = (q - c.c).dot(c.u) / h, v = (q - c.c).dot(c.v) / w;
      return (0.08 + 0.84 * (v + 1) / 2, -0.92 + 0.84 * (a + 1) / 2);
    },
  );
}

/// A round screen of radius [r] on [p], [at] along it: a ring of a
/// bezel round the painted display.
void _vapeRoundScreen(_Builder b, _Panel p, double at, double r) {
  final c = _Panel(p.at(at, 0, 0), p.n, p.u, p.v, r, r);
  const e = 0.0012;
  _vLathe(
    b,
    _VFrame(c.c, c.u, c.v, c.n),
    [(-0.0006, r + e), (0.0014, r + e), (0.0014, r)],
    12,
    _wrap,
    capLo: false,
    capHi: false,
  );
  b.face(
    [for (final (a, v) in _ngon(12, r)) c.at(a, v, 0.0011)],
    _black,
    inside: c.at(0, 0, -0.002),
    tone: 0.3,
    // (Its panel runs across a box lying on its side: the display's up
    // is the panel's across, its right the panel's back along.)
    paint: (q) {
      final x = -(q - c.c).dot(c.u) / r, y = (q - c.c).dot(c.v) / r;
      return (0.08 + 0.84 * (x + 1) / 2, -0.92 + 0.84 * (y + 1) / 2);
    },
  );
}

void _vapeButtonRow(
  _Builder b,
  _Panel p,
  String id,
  double size,
  int count,
  double from,
) {
  final r = 0.0022 * size;
  final poly = switch (id) {
    'triangle' => _ngon(3, r * 1.25, math.pi),
    'square' => _rect(r * 0.9, r * 0.9),
    'hex' => _ngon(6, r * 1.15),
    'bars' => _rect(r * 0.45, r * 1.2),
    _ => _ngon(8, r),
  };
  for (var k = 0; k < count.clamp(1, 3); k++) {
    final a = (from - r * 1.3 - k * r * 2.8).clamp(-p.hu, p.hu);
    final q = _Panel(p.at(a, 0, 0), p.n, p.u, p.v, 0, 0);
    _onPanel(b, q, poly, -0.0006, 0.0018, _wrap, tone: 0.3);
  }
}

void _vapePort(_Builder b, _Panel p, String id) {
  final (outer, inner) = switch (id) {
    'micro' => (
      [
        (-0.0024, -0.0011),
        (0.0024, -0.0011),
        (0.0018, 0.0011),
        (-0.0018, 0.0011),
      ],
      [
        (-0.0016, -0.0005),
        (0.0016, -0.0005),
        (0.0012, 0.0005),
        (-0.0012, 0.0005),
      ],
    ),
    'barrel' => (_ngon(8, 0.0026), _ngon(8, 0.0016)),
    _ => (_roundRect(0.0032, 0.0013, 0.0012, 1), _rect(0.0024, 0.0006)),
  };
  _onPanel(b, p, outer, -0.0005, 0.0006, _metal, tone: 0.3);
  _onPanel(b, p, inner, 0.0006, 0.0008, _black);
  if (id == 'barrel') {
    _onPanel(b, p, _ngon(4, 0.0005), 0.0008, 0.0011, _metal);
  }
}

void _vapeTrim(_Builder b, _VBody f, String id) {
  final screws = id == 'screws' || id == 'both';
  final strip = id == 'strip' || id == 'both';
  final p = f.front;
  if (screws) {
    b.tagged(WeaponSlot.trim, () {
      final at = f.round
          ? [(p.hu * 1.05, 0.0), (-p.hu * 1.05, 0.0)]
          : [
              for (final a in [p.hu * 1.02, -p.hu * 1.02])
                for (final c in [p.hv * 1.05, -p.hv * 1.05]) (a, c),
            ];
      for (final (a, c) in at) {
        b.stud(p.at(a, c, 0), p.n, 0.0013, _metal, height: 0.35);
      }
    }, role: 'screws');
  }
  if (!strip) return;
  final ring = f.ring;
  if (f.round && ring != null) {
    final (rf, r) = ring;
    _vLathe(
      b,
      rf,
      // (The band stands 2 mm off the body's facets.)
      [
        (-0.002, r + 0.0002),
        (-0.002, r + 0.002),
        (0.002, r + 0.002),
        (0.002, r + 0.0002),
      ],
      12,
      _gem,
      capLo: false,
      capHi: false,
      tone: 0.2,
    );
  } else {
    final s = f.side;
    _onPanel(b, s, _rect(s.hu, 0.0011), -0.0003, 0.0012, _gem, tone: 0.2);
  }
}

// ---- the painted face: pattern, glass picture, screen

int _vapePaint(
  double x,
  double y,
  WeaponColors c,
  int finish,
  int decal,
  int crack,
  ClearTint tint,
  int show,
) {
  if (y > 0) return _vapePattern(finish, x, y * 2 - 1, c);
  if (x < 0) return _vapeGlass(x * 2 + 1, y * 2 + 1, c, decal, crack, tint);
  return _vapeDisplay(x * 2 - 1, y * 2 + 1, c, show);
}

int _vapePattern(int finish, double x, double v, WeaponColors c) {
  final m = c.main;
  final i = ((x + 1) * 32).floor(), j = ((v + 1) * 16).floor();
  switch (finish) {
    case 2: // matte plastic
      return _mix(m, 0xFF14101E, 0.04 + 0.05 * _hash(i, j));
    case 3: // carbon fibre: a two-by-two twill
      final base = mixColor(0xFF1A1B20, m, 0.15);
      final across = ((i ~/ 2 + j ~/ 2) % 2) == 0;
      final lit = across ? i % 2 == 0 : j % 2 == 0;
      return across
          ? (lit ? _lighter(base, 0.22) : _lighter(base, 0.08))
          : (lit ? _rgb(base) : _darker(base, 0.15));
    case 4: // rainbow anodised
      final (h0, _, _) = _hsv(m);
      final h = (h0 + (v + 1) * 0.42 + x * 0.12) % 1.0;
      final shine = math.max(0.0, 1 - (x + 0.35).abs() * 3);
      return _mix(_fromHsv(h, 0.62, 0.88), 0xFFFFFFFF, shine * 0.35);
    case 5: // splatter
      for (var k = 0; k < 3; k++) {
        final ci = (i + k * 5) ~/ 7, cj = (j + k * 3) ~/ 5;
        final cx = (ci + _hash(ci, cj + k * 17)) * 7 - k * 5;
        final cy = (cj + _hash(cj + 31, ci + k)) * 5 - k * 3;
        final r = 0.8 + 2.2 * _hash(ci + 7, cj + 3 + k);
        final dx = i - cx, dy = (j - cy) * 1.4;
        if (dx * dx + dy * dy < r * r) {
          return _rgb(switch (k) {
            0 => c.second,
            1 => c.gem,
            _ => 0xFFF4F4F8,
          });
        }
      }
      return _rgb(m);
    case 6: // marble
      final w = math.sin(
        (x * 2.2 + v * 3.1 + 0.9 * math.sin(v * 4.7 + x * 2.3)) * 3.2,
      );
      final base = _lighter(m, 0.3);
      if (w.abs() < 0.07) return _darker(c.second, 0.1);
      if (w.abs() < 0.2) return _mix(0xFF000000 | base, c.second, 0.45);
      return base;
    case 7: // resin and stabilised wood
      final s = math.sin(x * 3.8 + 2.2 * math.sin(v * 2.6 + x * 1.7) + v * 1.5);
      if (s > 0.25) return _mix(m, 0xFFFFFFFF, 0.1 * _hash(i, j));
      if (s > -0.05) return _rgb(c.second);
      final g = math.sin((v * 9 + s * 4) * 3) > 0.4;
      return g ? 0x4A2C16 : 0x7A4A28;
    case 8: // wood grain
      final g = math.sin((v * 7 + 0.9 * math.sin(x * 3 + v * 2)) * 4);
      return g > 0.6
          ? _darker(m, 0.32)
          : g > 0
          ? _darker(m, 0.14)
          : _rgb(m);
    case 10: // a fade from the main colour at the bottom to the second
      final t = ((v + 0.85) / 1.7).clamp(0.0, 1.0);
      return _mix(m, c.second, t * t * (3 - 2 * t));
    case 9: // flames licking up from the bottom over the body's colour
      final edge =
          -0.25 +
          0.45 * math.pow(math.sin(x * 4.2 + 0.6).abs(), 1.6) +
          0.12 * math.sin(x * 11 + 1.3);
      if (v < edge - 0.42) return 0xFFE040;
      if (v < edge - 0.2) return 0xFF9A20;
      if (v < edge) return 0xE8401C;
      return _rgb(m);
    default:
      return _rgb(m);
  }
}

/// The glass's picture (x, y each -1 to 1): the tint itself where there
/// is none (it filters what shows through), the picture's colours and
/// dark cracks over it.
int _vapeGlass(
  double x,
  double y,
  WeaponColors c,
  int decal,
  int crack,
  ClearTint tint,
) {
  final g = tint.color;
  if (decal < 0) {
    // Stained glass: panes of the colours in a skewed grid, dark leading.
    final u = (x + 1) * 2.2 + y * 0.6, w = (y + 1) * 2.4 - x * 0.4;
    if ((u - u.round()).abs() < 0.08 || (w - w.round()).abs() < 0.08) {
      return 0x34323A;
    }
    final pane = [
      c.second,
      c.gem,
      c.wrap,
      c.main,
    ][(u.floor() * 3 + w.floor() * 5) % 4];
    return _mix(_mix(pane, 0xFFFFFFFF, 0.3), g, 0.35);
  }
  if (crack > 0) {
    const lines = [
      [(-0.9, 0.7), (-0.35, 0.25), (0.1, 0.4), (0.85, -0.15)],
      [(-0.35, 0.25), (-0.15, -0.45), (0.3, -0.9)],
      [(0.1, 0.4), (0.4, 0.85)],
      [(-0.15, -0.45), (-0.7, -0.75)],
    ];
    for (final l in lines) {
      if (_toLine(x, y, l) < 0.05) return _mix(g, 0xFF2A2A34, 0.75);
    }
  }
  final tx = ((x + 1) * 16).floor(), ty = ((1 - y) * 16).floor();
  final on = switch (decal) {
    1 => ((x + y) * 3).floor().isEven,
    2 =>
      _star(x, y, -0.45, 0.45, 0.42) ||
          _star(x, y, 0.45, -0.1, 0.35) ||
          _star(x, y, -0.2, -0.6, 0.28),
    3 => _heart(x + 0.4, y - 0.35, 0.42) || _heart(x - 0.4, y + 0.35, 0.42),
    4 => y < -0.55 + 0.55 * math.pow(math.sin(x * 7 + 1).abs(), 2),
    5 => [(-0.4, 0.5, 0.3), (0.35, 0.1, 0.22), (-0.1, -0.5, 0.35)].any(
      (e) =>
          ((x - e.$1) * (x - e.$1) + (y - e.$2) * (y - e.$2) - e.$3 * e.$3)
              .abs() <
          0.06,
    ),
    6 => _bitmap(_cat, tx - 4, ty - 6, 3),
    _ => false,
  };
  if (!on) return _rgb(g);
  return switch (decal) {
    4 => y < -0.75 ? _rgb(c.gem) : 0xFF8A20,
    5 => _rgb(c.wrap),
    _ => _rgb(c.second),
  };
}

bool _heart(double x, double y, double s) {
  final a = x / s, b = y / s;
  final q = a * a + b * b - 1;
  return q * q * q - a * a * b * b * b < 0;
}

/// Whether texel (x, y) is lit in [rows] drawn [k] texels a pixel.
bool _bitmap(List<String> rows, int x, int y, int k) {
  if (x < 0 || y < 0) return false;
  final r = y ~/ k, c = x ~/ k;
  return r < rows.length && c < rows[r].length && rows[r][c] == '#';
}

const _cat = [
  '#......#',
  '##....##',
  '########',
  '#.#..#.#',
  '########',
  '.######.',
  '..#..#..',
];

const _pet = [
  '..##....##..',
  '.#..#..#..#.',
  '#..........#',
  '#..##..##..#',
  '#..##..##..#',
  '#..........#',
  '#...#..#...#',
  '#....##....#',
  '.#........#.',
  '..########..',
];

const _digits = <String, List<String>>{
  '4': ['#.#', '#.#', '###', '..#', '..#'],
  '0': ['###', '#.#', '#.#', '#.#', '###'],
  'W': ['#.#', '#.#', '#.#', '###', '#.#'],
};

/// The screen (x, y each -1 to 1): dark glass, its numbers, battery bars
/// or pixel pet in the glow colour.
int _vapeDisplay(double x, double y, WeaponColors c, int show) {
  final tx = ((x + 1) * 16).floor(), ty = ((1 - y) * 16).floor();
  final bg = mixColor(0xFF0C1014, c.gem, 0.1);
  final glow = _rgb(c.gem);
  if (tx <= 0 || ty <= 0 || tx >= 31 || ty >= 31) return _darker(bg, 0.4);
  final bool on;
  switch (show) {
    case 1:
      // A battery: its outline, nub and three bars.
      final inBox = tx >= 4 && tx <= 25 && ty >= 10 && ty <= 21;
      final edge = inBox && (tx == 4 || tx == 25 || ty == 10 || ty == 21);
      final nub = tx >= 26 && tx <= 27 && ty >= 13 && ty <= 18;
      final bar =
          ty >= 12 && ty <= 19 && tx >= 6 && tx <= 23 && (tx - 6) % 6 < 5;
      on = edge || nub || bar;
    case 2:
      on = _bitmap(_pet, tx - 4, ty - 6, 2);
    default:
      // "40W" and a little battery over it.
      var hit = false;
      for (final (k, ch) in const ['4', '0', 'W'].indexed) {
        if (_bitmap(_digits[ch]!, tx - (5 + k * 8), ty - 12, 2)) hit = true;
      }
      final small =
          ty >= 5 &&
          ty <= 8 &&
          tx >= 20 &&
          tx <= 27 &&
          (tx == 20 || tx == 27 || ty == 5 || ty == 8 || tx < 25);
      on = hit || small;
  }
  return on ? glow : _rgb(bg);
}

/// Whether [d]'s body is an all-in-one's: it holds its own oil, and no
/// cartridge hangs on it.
bool vapeOwnTank(WeaponDesign d) => const {
  'pill',
  'tallSquare',
  'slimFlat',
  'pod',
}.contains(d.partAt(WeaponSlot.body)?.id);

/// Whether [slot]'s part (or its option [option]) makes a difference on
/// [d]: an all-in-one's own tank takes only the oil's glass and fill, the
/// mouthpiece's width and the slots (a game's), and a cup's straw stands
/// where the mouthpiece would.
bool vapeOptionShows(WeaponDesign d, WeaponSlot slot, [String? option]) =>
    switch (slot) {
      WeaponSlot.cart when vapeOwnTank(d) => const {
        'count',
        'fill',
        'glass',
        'width',
      }.contains(option),
      WeaponSlot.tip when d.partAt(WeaponSlot.body)?.id == 'cup' =>
        option != null && option != 'finish',
      _ => true,
    };

/// How many cartridge slots [d] has (a game's materia slots; 0: not a
/// vape wand).
int vapeSlots(WeaponDesign d) {
  if (d.weaponTypeOf?.kind != WeaponKind.vape) return 0;
  return d.option(WeaponSlot.cart, vapeSlotsOption).round();
}
