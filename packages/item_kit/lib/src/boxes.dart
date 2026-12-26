/// Cardboard boxes: the types with their real sizes, the slots they
/// choose from (state, contents, material, markings), colours, sliders
/// and the ready-made boxes; and a box's plan ([BoxPlan]): the boxes it
/// is made of (one, or several for a stack) with their place on the
/// texture page. The geometry is `box_build.dart`'s, the page's paint
/// `box_paint.dart`'s.
library;

import 'dart:math' as math;

import 'design.dart';
import 'registry.dart';

/// What makes a type of box: its size in metres (width, height, depth)
/// and the states and contents it takes.
class BoxSpec {
  const BoxSpec(
    this.id,
    this.label,
    this.w,
    this.h,
    this.d, {
    this.note = '',
    this.states = const ['closed', 'taped', 'half', 'open'],
    this.fills = const ['empty', 'peanuts', 'items'],
  });
  final String id, label, note;
  final double w, h, d;
  final List<String> states, fills;
}

const boxSpecs = <BoxSpec>[
  BoxSpec('shipping', 'Shipping box', 0.40, 0.32, 0.34, note: 'Four flaps'),
  BoxSpec(
    'lid',
    'Lid box',
    0.34,
    0.15,
    0.24,
    note: 'A lid over a base',
    states: ['closed', 'taped', 'open'],
  ),
  BoxSpec('mailer', 'Mailer', 0.30, 0.11, 0.21, note: 'Tuck front'),
  BoxSpec('flat', 'Flat mailer', 0.33, 0.036, 0.25, fills: ['empty', 'items']),
  BoxSpec(
    'carry',
    'Carry box',
    0.36,
    0.34,
    0.13,
    note: 'A handle on top',
    states: ['closed', 'taped'],
    fills: ['empty', 'items'],
  ),
  BoxSpec(
    'pizza',
    'Pizza slice box',
    0.25,
    0.045,
    0.28,
    states: ['closed', 'half', 'open'],
    fills: ['empty', 'items'],
  ),
  BoxSpec(
    'flatpack',
    'Flat-pack stack',
    0.50,
    0.13,
    0.40,
    note: 'Flat sheets, one box made up',
  ),
  BoxSpec(
    'stack',
    'Stack of boxes',
    0.42,
    0.34,
    0.36,
    note: 'Mixed sizes',
    states: ['closed', 'taped'],
    fills: ['empty'],
  ),
];

BoxSpec boxSpecOf(String id) =>
    boxSpecs.firstWhere((b) => b.id == id, orElse: () => boxSpecs.first);

BoxSpec boxOf(GameItemDesign d) => boxSpecOf(d.part('boxType', 'shipping'));

/// Corrugated kraft outside and in, a white board, and plain pressboard.
const boxKraft = 0xFFC49A62,
    boxKraftInside = 0xFFB68E5A,
    boxWhite = 0xFFF1ECDD,
    boxBoard = 0xFFA39680;

final List<ItemSlot> boxSlots = [
  ItemSlot(
    'boxType',
    'Type',
    [for (final b in boxSpecs) ItemOption(b.id, b.label, note: b.note)],
    area: 'type',
    family: 'box',
  ),
  ItemSlot(
    'boxState',
    'State',
    const [
      ItemOption('closed', 'Closed'),
      ItemOption('taped', 'Taped shut'),
      ItemOption('half', 'Half open'),
      ItemOption('open', 'Open', note: 'Flaps out, or the lid off'),
    ],
    area: 'state',
    family: 'box',
    allowed: (d) => boxOf(d).states,
  ),
  ItemSlot(
    'boxFill',
    'Contents',
    const [
      ItemOption('empty', 'Empty'),
      ItemOption('peanuts', 'Packing peanuts'),
      ItemOption('items', 'A few things'),
    ],
    area: 'state',
    family: 'box',
    allowed: (d) => boxOf(d).fills,
  ),
  const ItemSlot(
    'boxMaterial',
    'Material',
    [
      ItemOption('kraft', 'Kraft corrugated'),
      ItemOption('white', 'White mailer', note: 'Brown inside'),
      ItemOption('board', 'Pressboard'),
      ItemOption('printed', 'Printed', note: 'Your colours'),
    ],
    area: 'material',
    family: 'box',
  ),
  const ItemSlot(
    'boxPrint',
    'Print',
    [
      ItemOption('none', 'None'),
      ItemOption('band', 'Band'),
      ItemOption('sparkle', 'Band and sparkle'),
    ],
    area: 'marks',
    family: 'box',
  ),
  const ItemSlot(
    'boxLabel',
    'Shipping label',
    [ItemOption('none', 'None'), ItemOption('label', 'Label')],
    area: 'marks',
    family: 'box',
  ),
  const ItemSlot(
    'boxIcons',
    'Handling icons',
    [
      ItemOption('none', 'None'),
      ItemOption('icons', 'Fragile, this way up, keep dry'),
    ],
    area: 'marks',
    family: 'box',
  ),
  const ItemSlot(
    'boxScribble',
    'Marker',
    [
      ItemOption('none', 'None'),
      ItemOption('arrow', 'Arrow and underline'),
      ItemOption('word', 'A word'),
    ],
    area: 'marks',
    family: 'box',
  ),
];

