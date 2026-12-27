part of 'weapons.dart';

// Paintbrushes: a weapon that paints. A brush is its bristles (the head:
// round and pointed, flat, angled, fan, filbert, a sword striper, a mop,
// a notched comb, a wide block, a calligraphy point), the paint it is
// loaded with (none, a dipped tip, two tones, a rainbow; with runs and
// drops), a ferrule (crimped metal, wound twine, a clear quill, ornate
// bands), a handle (plain wood, lacquer, bamboo, carved, glass, taped),
// what its end carries (a plain tip, a hanging loop, a spike, a cap, a
// tassel), a face on the ferrule (googly eyes) and a charm.
//
// Held in the right fist like a sword: the handle runs along +z through
// the fist (the origin), the bristles' tip at +z. A flat head is wide
// along y (a blade's edges) and thin along x. One part of a size: the
// handle's length runs from a hand brush held like a dagger, through a
// sword-length brush, to a giant two-handed staff brush; the head's size
// goes with it or not, as its own option says.
//
// The colourway: main the bristles' hair, gem the paint, second the
// second paint and the accents (tape, cord, tassel), metal the ferrule
// and fittings, wrap the handle.
//
// The painted face: its upper part is the bristles (hairs along the
// head, the paint load over them), its lower strip a carved handle's
// pattern.
//
// What a brush paints with is exported beside it ([brushInfo]: its tip,
// its stroke's width, its paint's colours and the marks it leaves,
// paint_marks.dart).

// ---- colourways (ids are saved in files: never change one)

const _brInk = WeaponColors(
  'ink',
  'Ink',
  main: 0xFFF2ECDC,
  second: 0xFFC8362E,
  metal: 0xFFC79A3A,
  wrap: 0xFF2A2026,
  gem: 0xFF1B1A22,
);
const _brBubblegum = WeaponColors(
  'bubblegum',
  'Bubblegum',
  main: 0xFFFFE9F2,
  second: 0xFF36D6C8,
  metal: 0xFF7B5CF0,
  wrap: 0xFFFF6FB2,
  gem: 0xFFFFE23A,
);
const _brLagoon = WeaponColors(
  'lagoon',
  'Lagoon',
  main: 0xFF24304A,
  second: 0xFFFF8A2A,
  metal: 0xFFE8EEF4,
  wrap: 0xFF1FA6A0,
  gem: 0xFF7CFF5A,
);
const _brStudio = WeaponColors(
  'studio',
  'Studio',
  main: 0xFFC98A3C,
  second: 0xFF2F7BF0,
  metal: 0xFFC9D2DC,
  wrap: 0xFFB03A2E,
  gem: 0xFFE8334A,
);
const _brArcade = WeaponColors(
  'arcade',
  'Arcade',
  main: 0xFF2B2235,
  second: 0xFFFF4FD8,
  metal: 0xFFFFD23A,
  wrap: 0xFF3B2CC8,
  gem: 0xFF38E8FF,
);
const _brSherbet = WeaponColors(
  'sherbet',
  'Sherbet',
  main: 0xFFFFF4D6,
  second: 0xFFFF6A5A,
  metal: 0xFF5AC8A0,
  wrap: 0xFFFFA63A,
  gem: 0xFF8E4BE8,
);
const _brBamboo = WeaponColors(
  'bamboo',
  'Bamboo',
  main: 0xFFEFE6CC,
  second: 0xFFD8402E,
  metal: 0xFF3DAA7A,
  wrap: 0xFFC9A24E,
  gem: 0xFF2440C8,
);
const _brTraffic = WeaponColors(
  'traffic',
  'Hazard',
  main: 0xFF3A3A40,
  second: 0xFF1C1C22,
  metal: 0xFF8A929C,
  wrap: 0xFFFFC21A,
  gem: 0xFFFF5A1F,
);
const _brGrape = WeaponColors(
  'grape',
  'Grape soda',
  main: 0xFFE8D8FF,
  second: 0xFFB8FF3A,
  metal: 0xFFE8B730,
  wrap: 0xFF6A2CC8,
  gem: 0xFFFF3A8C,
);
const _brFrost = WeaponColors(
  'frost',
  'Frost',
  main: 0xFFFFFFFF,
  second: 0xFFFF5FB0,
  metal: 0xFFBFE8FF,
  wrap: 0xFF8AD8FF,
  gem: 0xFF2F7BF0,
);

const _brushDesigns = <WeaponType>[
  WeaponType('flatBrush', 'Flat brush', WeaponCarry.rightHand, [
    _brStudio,
    _brBubblegum,
    _brArcade,
    _brLagoon,
  ], brush: true),
  WeaponType('inkBrush', 'Ink brush', WeaponCarry.rightHand, [
    _brInk,
    _brGrape,
    _brLagoon,
    _brSherbet,
  ], brush: true),
  WeaponType('giantBrush', 'Giant brush', WeaponCarry.rightHand, [
    _brBamboo,
    _brArcade,
    _brBubblegum,
    _brTraffic,
  ], brush: true),
  WeaponType('glassQuill', 'Glass quill', WeaponCarry.rightHand, [
    _brFrost,
    _brGrape,
    _brSherbet,
    _brArcade,
  ], brush: true),
  WeaponType('fanBrush', 'Fan brush', WeaponCarry.rightHand, [
    _brSherbet,
    _brInk,
    _brLagoon,
    _brGrape,
  ], brush: true),
  WeaponType('houseBrush', 'House brush', WeaponCarry.rightHand, [
    _brTraffic,
    _brBubblegum,
    _brStudio,
    _brFrost,
  ], brush: true),
  WeaponType('striperBrush', 'Striper', WeaponCarry.rightHand, [
    _brArcade,
    _brInk,
    _brSherbet,
    _brBamboo,
  ], brush: true),
  WeaponType('combBrush', 'Comb brush', WeaponCarry.rightHand, [
    _brGrape,
    _brTraffic,
    _brFrost,
    _brLagoon,
  ], brush: true),
  WeaponType('decoBrush', 'Deco brush', WeaponCarry.rightHand, [
    _brBubblegum,
    _brBamboo,
    _brArcade,
    _brSherbet,
  ], brush: true),
  WeaponType('mopStaff', 'Mop staff', WeaponCarry.rightHand, [
    _brLagoon,
    _brStudio,
    _brGrape,
    _brInk,
  ], brush: true),
];

// ---- the parts and their options

const _brSize = WeaponOption(
  'size',
  'Size',
  min: 0.5,
  max: 4,
  value: 1,
  steps: 35,
);
const _brLength = WeaponOption(
  'length',
  'Length',
  min: 0.6,
  max: 1.8,
  value: 1,
  steps: 24,
);
const _brFull = WeaponOption(
  'full',
  'Fullness',
  min: 0.6,
  max: 1.5,
  value: 1,
  steps: 18,
);
const _brMaterial = WeaponOption.material('material', 'Material');
const _brHeadOpts = [_brSize, _brLength, _brFull, _brMaterial];

/// A head as it is made at size 1: its root's half width (y) and half
/// thickness (x), its length, how square its section is (1: round; less:
/// squarer), how many sides, and its rings from the root (t 0) to the
/// tip (t 1).
class _HeadDef {
  const _HeadDef(
    this.wy,
    this.wx,
    this.len,
    this.rings, {
    this.square = 1,
    this.sides = 8,
    this.flare = false,
    this.teeth = 0,
    this.mark = 'line',
  });
  final double wy, wx, len, square;
  final int sides;

  /// (t, width, thickness, shift up, slant, arc): the root's sizes
  /// times width and thickness; the ring moved [shift] root widths up
  /// (+y); its top edge [slant] of the head's length further out than
  /// its middle (an angled tip); its edges [arc] of the length back from
  /// its middle (a fan's round tip).
  final List<(double, double, double, double, double, double)> rings;

  /// Fullness widens it toward its tip (a flat brush, a fan), not at
  /// its belly.
  final bool flare;

  /// Teeth cut into its tip (a comb).
  final int teeth;

  /// The stroke it leaves (paint_marks.dart).
  final String mark;
}

