/// The cedar pass: a ready-made forest area (100 × 100 m, master list
/// step 10j8), a racetrack first: a two-lane mountain road shut in the
/// whole way by cedars, rock and rail, mountains behind.
///
/// The road comes in high at the back edge and winds 9 m down to the
/// front edge: a left sweep, a tunnel through a rock spur, a hairpin to
/// the right with a guardrail and chevron boards over the drop, a
/// straight under a cut rock face, a left turn and a bridge over a
/// stream. An old logging chute goes straight on at the first bend,
/// down through the wood and back in across the last (a dirt shortcut:
/// most of the loop saved, and steep), marker posts at its two mouths.
/// Below the rock face a clearing with a wayside shrine and the great
/// cedar. The road is lined the whole way (linings.dart: walls of cedars
/// that follow its bends, cut rock along the cuttings and the lower
/// straight, the tunnel's mouths set into them), groves over the hills
/// behind, lamps down the road, lit from dusk. The road's open ends lie
/// on the area's edges, where the next area's join.
///
/// The land is made to the road: a level shelf either side of it at the
/// road's own height (where the tree walls, the rock and the tunnel
/// stand), then banks, the spur and the hills.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'catalogue.dart';
import 'design.dart';
import 'rules.dart';

/// The cedar pass (see the library comment).
final RoomDesign forestSample = _forest();

/// How far the pass drops from its top (the back edge) to its foot.
const forestDrop = 9.0;

/// Why things were not placed (for the sheet tool).
final _missed = <String, String>{};

/// What [forestSample] could not place, by type.
Map<String, String> get forestSampleMissed => _missed;

/// The road's height over its foot [s] metres along it: level through
/// the tunnel and over the bridge, steepest round the hairpin.
double _passHeight(double s) {
  const steps = [
    (0.0, 10.0),
    (37.0, 8.5),
    (62.0, 8.5),
    (103.0, 5.0),
    (133.0, 3.6),
    (155.0, 2.4),
    (161.0, 2.0),
    (173.0, 2.0),
    (190.0, 1.0),
  ];
  for (var i = 0; i + 1 < steps.length; i++) {
    final (s0, h0) = steps[i];
    final (s1, h1) = steps[i + 1];
    if (s <= s1) return h0 + (h1 - h0) * ((s - s0) / (s1 - s0)).clamp(0, 1);
  }
  return steps.last.$2;
}

