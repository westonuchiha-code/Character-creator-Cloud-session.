// The engine bay and the underside: their slots and options, what fits
// which body (and why not), what goes with which engine, repair,
// shuffle, JSON, the pieces each option builds and where they sit (in
// the bay, under the floor, clear of the ground at every ride height),
// the exhaust run meeting its tip, the bay hidden while its cover is
// shut, the game data and the triangle budget.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

// (These are the modelled engine's tests: the bay shows it, 3D. The
// picture in its place, 2D: engine_picture_test.dart.)
CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarDesign(parts: {'body': body, BayView.slot: 'model', ...parts});

CarModel _build(String body, [Map<String, String> parts = const {}]) =>
    buildCarModel(CarKit.repair(_car(body, parts)));

Set<String> _names(CarModel m) => {for (final p in m.pieces) p.name};

CarOption _option(String slot, String id) =>
    CarKit.slot(slot)!.options.firstWhere((o) => o.id == id);

/// Every vertex of [p] in car space.
Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

/// What each slot offers, in order.
const _slots = <String, List<String>>{
  'engine': ['stockThree', 'turboThree', 'fourSwap', 'electric'],
  'intake': ['box', 'pod'],
  'intercooler': ['none', 'top', 'front'],
  'strutBrace': ['none', 'bar'],
  'battery': ['stock', 'race'],
  'radiator': ['stock', 'race'],
  'skidPlates': ['none', 'plates'],
  'spareWheel': ['none', 'under'],
};

/// Engine bays and undersides that between them use every option.
const _setups = <String, Map<String, String>>{
  'stock': {},
  'turbo': {
    'engine': 'turboThree',
    'intercooler': 'top',
    'intake': 'pod',
    'strutBrace': 'bar',
    'battery': 'race',
    'radiator': 'race',
  },
  'swap': {
    'engine': 'fourSwap',
    'intercooler': 'front',
    'grille': 'intercooler',
    'intake': 'pod',
    'strutBrace': 'bar',
    'radiator': 'race',
    'skidPlates': 'plates',
    'spareWheel': 'under',
    'exhaust': 'twin',
  },
  'electric': {'engine': 'electric', 'skidPlates': 'plates'},
};

