// The sides and aero: their slots and options, what fits which body (and
// why not), repair, shuffle, JSON, the pieces each option builds, what
// moves with the bonnet, hatch and doors, the wider arches overfenders
// give the wheels and the triangle budget.
import 'dart:convert';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/paint/page.dart' show Atlas;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarDesign(parts: {'body': body, ...parts});

CarModel _build(String body, [Map<String, String> parts = const {}]) =>
    sharedCarModel(CarKit.repair(_car(body, parts)));

Set<String> _names(CarModel m) => {for (final p in m.pieces) p.name};

CarPiece _piece(CarModel m, String name) =>
    m.pieces.firstWhere((p) => p.name == name);

CarOption _option(String slot, String id) =>
    CarKit.slot(slot)!.options.firstWhere((o) => o.id == id);

/// Every vertex of [p] in car space.
Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

/// What each aero slot offers, in order.
const _slots = <String, (String, List<String>)>{
  'skirts': ('sides', ['none', 'plain', 'aero', 'stepBar', 'rockSliders']),
  'overfenders': (
    'sides',
    // (box, fatRear, skirts: test/side_parts_test.dart.)
    [
      'none',
      'riveted',
      'rivetedSlim',
      'rivetedWide',
      'bubble',
      'offroad',
      'box',
      'fatRear',
      'skirts',
    ],
  ),
  'mirrors': ('sides', ['door', 'fender', 'aero', 'bus']),
  'visors': ('sides', ['none', 'smoke']),
  'bonnet': (
    'aero',
    ['stock', 'scoop', 'twinVents', 'ventedRace', 'pins', 'bulge'],
  ),
  'wing': (
    'aero',
    [
      'none',
      'roofLip',
      'ducktail',
      'gtLow',
      'gtHigh',
      'swanNeck',
      // (The show wings, test/show_wings_test.dart.)
      'itappane',
      'whaleTail',
      'tallUpright',
      'sharkFin',
      'goalPost',
      'butterfly',
      'stands',
    ],
  ),
  'louvres': ('aero', ['none', 'slats', 'mesh']),
  'aeroFinish': ('aero', ['paint', 'black', 'carbon']),
  'roofRack': (
    'roof',
    ['none', 'rack', 'basket', 'ladder', 'lightBar', 'podRack'],
  ),
  'snorkel': ('roof', ['none', 'snorkel']),
};

/// The heaviest option of every aero slot.
const _heaviest = {
  'skirts': 'rockSliders',
  'overfenders': 'riveted',
  'mirrors': 'aero',
  'visors': 'smoke',
  'bonnet': 'twinVents',
  'wing': 'swanNeck',
  'louvres': 'slats',
  'roofRack': 'podRack',
  'snorkel': 'snorkel',
};

/// The heaviest front and rear kit (kit_test.dart).
const _heaviestKit = {
  'bumperF': 'bullBar',
  'grille': 'chromeRetro',
  'towHook': 'steel',
  'headlights': 'roundTwin',
  'lightCovers': 'eyelids',
  'fogLamps': 'rallyPods',
  'taillights': 'round',
  'bumperR': 'towHitch',
  'exhaust': 'twin',
};

