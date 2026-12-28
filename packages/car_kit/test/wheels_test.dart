// The wheels: their options, the arch-fit rules and repair, where they
// stand, the ride height, camber, brakes and the triangle budget.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarDesign(parts: {'body': body, ...parts});

/// The extremes the geometry is checked at (before repair).
const _asks = <Map<String, String>>[
  {},
  {'wheelSize': '12', 'tyreWidth': '135', 'offset': 'in20'},
  {'wheelSize': '17', 'tyreWidth': '205', 'offset': 'out35'},
  {'ride': 'slammed', 'camber': 'extreme', 'wheelSize': '17'},
  {'ride': 'lifted', 'tyre': 'offroad', 'tyreWidth': '205'},
  {'brakes': 'big', 'wheelSize': '12', 'rim': 'deepDish'},
  {'camber': 'stance', 'offset': 'out20', 'tyre': 'stretched'},
];

/// Every vertex of [p] in car space.
Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

void main() {
  group('options', () {
    test('twelve rims, five finishes, eleven tyres, sizes and stances', () {
      final wheels = CarKit.areas.firstWhere((a) => a.id == 'wheels');
      expect(wheels.shot, 'wheel');
      final ids = [
        for (final s in CarKit.slots)
          if (s.area == 'wheels') s.id,
      ];
      expect(ids, [
        'rim',
        'rimFinish',
        // (The rear rims in a colour of their own: paint/rim_split.dart.)
        'rimRear',
        'tyre',
        'wheelSize',
        'tyreWidth',
        'tyreHeight',
        'offset',
        'camber',
        'ride',
        'brakes',
      ]);
      expect(CarKit.slot('rim')!.options, hasLength(12));
      expect(CarKit.slot('rimFinish')!.options.map((o) => o.id), [
        'painted',
        'polishedLip',
        'chrome',
        'gold',
        'gunmetal',
      ]);
      expect(CarKit.slot('tyre')!.options.map((o) => o.id), [
        'street',
        'slick',
        'offroad',
        'whitewall',
        'stretched',
        // (The newer treads, 2026-12-21.)
        'keiVan',
        'touring',
        'asymmetric',
        'directional',
        'allTerrain',
        'mudLug',
      ]);
      expect(CarKit.slot('wheelSize')!.options.map((o) => o.id), [
        'stock',
        '12',
        '13',
        '14',
        '15',
        '16',
        '17',
      ]);
      expect(CarKit.slot('ride')!.options.map((o) => o.id).toSet(), {
        'stock',
        'lifted',
        'raised',
        'lowered',
        'slammed',
        'high',
        'sky',
      });
      for (final s in CarKit.wheelSlots) {
        expect(s.start, anyOf('stock', 'none', isNotEmpty));
        for (final o in s.options) {
          expect(o.label, isNotEmpty);
        }
      }
      expect(CarKit.channel('caliper'), isNotNull);
      expect(CarKit.channel('rim')!.area, 'wheels');
    });

    test('stock wheels are the body\'s own and fit every body', () {
      for (final b in carBodies) {
        final d = CarKit.repair(_car(b.id));
        expect(CarKit.wheelFit(d), isEmpty, reason: b.id);
        final w = CarKit.wheelsOf(d);
        expect(w.radius, closeTo(b.wheelRadius, 1e-9), reason: b.id);
        expect(w.width, b.wheelWidth);
        expect(w.inch, b.rimInch);
        expect(w.ride, 0);
        final m = sharedCarModel(d);
        expect(m.lift, 0);
        for (final a in m.mounts.arches) {
          final p = m.pieces.firstWhere(
            (p) => p.name == 'wheel.${a.axle.name}.${a.side.name}',
          );
          expect(p.position.x, a.hub.x);
          expect(p.position.z, a.hub.z);
          expect(p.position.y, closeTo(b.wheelRadius, 0.003), reason: b.id);
        }
      }
    });
  });

  group('arch fit', () {
    test('too tall, poking, rubbing and big brakes are flagged', () {
      String? kind(Map<String, String> parts, [String body = 'hotHatch']) {
        final p = CarKit.wheelFit(_car(body, parts));
        return p.isEmpty ? null : p.map((x) => x.kind).join(',');
      }

      expect(kind({}), isNull);
      expect(kind({'tyre': 'offroad'}), 'tall');
      expect(kind({'tyre': 'offroad', 'ride': 'raised'}), isNull);
      expect(kind({'ride': 'slammed'}), 'tall');
      expect(kind({'ride': 'slammed', 'tyre': 'stretched'}), isNull);
      expect(kind({'offset': 'out35'}), 'poke');
      expect(kind({'offset': 'out20'}), isNull);
      expect(kind({'camber': 'extreme'}), 'inner');
      expect(kind({'camber': 'extreme', 'offset': 'out20'}), isNull);
      // (At full kei size the Hot Hatch's arches take the widest tyre;
      // the Gullwing's do not.)
      expect(kind({'tyreWidth': '205'}), isNull);
      expect(kind({'tyreWidth': '205'}, 'gullwingCoupe'), 'poke,inner');
      expect(kind({'tyreWidth': '195'}, 'gullwingCoupe'), isNull);
      expect(
        kind({'brakes': 'big', 'wheelSize': '12', 'rim': 'spoke5'}),
        'brakes',
      );
      expect(
        kind({'brakes': 'big', 'wheelSize': '13', 'rim': 'spoke5'}),
        isNull,
      );
      // In words, with how far.
      final why = CarKit.wheelFit(_car('hotHatch', {'tyre': 'offroad'}));
      expect(why.single.message, startsWith('Too tall for the arches by '));
      expect(why.single.message, contains('ride height'));
      final v = CarKit.validate(_car('hotHatch', {'offset': 'out35'}));
      expect(v.single, contains('overfenders'));
      expect(v.single, startsWith('Wheels on the Hot Hatch: Sticks out'));
    });

    test('an option that would not fit says why (the creator greys it)', () {
      final d = CarKit.repair(_car('hotHatch', {'tyre': 'offroad'}));
      expect(CarKit.wheelProblem(d, 'ride', 'raised'), isNull);
      expect(CarKit.wheelProblem(d, 'ride', 'lifted'), isNull);
      expect(CarKit.wheelProblem(d, 'ride', 'slammed'), startsWith('Too tall'));
      expect(CarKit.wheelProblem(d, 'rim', 'turbine'), isNull);
    });

    test('repair picks the nearest that fits: the largest wheel', () {
      CarDesign fix(Map<String, String> parts) =>
          CarKit.repair(_car('hotHatch', parts));
      // Too wide: the widest that fits (the Gullwing's arches; the Hot
      // Hatch's take the widest at full kei size).
      expect(
        CarKit.repair(_car('gullwingCoupe', {'tyreWidth': '205'}))
            .parts['tyreWidth'],
        '195',
      );
      // Poking: the most offset that fits.
      expect(fix({'offset': 'out35'}).parts['offset'], 'out20');
      // Rubbing with camber: the most camber that fits.
      expect(fix({'camber': 'extreme'}).parts['camber'], 'stance');
      // Big brakes in a 12-inch rim: the next brakes down.
      expect(fix({'brakes': 'big', 'wheelSize': '12'}).parts['brakes'], 'disc');
      // Chunky tyres too tall: the least lift that clears them.
      final o = fix({'tyre': 'offroad'});
      expect(o.parts['tyre'], 'offroad');
      expect(o.parts['ride'], 'raised');
      // Slammed on 17s: a smaller wheel first, then the ride if need be.
      final s = fix({'ride': 'slammed', 'wheelSize': '17'});
      expect(CarKit.wheelFit(s), isEmpty);
      for (final b in carBodies) {
        for (final ask in _asks) {
          for (final rim in RimStyle.values) {
            final d = CarKit.repair(_car(b.id, {...ask, 'rim': rim.name}));
            expect(CarKit.validate(d), isEmpty, reason: '${b.id} $ask');
            expect(CarKit.repair(d), d, reason: '${b.id} $ask');
          }
        }
      }
    });

    test('what repair lets through really fits: tyres clear the arches', () {
      for (final b in carBodies) {
        for (final ask in _asks) {
          for (final tyre in TyreKind.values) {
            final m = sharedCarModel(
              CarKit.repair(_car(b.id, {...ask, 'tyre': tyre.name})),
            );
            for (final a in m.mounts.arches) {
              final id = '${a.axle.name}.${a.side.name}';
              final skin = a.hub.z.abs() + a.maxWheelWidth / 2;
              final centre = a.hub.y + m.lift;
              for (final p in m.pieces) {
                if (p.name != 'wheel.$id' && p.name != 'caliper.$id') continue;
                var low = double.infinity;
                for (final v in _points(p)) {
                  low = math.min(low, v.y);
                  final dx = v.x - a.hub.x, dy = v.y - centre;
                  // Above the arch's centre: inside its round top.
                  if (dy > 0) {
                    expect(
                      math.sqrt(dx * dx + dy * dy),
                      lessThan(a.archRadius - 0.001),
                      reason: '${b.id} ${p.name} $ask $tyre',
                    );
                  }
                  // At and above the hub: no further out than allowed.
                  if (v.y >= p.position.y) {
                    expect(
                      v.z.abs(),
                      lessThan(skin + pokeAllowance + 0.002),
                      reason: '${b.id} ${p.name} pokes $ask',
                    );
                  }
                }
                if (p.wheel) {
                  expect(
                    low,
                    closeTo(0, 1e-6),
                    reason: '${b.id} on the ground',
                  );
                }
              }
            }
          }
        }
      }
    });
  });

  group('steering', () {
    const rubs = {'wheelSize': '15', 'offset': 'out20', 'ride': 'lowered'};

    test('stock wheels clear their arches at full lock on every body', () {
      for (final b in carBodies) {
        final w = CarKit.wheelsOf(CarKit.repair(_car(b.id)));
        final arches = CarKit.mountsOf(b).arches;
        expect(arches.where((a) => a.steers), hasLength(2), reason: b.id);
        for (final a in arches.where((a) => a.steers)) {
          expect(a.axle, Axle.front);
          expect(lockRub(w, a), lessThan(0), reason: b.id);
        }
      }
    });

    test('a wheel that fits straight but rubs at full lock is flagged', () {
      // The same wheels fit at stock height; lowered, they fit standing
      // straight only.
      expect(
        CarKit.wheelFit(
          _car('hotHatch', {'wheelSize': '15', 'offset': 'out20'}),
        ),
        isEmpty,
      );
      final p = CarKit.wheelFit(_car('hotHatch', rubs)).single;
      expect(p.kind, 'lock');
      expect(p.by, inInclusiveRange(0.002, 0.012));
      expect(
        p.message,
        matches(RegExp(r'^Rubs the arch at full lock by \d+ mm: needs ')),
      );
      expect(p.message, contains('ride height'));
      expect(
        CarKit.validate(_car('hotHatch', rubs)).single,
        startsWith('Wheels on the Hot Hatch: Rubs the arch at full lock'),
      );
      // A wheel too tall standing straight is said so once, not twice.
      final tall = CarKit.wheelFit(_car('hotHatch', {'ride': 'slammed'}));
      expect(tall.map((x) => x.kind), ['tall']);
    });

    test('size, width, offset either way, camber and ride height count', () {
      final a = CarKit.mountsOf(CarKit.bodyOf(_car('hotHatch'))).arches
          .firstWhere((a) => a.steers);
      double rub(Map<String, String> parts) =>
          lockRub(CarKit.wheelsOf(_car('hotHatch', parts)), a);
      final base = rub({'wheelSize': '14'});
      expect(rub({'wheelSize': '16'}), greaterThan(base));
      expect(rub({'wheelSize': '14', 'tyreWidth': '185'}), greaterThan(base));
      expect(rub({'wheelSize': '14', 'offset': 'out20'}), greaterThan(base));
      expect(rub({'wheelSize': '14', 'offset': 'in20'}), greaterThan(base));
      expect(rub({'wheelSize': '14', 'ride': 'lowered'}), greaterThan(base));
      expect(rub({'wheelSize': '14', 'ride': 'raised'}), lessThan(base));
      expect(
        rub({'wheelSize': '14', 'camber': 'stance'}),
        isNot(closeTo(base, 1e-4)),
      );
      // Lowering takes exactly its height out of the room at the top...
      // and the tyre's corners more as they swing.
      expect(
        rub({'wheelSize': '14', 'ride': 'lowered'}) - base,
        inInclusiveRange(0.012, 0.02),
      );
    });

    test('repair picks the nearest fix; the creator greys what would rub', () {
      final d = CarKit.repair(_car('hotHatch', rubs));
      expect(CarKit.wheelFit(d), isEmpty);
      // No offset or width clears it lowered: back up to stock height.
      expect(d.parts['wheelSize'], '15');
      expect(d.parts['offset'], 'out20');
      expect(d.parts['ride'], 'stock');
      expect(
        CarKit.wheelProblem(d, 'ride', 'lowered'),
        startsWith('Rubs the arch at full lock by '),
      );
      // Where less offset does it, the offset gives way first.
      final e = CarKit.repair(
        _car('hotHatch', {
          'wheelSize': '14',
          'offset': 'out20',
          'ride': 'lowered',
        }),
      );
      expect(e.parts['ride'], 'lowered');
      expect(e.parts['wheelSize'], '14');
      expect(e.parts['offset'], isNot('out20'));
      expect(CarKit.wheelFit(e), isEmpty);
    });

    /// The furthest any vertex of [m]'s front tyres gets past the arch's
    /// round (over its top and shoulders) steered either way.
    double worst(CarModel m) {
      var over = double.negativeInfinity;
      for (final a in m.mounts.arches.where((a) => a.steers)) {
        final p = m.pieces.firstWhere(
          (p) => p.name == 'wheel.${a.axle.name}.${a.side.name}',
        );
        final k = p.kingpin!;
        expect(k.x, a.hub.x);
        expect(k.z, a.hub.z);
        final centre = a.hub.y + m.lift;
        for (var i = -7; i <= 7; i++) {
          final d = steerLock * i / 7;
          final c = math.cos(d), s = math.sin(d);
          for (final v in _points(p)) {
            final x = v.x - k.x, z = v.z - k.z;
            final dx = x * c + z * s, dy = v.y - centre;
            if (dy > a.archRadius / 2) {
              over = math.max(
                over,
                math.sqrt(dx * dx + dy * dy) - a.archRadius,
              );
            }
          }
        }
      }
      return over;
    }

    test('what repair lets through really clears: the tyres as built', () {
      for (final b in carBodies) {
        for (final ask in [..._asks, rubs]) {
          for (final tyre in TyreKind.values) {
            final m = sharedCarModel(
              CarKit.repair(_car(b.id, {...ask, 'tyre': tyre.name})),
            );
            expect(
              worst(m),
              lessThan(-lockGap + 0.0005),
              reason: '${b.id} $ask $tyre',
            );
          }
        }
      }
      // Built as asked, the flagged wheels are in the arch by what the
      // flag says.
      final asked = _car('hotHatch', rubs);
      final by = CarKit.wheelFit(asked).single.by;
      expect(worst(buildCarModelAsAsked(asked)), closeTo(by - lockGap, 0.0015));
    });

    test('built as asked keeps wheels that do not fit', () {
      final asked = _car('hotHatch', {...rubs, 'rim': 'mesh', 'nope': 'x'});
      final m = buildCarModelAsAsked(asked);
      expect(m.design.parts['ride'], 'lowered');
      expect(m.design.parts['rim'], 'mesh');
      expect(m.design.parts.containsKey('nope'), isFalse);
      expect(m.lift, -0.02);
      expect(sharedCarModel(asked).design.parts['ride'], 'stock');
    });

    test('the front wheels steer about their kingpins', () async {
      final m = sharedCarModel(
        CarKit.repair(
          _car('hotHatch', {
            'rim': 'spoke5',
            'brakes': 'disc',
            'offset': 'out20',
          }),
        ),
      );
      final car = await instantiateCar(m);
      final nodes = car.root.byName();
      Vector3 at(String name) => nodes[name]!.position.clone();
      final before = {for (final p in m.pieces) p.name: at(p.name)};
      for (final angle in [steerLock, -steerLock]) {
        car.steer(angle);
        expect(car.steering, angle);
        for (final p in m.pieces) {
          final now = at(p.name), was = before[p.name]!;
          final front = p.name.contains('.front.');
          if (!front || !(p.wheel || p.unsprung)) {
            expect(p.kingpin, isNull, reason: p.name);
            expect(now, was, reason: p.name);
            continue;
          }
          // Still its offset from the kingpin, swung round it.
          final k = p.kingpin!;
          expect((now - k).length, closeTo(0.02, 1e-9), reason: p.name);
          expect(
            (now - was).length,
            closeTo(0.04 * math.sin(angle.abs() / 2), 1e-9),
          );
          expect(now.y, was.y);
          // A point on the tyre's front (wheel space +X) turns to the
          // left for a positive angle (-Z).
          final nose = nodes[p.name]!.local.transformed3(Vector3(0.2, 0, 0));
          expect((nose.z - now.z).sign, -angle.sign, reason: p.name);
          expect(nose.x - now.x, closeTo(0.2 * math.cos(angle), 1e-9));
        }
      }
      // Rolling and steering together; straight again.
      car.roll(0.7);
      expect(nodes['wheel.front.right']!.rotation.radians, greaterThan(0.7));
      expect(nodes['wheel.rear.right']!.rotation.radians, closeTo(0.7, 1e-9));
      car.roll(0);
      car.steer(0);
      for (final p in m.pieces) {
        expect((at(p.name) - before[p.name]!).length, lessThan(1e-12));
      }
      car.dispose();
    });
  });

  group('build', () {
    test('mesh rims: a real lattice between the cap and the lip', () {
      for (final (rim, most) in [
        // (Each 150 more than before the interior was built as parts,
        // 70 more than before the underside, 20 more than before the
        // lamps were cut by what they do, 34 more than before the
        // wipers and washers.)
        (RimStyle.mesh, 2844),
        (RimStyle.fineMesh, 2944),
      ]) {
        final (count, lean, wide) = rim.lattice;
        expect(count, greaterThanOrEqualTo(16));
        expect(2 * lean % 1, 0, reason: 'the spokes meet at both ends');
        expect(wide, inInclusiveRange(0.006, 0.02));
        expect(rim.open, isFalse);
        for (final size in ['12', '14', '17']) {
          final d = CarKit.repair(
            _car('hotHatch', {'rim': rim.name, 'wheelSize': size}),
          );
          final w = CarKit.wheelsOf(d);
          final m = sharedCarModel(d);
          expect(m.triangleCount, lessThan(most), reason: rim.name);
          final wheel = m.pieces.firstWhere(
            (p) => p.name == 'wheel.front.right',
          );
          // Its spokes: flat faces in the face's plane and one just
          // behind it, between the cap and the dish's wall.
          final v = wheel.mesh.positions, idx = wheel.mesh.indices;
          final planes = <int, int>{};
          for (var t = 0; t < idx.length; t += 3) {
            final zs = [for (var k = 0; k < 3; k++) v[idx[t + k] * 3 + 2]];
            if ((zs[0] - zs[1]).abs() > 1e-6 || (zs[0] - zs[2]).abs() > 1e-6) {
              continue;
            }
            final rs = [
              for (var k = 0; k < 3; k++)
                math.sqrt(
                  math.pow(v[idx[t + k] * 3], 2) +
                      math.pow(v[idx[t + k] * 3 + 1], 2),
                ),
            ];
            final lo = rs.reduce(math.min), hi = rs.reduce(math.max);
            if (lo < rim.cap || hi > w.barrel - 0.003 || lo > hi - 0.03) {
              continue;
            }
            final z = (zs[0] * 1e4).round();
            planes[z] = (planes[z] ?? 0) + 1;
          }
          expect(planes.length, 2, reason: '$planes');
          expect(planes.values, everyElement(2 * count));
          final zs = planes.keys.toList()..sort();
          expect((zs[1] - zs[0]) / 1e4, closeTo(flushGap, 1e-4));
          expect(zs[1] / 1e4, closeTo(w.zFace, 1e-4));
        }
      }
    });

    test('ride height raises the body, not the wheels', () {
      final stock = sharedCarModel(CarKit.repair(_car('hotHatch')));
      for (final (ride, mm) in [('lowered', -20), ('raised', 35)]) {
        final m = sharedCarModel(
          CarKit.repair(_car('hotHatch', {'ride': ride})),
        );
        expect(m.lift, mm / 1000);
        for (final p in m.pieces) {
          final s = stock.pieces.firstWhere((q) => q.name == p.name);
          final rise = p.wheel || p.unsprung ? 0 : mm / 1000;
          expect(p.position.y, closeTo(s.position.y + rise, 1e-9));
        }
        for (final (i, mv) in m.movers.indexed) {
          expect(
            mv.pivot.y,
            closeTo(stock.movers[i].pivot.y + mm / 1000, 1e-9),
          );
        }
        expect(m.bounds[1], closeTo(0, 1e-6));
      }
    });

    test(
      'camber leans the tops in; the wheels roll round their axles',
      () async {
        final d = CarKit.repair(
          _car('hotHatch', {'camber': 'stance', 'offset': 'out10'}),
        );
        final m = sharedCarModel(d);
        for (final p in m.pieces.where((p) => p.wheel)) {
          final sign = p.position.z.sign;
          // The top of the wheel leans in: its outer face looks up a little.
          expect(p.axle.z.sign, 1);
          expect((p.axle * sign).y, greaterThan(0.05));
          // (The top half's middle is further in than the bottom half's.)
          double midZ(bool top) {
            final l = [
              for (final v in _points(p))
                if ((v.y > p.position.y + 0.15) == top &&
                    (v.y - p.position.y).abs() > 0.15)
                  v.z,
            ];
            return l.reduce((a, b) => a + b) / l.length;
          }

          expect((midZ(true) - midZ(false)) * sign, lessThan(-0.008));
          expect(math.acos(p.axle.z.abs()), closeTo(4 * math.pi / 180, 1e-6));
        }
        final car = await instantiateCar(m);
        car.roll(1.3);
        for (final w in car.wheels) {
          expect(w.rotation.axis.y.abs(), greaterThan(0.05));
        }
        car.dispose();
      },
    );

    test('callipers behind open rims only, inside the rim, not rolling', () {
      for (final rim in RimStyle.values) {
        final d = CarKit.repair(
          _car('hotHatch', {
            'rim': rim.name,
            'brakes': 'big',
            'wheelSize': '15',
          }),
        );
        final m = sharedCarModel(d);
        final callipers = m.pieces.where((p) => p.name.startsWith('caliper'));
        expect(callipers.length, rim.open ? 4 : 0, reason: rim.name);
        final w = CarKit.wheelsOf(d);
        for (final c in callipers) {
          expect(c.unsprung, isTrue);
          expect(c.wheel, isFalse);
          for (final v in _points(c)) {
            final dx = v.x - c.position.x, dy = v.y - c.position.y;
            expect(math.sqrt(dx * dx + dy * dy), lessThan(w.barrel));
          }
        }
      }
    });

    test('the wheels are the same for either drive side', () {
      for (final b in carBodies) {
        final r = sharedCarModel(CarKit.repair(_car(b.id, {'rim': 'spoke5'})));
        final l = sharedCarModel(
          CarKit.repair(_car(b.id, {'rim': 'spoke5', 'drive': 'lhd'})),
        );
        final rw = r.pieces.where((p) => p.wheel || p.unsprung).toList();
        final lw = l.pieces.where((p) => p.wheel || p.unsprung).toList();
        expect(lw.length, rw.length);
        for (var i = 0; i < rw.length; i++) {
          expect(lw[i].name, rw[i].name);
          expect(lw[i].position, rw[i].position);
          expect(lw[i].mesh.positions, rw[i].mesh.positions);
        }
      }
    });

    test('within the triangle budget with every rim and tyre', () {
      var most = 0;
      for (final rim in RimStyle.values) {
        for (final tyre in TyreKind.values) {
          final d = _car('hotHatch', {
            'rim': rim.name,
            'tyre': tyre.name,
            'brakes': 'big',
            'wheelSize': '15',
            'ride': 'lifted',
          });
          most = math.max(most, sharedCarModel(d).triangleCount);
        }
      }
      // (3000 before the underside: +64. At full kei size the wider
      // windscreen is cut in one more slab, +4, and each headlamp's
      // glass is cut where its lamps are, +4. The wipers and washers
      // every car has: +34.)
      expect(most, lessThan(3124));
    });
  });
}
