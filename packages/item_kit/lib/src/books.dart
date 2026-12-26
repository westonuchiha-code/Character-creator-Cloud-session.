/// Books (closed ones): the eight types with their real sizes, the slots
/// they choose from, colours, sliders and the ready-made books. The
/// geometry is `book_build.dart`'s, the page's paint `book_paint.dart`'s.
library;

import 'dart:math' as math;

import 'design.dart';
import 'registry.dart';

export 'book_font.dart' show BookFont, bookFonts, bookFontOf;
export 'cover_layouts.dart';
export 'cover_pictures.dart';

/// What makes a type of book: its size in metres (height, width of the
/// cover, thickness with both covers) and how it is bound. A [board]
/// thicker than 0 is a hard cover standing [square] proud of the pages;
/// 0 is a soft wrap (one solid: cover, spine and page edges).
class BookSpec {
  const BookSpec(
    this.id,
    this.label,
    this.note, {
    required this.h,
    required this.w,
    required this.t,
    this.board = 0,
    this.square = 0,
    this.rtl = false,
    required this.material,
    required this.spine,
    required this.edges,
    required this.materials,
    required this.spines,
    required this.edgeStyles,
    this.corners = false,
    this.closures = const ['none'],
    this.ribbon = false,
    this.layouts = _hard,
    this.obi = false,
    this.libraryLabel = true,
  });
  final String id, label, note;
  final double h, w, t, board, square;

  /// Read right to left (manga): the spine is on the right of the cover.
  final bool rtl;

  /// What a design of this type starts with, and what it may take.
  final String material, spine, edges;
  final List<String> materials, spines, edgeStyles;

  /// Metal corner caps (boards only), the closures it may take, a ribbon
  /// bookmark (hardcovers), the cover layouts.
  final bool corners, ribbon;
  final List<String> closures, layouts;

  /// Whether it may wear an obi band (the paper strip round a Japanese
  /// book's lower cover), and a library spine label (and tape).
  final bool obi, libraryLabel;

  bool get wrapped => board <= 0;

  /// The thickness of one cover (a soft wrap: a thin card), and how far
  /// the page block stands in from the cover's edge (the square).
  double get cover => wrapped ? 0.0007 : board;
  double get inset => wrapped ? 0.0012 : square;
}

const _closures = ['none', 'strap', 'clasp', 'lock', 'padlock'];

/// The Cover Studio's layouts (coverLayouts' ids), after the first
/// covers' own ('band', 'plain' and the comics' 'panels').
const _studio = [
  'title_top_frame', 'title_center_plain', 'label_pasted', //
  'full_illustration', 'emblem_center', 'border_panel', 'spine_bands',
  'masthead_top', 'title_bottom_band', 'split_colour', 'all_over_pattern',
];
const _hard = ['band', 'plain', ..._studio];
const _soft = ['band', 'plain', 'panels', ..._studio];

const _ungilded = ['white', 'cream', 'aged'];
const _all = ['white', 'cream', 'aged', 'gilded'];

