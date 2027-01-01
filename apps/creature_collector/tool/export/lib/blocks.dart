/// The pieces a town is put together from: each house with its path,
/// yard and what stands by it, each stretch of street, the lake's edge,
/// each run of woods, the tall grass. A [TownBlock] knows nothing of
/// where it goes: everything in it is in metres from its own anchor (a
/// house's is the middle of its front, by the door), so another town
/// takes the ones it wants and sets them down where it wants them
/// ([SetDown]). Whole blocks only: no creator piece is cut or stretched.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

/// A way people walk: its middle line, what it is laid in, how wide.
class TownWay {
  const TownWay(this.id, this.ground, this.wide, this.line);
  final String id, ground;
  final double wide;
  final List<(double, double)> line;

  TownWay moved(double x, double z) => TownWay(id, ground, wide, [
    for (final (px, pz) in line) (px + x, pz + z),
  ]);

  /// How far ([x], [z]) is from its edge (below 0: on it).
  double outside(double x, double z) {
    var best = double.infinity;
    for (var i = 0; i + 1 < line.length; i++) {
      final (ax, az) = line[i];
      final (bx, bz) = line[i + 1];
      final lx = bx - ax, lz = bz - az;
      final f = (((x - ax) * lx + (z - az) * lz) / (lx * lx + lz * lz)).clamp(
        0.0,
        1.0,
      );
      final ex = x - ax - lx * f, ez = z - az - lz * f;
      best = math.min(best, math.sqrt(ex * ex + ez * ez));
    }
    return best - wide / 2;
  }
}

/// A bent line through [p], for a way that has no corners.
List<(double, double)> smoothWay(List<(double, double)> p) {
  final q = [p.first, ...p, p.last];
  double at(double a, double b, double c, double e, double t) =>
      .5 *
      (2 * b +
          (c - a) * t +
          (2 * a - 5 * b + 4 * c - e) * t * t +
          (3 * b - a - 3 * c + e) * t * t * t);
  return [
    for (var i = 1; i + 2 < q.length; i++)
      for (final t in const [0.0, 0.5])
        (
          at(q[i - 1].$1, q[i].$1, q[i + 1].$1, q[i + 2].$1, t),
          at(q[i - 1].$2, q[i].$2, q[i + 1].$2, q[i + 2].$2, t),
        ),
    p.last,
  ];
}

const _stone = 'wlCobbles', _dirt = 'phDirt';

/// A thing of the catalogue in a block, its middle at ([x], [z]).
class BlockThing {
  /// It must stand just there, turned so.
  const BlockThing(
    this.type,
    this.x,
    this.z, {
    this.turn = 0,
    this.colours,
    this.dry = 0.3,
  }) : spread = 0,
       must = true;

  /// It grows about there, within [spread] m, if there is room.
  const BlockThing.about(this.type, this.x, this.z, [this.spread = 0.5])
    : turn = null,
      colours = null,
      dry = 0.6,
      must = false;
  final String type;
  final double x, z, spread;

  /// How far from water it stays (m; far below 0: it may stand in it).
  final double dry;
  final int? turn;
  final String? colours;
  final bool must;
}

/// A named, reusable piece of a town.
class TownBlock {
  const TownBlock(
    this.id, {
    this.building,
    this.wide = 0,
    this.deep = 0,
    this.facing = BuildingFacing.front,
    this.yard,
    this.ways = const [],
    this.square = 0,
    this.lake,
    this.woods = const [],
    this.rise,
    this.grass,
    this.things = const [],
  });
  final String id;

  /// Its building, [wide] by [deep] m, running back from the anchor.
  final AreaBuilding? building;
  final double wide, deep;
  final BuildingFacing facing;

  /// The fence round the building, and how far out it stands.
  final (FenceKind, double)? yard;
  final List<TownWay> ways;

  /// A cobbled round this far from the anchor (m).
  final double square;

  /// A lake: its middle, its width and length.
  final (double, double, double, double)? lake;

  /// A line of woods, drawn so that the town is on its right.
  final List<(double, double)> woods;

  /// Ground raised about a point: where, and how far round.
  final (double, double, double)? rise;

