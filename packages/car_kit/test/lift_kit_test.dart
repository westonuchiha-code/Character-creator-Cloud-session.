// The ride heights from slammed to sky high, on every body: what shows
// under a car lifted high (parts/lift_kit.dart), that bigger tyres fit
// under it, that nothing of it meets the car, and all of it in the file.
import 'dart:math' as math;

import 'package:car_kit/acts.dart';
import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/wheel_room.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

CarDesign _car(String body, Map<String, String> parts) {
  var d = plainCar(body);
  for (final e in parts.entries) {
    d = d.withPart(e.key, e.value);
  }
  return CarKit.repair(d);
}

const _sky = {
  'ride': 'sky',
  'tyre': 'mudLug',
  'tyreHeight': 'big',
  'tyreWidth': '195',
};

const _wheels = ['front.right', 'front.left', 'rear.right', 'rear.left'];

/// The highest and lowest of [p].
(double, double) _y(CarPiece p) {
  final b = p.mesh.bounds;
  return (b[1] + p.position.y, b[4] + p.position.y);
}

void main() {
  test('what the lift adds to a file, on every body', () {
    for (final b in carBodies) {
      int size(String ride) => exportCarGlb(
        buildCarModel(_car(b.id, {'ride': ride})),
        damage: false,
      ).length;
      final stock = size('stock');
      for (final ride in ['high', 'sky']) {
        final adds = size(ride) - stock;
        // (Measured: 112 kB to 181 kB, the Kei 4x4 on the Sky lift.)
        expect(adds, inInclusiveRange(1, 185000), reason: '${b.id} $ride');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  for (final b in carBodies) {
    test('${b.id}: high on suspension of its own, in the file too', () {
      final stock = buildCarModel(_car(b.id, const {}));
      expect(stock.pieces.where((p) => p.name.startsWith('lift.')), isEmpty);
      for (final parts in [
        const {'ride': 'high'},
        const {'ride': 'high', 'tyre': 'offroad'},
        _sky,
      ]) {
        final d = _car(b.id, parts);
        final why = '${b.id} $parts';
        expect(d.parts['ride'], parts['ride'], reason: why);
        expect(CarKit.wheelFit(d), isEmpty, reason: why);
        final m = buildCarModel(d), w = CarKit.wheelsOf(d);
        if (parts == _sky) {
          expect(w.radius, greaterThan(b.wheelRadius + 0.04), reason: why);
        }
        final by = {for (final p in m.pieces) p.name: p};
        // (The body's own underside, over each axle's housing.)
        final under = [
          for (final p in m.pieces)
            if (!p.wheel &&
                !p.unsprung &&
                !p.ground &&
                !p.name.startsWith('lift.'))
              p,
        ];
        for (final id in _wheels) {
          final wheel = by['wheel.$id']!, axle = by[axleNodeOf(id)]!;
          expect(axle.position.y, wheel.position.y, reason: why);
          expect(axle.unsprung, isTrue);
          expect(axle.kingpin, isNull);
          // Clear of the road, and of the wheel's own rubber.
          expect(_y(axle).$1, greaterThan(0.1), reason: '$why $id');
          final inner = math.min(
            (wheel.mesh.bounds[2] + wheel.position.z).abs(),
            (wheel.mesh.bounds[5] + wheel.position.z).abs(),
          );
          final out = math.max(
            (axle.mesh.bounds[2] + axle.position.z).abs(),
            (axle.mesh.bounds[5] + axle.position.z).abs(),
          );
          expect(out, lessThan(inner + 0.002), reason: '$why $id');
          // The wheel stands free of the body, with room over it.
          expect(
            wheelRoom([wheel], m.pieces).outer,
            greaterThan(0.02),
            reason: '$why $id: room',
          );
          // Its housing is under the car, not in it.
          final top = wheel.position.y + 0.095;
          for (final p in under) {
            final q = p.mesh.positions;
            for (var i = 0; i + 2 < q.length; i += 3) {
              final x = q[i] + p.position.x - axle.position.x;
              final z = q[i + 2] + p.position.z;
              if (x.abs() > 0.09 || z.abs() > 0.09) continue;
              final y = q[i + 1] + p.position.y;
              expect(
                y,
                greaterThan(math.min(top, wheel.position.y + 0.045)),
                reason: '$why ${p.name}',
              );
            }
          }
        }
        for (final n in ['lift.springs', 'lift.arms', 'lift.shafts']) {
          expect(by[n]!.mesh.triangleCount, greaterThan(0), reason: why);
          expect(_y(by[n]!).$1, greaterThan(0.1), reason: '$why $n');
        }
        // It reaches up to the body: no spring hangs in the air.
        expect(
          _y(by['lift.springs']!).$2,
          greaterThan(b.clearance + m.lift - 0.02),
          reason: why,
        );
        // The file.
        final json = glbJson(exportCarGlb(m, damage: false))!;
        final nodes = {
          for (final n in (json['nodes'] as List).cast<Map>()) n['name']: n,
        };
        for (final id in _wheels) {
          expect((nodes['axle.$id']!['extras'] as Map)['axleOf'], id);
        }
        expect(nodes, contains('lift.springs'));
        expect(nodes, contains('lift.arms'));
        expect(nodes, contains('lift.shafts'));
      }
    });
  }

  test('nothing of it lies in the same plane as another part', () async {
    for (final b in carBodies) {
      final car = await buildCar(_car(b.id, _sky));
      final same = {
        for (final e in coplanarLayers(car.root).entries)
          if (e.key.contains('lift.') || e.key.contains('axle.'))
            e.key: e.value * 1e4,
      };
      expect(same, isEmpty, reason: b.id);
      car.dispose();
    }
  });

  test('its colour is the owner\'s to pick', () {
    int warm(int c) {
      final m = buildCarModel(
        _car('keiTruck', const {
          'ride': 'sky',
        }).copyWith(colors: {suspensionColour: c}),
      );
      final p = m.pieces.firstWhere((p) => p.name == 'lift.arms');
      return p.mesh.colors!.fold(0, (a, v) => a + ((v >> 16) & 255));
    }

    expect(warm(0xFFFF0000), greaterThan(0));
    expect(warm(0xFF0000FF), 0);
  });

  test('big tyres only where they fit; none left over when it comes down', () {
    final low = _car('hotHatch', const {'tyreHeight': 'big'});
    expect(CarKit.wheelFit(low), isEmpty);
    expect(CarKit.slot('tyreHeight')!.valueIn(low), 'stock');
    expect(
      CarKit.wheelProblem(plainCar('hotHatch'), 'tyreHeight', 'big'),
      contains('ride height'),
    );
    final down = CarKit.repair(
      _car('hotHatch', _sky).withPart('ride', 'slammed'),
    );
    expect(CarKit.wheelFit(down), isEmpty);
    expect(CarKit.wheelsOf(down).ride, lessThan(liftKitFrom));
  });

  test('a shuffle of everything leaves the sky-high ones out', () {
    for (var i = 0; i < 60; i++) {
      final d = CarKit.shuffle(plainCar('keiVan'), null, i);
      expect(CarKit.wheelsOf(d).ride, lessThan(liftKitFrom));
    }
  });

  test('the feelings move the axles with the wheels, and never steer them', () {
    final m = buildCarModel(_car('kei4x4', _sky));
    final steers = carActs.firstWhere((a) {
      final s = CarStance(m);
      for (var t = 0.0; t < a.seconds; t += 0.1) {
        if (s.poseOf(a, t).steer.abs() > 0.1) return true;
      }
      return false;
    });
    final hop = carActs.firstWhere((a) => a.name == 'happy');
    final json = glbJson(
      withCarActs(exportCarGlb(m, damage: false), m, acts: [steers, hop]),
    )!;
    final nodes = (json['nodes'] as List).cast<Map>();
    final axles = {
      for (final (i, n) in nodes.indexed)
        if ('${n['name']}'.startsWith('act.axle.')) i,
    };
    expect(axles, hasLength(4));
    final paths = <String>{
      for (final a in (json['animations'] as List).cast<Map>())
        for (final c in (a['channels'] as List).cast<Map>())
          if (axles.contains((c['target'] as Map)['node']))
            (c['target'] as Map)['path'] as String,
    };
    expect(paths, isNot(contains('rotation')));
    final corners = ((json['extras'] as Map)['acts'] as Map)['corners'] as Map;
    expect((corners['front.right'] as Map)['axle'], 'act.axle.front.right');
  });
}