const _brushHeads = <WeaponPart>[
  WeaponPart(
    'round',
    'Round pointed',
    WeaponSlot.bristles,
    _HeadDef(0.013, 0.013, 0.1, [
      (0, 1, 1, 0, 0, 0),
      (0.28, 1.42, 1.42, 0, 0, 0),
      (0.6, 1.12, 1.12, 0, 0, 0),
      (0.85, 0.52, 0.52, 0, 0, 0),
      (1, 0, 0, 0, 0, 0),
    ], mark: 'line'),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'flat',
    'Flat',
    WeaponSlot.bristles,
    _HeadDef(
      0.024,
      0.0075,
      0.075,
      [
        (0, 1, 1, 0, 0, 0),
        (0.3, 1.06, 1.05, 0, 0, 0),
        (0.75, 1.1, 0.7, 0, 0, 0),
        (1, 1.12, 0.2, 0, 0, 0),
      ],
      square: 0.45,
      flare: true,
      mark: 'band',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'angled',
    'Angled',
    WeaponSlot.bristles,
    _HeadDef(
      0.022,
      0.0075,
      0.085,
      [
        (0, 1, 1, 0, 0, 0),
        (0.3, 1.06, 1.05, 0, 0, 0),
        (0.72, 1.1, 0.7, 0, 0.16, 0),
        (1, 1.12, 0.2, 0, 0.3, 0),
      ],
      square: 0.45,
      flare: true,
      mark: 'slant',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'fan',
    'Fan',
    WeaponSlot.bristles,
    _HeadDef(
      0.009,
      0.006,
      0.075,
      [
        (0, 1, 1, 0, 0, 0),
        (0.3, 2.6, 0.8, 0, 0, 0.02),
        (0.7, 5.0, 0.5, 0, 0, 0.1),
        (1, 6.4, 0.22, 0, 0, 0.26),
      ],
      square: 0.6,
      flare: true,
      mark: 'fan',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'filbert',
    'Filbert',
    WeaponSlot.bristles,
    _HeadDef(
      0.02,
      0.008,
      0.085,
      [
        (0, 1, 1, 0, 0, 0),
        (0.35, 1.15, 1.05, 0, 0, 0),
        (0.7, 1.08, 0.8, 0, 0, 0),
        (0.9, 0.72, 0.5, 0, 0, 0),
        (1, 0.22, 0.2, 0, 0, 0),
      ],
      square: 0.7,
      mark: 'oval',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'dagger',
    'Sword striper',
    WeaponSlot.bristles,
    _HeadDef(
      0.011,
      0.006,
      0.14,
      [
        (0, 1, 1, 0, 0, 0),
        (0.22, 1.5, 1.05, -0.42, 0, 0),
        (0.55, 1.22, 0.8, -0.18, 0, 0),
        (0.82, 0.62, 0.5, 0.42, 0, 0),
        (1, 0, 0.12, 1.05, 0, 0),
      ],
      square: 0.7,
      mark: 'ribbon',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'mop',
    'Mop',
    WeaponSlot.bristles,
    _HeadDef(0.012, 0.012, 0.085, [
      (0, 1, 1, 0, 0, 0),
      (0.25, 1.75, 1.75, 0, 0, 0),
      (0.55, 2.1, 2.1, 0, 0, 0),
      (0.82, 1.55, 1.55, 0, 0, 0),
      (1, 0.5, 0.5, 0, 0, 0),
    ], mark: 'wash'),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'comb',
    'Notched comb',
    WeaponSlot.bristles,
    _HeadDef(
      0.022,
      0.0075,
      0.085,
      [(0, 1, 1, 0, 0, 0), (0.3, 1.05, 1, 0, 0, 0), (0.62, 1.08, 0.8, 0, 0, 0)],
      square: 0,
      sides: 4,
      flare: true,
      teeth: 3,
      mark: 'comb',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'block',
    'Block',
    WeaponSlot.bristles,
    _HeadDef(
      0.042,
      0.012,
      0.07,
      [
        (0, 1, 1, 0, 0, 0),
        (0.35, 1.04, 1.1, 0, 0, 0),
        (0.8, 1.06, 0.85, 0, 0, 0),
        (1, 1.05, 0.4, 0, 0, 0),
      ],
      square: 0.3,
      flare: true,
      mark: 'wide',
    ),
    options: _brHeadOpts,
  ),
  WeaponPart(
    'point',
    'Calligraphy point',
    WeaponSlot.bristles,
    _HeadDef(0.0125, 0.0125, 0.13, [
      (0, 1, 1, 0, 0, 0),
      (0.16, 1.3, 1.3, 0, 0, 0),
      (0.45, 1.05, 1.05, 0, 0, 0),
      (0.78, 0.5, 0.5, 0, 0, 0),
      (1, 0, 0, 0, 0, 0),
    ], mark: 'calligraphy'),
    options: _brHeadOpts,
  ),
];

const _brAmount = WeaponOption(
  'amount',
  'How far up',
  min: 0.15,
  max: 0.95,
  value: 0.45,
  steps: 16,
);
const _brRuns = WeaponOption(
  'runs',
  'Runs',
  min: 0,
  max: 5,
  value: 2,
  unit: WeaponUnit.count,
  steps: 5,
);
const _brDrops = WeaponOption(
  'drops',
  'Drops',
  min: 0,
  max: 3,
  value: 0,
  unit: WeaponUnit.count,
  steps: 3,
);
const _brPaintOpts = [_brAmount, _brRuns, _brDrops];

/// The paint loads. (Their colours are the colourway's jewel and second
/// colours: a zone each, any colour or material.)
const _brushPaints = <WeaponPart>[
  WeaponPart('none', 'Clean', WeaponSlot.paint, 'none'),
  WeaponPart(
    'dipped',
    'Dipped tip',
    WeaponSlot.paint,
    'dipped',
    options: _brPaintOpts,
  ),
  WeaponPart(
    'twoTone',
    'Two tones',
    WeaponSlot.paint,
    'twoTone',
    options: _brPaintOpts,
  ),
  WeaponPart(
    'rainbow',
    'Rainbow',
    WeaponSlot.paint,
    'rainbow',
    options: _brPaintOpts,
  ),
];

/// The rainbow load's colours (and its ramp's, paint_marks.dart).
const brushRainbow = <int>[
  0xFFE8334A,
  0xFFFF8A1F,
  0xFFFFD92E,
  0xFF3CCB5A,
  0xFF2F7BF0,
  0xFF8E4BE8,
  0xFFFF5FB0,
];

const _brFerruleLen = WeaponOption(
  'length',
  'Length',
  min: 0.6,
  max: 1.8,
  value: 1,
  steps: 24,
);
const _brBands = WeaponOption(
  'bands',
  'Bands',
  min: 1,
  max: 4,
  value: 2,
  unit: WeaponUnit.count,
  steps: 3,
);

const _brushFerrules = <WeaponPart>[
  WeaponPart(
    'crimped',
    'Crimped metal',
    WeaponSlot.ferrule,
    'crimped',
    options: [_brFerruleLen, _brBands, _brMaterial],
  ),
  WeaponPart(
    'twine',
    'Wound twine',
    WeaponSlot.ferrule,
    'twine',
    options: [_brFerruleLen, _brMaterial],
  ),
  WeaponPart(
    'clear',
    'Clear quill',
    WeaponSlot.ferrule,
    'clear',
    options: [_brFerruleLen, _brBands, _brMaterial],
  ),
  WeaponPart(
    'banded',
    'Ornate bands',
    WeaponSlot.ferrule,
    'banded',
    options: [_brFerruleLen, _brBands, _brMaterial],
  ),
];

/// The longest a paintbrush is made, end to tip (m): a staff taller than
/// whoever carries it, still within a weapon's reach.
const brushLongest = 2.1;

const _brHandleLen = WeaponOption(
  'length',
  'Length',
  min: 0.14,
  max: 1.5,
  value: 0.24,
  unit: WeaponUnit.cm,
  steps: 68,
);
const _brThick = WeaponOption(
  'thick',
  'Thickness',
  min: 0.008,
  max: 0.022,
  value: 0.012,
  unit: WeaponUnit.cm,
  steps: 14,
);
const _brHold = WeaponOption(
  'hold',
  'Held how far up',
  min: 0,
  max: 0.6,
  value: 0,
  steps: 12,
);
const _brMotif = WeaponOption.choice('motif', 'Carving', [
  'Scales',
  'Waves',
  'Ribbon',
  'Lattice',
]);
const _brHandleOpts = [_brHandleLen, _brThick, _brHold, _brMaterial];

const _brushHandles = <WeaponPart>[
  WeaponPart(
    'plain',
    'Plain wood',
    WeaponSlot.handle,
    'plain',
    options: _brHandleOpts,
  ),
  WeaponPart(
    'lacquer',
    'Lacquered',
    WeaponSlot.handle,
    'lacquer',
    options: _brHandleOpts,
  ),
  WeaponPart(
    'bamboo',
    'Bamboo',
    WeaponSlot.handle,
    'bamboo',
    options: _brHandleOpts,
  ),
  WeaponPart(
    'carved',
    'Carved',
    WeaponSlot.handle,
    'carved',
    options: [..._brHandleOpts, _brMotif],
  ),
  WeaponPart(
    'glass',
    'Glass',
    WeaponSlot.handle,
    'glass',
    options: _brHandleOpts,
  ),
  WeaponPart(
    'taped',
    'Taped',
    WeaponSlot.handle,
    'taped',
    options: _brHandleOpts,
  ),
];

const _brEndSize = WeaponOption(
  'size',
  'Size',
  min: 0.6,
  max: 1.8,
  value: 1,
  steps: 24,
);
const _brEndOpts = [_brEndSize, _brMaterial];

const _brushEnds = <WeaponPart>[
  WeaponPart(
    'plain',
    'Plain tip',
    WeaponSlot.handleEnd,
    'plain',
    // (The handle's own rounded end: no size of its own.)
    options: [_brMaterial],
  ),
  WeaponPart(
    'loop',
    'Hanging loop',
    WeaponSlot.handleEnd,
    'loop',
    options: _brEndOpts,
  ),
  WeaponPart(
    'spike',
    'Spike',
    WeaponSlot.handleEnd,
    'spike',
    options: _brEndOpts,
  ),
  WeaponPart('cap', 'Cap', WeaponSlot.handleEnd, 'cap', options: _brEndOpts),
  WeaponPart(
    'tassel',
    'Tassel',
    WeaponSlot.handleEnd,
    'tassel',
    options: _brEndOpts,
  ),
];

const _brFaceSize = WeaponOption(
  'size',
  'Size',
  min: 0.6,
  max: 1.6,
  value: 1,
  steps: 20,
);
const _brushFaces = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.brushFace, 'none'),
  WeaponPart(
    'googly',
    'Googly eyes',
    WeaponSlot.brushFace,
    'googly',
    options: [_brFaceSize],
  ),
  WeaponPart(
    'sleepy',
    'Sleepy eyes',
    WeaponSlot.brushFace,
    'sleepy',
    options: [_brFaceSize],
  ),
  WeaponPart(
    'button',
    'Button eyes and nose',
    WeaponSlot.brushFace,
    'button',
    options: [_brFaceSize],
  ),
];

const _brushCharms = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.charm, 'none'),
  WeaponPart(
    'bead',
    'Bead charm',
    WeaponSlot.charm,
    'bead',
    options: [_brEndSize, _brMaterial],
  ),
  WeaponPart(
    'cord',
    'Wrist cord',
    WeaponSlot.charm,
    'cord',
    options: [_brEndSize, _brMaterial],
  ),
  WeaponPart(
    'flower',
    'Flower',
    WeaponSlot.charm,
    'flower',
    options: [_brEndSize, _brMaterial],
  ),
];

/// The colour of the colourway a brush part's material changes.
int? _brushOwn(WeaponPart p) => switch (p.slot) {
  WeaponSlot.bristles => _main,
  WeaponSlot.ferrule => _metal,
  WeaponSlot.handle => _wrap,
  WeaponSlot.handleEnd => switch (p.id) {
    'plain' => _wrap,
    'loop' || 'tassel' => _second,
    _ => _metal,
  },
  WeaponSlot.charm => p.id == 'cord' ? _second : _gem,
  _ => null,
};

// ---- what each design is made of

const _brushPresets = <String, _Preset>{
  // A fan on a lacquered handle, a bead hung from it.
  'fanBrush': _Preset(
    {
      'bristles': 'fan',
      'paint': 'dipped',
      'ferrule': 'crimped',
      'handle': 'lacquer',
      'handleEnd': 'cap',
      'brushFace': 'none',
      'charm': 'bead',
    },
    {
      'bristles.size': 2.4,
      'paint.amount': 0.45,
      'handle.length': 0.4,
      'handle.thick': 0.013,
    },
  ),
  // A decorator's wide block with eyes on its ferrule and a taped grip.
  'houseBrush': _Preset(
    {
      'bristles': 'block',
      'paint': 'dipped',
      'ferrule': 'crimped',
      'handle': 'taped',
      'handleEnd': 'loop',
      'brushFace': 'googly',
      'charm': 'none',
    },
    {
      'bristles.size': 1.5,
      'paint.amount': 0.5,
      'paint.runs': 3,
      'paint.drops': 2,
      'handle.length': 0.2,
      'handle.thick': 0.018,
    },
  ),
  // A sword striper grown to a blade: long hair, a spike at its end.
  'striperBrush': _Preset(
    {
      'bristles': 'dagger',
      'paint': 'twoTone',
      'ferrule': 'banded',
      'handle': 'lacquer',
      'handleEnd': 'spike',
      'brushFace': 'none',
      'charm': 'none',
    },
    {
      'bristles.size': 3,
      'bristles.length': 1.3,
      'paint.amount': 0.7,
      'handle.length': 0.3,
      'handle.thick': 0.014,
    },
  ),
  // A notched comb on a long taped handle.
  'combBrush': _Preset(
    {
      'bristles': 'comb',
      'paint': 'twoTone',
      'ferrule': 'twine',
      'handle': 'taped',
      'handleEnd': 'cap',
      'brushFace': 'none',
      'charm': 'cord',
    },
    {
      'bristles.size': 2.2,
      'paint.amount': 0.55,
      'handle.length': 0.52,
      'handle.thick': 0.014,
    },
  ),
  // A fat little filbert, carved and tasselled, a flower on its handle.
  'decoBrush': _Preset(
    {
      'bristles': 'filbert',
      'paint': 'rainbow',
      'ferrule': 'banded',
      'handle': 'carved',
      'handleEnd': 'tassel',
      'brushFace': 'none',
      'charm': 'flower',
    },
    {
      'bristles.size': 1.6,
      'bristles.full': 1.25,
      'paint.amount': 0.6,
      'handle.length': 0.15,
      'handleEnd.size': 0.8,
      'handle.thick': 0.016,
      'handle.motif': 1,
    },
  ),
  // A mop on a pole, sleepy-eyed, a spike at the other end.
  'mopStaff': _Preset(
    {
      'bristles': 'mop',
      'paint': 'dipped',
      'ferrule': 'crimped',
      'handle': 'plain',
      'handleEnd': 'spike',
      'brushFace': 'sleepy',
      'charm': 'none',
    },
    {
      'bristles.size': 3.6,
      'paint.amount': 0.55,
      'paint.runs': 4,
      'paint.drops': 3,
      'handle.length': 1.05,
      'handle.thick': 0.018,
      'handle.hold': 0.28,
    },
  ),
  // A studio flat, held like a dagger.
  'flatBrush': _Preset(
    {
      'bristles': 'flat',
      'paint': 'dipped',
      'ferrule': 'crimped',
      'handle': 'plain',
      'handleEnd': 'plain',
      'brushFace': 'none',
      'charm': 'none',
    },
    {'bristles.size': 1.3, 'handle.length': 0.22, 'handle.thick': 0.012},
  ),
  // A long calligraphy brush, sword-length: carved handle, hanging loop.
  'inkBrush': _Preset(
    {
      'bristles': 'point',
      'paint': 'dipped',
      'ferrule': 'banded',
      'handle': 'carved',
      'handleEnd': 'loop',
      'brushFace': 'none',
      'charm': 'none',
    },
    {
      'bristles.size': 1.9,
      'bristles.length': 1.2,
      'paint.amount': 0.6,
      'handle.length': 0.62,
      'handle.thick': 0.014,
    },
  ),
  // The giant brush swung with both hands: bamboo, twine, a rainbow.
  'giantBrush': _Preset(
    {
      'bristles': 'round',
      'paint': 'rainbow',
      'ferrule': 'twine',
      'handle': 'bamboo',
      'handleEnd': 'tassel',
      'brushFace': 'none',
      'charm': 'none',
    },
    {
      'bristles.size': 4,
      'bristles.length': 1.1,
      'bristles.full': 1.3,
      'paint.amount': 0.7,
      'paint.runs': 4,
      'paint.drops': 2,
      'handle.length': 1.1,
      'handle.thick': 0.017,
      'handle.hold': 0.3,
      'handleEnd.size': 1.4,
    },
  ),
  // A glass dip brush: clear handle and quill, two tones.
  'glassQuill': _Preset(
    {
      'bristles': 'mop',
      'paint': 'twoTone',
      'ferrule': 'clear',
      'handle': 'glass',
      'handleEnd': 'plain',
      'brushFace': 'none',
      'charm': 'none',
    },
    {
      'bristles.size': 1.5,
      'paint.amount': 0.6,
      'handle.length': 0.4,
      'handle.thick': 0.013,
    },
  ),
};

// ---- the plan: every size of a brush, from its options

/// How long a fist is along what it holds, either way from its middle.
const _fistHalf = 0.055;

/// How much thicker than [_brThick]'s most a handle may be inside the
/// fist before it would show through the mitt.
const brushGripMost = 0.024;

class _BrushPlan {
  _BrushPlan(WeaponDesign d)
    : head = d.partAt(WeaponSlot.bristles)!,
      paint = d.partAt(WeaponSlot.paint)!,
      ferrule = d.partAt(WeaponSlot.ferrule)!,
      handle = d.partAt(WeaponSlot.handle)!,
      end = d.partAt(WeaponSlot.handleEnd)!,
      face = d.partAt(WeaponSlot.brushFace)!,
      charm = d.partAt(WeaponSlot.charm)! {
    ho = _Opts(d, WeaponSlot.bristles, head);
    po = _Opts(d, WeaponSlot.paint, paint);
    fo = _Opts(d, WeaponSlot.ferrule, ferrule);
    no = _Opts(d, WeaponSlot.handle, handle);
    eo = _Opts(d, WeaponSlot.handleEnd, end);
    co = _Opts(d, WeaponSlot.charm, charm);
    ao = _Opts(d, WeaponSlot.brushFace, face);
    def = head._make as _HeadDef;
    size = ho['size'];
    full = ho['full'];
    thick = no['thick'];
    rootY = def.wy * size;
    rootX = def.wx * size;
    headLen = def.len * size * ho['length'];
    final f = math.pow(size, 0.75).toDouble();
    void lay(double handle) {
      len = handle;
      back = 0.06 + no['hold'] * (len - 0.13);
      zEnd = -back;
      zTop = len - back;
      ferruleLen =
          (0.024 + 0.45 * math.min(def.wy, 0.03)) * f * fo['length'] +
          // (A wide head on a thin handle: room for the shoulder.)
          math.max(0.0, rootY - rAt(zTop)) * 0.35;
      zRoot = zTop + ferruleLen;
      zTip = zRoot + headLen;
    }

    lay(no['length']);
    // No brush longer than [brushLongest], its end's piece in: the
    // handle gives way to a long head (never to less than a hand's hold).
    // (Twice: the ferrule's shoulder changes a little with the handle.)
    for (var i = 0; i < 3; i++) {
      final over = reach - brushLongest;
      if (over <= 0 || len <= _brHandleLen.min) break;
      lay(math.max(_brHandleLen.min, len - over - 1e-4));
    }
  }

  /// Its whole length: the end's piece to the bristles' furthest point
  /// (a slanted head's reaches past its middle).
  double get reach => tip.z - zEnd + _endReach(this);

  final WeaponPart head, paint, ferrule, handle, end, face, charm;
  late final _Opts ho, po, fo, no, eo, co, ao;
  late final _HeadDef def;
  late final double size, full, thick;
  late final double rootY, rootX, headLen;
  late double len, back, zEnd, zTop, zRoot, zTip, ferruleLen;

  /// The handle's profile at [t] (0 its end, 1 under the ferrule), as a
  /// share of its thickness in the fist.
  double _prof(double t) => switch (handle.id) {
    'plain' => 0.78 + 0.34 * t,
    'lacquer' => _curve(const [
      (0, 0.42),
      (0.25, 0.7),
      (0.55, 1.0),
      (0.8, 1.28),
      (0.93, 1.2),
      (1, 0.95),
    ], t),
    'glass' => _curve(const [
      (0, 0.5),
      (0.3, 0.8),
      (0.55, 1.0),
      (0.7, 1.0),
      (1, 1.0),
    ], t),
    _ => 1,
  };

  /// The handle's radius at [z]: [thick] in the fist.
  double rAt(double z) {
    final t = ((z - zEnd) / (zTop - zEnd)).clamp(0.0, 1.0);
    final t0 = ((0 - zEnd) / (zTop - zEnd)).clamp(0.0, 1.0);
    // (Never more than twice its grip's thickness: a long taper held
    // near its thin end would otherwise swell to a club.)
    return thick * (_prof(t) / _prof(t0)).clamp(0.4, 2.0);
  }

  /// The head's ring at [t]: (z, half thickness, half width, shift up,
  /// slant, arc), fullness and length in.
  (double, double, double, double, double, double) ring(int i) {
    final (t, ky, kx, dy, slant, arc) = def.rings[i];
    final w = def.flare ? t : math.sin(math.pi * t.clamp(0.0, 1.0));
    final k = 1 + (full - 1) * w;
    final flat = def.square < 0.95;
    return (
      zRoot + headLen * t,
      rootX * kx * (flat ? 1 : k),
      rootY * ky * k,
      rootY * dy,
      headLen * slant,
      headLen * arc,
    );
  }

  /// The furthest point of the bristles.
  Vector3 get tip {
    if (def.teeth > 0) return Vector3(0, 0, zTip);
    // (Its last ring's furthest corner: a slanted head's is at one edge,
    // a fan's edges sweep back from its middle.)
    final (z, wx, wy, dy, slant, arc) = ring(def.rings.length - 1);
    final pts = _BrRing(
      z,
      wx,
      wy,
      dy: dy,
      slant: slant,
      arc: arc,
      square: def.square,
    ).points(def.sides == 4 ? 4 : 8);
    final far = pts.reduce((a, b) => b.z > a.z ? b : a);
    return Vector3(0, slant == 0 ? dy : far.y, far.z);
  }

  /// How wide (y) and thick (x) the head is at its widest.
  (double, double) get spread {
    var wy = 0.0, wx = 0.0;
    for (var i = 0; i < def.rings.length; i++) {
      final r = ring(i);
      wy = math.max(wy, r.$3);
      wx = math.max(wx, r.$2);
    }
    return (wy * 2, wx * 2);
  }
}

/// A line through [pts] (x rising) at [x].
double _curve(List<(double, double)> pts, double x) {
  if (x <= pts.first.$1) return pts.first.$2;
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    if (x <= x1) {
      final t = (x - x0) / (x1 - x0);
      final e = t * t * (3 - 2 * t);
      return y0 + (y1 - y0) * e;
    }
  }
  return pts.last.$2;
}

// ---- building

/// One ring of a loft: at [z], half thickness [wx] (x) and half width
/// [wy] (y), moved [dy] up; [slant]: its top edge that much further
/// along z than its middle; [arc]: its edges that much back from its
/// middle; [square]: 1 round, less squarer, 0 a box.
class _BrRing {
  const _BrRing(
    this.z,
    this.wx,
    this.wy, {
    this.dy = 0,
    this.slant = 0,
    this.arc = 0,
    this.square = 1,
  });
  final double z, wx, wy, dy, slant, arc, square;

  List<Vector3> points(int sides) {
    // (Its flats touch the section's outline; squarer: each corner's
    // lesser side pushed out toward the box's corner.)
    final out = 1 / math.cos(math.pi / sides);
    return [
      for (var k = 0; k < sides; k++)
        () {
          final a = (k + 0.5) * 2 * math.pi / sides;
          var cx = math.cos(a) * out, cy = math.sin(a) * out;
          if (square < 0.999) {
            final ax = cx.abs(), ay = cy.abs();
            final m = math.max(ax, ay), q = 1 - square.clamp(0.0, 1.0);
            if (ax < ay) {
              cx = (cx < 0 ? -1 : 1) * (ax + (m - ax) * q);
            } else if (ay < ax) {
              cy = (cy < 0 ? -1 : 1) * (ay + (m - ay) * q);
            }
          }
          return Vector3(wx * cx, dy + wy * cy, z + slant * cy - arc * cy * cy);
        }(),
    ];
  }
}

/// Where the bristles and a carved handle's pattern are on the painted
/// face (y, -1 to 1): the head from its root to its tip, the carving's
/// strip.
const _brHeadLo = -0.2, _brHeadHi = 0.94;
const _brCarveLo = -0.94, _brCarveHi = -0.42;

/// Across the painted face for corner [k] of [sides] round a ring: out
/// and back (no seam: the last face ends where the first began).
double _brAcross(int k, int sides) =>
    -0.94 + 1.88 * (1 - (1 - 2 * k / sides).abs());

/// A skin over [rings] (each of [sides] corners), band by band, with no
/// ends unless asked: parts meet ring on ring. [slots]: each band's
/// colour. [paintV]: the faces show the painted face, each ring at that
/// height on it (-1 to 1).
void _brLoft(
  _Builder b,
  List<_BrRing> rings,
  int slot, {
  int sides = 8,
  bool capLo = false,
  bool capHi = false,
  int Function(int band)? slots,
  double tone = 0.4,
  double Function(int band, int side)? tones,
  List<double>? paintV,
}) => b.piece('prism', () {
  final pts = [for (final r in rings) r.points(sides)];
  for (var j = 0; j + 1 < rings.length; j++) {
    final a = pts[j], c = pts[j + 1];
    final inside = Vector3(
      0,
      (rings[j].dy + rings[j + 1].dy) / 2,
      (rings[j].z + rings[j + 1].z) / 2,
    );
    final s = slots?.call(j) ?? slot;
    for (var k = 0; k < sides; k++) {
      final n = (k + 1) % sides;
      final quad = [a[k], a[n], c[n], c[k]];
      _Project? paint;
      if (paintV != null) {
        final uv = [
          (_brAcross(k, sides), paintV[j]),
          (_brAcross(k + 1, sides), paintV[j]),
          (_brAcross(k + 1, sides), paintV[j + 1]),
          (_brAcross(k, sides), paintV[j + 1]),
        ];
        paint = (p) {
          for (var i = 0; i < 4; i++) {
            if (identical(p, quad[i])) return uv[i];
          }
          return uv[0];
        };
      }
      b.face(
        quad,
        s,
        inside: inside,
        tone:
            tones?.call(j, k) ??
            tone + 0.22 * math.sin((k + 0.5) * 2 * math.pi / sides),
        paint: paint,
      );
    }
  }
  if (capLo && rings.first.wx > 1e-6) {
    b.face(
      pts.first,
      slots?.call(0) ?? slot,
      inside: Vector3(0, rings.first.dy, rings.first.z + 0.005),
      tone: tone + 0.15,
    );
  }
  if (capHi && rings.last.wx > 1e-6) {
    b.face(
      pts.last,
      slots?.call(rings.length - 2) ?? slot,
      inside: Vector3(0, rings.last.dy, rings.last.z - 0.005),
      tone: tone - 0.1,
    );
  }
});

/// The glass a clear part is made of unless its material says another.
final _brGlass =
    _clearBase + clearTints.indexWhere((t) => t.id == 'glass.clear');
final _brQuill =
    _clearBase + clearTints.indexWhere((t) => t.id == 'plastic.clear');

(_Paint?, bool, WeaponColors) _buildBrush(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  final p = _BrushPlan(d);
  // The colours the painted face is drawn in that are other parts' (the
  // hair is the bristles', a carving the handle's): as their zones and
  // materials make them.
  final zb = _zoneBuild(d, colors);
  final all = _withColours(colors, null, zb.custom);
  int colourOf(String key, int own, int? material) =>
      _slotColor(all, zb.remap[key]?[own] ?? material ?? own);
  final hair = colourOf('bristles', _main, p.ho.material());
  // (The bristles are all painted: their hair is still a zone of theirs.)
  b.used?.putIfAbsent('bristles', () => {}).add(_main);

  const sides = 8;
  final rTop = p.rAt(p.zTop), rEnd = p.rAt(p.zEnd);

  // ---- the handle
  final glassHandle = p.handle.id == 'glass';
  final handleMat = p.no.material() ?? (glassHandle ? _brGlass : null);
  final handleSlot = b.zones['handle']?[_wrap] ?? handleMat ?? _wrap;
  final clearHandle = _clearOf(handleSlot) != null;
  final woodC = colourOf('handle', _wrap, handleMat);
  final trimC = colourOf('handle', _metal, null);
  final motif = p.no.i('motif');
  b.with_(
    () => b.tagged(
      WeaponSlot.handle,
      () => _brushHandle(b, p, sides, clearHandle),
    ),
    remap: _as(_wrap, handleMat),
  );

  // ---- the end
  final endOwn = _brushOwn(p.end)!;
  b.with_(
    () => b.tagged(
      WeaponSlot.handleEnd,
      () => _brushEnd(b, p, sides, rEnd, endOwn),
    ),
    remap: {
      // (A plain tip is the handle's own: made of what it is made of.)
      if (p.end.id == 'plain' && handleMat != null) _wrap: handleMat,
      ..._as(endOwn, p.eo.material()),
    },
  );

  // ---- the ferrule
  final clearFerrule = p.ferrule.id == 'clear';
  final ferruleMat = p.fo.material() ?? (clearFerrule ? _brQuill : null);
  final ferruleSlot = b.zones['ferrule']?[_metal] ?? ferruleMat ?? _metal;
  b.with_(
    () => b.tagged(
      WeaponSlot.ferrule,
      () => _brushFerrule(b, p, sides, rTop, _clearOf(ferruleSlot) != null),
    ),
    remap: _as(_metal, ferruleMat),
  );

  // ---- the bristles
  b.tagged(WeaponSlot.bristles, () => _brushHead(b, p));

  // ---- the paint's drops
  final load = p.paint.id;
  final amount = p.po['amount'], runs = p.po.i('runs');
  if (load != 'none' && p.po.i('drops') > 0) {
    b.tagged(
      WeaponSlot.paint,
      role: 'drops',
      lift: (null, 0.012),
      () => _brushDrops(b, p, p.po.i('drops'), amount, load),
    );
  }

  // ---- the face and the charm
  if (p.face.id != 'none') {
    b.tagged(
      WeaponSlot.brushFace,
      lift: (Vector3(1, 0, 0), 0.014),
      seatedOn: Vector3(1, 0, 0),
      () => _brushFace(b, p, rTop),
    );
  }
  if (p.charm.id != 'none') {
    final own = _brushOwn(p.charm)!;
    b.with_(
      () => b.tagged(
        WeaponSlot.charm,
        lift: (null, 0.01),
        () => _brushCharm(b, p, rTop, own),
      ),
      remap: _as(own, p.co.material()),
    );
  }

  if (p.face.id != 'none') {
    b.settle({WeaponSlot.brushFace, WeaponSlot.ferrule}, WeaponSlot.brushFace);
  }
  final teeth = p.def.teeth;
  return (
    (x, y, c) => y > (_brHeadLo + _brCarveHi) / 2
        ? _brushHairPaint(
            x,
            ((y - _brHeadLo) / (_brHeadHi - _brHeadLo)).clamp(0.0, 1.0),
            c,
            hair,
            load,
            amount,
            runs,
            teeth,
          )
        : _brushCarvePaint(
            x,
            ((y - _brCarveLo) / (_brCarveHi - _brCarveLo)).clamp(0.0, 1.0),
            woodC,
            trimC,
            motif,
          ),
    false,
    colors,
  );
}

/// The handle: a skin in short lengths (a long face sorts as a whole at
/// its middle) from its end to the ferrule, open at both (the end and
/// the ferrule close it).
void _brushHandle(_Builder b, _BrushPlan p, int sides, bool clear) {
  final id = p.handle.id;
  final span = p.zTop - p.zEnd;
  // Where its rings are: evenly, and at what it carries.
  final cuts = <double>{p.zEnd, p.zTop};
  // (zone, from, to, slot, how much fatter, painted)
  final zones = <(double, double, int, double, bool)>[];
  switch (id) {
    case 'bamboo':
      // A node every hand's breadth or so: a ridge, its joint dark.
      // (On a staff they stand further apart, as on a thicker cane.)
      final joints = math.max(1, (span / 0.105).round()).clamp(1, 10);
      for (var i = 1; i <= joints; i++) {
        final z = p.zEnd + span * (i - 0.35) / joints;
        if (z > p.zTop - 0.012) continue;
        zones.add((z - 0.006, z + 0.006, _dark, 1.22, false));
      }
    case 'taped':
      // Tape wound where the hands go (its ends show past the fist).
      zones.add((
        math.max(p.zEnd + 0.004, -_fistHalf - 0.03),
        math.min(p.zTop - 0.01, _fistHalf + 0.035),
        _second,
        1.1,
        false,
      ));
      if (span > 0.75) {
        final z2 = brushSecondGrip(span, p.back);
        zones.add((z2 - 0.07, z2 + 0.07, _second, 1.1, false));
      }
    case 'carved':
      // Carved lengths between metal rings, a ring at each end.
      final lo = p.zEnd + 0.004, hi = p.zTop - 0.004;
      // (At most ten: on a staff each length is longer.)
      final count = math.max(1, ((hi - lo) / 0.11).round()).clamp(1, 10);
      final step = (hi - lo) / count;
      for (var i = 0; i <= count; i++) {
        final z = lo + step * i;
        zones.add((z - 0.004, z + 0.004, _metal, 1.14, false));
        if (i < count) zones.add((z + 0.004, z + step - 0.004, _wrap, 1, true));
      }
    case 'lacquer':
      // A gilt ring where the belly meets the neck.
      final z = p.zEnd + span * 0.93;
      zones.add((z - 0.003, z + 0.003, _metal, 1.06, false));
    case 'glass':
      // Beads blown into it under the ferrule.
      for (final t in const [0.62, 0.74, 0.86]) {
        final z = p.zEnd + span * t;
        if (z < _fistHalf + 0.01) continue;
        zones.add((z - 0.017, z + 0.017, _wrap, 1.42, false));
      }
  }
  (double, double, int, double, bool)? zoneAt(double z) {
    for (final zn in zones) {
      if (z > zn.$1 - 1e-6 && z < zn.$2 + 1e-6) return zn;
    }
    return null;
  }

  for (final (lo, hi, _, _, _) in zones) {
    cuts
      ..add(lo.clamp(p.zEnd, p.zTop))
      ..add(hi.clamp(p.zEnd, p.zTop));
  }
  // Between those, a ring every hand's breadth or so (a long face sorts
  // badly), a little further apart on a staff; none inside a carved
  // length, which is one picture.
  final most = math.max(0.085, span / 10);
  final edges = cuts.toList()..sort();
  for (var i = 0; i + 1 < edges.length; i++) {
    final lo = edges[i], hi = edges[i + 1];
    if (zoneAt((lo + hi) / 2)?.$5 ?? false) continue;
    final n = ((hi - lo) / most).ceil();
    for (var j = 1; j < n; j++) {
      cuts.add(lo + (hi - lo) * j / n);
    }
  }
  final sorted = cuts.toList()..sort();
  final zs = <double>[];
  for (final z in sorted) {
    if (zs.isEmpty || z - zs.last > 6e-4) {
      zs.add(z);
    } else if (z == p.zTop) {
      zs[zs.length - 1] = z;
    }
  }
  // The rings: the handle's own, fatter inside a ridge (which rises from
  // the handle's ring at each of its ends and comes back to it); a glass
  // bead swells at its middle.
  final bead = id == 'glass';
  final out = <_BrRing>[], outSlots = <int>[], outPaint = <bool>[];
  _BrRing ringAt(double z, double k) => _BrRing(z, p.rAt(z) * k, p.rAt(z) * k);
  for (final (i, z) in zs.indexed) {
    final here = zoneAt(z);
    final within =
        here != null && !bead && z > here.$1 + 1e-5 && z < here.$2 - 1e-5;
    out.add(ringAt(z, within ? here.$4 : 1));
    if (i + 1 == zs.length) break;
    final hi = zs[i + 1];
    final zn = zoneAt((z + hi) / 2);
    final slot = zn?.$3 ?? _wrap, paint = zn?.$5 ?? false;
    if (zn == null || zn.$4 == 1) {
      outSlots.add(slot);
      outPaint.add(paint);
      continue;
    }
    if (id == 'bamboo') {
      // (A cane's node: one sharp ridge.)
      out.add(ringAt((z + hi) / 2, zn.$4));
      outSlots.addAll([slot, slot]);
      outPaint.addAll([false, false]);
      continue;
    }
    if (bead) {
      // (Round: a ring a quarter of the way in at each side, and its
      // middle.)
      for (final (f, k) in [(0.22, 0.72), (0.5, 1.0), (0.78, 0.72)]) {
        out.add(ringAt(z + (hi - z) * f, 1 + (zn.$4 - 1) * k));
      }
      outSlots.addAll([slot, slot, slot, slot]);
      outPaint.addAll([false, false, false, false]);
      continue;
    }
    final e = math.min(0.0025, (hi - z) * 0.3);
    if ((z - zn.$1).abs() < 1e-5) {
      out.add(ringAt(z + e, zn.$4));
      outSlots.add(slot);
      outPaint.add(false);
    }
    if ((hi - zn.$2).abs() < 1e-5) {
      out.add(ringAt(hi - e, zn.$4));
      outSlots.add(slot);
      outPaint.add(false);
    }
    outSlots.add(slot);
    outPaint.add(paint);
  }
  // Painted lengths one by one (each shows the whole carving); the rest
  // as one skin.
  var from = 0;
  void flush(int to) {
    if (to <= from) return;
    _brLoft(
      b,
      out.sublist(from, to + 1),
      _wrap,
      sides: sides,
      slots: (j) => outSlots[from + j],
      tone: 0.42,
    );
  }

  for (var i = 0; i < outPaint.length; i++) {
    if (!outPaint[i]) continue;
    flush(i);
    _brLoft(
      b,
      [out[i], out[i + 1]],
      _wrap,
      sides: sides,
      paintV: const [_brCarveLo, _brCarveHi],
    );
    from = i + 1;
  }
  flush(out.length - 1);
  if (clear) {
    // Inside the glass: a twist of colour run down its middle (its
    // paint's), shown through it.
    b.tagged(WeaponSlot.handle, role: 'core', () {
      const turns = 6;
      final coreRings = <_BrRing>[
        for (var i = 0; i <= turns * 2; i++)
          () {
            final z = p.zEnd + 0.004 + (span - 0.008) * i / (turns * 2);
            final r = p.rAt(z) * (i.isEven ? 0.42 : 0.2);
            return _BrRing(z, r, r);
          }(),
      ];
      _brLoft(
        b,
        coreRings,
        _gem,
        sides: 4,
        capLo: true,
        capHi: true,
        slots: (j) => j.isEven ? _gem : _second,
      );
    });
  }
}

/// Where the second hand goes on a long handle [span] long held [back]
/// from its end: a fore arm's length up from the first, short of the
/// ferrule.
double brushSecondGrip(double span, double back) =>
    math.min(0.34, span - back - 0.1);

/// What the handle's end carries, from the handle's last ring down.
void _brushEnd(_Builder b, _BrushPlan p, int sides, double r, int own) {
  final k = p.eo['size'];
  final z = p.zEnd;
  final ring = _BrRing(z, r, r);
  switch (p.end.id) {
    case 'plain':
      _brLoft(
        b,
        [
          _BrRing(z - r * 0.9, 0, 0),
          _BrRing(z - r * 0.62, r * 0.62, r * 0.62),
          ring,
        ],
        _wrap,
        sides: sides,
      );
    case 'spike':
      final w = r * 1.3 * math.sqrt(k);
      _brLoft(
        b,
        [
          _BrRing(z - r * 5.5 * k - 0.012, 0, 0),
          _BrRing(z - 0.012, w * 0.8, w * 0.8),
          _BrRing(z - 0.008, w, w),
          _BrRing(z - 0.002, w, w),
          ring,
        ],
        own,
        sides: sides,
        tone: 0.3,
      );
    case 'cap':
      final w = r * 1.28 * math.sqrt(k);
      final h = 0.016 * k;
      _brLoft(
        b,
        [
          _BrRing(z - h - w * 0.75, 0, 0),
          _BrRing(z - h - w * 0.45, w * 0.7, w * 0.7),
          _BrRing(z - h, w, w),
          _BrRing(z - 0.002, w, w),
          ring,
        ],
        own,
        sides: sides,
        tone: 0.3,
      );
    case 'loop':
      // The handle closed, an eye on it, a cord looped through.
      _brLoft(
        b,
        [
          _BrRing(z - r * 0.5, 0, 0),
          _BrRing(z - r * 0.36, r * 0.7, r * 0.7),
          ring,
        ],
        _wrap,
        sides: sides,
      );
      final rl = 0.02 * k, c = z - r * 0.5 - rl * 0.92;
      b.tagged(
        WeaponSlot.handleEnd,
        role: 'cord',
        () => b.bar(
          [
            for (var i = 0; i <= 8; i++)
              Vector3(
                0,
                rl * 0.72 * math.sin(i * math.pi / 4),
                c + rl * math.cos(i * math.pi / 4),
              ),
          ],
          0.0026 * math.sqrt(k),
          own,
          sides: 4,
          tone: 0.35,
        ),
      );
    case 'tassel':
      // A cap, a knot, a tassel hanging from it.
      _brLoft(
        b,
        [
          _BrRing(z - r * 0.5, 0, 0),
          _BrRing(z - r * 0.36, r * 0.7, r * 0.7),
          ring,
        ],
        _wrap,
        sides: sides,
      );
      final z0 = z - r * 0.5;
      final kr = 0.0075 * k;
      b.tagged(WeaponSlot.handleEnd, role: 'cord', () {
        b.rod(
          Vector3(0, 0, z0),
          Vector3(0, 0, z0 - 0.018 * k),
          0.0022 * math.sqrt(k),
          own,
          tone: 0.4,
          caps: false,
        );
        final zk = z0 - 0.018 * k;
        _brLoft(
          b,
          [
            _BrRing(zk - 0.085 * k, kr * 1.5, kr * 1.5),
            _BrRing(zk - 0.03 * k, kr * 1.15, kr * 1.15),
            _BrRing(zk - kr * 1.9, kr * 0.62, kr * 0.62),
            _BrRing(zk - kr * 1.5, kr, kr),
            _BrRing(zk - kr * 0.4, kr, kr),
            _BrRing(zk, kr * 0.3, kr * 0.3),
          ],
          own,
          sides: 6,
          capLo: true,
          tones: (j, s) => j == 0 ? (s.isEven ? 0.3 : 0.62) : 0.4,
        );
      });
  }
}

/// How much fatter than the ferrule's plain run a clear quill's wires are.
const _quillWire = 1.22;

/// The ferrule's profile: (u 0 the handle, 1 the root; how much fatter
/// than the plain run between them; the band's colour).
List<(double, double, int)> _ferruleProfile(_BrushPlan p) {
  final id = p.ferrule.id;
  final bands = p.fo.i('bands');
  final prof = <(double, double, int)>[(0, 1, _metal)];
  switch (id) {
    case 'twine':
      // Wound cord: a barrel, a turn standing proud at each end.
      prof.addAll(const [
        (0.07, 1.2, _metal),
        (0.2, 1.3, _metal),
        (0.5, 1.36, _metal),
        (0.8, 1.3, _metal),
        (0.93, 1.2, _metal),
      ]);
    case 'clear':
      prof.addAll(const [(0.08, 1.14, _metal), (0.92, 1.1, _metal)]);
    case 'banded':
      // Bands of the paint's and the second colour between metal rings.
      prof.add((0.06, 1.16, _metal));
      final n = bands.clamp(1, 4);
      for (var i = 0; i < n; i++) {
        final u0 = 0.14 + 0.72 * i / n, u1 = 0.14 + 0.72 * (i + 1) / n;
        prof
          ..add((u0, 1.22, i.isEven ? _gem : _second))
          ..add((u1 - 0.05, 1.22, _metal))
          ..add((u1 - 0.035, 1.3, _metal))
          ..add((u1 - 0.015, 1.3, _metal));
      }
      prof.add((0.92, 1.14, _metal));
    default:
      // Crimped: a seamless tube, rings pressed into it.
      prof.add((0.06, 1.14, _metal));
      final n = bands.clamp(1, 4);
      for (var i = 0; i < n; i++) {
        final u = 0.3 + 0.36 * (n == 1 ? 0.5 : i / (n - 1));
        prof
          ..add((u - 0.045, 1.14, _metal))
          ..add((u - 0.02, 1.04, _metal))
          ..add((u + 0.02, 1.04, _metal))
          ..add((u + 0.045, 1.14, _metal));
      }
      prof.add((0.93, 1.12, _metal));
  }
  prof.add((1, 1, _metal));
  prof.sort((a, c) => a.$1.compareTo(c.$1));
  return prof;
}

/// The ferrule's ring at [u] along it, [k] times as fat as its plain run.
_BrRing _ferruleRing(_BrushPlan p, double rTop, double u, double k) {
  final sq = p.def.square, boxed = p.def.sides == 4;
  final e = u * u * (3 - 2 * u);
  return _BrRing(
    p.zTop + p.ferruleLen * u,
    (rTop + (p.rootX - rTop) * e) * k,
    (rTop + (p.rootY - rTop) * e) * k,
    // (Round at the handle, the root's own section at the root.)
    square: boxed ? (u >= 0.999 ? 0 : 1 + (sq - 1) * e) : 1 + (sq - 1) * e,
  );
}

/// The ferrule's rings, one to a step of its profile.
List<_BrRing> _ferruleRings(_BrushPlan p, double rTop) {
  final rings = [
    for (final (u, k, _) in _ferruleProfile(p)) _ferruleRing(p, rTop, u, k),
  ];
  // (A comb's root is a box of four corners: the ferrule ends in eight
  // on its outline, its last ring the box's own, each side's middle a
  // corner too.)
  if (p.def.sides == 4) {
    rings[rings.length - 1] = _BrRing(p.zRoot, p.rootX, p.rootY, square: 0);
  }
  return rings;
}

/// A clear ferrule's wires, each its rings.
List<List<_BrRing>> _wireRings(_BrushPlan p, double rTop) {
  final n = p.fo.i('bands').clamp(1, 4);
  return [
    for (var i = 0; i < n; i++)
      [
        for (final (du, k) in const [
          (-0.035, 1.14),
          (-0.02, _quillWire),
          (0.02, _quillWire),
          (0.035, 1.14),
        ])
          _ferruleRing(
            p,
            rTop,
            0.25 + 0.5 * (n == 1 ? 0.5 : i / (n - 1)) + du,
            k,
          ),
      ],
  ];
}

/// The ferrule: from the handle's last ring to the bristles' root, round
/// to the root's own section.
void _brushFerrule(
  _Builder b,
  _BrushPlan p,
  int sides,
  double rTop,
  bool clear,
) {
  final id = p.ferrule.id;
  final prof = _ferruleProfile(p);
  final rings = _ferruleRings(p, rTop);
  _brLoft(
    b,
    rings,
    _metal,
    sides: sides,
    slots: (j) => prof[j].$3,
    tone: 0.34,
    tones: id == 'twine'
        ? (j, k) =>
              0.3 +
              0.2 * math.sin((k + 0.5) * math.pi / 4) +
              (j.isEven ? 0.06 : 0)
        : null,
  );
  if (clear) {
    // Inside the quill: the hair bound to the handle, and its wire.
    b.tagged(WeaponSlot.ferrule, role: 'core', () {
      _brLoft(
        b,
        [
          _BrRing(p.zTop + 0.001, rTop * 0.78, rTop * 0.78),
          _BrRing(
            p.zTop + p.ferruleLen * 0.5,
            (rTop + p.rootX) / 2 * 0.74,
            (rTop + p.rootY) / 2 * 0.74,
          ),
          _BrRing(p.zRoot - 0.001, p.rootX * 0.8, p.rootY * 0.8),
        ],
        _main,
        sides: 6,
        // (The hair itself, at its root.)
        paintV: const [_brHeadLo + 0.02, _brHeadLo + 0.05, _brHeadLo + 0.08],
      );
    });
    for (final wire in _wireRings(p, rTop)) {
      b.tagged(
        WeaponSlot.ferrule,
        role: 'wire',
        lift: (null, 0.012),
        () => _brLoft(b, wire, _second, sides: sides, tone: 0.25),
      );
    }
  }
}

/// The bristles: the head's rings from the ferrule's last ring to the
/// tip, every face painted (hair, and the paint on it).
void _brushHead(_Builder b, _BrushPlan p) {
  final def = p.def;
  final n = def.rings.length;
  final rings = <_BrRing>[], vs = <double>[];
  final last = def.teeth > 0 ? def.rings.last.$1 : 1.0;
  for (var i = 0; i < n; i++) {
    final (z, wx, wy, dy, slant, arc) = p.ring(i);
    rings.add(
      _BrRing(z, wx, wy, dy: dy, slant: slant, arc: arc, square: def.square),
    );
    final t = def.rings[i].$1;
    vs.add(_brHeadLo + (_brHeadHi - _brHeadLo) * t);
  }
  final sides = def.sides == 4 ? 4 : 8;
  // (A comb's root is a box: its first ring as the ferrule's last, eight
  // corners on the box's outline, is the ferrule's; the head's own four
  // corners lie on it.)
  final tipOpen = def.teeth > 0;
  _brLoft(b, rings, _main, sides: sides, paintV: vs, capHi: false);
  if (!tipOpen) {
    // (A tip that is an edge, not a point: closed.)
    final r = rings.last;
    if (r.wx > 1e-6 || r.wy > 1e-6) {
      final pts = r.points(sides);
      final uv = [
        for (var k = 0; k < sides; k++) (_brAcross(k, sides), _brHeadHi),
      ];
      b.piece(
        'prism',
        () => b.face(
          pts,
          _main,
          inside: Vector3(0, r.dy, r.z - 0.004),
          paint: (q) {
            for (var i = 0; i < pts.length; i++) {
              if (identical(q, pts[i])) return uv[i];
            }
            return uv[0];
          },
        ),
      );
    }
    return;
  }
  // The teeth: the head's last ring shared out between them, each to a
  // point.
  final (z, wx, wy, _, _, _) = p.ring(n - 1);
  final w = wy * 2 / def.teeth;
  for (var i = 0; i < def.teeth; i++) {
    final c = -wy + w * (i + 0.5);
    final u0 = -0.94 + 1.88 * i / def.teeth,
        u1 = -0.94 + 1.88 * (i + 1) / def.teeth;
    final v0 = _brHeadLo + (_brHeadHi - _brHeadLo) * last;
    final base = [
      Vector3(wx, c - w / 2, z),
      Vector3(wx, c + w / 2, z),
      Vector3(-wx, c + w / 2, z),
      Vector3(-wx, c - w / 2, z),
    ];
    // (An outer tooth leans out a little, as cut hair splays.)
    final lean = (i - (def.teeth - 1) / 2) * w * 0.12;
    final top = Vector3(0, c + lean, p.zTip);
    final buv = [(u0, v0), (u1, v0), (u1, v0), (u0, v0)];
    b.piece('prism', () {
      for (var k = 0; k < 4; k++) {
        final tri = [base[k], base[(k + 1) % 4], top];
        final uv = [buv[k], buv[(k + 1) % 4], ((u0 + u1) / 2, _brHeadHi)];
        b.face(
          tri,
          _main,
          inside: Vector3(0, c, z + 0.002),
          paint: (q) {
            for (var j = 0; j < 3; j++) {
              if (identical(q, tri[j])) return uv[j];
            }
            return uv[0];
          },
        );
      }
    }, own: true);
  }
}

/// Drops of paint on the bristles where the paint ends, each run a
/// little way toward the root.
void _brushDrops(
  _Builder b,
  _BrushPlan p,
  int count,
  double amount,
  String load,
) {
  final def = p.def;
  // The head's section at t: between its rings.
  (double, double, double, double) at(double t) {
    for (var i = 0; i + 1 < def.rings.length; i++) {
      final t0 = def.rings[i].$1, t1 = def.rings[i + 1].$1;
      if (t <= t1 || i + 2 == def.rings.length) {
        final f = ((t - t0) / (t1 - t0)).clamp(0.0, 1.0);
        final a = p.ring(i), c = p.ring(i + 1);
        return (
          a.$1 + (c.$1 - a.$1) * f,
          a.$2 + (c.$2 - a.$2) * f,
          a.$3 + (c.$3 - a.$3) * f,
          a.$4 + (c.$4 - a.$4) * f,
        );
      }
    }
    final r = p.ring(0);
    return (r.$1, r.$2, r.$3, r.$4);
  }

  final r = math.max(0.0035, 0.16 * math.min(p.rootY, 0.03 * p.size));
  for (var i = 0; i < count; i++) {
    final t = (1 - amount - 0.03 + 0.06 * i).clamp(0.12, 0.9);
    final (z, wx, wy, dy) = at(t);
    // (Round the head: one to a side.)
    final a = [0.35, 2.7, -1.9][i % 3];
    final n = Vector3(math.cos(a), math.sin(a), 0);
    final c = Vector3(wx * n.x, dy + wy * n.y, z) + n * (r * 0.45);
    final side = Vector3(-n.y, n.x, 0);
    final slot = load == 'twoTone' && i.isOdd ? _second : _gem;
    b.jewel(
      c,
      Vector3(0, 0, r * 0.9),
      n * (r * 0.8),
      side * r,
      slot,
      // (A tear: its tail toward the root, where it ran from... to.)
      back: Vector3(0, 0, -r * 2.4) - n * (r * 0.3),
    );
  }
}

/// How far a face's layer stands off the one under it, at least (m):
/// nearer than a millimetre two layers are one to the eye and to the
/// draw order (and the smallest hands carry a brush at 0.7 of its size).
const _faceStep = 0.0012;

/// The fattest the ferrule is within [du] of [u] along it (see
/// [_ferruleProfile]), its wires in; never less than a plain tube.
double _ferruleFat(_BrushPlan p, double u, double du) {
  final prof = _ferruleProfile(p);
  var fat = p.ferrule.id == 'clear' ? _quillWire : 1.14;
  for (var i = 0; i + 1 < prof.length; i++) {
    final (u0, f0, _) = prof[i];
    final (u1, f1, _) = prof[i + 1];
    final lo = math.max(u0, u - du), hi = math.min(u1, u + du);
    if (lo > hi || u1 - u0 < 1e-9) continue;
    for (final v in [lo, hi]) {
      fat = math.max(fat, f0 + (f1 - f0) * (v - u0) / (u1 - u0));
    }
  }
  return fat;
}

/// How far the outline [section] (points in one plane across z) stands
/// out along [n] past [c], within [half] of it along [t] (0: nowhere).
double _proudOf(
  List<Vector3> section,
  Vector3 c,
  Vector3 n,
  Vector3 t,
  double half,
) {
  var out = 0.0;
  for (var i = 0; i < section.length; i++) {
    final a = section[i] - c, b = section[(i + 1) % section.length] - c;
    final ta = a.dot(t), tb = b.dot(t), na = a.dot(n), nb = b.dot(n);
    // (An edge's furthest out is at one of its ends, or where it leaves
    // the strip.)
    if (ta.abs() <= half) out = math.max(out, na);
    if ((tb - ta).abs() < 1e-9) continue;
    for (final at in [-half, half]) {
      final f = (at - ta) / (tb - ta);
      if (f >= 0 && f <= 1) out = math.max(out, na + (nb - na) * f);
    }
  }
  return out;
}

/// How far the skin over [rings] stands out along [n] past [c] anywhere
/// under the outline [poly] round it (a convex one: across along [t], up
/// along [up]; less than nothing where it lies behind [c]).
double _skinPast(
  List<List<Vector3>> rings,
  Vector3 c,
  Vector3 t,
  Vector3 up,
  Vector3 n,
  List<(double, double)> poly,
) {
  var out = double.negativeInfinity;
  // (Flat faces: the furthest out is at an edge of the skin, where it is
  // under the outline, or under one of the outline's corners.)
  void edge(Vector3 p, Vector3 q) {
    final a = p - c, e = q - c;
    final a0 = a.dot(t), b0 = a.dot(up), a1 = e.dot(t), b1 = e.dot(up);
    var from = 0.0, to = 1.0;
    for (var i = 0; i < poly.length; i++) {
      final (pa, pb) = poly[i];
      final (qa, qb) = poly[(i + 1) % poly.length];
      double inside(double x, double y) =>
          (qa - pa) * (y - pb) - (qb - pb) * (x - pa);
      final d0 = inside(a0, b0), d1 = inside(a1, b1);
      if (d0 < 0 && d1 < 0) return;
      if (d0 < 0) from = math.max(from, d0 / (d0 - d1));
      if (d1 < 0) to = math.min(to, d0 / (d0 - d1));
      if (from > to) return;
    }
    final n0 = a.dot(n), n1 = e.dot(n);
    out = math.max(out, n0 + (n1 - n0) * from);
    out = math.max(out, n0 + (n1 - n0) * to);
  }

  for (var j = 0; j < rings.length; j++) {
    final a = rings[j];
    for (var k = 0; k < a.length; k++) {
      final m = (k + 1) % a.length;
      edge(a[k], a[m]);
      if (j + 1 == rings.length) continue;
      edge(a[k], rings[j + 1][k]);
      edge(a[k], rings[j + 1][m]);
    }
  }
  for (final (a, b) in poly) {
    final d = _skinAt(rings, c + t * a + up * b, n);
    if (d != null) out = math.max(out, d);
  }
  return out;
}

/// Whether a side of the eye with the outline [poly] round [c] (across
/// along [t], up along [up], its face [top] out along [n]) lies in one plane
/// with a face of the skin over [rings] there, or as good as.
bool _alongSkin(
  List<List<Vector3>> rings,
  Vector3 c,
  Vector3 t,
  Vector3 up,
  Vector3 n,
  List<(double, double)> poly,
  double top,
) {
  bool lies(List<Vector3> tri) {
    final m = (tri[1] - tri[0]).cross(tri[2] - tri[0]);
    if (m.length < 1e-10) return false;
    m.normalize();
    for (var i = 0; i < poly.length; i++) {
      final (a0, b0) = poly[i];
      final (a1, b1) = poly[(i + 1) % poly.length];
      final from = c + t * a0 + up * b0, to = c + t * a1 + up * b1;
      final along = (to - from)..normalize();
      if (along.cross(n).dot(m).abs() < 0.9985) continue;
      final q = [from, to, from + n * top, to + n * top];
      if (q.every((p) => (p - tri[0]).dot(m).abs() > 0.002)) continue;
      // (Somewhere beside each other, not only in line.)
      final wide = [for (final p in tri) (p - from).dot(along)];
      if (wide.reduce(math.max) > 0 &&
          wide.reduce(math.min) < (to - from).length) {
        return true;
      }
    }
    return false;
  }

  for (var j = 0; j + 1 < rings.length; j++) {
    final a = rings[j], e = rings[j + 1];
    for (var k = 0; k < a.length; k++) {
      final m = (k + 1) % a.length;
      if (lies([a[k], a[m], e[m]]) || lies([a[k], e[m], e[k]])) return true;
    }
  }
  return false;
}

/// The part of the convex outline [poly] below [top] (its second
/// coordinate), and which of its edges is the cut.
(List<(double, double)>, Set<int>) _below(
  List<(double, double)> poly,
  double top,
) {
  final out = <(double, double)>[], cut = <int>{};
  for (final (i, (a0, b0)) in poly.indexed) {
    final (a1, b1) = poly[(i + 1) % poly.length];
    if (b0 <= top) out.add((a0, b0));
    if ((b0 <= top) == (b1 <= top)) continue;
    // (Going up through it: the cut runs from here to where the outline
    // comes down again.)
    if (b0 <= top) cut.add(out.length);
    out.add((a0 + (a1 - a0) * (top - b0) / (b1 - b0), top));
  }
  return (out, cut);
}

/// How far along [n] from [q] the skin over [rings] is furthest out (null:
/// the line through [q] misses it).
double? _skinAt(List<List<Vector3>> rings, Vector3 q, Vector3 n) {
  double? best;
  void tri(Vector3 a, Vector3 b, Vector3 c) {
    final e1 = b - a, e2 = c - a;
    final h = n.cross(e2), det = e1.dot(h);
    if (det.abs() < 1e-14) return;
    final o = q - a;
    final v = o.dot(h) / det;
    if (v < -1e-6 || v > 1 + 1e-6) return;
    final g = o.cross(e1), w = n.dot(g) / det;
    if (w < -1e-6 || v + w > 1 + 1e-6) return;
    final d = e2.dot(g) / det;
    if (best == null || d > best!) best = d;
  }

  for (var j = 0; j + 1 < rings.length; j++) {
    final a = rings[j], c = rings[j + 1];
    for (var k = 0; k < a.length; k++) {
      final m = (k + 1) % a.length;
      tri(a[k], a[m], c[m]);
      tri(a[k], c[m], c[k]);
    }
  }
  return best;
}

/// Eyes on the ferrule's flat (its +x side).
void _brushFace(_Builder b, _BrushPlan p, double rTop) {
  final id = p.face.id;
  final k = p.ao['size'];
  // The ferrule's section half way up it.
  const u = 0.52;
  final e = u * u * (3 - 2 * u);
  final mx = rTop + (p.rootX - rTop) * e, my = rTop + (p.rootY - rTop) * e;
  final z = p.zTop + p.ferruleLen * u;
  final r = math.min(my * 1.16 * 0.44, p.ferruleLen * 0.4) * k;
  // (Seated on the ferrule where it is fattest under the eyes: a wound or
  // banded one stands further out than a crimped tube.)
  final fat = _ferruleFat(p, u, r / p.ferruleLen);
  final wx = mx * (fat + 0.02), wy = my * (fat + 0.02);
  // (On a fatter ferrule an eye's sides go as deep as on a crimped one:
  // where the ferrule narrows under it, no gap shows. A hair further on a
  // solid one, so that no line of light shows under the eye.)
  final foot =
      -math.min(mx, my) * (fat - 1.14) -
      (p.ferrule.id == 'clear' ? 0 : r * 0.08);
  // What an eye stands over: the ferrule, whose corners reach out past
  // that round section (a flat head's most), and the handle's end under a
  // big eye.
  final under = [
    _BrRing(
      z,
      mx * fat,
      my * fat,
      square: 1 + (p.def.square - 1) * e,
    ).points(8),
    if (z - r * 1.2 < p.zTop) _BrRing(z, rTop, rTop).points(8),
  ];
  final ey = math.max(wy * 0.48, r * 1.02);
  // (Where the section's surface is at y, and which way it looks.)
  (double, Vector3) on(double y) {
    final f = (y / wy).clamp(-0.92, 0.92);
    final x = wx * math.sqrt(1 - f * f);
    final n = Vector3(x / (wx * wx), y / (wy * wy), 0)..normalize();
    return (x, n);
  }

  List<(double, double)> disc(double rr, [int n = 8]) => [
    for (var i = 0; i < n; i++)
      (
        rr * math.cos((i + 0.5) * 2 * math.pi / n),
        rr * math.sin((i + 0.5) * 2 * math.pi / n),
      ),
  ];
  final glass =
      p.ferrule.id == 'clear' && b.pieces.any((q) => q.role == 'core');
  // The ferrule's skin, and a clear one's wires round it.
  final skin = [for (final ring in _ferruleRings(p, rTop)) ring.points(8)];
  final wires = [
    if (glass)
      for (final wire in _wireRings(p, rTop))
        [for (final ring in wire) ring.points(8)],
  ];
  double? skinAt(Vector3 q, Vector3 n, {bool wired = false}) {
    double? best;
    for (final skin in [skin, if (wired) ...wires]) {
      final d = _skinAt(skin, q, n);
      if (d != null && (best == null || d > best)) best = d;
    }
    return best;
  }

  // The foot of a wall standing on the ferrule from [from] to [to], along
  // [n]: it follows the skin, a corner more wherever that leaves the line
  // between two (not a wire, which runs in at one side and out at the
  // other). Where the skin is below [deepest], or there is none, the wall
  // ends at [foot] (and true): the two the same, or it would jump from one
  // to the other, a notch in an eye's side. A bump of the skin past the
  // wall's [top] leaves it next to no height there.
  List<(Vector3, bool)> feetOf(
    Vector3 from,
    Vector3 to,
    Vector3 n,
    double deepest,
    double foot,
    double top,
  ) {
    const steps = 16;
    Vector3 along(int q) => from + (to - from) * (q / steps);
    final depth = [
      for (var q = 0; q <= steps; q++)
        switch (skinAt(along(q), n)) {
          final d? when d > deepest => math.min(d, top - 0.0002),
          _ => foot,
        },
    ];
    final cuts = [0, steps];
    while (cuts.length < 5) {
      var worst = 0.0008, where = -1;
      for (var c = 0; c + 1 < cuts.length; c++) {
        final f0 = cuts[c], f1 = cuts[c + 1];
        for (var q = f0 + 1; q < f1; q++) {
          final line =
              depth[f0] + (depth[f1] - depth[f0]) * (q - f0) / (f1 - f0);
          final off = (depth[q] - line).abs();
          if (off > worst) {
            worst = off;
            where = q;
          }
        }
      }
      if (where < 0) break;
      cuts
        ..add(where)
        ..sort();
    }
    return [for (final q in cuts) (along(q) + n * depth[q], depth[q] == foot)];
  }

  b.cutNear(
    WeaponSlot.ferrule,
    [
      for (final s in const [-1.0, 1.0]) Vector3(on(s * ey).$1, s * ey, z),
    ],
    r * (glass ? 1.6 : 1.4),
    r * (glass ? 1.3 : 1.4),
    lift: (role) => switch (role) {
      'core' => null,
      'wire' => 0.012,
      _ => 0,
    },
  );
  for (final s in const [-1.0, 1.0]) {
    final (x, level) = on(s * ey);
    final t = Vector3(-level.y, level.x, 0);
    final c = Vector3(x, s * ey, z);
    // (Each layer stands at least [_faceStep] off the one under it,
    // however small the eye.)
    final low =
        _faceStep +
        [for (final section in under) _proudOf(section, c, level, t, r * 1.2)]
            .reduce(math.max);
    final rim0 = math.max(r * 0.14, low);
    final h0 = id == 'googly'
        ? math.max(r * 0.28, rim0 + _faceStep)
        : math.max(r * 0.28, low);
    // (That is what is under its middle: a small head's ferrule is fattest
    // at the handle, a big one's at the root, and rose through the eye at
    // that side, a bite out of it. Where the skin comes past the eye's face
    // anywhere under it, the eye leans with the slope, no more than it has
    // to; what is still past it then, it stands out over.)
    final face = id == 'googly' ? rim0 : h0;
    final outline = disc(id == 'googly' ? r * 1.2 : r);
    if (id == 'sleepy') {
      outline
        ..insert(4, (-r, 0))
        ..insert(0, (r, 0));
    }
    (Vector3, Vector3) leaning(double a) {
      final z = Vector3(0, 0, 1);
      return (
        level * math.cos(a) + z * math.sin(a),
        z * math.cos(a) - level * math.sin(a),
      );
    }

    double past(double a) {
      final (n, up) = leaning(a);
      return [
        for (final rings in [skin, ...wires])
          _skinPast(rings, c, t, up, n, outline),
      ].reduce(math.max);
    }

    // (Leaning, a side of the eye may come to lie along a face of the
    // ferrule, or of a wire: two layers in one plane, which flicker.)
    bool along(double a) {
      final (n, up) = leaning(a);
      return [skin, ...wires].any(
        (rings) => [
          r,
          if (id == 'googly') r * 1.2,
        ].any((r) => _alongSkin(rings, c, t, up, n, disc(r), face + r * 0.14)),
      );
    }

    var lean = 0.0, lift = 0.0;
    if (past(0) > face) {
      const step = math.pi / 180;
      final way = past(step) < past(-step) ? step : -step;
      var least = past(0);
      for (var i = 1; i <= 50 && least + _faceStep > face; i++) {
        final p = past(way * i);
        if (p >= least || along(way * i)) continue;
        least = p;
        lean = way * i;
      }
      lift = math.max(0, least + _faceStep - face);
    }
    final (n, upward) = lean == 0 ? (level, Vector3(0, 0, 1)) : leaning(lean);
    Vector3 at(double a, double bb, double dd) =>
        c + t * a + upward * bb + n * dd;
    final rim = rim0 + lift, h = h0 + lift;
    // An eye's own body: its sides down to the ferrule's skin and no
    // deeper (what ran on inside the ferrule would sort through it), closed
    // underneath where it reaches out past the ferrule.
    // ([open]: how much of its top another layer hides: left out, so what is
    // seen of it is a ring of small faces, each sorting where it is.)
    void body(
      List<(double, double)> poly,
      double top,
      int slot,
      double tone, {
      double open = 0,
    }) {
      final hangs = <Vector3>[];
      b.piece('prism', () {
        final inside = at(0, 0, top / 2);
        for (var i = 0; i < poly.length; i++) {
          final (a0, b0) = poly[i];
          final (a1, b1) = poly[(i + 1) % poly.length];
          final walk = feetOf(at(a0, b0, 0), at(a1, b1, 0), n, foot, foot, top);
          final feet = [for (final (p, _) in walk) p];
          for (final (p, free) in walk) {
            if (free && (hangs.isEmpty || (p - hangs.last).length > 1e-6)) {
              hangs.add(p);
            }
          }
          // (One face, its top edge whole: a corner in it that the cap has
          // not would leave a crack along the two.)
          b.face(
            [at(a0, b0, top), at(a1, b1, top), ...feet.reversed],
            slot,
            dented: true,
            inside: inside,
            tone: tone,
          );
          if (glass || walk.any((p) => p.$2)) continue;
          // (And its root on into the ferrule.)
          // (Its lower edge under every corner of the foot.)
          var down = r * 0.4;
          final l = feet.last - feet.first;
          final side = l - n * l.dot(n);
          for (final p in feet) {
            final o = p - feet.first;
            final u = o.dot(side) / side.length2;
            down = math.max(down, (l * u - o).dot(n) + r * 0.1);
          }
          b.face(
            [...feet, feet.last - n * down, feet.first - n * down],
            slot,
            dented: true,
            inside: inside,
            tone: tone,
          );
        }
        final inner = [for (final (a, bb) in poly) (a * open, bb * open)];
        for (var i = 0; i < (open > 0 ? poly.length : 1); i++) {
          final j = (i + 1) % poly.length;
          b.face(
            [
              for (final (a, bb)
                  in open > 0 ? [poly[i], poly[j], inner[j], inner[i]] : poly)
                at(a, bb, top),
            ],
            slot,
            inside: at(0, 0, 0),
            tone: tone,
          );
        }
        // Underneath, only what hangs out past the ferrule: a floor under
        // all of the eye would run through the skin.
        if (hangs.length > 2) {
          final seat = b._seatedOn;
          b._seatedOn = null;
          b.face(hangs, slot, inside: inside, tone: 0.8);
          b._seatedOn = seat;
        }
      });
    }

    // What the eye sorts out by, off the ferrule: the bigger the eye, the
    // further.
    final out = n * (r * 1.5);
    void base(void Function() f) =>
        b.tagged(WeaponSlot.brushFace, lift: (out, out.length), seatedOn: n, f);
    // A layer on the eye's face [under] out along it: sorted at that
    // face's own middle, [steps] out from it. (At its own middle a pupil
    // set to one side sorted behind the white it stands on, seen at a
    // slant.) [side]: a hair up (1) or down (-1), of two layers side by
    // side.
    void layer(
      String role,
      double under,
      int steps,
      void Function() f, {
      int side = 0,
      List<(double, double)> on = const [],
      Set<int> open = const {},
      int slot = 0,
      double root = 0,
      double drawn = 1,
      double tone = 0.5,
    }) {
      b.sortAt =
          at(0, 0, under) +
          out +
          n * (0.0176 * steps) +
          upward * (0.0005 * side);
      b.tagged(
        WeaponSlot.brushFace,
        role: role,
        lift: (n, 1e-9),
        seatedOn: n,
        () => b.piece('prism', () {
          f();
          b.sortAt = b.sortAt! - n * (0.0186 + root / 0.6);
          final inside = at(
            on.fold(0.0, (v, q) => v + q.$1) / on.length,
            on.fold(0.0, (v, q) => v + q.$2) / on.length,
            under,
          );
          for (var i = 0; i < on.length; i++) {
            if (open.contains(i)) continue;
            final (a0, b0) = on[i];
            final (a1, b1) = on[(i + 1) % on.length];
            b.face(
              [
                at(a0, b0, under),
                at(a1, b1, under),
                at(a1 * drawn, b1 * drawn, under - root),
                at(a0 * drawn, b0 * drawn, under - root),
              ],
              slot,
              inside: inside,
              tone: tone,
            );
          }
        }),
      );
      b.sortAt = null;
    }

    // The white, then the pupil on it (a googly eye's looks down and in;
    // a sleepy one is half a lid).
    if (id == 'googly') {
      // (A googly eye's rim, in the brush's accent colour; the white
      // stands on it.)
      base(() => body(disc(r * 1.2), rim, _second, 0.4, open: 0.82));
      layer(
        'white',
        rim,
        1,
        on: disc(r),
        root: rim * 0.6,
        // (On a tiny eye it would lie against the rim's own side: drawn in.)
        drawn: r * 0.18 < 0.001 ? 0.7 : 1,
        slot: 6,
        tone: 0.2,
        () => b.prism(disc(r), rim, h, at, 6, tone: 0.2, capLo: false),
      );
    } else {
      // (A sleepy eye has a corner at each end of its lid: the lid's own lie
      // on them, and no crack shows between the two.)
      final round = disc(r);
      final eye = id == 'sleepy'
          ? [(r, 0.0), ...round.take(4), (-r, 0.0), ...round.skip(4)]
          : round;
      base(() => body(eye, h, 6, 0.2));
    }
    final (pr, pa, pb) = switch (id) {
      'sleepy' => (r * 0.5, 0.0, -r * 0.2),
      'button' => (r * 0.34, 0.0, 0.0),
      _ => (r * 0.52, -s * r * 0.22, -r * 0.3),
    };
    final pupil = [for (final (a, c2) in disc(pr, 6)) (a + pa, c2 + pb)];
    // (Under a lid the pupil ends at the lid's edge, its side there left
    // out: whole, its top would lie in the lid's own.)
    final (seen, cut) = id == 'sleepy' ? _below(pupil, 0) : (pupil, <int>{});
    final proud = math.max(r * 0.1, _faceStep);
    layer(
      'pupil',
      h,
      id == 'googly' ? 2 : 1,
      side: id == 'sleepy' ? -1 : 0,
      on: seen,
      open: cut,
      slot: _black,
      root: id == 'googly' ? (h - rim) * 0.2 : h * 0.6,
      () => b.prism(
        seen,
        h,
        h + proud,
        at,
        _black,
        tone: 0.5,
        capLo: false,
        open: cut,
      ),
    );
    if (id == 'sleepy') {
      final lid = [
        (-r, 0.0),
        (r, 0.0),
        (r * 0.7, r * 0.72),
        (-r * 0.7, r * 0.72),
      ];
      layer(
        'lid',
        h,
        1,
        side: 1,
        on: lid,
        slot: _metal,
        tone: 0.45,
        root: h * 0.2,
        () => b.prism(
          lid,
          h,
          h + proud + math.max(proud * 0.4, _faceStep),
          at,
          _metal,
          tone: 0.45,
          capLo: false,
        ),
      );
    }
  }
  if (id == 'button') {
    final (x, n) = on(0);
    b.tagged(
      WeaponSlot.brushFace,
      role: 'nose',
      lift: (Vector3(1, 0, 0), 0.024),
      () {
        final q = Vector3(x, 0, z - r * 1.25);
        final d = math.max(skinAt(q, n, wired: true) ?? rTop - x, -mx * 0.8);
        // (A cut gem to the front; from its girdle straight down to the
        // skin, each corner to where the skin is: a ball's own back would
        // leave a slit between the two.)
        b._seatedOn = null;
        final c = q + n * (d + r * 0.2), g = r * 0.36;
        final ring = [
          Vector3(0, g, 0),
          Vector3(0, 0, g),
          Vector3(0, -g, 0),
          Vector3(0, 0, -g),
        ];
        b.piece('jewel', () {
          for (var k = 0; k < 4; k++) {
            final a = ring[k], e = ring[(k + 1) % 4];
            final feet = [
              for (final (p, _) in feetOf(c + a, c + e, n, -g * 2, -g, 0)) p,
            ];
            b.face(
              [c + a, c + e, c + n * g],
              _gem,
              inside: c,
              tone: k.isEven ? 0.1 : 0.45,
            );
            b.face(
              [c + a, c + e, ...feet.reversed],
              _gem,
              dented: true,
              inside: c,
              tone: k.isEven ? 0.55 : 0.9,
            );
          }
        });
      },
    );
  }
}

/// A charm at the ferrule's foot.
void _brushCharm(_Builder b, _BrushPlan p, double rTop, int own) {
  final k = p.co['size'];
  final z = p.zTop - 0.006;
  switch (p.charm.id) {
    case 'bead':
      // A cord off the handle's under side, a bead and a drop on it.
      final a = Vector3(0, -rTop * 0.9, z);
      final c = a + Vector3(0, -0.02 * k, -0.014 * k);
      b.rod(a, c, 0.0018, _second, tone: 0.4, caps: false);
      b.ball(c + Vector3(0, -0.007 * k, -0.004 * k), 0.008 * k, own);
      b.jewel(
        c + Vector3(0, -0.02 * k, -0.012 * k),
        Vector3(0, -0.009 * k, -0.005 * k),
        Vector3(0.005 * k, 0, 0),
        Vector3(0, 0.0026 * k, -0.0043 * k),
        _metal,
      );
    case 'cord':
      // A wrist cord: a long loop off the handle's under side.
      final rl = 0.05 * k;
      final c = Vector3(0, -rTop - rl * 0.9, z - rl * 0.35);
      b.bar(
        [
          for (var i = 0; i <= 8; i++)
            c +
                Vector3(
                  0,
                  rl * 0.95 * math.cos(i * math.pi / 4),
                  rl * 0.6 * math.sin(i * math.pi / 4),
                ),
        ],
        0.0024,
        own,
        sides: 4,
        tone: 0.4,
      );
    case 'flower':
      // A flower pinned to the handle's flat (+x): petals round a heart.
      final c = Vector3(rTop * 0.98, 0, z - 0.012 * k);
      final r = 0.011 * k;
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5;
        final d = Vector3(0, math.cos(a), math.sin(a));
        final s = Vector3(0, -math.sin(a), math.cos(a));
        b.jewel(
          c + d * (r * 0.95) + Vector3(r * 0.2, 0, 0),
          Vector3(r * 0.3, 0, 0),
          d * (r * 0.8),
          s * (r * 0.62),
          own,
        );
      }
      b.ball(c + Vector3(r * 0.42, 0, 0), r * 0.42, _metal);
  }
}

