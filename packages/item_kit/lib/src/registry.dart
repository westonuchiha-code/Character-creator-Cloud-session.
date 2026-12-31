/// What an item is made of: the families (potions and drinks first), the
/// slots and their options, colour channels, sliders, colourways and the
/// ready-made items; and what makes a design buildable
/// ([ItemKit.validate], [ItemKit.repair], [ItemKit.shuffle]).
library;

import 'dart:math' as math;

import 'books.dart';
import 'boxes.dart';
import 'chests.dart';
import 'containers.dart';
import 'desk_toys.dart';
import 'design.dart';
import 'families.dart';
import 'mushrooms.dart';
import 'orbs.dart';
import 'plain_items.dart';
import 'spikeballs.dart';

export 'books.dart';
export 'boxes.dart';
export 'chests.dart';
export 'desk_toys.dart';
export 'families.dart';
export 'mushrooms.dart';
export 'orbs.dart';
export 'plain_items.dart';
export 'spikeballs.dart';

/// A family of items (the Item Creator's first page). Only [ready] ones
/// can be made yet; the rest are listed as coming.
class ItemFamily {
  const ItemFamily(
    this.id,
    this.label, {
    this.ready = false,
    this.main = 'container',
    this.noun = 'Item',
  });
  final String id, label;
  final bool ready;

  /// The slot that says what it is (the Type page's row).
  final String main;

  /// What one is called (a new one's name).
  final String noun;
}

const itemFamilies = <ItemFamily>[
  ItemFamily('potion', 'Potions & drinks', ready: true, noun: 'Potion'),
  ItemFamily('key', 'Keys', ready: true, main: 'bow', noun: 'Key'),
  ItemFamily('coin', 'Coins', ready: true, main: 'coinShape', noun: 'Coin'),
  ItemFamily('gem', 'Gems', ready: true, main: 'cut', noun: 'Gem'),
  ItemFamily('book', 'Books', ready: true, main: 'bookType', noun: 'Book'),
  ItemFamily('box', 'Boxes', ready: true, main: 'boxType', noun: 'Box'),
  ItemFamily(
    'spikeball',
    'Spiky balls',
    ready: true,
    main: 'spikeKind',
    noun: 'Ball',
  ),
  ItemFamily('orb', 'Orbs', ready: true, main: 'orbKind', noun: 'Orb'),
  ItemFamily(
    'mushroom',
    'Mushrooms',
    ready: true,
    main: 'mushForm',
    noun: 'Mushroom',
  ),
  ItemFamily(
    'desk',
    'Desk toys',
    ready: true,
    main: 'deskToy',
    noun: 'Desk toy',
  ),
  ItemFamily('chest', 'Chests', ready: true, main: 'chestType', noun: 'Chest'),
  ItemFamily(
    'cure',
    'Healing & cures',
    ready: true,
    main: 'cureKind',
    noun: 'Cure',
  ),
  ItemFamily(
    'supply',
    'Repairs & supplies',
    ready: true,
    main: 'supplyKind',
    noun: 'Supply',
  ),
  ItemFamily(
    'keyitem',
    'Key items',
    ready: true,
    main: 'keyitemKind',
    noun: 'Key item',
  ),
  ItemFamily('scrap', 'Scrap', ready: true, main: 'scrapKind', noun: 'Scrap'),
  ItemFamily(
    'drop',
    'Monster drops',
    ready: true,
    main: 'dropKind',
    noun: 'Drop',
  ),
  ItemFamily(
    'material',
    'Materials & valuables',
    ready: true,
    main: 'materialKind',
    noun: 'Material',
  ),
  ItemFamily(
    'trinket',
    'Charms & trinkets',
    ready: true,
    main: 'trinketKind',
    noun: 'Trinket',
  ),
  ItemFamily('ammo', 'Ammunition', ready: true, main: 'ammoKind', noun: 'Ammo'),
  ItemFamily(
    'bomb',
    'Grenades & mines',
    ready: true,
    main: 'bombKind',
    noun: 'Grenade or mine',
  ),
  ItemFamily(
    'pickup',
    'Pickups',
    ready: true,
    main: 'pickupKind',
    noun: 'Pickup',
  ),
  ItemFamily('accessory', 'Accessories'),
  ItemFamily('food', 'Food', ready: true, main: 'foodKind', noun: 'Food'),
  ItemFamily('bag', 'Bags'),
];

/// The family [id] (potions if unknown).
ItemFamily familyOf(String id) => itemFamilies.firstWhere(
  (f) => f.id == id,
  orElse: () => itemFamilies.first,
);

