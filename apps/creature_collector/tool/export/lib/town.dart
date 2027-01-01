/// The first town: a small foggy place at the edge of the woods, by a
/// dark lake. Six buildings round a little cobbled square with a well,
/// the lake down a lane to the south-east, the lab on its rise, woods all
/// round, and the one way on: a track north through the tall grass.
/// It is put together from the blocks in blocks.dart, and all of it is
/// the Room Creator's, in its realistic look.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

import 'blocks.dart';

export 'blocks.dart';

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

const tryMoved = bool.fromEnvironment('MOVED');

/// The town: which blocks it is made of and where each is set down.
final townLayout = [
  const SetDown(squareBlock, 0, 0),
  const SetDown(laneBlock, -5, 1),
  const SetDown(lakeLaneBlock, 5, 1),
  const SetDown(grassTrackBlock, 2, -7.5),
  if (!tryMoved) SetDown(homeBlock, -23, 8) else SetDown(tryHome, -24.5, -9),
  if (!tryMoved) SetDown(rivalBlock, -3.5, 10) else SetDown(tryRival, 34, -4),
  SetDown(labBlock, 28, -19),
  SetDown(coupleBlock, 13, -7),
  SetDown(gamerBlock, tryMoved ? -38 : -30, tryMoved ? -6 : -8),
  SetDown(storeBlock, -9, -8),
  const SetDown(lakeBlock, 26, 14),
  const SetDown(woodsWestBlock, -46, 4),
  const SetDown(woodsEastBlock, -46, 4),
];

/// Every way through the town. Nothing stands on one.
final townWays = [for (final s in townLayout) ...s.ways];

/// The dark lake: its middle, how wide and how long (north to south).
final lake = [
  for (final s in townLayout)
    if (s.block.lake case (final x, final z, final w, final l))
      (x + s.x, z + s.z, w, l),
].single;

int _c(double x) => ((x + townWide / 2) * 2).round();
int _cz(double z) => ((z + townNorth) * 2).round();
(int, int) _p(double x, double z) => (_c(x), _cz(z));