// ---- the painted face

/// The bristles at ([x] across, -1 to 1; [v] 0 their root, 1 their tip):
/// hairs along them, darker at the root, and the paint they carry from
/// its edge to the tip (the edge ragged hair by hair, [runs] of it run
/// further toward the root).
int _brushHairPaint(
  double x,
  double v,
  WeaponColors c,
  int hair,
  String load,
  double amount,
  int runs,
  int teeth,
) {
  final col = ((x + 1) * 32).floor().clamp(0, 63);
  final h = _hash(col, 7), h2 = _hash(col ~/ 2, 13), h3 = _hash(col ~/ 4, 29);
  var out = _rgb(hair);
  // Strands: most the hair's colour, some darker, some lit.
  if (h < 0.2) {
    out = _darker(out, 0.3);
  } else if (h < 0.42) {
    out = _darker(out, 0.12);
  } else if (h > 0.84) {
    out = _lighter(out, 0.28);
  }
  // Bound tight and dark at the root, loose and light at the tip.
  if (v < 0.1) {
    out = _darker(out, 0.34);
  } else if (v < 0.2) {
    out = _darker(out, 0.14);
  } else if (v > 0.9 && load == 'none') {
    out = _lighter(out, 0.14);
  }
  if (load == 'none') return out;
  // Where the paint begins on this hair.
  var edge = 1 - amount + (h2 - 0.5) * 0.14 + (h - 0.5) * 0.07;
  if (runs > 0) {
    // (Runs: a couple of hairs wide, spread across the head.)
    final cell = col ~/ 2;
    for (var r = 0; r < runs; r++) {
      final at = ((r + 0.5) / runs * 16 + _hash(r, 91) * 3).floor() % 16;
      if (cell % 16 == at) edge -= 0.16 + 0.2 * _hash(r, 57);
    }
  }
  if (v < edge) return out;
  int p;
  switch (load) {
    case 'twoTone':
      final mid = edge + (1 - edge) * 0.52 + (h3 - 0.5) * 0.12;
      p = v > mid ? _rgb(c.second) : _rgb(c.gem);
    case 'rainbow':
      // Streaks along the hairs, each clump its own colour, changing
      // once or twice on the way to the tip.
      final k =
          (col ~/ 4 * 3 + (v * 2.4 + h3 * 2).floor() + (h > 0.7 ? 1 : 0)) %
          brushRainbow.length;
      p = _rgb(brushRainbow[k]);
      // (Under the rainbow, where it soaks into the hair: the brush's own
      // paint, the colourway's.)
      if (v - edge < 0.05) return _rgb(c.gem);
    default:
      p = _rgb(c.gem);
  }
  // Wet: dark where it soaks into the hair, a gloss down a few strands.
  if (v - edge < 0.05) {
    p = _darker(p, 0.28);
  } else if (h > 0.86) {
    p = _lighter(p, 0.4);
  } else if (h < 0.14) {
    p = _darker(p, 0.2);
  }
  return p;
}