  /// Tall grass along the block's first way, from one z to another.
  final (double, double)? grass;
  final List<BlockThing> things;
}

/// [block] with its anchor at ([x], [z]) of a town's plan.
class SetDown {
  const SetDown(this.block, this.x, this.z, {this.dice, this.throws = (0, 0)});
  final TownBlock block;
  final double x, z;

  /// A block that takes another's place in a town already laid out has
  /// its own dice (this seed), and the town's are moved on by the steps the
  /// old one took ([throws]: laying its ways, then growing its things; a
  /// whole number is one step, a fraction two):
  /// everything else in the town stays exactly where it was.
  final int? dice;
  final (int, int) throws;

  Iterable<TownWay> get ways => block.ways.map((w) => w.moved(x, z));
  List<(double, double)> get woods => [
    for (final (px, pz) in block.woods) (px + x, pz + z),
  ];
}

/// Whether [p] is on the building's front, on the floor [low] to [high] m.
bool _front(BuildingPane p, double low, double high) =>
    p.out.z > 0.7 && p.at.y > low && p.at.y < high;

/// [b] with its windows in [looks], [share] of them lit; [pick] gives
/// some their own (null: as the rest).
AreaBuilding _windows(
  AreaBuilding b,
  List<WindowLook> looks, {
  double share = 0.75,
  int cloth = 0xFFB9A88C,
  WindowPick? Function(BuildingPane p)? pick,
}) {
  final w = BuildingWindows(looks: looks, share: share, cloth: cloth);
  final next = b.copyWith(windows: w);
  if (pick == null) return next;
  var out = w;
  for (final p in buildingPanes(next)) {
    if (pick(p) case final c?) out = out.withPick(p.n, c);
  }
  return next.copyWith(windows: out);
}

AreaBuilding _wing({
  required int width,
  required int depth,
  int floors = 1,
  double storey = 3,
  BuildingForm form = BuildingForm.box,
  GroundFloor ground = GroundFloor.plain,
  UpperFloors upper = UpperFloors.windows,
  BuildingRoof roof = BuildingRoof.pitched,
  RoofFinish roofFinish = RoofFinish.standard,
  WallFinish wall = WallFinish.stucco,
  required int colour,
  required int roofColour,
  int trim = 0xFFB0A894,
  int accent = 0xFF3A4440,
  bool timbered = false,
  bool clutter = false,
  bool arches = false,
  bool lit = false,
}) => AreaBuilding(
  id: '',
  x: 0,
  z: 0,
  width: width,
  depth: depth,
  floors: floors,
  storey: storey,
  form: form,
  ground: ground,
  upper: upper,
  roof: roof,
  roofFinish: roofFinish,
  wall: wall,
  wallColour: colour,
  roofColour: roofColour,
  trim: trim,
  accent: accent,
  timbered: timbered,
  clutter: clutter,
  arches: arches,
  lit: lit,
  sign: false,
);

/// Your house: timber-framed, a lean kitchen at its side.
final homeBlock = TownBlock(
  'home',
  building: _windows(
    BuildingType.inn
        .make('', 0, 0)
        .copyWith(clutter: false, sign: false)
        .copyWith(
          wallColour: () => 0xFFB4A88C,
          roofColour: 0xFF4C3A38,
          accent: 0xFF6A2E2A,
          lit: true,
          // (Its inside: insides.dart.)
          rooms: const {'door': 'Your house'},
          wings: [
            BuildingWing(
              side: WingSide.right,
              back: 0,
              along: 7,
              part: _windows(
                _wing(
                  width: 8,
                  depth: 6,
                  colour: 0xFFA89C82,
                  roofColour: 0xFF4C3A38,
                  roof: BuildingRoof.shed,
                  roofFinish: RoofFinish.shingle,
                ),
                const [WindowLook.curtains],
                share: 1,
                cloth: 0xFFB08A6A,
              ),
            ),
          ],
        ),
    const [
      WindowLook.curtains,
      WindowLook.glow,
      WindowLook.curtains,
      WindowLook.glass,
    ],
    share: 0.8,
    cloth: 0xFF9A6A50,
  ),
  wide: 9,
  deep: 10,
  facing: BuildingFacing.back,
  yard: (FenceKind.picket, 2),
  ways: const [
    TownWay('homePath', _dirt, 1.5, [(0, -6), (0, 0)]),
  ],
  things: const [
    BlockThing.about('ntBushRound', -3.2, -0.8),
    BlockThing.about('ntBushRound', 3.2, -0.8),
    BlockThing.about('ntdPineBroad', -8, 10, 1),
    BlockThing.about('ntdGrassKnee', 7, 5, 2),
  ],
);