/// Tapes: clear, brown, and the world's brights.
const boxTapes = <int>[
  0xFFEDE6CF,
  0xFFB07A3A,
  0xFF8A5A2A,
  0xFFF4EFE2,
  0xFF26262B,
  0xFFFF3EA5,
  0xFFA8E61D,
  0xFF19D3F0,
  0xFFFF8A1F,
  0xFF8A4BFF,
  0xFFF2E26B,
  0xFFD23A2E,
];

final List<ItemChannel> boxChannels = [
  ItemChannel(
    'boxColour',
    'Outside',
    0xFFFF4FA0,
    area: 'material',
    family: 'box',
    when: (d) => d.part('boxMaterial') == 'printed',
  ),
  ItemChannel(
    'boxInside',
    'Inside',
    0xFFA8E61D,
    area: 'material',
    family: 'box',
    when: (d) => d.part('boxMaterial') == 'printed',
  ),
  ItemChannel(
    'boxAccent',
    'Print colour',
    0xFF2E3A6E,
    area: 'marks',
    family: 'box',
    when: (d) => d.part('boxPrint') != 'none',
  ),
  ItemChannel(
    'boxInk',
    'Marker and icons',
    0xFF26262B,
    area: 'marks',
    family: 'box',
    when: (d) =>
        d.part('boxScribble') != 'none' || d.part('boxIcons') != 'none',
  ),
  ItemChannel(
    'boxTape',
    'Tape',
    0xFFEDE6CF,
    area: 'state',
    family: 'box',
    swatches: boxTapes,
    when: (d) => d.part('boxState') == 'taped',
  ),
];

final List<ItemSlider> boxSliders = [
  const ItemSlider('boxWidth', 'Width', area: 'shape', family: 'box'),
  const ItemSlider('boxHeight', 'Height', area: 'shape', family: 'box'),
  const ItemSlider('boxDepth', 'Depth', area: 'shape', family: 'box'),
  const ItemSlider(
    'boxWear',
    'Wear',
    area: 'material',
    family: 'box',
    min: 0,
    max: 1,
  ),
];

/// A box slot's choice when a design has none.
String? boxDefault(String slot, GameItemDesign d) => null;

/// What follows the type (nothing: a box keeps its look).
const boxFollowMain = <String>[];