/// A carved handle's pattern at ([x] round it, -1 to 1; [v] 0 to 1 along
/// a carved length): cut lines in a darker tone of the handle's own
/// colour, their edges picked out in the fittings' colour.
int _brushCarvePaint(double x, double v, int wood, int trim, int motif) {
  final base = _rgb(wood);
  final cut = _darker(base, 0.45), gilt = _rgb(trim);
  // (Round the handle and back: 4 repeats each way.)
  final u = x + 1;
  double fr(double a) => a - a.floorToDouble();
  switch (motif) {
    case 1:
      // Waves: rows of crests.
      final row = (v * 2).floor();
      final w = fr(u + (row.isOdd ? 0.5 : 0));
      final y = fr(v * 2);
      final crest = 0.5 + 0.38 * math.sin(w * math.pi);
      if ((y - crest).abs() < 0.13) return gilt;
      if (y < crest) return cut;
      return base;
    case 2:
      // A ribbon wound round it.
      final w = fr(u * 0.5 + v);
      if (w < 0.07 || (w > 0.3 && w < 0.37)) return cut;
      if (w >= 0.07 && w <= 0.3) return gilt;
      return base;
    case 3:
      // A lattice of crossed cuts, a stud in each diamond.
      final a = fr(u + v * 1.5), c = fr(u - v * 1.5);
      if (a < 0.14 || c < 0.14) return cut;
      if ((a - 0.57).abs() < 0.12 && (c - 0.57).abs() < 0.12) return gilt;
      return base;
    default:
      // Scales, row over row.
      final row = (v * 3).floor();
      final w = fr(u + (row.isOdd ? 0.5 : 0)) - 0.5;
      final y = fr(v * 3);
      final rim = 1 - (w * 2) * (w * 2);
      if ((y - rim * 0.9).abs() < 0.14) return gilt;
      if (y > rim * 0.9) return cut;
      return base;
  }
}