/// The rival's: tall and thin, with a round tower.
final rivalBlock = TownBlock(
  'rival',
  building: _windows(
    BuildingType.house
        .make('', 0, 0)
        .copyWith(clutter: false, sign: false)
        .copyWith(
          floors: 3,
          storey: 2.9,
          wall: WallFinish.boards,
          wallColour: () => 0xFF6E6456,
          trim: 0xFFA09680,
          accent: 0xFF34483C,
          roofColour: 0xFF38303A,
          arches: true,
          lit: true,
          rooms: const {'door': "Your rival's house"},
          wings: [
            BuildingWing(
              side: WingSide.left,
              along: 5,
              part: _windows(
                _wing(
                  width: 8,
                  depth: 8,
                  floors: 4,
                  form: BuildingForm.tower,
                  colour: 0xFF7A7060,
                  roofColour: 0xFF38303A,
                ),
                const [WindowLook.curtains, WindowLook.dirty],
                share: 0,
                cloth: 0xFF5A4A58,
              ),
            ),
          ],
        ),
    const [WindowLook.curtains, WindowLook.dirty],
    share: 0,
    cloth: 0xFF5A4A58,
    // (Dark, but for one by the door: boarded, a light behind.)
    pick: (p) => _front(p, 0, 2.9)
        ? WindowPick(
            look: p.at.x > 0 ? WindowLook.glow : null,
            lit: p.at.x > 0,
            boards: true,
          )
        : null,
  ),
  wide: 7.5,
  deep: 9,
  facing: BuildingFacing.back,
  ways: const [
    TownWay('rivalPath', _dirt, 1.5, [(0, -3.2), (0, 0)]),
  ],
  things: const [
    BlockThing.about('ntBushWide', 4.3, -0.8),
    BlockThing.about('ntFern', -4.3, -1),
    BlockThing.about('ntdDeadClaw', -10.5, 5, 1.5),
    BlockThing.about('ntdPineTall', -10.5, 10, 1),
    BlockThing.about('ntdPineLean', -8.5, 13, 1),
    BlockThing.about('ntdPineBroad', 8.5, 10, 1),
    BlockThing.about('ntdPineTall', 10.5, 7, 1),
    BlockThing.about('ntdGrassKnee', 8.1, 4.5, 2),
  ],
);

/// The lab: old domes gone green, joined up, on a rise.
final labBlock = TownBlock(
  'lab',
  building: _windows(
    BuildingType.domeComplex
        .make('', 0, 0)
        .copyWith(clutter: false, sign: false)
        .copyWith(
          wallColour: () => 0xFF9CA29A,
          roofColour: 0xFF3E5A50,
          trim: 0xFF56605C,
          accent: 0xFF2C423C,
          clutter: true,
          lit: true,
          rooms: const {'door': 'The laboratory'},
          wings: [
            BuildingWing(
              side: WingSide.left,
              along: 4,
              part: _windows(
                _wing(
                  width: 12,
                  depth: 10,
                  form: BuildingForm.rounded,
                  upper: UpperFloors.bands,
                  roof: BuildingRoof.round,
                  colour: 0xFF949A92,
                  roofColour: 0xFF3E5A50,
                ),
                const [WindowLook.blinds],
                share: 0.6,
                cloth: 0xFF8E9A94,
              ),
            ),
            BuildingWing(
              side: WingSide.right,
              along: 4,
              part: _windows(
                _wing(
                  width: 12,
                  depth: 12,
                  form: BuildingForm.dome,
                  colour: 0xFF949A92,
                  roofColour: 0xFF3E5A50,
                  clutter: true,
                ),
                const [WindowLook.blinds, WindowLook.dirty],
                share: 0.6,
                cloth: 0xFF8E9A94,
              ),
            ),
          ],
        ),
    const [WindowLook.blinds, WindowLook.glass, WindowLook.blinds],
    share: 0.7,
    cloth: 0xFF8E9A94,
  ),
  wide: 12,
  deep: 12,
  yard: (FenceKind.metal, 2.5),
  rise: (2, -8, 15),
  ways: const [
    TownWay('labPath', _dirt, 2, [(-10, 20), (-6, 15), (-1, 9), (0, 2)]),
  ],
  things: const [
    BlockThing('sfLampPost', -4, 8, colours: 'iron'),
    BlockThing('wcDrum', 6.5, -16),
    BlockThing('wcDrum', 7.8, -16),
    BlockThing.about('ntdPineTall', 12, 9, 1.5),
    BlockThing.about('ntdDeadForked', 8, 13, 1.5),
    BlockThing.about('ntdDeadForked', -15, 1, 2),
    BlockThing.about('ntdPineTall', -19, -1, 1),
  ],
);

