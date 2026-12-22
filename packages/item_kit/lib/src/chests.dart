/// Chests: treasure chests, trunks, coffers, crates and barrels. Every
/// one has a lid on a hinge (its own node in the export, so a game turns
/// it open), a state (closed, ajar, open), what is inside (a loot spot,
/// and gold or gems to show), its body (wood, old wood, painted, steel),
/// metal trim (straps, corners), a lock, colours, sizes and colourways.
/// The geometry and page are `chest_build.dart`'s.
library;

import 'design.dart';
import 'registry.dart';

/// What makes a kind of chest: its size in metres (width, body height,
/// depth; a barrel: its diameter, height, diameter) and lid height, and
/// what it may take.
class ChestSpec {
  const ChestSpec(
    this.id,
    this.label,
    this.w,
    this.h,
    this.d,
    this.lidH, {
    this.note = '',
    this.lids = const ['dome', 'flat'],
    this.bodies = const ['wood', 'oldWood', 'painted', 'steel'],
    this.trims = const ['none', 'bands', 'corners', 'both'],
    this.locks = const ['none', 'plate', 'padlock'],
    this.lined = true,
  });
  final String id, label, note;
  final double w, h, d, lidH;
  final List<String> lids, bodies, trims, locks;

  /// Lined inside (velvet); otherwise bare wood or steel inside.
  final bool lined;

  bool get barrel => id == 'barrel';
}

const chestSpecs = <ChestSpec>[
  ChestSpec(
    'treasure',
    'Treasure chest',
    0.62,
    0.30,
    0.40,
    0.15,
    note: 'Planks and straps, a lid that opens at the back',
  ),
  ChestSpec(
    'trunk',
    'Trunk',
    0.80,
    0.40,
    0.46,
    0.10,
    note: 'A big travel trunk, handles at the ends',
  ),
  ChestSpec(
    'coffer',
    'Coffer',
    0.30,
    0.14,
    0.20,
    0.07,
    note: 'A small casket for jewels',
  ),
  ChestSpec(
    'crate',
    'Crate',
    0.56,
    0.44,
    0.44,
    0.026,
    note: 'Boards in a frame, a nailed-down lid',
    lids: ['flat'],
    bodies: ['wood', 'oldWood', 'painted'],
    trims: ['none', 'corners'],
    locks: ['none', 'padlock'],
    lined: false,
  ),
  ChestSpec(
    'barrel',
    'Barrel',
    0.50,
    0.70,
    0.50,
    0.024,
    note: 'Staves and hoops, a lid on a hinge',
    lids: ['flat'],
    trims: ['bands'],
    locks: ['none'],
    lined: false,
  ),
];

/// The kind [id] (a treasure chest if unknown).
ChestSpec chestOf(String id) =>
    chestSpecs.firstWhere((c) => c.id == id, orElse: () => chestSpecs.first);

ChestSpec _k(GameItemDesign d) => chestOf(d.part('chestType', 'treasure'));

/// How far the lid stands open in each state (degrees about the hinge's
/// axis, +X: negative tips the front up and back).
const chestLidAngles = <String, double>{'closed': 0, 'ajar': -28, 'open': -100};

