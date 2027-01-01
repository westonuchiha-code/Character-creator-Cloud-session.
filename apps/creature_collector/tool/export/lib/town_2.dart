/// The second town: one the pines never quite left. You climb through it:
/// the way in, up past the lit healing house to the round in the street,
/// the shop, two homes, then the dark hall over everything. TOWN_2_PLAN.md
/// is its plan. All of it is the Room Creator's own, in its realistic look.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart';

import 'blocks.dart';

export 'blocks.dart';

/// Metres. x: across, right of somebody coming in above 0; u: how far on
/// from the way in. The land is [town2Wide] by [town2Deep], its left edge at
/// [town2West], [town2South] of it before the way in; past the three ways
/// out it is scenery only.
const town2Wide = 184.0, town2Deep = 216.0;
const town2West = -104.0, town2South = 42.0;

/// ([x], [u]) of the plan in the exported file (z runs back the way you
/// came).
(double, double) inTown2(double x, double u) =>
    (x - town2West - town2Wide / 2, town2Deep / 2 - town2South - u);

/// The round in the street: its middle and how far out it goes.
const town2Round = (-5.0, 58.0), town2RoundOut = 6.5;

/// The pond: its middle, width and length.
const town2Pond = (-34.0, 34.0, 22.0, 16.0);

const _stone = 'wlCobbles', _dirt = 'phDirt';

/// Every way through the town. Nothing stands on one.
final town2Ways = [
  TownWay('way_in', _dirt, 2, smoothWay(const [(0, -2), (1, 8), (-4, 18)])),
  TownWay(
    'street',
    _stone,
    3,
    smoothWay(const [
      (-4, 18),
      (-7, 28),
      (-7, 38),
      (-6, 48),
      (-5, 58),
      (-2, 72),
      (-7, 88),
      (-5.6, 106.6),
    ]),
  ),
  TownWay(
    'road_north',
    _dirt,
    2.2,
    smoothWay(const [(-4.4, 108.8), (-0.8, 118), (-0.3, 124), (0, 132)]),
  ),
  TownWay(
    'road_west',
    _dirt,
    2.4,
    smoothWay(const [(-10.6, 59.4), (-20, 61), (-40, 58), (-60, 60)]),
  ),
  TownWay(
    'to_heal',
    _stone,
    2,
    smoothWay(const [(-7, 28), (3, 27), (12, 27.6), (14, 31)]),
  ),
  TownWay('to_shop', _stone, 2.4, const [(-5, 58), (6, 57), (18, 56)]),
  TownWay('to_ochre', _stone, 1.5, const [(-2.6, 75), (6, 75)]),
  TownWay('to_plum', _stone, 1.5, const [(-6.7, 96), (5, 96)]),
  TownWay(
    'to_hall',
    _stone,
    2.6,
    smoothWay(const [(-5.5, 106), (6, 109), (19, 111), (30, 109)]),
  ),
  TownWay(
    'to_pond',
    _dirt,
    1.5,
    smoothWay(const [(-8.8, 40.6), (-16, 43), (-22, 40)]),
  ),
  TownWay(
    'to_nook',
    _dirt,
    1.2,
    smoothWay(const [
      (-44, 58.5),
      (-50, 54.5),
      (-52, 49),
      (-53, 42),
      (-50.5, 36),
    ]),
  ),
  TownWay(
    'behind_wood',
    _dirt,
    1.2,
    smoothWay(const [
      (-7.6, 111),
      (-17, 113.5),
      (-30, 114),
      (-45, 111),
      (-49, 96),
      (-48, 76),
      (-46, 59),
    ]),
  ),
];