const bookSpecs = <BookSpec>[
  BookSpec(
    'novel',
    'Hardcover novel',
    'Boards, a cloth or paper cover',
    h: 0.235,
    w: 0.158,
    t: 0.036,
    board: 0.0028,
    square: 0.0035,
    material: 'cloth',
    spine: 'rounded',
    edges: 'cream',
    materials: ['cloth', 'leather', 'paper', 'glossy', 'board'],
    spines: ['flat', 'rounded', 'bands'],
    edgeStyles: _all,
    corners: true,
    closures: _closures,
    ribbon: true,
    obi: true,
  ),
  BookSpec(
    'paperback',
    'Paperback',
    'Soft wrap, pocket size',
    h: 0.178,
    w: 0.110,
    t: 0.026,
    material: 'glossy',
    spine: 'flat',
    edges: 'cream',
    materials: ['paper', 'glossy'],
    spines: ['flat', 'rounded'],
    edgeStyles: _ungilded,
    obi: true,
  ),
  BookSpec(
    'tome',
    'Big tome / grimoire',
    'Heavy boards, a thick page block',
    h: 0.340,
    w: 0.240,
    t: 0.085,
    board: 0.008,
    square: 0.007,
    material: 'leather',
    spine: 'bands',
    edges: 'aged',
    materials: ['cloth', 'leather'],
    spines: ['flat', 'rounded', 'bands'],
    edgeStyles: _all,
    corners: true,
    closures: _closures,
    ribbon: true,
  ),
  BookSpec(
    'comic',
    'Comic book',
    'Thin and floppy, stapled',
    h: 0.266,
    w: 0.172,
    t: 0.0048,
    material: 'glossy',
    spine: 'stapled',
    edges: 'white',
    materials: ['paper', 'glossy'],
    spines: ['stapled', 'flat'],
    edgeStyles: _ungilded,
    layouts: _soft,
    libraryLabel: false,
  ),
  BookSpec(
    'manga',
    'Manga volume',
    'Small and thick, read right to left',
    h: 0.182,
    w: 0.118,
    t: 0.022,
    rtl: true,
    material: 'glossy',
    spine: 'flat',
    edges: 'cream',
    materials: ['paper', 'glossy'],
    spines: ['flat', 'rounded'],
    edgeStyles: _ungilded,
    layouts: _soft,
    obi: true,
  ),
  BookSpec(
    'magazine',
    'Magazine',
    'Big and glossy, stapled',
    h: 0.280,
    w: 0.215,
    t: 0.0065,
    material: 'glossy',
    spine: 'stapled',
    edges: 'white',
    materials: ['paper', 'glossy'],
    spines: ['stapled', 'flat'],
    edgeStyles: _ungilded,
    layouts: _soft,
    libraryLabel: false,
  ),
  BookSpec(
    'notebook',
    'Notebook / diary',
    'Stitched or spiral bound',
    h: 0.210,
    w: 0.148,
    t: 0.0125,
    board: 0.0018,
    square: 0.0015,
    material: 'leather',
    spine: 'stitched',
    edges: 'cream',
    materials: ['cloth', 'leather', 'paper', 'glossy', 'board'],
    spines: ['flat', 'spiral', 'rings', 'stitched'],
    edgeStyles: _all,
    corners: true,
    closures: _closures,
    ribbon: true,
  ),
  BookSpec(
    'picture',
    "Children's picture book",
    'Wide, with thick boards',
    h: 0.215,
    w: 0.270,
    t: 0.022,
    board: 0.0048,
    square: 0.006,
    material: 'glossy',
    spine: 'flat',
    edges: 'white',
    materials: ['cloth', 'paper', 'glossy', 'board'],
    spines: ['flat', 'rounded'],
    edgeStyles: _ungilded,
    corners: true,
    ribbon: true,
    obi: true,
  ),
];

/// The type [id] (the first if unknown).
BookSpec bookSpecOf(String id) =>
    bookSpecs.firstWhere((b) => b.id == id, orElse: () => bookSpecs.first);

BookSpec bookOf(GameItemDesign d) => bookSpecOf(d.part('bookType', 'novel'));

/// A book's measures, in metres, from its type and sliders.
class BookDims {
  BookDims(GameItemDesign d) : spec = bookOf(d) {
    double v(String id) => ItemKit.slider(id)!.valueIn(d);
    h = spec.h * (1 + 0.3 * v('bookHeight'));
    w = spec.w * (1 + 0.3 * v('bookWidth'));
    // (Even the thinnest soft book keeps a page block that shows.)
    final minT = spec.wrapped ? 0.0046 : 2 * spec.board + 0.004;
    t = math.max(minT, spec.t * (1 + 0.6 * v('bookThick')));
    spine = d.part('bookSpine', 'flat');
    sx = spec.rtl ? 1.0 : -1.0;
  }
  final BookSpec spec;
  late final double h, w, t, sx;
  late final String spine;

  /// The spine's outer edge (x) and the way to the fore-edge (+1 or -1).
  double get e => sx * w / 2;
  double get fx => -sx;

  /// The fore-edge (x).
  double get fore => -e;

  /// One cover's thickness, the square, and half the page block's
  /// thickness.
  double get cov => spec.cover;
  double get sq => spec.inset;
  double get pz => t / 2 - cov;

  /// How far a rounded spine bulges out.
  double get bulge => math.max(0.0012, 0.4 * pz);

  /// A raised band's height off the spine.
  static const bandH = 0.002;
}

/// Metals a book may carry (spiral, staples, gilt, corners, clasps).
const bookMetals = <int>[
  0xFFF0C030,
  0xFFD9A93A,
  0xFFC9CED8,
  0xFFD3D9E2,
  0xFFC56A38,
  0xFFB0702E,
  0xFF4A4D57,
  0xFF34343C,
  0xFFE8A088,
];

/// What a cover's picture slot can hold: the stamped emblems, then the
/// picture library's prints (cover_pictures.dart).
final bookEmblems = <ItemOption>[
  ItemOption('none', 'None'),
  ItemOption('star', 'Star'),
  ItemOption('moon', 'Moon'),
  ItemOption('eye', 'Eye'),
  ItemOption('sword', 'Sword'),
  ItemOption('flower', 'Flower'),
  ItemOption('skull', 'Skull'),
  ItemOption('sun', 'Sun'),
  ItemOption('lamp', 'Lantern'),
  ItemOption('key', 'Key'),
  ItemOption('gear', 'Cog'),
  ItemOption('wave', 'Wave'),
  ItemOption('moth', 'Moth'),
  ItemOption('skyline', 'Skyline'),
  ItemOption('crest', 'Crest'),
  const ItemOption('compass', 'Compass star'),
  for (final p in coverPrints) ItemOption(p.id, p.label),
];

