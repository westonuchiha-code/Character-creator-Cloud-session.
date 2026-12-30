part of 'item_tabs.dart';

// The pages of keys, coins, gems, books, boxes, spiky balls and orbs
// (potions are [itemCategories]).

/// A key: the type (family and bow), the bow, the stem, the bit, the
/// metal and what hangs on its ring.
final List<ItemCategory> keyCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'bow'),
  ItemCategory('bow', 'Bow', Icons.vpn_key_outlined, [
    ItemPage(
      'Bow',
      'label',
      (c) => [
        ?_slot(c, 'bow', 'label'),
        ?_slot(c, 'bowCover', 'label'),
        ..._colours(c, const ['keyCap']),
      ],
    ),
  ], area: 'bow'),
  ItemCategory('stem', 'Stem', Icons.height, [
    ItemPage(
      'Stem',
      'item',
      (c) => [
        ?_slot(c, 'collar', 'item'),
        ?_slot(c, 'shaft', 'item'),
        ?_slider(c, 'shaftLen'),
        ?_slider(c, 'keySize'),
      ],
    ),
  ], area: 'stem'),
  ItemCategory('bit', 'Bit', Icons.settings_input_component_outlined, [
    ItemPage(
      'Bit',
      'cap',
      (c) => [
        ?_slot(c, 'bit', 'cap'),
        ?_slider(c, 'keyCut'),
        NoteRow(
          'Each cut pattern is its own key: the export carries its '
          'cut code for a lock to match.',
        ),
      ],
    ),
  ], area: 'bit'),
  ItemCategory('metal', 'Metal', Icons.palette_outlined, [
    ItemPage('Metal', 'item', (c) => [?_slot(c, 'keyFinish', 'item')]),
  ], area: 'finish'),
  ItemCategory('extra', 'Extra', Icons.inventory_2_outlined, [
    ItemPage(
      'Extra',
      'full',
      (c) => [
        ?_slot(c, 'keyExtra', 'full'),
        ..._colours(c, const ['keyCharm']),
      ],
    ),
  ], area: 'extra'),
];

/// A coin: the type (family and shape), its rim and size, both faces'
/// art and print colours, its material, and what is beside it.
final List<ItemCategory> coinCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'coin'),
  ItemCategory('shape', 'Shape', Icons.circle_outlined, [
    ItemPage(
      'Shape',
      'front',
      (c) => [
        ?_slot(c, 'rim', 'front'),
        ?_slider(c, 'coinSize'),
        ?_slider(c, 'coinThick'),
      ],
    ),
  ], area: 'coin'),
  ItemCategory('faces', 'Faces', Icons.image_outlined, [
    ItemPage(
      'Front',
      'label',
      (c) => [
        ?_slot(c, 'faceFront', 'label'),
        ?_slot(c, 'faceStyle', 'label'),
        ?_slot(c, 'faceBg', 'label'),
      ],
    ),
    ItemPage(
      'Back',
      'back',
      (c) => [
        ?_slot(c, 'faceBack', 'back'),
        ?_slot(c, 'coinValue', 'back'),
        if (c.d.part('faceFront') != 'value' && c.d.part('faceBack') != 'value')
          NoteRow(
            'Neither face shows its value: it goes with the export for a '
            'game.',
          ),
      ],
    ),
    ItemPage(
      'Colours',
      'label',
      (c) => [
        ..._colours(c, const ['coinInk', 'coinInk2']),
        NoteRow('Print colours show on printed and holographic art.'),
      ],
    ),
  ], area: 'faces'),
  ItemCategory('material', 'Material', Icons.palette_outlined, [
    ItemPage(
      'Material',
      'item',
      (c) => [
        ?_slot(c, 'coinFinish', 'item'),
        ..._colours(c, const ['coinColor']),
        if (const {'card', 'plastic'}.contains(c.d.part('coinFinish')))
          NoteRow('Card and plastic look alike: the export says which it is.'),
      ],
    ),
  ], area: 'material'),
  ItemCategory('extra', 'Extra', Icons.inventory_2_outlined, [
    ItemPage(
      'Extra',
      'full',
      (c) => [?_slot(c, 'coinExtra', 'full'), ?_slider(c, 'stackCount')],
    ),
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
    ItemPage(
      'Colour',
      'item',
      (c) => [
        ..._colours(c, const ['gem']),
        ?_slot(c, 'gemClarity', 'item'),
        ?_slot(c, 'gemGlow', 'item'),
      ],
    ),
  ], area: 'colour'),
  ItemCategory('setting', 'Setting', Icons.radio_button_checked, [
    ItemPage(
      'Setting',
      'item',
      (c) => [
        ?_slot(c, 'setting', 'item'),
        ..._optional(c, 'setFinish', 'item', null),
        if (c.d.part('cut') == 'cluster')
          NoteRow('A crystal cluster sits on its own rock.'),
      ],
    ),
  ], area: 'setting'),
];

