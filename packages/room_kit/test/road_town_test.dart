// The open-world road system, step 3 (streets.dart, street_build.dart,
// road_data.dart, road_furniture.dart, street_utility.dart; master list
// 10j2): roundabouts (a one-way ring the roads ending on it join),
// guardrails along a road's sides (on its ramps and bridges too), paved
// lots round buildings joining the streets' pavements, street furniture
// set along a street (lamps lit at night), the bridges' concrete, and
// what a game reads back from the .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map _glb(RoomDesign d) => glbJson(exportRoomGlb(d));

List<Map> _roads(Map j) => ((j['extras']! as Map)['roads'] as List).cast<Map>();

Map _road(List<Map> roads, String id) => roads.firstWhere((r) => r['id'] == id);

List<Map> _nodes(Map j) => (j['nodes']! as List).cast<Map>();

/// A .glb's binary chunk.
ByteData glbBin(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final at = 20 + len + 8;
  return ByteData.sublistView(
    glb,
    at,
    at + bd.getUint32(20 + len, Endian.little),
  );
}

/// Accessor [a]'s bytes and count.
(ByteData, int, int) _acc(Map j, ByteData bin, int a) {
  final acc = (j['accessors'] as List)[a] as Map;
  final v = (j['bufferViews'] as List)[acc['bufferView'] as int] as Map;
  final off = (v['byteOffset'] as int? ?? 0) + (acc['byteOffset'] as int? ?? 0);
  final per = switch (acc['type']) {
    'VEC2' => 2,
    'VEC3' => 3,
    'VEC4' => 4,
    _ => 1,
  };
  return (bin, off, (acc['count'] as int) * per);
}

/// Accessor [a]'s floats.
List<double> glbFloats(Map j, ByteData bin, int a) {
  final (b, off, n) = _acc(j, bin, a);
  return [for (var k = 0; k < n; k++) b.getFloat32(off + k * 4, Endian.little)];
}

/// Accessor [a]'s unsigned shorts.
List<int> glbUshorts(Map j, ByteData bin, int a) {
  final (b, off, n) = _acc(j, bin, a);
  return [for (var k = 0; k < n; k++) b.getUint16(off + k * 2, Endian.little)];
}