final List<ItemSlot> bookSlots = [
  ItemSlot(
    'bookType',
    'Type',
    [for (final b in bookSpecs) ItemOption(b.id, b.label, note: b.note)],
    area: 'type',
    family: 'book',
  ),
  ItemSlot(
    'bookMaterial',
    'Cover material',
    const [
      ItemOption('cloth', 'Cloth'),
      ItemOption('leather', 'Leather'),
      ItemOption('paper', 'Paper'),
      ItemOption('glossy', 'Glossy card'),
      ItemOption('board', 'Bare board', note: 'Pressed card, unpapered'),
    ],
    area: 'cover',
    family: 'book',
    allowed: (d) => bookOf(d).materials,
  ),
  ItemSlot(
    'bookSpine',
    'Spine',
    const [
      ItemOption('flat', 'Flat'),
      ItemOption('rounded', 'Rounded'),
      ItemOption('bands', 'Raised bands'),
      ItemOption('spiral', 'Spiral wire'),
      ItemOption(
        'rings',
        'Metal rings',
        note: 'A few big rings through the pages',
      ),
      ItemOption('stitched', 'Stitched'),
      ItemOption('stapled', 'Stapled'),
    ],
    area: 'spine',
    family: 'book',
    allowed: (d) => bookOf(d).spines,
  ),
  ItemSlot(
    'bookEdges',
    'Page edges',
    const [
      ItemOption('white', 'White'),
      ItemOption('cream', 'Cream'),
      ItemOption('aged', 'Aged'),
      ItemOption('gilded', 'Gilded'),
    ],
    area: 'pages',
    family: 'book',
    allowed: (d) => bookOf(d).edgeStyles,
  ),
  ItemSlot(
    'bookLayout',
    'Cover layout',
    [
      ItemOption('band', 'Title band', note: 'The title on a band'),
      ItemOption('plain', 'Big title', note: 'Lettering straight on the cover'),
      ItemOption(
        'panels',
        'Panel collage',
        note: 'Comic panels round the title',
      ),
      for (final l in coverLayouts) ItemOption(l.id, l.label, note: l.note),
    ],
    area: 'cover',
    family: 'book',
    allowed: (d) => bookOf(d).layouts,
  ),
  ItemSlot(
    'bookEmblem',
    'Picture',
    bookEmblems,
    area: 'cover',
    family: 'book',
    when: _showsEmblem,
  ),
  ItemSlot(
    'bookBorder',
    'Border',
    const [
      ItemOption('none', 'None'),
      ItemOption('line', 'Frame'),
      ItemOption('double', 'Double frame'),
    ],
    area: 'cover',
    family: 'book',
    when: (d) => !(coverLayoutOf(d.part('bookLayout'))?.doubleFrame ?? false),
  ),
  ItemSlot(
    'bookFont',
    'Lettering',
    [for (final f in bookFonts) ItemOption(f.id, f.label)],
    area: 'title',
    family: 'book',
  ),
  const ItemSlot(
    'bookLetters',
    'Title stamp',
    [
      ItemOption('ink', 'Printed', note: 'Ink on the cover'),
      ItemOption(
        'raised',
        'Blind embossed',
        note: 'Raised out of the cover, no ink',
      ),
      ItemOption(
        'pressed',
        'Blind debossed',
        note: 'Pressed into the cover, no ink',
      ),
      ItemOption(
        'foil',
        'Gilt stamped',
        note: 'Pressed in and filled with the metal',
      ),
      ItemOption(
        'label',
        'Paper label',
        note: 'Printed on a pasted paper label',
      ),
    ],
    area: 'title',
    family: 'book',
  ),
  ItemSlot(
    'bookCorners',
    'Corners',
    const [
      ItemOption('plain', 'Plain'),
      ItemOption('caps', 'Metal caps', note: 'Metal caps on the fore corners'),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) =>
        bookOf(d).corners ? const ['plain', 'caps'] : const ['plain'],
  ),
  ItemSlot(
    'bookClosure',
    'Closure',
    const [
      ItemOption('none', 'None'),
      ItemOption(
        'strap',
        'Strap and buckle',
        note: 'A leather strap round the fore-edge',
      ),
      ItemOption('clasp', 'Clasp', note: 'A metal hasp and catch'),
      ItemOption('lock', 'Lock', note: 'A hasp with a keyhole plate'),
      ItemOption(
        'padlock',
        'Padlock strap',
        note: 'A strap with a little padlock',
      ),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) => bookOf(d).closures,
  ),
  ItemSlot(
    'bookRibbon',
    'Bookmark ribbon',
    const [
      ItemOption('none', 'None'),
      ItemOption('ribbon', 'Ribbon', note: 'Hangs out of the bottom'),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) =>
        bookOf(d).ribbon ? const ['none', 'ribbon'] : const ['none'],
  ),
  // The parts after these follow the spine, corners and closure (they
  // come later in this list, so a design is repaired in that order).
  ItemSlot(
    'bookObi',
    'Obi band',
    const [
      ItemOption('none', 'None'),
      ItemOption(
        'obi',
        'Obi band',
        note: 'A paper strip round the lower cover',
      ),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) => _takesObi(d) ? const ['none', 'obi'] : const ['none'],
  ),
  const ItemSlot(
    'bookTabs',
    'Index tabs',
    [
      ItemOption('none', 'None'),
      ItemOption(
        'tabs',
        'Index tabs',
        note: 'Lettered tabs out of the fore-edge',
      ),
    ],
    area: 'extra',
    family: 'book',
  ),
  ItemSlot(
    'bookJacket',
    'Clear cover',
    const [
      ItemOption('none', 'None'),
      ItemOption(
        'clear',
        'Clear plastic',
        note: 'A clear plastic jacket over the cover',
      ),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) => _wrapsSpine(d) && d.part('bookClosure') == 'none'
        ? const ['none', 'clear']
        : const ['none'],
  ),
  const ItemSlot(
    'bookSticker',
    'Price sticker',
    [
      ItemOption('none', 'None'),
      ItemOption(
        'price',
        'Price sticker',
        note: 'On the front, near the spine',
      ),
    ],
    area: 'extra',
    family: 'book',
  ),
  ItemSlot(
    'bookLabel',
    'Library label',
    const [
      ItemOption('none', 'None'),
      ItemOption(
        'library',
        'Library label',
        note: 'A shelf number on the spine',
      ),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) => _takesLabel(d) ? const ['none', 'library'] : const ['none'],
  ),
  ItemSlot(
    'bookTape',
    'Tape',
    const [
      ItemOption('none', 'None'),
      ItemOption(
        'tape',
        'Tape',
        note: 'Clear tape round the head of the spine',
      ),
    ],
    area: 'extra',
    family: 'book',
    allowed: (d) => _takesLabel(d) ? const ['none', 'tape'] : const ['none'],
  ),
];