/// A book: the type (family and kind of book), its size, cover (material,
/// colours, layout, lettering), title, spine, page edges and the extras
/// (corners, closure, ribbon, obi, tabs, clear cover, stickers, label,
/// tape).
final List<ItemCategory> bookCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('size', 'Size', Icons.height, [
    ItemPage(
      'Size',
      'item',
      (c) => [
        ?_slider(c, 'bookHeight'),
        ?_slider(c, 'bookWidth'),
        ?_slider(c, 'bookThick'),
      ],
    ),
  ], area: 'shape'),
  ItemCategory('cover', 'Cover', Icons.menu_book_outlined, [
    ItemPage(
      'Material',
      'label',
      (c) => [
        ?_slot(c, 'bookMaterial', 'label'),
        ..._colours(c, const ['bookCover', 'bookAccent', 'bookInk']),
        ?_slider(c, 'bookWear'),
        NoteRow(
          'Wear rubs the corners, edges and where hands hold the '
          'book; gilt letters lose their gold first.',
        ),
      ],
    ),
    ItemPage(
      'Colourway',
      'front',
      (c) => [
        _row(
          c,
          'Colourway',
          [
            for (final w in bookColorways)
              (w.label, w.applyTo(c.d), w.isOn(c.d)),
          ],
          shot: 'front',
          id: 'colourway',
        ),
        ..._colours(c, const ['bookCover', 'bookAccent', 'bookInk']),
      ],
    ),
    ItemPage(
      'Layout',
      'front',
      (c) => [
        ?_slot(c, 'bookLayout', 'front'),
        ..._optional(
          c,
          'bookEmblem',
          'front',
          'This layout has no picture (a comic cover is all panels).',
        ),
        ..._optional(
          c,
          'bookBorder',
          'front',
          'This layout has a double frame of its own.',
        ),
      ],
    ),
    ItemPage(
      'Lettering',
      'label',
      (c) => [
        ?_slot(c, 'bookLetters', 'label'),
        ?_slot(c, 'bookFont', 'label'),
        ..._smallTitle(c),
        ..._colours(c, const ['bookInk']),
      ],
    ),
  ], area: 'cover'),
  ItemCategory('title', 'Title', Icons.title, [
    ItemPage(
      'Title',
      'label',
      (c) => [
        ActionRow(
          'Type a title',
          icon: Icons.keyboard_outlined,
          id: 'bookTitle',
          key: const Key('bookTitleButton'),
          value: bookTitleOf(c.d),
          run: (context) async {
            final w = await askText(
              context,
              title: 'Title',
              initial: bookTitleOf(c.d),
              maxLength: bookTitleMax,
              allowed: padUi(context) == null
                  ? null
                  : RegExp("[A-Za-z0-9 !?.,&'-]"),
              pad: padUi(context),
            );
            if (w != null) c.set(c.d.withText(cleanTitle(w)), group: 'title');
          },
        ),
        ActionRow(
          'Make one up',
          icon: Icons.auto_awesome_outlined,
          id: 'bookTitleRandom',
          run: (_) => c.set(
            c.d.withText(madeUpTitle(DateTime.now().microsecondsSinceEpoch)),
          ),
        ),
        ?_slot(c, 'bookFont', 'label'),
        ..._smallTitle(c),
        ?_slot(c, 'bookLetters', 'label'),
        NoteRow(
          'Kana and other letters can be typed with a keyboard; the '
          'controller keyboard types Latin letters. The title is on the '
          'cover, the back and, where it fits, the spine.',
        ),
      ],
    ),
  ], area: 'title'),
  ItemCategory('spine', 'Spine', Icons.view_column_outlined, [
    ItemPage(
      'Spine',
      'cap',
      (c) => [
        ?_slot(c, 'bookSpine', 'cap'),
        ..._colours(c, const ['bookMetal']),
      ],
    ),
  ], area: 'spine'),
  ItemCategory('pages', 'Pages', Icons.article_outlined, [
    ItemPage(
      'Page edges',
      'item',
      (c) => [
        ?_slot(c, 'bookEdges', 'item'),
        ..._colours(c, const ['bookPages']),
      ],
    ),
    ItemPage(
      'Read',
      'label',
      (c) => [
        ActionRow(
          'Read and write',
          icon: Icons.chrome_reader_mode_outlined,
          id: 'bookRead',
          key: const Key('bookReadButton'),
          value: c.d.pages.isEmpty
              ? 'blank'
              : '${c.d.pages.length} page${c.d.pages.length == 1 ? '' : 's'}',
          run: (context) =>
              openBookReader(context, c.controller, pad: padUi(context)),
        ),
        ..._colours(c, const ['bookPages']),
        ?_slot(c, 'bookFont', 'label'),
        NoteRow('What is written on the pages is in this lettering too.'),
        ..._smallTitle(c),
        NoteRow(
          'Opens the book on two facing pages: turn them, write on '
          'them, put pages in or take them out. The pages go with the '
          'book when it is saved and in its game export.',
        ),
      ],
    ),
  ], area: 'pages'),
  ItemCategory('extra', 'Extras', Icons.inventory_2_outlined, [
    ItemPage(
      'Corners',
      'item',
      (c) => [
        ..._fits(
          c,
          'bookCorners',
          'item',
          'Soft covers have no metal corners.',
        ),
        ..._colours(c, const ['bookMetal']),
      ],
    ),
    ItemPage(
      'Closure',
      'item',
      (c) => [
        ..._fits(
          c,
          'bookClosure',
          'item',
          'Only a novel, a tome or a diary closes.',
        ),
        ..._colours(c, const ['bookMetal']),
      ],
    ),
    ItemPage(
      'Ribbon',
      'cap',
      (c) => [
        ..._fits(c, 'bookRibbon', 'cap', 'Only hardcovers carry a ribbon.'),
        ..._colours(c, const ['bookRibbon']),
      ],
    ),
    ItemPage(
      'Obi',
      'front',
      (c) => [
        ..._fits(
          c,
          'bookObi',
          'front',
          'A paper band goes round a novel, paperback, manga or picture '
              'book, not over metal corners or a banded spine.',
        ),
        ..._colours(c, const ['bookObi']),
      ],
    ),
    ItemPage(
      'Tabs',
      'item',
      (c) => [
        ..._fits(c, 'bookTabs', 'item', 'This book takes no index tabs.'),
        ..._colours(c, const ['bookTabs']),
      ],
    ),
    ItemPage(
      'Clear cover',
      'item',
      (c) => [
        ..._fits(
          c,
          'bookJacket',
          'item',
          'A clear plastic cover fits a book that wraps its spine and has '
              'no closure.',
        ),
      ],
    ),
    ItemPage(
      'Stickers',
      'cap',
      (c) => [
        ..._fits(c, 'bookSticker', 'front', 'This book takes no sticker.'),
        ..._colours(c, const ['bookSticker']),
        ..._fits(
          c,
          'bookLabel',
          'cap',
          'Library labels go on a book that wraps its spine (not a comic '
              'or a magazine).',
        ),
        ..._fits(c, 'bookTape', 'cap', 'Tape goes with a library label.'),
      ],
    ),
  ], area: 'extra'),
];