final List<ItemSlot> chestSlots = [
  ItemSlot(
    'chestType',
    'Kind',
    [for (final c in chestSpecs) ItemOption(c.id, c.label, note: c.note)],
    area: 'type',
    family: 'chest',
  ),
  ItemSlot(
    'chestLid',
    'Lid',
    const [ItemOption('dome', 'Domed lid'), ItemOption('flat', 'Flat lid')],
    area: 'shape',
    family: 'chest',
    allowed: (d) => _k(d).lids,
  ),
  ItemSlot(
    'chestState',
    'State',
    const [
      ItemOption('closed', 'Closed'),
      ItemOption('ajar', 'Ajar', note: 'The lid lifted a little'),
      ItemOption('open', 'Open', note: 'The lid back on its hinge'),
    ],
    area: 'state',
    family: 'chest',
  ),
  ItemSlot(
    'chestLoot',
    'Inside',
    const [
      ItemOption('empty', 'Empty'),
      ItemOption('gold', 'Gold coins'),
      ItemOption('gems', 'Gold and gems'),
    ],
    area: 'state',
    family: 'chest',
  ),
  ItemSlot(
    'chestBody',
    'Body',
    const [
      ItemOption('wood', 'Wood'),
      ItemOption('oldWood', 'Old wood', note: 'Cracked, weathered boards'),
      ItemOption('painted', 'Painted wood', note: 'Chips show the wood'),
      ItemOption('steel', 'Steel', note: 'Riveted sheet steel'),
    ],
    area: 'material',
    family: 'chest',
    allowed: (d) => _k(d).bodies,
  ),
  ItemSlot(
    'chestTrim',
    'Metal trim',
    const [
      ItemOption('none', 'None'),
      ItemOption('bands', 'Straps', note: 'A barrel: its hoops'),
      ItemOption('corners', 'Corners'),
      ItemOption('both', 'Straps and corners'),
    ],
    area: 'trim',
    family: 'chest',
    allowed: (d) => _k(d).trims,
  ),
  ItemSlot(
    'chestMetal',
    'Metal',
    const [
      ItemOption('iron', 'Forged iron'),
      ItemOption('polished', 'Polished'),
      ItemOption('rusty', 'Rusty'),
    ],
    area: 'trim',
    family: 'chest',
  ),
  ItemSlot(
    'chestLock',
    'Lock',
    const [
      ItemOption('none', 'None'),
      ItemOption('plate', 'Keyhole plate'),
      ItemOption(
        'padlock',
        'Padlock',
        note: 'Its own node: a game can take it off',
      ),
    ],
    area: 'trim',
    family: 'chest',
    allowed: (d) => _k(d).locks,
  ),
];

final List<ItemChannel> chestChannels = [
  const ItemChannel(
    'chestWood',
    'Wood / paint',
    0xFF7A4E2D,
    area: 'material',
    family: 'chest',
  ),
  const ItemChannel(
    'chestMetalColour',
    'Metal',
    0xFFD4A21F,
    area: 'trim',
    family: 'chest',
  ),
  ItemChannel(
    'chestLining',
    'Lining',
    0xFF7A1F33,
    area: 'state',
    family: 'chest',
    when: (d) => _k(d).lined,
  ),
];

final List<ItemSlider> chestSliders = [
  const ItemSlider('chestWidth', 'Width', area: 'shape', family: 'chest'),
  const ItemSlider('chestHeight', 'Height', area: 'shape', family: 'chest'),
  ItemSlider(
    'chestDepth',
    'Depth',
    area: 'shape',
    family: 'chest',
    when: (d) => !_k(d).barrel,
  ),
  const ItemSlider(
    'chestWear',
    'Wear',
    area: 'material',
    family: 'chest',
    min: 0,
    max: 1,
    rest: 0.3,
  ),
];

/// Ready-made colours (wood or paint, metal, lining).
const chestColorways = <ItemColorway>[
  ItemColorway('Pirate Oak', {
    'chestWood': 0xFF7A4E2D, 'chestMetalColour': 0xFFD4A21F, //
    'chestLining': 0xFF7A1F33,
  }),
  ItemColorway('Grape Soda', {
    'chestWood': 0xFF8A4BFF, 'chestMetalColour': 0xFFC8CDD6, //
    'chestLining': 0xFFA8E61D,
  }),
  ItemColorway('Mall Teal', {
    'chestWood': 0xFF2AA39A, 'chestMetalColour': 0xFFF2E26B, //
    'chestLining': 0xFFF58BB4,
  }),
  ItemColorway('Hot Pink Iron', {
    'chestWood': 0xFFFF3EA5, 'chestMetalColour': 0xFF26262B, //
    'chestLining': 0xFF19D3F0,
  }),
  ItemColorway('Arcade Night', {
    'chestWood': 0xFF2E3A6E, 'chestMetalColour': 0xFF19D3F0, //
    'chestLining': 0xFFFF3EA5,
  }),
  ItemColorway('Driftwood', {
    'chestWood': 0xFFB9B2A6, 'chestMetalColour': 0xFF4A4D57, //
    'chestLining': 0xFF2AA39A,
  }),
  ItemColorway('Mustard Rust', {
    'chestWood': 0xFFD4A21F, 'chestMetalColour': 0xFFB8532A, //
    'chestLining': 0xFF2E3A6E,
  }),
  ItemColorway('Console Putty', {
    'chestWood': 0xFFE9E6DD, 'chestMetalColour': 0xFF3D7BD9, //
    'chestLining': 0xFFFF8A1F,
  }),
];

