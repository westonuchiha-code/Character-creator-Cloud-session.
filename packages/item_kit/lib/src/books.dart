/// Books (closed ones): the eight types with their real sizes, the slots
/// they choose from, colours, sliders and the ready-made books. The
/// geometry is `book_build.dart`'s, the page's paint `book_paint.dart`'s.
library;

import 'design.dart';
import 'registry.dart';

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
  });
  final String id, label, note;
  final double h, w, t, board, square;

  /// Read right to left (manga): the spine is on the right of the cover.
  final bool rtl;

  /// What a design of this type starts with, and what it may take.
  final String material, spine, edges;
  final List<String> materials, spines, edgeStyles;

  bool get wrapped => board <= 0;
}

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
  ),
  BookSpec(
    'comic',
    'Comic book',
    'Thin and floppy, stapled',
    h: 0.266,
    w: 0.172,
    t: 0.004,
    material: 'glossy',
    spine: 'stapled',
    edges: 'white',
    materials: ['paper', 'glossy'],
    spines: ['stapled', 'flat'],
    edgeStyles: _ungilded,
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
  ),
  BookSpec(
    'magazine',
    'Magazine',
    'Big and glossy, stapled',
    h: 0.280,
    w: 0.215,
    t: 0.006,
    material: 'glossy',
    spine: 'stapled',
    edges: 'white',
    materials: ['paper', 'glossy'],
    spines: ['stapled', 'flat'],
    edgeStyles: _ungilded,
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
  ),
  BookSpec(
    'picture',
    "Children's picture book",
    'Wide, with thick boards',
    h: 0.215,
    w: 0.270,
    t: 0.014,
    board: 0.0035,
    square: 0.004,
    material: 'glossy',
    spine: 'flat',
    edges: 'white',
    materials: ['cloth', 'paper', 'glossy'],
    spines: ['flat', 'rounded'],
    edgeStyles: _ungilded,
  ),
];

/// The type [id] (the first if unknown).
BookSpec bookSpecOf(String id) =>
    bookSpecs.firstWhere((b) => b.id == id, orElse: () => bookSpecs.first);

BookSpec bookOf(GameItemDesign d) => bookSpecOf(d.part('bookType', 'novel'));

/// Metals a book may carry (spiral, staples, gilt).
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
];

bool _usesMetal(GameItemDesign d) =>
    const {'spiral', 'stapled'}.contains(d.part('bookSpine')) ||
    d.part('bookEdges') == 'gilded';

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

// ------------------------------------------------------------ presets

GameItemDesign _b(
  String name,
  String type,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'book',
  parts: {'bookType': type, ...parts},
  colors: colors,
  sliders: sliders,
);

final List<GameItemDesign> bookPresets = [
  _b(
    'Hardcover Novel',
    'novel',
    {},
    colors: {
      'bookCover': 0xFF7A1F33,
      'bookAccent': 0xFFD4A21F,
      'bookInk': 0xFFF4EFE2, //
    },
  ),
  _b(
    'Paperback',
    'paperback',
    {},
    colors: {
      'bookCover': 0xFF19D3F0,
      'bookAccent': 0xFFFF3EA5,
      'bookInk': 0xFF26262B, //
      'bookPages': 0xFFE6D9A8,
    },
    sliders: {'bookWear': 0.35},
  ),
  _b(
    'Spell Tome',
    'tome',
    {},
    colors: {
      'bookCover': 0xFF3B1A12,
      'bookAccent': 0xFFD4A21F,
      'bookInk': 0xFFE6D9A8, //
      'bookPages': 0xFFD8CDB4,
    },
  ),
  _b(
    'Comic Book',
    'comic',
    {},
    colors: {
      'bookCover': 0xFFFF8A1F,
      'bookAccent': 0xFF2D6BFF,
      'bookInk': 0xFFFFE36E, //
      'bookPages': 0xFFF4EFE2, 'bookMetal': 0xFFC9CED8,
    },
  ),
  _b(
    'Manga Volume',
    'manga',
    {},
    colors: {
      'bookCover': 0xFFF4EFE2,
      'bookAccent': 0xFFD23A2E,
      'bookInk': 0xFF26262B, //
      'bookPages': 0xFFE6D9A8,
    },
  ),
  _b(
    'Magazine',
    'magazine',
    {},
    colors: {
      'bookCover': 0xFFFF3EA5,
      'bookAccent': 0xFFF2E26B,
      'bookInk': 0xFF26262B, //
      'bookPages': 0xFFF4EFE2, 'bookMetal': 0xFFC9CED8,
    },
  ),
  _b(
    'Diary',
    'notebook',
    {},
    colors: {
      'bookCover': 0xFF8A4BFF,
      'bookAccent': 0xFFF58BB4,
      'bookInk': 0xFFF2E26B, //
    },
  ),
  _b(
    'Picture Book',
    'picture',
    {},
    colors: {
      'bookCover': 0xFF2AA39A,
      'bookAccent': 0xFFFFE36E,
      'bookInk': 0xFFD23A2E, //
      'bookPages': 0xFFF4EFE2,
    },
  ),
];
