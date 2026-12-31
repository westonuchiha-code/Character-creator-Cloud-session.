/// The road from the first town to the second: a track up a wooded hill,
/// over five earth banks. ROAD_1_PLAN.md is its plan. Like the town it is
/// all the Room Creator's own, in its realistic look.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart';

import 'blocks.dart';

/// Metres. The plan is told as you walk it: x across (the right hand of
/// somebody leaving the first town is above 0), u how far up the road
/// from the town's gate. The land is [roadWide] by [roadDeep]; the first
/// [roadSouth] m of it and the last lie past the two ends, scenery only.
const roadWide = 136.0, roadDeep = 276.0, roadSouth = 42.0;

/// The road's two ends, where a game changes places.
const roadFrom = 0.0, roadTo = 190.0;

/// ([x], [u]) of the plan in the exported file (z runs back to the town).
(double, double) onRoad(double x, double u) =>
    (x, roadDeep / 2 - roadSouth - u);

/// A bank across the road: about where, and where its one way up is.
class Bank {
  const Bank(this.id, this.u, this.up, this.turn);
  final String id;
  final double u, up, turn;

  /// Its foot at [x].
  double at(double x) =>
      u + 2.4 * math.sin(x / 11 + turn * 2) + 1.2 * math.sin(x / 5 + turn);
}

const bankHigh = 1.5, bankGap = 3.6;
const banks = [
  Bank('bank1', 34, -26, 0),
  Bank('bank2', 70, 29, 1),
  Bank('bank3', 104, -22, 2),
  Bank('bank4', 138, 26, 3),
  Bank('bank5', 168, 14, 4),
];

