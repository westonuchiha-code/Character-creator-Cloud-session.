// The interior: its slots and options, what fits which cabin (and why
// not), the harness that goes with the racing buckets, repair, shuffle,
// JSON, the pieces each option builds, the cabin's own texture page, the
// seat spots in the model and the game data, right- and left-hand drive
// and the triangle budget.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/paint/cabin_page.dart';
import 'package:car_kit/src/paint/page.dart' show Atlas;
import 'package:character_kit/facet.dart' show glbJson;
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

/// What each interior slot offers, in order.
const _slots = <String, List<String>>{
  'seats': ['buckets', 'bench', 'splitBench', 'racing', 'captain'],
  'seatCover': [
    'plain',
    'velour',
    'corduroy',
    'quilted',
    'check',
    'leather',
    'pleated',
    'tufted',
    'suede',
    'boucle',
    'shag',
    'sportCloth',
    'tweed',
    'tartan',
    'zebra',
    'harlequin',
    'stripes',
    'motifs',
  ],
  'seatSides': [
    'match',
    'vinyl',
    'leather',
    'suede',
    'cloth',
    'velour',
    'corduroy',
  ],
  'steering': ['twoSpoke', 'threeSpoke', 'deepDish', 'smallRace', 'thinRetro'],
  'shifter': ['floor', 'column', 'short'],
  'shiftKnob': ['ball', 'tall', 'clear'],
  'dash': ['stock', 'gaugePod', 'screen'],
  'ornament': ['none', 'helmet', 'figure', 'charm', 'airHorns'],
  'curtains': ['none', 'tied', 'drawn'],
  'mats': ['plain', 'chequer'],
  'rollCage': ['none', 'half', 'full'],
  'harness': ['none', 'fourPoint'],
  'rearCabin': ['seat', 'foldFlat', 'cargoFloor'],
  // (How worn it is: test/interior_wear_test.dart.)
  'interiorWear': ['likeNew', 'used', 'worn', 'wrecked'],
};

/// The heaviest interior.
const _heaviest = {
  'seats': 'racing',
  'steering': 'deepDish',
  'shifter': 'short',
  'shiftKnob': 'clear',
  'dash': 'screen',
  'rollCage': 'full',
  'harness': 'fourPoint',
};