/// A box: the type (family and kind of box), its size, its state and
/// contents, what it is made of (material, colourway, wear) and its
/// markings (print, label, handling icons, marker).
final List<ItemCategory> boxCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('size', 'Size', Icons.height, [
    ItemPage(
      'Size',
      'item',
      (c) => [
        ?_slider(c, 'boxWidth'),
        ?_slider(c, 'boxHeight'),
        ?_slider(c, 'boxDepth'),
      ],
    ),
  ], area: 'shape'),
  ItemCategory('state', 'State', Icons.unarchive_outlined, [
    ItemPage(
      'State',
      'inside',
      (c) => [
        ?_slot(c, 'boxState', 'inside'),
        ..._colours(c, const ['boxTape']),
        NoteRow(
          'Open is flaps out, a lid up, or a lid off and leaning on '
          'the box. A game is told the state and what is inside.',
        ),
      ],
    ),
    ItemPage(
      'Contents',
      'inside',
      (c) => [
        ..._fits(c, 'boxFill', 'inside', 'These boxes are stacked shut.'),
        if (const {'closed', 'taped'}.contains(c.d.part('boxState')))
          NoteRow('The contents show when the box is open.'),
      ],
    ),
  ], area: 'state'),
  ItemCategory('material', 'Material', Icons.palette_outlined, [
    ItemPage(
      'Material',
      'item',
      (c) => [
        ?_slot(c, 'boxMaterial', 'item'),
        ..._colours(c, const ['boxColour', 'boxInside']),
        ?_slider(c, 'boxWear'),
        NoteRow(
          'Wear scuffs the walls, leaves old tape and a torn patch, '
          'and crushes a corner of a shut box.',
        ),
      ],
    ),
    ItemPage(
      'Colourway',
      'item',
      (c) => [
        _row(
          c,
          'Colourway',
          [
            for (final w in boxColorways)
              (
                w.label,
                ItemKit.repair(withBoxColorway(c.d, w)),
                c.d.part('boxMaterial') == 'printed' && w.isOn(c.d),
              ),
          ],
          shot: 'item',
          id: 'colourway',
        ),
        ..._colours(c, const ['boxColour', 'boxInside']),
        NoteRow('A colourway makes the box a printed one.'),
      ],
    ),
  ], area: 'material'),
  ItemCategory('marks', 'Markings', Icons.label_outline, [
    ItemPage(
      'Print',
      'label',
      (c) => [
        ?_slot(c, 'boxPrint', 'label'),
        ..._colours(c, const ['boxAccent']),
      ],
    ),
    ItemPage(
      'Label',
      'item',
      (c) => [
        ?_slot(c, 'boxLabel', 'item'),
        ?_slot(c, 'boxIcons', 'item'),
        NoteRow(
          'They go on the walls of a tall box and on the top of a '
          'low one.',
        ),
      ],
    ),
    ItemPage(
      'Marker',
      'marker',
      (c) => [
        ?_slot(c, 'boxScribble', 'marker'),
        ..._colours(c, const ['boxInk']),
      ],
    ),
  ], area: 'marks'),
];

