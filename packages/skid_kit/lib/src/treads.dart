/// Every tyre tread the creators draw, as a small map: what touches the
/// road ('#'), what is cut away (a groove, '.') and the thin cuts in
/// the rubber (sipes, ':'). The Car Creator's and the Vehicle Creator's
/// tyres are painted from these maps (or, for the treads they had
/// before, match them pixel for pixel: tested), and the skid marks
/// (marks.dart) are drawn from them, so a tyre's mark is its own tread.
///
/// A map is read as the tread is seen standing in front of the tyre:
/// each line one step round the tyre (the way it rolls: line 0 first),
/// each character one step across it (character 0 at the tyre's outer
/// shoulder). Every map is [TreadPattern.across] wide and
/// [TreadPattern.along] lines long, and repeats round the tyre.
library;

/// One tread pattern.
class TreadPattern {
  const TreadPattern(
    this.id,
    this.label,
    this.note,
    this.lines, {
    this.carTyres = const [],
    this.vehicleTreads = const [],
  });

  /// Its id (what the exports call it) and its name.
  final String id, label;

  /// What it is, in a few words.
  final String note;

  /// The map: [along] lines of [across] characters.
  final List<String> lines;

  /// The Car Creator's tyres (car_kit `TyreKind` names) and the Vehicle
  /// Creator's treads (vehicle_kit's `tread` slot) that have it.
  final List<String> carTyres, vehicleTreads;

  /// The map's size: steps across the tyre, lines round it.
  static const across = 16, along = 8;

  /// What is at line [line] (round the tyre, wrapping), step [step]
  /// across: [TreadCell.rubber], [TreadCell.sipe] or [TreadCell.groove].
  TreadCell at(int line, int step) {
    final l = lines[line % along];
    return switch (l.codeUnitAt(step.clamp(0, across - 1))) {
      0x2E => TreadCell.groove, // '.'
      0x3A => TreadCell.sipe, // ':'
      _ => TreadCell.rubber,
    };
  }

  /// How much of each step across touches the road, all the way round
  /// (0 a groove running round the tyre, 1 solid rubber): the stripes a
  /// locked or sliding tyre leaves.
  List<double> get ribs => [
    for (var s = 0; s < across; s++)
      [for (var l = 0; l < along; l++) at(l, s).contact]
              .fold(0.0, (a, b) => a + b) /
          along,
  ];

  /// How much of the whole tread touches the road.
  double get contact => ribs.fold(0.0, (a, b) => a + b) / across;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'note': note,
    'map': lines,
    'contact': (contact * 100).round() / 100,
    if (carTyres.isNotEmpty) 'carTyres': carTyres,
    if (vehicleTreads.isNotEmpty) 'vehicleTreads': vehicleTreads,
  };
}

/// What a tread is made of at one spot.
enum TreadCell {
  rubber(1),
  sipe(0.55),
  groove(0);

  const TreadCell(this.contact);

  /// How much of it touches the road.
  final double contact;
}

