/// Plain items: things a game needs one or two models of, not a maker of
/// their own (the owner's rule: the Item Creator's mix-and-match is for
/// families with many variations; everything else is a few plain models
/// with colourways as their only options). Four families of them:
/// healing and cures, repairs and supplies, key items, and scrap to
/// collect or sell. Each kind is one model with its colourways and a
/// wear slider (new to well used); the photograph also takes a picture.
/// The models are `plain_build.dart`'s.
library;

import 'design.dart';
import 'plain_ammo_kinds.dart';
import 'plain_bombs.dart';
import 'plain_keyitems.dart' show photoPictures;
import 'plain_pickups.dart';
import 'plain_real_pickups.dart';
import 'plain_papers.dart' show wantedPictures;
import 'registry.dart';

/// A colourway of a plain item: its colours in the kind's own order
/// (what each is, is the kind's builder's), and whether its shell is
/// clear plastic (only kinds whose inside is modelled have one).
class PlainWay {
  const PlainWay(this.id, this.label, this.c, {this.clear = false});
  final String id, label;
  final List<int> c;
  final bool clear;
}

/// One kind of plain item.
class PlainKind {
  const PlainKind(
    this.id,
    this.label,
    this.family,
    this.use,
    this.material,
    this.ways, {
    this.note = '',
    this.rests = 'base',
    this.role,
    this.rarity,
    this.from = const [],
    this.realistic = false,
  });
  final String id, label, family, note;

  /// What a game uses it as ('heal', 'cure', 'repair', 'fuel', 'ammo',
  /// 'key', 'scrap'...): a hint, the game's rules are its own.
  final String use;
  final String material;
  final List<PlainWay> ways;

  /// How it rests on the ground: standing on its 'base' or lying on its
  /// 'side'.
  final String rests;

  /// What a game might do with it (null: its family's, [plainRoleOf]):
  /// 'use' (used up), 'material' (crafted with or sold), 'valuable'
  /// (sold), 'equip' (worn for an effect), 'key' (a key item). A
  /// suggestion: a game decides.
  final String? role;

  /// How rare it might be, 1 (everywhere) .. 5 (one of a kind); null:
  /// its family's.
  final int? rarity;

  /// The kinds of monster that might leave it behind, by the names
  /// monsters export with (`type`): 'bat', 'rat', 'slime', 'spider',
  /// 'scorpionCrab', 'mushroom'; and 'dog', 'cat', 'bird', 'reptile',
  /// 'machine' for kinds still to come.
  final List<String> from;

  /// Made for the realistic characters: real shapes, painted as their
  /// clothes are (`soft_paint.dart`).
  final bool realistic;
}

/// What a game might do with [k] ([PlainKind.role]).
String plainRoleOf(PlainKind k) =>
    k.role ??
    const {
      'cure': 'use',
      'supply': 'use',
      'keyitem': 'key',
      'scrap': 'material',
      'drop': 'material',
      'material': 'material',
      'trinket': 'equip',
      'food': 'use',
      'ammo': 'use',
      'bomb': 'use',
      'pickup': 'use',
    }[k.family]!;

/// How rare [k] might be, 1 .. 5 ([PlainKind.rarity]).
int plainRarityOf(PlainKind k) =>
    k.rarity ??
    const {'cure': 2, 'supply': 2, 'keyitem': 3, 'scrap': 1}[k.family] ??
    2;

const plainRarityNames = ['common', 'uncommon', 'rare', 'epic', 'legendary'];

/// The plain families: id, label, what one is called.
const plainFamilies = <(String, String, String)>[
  ('cure', 'Healing & cures', 'Cure'),
  ('supply', 'Repairs & supplies', 'Supply'),
  ('keyitem', 'Key items', 'Key item'),
  ('scrap', 'Scrap', 'Scrap'),
  ('drop', 'Monster drops', 'Drop'),
  ('material', 'Materials & valuables', 'Material'),
  ('trinket', 'Charms & trinkets', 'Trinket'),
  ('ammo', 'Ammunition', 'Ammo'),
  ('bomb', 'Grenades & mines', 'Grenade or mine'),
  ('pickup', 'Pickups', 'Pickup'),
  ('food', 'Food', 'Food'),
];

bool isPlainFamily(String family) => plainFamilies.any((f) => f.$1 == family);

const _white = 0xFFF4EFE2, _ink = 0xFF26262B, _steel = 0xFFB9BEC6;