/// A flat 100 m area with [streets] (and [buildings]).
RoomDesign _area(
  List<RoomStreet> streets, {
  List<AreaBuilding> buildings = const [],
}) {
  const d = RoomDesign(
    name: 'Roads',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
  );
  return repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: streets,
      buildings: buildings,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('roundabouts', () {
    test('a ring: closed, one-way, the right way round, no ends', () {
      for (final drive in DriveSide.values) {
        final ring = RoomStreet.roundabout(
          id: 'ring',
          x: 100,
          z: 100,
          radius: 14,
          drive: drive,
        );
        expect(RoomStreet.fromJson(ring.toJson()), ring);
        final d = _area([ring]);
        final net = streetNetOf(d);
        expect(net.loop(0), isTrue);
        expect(net.length(0), closeTo(2 * math.pi * 14, 0.5));
        final r = _road(_roads(_glb(d)), 'ring');
        expect(r['loop'], isTrue);
        expect(r['ends'], isEmpty);
        final lanes = (r['lanes'] as List).cast<Map>();
        expect(lanes, hasLength(1));
        expect(lanes.single['loop'], isTrue);
        expect(lanes.single['direction'], 'forward');
        // Its traffic goes round anticlockwise seen from above (+y) for
        // right-hand traffic, the island on the drivers' left; clockwise
        // for left-hand. (The sign of the area its lane line sweeps.)
        final pts = (lanes.single['points'] as List).cast<List>();
        var area = 0.0;
        for (var k = 0; k + 1 < pts.length; k++) {
          final (a, b) = (pts[k], pts[k + 1]);
          area += (a[0] as num) * (b[2] as num) - (b[0] as num) * (a[2] as num);
        }
        // (x across, z toward the viewer: anticlockwise from above is a
        // negative x·z sweep.)
        expect(
          area < 0,
          drive == DriveSide.right,
          reason: '${drive.name}: $area',
        );
        // Every point of its lane on the ring's middle line.
        for (final p in pts) {
          final rr = math.sqrt(
            math.pow((p[0] as num) - 0.25, 2) +
                math.pow((p[2] as num) - 0.25, 2),
          );
          expect(rr, closeTo(14, 0.3));
        }
      }
    });

    test('the roads ending on it join it; it lists them', () {
      final j = _glb(townStreetsSample);
      final roads = _roads(j);
      final ring = _road(roads, 'ring');
      final joined = (ring['joined'] as List).cast<Map>();
      expect(
        {for (final x in joined) x['street']},
        {'north', 'east', 'south', 'west'},
      );
      for (final x in joined) {
        final r = _road(roads, x['street'] as String);
        final end = (r['ends'] as List).cast<Map>().firstWhere(
          (e) => e['end'] == x['end'],
        );
        expect(end['open'], isFalse);
        expect((end['joins'] as Map)['street'], 'ring');
        expect((end['joins'] as Map)['s'], x['s']);
      }
      // (In order round it.)
      final ss = [for (final x in joined) x['s'] as num];
      expect(ss, [...ss]..sort());
    });
  });

  group('guardrails', () {
    test('saved, exported along each railed side, built as a part', () {
      final road = const RoomStreet(
        id: 'r',
        points: [(100, 4)],
        walk: 0,
        rails: StreetRails.right,
        pieces: [
          RoadPiece(length: 20),
          RoadPiece(length: 20, rise: 2),
          RoadPiece(length: 30, bridge: true),
          RoadPiece(length: 20, rise: -2),
        ],
      ).withLanes(forward: 1, backward: 1, lane: 3.5);
      expect(RoomStreet.fromJson(road.toJson()), road);
      expect(road.toJson()['rails'], 'right');
      final d = _area([road]);
      final j = _glb(d);
      final r = _road(_roads(j), 'r');
      final rails = (r['rails'] as List).cast<Map>();
      expect(rails, hasLength(1));
      final rail = rails.single;
      expect(rail['side'], 'right');
      expect(rail['height'], railHeight);
      expect(rail['postGap'], railPostGap);
      final net = streetNetOf(d);
      final pts = (rail['points'] as List).cast<List>();
      final ss = (rail['s'] as List).cast<num>();
      final ground = (rail['ground'] as List).cast<num>();
      expect(pts.length, greaterThan(50));
      expect(ss, hasLength(pts.length));
      expect(ground, hasLength(pts.length));
      var bridged = 0;
      for (final (k, p) in pts.indexed) {
        final s = ss[k].toDouble();
        // On the right of the road, out past its edge; its foot on the
        // road's surface (up the climb and over the bridge too).
        final (x, z, fx, fz) = net.frameAt(0, s);
        final px = (p[0] as num) - x, pz = (p[2] as num) - z;
        final across = -px * fz + pz * fx;
        expect(across, closeTo(3.5 + railOut, 0.05), reason: '$s');
        expect(
          (p[1] as num).toDouble(),
          closeTo(streetSurfaceAt(d, net, 0, s), 0.25),
          reason: '$s',
        );
        // Over the bridge, nothing under its posts to the ground; else
        // down to it.
        if (net.onBridge(0, s)) {
          bridged++;
          expect(ground[k], closeTo((p[1] as num).toDouble(), 1e-3));
        } else {
          expect(ground[k], lessThanOrEqualTo((p[1] as num) + 1e-3));
        }
      }
      expect(bridged, greaterThan(10));
      expect(_nodes(j).any((n) => n['name'] == 'street_rails_r'), isTrue);
    });

    test('none, then both sides: none, then two runs', () {
      RoomStreet road(StreetRails rails) => RoomStreet(
        id: 'r',
        points: const [(100, 4), (100, 196)],
        walk: 0,
        rails: rails,
      ).withLanes(forward: 1, backward: 1, lane: 3.5);
      final none = _road(_roads(_glb(_area([road(StreetRails.none)]))), 'r');
      expect(none['rails'], isEmpty);
      final both = _road(_roads(_glb(_area([road(StreetRails.both)]))), 'r');
      expect(
        {for (final x in both['rails'] as List) x['side']},
        {'left', 'right'},
      );
    });
  });

  group('paved lots', () {
    test('a building\'s pavement joins the street\'s, saved and built', () {
      const b = AreaBuilding(
        id: 'b',
        x: 90,
        z: 60,
        width: 20,
        depth: 16,
        paving: 3,
        pavingFront: true,
      );
      expect(AreaBuilding.fromJson(b.toJson()), b);
      expect(b.toJson()['paving'], 3);
      final street = const RoomStreet(
        id: 's',
        points: [(0, 100), (199, 100)],
      ).withLanes(forward: 1, backward: 1, lane: 3.5);
      final bare = _area([street], buildings: [b.copyWith(paving: 0)]);
      final paved = _area([street], buildings: [b]);
      final n0 = streetNetOf(bare), n1 = streetNetOf(paved);
      // In front of it, between its wall and the street's pavement:
      // paved, raised by the kerb, only with paving; behind it, not.
      const cell = RoomDesign.cell;
      final front = (0.0, (76 - 100) * cell + 1.0);
      final back = (0.0, (60 - 100) * cell - 1.0);
      expect(n0.paved(front.$1, front.$2), greaterThan(0));
      expect(n1.paved(front.$1, front.$2), lessThan(0));
      expect(n1.paved(back.$1, back.$2), greaterThan(0));
      expect(streetRaise(paved, front.$1, front.$2), street.kerb);
      // (The land is graded for the streets alone.)
      expect(n1.outer(front.$1, front.$2), n0.outer(front.$1, front.$2));
      // Built: more pavement in the file.
      int tris(RoomDesign d) {
        final m = buildRoomModel(d);
        return m.root.all
            .where((p) => p.name == 'street_ground_phPavement')
            .fold(0, (a, p) => a + (p.mesh?.triangleCount ?? 0));
      }

      expect(tris(paved), greaterThan(tris(bare)));
      // In the file: the design it carries.
      final saved =
          ((_glb(paved)['extras'] as Map)['design'] as Map)['buildings']
              as List;
      expect((saved.single as Map)['paving'], 3);
      expect((saved.single as Map)['pavingFront'], isTrue);
      // All round it: behind it too.
      final round = _area(
        [street],
        buildings: [b.copyWith(pavingFront: false)],
      );
      expect(streetNetOf(round).paved(back.$1, back.$2), lessThan(0));
    });
  });

  group('street furniture', () {
    test('lined along a street: every gap, facing the road, off it', () {
      final street = const RoomStreet(
        id: 's',
        points: [(0, 100), (199, 100)],
      ).withLanes(forward: 1, backward: 1, lane: 3.5);
      final d = _area([street]);
      final (lined, n) = lineStreet(d, 's', 'sfLampTall', gap: 20);
      expect(n, 10);
      final net = streetNetOf(lined);
      for (final o in lined.objects) {
        expect(o.type, 'sfLampTall');
        final (x, _, z, _) = objectPlacement(lined, o);
        // On the pavement, off the road.
        expect(net.road(x, z), greaterThan(0));
        expect(net.outer(x, z), lessThan(0));
        // Facing the road: +z from the far side, -z from the near.
        expect(o.turn, z < 0 ? 0 : 2);
        expect(o.flag('on'), isTrue);
      }
      final (one, k) = lineStreet(
        d,
        's',
        'sfBollard',
        gap: 20,
        sides: LineSides.left,
      );
      expect(k, 5);
      expect(one.objects, hasLength(5));
    });

    test('the town sample: its lamps lit at night, in the export', () {
      final d = townStreetsSample;
      final m = buildRoomModel(d);
      final lamps = d.objects.where(
        (o) => o.type == 'sfLampTall' || o.type == 'sfLampPost',
      );
      expect(lamps.length, greaterThanOrEqualTo(12));
      final lit = {for (final l in m.lights) l.objectId};
      expect(lit.containsAll(lamps.map((o) => o.id)), isTrue);
      expect(m.lights.every((l) => l.on), isTrue);
      final j = _glb(d);
      final byName = {for (final n in _nodes(j)) n['name']: n};
      for (final o in lamps) {
        final e = byName['obj_${o.id}']!['extras'] as Map;
        expect((e['logic'] as Map)['light'], isNotNull);
      }
      // Every new street object is in it and in the file.
      for (final t in const [
        'sfUtilityPole',
        'sfPostBox',
        'sfBarricade',
        'sfSignRoad',
      ]) {
        final o = d.objects.firstWhere((o) => o.type == t);
        expect((byName['obj_${o.id}']!['extras'] as Map)['object'], t);
      }
      // The barricade knocks over (a police line, roadworks).
      expect(roomObjectType('sfBarricade')!.tags.breaks, isNotNull);
    });
  });

  test('at night the lamps\' pools are baked in; in the day nothing', () {
    // A street with lamps along it, by day and by night.
    final street = const RoomStreet(
      id: 's',
      points: [(0, 100), (199, 100)],
    ).withLanes(forward: 1, backward: 1, lane: 3.5);
    final (day, n) = lineStreet(_area([street]), 's', 'sfLampTall', gap: 20);
    expect(n, greaterThan(0));
    final night = day.copyWith(sky: 0xFF141A30);
    expect(outdoorNight(day), 0);
    expect(outdoorNight(night), greaterThan(0.9));
    // (The road's own colours in the file, by vertex: x, z, brightness.)
    List<(double, double, double)> road(RoomDesign d) {
      final glb = exportRoomGlb(d);
      final j = glbJson(glb);
      final bin = glbBin(glb);
      final node = _nodes(j)
          .firstWhere((n) => n['name'] == 'street_ground_phAsphalt');
      final prim =
          ((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives']
              as List;
      final at = (prim.first as Map)['attributes'] as Map;
      final pos = glbFloats(j, bin, at['POSITION'] as int);
      final col = glbUshorts(j, bin, at['COLOR_0'] as int);
      return [
        for (var k = 0; k < pos.length ~/ 3; k++)
          (
            pos[k * 3],
            pos[k * 3 + 2],
            (col[k * 4] + col[k * 4 + 1] + col[k * 4 + 2]) / (3 * 65535),
          ),
      ];
    }

    // The day file: no pools (as it always was: no `lightPools`).
    expect((_glb(day)['extras'] as Map)['lightPools'], isNull);
    final pools = (_glb(night)['extras'] as Map)['lightPools'] as Map;
    expect(pools['lights'] as List, hasLength(n));
    // At night: under a lamp the road is brighter than far from any.
    final net = streetNetOf(night);
    final lamps = [
      for (final o in night.objects)
        () {
          final (x, _, z, _) = objectPlacement(night, o);
          return (x, z);
        }(),
    ];
    double nearest(double x, double z) => lamps
        .map((l) => math.sqrt(math.pow(l.$1 - x, 2) + math.pow(l.$2 - z, 2)))
        .reduce(math.min);
    final pts = road(night);
    // At night: near a lamp the road is much brighter than the same
    // road at night with no lamps; the same vertices, as the lamps stand
    // off the road.
    final dark = road(_area([street]).copyWith(sky: 0xFF141A30));
    expect(dark.length, pts.length);
    var under = 0;
    for (var k = 0; k < pts.length; k++) {
      final p = pts[k];
      expect(p.$3, greaterThanOrEqualTo(dark[k].$3 - 1e-9));
      if (nearest(p.$1, p.$2) < 3) {
        under++;
        expect(p.$3, greaterThan(dark[k].$3 * 2), reason: '$p');
      }
    }
    expect(under, greaterThan(20));
    // The day's road the same lit or not: the lamps add nothing.
    final dayPts = road(day);
    final bare = road(_area([street]));
    expect(dayPts.length, bare.length);
    for (var k = 0; k < bare.length; k++) {
      expect(dayPts[k].$3, closeTo(bare[k].$3, 1e-9));
    }
    expect(net.streets, hasLength(1));
  });

  test('a bridge is textured concrete in the file', () {
    final d = interchangeSample;
    final j = _glb(d);
    final names = [for (final n in _nodes(j)) n['name'] as String? ?? ''];
    final concrete = names.where(
      (n) => n.startsWith('street_bridge_') && n.endsWith('_concrete'),
    );
    expect(concrete, isNotEmpty);
    final mats = (j['materials'] as List).cast<Map>();
    expect(mats.any((m) => m['name'] == 'tex:np_concrete'), isTrue);
  });
}