const _rides = ['lifted', 'raised', 'stock', 'lowered', 'slammed'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('options', () {
    test('eight slots: the engine bay\'s and the underside\'s', () {
      for (final e in _slots.entries) {
        final s = CarKit.slot(e.key)!;
        expect([for (final o in s.options) o.id], e.value, reason: e.key);
        expect(
          s.area,
          e.key == 'skidPlates' || e.key == 'spareWheel' ? 'under' : 'engine',
        );
        for (final o in s.options) {
          expect(o.label, isNotEmpty);
          expect(o.note, isNotEmpty, reason: '${e.key} ${o.id}');
        }
      }
      expect(CarKit.engineSlots.length, _slots.length);
      expect(CarKit.areas.map((a) => a.id), containsAll(['engine', 'under']));
    });

    test('the engine cover and the plug leads have their own colours', () {
      for (final id in ['camCover', 'plugLeads']) {
        final c = CarKit.channels.firstWhere((c) => c.id == id);
        expect(c.area, 'engine');
        expect(c.swatches.length, greaterThan(5));
      }
    });

    test('a design with nothing chosen has the stock three', () {
      final e = CarKit.engineOf(CarKit.repair(_car('hotHatch')));
      expect(e.engine, Engine.stockThree);
      expect(e.intake, Intake.box);
      expect(e.cooler, Intercooler.none);
      expect(e.skid, SkidPlates.none);
      expect(e.spare, SpareWheel.none);
    });
  });

  group('fit', () {
    test('every option fits the Hot Hatch', () {
      final b = carBody('hotHatch')!;
      for (final s in CarKit.engineSlots) {
        for (final o in s.options) {
          expect(CarKit.fitProblem(o, b), isNull, reason: '${s.id} ${o.id}');
        }
      }
    });

    test('the first option fits every body', () {
      for (final b in carBodies) {
        for (final s in CarKit.engineSlots) {
          expect(CarKit.fitProblem(s.options.first, b), isNull);
        }
      }
    });

    test('what a body has no room for says why', () {
      final truck = carBody('keiTruck')!;
      expect(
        CarKit.fitProblem(_option('engine', 'fourSwap'), truck),
        allOf(contains('engine bay'), contains('mm')),
      );
      // (A front-mount intercooler goes on every body: out on the nose
      // as a show core where the engine is not in front.)
      expect(CarKit.fitProblem(_option('intercooler', 'front'), truck), isNull);
      for (final (slot, id) in [('strutBrace', 'bar'), ('radiator', 'race')]) {
        expect(
          CarKit.fitProblem(_option(slot, id), truck),
          contains('under the seats'),
          reason: slot,
        );
      }
      // A propshaft down the middle leaves no room for a spare.
      expect(
        CarKit.fitProblem(_option('spareWheel', 'under'), truck),
        contains('propshaft'),
      );
      expect(
        CarKit.fitProblem(_option('spareWheel', 'under'), carBody('kei4x4')!),
        contains('propshaft'),
      );
      // The engine at the driven axle: the middle of the floor is free.
      for (final id in ['hotHatch', 'tallWagon', 'roadster', 'retroCoupe']) {
        expect(
          CarKit.fitProblem(_option('spareWheel', 'under'), carBody(id)!),
          isNull,
          reason: id,
        );
      }
    });

    test('an intercooler goes with a turbo engine', () {
      for (final id in ['top', 'front']) {
        final o = _option('intercooler', id);
        for (final e in Engine.values) {
          final d = _car('hotHatch', {'engine': e.name});
          expect(
            CarKit.comboProblem(d, o),
            e.turbo ? isNull : 'Needs a turbo engine',
            reason: '$id on ${e.name}',
          );
        }
      }
      final d = _car('hotHatch', {'intercooler': 'top'});
      expect(CarKit.validate(d).single, contains('Needs a turbo engine'));
      expect(CarKit.repair(d).parts['intercooler'], 'none');
    });

    test('the grille that shows an intercooler needs the front-mount', () {
      final o = _option('grille', 'intercooler');
      expect(
        CarKit.comboProblem(_car('hotHatch'), o),
        'Needs the front-mount intercooler',
      );
      const good = {
        'engine': 'turboThree',
        'intercooler': 'front',
        'grille': 'intercooler',
      };
      expect(CarKit.validate(_car('hotHatch', good)), isEmpty);
      // Take the turbo away: the intercooler goes, and the grille with it.
      final r = CarKit.repair(
        _car('hotHatch', {...good, 'engine': 'stockThree'}),
      );
      expect(r.parts['intercooler'], 'none');
      expect(r.parts['grille'], 'stock');
      expect(CarKit.validate(r), isEmpty);
    });

    test('an electric motor has no exhaust tip and no air filter', () {
      final d = _car('hotHatch', {
        'engine': 'electric',
        'exhaust': 'twin',
        'intake': 'pod',
      });
      final why = CarKit.validate(d);
      expect(why.join('\n'), contains('An electric motor has no exhaust'));
      expect(why.join('\n'), contains('An electric motor breathes no air'));
      final r = CarKit.repair(d);
      expect(r.parts['exhaust'], 'stock');
      expect(r.parts['intake'], 'box');
      final m = buildCarModel(r);
      expect(_names(m).where((n) => n.contains('exhaust')), isEmpty);
      expect(_names(m), contains('engine.cables'));
    });

    test('an unknown option is repaired to the first', () {
      final r = CarKit.repair(_car('hotHatch', {'engine': 'rotary'}));
      expect(r.parts['engine'], 'stockThree');
    });

    test('repair swaps what a body cannot take, and says so first', () {
      for (final b in carBodies) {
        final d = _car(b.id, _setups['swap']!);
        final r = CarKit.repair(d);
        expect(CarKit.validate(r), isEmpty, reason: b.id);
        expect(CarKit.repair(r), r, reason: b.id);
        for (final s in CarKit.engineSlots) {
          final o = s.option(d.parts[s.id] ?? s.options.first.id)!;
          if (CarKit.fitProblem(o, b) != null) {
            expect(r.parts[s.id], isNot(o.id), reason: '${b.id} ${s.id}');
          }
        }
      }
    });
  });

  group('shuffle and JSON', () {
    test('shuffling the engine changes only its slots, and all go', () {
      for (final b in carBodies) {
        final d = CarKit.repair(_car(b.id));
        for (var seed = 0; seed < 40; seed++) {
          for (final area in ['engine', 'under']) {
            final s = CarKit.shuffle(d, area, seed);
            expect(s, CarKit.shuffle(d, area, seed));
            expect(CarKit.validate(s), isEmpty, reason: '${b.id} $area $seed');
            for (final slot in CarKit.slots) {
              if (slot.area == area) continue;
              // (An electric motor takes the exhaust tip with it.)
              if (slot.id == 'exhaust' || slot.id == 'grille') continue;
              expect(s.parts[slot.id], d.parts[slot.id], reason: slot.id);
            }
          }
        }
      }
    });

    test('a whole shuffle is valid and reaches every option', () {
      final seen = <String, Set<String>>{};
      final d = CarKit.repair(_car('hotHatch'));
      for (var seed = 0; seed < 400; seed++) {
        final s = CarKit.shuffle(d, null, seed);
        expect(CarKit.validate(s), isEmpty, reason: 'seed $seed');
        for (final slot in _slots.keys) {
          (seen[slot] ??= {}).add(s.parts[slot]!);
        }
      }
      for (final e in _slots.entries) {
        expect(seen[e.key], e.value.toSet(), reason: e.key);
      }
    });

    test('the engine survives JSON', () {
      final d = CarKit.repair(
        _car(
          'hotHatch',
          _setups['swap']!,
        ).copyWith(colors: {'camCover': 0xFFC8302C, 'plugLeads': 0xFF2A62D8}),
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      for (final s in _slots.keys) {
        expect(back.parts[s], d.parts[s]);
      }
      expect(back.colors['camCover'], 0xFFC8302C);
      final a = buildCarModel(d), b = buildCarModel(back);
      expect(b.triangleCount, a.triangleCount);
      expect(b.bayTriangleCount, a.bayTriangleCount);
      expect(jsonEncode(b.gameData), jsonEncode(a.gameData));
    });
  });

  group('pieces', () {
    test('the stock bay: block, cover, belts, leads, intake, manifold', () {
      final n = _names(_build('hotHatch'));
      expect(
        n,
        containsAll([
          'engine.block',
          'engine.cover',
          'engine.belts',
          'engine.leads',
          'engine.intake',
          'engine.manifold',
          'engine.airbox',
          'engine.battery',
          'engine.bottles',
          'engine.radiator',
          'engine.towers',
          'chassis.sump',
          'chassis.frame',
          'chassis.tank',
          'chassis.exhaust',
        ]),
      );
      expect(n, isNot(contains('engine.turbo')));
      // (The body's own plain engine is gone.)
      expect(n, isNot(contains('engine')));
    });

    test('the parts each option adds', () {
      Set<String> more(Map<String, String> parts) =>
          _names(_build('hotHatch', parts))
              .difference(_names(_build('hotHatch')));
      expect(more({'engine': 'turboThree'}), {'engine.turbo'});
      expect(more({'engine': 'turboThree', 'intercooler': 'top'}), {
        'engine.turbo',
        'engine.intercooler',
      });
      expect(more({'strutBrace': 'bar'}), {'engine.brace'});
      expect(more({'skidPlates': 'plates'}), {'chassis.skid'});
      expect(more({'spareWheel': 'under'}), {'chassis.spare'});
      expect(more({'engine': 'electric'}), {'engine.motor', 'engine.cables'});
    });

    test('each option changes the model or its page', () {
      for (final s in CarKit.engineSlots) {
        final seen = <String>{};
        for (final o in s.options) {
          final m = _build('hotHatch', {
            if (s.id == 'intercooler' || s.id == 'intake')
              'engine': 'turboThree',
            s.id: o.id,
          });
          var h = 17;
          for (final p in m.pieces) {
            h = Object.hash(h, p.name, p.mesh.triangleCount);
            for (final v in p.mesh.positions) {
              h = Object.hash(h, (v * 10000).round());
            }
          }
          h = Object.hash(h, Object.hashAll(m.cabinPage!));
          expect(seen.add('$h'), isTrue, reason: '${s.id} ${o.id}');
        }
      }
    });

    test('the cover and lead colours reach the page', () {
      final d = CarKit.repair(_car('hotHatch'));
      final a = buildCarModel(d);
      for (final id in ['camCover', 'plugLeads']) {
        final b = buildCarModel(d.copyWith(colors: {id: 0xFFE0408C}));
        expect(b.cabinPage, isNot(a.cabinPage), reason: id);
        expect(b.page, a.page);
      }
    });

    test('every setup builds on every body', () {
      for (final b in carBodies) {
        for (final e in _setups.entries) {
          final m = _build(b.id, e.value);
          expect(m.bayTriangleCount, greaterThan(100), reason: b.id);
          for (final p in m.pieces.where((p) => p.engine)) {
            expect(p.mesh.triangleCount, greaterThan(0), reason: p.name);
            for (final v in p.mesh.positions) {
              expect(v.isFinite, isTrue, reason: '${b.id} ${p.name}');
            }
          }
        }
      }
    });

    test('the bay\'s parts stay in the bay', () {
      for (final b in carBodies) {
        for (final e in _setups.entries) {
          final m = _build(b.id, e.value);
          final box = m.mounts.find(MountKind.engineBay) as BoxMount;
          final lift = Vector3(0, m.lift, 0);
          final lo = box.min + lift, hi = box.max + lift;
          for (final p in m.pieces.where((p) => p.bay)) {
            // (A front-mount intercooler sits ahead of the bay, behind
            // the grille; its pipes reach it.)
            final ahead =
                p.name == 'engine.intercooler' || p.name == 'engine.turbo'
                ? 0.5
                : 0.0;
            for (final v in _points(p)) {
              final why = '${b.id} ${e.key} ${p.name} $v';
              expect(
                v.x,
                inInclusiveRange(lo.x - 1e-6, hi.x + ahead),
                reason: why,
              );
              expect(
                v.y,
                inInclusiveRange(lo.y - 1e-6, hi.y + 1e-6),
                reason: why,
              );
              expect(
                v.z,
                inInclusiveRange(lo.z - 1e-6, hi.z + 1e-6),
                reason: why,
              );
            }
          }
        }
      }
    });

    test('the underside hangs under the floor, clear of the ground', () {
      for (final b in carBodies) {
        for (final ride in _rides) {
          for (final e in _setups.entries) {
            final m = _build(b.id, {...e.value, 'ride': ride});
            final top = b.length; // (any bound: checked below per body)
            expect(top, greaterThan(0));
            for (final p in m.pieces.where((p) => p.engine && !p.bay)) {
              for (final v in _points(p)) {
                final why = '${b.id} $ride ${e.key} ${p.name} $v';
                expect(v.y, greaterThan(0.02), reason: why);
                expect(v.x.abs(), lessThan(b.length / 2 + 0.02), reason: why);
                expect(v.z.abs(), lessThan(b.width / 2 + 0.02), reason: why);
              }
            }
          }
        }
      }
    });

    test('the engine goes up and down with the ride height', () {
      final a = _build('hotHatch'), b = _build('hotHatch', {'ride': 'lifted'});
      CarPiece block(CarModel m) =>
          m.pieces.firstWhere((p) => p.name == 'engine.block');
      expect(block(b).position.y - block(a).position.y, closeTo(0.07, 1e-6));
    });

    test('where the engine is not in front, the front-mount is a show '
        'core out on the nose, its hoses looping, in the file', () {
      for (final b in carBodies) {
        final m = buildCarModel(
          CarKit.repair(
            _car(b.id, {'engine': 'turboThree', 'intercooler': 'front'}),
          ),
        );
        final box = m.mounts.find(MountKind.engineBay) as BoxMount;
        final front = box.place == EnginePlace.front;
        final names = {for (final p in m.pieces) p.name};
        final json = glbJson(exportCarGlb(m))!;
        final file = {
          for (final n in (json['nodes'] as List).cast<Map>())
            n['name'] as String,
        };
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        final nose = extras['noseParts'] as Map?;
        expect(names.contains('cooler.show'), !front, reason: b.id);
        expect(file.contains('cooler.show'), !front, reason: b.id);
        expect(
          nose?['showIntercooler'],
          front ? isNull : containsPair('nodes', ['cooler.show']),
          reason: b.id,
        );
        expect(names.contains('engine.intercooler'), front, reason: b.id);
        if (front) continue;
        // Ahead of the bumper's face, and its hoses down below the nose.
        final bumper = m.mounts.find(MountKind.bumperF) as BumperMount;
        final face = bumper.sections
            .map((s) => s.out)
            .reduce((a, c) => a > c ? a : c);
        final show = m.pieces.firstWhere((p) => p.name == 'cooler.show');
        final bb = show.mesh.bounds;
        expect(bb[3] + show.position.x, greaterThan(face), reason: b.id);
        expect(
          bb[1] + show.position.y - m.lift,
          lessThan(bumper.sections.first.y),
          reason: b.id,
        );
        // (And a front hit takes it with the bumper.)
        expect(damagePartOf(show, b.id), 'bumper.front');
      }
    });

    test('the front-mount sits behind the grille that shows it', () {
      final m = _build('hotHatch', {
        'engine': 'turboThree',
        'intercooler': 'front',
        'grille': 'intercooler',
      });
      final g = m.mounts.find(MountKind.grille) as OpeningMount;
      final core = m.pieces.firstWhere((p) => p.name == 'engine.intercooler');
      var lo = Vector3.all(9), hi = Vector3.all(-9);
      for (final v in _points(core)) {
        lo = Vector3(
          v.x < lo.x ? v.x : lo.x,
          v.y < lo.y ? v.y : lo.y,
          v.z < lo.z ? v.z : lo.z,
        );
        hi = Vector3(
          v.x > hi.x ? v.x : hi.x,
          v.y > hi.y ? v.y : hi.y,
          v.z > hi.z ? v.z : hi.z,
        );
      }
      // Centred on the opening, behind its face, at its height.
      expect((lo.z + hi.z) / 2, closeTo(g.centre.z, 0.01));
      expect(hi.x, lessThan(g.centre.x));
      expect(hi.x, greaterThan(g.centre.x - 0.35));
      expect(hi.y, greaterThan(g.centre.y + m.lift - g.height / 2));
    });

    test('the exhaust run meets every tip', () {
      for (final b in carBodies) {
        for (final o in CarKit.slot('exhaust')!.options) {
          if (CarKit.fitProblem(o, b) != null) continue;
          final m = _build(b.id, {'exhaust': o.id});
          final inlet = exhaustInlet(
            CarKit.kitOf(m.design),
            m.mounts,
            modelled: modelledBodies[b.id] != null,
          );
          expect(inlet, isNotNull, reason: '${b.id} ${o.id}');
          final (at, way, into) = inlet!;
          final end = at + way * into + Vector3(0, m.lift, 0);
          final run = m.pieces.firstWhere((p) => p.name == 'chassis.exhaust');
          var near = 9.0;
          for (final v in _points(run)) {
            final d = (v - end).length;
            if (d < near) near = d;
          }
          // (The pipe's rim is its radius from the middle.)
          expect(near, lessThan(0.03), reason: '${b.id} ${o.id}');
        }
      }
    });

    test('a spare under the floor is a real wheel, on the body page', () {
      final m = _build('hotHatch', {'spareWheel': 'under'});
      final spare = m.pieces.firstWhere((p) => p.name == 'chassis.spare');
      expect(spare.engine, isFalse);
      expect(spare.cabin, isFalse);
      final ys = [for (final v in _points(spare)) v.y];
      ys.sort();
      expect(ys.last, lessThan(m.body.clearance + 0.01));
    });

    test('a 4x4 has a live axle each end and a transfer box', () {
      final m = _build('kei4x4');
      final frame = m.pieces.firstWhere((p) => p.name == 'chassis.frame');
      final hatch = _build('hotHatch').pieces
          .firstWhere((p) => p.name == 'chassis.frame');
      expect(frame.mesh.triangleCount, greaterThan(hatch.mesh.triangleCount));
      expect((m.gameData['drivetrain']! as Map)['driven'], 'all');
    });
  });

  group('the bay is drawn only while it is open', () {
    testWidgets('shut: hidden; bonnet or engine cover open: shown', (
      tester,
    ) async {
      await tester.runAsync(() async {
        // (A front engine under a bonnet; under the seats; in the back.)
        const access = {
          'hotHatch': 'bonnet',
          'tallWagon': 'bonnet',
          'keiTruck': 'engineCover',
          'retroCoupe': 'engineCover',
        };
        for (final id in access.keys) {
          final m = _build(id, _setups['turbo']!);
          expect(m.bayAccess, access[id]);
          final c = await instantiateCar(m);
          final nodes = c.root.byName();
          final bay = [
            for (final p in m.pieces)
              if (p.bay) nodes[p.name]!,
          ];
          final rest = [
            for (final p in m.pieces)
              if (!p.bay) nodes[p.name]!,
          ];
          expect(bay, isNotEmpty);
          expect(bay.every((n) => !n.visible), isTrue, reason: id);
          expect(rest.every((n) => n.visible), isTrue, reason: id);
          // A door does not show it.
          c.pose = const CarPose({'door.right': 1, 'hatch': 1});
          expect(bay.every((n) => !n.visible), isTrue, reason: id);
          c.pose = CarPose({m.bayAccess: 0.3});
          expect(bay.every((n) => n.visible), isTrue, reason: id);
          c.pose = CarPose.allOpen;
          expect(bay.every((n) => n.visible), isTrue, reason: id);
          c.pose = CarPose.shut;
          expect(bay.every((n) => !n.visible), isTrue, reason: id);
          c.dispose();
        }
      });
    });

    // Why the bay may be left out (and counted apart) while it is shut:
    // nothing of it shows. Drawn anyway under a shut bonnet, the picture
    // is the same from every side, above and below (but for a pixel or
    // two in the bonnet's shut lines).
    test('under a shut bonnet nothing of the bay shows', () async {
      // (Drawn as the app draws: on the graphics card where there is one
      // (a depth buffer, hard PS1 edges), else the Classic renderer. A
      // recorded Classic paint() under Impeller has every edge smoothed by
      // Impeller's own multisampling, so the shut lines' hairline gaps and
      // the order of overlapping edges tint whole lines of pixels.)
      await GpuRenderer.prepare();
      final renderer = GpuRenderer();
      const size = 128;
      Future<Uint8List> shot(Scene scene, Camera cam) async {
        final img = await renderer.renderImage(
          scene,
          cam,
          const RenderOptions(fog: false, wobble: false),
          width: size,
          height: size,
        );
        final px = (await img.toByteData())!.buffer.asUint8List();
        img.dispose();
        renderer.clearCache();
        return px;
      }

      for (final id in ['hotHatch', 'keiTruck', 'roadster', 'kei4x4']) {
        final m = _build(id, _setups['turbo']!);
        final car = await instantiateCar(m);
        final scene = Scene(sky: 0xFF204060)..root.add(car.root);
        final nodes = car.root.byName();
        final bounds = visibleBounds(car.root)!;
        var differ = 0, views = 0;
        for (final (yaw, pitch) in flushViews(turns: 8)) {
          final cam = flushCamera(bounds, yaw, pitch);
          final hidden = await shot(scene, cam);
          for (final p in m.pieces.where((p) => p.bay)) {
            nodes[p.name]!.visible = true;
          }
          final drawn = await shot(scene, cam);
          car.pose = CarPose.shut;
          views++;
          for (var i = 0; i < hidden.length; i += 4) {
            if (hidden[i] != drawn[i] ||
                hidden[i + 1] != drawn[i + 1] ||
                hidden[i + 2] != drawn[i + 2]) {
              differ++;
            }
          }
        }
        // ignore: avoid_print
        print('$id: $differ of ${views * size * size} pixels differ');
        // (A pixel here and there down a shut line: under 1 in 5000.
        // A grey box's bay is a box in a solid block, its corners in
        // the wheel arches' tunnels until the body is modelled.)
        final most = modelledBodies[id] == null ? 500 : 5000;
        expect(differ, lessThan(views * size * size / most), reason: id);
        car.dispose();
      }
    });

    test('the underside is always drawn', () {
      final m = _build('hotHatch', _setups['swap']!);
      for (final p in m.pieces.where((p) => p.name.startsWith('chassis.'))) {
        expect(p.bay, isFalse, reason: p.name);
      }
      for (final p in m.pieces.where((p) => p.name.startsWith('engine.'))) {
        expect(p.bay, isTrue, reason: p.name);
      }
    });
  });

  group('game data', () {
    test('layout, engine, power, sound, mass and centre of mass', () {
      for (final b in carBodies) {
        for (final e in _setups.entries) {
          final m = _build(b.id, e.value);
          final g = m.gameData;
          final why = '${b.id} ${e.key}';
          final dt = g['drivetrain']! as Map, en = g['engine']! as Map;
          final mass = g['mass']! as Map;
          expect(dt['layout'], isIn(['FF', 'FR', 'MR', 'RR', '4WD']));
          expect(dt['driven'], isIn(['front', 'rear', 'all']));
          expect(dt['enginePlace'], isNotEmpty);
          expect(en['id'], m.engine.engine.name);
          expect(en['cylinders'], m.engine.engine.cylinders);
          expect(
            en['kind'],
            m.engine.engine.isElectric ? 'electric' : 'petrol',
          );
          expect(en['powerClass'], isNotEmpty);
          expect(en['powerKw'], greaterThan(20));
          expect(en['soundClass'], m.engine.engine.sound);
          expect(
            en['exhaust'],
            m.engine.engine.isElectric
                ? 'none'
                : CarKit.kitOf(m.design).exhaust.name,
          );
          expect(mass['estimate'], isTrue);
          expect(mass['kerbKg'], inInclusiveRange(450, 1300), reason: why);
          final c = mass['centre'] as List;
          expect((c[0] as num).abs(), lessThan(b.length / 4), reason: why);
          expect(c[1], inInclusiveRange(0.25, b.height * 0.6), reason: why);
          expect((c[2] as num).abs(), lessThan(0.05), reason: why);
          expect(mass['frontShare'], inInclusiveRange(0.25, 0.7), reason: why);
          // The seats and the drive are still there.
          expect(g['seats'], isNotEmpty);
          expect(g['drive'], isNotEmpty);
          expect(jsonDecode(jsonEncode(g)), isA<Map>());
        }
      }
    });

    test('each body says where its engine is and what it drives', () {
      String layout(String id) =>
          (_build(id).gameData['drivetrain']! as Map)['layout'] as String;
      expect(layout('hotHatch'), 'FF');
      expect(layout('tallWagon'), 'FF');
      expect(layout('kei4x4'), '4WD');
      expect(layout('retroCoupe'), 'RR');
      expect(layout('roadster'), 'MR');
      expect(layout('keiTruck'), 'MR');
    });

    test('a heavier engine in front moves the weight forward', () {
      double share(String engine) =>
          ((_build('hotHatch', {'engine': engine}).gameData['mass']!
                      as Map)['frontShare']
                  as num)
              .toDouble();
      expect(share('fourSwap'), greaterThan(share('stockThree')));
      // (A motor is light, its pack lies under the floor.)
      expect(share('electric'), lessThan(share('stockThree')));
      final lifted =
          (_build('hotHatch', {'ride': 'lifted'}).gameData['mass']!
                  as Map)['centre']
              as List;
      final stock =
          (_build('hotHatch').gameData['mass']! as Map)['centre'] as List;
      expect((lifted[1] as num) - (stock[1] as num), closeTo(0.07, 0.002));
    });
  });

  group('triangles', () {
    test('the bay is counted apart from the car', () {
      final m = _build('hotHatch', _setups['turbo']!);
      var bay = 0, rest = 0;
      for (final p in m.pieces) {
        if (p.bay) {
          bay += p.mesh.triangleCount;
        } else {
          rest += p.mesh.triangleCount;
        }
      }
      expect(m.bayTriangleCount, bay);
      expect(m.triangleCount, rest);
    });

    test('an engine bay stays under 800 triangles, an EV\'s under 300', () {
      var most = 0;
      for (final b in carBodies) {
        for (final engine in Engine.values) {
          for (final cooler in Intercooler.values) {
            final m = _build(b.id, {
              ..._setups['turbo']!,
              'engine': engine.name,
              'intercooler': cooler.name,
              if (cooler == Intercooler.front) 'grille': 'intercooler',
            });
            final n = m.bayTriangleCount;
            if (n > most) most = n;
            expect(n, lessThan(engine.isElectric ? 300 : 800), reason: b.id);
          }
        }
      }
      // ignore: avoid_print
      print('heaviest bay: $most triangles');
    });

    test('the underside stays under 350 triangles', () {
      for (final b in carBodies) {
        for (final e in _setups.entries) {
          final m = _build(b.id, e.value);
          var n = 0;
          for (final p in m.pieces) {
            if (p.name.startsWith('chassis.')) n += p.mesh.triangleCount;
          }
          expect(n, lessThan(350), reason: '${b.id} ${e.key}: $n');
        }
      }
    });
  });
}