const plainKinds = <PlainKind>[
  // ---------------------------------------------------------- cures
  // c: bottle, cap, label, pills (and a second pill colour).
  PlainKind('pillBottle', 'Pill bottle', 'cure', 'heal', 'plastic', [
    PlainWay('amber', 'Amber', [
      0xFFE8922E,
      _white,
      _white,
      0xFFE8304E,
      _white,
    ], clear: true),
    PlainWay('cobalt', 'Cobalt', [
      0xFF3D6BD9,
      0xFFF2E26B,
      _white,
      0xFFF2E26B,
      0xFFFF8A1F,
    ], clear: true),
    PlainWay('clinic', 'Clinic white', [
      _white,
      0xFFD23A2E,
      0xFF2AA39A,
      _white,
      _white,
    ]),
    PlainWay('bubblegum', 'Bubblegum', [
      0xFFFF7CC0,
      0xFFA8E61D,
      0xFF2D2A4A,
      0xFF19D3F0,
      _white,
    ], clear: true),
  ], note: 'A push-and-turn cap, capsules inside'),
  // c: one half, the other half, band, beads.
  PlainKind(
    'capsule',
    'Capsule',
    'cure',
    'heal',
    'plastic',
    [
      PlainWay('redWhite', 'Red and white', [
        0xFFE8304E,
        _white,
        0xFFF2E26B,
        0xFFE8304E,
      ]),
      PlainWay('beads', 'Clear with beads', [
        0xFF19D3F0,
        0xFFE8F4FF,
        _white,
        0xFFFF3EA5,
      ], clear: true),
      PlainWay('toxic', 'Lime and black', [
        0xFFA8E61D,
        _ink,
        0xFFA8E61D,
        0xFFA8E61D,
      ]),
      PlainWay('sunset', 'Clear sunset', [
        0xFFFF8A1F,
        0xFFFFF0C8,
        _white,
        0xFF7A3FD9,
      ], clear: true),
    ],
    note: 'One big capsule',
    rests: 'side',
  ),
  // c: foil, pills, print, second pill colour.
  PlainKind(
    'blister',
    'Blister pack',
    'cure',
    'heal',
    'foil',
    [
      PlainWay('silver', 'Silver foil', [
        0xFFC8CDD6,
        _white,
        0xFF3D7BD9,
        _white,
      ]),
      PlainWay('gold', 'Gold foil', [
        0xFFD9B13D,
        0xFFE8304E,
        0xFF7A1F33,
        0xFFF2E26B,
      ]),
      PlainWay('candy', 'Candy pink', [
        0xFFFF9CCB,
        0xFF8CF0D0,
        0xFF7A3FD9,
        0xFFF2E26B,
      ]),
      PlainWay('night', 'Night blue', [
        0xFF2E3A6E,
        0xFFFF8A1F,
        0xFFC8CDD6,
        0xFFFF8A1F,
      ]),
    ],
    note: 'Ten tablets under clear bubbles, two pushed out',
    rests: 'side',
  ),
  // c: cloth, stripe, clip.
  PlainKind('bandage', 'Bandage roll', 'cure', 'heal', 'cloth', [
    PlainWay('white', 'White gauze', [0xFFF2EEE4, 0xFFF2EEE4, _steel]),
    PlainWay('tan', 'Tan stretch', [0xFFD9B88C, 0xFFC49A6A, _steel]),
    PlainWay('sport', 'Pink sport wrap', [0xFFFF6FB0, 0xFF19D3F0, 0xFFF2E26B]),
    PlainWay('field', 'Field green', [0xFF6F7F4A, 0xFF4A5632, 0xFF3A3A36]),
  ], note: 'Rolled, its end held by a clip'),
  // c: case, lid band and handle, cross, latches.
  PlainKind('aidKit', 'First-aid kit', 'cure', 'heal', 'plastic', [
    PlainWay('green', 'Green', [0xFF2CA05A, 0xFF1E6E40, _white, _steel]),
    PlainWay('white', 'White', [_white, 0xFF2CA05A, 0xFF2CA05A, _steel]),
    PlainWay('orange', 'Rescue orange', [
      0xFFFF7A1A,
      0xFF2D2A33,
      _white,
      0xFF2D2A33,
    ]),
    PlainWay('aqua', 'Clear aqua', [
      0xFF4FD8E8,
      0xFF1C8FA8,
      _white,
      0xFFF2E26B,
    ], clear: true),
  ], note: 'A carry case with two latches'),
  // c: cloth, trim and strap, cross, zip.
  PlainKind('aidPouch', 'First-aid pouch', 'cure', 'heal', 'cloth', [
    PlainWay('red', 'Red', [0xFFC8342E, 0xFF7A1F1C, _white, _steel]),
    PlainWay('olive', 'Olive', [
      0xFF6F7F4A,
      0xFF3F4A2C,
      0xFFE8E0C0,
      0xFF3A3A36,
    ]),
    PlainWay('teal', 'Teal and purple', [
      0xFF1FA39A,
      0xFF7A3FD9,
      0xFFF2E26B,
      0xFFF2E26B,
    ]),
  ], note: 'A zipped belt pouch'),
  // c: liquid, plunger and flange, marks, needle cap.
  PlainKind(
    'syringe',
    'Syringe',
    'cure',
    'cure',
    'glass',
    [
      PlainWay('green', 'Green serum', [
        0xFF5FE07A,
        _white,
        _ink,
        0xFFFF8A1F,
      ], clear: true),
      PlainWay('red', 'Red serum', [
        0xFFE8304E,
        _white,
        _ink,
        0xFF3D7BD9,
      ], clear: true),
      PlainWay('blue', 'Blue serum', [
        0xFF2D9BFF,
        0xFF2D2A33,
        _white,
        0xFFF2E26B,
      ], clear: true),
      PlainWay('violet', 'Violet serum', [
        0xFFB05CFF,
        0xFFF2E26B,
        _ink,
        0xFFFF3EA5,
      ], clear: true),
    ],
    note: 'Glass barrel, the dose inside',
    rests: 'side',
  ),
  // c: body, cap, window liquid, label band.
  PlainKind(
    'injector',
    'Auto-injector',
    'cure',
    'cure',
    'plastic',
    [
      PlainWay('yellow', 'Yellow', [0xFFF2C81E, 0xFF2D6BD9, 0xFF5FE07A, _ink]),
      PlainWay('white', 'White and orange', [
        _white,
        0xFFFF7A1A,
        0xFFE8304E,
        0xFFFF7A1A,
      ]),
      PlainWay('grape', 'Clear grape', [
        0xFF9A6CF0,
        0xFFA8E61D,
        0xFFA8E61D,
        _white,
      ], clear: true),
    ],
    note: 'A pen: press it to the leg',
    rests: 'side',
  ),
  // c: tube, cap, print, stripe.
  PlainKind(
    'ointment',
    'Ointment tube',
    'cure',
    'heal',
    'metal',
    [
      PlainWay('teal', 'White and teal', [
        _white,
        0xFF1FA39A,
        0xFF1FA39A,
        0xFFF2E26B,
      ]),
      PlainWay('sun', 'Yellow and red', [
        0xFFF2D03A,
        0xFFD23A2E,
        0xFFD23A2E,
        _white,
      ]),
      PlainWay('berry', 'Pink and purple', [
        0xFFFF9CCB,
        0xFF7A3FD9,
        0xFF7A3FD9,
        _white,
      ]),
      PlainWay('bare', 'Bare metal', [
        0xFFC8CDD6,
        0xFF2D2A33,
        0xFF2D6BD9,
        0xFF2D6BD9,
      ]),
    ],
    note: 'A squeezed metal tube',
    rests: 'side',
  ),
  // c: tin, lid print, band.
  PlainKind('salveTin', 'Salve tin', 'cure', 'heal', 'metal', [
    PlainWay('mint', 'Mint', [0xFF8CE0C0, 0xFF1E6E40, _white]),
    PlainWay('tiger', 'Orange', [0xFFFF8A1F, 0xFF7A1F1C, 0xFFF2E26B]),
    PlainWay('navy', 'Navy and gold', [0xFF2E3A6E, 0xFFD9B13D, 0xFFD9B13D]),
  ], note: 'A flat round tin'),
  // c: liquid, crimp cap, label, stopper.
  PlainKind('antidote', 'Antidote vial', 'cure', 'cure', 'glass', [
    PlainWay('green', 'Green', [
      0xFF5FE07A,
      _steel,
      _white,
      0xFF8A2E2E,
    ], clear: true),
    PlainWay('violet', 'Violet', [
      0xFFB05CFF,
      0xFFD9B13D,
      0xFFF2E26B,
      0xFF2D2A33,
    ], clear: true),
    PlainWay('amber', 'Amber', [
      0xFFE8922E,
      0xFF3D7BD9,
      _white,
      0xFF6E6E78,
    ], clear: true),
    PlainWay('cyan', 'Cyan', [
      0xFF19D3F0,
      0xFFFF3EA5,
      _white,
      0xFF2D2A33,
    ], clear: true),
  ], note: 'A stoppered medicine vial'),
  // c: liquid, ring mark, glass tint.
  PlainKind('ampoule', 'Ampoule', 'cure', 'cure', 'glass', [
    PlainWay('clear', 'Clear, blue ring', [
      0xFFBFE8FF,
      0xFF2D6BD9,
      0xFFE8F4FF,
    ], clear: true),
    PlainWay('brown', 'Brown glass', [
      0xFF7A4A1E,
      _white,
      0xFFC87A2E,
    ], clear: true),
    PlainWay('toxic', 'Green, red ring', [
      0xFF8CF05A,
      0xFFE8304E,
      0xFFE8F4FF,
    ], clear: true),
  ], note: 'Sealed glass: snap the neck'),
  // ---------------------------------------------------------- supplies
  // c: body, lid, handle, latches (a fifth: moulded plastic, not steel).
  PlainKind('toolbox', 'Toolbox', 'supply', 'repair', 'metal', [
    PlainWay('red', 'Shop red', [0xFFC8342E, 0xFFC8342E, _steel, _steel]),
    PlainWay('blue', 'Hammered blue', [
      0xFF2D5FA8,
      0xFF2D5FA8,
      0xFF2D2A33,
      _steel,
    ]),
    PlainWay('army', 'Army green', [
      0xFF5A6A3A,
      0xFF5A6A3A,
      0xFF3A3A36,
      0xFF3A3A36,
    ]),
    PlainWay('plastic', 'Yellow and black plastic', [
      0xFF2D2A33,
      0xFFF2C81E,
      0xFFF2C81E,
      0xFFF2C81E,
      1,
    ]),
    PlainWay('grape', 'Grape and lime plastic', [
      0xFF7A3FD9,
      0xFFA8E61D,
      0xFFA8E61D,
      0xFFF2E26B,
      1,
    ]),
  ], note: 'A steel hand toolbox with a ridged lid'),
  // c: steel, dipped grip (the steel's own colour: none).
  PlainKind(
    'wrench',
    'Wrench',
    'supply',
    'repair',
    'metal',
    [
      PlainWay('chrome', 'Chrome', [0xFFC8CDD6, 0xFFC8CDD6]),
      PlainWay('black', 'Black oxide', [0xFF4A4A52, 0xFF4A4A52]),
      PlainWay('red', 'Red grip', [0xFFB9BEC6, 0xFFD23A2E]),
      PlainWay('lime', 'Lime grip', [0xFF8A8D93, 0xFFA8E61D]),
      PlainWay('old', 'Old and rusty', [0xFF6A5A4A, 0xFF6A5A4A]),
    ],
    note: 'Open jaw one end, ring the other',
    rests: 'side',
  ),
  // c: base, lid, picture, latch and spanner.
  PlainKind('repairKit', 'Repair kit', 'supply', 'repair', 'plastic', [
    PlainWay('orange', 'Orange', [0xFF2D2A33, 0xFFFF7A1A, _white, 0xFF2D2A33]),
    PlainWay('blue', 'Blue', [0xFF2E3A6E, 0xFF3D7BD9, 0xFFF2E26B, _white]),
    PlainWay('clear', 'Clear lid', [
      0xFF2D2A33,
      0xFFBFE8FF,
      _white,
      0xFFFF7A1A,
    ], clear: true),
    PlainWay('lime', 'Clear lime lid', [
      0xFF7A3FD9,
      0xFFA8E61D,
      _white,
      0xFFF2E26B,
    ], clear: true),
  ], note: 'A flat case: patches, glue, a small tool'),
  // c: can, cap, handle bars, label (a fifth: moulded plastic).
  PlainKind('fuelCan', 'Fuel can', 'supply', 'fuel', 'metal', [
    PlainWay('red', 'Red', [0xFFC8342E, 0xFF2D2A33, 0xFFC8342E, 0xFFF2E26B]),
    PlainWay('olive', 'Olive', [
      0xFF5A6A3A,
      0xFF3A3A36,
      0xFF5A6A3A,
      0xFFE8E0C0,
    ]),
    PlainWay('yellow', 'Yellow', [
      0xFFF2C81E,
      0xFF2D2A33,
      0xFFF2C81E,
      0xFF2D2A33,
    ]),
    PlainWay('blue', 'Blue plastic', [
      0xFF2D6BD9,
      _white,
      0xFF2D6BD9,
      _white,
      1,
    ]),
  ], note: 'A 20 litre can: pressed sides, three carry bars'),
  // c: bottle, label, print, cap.
  PlainKind('oilBottle', 'Oil bottle', 'supply', 'oil', 'plastic', [
    PlainWay('gold', 'Black and gold', [
      0xFF2D2A33,
      0xFFD9A93D,
      0xFF2D2A33,
      0xFFD9A93D,
    ]),
    PlainWay('red', 'Red and white', [0xFFC8342E, _white, 0xFFC8342E, _white]),
    PlainWay('teal', 'Teal and yellow', [
      0xFF1FA39A,
      0xFFF2E26B,
      0xFF7A3FD9,
      0xFFF2E26B,
    ]),
    PlainWay('silver', 'Silver and blue', [
      0xFFB9BEC6,
      0xFF2D5FA8,
      _white,
      0xFF2D2A33,
    ]),
  ], note: 'A litre of motor oil, its neck to one side'),
  // c: can, spout and lever.
  PlainKind(
    'flashlight',
    'Flashlight',
    'supply',
    'light',
    'plastic',
    [
      PlainWay('yellow', 'Yellow and black', [
        0xFFF2C81E,
        0xFF2A2B31,
        0xFFE0422E,
        0xFFC8703A,
      ]),
      PlainWay('teal', 'Teal and orange', [
        0xFF1FA39A,
        0xFFFF7A1A,
        0xFFF4EFE2,
        0xFFC8703A,
      ]),
      PlainWay('clearIce', 'Clear ice', [
        0xFF4FC3F7,
        0xFF26345C,
        0xFFFF5FA8,
        0xFFC8703A,
      ], clear: true),
      PlainWay('clearLime', 'Clear lime', [
        0xFFA8E61D,
        0xFF5B2A8C,
        0xFFFF7A1A,
        0xFFD9486E,
      ], clear: true),
    ],
    note: 'A chunky torch, lying: rubber ends, a thumb switch',
    rests: 'side',
  ),
  PlainKind('sprayCan', 'Spray can', 'supply', 'paint', 'metal', [
    PlainWay('pink', 'Hot pink', [
      0xFFFF4FA0,
      0xFFF4EFE2,
      0xFF2A2B31,
      0xFFC2C6CE,
    ]),
    PlainWay('lime', 'Lime', [0xFFA8E61D, 0xFFEDE6FA, 0xFF5B2A8C, 0xFFC2C6CE]),
    PlainWay('cyan', 'Cyan', [0xFF28C4E8, 0xFFFFF3D0, 0xFFFF7A1A, 0xFFC2C6CE]),
    PlainWay('orange', 'Orange', [
      0xFFFF7A1A,
      0xFFE4F7F2,
      0xFF14756E,
      0xFFC2C6CE,
    ]),
    PlainWay('violet', 'Violet', [
      0xFF7A4FE0,
      0xFFFDF6B8,
      0xFFE0422E,
      0xFFC2C6CE,
    ]),
  ], note: 'Its cap off; a blank label a game can print on'),
  PlainKind(
    'oiler',
    'Oil can',
    'supply',
    'oil',
    'metal',
    [
      PlainWay('copper', 'Copper', [0xFFC8703A, 0xFFD9A93D]),
      PlainWay('red', 'Red', [0xFFC8342E, _steel]),
      PlainWay('green', 'Green', [0xFF2CA05A, 0xFFD9A93D]),
      PlainWay('brass', 'Brass', [0xFFD9A93D, _steel]),
      PlainWay('rusty', 'Rusty, old lilac', [0xFF8E7AA8, 0xFF8A4A2C]),
    ],
    note: 'A thumb-pump oiler with a long spout',
    from: ['machine'],
  ),
  // c: case, top, label, print and cell caps.
  PlainKind(
    'carBattery',
    'Car battery',
    'supply',
    'power',
    'plastic',
    [
      PlainWay('black', 'Black and red', [
        0xFF2D2A33,
        0xFFC8342E,
        0xFFF2E26B,
        0xFF2D2A33,
      ]),
      PlainWay('white', 'White and blue', [
        0xFFE8E6DD,
        0xFF2D5FA8,
        0xFF2D5FA8,
        _white,
      ]),
      PlainWay('green', 'Green and yellow', [
        0xFF1E6E40,
        0xFFF2C81E,
        _white,
        0xFF1E6E40,
      ]),
      PlainWay('grape', 'Grape and orange', [
        0xFF4A2E8A,
        0xFFFF7A1A,
        0xFF2D2A33,
        0xFFFF7A1A,
      ]),
      PlainWay('rusty', 'Old, pink and rust', [
        0xFFB87A84,
        0xFF8A4A2C,
        0xFFD8C8A0,
        0xFF5A3426,
      ]),
    ],
    note: 'Twelve volts: two posts, six cell caps',
    from: ['machine'],
  ),
  // c: wrap, top band, print.
  PlainKind('cell', 'Battery cell', 'supply', 'power', 'metal', [
    PlainWay('copper', 'Black and copper', [
      0xFF2D2A33,
      0xFFC8703A,
      0xFFF2E26B,
    ]),
    PlainWay('volt', 'Yellow', [0xFFF2C81E, 0xFF2D2A33, 0xFF2D2A33]),
    PlainWay('lime', 'Lime and silver', [0xFFA8E61D, 0xFFB9BEC6, 0xFF2D2A4A]),
    PlainWay('pink', 'Pink and cyan', [0xFFFF3EA5, 0xFF19D3F0, _white]),
  ], note: 'A fat torch battery'),
  // c: card, bands, brass, bullet.
  PlainKind('bulletBox', 'Box of bullets', 'supply', 'ammo', 'card', [
    PlainWay('buff', 'Buff and red', [
      0xFFD9C8A0,
      0xFFB02E26,
      0xFFD9A93D,
      0xFFC8703A,
    ]),
    PlainWay('green', 'Green and yellow', [
      0xFF2E5A3A,
      0xFFF2C81E,
      0xFFD9A93D,
      0xFF8A8D93,
    ]),
    PlainWay('black', 'Black and gold', [
      0xFF2D2A33,
      0xFFD9A93D,
      0xFFD9A93D,
      0xFFC8703A,
    ]),
    PlainWay('blue', 'Blue and white', [
      0xFF2D5FA8,
      _white,
      0xFFB9BEC6,
      0xFFC8703A,
    ]),
  ], note: 'Its tray pulled out a little'),
  // c: hull, brass, print.
  PlainKind('shell', 'Shotgun shell', 'supply', 'ammo', 'plastic', [
    PlainWay('red', 'Red', [0xFFC8342E, 0xFFD9A93D, 0xFFF2E26B]),
    PlainWay('green', 'Green', [0xFF2CA05A, 0xFFD9A93D, _white]),
    PlainWay('blue', 'Blue', [0xFF2D6BD9, 0xFFB9BEC6, _white]),
    PlainWay('black', 'Black', [0xFF2D2A33, 0xFFD9A93D, 0xFFFF7A1A]),
  ], note: 'One shell, standing'),
  // c: case, bullet, tip.
  PlainKind('cartridge', 'Rifle round', 'supply', 'ammo', 'metal', [
    PlainWay('brass', 'Brass and copper', [0xFFD9A93D, 0xFFC8703A, 0xFFC8703A]),
    PlainWay('tracer', 'Red tip', [0xFFD9A93D, 0xFFC8703A, 0xFFE8304E]),
    PlainWay('steel', 'Steel, black tip', [0xFF8A8D93, 0xFFC8703A, 0xFF2D2A33]),
    PlainWay('silver', 'Silver, blue tip', [
      0xFFC8CDD6,
      0xFFB9BEC6,
      0xFF2D9BFF,
    ]),
    // (And a ring of sealant at its mouth.)
    PlainWay('copper', 'Copper, green tip', [
      0xFFB8683E,
      0xFFC8703A,
      0xFF1F8C6E,
      0xFFC81E3A,
    ]),
  ], note: 'One round, standing'),
  // c: case, bullet, tip, links.
  PlainKind(
    'ammoBelt',
    'Ammo belt',
    'supply',
    'ammo',
    'metal',
    [
      PlainWay('brass', 'Brass', [
        0xFFD9A93D,
        0xFFC8703A,
        0xFFC8703A,
        0xFF3A3A40,
      ]),
      PlainWay('tracer', 'Red tips', [
        0xFFD9A93D,
        0xFFC8703A,
        0xFFE8304E,
        0xFF3A3A40,
      ]),
      PlainWay('steel', 'Steel', [
        0xFF8A8D93,
        0xFFC8703A,
        0xFF2D2A33,
        0xFF5A6A3A,
      ]),
    ],
    note: 'Eleven linked rounds',
    rests: 'side',
  ),
  // c: warhead, band and fins, print, tube.
  PlainKind('rocket', 'Rocket', 'supply', 'ammo', 'metal', [
    PlainWay('olive', 'Olive', [
      0xFF5A6A3A,
      0xFFF2C81E,
      0xFFE8E0C0,
      0xFF4A5632,
    ]),
    PlainWay('white', 'White and red', [_white, 0xFFD23A2E, _ink, 0xFFE8E6DD]),
    PlainWay('grey', 'Grey and blue', [
      0xFF8A8D93,
      0xFF2D6BD9,
      _white,
      0xFF6E6E78,
    ]),
    PlainWay('orange', 'Orange and black', [
      0xFFFF7A1A,
      0xFF2D2A33,
      _white,
      0xFF2D2A33,
    ]),
  ], note: 'Stands on its fins'),
  // ------------------------------------------------------- key items
  // c: paper, accent, contour, water.
  PlainKind(
    'map',
    'Folded map',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('cream', 'Old cream', [
        0xFFE9DDB8,
        0xFFC8452E,
        0xFF9A7B4A,
        0xFF4A90C8,
      ]),
      PlainWay('survey', 'Survey blue', [
        0xFFDCE8F0,
        0xFF1F4FA8,
        0xFF6A8FB8,
        0xFF2D9CDB,
      ]),
      PlainWay('tourist', 'Tourist orange', [
        0xFFFFF1C2,
        0xFFFF5A1F,
        0xFF2BB3A3,
        0xFF3A7BFF,
      ]),
      PlainWay('night', 'Night neon', [
        0xFF1D2340,
        0xFFFF3EA5,
        0xFF4FE0D0,
        0xFF7A5CFF,
      ]),
    ],
    note: 'One fold lifted',
    rests: 'side',
  ),
  // c: paper, wax, ink, stamp.
  PlainKind(
    'letter',
    'Sealed letter',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('cream', 'Cream, red wax', [
        0xFFEFE4C4,
        0xFFB3202E,
        0xFF3A3340,
        0xFF2D6BD9,
      ]),
      PlainWay('airmail', 'Airmail', [
        0xFFF4F1E8,
        0xFFE8304E,
        0xFF26262B,
        0xFF2D6BD9,
      ]),
      PlainWay('pink', 'Pink, gold wax', [
        0xFFFFC6DC,
        0xFFD9A93D,
        0xFF8A2D6B,
        0xFF7A5CFF,
      ]),
      PlainWay('black', 'Black, silver wax', [
        0xFF24242C,
        0xFFB9BEC6,
        0xFFB9BEC6,
        0xFFA8E61D,
      ]),
    ],
    note: 'Wax seal on the flap',
    rests: 'side',
  ),
  // c: border, back, tint, how much of the tint (0..100).
  PlainKind(
    'photo',
    'Photograph',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('white', 'White border', [
        0xFFF4F1E8,
        0xFFE4E0D4,
        0xFFFFFFFF,
        0,
      ]),
      PlainWay('aged', 'Yellowed', [0xFFE9DCB4, 0xFFD8C99C, 0xFFE0B060, 35]),
      PlainWay('sepia', 'Sepia', [0xFFEFE4C4, 0xFFDCCFA8, 0xFFC08A4A, 100]),
      PlainWay('black', 'Black border, cool', [
        0xFF1E1E24,
        0xFF2C2C34,
        0xFF6FA8FF,
        30,
      ]),
    ],
    note: 'An instant photo; pick its picture',
    rests: 'side',
  ),
  // c: card, band, photo ground, ink.
  PlainKind(
    'idCard',
    'ID card',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('staff', 'Staff blue', [
        0xFFF4EFE2,
        0xFF2D6BD9,
        0xFF9CC4FF,
        0xFF26262B,
      ]),
      PlainWay('visitor', 'Visitor red', [
        0xFFFFF1C2,
        0xFFE8304E,
        0xFFFFC6A0,
        0xFF26262B,
      ]),
      PlainWay('lab', 'Lab green', [
        0xFFE8F4EC,
        0xFF2BB36A,
        0xFFBFE8C8,
        0xFF26262B,
      ]),
      PlainWay('hazard', 'Hazard yellow', [
        0xFFF2C81E,
        0xFF26262B,
        0xFFFF7A1A,
        0xFF26262B,
      ]),
    ],
    note: 'A clip-on pass with a picture',
    rests: 'side',
  ),
  // c: card, stripe, chip, mark.
  PlainKind(
    'keycard',
    'Keycard',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('white', 'White and blue', [
        0xFFF4EFE2,
        0xFF2D6BD9,
        0xFFE2B33C,
        0xFF26262B,
      ]),
      PlainWay('black', 'Black and gold', [
        0xFF24242C,
        0xFFE2B33C,
        0xFFE2B33C,
        0xFFE2B33C,
      ]),
      PlainWay('red', 'Red', [0xFFD9263A, 0xFFF4EFE2, 0xFFE2B33C, 0xFFF4EFE2]),
      PlainWay('ice', 'Clear ice', [
        0xFF4FC3F7,
        0xFFF4EFE2,
        0xFFE2B33C,
        0xFFF4EFE2,
      ], clear: true),
      PlainWay('pink', 'Clear pink', [
        0xFFFF6FB5,
        0xFFA8E61D,
        0xFFE2B33C,
        0xFFF4EFE2,
      ], clear: true),
    ],
    note: 'A chip card with a stripe',
    rests: 'side',
  ),
  // c: body, accent, dark, screen.
  PlainKind('radio', 'Hand radio', 'keyitem', 'key', 'plastic', [
    PlainWay('black', 'Black and yellow', [
      0xFF2F3038,
      0xFFF2C81E,
      0xFF141418,
      0xFF9BD45A,
    ]),
    PlainWay('olive', 'Olive', [
      0xFF66753F,
      0xFFFF7A1A,
      0xFF22261A,
      0xFFD9B24A,
    ]),
    PlainWay('rescue', 'Rescue orange', [
      0xFFFF6A1A,
      0xFFF4EFE2,
      0xFF26262B,
      0xFF7FD8E8,
    ]),
    PlainWay('ice', 'Clear ice', [
      0xFF4FC3F7,
      0xFFF4EFE2,
      0xFF1F2A44,
      0xFFBFF2C8,
    ], clear: true),
    PlainWay('grape', 'Clear grape', [
      0xFF9A6CF0,
      0xFFA8E61D,
      0xFF2A1F44,
      0xFFBFF2C8,
    ], clear: true),
  ], note: 'A walkie-talkie: talk key, knob, aerial'),
  // c: body, keys, dark, screen.
  PlainKind(
    'barPhone',
    'Mobile phone',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('navy', 'Navy and silver', [
        0xFF2B3F7A,
        0xFFC2C6CE,
        0xFFF4EFE2,
        0xFFA9D46A,
      ]),
      PlainWay('mustard', 'Mustard and plum', [
        0xFFE0A62B,
        0xFF4A2450,
        0xFFF4EFE2,
        0xFFFFB45A,
      ]),
      PlainWay('clearGrape', 'Clear grape', [
        0xFF9A6CF0,
        0xFF2A1F44,
        0xFFA8E61D,
        0xFFBFF2C8,
      ], clear: true),
      PlainWay('clearAqua', 'Clear aqua', [
        0xFF39D0C8,
        0xFF14424E,
        0xFFFF7A5C,
        0xFFBFF2C8,
      ], clear: true),
    ],
    note: 'A bar phone on its back, a stub of an aerial',
    rests: 'side',
  ),
  PlainKind(
    'flipPhone',
    'Flip phone',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('silver', 'Silver and blue', [
        0xFFC6CBD6,
        0xFF2C4A9A,
        0xFFE8ECF4,
        0xFF8FD8F0,
      ]),
      PlainWay('cherry', 'Cherry and cream', [
        0xFFC8243E,
        0xFFF4E6CC,
        0xFFC8243E,
        0xFFFFD27A,
      ]),
      PlainWay('clearPink', 'Clear pink', [
        0xFFFF7AB8,
        0xFF6A2350,
        0xFFF4EFE2,
        0xFFBFE8F2,
      ], clear: true),
      PlainWay('clearIce', 'Clear ice', [
        0xFF6FCDF7,
        0xFF26345C,
        0xFFF2C81E,
        0xFFBFF2C8,
      ], clear: true),
    ],
    note: 'Open: its keys flat, its lid leaning back',
    rests: 'side',
  ),
  PlainKind(
    'handheld',
    'Hand-held computer',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('graphite', 'Graphite', [
        0xFF4A4D57,
        0xFFFF5A1F,
        0xFF1C1D22,
        0xFFA9C48A,
      ]),
      PlainWay('silver', 'Silver and blue', [
        0xFFC9CED6,
        0xFF2D6BD9,
        0xFF3A3D45,
        0xFF9CC4B0,
      ]),
      PlainWay('atomic', 'Clear purple', [
        0xFF8A5CF0,
        0xFFF2C81E,
        0xFF2A1F44,
        0xFFA9C48A,
      ], clear: true),
      PlainWay('lime', 'Clear lime', [
        0xFFA8E61D,
        0xFFFF3EA5,
        0xFF1F3A1A,
        0xFFC8D8A0,
      ], clear: true),
    ],
    note: 'Screen, little keyboard, a pen down its side',
    rests: 'side',
  ),
  // c: paper, wax, ink, stripe.
  PlainKind(
    'letterOpen',
    'Opened letter',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('cream', 'Cream, red wax', [
        0xFFEFE4C4,
        0xFFB3202E,
        0xFF3A3340,
        0xFF2D6BD9,
      ]),
      PlainWay('airmail', 'Airmail', [
        0xFFF4F1E8,
        0xFFE8304E,
        0xFF26262B,
        0xFF2D6BD9,
      ]),
      PlainWay('pink', 'Pink, gold wax', [
        0xFFFFC6DC,
        0xFFD9A93D,
        0xFF8A2D6B,
        0xFF7A5CFF,
      ]),
      PlainWay('black', 'Black, silver wax', [
        0xFF24242C,
        0xFFB9BEC6,
        0xFFB9BEC6,
        0xFFA8E61D,
      ]),
    ],
    note: 'Its flap up, the seal broken, the page half out',
    rests: 'side',
  ),
  // c: paper, string, label, pattern.
  PlainKind(
    'parcel',
    'Tied parcel',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('kraft', 'Brown paper', [
        0xFFC79A62,
        0xFFF4EFE2,
        0xFFF4EFE2,
        0xFFE8304E,
      ]),
      PlainWay('gift', 'Teal stripes', [
        0xFF1FA89A,
        0xFFFFD23A,
        0xFFF4EFE2,
        0xFFF4EFE2,
      ]),
      PlainWay('dots', 'Purple dots', [
        0xFF6A4BD0,
        0xFFA8E61D,
        0xFFF4EFE2,
        0xFFFF8AC4,
      ]),
      PlainWay('red', 'Red, white string', [
        0xFFD9432F,
        0xFFF4EFE2,
        0xFFFFF1C2,
        0xFF2D6BD9,
      ]),
    ],
    note: 'Wrapped in paper, string both ways, a bow and a label',
    rests: 'side',
  ),
  // c: paper, ink, second colour, pin.
  PlainKind(
    'wanted',
    'Wanted notice',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('old', 'Old paper, red', [
        0xFFE6CF9A,
        0xFF3A2418,
        0xFFC8302A,
        0xFF8A2A22,
      ]),
      PlainWay('punk', 'Hot pink', [
        0xFFFF7CC0,
        0xFF26182E,
        0xFFFFF04A,
        0xFF26262B,
      ]),
      PlainWay('lime', 'Lime and violet', [
        0xFFCDEB5A,
        0xFF2A1F5A,
        0xFFE8304E,
        0xFF2A1F5A,
      ]),
      PlainWay('blue', 'Blueprint', [
        0xFF23408A,
        0xFFEAF4FF,
        0xFFFFC83A,
        0xFFEAF4FF,
      ]),
    ],
    note: 'Pulled off a wall; pick its face',
    rests: 'side',
  ),
  // c: paper, ink, second colour, ribbon.
  PlainKind(
    'wantedRoll',
    'Rolled notice',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('old', 'Old paper, red', [
        0xFFE6CF9A,
        0xFF3A2418,
        0xFFC8302A,
        0xFFC8302A,
      ]),
      PlainWay('punk', 'Hot pink', [
        0xFFFF7CC0,
        0xFF26182E,
        0xFFFFF04A,
        0xFF26262B,
      ]),
      PlainWay('lime', 'Lime and violet', [
        0xFFCDEB5A,
        0xFF2A1F5A,
        0xFFE8304E,
        0xFF5A3FC0,
      ]),
      PlainWay('blue', 'Blueprint', [
        0xFF23408A,
        0xFFEAF4FF,
        0xFFFFC83A,
        0xFFFFC83A,
      ]),
    ],
    note: 'A wanted notice rolled print side out and tied',
    rests: 'side',
  ),
  // c: card, ink, stripe, stamp.
  PlainKind(
    'trainTicket',
    'Train ticket',
    'keyitem',
    'key',
    'card',
    [
      PlainWay('buff', 'Buff and green', [
        0xFFF2DFA8,
        0xFF2A2A36,
        0xFF1F9A6A,
        0xFFC8302A,
      ]),
      PlainWay('pink', 'Pink and blue', [
        0xFFFFC0D8,
        0xFF2A2350,
        0xFF2D6BD9,
        0xFF7A2AC0,
      ]),
      PlainWay('sky', 'Sky and orange', [
        0xFFBFE8F8,
        0xFF1D2A4A,
        0xFFFF7A1A,
        0xFFC8302A,
      ]),
      PlainWay('night', 'Night and lime', [
        0xFF2A2D48,
        0xFFF4EFE2,
        0xFF7AA81A,
        0xFFFF7CC0,
      ]),
    ],
    note: 'A stiff card, clipped by the guard',
    rests: 'side',
  ),
  // c: paper, ink, stripe, second stripe.
  PlainKind(
    'busTicket',
    'Bus ticket',
    'keyitem',
    'key',
    'paper',
    [
      PlainWay('red', 'Red and yellow', [
        0xFFF8F2E2,
        0xFF26262B,
        0xFFE8304E,
        0xFFFFC83A,
      ]),
      PlainWay('teal', 'Teal and coral', [
        0xFFF8F2E2,
        0xFF1D2A4A,
        0xFF1FA89A,
        0xFFFF8A6A,
      ]),
      PlainWay('violet', 'Violet and lime', [
        0xFFF0E8FF,
        0xFF2A1F5A,
        0xFF6A4BD0,
        0xFFB4E61D,
      ]),
      PlainWay('mustard', 'Mustard and navy', [
        0xFFFFF1C2,
        0xFF1D2340,
        0xFFE0A020,
        0xFF6FB8FF,
      ]),
    ],
    note: 'Torn off the roll, a stub at its end',
    rests: 'side',
  ),
  // The Room Creator's own objects as items (carried.dart). c: body, trim,
  // accent.
  PlainKind('pager', 'Pager', 'keyitem', 'key', 'plastic', [
    PlainWay('original', 'Original', [0xFF22A49C, 0xFF2E2C36, 0xFFF4C430]),
    PlainWay('clearGrape', 'Clear grape', [
      0xFFB48CF4,
      0xFF2E2C36,
      0xFF8CEC5C,
    ], clear: true),
    PlainWay('clearLime', 'Clear lime', [
      0xFFB4EC6C,
      0xFF26306E,
      0xFFF04C92,
    ], clear: true),
    PlainWay('clearSmoke', 'Clear smoke', [
      0xFF9A98A6,
      0xFF1E1C24,
      0xFFF4C430,
    ], clear: true),
    PlainWay('hotPink', 'Hot pink and black', [
      0xFFF04C9C,
      0xFF1E1C24,
      0xFF40E0D0,
    ]),
  ], note: 'A belt pager: screen, buttons, a clip'),
  PlainKind('cassettePlayer', 'Cassette player', 'keyitem', 'key', 'plastic', [
    PlainWay('original', 'Original', [0xFF6C90C8, 0xFF2C2A34, 0xFFF07A1C]),
    PlainWay('clearIce', 'Clear ice', [
      0xFFD8E8F4,
      0xFF2C2A34,
      0xFFF07A1C,
    ], clear: true),
    PlainWay('clearMelon', 'Clear watermelon', [
      0xFFF4889C,
      0xFF2A8C44,
      0xFF40D8C8,
    ], clear: true),
    PlainWay('yellowSport', 'Yellow and black', [
      0xFFF4D020,
      0xFF1E1C24,
      0xFFE83C3C,
    ]),
  ], note: 'A tape behind its window, keys on top'),
  PlainKind(
    'disposableCamera',
    'Disposable camera',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('original', 'Original', [0xFF2A2830, 0xFFF4C838, 0xFFC0C4CC]),
      PlainWay('clearIce', 'Clear ice', [
        0xFFD8E8F4,
        0xFFF4C838,
        0xFFC0C4CC,
      ], clear: true),
      PlainWay('clearMelon', 'Clear watermelon', [
        0xFFF4889C,
        0xFF5CC468,
        0xFFC0C4CC,
      ], clear: true),
      PlainWay('tealPink', 'Teal and pink', [
        0xFF1E9CA8,
        0xFFF04C9C,
        0xFFF4F0E4,
      ]),
    ],
    note: 'A card wrapper, a winding wheel, a flash',
  ),
  PlainKind(
    'handheldGame',
    'Handheld game',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('original', 'Original', [0xFFD8303C, 0xFFF4C82C, 0xFFF0A81C]),
      PlainWay('grapeTangerine', 'Grape and tangerine', [
        0xFF5A3CC0,
        0xFFF08A1E,
        0xFF9CE03A,
      ]),
      PlainWay('lagoonCoral', 'Lagoon and coral', [
        0xFF1EAEC8,
        0xFFF0705A,
        0xFFF4D838,
      ]),
      PlainWay('clearGrape', 'Clear grape, magenta buttons', [
        0xFFB890F8,
        0xFF6A2AA8,
        0xFFF03C9C,
      ], clear: true),
      PlainWay('smokeRed', 'Smoke grey, red buttons', [
        0xFF8E8C94,
        0xFF3E3C46,
        0xFFD8303A,
      ]),
    ],
    note: 'A wide game, lying face up',
    rests: 'side',
  ),
  PlainKind(
    'tallHandheld',
    'Tall handheld game',
    'keyitem',
    'key',
    'plastic',
    [
      PlainWay('original', 'Original', [0xFF6CB4E8, 0xFFF0D440, 0xFFF04C92]),
      PlainWay('tangerinePlum', 'Tangerine and plum', [
        0xFFF0802C,
        0xFF6A2A90,
        0xFF38D0E8,
      ]),
      PlainWay('limeNavy', 'Lime and navy', [
        0xFFA8E040,
        0xFF26306E,
        0xFFF04C4C,
      ]),
      PlainWay('cherryAqua', 'Cherry and aqua', [
        0xFFD82A44,
        0xFF3ED8D0,
        0xFFF4E040,
      ]),
      PlainWay('clearLime', 'Clear lime, pink buttons', [
        0xFFC4F084,
        0xFF26306E,
        0xFFF04C92,
      ], clear: true),
    ],
    note: 'An upright game, lying face up',
    rests: 'side',
  ),
  // ----------------------------------------------------------- scrap
  // c: metal, hub.
  PlainKind(
    'gear',
    'Gear',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('steel', 'Steel', [0xFFB9BEC6, 0xFF8A8D93]),
      PlainWay('brass', 'Brass', [0xFFD9A93D, 0xFFB07F22]),
      PlainWay('rusty', 'Rusty iron', [0xFF7A5A44, 0xFF5A4030]),
      PlainWay('orange', 'Machine orange', [0xFFFF7A1A, 0xFF26262B]),
      PlainWay('teal', 'Machine teal', [0xFF1FA89A, 0xFFF2C81E]),
    ],
    note: 'Fourteen teeth, five holes',
    from: ['machine'],
    rests: 'side',
  ),
  PlainKind(
    'gearPair',
    'Double gear',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('steel', 'Steel', [0xFFB9BEC6, 0xFF8A8D93]),
      PlainWay('brass', 'Brass', [0xFFD9A93D, 0xFFB07F22]),
      PlainWay('rusty', 'Rusty iron', [0xFF7A5A44, 0xFF5A4030]),
      PlainWay('purple', 'Machine purple', [0xFF7A5CFF, 0xFFA8E61D]),
    ],
    note: 'A small gear on a big one',
    from: ['machine'],
    rests: 'side',
  ),
  // c: pipe, flange and collar, bore.
  PlainKind(
    'pipe',
    'Pipe piece',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('copper', 'Copper', [0xFFC8703A, 0xFFD9A93D, 0xFF2A1A12]),
      PlainWay('steel', 'Steel', [0xFFB9BEC6, 0xFF8A8D93, 0xFF1E1E24]),
      PlainWay('rusty', 'Rusty iron', [0xFF7A5A44, 0xFF5A4030, 0xFF1E1410]),
      PlainWay('red', 'Fire red', [0xFFD9263A, 0xFFF2C81E, 0xFF1E1E24]),
      PlainWay('pvc', 'Grey plastic', [0xFFC9CED6, 0xFFFF7A1A, 0xFF2A2B31]),
    ],
    note: 'A bend: a flange one end, a collar the other',
    from: ['machine'],
    rests: 'side',
  ),
  // c: wire, between the turns, bare end.
  PlainKind(
    'wire',
    'Wire coil',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('copper', 'Bare copper', [0xFFC8703A, 0xFF7A3F1C, 0xFFE09A5A]),
      PlainWay('red', 'Red', [0xFFD9263A, 0xFF7A1420, 0xFFC8703A]),
      PlainWay('earth', 'Green and yellow', [
        0xFF2BB36A,
        0xFFF2C81E,
        0xFFC8703A,
      ]),
      PlainWay('black', 'Black', [0xFF2F3038, 0xFF141418, 0xFFC8703A]),
      PlainWay('blue', 'Blue', [0xFF2D6BD9, 0xFF16387A, 0xFFC8703A]),
    ],
    note: 'A coil with a loose end',
    from: ['machine'],
    rests: 'side',
  ),
  // c: board, trace, capacitor, connector.
  PlainKind(
    'board',
    'Circuit board',
    'scrap',
    'scrap',
    'plastic',
    [
      PlainWay('green', 'Green', [
        0xFF1F7A4D,
        0xFF7BE0A0,
        0xFF2D6BD9,
        0xFFF4EFE2,
      ]),
      PlainWay('blue', 'Blue', [
        0xFF1F4FA8,
        0xFF8FC4FF,
        0xFFE8304E,
        0xFFF2C81E,
      ]),
      PlainWay('red', 'Red', [0xFFB3202E, 0xFFFFB0A0, 0xFF26262B, 0xFFF4EFE2]),
      PlainWay('night', 'Black and gold', [
        0xFF1E1E24,
        0xFFE2B33C,
        0xFF7A5CFF,
        0xFFA8E61D,
      ]),
    ],
    note: 'A corner snapped off; chips still on it',
    from: ['machine'],
    rests: 'side',
  ),
  // c: plate, second colour, dark.
  PlainKind(
    'plate',
    'Bent metal plate',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('steel', 'Steel', [0xFFB9BEC6, 0xFF8A8D93, 0xFF1E1E24]),
      PlainWay('rusty', 'Rusty iron', [0xFF7A5A44, 0xFF5A4030, 0xFF1E1410]),
      PlainWay('hazard', 'Hazard stripes', [
        0xFFF2C81E,
        0xFF26262B,
        0xFF1E1E24,
      ]),
      PlainWay('blue', 'Chipped blue', [0xFF2D6BD9, 0xFFF4EFE2, 0xFF1E1E24]),
    ],
    note: 'Bolt holes, one torn out',
    from: ['machine'],
    rests: 'side',
  ),
  // c: metal, dark.
  PlainKind(
    'bolts',
    'Screws and bolts',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('zinc', 'Zinc', [0xFFC4C9D0, 0xFF6E727A]),
      PlainWay('brass', 'Brass', [0xFFD9A93D, 0xFF8A6418]),
      PlainWay('black', 'Black oxide', [0xFF3A3D45, 0xFF16161A]),
      PlainWay('rusty', 'Rusty', [0xFF7A5A44, 0xFF3A261A]),
    ],
    note: 'Two bolts, a screw, a nut, a washer',
    from: ['machine'],
    rests: 'side',
  ),
  // c: piston, rod, dark.
  PlainKind(
    'piston',
    'Old piston',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('alu', 'Bare metal', [0xFFC9CED6, 0xFF9A9EA8, 0xFF2A2B31]),
      PlainWay('oily', 'Oily black', [0xFF55565E, 0xFF3A3D45, 0xFF141418]),
      PlainWay('rusty', 'Rusty', [0xFF8A6A54, 0xFF7A5A44, 0xFF1E1410]),
      PlainWay('race', 'Race gold', [0xFFE2B33C, 0xFFD9263A, 0xFF26262B]),
    ],
    note: 'An engine part: crown down, its rod up',
    from: ['machine'],
  ),
  // c: ceramic, band, metal.
  PlainKind(
    'sparkPlug',
    'Spark plug',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('white', 'White', [0xFFF4EFE2, 0xFF2D6BD9, 0xFFB9BEC6]),
      PlainWay('rusty', 'Rusty', [0xFFD8CCB0, 0xFF8A2D1F, 0xFF7A5A44]),
      PlainWay('pink', 'Hot pink', [0xFFFF6FB5, 0xFFF4EFE2, 0xFFB9BEC6]),
      PlainWay('teal', 'Teal', [0xFF2BB3A3, 0xFFF2C81E, 0xFF8A8D93]),
    ],
    note: 'An engine part, lying',
    from: ['machine'],
    rests: 'side',
  ),
  // Car parts, each rusty, cleaned and tuned (plain_junk.dart).
  // c: bucket, rim, lens, bulb and tape.
  PlainKind(
    'headlamp',
    'Headlamp',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('rusty', 'Rusty, teal bucket', [
        0xFF3E8E86,
        0xFF8A4A2C,
        0xFFD8C27A,
        0xFFC8783A,
      ]),
      PlainWay('cleaned', 'Cleaned, coral bucket', [
        0xFFF0705A,
        0xFFD4D8E0,
        0xFFBFE8F4,
        0xFFFFE27A,
      ]),
      PlainWay('tuned', 'Tuned, taped yellow', [
        0xFF5A2FB0,
        0xFFFF4FA0,
        0xFFFFD23A,
        0xFFFFF6D0,
      ]),
    ],
    note: 'Round, its wires cut; the rusty one cracked',
    from: ['machine'],
  ),
  // c: metal, ring, middle.
  PlainKind(
    'hubcap',
    'Hubcap',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('rusty', 'Rusty, mint ring', [
        0xFF8A5A44,
        0xFF7CC8A8,
        0xFF4E7E70,
      ]),
      PlainWay('cleaned', 'Cleaned, sky ring', [
        0xFFC9CED6,
        0xFF2FA8E0,
        0xFFF4EFE2,
      ]),
      PlainWay('tuned', 'Tuned gold, violet ring', [
        0xFFE2B33C,
        0xFF7A35D0,
        0xFF2A1F44,
      ]),
    ],
    note: 'A domed cap, slots round it',
    from: ['machine'],
    rests: 'side',
  ),
  // c: paint, stripe, bare ends.
  PlainKind(
    'coilSpring',
    'Coil spring',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('rusty', 'Rusty, old blue', [
        0xFF4A6E9C,
        0xFFB8683A,
        0xFF7A4A34,
      ]),
      PlainWay('cleaned', 'Cleaned, lemon', [
        0xFFF2D838,
        0xFF2A2A34,
        0xFFB9BEC6,
      ]),
      PlainWay('tuned', 'Tuned, hot magenta', [
        0xFFF0308C,
        0xFF3AE0D0,
        0xFFE2B33C,
      ]),
    ],
    note: 'From under a car, five turns',
    from: ['machine'],
  ),
  // c: rubber, print, inside.
  PlainKind(
    'fanBelt',
    'Fan belt',
    'scrap',
    'scrap',
    'rubber',
    [
      PlainWay('rusty', 'Cracked, faded green', [
        0xFF4A5A48,
        0xFFA8B88A,
        0xFF2E3A2E,
      ]),
      PlainWay('cleaned', 'Cleaned, plum', [
        0xFF4A2A5A,
        0xFFF2C81E,
        0xFF3A2048,
      ]),
      PlainWay('tuned', 'Tuned, electric blue', [
        0xFF1E50E0,
        0xFFFF8A1A,
        0xFF14308A,
      ]),
    ],
    note: 'As it hung on its three pulleys',
    from: ['machine'],
    rests: 'side',
  ),
  // c: body, bowl, brass, gasket.
  PlainKind(
    'carburettor',
    'Carburettor',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('rusty', 'Rusty, jade bowl', [
        0xFF8A6A54,
        0xFF4E9A7A,
        0xFFB08A4A,
        0xFF3A2A24,
      ]),
      PlainWay('cleaned', 'Cleaned, tangerine bowl', [
        0xFFC4C8D4,
        0xFFF5822A,
        0xFFE0B048,
        0xFF2A2A34,
      ]),
      PlainWay('tuned', 'Tuned, violet and lime', [
        0xFF8A5AE0,
        0xFFB4E61D,
        0xFFF0C848,
        0xFF26182E,
      ]),
    ],
    note: 'Its throat in front, the fuel bowl under it',
    from: ['machine'],
  ),
  // c: plate, border, stripe, second stripe.
  PlainKind(
    'blankPlate',
    'Dented blank plate',
    'scrap',
    'scrap',
    'metal',
    [
      PlainWay('rusty', 'Rusty, faded aqua', [
        0xFF9CCFC4,
        0xFF6A4030,
        0xFFA8503A,
        0xFF6E9A96,
      ]),
      PlainWay('cleaned', 'Cleaned, white and sunset', [
        0xFFF4EFE2,
        0xFF2A3A7A,
        0xFFFF6A3A,
        0xFFFFC83A,
      ]),
      PlainWay('tuned', 'Tuned, black and neon', [
        0xFF26222E,
        0xFFB4FF3A,
        0xFFFF3EA5,
        0xFF19D3F0,
      ]),
    ],
    note: 'A car plate with nothing on it',
    from: ['machine'],
    rests: 'side',
  ),
  // ----------------------------------------------------------- drops
  // c: tooth, root, tip.
  PlainKind(
    'fang',
    'Fang',
    'drop',
    'material',
    'bone',
    [
      PlainWay('ivory', 'Ivory', [0xFFF4EBD0, 0xFFD9435A, 0xFFFFFFFF]),
      PlainWay('venom', 'Venom tip', [0xFFF4EBD0, 0xFF8A3FB8, 0xFF7BE03A]),
      PlainWay('black', 'Black', [0xFF34343C, 0xFFD9435A, 0xFFB9BEC6]),
      PlainWay('gold', 'Gold tooth', [0xFFE2B33C, 0xFFD9435A, 0xFFFFF1B0]),
    ],
    note: 'A long curved tooth',
    rests: 'side',
    from: ['bat', 'rat', 'spider', 'dog', 'cat'],
  ),
  // c: claw, cuff, tip.
  PlainKind(
    'claw',
    'Claw',
    'drop',
    'material',
    'bone',
    [
      PlainWay('black', 'Black', [0xFF34343C, 0xFF8A6A54, 0xFF8A8D93]),
      PlainWay('ivory', 'Ivory', [0xFFEDE0BC, 0xFF55565E, 0xFFFFFFFF]),
      PlainWay('red', 'Blood red', [0xFFB3202E, 0xFF2A2B31, 0xFFFF8A5A]),
      PlainWay('teal', 'Teal', [0xFF1FA89A, 0xFF7A5CFF, 0xFFBFF2E8]),
    ],
    note: 'A hooked claw with a tuft of fur',
    rests: 'side',
    from: ['rat', 'bat', 'dog', 'cat', 'scorpionCrab'],
  ),
  // c: bone, shade, marrow.
  PlainKind(
    'bone',
    'Bone',
    'drop',
    'material',
    'bone',
    [
      PlainWay('white', 'White', [0xFFF4EFE2, 0xFFC8BFA4, 0xFFD9435A]),
      PlainWay('old', 'Old yellow', [0xFFE0CF9A, 0xFFA8925A, 0xFF7A5A44]),
      PlainWay('burnt', 'Burnt', [0xFF4A4038, 0xFF26201C, 0xFFFF7A1A]),
      PlainWay('glow', 'Glow green', [0xFFB8F27A, 0xFF5FB83A, 0xFFFFFFFF]),
    ],
    note: 'Two knuckles each end',
    rests: 'side',
    rarity: 1,
    from: ['rat', 'bat', 'dog', 'cat'],
  ),
  // c: fur, marking, skin, cord.
  PlainKind(
    'pelt',
    'Rolled pelt',
    'drop',
    'material',
    'fur',
    [
      PlainWay('grey', 'Grey', [
        0xFF8A8D93,
        0xFF55565E,
        0xFFE0C8A8,
        0xFFD9263A,
      ]),
      PlainWay('tan', 'Tan, dark spots', [
        0xFFC8914A,
        0xFF4A2F1E,
        0xFFE8D0A8,
        0xFF2D6BD9,
      ]),
      PlainWay('tiger', 'Orange stripe', [
        0xFFFF8A1F,
        0xFF26262B,
        0xFFF4E0C0,
        0xFFF4EFE2,
      ]),
      PlainWay('snow', 'White, black spots', [
        0xFFF4EFE2,
        0xFF26262B,
        0xFFE8C8B0,
        0xFFE2B33C,
      ]),
      PlainWay('punk', 'Pink', [
        0xFFFF4FA8,
        0xFF7A5CFF,
        0xFFF4D0D8,
        0xFFA8E61D,
      ]),
    ],
    note: 'Fur rolled and tied',
    rests: 'side',
    from: ['rat', 'dog', 'cat'],
  ),
  // c: membrane, bone, vein.
  PlainKind(
    'batWing',
    'Bat wing',
    'drop',
    'material',
    'skin',
    [
      PlainWay('night', 'Night purple', [0xFF4A2F6E, 0xFF1E1A2A, 0xFFB05CFF]),
      PlainWay('brown', 'Brown', [0xFF7A4A2E, 0xFF2E1E14, 0xFFD98A5A]),
      PlainWay('blood', 'Blood red', [0xFFB3202E, 0xFF2A1014, 0xFFFF8A5A]),
      PlainWay('ghost', 'Ghost white', [0xFFE8E4F0, 0xFF8A8DA8, 0xFFFF9CC4]),
    ],
    note: 'A piece of wing: skin between finger bones',
    rests: 'side',
    from: ['bat'],
  ),
  // c: slime, lid, label.
  PlainKind(
    'slimeJar',
    'Slime in a jar',
    'drop',
    'material',
    'glass',
    [
      PlainWay('green', 'Green', [0xFF5FE03A, 0xFFE8304E, 0xFFF4EFE2]),
      PlainWay('blue', 'Blue', [0xFF3AA8FF, 0xFFF2C81E, 0xFFF4EFE2]),
      PlainWay('pink', 'Pink', [0xFFFF5FB0, 0xFF2BB3A3, 0xFFF4EFE2]),
      PlainWay('tar', 'Tar black', [0xFF3A3050, 0xFFA8E61D, 0xFFF2C81E]),
    ],
    note: 'A glass jar of it, lid on',
    from: ['slime'],
  ),
  // c: slime, core, shine.
  PlainKind(
    'slimeBlob',
    'Slime jelly',
    'drop',
    'material',
    'jelly',
    [
      PlainWay('green', 'Green', [
        0xFF5FE03A,
        0xFFF2C81E,
        0xFFFFFFFF,
      ], clear: true),
      PlainWay('blue', 'Blue', [
        0xFF3AA8FF,
        0xFFFF5FB0,
        0xFFFFFFFF,
      ], clear: true),
      PlainWay('pink', 'Pink', [
        0xFFFF5FB0,
        0xFF7A5CFF,
        0xFFFFFFFF,
      ], clear: true),
      PlainWay('gold', 'Gold', [
        0xFFF2C81E,
        0xFFE8304E,
        0xFFFFFFFF,
      ], clear: true),
    ],
    note: 'A see-through blob, its core inside',
    rarity: 1,
    from: ['slime'],
  ),
  // c: silk, spool, shine.
  PlainKind(
    'silk',
    'Spider silk',
    'drop',
    'material',
    'cloth',
    [
      PlainWay('white', 'White', [0xFFF4F1E8, 0xFF8A5A2E, 0xFFFFFFFF]),
      PlainWay('moon', 'Moon blue', [0xFFBFD8FF, 0xFF2D3A6E, 0xFFFFFFFF]),
      PlainWay('gold', 'Gold', [0xFFF2C81E, 0xFF26262B, 0xFFFFF1B0]),
      PlainWay('widow', 'Widow black', [0xFF34343C, 0xFFD9263A, 0xFF8A8D93]),
    ],
    note: 'Wound on a spool',
    from: ['spider'],
  ),
  // c: sac, vein, duct.
  PlainKind(
    'venom',
    'Venom sac',
    'drop',
    'material',
    'flesh',
    [
      PlainWay('green', 'Green', [0xFF7BE03A, 0xFF2F8A2A, 0xFFE8C8A0]),
      PlainWay('purple', 'Purple', [0xFFB05CFF, 0xFF5A2A9A, 0xFFF4C8D8]),
      PlainWay('amber', 'Amber', [0xFFFFB020, 0xFFB3502A, 0xFFF4E0B0]),
      PlainWay('red', 'Red', [0xFFE8304E, 0xFF7A1420, 0xFFF4C8B0]),
    ],
    note: 'A full sac with its duct',
    rests: 'side',
    rarity: 3,
    from: ['spider', 'scorpionCrab', 'bat'],
  ),
  // c: shell, bumps, rim, underside.
  PlainKind(
    'shellPlate',
    'Shell plate',
    'drop',
    'material',
    'shell',
    [
      PlainWay('red', 'Crab red', [
        0xFFD9432F,
        0xFFFFB07A,
        0xFF8A1F1A,
        0xFFF4E0C0,
      ]),
      PlainWay('blue', 'Blue', [
        0xFF2D6BD9,
        0xFF9CC4FF,
        0xFF16387A,
        0xFFE8F0F4,
      ]),
      PlainWay('sand', 'Sand', [
        0xFFE0BD72,
        0xFF8A5A2E,
        0xFFB08A4A,
        0xFFF4EBD0,
      ]),
      PlainWay('purple', 'Purple', [
        0xFF7A5CFF,
        0xFFA8E61D,
        0xFF3A2A8A,
        0xFFE8E0F4,
      ]),
    ],
    note: 'Torn off a big shell: ribs, a toothed rim, a rough break',
    rests: 'side',
    from: ['scorpionCrab'],
  ),
  // c: bulb, sting, band.
  PlainKind(
    'stinger',
    'Stinger',
    'drop',
    'material',
    'shell',
    [
      PlainWay('amber', 'Amber', [0xFFE09A2A, 0xFF26262B, 0xFF8A5A14]),
      PlainWay('black', 'Black and red', [0xFF34343C, 0xFFE8304E, 0xFF141418]),
      PlainWay('red', 'Red', [0xFFD9432F, 0xFFF2C81E, 0xFF8A1F1A]),
      PlainWay('toxic', 'Toxic green', [0xFF7BE03A, 0xFF7A5CFF, 0xFF2F8A2A]),
    ],
    note: 'The tail tip: a bulb and its hooked sting',
    rests: 'side',
    rarity: 3,
    from: ['scorpionCrab'],
  ),
  // c: cloth, spots, spores, tie.
  PlainKind(
    'spore',
    'Spore pouch',
    'drop',
    'material',
    'cloth',
    [
      PlainWay('red', 'Red, white spots', [
        0xFFD9432F,
        0xFFF4EFE2,
        0xFFF2C81E,
        0xFF8A5A2E,
      ]),
      PlainWay('purple', 'Purple, lime spots', [
        0xFF7A4AB8,
        0xFFA8E61D,
        0xFFA8E61D,
        0xFFF2C81E,
      ]),
      PlainWay('teal', 'Teal, orange spots', [
        0xFF1FA89A,
        0xFFFF7A1A,
        0xFFFFD86B,
        0xFF26262B,
      ]),
      PlainWay('yellow', 'Yellow, black spots', [
        0xFFF2C81E,
        0xFF26262B,
        0xFFFF5FB0,
        0xFFD9263A,
      ]),
    ],
    note: 'A tied pouch, spores heaped in its mouth',
    from: ['mushroom'],
  ),
  // c: vane, tip, shaft.
  PlainKind(
    'feather',
    'Feather',
    'drop',
    'material',
    'feather',
    [
      PlainWay('white', 'White, black tip', [
        0xFFF4F1E8,
        0xFF26262B,
        0xFFE8D8B0,
      ]),
      PlainWay('crow', 'Crow black', [0xFF34343C, 0xFF2D6BD9, 0xFF8A8D93]),
      PlainWay('fire', 'Red and yellow', [0xFFE8304E, 0xFFF2C81E, 0xFFFFF1B0]),
      PlainWay('teal', 'Teal and pink', [0xFF1FA89A, 0xFFFF5FB0, 0xFFF4EFE2]),
    ],
    note: 'A broad flight feather, split here and there, with its quill',
    rests: 'side',
    rarity: 1,
    from: ['bird'],
  ),
  // c: scale, edge, shine.
  PlainKind(
    'scale',
    'Scale',
    'drop',
    'material',
    'scale',
    [
      PlainWay('green', 'Emerald', [0xFF2BB36A, 0xFF14703A, 0xFFBFF2C8]),
      PlainWay('blue', 'Sapphire', [0xFF2D6BD9, 0xFF16387A, 0xFFBFD8FF]),
      PlainWay('gold', 'Gold', [0xFFE2B33C, 0xFF9A6A14, 0xFFFFF1B0]),
      PlainWay('holo', 'Holo pink', [0xFFFF7AC8, 0xFF4FC3F7, 0xFFFFF1B0]),
    ],
    note: 'One big scale, a keel down it',
    rests: 'side',
    rarity: 3,
    from: ['reptile'],
  ),
  // c: housing, iris, glow, cable.
  PlainKind(
    'eyeLens',
    'Machine eye',
    'drop',
    'material',
    'metal',
    [
      PlainWay('red', 'Red eye', [
        0xFF8A8D93,
        0xFFE8304E,
        0xFFFFB0A0,
        0xFF26262B,
      ]),
      PlainWay('blue', 'Blue eye', [
        0xFFC9CED6,
        0xFF2D9CFF,
        0xFFBFF2FF,
        0xFFF2C81E,
      ]),
      PlainWay('green', 'Green eye', [
        0xFF3A3D45,
        0xFF5FE03A,
        0xFFE8FFC8,
        0xFFD9263A,
      ]),
      PlainWay('amber', 'Amber eye', [
        0xFFD9A93D,
        0xFFFF8A1F,
        0xFFFFF1B0,
        0xFF26262B,
      ]),
    ],
    note: 'A lens in its housing, a cut cable',
    rests: 'side',
    rarity: 3,
    from: ['machine'],
  ),
  // --- Materials and valuables ---------------------------------------
  // c: rock, metal, shine.
  PlainKind(
    'ore',
    'Ore lump',
    'material',
    'craft',
    'stone',
    [
      PlainWay('iron', 'Iron ore', [0xFF6B5A52, 0xFFB9BEC6, 0xFFFFFFFF]),
      PlainWay('copper', 'Copper ore', [0xFF4E6B5A, 0xFFE0834A, 0xFFFFD0A8]),
      PlainWay('silver', 'Silver ore', [0xFF3A3D55, 0xFFDDE3EC, 0xFFFFFFFF]),
      PlainWay('gold', 'Gold ore', [0xFF5A4A6B, 0xFFF2C81E, 0xFFFFF6B0]),
      PlainWay('star', 'Star ore', [0xFF1E2238, 0xFF3FE0D0, 0xFFE8FFFF]),
    ],
    note: 'A broken lump of rock, crooked veins and crystals of metal',
    role: 'material',
    rarity: 1,
  ),
  // c: metal, stamp.
  PlainKind(
    'ingot',
    'Ingot',
    'material',
    'craft',
    'metal',
    [
      PlainWay('iron', 'Iron', [0xFF9AA0AA, 0xFF3A3D45]),
      PlainWay('copper', 'Copper', [0xFFD9783A, 0xFF6B2E14]),
      PlainWay('silver', 'Silver', [0xFFE4E8EE, 0xFF6A7080]),
      PlainWay('gold', 'Gold', [0xFFF2C81E, 0xFF8A5A0A]),
      PlainWay('star', 'Star metal', [0xFF3FD0C8, 0xFF0E4A5A]),
    ],
    note: 'A poured bar, its mark and fineness sunk in the top',
    role: 'material',
    rarity: 2,
  ),
  // c: cloth, pattern, second pattern, band.
  PlainKind(
    'cloth',
    'Bolt of cloth',
    'material',
    'craft',
    'cloth',
    [
      PlainWay('stripe', 'Hot stripes', [
        0xFFE8304E,
        0xFFF2C81E,
        0xFFFFFFFF,
        0xFFF4EFE2,
      ]),
      PlainWay('check', 'Teal check', [
        0xFF1FA89A,
        0xFF16324A,
        0xFFFFFFFF,
        0xFFF2C81E,
      ]),
      PlainWay('denim', 'Denim', [
        0xFF2D5BA8,
        0xFF8FB4E8,
        0xFFF2A81E,
        0xFFF4EFE2,
      ]),
      PlainWay('dots', 'Purple dots', [
        0xFF7A3FD0,
        0xFFFF7AC8,
        0xFFB8F03A,
        0xFFF4EFE2,
      ]),
    ],
    note: 'A flat bolt, a paper band round it, its end pulled out',
    rests: 'side',
    role: 'material',
    rarity: 1,
  ),
  // c: leather, underside, strap, buckle.
  PlainKind(
    'leather',
    'Leather roll',
    'material',
    'craft',
    'leather',
    [
      PlainWay('tan', 'Tan', [0xFFB8743A, 0xFFE0B88A, 0xFF4A2A16, 0xFFE8B830]),
      PlainWay('black', 'Black', [
        0xFF2A2A30,
        0xFF6A6A72,
        0xFFD9263A,
        0xFFC9CED6,
      ]),
      PlainWay('red', 'Oxblood', [
        0xFF8A1E2E,
        0xFFD98A8A,
        0xFF26262B,
        0xFFE8B830,
      ]),
      PlainWay('blue', 'Blue suede', [
        0xFF2D6BD9,
        0xFF9CC4FF,
        0xFFF4EFE2,
        0xFFC9CED6,
      ]),
    ],
    note: 'A hide rolled up and strapped, standing on its end',
    role: 'material',
    rarity: 2,
  ),
  // c: bark, wood, rope.
  PlainKind(
    'wood',
    'Wood bundle',
    'material',
    'craft',
    'wood',
    [
      PlainWay('oak', 'Oak', [0xFF6B4A2E, 0xFFE0B878, 0xFFD9C8A0]),
      PlainWay('birch', 'Birch', [0xFFE8E4D8, 0xFFF2DCA8, 0xFFD9263A]),
      PlainWay('cherry', 'Cherry', [0xFF7A2E2E, 0xFFF0A088, 0xFFF4EFE2]),
      PlainWay('blue', 'Blue ironwood', [0xFF24405A, 0xFF7AC8E8, 0xFFF2C81E]),
    ],
    note: 'Three logs bound with two ropes',
    rests: 'side',
    role: 'material',
    rarity: 1,
  ),
  // c: rope, twist, fleck, whipping.
  PlainKind(
    'rope',
    'Rope coil',
    'material',
    'craft',
    'rope',
    [
      PlainWay('hemp', 'Hemp', [
        0xFFD9B878,
        0xFF8A6A3A,
        0xFFF4EFE2,
        0xFFD9263A,
      ]),
      PlainWay('climb', 'Climbing pink', [
        0xFFFF4F9A,
        0xFF2D2D8A,
        0xFFB8F03A,
        0xFF26262B,
      ]),
      PlainWay('hazard', 'Hazard', [
        0xFFF2C81E,
        0xFF26262B,
        0xFF26262B,
        0xFFF4EFE2,
      ]),
      PlainWay('sea', 'Sea blue', [
        0xFF2D8AD9,
        0xFFF4EFE2,
        0xFFE8304E,
        0xFFF4EFE2,
      ]),
    ],
    note: 'Coiled in a stack, its whipped end let down',
    role: 'material',
    rarity: 1,
  ),
  // c: figure, eyes, plinth.
  PlainKind(
    'statuette',
    'Statuette',
    'material',
    'sell',
    'metal',
    [
      PlainWay('gold', 'Gold', [0xFFF2C81E, 0xFFE8304E, 0xFF26262B]),
      PlainWay('jade', 'Jade', [0xFF3FC88A, 0xFFF2C81E, 0xFF4A2A16]),
      PlainWay('rose', 'Rose gold', [0xFFF0A088, 0xFF3FE0D0, 0xFFF4EFE2]),
      PlainWay('onyx', 'Onyx', [0xFF2A2A38, 0xFFB05CFF, 0xFFE8B830]),
    ],
    note: 'A little idol sat cross-legged, long ears, a rayed headdress',
    role: 'valuable',
    rarity: 4,
  ),
  // c: metal, gems, wine.
  PlainKind(
    'goblet',
    'Goblet',
    'material',
    'sell',
    'metal',
    [
      PlainWay('gold', 'Gold, rubies', [0xFFF2C81E, 0xFFE8304E, 0xFF7A1438]),
      PlainWay('silver', 'Silver, sapphires', [
        0xFFDDE3EC,
        0xFF2D6BD9,
        0xFF7A1438,
      ]),
      PlainWay('copper', 'Copper, emeralds', [
        0xFFD9783A,
        0xFF3FC86A,
        0xFF4A1E5A,
      ]),
      PlainWay('black', 'Black iron, amethysts', [
        0xFF3A3D45,
        0xFFB05CFF,
        0xFF5FE03A,
      ]),
    ],
    note: 'A stemmed cup, a band of gems round it, filled to the brim',
    role: 'valuable',
    rarity: 3,
  ),
  // c: metal, gems, lining.
  PlainKind(
    'crown',
    'Crown',
    'material',
    'sell',
    'metal',
    [
      PlainWay('gold', 'Gold, rubies', [0xFFF2C81E, 0xFFE8304E, 0xFF8A1E5A]),
      PlainWay('silver', 'Silver, sapphires', [
        0xFFDDE3EC,
        0xFF2D9CFF,
        0xFF24306B,
      ]),
      PlainWay('rose', 'Rose gold, emeralds', [
        0xFFF0A088,
        0xFF3FC86A,
        0xFF1E5A4A,
      ]),
      PlainWay('black', 'Black iron, amethysts', [
        0xFF3A3D45,
        0xFFB05CFF,
        0xFFD9263A,
      ]),
    ],
    note: 'A band with five points, a gem under each',
    role: 'valuable',
    rarity: 5,
  ),
  // c: bag, cord, coin.
  PlainKind(
    'coinPouch',
    'Coin pouch',
    'material',
    'sell',
    'leather',
    [
      PlainWay('brown', 'Brown, gold coins', [
        0xFF8A5A30,
        0xFFF4EFE2,
        0xFFF2C81E,
      ]),
      PlainWay('red', 'Red, silver coins', [
        0xFFC8283C,
        0xFFF2C81E,
        0xFFDDE3EC,
      ]),
      PlainWay('purple', 'Purple, gold coins', [
        0xFF6A3FB8,
        0xFFB8F03A,
        0xFFF2C81E,
      ]),
      PlainWay('green', 'Green, copper coins', [
        0xFF2E8A5A,
        0xFFF4EFE2,
        0xFFE0834A,
      ]),
    ],
    note: 'A tied pouch, coins in its mouth and three fallen out',
    role: 'valuable',
    rarity: 2,
  ),
  // c: shell, nacre, pearl.
  PlainKind(
    'pearl',
    'Pearl in its shell',
    'material',
    'sell',
    'shell',
    [
      PlainWay('white', 'White pearl', [0xFFE8C8B0, 0xFFF8E8F0, 0xFFFFFFFF]),
      PlainWay('black', 'Black pearl', [0xFF5A6A8A, 0xFFC8D8F0, 0xFF3A3050]),
      PlainWay('pink', 'Pink pearl', [0xFFF07A9A, 0xFFFFE0F0, 0xFFFFB0D0]),
      PlainWay('gold', 'Golden pearl', [0xFF7A4FB8, 0xFFE8D8FF, 0xFFF2C81E]),
    ],
    note: 'A ribbed shell hinged open, the pearl on its lower half',
    role: 'valuable',
    rarity: 4,
  ),
  // c: case, dial, hands, accent.
  PlainKind(
    'watch',
    'Pocket watch',
    'material',
    'sell',
    'metal',
    [
      PlainWay('gold', 'Gold', [
        0xFFF2C81E,
        0xFFF8F2E0,
        0xFF26262B,
        0xFFE8304E,
      ]),
      PlainWay('silver', 'Silver, blue dial', [
        0xFFDDE3EC,
        0xFF24408A,
        0xFFF4EFE2,
        0xFFF2C81E,
      ]),
      PlainWay('copper', 'Copper, green dial', [
        0xFFD9783A,
        0xFF1E5A4A,
        0xFFF4EFE2,
        0xFFF2C81E,
      ]),
      PlainWay('black', 'Black, lime dial', [
        0xFF3A3D45,
        0xFFB8F03A,
        0xFF26262B,
        0xFFE8304E,
      ]),
    ],
    note: 'An open-faced watch lying on its back, winder, bow and chain',
    rests: 'side',
    role: 'valuable',
    rarity: 3,
  ),
  // c: box, trim, movement, lining.
  PlainKind(
    'musicBox',
    'Music box',
    'material',
    'sell',
    'wood',
    [
      PlainWay('walnut', 'Walnut, red lining', [
        0xFF6B3E24,
        0xFFF2C81E,
        0xFFE8B830,
        0xFFC8283C,
      ]),
      PlainWay('white', 'White, blue lining', [
        0xFFF4EFE2,
        0xFFE8B830,
        0xFFE8B830,
        0xFF2D6BD9,
      ]),
      PlainWay('pink', 'Pink, purple lining', [
        0xFFFF7AC8,
        0xFFFFFFFF,
        0xFFDDE3EC,
        0xFF6A3FB8,
      ]),
      PlainWay('teal', 'Teal, orange lining', [
        0xFF1FA89A,
        0xFFF2C81E,
        0xFFE8B830,
        0xFFFF7A1F,
      ]),
    ],
    note: 'Its lid open on a mirror, the pinned drum and comb, a crank',
    role: 'valuable',
    rarity: 3,
  ),
  // c: body, grip and trim, lens ring, accent.
  PlainKind(
    'camera',
    'Camera',
    'material',
    'sell',
    'plastic',
    [
      PlainWay('black', 'Black', [
        0xFF2A2A30,
        0xFF4A4A52,
        0xFFC9CED6,
        0xFFE8304E,
      ]),
      PlainWay('silver', 'Silver', [
        0xFFC9CED6,
        0xFF26262B,
        0xFF4A4A52,
        0xFF2D9CFF,
      ]),
      PlainWay('yellow', 'Yellow', [
        0xFFF2C81E,
        0xFF26262B,
        0xFF26262B,
        0xFFE8304E,
      ]),
      PlainWay('pink', 'Hot pink', [
        0xFFFF4F9A,
        0xFFF4EFE2,
        0xFF6A3FB8,
        0xFF3FE0D0,
      ]),
      PlainWay('clear', 'Clear grape', [
        0xFF9A6AE8,
        0xFF6A3FB8,
        0xFFC9CED6,
        0xFFB8F03A,
      ], clear: true),
    ],
    note: 'A compact camera: a big lens, a flash, a grip, the button on top',
    role: 'valuable',
    rarity: 3,
  ),
  // c: card, foil, creature, back.
  PlainKind(
    'card',
    'Rare trading card',
    'material',
    'sell',
    'card',
    [
      PlainWay('holo', 'Holo', [
        0xFF2D6BD9,
        0xFF9CF0E8,
        0xFFFF7AC8,
        0xFF24306B,
      ]),
      PlainWay('gold', 'Gold foil', [
        0xFF8A1E2E,
        0xFFF2C81E,
        0xFFFF8A1F,
        0xFF4A1E5A,
      ]),
      PlainWay('toxic', 'Toxic', [
        0xFF26262B,
        0xFFB8F03A,
        0xFF5FE03A,
        0xFF6A3FB8,
      ]),
      PlainWay('shadow', 'Shadow', [
        0xFF4A2A7A,
        0xFFDDE3EC,
        0xFFB05CFF,
        0xFF26262B,
      ]),
    ],
    note: 'A foil card: a horned little creature in its window, four stars',
    rests: 'side',
    role: 'valuable',
    rarity: 4,
  ),
  // c: disc, label, ink.
  PlainKind(
    'record',
    'Gold record',
    'material',
    'sell',
    'metal',
    [
      PlainWay('gold', 'Gold', [0xFFF2C81E, 0xFFE8304E, 0xFFF4EFE2]),
      PlainWay('platinum', 'Platinum', [0xFFDDE3EC, 0xFF2D6BD9, 0xFFF4EFE2]),
      PlainWay('rose', 'Rose gold', [0xFFF0A088, 0xFF26262B, 0xFFF2C81E]),
      PlainWay('ice', 'Diamond', [0xFFA8E8FF, 0xFF6A3FB8, 0xFFF4EFE2]),
    ],
    note: 'An award disc: fine grooves, a wedge of light, its label',
    rests: 'side',
    role: 'valuable',
    rarity: 4,
  ),
  // --- Things you equip ----------------------------------------------
  // c: band, stone, setting.
  PlainKind(
    'ring',
    'Ring',
    'trinket',
    'equip',
    'metal',
    [
      PlainWay('ruby', 'Gold, ruby', [0xFFF2C81E, 0xFFE8304E, 0xFFF2C81E]),
      PlainWay('sapphire', 'Silver, sapphire', [
        0xFFDDE3EC,
        0xFF2D6BD9,
        0xFFDDE3EC,
      ]),
      PlainWay('emerald', 'Black, emerald', [
        0xFF3A3D45,
        0xFF3FE06A,
        0xFFF2C81E,
      ]),
      PlainWay('amethyst', 'Rose gold, amethyst', [
        0xFFF0A088,
        0xFFB05CFF,
        0xFFF4EFE2,
      ]),
      PlainWay('ice', 'Platinum, ice', [0xFFF4F6FA, 0xFF9CF0FF, 0xFFF2C81E]),
    ],
    note: 'A band on its edge, a big cut stone in a clawed setting',
    rarity: 3,
  ),
  // c: metal, stone, rays, chain.
  PlainKind(
    'amulet',
    'Amulet',
    'trinket',
    'equip',
    'metal',
    [
      PlainWay('sun', 'Sun: gold, ruby', [
        0xFFF2C81E,
        0xFFE8304E,
        0xFFFF8A1F,
        0xFFF2C81E,
      ]),
      PlainWay('moon', 'Moon: silver, sapphire', [
        0xFFDDE3EC,
        0xFF2D9CFF,
        0xFF24408A,
        0xFFDDE3EC,
      ]),
      PlainWay('toxic', 'Toxic: black, lime', [
        0xFF3A3D45,
        0xFFB8F03A,
        0xFF5FE03A,
        0xFF8A8D93,
      ]),
      PlainWay('heart', 'Heart: rose, pink', [
        0xFFF0A088,
        0xFFFF4F9A,
        0xFFF4EFE2,
        0xFFF2C81E,
      ]),
    ],
    note: 'A rayed medallion with a stone, on its chain',
    rests: 'side',
    rarity: 4,
  ),
  // c: dice, pips, cord.
  PlainKind(
    'dice',
    'Lucky dice',
    'trinket',
    'equip',
    'plastic',
    [
      PlainWay('white', 'White', [0xFFF4EFE2, 0xFF26262B, 0xFFE8304E]),
      PlainWay('red', 'Red', [0xFFD9263A, 0xFFF4EFE2, 0xFFF4EFE2]),
      PlainWay('lime', 'Lime', [0xFFB8F03A, 0xFF26262B, 0xFF6A3FB8]),
      PlainWay('purple', 'Purple, gold pips', [
        0xFF6A3FB8,
        0xFFF2C81E,
        0xFFF2C81E,
      ]),
      PlainWay('black', 'Black, pink pips', [
        0xFF26262B,
        0xFFFF4F9A,
        0xFF3FE0D0,
      ]),
    ],
    note: 'A pair of dice on one cord',
    rarity: 2,
  ),
  // c: metal, enamel, emblem.
  PlainKind(
    'badge',
    'Badge',
    'trinket',
    'equip',
    'metal',
    [
      PlainWay('gold', 'Gold, blue', [0xFFF2C81E, 0xFF2D6BD9, 0xFFF2C81E]),
      PlainWay('silver', 'Silver, red', [0xFFDDE3EC, 0xFFD9263A, 0xFFF4EFE2]),
      PlainWay('black', 'Black, lime', [0xFF3A3D45, 0xFF26262B, 0xFFB8F03A]),
      PlainWay('pink', 'Rose gold, pink', [0xFFF0A088, 0xFFFF4F9A, 0xFFF4EFE2]),
    ],
    note: 'A five-pointed star, a bolt of lightning on its boss',
    rests: 'side',
    rarity: 2,
  ),
  // c: band, stripe, second stripe.
  PlainKind(
    'wristband',
    'Wristband',
    'trinket',
    'equip',
    'cloth',
    [
      PlainWay('white', 'White, red and blue', [
        0xFFF4EFE2,
        0xFFD9263A,
        0xFF2D6BD9,
      ]),
      PlainWay('black', 'Black, yellow', [0xFF26262B, 0xFFF2C81E, 0xFFF4EFE2]),
      PlainWay('pink', 'Pink, teal', [0xFFFF4F9A, 0xFFF4EFE2, 0xFF3FE0D0]),
      PlainWay('green', 'Green, gold and red', [
        0xFF2E8A5A,
        0xFFF2C81E,
        0xFFD9263A,
      ]),
      PlainWay('purple', 'Purple, lime', [0xFF6A3FB8, 0xFFB8F03A, 0xFFF4EFE2]),
    ],
    note: 'A terry sweatband on its edge, three stripes round it',
    rarity: 1,
  ),
  // c: body, legs, core, glow.
  PlainKind(
    'powerChip',
    'Power chip',
    'trinket',
    'equip',
    'plastic',
    [
      PlainWay('black', 'Black, red core', [
        0xFF26262B,
        0xFFF2C81E,
        0xFFD9263A,
        0xFFFF8A6A,
      ]),
      PlainWay('blue', 'Blue, yellow core', [
        0xFF2D5BA8,
        0xFFDDE3EC,
        0xFFF2A81E,
        0xFFFFF1B0,
      ]),
      PlainWay('white', 'White, teal core', [
        0xFFF4EFE2,
        0xFFF2C81E,
        0xFF1FA89A,
        0xFFBFFFF2,
      ]),
      PlainWay('purple', 'Purple, lime core', [
        0xFF6A3FB8,
        0xFFDDE3EC,
        0xFF5FE03A,
        0xFFE8FFC8,
      ]),
      PlainWay('clear', 'Clear orange', [
        0xFFFF8A1F,
        0xFFDDE3EC,
        0xFF2D9CFF,
        0xFFBFF2FF,
      ], clear: true),
    ],
    note: 'A chip on ten legs, a glowing core proud of its top',
    rests: 'side',
    rarity: 3,
  ),
  // c: border, fill, face, ink.
  PlainKind(
    'sticker',
    'Sticker',
    'trinket',
    'equip',
    'paper',
    [
      PlainWay('hot', 'Hot', [0xFFF4EFE2, 0xFFFF7A1F, 0xFFF2C81E, 0xFF26262B]),
      PlainWay('cool', 'Cool', [
        0xFFF4EFE2,
        0xFF2D9CFF,
        0xFFB8F03A,
        0xFF24306B,
      ]),
      PlainWay('pink', 'Pink', [
        0xFF26262B,
        0xFFFF4F9A,
        0xFFF4EFE2,
        0xFF26262B,
      ]),
      PlainWay('toxic', 'Toxic', [
        0xFFB8F03A,
        0xFF6A3FB8,
        0xFFB8F03A,
        0xFF26262B,
      ]),
      PlainWay('holo', 'Holo', [
        0xFFDDE3EC,
        0xFF3FE0D0,
        0xFFFFB0D0,
        0xFF4A2A7A,
      ]),
    ],
    note: 'A die-cut burst, a grinning flame-haired face on it',
    rests: 'side',
    rarity: 1,
  ),
  // c: tags, silencer, chain, stamp.
  PlainKind(
    'dogTags',
    'Dog tags',
    'trinket',
    'equip',
    'metal',
    [
      PlainWay('steel', 'Steel, black rims', [
        0xFFC9CED6,
        0xFF26262B,
        0xFFC9CED6,
        0xFF4A4A52,
      ]),
      PlainWay('gold', 'Gold, red rims', [
        0xFFF2C81E,
        0xFFD9263A,
        0xFFF2C81E,
        0xFF8A5A0A,
      ]),
      PlainWay('black', 'Black, lime rims', [
        0xFF3A3D45,
        0xFFB8F03A,
        0xFF8A8D93,
        0xFFB8F03A,
      ]),
      PlainWay('pink', 'Pink, white rims', [
        0xFFFF7AC8,
        0xFFF4EFE2,
        0xFFDDE3EC,
        0xFF8A1E5A,
      ]),
    ],
    note: 'Two stamped tags with rubber rims on a ball chain',
    rests: 'side',
    rarity: 2,
  ),
  ...ammoKinds,
  ...bombKinds,
  ...pickupKinds,
  ...realPickupKinds,
  // ----------------------------------------------------------- food
  // c: what is spread on it (and a knob of butter).
  PlainKind(
    'toast',
    'Slice of toast',
    'food',
    'heal',
    'food',
    [
      PlainWay('plain', 'Plain', []),
      PlainWay('butter', 'Buttered', [0xFFFFD75E, 0xFFFFE27A]),
      PlainWay('jam', 'Strawberry jam', [0xFFC8202C]),
    ],
    rests: 'side',
    rarity: 1,
  ),
  PlainKind(
    'toastBitten',
    'Toast with a bite taken',
    'food',
    'heal',
    'food',
    [
      PlainWay('plain', 'Plain', []),
      PlainWay('butter', 'Buttered', [0xFFFFD75E, 0xFFFFE27A]),
      PlainWay('jam', 'Strawberry jam', [0xFFC8202C]),
    ],
    rests: 'side',
    rarity: 1,
  ),
];