/// A spiky ball: the type (family and kind), the ball (body, size and
/// colours), its spikes (type, how many, shape, colours), its finish and
/// colourway, and its fitting (fuse, pin, chain, haft).
final List<ItemCategory> spikeballCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('ball', 'Ball', Icons.circle_outlined, [
    ItemPage(
      'Ball',
      'item',
      (c) => [
        ?_slot(c, 'spikeBody', 'item'),
        ?_slider(c, 'spikeSize'),
        ..._colours(c, const ['spikeBall', 'spikeBand']),
        NoteRow(
          'From a 10 cm toy to a metre-wide sea mine: the kind sets the '
          'size, the slider takes it from about half to twice that.',
        ),
      ],
    ),
  ], area: 'body'),
  ItemCategory('spikes', 'Spikes', Icons.brightness_7_outlined, [
    ItemPage(
      'Spikes',
      'label',
      (c) => [
        ?_slot(c, 'spikeType', 'label'),
        ?_slot(c, 'spikeLayout', 'item'),
        if (c.d.part('spikeFitting') != 'none' &&
            c.d.part('spikeLayout') != 'none')
          NoteRow('A spike where the fitting goes is left out.'),
      ],
    ),
    ItemPage(
      'Shape',
      'label',
      (c) => [
        ..._sliders(c, const [
          'spikeLength',
          'spikeThick',
        ], 'This ball has no spikes.'),
        if (c.d.part('spikeLayout') != 'none')
          NoteRow('Crowded spikes are made thinner so they never touch.'),
      ],
    ),
    ItemPage(
      'Colours',
      'item',
      (c) => [
        ..._optional(c, 'spikeMix', 'item', 'This ball has no spikes.'),
        ..._colours(c, const [
          'spikeA',
          'spikeB',
          'spikeC',
          'spikeD',
          'spikeCollar',
        ]),
      ],
    ),
  ], area: 'spikes'),
  ItemCategory('finish', 'Finish', Icons.palette_outlined, [
    ItemPage(
      'Finish',
      'item',
      (c) => [
        ?_slot(c, 'spikeFinish', 'item'),
        ?_slider(c, 'spikeWear'),
        NoteRow('Wear scuffs plastic, rusts iron and chips painted metal.'),
      ],
    ),
    ItemPage(
      'Colourway',
      'item',
      (c) => [
        _row(
          c,
          'Colourway',
          [
            for (final w in spikeColorways)
              (w.label, ItemKit.repair(withSpikeColorway(c.d, w)), w.isOn(c.d)),
          ],
          shot: 'item',
          id: 'colourway',
        ),
        ..._colours(c, const ['spikeBall', 'spikeA']),
      ],
    ),
  ], area: 'finish'),
  ItemCategory('fitting', 'Fitting', Icons.local_fire_department_outlined, [
    ItemPage(
      'Fitting',
      'cap',
      (c) => [
        ?_slot(c, 'spikeFitting', 'cap'),
        ..._colours(c, const ['spikeFit']),
        NoteRow(
          'A game is told what it is for (toy, bomb, grenade, mine or '
          'mace), whether it can be thrown and where its fuse, ring, '
          'chain or grip is.',
        ),
      ],
    ),
  ], area: 'fitting'),
];