/// Whether something may wrap round [d]'s spine (a wire spine has no
/// room for it).
bool _wrapsSpine(GameItemDesign d) =>
    !const {'spiral', 'rings'}.contains(d.part('bookSpine'));

/// An obi wraps the lower cover: not over raised bands or metal corners.
bool _takesObi(GameItemDesign d) =>
    bookOf(d).obi &&
    _wrapsSpine(d) &&
    d.part('bookSpine') != 'bands' &&
    d.part('bookCorners') != 'caps';

/// A library label (and tape) needs a spine that takes them.
bool _takesLabel(GameItemDesign d) =>
    bookOf(d).libraryLabel &&
    _wrapsSpine(d) &&
    d.part('bookSpine') != 'stapled';

/// The emblem shows on the first covers (not a comic's panels) and in a
/// Cover Studio layout's picture slot (a placeholder until the art
/// library is drawn).
bool _showsEmblem(GameItemDesign d) {
  final l = d.part('bookLayout');
  if (l == 'band' || l == 'plain') return true;
  return coverLayoutOf(l)?.picture != null;
}

/// Ink is on the cover: printed words, or ones on a pasted label; a blind
/// or gilt stamp has none, but for an issue number's box, the words on a
/// layout's own label (gilt on a gilt book) and a comic's panels.
bool _printsInk(GameItemDesign d) {
  final stamp = d.part('bookLetters', 'ink');
  if (stamp == 'ink' || stamp == 'label') return true;
  final id = d.part('bookLayout');
  final l = coverLayoutOf(id);
  if (l == null) return id == 'panels';
  return l.badge != null || (l.pasted && stamp != 'foil');
}

bool _usesMetal(GameItemDesign d) =>
    const {'spiral', 'rings', 'stapled'}.contains(d.part('bookSpine')) ||
    d.part('bookEdges') == 'gilded' ||
    d.part('bookLetters') == 'foil' ||
    d.part('bookCorners') == 'caps' ||
    const {'clasp', 'lock', 'strap', 'padlock'}.contains(d.part('bookClosure'));