Iterable<PlainKind> plainKindsOf(String family) =>
    plainKinds.where((k) => k.family == family);

PlainKind? plainKind(String id) {
  for (final k in plainKinds) {
    if (k.id == id) return k;
  }
  return null;
}

/// [d]'s kind (its family's first if it names none).
PlainKind plainKindIn(GameItemDesign d) {
  final k = plainKind(d.part('${d.family}Kind', ''));
  return k != null && k.family == d.family ? k : plainKindsOf(d.family).first;
}

/// How good a car part is in a colourway: 'rusty', 'cleaned' or 'tuned'
/// (exported as `quality`; the other colourways are only colours).
const _qualities = {'rusty': 'rusty', 'cleaned': 'cleaned', 'tuned': 'tuned'};
const Map<String, Map<String, String>> plainQuality = {
  'headlamp': _qualities,
  'hubcap': _qualities,
  'coilSpring': _qualities,
  'fanBelt': _qualities,
  'carburettor': _qualities,
  'blankPlate': _qualities,
  'gear': {'rusty': 'rusty', 'steel': 'cleaned', 'teal': 'tuned'},
  'piston': {'rusty': 'rusty', 'alu': 'cleaned', 'race': 'tuned'},
  'sparkPlug': {'rusty': 'rusty', 'white': 'cleaned', 'pink': 'tuned'},
  'carBattery': {'rusty': 'rusty', 'white': 'cleaned', 'grape': 'tuned'},
  'oiler': {'rusty': 'rusty', 'copper': 'cleaned', 'green': 'tuned'},
};