/// An orb: the type (family and kind), its shape (and size, squash),
/// its pattern (colours, sparkle, twist), what it is made of and its
/// colourway, and what holds it (a stand, a jar, a bowl).
final List<ItemCategory> orbCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('shape', 'Shape', Icons.circle_outlined, [
    ItemPage(
      'Shape',
      'item',
      (c) => [
        ?_slot(c, 'orbShape', 'item'),
        ?_slider(c, 'orbSize'),
        ?_slider(c, 'orbSquash'),
        NoteRow(
          'From a bead a few millimetres across to a crystal ball: the '
          'kind sets the size, the slider takes it from half to three '
          'times that.',
        ),
      ],
    ),
  ], area: 'shape'),
  ItemCategory('pattern', 'Pattern', Icons.blur_circular, [
    ItemPage(
      'Pattern',
      'label',
      (c) => [
        ?_slot(c, 'orbPattern', 'label'),
        ..._sliders(c, const [
          'orbTwist',
          'orbDetail',
        ], 'A plain orb has no pattern to turn or size.'),
      ],
    ),
    ItemPage(
      'Colours',
      'label',
      (c) => [
        ..._optional(c, 'orbMix', 'label', 'A plain orb has one colour.'),
        ..._colours(c, const ['orbA', 'orbB', 'orbC']),
      ],
    ),
    ItemPage(
      'Sparkle',
      'label',
      (c) => [
        ?_slot(c, 'orbSparkle', 'label'),
        NoteRow('Glitter is fine and bright; aventurine is thick and coppery.'),
      ],
    ),
  ], area: 'pattern'),
  ItemCategory('material', 'Material', Icons.palette_outlined, [
    ItemPage(
      'Material',
      'item',
      (c) => [
        ?_slot(c, 'orbMaterial', 'item'),
        ..._colours(c, const ['orbBase']),
        NoteRow(
          'In clear glass the pattern is inside: a vane, ribbons or a '
          'core you can see through to.',
        ),
      ],
    ),
    ItemPage(
      'Colourway',
      'item',
      (c) => [
        _row(
          c,
          'Colourway',
          [
            for (final w in orbColorways)
              (w.label, ItemKit.repair(withOrbColorway(c.d, w)), w.isOn(c.d)),
          ],
          shot: 'item',
          id: 'colourway',
        ),
        ..._colours(c, const ['orbBase', 'orbA']),
      ],
    ),
  ], area: 'material'),
  ItemCategory('extras', 'Extras', Icons.emoji_events_outlined, [
    ItemPage(
      'Stand',
      'full',
      (c) => [
        ..._optional(
          c,
          'orbStand',
          'full',
          'A stand holds one orb: a jar or bowl has none.',
        ),
        ..._colours(c, const ['orbStand']),
      ],
    ),
    ItemPage(
      'How many',
      'full',
      (c) => [
        ?_slot(c, 'orbGroup', 'full'),
        ..._colours(c, const ['orbStand']),
        NoteRow(
          'A game is told what it is for (marble, gem, treasure, pickup, '
          'eye or projectile), what it is made of, whether it glows, is '
          'see-through, rolls or can be thrown, and how many there are.',
        ),
      ],
    ),
  ], area: 'extras'),
];