/// A low thatched cottage, everything on it round, its front to the way.
AreaBuilding _cottage({
  required String room,
  required int wall,
  required int roof,
  required int trim,
  required int door,
  required List<WindowLook> looks,
  required int cloth,
  required double share,
}) => _windows(
  BuildingType.adobe
      .make('', 0, 0)
      .copyWith(clutter: false, sign: false)
      .copyWith(
        form: BuildingForm.rounded,
        floors: 1,
        storey: 3,
        wall: WallFinish.cob,
        wallColour: () => wall,
        roof: BuildingRoof.overhang,
        roofColour: roof,
        trim: trim,
        accent: door,
        beams: false,
        arches: true,
        lit: true,
        rooms: {'door': room},
      ),
  looks,
  share: share,
  cloth: cloth,
);

/// The old couple's cottage.
final coupleBlock = TownBlock(
  'couple',
  building: _cottage(
    room: "The old couple's house",
    wall: 0xFFB8AC94,
    roof: 0xFF7A6A4A,
    trim: 0xFFD0C6AE,
    door: 0xFF4C5A62,
    looks: const [WindowLook.curtains, WindowLook.glow],
    cloth: 0xFFCFC4A6,
    share: 0.85,
  ),
  wide: 10,
  deep: 7,
  ways: const [
    TownWay('couplePath', _stone, 1.5, [(0, 7), (0, 0)]),
  ],
  things: const [
    BlockThing.about('gvGlowFlowers', -2.6, 1),
    BlockThing.about('gvGlowFlowers', 2.8, 1),
    BlockThing.about('gvGlowFlowers', 4, 0.8),
    BlockThing.about('ntFern', 6.4, -1.6),
  ],
);

/// A neighbour's: the same cottage in blue-grey plaster under dark thatch,
/// a rust-red door.
final neighbourBlock = TownBlock(
  'neighbour',
  building: _cottage(
    room: "The neighbour's house",
    wall: 0xFF7C8C92,
    roof: 0xFF4C4046,
    trim: 0xFFC2AE86,
    door: 0xFF84452C,
    looks: const [WindowLook.curtains, WindowLook.glass, WindowLook.glow],
    cloth: 0xFFA8764E,
    share: 0.5,
  ),
  wide: 10,
  deep: 7,
  ways: const [
    TownWay('neighbourPath', _stone, 1.5, [(0, 8), (0, 0)]),
  ],
  things: const [
    BlockThing.about('ntBushRound', -2.8, 1),
    BlockThing.about('ntFern', 2.6, 1),
    BlockThing.about('ntBushWide', 6.2, -2),
    BlockThing.about('ntdPineTall', -6, -13, 1),
    BlockThing.about('ntRockMossy', -11, -11, 1),
    BlockThing.about('ntdGrassKnee', -7.2, -5, 2),
    BlockThing.about('ntdGrassKnee', 4, -8.4, 2),
  ],
);