/// Finished builds (the review sheet's).
const _builds = <String, Map<String, String>>{
  'timeAttack': {
    'bumperF': 'aero',
    'grille': 'intercooler',
    'engine': 'turboThree',
    'intercooler': 'front',
    'towHook': 'strap',
    'bumperR': 'diffuser',
    'exhaust': 'oval',
    'skirts': 'aero',
    'overfenders': 'riveted',
    'mirrors': 'aero',
    'bonnet': 'ventedRace',
    'wing': 'gtHigh',
    'aeroFinish': 'carbon',
  },
  'keiRally': {
    'bumperF': 'rally',
    'grille': 'mesh',
    'fogLamps': 'roundYellow',
    'towHook': 'strap',
    'headlights': 'roundTwin',
    'exhaust': 'singleRound',
    'skirts': 'stepBar',
    'bonnet': 'pins',
    'wing': 'roofLip',
    'roofRack': 'podRack',
  },
  'offroad': {
    'bumperF': 'bullBar',
    'grille': 'mesh',
    'towHook': 'steel',
    'bumperR': 'towHitch',
    'exhaust': 'highExit',
    'skirts': 'rockSliders',
    'overfenders': 'offroad',
    'roofRack': 'basket',
    'snorkel': 'snorkel',
    'ride': 'lifted',
    'tyre': 'offroad',
  },
  'classic': {
    'bumperF': 'steelBar',
    'grille': 'chromeRetro',
    'headlights': 'roundSingle',
    'taillights': 'round',
    'exhaust': 'singleRound',
    'mirrors': 'fender',
    'wing': 'ducktail',
    'louvres': 'slats',
    'aeroFinish': 'black',
    'skirts': 'plain',
  },
  'street': {
    'bumperF': 'lip',
    'grille': 'slats',
    'headlights': 'slant',
    'taillights': 'smoked',
    'bumperR': 'diffuser',
    'exhaust': 'twin',
    'skirts': 'plain',
    'overfenders': 'bubble',
    'mirrors': 'aero',
    'visors': 'smoke',
    'bonnet': 'scoop',
    'wing': 'roofLip',
  },
};