/// A slot's row when the item has a choice there, or a note why not.
List<PageRow> _fits(ItemCtx ctx, String id, String shot, String why) {
  final slot = ItemKit.slot(id)!;
  if (slot.optionsFor(ctx.d).length < 2) return [NoteRow(why)];
  return [?_slot(ctx, id, shot)];
}

final List<ItemCategory> mushroomCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('shape', 'Shape', Icons.height, [
    ItemPage(
      'Shape',
      'item',
      (c) => [
        ?_slider(c, 'mushSize'),
        ?_slider(c, 'mushWidth'),
        ?_slider(c, 'mushHeight'),
        ?_slider(c, 'mushLean'),
        NoteRow(
          'The kind sets the size, from a tiny bonnet to a big puffball; '
          'the sliders take it smaller or bigger, wider, taller and leaning.',
        ),
      ],
    ),
  ], area: 'shape'),
  ItemCategory('cap', 'Cap', Icons.umbrella_outlined, [
    ItemPage(
      'Pattern',
      'label',
      (c) => [
        ?_slot(c, 'mushSurface', 'label'),
        ..._colours(c, const ['mushCap', 'mushPattern']),
      ],
    ),
    ItemPage(
      'Drips and eyes',
      'label',
      (c) => [
        ..._optional(
          c,
          'mushDrips',
          'label',
          'This kind has no drips or drops.',
        ),
        ..._optional(c, 'mushEyes', 'label', 'This kind has no eyes.'),
        ..._colours(c, const ['mushDrip', 'mushEye']),
      ],
    ),
  ], area: 'cap'),
  ItemCategory('under', 'Underside', Icons.waves, [
    ItemPage(
      'Underside',
      'item',
      (c) => [
        ..._optional(
          c,
          'mushUnder',
          'item',
          'This kind has no cap to have an underside.',
        ),
        ..._colours(c, const ['mushUnder']),
      ],
    ),
    ItemPage(
      'Net veil',
      'item',
      (c) => [
        ..._optional(c, 'mushVeil', 'item', 'This kind has no veil.'),
        ..._colours(c, const ['mushVeil']),
        NoteRow('A lace net hangs from under the cap; not with ink drips.'),
      ],
    ),
  ], area: 'under'),
  ItemCategory('stem', 'Stem', Icons.park_outlined, [
    ItemPage(
      'Stem',
      'cap',
      (c) => [
        ..._optional(c, 'mushStem', 'cap', 'This kind has no stem.'),
        ..._optional(c, 'mushRing', 'cap', 'This kind has no ring.'),
        ..._colours(c, const ['mushStem']),
      ],
    ),
  ], area: 'stem'),
  ItemCategory('colour', 'Colour', Icons.palette_outlined, [
    ItemPage(
      'Colourway',
      'item',
      (c) => [
        _row(
          c,
          'Colourway',
          [
            for (final w in mushColorways)
              (w.label, ItemKit.repair(withMushColorway(c.d, w)), w.isOn(c.d)),
          ],
          shot: 'item',
          id: 'colourway',
        ),
        ..._colours(c, const ['mushCap', 'mushStem']),
      ],
    ),
    ItemPage(
      'Glow',
      'item',
      (c) => [
        ?_slot(c, 'mushGlow', 'item'),
        ..._colours(c, const ['mushGlowColor']),
      ],
    ),
  ], area: 'colour'),
  ItemCategory('group', 'How many', Icons.grain, [
    ItemPage(
      'How many',
      'full',
      (c) => [
        ..._optional(
          c,
          'mushGroup',
          'full',
          'This kind grows as one piece: a bracket, a coral or a clump.',
        ),
        NoteRow(
          'A game is told the kind, underside, stem, ring, pattern, drips, '
          'eyes, whether it glows, how many there are and their size.',
        ),
      ],
    ),
  ], area: 'group'),
];