final List<ItemChannel> bookChannels = [
  const ItemChannel(
    'bookCover',
    'Cover',
    0xFF2E3A6E,
    area: 'cover',
    family: 'book',
  ),
  const ItemChannel(
    'bookAccent',
    'Accent',
    0xFFD9A32A,
    area: 'cover',
    family: 'book',
  ),
  ItemChannel(
    'bookInk',
    'Lettering',
    0xFFF4EFE2,
    area: 'cover',
    family: 'book',
    when: _printsInk,
  ),
  const ItemChannel(
    'bookPages',
    'Pages',
    0xFFEFE6CF,
    area: 'pages',
    family: 'book',
  ),
  ItemChannel(
    'bookMetal',
    'Metal',
    0xFFD9A93A,
    area: 'spine',
    family: 'book',
    swatches: bookMetals,
    when: _usesMetal,
  ),
  ItemChannel(
    'bookRibbon',
    'Ribbon',
    0xFFC8402E,
    area: 'extra',
    family: 'book',
    when: (d) => d.part('bookRibbon') == 'ribbon',
  ),
  ItemChannel(
    'bookObi',
    'Obi',
    0xFFF0C445,
    area: 'extra',
    family: 'book',
    when: (d) => d.part('bookObi') == 'obi',
  ),
  ItemChannel(
    'bookTabs',
    'Tabs',
    0xFF2A9DB5,
    area: 'extra',
    family: 'book',
    when: (d) => d.part('bookTabs') == 'tabs',
  ),
  ItemChannel(
    'bookSticker',
    'Sticker',
    0xFFE8761E,
    area: 'extra',
    family: 'book',
    when: (d) => d.part('bookSticker') == 'price',
  ),
];

final List<ItemSlider> bookSliders = [
  const ItemSlider('bookHeight', 'Height', area: 'shape', family: 'book'),
  const ItemSlider('bookWidth', 'Width', area: 'shape', family: 'book'),
  const ItemSlider('bookThick', 'Thickness', area: 'shape', family: 'book'),
  const ItemSlider(
    'bookWear',
    'Wear',
    area: 'cover',
    family: 'book',
    min: 0,
    max: 1,
  ),
];

/// A book slot's choice when a design has none (or one it may not take).
String? bookDefault(String slot, GameItemDesign d) {
  final b = bookOf(d);
  return switch (slot) {
    'bookMaterial' => b.material,
    'bookSpine' => b.spine,
    'bookEdges' => b.edges,
    _ => null,
  };
}

/// The extra parts [d] has on (only those its type, spine, corners and
/// closure take).
class BookExtras {
  BookExtras.of(GameItemDesign d)
    : obi = _on(d, 'bookObi', 'obi'),
      tabs = _on(d, 'bookTabs', 'tabs'),
      jacket = _on(d, 'bookJacket', 'clear'),
      sticker = _on(d, 'bookSticker', 'price'),
      label = _on(d, 'bookLabel', 'library'),
      tape = _on(d, 'bookTape', 'tape');
  final bool obi, tabs, jacket, sticker, label, tape;

  static bool _on(GameItemDesign d, String slot, String option) =>
      ItemKit.slot(slot)!.valueIn(d) == option;
}

/// A cover's picture size in the PS1 page's texels (the finer looks
/// draw twice as many each way): square texels, 96 down the cover (a
/// novel's is 64 by 96), fewer when a wide book would not fit 128
/// across; and the spine's texels across ([cw], [ch], [sw]).
(int, int, int) coverTexels(BookDims k) {
  var texel = k.h / 96;
  if (k.w / texel > 128) texel = k.w / 128;
  return (
    (k.w / texel).round().clamp(8, 128),
    (k.h / texel).round().clamp(8, 128),
    (2 * k.pz / texel).round().clamp(2, 48),
  );
}

/// What follows the type: changing it lets these take the new type's own.
const bookFollowMain = ['bookMaterial', 'bookSpine', 'bookEdges'];

// ------------------------------------------------------------ titles

const _titleFirst = [
  'Ashen',
  'Moss',
  'Hollow',
  'Silver',
  'Paper',
  'Velvet',
  'Crooked',
  'Neon',
  'Salt',
  'Amber',
  'Quiet',
  'Copper',
  'Glass',
  'Wild',
  'Midnight',
  'Lazy',
];
const _titleSecond = [
  'Tides',
  'Lantern',
  'Orchard',
  'Engine',
  'Harbour',
  'Almanac',
  'Ember',
  'Garden',
  'Atlas',
  'Compass',
  'Kettle',
  'Thunder',
  'Meadow',
  'Signal',
  'Parade',
  'Orbit',
];

/// A made-up title ("Ashen Tides", "Moss & Lantern") from our own word
/// lists, the same for the same [seed].
String madeUpTitle(int seed) {
  final r = math.Random(seed & 0x7FFFFFFF);
  final a = _titleFirst[r.nextInt(_titleFirst.length)];
  final b = _titleSecond[r.nextInt(_titleSecond.length)];
  return r.nextInt(4) == 0 ? '$a & $b' : '$a $b';
}

