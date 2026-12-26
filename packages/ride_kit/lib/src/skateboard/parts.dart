/// The skateboard's slots, colours and ready-made boards.
library;

import '../design.dart';
import '../registry.dart';
import '../stickers.dart';
import 'graphics.dart';
import 'shapes.dart';
import 'snow.dart';

/// Bold colours offered first on any channel.
const _bold = <int>[
  0xFFFF3B6B, // raspberry
  0xFFFF7A1A, // orange
  0xFFFFD21F, // sunflower
  0xFFB6F032, // lime
  0xFF1FCB8B, // jade
  0xFF19B5C8, // turquoise
  0xFF2447D6, // cobalt
  0xFF7A3FE0, // violet
  0xFFFF7ACB, // bubblegum
  0xFFFF5A4F, // coral
  0xFFF4EFE2, // cream
  0xFF17171B, // black
];

const _wheelColors = <int>[
  0xFFFF9A1F, // amber
  0xFFE2261C, // red
  0xFF9BE22D, // lime
  0xFFFF4FD0, // magenta
  0xFF39D5E8, // aqua
  0xFFF5F0DE, // bone
  0xFFE8F216, // neon yellow
  0xFF8A4FFF, // grape
  0xFF5FF2C0, // mint
  0xFF2A2A30, // black
  0xFFFFB3D1, // pastel pink
  0xFFC8B4FF, // lavender
  0xFF9EE6D8, // pastel teal
];

/// Ridden on snow (a shape that only goes on snow always is).
bool _snow(ItemDesign d) =>
    d.parts['rideOn'] == 'snow' || deckShape(d.parts['shape'] ?? '').snowOnly;
bool _wheels(ItemDesign d) => !_snow(d);
bool _twinSki(ItemDesign d) =>
    _snow(d) && deckShape(d.parts['shape'] ?? '').gap > 0;

bool _woodDeck(ItemDesign d) => const {
  'maple',
  'bamboo',
  'walnut',
  'stained',
  'painted',
}.contains(_material(d, 'deck'));
bool _tinted(ItemDesign d) =>
    _inksOf(d).deck ||
    !const {'maple', 'bamboo', 'walnut'}.contains(_material(d, 'deck'));
bool _hasGraphic(ItemDesign d) => (d.parts['graphic'] ?? 'none') != 'none';
({bool deck, bool a, bool b, bool c}) _inksOf(ItemDesign d) =>
    graphicInks(d.parts['graphic'] ?? 'none');
bool _ink1(ItemDesign d) => _inksOf(d).a;
bool _ink2(ItemDesign d) => _inksOf(d).b;
bool _ink3(ItemDesign d) => _inksOf(d).c;
bool _typeGraphic(ItemDesign d) => d.parts['graphic'] == 'type';
bool _has(ItemDesign d, String slot, String addOn) =>
    d.addOns[slot]?.contains(addOn) ?? false;
bool _hasRails(ItemDesign d) => _wheels(d) && _has(d, 'deck', 'rails');
bool _hasGuards(ItemDesign d) =>
    _wheels(d) && (_has(d, 'deck', 'skid') || _has(d, 'deck', 'noseGuard'));
bool _hasCopers(ItemDesign d) => _wheels(d) && _has(d, 'trucks', 'copers');
bool _hasStomp(ItemDesign d) => _snow(d) && _has(d, 'snow', 'stomp');
bool _hasFins(ItemDesign d) => _snow(d) && _has(d, 'snow', 'fins');
bool _laminate(ItemDesign d) => _material(d, 'deck') == 'laminate';
bool _dyed(ItemDesign d) =>
    _woodDeck(d) && (d.styles['edge'] ?? 'natural') != 'natural';
bool _hasGrip(ItemDesign d) =>
    _wheels(d) && (d.parts['grip'] ?? 'full') != 'none';
bool _twoGrips(ItemDesign d) =>
    _wheels(d) &&
    const {
      'split',
      'splitLong',
      'checker',
      'zigzag',
      'wave',
    }.contains(d.parts['grip']);
bool _tintedTruck(ItemDesign d) =>
    _wheels(d) &&
    const {'anodized', 'painted'}.contains(_material(d, 'trucks'));
bool _hasRisers(ItemDesign d) =>
    _wheels(d) && (d.parts['risers'] ?? 'none') != 'none';
bool _marked(ItemDesign d) => _wheels(d) && d.styles['bolts'] == 'marked';

/// Wheels of a colour, with a core round the bearing (steel ones are bare
/// metal).
bool _urethane(ItemDesign d) => _wheels(d) && _material(d, 'wheels') != 'steel';

/// Wheels with a core that shows (the vintage ones' bearing fills it).
bool _hasCore(ItemDesign d) => _urethane(d) && d.parts['wheels'] != 'vintage';

/// Wheels whose bearings are shielded (the old kinds' balls are open).
bool _hasShields(ItemDesign d) =>
    _wheels(d) && !const {'vintage', 'rollerSkate'}.contains(d.parts['wheels']);
String _material(ItemDesign d, String slot) =>
    d.materials[slot] ??
    skateboardType.slot(RideSlotKind.material, slot)!.start;

