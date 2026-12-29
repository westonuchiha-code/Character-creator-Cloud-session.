// Forks (road_fork.dart): a road splitting in two or two running into one,
// at every width, on slopes, climbs and banks: one whole surface with no
// steps or kinks for a fast car, measured on the exported .glb.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _g = RoomDesign(
  name: 'Forks',
  width: 400,
  depth: 500,
  floor: 'phGrass',
  outdoor: true,
);

RoadPiece _bend(double r, double a, {double rise = 0, double bank = 0}) =>
    RoadPiece(
      kind: RoadPieceKind.curve,
      radius: r,
      angle: a,
      rise: rise,
      bank: bank,
    );

RoomDesign _fork(
  (int, int, double) lanes, {
  bool merge = false,
  bool right = true,
  double walk = 0,
  double rise = 0,
  double bank = 0,
  double r = 120,
  StreetRails rails = StreetRails.none,
  double? forkLane,
  double after = 40,
}) {
  final (f, b, lane) = lanes;
  final side = right ? 1.0 : -1.0;
  return _g.copyWith(
    streets: [
      RoomStreet(
        id: 'main',
        points: [(200, merge ? 460 : 40)],
        heading: merge ? 180 : 0,
        walk: walk,
        edges: true,
        crossings: false,
        rails: rails,
        pieces: [
          RoadPiece(length: 60, rise: rise),
          _bend(r, -30 * side, rise: rise, bank: bank),
          RoadPiece(length: 40, rise: rise / 2),
        ],
      ).withLanes(forward: f, backward: b, lane: lane),
      RoomStreet(
        id: 'fork',
        points: const [(0, 0)],
        walk: walk,
        edges: true,
        crossings: false,
        rails: rails,
        fork: RoadFork(street: 'main', at: 58, right: right),
        pieces: [
          _bend(r, 30 * side, rise: -rise / 2),
          RoadPiece(length: after, rise: -rise / 2),
        ],
      ).withLanes(forward: f, backward: b, lane: forkLane ?? lane),
    ],
  );
}

/// The export of [d]: its road whole across its fork, no step anywhere,
/// and no kink along any lane for a car at speed.
Future<List<Map>> _whole(RoomDesign d, String why) async {
  final (:node, :roads, json: _) = await exportedRoads(d);
  final all = RoadFaces(
    node,
    (n) => !n.endsWith('_shine') && !n.startsWith('sky') && !n.contains('rail'),
    flat: 0,
  );
  final net = streetNetOf(d);
  final i = net.streets.indexWhere((s) => s.id == 'fork');
  final f = net.forkOf(i)!;
  expect(f.parts, isTrue, reason: why);
  // Right across both from before the fork to past its nose.
  final (nx, nz) = net.at(i, f.len);
  final (sx, sz) = net.at(i, 0);
  final x0 = math.min(nx, sx) - 25, x1 = math.max(nx, sx) + 25;
  final z0 = math.min(nz, sz) - 12, z1 = math.max(nz, sz) + 25;
  const by = 0.31;
  var worst = 0.0, where = '';
  for (var x = x0; x < x1; x += by) {
    for (var z = z0; z < z1; z += by) {
      if (net.road(x, z) > -0.35) continue;
      final p = all.top(x, z);
      expect(p, isNotNull, reason: 'hole at $x $z: $why');
      for (final (dx, dz) in const [(by, 0.0), (0.0, by)]) {
        if (net.road(x + dx, z + dz) > -0.35) continue;
        final q = all.top(x + dx, z + dz)!;
        if ((p! - q).abs() > worst) {
          worst = (p - q).abs();
          where = '$x $z';
        }
      }
    }
  }
  // (0.31 m at the steepest climb there is: 0.066; a bank's 12 degrees.)
  expect(worst, lessThan(0.09), reason: 'step at $where: $why');
  var kink = 0.0, belly = 0.0;
  for (final lane in roads.expand((r) => (r['lanes']! as List).cast<Map>())) {
    final ps = (lane['points'] as List).cast<List>();
    double? before;
    for (var k = 1; k < ps.length; k++) {
      final [ax, ay, az] = ps[k - 1].cast<num>();
      final [bx, _, bz] = ps[k].cast<num>();
      final long = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
      final n = (long / 0.5).ceil();
      for (var q = 0; q < n; q++) {
        final x = ax + (bx - ax) * q / n, z = az + (bz - az) * q / n;
        final y = all.top(x.toDouble(), z.toDouble());
        final y2 = all.top(
          x + (bx - ax) / long * 2.4,
          z + (bz - az) / long * 2.4,
        );
        if (y == null || y2 == null || net.road(x, z) > -0.5) continue;
        if (q == 0) expect(y, closeTo(ay, 0.05), reason: 'lane point: $why');
        final mid = all.top(
          x + (bx - ax) / long * 1.2,
          z + (bz - az) / long * 1.2,
        );
        if (mid != null) belly = math.max(belly, mid - (y + y2) / 2);
        final slope = (y2 - y) / 2.4;
        if (before != null) kink = math.max(kink, (slope - before).abs());
        before = slope;
      }
    }
  }
  // (A car's length on, half a metre later: under 2 degrees of change.)
  expect(kink, lessThan(0.03), reason: 'kink: $why');
  // (The lowest car's belly clears it: 12.5 cm, 8 left over.)
  expect(belly, lessThan(0.045), reason: 'belly: $why');
  return roads;
}