/// A slot's choice when a design has none (or one it may not take).
String? chestDefault(String slot, GameItemDesign d) => switch (slot) {
  'chestLid' =>
    _k(d).lids.contains('dome') && _k(d).id != 'trunk' ? 'dome' : 'flat',
  'chestTrim' => _k(d).trims.contains('both') ? 'both' : _k(d).trims.first,
  _ => null,
};

/// What follows the kind: its own lid and trim.
const chestFollowMain = <String>['chestLid', 'chestTrim'];

GameItemDesign _c(
  String name,
  String type,
  Map<String, String> parts,
  ItemColorway way, {
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'chest',
  parts: {'chestType': type, ...parts},
  colors: way.colors,
  sliders: sliders,
);

final List<GameItemDesign> chestPresets = [
  _c('Pirate Chest', 'treasure', {
    'chestLid': 'dome', 'chestBody': 'wood', 'chestTrim': 'both', //
    'chestMetal': 'polished', 'chestLock': 'plate', 'chestState': 'closed',
    'chestLoot': 'gold',
  }, chestColorways[0]),
  _c(
    'Open Treasure',
    'treasure',
    {
      'chestLid': 'dome', 'chestBody': 'wood', 'chestTrim': 'bands', //
      'chestMetal': 'iron', 'chestLock': 'plate', 'chestState': 'open',
      'chestLoot': 'gems',
    },
    chestColorways[0],
    sliders: {'chestWear': 0.5},
  ),
  _c('Grape Soda Chest', 'treasure', {
    'chestLid': 'dome', 'chestBody': 'painted', 'chestTrim': 'bands', //
    'chestMetal': 'polished', 'chestLock': 'padlock', 'chestState': 'closed',
    'chestLoot': 'gold',
  }, chestColorways[1]),
  _c('Teal Coffer', 'coffer', {
    'chestLid': 'dome', 'chestBody': 'painted', 'chestTrim': 'corners', //
    'chestMetal': 'polished', 'chestLock': 'plate', 'chestState': 'ajar',
    'chestLoot': 'gems',
  }, chestColorways[2]),
  _c('Hot Pink Footlocker', 'trunk', {
    'chestLid': 'flat', 'chestBody': 'steel', 'chestTrim': 'corners', //
    'chestMetal': 'iron', 'chestLock': 'padlock', 'chestState': 'closed',
    'chestLoot': 'empty',
  }, chestColorways[3]),
  _c('Arcade Trunk', 'trunk', {
    'chestLid': 'dome', 'chestBody': 'painted', 'chestTrim': 'both', //
    'chestMetal': 'polished', 'chestLock': 'plate', 'chestState': 'open',
    'chestLoot': 'gold',
  }, chestColorways[4]),
  _c(
    'Driftwood Chest',
    'treasure',
    {
      'chestLid': 'flat', 'chestBody': 'oldWood', 'chestTrim': 'both', //
      'chestMetal': 'rusty', 'chestLock': 'plate', 'chestState': 'open',
      'chestLoot': 'empty',
    },
    chestColorways[5],
    sliders: {'chestWear': 0.8},
  ),
  _c('Supply Crate', 'crate', {
    'chestBody': 'painted', 'chestTrim': 'corners', 'chestMetal': 'rusty', //
    'chestLock': 'padlock', 'chestState': 'closed', 'chestLoot': 'gold',
  }, chestColorways[6]),
  _c(
    'Old Crate',
    'crate',
    {
      'chestBody': 'oldWood', 'chestTrim': 'none', 'chestMetal': 'iron', //
      'chestLock': 'none', 'chestState': 'open', 'chestLoot': 'gold',
    },
    chestColorways[5],
    sliders: {'chestWear': 0.7},
  ),
  _c('Oak Barrel', 'barrel', {
    'chestBody': 'wood', 'chestTrim': 'bands', 'chestMetal': 'iron', //
    'chestState': 'closed', 'chestLoot': 'gold',
  }, chestColorways[0]),
  _c('Putty Drum', 'barrel', {
    'chestBody': 'steel', 'chestTrim': 'bands', 'chestMetal': 'polished', //
    'chestState': 'open', 'chestLoot': 'gems',
  }, chestColorways[7]),
];