/// The three ways out, past the town, out of sight round a bend.
const town2Beyond = {
  'past_south': [
    (0.0, -2.0), (-1.0, -9.0), (-6.0, -18.0), (-16.0, -24.0), (-29.0, -25.0), //
  ],
  'past_west': [
    (-60.0, 60.0),
    (-68.0, 61.0),
    (-77.0, 66.0),
    (-84.0, 76.0),
    (-85.0, 88.0), //
  ],
  'past_north': [
    (0.0, 132.0), (1.0, 141.0), (6.0, 150.0), (16.0, 156.0), (29.0, 157.0), //
  ],
};

/// Where a small tree stands in a gap in the pines.
const town2SmallTrees = [(-17.0, 113.5), (-52.0, 49.0)];

/// The woods all round, closed past the three ways out, each stretch with
/// the open ground on its right.
const town2Woods = <String, List<(double, double)>>{
  'woods_north': [
    (-57, 67.5), (-57, 90), (-56, 111), (-48, 120), (-32, 122), (-20, 120), //
    (-18.2, 114.8), (-15.6, 114.8), (-13, 118), (-5, 118), (-1.5, 121), //
    (-3, 128), (-5, 136), (-7, 146), (1, 157), (14, 165), (33, 166), //
    (39, 157), (33, 148), (20, 146), (10, 139),
  ],
  // (A line turns every corner itself and runs 3 m past the next one's
  // start on the straight: a line's ends fall away, and at a corner that
  // was a gap.)
  'woods_east': [
    (10, 139), (3.4, 130), (0.7, 121), (5, 120), (14, 125), (30, 127), //
    (47, 127), (56, 119), (57, 100), (57, 74), (56, 50), (57, 25), (57, -3), //
    (24, -7), (20, -7),
  ],
  'woods_south': [
    (23.5, -7), (9, -7), (6, -18), (-3, -28), (-15, -34), (-33, -35), //
    (-39, -25), (-33, -16), (-17, -14), (-10, -7), (-24, -7), (-57, -3), //
    (-57, 14), (-58, 30), (-57, 45), (-53.3, 47.6), (-53.3, 50.4), //
    (-57, 53), (-62, 53.4),
  ],
  'woods_west': [
    (-58.5, 53.1), (-70, 54), (-84, 58), (-92, 70), (-93, 92), (-86, 97), //
    (-78, 92), (-77, 78), (-71, 68), (-57, 67), (-57, 71),
  ],
};

/// The wood in the middle of the town, the pines from the nook's gap to
/// the pond, and those from the pond's other end over the bank: walked
/// round, never into (closed; open ground outside). Each at least twice
/// as thick as a wall of pines is deep, or its back shows on the far side.
final town2Copses = <String, List<(double, double)>>{
  'wood': [
    (-19, 71), (-15.5, 78), (-15, 90), (-14.5, 101), (-13.4, 107), //
    (-13.4, 112.2), (-21.4, 112.2), (-24, 106), (-30, 106), (-38, 103), //
    (-41, 94), (-41, 82), (-38, 73), (-29, 70), (-19, 71),
  ],
  'nook_pines': [
    (-50.7, 43), (-46.5, 42), (-43.8, 38), (-39.4, 41), (-41, 49), //
    (-50.7, 50.4), (-50.7, 43),
  ],
  'nook_end': [
    (-41.8, 21.6), (-41.8, 29.2), (-49.4, 29.6), (-49.4, 21.6), //
    (-41.8, 21.6),
  ],
};

/// More of the same pines, between [town2Copses]' nook and the pond's edge:
/// the way round to its far side is the small tree's alone.
const town2Shores = [
  [(-37.0, 40.5), (-39.0, 45.0), (-41.0, 47.5)],
  [(-43.5, 24.0), (-39.5, 28.0)],
];

/// The rocks beside the small trees, where one could slip past: what, where
/// and which way round.
const town2SmallTreeRocks = [
  ('ntRockMossy', -50.6, 49.6, 0),
  ('ntRockMossy', -17.0, 112.4, 0),
];