void main() {
  group('options', () {
    test('ten slots in the sides, aero and roof areas', () {
      expect([for (final s in CarKit.aeroSlots) s.id], _slots.keys.toList());
      for (final e in _slots.entries) {
        final s = CarKit.slot(e.key)!;
        expect(s.area, e.value.$1, reason: e.key);
        expect([for (final o in s.options) o.id], e.value.$2, reason: e.key);
        expect(s.start, e.value.$2.first);
        for (final o in s.options) {
          expect(o.label, isNotEmpty);
        }
      }
      final areas = [for (final a in CarKit.areas) a.id];
      expect(areas, containsAll(['sides', 'aero', 'roof']));
      // Every slot of the kit is in the list the creator shows.
      for (final s in CarKit.aeroSlots) {
        expect(CarKit.slots, contains(s));
      }
    });

    test('a design with nothing chosen has no aero', () {
      final a = AeroSpec.of(_car('hotHatch'));
      expect(a.isStock, isTrue);
      expect(a.skirts, SideSkirts.none);
      expect(a.mirrors, Mirrors.door);
      expect(a.wing, Wing.none);
      expect(a.finish, AeroFinish.paint);
    });
  });

  group('fit', () {
    test('every option fits the Hot Hatch', () {
      final b = carBody('hotHatch')!;
      for (final s in CarKit.aeroSlots) {
        for (final o in s.options) {
          expect(CarKit.fitProblem(o, b), isNull, reason: '${s.id}.${o.id}');
        }
      }
    });

    test('the first option fits every body', () {
      for (final b in carBodies) {
        for (final s in CarKit.aeroSlots) {
          expect(
            CarKit.fitProblem(s.options.first, b),
            isNull,
            reason: '${b.id} ${s.id}',
          );
        }
      }
    });

    test('what does not fit says why', () {
      String? why(String body, String slot, String id) =>
          CarKit.fitProblem(_option(slot, id), carBody(body)!);
      // No bonnet: no pins to hold one down. (The scoop, the vents and
      // the stalk mirrors are reworked for a cab-over's nose and roof:
      // test/face_extras_test.dart.)
      expect(why('keiTruck', 'bonnet', 'scoop'), isNull);
      expect(why('keiVan', 'bonnet', 'ventedRace'), isNull);
      expect(why('keiVan', 'mirrors', 'fender'), isNull);
      expect(why('keiVan', 'bonnet', 'pins'), contains('bonnet'));
      // Every body takes a wing: with no boot lid or hatch top, on the
      // roof's back edge.
      expect(why('keiTruck', 'wing', 'gtLow'), isNull);
      expect(why('roadster', 'wing', 'gtLow'), isNull);
      // Louvres go over any back window.
      expect(why('keiTruck', 'louvres', 'slats'), isNull);
      expect(why('roadster', 'louvres', 'slats'), isNull);
      expect(why('keiVan', 'louvres', 'slats'), isNull);
      // Every reason is a sentence the creator can show.
      for (final b in carBodies) {
        for (final s in CarKit.aeroSlots) {
          for (final o in s.options) {
            final r = CarKit.fitProblem(o, b);
            if (r != null) expect(r.length, greaterThan(12));
          }
        }
      }
    });

    test('some body turns down every part that needs room', () {
      // (Not the visors: every body's doors have framed windows. Not
      // the wings: every body takes them, on its roof where its tail
      // has no lid; test/lids_test.dart.)
      // (Nor the stalk mirrors, the scoop, the louvres and the roof
      // racks: reworked to go on every body.)
      for (final (slot, id) in [
        ('roofRack', 'rack'),
        ('roofRack', 'basket'),
        ('roofRack', 'ladder'),
        ('mirrors', 'fender'),
        ('bonnet', 'scoop'),
        ('louvres', 'slats'),
        ('wing', 'gtHigh'),
      ]) {
        final o = _option(slot, id);
        for (final b in carBodies) {
          expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} $slot.$id');
        }
      }
      for (final (slot, id) in [('bonnet', 'pins'), ('snorkel', 'snorkel')]) {
        final o = _option(slot, id);
        expect(
          carBodies.any((b) => CarKit.fitProblem(o, b) != null),
          isTrue,
          reason: '$slot.$id',
        );
        expect(
          carBodies.where((b) => CarKit.fitProblem(o, b) == null).length,
          greaterThan(1),
          reason: '$slot.$id',
        );
      }
    });

    test('validate names a part that cannot fit; repair swaps it', () {
      final d = _car('keiTruck', {'bonnet': 'pins', 'snorkel': 'snorkel'});
      final v = CarKit.validate(d);
      expect(v.length, 2);
      expect(v.first, contains('Kei Truck'));
      final r = CarKit.repair(d);
      expect(r.parts['bonnet'], 'stock');
      expect(r.parts['snorkel'], 'none');
      expect(CarKit.validate(r), isEmpty);
    });

    test('an unknown option is repaired to the first', () {
      final r = CarKit.repair(_car('hotHatch', {'wing': 'biplane'}));
      expect(r.parts['wing'], 'none');
    });

    test('changing the body repairs the aero to what the new one takes', () {
      final d = CarKit.repair(_car('hotHatch', _heaviest));
      for (final e in _heaviest.entries) {
        expect(d.parts[e.key], e.value);
      }
      for (final b in carBodies) {
        final r = CarKit.repair(d.withPart('body', b.id));
        expect(CarKit.validate(r), isEmpty, reason: b.id);
        for (final e in _heaviest.entries) {
          final fits = CarKit.fitProblem(_option(e.key, e.value), b) == null;
          expect(
            r.parts[e.key],
            fits ? e.value : CarKit.slot(e.key)!.start,
            reason: '${b.id} ${e.key}',
          );
        }
      }
    });
  });

  group('shuffle and JSON', () {
    test('shuffling an area changes only its slots, and all fit', () {
      for (final b in carBodies) {
        final d = CarKit.repair(_car(b.id));
        for (final area in ['sides', 'aero', 'roof']) {
          final own = {
            for (final s in CarKit.slots)
              if (s.area == area) s.id,
          };
          final seen = <String>{};
          for (var seed = 0; seed < 24; seed++) {
            final s = CarKit.shuffle(d, area, seed);
            expect(s, CarKit.shuffle(d, area, seed));
            expect(CarKit.validate(s), isEmpty, reason: '${b.id} $area $seed');
            for (final e in s.parts.entries) {
              if (!own.contains(e.key)) {
                expect(e.value, d.parts[e.key], reason: '$area ${e.key}');
              }
            }
            seen.add([for (final id in own) s.parts[id]].join(','));
          }
          expect(seen.length, greaterThan(2), reason: '${b.id} $area');
        }
      }
    });

    test('a whole shuffle reaches every aero option on the Hot Hatch', () {
      final d = CarKit.repair(_car('hotHatch'));
      final seen = <String>{};
      for (var seed = 0; seed < 200; seed++) {
        final s = CarKit.shuffle(d, null, seed);
        expect(CarKit.validate(s), isEmpty);
        for (final id in _slots.keys) {
          seen.add('$id.${s.parts[id]}');
        }
      }
      for (final e in _slots.entries) {
        for (final id in e.value.$2) {
          expect(seen, contains('${e.key}.$id'));
        }
      }
    });

    test('the aero survives JSON', () {
      final d = CarKit.repair(
        _car('hotHatch', {..._heaviest, 'aeroFinish': 'carbon'}),
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      final a = AeroSpec.of(back);
      expect(a.skirts, SideSkirts.rockSliders);
      expect(a.overfenders, Overfenders.riveted);
      expect(a.mirrors, Mirrors.aero);
      expect(a.visors, Visors.smoke);
      expect(a.bonnet, BonnetStyle.twinVents);
      expect(a.wing, Wing.swanNeck);
      expect(a.louvres, Louvres.slats);
      expect(a.roof, RoofRack.podRack);
      expect(a.snorkel, Snorkel.snorkel);
      expect(a.finish, AeroFinish.carbon);
      expect(a.isStock, isFalse);
    });
  });

  group('pieces', () {
    test('the stock Hot Hatch keeps its two door mirrors, nothing more', () {
      final m = _build('hotHatch');
      final n = _names(m);
      expect(n, containsAll(['mirror.right', 'mirror.left']));
      for (final p in m.pieces) {
        for (final start in [
          'skirt',
          'flare',
          'visor',
          'bonnet.',
          'rearWing',
          'louvres',
          'roof.',
          'light.roof',
          'snorkel',
        ]) {
          expect(p.name.startsWith(start), isFalse, reason: p.name);
        }
      }
    });

    test('each option adds its own parts', () {
      final stock = _names(_build('hotHatch'));
      for (final s in CarKit.aeroSlots) {
        if (s.id == 'aeroFinish' || s.id == 'mirrors') continue;
        for (final o in s.options.skip(1)) {
          final m = _build('hotHatch', {s.id: o.id});
          final added = _names(m).difference(stock);
          expect(added, isNotEmpty, reason: '${s.id}.${o.id}');
          for (final p in m.pieces) {
            if (added.contains(p.name)) {
              expect(p.extra, isTrue, reason: p.name);
              expect(p.mesh.triangleCount, greaterThan(0), reason: p.name);
            }
          }
        }
      }
    });

    test('every option of every slot builds on every body it fits', () {
      for (final b in carBodies) {
        final stock = _build(b.id).triangleCount;
        for (final s in CarKit.aeroSlots) {
          for (final o in s.options) {
            if (CarKit.fitProblem(o, b) != null) continue;
            final m = _build(b.id, {s.id: o.id});
            expect(m.triangleCount, greaterThan(0));
            if (o.id != s.start && s.id != 'aeroFinish' && s.id != 'mirrors') {
              expect(
                m.triangleCount,
                greaterThan(stock),
                reason: '${b.id} ${s.id}.${o.id}',
              );
            }
            for (final p in m.pieces) {
              for (final v in _points(p)) {
                expect(
                  v.x.isFinite && v.y.isFinite && v.z.isFinite,
                  isTrue,
                  reason: '${b.id} ${s.id}.${o.id} ${p.name}',
                );
              }
            }
          }
        }
      }
    });

    test('what stands on a panel that opens moves with it', () {
      final m = _build('hotHatch', {
        'bonnet': 'scoop',
        'wing': 'gtHigh',
        'louvres': 'slats',
        'visors': 'smoke',
        'mirrors': 'aero',
        'roofRack': 'rack',
        'snorkel': 'snorkel',
        'skirts': 'aero',
        'overfenders': 'riveted',
      });
      final movers = {for (final v in m.movers) v.id};
      expect(movers, containsAll(['bonnet', 'hatch', 'door.right']));
      String? mover(String start) {
        final found = [
          for (final p in m.pieces)
            if (p.name.startsWith(start)) p.mover,
        ];
        expect(found, isNotEmpty, reason: start);
        expect(found.toSet().length, 1, reason: start);
        return found.first;
      }

      expect(mover('bonnet.addon'), 'bonnet');
      expect(mover('rearWing'), 'hatch');
      expect(mover('louvres'), 'hatch');
      expect(mover('visor.right'), 'door.right');
      expect(mover('visor.left'), 'door.left');
      expect(mover('mirror.right'), 'door.right');
      expect(mover('mirror.left'), 'door.left');
      expect(mover('roof.'), isNull);
      expect(mover('snorkel'), isNull);
      expect(mover('skirt'), isNull);
      expect(mover('flare'), isNull);
      // The pins too; stalk mirrors stand on the wings, which stay.
      final c = _build('hotHatch', {'bonnet': 'pins', 'mirrors': 'fender'});
      expect(_piece(c, 'bonnet.pins').mover, 'bonnet');
      expect(_piece(c, 'mirror.right').mover, isNull);
      expect(_piece(c, 'mirror.left').mover, isNull);
    });

    test(
      'an open hatch lifts its wing and louvres; the bonnet its scoop',
      () async {
        final car = await buildCar(
          CarKit.repair(
            _car('hotHatch', {
              'bonnet': 'scoop',
              'wing': 'gtHigh',
              'louvres': 'slats',
            }),
          ),
        );
        Vector3 middle(String start) {
          final sum = Vector3.zero();
          var count = 0;
          car.root.visit(Matrix4.identity(), (n, world) {
            final mesh = n.mesh;
            if (!n.name.startsWith(start) || mesh == null) return;
            final v = mesh.positions;
            for (var i = 0; i < v.length; i += 3) {
              sum.add(world.transformed3(Vector3(v[i], v[i + 1], v[i + 2])));
              count++;
            }
          });
          expect(count, greaterThan(0), reason: start);
          return sum / count.toDouble();
        }

        car.pose = CarPose.shut;
        final shut = {
          for (final s in ['rearWing', 'louvres', 'bonnet.addon']) s: middle(s),
        };
        car.pose = CarPose.allOpen;
        for (final e in shut.entries) {
          final now = middle(e.key);
          expect(
            (now - e.value).length,
            greaterThan(0.1),
            reason: '${e.key} moves with its panel',
          );
        }
        // The louvres and the scoop rise; the wing, above the hatch's
        // hinge, tips forward over the roof and stays clear of it.
        expect(middle('louvres').y - shut['louvres']!.y, greaterThan(0.1));
        expect(
          middle('bonnet.addon').y - shut['bonnet.addon']!.y,
          greaterThan(0.1),
        );
        expect(middle('rearWing').x, greaterThan(shut['rearWing']!.x));
        expect(middle('rearWing').y, greaterThan(car.model.body.height));
        car.dispose();
      },
    );

    test('mirrors: one each side, about level, on every body', () {
      for (final b in carBodies) {
        for (final o in CarKit.slot('mirrors')!.options) {
          if (CarKit.fitProblem(o, b) != null) continue;
          for (final drive in Drive.values) {
            final m = _build(b.id, {'mirrors': o.id, 'drive': drive.name});
            if (o.id == 'door' && modelledBodies[b.id] == null) {
              // (A grey box shows no stock mirrors.)
              expect(_names(m), isNot(contains('mirror.right')));
              continue;
            }
            final r = _points(_piece(m, 'mirror.right')).toList();
            final l = _points(_piece(m, 'mirror.left')).toList();
            double top(List<Vector3> p) =>
                p.map((v) => v.y).reduce((a, b) => a > b ? a : b);
            expect(r.every((v) => v.z > 0), isTrue, reason: '${b.id} ${o.id}');
            expect(l.every((v) => v.z < 0), isTrue, reason: '${b.id} ${o.id}');
            expect(
              top(r),
              closeTo(top(l), o.id == 'fender' ? 0.07 : 0.02),
              reason: '${b.id} ${o.id}',
            );
          }
        }
      }
    });

    test('mirrors follow the drive side', () {
      // The stalk mirror away from the driver stands further forward;
      // the snorkel climbs the pillar away from the driver.
      double front(CarModel m, String name) =>
          _points(_piece(m, name)).map((v) => v.x).reduce((a, b) => a + b) /
          _points(_piece(m, name)).length;
      for (final drive in Drive.values) {
        final m = _build('hotHatch', {
          'mirrors': 'fender',
          'snorkel': 'snorkel',
          'drive': drive.name,
        });
        final dx = front(m, 'mirror.right') - front(m, 'mirror.left');
        expect(dx.abs(), greaterThan(0.03), reason: drive.name);
        final z = _points(_piece(m, 'snorkel')).first.z;
        final other = _build('hotHatch', {
          'mirrors': 'fender',
          'snorkel': 'snorkel',
          'drive': drive == Drive.rhd ? 'lhd' : 'rhd',
        });
        final dx2 = front(other, 'mirror.right') - front(other, 'mirror.left');
        expect(dx.sign, -dx2.sign);
        expect(z.sign, -_points(_piece(other, 'snorkel')).first.z.sign);
      }
    });

    test('visors are clear smoke; body-colour parts take the paint', () {
      final m = _build('hotHatch', {
        'visors': 'smoke',
        'wing': 'ducktail',
        'skirts': 'plain',
        'overfenders': 'bubble',
      });
      final v = _piece(m, 'visor.right');
      expect(v.glass, isTrue);
      expect(v.tint, smokeVisor);
      for (final start in ['rearWing', 'skirt', 'flare']) {
        final p = m.pieces.firstWhere((p) => p.name.startsWith(start));
        expect(p.paint, isTrue, reason: p.name);
      }
      // Black or carbon: not painted.
      for (final finish in ['black', 'carbon']) {
        final c = _build('hotHatch', {
          'wing': 'ducktail',
          'aeroFinish': finish,
        });
        final p = c.pieces.firstWhere((p) => p.name.startsWith('rearWing'));
        expect(p.paint, isFalse, reason: finish);
      }
    });

    test('the finish paints the aero texture: carbon is the photo tile', () {
      int texel(String finish) {
        final m = _build('hotHatch', {'wing': 'gtLow', 'aeroFinish': finish});
        final t = Atlas.aero;
        return m.page![((t.y + t.h / 2).floor()) * m.pageSize +
            (t.x + t.w / 2).floor()];
      }

      expect({texel('paint'), texel('black'), texel('carbon')}.length, 3);
      // Carbon is a weave: it is not one flat colour.
      final m = _build('hotHatch', {'wing': 'gtLow', 'aeroFinish': 'carbon'});
      final t = Atlas.aero;
      final seen = <int>{};
      for (var y = t.y.round(); y < t.y + t.h; y++) {
        for (var x = t.x.round(); x < t.x + t.w; x++) {
          seen.add(m.page![y * m.pageSize + x]);
        }
      }
      expect(seen.length, greaterThan(2));
    });

    test('the texture page keeps free room', () {
      final area = Atlas.free.fold(0.0, (a, t) => a + t.w * t.h);
      expect(area, greaterThanOrEqualTo(400));
    });
  });

  group('overfenders', () {
    String? kind(Map<String, String> parts) {
      final p = CarKit.wheelFit(_car('hotHatch', parts));
      return p.isEmpty ? null : p.map((x) => x.kind).join(',');
    }

    test('they widen the arches: a wheel that poked now fits', () {
      expect(kind({'offset': 'out35'}), 'poke');
      for (final o in Overfenders.values.skip(1)) {
        // (What is on the rear wheels only widens nothing: the front
        // wheels stay under their own arches.)
        if (o.rearOnly) {
          expect(o.widen, 0);
          expect(kind({'offset': 'out35', 'overfenders': o.name}), 'poke');
          continue;
        }
        expect(o.widen, greaterThan(0.02));
        expect(kind({'offset': 'out35', 'overfenders': o.name}), isNull);
      }
      // Wider tyres too.
      expect(kind({'tyreWidth': '205', 'offset': 'out20'}), 'poke');
      expect(
        kind({'tyreWidth': '205', 'offset': 'out20', 'overfenders': 'riveted'}),
        isNull,
      );
      // They do not make the arch taller, or move its inside.
      expect(kind({'tyre': 'offroad', 'overfenders': 'riveted'}), 'tall');
      expect(kind({'camber': 'extreme', 'overfenders': 'riveted'}), 'inner');
    });

    test('the flag names them as the cure', () {
      String say(Map<String, String> parts) =>
          CarKit.wheelFit(_car('hotHatch', parts)).first.message;
      expect(say({'offset': 'out35'}), contains('needs overfenders'));
      final far = {'offset': 'out35', 'tyreWidth': '205'};
      final bubble = CarKit.wheelFit(
        _car('hotHatch', {...far, 'overfenders': 'bubble'}),
      );
      if (bubble.any((p) => p.kind == 'poke')) {
        expect(
          bubble.firstWhere((p) => p.kind == 'poke').message,
          contains('wider overfenders'),
        );
      }
      // The option the creator would grey says so too.
      final d = CarKit.repair(_car('hotHatch'));
      expect(
        CarKit.wheelProblem(d, 'offset', 'out35'),
        contains('overfenders'),
      );
      expect(
        CarKit.wheelProblem(
          d.withPart('overfenders', 'riveted'),
          'offset',
          'out35',
        ),
        isNull,
      );
    });

    test('repair keeps a wide wheel under flares, narrows it without', () {
      final wide = {'offset': 'out35', 'overfenders': 'riveted'};
      final kept = CarKit.repair(_car('hotHatch', wide));
      expect(kept.parts['offset'], 'out35');
      expect(kept.parts['overfenders'], 'riveted');
      final cut = CarKit.repair(kept.withPart('overfenders', 'none'));
      expect(cut.parts['offset'], isNot('out35'));
      expect(CarKit.wheelFit(cut), isEmpty);
    });

    test('each stands out from the body by about what it widens', () {
      final stock = _build('hotHatch');
      double reach(CarModel m) => m.pieces
          .where(
            (p) => !p.name.startsWith('wheel') && !p.name.startsWith('mirror'),
          )
          .expand(_points)
          .map((v) => v.z.abs())
          .reduce((a, b) => a > b ? a : b);
      final base = reach(stock);
      // (The riveted flares come in three sizes, each standing out its
      // own way.)
      final riveted = [
        for (final o in Overfenders.values)
          if (o.isRiveted) _build('hotHatch', {'overfenders': o.name}),
      ];
      expect(riveted.map(reach).toSet(), hasLength(3));
      for (final o in Overfenders.values.skip(1)) {
        final m = _build('hotHatch', {'overfenders': o.name});
        expect(reach(m) - base, closeTo(o.stands, 0.02), reason: o.name);
        expect(
          m.pieces.where((p) => p.name.startsWith('flare')).length,
          greaterThanOrEqualTo(o.rearOnly ? 2 : 4),
        );
      }
    });
  });

  group('triangles', () {
    test('each option stays in its budget on the Hot Hatch', () {
      final stock = _build('hotHatch').triangleCount;
      final out = StringBuffer('stock $stock\n');
      for (final s in CarKit.aeroSlots) {
        for (final o in s.options) {
          final n = _build('hotHatch', {s.id: o.id}).triangleCount - stock;
          out.writeln('${s.id}.${o.id} ${n >= 0 ? '+' : ''}$n');
          expect(n, lessThan(170), reason: '${s.id}.${o.id}');
          expect(n, greaterThanOrEqualTo(0), reason: '${s.id}.${o.id}');
        }
      }
      // ignore: avoid_print
      print(out);
    });

    test('finished builds stay well under 3500 triangles', () {
      for (final e in _builds.entries) {
        final n = _build('hotHatch', e.value).triangleCount;
        // ignore: avoid_print
        print('${e.key}: $n');
        // (3300 before the underside: +64 on the Hot Hatch.)
        expect(n, lessThan(3400), reason: e.key);
      }
    });

    test('the heaviest kit with the heaviest aero stays near 3850', () {
      final aero = _build('hotHatch', _heaviest).triangleCount;
      final all = _build('hotHatch', {
        ..._heaviestKit,
        ..._heaviest,
      }).triangleCount;
      // ignore: avoid_print
      print('heaviest aero alone: $aero; with the heaviest kit: $all');
      // (3708 before the stock interior was built as parts: +148; the
      // underside under every car: +64 and a twin tip's collector; the
      // lamps cut by what they do, step 9: +22.)
      expect(all, lessThan(4010));
    });
  });
}