/// A desk toy: the kind (the ray gun vape, for show only) and its
/// colourway.
final List<ItemCategory> deskCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('colour', 'Colour', Icons.palette_outlined, [
    ItemPage(
      'Colourway',
      'item',
      (c) => [
        ?_slot(c, 'deskColourway', 'item'),
        NoteRow(
          'A desk toy is for show: it sits on a desk or a shelf and is '
          'not used.',
        ),
      ],
    ),
  ], area: 'colour'),
];

/// A plain item (healing and cures, repairs and supplies, key items,
/// scrap): its kind, then its colourway and how worn it is. Nothing
/// else: these are plain models, not a maker of their own.
List<ItemCategory> plainCategories(String family) {
  final (way, picture, wear) = _plainRows[family]!;
  return _plainCategories[family] ??= [
    ItemCategory('type', 'Type', Icons.category_outlined, [
      ItemPage('Type', 'item', _typeRows),
    ], area: 'type'),
    ItemCategory('colour', 'Colour', Icons.palette_outlined, [
      ItemPage(
        'Colourway',
        'item',
        (c) => [
          ?_slot(c, way, 'item'),
          if (picture != null) ..._optional(c, picture, 'label', null),
          ?_slider(c, wear),
          NoteRow(
            family == 'food'
                ? 'From pale to dark. In the file a game finds where a mouth '
                      'holds it as well as where a hand does.'
                : 'Wear runs from new to well used: scuffs, grime, chipped '
                      'paint, rust, stains. A clear colourway shows what is inside.',
          ),
        ],
      ),
    ], area: 'colour'),
  ];
}