/// Colours for printed boxes: bold pairs outside and in, a print colour,
/// a marker and a tape; the last is the one calm set.
const boxColorways = <ItemColorway>[
  ItemColorway('Bubblegum & Lime', {
    'boxColour': 0xFFFF4FA0,
    'boxInside': 0xFFA8E61D,
    'boxAccent': 0xFFF4EFE2, //
    'boxInk': 0xFF26262B, 'boxTape': 0xFF19D3F0,
  }),
  ItemColorway('Midnight Tangerine', {
    'boxColour': 0xFF2E2A6E,
    'boxInside': 0xFFFF8A1F,
    'boxAccent': 0xFFA8E61D, //
    'boxInk': 0xFFF4EFE2, 'boxTape': 0xFFF2E26B,
  }),
  ItemColorway('Mall Teal', {
    'boxColour': 0xFF2AA39A,
    'boxInside': 0xFFF58BB4,
    'boxAccent': 0xFFF2E26B, //
    'boxInk': 0xFF26262B, 'boxTape': 0xFFF4EFE2,
  }),
  ItemColorway('Tangerine Violet', {
    'boxColour': 0xFFFF8A1F,
    'boxInside': 0xFF8A4BFF,
    'boxAccent': 0xFFF4EFE2, //
    'boxInk': 0xFF2E3A6E, 'boxTape': 0xFF26262B,
  }),
  ItemColorway('Lime Cobalt', {
    'boxColour': 0xFFA8E61D,
    'boxInside': 0xFF3D7BD9,
    'boxAccent': 0xFF26262B, //
    'boxInk': 0xFF26262B, 'boxTape': 0xFFFF3EA5,
  }),
  ItemColorway('Cherry Mint', {
    'boxColour': 0xFFD23A2E,
    'boxInside': 0xFFA9E6C9,
    'boxAccent': 0xFFFFE36E, //
    'boxInk': 0xFFF4EFE2, 'boxTape': 0xFFF4EFE2,
  }),
  ItemColorway('Grape Soda', {
    'boxColour': 0xFF8A4BFF,
    'boxInside': 0xFFF2E26B,
    'boxAccent': 0xFF19D3F0, //
    'boxInk': 0xFFF4EFE2, 'boxTape': 0xFFFF8A1F,
  }),
  ItemColorway('Putty & Rust', {
    'boxColour': 0xFFD8CDB4,
    'boxInside': 0xFFB8532A,
    'boxAccent': 0xFF7A1F33, //
    'boxInk': 0xFF26262B, 'boxTape': 0xFFB07A3A,
  }),
];

/// [w] put on [d]: its colours, on a printed box.
GameItemDesign withBoxColorway(GameItemDesign d, ItemColorway w) =>
    w.applyTo(d).withPart('boxMaterial', 'printed');

/// Words a marker writes on a box.
const boxWords = [
  'KEEP', 'MISC', 'ATTIC', 'TAPES', 'GAMES', 'ZINES', 'STUFF', 'WIRES', //
  'BOOKS', 'TOYS',
];

/// A box's own randomness (where its scuffs are, which word).
int boxSeedOf(GameItemDesign d) {
  var h = 17 + boxSpecs.indexWhere((b) => b.id == boxOf(d).id) * 131;
  for (final id in const ['boxWidth', 'boxHeight', 'boxDepth']) {
    h = (h * 31 + ((d.sliders[id] ?? 0) * 20).round() + 40) & 0x3FFFFFFF;
  }
  for (final c in d.name.codeUnits) {
    h = (h * 31 + c) & 0x3FFFFFFF;
  }
  return h;
}

/// The word a marker wrote on [d].
String boxWordOf(GameItemDesign d) => boxWords[boxSeedOf(d) % boxWords.length];

// ------------------------------------------------------------ plan

/// One box of an item: its [kind] (`ship`: four flaps; `lidBase` and
/// `lid`; `mailer`; `carry`; `pizza`; `pile`: flat sheets), its size
/// in metres, its [state], where it stands ([x], [y], [z], turned [yaw]
/// about Y) and which markings it carries; then its place on the texture
/// page (texels): a strip of its walls at ([bx], [by]) ([faces] wide
/// each, [hT] tall) with its top under it ([wT] by [dT]).
class BoxUnit {
  BoxUnit(
    this.kind,
    this.w,
    this.h,
    this.d, {
    this.state = 'closed',
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.yaw = 0,
    this.label = false,
    this.icons = false,
    this.scribble = 'none',
    this.dent = false,
    this.index = 0,
  });
  final String kind, state, scribble;
  final double w, h, d, x, y, z, yaw;
  final bool label, icons, dent;
  final int index;

  int bx = 0, by = 0, wT = 0, hT = 0, dT = 0;
  List<int> faces = const [];

  bool get open => state == 'open' || state == 'half';

  /// A slice box's slanted side, metres.
  double get side => math.sqrt(w * w / 4 + d * d);