/// Every tread, the creators' own first, then the newer ones (the owner's
/// kei van and truck tyre references: rib, touring, asymmetric,
/// directional, all-terrain, mud lug).
const treadPatterns = <TreadPattern>[
  // The Car Creator's street tyre (also its white wall and stretched
  // tyres): two grooves round it, slots across the shoulders, a sipe
  // stepping across the middle rib.
  TreadPattern(
    'street',
    'Street',
    'Two grooves round it, slotted shoulders',
    [
      '...##.##:#.##...',
      '#####.#:##.#####',
      '#####.:###.#####',
      '#####.####.#####',
      '...##.####.##...',
      '#####.####.#####',
      '#####.####.#####',
      '#####.###:.#####',
    ],
    carTyres: ['street', 'whitewall', 'stretched'],
  ),
  TreadPattern(
    'slick',
    'Slick',
    'Smooth, no tread',
    [
      '################',
      '################',
      '################',
      '################',
      '################',
      '################',
      '################',
      '################',
    ],
    carTyres: ['slick'],
    vehicleTreads: ['slick'],
  ),
  // The Car Creator's chunky off-road tyre: big blocks in two rows,
  // staggered, deep grooves round them.
  TreadPattern(
    'chunky',
    'Chunky off-road',
    'Big staggered blocks, deep grooves',
    [
      '.######..######.',
      '.######..######.',
      '.######.........',
      '.######.........',
      '................',
      '................',
      '.........######.',
      '.........######.',
    ],
    carTyres: ['offroad'],
  ),
  // The Vehicle Creator's street tread.
  TreadPattern(
    'twinGroove',
    'Twin groove',
    'Two grooves round it, a slot across both shoulders',
    [
      '#####.####.#####',
      '#####.####.#####',
      '#####.####.#####',
      '#####.####.#####',
      '#####.####.#####',
      '....#.####.#....',
      '#####.####.#####',
      '#####.####.#####',
    ],
    vehicleTreads: ['street'],
  ),
  // The Vehicle Creator's off-road blocks.
  TreadPattern(
    'barBlock',
    'Bar blocks',
    'Bars across, split down the middle',
    [
      '................',
      '#######..#######',
      '#######..#######',
      '................',
      '#######..#######',
      '................',
      '#######..#######',
      '#######..#######',
    ],
    vehicleTreads: ['block'],
  ),
  // The Vehicle Creator's paddles (sand and water).
  TreadPattern(
    'paddle',
    'Paddles',
    'Bars right across, wide gaps',
    [
      '#..............#',
      '################',
      '################',
      '#..............#',
      '################',
      '#..............#',
      '#..............#',
      '################',
    ],
    vehicleTreads: ['paddle'],
  ),
  // New (the owner's references, 2026-12-21). A kei van or truck tyre:
  // four ribs, three straight grooves, little slots into the shoulders.
  TreadPattern(
    'keiVan',
    'Kei van rib',
    'Four ribs, three straight grooves, slotted shoulders',
    [
      '..:.###..###.:..',
      '###.###..###.###',
      '###.:##..##:.###',
      '###.###..###.###',
      '..:.###..###.:..',
      '###.###..###.###',
      '###.##:..:##.###',
      '###.###..###.###',
    ],
    carTyres: ['keiVan'],
    vehicleTreads: ['keiVan'],
  ),
  // A symmetrical touring tyre: shoulder blocks cut right across, two
  // inner ribs with slanted sipes, three grooves round it.
  TreadPattern(
    'touring',
    'Touring',
    'Symmetrical: shoulder blocks, slanted sipes, three grooves',
    [
      '.....##..##.....',
      '####.:#..#:.####',
      '##:#.#:..:#.#:##',
      '####.##..##.####',
      '.....##..##.....',
      '####.:#..#:.####',
      '##:#.#:..:#.#:##',
      '####.##..##.####',
    ],
    carTyres: ['touring'],
    vehicleTreads: ['touring'],
  ),
  // Asymmetric: the outer half solid (for corners), the inner half small
  // blocks and sipes (for water).
  TreadPattern(
    'asymmetric',
    'Asymmetric',
    'Solid outer half, small blocks and sipes inside',
    [
      '..:.###.:#....:.',
      '###.###.##.##.##',
      '###.###.:#.##.:.',
      '###.###.##.##.##',
      '###.###.:#....:.',
      '###.###.##.##.##',
      '###.###.:#.##.:.',
      '###.###.##.##.##',
    ],
    carTyres: ['asymmetric'],
    vehicleTreads: ['asymmetric'],
  ),
  // Directional: V grooves sweeping back from a solid centre rib.
  TreadPattern(
    'directional',
    'Directional',
    'V grooves sweeping back from the middle',
    [
      '#####..##..#####',
      '####..####..####',
      '###..######..###',
      '##..########..##',
      '#..##########..#',
      '..############..',
      '.##############.',
      '################',
    ],
    carTyres: ['directional'],
    vehicleTreads: ['directional'],
  ),
  // All-terrain (a kei truck's): rows of blocks, each row stepped from
  // the next, a zigzag groove down the middle, sipes in the blocks.
  TreadPattern(
    'allTerrain',
    'All-terrain',
    'Stepped blocks, zigzag middle groove, sipes',
    [
      '#:#.###.####.###',
      '###.....####....',
      '###.###.#:##.###',
      '....###......###',
      '###.####.###.#:#',
      '###......###....',
      '###.#:##.###.###',
      '....####.....###',
    ],
    carTyres: ['allTerrain'],
    vehicleTreads: ['allTerrain'],
  ),
  // Mud lugs (an ATV's): long slanted lugs from each side in turn, a
  // short one opposite, wide open gaps.
  TreadPattern(
    'mudLug',
    'Mud lug',
    'Long slanted lugs from each side in turn, wide gaps',
    [
      '########....####',
      '#########...####',
      '.#########...###',
      '................',
      '####....########',
      '####...#########',
      '###...#########.',
      '................',
    ],
    carTyres: ['mudLug'],
    vehicleTreads: ['mudLug'],
  ),
];

/// The tread called [id] (the street tread if there is none).
TreadPattern treadById(String id) =>
    treadPatterns.where((t) => t.id == id).firstOrNull ?? treadPatterns.first;

/// The tread of the Car Creator's tyre [tyre] (car_kit's `TyreKind`
/// name).
TreadPattern treadOfCarTyre(String tyre) =>
    treadPatterns.where((t) => t.carTyres.contains(tyre)).firstOrNull ??
    treadPatterns.first;

/// The tread of the Vehicle Creator's tread choice [tread].
TreadPattern treadOfVehicleTread(String tread) =>
    treadPatterns.where((t) => t.vehicleTreads.contains(tread)).firstOrNull ??
    treadPatterns.first;

/// The treads added after the creators' first ones (the ones painted
/// from their maps; the older ones keep their own painters).
const newTreadIds = [
  'keiVan',
  'touring',
  'asymmetric',
  'directional',
  'allTerrain',
  'mudLug',
];