/// The most letters a title may have.
const bookTitleMax = 40;

/// [s] as a title: one line, single spaces, not too long.
String cleanTitle(String s) {
  final one = s.replaceAll(RegExp(r'[\u0000-\u001F\u007F]+'), ' ').trim();
  final spaced = one.replaceAll(RegExp(r' {2,}'), ' ');
  final runes = spaced.runes.take(bookTitleMax).toList();
  return String.fromCharCodes(runes).trim();
}

/// The title [d] shows: its own words, or (none typed) a made-up one
/// from its name.
String bookTitleOf(GameItemDesign d) {
  final t = cleanTitle(d.text);
  if (t.isNotEmpty) return t;
  var h = 17;
  for (final c in d.name.runes) {
    h = (h * 31 + c) & 0x3FFFFFFF;
  }
  return madeUpTitle(h);
}

// ------------------------------------------------------------ author

const _initials = 'ABCDEFGHJKLMNPRSTW';
const _surnames = [
  'Fenn',
  'Marlow',
  'Quill',
  'Ashby',
  'Holloway',
  'Pike',
  'Brambling',
  'Weir',
  'Tansy',
  'Corrigan',
  'Lark',
  'Thistle',
  'Moray',
  'Penhallow',
  'Rook',
  'Vane',
];

/// A seed from [d]'s title (the same title, the same made-up details).
int bookSeedOf(GameItemDesign d) {
  var h = 7;
  for (final c in bookTitleOf(d).runes) {
    h = (h * 31 + c) & 0xFFFFFF;
  }
  return h;
}

/// A made-up author for [d]'s cover ("by R. Quill"), from our own list
/// of plain surnames.
String bookAuthorOf(GameItemDesign d) {
  final r = math.Random(bookSeedOf(d) ^ 0x51F3);
  final i = _initials[r.nextInt(_initials.length)];
  return '$i. ${_surnames[r.nextInt(_surnames.length)]}';
}

/// A library shelf number for [d]'s spine label: a class number and the
/// first letters of its title ("823.9" over "ASH").
(String, String) libraryNumberOf(GameItemDesign d) {
  final r = math.Random(bookSeedOf(d) ^ 0x2C7);
  final n = '${100 + r.nextInt(800)}.${r.nextInt(10)}';
  final letters = bookTitleOf(d)
      .toUpperCase()
      .replaceAll(RegExp('[^A-Z]'), '')
      .replaceFirst(RegExp('^THE'), '');
  final tag = letters.length >= 3 ? letters.substring(0, 3) : 'FIC';
  return (n, tag);
}

/// A price for [d]'s sticker ("\$4.99").
String bookPriceOf(GameItemDesign d) {
  final r = math.Random(bookSeedOf(d) ^ 0x9B1);
  const cents = ['00', '50', '95', '99', '25'];
  return '\$${1 + r.nextInt(14)}.${cents[r.nextInt(cents.length)]}';
}

// ------------------------------------------------------------ pages

/// The most letters one page may hold, and the most pages a book keeps.
const bookPageMax = 400;
const bookPagesMax = 200;

/// [s] as a page's text: line breaks kept (at most two in a row), other
/// control characters gone, not too long.
String cleanPage(String s) {
  final t = s
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'[\u0000-\u0009\u000B-\u001F\u007F]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n');
  final runes = t.runes.take(bookPageMax).toList();
  return String.fromCharCodes(runes).trimRight();
}

/// [pages] cleaned, at most [bookPagesMax] (blank pages are kept: a
/// book may have them).
List<String> cleanPages(List<String> pages) =>
    List.unmodifiable([for (final p in pages.take(bookPagesMax)) cleanPage(p)]);

/// [d] with page [index] (0 first) set to [text]: pages before it that
/// do not exist yet are left blank.
GameItemDesign withBookPage(GameItemDesign d, int index, String text) {
  final pages = [...d.pages];
  while (pages.length <= index) {
    pages.add('');
  }
  pages[index] = cleanPage(text);
  return d.withPages(cleanPages(pages));
}

/// [d] with a blank page put in at [index] (the pages from there move
/// on one).
GameItemDesign withPageInserted(GameItemDesign d, int index) {
  final pages = [...d.pages];
  while (pages.length < index) {
    pages.add('');
  }
  pages.insert(index.clamp(0, pages.length), '');
  if (pages.length > bookPagesMax) return d;
  return d.withPages(cleanPages(pages));
}

/// [d] without page [index] (the pages after it move back one).
GameItemDesign withPageRemoved(GameItemDesign d, int index) {
  if (index < 0 || index >= d.pages.length) return d;
  return d.withPages(cleanPages([...d.pages]..removeAt(index)));
}

// ------------------------------------------------------------ colourways