  int get blockW => faces.fold(0, (a, b) => a + b);
  int get blockH => hT + (kind == 'lidBase' ? 0 : dT);

  void _size(double k) {
    int t(double m) => math.max(3, (m * k).round());
    wT = t(w);
    hT = t(h);
    dT = t(d);
    faces = kind == 'pizza' ? [t(side), wT, t(side)] : [wT, dT, wT, dT];
  }
}

/// What a box item is made of, worked out once for the builder and the
/// painter.
class BoxPlan {
  BoxPlan(this.design) : spec = boxOf(design) {
    String p(String slot) => ItemKit.slot(slot)!.valueIn(design);
    double s(String id) {
      final v = ItemKit.slider(id)!.valueIn(design);
      return v < 0 ? 1 + 0.4 * v : 1 + 0.6 * v;
    }

    state = p('boxState');
    fill = p('boxFill');
    material = p('boxMaterial');
    print = p('boxPrint');
    wear = ItemKit.slider('boxWear')!.valueIn(design);
    seed = boxSeedOf(design);
    w = spec.w * s('boxWidth');
    h = spec.h * s('boxHeight');
    d = spec.d * s('boxDepth');
    final small = math.min(w, math.min(h, d));
    wall = math.min(switch (material) {
      'board' => 0.004,
      _ => spec.id == 'flat' || spec.id == 'pizza' ? 0.005 : 0.007,
    }, small / 5);
    final label = p('boxLabel') == 'label', icons = p('boxIcons') == 'icons';
    final scribble = p('boxScribble');
    final dent = wear >= 0.5;
    BoxUnit one(String kind, double w, double h, double d, {String? st}) =>
        BoxUnit(
          kind,
          w,
          h,
          d,
          state: st ?? state,
          label: label,
          icons: icons,
          scribble: scribble,
          dent: dent,
          index: 0,
        );
    switch (spec.id) {
      case 'lid':
        lidSkirt = math.min(h * 0.42, 0.06);
        lidGap = wall + 0.003;
        units = [
          BoxUnit(
            'lidBase',
            w - 2 * lidGap,
            h - wall - 0.002,
            d - 2 * lidGap,
            state: state,
          ),
          BoxUnit(
            'lid',
            w,
            lidSkirt,
            d,
            state: state,
            y: h - lidSkirt,
            label: label,
            icons: icons,
            scribble: scribble,
            index: 1,
          ),
        ];
      case 'mailer' || 'flat':
        units = [one('mailer', w, h, d)];
      case 'carry':
        units = [one('carry', w, h, d)];
      case 'pizza':
        units = [one('pizza', w, h, d)];
      case 'flatpack':
        final bw = w * 0.62, bd = d * 0.66, bh = math.max(h * 1.9, bw * 0.7);
        units = [
          BoxUnit('pile', w, h, d),
          BoxUnit(
            'ship',
            bw,
            bh,
            bd,
            state: state,
            x: -w * 0.07,
            y: h,
            z: d * 0.04,
            yaw: 0.3,
            label: label,
            icons: icons,
            scribble: scribble,
            index: 1,
          ),
        ];
      case 'stack':
        final w1 = w * 0.72, h1 = h * 0.62, d1 = d * 0.74;
        final w2 = w * 0.46, h2 = h * 0.42, d2 = d * 0.5;
        final w3 = w * 0.5, h3 = h * 0.5, d3 = d * 0.46;
        final r3 = math.sqrt(w3 * w3 + d3 * d3) / 2;
        units = [
          BoxUnit('ship', w, h, d, state: 'taped', label: label),
          BoxUnit(
            'ship',
            w1,
            h1,
            d1,
            state: state,
            x: -w * 0.08,
            y: h,
            z: -d * 0.04,
            yaw: 0.22,
            icons: icons,
            index: 1,
          ),
          BoxUnit(
            'ship',
            w2,
            h2,
            d2,
            state: state,
            x: -w * 0.02,
            y: h + h1,
            z: d * 0.02,
            yaw: -0.4,
            scribble: scribble,
            index: 2,
          ),
          BoxUnit(
            'ship',
            w3,
            h3,
            d3,
            state: state,
            x: w / 2 + r3 + 0.012,
            z: d * 0.16,
            yaw: 0.55,
            scribble: scribble == 'none' ? 'none' : 'arrow',
            dent: dent,
            index: 3,
          ),
        ];
      default:
        units = [one('ship', w, h, d)];
    }
    _layout();
  }