// ---- what a game needs to know of a brush

/// How a brush is held: a hand brush (a dagger's moves), a sword-length
/// brush (a sword's), a staff brush (a sword's two-handed moves; the
/// second hand at [BrushInfo.secondGrip]).
enum BrushSize { dagger, sword, staff }

/// What a game paints with: where the bristles are and what they leave.
class BrushInfo {
  const BrushInfo({
    required this.size,
    required this.length,
    required this.tip,
    required this.root,
    required this.headWidth,
    required this.headThickness,
    required this.headLength,
    required this.gripRadius,
    required this.handleEnd,
    required this.secondGrip,
    required this.load,
    required this.colours,
    required this.amount,
    required this.stroke,
  });
  final BrushSize size;

  /// From the handle's end to the bristles' tip (metres, for Juno).
  final double length;

  /// The bristles' tip and the middle of their root, from the grip (the
  /// brush along +z).
  final Vector3 tip, root;

  /// The bristles at their widest (y) and thickest (x), and their
  /// length: a stroke is as wide as [headWidth] with the brush's flat
  /// to the wall, as [headThickness] on its edge.
  final double headWidth, headThickness, headLength;

  /// The handle's radius in the fist, and where its end is (z, below the
  /// grip).
  final double gripRadius, handleEnd;