/// Each plain family's rows: its colourway, its picture (the photograph's)
/// and its wear.
const _plainRows = <String, (String, String?, String)>{
  'cure': ('cureWay', null, 'cureWear'),
  'supply': ('supplyWay', null, 'supplyWear'),
  'keyitem': ('keyitemWay', 'keyitemPicture', 'keyitemWear'),
  'scrap': ('scrapWay', null, 'scrapWear'),
  'drop': ('dropWay', null, 'dropWear'),
  'material': ('materialWay', null, 'materialWear'),
  'trinket': ('trinketWay', null, 'trinketWear'),
  'ammo': ('ammoWay', null, 'ammoWear'),
  'bomb': ('bombWay', null, 'bombWear'),
  'pickup': ('pickupWay', null, 'pickupWear'),
  'food': ('foodWay', null, 'foodWear'),
};

final _plainCategories = <String, List<ItemCategory>>{};

/// A chest (treasure chest, trunk, coffer, crate, barrel): its kind and
/// size, its lid and state and what is inside, its body and colours, its
/// metal trim and lock.
final List<ItemCategory> chestCategories = [
  ItemCategory('type', 'Type', Icons.category_outlined, [
    ItemPage('Type', 'item', _typeRows),
  ], area: 'type'),
  ItemCategory('shape', 'Shape', Icons.height, [
    ItemPage(
      'Shape',
      'item',
      (c) => [
        ..._fits(c, 'chestLid', 'item', 'This kind has a flat lid.'),
        ?_slider(c, 'chestWidth'),
        ?_slider(c, 'chestHeight'),
        ?_slider(c, 'chestDepth'),
      ],
    ),
  ], area: 'shape'),
  ItemCategory('state', 'State', Icons.unarchive_outlined, [
    ItemPage(
      'Lid',
      'item',
      (c) => [
        ?_slot(c, 'chestState', 'item'),
        NoteRow(
          'The lid is its own part on its hinge: a game is told where the '
          'hinge is and how far it turns, and opens it itself.',
        ),
      ],
    ),
    ItemPage(
      'Inside',
      'inside',
      (c) => [
        ?_slot(c, 'chestLoot', 'inside'),
        ..._colours(c, const ['chestLining']),
        NoteRow(
          'A game is told where the loot spot is and how much room is '
          'inside, whatever it puts there.',
        ),
      ],
    ),
  ], area: 'state'),
  ItemCategory('material', 'Material', Icons.palette_outlined, [
    ItemPage(
      'Body',
      'item',
      (c) => [
        ..._fits(c, 'chestBody', 'item', 'This kind has one body.'),
        ..._colours(c, const ['chestWood']),
        ?_slider(c, 'chestWear'),
      ],
    ),
    ItemPage(
      'Colourway',
      'item',
      (c) => [
        _row(
          c,
          'Colourway',
          [
            for (final w in chestColorways)
              (w.label, ItemKit.repair(w.applyTo(c.d)), w.isOn(c.d)),
          ],
          shot: 'item',
          id: 'colourway',
        ),
        ..._colours(c, const ['chestWood', 'chestMetalColour', 'chestLining']),
      ],
    ),
  ], area: 'material'),
  ItemCategory('trim', 'Trim', Icons.hardware_outlined, [
    ItemPage(
      'Trim',
      'item',
      (c) => [
        ..._fits(c, 'chestTrim', 'item', 'A barrel always has its hoops.'),
        ?_slot(c, 'chestMetal', 'item'),
        ..._colours(c, const ['chestMetalColour']),
      ],
    ),
    ItemPage(
      'Lock',
      'label',
      (c) => [
        ..._fits(c, 'chestLock', 'label', 'A barrel has no lock.'),
        if (c.d.part('chestLock') == 'padlock')
          NoteRow('The padlock is its own part: a game can take it off.'),
      ],
    ),
  ], area: 'trim'),
];

/// A line when the title is too long for the lettering picked (it is in
/// small letters then).
List<PageRow> _smallTitle(ItemCtx c) => [
  if (!bookFontShows(c.d))
    NoteRow(
      'The title is too long for this lettering here, so it is in small '
      'letters: a shorter title or another layout shows it.',
    ),
];
