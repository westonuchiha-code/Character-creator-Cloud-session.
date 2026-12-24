// The taxi and patrol parts (parts/service.dart): a taxi's roof sign and
// fare meter, a patrol car's light bar, beacon and push bar, the door
// crests. Each goes on every body; and everything a game switches is in
// the car's .glb (EXPORTS.md, Cars: Taxi and patrol parts): the parts'
// nodes, each lamp's lit look beside it, the game data's `service` (the
// sign's and the meter's lamps, the beacons' by side, the flash patterns)
// and, read back with engine3d's loader and switched with
// CarGlbSwitches, the file draws what the creator draws: off, lit, and
// at every step of every flash pattern.
import 'dart:convert';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/cabin_page.dart' show CabinAtlas;
import 'package:car_kit/src/paint/page.dart' show Atlas;
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The triangles drawn of [n] and what is under it.
int _drawn(Node n) => !n.visible
    ? 0
    : (n.mesh?.triangleCount ?? 0) +
          n.children.fold(0, (s, c) => s + _drawn(c));

CarDesign _car(String body, CarColorway look, [Map<String, String>? parts]) {
  final preset = CarKit.presets.firstWhere((p) => p.body == body);
  final d = look.applyTo(preset);
  return CarKit.repair(d.copyWith(parts: {...d.parts, ...?parts}));
}

const _plain = CarColorway('', {});

/// The service cars each body is checked as: what it is called, its
/// design's look and parts, the lamps it must carry.
final _cases =
    <(String, CarColorway, Map<String, String>, List<String>, List<String>)>[
      (
        'taxi lantern',
        taxiLooks[0],
        {'roofSign': 'taxiLantern', 'fareMeter': 'dash'},
        ['light.sign', 'light.meter'],
        ['roof.sign'],
      ),
      (
        'taxi globe',
        taxiLooks[1],
        {'roofSign': 'taxiGlobe', 'fareMeter': 'dash'},
        ['light.sign', 'light.meter'],
        ['roof.sign'],
      ),
      (
        'patrol bar',
        patrolLooks[0],
        {'roofSign': 'patrolBar', 'bumperF': 'pushBar'},
        ['light.beacon.left', 'light.beacon.right'],
        ['roof.sign', 'pushbar'],
      ),
      (
        'swept bar',
        patrolLooks[1],
        {'roofSign': 'patrolVee', 'bumperF': 'pushBar'},
        ['light.beacon.left', 'light.beacon.right'],
        ['roof.sign', 'pushbar'],
      ),
      (
        'beacon',
        _plain,
        {'roofSign': 'beacon'},
        ['light.beacon'],
        ['roof.sign'],
      ),
      ('meter alone', _plain, {'fareMeter': 'dash'}, ['light.meter'], []),
    ];