/// The woods' lines, between them the lane's way out west and the
/// track's way north.
final _woods = [
  for (final s in townLayout)
    if (s.woods.isNotEmpty) s.woods,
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

/// Where across the plan [way] is at [z].
double _trackAt(TownWay way, double z) {
  for (var i = 0; i + 1 < way.line.length; i++) {
    final (ax, az) = way.line[i];
    final (bx, bz) = way.line[i + 1];
    if ((z - az) * (z - bz) <= 0 && az != bz) {
      return ax + (bx - ax) * (z - az) / (bz - az);
    }
  }
  return way.line.last.$1;
}

/// The first town, its lamps and some of its windows lit.
RoomDesign firstTown() {
  final rnd = math.Random(41);
  double jitter(double by) => (rnd.nextDouble() - 0.5) * 2 * by;
  final (lakeX, lakeZ, lakeWide, lakeLong) = lake;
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
  for (final s in townLayout) {
    if (s.block.rise case (final x, final z, final round)) {
      for (var i = 0; i < 5; i++) {
        dab(TerrainTool.raise, s.x + x, s.z + z, round, 3);
      }
    }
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
      ground: i % 3 == 0 ? 'phDirt' : 'phLitter',
    );
  }
  for (final s in townLayout) {
    if (s.block.grass case (final south, final north)) {
      stroke(
        TerrainTool.paint,
        [
          for (final (x, z) in s.ways.first.line)
            if (z <= s.z + south + 3 && z >= s.z + north) (x, z),
        ],
        11,
        5,
        ground: 'phMeadow',
        wobble: 1,
      );
    }
  }
  // (The land under each way is its own ground, so it shows no gap.)
  for (final w in townWays) {
    for (var i = 0; i < 2; i++) {
      stroke(TerrainTool.paint, w.line, w.wide / 2 + 0.5, 9, ground: w.ground);
    }
  }
  for (final s in townLayout.where((s) => s.block.square > 0)) {
    for (var i = 0; i < 5; i++) {
      dab(
        TerrainTool.paint,
        s.x,
        s.z,
        s.block.square + 0.8,
        10,
        ground: 'wlCobbles',
      );
    }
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

  // ---- The buildings and their fences, and the woods' back row.
  d = repairRoom(
    d.copyWith(
      buildings: [
        for (final s in townLayout)
          if (s.block.building case final b?)
            b.copyWith(
              id: s.block.id,
              x: _c(s.x - s.block.wide / 2),
              z: _cz(
                s.block.facing == BuildingFacing.back
                    ? s.z
                    : s.z - s.block.deep,
              ),
              width: (s.block.wide * 2).round(),
              depth: (s.block.deep * 2).round(),
              facing: s.block.facing,
            ),
      ],
    ),
  );
  d = repairRoom(
    d.copyWith(
      fenceRuns: [
        for (final s in townLayout)
          if (s.block.yard case (final kind, final out))
            RoomFence(
              id: 'fence_${s.block.id}',
              kind: kind,
              building: s.block.id,
              yard: out,
            ),
      ],
      linings: [
        for (final (i, line) in _woods.indexed)
          RoomLining(
            id: 'woods${i + 1}',
            kind: LiningKind.pines,
            points: [for (final (x, z) in line) _p(x, z)],
          ),
      ],
    ),
  );

  // ---- The things that stand about.
  // How clear ([x], [z]) is of everywhere people walk.
  double clear(double x, double z) => [
    for (final s in townLayout.where((s) => s.block.square > 0))
      math.sqrt((x - s.x) * (x - s.x) + (z - s.z) * (z - s.z)) - s.block.square,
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

  // What must stand just where its block has it, then what grows about.
  for (final must in const [true, false]) {
    for (final s in townLayout) {
      for (final o in s.block.things.where((o) => o.must == must)) {
        final ok = put(
          o.type,
          s.x + o.x,
          s.z + o.z,
          turn: o.turn,
          spread: o.spread,
          dry: o.dry,
          off: must ? -99 : 0.2,
          colours: o.colours,
        );
        if (must && !ok) {
          throw StateError('${s.block.id}: ${o.type} does not go there');
        }
      }
    }
  }

  // Cattails and reeds round the lake, in stretches, with gaps to see the
  // water through; none in front of the benches and the jetty.
  for (var i = 0; i < 60; i++) {
    final a = i / 60 * 2 * math.pi;
    final x = lakeX + math.cos(a) * (lakeWide / 2 - 0.3);
    final z = lakeZ + math.sin(a) * (lakeLong / 2 - 0.3);
    if (z < 20 && x > 17 && x < 35) continue;
    if (i % 11 > 8) continue;
    put(
      i % 3 == 1 ? 'ntdReedClump' : 'ntdCattails',
      x,
      z,
      dry: -0.9,
      spread: 0.6,
      off: 0.6,
    );
  }

  // The tall grass, in patches side by side from the track's edges out
  // into the trees, higher the farther you go: knee high where it starts,
  // then waist high, then over your head, and never high at the track.
  // (Its front edge ragged: a patch left out here and there.)
  for (final s in townLayout) {
    if (s.block.grass case (final south, final north)) {
      final track = s.ways.first;
      const patch = 4.0;
      for (var z = s.z + south - patch / 2; z > s.z + north; z -= patch) {
        final row = ((s.z + south - z) / patch).floor();
        for (final side in const [-1, 1]) {
          // (Out from the track until the whole patch is clear of it.)
          var x = track.line.first.$1;
          for (var i = 0; i < 80; i++) {
            final on = [
              for (final e in const [-1.9, 0.0, 1.9])
                track.outside(x - side * patch / 2, z + e),
            ].reduce(math.min);
            final past = side * (x - _trackAt(track, z)) > patch / 2;
            if (past && on > -0.2) break;
            x += side * 0.5;
          }
          for (var k = 0; k < 6; k++) {
            final px = x + side * patch * k;
            if (_inTown(px, z) < 1.5) break;
            if (row == 0 && (k > 3 || k > 0 && rnd.nextInt(3) == 0)) continue;
            final high = row + k - (k == 0 ? 2 : 0);
            final kind = high < 2
                ? 'ntdGrassKnee'
                : high < 4 || k == 0
                ? 'ntdGrassDeep'
                : 'ntdGrassHead';
            put(rnd.nextBool() ? kind : '${kind}2', px, z, off: -99);
          }
        }
      }
    }
  }

  // The edge of the woods: pines standing out before the wall of them,
  // uneven, a dead tree here and there.
  for (final line in _woods) {
    for (var k = 0; k + 1 < line.length; k++) {
      final (ax, az) = line[k];
      final (bx, bz) = line[k + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      // (Into the town: right of the way the line is drawn.)
      final ix = -(bz - az) / len, iz = (bx - ax) / len;
      for (var s = 1.0; s < len; s += 3.6) {
        final out = 1.6 + rnd.nextDouble() * rnd.nextDouble() * 6;
        put(
          switch (rnd.nextInt(12)) {
            0 => 'ntdDeadClaw',
            1 => 'ntdDeadForked',
            2 => 'ntdDeadLean',
            3 || 4 => 'ntdPineLean',
            < 9 => 'ntdPineTall',
            _ => 'ntdPineBroad',
          },
          ax + (bx - ax) * s / len + ix * out,
          az + (bz - az) * s / len + iz * out,
          spread: 1,
          off: 0.8,
        );
      }
    }
  }
  // Plain daylight under the fog, the lamps on all the same (which
  // windows are lit is as set above).
  final lit = {for (final b in d.buildings) b.id: b.lit};
  d = withTimeOfDay(d, DayTime.day, lightsOn: true);
  return d.copyWith(
    buildings: [for (final b in d.buildings) b.copyWith(lit: lit[b.id])],
    marks: [
      // (On the path outside your own gate, and where the way north
      // leaves the town: from the town's middle, like everything a file
      // holds.)
      for (final (kind, x, z, to) in [
        (MarkKind.start, tryMoved ? -24.5 : -23.0, tryMoved ? -4.0 : 5.0, ''),
        (MarkKind.exit, -3.0, -80.5, 'north'),
      ])
        RoomMark(kind, placed(x, z).$1, placed(x, z).$2, to: to),
    ],
  );
}