  /// Where a second hand goes (z, above the grip; null: one hand only).
  final double? secondGrip;

  /// The paint: 'none', 'dipped', 'twoTone' or 'rainbow', its colours
  /// (ARGB; none: empty) and how much of the bristles it covers.
  final String load;
  final List<int> colours;
  final double amount;

  /// The stroke its head leaves (a paint mark's id, paint_marks.dart).
  final String stroke;

  Map<String, Object?> toJson() => {
    'sizeClass': size.name,
    'moveSet': size == BrushSize.staff ? 'sword (two-handed)' : 'sword',
    'length': _r4(length),
    'tip': [_r4(tip.x), _r4(tip.y), _r4(tip.z)],
    'root': [_r4(root.x), _r4(root.y), _r4(root.z)],
    'headWidth': _r4(headWidth),
    'headThickness': _r4(headThickness),
    'headLength': _r4(headLength),
    'gripRadius': _r4(gripRadius),
    'handleEnd': _r4(handleEnd),
    if (secondGrip != null) 'secondGrip': _r4(secondGrip!),
    'paint': {
      'load': load,
      'colours': [
        for (final c in colours)
          '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
      ],
      'ramp': switch (load) {
        'rainbow' => 'rainbow',
        'twoTone' => 'twoTone',
        'none' => 'none',
        _ => 'solid',
      },
      'amount': _r4(amount),
    },
    'stroke': stroke,
    'strokeWidth': _r4(headWidth),
    // (The marks it leaves: paint_marks.json has each one's data.)
    'marks': brushStrokes[stroke],
  };
}

