// The open-world road system, step 2 (streets.dart, grade.dart,
// street_build.dart, road_data.dart; master list 10j2): ramps (pieces that
// climb or fall), bridges and overpasses (a deck on piers over a road or
// a dip, the land left as it is under it), slip roads (on- and off-ramps
// joining a divided highway), and what a game reads back from the .glb:
// lanes at their real heights, slip lanes linked to the highway's lanes,
// bridges with the room under them, and markers where a combination
// works badly.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A flat 100 m area with [streets].
RoomDesign _area(List<RoomStreet> streets) {
  final d = const RoomDesign(
    name: 'Roads',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d), streets: streets);
}

/// A two-lane road from the front edge's middle, back along +Z.
RoomStreet _road(List<RoadPiece> pieces, {String id = 'r'}) => RoomStreet(
  id: id,
  points: const [(100, 4)],
  pieces: pieces,
).withLanes(forward: 1, backward: 1, lane: 3);

/// A divided highway (2 + 2, 3.5 m lanes, a 3 m median) along +Z.
RoomStreet _highway(List<RoadPiece> pieces) => RoomStreet(
  id: 'hw',
  points: const [(100, 4)],
  walk: 0,
  kerb: 0.15,
  style: StreetStyle.plain,
  centre: StreetLine.none,
  edges: true,
  crossings: false,
  pieces: pieces,
).withLanes(forward: 2, backward: 2, lane: 3.5, median: 3);

/// A one-lane slip road of the highway.
RoomStreet _slip(String id, double at, SlipKind kind, {bool right = true}) =>
    RoomStreet(
      id: id,
      points: const [(100, 100)],
      walk: 0,
      edges: true,
      crossings: false,
      slip: RoadSlip(street: 'hw', at: at, right: right, kind: kind),
      pieces: [
        RoadPiece(
          kind: RoadPieceKind.curve,
          radius: 50,
          angle: kind == SlipKind.off ? 15 : -15,
        ),
        const RoadPiece(length: 20),
      ],
    ).withLanes(forward: 1, backward: 0, lane: 3.75);

List<Map> _roads(RoomDesign d) =>
    ((glbJson(exportRoomGlb(d))['extras']! as Map)['roads'] as List)
        .cast<Map>();

Map _lane(List<Map> roads, String id) => roads
    .expand((r) => (r['lanes'] as List).cast<Map>())
    .firstWhere((l) => l['id'] == id);

List<Map> _marks(List<Map> roads, String street) =>
    (roads.firstWhere((r) => r['id'] == street)['marks'] as List).cast<Map>();