/// [d]'s colourway (its kind's first if it names none).
PlainWay plainWayIn(GameItemDesign d) {
  final k = plainKindIn(d);
  final id = d.part('${d.family}Way', '');
  for (final w in k.ways) {
    if ('${k.id}.${w.id}' == id) return w;
  }
  return k.ways.first;
}

/// How worn [d] is, 0..1.
double plainWearIn(GameItemDesign d) =>
    (d.sliders['${d.family}Wear'] ?? plainWearRest).clamp(0.0, 1.0);

const plainWearRest = 0.35;

/// The pictures of each kind that has one to pick.
const _pictures = {
  'photo': photoPictures,
  'wanted': wantedPictures,
  'wantedRoll': wantedPictures,
};

List<(String, String, String)> _picturesOf(String? kind) =>
    _pictures[kind] ?? photoPictures;

final List<ItemSlot> plainSlots = [
  for (final (fam, _, _) in plainFamilies) ...[
    ItemSlot(
      '${fam}Kind',
      'Kind',
      [
        for (final k in plainKindsOf(fam))
          ItemOption(k.id, k.label, note: k.note),
      ],
      area: 'type',
      family: fam,
    ),
    ItemSlot(
      '${fam}Way',
      'Colourway',
      [
        for (final k in plainKindsOf(fam))
          for (final w in k.ways)
            ItemOption(
              '${k.id}.${w.id}',
              w.label,
              note: w.clear ? 'Clear: you see inside' : '',
            ),
      ],
      area: 'colour',
      family: fam,
      allowed: (d) {
        final k = plainKindIn(d);
        return [for (final w in k.ways) '${k.id}.${w.id}'];
      },
    ),
  ],
  // (The photograph's picture and a wanted notice's face: a game can also
  // put in its own.)
  ItemSlot(
    'keyitemPicture',
    'Picture',
    [
      for (final (id, label, note) in [...photoPictures, ...wantedPictures])
        ItemOption(id, label, note: note),
    ],
    area: 'colour',
    family: 'keyitem',
    when: (d) => _pictures.containsKey(d.parts['keyitemKind']),
    allowed: (d) => [for (final p in _picturesOf(d.parts['keyitemKind'])) p.$1],
  ),
];