double _r4(double v) => (v * 1e4).round() / 1e4;

/// What [d] paints with (null: not a brush).
BrushInfo? brushInfo(WeaponDesign d) {
  final t = weaponType(d.type);
  if (t == null || t.kind != WeaponKind.brush) return null;
  final n = d.normalized;
  final p = _BrushPlan(n);
  final colors = t.colourway(n.colourway);
  final zb = _zoneBuild(n, colors);
  final all = _withColours(colors, null, zb.custom);
  int paint(int own) => _slotColor(all, zb.remap['paint']?[own] ?? own);
  final total = p.reach;
  final (wy, wx) = p.spread;
  final load = p.paint.id;
  final size = total < 0.45
      ? BrushSize.dagger
      : total < 1.05
      ? BrushSize.sword
      : BrushSize.staff;
  return BrushInfo(
    size: size,
    length: total,
    tip: p.tip,
    root: Vector3(0, 0, p.zRoot),
    headWidth: wy,
    headThickness: wx,
    headLength: p.headLen,
    gripRadius: p.rAt(0),
    handleEnd: p.zEnd,
    secondGrip: size == BrushSize.staff
        ? brushSecondGrip(p.zTop - p.zEnd, p.back)
        : null,
    load: load,
    colours: switch (load) {
      'dipped' => [paint(_gem)],
      'twoTone' => [paint(_gem), paint(_second)],
      'rainbow' => brushRainbow,
      _ => const [],
    },
    amount: load == 'none' ? 0 : p.po['amount'],
    stroke: p.def.mark,
  );
}

final _brushMeshes = Expando<BrushInfo>();

/// What the brush built as [mesh] (a [WeaponModel]'s own mesh) paints
/// with: its tip and its second hand's place for the moves that paint
/// with it, read off the very mesh in the fist (null: not a brush's).
BrushInfo? brushOfMesh(Mesh mesh) => _brushMeshes[mesh];

/// How far below the handle's own end its end piece reaches.
double _endReach(_BrushPlan p) {
  final r = p.rAt(p.zEnd), k = p.eo['size'];
  return switch (p.end.id) {
    'spike' => r * 5.5 * k + 0.012,
    'cap' => 0.016 * k + r * 1.28 * math.sqrt(k) * 0.75,
    'loop' => r * 0.5 + 0.02 * k * 1.92,
    'tassel' => r * 0.5 + 0.103 * k,
    _ => r * 0.9,
  };
}