bool _within(List<(double, double)> ring, double x, double u) {
  var inside = false;
  for (var i = 0; i < ring.length; i++) {
    final (ax, au) = ring[i];
    final (bx, bu) = ring[(i + 1) % ring.length];
    if ((au > u) != (bu > u) && x < (bx - ax) * (u - au) / (bu - au) + ax) {
      inside = !inside;
    }
  }
  return inside;
}

double _off(List<(double, double)> ring, double x, double u) {
  var near = double.infinity;
  for (var i = 0; i < ring.length; i++) {
    final a = ring[i], b = ring[(i + 1) % ring.length];
    if (a == b) continue;
    near = math.min(near, TownWay('', '', 0, [a, b]).outside(x, u));
  }
  return near;
}

final _ring = [for (final l in town2Woods.values) ...l];

/// How far inside the woods round the town ([x], [u]) is (below 0: among
/// or past them).
double insideTown2(double x, double u) =>
    (_within(_ring, x, u) ? 1 : -1) * _off(_ring, x, u);

/// How clear ([x], [u]) is of the copses (below 0: in one).
double offCopses(double x, double u) => [
  for (final c in town2Copses.values)
    (_within(c, x, u) ? -1 : 1) * _off(c, x, u),
].reduce(math.min);

/// The two banks: over the way in, open where the street climbs through
/// it, and under the hall.
const town2BankHigh = 1.5, town2BankGap = 3.6, town2BankUp = -5.0;
double lowBank(double x) => 21 + 1.6 * math.sin(x / 9) + 0.8 * math.sin(x / 4);
double hallBank(double x) => 86 + 1.4 * math.sin(x / 8 + 1);

/// Where the hall's bank starts: west of it its rise is a slope.
const hallBankFrom = 23.0;

/// The buildings: each block, the middle of its front.
final town2Buildings = [
  SetDown(healBlock, 14, 31),
  SetDown(storeBlock, 18, 57),
  SetDown(ochreBlock, 6, 75),
  SetDown(plumBlock, 5, 96),
  SetDown(hallBlock, 30, 109),
];

/// A building's ground: its least x and u, and its most.
(double, double, double, double) town2Ground(SetDown s) {
  final b = s.block;
  // (The shop's own block faces the front; here it looks at the street.)
  return s.block.id == 'heal'
      ? (s.x - b.wide / 2, s.z, s.x + b.wide / 2, s.z + b.deep)
      : (s.x, s.z - b.wide / 2, s.x + b.deep, s.z + b.wide / 2);
}

double _ease(double a, double b, double v) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _slopes(double x, double u) {
  var h = 0.022 * u.clamp(0, 130);
  final foot = lowBank(x), top = foot + 0.2;
  final face = _ease(top, top + 1.5, u);
  final slope =
      _ease(top - 11, top, u) * 0.35 +
      ((u - top + 11) / 11).clamp(0.0, 1.0) * 0.65;
  final on =
      1 -
      _ease(town2BankGap - 0.4, town2BankGap + 3.4, (x - town2BankUp).abs());
  h += town2BankHigh * (face + (math.max(slope, face) - face) * on);
  // The hall's rise: a bank to the south of it, a slope up from the street.
  final up = hallBank(x) + 0.2;
  final long = 1.5 + 9 * (1 - _ease(15, hallBankFrom, x));
  h +=
      _ease(9, 25, x) *
      (town2BankHigh * _ease(up, up + long, u) + 1.2 * _ease(90, 98, u));
  return h;
}

/// The land as it is shaped: level under each building and at the pond.
double town2Land(double x, double u) {
  var h = _slopes(x, u);
  final (px, pu, pw, pl) = town2Pond;
  final out = math.sqrt(
    math.pow((x - px) / (pw / 2), 2) + math.pow((u - pu) / (pl / 2), 2),
  );
  h += (_slopes(px, pu) - h) * (1 - _ease(1.15, 1.5, out));
  for (final s in town2Buildings) {
    final (x0, u0, x1, u1) = town2Ground(s);
    final dx = math.max(0.0, math.max(x0 - x, x - x1));
    final du = math.max(0.0, math.max(u0 - u, u - u1));
    final off = math.sqrt(dx * dx + du * du);
    if (off < 4) h += (_slopes(s.x, s.z) - h) * (1 - _ease(1, 4, off));
  }
  final past = -insideTown2(x, u) - 1;
  if (past > 0) h += math.min(7, past * 0.42);
  return h;
}