List<(double, double)> _curve(List<(double, double)> p) {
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

/// The track, in the stretches it is laid in. Between the first and the
/// second it is lost under the tall grass ([grassBand]).
final roadWays = [
  TownWay(
    'track_low',
    'phDirt',
    1.5,
    _curve(const [
      (0, -2),
      (1, 8),
      (-10, 18),
      (-24, 24),
      (-26, 38),
      (-16, 48),
      (4, 52),
      (20, 57),
      (29, 63),
      (29, 76),
      (16, 85),
      (-6, 88),
      (-19, 95),
      (-22, 108),
    ]),
  ),
  TownWay(
    'track_mid',
    'phDirt',
    1.5,
    _curve(const [(16, 127), (24, 131), (26, 143)]),
  ),
  TownWay(
    'track_round',
    'phDirt',
    1.5,
    _curve(const [
      (26, 143),
      (14, 147),
      (-10, 147),
      (-28, 149),
      (-32, 155),
      (-24, 160.5),
      (-4, 160.5),
      (11, 161),
      (14, 173),
    ]),
  ),
  TownWay(
    'track_top',
    'phDirt',
    1.5,
    _curve(const [(14, 173), (11, 180), (2, 186), (0, 193)]),
  ),
];

/// Where people have pushed through: no track, the ground only worn.
final roadTrodden = [
  TownWay(
    'trodden_band',
    'phDirt',
    1.2,
    _curve(const [(-22, 108), (-14, 116), (2, 121), (16, 127)]),
  ),
  TownWay(
    'trodden_short',
    'phDirt',
    1.0,
    _curve(const [(26, 143), (29, 151), (23, 160), (14, 170)]),
  ),
];

/// The track past each end, out of sight round a bend.
const roadBeyond = {
  'track_south': [
    (0.0, -2.0),
    (-1.0, -9.0),
    (-6.0, -18.0),
    (-16.0, -24.0),
    (-29.0, -25.0),
  ],
  'track_north': [
    (0.0, 193.0),
    (1.0, 201.0),
    (6.0, 210.0),
    (16.0, 216.0),
    (29.0, 217.0),
  ],
};

/// The waist-high grass right across the fourth shelf.
const grassBand = (110.5, 126.5);

/// Half the open ground's width.
double _half(double u) => 40 + 4 * math.sin(u / 17) + 2 * math.sin(u / 6);

/// The woods all round, closed past both ends, each stretch with the open
/// ground on its right.
final roadWoods = <String, List<(double, double)>>{
  'woods_west': [for (var u = -3.0; u <= 192; u += 7.5) (-_half(u), u)],
  'woods_north': [
    (-_half(192), 192),
    (-24, 197),
    (-9, 198),
    (-7, 209),
    (1, 219),
    (14, 225),
    (33, 226),
    (39, 217),
    (33, 208),
    (20, 206),
    (11, 198),
    (24, 197),
    (_half(192), 192),
  ],
  'woods_east': [for (var u = 192.0; u >= -3; u -= 7.5) (_half(u), u)],
  'woods_south': [
    (_half(-3), -3),
    (24, -7),
    (9, -7),
    (6, -18),
    (-3, -28),
    (-15, -34),
    (-33, -35),
    (-39, -25),
    (-33, -16),
    (-17, -14),
    (-10, -7),
    (-24, -7),
    (-_half(-3), -3),
  ],
};

final _ring = [for (final l in roadWoods.values) ...l];

/// How far inside the woods ([x], [u]) is (below 0: among or past them).
double insideRoad(double x, double u) {
  var inside = false;
  var near = double.infinity;
  for (var i = 0; i < _ring.length; i++) {
    final (ax, az) = _ring[i];
    final (bx, bz) = _ring[(i + 1) % _ring.length];
    if (ax == bx && az == bz) continue;
    if ((az > u) != (bz > u) && x < (bx - ax) * (u - az) / (bz - az) + ax) {
      inside = !inside;
    }
    near = math.min(
      near,
      TownWay('', '', 0, [(ax, az), (bx, bz)]).outside(x, u),
    );
  }
  return inside ? near : -near;
}

double _ease(double a, double b, double v) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// The hill as it is shaped.
double roadLand(double x, double u) {
  // (Each shelf rises a little too, so the banks stand one over another.)
  var h = 0.03 * u.clamp(0, roadTo);
  for (final b in banks) {
    final foot = b.at(x);
    final face = _ease(foot + 0.2, foot + 1.7, u);
    // The way up: a slope of earth built out from the bank.
    final top = foot + 0.2;
    final slope =
        _ease(top - 11, top, u) * 0.35 +
        ((u - top + 11) / 11).clamp(0.0, 1.0) * 0.65;
    final on = 1 - _ease(bankGap - 0.4, bankGap + 3.4, (x - b.up).abs());
    h += bankHigh * (face + (math.max(slope, face) - face) * on);
  }
  h += 0.09 * math.sin(x / 4.3 + u / 7) + 0.08 * math.sin(u / 3.7 - x / 6);
  // Rising behind the woods.
  final past = -insideRoad(x, u) - 1;
  if (past > 0) h += math.min(7, past * 0.42);
  return h;
}

/// Somebody on the road, or something to find: the plan's own numbers.
/// The first sits on the log ([roadLog]: its middle), on its left seat.
const roadLog = (-21.0, 49.25);
const roadPeople = [(-21.45, 49.25, 0), (13.5, 131.5, 45)];
const roadFinds = [(36.5, 91.5, 270), (-36.0, 132.0, 90)];

/// Stands of pine: the middle of each and how many.
const roadStands = [
  (20.0, 22.0, 5), (-4.0, 26.0, 6), (-32.0, 20.0, 5), //
  (-6.0, 60.0, 6), (-34.0, 57.0, 6), (12.0, 42.0, 4), (33.0, 46.0, 5),
  (6.0, 74.0, 6), (-26.0, 78.0, 7), (4.0, 97.0, 5), (-35.0, 95.0, 4),
  (33.0, 104.0, 4), (2.0, 134.5, 5), (35.0, 132.0, 5), (-14.0, 133.0, 4),
  (-2.0, 154.0, 5), (-20.0, 153.5, 3),
  (-20.0, 180.0, 7), (30.0, 182.0, 7), (-33.0, 172.0, 4), (26.0, 174.5, 4),
];

int _c(double x) => ((x + roadWide / 2) * 2).round();
int _cz(double u) => ((roadDeep - roadSouth - u) * 2).round();
(int, int) _p(double x, double u) => (_c(x), _cz(u));

/// The road, ready to export.
RoomDesign firstRoad() {
  final rnd = math.Random(23);
  double jitter(double by) => (rnd.nextDouble() - 0.5) * 2 * by;
  var d = RoomDesign(
    name: 'First road',
    width: (roadWide * 2).round(),
    depth: (roadDeep * 2).round(),
    floor: 'phGrass',
    outdoor: true,
    style: RoomStyle.realistic,
    backdrop: AreaBackdrop.woodedHills,
  );

  // ---- The hill.
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final heights = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final h = roadLand(i - roadWide / 2, roadDeep - roadSouth - j);
      heights[j * nx + i] = (h * 100).round() / 100;
    }
  }
  var t = RoomTerrain(nx: nx, nz: nz, heights: heights);
  void dab(double x, double u, double r, int k, String ground) => t =
      t.brush(
        TerrainTool.paint,
        x + roadWide / 2,
        roadDeep - roadSouth - u,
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
      final (ax, az) = pts[s];
      final (bx, bz) = pts[s + 1];
      final n = math.max(
        1,
        (math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)) / (r / 3))
            .ceil(),
      );
      for (var i = 0; i <= n; i++) {
        dab(
          ax + (bx - ax) * i / n + jitter(wobble),
          az + (bz - az) * i / n + jitter(wobble),
          r * (0.85 + rnd.nextDouble() * 0.3),
          k,
          ground,
        );
      }
    }
  }

  // Dead leaves under the trees, thinning out into worn, patchy grass.
  for (var x = -roadWide / 2; x <= roadWide / 2; x += 6) {
    for (var u = -roadSouth; u <= roadDeep - roadSouth; u += 6) {
      if (insideRoad(x, u) > 2) continue;
      dab(x, u, 7.5, 9, 'phLitter');
    }
  }
  for (final line in roadWoods.values) {
    stroke(line, 6, 6, 'phLitter', 1);
    stroke(line, 10, 2, 'phLitter', 2);
  }
  for (var i = 0; i < 230; i++) {
    dab(
      jitter(42),
      95 + jitter(98),
      2 + rnd.nextDouble() * 3.5,
      2 + rnd.nextInt(3),
      i % 3 == 0 ? 'phDirt' : 'phLitter',
    );
  }
  // Meadow where the grass stands tall.
  for (var x = -40.0; x <= 40; x += 4) {
    dab(x, (grassBand.$1 + grassBand.$2) / 2, 10, 5, 'phMeadow');
  }
  // Bare earth along each bank's foot.
  for (final b in banks) {
    stroke(
      [for (var x = -46.0; x <= 46; x += 3) (x, b.at(x) - 0.4)],
      1.8,
      7,
      'phDirt',
      0.4,
    );
  }
  for (final w in roadWays) {
    for (var i = 0; i < 2; i++) {
      stroke(w.line, w.wide / 2 + 0.35, 9, w.ground);
    }
  }
  for (final w in roadTrodden) {
    stroke(w.line, 1.6, 5, w.ground, 0.3);
  }
  for (final line in roadBeyond.values) {
    stroke(line, 3.2, 4, 'phGrass');
    for (var i = 0; i < 2; i++) {
      stroke(line, 1.1, 9, 'phDirt');
    }
  }
  d = d.copyWith(terrain: () => t);

  // ---- The track, the banks and the woods.
  d = repairRoom(
    d.copyWith(
      paths: [
        for (final (id, line) in [
          for (final w in roadWays) (w.id, w.line),
          for (final MapEntry(:key, :value) in roadBeyond.entries) (key, value),
        ])
          RoomPath(
            id: id,
            ground: 'phDirt',
            width: 3,
            points: [for (final (x, u) in line) _p(x, u)],
          ),
      ],
      linings: [
        for (final MapEntry(:key, value: line) in roadWoods.entries)
          RoomLining(
            id: key,
            kind: LiningKind.pines,
            height: 10,
            points: [for (final (x, u) in line) _p(x, u)],
          ),
        // (Drawn left to right, so each faces back down the road; on into
        // the trees at both ends.)
        for (final b in banks)
          for (final (side, from, to) in [
            ('left', -_half(b.u) - 4, b.up - bankGap),
            ('right', b.up + bankGap, _half(b.u) + 4),
          ])
            RoomLining(
              id: '${b.id}_$side',
              kind: LiningKind.bank,
              height: bankHigh,
              points: [
                for (
                  var i = 0, n = math.max(1, ((to - from) / 4).round());
                  i <= n;
                  i++
                )
                  _p(
                    from + (to - from) * i / n,
                    b.at(from + (to - from) * i / n),
                  ),
              ],
            ),
      ],
      fenceRuns: [
        // The town's fence, open where the track goes through.
        RoomFence(
          id: 'fence_left',
          kind: FenceKind.farm,
          points: [_p(-_half(1), 1), _p(-20, 1.5), _p(-3, 1)],
        ),
        RoomFence(
          id: 'fence_right',
          kind: FenceKind.farm,
          points: [_p(3, 1), _p(20, 1.5), _p(_half(1), 1)],
        ),
      ],
    ),
  );

  // ---- What stands about.
  final ways = [...roadWays, ...roadTrodden];
  // (How clear of the banks; [lane]: that much more before their feet,
  // where somebody jumping down lands and walks off either way.)
  double offBanks(double x, double u, double lane) => banks
      .map((b) {
        final by = u - b.at(x);
        return by > 0 ? by - 2 : -by - lane;
      })
      .reduce(math.min);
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
  }) {
    final kind = roomObjectType(type)!;
    for (var i = 0; i < (spread > 0 ? 8 : 1); i++) {
      final ox = x + (i == 0 ? 0 : jitter(spread * i / 4));
      final ou = u + (i == 0 ? 0 : jitter(spread * i / 4));
      final way = turn ?? rnd.nextInt(4);
      final (w, deep) = way.isEven ? (kind.w, kind.d) : (kind.d, kind.w);
      final half = math.min(w, deep) / 4;
      if ([for (final p in ways) p.outside(ox, ou)].reduce(math.min) <
          half + off) {
        continue;
      }
      if (offBanks(ox, ou, lane) < half + bank || insideRoad(ox, ou) < wood)
        continue;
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

  void must(String type, double x, double u, {int turn = 0, String? colours}) {
    if (!put(
      type,
      x,
      u,
      turn: turn,
      colours: colours,
      off: 0.1,
      bank: 0,
      lane: 0,
    )) {
      throw StateError('$type does not go at $x, $u');
    }
  }

  // Lamps at both ends, so each shows from the hill.
  must('sfLampPost', -2.6, 3, colours: 'iron');
  must('sfLampPost', 4.0, 3, colours: 'iron');
  must('sfLampPost', -3.4, 187.5, colours: 'iron');
  must('sfLampPost', 5.2, 188, colours: 'iron');
  must('vgSignpost', 4.6, 7.5);
  // The log somebody rests on, looking over the track.
  must('ntfLogSeat', roadLog.$1, roadLog.$2);
  // The dead end behind boulders.
  for (final (type, x, u) in const [
    ('ntRockTall', 30.5, 94.0),
    ('ntRockBoulder', 32.5, 90.0),
    ('ntRockBoulder', 29.0, 91.5),
    ('ntRockMossy', 33.5, 87.0),
    ('ntRockPile', 35.5, 95.5),
  ]) {
    put(type, x, u, spread: 0.6);
  }
  // The dead tree over the other, and dead ones leading to it.
  must('ntdDeadClaw', -34.0, 133.4);
  put('ntdDeadLean', -24, 131.5, spread: 0.6);
  put('ntdDeadForked', -12, 132, spread: 0.6);
  // One great pine in the middle of the loop, to steer by.
  put('ntdPineBroad', -30, 141.8, spread: 0.8);

  // Stands of pine out in the open ground, so no shelf is seen all at
  // once: clear of the track (the camera's room too), and with ways
  // between them to every bank's edge.
  for (final (x, u, n) in roadStands) {
    for (var i = 0; i < n; i++) {
      final a = i * 2.4 + u, out = i == 0 ? 0.0 : 1.6 + 0.75 * i;
      put(
        const [
          'ntdPineBroad',
          'ntdPineBroad',
          'ntdPineBroad',
          'ntdPineLean',
          'ntdDeadForked',
          'ntdPineBroad',
          'ntdPineBroad',
        ][(i + n) % 7],
        x + math.cos(a) * out,
        u + math.sin(a) * out,
        spread: 1,
        off: 2.4,
        bank: 0.8,
      );
    }
    for (var i = 0; i < 4; i++) {
      put(
        const ['ntFern', 'ntBushWide', 'ntRockMossy', 'ntBushRound'][i],
        x + jitter(4),
        u + jitter(4),
        spread: 2,
        off: 0.8,
      );
    }
  }

  // ---- The grass.
  void grass(
    double x0,
    double x1,
    double u0,
    double u1,
    String kind, {
    bool ragged = true,
    double off = 0.1,
  }) {
    const patch = 4.0;
    final nx = ((x1 - x0) / patch).round(), nu = ((u1 - u0) / patch).round();
    for (var j = 0; j < nu; j++) {
      for (var i = 0; i < nx; i++) {
        final edge = i == 0 || j == 0 || i == nx - 1 || j == nu - 1;
        if (ragged && edge && rnd.nextInt(3) == 0) continue;
        put(
          rnd.nextBool() ? kind : '${kind}2',
          x0 + patch * (i + 0.5),
          u0 + patch * (j + 0.5),
          off: off,
          bank: 0,
          lane: 0,
          wood: -1.5,
        );
      }
    }
  }

  grass(8, 36, 9, 29, 'ntdGrassKnee');
  grass(-38, -14, 3, 15, 'ntdGrassKnee');
  grass(-6, 22, 59, 67, 'ntdGrassKnee');
  grass(-10, 22, 40, 48, 'ntdGrassKnee');
  grass(-12, 24, 92, 100, 'ntdGrassKnee');
  // (From wood to wood, over where the track was: no way round.)
  grass(
    -48,
    48,
    grassBand.$1,
    grassBand.$2,
    'ntdGrassDeep',
    ragged: false,
    off: -99,
  );
  grass(17, 45, 145, 165, 'ntdGrassHead', ragged: false, off: -99);
  grass(-20, 8, 150, 158, 'ntdGrassDeep');

  // ---- The edge of the woods, uneven, a dead tree here and there.
  for (final line in roadWoods.values) {
    for (var k = 0; k + 1 < line.length; k++) {
      final (ax, az) = line[k];
      final (bx, bz) = line[k + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      if (len < 0.1) continue;
      // (Onto the open ground: right of the way it is drawn.)
      final ix = (bz - az) / len, iz = -(bx - ax) / len;
      for (var s = 1.0; s < len; s += 4.2) {
        final out = 1.6 + rnd.nextDouble() * rnd.nextDouble() * 5;
        put(
          switch (rnd.nextInt(12)) {
            0 => 'ntdDeadClaw',
            1 => 'ntdDeadForked',
            2 => 'ntdDeadLean',
            3 || 4 => 'ntdPineLean',
            < 9 => 'ntdPineBroad',
            _ => 'ntdPineBroad',
          },
          ax + (bx - ax) * s / len + ix * out,
          az + (bz - az) * s / len + iz * out,
          spread: 1,
          off: 1.2,
        );
      }
    }
  }
  // Under the banks and on their lips, never on a way up.
  for (final b in banks) {
    for (var x = -40.0; x <= 40; x += 3.4) {
      if ((x - b.up).abs() < bankGap + 3) continue;
      final foot = rnd.nextInt(3) != 0;
      put(
        const [
          'ntFern',
          'ntRockMossy',
          'ntFern',
          'ntBushWide',
          'ntRockSmall',
          'ntGrassTuft',
          'ntfStump',
        ][rnd.nextInt(7)],
        x + jitter(1),
        b.at(x) + (foot ? -0.9 : 3.2 + rnd.nextDouble()),
        bank: 0,
        lane: 0,
        off: 0.8,
      );
    }
  }

  return d.copyWith(
    marks: [
      for (final (kind, x, u, facing, to) in [
        (MarkKind.start, 0.3, 4.5, 180, ''),
        (MarkKind.start, 1.0, 187.5, 0, ''),
        (MarkKind.exit, 0.0, roadFrom, 0, 'First town'),
        (MarkKind.exit, 0.2, roadTo, 180, 'Second town'),
        for (final (x, u, f) in roadPeople) (MarkKind.npc, x, u, f, ''),
        for (final (x, u, f) in roadFinds) (MarkKind.chest, x, u, f, ''),
      ])
        RoomMark(
          kind,
          onRoad(x, u).$1,
          onRoad(x, u).$2,
          facing: facing,
          to: to,
        ),
    ],
  );
}
