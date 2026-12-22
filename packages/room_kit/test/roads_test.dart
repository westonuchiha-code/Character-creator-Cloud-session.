// The open-world road system, step 1 (streets.dart, street_build.dart,
// road_data.dart; master list 10j2): multi-lane roads and highways laid as
// pieces that snap end to end (straights, curves), lane counts from a
// two-lane street to a divided highway with a median, lane counts that
// change along a piece, lane markings, and the lane and traffic data a
// game reads back from the .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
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

/// A divided highway: 2 + 2 lanes 3.5 m, a 3 m median; a lane added
/// each way, a curve right, a lane dropped each way, a straight to the
/// area's edge.
const _highway = RoomStreet(
  id: 'hw',
  points: [(170, 4)],
  width: 17,
  walk: 0,
  kerb: 0.15,
  style: StreetStyle.plain,
  centre: StreetLine.none,
  edges: true,
  crossings: false,
  forward: 2,
  backward: 2,
  median: 3,
  pieces: [
    RoadPiece(length: 15),
    RoadPiece(length: 30, forward: 3, backward: 3),
    RoadPiece(kind: RoadPieceKind.curve, radius: 38, angle: 90),
    RoadPiece(length: 30, forward: 2, backward: 2),
  ],
);

/// A town street through points, two-lane, as streets always were.
const _town = RoomStreet(id: 'town', points: [(20, 150), (120, 150)]);