/// The gamer's: steel boxes stacked up crooked, rubbish nobody has moved.
final gamerBlock = TownBlock(
  'gamer',
  building: _windows(
    BuildingType.containers
        .make('', 0, 0)
        .copyWith(clutter: false, sign: false)
        .copyWith(
          wallColour: () => 0xFF5C5A66,
          trim: 0xFF787468,
          accent: 0xFF4A3A5E,
          acUnits: true,
          lit: true,
          rooms: const {'door': "The gamer's house"},
        ),
    const [WindowLook.dirty, WindowLook.blinds],
    share: 0,
    cloth: 0xFF6A6470,
    // (One light on, upstairs at the front: up all night.)
    pick: (p) => _front(p, 2.9, 5.8) && p.at.x > 0
        ? const WindowPick(look: WindowLook.blinds, lit: true)
        : null,
  ),
  wide: 8,
  deep: 4,
  ways: const [
    TownWay('gamerPath', _dirt, 1.5, [(0, 5), (0, 0)]),
  ],
  things: const [
    BlockThing('sfBinBags', 5, -0.4),
    BlockThing('sfBinBags', 5.2, -1.8, turn: 1),
    BlockThing('wcTyres', -5.2, -1),
    BlockThing.about('ntdDeadLean', -7.5, 1.5, 2),
    BlockThing.about('wlDryBush', -4.8, 1),
    BlockThing.about('wlDryBush', 4, -5.5),
  ],
);

/// The second town's shop, the game's first (none in the first town): the
/// corner store, rounded at its corners, the post box and its bins
/// beside it.
final storeBlock = TownBlock(
  'store',
  building: _windows(
    BuildingType.shop
        .make('', 0, 0)
        .copyWith(clutter: false, sign: false)
        .copyWith(
          form: BuildingForm.rounded,
          upper: UpperFloors.portholes,
          roof: BuildingRoof.round,
          wall: WallFinish.tiles,
          wallColour: () => 0xFF5E6E68,
          roofColour: 0xFF4A4648,
          trim: 0xFFB8AE94,
          accent: 0xFF6A2C2A,
          sign: true,
          lit: true,
          rooms: const {'door': 'The shop'},
        ),
    const [WindowLook.curtains, WindowLook.blinds],
    share: 0.5,
    cloth: 0xFF8C8070,
    // (The shop's own glass all lit.)
    pick: (p) =>
        p.at.y < 3 ? const WindowPick(look: WindowLook.glow, lit: true) : null,
  ),
  wide: 12,
  deep: 6.5,
  ways: const [
    TownWay('storePath', _stone, 3, [(1, 8), (1, 0)]),
  ],
  things: const [
    BlockThing('sfPostBox', -6.4, 1),
    BlockThing('sfBinSquare', -7.2, -2, turn: 1),
    BlockThing('sfBinBags', -7.2, -3.6),
    BlockThing.about('ntdPineTall', -6, -13, 1),
    BlockThing.about('ntRockMossy', -11, -11, 1),
    BlockThing.about('ntdGrassKnee', -6.8, -5, 2),
    BlockThing.about('ntdGrassKnee', 4, -7.6, 2),
  ],
);

/// The square: a well in its middle, lamps at its edge, a notice board,
/// a signpost. (Anchor: the well.)
const squareBlock = TownBlock(
  'square',
  square: 7,
  things: [
    BlockThing('avWell', 0, 0, colours: 'slate'),
    BlockThing('sfLampPost', -6.5, 4.8, colours: 'iron'),
    BlockThing('sfLampPost', 6.6, 4.6, colours: 'iron'),
    BlockThing('sfLampPost', 6.4, -5, colours: 'iron'),
    BlockThing('vgNotice', -2.6, -7.4),
    BlockThing('vgSignpost', 5.2, -7.2),
    BlockThing('sfUtilityPole', 7.4, -12, colours: 'tar'),
  ],
);