void main() {
  test('saved with the design; old pieces save as they always did', () {
    const p = RoadPiece(length: 30, rise: 2, bridge: true);
    expect(RoadPiece.fromJson(p.toJson()), p);
    expect(const RoadPiece(length: 30).toJson().keys, isNot(contains('rise')));
    expect(
      const RoadPiece(length: 30).toJson().keys,
      isNot(contains('bridge')),
    );
    // No steeper than the Track kit's ramps.
    expect(
      const RoadPiece(length: 10, rise: 9).fitted.rise,
      closeTo(RoadPiece.maxRiseFor(10), 1e-9),
    );
    final s = _slip('on', 70, SlipKind.on);
    expect(RoomStreet.fromJson(s.toJson()), s);
    // A slip road's lanes all run one way: an on-ramp's back to the road.
    final f = s.copyWith(forward: 2, backward: 1).fitted;
    expect((f.forward, f.backward), (0, 2));
    final d = _area([
      _highway([const RoadPiece(length: 90)]),
      s,
    ]);
    expect(RoomDesign.fromJson(d.toJson()), d);
  });

  test('a ramp: one smooth climb through its pieces, level at its ends', () {
    final d = _area([
      _road([
        const RoadPiece(length: 10),
        const RoadPiece(length: 20, rise: 1.5),
        const RoadPiece(length: 20, rise: 1.5),
        const RoadPiece(length: 10),
      ]),
    ]);
    final net = streetNetOf(d);
    expect(net.elevAt(0, 5), 0);
    expect(net.elevAt(0, 30), closeTo(1.5, 1e-9));
    expect(net.elevAt(0, 55), closeTo(3, 1e-9));
    var last = 0.0, steepest = 0.0;
    for (var s = 0.0; s <= 60; s += 0.5) {
      final h = net.elevAt(0, s);
      expect(h, greaterThanOrEqualTo(last - 1e-9));
      steepest = math.max(steepest, (h - last) / 0.5);
      last = h;
    }
    expect(math.atan(steepest) * 180 / math.pi, lessThan(RoadPiece.maxGrade));
    // The land is built up under it (an embankment); its lanes ride on it.
    final (x, z) = net.at(0, 40);
    final hw = d.widthM / 2, hd = d.depthM / 2;
    final land = landAtGrid(
      d,
      (x + hw) / RoomDesign.cell,
      (z + hd) / RoomDesign.cell,
    );
    expect(land, closeTo(net.elevAt(0, 40), 0.05));
    final lane = _lane(_roads(d), 'r_f0');
    final ys = [for (final p in lane['points'] as List) (p as List)[1] as num];
    expect(ys.reduce(math.max), closeTo(3 + streetLift, 0.05));
  });

  test('a bridge over a dip: the land left as it is under it', () {
    final base = _area([
      _road([
        const RoadPiece(length: 30),
        const RoadPiece(length: 30, bridge: true),
        const RoadPiece(length: 30),
      ]),
    ]);
    final t = base.terrain!;
    for (var k = 0; k < t.nz; k++) {
      final z = k * RoomTerrain.spacing - base.depthM / 2;
      final v = -4 * math.exp(-math.pow((z + 3.25) / 7, 4).toDouble());
      for (var i = 0; i < t.nx; i++) {
        t.heights[k * t.nx + i] = v;
      }
    }
    final d = base.copyWith(terrain: () => t);
    final net = streetNetOf(d);
    expect(net.bridges(0), [(30.0, 60.0)]);
    final (x, z) = net.at(0, 45);
    final hw = d.widthM / 2, hd = d.depthM / 2;
    expect(
      landAtGrid(d, (x + hw) / RoomDesign.cell, (z + hd) / RoomDesign.cell),
      closeTo(-4, 0.2),
    );
    // Its road is no part of the land's road shape: it is a deck.
    expect(net.road(x, z), greaterThan(0));
    final m = buildRoomModel(d);
    final names = [
      for (final p in m.root.all)
        if (p.name.startsWith('street_bridge_r_0_')) p.name,
    ];
    expect(names, isNotEmpty);
    final roads = _roads(d);
    final b = ((roads.first['bridges'] as List).first as Map);
    expect(b['length'], 30);
    expect((b['piers'] as List), isNotEmpty);
    for (final p in (b['piers'] as List).cast<Map>()) {
      expect((p['height'] as num), greaterThan(3));
    }
    // Its lanes run along its deck, level, over the dip.
    final lane = _lane(roads, 'r_f0');
    final ss = (lane['s'] as List).cast<num>();
    final pts = (lane['points'] as List).cast<List>();
    for (final (k, s) in ss.indexed) {
      if (s > 31 && s < 59) {
        expect((pts[k][1] as num), closeTo(streetLift, 0.05));
      }
    }
    expect(_marks(roads, 'r'), isEmpty);
  });

  test('the interchange: traffic over and under kept apart', () {
    final d = interchangeSample;
    final net = streetNetOf(d);
    final roads = _roads(d);
    final cross = roads.firstWhere((r) => r['id'] == 'cross');
    final b = (cross['bridges'] as List).single as Map;
    final over = (b['over'] as List).cast<Map>();
    expect(over.map((o) => o['street']), ['hw']);
    expect((over.single['clearance'] as num), greaterThanOrEqualTo(4));
    // Where they cross: the crossing road's lanes over the highway's, the
    // room under the bridge between them.
    double yNear(Map lane, double x, double z) {
      final pts = (lane['points'] as List).cast<List>();
      var best = double.infinity, y = 0.0;
      for (final p in pts) {
        final dd =
            math.pow((p[0] as num) - x, 2) + math.pow((p[2] as num) - z, 2);
        if (dd < best) {
          best = dd.toDouble();
          y = (p[1] as num).toDouble();
        }
      }
      return y;
    }

    final up = yNear(_lane(roads, 'cross_f0'), 0, 0);
    for (final id in ['hw_f0', 'hw_f1', 'hw_b0', 'hw_b1']) {
      final low = yNear(_lane(roads, id), 0, 0);
      expect(up - low, greaterThan(4 + bridgeDeck));
    }
    // The land is not joined where they cross: no shared landing, the
    // highway in its cutting under the bridge.
    final hi = net.streets.indexWhere((s) => s.id == 'hw');
    expect(streetSurfaceAt(d, net, hi, 49.75), lessThan(-2));
    // The highway's road is whole under the bridge (built, painted).
    final m = buildRoomModel(d);
    final asphalt = m.root.all
        .firstWhere((p) => p.name == 'street_ground_phAsphaltGrey')
        .mesh!
        .positions;
    var under = 0;
    for (var k = 0; k < asphalt.length; k += 3) {
      if (asphalt[k].abs() < 6 && asphalt[k + 2].abs() < 2) {
        expect(asphalt[k + 1], lessThan(-2));
        under++;
      }
    }
    expect(under, greaterThan(4));
    expect(
      m.root.all.where((p) => p.name.startsWith('street_bridge_cross_0_')),
      isNotEmpty,
    );
    // Nothing marked: every part of it works together.
    for (final r in roads) {
      expect(r['marks'], isEmpty, reason: '${r['id']}');
    }
  });

  test('slip roads: their lanes leave and join the highway\'s lanes', () {
    final d = interchangeSample;
    final net = streetNetOf(d);
    final roads = _roads(d);
    // Each starts beside the highway's outer lane, square against it,
    // level with it, running its way (off) or against it (on).
    for (final (id, kind, outer) in [
      ('nb_off', 'off', 'hw_f1'),
      ('nb_on', 'on', 'hw_f1'),
      ('sb_off', 'off', 'hw_b1'),
      ('sb_on', 'on', 'hw_b1'),
    ]) {
      final r = roads.firstWhere((r) => r['id'] == id);
      expect((r['slip'] as Map)['kind'], kind);
      final lanes = (r['lanes'] as List).cast<Map>();
      expect(lanes, hasLength(1));
      final l = lanes.single;
      final hwLane = _lane(roads, outer);
      final at = ((r['slip'] as Map)['at'] as num).toDouble();
      final i = net.streets.indexWhere((s) => s.id == id);
      final (sx, sz) = net.at(i, 0);
      final hi = net.streets.indexWhere((s) => s.id == 'hw');
      final sp = net.spot(hi, sx, sz);
      expect(sp.s, closeTo(at, 0.01));
      expect(sp.dist, closeTo(8.5 + 3.75 / 2, 0.01));
      if (kind == 'off') {
        expect(l['begins'], 'slip');
        expect(l['divergesFrom'], outer);
        expect(l['divergesAt'], at);
        expect(hwLane['exits'], contains(equals({'lane': l['id'], 's': at})));
        expect(l['direction'], 'forward');
      } else {
        expect(l['ends'], 'slip');
        expect(l['mergesInto'], outer);
        expect(l['mergesAt'], at);
        expect(hwLane['entries'], contains(equals({'lane': l['id'], 's': at})));
        expect(l['direction'], 'backward');
      }
      // Its lane's slip end on the edge of the highway's lane, at its
      // height, nothing wide: it widens over its taper to its full width.
      final pts = (l['points'] as List).cast<List>();
      final p = kind == 'off' ? pts.first : pts.last;
      final hp = (hwLane['points'] as List).cast<List>();
      final hs = (hwLane['s'] as List).cast<num>();
      final k = hs.indexWhere((s) => (s - at).abs() < 1.01);
      final q = hp[k];
      expect((p[1] as num) - (q[1] as num), closeTo(0, 0.05));
      final gap = math.sqrt(
        math.pow((p[0] as num) - (q[0] as num), 2) +
            math.pow((p[2] as num) - (q[2] as num), 2),
      );
      expect(gap, closeTo(3.5 / 2, 0.05));
      final widths = (l['widths'] as List).cast<num>();
      expect(kind == 'off' ? widths.first : widths.last, 0);
      expect(l['taper'], StreetNet.slipTaper);
      final ls = (l['s'] as List).cast<num>();
      for (final (k, s) in ls.indexed) {
        if (s >= StreetNet.slipTaper) expect(widths[k], 3.75);
        // (Quickly wide: over half a lane a third of the way along its
        // taper, no long thin sliver.)
        if (s >= StreetNet.slipTaper / 3) {
          expect(widths[k], greaterThan(3.75 / 2));
        }
      }
      // Full width (where traffic and cars go) from its taper's end on
      // (`full` is in s, low to high: its taper is at s 0).
      final full = (l['full'] as List).cast<num>();
      expect(full.first, closeTo(StreetNet.slipTaper, roadDataSpacing));
      // Its other end on the crossing road, at its height.
      final ends = (r['ends'] as List).cast<Map>();
      expect((ends.first['joins'] as Map)['street'], 'hw');
      expect((ends.first['joins'] as Map)['slip'], kind);
      expect((ends.last['joins'] as Map)['street'], 'cross');
      // Square against the highway: nothing of it behind its start.
      final (_, _, fx, fz) = net.frameAt(i, 0);
      expect(net.roadOf(i, sx - fx * 0.6, sz - fz * 0.6), greaterThan(0));
    }
  });

  test('markers: a low bridge, a long span, a slip road at the wrong '
      'height', () {
    // An overpass only 2 m up over an eight-lane road.
    // A road over an eight-lane road that dips 1.5 m where they cross.
    RoomDesign over(double rise, double span) => _area([
      _road([
        RoadPiece(length: (95 - span) / 2, rise: rise),
        RoadPiece(length: span, bridge: true),
        RoadPiece(length: (95 - span) / 2, rise: -rise),
      ]),
      RoomStreet(
        id: 'low',
        points: const [(0, 100)],
        heading: 90,
        walk: 0,
        pieces: const [
          RoadPiece(length: 25),
          RoadPiece(length: 15, rise: -1.5),
          RoadPiece(length: 19.5),
          RoadPiece(length: 15, rise: 1.5),
          RoadPiece(length: 25),
        ],
      ).withLanes(forward: 4, backward: 4, lane: 3.5),
    ]);
    // Only 2 m up: too low for tall bodies under it.
    final low = _marks(_roads(over(2, 34)), 'r');
    expect(low.map((m) => m['kind']), contains('lowClearance'));
    expect(low.firstWhere((m) => m['kind'] == 'lowClearance')['street'], 'low');
    // High enough; but over a road 28 m wide there is no room for a pier:
    // a long span.
    final long = _marks(_roads(over(4.3, 34)), 'r');
    expect(long.map((m) => m['kind']), ['longSpan'], reason: '$long');
    // A level slip road meeting a road 3 m above it.
    final ramp = _area([
      _highway([const RoadPiece(length: 95)]),
      _slip('off', 20, SlipKind.off),
    ]);
    final rn = streetNetOf(ramp);
    final (ex, ez) = rn.at(1, rn.length(1) - 1);
    final up = ramp.copyWith(
      streets: [
        ...ramp.streets,
        RoomStreet(
          id: 'up',
          points: [(0, ((ez + 50) / RoomDesign.cell).round())],
          heading: 90,
          pieces: [
            RoadPiece(length: ex + 50 - 20),
            const RoadPiece(length: 20, rise: 2.5),
            const RoadPiece(length: 20),
          ],
        ).withLanes(forward: 1, backward: 1, lane: 3),
      ],
    );
    final gap = _marks(_roads(up), 'off');
    expect(gap.map((m) => m['kind']), contains('heightGap'));
  });
}