/// Colours for covers: the deep colours of real bindings (oxblood,
/// bottle green, navy, plum, saffron) set against bold accents, and a
/// few brighter ones of the city's own; the last is the one faithful,
/// muted set.
const bookColorways = <ItemColorway>[
  ItemColorway('Oxblood & Seaglass', {
    'bookCover': 0xFF7A1F26, 'bookAccent': 0xFF4FC4B0, 'bookInk': 0xFFF2E4C4, //
  }),
  ItemColorway('Bottle & Coral', {
    'bookCover': 0xFF1E5440, 'bookAccent': 0xFFF0714F, 'bookInk': 0xFFF3E6C0, //
  }),
  ItemColorway('Midnight Marigold', {
    'bookCover': 0xFF1F2B5C, 'bookAccent': 0xFFF0AE1E, 'bookInk': 0xFFF4EAD0, //
  }),
  ItemColorway('Plum Absinthe', {
    'bookCover': 0xFF52265A, 'bookAccent': 0xFFC4D63C, 'bookInk': 0xFFF2E3D6, //
  }),
  ItemColorway('Saffron & Ink', {
    'bookCover': 0xFFD9952A, 'bookAccent': 0xFF1F3470, 'bookInk': 0xFF1E1B26, //
  }),
  ItemColorway('Vermilion Teal', {
    'bookCover': 0xFFC8452E, 'bookAccent': 0xFF16606A, 'bookInk': 0xFFF7E9C8, //
  }),
  ItemColorway('Petrol Rose', {
    'bookCover': 0xFF14586C, 'bookAccent': 0xFFF08CA6, 'bookInk': 0xFFF5EAD2, //
  }),
  ItemColorway('Ultraviolet Citrus', {
    'bookCover': 0xFF4A38B0, 'bookAccent': 0xFFEADB3A, 'bookInk': 0xFFF4EFE2, //
  }),
  ItemColorway('Signal Orange', {
    'bookCover': 0xFFE2671C, 'bookAccent': 0xFF23242C, 'bookInk': 0xFF1E1B26, //
  }),
  ItemColorway('Old Library', {
    'bookCover': 0xFF3B2418, 'bookAccent': 0xFFB48C3C, 'bookInk': 0xFFE2D4AA, //
  }),
];

// ------------------------------------------------------------ presets

GameItemDesign _b(
  String name,
  String type,
  String title,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'book',
  parts: {'bookType': type, ...parts},
  colors: colors,
  sliders: sliders,
  text: title,
);