/// A cobbled lane running off west, bent, with lamps and wires.
/// (Anchor: its east end.)
const laneBlock = TownBlock(
  'lane',
  ways: [
    TownWay('lane', _stone, 4, [
      (-55, 4),
      (-41, 3),
      (-31, 0),
      (-19, -2),
      (-7, -0.5),
      (0, 0),
    ]),
  ],
  things: [
    BlockThing('sfLampPost', -14, 1.6, colours: 'iron'),
    BlockThing('sfLampPost', -29.5, 3.6, colours: 'iron'),
    BlockThing('sfUtilityPole', -38, -0.5, colours: 'tar'),
    BlockThing('sfUtilityPole', -17.5, -5.4, colours: 'tar'),
  ],
);

/// A narrower lane curving down to the south-east. (Anchor: its top.)
const lakeLaneBlock = TownBlock(
  'lakeLane',
  ways: [
    TownWay('lakeLane', _stone, 3, [
      (0, 0),
      (8, 0),
      (15, 3),
      (20, 9),
      (21, 13),
    ]),
  ],
  things: [BlockThing('sfLampPost', 17, 8.4, colours: 'iron')],
);

/// The dark lake and its near shore: the jetty, a boat tied by it, a
/// bench each side looking out over the water. (Anchor: where a lane
/// meets the jetty.)
const lakeBlock = TownBlock(
  'lake',
  lake: (1, 14, 28, 22),
  things: [
    BlockThing('bcJetty', 0, 2.5, colours: 'tarred', dry: -99),
    BlockThing('bcJetty', 0, 6.5, colours: 'tarred', dry: -99),
    BlockThing('bcJettyEnd', 0, 10, colours: 'tarred', dry: -99),
    BlockThing('bcRowboat', -2.4, 8, dry: -99),
    BlockThing('sfBench', -5.4, 0.4),
    BlockThing('sfBench', 5.4, 0),
    BlockThing.about('ntRockMossy', -11.5, 5, 1),
    BlockThing.about('ntRockBoulder', 13.5, 4, 1),
    BlockThing.about('ntfLog', -16, 11, 1),
    BlockThing.about('ntdDeadLean', -14.5, 5, 1.5),
    BlockThing.about('ntdDeadClaw', 17, 12, 1.5),
    BlockThing.about('ntdPineLean', 11, -10, 1),
    BlockThing.about('ntdPineBroad', 13, -7, 1),
  ],
);

/// The way on: a track through tall grass. (Anchor: its south end.)
const grassTrackBlock = TownBlock(
  'grassTrack',
  grass: (-19.5, -58.5),
  ways: [
    TownWay('track', _dirt, 2.5, [
      (0, 0),
      (1, -6.5),
      (-2, -17.5),
      (-1, -28.5),
      (-7, -42.5),
      (-4, -56.5),
      (-5, -74.5),
    ]),
  ],
);

/// The woods on the west, up from the lane to the north way out.
/// (Anchor: the lane's middle between the two woods.)
const woodsWestBlock = TownBlock(
  'woodsWest',
  woods: [
    (0, -7),
    (-1, -22),
    (8, -33),
    (22, -38),
    (27, -54),
    (26, -70),
    (34, -78),
  ],
);

/// The woods round the east and south, from the north way out to the
/// lane. (Anchor: as [woodsWestBlock]'s.)
const woodsEastBlock = TownBlock(
  'woodsEast',
  woods: [
    (53, -78),
    (59, -68),
    (57, -52),
    (61, -44),
    (74, -49),
    (90, -44),
    (95, -24),
    (93, -4),
    (95, 12),
    (95, 32),
    (86, 42),
    (66, 43),
    (52, 37),
    (38, 30),
    (20, 31),
    (6, 27),
    (-1, 18),
    (0, 7),
  ],
);

const _healWall = 0xFFB4AE9E, _healRed = 0xFF7A3430;

/// The second town's healing house: every window lit, a round tower with
/// a red cap at its side, to be seen from far off.
final healBlock = TownBlock(
  'heal',
  building: _windows(
    _wing(
      width: 22,
      depth: 18,
      floors: 2,
      ground: GroundFloor.lobby,
      upper: UpperFloors.portholes,
      arches: true,
      colour: _healWall,
      roofColour: _healRed,
      accent: _healRed,
      lit: true,
    ).copyWith(
      rooms: const {'door': 'The healing house'},
      wings: [
        BuildingWing(
          side: WingSide.right,
          along: 3,
          part: _windows(
            _wing(
              width: 12,
              depth: 12,
              floors: 3,
              form: BuildingForm.tower,
              colour: _healWall,
              roofColour: _healRed,
              clutter: true,
              lit: true,
            ),
            const [WindowLook.glow],
            share: 1,
          ),
        ),
      ],
    ),
    const [WindowLook.glow],
    share: 1,
  ),
  wide: 11,
  deep: 9,
);