void main() {
  const widths = [(1, 1, 4.0), (3, 0, 3.67), (2, 2, 3.5), (3, 3, 3.67)];

  test('saved with the design; gone when its road is', () {
    final d = _fork((1, 1, 4));
    final s = d.streets.last;
    expect(RoomStreet.fromJson(s.toJson()), s);
    expect(d.streets.first.toJson().containsKey('fork'), isFalse);
    // (A ring of forks, or none to fork from: each on its own.)
    for (final streets in [
      [s],
      [s, d.streets.first.copyWith(fork: () => const RoadFork(street: 'fork'))],
    ]) {
      final net = streetNetOf(d.copyWith(streets: streets));
      expect(net.forkOf(0), isNull);
      expect(net.length(0), greaterThan(90));
    }
  });

  for (final (name, make)
      in <(String, RoomDesign Function((int, int, double)))>[
        ('level', _fork),
        ('with pavements, to the left', (l) => _fork(l, walk: 2, right: false)),
        ('climbing 1 in 10', (l) => _fork(l, rise: 6)),
        ('falling, tighter', (l) => _fork(l, rise: -3, r: 60, after: 90)),
        ('off a banked bend', (l) => _fork(l, bank: 8, rise: 3)),
        (
          'on a mountain road',
          (l) {
            final d = _fork(l, rise: 5);
            return d.copyWith(
              streets: [
                for (final s in d.streets)
                  s.copyWith(
                    pieces: [
                      for (final p in s.pieces)
                        p.copyWith(
                          hill: () =>
                              const RoadHill(side: HillSide.left, high: 6),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
        (
          'over a hill',
          (l) => _fork(l, walk: 1.5).copyWith(
            terrain: () => terrainFrom(
              _g,
              (x, z) => 5 * math.sin(x / 35) * math.cos(z / 45),
              (x, z) => 'phGrass',
            ),
          ),
        ),
      ]) {
    test('a fork $name, 8 to 22 m wide: whole, no step, no kink', () async {
      for (final l in widths) {
        await _whole(make(l), '$name $l');
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('its data: each lane linked, where they part, the rails round it, and '
      'what does not work marked', () async {
    final roads = await _whole(
      _fork((2, 2, 3.5), rails: StreetRails.both, rise: 4),
      'rails',
    );
    final main = roads.first, fork = roads.last;
    final f = fork['fork']! as Map;
    expect((f['street'], f['kind'], f['side']), ('main', 'split', 'right'));
    final over = (f['over'] as num).toDouble();
    expect(over, inInclusiveRange(20, 60));
    expect((main['forks']! as List).single, containsPair('street', 'fork'));
    for (final l in (fork['lanes']! as List).cast<Map>()) {
      final n = (l['id'] as String).split('_').last;
      final away = l['direction'] == 'forward';
      expect(l[away ? 'divergesFrom' : 'mergesInto'], 'main_$n');
      final its = (main['lanes']! as List).cast<Map>().firstWhere(
        (m) => m['id'] == 'main_$n',
      );
      expect(
        (its[away ? 'exits' : 'entries'] as List).single,
        containsPair('lane', l['id']),
      );
    }
    expect((fork['ends']! as List).first, containsPair('open', false));
    // Its far rail starts where the road's stops; the two that face each
    // other start past the nose.
    List<Map> rails(Map r, String side) => (r['rails'] as List)
        .cast<Map>()
        .where((x) => x['side'] == side)
        .toList();
    expect(rails(main, 'left').single['from'], 0);
    expect(rails(main, 'right'), hasLength(2));
    final a = ((rails(main, 'right').first['points'] as List).last as List)
        .cast<num>();
    final b = ((rails(fork, 'right').single['points'] as List).first as List)
        .cast<num>();
    expect(
      math.sqrt(math.pow(a[0] - b[0], 2) + math.pow(a[2] - b[2], 2)),
      // (Less than a car's width.)
      lessThan(1.2),
    );
    expect((rails(fork, 'left').single['from'] as num), greaterThan(over));
    List kinds(RoomDesign d) => [
      for (final m in (streetGameData(d).last['marks']! as List).cast<Map>())
        m['kind'],
    ];
    expect(kinds(_fork((2, 2, 3.5))), isEmpty);
    expect(kinds(_fork((1, 1, 3), forkLane: 5)), contains('forkWider'));
    expect(kinds(_fork((1, 1, 4), rise: -6, r: 60)), contains('forkSteep'));
    final d = _fork((1, 1, 4));
    expect(
      kinds(
        d.copyWith(
          streets: [
            d.streets.first,
            d.streets.last.copyWith(pieces: const [RoadPiece(length: 40)]),
          ],
        ),
      ),
      contains('forkNeverParts'),
    );
  });
}
