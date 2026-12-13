/// Books (closed ones): the eight types with their real sizes, the slots
/// they choose from, colours, sliders and the ready-made books. The
/// geometry is `book_build.dart`'s, the page's paint `book_paint.dart`'s.
library;

import 'dart:math' as math;

import 'design.dart';
import 'registry.dart';

export 'book_font.dart' show BookFont, bookFonts, bookFontOf;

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
    this.layouts = const ['band', 'plain'],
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

  bool get wrapped => board <= 0;

  /// The thickness of one cover (a soft wrap: a thin card), and how far
  /// the page block stands in from the cover's edge (the square).
  double get cover => wrapped ? 0.0007 : board;
  double get inset => wrapped ? 0.0012 : square;
}

const _closures = ['none', 'strap', 'clasp', 'lock'];
const _soft = ['band', 'plain', 'panels'];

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
    materials: ['cloth', 'leather', 'paper', 'glossy'],
    spines: ['flat', 'rounded', 'bands'],
    edgeStyles: _all,
    corners: true,
    closures: _closures,
    ribbon: true,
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
    materials: ['cloth', 'leather', 'paper', 'glossy'],
    spines: ['flat', 'spiral', 'stitched'],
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
    materials: ['cloth', 'paper', 'glossy'],
    spines: ['flat', 'rounded'],
    edgeStyles: _ungilded,
    corners: true,
    ribbon: true,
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

const bookEmblems = <ItemOption>[
  ItemOption('none', 'None'),
  ItemOption('star', 'Star'),
  ItemOption('moon', 'Moon'),
  ItemOption('eye', 'Eye'),
  ItemOption('sword', 'Sword'),
  ItemOption('flower', 'Flower'),
  ItemOption('skull', 'Skull'),
  ItemOption('sun', 'Sun'),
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
    const [
      ItemOption('band', 'Title band', note: 'The title on a band'),
      ItemOption('plain', 'Big title', note: 'Lettering straight on the cover'),
      ItemOption('panels', 'Panel collage', note: 'Comic panels round the title'),
    ],
    area: 'cover',
    family: 'book',
    allowed: (d) => bookOf(d).layouts,
  ),
  const ItemSlot(
    'bookEmblem',
    'Emblem',
    bookEmblems,
    area: 'cover',
    family: 'book',
    when: _showsEmblem,
  ),
  const ItemSlot(
    'bookBorder',
    'Border',
    [
      ItemOption('none', 'None'),
      ItemOption('line', 'Frame'),
      ItemOption('double', 'Double frame'),
    ],
    area: 'cover',
    family: 'book',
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
      ItemOption('raised', 'Embossed', note: 'Raised out of the cover, lit on one side'),
      ItemOption('pressed', 'Debossed', note: 'Pressed into the cover'),
      ItemOption('foil', 'Foil', note: 'Pressed in and filled with the metal'),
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
    allowed: (d) => bookOf(d).corners ? const ['plain', 'caps'] : const ['plain'],
  ),
  ItemSlot(
    'bookClosure',
    'Closure',
    const [
      ItemOption('none', 'None'),
      ItemOption('strap', 'Strap and buckle', note: 'A leather strap round the fore-edge'),
      ItemOption('clasp', 'Clasp', note: 'A metal hasp and catch'),
      ItemOption('lock', 'Lock', note: 'A hasp with a keyhole plate'),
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
    allowed: (d) => bookOf(d).ribbon ? const ['none', 'ribbon'] : const ['none'],
  ),
];

bool _showsEmblem(GameItemDesign d) => d.part('bookLayout') != 'panels';

