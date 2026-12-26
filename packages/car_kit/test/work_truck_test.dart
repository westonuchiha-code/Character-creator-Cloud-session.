// A working truck's fittings (the ladder rack, the guard frame behind
// the cab, the tied-down paper load): on every body, what they build,
// and all of it read back from the exported .glb.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

Set<String> _names(Map json) => {
  for (final n in (json['nodes'] as List).cast<Map>()) n['name'] as String,
};

double _ext(CarPiece p, int i) => p.mesh.bounds[i] + p.position[i % 3];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the ladder rack: on every roof long enough, in the .glb', () {
    var fitted = 0;
    for (final b in carBodies) {
      final m0 = CarKit.mountsOf(b);
      final d = _car(b.id, {'roofRack': 'ladder'});
      if (fitRack(m0) != null) {
        // (Too short a roof: as the other racks, it says why.)
        expect(d.parts['roofRack'], isNot('ladder'), reason: b.id);
        continue;
      }
      fitted++;
      expect(d.parts['roofRack'], 'ladder', reason: b.id);
      final m = buildCarModel(d);
      final rack = m.pieces.firstWhere((p) => p.name == 'roof.rack');
      final ladder = m.pieces.firstWhere((p) => p.name == 'roof.ladder');
      final roof = m.pieces.firstWhere((p) => p.name == 'roof');
      // Over the roof, the ladder on the rack, within the car's width.
      expect(_ext(rack, 4), greaterThan(_ext(roof, 4) + 0.1), reason: b.id);
      expect(_ext(ladder, 1), greaterThan(_ext(roof, 4) + 0.1), reason: b.id);
      expect(_ext(rack, 5), lessThan(b.width / 2 + 0.03), reason: b.id);
      final names = _names(glbJson(exportCarGlb(m))!);
      expect(names, containsAll(['roof.rack', 'roof.ladder']), reason: b.id);
    }
    expect(fitted, 8);
  });

  test('the guard frame: behind the cab on every body with room', () {
    var fitted = 0;
    for (final b in carBodies) {
      final m0 = CarKit.mountsOf(b);
      final d = _car(b.id, {'cabGuard': 'frame'});
      if (fitCabGuard(m0) != null) {
        expect(d.parts['cabGuard'], isNot('frame'), reason: b.id);
        continue;
      }
      fitted++;
      expect(d.parts['cabGuard'], 'frame', reason: b.id);
      expect(CarKit.validate(d), isEmpty, reason: b.id);
      final m = buildCarModel(d);
      final g = m.pieces.firstWhere((p) => p.name == 'guard.cab');
      // Behind the driver's seat, within the body.
      final hip = m0.cabin.driverSeat.hip.x;
      expect(_ext(g, 3), lessThan(hip - 0.3), reason: b.id);
      expect(_ext(g, 5), lessThan(b.width / 2), reason: b.id);
      if (bedBack(m0) != null) {
        // A truck's stands over its roof.
        final roof = m.pieces.firstWhere((p) => p.name == 'roof');
        expect(_ext(g, 4), greaterThan(_ext(roof, 4) + 0.05), reason: b.id);
      } else {
        // A closed body's stays under its roof.
        final lift = CarKit.wheelsOf(d).ride;
        expect(
          _ext(g, 4) - lift,
          lessThan(m0.cabin.headroomAt(_ext(g, 0))),
          reason: b.id,
        );
      }
      final json = glbJson(exportCarGlb(m))!;
      expect(_names(json), contains('guard.cab'), reason: b.id);
      final work = (json['extras'] as Map)['workParts'] as Map;
      expect(work['cabGuard'], 'frame');
      expect(work['nodes'], ['guard.cab']);
      expect(work['markers'], isA<List>());
      expect((json['extras'] as Map)['design']['parts']['cabGuard'], 'frame');
    }
    expect(fitted, 7);
    // (Without it: no block.)
    final plain = glbJson(exportCarGlb(buildCarModel(_car('keiTruck'))))!;
    expect((plain['extras'] as Map).containsKey('workParts'), isFalse);
  });

  test('a guard before rear seats is marked, not refused', () {
    for (final b in carBodies) {
      final m = CarKit.mountsOf(b);
      if (fitCabGuard(m) != null || bedBack(m) != null) continue;
      if (rearRow(m.cabin).isEmpty) continue;
      final d = _car(b.id, {'cabGuard': 'frame'});
      final codes = {
        for (final x in cabGuardMarkers(d, m, rearSeats: true)) x['code'],
      };
      expect(codes, contains('guardBeforeRearSeats'), reason: b.id);
      expect(cabGuardMarkers(d, m, rearSeats: false), isEmpty);
    }
  });

  test('the paper load: in a bed or a cargo floor, in the .glb', () {
    var fitted = 0;
    for (final b in carBodies) {
      final m0 = CarKit.mountsOf(b);
      if (fitBack(BackFit.paper, m0) != null) continue;
      final d = _car(b.id, {'rearCabin': 'cargoFloor', 'backFit': 'paper'});
      if (d.parts['backFit'] != 'paper') continue;
      fitted++;
      final m = buildCarModel(d);
      final load = m.pieces.firstWhere((p) => p.name == 'back.paper');
      final ropes = m.pieces.firstWhere((p) => p.name == 'back.paper.ropes');
      expect(load.room, 'tex:$loadTexture');
      expect(load.mesh.triangleCount, greaterThan(40), reason: b.id);
      expect(ropes.mesh.triangleCount, greaterThan(20), reason: b.id);
      final room = bedBack(m0) ?? cabinBack(m0.cabin)!;
      final lift = CarKit.wheelsOf(d).ride;
      // In its room: behind the seats, between the walls.
      expect(_ext(load, 3), lessThan(room.front + 1e-3), reason: b.id);
      expect(_ext(load, 0), greaterThan(room.rear - 1e-3), reason: b.id);
      expect(_ext(load, 5), lessThan(room.half + 0.03), reason: b.id);
      expect(_ext(load, 1) - lift, greaterThan(room.floor - 1e-3));
      if (!room.bed) {
        expect(
          _ext(load, 4) - lift,
          lessThan(room.top(_ext(load, 0)) + 0.05),
          reason: b.id,
        );
      }
      final json = glbJson(exportCarGlb(m))!;
      expect(
        _names(json),
        containsAll(['back.paper', 'back.paper.ropes']),
        reason: b.id,
      );
      expect(
        {for (final i in (json['images'] as List).cast<Map>()) i['name']},
        contains('room:$loadTexture'),
        reason: b.id,
      );
      expect((json['extras'] as Map)['design']['parts']['backFit'], 'paper');
    }
    expect(fitted, 7);
  });

  test('all three together on every body that takes them', () {
    for (final b in carBodies) {
      final d = _car(b.id, {
        'roofRack': 'ladder',
        'cabGuard': 'frame',
        'rearCabin': 'cargoFloor',
        'backFit': 'paper',
      });
      expect(CarKit.validate(d), isEmpty, reason: b.id);
      expect(() => exportCarGlb(buildCarModel(d)), returnsNormally);
    }
  });
}
