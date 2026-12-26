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
}

/// The plain families: id, label, what one is called.
const plainFamilies = <(String, String, String)>[
  ('cure', 'Healing & cures', 'Cure'),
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
  // c: steel, dipped grip (the steel's own colour: none).
  // c: base, lid, picture, latch and spanner.
  // c: can, cap, handle bars, label (a fifth: moulded plastic).
  // c: bottle, label, print, cap.
  // c: can, spout and lever.
  // c: case, top, label, print and cell caps.
  // c: wrap, top band, print.
  // c: card, bands, brass, bullet.
  // c: hull, brass, print.
  // c: case, bullet, tip.
  // c: case, bullet, tip, links.
  // c: warhead, band and fins, print, tube.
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
];

final List<ItemSlider> plainSliders = [
  for (final (fam, _, _) in plainFamilies)
    ItemSlider(
      '${fam}Wear',
      'Wear',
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
      },
      sliders: {'${k.family}Wear': plainWearRest},
    ),
    for (final w in k.ways.skip(1))
      if (w.clear && !k.ways.first.clear)
        GameItemDesign(
          name: '${k.label} (${w.label.toLowerCase()})',
          family: k.family,
          parts: {'${k.family}Kind': k.id, '${k.family}Way': '${k.id}.${w.id}'},
          sliders: {'${k.family}Wear': plainWearRest},
        ),
  ],
];