bool _usesMetal(GameItemDesign d) =>
    const {'spiral', 'stapled'}.contains(d.part('bookSpine')) ||
    d.part('bookEdges') == 'gilded' ||
    d.part('bookLetters') == 'foil' ||
    d.part('bookCorners') == 'caps' ||
    const {'clasp', 'lock', 'strap'}.contains(d.part('bookClosure'));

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
    0xFFD4A21F,
    area: 'cover',
    family: 'book',
  ),
  const ItemChannel(
    'bookInk',
    'Lettering',
    0xFFF4EFE2,
    area: 'cover',
    family: 'book',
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
    0xFFD23A2E,
    area: 'extra',
    family: 'book',
    when: (d) => d.part('bookRibbon') == 'ribbon',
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

/// What follows the type: changing it lets these take the new type's own.
const bookFollowMain = ['bookMaterial', 'bookSpine', 'bookEdges'];

// ------------------------------------------------------------ titles

const _titleFirst = [
  'Ashen', 'Moss', 'Hollow', 'Silver', 'Paper', 'Velvet', 'Crooked', 'Neon',
  'Salt', 'Amber', 'Quiet', 'Copper', 'Glass', 'Wild', 'Midnight', 'Lazy',
];
const _titleSecond = [
  'Tides', 'Lantern', 'Orchard', 'Engine', 'Harbour', 'Almanac', 'Ember',
  'Garden', 'Atlas', 'Compass', 'Kettle', 'Thunder', 'Meadow', 'Signal',
  'Parade', 'Orbit',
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

/// Bold colours for covers; the last is the one faithful, muted set.
const bookColorways = <ItemColorway>[
  ItemColorway('Grape Soda', {
    'bookCover': 0xFF8A4BFF, 'bookAccent': 0xFFA8E61D, 'bookInk': 0xFFF4EFE2, //
  }),
  ItemColorway('Lime Pulp', {
    'bookCover': 0xFFA8E61D, 'bookAccent': 0xFFFF3EA5, 'bookInk': 0xFF26262B, //
  }),
  ItemColorway('Hot Cyan', {
    'bookCover': 0xFF19D3F0, 'bookAccent': 0xFFFF8A1F, 'bookInk': 0xFF26262B, //
  }),
  ItemColorway('Tangerine Noir', {
    'bookCover': 0xFF26262B, 'bookAccent': 0xFFFF8A1F, 'bookInk': 0xFFF2E26B, //
  }),
  ItemColorway('Bubblegum', {
    'bookCover': 0xFFF58BB4, 'bookAccent': 0xFF2D6BFF, 'bookInk': 0xFFF4EFE2, //
  }),
  ItemColorway('Teal Custard', {
    'bookCover': 0xFF2AA39A, 'bookAccent': 0xFFFFE36E, 'bookInk': 0xFFF4EFE2, //
  }),
  ItemColorway('Blood Ink', {
    'bookCover': 0xFF8B0F1E, 'bookAccent': 0xFF19D3F0, 'bookInk': 0xFFF4EFE2, //
  }),
  ItemColorway('Cobalt Flame', {
    'bookCover': 0xFF2D6BFF, 'bookAccent': 0xFFFF3EA5, 'bookInk': 0xFFFFE36E, //
  }),
  ItemColorway('Mint Cherry', {
    'bookCover': 0xFFA9E6C9, 'bookAccent': 0xFFD23A2E, 'bookInk': 0xFF26262B, //
  }),
  ItemColorway('Old Library', {
    'bookCover': 0xFF3B1A12, 'bookAccent': 0xFFD4A21F, 'bookInk': 0xFFE6D9A8, //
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
  _b('Hardcover Novel', 'novel', 'Moss & Lantern', {
    'bookBorder': 'double', 'bookRibbon': 'ribbon', 'bookEmblem': 'none', //
  }, colors: {
    'bookCover': 0xFF8B0F1E, 'bookAccent': 0xFF19D3F0, 'bookInk': 0xFFF4EFE2,
    'bookRibbon': 0xFFFFE36E,
  }),
  _b('Paperback', 'paperback', 'Neon Orchard', {
    'bookEmblem': 'sun', 'bookLayout': 'band', //
  }, colors: {
    'bookCover': 0xFF19D3F0, 'bookAccent': 0xFFFF3EA5, 'bookInk': 0xFF26262B,
    'bookPages': 0xFFE6D9A8,
  }, sliders: {'bookWear': 0.35}),
  _b('Spell Tome', 'tome', 'Ashen Tides', {
    'bookEmblem': 'eye', 'bookBorder': 'line', 'bookCorners': 'caps', //
    'bookClosure': 'clasp', 'bookEdges': 'gilded', 'bookRibbon': 'ribbon',
  }, colors: {
    'bookCover': 0xFF3B1A12, 'bookAccent': 0xFFD4A21F, 'bookInk': 0xFFE6D9A8,
    'bookPages': 0xFFD8CDB4, 'bookMetal': 0xFFD9A93A, 'bookRibbon': 0xFFD23A2E,
  }),
  _b('Comic Book', 'comic', 'Comet Kids', {
    'bookLayout': 'panels', //
  }, colors: {
    'bookCover': 0xFFFF8A1F, 'bookAccent': 0xFF2D6BFF, 'bookInk': 0xFFFFE36E,
    'bookPages': 0xFFF4EFE2, 'bookMetal': 0xFFC9CED8,
  }),
  _b('Manga Volume', 'manga', 'まほうのくに', {
    'bookEmblem': 'star', 'bookLayout': 'band', //
  }, colors: {
    'bookCover': 0xFFA9E6C9, 'bookAccent': 0xFFD23A2E, 'bookInk': 0xFF26262B,
    'bookPages': 0xFFE6D9A8,
  }),
  _b('Magazine', 'magazine', 'Glow Monthly', {
    'bookLayout': 'plain', 'bookEmblem': 'star', //
  }, colors: {
    'bookCover': 0xFFFF3EA5, 'bookAccent': 0xFFF2E26B, 'bookInk': 0xFFFFFFFF,
    'bookPages': 0xFFF4EFE2, 'bookMetal': 0xFFC9CED8,
  }),
  _b('Diary', 'notebook', 'Moon Diary', {
    'bookEmblem': 'moon', 'bookClosure': 'strap', 'bookRibbon': 'ribbon', //
  }, colors: {
    'bookCover': 0xFF8A4BFF, 'bookAccent': 0xFFF58BB4, 'bookInk': 0xFFF2E26B,
    'bookMetal': 0xFFD9A93A, 'bookRibbon': 0xFF19D3F0,
  }),
  _b('Picture Book', 'picture', 'Fox & Kettle', {
    'bookEmblem': 'flower', 'bookBorder': 'double', 'bookCorners': 'caps', //
  }, colors: {
    'bookCover': 0xFF2AA39A, 'bookAccent': 0xFFFFE36E, 'bookInk': 0xFFD23A2E,
    'bookPages': 0xFFF4EFE2, 'bookMetal': 0xFFFF8A1F,
  }),
  _b('School Notebook', 'notebook', 'Science Notes', {
    'bookMaterial': 'glossy', 'bookSpine': 'spiral', 'bookBorder': 'line', //
    'bookEdges': 'white',
  }, colors: {
    'bookCover': 0xFFA8E61D, 'bookAccent': 0xFFFF3EA5, 'bookInk': 0xFF26262B,
    'bookPages': 0xFFF4EFE2, 'bookMetal': 0xFF4A4D57,
  }),
  _b('Pirate Log', 'notebook', 'Salt & Bones', {
    'bookEmblem': 'skull', 'bookClosure': 'lock', 'bookCorners': 'caps', //
    'bookRibbon': 'ribbon', 'bookEdges': 'aged', 'bookBorder': 'line',
  }, colors: {
    'bookCover': 0xFF26262B, 'bookAccent': 0xFFFF8A1F, 'bookInk': 0xFFF2E26B,
    'bookMetal': 0xFFD9A93A, 'bookRibbon': 0xFFFF3EA5,
  }),
  _b('Cookbook', 'novel', 'Soup Season', {
    'bookEmblem': 'flower', 'bookBorder': 'line', 'bookMaterial': 'cloth', //
    'bookSpine': 'flat',
  }, colors: {
    'bookCover': 0xFFF2E26B, 'bookAccent': 0xFFD23A2E, 'bookInk': 0xFF26262B,
  }),
  _b('Sword Primer', 'novel', 'The Sword Primer', {
    'bookEmblem': 'sword', 'bookCorners': 'caps', 'bookBorder': 'double', //
    'bookClosure': 'strap', 'bookMaterial': 'leather',
  }, colors: {
    'bookCover': 0xFF2D6BFF, 'bookAccent': 0xFFC8CDD6, 'bookInk': 0xFFF4EFE2,
    'bookMetal': 0xFFC9CED8,
  }),
  _b('Robot Manga', 'manga', 'ロボットだいさくせん', {
    'bookLayout': 'panels', //
  }, colors: {
    'bookCover': 0xFF8A4BFF, 'bookAccent': 0xFFA8E61D, 'bookInk': 0xFFF4EFE2,
    'bookPages': 0xFFE6D9A8,
  }),
];