void main() {
  final d = _area(const [_highway, _town]);
  final net = streetNetOf(d);

  test('saved with the design; old streets save as they always did', () {
    expect(RoomDesign.fromJson(d.toJson()), d);
    expect(repairRoom(d).streets, d.streets);
    final old = _town.toJson();
    expect(old.keys, isNot(contains('pieces')));
    expect(old.keys, isNot(contains('forward')));
    expect(old.keys, isNot(contains('median')));
    final j = _highway.toJson();
    expect(j['pieces'], hasLength(4));
    expect(RoomStreet.fromJson(j), _highway.fitted);
    // Limits: lanes 0-4 each way (never none at all), a curve wide enough
    // round for its road.
    final odd = RoomStreet.fromJson({
      'id': 'x',
      'forward': 9,
      'backward': -2,
      'width': 99,
      'points': [
        [0, 0],
      ],
      'pieces': [
        {'kind': 'curve', 'radius': 1, 'angle': 400},
        {'kind': 'straight', 'length': 10, 'forward': 0, 'backward': 0},
      ],
    })!;
    expect(odd.forward, RoomStreet.maxLanes);
    expect(odd.backward, 0);
    expect(odd.pieces[0].angle, RoadPiece.maxAngle);
    expect(odd.pieces[0].radius, greaterThanOrEqualTo(odd.width / 2));
    expect(odd.pieces[1].forward, 1);
  });

  test('pieces snap end to end: one smooth middle line', () {
    final i = net.streets.indexWhere((s) => s.id == 'hw');
    final spans = net.pieceSpans(i);
    expect(spans, hasLength(4));
    for (var k = 1; k < spans.length; k++) {
      expect(spans[k].$1, closeTo(spans[k - 1].$2, 1e-9));
      // (Either side of each joint: the same point, the same way.)
      final a = net.frameAt(i, spans[k].$1 - 1e-6);
      final b = net.frameAt(i, spans[k].$1 + 1e-6);
      expect(a.$1, closeTo(b.$1, 1e-4));
      expect(a.$2, closeTo(b.$2, 1e-4));
      expect(a.$3 * b.$3 + a.$4 * b.$4, closeTo(1, 1e-6));
    }
    // Set off along +Z, the right turn ends running along -X.
    final (x0, z0) = d.cellCentre(170, 4);
    expect(net.at(i, 0), (x0, z0));
    final (_, _, fx, fz) = net.frameAt(i, net.length(i));
    expect(fx, closeTo(-1, 1e-6));
    expect(fz, closeTo(0, 1e-6));
    expect(net.length(i), closeTo(15 + 30 + 38 * math.pi / 2 + 30, 1e-6));
  });

  test('lanes: widths, the median, a lane added and dropped', () {
    final i = net.streets.indexWhere((s) => s.id == 'hw');
    final hw = net.streets[i];
    expect(hw.laneWidth, 3.5);
    expect(hw.speedClass, RoadSpeed.highway);
    // At the start: 2 lanes each way and the median: 8.5 m either side.
    final a = net.sectionAt(i, 1);
    expect(a.left, closeTo(8.5, 1e-9));
    expect(a.right, closeTo(8.5, 1e-9));
    // After the lane-add piece: 3 each way, 12 m either side.
    final b = net.sectionAt(i, 45);
    expect(b.right, closeTo(12, 1e-9));
    // Half way along it: in between.
    final c = net.sectionAt(i, 30);
    expect(c.right, inExclusiveRange(8.5, 12));
    // On a lane, on the median (off the road, a kerb high), off it.
    final (x, z) = net.at(i, 5);
    expect(net.roadOf(i, x - 4, z), lessThan(0));
    expect(net.roadOf(i, x, z), greaterThan(0));
    expect(streetRaise(d, x, z), closeTo(0.15, 1e-9));
    expect(net.roadOf(i, x - 9, z), greaterThan(0));
    // The town street is as it always was: 6 m, its line in the middle.
    final t = net.streets.indexWhere((s) => s.id == 'town');
    final (tx, tz) = net.at(t, 10);
    expect(net.roadOf(t, tx, tz + 2.9), lessThan(0));
    expect(net.roadOf(t, tx, tz + 3.1), greaterThan(0));
    expect(net.streets[t].speedClass, RoadSpeed.town);
  });

  test('a one-way road: its lanes centred on its line', () {
    final one = _area(const [
      RoomStreet(
        id: 'one',
        points: [(100, 10)],
        width: 6,
        backward: 0,
        forward: 2,
        pieces: [RoadPiece(length: 40)],
      ),
    ]);
    final n = streetNetOf(one);
    final sc = n.sectionAt(0, 10);
    expect(sc.left, closeTo(3, 1e-9));
    expect(sc.right, closeTo(3, 1e-9));
    final data = streetGameData(one).first;
    final lanes = (data['lanes'] as List).cast<Map>();
    expect(lanes, hasLength(2));
    expect(lanes.every((l) => l['direction'] == 'forward'), isTrue);
  });

  test('built: the road, its median and kerbs, its lane lines', () {
    final m = buildRoomModel(d);
    final parts = {
      for (final p in m.root.all)
        if (p.name.startsWith('street_')) p.name: p,
    };
    expect(
      parts.keys,
      containsAll([
        'street_ground_phAsphaltGrey',
        'street_ground_phConcrete',
        'street_ground_phKerb',
        'street_street_paint_F0ECE2',
      ]),
    );
    // Lane lines are painted between the lanes going the same way: paint
    // 3.5 m from the median's edge (1.5 m out), along the first piece.
    final i = net.streets.indexWhere((s) => s.id == 'hw');
    final paint = parts['street_street_paint_F0ECE2']!.mesh!.positions;
    var onLaneLine = 0, onEdge = 0;
    for (var k = 0; k < paint.length; k += 3) {
      final sp = net.spot(i, paint[k], paint[k + 2]);
      if (sp.s < 2 || sp.s > 14 || sp.dist > 13) continue;
      if ((sp.o.abs() - 5).abs() < 0.1) onLaneLine++;
      if ((sp.o.abs() - 8.5).abs() < 0.45) onEdge++;
    }
    expect(onLaneLine, greaterThan(8));
    expect(onEdge, greaterThan(8));
  });

  test('in the .glb: lanes, directions, speeds, ends', () async {
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final roads = ((j['extras']! as Map)['roads'] as List).cast<Map>();
    expect([for (final r in roads) r['id']], ['hw', 'town']);
    final hw = roads.first;
    expect(hw['laid'], 'pieces');
    expect(hw['speedClass'], 'highway');
    expect(hw['speedKmh'], 100);
    expect(hw['laneWidth'], 3.5);
    final pieces = (hw['pieces'] as List).cast<Map>();
    expect(pieces, hasLength(4));
    expect((pieces[1]['lanesEnd'] as Map)['forward'], 3);
    expect(pieces[2]['curveKmh'], lessThan(100));
    final lanes = (hw['lanes'] as List).cast<Map>();
    // 3 each way at the most: lanes 0 and 1 the whole way, lane 2 from
    // the lane-add piece to the lane-drop piece.
    expect(lanes, hasLength(6));
    final f2 = lanes.firstWhere((l) => l['id'] == 'hw_f2');
    expect(f2['begins'], 'taper');
    expect(f2['opensFrom'], 'hw_f1');
    expect(f2['ends'], 'taper');
    expect(f2['mergesInto'], 'hw_f1');
    // (Full width only between the tapers: where traffic drives in it.)
    final full = (f2['full'] as List).cast<num>();
    expect(full[0], greaterThan(f2['from'] as num));
    expect(full[1], lessThan(f2['to'] as num));
    // Lanes going the same way are a lane width apart where both are
    // full width.
    final f1 = lanes.firstWhere((l) => l['id'] == 'hw_f1');
    final s1 = (f1['s'] as List).cast<num>();
    final s2 = (f2['s'] as List).cast<num>();
    for (final (k, sv) in s2.indexed) {
      if (sv < full[0] || sv > full[1]) continue;
      final a = (f2['points'] as List)[k] as List;
      final b = (f1['points'] as List)[s1.indexOf(sv)] as List;
      final gap = math.sqrt(
        math.pow((a[0] as num) - (b[0] as num), 2) +
            math.pow((a[2] as num) - (b[2] as num), 2),
      );
      expect(gap, closeTo(3.5, 0.03));
    }
    final f0 = lanes.firstWhere((l) => l['id'] == 'hw_f0');
    expect(f0['begins'], 'roadEnd');
    // Each lane's points lie on the road, in the way its traffic goes:
    // forward lanes on the right (driving on the right) with s rising,
    // backward lanes on the left with s falling.
    final i = net.streets.indexWhere((s) => s.id == 'hw');
    for (final l in lanes) {
      final ss = (l['s'] as List).cast<num>();
      final pts = (l['points'] as List).cast<List>();
      expect(ss.length, pts.length);
      final fwd = l['direction'] == 'forward';
      for (var k = 0; k < ss.length; k++) {
        final p = pts[k];
        final x = (p[0] as num).toDouble(), z = (p[2] as num).toDouble();
        expect(net.road(x, z), lessThan(0), reason: '${l['id']} at ${ss[k]}');
        final o = net.spot(i, x, z).o;
        expect(fwd ? o > 0 : o < 0, isTrue, reason: '${l['id']}');
        if (k > 0) expect(fwd ? ss[k] > ss[k - 1] : ss[k] < ss[k - 1], isTrue);
        // (On the road's surface.)
        expect(
          (p[1] as num).toDouble(),
          closeTo(groundHeight(d, x, z) + streetLift, 1e-3),
        );
      }
    }
    // Lane 0 forward is 1.5 + 1.75 m right of the middle line at the start.
    final p0 = ((f0['points'] as List).first as List).cast<num>();
    final (x0, z0) = net.at(i, 0);
    expect(p0[0], closeTo(x0 - 3.25, 1e-3));
    expect(p0[2], closeTo(z0, 1e-3));
    // The ends: where they are, the way out, the lanes across.
    final ends = (hw['ends'] as List).cast<Map>();
    expect(ends[0]['end'], 'start');
    expect(ends[0]['outward'], [0, 0, -1]);
    expect(ends[0]['yaw'], 180);
    expect(ends[0]['open'], isTrue);
    expect((ends[0]['lanes'] as Map)['forward'], 2);
    final across = (ends[1]['across'] as List).cast<Map>();
    expect(across, hasLength(4));
    // (Looking out of its end, driving on the right: the leaving lanes are
    // on the right, the outermost last.)
    expect(
      [for (final a in across) a['lane']],
      ['hw_b1', 'hw_b0', 'hw_f0', 'hw_f1'],
    );
    expect([for (final a in across) a['leaving']], [false, false, true, true]);
    expect(ends[1]['outward'], [-1, 0, 0]);
    // The highway stays inside the area: nothing marked past its edge.
    expect(hw['marks'], isEmpty);
    // The old town street: two lanes, one each way, a town street.
    final town = roads[1];
    expect(town['laid'], 'points');
    expect(town['speedKmh'], 50);
    expect(town['lanes'], hasLength(2));
    // (It loads back.)
    final root = await loadGltf(glb);
    expect(root.children, isNotEmpty);
  });

  test('a street run into another joins it there', () {
    final t = _area(const [
      RoomStreet(id: 'main', points: [(0, 100), (199, 100)], width: 6.5),
      RoomStreet(
        id: 'side',
        points: [(100, 180)],
        heading: 180,
        pieces: [RoadPiece(length: 40)],
      ),
    ]);
    final data = streetGameData(t);
    final side = data[1];
    final ends = (side['ends'] as List).cast<Map>();
    expect(ends[0]['open'], isTrue);
    expect(ends[1]['joins'], isNotNull);
    expect((ends[1]['joins'] as Map)['street'], 'main');
  });

  test('a kei car fits a lane with room either side', () {
    // (car_kit's widest kei body is 1.475 m.)
    expect(RoomStreet.minLane - 1.475, greaterThan(0.5));
    expect(_highway.laneWidth - 1.475, greaterThan(1.5));
  });
}