/// The heaviest front and rear kit and aero (kit_test.dart,
/// aero_test.dart).
const _heaviestOutside = {
  'bumperF': 'bullBar',
  'grille': 'chromeRetro',
  'towHook': 'steel',
  'headlights': 'roundTwin',
  'lightCovers': 'eyelids',
  'fogLamps': 'rallyPods',
  'taillights': 'round',
  'bumperR': 'towHitch',
  'exhaust': 'twin',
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

/// Finished interiors (the review sheet's).
const _builds = <String, Map<String, String>>{
  'keiStock': {'seats': 'bench', 'seatCover': 'velour', 'shifter': 'column'},
  'race': {
    'seats': 'racing',
    'rollCage': 'full',
    'harness': 'fourPoint',
    'steering': 'deepDish',
    'shifter': 'short',
    'dash': 'gaugePod',
    'mats': 'chequer',
  },
  'retro': {
    'seats': 'splitBench',
    'seatCover': 'corduroy',
    'steering': 'thinRetro',
    'shifter': 'column',
  },
  'vip': {
    'seats': 'captain',
    'seatCover': 'quilted',
    'shiftKnob': 'clear',
    'dash': 'screen',
    'mats': 'chequer',
  },
  'cargo': {'seatCover': 'check', 'rearCabin': 'foldFlat', 'shiftKnob': 'tall'},
};

void main() {
  group('options', () {
    test('fourteen slots in the interior area', () {
      expect([for (final s in CarKit.interiorSlots) s.id], _slots.keys);
      for (final e in _slots.entries) {
        final s = CarKit.slot(e.key)!;
        expect(s.area, 'interior', reason: e.key);
        expect([for (final o in s.options) o.id], e.value, reason: e.key);
        expect(s.start, e.value.first);
        for (final o in s.options) {
          expect(o.label, isNotEmpty);
        }
        expect(CarKit.slots, contains(s));
      }
      expect([for (final a in CarKit.areas) a.id], contains('interior'));
    });

    test('a design with nothing chosen has the stock interior', () {
      final s = InteriorSpec.of(_car('hotHatch'));
      expect(s.seats, Seats.buckets);
      expect(s.cover, SeatCover.plain);
      expect(s.wheel, SteeringWheel.twoSpoke);
      expect(s.shifter, Shifter.floor);
      expect(s.knob, ShiftKnob.ball);
      expect(s.dash, Dash.stock);
      expect(s.mats, Mats.plain);
      expect(s.cage, RollCage.none);
      expect(s.harness, Harness.none);
      expect(s.rear, RearCabin.seat);
    });

    test('the seats have their own three colours', () {
      for (final id in ['seat', 'seat2', 'seat3']) {
        final c = CarKit.channel(id)!;
        expect(c.area, 'interior');
        expect(c.swatches.length, greaterThan(8));
      }
      for (final w in [...CarKit.colorways, ...CarKit.hatchColorways]) {
        expect(
          w.colors.keys,
          containsAll(['seat', 'seat2', 'seat3']),
          reason: w.label,
        );
      }
    });
  });

  group('fit', () {
    test('every option fits the Hot Hatch', () {
      final b = carBody('hotHatch')!;
      for (final s in CarKit.interiorSlots) {
        for (final o in s.options) {
          expect(CarKit.fitProblem(o, b), isNull, reason: '${s.id}.${o.id}');
        }
      }
    });

    test('the first option fits every body', () {
      for (final b in carBodies) {
        for (final s in CarKit.interiorSlots) {
          expect(
            CarKit.fitProblem(s.options.first, b),
            isNull,
            reason: '${b.id} ${s.id}',
          );
        }
      }
    });

    test('what a cabin has no room for says why', () {
      String? why(String body, String slot, String id) =>
          CarKit.fitProblem(_option(slot, id), carBody(body)!);
      // Two front seats in every body, the Micro Van's too: a bench
      // runs across it.
      expect(why('microVan', 'seats', 'bench'), isNull);
      expect(why('microVan', 'seats', 'splitBench'), isNull);
      // Captain chairs are wide. (At full kei size only the Gullwing is
      // too narrow for them.)
      expect(why('gullwingCoupe', 'seats', 'captain'), contains('mm'));
      expect(why('keiVan', 'seats', 'captain'), isNull);
      // A cage's hoop stands behind the front seats.
      expect(why('gullwingCoupe', 'rollCage', 'half'), contains('behind'));
      expect(why('gullwingCoupe', 'rollCage', 'full'), isNotNull);
      expect(why('roadster', 'rollCage', 'half'), isNull);
      // Nothing to fold without a second row.
      expect(why('roadster', 'rearCabin', 'foldFlat'), contains('rear seat'));
      expect(why('keiTruck', 'rearCabin', 'cargoFloor'), isNotNull);
      expect(why('keiVan', 'rearCabin', 'cargoFloor'), isNull);
      // Every reason is a sentence the creator can show.
      for (final b in carBodies) {
        for (final s in CarKit.interiorSlots) {
          for (final o in s.options) {
            final r = CarKit.fitProblem(o, b);
            if (r != null) expect(r.length, greaterThan(12));
          }
        }
      }
    });

    test('a harness goes with the racing buckets only', () {
      final four = _option('harness', 'fourPoint');
      expect(CarKit.comboProblem(_car('hotHatch'), four), contains('racing'));
      expect(
        CarKit.comboProblem(_car('hotHatch', {'seats': 'racing'}), four),
        isNull,
      );
      final d = _car('hotHatch', {'seats': 'bench', 'harness': 'fourPoint'});
      expect(CarKit.validate(d).single, contains('racing'));
      final r = CarKit.repair(d);
      expect(r.parts['harness'], 'none');
      expect(r.parts['seats'], 'bench');
      expect(CarKit.validate(r), isEmpty);
      final kept = CarKit.repair(
        _car('hotHatch', {'seats': 'racing', 'harness': 'fourPoint'}),
      );
      expect(kept.parts['harness'], 'fourPoint');
    });

    test('validate names a part that cannot fit; repair swaps it', () {
      final d = _car('gullwingCoupe', {
        'rollCage': 'full',
        'rearCabin': 'foldFlat',
      });
      final v = CarKit.validate(d);
      expect(v.length, 2);
      expect(v.first, contains('Gullwing Coupe'));
      final r = CarKit.repair(d);
      expect(r.parts['rollCage'], 'none');
      expect(r.parts['rearCabin'], 'seat');
      expect(CarKit.validate(r), isEmpty);
    });

    test('an unknown option is repaired to the first', () {
      final r = CarKit.repair(_car('hotHatch', {'seats': 'hammock'}));
      expect(r.parts['seats'], 'buckets');
    });

    test(
      'changing the body repairs the interior to what the new one takes',
      () {
        final d = CarKit.repair(_car('hotHatch', _heaviest));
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
      },
    );
  });

  group('shuffle and JSON', () {
    test('shuffling the interior changes only its slots, and all fit', () {
      for (final b in carBodies) {
        final d = CarKit.repair(_car(b.id));
        final seen = <String>{};
        for (var seed = 0; seed < 24; seed++) {
          final s = CarKit.shuffle(d, 'interior', seed);
          expect(s, CarKit.shuffle(d, 'interior', seed));
          expect(CarKit.validate(s), isEmpty, reason: '${b.id} $seed');
          for (final e in s.parts.entries) {
            // (The back's fill is the interior's too: back_fit_test.)
            if (!_slots.containsKey(e.key) && e.key != BackFit.slot) {
              expect(e.value, d.parts[e.key], reason: e.key);
            }
          }
          seen.add([for (final id in _slots.keys) s.parts[id]].join(','));
        }
        expect(seen.length, greaterThan(8), reason: b.id);
      }
    });

    test('a whole shuffle reaches every interior option on the Hot Hatch', () {
      final d = CarKit.repair(_car('hotHatch'));
      final seen = <String>{};
      for (var seed = 0; seed < 300; seed++) {
        final s = CarKit.shuffle(d, null, seed);
        expect(CarKit.validate(s), isEmpty);
        for (final id in _slots.keys) {
          seen.add('$id.${s.parts[id]}');
        }
      }
      for (final e in _slots.entries) {
        for (final id in e.value) {
          expect(seen, contains('${e.key}.$id'));
        }
      }
    });

    test('the interior survives JSON', () {
      final d = CarKit.repair(
        _car('hotHatch', {
          ..._heaviest,
          'seatCover': 'quilted',
          'mats': 'chequer',
          'rearCabin': 'cargoFloor',
        }),
      ).copyWith(colors: {'seat': 0xFF224466, 'seat2': 0xFFEEDDAA});
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      final s = InteriorSpec.of(back);
      expect(s.seats, Seats.racing);
      expect(s.cover, SeatCover.quilted);
      expect(s.wheel, SteeringWheel.deepDish);
      expect(s.shifter, Shifter.short);
      expect(s.knob, ShiftKnob.clear);
      expect(s.dash, Dash.screen);
      expect(s.mats, Mats.chequer);
      expect(s.cage, RollCage.full);
      expect(s.harness, Harness.fourPoint);
      expect(s.rear, RearCabin.cargoFloor);
      expect(back.colors['seat'], 0xFF224466);
    });
  });

  group('pieces', () {
    test('the stock Hot Hatch has seats, a wheel, a lever and mats', () {
      final m = _build('hotHatch');
      expect(
        _names(m),
        containsAll([
          'seat.front.right',
          'seatback.front.right',
          'seat.front.left',
          'seatback.front.left',
          'seat.rear',
          'steering',
          'lever',
          'mats',
        ]),
      );
      for (final start in ['cage', 'dash.', 'cargo', 'knob.']) {
        expect(_names(m).any((n) => n.startsWith(start)), isFalse);
      }
    });

    test('each option changes the pieces or the page', () {
      final stock = _build('hotHatch');
      String sig(CarModel m) =>
          '${[for (final p in m.pieces) '${p.name}:${p.mesh.triangleCount}'].join(' ')} '
          '${Object.hashAll(m.cabinPage!)} ${Object.hashAll(m.page!)} '
          '${Object.hashAll(m.wearPage ?? const [])} '
          '${Object.hashAll([for (final p in m.pieces) ...p.mesh.positions])}';
      final seen = {sig(stock)};
      for (final s in CarKit.interiorSlots) {
        for (final o in s.options.skip(1)) {
          // (Plain vinyl's own sides are vinyl: the side materials are
          // tried round a whole-seat tartan.)
          final parts = {
            s.id: o.id,
            if (s.id == 'harness') 'seats': 'racing',
            if (s.id == 'seatSides') 'seatCover': 'tartan',
          };
          final m = _build('hotHatch', parts);
          expect(seen.add(sig(m)), isTrue, reason: '${s.id}.${o.id}');
        }
      }
    });

    test('the parts each option adds', () {
      Set<String> added(Map<String, String> parts) =>
          _names(_build('hotHatch', parts))
              .difference(_names(_build('hotHatch')));
      expect(added({'seats': 'bench'}), {
        'seat.front',
        'seatbase.front',
        'seatback.front',
      });
      // (Their dials are lamps of their own: they light, lights.dart.)
      expect(added({'dash': 'gaugePod'}), {'dash.pod', 'dash.pod.dials'});
      expect(added({'dash': 'screen'}), {'dash.screen', 'dash.screen.dials'});
      expect(added({'shiftKnob': 'clear'}), {'knob.clear'});
      expect(added({'rollCage': 'half'}), containsAll(['cage', 'cage.feet']));
      expect(
        added({'rearCabin': 'cargoFloor'}),
        containsAll(['cargo.floor', 'cargo.runners']),
      );
      final cargo = _names(_build('hotHatch', {'rearCabin': 'cargoFloor'}));
      expect(cargo, isNot(contains('seat.rear')));
      // The clear knob is clear plastic.
      final knob = _piece(
        _build('hotHatch', {'shiftKnob': 'clear'}),
        'knob.clear',
      );
      expect(knob.plastic, isTrue);
      // A column lever leaves the floor free.
      final column = _piece(_build('hotHatch', {'shifter': 'column'}), 'lever');
      final floor = _piece(_build('hotHatch'), 'lever');
      expect(
        _points(column).map((v) => v.y).reduce((a, b) => a < b ? a : b),
        greaterThan(
          _points(floor).map((v) => v.y).reduce((a, b) => a < b ? a : b) + 0.2,
        ),
      );
    });

    test('the interior is on the cabin page, the shell on the body page', () {
      final m = _build('hotHatch', _heaviest);
      expect(m.cabinPageSize, cabinTexels);
      expect(m.cabinPage!.length, cabinTexels * cabinTexels);
      for (final p in m.pieces) {
        final inside = [
          'seat',
          'steering',
          'lever',
          'mats',
          'cage',
          'dash.',
        ].any(p.name.startsWith);
        if (inside) expect(p.cabin, isTrue, reason: p.name);
      }
      expect(_piece(m, 'body').cabin, isFalse);
    });

    test('every option builds on every body it fits', () {
      for (final b in carBodies) {
        for (final s in CarKit.interiorSlots) {
          for (final o in s.options) {
            if (CarKit.fitProblem(o, b) != null) continue;
            final m = _build(b.id, {
              s.id: o.id,
              if (s.id == 'harness') 'seats': 'racing',
            });
            expect(m.design.parts[s.id], o.id, reason: '${b.id} ${s.id}');
            expect(m.triangleCount, greaterThan(0));
            for (final p in m.pieces) {
              for (final v in _points(p)) {
                expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
              }
            }
          }
        }
      }
    });

    test('the parts stay inside the cabin on every body', () {
      for (final b in carBodies) {
        for (final e in _builds.entries) {
          final m = _build(b.id, e.value);
          final c = m.mounts.cabin;
          for (final p in m.pieces.where((p) => p.cabin)) {
            for (final v in _points(p)) {
              expect(
                v.z.abs(),
                lessThan(c.doorHalfWidth + 0.001),
                reason: '${b.id} ${e.key} ${p.name}',
              );
              expect(
                v.y - m.lift,
                lessThan(c.headroomY + 0.001),
                reason: '${b.id} ${e.key} ${p.name}',
              );
              expect(
                v.y - m.lift,
                greaterThan(c.floorY - 0.001),
                reason: '${b.id} ${e.key} ${p.name}',
              );
            }
          }
        }
      }
    });

    test('the cabin goes up and down with the ride height', () {
      final low = _build('hotHatch', {'ride': 'slammed'});
      final high = _build('hotHatch', {'ride': 'lifted'});
      final d = high.lift - low.lift;
      expect(d, greaterThan(0.05));
      for (final name in ['seat.front.right', 'steering', 'mats']) {
        expect(
          _piece(high, name).position.y - _piece(low, name).position.y,
          closeTo(d, 1e-9),
        );
      }
      expect(high.driverSeat.hip.y - low.driverSeat.hip.y, closeTo(d, 1e-9));
    });
  });

  group('the seat cover', () {
    test('each cover paints the seats its own way', () {
      final pages = {
        for (final c in SeatCover.values)
          c: _build('hotHatch', {'seatCover': c.name}).cabinPage!,
      };
      int at(SeatCover c, int x, int y) => pages[c]![y * cabinTexels + x];
      for (final a in SeatCover.values) {
        for (final b in SeatCover.values) {
          if (a.index >= b.index) continue;
          var differ = 0;
          final t = CabinAtlas.insert;
          final x0 = t.x.round(), y0 = t.y.round();
          for (var y = y0; y < y0 + t.h.round(); y++) {
            for (var x = x0; x < x0 + t.w.round(); x++) {
              if (at(a, x, y) != at(b, x, y)) differ++;
            }
          }
          expect(differ, greaterThan(t.w * t.h / 4), reason: '$a $b');
        }
      }
    });

    test('each side material paints the bolsters its own way', () {
      Uint32List page(SeatSides s) =>
          _build('hotHatch', {'seatSides': s.name}).cabinPage!;
      final t = CabinAtlas.seat;
      final pages = {for (final s in SeatSides.values) s: page(s)};
      for (final a in SeatSides.values) {
        for (final b in SeatSides.values) {
          if (a.index >= b.index) continue;
          // (As the cover, plain vinyl's sides are vinyl.)
          if ({a, b}.containsAll({SeatSides.match, SeatSides.vinyl})) continue;
          var differ = 0;
          for (var y = t.y.round(); y < t.y + t.h; y++) {
            for (var x = t.x.round(); x < t.x + t.w; x++) {
              final i = y * cabinTexels + x;
              if (pages[a]![i] != pages[b]![i]) differ++;
            }
          }
          expect(differ, greaterThan(t.w * t.h / 4), reason: '$a $b');
        }
      }
    });

    test('a whole-seat cloth runs its pattern round the sides', () {
      for (final c in SeatCover.values.where((c) => c.whole)) {
        final own = _build('hotHatch', {'seatCover': c.name}).cabinPage!;
        final cloth = _build('hotHatch', {
          'seatCover': c.name,
          'seatSides': 'cloth',
        }).cabinPage!;
        final t = CabinAtlas.seat, i = CabinAtlas.insert;
        var differ = 0, panels = 0;
        for (var y = 0; y < t.h; y++) {
          for (var x = 0; x < t.w; x++) {
            final a = (t.y.round() + y) * cabinTexels + t.x.round() + x;
            final b = (i.y.round() + y) * cabinTexels + i.x.round() + x;
            if (own[a] != cloth[a]) differ++;
            if (own[b] != cloth[b]) panels++;
          }
        }
        expect(differ, greaterThan(t.w * t.h / 4), reason: c.name);
        expect(panels, 0, reason: c.name);
      }
    });

    test('the pattern colour reaches the patterned covers', () {
      for (final c in [
        SeatCover.tartan,
        SeatCover.zebra,
        SeatCover.harlequin,
        SeatCover.stripes,
        SeatCover.motifs,
        SeatCover.tweed,
        SeatCover.sportCloth,
        SeatCover.boucle,
      ]) {
        CarDesign d(int k) =>
            CarKit.repair(_car('hotHatch', {'seatCover': c.name}))
                .copyWith(colors: {'seat3': k});
        expect(
          sharedCarModel(d(0xFF2040C0)).cabinPage,
          isNot(sharedCarModel(d(0xFFC04020)).cabinPage),
          reason: c.name,
        );
      }
    });

    test('the door cards are panelled to match', () {
      final t = Atlas.doorCard;
      final plain = _build('hotHatch').page!;
      final check = _build('hotHatch', {'seatCover': 'check'}).page!;
      var differ = 0, other = 0;
      for (var y = 0; y < 256; y++) {
        for (var x = 0; x < 256; x++) {
          if (plain[y * 256 + x] == check[y * 256 + x]) continue;
          x >= t.x && x < t.x + t.w && y >= t.y && y < t.y + t.h
              ? differ++
              : other++;
        }
      }
      expect(differ, greaterThan(40));
      expect(other, 0);
    });

    test('the seat colours reach the page', () {
      final a = sharedCarModel(
        CarKit.start.copyWith(colors: {'seat': 0xFF2040C0}),
      );
      final b = sharedCarModel(
        CarKit.start.copyWith(colors: {'seat': 0xFFC04020}),
      );
      expect(a.cabinPage, isNot(b.cabinPage));
    });

    test('the cabin page has room left', () {
      // (The engine bay's and the underside's tiles took the lower half:
      // EngineAtlas.)
      final area = CabinAtlas.free.fold(0.0, (a, t) => a + t.w * t.h);
      expect(area, greaterThanOrEqualTo(2304));
    });
  });

  group('seat spots', () {
    test('every body has its seats in the model, the driver first', () {
      for (final b in carBodies) {
        final m = _build(b.id);
        final c = m.mounts.cabin;
        expect(m.seats.length, c.seats.length, reason: b.id);
        expect(m.seats.first.driver, isTrue);
        expect(m.seats.where((s) => s.driver).length, 1);
        expect(m.driverSeat, m.seats.first);
        for (final s in m.seats) {
          // The hips sit a little over the cushion, under the roof.
          expect(s.hip.y, greaterThan(s.cushionY), reason: '${b.id} ${s.id}');
          expect(s.hip.y - s.cushionY, lessThan(0.2));
          expect(s.hip.y - m.lift, lessThan(c.headroomY - 0.4));
          expect(s.tallest, greaterThan(1.5), reason: '${b.id} ${s.id}');
          if (s.driver) {
            expect(s.shortest, greaterThan(0));
            expect(s.shortest, lessThan(s.tallest));
          }
        }
        expect({for (final s in m.seats) s.id}.length, m.seats.length);
      }
    });

    test('the seat spots follow the mounts and the ride height', () {
      final m = _build('hotHatch', {'ride': 'lifted'});
      final spot = m.mounts.cabin.driverSeat;
      expect(m.driverSeat.hip.x, closeTo(spot.hip.x, 1e-9));
      expect(m.driverSeat.hip.z, closeTo(spot.hip.z, 1e-9));
      expect(m.driverSeat.hip.y, closeTo(spot.hip.y + m.lift, 0.08));
    });

    test('a cargo floor takes the rear seats away', () {
      expect(_build('hotHatch').seats.length, 4);
      final m = _build('hotHatch', {'rearCabin': 'cargoFloor'});
      expect(m.seats.length, 2);
      expect(m.seats.every((s) => s.row == 0), isTrue);
      expect(_build('hotHatch', {'rearCabin': 'foldFlat'}).seats.length, 2);
    });

    test('the upholstery is in the .glb on every body, read back', () {
      for (final (i, b) in carBodies.indexed) {
        final cover = SeatCover.values[(i * 5 + 3) % SeatCover.values.length];
        final sides = SeatSides.values[i % SeatSides.values.length];
        final d =
            CarKit.repair(
              _car(b.id, {'seatCover': cover.name, 'seatSides': sides.name}),
            ).copyWith(
              colors: {
                'seat': 0xFF123456,
                'seat2': 0xFF654321,
                'seat3': 0xFFABCDEF,
              },
            );
        final m = sharedCarModel(d);
        final e = glbJson(sharedCarGlbOf(m, damage: false))!['extras'] as Map;
        final u = (e['gameData'] as Map)['upholstery'] as Map;
        final built = SeatSides.resolve(sides, cover);
        expect(u['seats'], Seats.of(d).name, reason: b.id);
        expect(u['cover'], cover.name, reason: b.id);
        expect(u['material'], cover.material, reason: b.id);
        expect(
          u['sides'],
          built == SeatSides.match ? cover.material : built.name,
          reason: b.id,
        );
        expect(u['wholeSeat'], built == SeatSides.match, reason: b.id);
        expect(u['colors'], {
          'sides': 0xFF123456,
          'panels': 0xFF654321,
          'pattern': 0xFFABCDEF,
        });
        // The design too: the car can be rebuilt from the file alone.
        final back = CarDesign.fromJson(
          (e['design'] as Map).cast<String, Object?>(),
        );
        expect(back.parts['seatCover'], cover.name);
        expect(back.parts['seatSides'], sides.name);
        expect(back.colors['seat3'], 0xFFABCDEF);
        expect(InteriorSpec.of(back).sides, sides);
      }
    });

    test('the game data lists them', () {
      final m = _build('hotHatch');
      final data = jsonDecode(jsonEncode(m.gameData)) as Map<String, dynamic>;
      expect(data['drive'], 'rhd');
      final seats = data['seats'] as List;
      expect(seats.length, 4);
      final d = seats.first as Map<String, dynamic>;
      expect(d['driver'], isTrue);
      expect(d['id'], 'front.right');
      expect((d['hip'] as List).length, 3);
      expect(d['hip'][1], closeTo(m.driverSeat.hip.y, 1e-9));
      expect(d['cushionY'], closeTo(m.driverSeat.cushionY, 1e-9));
      expect(d['tallestFits'], m.driverSeat.tallest);
      expect(d['shortestDrives'], m.driverSeat.shortest);
      expect(d['maxDrop'], greaterThan(0));
      expect((seats[1] as Map)['driver'], isFalse);
      expect((seats[1] as Map).containsKey('shortestDrives'), isFalse);
    });
  });

  group('right- and left-hand drive', () {
    test('the cabin mirrors: wheel, lever side, dials, the driver', () {
      for (final parts in [const <String, String>{}, ..._builds.values]) {
        final r = _build('hotHatch', parts);
        final l = _build('hotHatch', {...parts, 'drive': 'lhd'});
        expect(r.triangleCount, l.triangleCount);
        expect(r.driverSeat.hip.z, greaterThan(0.1));
        expect(l.driverSeat.hip.z, closeTo(-r.driverSeat.hip.z, 1e-9));
        expect(l.driverSeat.id, 'front.left');
        expect(l.gameData['drive'], 'lhd');
        for (final p in r.pieces.where((p) => p.cabin)) {
          final q = l.pieces.where((x) => x.name == _other(p.name)).firstOrNull;
          expect(q, isNotNull, reason: p.name);
          double lo(CarPiece c) =>
              _points(c).map((v) => v.z).reduce((a, b) => a < b ? a : b);
          double hi(CarPiece c) =>
              _points(c).map((v) => v.z).reduce((a, b) => a > b ? a : b);
          expect(lo(q!), closeTo(-hi(p), 1e-6), reason: p.name);
          expect(hi(q), closeTo(-lo(p), 1e-6), reason: p.name);
        }
        // The wheel is in front of the driver.
        final (rc, _, _) = steeringRim(r.interior.wheel, r.mounts.cabin);
        final (lc, _, _) = steeringRim(l.interior.wheel, l.mounts.cabin);
        expect(rc.z, closeTo(r.driverSeat.hip.z, 0.03));
        expect(lc.z, closeTo(l.driverSeat.hip.z, 0.03));
      }
    });
  });

  group('triangles', () {
    test('each option stays in its budget on the Hot Hatch', () {
      final stock = _build('hotHatch').triangleCount;
      final out = StringBuffer('stock $stock\n');
      for (final s in CarKit.interiorSlots) {
        for (final o in s.options) {
          final n =
              _build('hotHatch', {
                s.id: o.id,
                if (s.id == 'harness') 'seats': 'racing',
              }).triangleCount -
              stock;
          out.writeln('${s.id}.${o.id} ${n >= 0 ? '+' : ''}$n');
          expect(n, lessThan(170), reason: '${s.id}.${o.id}');
        }
      }
      // ignore: avoid_print
      print(out);
    });

    test('every body stays near 3000 triangles as it starts', () {
      for (final b in carBodies) {
        final n = _build(b.id).triangleCount;
        // ignore: avoid_print
        print('${b.id}: $n');
        // (3300 before a grey box built its stock lamps, which light:
        // +60.)
        expect(n, lessThan(3400), reason: b.id);
      }
      // (2400 before every car had its wipers and washers: +34.)
      expect(_build('hotHatch').triangleCount, lessThan(2440));
    });

    test('finished interiors stay under 2700 triangles', () {
      for (final e in _builds.entries) {
        final n = _build('hotHatch', e.value).triangleCount;
        // ignore: avoid_print
        print('${e.key}: $n');
        expect(n, lessThan(2700), reason: e.key);
      }
    });

    test('the heaviest interior in the heaviest car stays near 4000', () {
      final inside = _build('hotHatch', _heaviest).triangleCount;
      final all = _build('hotHatch', {
        ..._heaviestOutside,
        ..._heaviest,
      }).triangleCount;
      // ignore: avoid_print
      print('heaviest interior $inside, with the heaviest kit and aero $all');
      expect(inside, lessThan(2700));
      // (4150 before the underside; 4200 before the lamps were cut by
      // what they do, step 9: +22. The engine bay is counted apart: it
      // is drawn only while its cover is open.)
      expect(all, lessThan(4250));
    });
  });
}

/// A piece's name on the other side.
String _other(String name) => name.contains('.right')
    ? name.replaceAll('.right', '.left')
    : name.replaceAll('.left', '.right');