const _hallWall = 0xFF565A5E, _hallRoof = 0xFF34343A;

/// The big hall: concrete gone dark, a tower like a silo, not one light.
/// Its doors stay shut till the end.
final hallBlock = TownBlock(
  'hall',
  building: _windows(
    _wing(
      width: 40,
      depth: 30,
      floors: 2,
      storey: 4.4,
      ground: GroundFloor.entrance,
      roofFinish: RoofFinish.metal,
      wall: WallFinish.stucco,
      arches: true,
      colour: _hallWall,
      roofColour: _hallRoof,
    ).copyWith(
      rooms: const {'door': 'The hall'},
      wings: [
        BuildingWing(
          side: WingSide.right,
          along: 2,
          part: _windows(
            _wing(
              width: 16,
              depth: 16,
              floors: 4,
              form: BuildingForm.tower,
              wall: WallFinish.stucco,
              colour: _hallWall,
              roofColour: _hallRoof,
              clutter: true,
            ),
            const [WindowLook.dirty],
            share: 0,
          ),
        ),
      ],
    ),
    const [WindowLook.dirty],
    share: 0,
  ),
  wide: 20,
  deep: 15,
  facing: BuildingFacing.left,
);

/// A home like a toadstool: ochre cob, a thatched room sat on top.
final ochreBlock = TownBlock(
  'ochre',
  building: _windows(
    _wing(
      width: 20,
      depth: 16,
      form: BuildingForm.rounded,
      ground: GroundFloor.house,
      roof: BuildingRoof.round,
      wall: WallFinish.cob,
      arches: true,
      colour: 0xFF96783F,
      roofColour: 0xFF54482E,
      accent: 0xFF3C5650,
      lit: true,
    ).copyWith(
      rooms: const {'door': 'The ochre house'},
      wings: [
        BuildingWing(
          side: WingSide.top,
          along: -3,
          back: 2,
          part: _windows(
            _wing(
              width: 10,
              depth: 10,
              form: BuildingForm.rounded,
              roof: BuildingRoof.overhang,
              roofFinish: RoofFinish.thatch,
              wall: WallFinish.cob,
              colour: 0xFF96783F,
              roofColour: 0xFF6A5A38,
              lit: true,
            ),
            const [WindowLook.curtains],
            share: 0.7,
            cloth: 0xFFB08A6A,
          ),
        ),
      ],
    ),
    const [WindowLook.curtains],
    share: 0.7,
    cloth: 0xFFB08A6A,
  ),
  wide: 10,
  deep: 8,
  facing: BuildingFacing.left,
);

/// A home like a witch's hat, plum grey, a small dome by it.
final plumBlock = TownBlock(
  'plum',
  building: _windows(
    _wing(
      width: 16,
      depth: 16,
      floors: 2,
      form: BuildingForm.cone,
      ground: GroundFloor.house,
      colour: 0xFF6A5876,
      roofColour: 0xFF3A3040,
      accent: 0xFF8A6A34,
      lit: true,
    ).copyWith(
      rooms: const {'door': 'The plum house'},
      wings: [
        BuildingWing(
          side: WingSide.right,
          along: 3,
          part: _windows(
            _wing(
              width: 10,
              depth: 10,
              form: BuildingForm.halfDome,
              colour: 0xFF7A6886,
              roofColour: 0xFF3A3040,
              lit: true,
            ),
            const [WindowLook.curtains],
            share: 0.7,
            cloth: 0xFFB08A6A,
          ),
        ),
      ],
    ),
    const [WindowLook.curtains],
    share: 0.7,
    cloth: 0xFFB08A6A,
  ),
  wide: 8,
  deep: 8,
  facing: BuildingFacing.left,
);
