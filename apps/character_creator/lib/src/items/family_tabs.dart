part of 'item_tabs.dart';

// The pages of keys, coins, gems and books (potions are [itemCategories]).

/// A key: the type (family and bow), the bow, the stem, the bit, the
/// metal and what hangs on its ring.
final List<ItemCategory> keyCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'bow'),
  ItemCategory('bow', 'Bow', Icons.vpn_key_outlined, [
    ItemPage('Bow', 'label', (c) => [
      ?_slot(c, 'bow', 'label'),
      ?_slot(c, 'bowCover', 'label'),
      ..._colours(c, const ['keyCap']),
    ]),
  ], area: 'bow'),
  ItemCategory('stem', 'Stem', Icons.height, [
    ItemPage('Stem', 'item', (c) => [
      ?_slot(c, 'collar', 'item'),
      ?_slot(c, 'shaft', 'item'),
      ?_slider(c, 'shaftLen'),
      ?_slider(c, 'keySize'),
    ]),
  ], area: 'stem'),
  ItemCategory('bit', 'Bit', Icons.settings_input_component_outlined, [
    ItemPage('Bit', 'cap', (c) => [
      ?_slot(c, 'bit', 'cap'),
      ?_slider(c, 'keyCut'),
      NoteRow('Each cut pattern is its own key: the export carries its '
          'cut code for a lock to match.'),
    ]),
  ], area: 'bit'),
  ItemCategory('metal', 'Metal', Icons.palette_outlined, [
    ItemPage('Metal', 'item', (c) => [?_slot(c, 'keyFinish', 'item')]),
  ], area: 'finish'),
  ItemCategory('extra', 'Extra', Icons.inventory_2_outlined, [
    ItemPage('Extra', 'full', (c) => [
      ?_slot(c, 'keyExtra', 'full'),
      ..._colours(c, const ['keyCharm']),
    ]),
  ], area: 'extra'),
];

/// A coin: the type (family and shape), its rim and size, both faces'
/// art and print colours, its material, and what is beside it.
final List<ItemCategory> coinCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'coin'),
  ItemCategory('shape', 'Shape', Icons.circle_outlined, [
    ItemPage('Shape', 'front', (c) => [
      ?_slot(c, 'rim', 'front'),
      ?_slider(c, 'coinSize'),
      ?_slider(c, 'coinThick'),
    ]),
  ], area: 'coin'),
  ItemCategory('faces', 'Faces', Icons.image_outlined, [
    ItemPage('Front', 'label', (c) => [
      ?_slot(c, 'faceFront', 'label'),
      ?_slot(c, 'faceStyle', 'label'),
      ?_slot(c, 'faceBg', 'label'),
    ]),
    ItemPage('Back', 'back', (c) => [
      ?_slot(c, 'faceBack', 'back'),
      ?_slot(c, 'coinValue', 'back'),
    ]),
    ItemPage('Colours', 'label', (c) => [
      ..._colours(c, const ['coinInk', 'coinInk2']),
      NoteRow('Print colours show on printed and holographic art.'),
    ]),
  ], area: 'faces'),
  ItemCategory('material', 'Material', Icons.palette_outlined, [
    ItemPage('Material', 'item', (c) => [
      ?_slot(c, 'coinFinish', 'item'),
      ..._colours(c, const ['coinColor']),
    ]),
  ], area: 'material'),
  ItemCategory('extra', 'Extra', Icons.inventory_2_outlined, [
    ItemPage('Extra', 'full', (c) => [
      ?_slot(c, 'coinExtra', 'full'),
      ?_slider(c, 'stackCount'),
    ]),
  ], area: 'extra'),
];

/// A gem: the type (family and cut), its size, colour and clarity, and
/// its setting.
final List<ItemCategory> gemCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'cut'),
  ItemCategory('cut', 'Cut', Icons.diamond_outlined, [
    ItemPage('Cut', 'item', (c) => [?_slider(c, 'gemSize')]),
  ], area: 'cut'),
  ItemCategory('colour', 'Colour', Icons.palette_outlined, [
    ItemPage('Colour', 'item', (c) => [
      ..._colours(c, const ['gem']),
      ?_slot(c, 'gemClarity', 'item'),
      ?_slot(c, 'gemGlow', 'item'),
    ]),
  ], area: 'colour'),
  ItemCategory('setting', 'Setting', Icons.radio_button_checked, [
    ItemPage('Setting', 'item', (c) => [
      ?_slot(c, 'setting', 'item'),
      ..._optional(c, 'setFinish', 'item', null),
      if (c.d.part('cut') == 'cluster')
        NoteRow('A crystal cluster sits on its own rock.'),
    ]),
  ], area: 'setting'),
];

/// A book: the type (family and kind of book), its size, cover, spine
/// and page edges.
final List<ItemCategory> bookCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('size', 'Size', Icons.height, [
    ItemPage('Size', 'item', (c) => [
      ?_slider(c, 'bookHeight'),
      ?_slider(c, 'bookWidth'),
      ?_slider(c, 'bookThick'),
    ]),
  ], area: 'shape'),
  ItemCategory('cover', 'Cover', Icons.menu_book_outlined, [
    ItemPage('Cover', 'label', (c) => [
      ?_slot(c, 'bookMaterial', 'label'),
      ..._colours(c, const ['bookCover', 'bookAccent', 'bookInk']),
      ?_slider(c, 'bookWear'),
    ]),
  ], area: 'cover'),
  ItemCategory('spine', 'Spine', Icons.view_column_outlined, [
    ItemPage('Spine', 'cap', (c) => [
      ?_slot(c, 'bookSpine', 'cap'),
      ..._colours(c, const ['bookMetal']),
    ]),
  ], area: 'spine'),
  ItemCategory('pages', 'Pages', Icons.article_outlined, [
    ItemPage('Page edges', 'item', (c) => [
      ?_slot(c, 'bookEdges', 'item'),
      ..._colours(c, const ['bookPages']),
    ]),
  ], area: 'pages'),
];