/// One choice in a slot.
class ItemOption {
  const ItemOption(this.id, this.label, {this.note = ''});
  final String id, label, note;
}

/// One thing to choose.
class ItemSlot {
  const ItemSlot(
    this.id,
    this.label,
    this.options, {
    required this.area,
    this.when,
    this.allowed,
    this.family = 'potion',
  });
  final String id, label;
  final List<ItemOption> options;
  final String area, family;

  /// Whether it matters for a design (null: always).
  final bool Function(GameItemDesign d)? when;

  /// The options [d] may take here (null: all).
  final List<String> Function(GameItemDesign d)? allowed;

  List<ItemOption> optionsFor(GameItemDesign d) {
    final a = allowed?.call(d);
    return a == null
        ? options
        : [
            for (final o in options)
              if (a.contains(o.id)) o,
          ];
  }

  bool has(String id) => options.any((o) => o.id == id);

  ItemOption? option(String id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// [d]'s choice here, or the first it may take.
  String valueIn(GameItemDesign d) {
    final ok = optionsFor(d);
    final v = d.parts[id];
    if (v != null && ok.any((o) => o.id == v)) return v;
    return _defaultFor(this, d) ?? ok.first.id;
  }

  GameItemDesign setIn(GameItemDesign d, String option) =>
      d.withPart(id, option);
}

String? _defaultFor(ItemSlot s, GameItemDesign d) {
  if (s.family != 'potion') return familyDefault(s.id, d);
  final c = containerOf(d.container);
  return switch (s.id) {
    'cap' => c.cap,
    'material' => c.material,
    _ => null,
  };
}

/// A colour the owner picks (opaque ARGB).
class ItemChannel {
  const ItemChannel(
    this.id,
    this.label,
    this.start, {
    required this.area,
    this.swatches = itemPalette,
    this.when,
    this.family = 'potion',
  });
  final String id, label;
  final int start;
  final String area, family;
  final List<int> swatches;
  final bool Function(GameItemDesign d)? when;

  int valueIn(GameItemDesign d) => 0xFF000000 | (d.colors[id] ?? start);
}

/// A slider: -1..1 round its rest 0, except [min]/[max] given.
class ItemSlider {
  const ItemSlider(
    this.id,
    this.label, {
    required this.area,
    this.min = -1,
    this.max = 1,
    this.rest = 0,
    this.when,
    this.family = 'potion',
    this.whole = false,
  });
  final String id, label, area, family;
  final double min, max, rest;

  /// Whole numbers only (a count).
  final bool whole;
  final bool Function(GameItemDesign d)? when;

  double valueIn(GameItemDesign d) =>
      (d.sliders[id] ?? rest).clamp(min, max).toDouble();
}

/// A named set of colours by channel id.
class ItemColorway {
  const ItemColorway(this.label, this.colors);
  final String label;
  final Map<String, int> colors;

  GameItemDesign applyTo(GameItemDesign d) =>
      d.copyWith(colors: {...d.colors, ...colors});