RoomDesign _forest() {
  var d = const RoomDesign(
    name: 'Cedar pass',
    width: 200,
    depth: 200,
    floor: 'phMeadow',
    outdoor: true,
    sky: 0xFF7CB4E8,
    skyFade: SkyFade(0xFFD4E6EC),
    backdrop: AreaBackdrop.mountains,
  );
  final road = const RoomStreet(
    id: 'pass',
    points: [(52, 0)],
    walk: 0,
    kerb: 0.1,
    style: StreetStyle.plain,
    edges: true,
    crossings: false,
    rails: StreetRails.left,
    pieces: [
      RoadPiece(length: 6),
      RoadPiece(kind: RoadPieceKind.curve, radius: 20, angle: -90),
      RoadPiece(length: 24),
      RoadPiece(kind: RoadPieceKind.curve, radius: 13, angle: 180),
      RoadPiece(length: 30),
      RoadPiece(kind: RoadPieceKind.curve, radius: 14, angle: -90),
      RoadPiece(length: 6),
      RoadPiece(length: 12, bridge: true),
      RoadPiece(length: 16),
    ],
  ).withLanes(forward: 1, backward: 1, lane: 3.25);
  const stream = RoomWater(
    id: 'stream',
    kind: WaterKind.river,
    points: [(0, 146), (30, 154), (52, 157), (90, 164), (140, 176), (199, 186)],
    width: 3.5,
    depth: 0.7,
    shore: 'phPebbles',
    beach: 1.2,
  );

  // ---- The road's line (laid flat first, to find it): room metres.
  final flat = repairRoom(
    d.copyWith(terrain: () => RoomTerrain.flat(d), streets: [road]),
  );
  final net = streetNetOf(flat);
  final length = net.length(0);
  final line = <(double, double, double, double)>[
    for (var s = 0.0; s <= length; s += 1)
      () {
        final (x, z, _, _) = net.frameAt(0, s);
        return (x, z, _passHeight(s), s);
      }(),
  ];
  (double, double) at(double s) {
    final (x, z, _, _) = net.frameAt(0, s);
    return (x, z);
  }

  // (The tunnel's stretch of the upper straight, the lower straight
  // under the rock face, the chute from the first bend to the last.)
  const tunnelA = 43.0, tunnelB = 55.0;
  final (_, uz) = at(49);
  final (lx0, lz) = at(105);
  final (lx1, _) = at(131);
  final (cx0, cz0) = at(8);
  final (cx1, cz1) = at(152);
  // (Straight on where the road bends, down through the wood 6 m off
  // the road, and back in across the last bend's outside.)
  final chuteWay = [
    (cx0 - 1.2, cz0 + 3.0),
    (cx0 - 6.5, cz0 + 13.0),
    (cx1 - 7.5, cz1 - 13.0),
    (cx1 - 2.2, cz1 - 2.0),
  ];
  final chuteLens = [
    for (var k = 0; k + 1 < chuteWay.length; k++)
      math.sqrt(
        math.pow(chuteWay[k + 1].$1 - chuteWay[k].$1, 2) +
            math.pow(chuteWay[k + 1].$2 - chuteWay[k].$2, 2),
      ),
  ];
  final chuteLen = chuteLens.reduce((a, b) => a + b);
  final chute = [
    for (var k = 0; k <= 20; k++)
      () {
        var at = chuteLen * k / 20, leg = 0;
        while (leg < chuteLens.length - 1 && at > chuteLens[leg]) {
          at -= chuteLens[leg];
          leg++;
        }
        final t = at / chuteLens[leg];
        final (ax, az) = chuteWay[leg];
        final (bx, bz) = chuteWay[leg + 1];
        return (
          ax + (bx - ax) * t,
          az + (bz - az) * t,
          _passHeight(8) + (_passHeight(152) - _passHeight(8)) * k / 20,
        );
      }(),
  ];
  final brook = [for (final (cx, cz) in stream.points) d.cellCentre(cx, cz)];
  final clearing = ((lx0 + lx1) / 2 + 2, lz + 12.0);

  double smooth(double t) {
    final u = t.clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  double toLine(List<(double, double)> pts, double x, double z) {
    var best = double.infinity;
    for (var i = 0; i + 1 < pts.length; i++) {
      final (ax, az) = pts[i];
      final (bx, bz) = pts[i + 1];
      final dx = bx - ax, dz = bz - az;
      final t = (((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)).clamp(
        0.0,
        1.0,
      );
      best = math.min(
        best,
        math.sqrt(math.pow(x - ax - dx * t, 2) + math.pow(z - az - dz * t, 2)),
      );
    }
    return best;
  }

  final chuteLine = [for (final (x, z, _) in chute) (x, z)];

  // The land at ([x], [z]) (room metres).
  double land(double x, double z) {
    // (The road's and the chute's heights carried out over the land:
    // the nearer a stretch, the more it counts.)
    var sum = 0.0, weight = 0.0, near2 = double.infinity, nearS = 0.0;
    for (final (rx, rz, ry, s) in line) {
      final dd = (x - rx) * (x - rx) + (z - rz) * (z - rz);
      if (dd < near2) {
        near2 = dd;
        nearS = s;
      }
      final w = 1 / (dd * dd + 1);
      sum += ry * w;
      weight += w;
    }
    for (final (px, pz, py) in chute) {
      final dd = (x - px) * (x - px) + (z - pz) * (z - pz);
      final w = 3 / (dd * dd + 1);
      sum += py * w;
      weight += w;
    }
    final near = math.sqrt(near2);
    var h = sum / weight;
    final toChute = toLine(chuteLine, x, z);
    final (kx, kz) = clearing;
    final toClearing = math.sqrt((x - kx) * (x - kx) + (z - kz) * (z - kz));
    final open = smooth((toChute - 2.5) / 3) * smooth((toClearing - 8) / 5);
    // The rock spur the tunnel runs through.
    if (nearS >= tunnelA && nearS <= tunnelB && (z - uz).abs() < 18) {
      return h + 6.9 * smooth(near - 6.2);
    }
    // The cuttings either end of the tunnel.
    if (nearS > tunnelA - 6 && nearS < tunnelB + 6 && (z - uz).abs() < 18) {
      return h + 4.75 * smooth(near - 6.9);
    }
    // The cut rock face over the lower straight: the land between the
    // straights stands at the upper road's height.
    final north = lz - z;
    if (x > lx1 - 1 && x < lx0 + 1 && north > 0 && north < (lz - uz) - 7.5) {
      final top = _passHeight(tunnelB);
      final foot = _passHeight(105 + (lx0 - x).clamp(0.0, 28.0));
      return foot + (top - foot) * smooth(north - 6.9);
    }
    // Banks beside the shelf, low hills beyond; the stream's valley.
    final hills =
        1.0 +
        1.0 * math.sin(x * 0.05 + 1.0) * math.cos(z * 0.045 + 0.4) +
        0.3 * math.sin(x * 0.12 + z * 0.1);
    h +=
        open *
        (0.5 * smooth((near - 11) / 8) +
            math.max(0.0, hills) * smooth((near - 16) / 14));
    // (The hillsides in terraces, as a planted cedar wood's: level
    // treads the groves stand on, short steep risers between.)
    const tread = 1.5;
    final level = (h / tread).floorToDouble();
    final stepped = (level + smooth((h / tread - level - 0.35) / 0.3)) * tread;
    h += (stepped - h) * open * smooth((near - 9.5) / 4);
    h -= 1.5 * (1 - smooth(toLine(brook, x, z) / 7)) * smooth((near - 3) / 6);
    return h;
  }

  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final heights = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      // (To the centimetre, as a terrain is saved.)
      final h = land(
        i * d.widthM / (nx - 1) - d.widthM / 2,
        j * d.depthM / (nz - 1) - d.depthM / 2,
      );
      heights[j * nx + i] = (h * 100).round() / 100;
    }
  }
  var t = RoomTerrain(nx: nx, nz: nz, heights: heights);
  final rnd = math.Random(23);
  void paint(double x, double z, double r, int k, String ground) {
    t =
        t.brush(
          TerrainTool.paint,
          x + d.widthM / 2,
          z + d.depthM / 2,
          r,
          k,
          ground: ground,
          base: d.floor,
        ) ??
        t;
  }

  // ---- The ground: moss in drifts under the trees, grass along the
  // road's verges and over the clearing.
  for (var i = 0; i < 60; i++) {
    paint(
      rnd.nextDouble() * 96 - 48,
      rnd.nextDouble() * 96 - 48,
      3 + rnd.nextDouble() * 5,
      3 + rnd.nextInt(4),
      'phLitter',
    );
  }
  for (var s = 0.0; s < length; s += 3) {
    final (x, z) = at(s);
    paint(x, z, 7, 7, 'phGrass');
  }
  paint(clearing.$1, clearing.$2, 8, 8, 'phGrass');
  int cellX(double x) => ((x + d.widthM / 2) / RoomDesign.cell).round();
  int cellZ(double z) => ((z + d.depthM / 2) / RoomDesign.cell).round();
  d = repairRoom(
    d.copyWith(
      terrain: () => t,
      streets: [road],
      waters: const [stream],
      paths: [
        // (The logging chute.)
        RoomPath(
          id: 'chute',
          points: [for (final (x, z) in chuteWay) (cellX(x), cellZ(z))],
          ground: 'phDirt',
          width: 5,
          shortcut: true,
        ),
        // (From the road to the shrine.)
        RoomPath(
          id: 'shrinePath',
          points: [
            for (final dz in const [4.0, 9.0])
              (cellX(clearing.$1), cellZ(lz + dz)),
          ],
          ground: 'phGravel',
          width: 4,
        ),
      ],
      linings: [
        // (Cedars close along both sides, round the bends too, open at
        // the chute's two mouths, the clearing and the bridge.)
        for (final (n, right, a, b) in const [
          (1, false, 0.0, 36.6),
          (2, false, 61.8, 105.0),
          (3, false, 128.5, 159.0),
          (4, false, 173.5, 188.2),
          (5, true, 0.0, 5.0),
          (6, true, 17.0, 36.6),
          (7, true, 61.8, 101.6),
          (8, true, 133.6, 143.0),
          (9, true, 173.5, 188.2),
        ])
          RoomLining(
            id: 'cedars$n',
            street: 'pass',
            right: right,
            from: a / length,
            to: b / length,
            out: right ? 0.9 : 1.3,
            height: 12.5 + n % 3,
          ).fitted(),
        // (Cut rock: the cuttings either end of the tunnel, and the
        // uphill side of the lower straight.)
        for (final (n, right, a, b) in const [
          (1, false, 36.6, 43.2),
          (2, true, 36.6, 43.2),
          (3, false, 54.8, 61.8),
          (4, true, 54.8, 61.8),
          (5, true, 101.6, 133.6),
        ])
          RoomLining(
            id: 'rock$n',
            kind: LiningKind.rock,
            street: 'pass',
            right: right,
            from: a / length,
            to: b / length,
            out: right ? 1.6 : 1.0,
            height: n == 5 ? 4.4 : 4.6,
          ).fitted(),
        // (Round the back of the shrine's clearing.)
        RoomLining(
          id: 'cedarsShrine',
          height: 14,
          points: [
            (cellX(clearing.$1 + 14), cellZ(lz + 9)),
            (cellX(clearing.$1 + 14), cellZ(lz + 22)),
            (cellX(clearing.$1 - 14), cellZ(lz + 22)),
            (cellX(clearing.$1 - 14), cellZ(lz + 9)),
          ],
        ),
      ],
    ),
  );

  // ---- The things (room metres, each one's middle).
  final streets = streetNetOf(d);
  // (Where the linings stand: points down their middles, and how far
  // each reaches from there.)
  final lined = <(double, double, double)>[
    for (final run in liningLayout(d))
      for (final sp in run.spans)
        for (final p in sp.points)
          () {
            final deep = run.lining.kind == LiningKind.rock ? 1.9 : 3.7;
            final mid = (deep - 0.8) / 2;
            return (
              sp.x + p.x + p.bx * mid,
              sp.z + p.z + p.bz * mid,
              (deep + 0.8) / 2 + 0.3,
            );
          }(),
  ];
  bool put(
    String type,
    double x,
    double z,
    int turn, {
    double clear = 0,
    String? colourway,
  }) {
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    if (clear > 0) {
      // (Its middle [clear] from the road's edge, off the chute and out
      // of the stream.)
      final half = math.max(fw, fd) * RoomDesign.cell / 2;
      if (streets.outer(x, z) < clear) return false;
      if (toLine(chuteLine, x, z) < 2.2 + half) return false;
      if (waterEdge(d, x, z).$1 < 1.0 + half) return false;
      // (Not in a wall of cedars or a rock face.)
      for (final (lx, lz2, reach) in lined) {
        final dx = x - lx, dz = z - lz2;
        if (dx * dx + dz * dz < (reach + half) * (reach + half)) return false;
      }
    }
    final (next, why) = placeObject(
      d,
      type,
      ((x + d.widthM / 2) / RoomDesign.cell - fw / 2).round(),
      ((z + d.depthM / 2) / RoomDesign.cell - fd / 2).round(),
      turn,
    );
    if (next == null) {
      _missed[type] = '${_missed[type] ?? ''} $why';
      return false;
    }
    d = next;
    if (colourway != null) {
      d = d.withObject(d.objects.last.copyWith(colourway: () => colourway));
    }
    return true;
  }

  // (The quarter turn that faces a thing at ([x], [z]) toward ([tx],
  // [tz]): its front is +z.)
  int facing(double x, double z, double tx, double tz) {
    final dx = tx - x, dz = tz - z;
    return dx.abs() > dz.abs() ? (dx > 0 ? 1 : 3) : (dz > 0 ? 0 : 2);
  }

  // The tunnel: a mouth, a section, a mouth, along the upper straight.
  final (tx0, _) = at(tunnelA + 1);
  final (tx1, _) = at(tunnelB - 1);
  put('rdTunnelMouth', tx0, uz, tx1 > tx0 ? 3 : 1);
  put('rdTunnelBore', (tx0 + tx1) / 2, uz, 1);
  put('rdTunnelMouth', tx1, uz, tx1 > tx0 ? 1 : 3);
  // The clearing: the shrine facing the road, the great cedar behind
  // it, lantern posts by the path, rope along the road's edge.
  final (kx, kz) = clearing;
  put('frShrine', kx, kz + 1, 2);
  put('ntfCedarGiant', kx + 6.5, kz + 2.5, 0);
  put('sfLampPost', kx - 3.2, kz - 5.5, 0);
  put('sfLampPost', kx + 3.2, kz - 5.5, 0);
  for (final dx in const [-11.0, -9.0, -7.0, -5.0, 5.0, 7.0, 9.0, 11.0]) {
    put('frRopeFence', kx + dx, lz + 5.6, 0);
  }
  put('ntfLog', kx - 6, kz + 3, 1);
  put('ntfStump', kx - 4.5, kz - 1, 0);

  // Chevron boards round the outside of the hairpin, facing the way a
  // car comes down, and at the two left bends.
  final (hx, hz) = at(62 + 20.4);
  for (final (a, turn) in const [
    (-50.0, 3),
    (-20.0, 3),
    (10.0, 3),
    (40.0, 2),
    (65.0, 2),
  ]) {
    final r = a * math.pi / 180;
    put(
      'tkChevronR',
      hx - 13 + 18.2 * math.cos(r),
      hz + 18.2 * math.sin(r),
      turn,
    );
  }
  for (final (s, turn) in const [
    (16.0, 2),
    (26.0, 3),
    (140.0, 1),
    (148.0, 2),
  ]) {
    final (x, z, fx, fz) = net.frameAt(0, s);
    // (On the outside of a left bend: the driver's right.)
    put('tkChevronL', x - fz * 4.4, z + fx * 4.4, turn);
  }

  // Marker posts either side of the chute's two mouths.
  for (final (a, b) in [(0, 1), (3, 2)]) {
    final (mx, mz) = chuteWay[a];
    final (nx2, nz2) = chuteWay[b];
    final l = math.sqrt(math.pow(nx2 - mx, 2) + math.pow(nz2 - mz, 2));
    final ux = (nx2 - mx) / l, uz2 = (nz2 - mz) / l;
    for (final along in const [3.2, 5.6]) {
      for (final side in const [-1.0, 1.0]) {
        put(
          'tkMarkerPost',
          mx + ux * along - uz2 * side * 2.1,
          mz + uz2 * along + ux * side * 2.1,
          0,
        );
      }
    }
  }
  // Lamps down the rail's side of the road (lit from dusk), none in the
  // tunnel or on the bridge.
  for (var s = 10.0; s < length; s += 18) {
    if ((s > tunnelA - 2 && s < tunnelB + 2) || (s > 160 && s < 174)) continue;
    final (x, z, fx, fz) = net.frameAt(0, s);
    final lx = x + fz * 4.1, lz2 = z - fx * 4.1;
    put('sfLampTall', lx, lz2, facing(lx, lz2, x, z));
  }
  // A grove, or what there is room for.
  bool trees(double x, double z, int turn, {double clear = 4.2}) =>
      put('ntfCedarGrove', x, z, turn, clear: clear) ||
      put('ntfCedarStand', x, z, turn, clear: clear - 1.0) ||
      put('ntfCedar', x, z, turn, clear: clear - 2.0);
  // The wood behind the roadside walls, over the hills: groves on the
  // terraces, a stand or one cedar where there is less room.
  for (var j = 0; j < 17 && d.objects.length < 182; j++) {
    for (var i = 0; i < 17 && d.objects.length < 182; i++) {
      final x0 = -46 + i * 5.8 + (j.isOdd ? 2.9 : 0), z0 = -46 + j * 5.8;
      final (dkx, dkz) = (x0 - kx, z0 - kz);
      if (dkx * dkx + dkz * dkz < 72) continue;
      for (var k = 0; k < 4; k++) {
        final x = x0 + (k == 0 ? 0 : (rnd.nextDouble() - 0.5) * 5);
        final z = z0 + (k == 0 ? 0 : (rnd.nextDouble() - 0.5) * 5);
        if (k < 3
            ? put('ntfCedarGrove', x, z, (i + j) % 4, clear: 4.2)
            : trees(x, z, (i + j) % 4)) {
          break;
        }
      }
    }
  }
  // Undergrowth and stones in what room is left.
  for (var i = 0; i < 90 && d.objects.length < 198; i++) {
    put(
      const [
        'ntFern',
        'ntBushRound',
        'ntRockMossy',
        'ntFern',
        'ntfStump',
        'ntRockBoulder',
      ][i % 6],
      rnd.nextDouble() * 94 - 47,
      rnd.nextDouble() * 94 - 47,
      rnd.nextInt(4),
      clear: 1.4,
    );
  }

  // ---- The marked spots: where a car starts (the top of the pass), the
  // two ways out, someone at the shrine, a pick-up on the chute.
  final (sx, sz) = at(3);
  final (ex, _) = at(length - 1);
  // (To the centimetre, as a mark is saved.)
  double r2(double v) => (v * 100).roundToDouble() / 100;
  return d.copyWith(
    marks: [
      RoomMark(MarkKind.start, r2(sx + 1.6), r2(sz), facing: 0),
      RoomMark(MarkKind.exit, r2(sx), -49.5, facing: 180, to: 'Upper road'),
      RoomMark(MarkKind.exit, r2(ex), 49.5, facing: 0, to: 'Lower road'),
      RoomMark(MarkKind.npc, r2(kx - 1.5), r2(kz - 2.5), facing: 180),
      RoomMark(MarkKind.chest, r2(chute[10].$1), r2(chute[10].$2), facing: 0),
    ],
  );
}