/// The skateboard.
final skateboardType = RideType(
  id: 'skateboard',
  label: 'Skateboard',
  areas: const [
    RideArea('deck', 'Deck', 'underside'),
    RideArea('graphic', 'Graphic', 'underside'),
    RideArea('grip', 'Grip', 'deck top'),
    RideArea('trucks', 'Trucks', 'trucks'),
    RideArea('wheels', 'Wheels', 'wheels'),
    RideArea('snow', 'Snow', 'bindings'),
  ],
  shots: const [
    'full',
    'deck top',
    'underside',
    'side',
    'trucks',
    'wheels',
    'bindings',
  ],
  rules: _snowRules,
  fix: _snowFix,
  surfaces: const [
    RideSurface('deckTop', 'Deck top', 'deck top'),
    RideSurface('deckBottom', 'Deck underside', 'underside'),
  ],
  stickers: [
    for (final s in rideStickers) (s.id, s.label),
    // (Character prints that make good stickers: the skull in specs.)
    ('skull_specs', 'Skull in specs'),
    ('skull_specs_toxic', 'Skull in specs, toxic'),
    ('skull_specs_arcade', 'Skull in specs, arcade'),
    ('skull_specs_8bit', 'Skull in specs, 8-bit'),
    ('skull_specs_8bit_toxic', 'Skull in specs, 8-bit toxic'),
    ('skull_specs_8bit_arcade', 'Skull in specs, 8-bit arcade'),
  ],
  slots: [
    RideSlot(RideSlotKind.part, 'graphic', 'Graphic', [
      const RideOption('none', 'None'),
      for (final g in deckGraphics)
        RideOption(
          g.id,
          g.label,
          note: g.note,
          colorways: [
            for (final (name, k) in g.ways)
              RideColorway(name, {
                'deck': k.deck,
                'art1': k.a,
                'art2': k.b,
                'art3': k.c,
              }),
          ],
        ),
      const RideOption(
        ownArt,
        'Paint your own',
        note: 'Your own painting, 40 by 128, on the deck\'s colour.',
      ),
    ], area: 'graphic'),
    const RideSlot(
      RideSlotKind.style,
      'graphicTop',
      'Graphic on top too',
      [
        RideOption('off', 'Underside only'),
        RideOption('on', 'Top too', note: 'Shows where there is no grip.'),
      ],
      area: 'graphic',
      when: _hasGraphic,
    ),
    RideSlot(
      RideSlotKind.style,
      'word',
      'Word',
      [for (final w in graphicWords) RideOption(w, w)],
      area: 'graphic',
      when: _typeGraphic,
    ),
    const RideSlot(RideSlotKind.style, 'wear', 'Wear', [
      RideOption('new', 'New'),
      RideOption('scuffed', 'Scuffed'),
      RideOption(
        'thrashed',
        'Thrashed',
        note: 'Scratched graphic, chipped ends, worn grip.',
      ),
    ], area: 'deck'),
    const RideSlot(RideSlotKind.addOn, 'deck', 'Deck extras', [
      RideOption('rails', 'Rails', era: '80s'),
      RideOption('skid', 'Tail skid plate', era: '80s'),
      RideOption('noseGuard', 'Nose guard', era: '80s'),
    ], area: 'deck'),
    const RideSlot(RideSlotKind.addOn, 'trucks', 'Truck extras', [
      RideOption('copers', 'Copers', era: '80s', note: 'Sleeves to grind on.'),
    ], area: 'trucks'),
    RideSlot(
      RideSlotKind.part,
      'shape',
      'Deck shape',
      [
        for (final s in allDeckShapes)
          RideOption(s.id, s.label, era: s.era, note: s.note),
      ],
      area: 'deck',
      // (On wheels, shuffle keeps to shapes that take trucks.)
      fits: (d, o) => d.parts['rideOn'] == 'snow' || !deckShape(o).snowOnly,
    ),
    const RideSlot(
      RideSlotKind.part,
      'rideOn',
      'Ridden on',
      [
        RideOption('wheels', 'Trucks and wheels'),
        RideOption(
          'snow',
          'Snow',
          note:
              'A snowboard: longer and thinner, bent, with bindings. The '
              'trucks and wheels are kept for when it goes back on them.',
        ),
      ],
      area: 'deck',
      optional: true,
      shuffles: false,
    ),
    RideSlot(
      RideSlotKind.part,
      'length',
      'Board length',
      [
        // (Medium first: what a deck put on snow starts as.)
        for (final l in [
          for (final id in ['mid', 'short', 'long', 'kid']) snowLength(id),
        ])
          RideOption(
            l.id,
            l.label,
            note: '${l.length.toStringAsFixed(2)} m. ${l.note}',
          ),
      ],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    const RideSlot(
      RideSlotKind.style,
      'boardWidth',
      'Board width',
      [
        RideOption('regular', 'Regular'),
        RideOption('narrow', 'Narrow'),
        RideOption('wide', 'Wide', note: 'For big feet and deep snow.'),
      ],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    const RideSlot(
      RideSlotKind.part,
      'profile',
      'Bend',
      [
        RideOption(
          'camber',
          'Camber',
          note: 'Arched up between the feet: pop and grip.',
        ),
        RideOption(
          'rocker',
          'Rocker',
          era: '90s+',
          note: 'A banana: the middle on the snow, the tips up early.',
        ),
        RideOption('flat', 'Flat', note: 'Flat on the snow, tips up.'),
        RideOption(
          'hybrid',
          'Camber/rocker',
          era: '90s+',
          note: 'Rocker between the feet, camber under them.',
        ),
        RideOption(
          'flatRocker',
          'Flat/rocker',
          era: '90s+',
          note: 'Flat between the feet, rockered past them.',
        ),
      ],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    const RideSlot(
      RideSlotKind.style,
      'setback',
      'Stance',
      [
        RideOption('centred', 'Centred', note: 'Twin: rides either way.'),
        RideOption('back', 'Set back', note: 'A little towards the tail.'),
        RideOption('farBack', 'Set far back', note: 'Powder: the nose floats.'),
      ],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    const RideSlot(
      RideSlotKind.part,
      'bindings',
      'Bindings',
      [
        RideOption(
          'strap',
          'Two-strap',
          era: '90s+',
          note: 'A baseplate, a highback, ankle and toe straps.',
        ),
        RideOption(
          'shell',
          'Shell',
          era: '80s',
          note: 'A hard wraparound shell with one wide strap.',
        ),
        RideOption(
          'plate',
          'Plate and rubber straps',
          era: '70s',
          note: 'The first boards\' kind: a flat plate, rubber straps.',
        ),
      ],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    const RideSlot(
      RideSlotKind.addOn,
      'snow',
      'Snow extras',
      [
        RideOption(
          'fins',
          'Fins',
          era: '70s',
          note: 'Two fins under the tail, the first boards\' way to steer.',
        ),
        RideOption(
          'stomp',
          'Stomp mat',
          era: '70s',
          note: 'A ribbed rubber mat between the feet.',
        ),
      ],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    const RideSlot(RideSlotKind.material, 'deck', 'Deck material', [
      RideOption('maple', 'Maple', note: 'Bare wood, its plies on the edge.'),
      RideOption('bamboo', 'Bamboo'),
      RideOption('walnut', 'Walnut'),
      RideOption('stained', 'Stained wood', note: 'The grain shows through.'),
      RideOption('painted', 'Painted'),
      RideOption(
        'laminate',
        'Striped laminate',
        era: '70s',
        note: 'Strips of two woods side by side.',
      ),
      RideOption('plastic', 'Solid plastic', era: '70s'),
      RideOption('clear', 'Clear plastic', era: '70s'),
    ], area: 'deck'),
    const RideSlot(
      RideSlotKind.style,
      'edge',
      'Plies',
      [
        RideOption('natural', 'Natural'),
        RideOption('dyed', 'Dyed stripes'),
        RideOption('solid', 'All dyed'),
      ],
      area: 'deck',
      when: _woodDeck,
    ),
    const RideSlot(RideSlotKind.part, 'grip', 'Grip tape', [
      RideOption('full', 'Full sheet'),
      RideOption('none', 'None'),
      RideOption('split', 'Two-tone, split across'),
      RideOption('splitLong', 'Two-tone, split down the middle'),
      RideOption('checker', 'Two-tone checks'),
      RideOption('zigzag', 'Zigzag cut'),
      RideOption('stripe', 'Cut line down the middle'),
      RideOption('bars', 'Cut bars'),
      RideOption('strips', 'Three strips', era: '70s'),
      RideOption('pads', 'Two pads', era: '70s'),
      RideOption('wave', 'Two-tone, wavy cut down the middle'),
      RideOption('stars', 'Doodled stars', note: 'Star outlines cut out.'),
      RideOption(
        'rainbow',
        'Rainbow stripe',
        note: 'Six colours down the middle.',
      ),
    ], area: 'grip'),
    const RideSlot(RideSlotKind.style, 'bolts', 'Bolts', [
      RideOption('plain', 'All the same'),
      RideOption('marked', 'One marks the nose'),
    ], area: 'grip'),
    const RideSlot(RideSlotKind.part, 'trucks', 'Trucks', [
      RideOption('modern', 'Standard kingpin'),
      RideOption(
        'vintage',
        'Roller-skate',
        era: '70s',
        note: 'Chunky plate, fat cushions.',
      ),
      RideOption(
        'longboard',
        'Reverse kingpin',
        era: '90s+',
        note: 'Cushions facing out, for carving.',
      ),
    ], area: 'trucks'),
    const RideSlot(RideSlotKind.style, 'trucks', 'Truck width', [
      RideOption('regular', 'As wide as the deck'),
      RideOption('narrow', 'Narrow'),
      RideOption('wide', 'Wide'),
    ], area: 'trucks'),
    const RideSlot(RideSlotKind.material, 'trucks', 'Truck finish', [
      RideOption('raw', 'Raw cast'),
      RideOption('polished', 'Polished'),
      RideOption('gold', 'Gold'),
      RideOption('roseGold', 'Rose gold'),
      RideOption('black', 'Black'),
      RideOption('anodized', 'Anodised'),
      RideOption('painted', 'Painted'),
    ], area: 'trucks'),
    const RideSlot(RideSlotKind.part, 'risers', 'Riser pads', [
      RideOption('none', 'None'),
      RideOption('thin', 'Thin'),
      RideOption('thick', 'Thick'),
    ], area: 'trucks'),
    const RideSlot(RideSlotKind.part, 'wheels', 'Wheels', [
      RideOption('street', 'Street', era: '90s+', note: 'Small and narrow.'),
      RideOption('cruiser', 'Cruiser', note: 'Wider and taller.'),
      RideOption('vintage', 'Wide urethane', era: '70s'),
      RideOption(
        'rollerSkate',
        'Roller-skate',
        era: '60s',
        note: 'Small, narrow, loud.',
      ),
      RideOption('conical', 'Conical', era: '80s', note: 'A dished side.'),
      RideOption('longboard', 'Longboard', era: '90s+', note: 'Big core.'),
    ], area: 'wheels'),
    const RideSlot(RideSlotKind.style, 'wheels', 'Wheel size', [
      RideOption('medium', 'Medium'),
      RideOption('small', 'Small'),
      RideOption('large', 'Large'),
    ], area: 'wheels'),
    const RideSlot(RideSlotKind.material, 'wheels', 'Wheel compound', [
      RideOption('hard', 'Hard', note: 'Glossy, one sharp glint.'),
      RideOption('soft', 'Soft', note: 'Satin and gummy.'),
      RideOption('translucent', 'Translucent urethane'),
      RideOption('clay', 'Clay', era: '60s', note: 'Chalky and speckled.'),
      RideOption('steel', 'Steel', era: '60s'),
    ], area: 'wheels'),
  ],
  channels: const [
    RideChannel('deck', 'Deck', 0xFF2447D6, _bold, area: 'deck', when: _tinted),
    RideChannel(
      'deck2',
      'Second strip',
      0xFFFFD21F,
      _bold,
      area: 'deck',
      when: _laminate,
    ),
    RideChannel(
      'art1',
      'Graphic colour 1',
      0xFFFF3B6B,
      _bold,
      area: 'graphic',
      when: _ink1,
    ),
    RideChannel(
      'art2',
      'Graphic colour 2',
      0xFFFFD21F,
      _bold,
      area: 'graphic',
      when: _ink2,
    ),
    RideChannel(
      'art3',
      'Graphic colour 3',
      0xFF19B5C8,
      _bold,
      area: 'graphic',
      when: _ink3,
    ),
    RideChannel(
      'rail',
      'Rails',
      0xFFFF3B6B,
      _bold,
      area: 'deck',
      when: _hasRails,
    ),
    RideChannel(
      'guard',
      'Skid plate and nose guard',
      0xFFFFD21F,
      _bold,
      area: 'deck',
      when: _hasGuards,
    ),
    RideChannel(
      'coper',
      'Copers',
      0xFFB6F032,
      _bold,
      area: 'trucks',
      when: _hasCopers,
    ),
    RideChannel(
      'ply',
      'Dyed plies',
      0xFFFF3B6B,
      _bold,
      area: 'deck',
      when: _dyed,
    ),
    RideChannel(
      'griptape',
      'Grip tape',
      0xFF1B1B1F,
      [0xFF1B1B1F, ..._bold],
      area: 'grip',
      when: _hasGrip,
    ),
    RideChannel(
      'griptape2',
      'Second grip tape',
      0xFFFF7ACB,
      _bold,
      area: 'grip',
      when: _twoGrips,
    ),
    RideChannel(
      'bolt',
      'Bolts',
      0xFFC0C4CC,
      [0xFFC0C4CC, 0xFF2E2E34, 0xFFD8A83A, ..._bold],
      area: 'grip',
      when: _wheels,
    ),
    RideChannel(
      'boltMark',
      'Nose bolt',
      0xFFFF3B6B,
      _bold,
      area: 'grip',
      when: _marked,
    ),
    RideChannel(
      'truck',
      'Trucks',
      0xFF7A3FE0,
      _bold,
      area: 'trucks',
      when: _tintedTruck,
    ),
    RideChannel(
      'bushing',
      'Bushings',
      0xFFFF7A1A,
      _bold,
      area: 'trucks',
      when: _wheels,
    ),
    RideChannel(
      'riser',
      'Riser pads',
      0xFF17171B,
      _bold,
      area: 'trucks',
      when: _hasRisers,
    ),
    RideChannel(
      'wheel',
      'Wheels',
      0xFFFF9A1F,
      _wheelColors,
      area: 'wheels',
      when: _urethane,
    ),
    RideChannel(
      'core',
      'Wheel cores',
      0xFFF4EFE2,
      _bold,
      area: 'wheels',
      when: _hasCore,
    ),
    RideChannel(
      'bearing',
      'Bearing shields',
      0xFF2E2E34,
      [0xFF2E2E34, 0xFFC0C4CC, ..._bold],
      area: 'wheels',
      when: _hasShields,
    ),
    RideChannel(
      'binding',
      'Bindings',
      0xFF17171B,
      [0xFF17171B, 0xFFC0C4CC, ..._bold],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    RideChannel(
      'strap',
      'Straps',
      0xFFFF3B6B,
      [0xFF17171B, ..._bold],
      area: 'snow',
      when: _snow,
      optional: true,
    ),
    RideChannel(
      'stomp',
      'Stomp mat',
      0xFF17171B,
      [0xFF17171B, ..._bold],
      area: 'snow',
      when: _hasStomp,
      optional: true,
    ),
    RideChannel(
      'fin',
      'Fins',
      0xFFC0C4CC,
      [0xFFC0C4CC, 0xFF17171B, ..._bold],
      area: 'snow',
      when: _hasFins,
      optional: true,
    ),
    RideChannel(
      'plate',
      'Cross plates',
      0xFF8A5A32,
      [0xFF8A5A32, 0xFFC0C4CC, 0xFFD8A83A, ..._bold],
      area: 'snow',
      when: _twinSki,
      optional: true,
    ),
  ],
  start: skateboardPresets.first,
  presets: skateboardPresets,
);

/// A shape that only goes on snow must be ridden on snow.
List<String> _snowRules(ItemDesign d) {
  final s = deckShape(d.parts['shape'] ?? '');
  return s.snowOnly && d.parts['rideOn'] != 'snow'
      ? ['The ${s.label.toLowerCase()} only rides on snow']
      : const [];
}

ItemDesign _snowFix(ItemDesign d) => _snowRules(d).isEmpty
    ? d
    : d.copyWith(parts: {...d.parts, 'rideOn': 'snow'});

ItemDesign _board(
  String name, {
  required String shape,
  required String deck,
  String edge = 'natural',
  String grip = 'full',
  String bolts = 'plain',
  String trucks = 'modern',
  String width = 'regular',
  String finish = 'raw',
  String risers = 'none',
  required String wheels,
  String size = 'medium',
  String compound = 'hard',
  String graphic = 'none',
  String graphicTop = 'off',
  String word = 'ZORBO',
  String wear = 'new',
  List<String> deckExtras = const [],
  bool copers = false,
  List<ItemDecal> decals = const [],
  Map<String, int> colors = const {},
}) => ItemDesign(
  type: 'skateboard',
  name: name,
  decals: decals,
  addOns: {
    if (deckExtras.isNotEmpty) 'deck': deckExtras,
    if (copers) 'trucks': ['copers'],
  },
  parts: {
    'graphic': graphic,
    'shape': shape,
    'grip': grip,
    'trucks': trucks,
    'risers': risers,
    'wheels': wheels,
  },
  styles: {
    'graphicTop': graphicTop,
    'word': word,
    'wear': wear,
    'edge': edge,
    'bolts': bolts,
    'trucks': width,
    'wheels': size,
  },
  materials: {'deck': deck, 'trucks': finish, 'wheels': compound},
  colors: colors,
);

/// A ready-made snowboard (or a snowboard shape on trucks: [snow]
/// false): a board as [_board] makes it, with the snowboard's choices.
ItemDesign _snowboard(
  String name, {
  required String shape,
  bool snow = true,
  String length = 'mid',
  String width = 'regular',
  String profile = 'camber',
  String setback = 'centred',
  String bindings = 'strap',
  List<String> extras = const [],
  String deck = 'painted',
  String edge = 'natural',
  String graphic = 'none',
  String graphicTop = 'on',
  String wear = 'new',
  String wheels = 'street',
  Map<String, int> colors = const {},
}) {
  final b = _board(
    name,
    shape: shape,
    deck: deck,
    edge: edge,
    graphic: graphic,
    graphicTop: graphicTop,
    wear: wear,
    wheels: wheels,
    colors: colors,
  );
  return b.copyWith(
    parts: {
      ...b.parts,
      'rideOn': snow ? 'snow' : 'wheels',
      if (snow) ...{'length': length, 'profile': profile, 'bindings': bindings},
    },
    styles: {
      ...b.styles,
      if (snow) ...{'boardWidth': width, 'setback': setback},
    },
    addOns: {...b.addOns, if (snow && extras.isNotEmpty) 'snow': extras},
  );
}

/// Ready-made boards, one for most shapes, each in its own bold
/// colourway; then snowboards, one for every snowboard style, and the
/// mixes.
final skateboardPresets = <ItemDesign>[
  _board(
    'Bubblegum Pop',
    shape: 'popsicle',
    deck: 'painted',
    edge: 'dyed',
    grip: 'checker',
    bolts: 'marked',
    finish: 'polished',
    wheels: 'street',
    graphic: 'kawaii',
    decals: [
      ItemDecal(
        part: 'deckBottom',
        art: 'star',
        u: 0.3,
        v: 0.9,
        size: 0.34,
        turn: 0.4,
      ),
      ItemDecal(
        part: 'deckTop',
        art: 'word:GLOMP',
        u: 0.5,
        v: 0.5,
        size: 1.5,
        turn: -1.5708,
      ),
    ],
    colors: {
      'art1': 0xFFF4EFE2,
      'art2': 0xFFFF3B6B,
      'art3': 0xFFFFD21F,
      'deck': 0xFFFF7ACB,
      'ply': 0xFF19B5C8,
      'griptape': 0xFF17171B,
      'griptape2': 0xFF7A3FE0,
      'boltMark': 0xFFFFD21F,
      'bushing': 0xFFFFD21F,
      'wheel': 0xFFF5F0DE,
      'core': 0xFF19B5C8,
      'bearing': 0xFFFF3B6B,
    },
  ),
  _board(
    'Sidewalk Plank',
    shape: 'plank',
    deck: 'stained',
    grip: 'strips',
    trucks: 'vintage',
    width: 'narrow',
    wheels: 'rollerSkate',
    compound: 'clay',
    wear: 'scuffed',
    colors: {
      'deck': 0xFF19B5C8,
      'griptape': 0xFFFF3B6B,
      'bushing': 0xFFFFD21F,
      'wheel': 0xFFE8663A,
      'core': 0xFFF4EFE2,
      'bearing': 0xFFC0C4CC,
    },
  ),
  _board(
    'Honey Stripe',
    shape: 'kicktail',
    deck: 'laminate',
    grip: 'none',
    trucks: 'vintage',
    finish: 'polished',
    wheels: 'vintage',
    compound: 'translucent',
    colors: {
      'deck': 0xFF7A3FE0,
      'deck2': 0xFFFFD21F,
      'bushing': 0xFFE2261C,
      'wheel': 0xFFFF9A1F,
      'core': 0xFFF4EFE2,
      'bearing': 0xFFC0C4CC,
    },
  ),
  _board(
    'Coral Fish',
    shape: 'fishtail',
    deck: 'plastic',
    grip: 'none',
    trucks: 'vintage',
    width: 'narrow',
    finish: 'painted',
    wheels: 'vintage',
    compound: 'translucent',
    colors: {
      'deck': 0xFFFF5A4F,
      'truck': 0xFFF4EFE2,
      'bushing': 0xFF19B5C8,
      'wheel': 0xFF9BE22D,
      'core': 0xFFF4EFE2,
      'bearing': 0xFFC0C4CC,
    },
  ),
  _board(
    'Glass Swallow',
    shape: 'swallowtail',
    deck: 'clear',
    grip: 'strips',
    finish: 'gold',
    risers: 'thin',
    wheels: 'vintage',
    size: 'small',
    compound: 'translucent',
    colors: {
      'deck': 0xFF39D5E8,
      'griptape': 0xFF17171B,
      'bolt': 0xFFD8A83A,
      'bushing': 0xFFFF4FD0,
      'riser': 0xFFFF4FD0,
      'wheel': 0xFFFF4FD0,
      'core': 0xFFF4EFE2,
      'bearing': 0xFFD8A83A,
    },
  ),
  _board(
    'Cobalt Pig',
    shape: 'pig',
    deck: 'painted',
    edge: 'dyed',
    grip: 'split',
    finish: 'anodized',
    risers: 'thick',
    wheels: 'conical',
    graphic: 'skull',
    deckExtras: ['rails', 'skid', 'noseGuard'],
    copers: true,
    colors: {
      'art1': 0xFFFFD21F,
      'art2': 0xFFFF7ACB,
      'art3': 0xFF19B5C8,
      'rail': 0xFFFF7ACB,
      'guard': 0xFFE8F216,
      'coper': 0xFFFF7A1A,
      'deck': 0xFF2447D6,
      'ply': 0xFFFFD21F,
      'griptape': 0xFFFF7A1A,
      'griptape2': 0xFFFF7ACB,
      'truck': 0xFF7A3FE0,
      'bushing': 0xFFFFD21F,
      'riser': 0xFFE2261C,
      'wheel': 0xFFE8F216,
      'core': 0xFFFF4FD0,
      'bearing': 0xFF2E2E34,
    },
  ),
  _board(
    'Night Hammer',
    shape: 'hammerhead',
    deck: 'walnut',
    edge: 'dyed',
    grip: 'zigzag',
    finish: 'black',
    risers: 'thin',
    wheels: 'conical',
    size: 'large',
    graphic: 'flames',
    wear: 'thrashed',
    deckExtras: ['rails'],
    colors: {
      'art1': 0xFFE2261C,
      'art2': 0xFFFF7A1A,
      'art3': 0xFFFFD21F,
      'rail': 0xFF5FF2C0,
      'ply': 0xFFE2261C,
      'griptape': 0xFF17171B,
      'griptape2': 0xFF1FCB8B,
      'bolt': 0xFF2E2E34,
      'bushing': 0xFFFF7A1A,
      'riser': 0xFF5FF2C0,
      'wheel': 0xFF5FF2C0,
      'core': 0xFF17171B,
      'bearing': 0xFFFF7A1A,
    },
  ),
  _board(
    'Tide Runner',
    shape: 'longboard',
    deck: 'bamboo',
    grip: 'stripe',
    trucks: 'longboard',
    width: 'wide',
    finish: 'anodized',
    wheels: 'longboard',
    compound: 'translucent',
    graphic: 'sakura',
    colors: {
      'art1': 0xFFFF7ACB,
      'art2': 0xFFE2261C,
      'art3': 0xFF0E5A6A,
      'griptape': 0xFF0E8F9A,
      'truck': 0xFFE2261C,
      'bushing': 0xFFFFD21F,
      'wheel': 0xFFFF7A1A,
      'core': 0xFF2447D6,
      'bearing': 0xFFC0C4CC,
    },
  ),
  _board(
    'Sunny Mini',
    shape: 'cruiser',
    deck: 'plastic',
    grip: 'none',
    bolts: 'marked',
    finish: 'painted',
    wheels: 'cruiser',
    compound: 'soft',
    colors: {
      'deck': 0xFFFFD21F,
      'truck': 0xFF19B5C8,
      'bolt': 0xFF19B5C8,
      'boltMark': 0xFFFF3B6B,
      'bushing': 0xFFFF3B6B,
      'wheel': 0xFF8A4FFF,
      'core': 0xFFF4EFE2,
      'bearing': 0xFF19B5C8,
    },
  ),
  _board(
    'Jade Pin',
    shape: 'pintail',
    deck: 'stained',
    edge: 'solid',
    grip: 'splitLong',
    trucks: 'longboard',
    finish: 'roseGold',
    wheels: 'cruiser',
    size: 'large',
    compound: 'soft',
    graphic: 'floral',
    colors: {
      'art1': 0xFFFF3B6B,
      'art2': 0xFFFFD21F,
      'art3': 0xFF2447D6,
      'deck': 0xFF1FCB8B,
      'ply': 0xFFFF7A1A,
      'griptape': 0xFF2447D6,
      'griptape2': 0xFFF4EFE2,
      'bushing': 0xFF7A3FE0,
      'wheel': 0xFFFF5A4F,
      'core': 0xFFFFD21F,
      'bearing': 0xFF2E2E34,
    },
  ),
  _board(
    'Zorbo Loud',
    shape: 'popsicle',
    deck: 'painted',
    graphic: 'type',
    graphicTop: 'on',
    grip: 'bars',
    finish: 'gold',
    wheels: 'street',
    wear: 'scuffed',
    colors: {
      'deck': 0xFFFFD21F,
      'art1': 0xFFFF3B6B,
      'art2': 0xFF17171B,
      'art3': 0xFF2447D6,
      'griptape': 0xFF2447D6,
      'bushing': 0xFFFF3B6B,
      'wheel': 0xFFFF3B6B,
      'core': 0xFFFFD21F,
      'bearing': 0xFF2447D6,
    },
  ),
  _board(
    'Hypno Wing',
    shape: 'wingtail',
    deck: 'painted',
    edge: 'solid',
    graphic: 'spiral',
    grip: 'stripe',
    finish: 'painted',
    risers: 'thin',
    wheels: 'conical',
    deckExtras: ['rails', 'noseGuard', 'skid'],
    copers: true,
    colors: {
      'deck': 0xFF19B5C8,
      'art1': 0xFFFF5A4F,
      'art2': 0xFFB6F032,
      'art3': 0xFF2447D6,
      'ply': 0xFFFF5A4F,
      'griptape': 0xFF2447D6,
      'truck': 0xFFF4EFE2,
      'bushing': 0xFFB6F032,
      'riser': 0xFFFF5A4F,
      'rail': 0xFFB6F032,
      'guard': 0xFFFF5A4F,
      'coper': 0xFF2447D6,
      'wheel': 0xFFFF5A4F,
      'core': 0xFFB6F032,
      'bearing': 0xFF2447D6,
    },
  ),
  _board(
    'Nebula Coffin',
    shape: 'coffin',
    deck: 'painted',
    edge: 'dyed',
    graphic: 'galaxy',
    grip: 'splitLong',
    finish: 'anodized',
    wheels: 'cruiser',
    compound: 'translucent',
    colors: {
      'deck': 0xFFFF7A1A,
      'art1': 0xFFFF3BB0,
      'art2': 0xFF19B5C8,
      'art3': 0xFF1A1440,
      'ply': 0xFFFF3BB0,
      'griptape': 0xFF1A1440,
      'griptape2': 0xFF19B5C8,
      'truck': 0xFF19B5C8,
      'bushing': 0xFFFF7A1A,
      'wheel': 0xFFFF3BB0,
      'core': 0xFFF4EFE2,
      'bearing': 0xFF19B5C8,
    },
  ),
  // Snowboards: every style, oldest first.
  _snowboard(
    'Oak Twins',
    shape: 'twinSki',
    deck: 'maple',
    bindings: 'plate',
    graphic: 'skiStripes',
    wear: 'scuffed',
    extras: ['stomp'],
    colors: {
      'deck': 0xFFD9A066,
      'art1': 0xFF17171B,
      'art2': 0xFFB8442A,
      'art3': 0xFFF4E3B8,
      'binding': 0xFFC0C4CC,
      'strap': 0xFF17171B,
      'stomp': 0xFF17171B,
      'plate': 0xFF8A5A32,
    },
  ),
  _snowboard(
    'Candy Twins',
    shape: 'twinSki',
    bindings: 'plate',
    graphic: 'skiStripes',
    colors: {
      'deck': 0xFFFF7ACB,
      'art1': 0xFFF4EFE2,
      'art2': 0xFFE2261C,
      'art3': 0xFFFFD21F,
      'binding': 0xFFF4EFE2,
      'strap': 0xFFE2261C,
      'plate': 0xFFFFD21F,
    },
  ),
  _snowboard(
    'Glacier Twins',
    shape: 'twinSki',
    length: 'long',
    bindings: 'strap',
    graphic: 'skiStripes',
    colors: {
      'deck': 0xFF9EE6D8,
      'art1': 0xFF2447D6,
      'art2': 0xFF7A3FE0,
      'art3': 0xFFF4EFE2,
      'binding': 0xFF2447D6,
      'strap': 0xFFFF7ACB,
      'plate': 0xFFC0C4CC,
    },
  ),
  _snowboard(
    'Fin Rider',
    shape: 'finBoard',
    deck: 'stained',
    profile: 'flat',
    setback: 'back',
    bindings: 'plate',
    extras: ['fins', 'stomp'],
    graphic: 'racing',
    graphicTop: 'off',
    wear: 'scuffed',
    colors: {
      'deck': 0xFFFF7A1A,
      'art1': 0xFF19B5C8,
      'art2': 0xFFFF3B6B,
      'art3': 0xFFFFD21F,
      'binding': 0xFFC0C4CC,
      'strap': 0xFFE2261C,
      'stomp': 0xFF17171B,
      'fin': 0xFFFFD21F,
    },
  ),
  _snowboard(
    'Powder Swallow',
    shape: 'swallowPowder',
    length: 'long',
    width: 'wide',
    profile: 'rocker',
    setback: 'farBack',
    graphic: 'peaks',
    colors: {
      'deck': 0xFFF4EFE2,
      'art1': 0xFF2447D6,
      'art2': 0xFFFF3B6B,
      'art3': 0xFFFFD21F,
      'binding': 0xFF2447D6,
      'strap': 0xFFFFD21F,
    },
  ),
  _snowboard(
    'Pin Drop',
    shape: 'pinPowder',
    profile: 'hybrid',
    setback: 'farBack',
    bindings: 'shell',
    graphic: 'fade',
    colors: {
      'deck': 0xFF17171B,
      'art1': 0xFF19B5C8,
      'art2': 0xFFFF7ACB,
      'art3': 0xFF7A3FE0,
      'binding': 0xFFF4EFE2,
      'strap': 0xFF7A3FE0,
    },
  ),
  _snowboard(
    'Zebra Pipe',
    shape: 'freestyle80',
    bindings: 'shell',
    graphic: 'zebraWave',
    edge: 'dyed',
    colors: {
      'deck': 0xFFF4EFE2,
      'art1': 0xFF17171B,
      'art2': 0xFFFF3B6B,
      'art3': 0xFF17171B,
      'ply': 0xFFFF3B6B,
      'binding': 0xFFFF3B6B,
      'strap': 0xFFFFD21F,
    },
  ),
  _snowboard(
    'Volt Grid',
    shape: 'directional',
    length: 'short',
    bindings: 'shell',
    graphic: 'boltGrid',
    colors: {
      'deck': 0xFF17171B,
      'art1': 0xFF7A3FE0,
      'art2': 0xFFB6F032,
      'art3': 0xFFFF7ACB,
      'binding': 0xFFB6F032,
      'strap': 0xFF17171B,
    },
  ),
  _snowboard(
    'Park Rat',
    shape: 'twinTip',
    length: 'short',
    profile: 'rocker',
    graphic: 'arrows',
    colors: {
      'deck': 0xFFF4EFE2,
      'art1': 0xFF2447D6,
      'art2': 0xFFFF7A1A,
      'art3': 0xFFFF7ACB,
      'binding': 0xFFFF7A1A,
      'strap': 0xFF2447D6,
    },
  ),
  _snowboard(
    'Timberline',
    shape: 'freeride',
    length: 'long',
    setback: 'back',
    deck: 'walnut',
    graphic: 'veneer',
    colors: {
      'art1': 0xFFD9A066,
      'art2': 0xFF9A6234,
      'art3': 0xFF1F2A3A,
      'binding': 0xFF1F2A3A,
      'strap': 0xFFFF7A1A,
    },
  ),
  _snowboard(
    'Snow Pup',
    shape: 'twinTip',
    length: 'kid',
    profile: 'flatRocker',
    graphic: 'kawaii',
    colors: {
      'deck': 0xFF19B5C8,
      'art1': 0xFFF4EFE2,
      'art2': 0xFFFF7ACB,
      'art3': 0xFFFFD21F,
      'binding': 0xFFFF7ACB,
      'strap': 0xFFF4EFE2,
    },
  ),
  // The mixes: a street deck on snow, a powder shape on trucks.
  _snowboard(
    'Pop on Snow',
    shape: 'popsicle',
    graphic: 'flames',
    edge: 'dyed',
    colors: {
      'deck': 0xFF17171B,
      'art1': 0xFFE2261C,
      'art2': 0xFFFF7A1A,
      'art3': 0xFFFFD21F,
      'ply': 0xFFFF7A1A,
      'binding': 0xFFE2261C,
      'strap': 0xFFFFD21F,
    },
  ),
  _snowboard(
    'Street Swallow',
    shape: 'swallowPowder',
    snow: false,
    graphic: 'splatter',
    wheels: 'cruiser',
    colors: {
      'deck': 0xFF3A1458,
      'art1': 0xFF7A3FE0,
      'art2': 0xFF19B5C8,
      'art3': 0xFFF4EFE2,
      'wheel': 0xFF19B5C8,
      'core': 0xFFF4EFE2,
      'bushing': 0xFF7A3FE0,
    },
  ),
];