/// The six people outdoors: where and which way (0: back towards the way
/// in). The first lies across the road north.
const town2People = [
  (-0.4, 121.0, 0),
  (-5.2, 114.5, 90),
  (27.0, 105.6, 270),
  (-21.0, 36.5, 270),
  (-50.0, 36.0, 90),
  (20.5, 28.8, 315),
];

int _c(double x) => ((x - town2West) * 2).round();
int _cz(double u) => ((town2Deep - town2South - u) * 2).round();
(int, int) _p(double x, double u) => (_c(x), _cz(u));

/// The second town, ready to export, its lamps lit by day too.
RoomDesign secondTown() {
  final rnd = math.Random(29);
  double jitter(double by) => (rnd.nextDouble() - 0.5) * 2 * by;
  var d = RoomDesign(
    name: 'Second town',
    width: (town2Wide * 2).round(),
    depth: (town2Deep * 2).round(),
    floor: 'phGrass',
    outdoor: true,
    style: RoomStyle.realistic,
    backdrop: AreaBackdrop.woodedHills,
  );

  // ---- The land.
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final heights = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final h = town2Land(i + town2West, town2Deep - town2South - j);
      heights[j * nx + i] = (h * 100).round() / 100;
    }
  }
  var t = RoomTerrain(nx: nx, nz: nz, heights: heights);
  void dab(double x, double u, double r, int k, String ground) => t =
      t.brush(
        TerrainTool.paint,
        x - town2West,
        town2Deep - town2South - u,
        r,
        k,
        ground: ground,
        base: d.floor,
      ) ??
      t;
  void stroke(
    List<(double, double)> pts,
    double r,
    int k,
    String ground, [
    double wobble = 0,
  ]) {
    for (var s = 0; s + 1 < pts.length; s++) {
      final (ax, au) = pts[s];
      final (bx, bu) = pts[s + 1];
      final n = math.max(
        1,
        (math.sqrt((bx - ax) * (bx - ax) + (bu - au) * (bu - au)) / (r / 3))
            .ceil(),
      );
      for (var i = 0; i <= n; i++) {
        dab(
          ax + (bx - ax) * i / n + jitter(wobble),
          au + (bu - au) * i / n + jitter(wobble),
          r * (0.85 + rnd.nextDouble() * 0.3),
          k,
          ground,
        );
      }
    }
  }

  // Dead leaves under the trees, thinning out into worn, patchy grass.
  for (var x = town2West; x <= town2West + town2Wide; x += 6) {
    for (var u = -town2South; u <= town2Deep - town2South; u += 6) {
      if (insideTown2(x, u) > 2 && offCopses(x, u) > -1) continue;
      dab(x, u, 7.5, 9, 'phLitter');
    }
  }
  for (final line in [...town2Woods.values, ...town2Copses.values]) {
    stroke(line, 5, 6, 'phLitter', 1);
    stroke(line, 8, 2, 'phLitter', 2);
  }
  for (var i = 0; i < 260; i++) {
    dab(
      jitter(56),
      60 + jitter(66),
      2 + rnd.nextDouble() * 3.5,
      2 + rnd.nextInt(3),
      i % 3 == 0 ? _dirt : 'phLitter',
    );
  }
  for (var x = -72.0; x <= -36; x += 4) {
    dab(x, 60, 8, 5, 'phMeadow');
  }
  // Bare earth along each bank's foot.
  stroke(
    [for (var x = -60.0; x <= 60; x += 3) (x, lowBank(x) - 0.4)],
    1.8,
    7,
    _dirt,
    0.4,
  );
  stroke(
    [for (var x = hallBankFrom; x <= 60; x += 3) (x, hallBank(x) - 0.4)],
    1.8,
    7,
    _dirt,
    0.4,
  );
  for (final w in town2Ways) {
    for (var i = 0; i < 2; i++) {
      stroke(w.line, w.wide / 2 + 0.4, 9, w.ground);
    }
  }
  for (final (x, u) in const [(-3.2, 110.6), (-1.6, 112.4), (-6.0, 110.6)]) {
    dab(x, u, 2.2, 9, _dirt);
  }
  // (The cobbles run out unevenly into the earth at the street's ends.)
  for (final (x, u) in const [(-5.2, 107.0), (-4.3, 18.4)]) {
    for (var i = 0; i < 3; i++) {
      dab(x, u, 2.1, 10, _stone);
    }
    for (var i = 0; i < 5; i++) {
      dab(x + jitter(1.4), u + jitter(1.8), 0.9, 6, _stone);
    }
  }
  for (var i = 0; i < 5; i++) {
    dab(town2Round.$1, town2Round.$2, town2RoundOut + 0.6, 10, _stone);
  }
  for (final line in town2Beyond.values) {
    stroke(line, 3.2, 4, 'phGrass');
    for (var i = 0; i < 2; i++) {
      stroke(line, 1.3, 9, _dirt);
    }
  }
  d = d.copyWith(terrain: () => t);

  // ---- The ways, the pond, the banks and the woods.
  final (pondX, pondU, pondWide, pondLong) = town2Pond;
  List<(int, int)> along(double Function(double) at, double from, double to) {
    final n = math.max(1, ((to - from) / 4).round());
    return [
      for (var i = 0; i <= n; i++)
        _p(from + (to - from) * i / n, at(from + (to - from) * i / n)),
    ];
  }

  d = repairRoom(
    d.copyWith(
      paths: [
        for (final w in town2Ways)
          RoomPath(
            id: w.id,
            ground: w.ground,
            width: (w.wide * 2).round(),
            points: [for (final (x, u) in w.line) _p(x, u)],
          ),
        for (final MapEntry(:key, value: line) in town2Beyond.entries)
          RoomPath(
            id: key,
            ground: _dirt,
            width: 4,
            points: [for (final (x, u) in line) _p(x, u)],
          ),
      ],
      waters: [
        RoomWater(
          id: 'pond',
          points: [_p(pondX, pondU)],
          width: pondWide,
          length: pondLong,
          depth: 1.8,
          colour: 0xFF1C2A2C,
          shore: 'phPebbles',
          beach: 1,
          wet: 0.5,
        ),
      ],
      linings: [
        for (final MapEntry(:key, value: line) in [
          ...town2Woods.entries,
          ...town2Copses.entries,
        ])
          RoomLining(
            id: key,
            kind: LiningKind.pines,
            height: 10,
            points: [for (final (x, u) in line) _p(x, u)],
          ),
        // (What was left dry between the nook's pines and the pond, either
        // side of it. By themselves, so that nothing else in the town moves.)
        for (final (i, line) in town2Shores.indexed)
          RoomLining(
            id: 'nook_shore_$i',
            kind: LiningKind.pines,
            height: 10,
            points: [for (final (x, u) in line) _p(x, u)],
          ),
        for (final (id, at, from, to) in [
          ('bank_low_left', lowBank, -61.0, town2BankUp - town2BankGap),
          ('bank_low_right', lowBank, town2BankUp + town2BankGap, 61.0),
          ('bank_hall', hallBank, hallBankFrom, 61.0),
        ])
          RoomLining(
            id: id,
            kind: LiningKind.bank,
            height: town2BankHigh,
            points: along(at, from, to),
          ),
      ],
    ),
  );
  d = repairRoom(
    d.copyWith(
      buildings: [
        for (final s in town2Buildings)
          () {
            final (x0, _, _, u1) = town2Ground(s);
            return s.block.building!.copyWith(
              id: s.block.id,
              x: _c(x0),
              z: _cz(u1),
              width: (s.block.wide * 2).round(),
              depth: (s.block.deep * 2).round(),
              facing: s.block.id == 'heal'
                  ? BuildingFacing.front
                  : BuildingFacing.left,
            );
          }(),
      ],
    ),
  );

  // ---- What stands about.
  // (How clear of the banks; [lane]: that much more before their feet,
  // where somebody jumping down lands and walks off either way.)
  double offBanks(double x, double u, double lane) => [
    for (final at in [lowBank, if (x > hallBankFrom - 6) hallBank])
      if (u - at(x) case final by) by > 0 ? by - 2 : -by - lane,
  ].reduce(math.min);
  double offWays(double x, double u) => [
    for (final w in town2Ways) w.outside(x, u),
    math.sqrt(math.pow(x - town2Round.$1, 2) + math.pow(u - town2Round.$2, 2)) -
        town2RoundOut,
  ].reduce(math.min);
  bool put(
    String type,
    double x,
    double u, {
    int? turn,
    double spread = 0,
    String? colours,
    double off = 0.4,
    double bank = 0.6,
    double lane = 2.8,
    double wood = 0.5,
    double dry = 0.8,
  }) {
    final kind = roomObjectType(type)!;
    for (var i = 0; i < (spread > 0 ? 8 : 1); i++) {
      final ox = x + (i == 0 ? 0 : jitter(spread * i / 4));
      final ou = u + (i == 0 ? 0 : jitter(spread * i / 4));
      final way = turn ?? rnd.nextInt(4);
      final (w, deep) = way.isEven ? (kind.w, kind.d) : (kind.d, kind.w);
      final half = math.min(w, deep) / 4;
      // (Its low boughs never over a road, nor in the eye of a camera
      // behind somebody walking it.)
      final clear = switch (type) {
        'ntdPineBroad' => math.max(off, 3.8),
        'ntdPineTall' || 'ntdPineLean' => math.max(off, 2.4),
        _ => off,
      };
      if (offWays(ox, ou) < half + clear ||
          offBanks(ox, ou, lane) < half + bank ||
          insideTown2(ox, ou) < wood ||
          offCopses(ox, ou) < wood) {
        continue;
      }
      final (px, pz) = inTown2(ox, ou);
      if (waterEdge(d, px, pz).$1 < dry) continue;
      final (next, _) = placeObject(
        d,
        type,
        _c(ox - w / 4),
        _cz(ou + deep / 4),
        way,
      );
      if (next == null) continue;
      d = next;
      if (colours != null) {
        d = d.withObject(d.objects.last.copyWith(colourway: () => colours));
      }
      return true;
    }
    return false;
  }

  void must(
    String type,
    double x,
    double u, {
    int turn = 0,
    String? colours,
    double off = 0.1,
  }) {
    if (!put(
      type,
      x,
      u,
      turn: turn,
      colours: colours,
      off: off,
      bank: 0,
      lane: 0,
      wood: -9,
    )) {
      throw StateError('$type does not go at $x, $u');
    }
  }

  // Lamps the length of the street, always lit; none up at the hall.
  for (final (x, u) in const [
    (-2.4, 4.0), (3.4, 11.0), (-9.8, 26.0), (-4.0, 31.0), (8.4, 29.2), //
    (-9.4, 43.0), (-12.4, 55.0), (1.8, 53.0), (1.6, 63.6), (-10.0, 64.0), //
    (13.0, 59.6), (-5.0, 72.0), (0.6, 80.0), (-8.6, 84.0), (-9.6, 93.0), //
    (-3.2, 100.0), (-9.4, 107.0), (1.2, 112.0), (-18.0, 45.4), //
    (-24.0, 63.4), (-37.0, 60.8),
  ]) {
    must('sfLampPost', x, u, colours: 'iron');
  }
  must('vgSignpost', -1.6, 49.4);
  for (final (x, u) in town2SmallTrees) {
    must('ntdPineYoung', x, u, off: -9, colours: 'rust');
  }
  // The wood in the middle is trees all through, seen from the hall's rise.
  for (var x = -37.0; x < -17; x += 4.6) {
    for (var u = 74.0; u < 104; u += 5.2) {
      if (offCopses(x, u) > -2.4) continue;
      put(
        rnd.nextInt(3) == 0 ? 'ntdPineLean' : 'ntdPineTall',
        x + jitter(1.2),
        u + jitter(1.2),
        wood: -99,
      );
    }
  }

  // Pines standing between the buildings, as if the houses came after.
  for (final (i, (x, u)) in const [
    (-16.0, 30.0), (-17.0, 51.0), (8.0, 48.0), (10.0, 44.5), (30.0, 32.0), //
    (34.0, 38.0), (35.0, 46.0), (41.0, 48.0), (44.0, 30.0), (9.0, 66.5), //
    (27.0, 72.0), (38.0, 74.0), (44.0, 70.0), (47.0, 60.0), (30.0, 50.0), //
    (26.0, 66.0), (20.0, 82.0), (23.0, 104.0), (22.0, 119.0), (51.0, 104.0), //
    (22.0, 9.0), (28.0, 13.0), (-22.0, 9.0), (-28.0, 13.0), (41.0, 9.0), //
    (-41.0, 8.0), (-21.0, 27.5), (12.0, 12.0), (-15.0, 66.5), (-27.0, 52.0), //
    (-34.0, 49.0), (20.0, 44.5), (13.0, 85.0), (12.0, 116.0), //
  ].indexed) {
    put(
      const [
        'ntdPineBroad', 'ntdPineTall', 'ntdPineBroad', 'ntdPineLean', //
        'ntdPineTall', 'ntdDeadForked', 'ntdPineBroad',
      ][i % 7],
      x,
      u,
      spread: 1.2,
      off: 1.8,
      bank: 0.8,
    );
    for (final type in const ['ntFern', 'ntBushWide', 'ntRockMossy']) {
      if (rnd.nextInt(3) == 0) continue;
      put(type, x + jitter(3), u + jitter(3), spread: 1.6, off: 0.8);
    }
  }

  // Reeds on the pond's far side only: the near one is open to the water.
  for (var a = 2.2; a < 5.6; a += 0.17) {
    put(
      rnd.nextInt(3) == 0 ? 'ntdReedClump' : 'ntdCattails',
      pondX + math.cos(a) * (pondWide / 2 - 0.3),
      pondU + math.sin(a) * (pondLong / 2 - 0.3),
      spread: 0.5,
      dry: -0.9,
      off: 0.4,
    );
  }

  // The tall grass, both sides of the road west, higher the farther on.
  final west = [
    town2Ways.firstWhere((w) => w.id == 'road_west'),
    TownWay('', '', 2.4, town2Beyond['past_west']!),
  ];
  for (var x = -34.0; x > -76; x -= 4) {
    for (final side in const [-1, 1]) {
      var u = 60.0;
      while (west.any((w) => w.outside(x, u) < 2.1) && u > 40 && u < 90) {
        u += side * 0.5;
      }
      for (var k = 0; k < 2; k++) {
        final high = (-34 - x) / 12 + k;
        final kind = high < 1.4
            ? 'ntdGrassKnee'
            : high < 3 || k == 0
            ? 'ntdGrassDeep'
            : 'ntdGrassHead';
        put(
          rnd.nextBool() ? kind : '${kind}2',
          x,
          u + side * 4.0 * k,
          off: 0,
          wood: -1.5,
        );
      }
    }
  }
  // ---- The edge of the woods, uneven, a dead tree here and there.
  for (final line in [...town2Woods.values, ...town2Copses.values]) {
    for (var k = 0; k + 1 < line.length; k++) {
      final (ax, au) = line[k];
      final (bx, bu) = line[k + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (bu - au) * (bu - au));
      if (len < 2) continue;
      // (Onto the open ground: right of the way it is drawn.)
      final ix = (bu - au) / len, iu = -(bx - ax) / len;
      for (var s = 1.0; s < len; s += 4.2) {
        // (Along the road west close in: the tall grass has the rest.)
        final grassy = ax < -56 && bx < -56 && au > 50;
        final out =
            1.4 + rnd.nextDouble() * rnd.nextDouble() * (grassy ? 0.4 : 4);
        put(
          switch (rnd.nextInt(12)) {
            0 => 'ntdDeadClaw',
            1 => 'ntdDeadForked',
            2 => 'ntdDeadLean',
            3 || 4 => 'ntdPineLean',
            < 9 => 'ntdPineBroad',
            _ => 'ntdPineTall',
          },
          ax + (bx - ax) * s / len + ix * out,
          au + (bu - au) * s / len + iu * out,
          spread: 1,
          off: 1,
        );
      }
    }
  }
  for (final (x, u) in const [
    (-30.0, 6.0), (-34.0, 6.0), (30.0, 6.0), (34.0, 6.0), (34.0, 10.0), //
    (36.0, 56.0), (32.0, 78.0), (36.0, 78.0), (48.0, 40.0), (-26.0, 48.0), //
    (16.0, 118.0), (-40.0, 116.0), (-26.0, 117.0),
  ]) {
    put('ntdGrassKnee', x, u, spread: 1, bank: 0);
  }

  // What lies along the banks.
  for (final (at, from) in [(lowBank, -52.0), (hallBank, 27.0)]) {
    for (var x = from; x <= 52; x += 3.4) {
      if (at == lowBank && (x - town2BankUp).abs() < town2BankGap + 3) continue;
      // (At its foot only what is walked through: a rock there can shut
      // somebody who jumps down in against the bank.)
      final foot = rnd.nextInt(3) != 0;
      final kinds = [
        for (final t in const [
          'ntFern', 'ntRockMossy', 'ntFern', 'ntBushWide', 'ntRockSmall', //
          'ntGrassTuft', 'ntfStump',
        ])
          if (!foot || objectSolids(roomObjectType(t)!).isEmpty) t,
      ];
      put(
        kinds[rnd.nextInt(kinds.length)],
        x + jitter(1),
        at(x) + (foot ? -0.9 : 3.2 + rnd.nextDouble()),
        bank: 0,
        lane: 0,
        off: 0.8,
      );
    }
  }

  // (Last of all, so that nothing planted before it moves.)
  for (final (type, x, u, turn) in town2SmallTreeRocks) {
    must(type, x, u, turn: turn, off: -9);
  }

  // Plain daylight under the fog, the lamps on all the same (which windows
  // are lit is as each house has it).
  final lit = {for (final b in d.buildings) b.id: b.lit};
  d = withTimeOfDay(d, DayTime.day, lightsOn: true);
  return d.copyWith(
    buildings: [for (final b in d.buildings) b.copyWith(lit: lit[b.id])],
    marks: [
      for (final (kind, x, u, facing, to) in [
        (MarkKind.start, 0.3, 4.5, 180, ''),
        (MarkKind.start, -55.0, 59.6, 90, ''),
        (MarkKind.start, -0.2, 127.0, 0, ''),
        (MarkKind.exit, 0.0, 0.0, 0, 'First road'),
        (MarkKind.exit, -60.0, 60.0, 270, 'Road west'),
        (MarkKind.exit, 0.0, 131.0, 180, 'Road north'),
        for (final (x, u, f) in town2People) (MarkKind.npc, x, u, f, ''),
      ])
        RoomMark(
          kind,
          inTown2(x, u).$1,
          inTown2(x, u).$2,
          facing: facing,
          to: to,
        ),
    ],
  );
}
