/// The first town: a small foggy place at the edge of the woods, by a
/// dark lake. Six buildings round a little cobbled square with a well,
/// the lake down a lane to the south-east, the lab on its rise, woods all
/// round, and the one way on: a track north through the tall grass. All of it is the Room Creator's, in its
/// realistic look.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

/// Metres, x to the east and z to the south, (0, 0) the well in the
/// square. The land is [townWide] by [townDeep], [townNorth] of it north
/// of the well; the exported file's own middle is the land's: [placed].
const townWide = 120.0, townDeep = 140.0, townNorth = 82.0;

/// Point ([x], [z]) of the plan in the exported file.
(double, double) placed(double x, double z) =>
    (x, z + townNorth - townDeep / 2);

/// The town's six buildings.
enum TownPlace {
  home('Your house'),
  rival("Rival's house"),
  lab('The lab'),
  couple("Old couple's house"),
  gamer("Gamer's house"),
  store('Corner store');

  const TownPlace(this.label);
  final String label;
}

/// A way people walk: its middle line, what it is laid in, how wide.
class TownWay {
  const TownWay(this.id, this.ground, this.wide, this.line);
  final String id, ground;
  final double wide;
  final List<(double, double)> line;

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

const _stone = 'wlCobbles', _dirt = 'phDirt';

/// Every way through the town. Nothing stands on one.
const townWays = [
  TownWay('lane', _stone, 4, [
    (-60, 5),
    (-46, 4),
    (-36, 1),
    (-24, -1),
    (-12, 0.5),
    (-5, 1),
  ]),
  TownWay('lakeLane', _stone, 3, [
    (5, 1),
    (13, 1),
    (20, 4),
    (25, 10),
    (26, 14),
  ]),
  TownWay('track', _dirt, 2.5, [
    (2, -7.5),
    (3, -14),
    (0, -25),
    (1, -36),
    (-5, -50),
    (-2, -64),
    (-3, -82),
  ]),
  TownWay('labPath', _dirt, 2, [(18, 1), (22, -4), (27, -10), (28, -17)]),
  TownWay('homePath', _dirt, 1.5, [(-23, 2), (-23, 8)]),
  TownWay('rivalPath', _dirt, 1.5, [(-3.5, 6.8), (-3.5, 10)]),
  TownWay('gamerPath', _dirt, 1.5, [(-30, -3), (-30, -8)]),
  TownWay('storePath', _stone, 3, [(-9, 0), (-9, -8)]),
  TownWay('couplePath', _stone, 1.5, [(13, 0), (13, -7)]),
];

/// The square: how far its cobbles reach from the well.
const squareWide = 7.0;

/// How far north the tall grass begins and ends.
const tallGrass = (-27.0, -66.0);

/// The dark lake: its middle, how wide and how long (north to south).
const lake = (27.0, 28.0, 28.0, 22.0);

int _c(double x) => ((x + townWide / 2) * 2).round();
int _cz(double z) => ((z + townNorth) * 2).round();
(int, int) _p(double x, double z) => (_c(x), _cz(z));

/// The woods' two lines, each drawn so that the town is on its right:
/// between them the lane's way out west and the track's way north.
const _woods = [
  [
    (-46.0, -3.0),
    (-47.0, -18.0),
    (-38.0, -29.0),
    (-24.0, -34.0),
    (-19.0, -50.0),
    (-20.0, -66.0),
    (-12.0, -74.0),
  ],
  [
    (7.0, -74.0),
    (13.0, -64.0),
    (11.0, -48.0),
    (15.0, -40.0),
    (28.0, -45.0),
    (44.0, -40.0),
    (49.0, -20.0),
    (47.0, 0.0),
    (49.0, 16.0),
    (49.0, 36.0),
    (40.0, 46.0),
    (20.0, 47.0),
    (6.0, 41.0),
    (-8.0, 34.0),
    (-26.0, 35.0),
    (-40.0, 31.0),
    (-47.0, 22.0),
    (-46.0, 11.0),
  ],
];

/// How far inside the woods' ring ([x], [z]) is (below 0: beyond it).
double _inTown(double x, double z) {
  final ring = [for (final line in _woods) ...line];
  var inside = false;
  var near = double.infinity;
  for (var i = 0; i < ring.length; i++) {
    final (ax, az) = ring[i];
    final (bx, bz) = ring[(i + 1) % ring.length];
    if ((az > z) != (bz > z) && x < (bx - ax) * (z - az) / (bz - az) + ax) {
      inside = !inside;
    }
    near = math.min(
      near,
      TownWay('', '', 0, [(ax, az), (bx, bz)]).outside(x, z),
    );
  }
  return inside ? near : -near;
}

/// The first town, its lamps and some of its windows lit.
RoomDesign firstTown() {
  final rnd = math.Random(41);
  double jitter(double by) => (rnd.nextDouble() - 0.5) * 2 * by;
  final (lakeX, lakeZ, lakeWide, lakeLong) = lake;
  final (grassSouth, grassNorth) = tallGrass;
  var d = RoomDesign(
    name: 'First town',
    width: (townWide * 2).round(),
    depth: (townDeep * 2).round(),
    floor: 'phGrass',
    outdoor: true,
    style: RoomStyle.realistic,
    backdrop: AreaBackdrop.woodedHills,
    wires: true,
  );

  // ---- The land.
  var t = RoomTerrain.flat(d);
  void dab(
    TerrainTool tool,
    double x,
    double z,
    double r,
    int k, {
    String? ground,
    double? level,
  }) => t =
      t.brush(
        tool,
        x + townWide / 2,
        z + townNorth,
        r,
        k,
        ground: ground,
        level: level,
        base: d.floor,
      ) ??
      t;
  void stroke(
    TerrainTool tool,
    List<(double, double)> pts,
    double r,
    int k, {
    String? ground,
    double wobble = 0,
  }) {
    for (var s = 0; s + 1 < pts.length; s++) {
      final (ax, az) = pts[s];
      final (bx, bz) = pts[s + 1];
      final n = math.max(
        1,
        (math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)) / (r / 3))
            .ceil(),
      );
      for (var i = 0; i <= n; i++) {
        final f = i / n;
        dab(
          tool,
          ax + (bx - ax) * f + jitter(wobble),
          az + (bz - az) * f + jitter(wobble),
          r * (0.85 + rnd.nextDouble() * 0.3),
          k,
          ground: ground,
        );
      }
    }
  }

  // Rising behind the woods on every side; the lab on a rise.
  for (final line in _woods) {
    final behind = [
      for (final (x, z) in line) (x * 1.18, (z + 12) * 1.14 - 12),
    ];
    for (var i = 0; i < 2; i++) {
      stroke(TerrainTool.raise, behind, 8, 4, wobble: 1.5);
    }
  }
  for (var i = 0; i < 5; i++) {
    dab(TerrainTool.raise, 30, -27, 15, 3);
  }
  for (var i = 0; i < 90; i++) {
    dab(
      i.isEven ? TerrainTool.raise : TerrainTool.lower,
      jitter(56),
      -12 + jitter(66),
      3 + rnd.nextDouble() * 4,
      1,
    );
  }
  // (Level where the jetty meets the shore, as high as its boards.)
  for (var i = 0; i < 4; i++) {
    dab(TerrainTool.flatten, 26, 14, 3.5, 10, level: 0.3);
  }

  // The ground: dead leaves thick under the trees and thinning out into
  // the grass; the grass itself worn thin and patchy.
  for (var x = -56.0; x <= 56; x += 7) {
    for (var z = -78.0; z <= 60; z += 7) {
      // (Beyond the woods, nothing but leaves.)
      final inside = _inTown(x, z);
      if (inside > 3) continue;
      dab(TerrainTool.paint, x, z, 7.5, 9, ground: 'phLitter');
    }
  }
  for (final line in _woods) {
    stroke(TerrainTool.paint, line, 6, 7, ground: 'phLitter', wobble: 1);
    stroke(TerrainTool.paint, line, 10, 2, ground: 'phLitter', wobble: 2);
  }
  for (var i = 0; i < 170; i++) {
    dab(
      TerrainTool.paint,
      jitter(45),
      -12 + jitter(55),
      2 + rnd.nextDouble() * 3.5,
      2 + rnd.nextInt(3),
      ground: i % 3 == 0 ? _dirt : 'phLitter',
    );
  }
  stroke(
    TerrainTool.paint,
    [(0.0, grassSouth), (-1.0, -36.0), (-5.0, -50.0), (-3.0, grassNorth)],
    11,
    5,
    ground: 'phMeadow',
    wobble: 1,
  );
  // (The land under each way is its own ground, so it shows no gap.)
  for (final w in townWays) {
    for (var i = 0; i < 2; i++) {
      stroke(TerrainTool.paint, w.line, w.wide / 2 + 0.5, 9, ground: w.ground);
    }
  }
  for (var i = 0; i < 5; i++) {
    dab(TerrainTool.paint, 0, 0, squareWide + 0.8, 10, ground: _stone);
  }
  d = d.copyWith(terrain: () => t);

  // ---- The ways and the lake.
  d = repairRoom(
    d.copyWith(
      paths: [
        for (final w in townWays)
          RoomPath(
            id: w.id,
            ground: w.ground,
            width: (w.wide * 2).round(),
            points: [for (final (x, z) in w.line) _p(x, z)],
          ),
      ],
      waters: [
        RoomWater(
          id: 'lake',
          points: [_p(lakeX, lakeZ)],
          width: lakeWide,
          length: lakeLong,
          depth: 2.6,
          colour: 0xFF1C262C,
          shore: 'phPebbles',
          beach: 1.2,
          wet: 0.5,
        ),
      ],
    ),
  );

  // ---- The six buildings, each a shape of its own. ([x], [z]: the
  // middle of its front; it runs back from there.)
  AreaBuilding at(
    TownPlace p,
    AreaBuilding b,
    double x,
    double z,
    double wide,
    double deep,
    BuildingFacing facing,
  ) => b.copyWith(
    id: p.name,
    x: _c(x - wide / 2),
    z: _cz(facing == BuildingFacing.back ? z : z - deep),
    width: (wide * 2).round(),
    depth: (deep * 2).round(),
    facing: facing,
    clutter: false,
    sign: false,
  );
  AreaBuilding kind(BuildingType type) => type.make('', 0, 0);
  const north = BuildingFacing.back, south = BuildingFacing.front;
  AreaBuilding wing({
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
    sign: false,
  );
  d = d.copyWith(
    buildings: [
      // Yours: timber-framed, a steep roof, a room stuck on top and a lean
      // kitchen at its side.
      at(TownPlace.home, kind(BuildingType.inn), -23, 8, 9, 8, north).copyWith(
        wallColour: () => 0xFFB4A88C,
        roofColour: 0xFF4C3A38,
        accent: 0xFF6A2E2A,
        lit: true,
        wings: [
          BuildingWing(
            side: WingSide.right,
            back: 0,
            along: 3,
            part: wing(
              width: 8,
              depth: 9,
              colour: 0xFFA89C82,
              roofColour: 0xFF4C3A38,
              roof: BuildingRoof.shed,
              roofFinish: RoofFinish.shingle,
            ),
          ),
        ],
      ),
      // The rival's: tall and thin with a round tower.
      at(
        TownPlace.rival,
        kind(BuildingType.house),
        -3.5,
        10,
        7.5,
        7.5,
        north,
      ).copyWith(
        floors: 3,
        storey: 2.9,
        wall: WallFinish.boards,
        wallColour: () => 0xFF6E6456,
        trim: 0xFFA09680,
        accent: 0xFF34483C,
        roofColour: 0xFF38303A,
        arches: true,
        wings: [
          BuildingWing(
            side: WingSide.left,
            along: 2,
            part: wing(
              width: 8,
              depth: 8,
              floors: 4,
              form: BuildingForm.tower,
              colour: 0xFF7A7060,
              roofColour: 0xFF38303A,
            ),
          ),
        ],
      ),
      // The lab: old domes gone green, joined up.
      at(
        TownPlace.lab,
        kind(BuildingType.domeComplex),
        28,
        -19,
        12,
        12,
        south,
      ).copyWith(
        wallColour: () => 0xFF9CA29A,
        roofColour: 0xFF3E5A50,
        trim: 0xFF56605C,
        accent: 0xFF2C423C,
        clutter: true,
        lit: true,
        wings: [
          BuildingWing(
            side: WingSide.left,
            along: 4,
            part: wing(
              width: 12,
              depth: 10,
              form: BuildingForm.rounded,
              upper: UpperFloors.bands,
              roof: BuildingRoof.round,
              colour: 0xFF949A92,
              roofColour: 0xFF3E5A50,
            ),
          ),
          BuildingWing(
            side: WingSide.right,
            along: 4,
            part: wing(
              width: 12,
              depth: 12,
              form: BuildingForm.dome,
              colour: 0xFF949A92,
              roofColour: 0xFF3E5A50,
              clutter: true,
            ),
          ),
        ],
      ),
      // The old couple's: a low thatched cottage, everything on it round.
      at(
        TownPlace.couple,
        kind(BuildingType.adobe),
        13,
        -7,
        10,
        7,
        south,
      ).copyWith(
        form: BuildingForm.rounded,
        floors: 1,
        storey: 3,
        wall: WallFinish.cob,
        wallColour: () => 0xFFB8AC94,
        roof: BuildingRoof.overhang,
        roofColour: 0xFF7A6A4A,
        trim: 0xFFD0C6AE,
        accent: 0xFF4C5A62,
        beams: false,
        arches: true,
        lit: true,
      ),
      // The gamer's: steel boxes stacked up crooked.
      at(
        TownPlace.gamer,
        kind(BuildingType.containers),
        -30,
        -8,
        8,
        4,
        south,
      ).copyWith(
        wallColour: () => 0xFF5C5A66,
        trim: 0xFF787468,
        accent: 0xFF4A3A5E,
        acUnits: true,
      ),
      // The corner store: rounded at its corners, a striped awning.
      at(
        TownPlace.store,
        kind(BuildingType.shop),
        -9,
        -8,
        10,
        8.5,
        south,
      ).copyWith(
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
      ),
    ],
  );
  d = repairRoom(d);

  // ---- Fences, and the woods' back row.
  RoomFence yard(TownPlace p, FenceKind kind, double out) =>
      RoomFence(id: 'fence_${p.name}', kind: kind, building: p.name, yard: out);
  d = repairRoom(
    d.copyWith(
      fenceRuns: [
        yard(TownPlace.home, FenceKind.picket, 2),
        yard(TownPlace.lab, FenceKind.metal, 2.5),
      ],
      linings: [
        for (final (i, line) in _woods.indexed)
          RoomLining(
            id: 'woods${i + 1}',
            points: [for (final (x, z) in line) _p(x, z)],
          ),
      ],
    ),
  );

  // ---- The things that stand about.
  // How clear ([x], [z]) is of everywhere people walk.
  double clear(double x, double z) => [
    math.sqrt(x * x + z * z) - squareWide,
    for (final w in townWays) w.outside(x, z),
  ].reduce(math.min);

  bool put(
    String type,
    double x,
    double z, {
    int? turn,
    double spread = 0,
    double dry = 0.6,
    int tries = 1,
    String? colours,
    double off = 0.2,
  }) {
    final kind = roomObjectType(type)!;
    for (var i = 0; i < math.max(tries, spread > 0 ? 8 : 1); i++) {
      final ox = x + (i == 0 ? 0 : jitter(spread * i / 4));
      final oz = z + (i == 0 ? 0 : jitter(spread * i / 4));
      final way = turn ?? rnd.nextInt(4);
      // (Its middle there: a cell is its back left corner.)
      final (w, deep) = way.isEven ? (kind.w, kind.d) : (kind.d, kind.w);
      final cx = _c(ox - w / 4), cz = _cz(oz - deep / 4);
      if (cx < 0 || cz < 0 || cx >= d.width || cz >= d.depth) continue;
      if (clear(ox, oz) < math.min(w, deep) / 4 + off) continue;
      final (px, pz) = placed(ox, oz);
      if (waterEdge(d, px, pz).$1 < dry) continue;
      final (next, _) = placeObject(d, type, cx, cz, way);
      if (next == null) continue;
      d = next;
      if (colours != null) {
        d = d.withObject(d.objects.last.copyWith(colourway: () => colours));
      }
      return true;
    }
    return false;
  }

  /// The same, for what must be there: where it stands is chosen.
  void set(
    String type,
    double x,
    double z,
    int turn, {
    double dry = 0.3,
    double off = -99,
    String? colours,
  }) {
    if (!put(type, x, z, turn: turn, dry: dry, off: off, colours: colours)) {
      throw StateError('$type does not go at $x, $z');
    }
  }

  // The square: the well in its middle, lamps at its edge, the notice
  // board turned to it, a signpost where the track sets off.
  set('avWell', 0, 0, 0, colours: 'slate');
  for (final (x, z) in const [
    (-6.5, 4.8),
    (6.6, 4.6),
    (6.4, -5.0),
    (-19.0, 2.6),
    (-34.5, 4.6),
    (22.0, 9.4),
    (24.0, -11.0),
  ]) {
    set('sfLampPost', x, z, 0, colours: 'iron');
  }
  set('vgNotice', -2.6, -7.4, 0);
  set('vgSignpost', 5.2, -7.2, 0);
  for (final (x, z) in const [(-43.0, 0.5), (-22.5, -4.4), (7.4, -12.0)]) {
    set('sfUtilityPole', x, z, 0, colours: 'tar');
  }

  // By the store: the post box, its bins round the side.
  set('sfPostBox', -14.4, -7.0, 0);
  set('sfBinSquare', -15.2, -10.0, 1);
  set('sfBinBags', -15.2, -11.6, 0);
  // By the gamer's: rubbish nobody has moved.
  set('sfBinBags', -25.0, -8.4, 0);
  set('sfBinBags', -24.8, -9.8, 1);
  set('wcTyres', -35.2, -9.0, 0);
  // Behind the lab.
  set('wcDrum', 34.5, -35.0, 0);
  set('wcDrum', 35.8, -35.0, 0);

  // The lake: the jetty from the end of the lane, a boat tied by it, a
  // bench each side of the lane's end looking out over the water, nets.
  for (final (type, z) in const [
    ('bcJetty', 16.5),
    ('bcJetty', 20.5),
    ('bcJettyEnd', 24.0),
  ]) {
    set(type, 26, z, 0, dry: -99, colours: 'tarred');
  }
  set('bcRowboat', 23.6, 22, 0, dry: -99);
  set('sfBench', 20.6, 14.4, 0);
  set('sfBench', 31.4, 14.0, 0);
  for (var i = 0; i < 30; i++) {
    final a = i / 30 * 2 * math.pi;
    final x = lakeX + math.cos(a) * (lakeWide / 2 - 0.4);
    final z = lakeZ + math.sin(a) * (lakeLong / 2 - 0.4);
    // (Clear in front of the benches and the jetty.)
    if (z < 20 && x > 17 && x < 35) continue;
    put('ntReeds', x, z, dry: -0.8, spread: 0.8);
  }

  // The edge of the woods: young pines and cypresses, thick and uneven,
  // before the tall ones.
  for (final line in _woods) {
    for (var k = 0; k + 1 < line.length; k++) {
      final (ax, az) = line[k];
      final (bx, bz) = line[k + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      // (Into the town: right of the way the line is drawn.)
      final ix = -(bz - az) / len, iz = (bx - ax) / len;
      for (var s = 1.0; s < len; s += 2.6) {
        final out = 1.6 + rnd.nextDouble() * rnd.nextDouble() * 6;
        put(
          rnd.nextInt(5) == 0 ? 'ntTreeCypress' : 'ntTreePine',
          ax + (bx - ax) * s / len + ix * out,
          az + (bz - az) * s / len + iz * out,
          spread: 1,
          off: 0.8,
        );
      }
    }
  }
  // A few on their own in the town, behind and between the houses.
  for (final (type, x, z) in const [
    ('ntfCedarGiant', -15.0, -21.0),
    ('ntTreePine', -31.0, 16.0),
    ('ntTreePine', -14.0, 20.0),
    ('ntTreePine', -12.0, 23.0),
    ('ntTreePine', 5.0, 20.0),
    ('ntTreePine', 7.0, 17.0),
    ('ntTreePine', 21.0, -11.0),
    ('ntTreePine', 9.0, -20.0),
    ('ntTreePine', 37.0, 4.0),
    ('ntTreePine', 39.0, 7.0),
    ('ntfStump', -14.0, 16.5),
    ('ntfLog', 10.0, 25.0),
    ('ntfStump', 12.0, -22.0),
    ('ntRockMossy', 14.5, 19.0),
    ('ntRockBoulder', 39.5, 18.0),
    ('ntRockMossy', -20.0, -19.0),
  ]) {
    put(type, x, z, spread: 1);
  }
  // Against the houses' walls, where bushes and weeds grow.
  for (final (type, x, z) in const [
    ('ntBushRound', -26.2, 7.2),
    ('ntBushRound', -19.8, 7.2),
    ('ntBushWide', 0.8, 9.2),
    ('ntFern', -7.8, 9.0),
    ('ntBushWide', 19.6, -9.6),
    ('gvGlowFlowers', 10.4, -6.0),
    ('gvGlowFlowers', 15.8, -6.0),
    ('gvGlowFlowers', 17.0, -6.2),
    ('wlDryBush', -34.8, -7.0),
    ('wlDryBush', -26.0, -13.5),
    ('ntGrassPatch', -14.8, -14.0),
    ('ntGrassPatch', -5.0, -17.6),
    ('ntGrassPatch', 4.6, 14.5),
    ('ntGrassPatch', -16.0, 13.0),
  ]) {
    put(type, x, z, spread: 0.5);
  }

  // The tall grass, right up to the track on both sides and thinning
  // out away from it.
  final track = townWays.firstWhere((w) => w.id == 'track');
  final tufts = <(double, double, double)>[];
  for (var x = -18.0; x < 12; x += 1.05) {
    for (var z = grassSouth; z > grassNorth; z -= 1.05) {
      final gx = x + jitter(0.5), gz = z + jitter(0.5);
      final off = track.outside(gx, gz);
      if (off > 0.5) tufts.add((off + rnd.nextDouble() * 3, gx, gz));
    }
  }
  tufts.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (_, x, z) in tufts) {
    if (d.objects.length >= d.limits.objects) break;
    put('ntGrassTall', x, z, off: 0);
  }

  // Plain daylight under the fog, the lamps on all the same (which
  // windows are lit is as set above).
  final lit = {for (final b in d.buildings) b.id: b.lit};
  d = withTimeOfDay(d, DayTime.day, lightsOn: true);
  return d.copyWith(
    buildings: [for (final b in d.buildings) b.copyWith(lit: lit[b.id])],
    marks: [
      RoomMark(MarkKind.start, -23 + townWide / 2, 5 + townNorth),
      RoomMark(
        MarkKind.exit,
        -3 + townWide / 2,
        -80.5 + townNorth,
        to: 'north',
      ),
    ],
  );
}