  final GameItemDesign design;
  final BoxSpec spec;
  late final String state, fill, material, print;
  late final double w, h, d, wear, wall;
  late final int seed;
  late final List<BoxUnit> units;

  /// A lid's skirt height and how far it stands off its base.
  double lidSkirt = 0, lidGap = 0;

  /// Texels a metre on the page.
  double texels = 64;

  /// Whether the boxes show the cut flute at their edges.
  bool get fluted => material != 'board';

  /// The contents show (the box is open) and there are some.
  bool get showsFill => fill != 'empty' && (state == 'open' || state == 'half');

  /// The units' blocks set out on the page's top part ([boxArtRows] tall)
  /// in rows, at the most texels a metre that fits (128 at most).
  void _layout() {
    for (var k = 128.0; k > 6; k *= 0.95) {
      for (final u in units) {
        u._size(k);
      }
      var x = 0, y = 0, rowH = 0, fits = true;
      for (final u in units) {
        if (u.blockW > 256) fits = false;
        if (x + u.blockW > 256) {
          x = 0;
          y += rowH;
          rowH = 0;
        }
        u.bx = x;
        u.by = y;
        x += u.blockW;
        rowH = math.max(rowH, u.blockH);
      }
      if (fits && y + rowH <= boxArtRows) {
        texels = k;
        return;
      }
    }
  }
}

/// The page's rows that hold the boxes' own pictures (the rest: what
/// every box shares).
const boxArtRows = 172;

// ------------------------------------------------------------ presets

GameItemDesign _x(
  String name,
  String type,
  Map<String, String> parts, {
  ItemColorway? way,
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => GameItemDesign(
  name: name,
  family: 'box',
  parts: {'boxType': type, if (way != null) 'boxMaterial': 'printed', ...parts},
  colors: {...?way?.colors, ...colors},
  sliders: sliders,
);

final List<GameItemDesign> boxPresets = [
  _x(
    'Moving Box',
    'shipping',
    {'boxState': 'taped', 'boxLabel': 'label', 'boxIcons': 'icons'},
    sliders: {'boxWear': 0.25},
  ),
  _x('Open Box', 'shipping', {'boxState': 'open'}),
  _x(
    'Packing Peanuts',
    'shipping',
    {'boxState': 'open', 'boxFill': 'peanuts', 'boxLabel': 'label'},
    sliders: {'boxWidth': -0.3, 'boxDepth': -0.2},
  ),
  _x(
    'Attic Box',
    'shipping',
    {'boxState': 'closed', 'boxScribble': 'word'},
    sliders: {'boxWear': 0.85, 'boxWidth': 0.3, 'boxHeight': -0.2},
  ),
  _x(
    'Half-Open Parcel',
    'shipping',
    {'boxState': 'half', 'boxFill': 'items', 'boxPrint': 'sparkle'},
    way: boxColorways[1],
    sliders: {'boxHeight': 0.2},
  ),
  _x('Lid Box', 'lid', {
    'boxState': 'closed',
    'boxPrint': 'band',
  }, way: boxColorways[2]),
  _x('White Mailer', 'mailer', {'boxState': 'open', 'boxMaterial': 'white'}),
  _x('Flat Mailer', 'flat', {'boxState': 'taped', 'boxLabel': 'label'}),
  _x('Carry Box', 'carry', {
    'boxState': 'closed',
    'boxPrint': 'sparkle',
  }, way: boxColorways[3]),
  _x('Slice To Go', 'pizza', {
    'boxState': 'open',
    'boxFill': 'items',
    'boxPrint': 'sparkle',
  }, way: boxColorways[5]),
  _x('Flat-Pack Stack', 'flatpack', {'boxState': 'open'}),
  _x(
    'Stack of Boxes',
    'stack',
    {
      'boxState': 'closed', 'boxLabel': 'label', 'boxIcons': 'icons', //
      'boxScribble': 'word',
    },
    sliders: {'boxWear': 0.4},
  ),
];
