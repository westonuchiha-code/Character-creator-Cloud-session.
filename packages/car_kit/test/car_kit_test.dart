import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show facetSortGroup;
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

CarDesign _on(String body, [Drive drive = Drive.rhd]) =>
    CarKit.repair(CarDesign(parts: {'body': body, 'drive': drive.name}));

/// [m.bounds] without its lamp pieces (housings, glass and lenses).
List<double> _bodyBounds(CarModel m) {
  final b = [
    double.infinity,
    double.infinity,
    double.infinity,
    -double.infinity,
    -double.infinity,
    -double.infinity,
  ];
  for (final p in m.pieces) {
    if (p.extra || ['lamp.', 'lens.', 'light.'].any(p.name.startsWith)) {
      continue;
    }
    final mb = p.mesh.bounds;
    for (var k = 0; k < 3; k++) {
      b[k] = math.min(b[k], mb[k] + p.position[k]);
      b[k + 3] = math.max(b[k + 3], mb[k + 3] + p.position[k]);
    }
  }
  return b;
}

void main() {
  group('design', () {
    test('round-trips through JSON', () {
      final d = CarKit.repair(
        CarDesign(
          name: 'Test',
          parts: {'body': 'kei4x4', 'drive': 'lhd'},
          colors: {'paint': 0xFFE8742A},
        ),
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      expect(back.body, 'kei4x4');
      expect(back.drive, Drive.lhd);
      expect(d.toJson()['kind'], 'car');
    });

    test('refuses what is not a car', () {
      expect(() => CarDesign.fromJson({'kind': 'ride'}), throwsFormatException);
      expect(() => CarDesign.fromJson('car'), throwsFormatException);
      expect(
        () => CarDesign.fromJson({'kind': 'car', 'version': 99}),
        throwsFormatException,
      );
    });

    test('right-hand drive unless the design says left', () {
      expect(const CarDesign().drive, Drive.rhd);
      expect(CarKit.start.drive, Drive.rhd);
      expect(CarKit.start.parts['drive'], 'rhd');
    });
  });

  group('registry', () {
    test('the nine bodies, plain type names, in build order', () {
      expect(
        [for (final b in carBodies) b.label],
        [
          'Hot Hatch',
          'Kei Truck',
          'Kei Van',
          'Tall Wagon',
          'Roadster',
          'Gullwing Coupe',
          'Micro Van',
          'Retro Coupe',
          'Kei 4x4',
        ],
      );
      expect(carBodies.map((b) => b.id).toSet(), hasLength(9));
    });

    test('start and presets validate; one preset per body', () {
      expect(CarKit.validate(CarKit.start), isEmpty);
      final presets = CarKit.presets;
      expect(presets.map((p) => p.body).toSet(), {
        for (final b in carBodies) b.id,
      });
      for (final p in presets) {
        expect(CarKit.validate(p), isEmpty, reason: p.name);
        expect(CarKit.repair(p), p, reason: p.name);
      }
    });

    test('validate names the problems; repair fixes them', () {
      const bad = CarDesign(
        parts: {'body': 'bus', 'drive': 'middle', 'wing': 'huge'},
        colors: {'paint': 0x80FF0000, 'glitter': 0xFFFFFFFF},
      );
      final problems = CarKit.validate(bad);
      expect(problems, hasLength(5), reason: problems.join('\n'));
      final fixed = CarKit.repair(bad);
      expect(CarKit.validate(fixed), isEmpty);
      expect(fixed.body, carBodies.first.id);
      expect(fixed.drive, Drive.rhd);
      expect(fixed.parts.keys.toSet(), {for (final s in CarKit.slots) s.id});
      expect(fixed.colors['paint'], 0xFFFF0000);
      expect(fixed.colors.keys.toSet(), {
        for (final c in CarKit.channels) c.id,
      });
    });

    test('shuffle: the same for a seed; keeps the body unless asked', () {
      final d = _on('roadster', Drive.lhd);
      final a = CarKit.shuffle(d, null, 7), b = CarKit.shuffle(d, null, 7);
      expect(a, b);
      for (var seed = 0; seed < 20; seed++) {
        final s = CarKit.shuffle(d, null, seed);
        expect(CarKit.validate(s), isEmpty);
        expect(s.body, 'roadster');
        expect(s.drive, Drive.lhd);
        final p = CarKit.shuffle(d, 'paint', seed);
        expect(p.body, 'roadster');
      }
      final bodies = {
        for (var seed = 0; seed < 40; seed++)
          CarKit.shuffle(d, 'body', seed).body,
      };
      expect(bodies.length, greaterThan(4));
    });

    test('colourways: bold, solid, at most one faithful', () {
      expect(CarKit.colorways.where((c) => c.faithful), hasLength(1));
      for (final c in CarKit.colorways) {
        final d = c.applyTo(CarKit.start);
        expect(CarKit.validate(d), isEmpty, reason: c.label);
      }
    });

    test('a part that needs a mount fits only bodies that have it', () {
      const scoop = CarOption('scoop', 'Scoop', needs: {MountKind.bonnet});
      const rack = CarOption('rack', 'Bed rack', needs: {MountKind.cargo});
      expect(CarKit.fitProblem(scoop, carBody('hotHatch')!), isNull);
      expect(CarKit.fitProblem(scoop, carBody('keiTruck')!), isNotNull);
      expect(CarKit.fitProblem(rack, carBody('keiTruck')!), isNull);
      expect(CarKit.fitProblem(rack, carBody('roadster')!), isNotNull);
    });
  });

  group('bodies', () {
    test('true size: the grey box is the body measured', () {
      for (final b in carBodies) {
        final m = sharedCarModel(_on(b.id));
        // (Without its lamps: a grey box wears them as housings
        // standing on its face, so they light, step 9.)
        final box = _bodyBounds(m);
        expect(box[3] - box[0], closeTo(b.length, 0.001), reason: b.id);
        expect(box[4] - box[1], closeTo(b.height, 0.001), reason: b.id);
        expect(box[5] - box[2], closeTo(b.width, 0.001), reason: b.id);
        expect(box[1], closeTo(0, 1e-6), reason: '${b.id} on the ground');
        // Kei class limits (3.40 x 1.48 x 2.00).
        expect(b.length, lessThanOrEqualTo(3.4));
        expect(b.width, lessThanOrEqualTo(1.48));
        expect(b.height, lessThanOrEqualTo(2.0));
      }
    });

    test('blueprint sizes', () {
      final truck = carBody('keiTruck')!, roadster = carBody('roadster')!;
      final four = carBody('kei4x4')!;
      // (The blueprints drawn to full kei size: 3.395 by 1.475.)
      expect(
        [truck.length, truck.width, truck.height, truck.wheelbase],
        [3.395, 1.475, 1.85, 2.0176],
      );
      expect(truck.length - truck.rearAxleS, closeTo(0.5956, 1e-9));
      expect(truck.cargo!.toS - truck.cargo!.fromS, closeTo(1.97, 0.03));
      expect(
        [roadster.length, roadster.width, roadster.height],
        [3.395, 1.475, 1.18],
      );
      expect(
        [roadster.wheelbase, roadster.trackF, roadster.trackR],
        [2.285, 1.3, 1.275],
      );
      expect(roadster.clearance, 0.125);
      expect([four.length, four.wheelbase], [3.395, 2.1802]);
    });

    test('wheels on the ground, inside the body, clear of the arches', () {
      for (final b in carBodies) {
        final m = sharedCarModel(_on(b.id));
        final wheels = m.pieces.where((p) => p.wheel).toList();
        expect(wheels, hasLength(4), reason: b.id);
        for (final w in wheels) {
          final box = w.mesh.bounds;
          expect(box[1] + w.position.y, closeTo(0, 0.001), reason: b.id);
          expect(
            box[5] + w.position.z.abs(),
            lessThanOrEqualTo(b.width / 2 + 1e-6),
            reason: '${b.id} ${w.name} sticks out',
          );
        }
        final hubs = wheels.map((w) => w.position.x).toSet().toList()..sort();
        expect(hubs.last - hubs.first, closeTo(b.wheelbase, 1e-6));
        // The arch has room over the wheel, under the body's top.
        for (final s in [b.frontAxleS, b.rearAxleS]) {
          expect(
            b.wheelRadius + b.archRadius,
            lessThan(b.lowerTop(s) - 0.05),
            reason: '${b.id} arch at $s',
          );
          expect(s - b.archRadius, greaterThan(0), reason: b.id);
          expect(s + b.archRadius, lessThan(b.length), reason: b.id);
        }
      }
    });

    test('the build is pure: it runs off the UI thread', () async {
      final d = _on('keiVan');
      final here = buildCarModel(d);
      final there = await Isolate.run(() => buildCarModel(d));
      expect(there.triangleCount, here.triangleCount);
      expect(there.bounds, here.bounds);
      expect(there.design, here.design);
    });

    test('a car sorts with the people in it', () {
      expect(carSortGroup, facetSortGroup);
    });

    test('within the triangle budget', () {
      for (final b in carBodies) {
        expect(
          sharedCarModel(_on(b.id)).triangleCount,
          // (With the interior: the Kei Van's long cabin is the most.
          // 3150 before the underside's sump, axle, arms, tank and
          // exhaust run: about 160 on a body with a live axle; 3300
          // before a grey box built its stock lamps, which light: +60.)
          lessThan(3400),
          reason: b.id,
        );
      }
    });
  });

  group('mounts', () {
    const core = [
      'headSocket.left',
      'headSocket.right',
      'tailSocket.left',
      'tailSocket.right',
      'grille',
      'bumperF',
      'bumperR',
      'sill.left',
      'sill.right',
      'arch.front.left',
      'arch.front.right',
      'arch.rear.left',
      'arch.rear.right',
      'roof',
      'mirror.left',
      'mirror.right',
      'hatch',
      'exhaust.left',
      'engineBay',
      'cabin',
      'plateF',
      'plateR',
      'under',
    ];

    test('every body publishes the core set, ids unique', () {
      for (final b in carBodies) {
        final m = mountsFor(b, Drive.rhd);
        final ids = [for (final x in m.all) x.id];
        expect(ids.toSet().length, ids.length, reason: '${b.id}: $ids');
        for (final id in core) {
          expect(m.byId(id), isNotNull, reason: '${b.id} lacks $id');
        }
        expect(m.of(MountKind.door).length, greaterThanOrEqualTo(2));
        expect(m.has(MountKind.bonnet), b.bonnet, reason: b.id);
        // (A wing's seat: the tail's lid, or the roof's back edge on a
        // body whose tail has none for it.)
        expect(m.has(MountKind.deck), isTrue, reason: b.id);
        expect(m.has(MountKind.cargo), b.cargo != null, reason: b.id);
        expect(m.cabin.seats, hasLength(b.seats), reason: b.id);
        expect(m.cabin.seats.where((s) => s.driver), hasLength(1));
      }
    });

    test('every mount lies on or in the car', () {
      for (final b in carBodies) {
        final box = sharedCarModel(_on(b.id)).bounds;
        for (final m in mountsFor(b, Drive.rhd).all) {
          for (final p in m.points) {
            final inside =
                p.x >= box[0] - 0.02 &&
                p.x <= box[3] + 0.02 &&
                p.y >= box[1] - 0.02 &&
                p.y <= box[4] + 0.02 &&
                p.z >= box[2] - 0.02 &&
                p.z <= box[5] + 0.02;
            expect(inside, isTrue, reason: '${b.id} ${m.id} at $p');
          }
        }
      }
    });

    test('left and right mounts mirror each other', () {
      for (final b in carBodies) {
        final m = mountsFor(b, Drive.rhd);
        for (final r in m.all.where((x) => x.side == CarSide.right)) {
          final l = m.byId(r.id.replaceAll('.right', '.left'));
          expect(l, isNotNull, reason: '${b.id} ${r.id}');
          final a = r.mirrored().points, c = l!.points;
          for (var i = 0; i < a.length; i++) {
            expect((a[i] - c[i]).length, lessThan(1e-9), reason: r.id);
          }
        }
      }
    });

    test('arches hold the stock wheel', () {
      for (final b in carBodies) {
        for (final a in mountsFor(b, Drive.rhd).arches) {
          expect(a.maxWheelRadius, greaterThan(a.wheelRadius), reason: b.id);
          expect(a.maxWheelWidth, greaterThan(a.wheelWidth), reason: b.id);
          expect(a.steers, a.axle == Axle.front);
        }
      }
    });

    test('left-hand drive mirrors the cabin only', () {
      for (final b in carBodies) {
        final r = mountsFor(b, Drive.rhd), l = mountsFor(b, Drive.lhd);
        expect(r.cabin.driverSide, CarSide.right);
        expect(l.cabin.driverSide, CarSide.left);
        final pr = (r.cabin.pedalMin + r.cabin.pedalMax) / 2;
        final pl = (l.cabin.pedalMin + l.cabin.pedalMax) / 2;
        if (r.cabin.seats.length == 1 && b.seats == 1) {
          // One seat in the middle (the Micro Van): the same either way.
          for (final c in [r.cabin, l.cabin]) {
            expect(c.driverSeat.hip.z, 0, reason: b.id);
            expect(c.columnTo.z, closeTo(0, 1e-9), reason: b.id);
          }
          expect(pr.z, closeTo(0, 1e-9), reason: b.id);
          expect(pl.z, closeTo(0, 1e-9), reason: b.id);
        } else {
          expect(r.cabin.driverSeat.hip.z, greaterThan(0), reason: b.id);
          expect(l.cabin.driverSeat.hip.z, lessThan(0), reason: b.id);
          expect(l.cabin.columnTo.z, -r.cabin.columnTo.z);
          expect(l.cabin.columnTo.z.sign, l.cabin.driverSeat.hip.z.sign);
          expect(pl.z, closeTo(-pr.z, 1e-9));
          expect(pr.z.sign, r.cabin.driverSeat.hip.z.sign);
        }
        // Everything else is the same.
        for (final m in r.all.where((m) => m.kind != MountKind.cabin)) {
          final o = l.byId(m.id)!;
          for (var i = 0; i < m.points.length; i++) {
            expect(m.points[i], o.points[i], reason: '${b.id} ${m.id}');
          }
        }
        // The pedals and the wheel are ahead of the driver.
        final hip = r.cabin.driverSeat.hip;
        expect(r.cabin.columnTo.x, greaterThan(hip.x));
        expect(r.cabin.pedalMin.x, greaterThan(hip.x));
        expect(r.cabin.headroomY, greaterThan(hip.y + 0.5), reason: b.id);
      }
    });
  });

  group('hot hatch', () {
    (double, double) zSpan(CarModel m, String piece) {
      final p = m.pieces.firstWhere((p) => p.name == piece);
      var lo = double.infinity, hi = -double.infinity;
      for (var i = 2; i < p.mesh.positions.length; i += 3) {
        final z = p.mesh.positions[i] + p.position.z;
        if (z < lo) lo = z;
        if (z > hi) hi = z;
      }
      return (lo, hi);
    }

    test('a modelled body: panels, glass, lamps, cabin, one page', () {
      final m = sharedCarModel(_on('hotHatch'));
      final names = {for (final p in m.pieces) p.name};
      expect(
        names,
        containsAll([
          'door.right',
          'door.left',
          'bonnet',
          'hatch',
          'roof',
          'glass.windscreen',
          'glass.hatch',
          'light.head.right',
          'light.tail.left',
          'seat.front.right',
          'seat.rear',
          'dash',
          'steering',
          'wheel.front.right',
        ]),
      );
      expect(m.page, isNotNull);
      expect(m.page!.length, m.pageSize * m.pageSize);
      expect(m.pageSize, pageTexels);
      expect(m.pieces.where((p) => p.glass), isNotEmpty);
      for (final p in m.pieces.where((p) => p.glass)) {
        // (Windows, and the lamps' lenses.)
        expect(p.name, anyOf(startsWith('glass.'), startsWith('lens.')));
      }
    });

    test('doors, bonnet and hatch open about their mounts', () {
      final m = sharedCarModel(_on('hotHatch'));
      expect(
        {for (final v in m.movers) v.id},
        {
          'door.right',
          'door.left',
          'bonnet',
          'hatch',
          // (Each door's window, on it: test/windows_test.dart.)
          'window.door.right',
          'window.door.left',
          // (test/wipers_test.dart.)
          ...wiperIds,
        },
      );
      for (final v in m.movers) {
        if (v.on == null) {
          expect(v.angle.abs(), greaterThan(0.5), reason: v.id);
        }
        expect(
          m.pieces.where((p) => p.mover == v.id),
          isNotEmpty,
          reason: v.id,
        );
      }
      // Hinged at the front of the door, the back of the bonnet and the
      // top of the hatch.
      final door = m.movers.firstWhere((v) => v.id == 'door.right');
      final bonnet = m.movers.firstWhere((v) => v.id == 'bonnet');
      final hatch = m.movers.firstWhere((v) => v.id == 'hatch');
      expect(door.pivot.x, greaterThan(0));
      expect(door.pivot.z, greaterThan(0.5));
      expect(bonnet.pivot.x, lessThan(door.pivot.x + 0.3));
      expect(hatch.pivot.y, greaterThan(1.2));
      expect(hatch.pivot.x, lessThan(-1));
    });

    test('poses', () {
      expect(CarPose.shut.of('bonnet'), 0);
      expect(CarPose.allOpen.of('door.left'), 1);
      final p = CarPose.shut.withPart('hatch', 0.5);
      expect(p.of('hatch'), 0.5);
      expect(p.of('bonnet'), 0);
    });

    test('the wheel and pedals are on the driving side', () {
      final r = sharedCarModel(_on('hotHatch'));
      final l = sharedCarModel(_on('hotHatch', Drive.lhd));
      for (final piece in ['steering', 'pedals']) {
        final (rLo, rHi) = zSpan(r, piece);
        final (lLo, lHi) = zSpan(l, piece);
        expect(rLo, greaterThan(0), reason: piece);
        expect(lHi, lessThan(0), reason: piece);
        // (The pedals keep their order, so they are not an exact mirror.)
        expect(lLo, closeTo(-rHi, 0.02), reason: piece);
        expect(lHi, closeTo(-rLo, 0.02), reason: piece);
      }
      // The wheel sits at the cabin mount's column.
      final hub = r.mounts.cabin.columnTo;
      final (lo, hi) = zSpan(r, 'steering');
      expect(hub.z, inInclusiveRange(lo, hi));
      // Nothing else of the body changes side.
      expect(l.triangleCount, r.triangleCount);
      expect(zSpan(l, 'roof'), zSpan(r, 'roof'));
    });

    test('lamp sockets and plates are measured off the body', () {
      final m = sharedCarModel(_on('hotHatch'));
      for (final (id, piece) in [
        ('headSocket.right', 'light.head.right'),
        ('headSocket.left', 'light.head.left'),
        ('tailSocket.right', 'light.tail.right'),
        ('tailSocket.left', 'light.tail.left'),
      ]) {
        final s = m.mounts.byId(id) as OpeningMount;
        // (The lens is cut by what its parts do: the indicator and the
        // high beam are pieces of their own.)
        var (lo, hi) = zSpan(m, piece);
        for (final p in m.pieces) {
          if (!p.name.startsWith('$piece.')) continue;
          final (l, h) = zSpan(m, p.name);
          lo = math.min(lo, l);
          hi = math.max(hi, h);
        }
        expect(s.centre.z, inInclusiveRange(lo, hi), reason: id);
        expect(hi - lo, closeTo(s.width, 0.02), reason: id);
        expect(s.depth, greaterThan(0.01), reason: id);
      }
    });
  });
}
