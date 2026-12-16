/// Mushrooms, mix and match, from the owner's photos: a cap shape (round,
/// flat, bell, tall cone, umbrella, wavy, funnel, honeycomb head) on a
/// stem, or a whole form of its own (puffball, cups, shelf fans, coral,
/// shaggy spines, jelly, earthstar, fingers); what is under the cap
/// (gills, pores, ridges, teeth), the stem (slender, stout, bulb foot,
/// cup at the foot, shaggy), a ring or hanging skirt, the cap's pattern
/// (spots, stripes, scales, frosting, speckles, a fade, rings of colour),
/// ink drips or red drops, a net veil, eyes, glow, and one to five
/// together. The geometry is `mushroom_build.dart`'s, the page's paint
/// `mushroom_paint.dart`'s.
library;

import 'design.dart';
import 'registry.dart';

/// What makes a form: its cap's (or body's) radius in metres, the stem
/// height for that radius, and the parts it starts with.
class MushForm {
  const MushForm(
    this.id,
    this.label,
    this.radius,
    this.parts, {
    this.note = '',
    this.stemK = 1,
  });
  final String id, label, note;
  final double radius;

  /// The stem's height over the cap's radius (capped forms).
  final double stemK;
  final Map<String, String> parts;
}

const mushForms = <MushForm>[
  MushForm(
    'convex',
    'Round cap',
    0.035,
    {
      'mushUnder': 'gills', 'mushStem': 'stout', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 1.5,
    note: 'A domed cap: toadstools, boletes',
  ),
  MushForm(
    'flat',
    'Flat cap',
    0.04,
    {
      'mushUnder': 'gills', 'mushStem': 'stout', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 1.1,
    note: 'Opened out flat',
  ),
  MushForm(
    'bell',
    'Bell cap',
    0.02,
    {
      'mushUnder': 'gills', 'mushStem': 'slender', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 2.6,
    note: 'Bonnets, liberty caps',
  ),
  MushForm(
    'cone',
    'Tall cone',
    0.022,
    {
      'mushUnder': 'gills', 'mushStem': 'slender', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 2.4,
    note: 'Waxcaps, ink caps',
  ),
  MushForm(
    'umbrella',
    'Umbrella',
    0.026,
    {
      'mushUnder': 'gills', 'mushStem': 'slender', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 2.6,
    note: 'Wide and thin, a knob on top',
  ),
  MushForm(
    'wavy',
    'Wavy cap',
    0.022,
    {
      'mushUnder': 'gills', 'mushStem': 'slender', 'mushRing': 'none', //
      'mushSurface': 'stripes', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 2.4,
    note: 'A rim that rises and falls',
  ),
  MushForm(
    'funnel',
    'Funnel',
    0.03,
    {
      'mushUnder': 'ridges', 'mushStem': 'stout', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 1.3,
    note: 'Chanterelles, trumpets',
  ),
  MushForm(
    'morel',
    'Honeycomb head',
    0.016,
    {
      'mushUnder': 'smooth', 'mushStem': 'stout', 'mushRing': 'none', //
      'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
      'mushEyes': 'none',
    },
    stemK: 1.6,
    note: 'Morels, stinkhorns',
  ),
  MushForm('puffball', 'Puffball', 0.06, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: 'A round ball'),
  MushForm('cup', 'Cups', 0.022, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'fade', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: 'Elf cups: bright inside'),
  MushForm('shelf', 'Shelf fans', 0.055, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'zones', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: 'Turkey tail, reishi: fans off a log'),
  MushForm('coral', 'Coral', 0.045, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'fade', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: 'Forking branches'),
  MushForm('shaggy', 'Shaggy spines', 0.05, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: "Lion's mane: hanging teeth"),
  MushForm('jelly', 'Jelly', 0.035, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: 'Folded lobes'),
  MushForm('earthstar', 'Earthstar', 0.04, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'plain', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: 'A ball on a star'),
  MushForm('fingers', 'Fingers', 0.03, {
    'mushUnder': 'smooth', 'mushStem': 'slender', 'mushRing': 'none', //
    'mushSurface': 'fade', 'mushDrips': 'none', 'mushVeil': 'none',
    'mushEyes': 'none',
  }, note: "Dead man's fingers, dipsticks"),
];

MushForm mushFormOf(String id) =>
    mushForms.firstWhere((f) => f.id == id, orElse: () => mushForms.first);

String mushFormIn(GameItemDesign d) =>
    mushFormOf(d.part('mushForm', 'convex')).id;

/// A cap on a stem (the honeycomb head too).
const mushCapped = {
  'convex', 'flat', 'bell', 'cone', 'umbrella', 'wavy', 'funnel', 'morel', //
};

/// A cap with an underside (gills, pores...).
const mushGilled = {
  'convex',
  'flat',
  'bell',
  'cone',
  'umbrella',
  'wavy',
  'funnel',
};

const _veilForms = {'convex', 'flat', 'bell', 'cone', 'umbrella', 'morel'};
const _eyeForms = {
  'convex', 'flat', 'bell', 'cone', 'umbrella', 'morel', 'puffball', //
};
const _inkForms = {'convex', 'flat', 'bell', 'cone', 'umbrella', 'wavy'};
const _dropForms = {'convex', 'flat', 'bell', 'cone', 'umbrella', 'puffball'};

/// Forms that come one at a time (they are a group already).
const _alone = {'shelf', 'coral', 'fingers'};

bool _capped(GameItemDesign d) => mushCapped.contains(mushFormIn(d));
bool _gilled(GameItemDesign d) => mushGilled.contains(mushFormIn(d));

List<String> _surfaces(String form) => switch (form) {
  'morel' => const ['plain', 'fade', 'speckled'],
  'puffball' => const [
    'plain',
    'spots',
    'scales',
    'frosted',
    'speckled',
    'fade',
  ],
  'cup' => const ['plain', 'fade', 'frosted', 'speckled'],
  'shelf' => const ['zones', 'fade', 'plain', 'frosted'],
  'coral' ||
  'fingers' ||
  'jelly' ||
  'earthstar' ||
  'shaggy' => const ['plain', 'fade', 'speckled'],
  _ => const [
    'plain', 'spots', 'stripes', 'scales', 'frosted', 'speckled', 'fade', //
    'zones',
  ],
};

final List<ItemSlot> mushSlots = [
  ItemSlot(
    'mushForm',
    'Kind',
    [for (final f in mushForms) ItemOption(f.id, f.label, note: f.note)],
    area: 'type',
    family: 'mushroom',
  ),
  const ItemSlot(
    'mushSurface',
    'Pattern',
    [
      ItemOption('plain', 'Plain'),
      ItemOption('spots', 'Spots', note: 'Raised flecks, as on a toadstool'),
      ItemOption('stripes', 'Stripes', note: 'From the middle to the rim'),
      ItemOption('scales', 'Scales', note: 'Shaggy, pointed'),
      ItemOption('frosted', 'Frosted', note: 'White fluff, a ragged rim'),
      ItemOption('speckled', 'Speckled'),
      ItemOption('fade', 'Two-tone fade'),
      ItemOption('zones', 'Rings of colour', note: 'As on a turkey tail'),
    ],
    area: 'cap',
    family: 'mushroom',
    allowed: _surfaceAllowed,
  ),
  ItemSlot(
    'mushDrips',
    'Drips',
    const [
      ItemOption('none', 'None'),
      ItemOption('ink', 'Ink drips', note: 'Hanging off the rim'),
      ItemOption('bleeding', 'Red drops', note: 'Beads on top'),
    ],
    area: 'cap',
    family: 'mushroom',
    allowed: (d) {
      final f = mushFormIn(d);
      return [
        'none',
        if (_inkForms.contains(f)) 'ink',
        if (_dropForms.contains(f)) 'bleeding',
      ];
    },
    when: (d) {
      final f = mushFormIn(d);
      return _inkForms.contains(f) || _dropForms.contains(f);
    },
  ),
  ItemSlot(
    'mushEyes',
    'Eyes',
    const [
      ItemOption('none', 'None'),
      ItemOption('one', 'One eye'),
      ItemOption('two', 'Two eyes'),
    ],
    area: 'cap',
    family: 'mushroom',
    allowed: (d) => _eyeForms.contains(mushFormIn(d))
        ? const ['none', 'one', 'two']
        : const ['none'],
    when: (d) => _eyeForms.contains(mushFormIn(d)),
  ),
  ItemSlot(
    'mushUnder',
    'Underside',
    const [
      ItemOption('gills', 'Gills'),
      ItemOption('pores', 'Pores', note: 'A sponge, as on a bolete'),
      ItemOption('ridges', 'Ridges', note: 'Forked, running down the stem'),
      ItemOption('teeth', 'Teeth', note: 'Little hanging spines'),
      ItemOption('smooth', 'Smooth'),
    ],
    area: 'under',
    family: 'mushroom',
    allowed: (d) => switch (mushFormIn(d)) {
      'funnel' => const ['ridges', 'gills', 'smooth'],
      final f when mushGilled.contains(f) => const [
        'gills',
        'pores',
        'teeth',
        'smooth',
      ],
      _ => const ['smooth'],
    },
    when: _gilled,
  ),
  ItemSlot(
    'mushVeil',
    'Net veil',
    const [
      ItemOption('none', 'None'),
      ItemOption('net', 'Lace net', note: 'Hanging from the rim, a stinkhorn'),
    ],
    area: 'under',
    family: 'mushroom',
    allowed: (d) =>
        _veilForms.contains(mushFormIn(d)) && d.part('mushDrips') != 'ink'
        ? const ['none', 'net']
        : const ['none'],
    when: (d) => _veilForms.contains(mushFormIn(d)),
  ),
  ItemSlot(
    'mushStem',
    'Stem',
    const [
      ItemOption('slender', 'Slender'),
      ItemOption('stout', 'Stout'),
      ItemOption('bulb', 'Bulb foot'),
      ItemOption('volva', 'Cup at the foot'),
      ItemOption('shaggy', 'Shaggy'),
    ],
    area: 'stem',
    family: 'mushroom',
    allowed: (d) => _capped(d)
        ? const ['slender', 'stout', 'bulb', 'volva', 'shaggy']
        : const ['slender'],
    when: _capped,
  ),
  ItemSlot(
    'mushRing',
    'Ring',
    const [
      ItemOption('none', 'None'),
      ItemOption('ring', 'Ring'),
      ItemOption('skirt', 'Hanging skirt'),
    ],
    area: 'stem',
    family: 'mushroom',
    allowed: (d) {
      final f = mushFormIn(d);
      return _capped(d) && f != 'funnel' && f != 'morel'
          ? const ['none', 'ring', 'skirt']
          : const ['none'];
    },
    when: (d) {
      final f = mushFormIn(d);
      return _capped(d) && f != 'funnel' && f != 'morel';
    },
  ),
  const ItemSlot(
    'mushGlow',
    'Glow',
    [ItemOption('off', 'Off'), ItemOption('on', 'Glows in the dark')],
    area: 'colour',
    family: 'mushroom',
  ),
  ItemSlot(
    'mushGroup',
    'How many',
    const [
      ItemOption('one', 'One'),
      ItemOption('two', 'Two'),
      ItemOption('three', 'Three'),
      ItemOption('five', 'Five, a cluster'),
    ],
    area: 'group',
    family: 'mushroom',
    allowed: (d) => _alone.contains(mushFormIn(d))
        ? const ['one']
        : const ['one', 'two', 'three', 'five'],
    when: (d) => !_alone.contains(mushFormIn(d)),
  ),
];

List<String> _surfaceAllowed(GameItemDesign d) => _surfaces(mushFormIn(d));

/// Earthy, bright and glowing colours for caps.
const mushSwatches = <int>[
  0xFFD23A2E, 0xFFE8304E, 0xFFFF8A1F, 0xFFF4A420, 0xFFFFE36E, 0xFFF2E26B, //
  0xFFA8E61D, 0xFF5FE07A, 0xFF2AA39A, 0xFF19D3F0, 0xFF3460F4, 0xFF8A4BFF,
  0xFFC7B3F0, 0xFFFF3EA5, 0xFFF58BB4, 0xFFF4EFE2, 0xFFE9E6DD, 0xFFD8CDB4,
  0xFFB8732A, 0xFF7A4E2D, 0xFF5A3A24, 0xFF3B1A12, 0xFF7A1F33, 0xFF2E3A6E,
  0xFF4A4D57, 0xFF26262B,
];

final List<ItemChannel> mushChannels = [
  const ItemChannel(
    'mushCap',
    'Cap',
    0xFFD23A2E,
    area: 'cap',
    family: 'mushroom',
    swatches: mushSwatches,
  ),
  ItemChannel(
    'mushPattern',
    'Pattern',
    0xFFF4EFE2,
    area: 'cap',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) => d.part('mushSurface') != 'plain',
  ),
  ItemChannel(
    'mushUnder',
    'Underside',
    0xFFF4EFE2,
    area: 'under',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) =>
        _gilled(d) ||
        const {'cup', 'earthstar', 'shelf'}.contains(mushFormIn(d)),
  ),
  ItemChannel(
    'mushStem',
    'Stem',
    0xFFF4EFE2,
    area: 'stem',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) =>
        _capped(d) ||
        const {
          'puffball',
          'cup',
          'shaggy',
          'earthstar',
        }.contains(mushFormIn(d)),
  ),
  ItemChannel(
    'mushDrip',
    'Drips',
    0xFF26262B,
    area: 'cap',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) => d.part('mushDrips') != 'none',
  ),
  ItemChannel(
    'mushEye',
    'Eye',
    0xFF2AA39A,
    area: 'cap',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) => d.part('mushEyes') != 'none',
  ),
  ItemChannel(
    'mushVeil',
    'Veil',
    0xFFF4EFE2,
    area: 'under',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) => d.part('mushVeil') == 'net',
  ),
  ItemChannel(
    'mushGlowColor',
    'Glow',
    0xFFA8E61D,
    area: 'colour',
    family: 'mushroom',
    swatches: mushSwatches,
    when: (d) => d.part('mushGlow') == 'on',
  ),
];

final List<ItemSlider> mushSliders = [
  const ItemSlider('mushSize', 'Size', area: 'shape', family: 'mushroom'),
  ItemSlider(
    'mushWidth',
    'Cap width',
    area: 'shape',
    family: 'mushroom',
    when: (d) => !_alone.contains(mushFormIn(d)),
  ),
  const ItemSlider('mushHeight', 'Height', area: 'shape', family: 'mushroom'),
  ItemSlider(
    'mushLean',
    'Lean',
    area: 'shape',
    family: 'mushroom',
    when: (d) => _capped(d) || mushFormIn(d) == 'fingers',
  ),
];

/// A mushroom slot's choice when a design has none: its form's.
String? mushDefault(String slot, GameItemDesign d) => slot.startsWith('mush')
    ? switch (slot) {
        'mushGlow' => 'off',
        'mushGroup' => 'one',
        _ => mushFormOf(d.part('mushForm', 'convex')).parts[slot],
      }
    : null;

/// What follows the form.
const mushFollowMain = <String>[
  'mushUnder',
  'mushStem',
  'mushRing',
  'mushSurface',
  'mushDrips',
  'mushVeil',
];

/// Colourways: bold sets first; Forest Floor is the one calm set.
const mushColorways = <ItemColorway>[
  ItemColorway('Toadstool', {
    'mushCap': 0xFFD23A2E,
    'mushPattern': 0xFFF4EFE2,
    'mushUnder': 0xFFF4EFE2, //
    'mushStem': 0xFFF4EFE2, 'mushDrip': 0xFF8B0F1E, 'mushEye': 0xFF2AA39A,
    'mushVeil': 0xFFF4EFE2, 'mushGlowColor': 0xFFFFE36E,
  }),
  ItemColorway('Bubblegum', {
    'mushCap': 0xFFFF3EA5,
    'mushPattern': 0xFFA9E6C9,
    'mushUnder': 0xFFF58BB4, //
    'mushStem': 0xFFF4EFE2, 'mushDrip': 0xFF8A4BFF, 'mushEye': 0xFF19D3F0,
    'mushVeil': 0xFFA9E6C9, 'mushGlowColor': 0xFFFF3EA5,
  }),
  ItemColorway('Toxic Lime', {
    'mushCap': 0xFFA8E61D,
    'mushPattern': 0xFF26262B,
    'mushUnder': 0xFF2AA39A, //
    'mushStem': 0xFF4A4D57, 'mushDrip': 0xFFA8E61D, 'mushEye': 0xFFFF3EA5,
    'mushVeil': 0xFFA8E61D, 'mushGlowColor': 0xFFA8E61D,
  }),
  ItemColorway('Midnight Ink', {
    'mushCap': 0xFF2E3A6E,
    'mushPattern': 0xFF19D3F0,
    'mushUnder': 0xFF26262B, //
    'mushStem': 0xFFC7B3F0, 'mushDrip': 0xFF19D3F0, 'mushEye': 0xFFFFE36E,
    'mushVeil': 0xFFC7B3F0, 'mushGlowColor': 0xFF19D3F0,
  }),
  ItemColorway('Grape Soda', {
    'mushCap': 0xFF8A4BFF,
    'mushPattern': 0xFFF2E26B,
    'mushUnder': 0xFFC7B3F0, //
    'mushStem': 0xFFF58BB4, 'mushDrip': 0xFFFF3EA5, 'mushEye': 0xFFA8E61D,
    'mushVeil': 0xFFF2E26B, 'mushGlowColor': 0xFFC7B3F0,
  }),
  ItemColorway('Sherbet', {
    'mushCap': 0xFFFF8A1F,
    'mushPattern': 0xFFF58BB4,
    'mushUnder': 0xFFFFE36E, //
    'mushStem': 0xFFE9E6DD, 'mushDrip': 0xFFE8304E, 'mushEye': 0xFF3460F4,
    'mushVeil': 0xFFF58BB4, 'mushGlowColor': 0xFFFFE36E,
  }),
  ItemColorway('Mall Teal', {
    'mushCap': 0xFF2AA39A,
    'mushPattern': 0xFFF4EFE2,
    'mushUnder': 0xFFF58BB4, //
    'mushStem': 0xFFF4EFE2, 'mushDrip': 0xFFFF8A1F, 'mushEye': 0xFFFF8A1F,
    'mushVeil': 0xFFF4EFE2, 'mushGlowColor': 0xFF5FE07A,
  }),
  ItemColorway('Ghost Light', {
    'mushCap': 0xFFE9E6DD,
    'mushPattern': 0xFF5FE07A,
    'mushUnder': 0xFFA9E6C9, //
    'mushStem': 0xFFE9E6DD, 'mushDrip': 0xFF5FE07A, 'mushEye': 0xFF8A4BFF,
    'mushVeil': 0xFFA9E6C9, 'mushGlowColor': 0xFF5FE07A,
  }),
  ItemColorway('Rust Mustard', {
    'mushCap': 0xFFD4A21F,
    'mushPattern': 0xFF7A1F33,
    'mushUnder': 0xFFB8532A, //
    'mushStem': 0xFFE6D9A8, 'mushDrip': 0xFF7A1F33, 'mushEye': 0xFF2E3A6E,
    'mushVeil': 0xFFE6D9A8, 'mushGlowColor': 0xFFFF8A1F,
  }),
  ItemColorway('Forest Floor', {
    'mushCap': 0xFF7A4E2D,
    'mushPattern': 0xFFD8CDB4,
    'mushUnder': 0xFFE6D9A8, //
    'mushStem': 0xFFE9E6DD, 'mushDrip': 0xFF3B1A12, 'mushEye': 0xFF5A3A24,
    'mushVeil': 0xFFE9E6DD, 'mushGlowColor': 0xFFF2E26B,
  }),
];

/// [w] put on [d].
GameItemDesign withMushColorway(GameItemDesign d, ItemColorway w) =>
    w.applyTo(d);

/// A mushroom's own randomness (where its spots, drips and neighbours
/// go): the same design always gives the same one.
int mushSeedOf(GameItemDesign d) {
  var h = 17;
  final keys = d.parts.keys.toList()..sort();
  for (final k in keys) {
    for (final c in '$k=${d.parts[k]};'.codeUnits) {
      h = (h * 31 + c) & 0x3FFFFFFF;
    }
  }
  for (final k in const ['mushSize', 'mushWidth', 'mushHeight', 'mushLean']) {
    h = (h * 31 + ((d.sliders[k] ?? 0) * 100).round()) & 0x3FFFFFFF;
  }
  return h;
}

// ------------------------------------------------------------ presets

GameItemDesign _m(
  String name,
  String form,
  Map<String, String> parts, {
  ItemColorway? way,
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'mushroom',
  parts: {'mushForm': form, ...parts},
  colors: {...?way?.colors, ...colors},
  sliders: sliders,
);

final List<GameItemDesign> mushPresets = [
  _m('Fly Agaric', 'convex', {
    'mushSurface': 'spots', 'mushStem': 'bulb', 'mushRing': 'skirt', //
    'mushUnder': 'gills',
  }, way: mushColorways[0]),
  _m(
    'Toadstool Patch',
    'convex',
    {
      'mushSurface': 'spots', 'mushStem': 'bulb', 'mushUnder': 'gills', //
      'mushGroup': 'five',
    },
    way: mushColorways[1],
    sliders: {'mushSize': -0.3},
  ),
  _m(
    'Ink Cap',
    'cone',
    {
      'mushSurface': 'scales', 'mushDrips': 'ink', 'mushStem': 'slender', //
      'mushRing': 'ring', 'mushUnder': 'gills',
    },
    colors: {
      'mushCap': 0xFF4A4D57,
      'mushPattern': 0xFFE9E6DD,
      'mushUnder': 0xFF26262B, //
      'mushStem': 0xFFF4EFE2, 'mushDrip': 0xFF26262B,
    },
    sliders: {'mushHeight': 0.3},
  ),
  _m(
    'Striped Parachute',
    'wavy',
    {
      'mushSurface': 'stripes', 'mushUnder': 'gills', 'mushStem': 'slender', //
      'mushGroup': 'two',
    },
    colors: {
      'mushCap': 0xFFF4EFE2,
      'mushPattern': 0xFF8B0F1E,
      'mushUnder': 0xFFF4EFE2, //
      'mushStem': 0xFF7A1F33,
    },
  ),
  _m(
    'Frosted Parasol',
    'umbrella',
    {
      'mushSurface': 'frosted', 'mushUnder': 'gills', 'mushStem': 'shaggy', //
    },
    colors: {
      'mushCap': 0xFFC7B3F0,
      'mushPattern': 0xFFF4EFE2,
      'mushUnder': 0xFFF4EFE2, //
      'mushStem': 0xFFE9E6DD,
    },
    sliders: {'mushLean': 0.35},
  ),
  _m(
    'Blue Pinkgill',
    'umbrella',
    {
      'mushSurface': 'plain', 'mushUnder': 'gills', 'mushStem': 'slender', //
    },
    colors: {
      'mushCap': 0xFF59B8FF, 'mushUnder': 0xFF3D7BD9, 'mushStem': 0xFF59B8FF, //
    },
    sliders: {'mushLean': -0.2, 'mushHeight': 0.2},
  ),
  _m(
    'Eyeball Mushrooms',
    'bell',
    {
      'mushEyes': 'one', 'mushSurface': 'fade', 'mushStem': 'slender', //
      'mushRing': 'ring', 'mushGroup': 'three',
    },
    colors: {
      'mushCap': 0xFF8A4BFF,
      'mushPattern': 0xFFF58BB4,
      'mushUnder': 0xFF26262B, //
      'mushStem': 0xFFF4EFE2, 'mushEye': 0xFFA8E61D,
    },
    sliders: {'mushSize': 0.4},
  ),
  _m(
    'Golden Scalycap',
    'convex',
    {
      'mushSurface': 'scales', 'mushStem': 'shaggy', 'mushUnder': 'gills', //
      'mushGroup': 'three',
    },
    colors: {
      'mushCap': 0xFFF4A420,
      'mushPattern': 0xFFFFE36E,
      'mushUnder': 0xFFE6D9A8, //
      'mushStem': 0xFFF2E26B,
    },
  ),
  _m(
    'Bleeding Tooth',
    'flat',
    {
      'mushDrips': 'bleeding', 'mushUnder': 'teeth', 'mushStem': 'stout', //
      'mushSurface': 'speckled',
    },
    colors: {
      'mushCap': 0xFFF4EFE2,
      'mushPattern': 0xFFF58BB4,
      'mushUnder': 0xFFB9B2A6, //
      'mushStem': 0xFFD8CDB4, 'mushDrip': 0xFFE8304E,
    },
    sliders: {'mushHeight': -0.6},
  ),
  _m(
    'Veiled Stinkhorn',
    'morel',
    {
      'mushVeil': 'net', 'mushStem': 'slender', 'mushSurface': 'plain', //
    },
    colors: {
      'mushCap': 0xFF5A3A24,
      'mushPattern': 0xFFD4A21F,
      'mushStem': 0xFFF4EFE2, //
      'mushVeil': 0xFFF4EFE2,
    },
    sliders: {'mushSize': 0.7, 'mushHeight': 0.5},
  ),
  _m(
    'Glowing Mycena',
    'bell',
    {
      'mushGlow': 'on', 'mushStem': 'slender', 'mushUnder': 'gills', //
      'mushGroup': 'five', 'mushSurface': 'fade',
    },
    colors: {
      'mushCap': 0xFF5FE07A,
      'mushPattern': 0xFFA9E6C9,
      'mushUnder': 0xFFA9E6C9, //
      'mushStem': 0xFFA9E6C9, 'mushGlowColor': 0xFFA8E61D,
    },
    sliders: {'mushHeight': 0.3},
  ),
  _m(
    'Black Morel',
    'morel',
    {'mushStem': 'stout'},
    colors: {
      'mushCap': 0xFF3B1A12,
      'mushPattern': 0xFF7A4E2D,
      'mushStem': 0xFFE6D9A8, //
    },
  ),
  _m(
    'Chanterelle',
    'funnel',
    {
      'mushUnder': 'ridges', 'mushStem': 'stout', 'mushSurface': 'plain', //
    },
    colors: {
      'mushCap': 0xFFF2A33A,
      'mushPattern': 0xFFF7C56B,
      'mushUnder': 0xFFF7C56B, //
      'mushStem': 0xFFF7C56B,
    },
  ),
  _m(
    'Black Trumpet',
    'funnel',
    {
      'mushUnder': 'smooth', 'mushStem': 'slender', 'mushSurface': 'fade', //
    },
    colors: {
      'mushCap': 0xFF26262B,
      'mushPattern': 0xFF4A4D57,
      'mushUnder': 0xFF4A4D57, //
      'mushStem': 0xFF26262B,
    },
    sliders: {'mushHeight': 0.6, 'mushWidth': -0.4},
  ),
  _m(
    'Indigo Bolete',
    'convex',
    {
      'mushUnder': 'pores', 'mushStem': 'bulb', 'mushSurface': 'fade', //
    },
    colors: {
      'mushCap': 0xFF2E3A6E,
      'mushPattern': 0xFF8A4BFF,
      'mushUnder': 0xFFF2E26B, //
      'mushStem': 0xFF3460F4,
    },
  ),
  _m(
    'Parrot Waxcap',
    'cone',
    {
      'mushSurface': 'fade', 'mushStem': 'slender', 'mushUnder': 'gills', //
      'mushGroup': 'two',
    },
    colors: {
      'mushCap': 0xFF2CB868,
      'mushPattern': 0xFFFF8A1F,
      'mushUnder': 0xFFFFE36E, //
      'mushStem': 0xFFF2E26B,
    },
  ),
  _m(
    "Caesar's Mushroom",
    'convex',
    {
      'mushStem': 'volva', 'mushRing': 'skirt', 'mushUnder': 'gills', //
      'mushSurface': 'fade',
    },
    colors: {
      'mushCap': 0xFFFF8A1F,
      'mushPattern': 0xFFFFE36E,
      'mushUnder': 0xFFFFE36E, //
      'mushStem': 0xFFFFE36E,
    },
  ),
  _m(
    'Turkey Tail',
    'shelf',
    {'mushSurface': 'zones'},
    colors: {
      'mushCap': 0xFF2E3A6E,
      'mushPattern': 0xFFF4EFE2,
      'mushUnder': 0xFFF4EFE2, //
    },
  ),
  _m(
    'Reishi',
    'shelf',
    {'mushSurface': 'fade'},
    colors: {
      'mushCap': 0xFF7A1F33,
      'mushPattern': 0xFFF4A420,
      'mushUnder': 0xFFE9E6DD, //
    },
    sliders: {'mushWidth': 0.3},
  ),
  _m(
    'Scarlet Elf Cups',
    'cup',
    {'mushSurface': 'frosted', 'mushGroup': 'three'},
    colors: {
      'mushCap': 0xFFF58BB4, 'mushPattern': 0xFFF4EFE2, //
      'mushUnder': 0xFFD23A2E, 'mushStem': 0xFFF4EFE2,
    },
  ),
  _m(
    'Giant Puffball',
    'puffball',
    {'mushSurface': 'speckled'},
    colors: {
      'mushCap': 0xFFF4EFE2,
      'mushPattern': 0xFFD8CDB4,
      'mushStem': 0xFFD8CDB4, //
    },
  ),
  _m(
    'Violet Coral',
    'coral',
    {'mushSurface': 'fade'},
    colors: {
      'mushCap': 0xFF8A4BFF, 'mushPattern': 0xFFC7B3F0, //
    },
  ),
  _m(
    "Lion's Mane",
    'shaggy',
    {'mushSurface': 'plain'},
    colors: {
      'mushCap': 0xFFF4EFE2, 'mushStem': 0xFFE6D9A8, //
    },
  ),
  _m(
    'Golden Jelly',
    'jelly',
    {'mushSurface': 'fade'},
    colors: {
      'mushCap': 0xFFF4A420, 'mushPattern': 0xFFFFE36E, //
    },
  ),
  _m(
    'Earthstar',
    'earthstar',
    {'mushSurface': 'speckled'},
    colors: {
      'mushCap': 0xFFB8732A,
      'mushPattern': 0xFF7A4E2D,
      'mushUnder': 0xFFE6D9A8, //
      'mushStem': 0xFF7A4E2D,
    },
  ),
  _m(
    "Devil's Fingers",
    'fingers',
    {'mushSurface': 'fade'},
    colors: {
      'mushCap': 0xFFE8304E, 'mushPattern': 0xFF26262B, //
    },
    sliders: {'mushLean': 0.9, 'mushHeight': 0.3},
  ),
  _m(
    "Dead Man's Fingers",
    'fingers',
    {'mushSurface': 'fade'},
    colors: {
      'mushCap': 0xFF26262B, 'mushPattern': 0xFFE9E6DD, //
    },
    sliders: {'mushLean': 0.15},
  ),
];
