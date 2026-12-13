// The wheels: their options, the arch-fit rules and repair, where they
// stand, the ride height, camber, brakes and the triangle budget.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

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
    test('ten rims, five finishes, five tyres, sizes and stances', () {
      final wheels = CarKit.areas.firstWhere((a) => a.id == 'wheels');
      expect(wheels.shot, 'wheel');
      final ids = [
        for (final s in CarKit.slots)
          if (s.area == 'wheels') s.id,
      ];
      expect(ids, [
        'rim',
        'rimFinish',
        'tyre',
        'wheelSize',
        'tyreWidth',
        'offset',
        'camber',
        'ride',
        'brakes',
      ]);
      expect(CarKit.slot('rim')!.options, hasLength(10));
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
        final m = buildCarModel(d);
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
      String? kind(Map<String, String> parts) {
        final p = CarKit.wheelFit(_car('hotHatch', parts));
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
      expect(kind({'tyreWidth': '205'}), 'poke,inner');
      expect(kind({'tyreWidth': '195'}), isNull);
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
      expect(why.single.message, contains('overfenders'));
      final v = CarKit.validate(_car('hotHatch', {'offset': 'out35'}));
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
      // Too wide: the widest that fits.
      expect(fix({'tyreWidth': '205'}).parts['tyreWidth'], '195');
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
            final m = buildCarModel(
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

  group('build', () {
    test('ride height raises the body, not the wheels', () {
      final stock = buildCarModel(CarKit.repair(_car('hotHatch')));
      for (final (ride, mm) in [('lowered', -20), ('raised', 35)]) {
        final m = buildCarModel(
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
        final m = buildCarModel(d);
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
        final m = buildCarModel(d);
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
        final r = buildCarModel(CarKit.repair(_car(b.id, {'rim': 'spoke5'})));
        final l = buildCarModel(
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
          most = math.max(most, buildCarModel(d).triangleCount);
        }
      }
      expect(most, lessThan(3000));
    });
  });
}