final List<GameItemDesign> bookPresets = [
  _b(
    'Hardcover Novel',
    'novel',
    'Moss & Lantern',
    {
      'bookLayout': 'title_top_frame', 'bookLetters': 'foil', //
      'bookMaterial': 'cloth', 'bookRibbon': 'ribbon',
      'bookEmblem': 'pic_lantern',
    },
    colors: {
      'bookCover': 0xFF1E5440,
      'bookAccent': 0xFFF0714F,
      'bookInk': 0xFFF3E6C0,
      'bookMetal': 0xFFD9A93A,
      'bookRibbon': 0xFFF0714F,
    },
    sliders: {'bookWear': 0.3},
  ),
  _b(
    'Paperback',
    'paperback',
    'Neon Orchard',
    {
      'bookLayout': 'full_illustration', 'bookLetters': 'ink', //
      'bookEmblem': 'pic_neon',
    },
    colors: {
      'bookCover': 0xFF4A38B0,
      'bookAccent': 0xFFF0AE1E,
      'bookInk': 0xFFF4EAD0,
      'bookPages': 0xFFE6D9A8,
    },
    sliders: {'bookWear': 0.5},
  ),
  _b(
    'Spell Tome',
    'tome',
    'Ashen Tides',
    {
      'bookLayout': 'emblem_center', 'bookLetters': 'foil', //
      'bookEmblem': 'eye', 'bookCorners': 'caps',
      'bookClosure': 'clasp', 'bookEdges': 'gilded', 'bookRibbon': 'ribbon',
    },
    colors: {
      'bookCover': 0xFF3B2418,
      'bookAccent': 0xFF7A1F26,
      'bookInk': 0xFFE2D4AA,
      'bookPages': 0xFFD8CDB4,
      'bookMetal': 0xFFD9A93A,
      'bookRibbon': 0xFFC8402E,
    },
    sliders: {'bookWear': 0.55},
  ),
  _b(
    'Comic Book',
    'comic',
    'Comet Kids',
    {
      'bookLayout': 'panels', //
    },
    colors: {
      'bookCover': 0xFFE8761E,
      'bookAccent': 0xFF234BB8,
      'bookInk': 0xFFF0C445,
      'bookPages': 0xFFF4EFE2,
      'bookMetal': 0xFFC9CED8,
    },
  ),
  _b(
    'Manga Volume',
    'manga',
    'まほうのくに',
    {
      'bookLayout': 'masthead_top', 'bookLetters': 'ink', //
      'bookEmblem': 'pic_cat',
    },
    colors: {
      'bookCover': 0xFF8FCDB0,
      'bookAccent': 0xFFC8402E,
      'bookInk': 0xFF23242C,
      'bookPages': 0xFFE6D9A8,
    },
  ),
  _b(
    'Magazine',
    'magazine',
    'Glow Monthly',
    {
      'bookLayout': 'masthead_top', 'bookLetters': 'ink', //
      'bookEmblem': 'pic_headphones',
    },
    colors: {
      'bookCover': 0xFFE2437F,
      'bookAccent': 0xFF23242C,
      'bookInk': 0xFFF4EFE2,
      'bookPages': 0xFFF4EFE2,
      'bookMetal': 0xFFC9CED8,
    },
  ),
  _b(
    'Diary',
    'notebook',
    'Moon Diary',
    {
      'bookLayout': 'label_pasted', 'bookLetters': 'foil', //
      'bookMaterial': 'leather',
      'bookClosure': 'strap', 'bookRibbon': 'ribbon',
    },
    colors: {
      'bookCover': 0xFF52265A,
      'bookAccent': 0xFF1F7A72,
      'bookInk': 0xFFF2E3D6,
      'bookMetal': 0xFFD9A93A,
      'bookRibbon': 0xFF4FC4B0,
    },
    sliders: {'bookWear': 0.25},
  ),
  _b(
    'Picture Book',
    'picture',
    'Fox & Kettle',
    {
      'bookLayout': 'title_bottom_band', 'bookLetters': 'ink', //
      'bookEmblem': 'pic_mask',
    },
    colors: {
      'bookCover': 0xFF14586C,
      'bookAccent': 0xFFF08CA6,
      'bookInk': 0xFF23242C,
      'bookPages': 0xFFF4EFE2,
    },
  ),
  _b(
    'School Notebook',
    'notebook',
    'Science Notes',
    {
      'bookMaterial': 'board', 'bookSpine': 'spiral', //
      'bookLayout': 'label_pasted', 'bookLetters': 'ink',
      'bookEdges': 'white',
    },
    colors: {
      'bookCover': 0xFFB9CC36,
      'bookAccent': 0xFFE2437F,
      'bookInk': 0xFF23242C,
      'bookPages': 0xFFF4EFE2,
      'bookMetal': 0xFF4A4D57,
    },
    sliders: {'bookWear': 0.4},
  ),
  _b(
    'Pirate Log',
    'notebook',
    'Salt & Bones',
    {
      'bookLayout': 'emblem_center', 'bookLetters': 'pressed', //
      'bookMaterial': 'leather',
      'bookEmblem': 'skull', 'bookClosure': 'lock', 'bookCorners': 'caps',
      'bookRibbon': 'ribbon', 'bookEdges': 'aged',
    },
    colors: {
      'bookCover': 0xFF7A1F26,
      'bookAccent': 0xFF4FC4B0,
      'bookInk': 0xFFEBD25A,
      'bookMetal': 0xFFB0702E,
      'bookRibbon': 0xFF4FC4B0,
    },
    sliders: {'bookWear': 0.8},
  ),
  _b(
    'Cookbook',
    'novel',
    'Soup Season',
    {
      'bookLayout': 'border_panel', 'bookLetters': 'ink', //
      'bookMaterial': 'cloth', 'bookEmblem': 'pic_ramen',
      'bookSpine': 'flat',
    },
    colors: {
      'bookCover': 0xFFD9952A,
      'bookAccent': 0xFF1F3470,
      'bookInk': 0xFF1F3470,
    },
    sliders: {'bookWear': 0.2},
  ),
  _b(
    'Sword Primer',
    'novel',
    'The Sword Primer',
    {
      'bookLayout': 'title_center_plain', 'bookLetters': 'foil', //
      'bookEmblem': 'sword', 'bookCorners': 'caps', 'bookBorder': 'double',
      'bookClosure': 'strap', 'bookMaterial': 'leather',
    },
    colors: {
      'bookCover': 0xFF1F2B5C,
      'bookAccent': 0xFFC8402E,
      'bookInk': 0xFFF4EFE2,
      'bookMetal': 0xFFC9CED8,
    },
    sliders: {'bookWear': 0.35},
  ),
  _b(
    'Robot Manga',
    'manga',
    'ロボットだいさくせん',
    {
      'bookLayout': 'panels', //
    },
    colors: {
      'bookCover': 0xFF4A38B0,
      'bookAccent': 0xFFB9CC36,
      'bookInk': 0xFFF4EFE2,
      'bookPages': 0xFFE6D9A8,
    },
  ),
];