  bool isOn(GameItemDesign d) =>
      colors.entries.every((e) => d.colors[e.key] == e.value);
}

// ------------------------------------------------------------ palette

/// The world's colours (apps/character_creator/ROOM_STYLE.md, "World
/// colour philosophy"), and a drink's own brights.
const itemPalette = <int>[
  // Y2K brights.
  0xFFFF3EA5, 0xFFA8E61D, 0xFF19D3F0, 0xFFFF8A1F, 0xFF8A4BFF, 0xFFC8CDD6,
  // '90s holdovers.
  0xFF2AA39A, 0xFFF58BB4, 0xFFA9E6C9, 0xFFC7B3F0, 0xFFF2E26B, 0xFF3D7BD9,
  // Hardware beiges and off-whites.
  0xFFEFE6CF, 0xFFD8CDB4, 0xFFB9B2A6, 0xFFE9E6DD, 0xFFE6D9A8,
  // '80s leftovers.
  0xFF7A4E2D, 0xFFD4A21F, 0xFFB8532A, 0xFF7A1F33, 0xFF2E3A6E,
  // Darks and drink colours.
  0xFF26262B, 0xFF4A4D57, 0xFFD23A2E, 0xFF3B1A12, 0xFF8B0F1E,
  0xFF5FE07A, 0xFF2D6BFF, 0xFFFFE36E, 0xFFF4EFE2,
];

/// Glass and clear plastic tints.
const glassTints = <int>[
  0xFFF0FAFF,
  0xFFD8F0E0,
  0xFF6FCF8E,
  0xFF2CB868,
  0xFF3460F4,
  0xFF59B8FF,
  0xFFF4A420,
  0xFFB8732A,
  0xFFE8304E,
  0xFFA060F0,
  0xFFFF5C9C,
  0xFF6C6878,
  0xFFE8F4FF,
  0xFFEFE6CF,
];

// ------------------------------------------------------------ slots

const _none = ItemOption('none', 'None');

final containerIds = [for (final c in containerSpecs) c.id];

bool _boreOpen(GameItemDesign d) =>
    containerOf(d.container).mouth == Mouth.bore;

/// [d]'s container is a flat bag, box or pouch: no neck for a label, no
/// room inside for smoke, bubbles or floaties.
bool flatContainer(GameItemDesign d) {
  final s = containerOf(d.container).section;
  return s.sx < 0.7 || s.sz < 0.7;
}

bool _notLying(GameItemDesign d) => !containerOf(d.container).lying;

/// Whether the liquid shows (a see-through body, or an open top).
bool liquidShows(GameItemDesign d) {
  final m = d.parts['material'] ?? containerOf(d.container).material;
  return const {'glass', 'plastic', 'frosted'}.contains(m);
}

/// The cap options.
const capOptions = <ItemOption>[
  ItemOption('screw', 'Screw cap'),
  ItemOption('crown', 'Crown cap'),
  ItemOption('sports', 'Wide sports cap'),
  ItemOption('dome', 'Dome sport cap'),
  ItemOption('foil', 'Foil top'),
  ItemOption('cork', 'Cork'),
  ItemOption('wax', 'Wax-sealed cork'),
  ItemOption('crystal', 'Crystal stopper'),
  ItemOption('paper', 'Paper cap + band'),
  ItemOption('straw', 'Straw'),
  ItemOption('boba', 'Wide boba straw'),
  ItemOption('ramune', 'Marble-soda collar'),
  ItemOption('tab', 'Can tab'),
  ItemOption('spout', 'Tube spout'),
  ItemOption('none', 'Open'),
];

/// Every slot of every family.
final List<ItemSlot> itemSlots = [
  ..._potionSlots,
  ...keySlots,
  ...coinSlots,
  ...gemSlots,
  ...bookSlots,
  ...boxSlots,
  ...spikeSlots,
  ...orbSlots,
  ...mushSlots,
  ...deskSlots,
  ...chestSlots,
  ...plainSlots,
];

final List<ItemSlot> _potionSlots = [
  ItemSlot('container', 'Container', [
    for (final c in containerSpecs) ItemOption(c.id, c.label, note: c.note),
  ], area: 'container'),
  ItemSlot('material', 'Material', const [
    ItemOption('glass', 'Glass'),
    ItemOption('plastic', 'Clear plastic'),
    ItemOption('frosted', 'Frosted plastic'),
    ItemOption('opaque', 'Solid plastic'),
    ItemOption('metal', 'Aluminium'),
    ItemOption('ceramic', 'Stoneware'),
    ItemOption('paper', 'Carton board'),
  ], area: 'container'),
  ItemSlot('emboss', 'Emboss', const [
    _none,
    ItemOption('scales', 'Scales'),
    ItemOption('diamond', 'Diamonds'),
    ItemOption('swirl', 'Swirl'),
    ItemOption('creature', 'Lizard on the shoulder'),
    ItemOption('ribs', 'Ribs'),
  ], area: 'container'),
  ItemSlot(
    'cap',
    'Cap',
    capOptions,
    area: 'cap',
    allowed: (d) => containerOf(d.container).caps,
  ),
  ItemSlot('clarity', 'Liquid', const [
    ItemOption('clear', 'Clear'),
    ItemOption('translucent', 'Bright see-through'),
    ItemOption('cloudy', 'Cloudy / creamy'),
    ItemOption('opaque', 'Opaque (cola)'),
  ], area: 'liquid'),
  ItemSlot('glow', 'Glow', const [
    ItemOption('off', 'Off'),
    ItemOption('on', 'Glowing'),
  ], area: 'liquid'),
  ItemSlot(
    'fizz',
    'Fizz',
    const [ItemOption('off', 'Flat'), ItemOption('on', 'Fizzy bubbles')],
    area: 'liquid',
    when: _notLying,
  ),
  ItemSlot(
    'smoke',
    'Vape smoke',
    const [ItemOption('off', 'None'), ItemOption('on', 'Swirling smoke')],
    area: 'liquid',
    when: _notLying,
  ),
  ItemSlot(
    'floaties',
    'Floaties',
    const [
      _none,
      ItemOption(
        'orbitz',
        'Orbitz balls',
        note: 'Hang and drift, never settle',
      ),
      ItemOption('boba', 'Boba pearls', note: 'Sink, bounce when shaken'),
    ],
    area: 'floaties',
    when: _notLying,
  ),
  ItemSlot('label', 'Label', const [
    _none,
    ItemOption('wrap', 'Wraparound'),
    ItemOption('sleeve', 'Full sleeve'),
    ItemOption('printed', 'Printed on'),
    ItemOption('sticker', 'Sticker'),
  ], area: 'label'),
  ItemSlot(
    'neckLabel',
    'Neck',
    const [
      _none,
      ItemOption('band', 'Neck label'),
      ItemOption('tag', 'Hanging tag'),
    ],
    area: 'label',
    when: (d) =>
        _boreOpen(d) && !flatContainer(d) && !containerOf(d.container).lying,
  ),
  ItemSlot('brand', 'Brand', [
    for (final b in brands) ItemOption(b, b),
  ], area: 'label'),
  ItemSlot('pattern', 'Pattern', const [
    ItemOption('plain', 'Plain'),
    ItemOption('stripes', 'Stripes'),
    ItemOption('dots', 'Polka dots'),
    ItemOption('lightning', 'Lightning'),
    ItemOption('fruit', 'Fruit'),
    ItemOption('script', 'Squiggle script'),
    ItemOption('stars', 'Stars'),
    ItemOption('waves', 'Waves'),
  ], area: 'label'),
  ItemSlot('chill', 'Chill', const [
    ItemOption('none', 'Dry'),
    ItemOption('drops', 'Condensation'),
    ItemOption('frost', 'Frosted'),
  ], area: 'label'),
  ItemSlot(
    'carrier',
    'Extra',
    const [
      _none,
      ItemOption('carton', '12-pack carton'),
      ItemOption('opener', 'Bottle opener'),
    ],
    area: 'extra',
    allowed: (d) => carrierFits(d)
        ? const ['none', 'carton', 'opener']
        : const ['none', 'opener'],
  ),
];

/// Our own made-up brands (no real ones, no parodies).
const brands = <String>[
  'ZAPPO',
  'GLOOP',
  'FIZZLET',
  'MOONMILK',
  'HEXADE',
  'BUBBO',
  'SPLORT',
  'NEBBO',
  'DRIPZ',
  'KRAKK',
  'YUMBA',
  'PIXIPOP',
  'VOIDJUICE',
  'GRUMBO',
];

/// Whether a 12-pack carton holds this container (small round ones).
bool carrierFits(GameItemDesign d) {
  final c = containerOf(d.container);
  if (c.lying || c.hangs || c.handle || c.section.sz < 0.9) return false;
  return const {
    'can12', 'can16', 'longneck', 'sports', 'barrel', 'milk', 'ramune', //
    'bottlecan', 'vial', 'embossed', 'elixir', 'orbitz', 'bulbs', 'sake', 'pet',
  }.contains(c.id);
}

/// Every colour of every family.
final List<ItemChannel> itemChannels = [
  ..._potionChannels,
  ...keyChannels,
  ...coinChannels,
  ...gemChannels,
  ...bookChannels,
  ...boxChannels,
  ...spikeChannels,
  ...orbChannels,
  ...mushChannels,
  ...chestChannels,
];

final List<ItemChannel> _potionChannels = [
  const ItemChannel('liquid', 'Liquid', 0xFFE8304E, area: 'liquid'),
  const ItemChannel(
    'body',
    'Glass / body',
    0xFFF0FAFF,
    area: 'container',
    swatches: [...glassTints, ...itemPalette],
  ),
  const ItemChannel('cap', 'Cap', 0xFFFF3EA5, area: 'cap'),
  const ItemChannel('cap2', 'Cap trim', 0xFFF2E26B, area: 'cap'),
  ItemChannel(
    'floaty',
    'Floaties',
    0xFFF2E26B,
    area: 'floaties',
    when: (d) => d.part('floaties') != 'none',
  ),
  ItemChannel(
    'smoke',
    'Smoke',
    0xFFC7B3F0,
    area: 'liquid',
    when: (d) => d.part('smoke', 'off') == 'on',
  ),
  const ItemChannel('labelBg', 'Label', 0xFFF4EFE2, area: 'label'),
  const ItemChannel('labelInk', 'Label ink', 0xFF2E3A6E, area: 'label'),
  const ItemChannel('labelAccent', 'Label accent', 0xFFFF8A1F, area: 'label'),
];

/// Every slider of every family.
final List<ItemSlider> itemSliders = [
  ..._potionSliders,
  ...keySliders,
  ...coinSliders,
  ...gemSliders,
  ...bookSliders,
  ...boxSliders,
  ...spikeSliders,
  ...orbSliders,
  ...mushSliders,
  ...chestSliders,
  ...plainSliders,
];

final List<ItemSlider> _potionSliders = [
  const ItemSlider('height', 'Height', area: 'shape'),
  const ItemSlider('width', 'Width', area: 'shape'),
  const ItemSlider('size', 'Overall size', area: 'shape'),
  const ItemSlider('neckLen', 'Neck length', area: 'shape'),
  const ItemSlider('neckWidth', 'Neck width', area: 'shape'),
  const ItemSlider('shoulder', 'Shoulder roundness', area: 'shape'),
  const ItemSlider(
    'fill',
    'Fill level',
    area: 'liquid',
    min: 0.05,
    max: 1,
    rest: 0.8,
  ),
  ItemSlider(
    'count',
    'How many',
    area: 'floaties',
    min: 3,
    max: 24,
    rest: 12,
    whole: true,
    when: (d) => d.part('floaties') != 'none',
  ),
];

/// Ready-made label colours from the world palette.
const itemColorways = <ItemColorway>[
  ItemColorway('Console Putty', {
    'labelBg': 0xFFE9E6DD, 'labelInk': 0xFF2E3A6E, 'labelAccent': 0xFFFF8A1F, //
  }),
  ItemColorway('Mall Teal', {
    'labelBg': 0xFF2AA39A, 'labelInk': 0xFFF4EFE2, 'labelAccent': 0xFFF58BB4, //
  }),
  ItemColorway('Lime Rush', {
    'labelBg': 0xFFA8E61D, 'labelInk': 0xFF26262B, 'labelAccent': 0xFFFF3EA5, //
  }),
  ItemColorway('Hot Pink', {
    'labelBg': 0xFFFF3EA5, 'labelInk': 0xFFF4EFE2, 'labelAccent': 0xFFF2E26B, //
  }),
  ItemColorway('Arcade Night', {
    'labelBg': 0xFF2E3A6E, 'labelInk': 0xFF19D3F0, 'labelAccent': 0xFFFF3EA5, //
  }),
  ItemColorway('Wood Panel', {
    'labelBg': 0xFF7A4E2D, 'labelInk': 0xFFE6D9A8, 'labelAccent': 0xFFD4A21F, //
  }),
  ItemColorway('Milk Pastel', {
    'labelBg': 0xFFA9E6C9, 'labelInk': 0xFF3D7BD9, 'labelAccent': 0xFFF58BB4, //
  }),
  ItemColorway('Rust Mustard', {
    'labelBg': 0xFFD4A21F, 'labelInk': 0xFF7A1F33, 'labelAccent': 0xFFB8532A, //
  }),
];

// ------------------------------------------------------------ presets

GameItemDesign _p(
  String name,
  String container,
  int colorway,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => itemColorways[colorway]
    .applyTo(
      GameItemDesign(
        name: name,
        parts: {'container': container, ...parts},
        sliders: sliders,
      ),
    )
    .copyWith(colors: {...itemColorways[colorway].colors, ...colors});

/// The ready-made items of every family (potions first).
final List<GameItemDesign> gameItemPresets = [
  ..._potionPresets,
  ...keyPresets,
  ...coinPresets,
  ...gemPresets,
  ...bookPresets,
  ...boxPresets,
  ...spikePresets,
  ...orbPresets,
  ...mushPresets,
  ...deskPresets,
  ...chestPresets,
  ...plainPresets,
];

final List<GameItemDesign> _potionPresets = [
  _p(
    'Health Potion',
    'flask',
    0,
    {
      'cap': 'cork', 'label': 'none', 'neckLabel': 'tag', 'glow': 'on', //
      'clarity': 'translucent', 'brand': 'HEXADE', 'pattern': 'plain',
    },
    colors: {'liquid': 0xFFE8304E, 'body': 0xFFF0FAFF},
    sliders: {'fill': 0.75},
  ),
  _p(
    'Mana Vial',
    'vial',
    4,
    {
      'cap': 'wax', 'clarity': 'translucent', 'glow': 'on', 'smoke': 'on', //
      'label': 'sticker', 'brand': 'NEBBO', 'pattern': 'stars',
    },
    colors: {'liquid': 0xFF2D6BFF, 'smoke': 0xFF19D3F0, 'cap2': 0xFF2E3A6E},
  ),
  _p(
    'Blood Bag',
    'ivbag',
    0,
    {
      'cap': 'spout', 'clarity': 'translucent', 'label': 'sticker', //
      'brand': 'VOIDJUICE', 'pattern': 'plain',
    },
    colors: {
      'liquid': 0xFF8B0F1E,
      'body': 0xFFE8F4FF,
      'cap': 0xFFE9E6DD,
      'labelBg': 0xFFF4EFE2,
      'labelInk': 0xFF8B0F1E,
    },
    sliders: {'fill': 0.85},
  ),
  _p(
    'Volt Energy',
    'can16',
    2,
    {
      'cap': 'tab',
      'label': 'printed',
      'brand': 'ZAPPO',
      'pattern': 'lightning', //
      'chill': 'drops', 'fizz': 'on',
    },
    colors: {'liquid': 0xFFA8E61D, 'body': 0xFFC8CDD6},
  ),
  _p(
    'Marble Soda',
    'ramune',
    6,
    {
      'cap': 'ramune', 'clarity': 'clear', 'fizz': 'on', 'label': 'printed', //
      'brand': 'PIXIPOP', 'pattern': 'dots',
    },
    colors: {'liquid': 0xFFA9E6C9, 'body': 0xFFD8F0E0, 'cap': 0xFF19D3F0},
  ),
  _p(
    'Boba Milk Tea',
    'milk',
    5,
    {
      'cap': 'boba',
      'clarity': 'cloudy',
      'floaties': 'boba',
      'label': 'sticker', //
      'brand': 'BUBBO', 'pattern': 'dots',
    },
    colors: {'liquid': 0xFFD8CDB4, 'floaty': 0xFF26262B, 'cap': 0xFFFF3EA5},
    sliders: {'count': 14, 'fill': 0.85},
  ),
  _p(
    'Orbit Drift',
    'orbitz',
    1,
    {
      'cap': 'screw',
      'clarity': 'clear',
      'floaties': 'orbitz',
      'label': 'none', //
      'neckLabel': 'band', 'brand': 'GLOOP', 'pattern': 'waves',
    },
    colors: {'liquid': 0xFFFFA030, 'floaty': 0xFFF4EFE2, 'cap': 0xFF2AA39A},
    sliders: {'count': 16, 'fill': 0.9},
  ),
  _p(
    'Milk Bottle',
    'milk',
    6,
    {
      'cap': 'paper',
      'clarity': 'opaque',
      'label': 'printed',
      'brand': 'MOONMILK', //
      'pattern': 'plain',
    },
    colors: {'liquid': 0xFFF4EFE2, 'cap': 0xFFF4EFE2, 'cap2': 0xFF3D7BD9},
  ),
  _p(
    'Sake Bottle',
    'sake',
    0,
    {
      'cap': 'screw',
      'clarity': 'clear',
      'neckLabel': 'tag',
      'label': 'none', //
      'brand': 'KRAKK', 'pattern': 'script',
    },
    colors: {'liquid': 0xFFF0FAFF, 'body': 0xFF2CB868, 'cap': 0xFF26262B},
  ),
  _p(
    'Stoneware Grog',
    'jug',
    7,
    {
      'cap': 'wax',
      'label': 'printed',
      'brand': 'GRUMBO',
      'pattern': 'script', //
    },
    colors: {'body': 0xFFD8CDB4, 'liquid': 0xFF7A4E2D, 'cap': 0xFF7A1F33},
  ),
  _p(
    'Cola Longneck',
    'longneck',
    7,
    {
      'cap': 'crown', 'clarity': 'opaque', 'fizz': 'on', 'label': 'wrap', //
      'brand': 'FIZZLET', 'pattern': 'stripes', 'carrier': 'opener',
    },
    colors: {'liquid': 0xFF3B1A12, 'body': 0xFFB8732A, 'cap': 0xFFD23A2E},
  ),
  _p(
    'Sports Squash',
    'sports',
    3,
    {
      'cap': 'sports',
      'clarity': 'translucent',
      'label': 'wrap',
      'brand': 'SPLORT', //
      'pattern': 'lightning', 'chill': 'drops',
    },
    colors: {'liquid': 0xFFFF8A1F, 'cap': 0xFFFF8A1F},
  ),
  _p(
    'Fish Soy',
    'fish',
    0,
    {
      'cap': 'screw', 'clarity': 'translucent', 'label': 'none', //
    },
    colors: {'liquid': 0xFF3B1A12, 'body': 0xFFE8F4FF, 'cap': 0xFFD23A2E},
  ),
  _p(
    'Juice Box',
    'juicebox',
    3,
    {
      'cap': 'straw',
      'label': 'sleeve',
      'brand': 'YUMBA',
      'pattern': 'fruit', //
    },
    colors: {'liquid': 0xFFFF8A1F, 'cap': 0xFFF4EFE2},
  ),
  _p(
    'Pouch Punch',
    'pouch',
    2,
    {
      'cap': 'straw', 'label': 'sleeve', 'brand': 'DRIPZ', 'pattern': 'dots', //
    },
    colors: {'liquid': 0xFFFF3EA5, 'body': 0xFFC8CDD6, 'cap': 0xFFF2E26B},
  ),
  _p(
    'Elixir of Swirl',
    'elixir',
    4,
    {
      'cap': 'crystal', 'clarity': 'cloudy', 'smoke': 'on', 'glow': 'on', //
      'label': 'sleeve', 'brand': 'NEBBO', 'pattern': 'waves', 'emboss': 'none',
    },
    colors: {
      'liquid': 0xFFC7B3F0,
      'body': 0xFFE8F4FF,
      'smoke': 0xFFFF3EA5,
      'cap': 0xFF59B8FF,
    },
  ),
  _p(
    'Lizard Tonic',
    'embossed',
    1,
    {
      'cap': 'crown', 'clarity': 'translucent', 'emboss': 'creature', //
      'label': 'none',
      'neckLabel': 'band',
      'brand': 'HEXADE',
      'pattern': 'fruit',
    },
    colors: {'liquid': 0xFF5FE07A, 'body': 0xFF6FCF8E, 'cap': 0xFF2AA39A},
  ),
  _p(
    'Gallon Juice',
    'gallon',
    3,
    {
      'cap': 'screw', 'clarity': 'translucent', 'label': 'wrap', //
      'brand': 'YUMBA', 'pattern': 'fruit',
    },
    colors: {'liquid': 0xFFFF8A1F, 'body': 0xFFF4EFE2, 'cap': 0xFFFF8A1F},
  ),
  _p(
    'Party 12-Pack',
    'can12',
    4,
    {
      'cap': 'tab', 'label': 'printed', 'brand': 'BUBBO', 'pattern': 'stars', //
      'carrier': 'carton',
    },
    colors: {'body': 0xFFFF3EA5},
  ),
];

// ------------------------------------------------------------ rules

/// The rules item designs follow.
abstract final class ItemKit {
  static List<ItemSlot> get slots => itemSlots;
  static List<ItemChannel> get channels => itemChannels;

  /// A family's slots, colours, sliders and ready-made items.
  static List<ItemSlot> slotsOf(String family) => [
    for (final s in itemSlots)
      if (s.family == family) s,
  ];
  static List<ItemChannel> channelsOf(String family) => [
    for (final c in itemChannels)
      if (c.family == family) c,
  ];
  static List<ItemSlider> slidersOf(String family) => [
    for (final s in itemSliders)
      if (s.family == family) s,
  ];
  static List<GameItemDesign> presetsOf(String family) => [
    for (final d in gameItemPresets)
      if (d.family == family) d,
  ];

  static GameItemDesign get start => repair(gameItemPresets.first);

  /// A new item of [family] (its first ready-made one).
  static GameItemDesign startOf(String family) {
    final p = presetsOf(family);
    return repair(p.isEmpty ? gameItemPresets.first : p.first);
  }

  /// What [d] is, in words (its main slot's choice).
  static String mainLabel(GameItemDesign d) {
    final s = slot(familyOf(d.family).main);
    if (s == null) return '';
    return s.option(s.valueIn(d))?.label ?? '';
  }

  /// [d]'s main slot's choice (a container, a bow, a coin's shape, a cut).
  static String mainPart(GameItemDesign d) {
    final s = slot(familyOf(d.family).main);
    return s == null ? '' : s.valueIn(d);
  }

  static ItemSlot? slot(String id) {
    for (final s in itemSlots) {
      if (s.id == id) return s;
    }
    return null;
  }

  static ItemChannel? channel(String id) {
    for (final c in itemChannels) {
      if (c.id == id) return c;
    }
    return null;
  }

  static ItemSlider? slider(String id) {
    for (final s in itemSliders) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Whether slider [id] means something for [d].
  static bool sliderApplies(GameItemDesign d, String id) {
    final s = slider(id);
    if (s == null || s.family != d.family) return false;
    if (s.family == 'potion' && s.area == 'shape') {
      return containerOf(d.container).sliders.contains(id);
    }
    return s.when?.call(d) ?? true;
  }

  static bool _ready(String family) =>
      itemFamilies.any((f) => f.id == family && f.ready);

  /// What is wrong with [d] in words (empty: it can be built).
  static List<String> validate(GameItemDesign d) {
    final out = <String>[];
    if (!_ready(d.family)) {
      out.add('No ${d.family} items yet');
    }
    for (final e in d.parts.entries) {
      final s = slot(e.key);
      if (s == null || s.family != d.family) {
        out.add('An item has no "${e.key}"');
      } else if (!s.has(e.value)) {
        out.add('Unknown ${s.label.toLowerCase()}: ${e.value}');
      } else if (!s.optionsFor(d).any((o) => o.id == e.value)) {
        out.add(
          '${s.option(e.value)!.label} does not fit this '
          '${d.family == 'potion' ? 'container' : familyOf(d.family).noun.toLowerCase()}',
        );
      }
    }
    for (final e in d.colors.entries) {
      final c = channel(e.key);
      if (c == null || c.family != d.family) {
        out.add('An item has no colour "${e.key}"');
      } else if ((e.value >> 24) & 255 != 255) {
        out.add('The colour "${e.key}" must be solid');
      }
    }
    for (final e in d.sliders.entries) {
      final s = slider(e.key);
      if (s == null || s.family != d.family) {
        out.add('An item has no slider "${e.key}"');
      } else if (!e.value.isFinite) {
        out.add('${s.label} must be a number');
      }
    }
    return out;
  }

  /// [d] made buildable and complete.
  static GameItemDesign repair(GameItemDesign d) {
    final family = _ready(d.family) ? d.family : 'potion';
    final slots = slotsOf(family);
    final base = GameItemDesign(
      name: d.name.trim().isEmpty ? familyOf(family).noun : d.name,
      family: family,
      parts: d.parts,
    );
    // (The main slot first: what the rest may take depends on it.)
    var parts = {...d.parts};
    final main = slot(familyOf(family).main)!;
    parts[main.id] = main.valueIn(base);
    var cur = base.copyWith(parts: parts);
    for (final s in slots) {
      parts[s.id] = s.valueIn(cur);
      cur = cur.copyWith(parts: parts);
    }
    return GameItemDesign(
      name: base.name,
      family: family,
      parts: {for (final s in slots) s.id: parts[s.id]!},
      colors: {for (final c in channelsOf(family)) c.id: c.valueIn(d)},
      sliders: {
        for (final s in slidersOf(family))
          s.id: s.whole ? s.valueIn(d).roundToDouble() : s.valueIn(d),
      },
      text: family == 'book' ? cleanTitle(d.text) : '',
      pages: family == 'book' ? cleanPages(d.pages) : const [],
    );
  }

  /// [d] with [area] (null: everything) picked at random; the same for
  /// the same [seed].
  static GameItemDesign shuffle(GameItemDesign d, String? area, int seed) {
    final r = math.Random(seed);
    var out = repair(d);
    final family = out.family;
    for (final s in slotsOf(family)) {
      if (area != null && s.area != area) continue;
      final ok = s.optionsFor(out);
      out = repair(s.setIn(out, ok[r.nextInt(ok.length)].id));
    }
    final colors = {...out.colors};
    if (family == 'potion' && (area == null || area == 'label')) {
      colors.addAll(itemColorways[r.nextInt(itemColorways.length)].colors);
    }
    for (final c in channelsOf(family)) {
      if (area != null && c.area != area) continue;
      if (family == 'potion' && c.area == 'label') continue;
      colors[c.id] = c.swatches[r.nextInt(c.swatches.length)];
    }
    final sliders = {...out.sliders};
    for (final s in slidersOf(family)) {
      if (area != null && s.area != area) continue;
      final v = s.min + (s.max - s.min) * r.nextDouble();
      sliders[s.id] = s.whole
          ? v.roundToDouble()
          : family == 'potion' && s.area == 'shape'
          ? (v * 0.7 * 20).round() / 20
          : (v * 20).round() / 20;
    }
    var done = out.copyWith(colors: colors, sliders: sliders);
    // (A new set of words too, for a book's title.)
    if (family == 'book' && (area == null || area == 'title')) {
      done = done.copyWith(text: madeUpTitle(r.nextInt(1 << 30)));
    }
    return repair(done);
  }
}