double _lum(List<int> px, Tex t, int size) {
  var s = 0.0;
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      final c = px[y * size + x];
      s += (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
    }
  }
  return s / (t.w * t.h * 3);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the registry', () {
    test('the parts are slots of their own area, kept by a shuffle', () {
      final sign = CarKit.slot(RoofSign.slot)!;
      expect(sign.options.map((o) => o.id), [
        'none',
        'taxiLantern',
        'taxiGlobe',
        'patrolBar',
        'patrolVee',
        'beacon',
      ]);
      final meter = CarKit.slot(FareMeter.slot)!;
      expect(meter.options.map((o) => o.id), ['none', 'dash']);
      // The crests are a slot of the same area.
      final crest = CarKit.slot(StickerSlots.crest)!;
      expect(ServiceSpec.crestSlot, StickerSlots.crest);
      expect(crest.options.map((o) => o.id), [
        'none',
        for (final c in serviceCrests) c.id,
      ]);
      for (final s in [sign, meter, crest]) {
        expect(s.area, 'service');
        expect(s.keep, isTrue);
        expect(s.start, 'none');
      }
      // The push bar is a front bumper, before the winch (the car with
      // the most on it keeps its winch).
      final bumpers = CarKit.slot(FrontBumper.slot)!.options.map((o) => o.id);
      expect(bumpers, contains('pushBar'));
      expect(bumpers.last, 'winch');
      for (final id in ['sign', 'signMark', 'beacon', 'beacon2']) {
        expect(CarKit.channel(id)!.area, 'service', reason: id);
      }
    });

    test('a car starts with none of them, and a shuffle adds none', () {
      for (final b in carBodies) {
        final d = CarKit.repair(CarDesign(parts: {'body': b.id}));
        expect(RoofSign.of(d), RoofSign.none);
        expect(FareMeter.of(d), FareMeter.none);
        final m = buildCarModel(d);
        expect(m.gameData.containsKey('service'), isFalse, reason: b.id);
        expect(
          m.pieces.where(
            (p) =>
                p.name == 'roof.sign' ||
                p.name == 'pushbar' ||
                const {
                  LampKind.sign,
                  LampKind.meter,
                  LampKind.beacon,
                }.contains(p.lamp?.kind),
          ),
          isEmpty,
          reason: b.id,
        );
      }
    });

    test('a sign takes the roof rack\'s place, and says so', () {
      final d = CarDesign(
        parts: {'body': 'hotHatch', 'roofRack': 'basket', 'roofSign': 'beacon'},
      );
      expect(CarKit.validate(d).join('\n'), contains('take it off first'));
      expect(RoofSign.of(CarKit.repair(d)), RoofSign.none);
    });

    test('every look is whole on every body', () {
      for (final b in carBodies) {
        for (final look in [...taxiLooks, ...patrolLooks]) {
          final d = _car(b.id, look);
          expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${look.label}');
          for (final e in look.parts.entries) {
            expect(
              d.parts[e.key],
              e.value,
              reason: '${b.id} ${look.label} ${e.key}',
            );
          }
        }
      }
    });
  });

  group('the paint', () {
    test('a lit sign is hot at its middle, its mark dark on it', () {
      for (final look in taxiLooks) {
        final m = buildCarModel(_car('hotHatch', look));
        // (A white lens is no brighter lit, texel for texel: lit, it is
        // drawn at its full brightness whatever the scene's light, hot
        // at its middle, warm at its rim, its mark a dark shape.)
        var changed = 0;
        for (var y = Atlas.sign.y.toInt(); y < Atlas.sign.y + 8; y++) {
          for (var x = Atlas.sign.x.toInt(); x < Atlas.sign.x + 16; x++) {
            final i = y * m.pageSize + x;
            if (m.page![i] != m.litPage![i]) changed++;
          }
        }
        expect(changed, greaterThan(96), reason: look.label);
        // (The mark's texels: the darkest of the lit tile.)
        var darkest = 255.0, brightest = 0.0;
        const t = Atlas.sign;
        for (var y = t.y.toInt(); y < t.y + t.h; y++) {
          for (var x = t.x.toInt(); x < t.x + t.w; x++) {
            final c = m.litPage![y * m.pageSize + x];
            final l = ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 3;
            if (l < darkest) darkest = l;
            if (l > brightest) brightest = l;
          }
        }
        expect(brightest - darkest, greaterThan(120), reason: look.label);
        expect(brightest, greaterThan(225), reason: look.label);
      }
    });

    test('the lit beacons and the lit meter are brighter', () {
      final m = buildCarModel(_car('hotHatch', patrolLooks[2]));
      for (final t in [Atlas.beacon, Atlas.beacon2]) {
        expect(
          _lum(m.litPage!, t, m.pageSize),
          greaterThan(_lum(m.page!, t, m.pageSize) + 20),
        );
      }
      final taxi = buildCarModel(_car('hotHatch', taxiLooks[0]));
      expect(
        _lum(taxi.litCabinPage!, CabinAtlas.meter, taxi.cabinPageSize),
        greaterThan(
          _lum(taxi.cabinPage!, CabinAtlas.meter, taxi.cabinPageSize) + 20,
        ),
      );
    });

    test('a crest is painted on the doors; a race number has its place', () {
      for (final b in carBodies) {
        final bare = buildCarModel(
          _car(b.id, taxiLooks[0], {StickerSlots.crest: 'none'}),
        );
        final pages = <String>{};
        for (final c in serviceCrests) {
          final m = buildCarModel(
            _car(b.id, taxiLooks[0], {StickerSlots.crest: c.id}),
          );
          var changed = 0;
          for (var i = 0; i < m.page!.length; i++) {
            if (m.page![i] != bare.page![i]) changed++;
          }
          // (Both sides; most of its texels.)
          expect(changed, greaterThan(120), reason: '${b.id} ${c.id}');
          expect(changed, lessThan(2 * 15 * 15 + 1), reason: '${b.id} ${c.id}');
          pages.add(m.page!.join(','));
        }
        expect(pages, hasLength(serviceCrests.length), reason: b.id);
        final numbered = {RaceNumber.slot: 'roundel'};
        final a = buildCarModel(
          _car(b.id, taxiLooks[0], {...numbered, StickerSlots.crest: 'none'}),
        );
        final c = buildCarModel(
          _car(b.id, taxiLooks[0], {
            ...numbered,
            StickerSlots.crest: serviceCrests.first.id,
          }),
        );
        expect(RaceNumber.of(c.design), RaceNumber.roundel);
        expect(c.page, a.page, reason: '${b.id}: the number alone');
      }
    });
  });

  group('the export', () {
    for (final b in carBodies) {
      for (final (what, look, parts, lamps, others) in _cases) {
        final why = '${b.id} $what';
        test(why, () async {
          final d = _car(b.id, look, parts);
          expect(CarKit.validate(d), isEmpty, reason: why);
          for (final e in parts.entries) {
            expect(d.parts[e.key], e.value, reason: '$why ${e.key}');
          }
          final m = buildCarModel(d);
          final glb = exportCarGlb(m);
          final json = glbJson(glb)!;
          final nodes = (json['nodes'] as List).cast<Map>();
          Map node(String name) => nodes.firstWhere(
            (n) => n['name'] == name,
            orElse: () => fail('$why: no node $name'),
          );

          // The parts and the lamps: a node each, each lamp's lit look
          // beside it, hidden.
          for (final name in others) {
            expect(node(name)['mesh'], isNotNull, reason: '$why $name');
          }
          final service = [
            for (final p in m.pieces)
              if (const {
                LampKind.sign,
                LampKind.meter,
                LampKind.beacon,
              }.contains(p.lamp?.kind))
                p.name,
          ];
          expect(service.toSet(), lamps.toSet(), reason: why);
          for (final name in lamps) {
            final e = node(name)['extras'] as Map;
            expect(e['lamp'], CarLamp.of(name)!.kind.name, reason: name);
            expect(e['side'], CarLamp.of(name)!.side, reason: name);
            expect(e['litNode'], '$name.lit');
            final lit = node('$name.lit');
            expect(lit['mesh'], isNotNull);
            expect((lit['extras'] as Map)['visible'], false, reason: name);
          }

          // The game data: the model's own, every node it names in the
          // file, the lamps in the lights' list with their colours.
          final g = (json['extras'] as Map)['gameData'] as Map;
          final s = g['service'] as Map;
          expect(s, jsonDecode(jsonEncode(m.gameData['service'])), reason: why);
          expect(s['roof'], d.parts['roofSign']);
          final sign = RoofSign.of(d);
          expect(s['role'], sign.isPatrol ? 'patrol' : 'taxi');
          expect(s['crest'], look.parts[StickerSlots.crest]);
          final named = <String>[
            ...?(s['sign'] as Map?)?['nodes'] as List?,
            ...?(s['meter'] as Map?)?['nodes'] as List?,
            for (final l
                in ((s['beacon'] as Map?)?['nodes'] as Map? ?? {}).values)
              ...l as List,
          ];
          expect(named.toSet(), lamps.toSet(), reason: why);
          final spec = ServiceSpec.of(d);
          if (sign.isTaxi) {
            expect((s['sign'] as Map)['color'], spec.sign);
            expect((s['sign'] as Map)['mark'], spec.signMark);
            expect((s['sign'] as Map)['states'], ['off', 'lit']);
          } else {
            expect(s.containsKey('sign'), isFalse);
          }
          if (parts.containsKey('fareMeter')) {
            expect((s['meter'] as Map)['color'], meterGlow);
            expect((s['meter'] as Map)['states'], ['off', 'lit']);
          }
          if (sign.isPatrol) {
            final beacon = s['beacon'] as Map;
            expect(beacon['modes'], ['off', 'steady', 'flash']);
            final patterns = beacon['patterns'] as Map;
            expect(patterns.keys, BeaconPattern.all.map((p) => p.id));
            expect(patterns.keys, contains(beacon['pattern']));
            for (final p in BeaconPattern.all) {
              final f = patterns[p.id] as Map;
              expect(f['stepMs'], p.stepMs);
              expect(f['steps'], [
                for (final (l, r) in p.steps) [l ? 1 : 0, r ? 1 : 0],
              ]);
            }
            final colors = beacon['colors'] as Map;
            expect(colors['left'], spec.beacon);
            if (sign.isBar) expect(colors['right'], spec.beacon2);
          } else {
            expect(s.containsKey('beacon'), isFalse);
          }
          final lights = (g['lights'] as List).cast<Map>();
          for (final name in lamps) {
            final l = lights.firstWhere((l) => l['node'] == name);
            expect(l['kind'], CarLamp.of(name)!.kind.name);
            expect(l['litNode'], '$name.lit');
          }

          // Read back and switched: the file draws what the creator
          // draws, and shows each lamp's lit look when it is lit.
          final car = await instantiateCar(m);
          final loaded = await loadGltfModel(glb, name: why);
          final sw = CarGlbSwitches(loaded.node, glb);
          final file = loaded.node.byName();
          void same(CarLights l, String when) {
            car.lights = l;
            sw.lights = l;
            expect(
              _drawn(loaded.node),
              _drawn(car.root),
              reason: '$why $when: triangles',
            );
            for (final name in lamps) {
              final on = l.level(CarLamp.of(name)!) != LampLevel.off;
              expect(file[name]!.visible, !on, reason: '$why $when $name');
              expect(
                file['$name.lit']!.visible,
                on,
                reason: '$why $when $name lit',
              );
            }
          }

          same(CarLights.off, 'off');
          same(const CarLights(sign: true), 'sign');
          same(const CarLights(meter: true), 'meter');
          same(const CarLights(beacon: true), 'steady');
          for (final p in BeaconPattern.all) {
            for (var i = 0; i < p.steps.length; i++) {
              same(p.lights(CarLights.night, i * p.stepMs), '${p.id} step $i');
            }
          }
          // A step lights the side it says.
          if (sign.isBar) {
            sw.lights = BeaconPattern.alternate.lights(CarLights.off, 0);
            expect(file['light.beacon.left.lit']!.visible, isTrue);
            expect(file['light.beacon.right.lit']!.visible, isFalse);
            sw.lights = BeaconPattern.alternate.lights(
              CarLights.off,
              BeaconPattern.alternate.stepMs,
            );
            expect(file['light.beacon.left.lit']!.visible, isFalse);
            expect(file['light.beacon.right.lit']!.visible, isTrue);
          }
          car.dispose();
        });
      }
    }
  });

  test('the lights\' switches are kept in a pose\'s JSON', () {
    const l = CarLights(
      sign: true,
      meter: true,
      beacon: true,
      beaconRight: false,
    );
    expect(CarLights.fromJson(l.toJson()), l);
    expect(CarLights.fromJson(CarLights.off.toJson()), CarLights.off);
    final (a, b) = BeaconPattern.doubleFlash.at(0);
    expect((a, b), (true, false));
    expect(BeaconPattern.doubleFlash.roundMs, 560);
  });
}