final List<ItemSlider> plainSliders = [
  for (final (fam, _, _) in plainFamilies)
    ItemSlider(
      '${fam}Wear',
      fam == 'food' ? 'How toasted' : 'Wear',
      area: 'colour',
      family: fam,
      min: 0,
      max: 1,
      rest: plainWearRest,
    ),
];

/// One ready-made item per kind (its first colourway), and a second for
/// kinds with a clear colourway that is not their first.
final List<GameItemDesign> plainPresets = [
  for (final k in plainKinds) ...[
    GameItemDesign(
      name: k.label,
      family: k.family,
      parts: {
        '${k.family}Kind': k.id,
        '${k.family}Way': '${k.id}.${k.ways.first.id}',
        if (k.family == 'keyitem') 'keyitemPicture': _picturesOf(k.id).first.$1,
      },
      sliders: {'${k.family}Wear': plainWearRest},
    ),
    for (final w in k.ways.skip(1))
      if (w.clear && !k.ways.first.clear)
        GameItemDesign(
          name: '${k.label} (${w.label.toLowerCase()})',
          family: k.family,
          parts: {
            '${k.family}Kind': k.id,
            '${k.family}Way': '${k.id}.${w.id}',
            if (k.family == 'keyitem')
              'keyitemPicture': _picturesOf(k.id).first.$1,
          },
          sliders: {'${k.family}Wear': plainWearRest},
        ),
  ],
];
