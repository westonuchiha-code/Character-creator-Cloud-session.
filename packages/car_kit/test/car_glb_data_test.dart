// A car's .glb carries what a game needs and what the creator shows now
// and then (EXPORTS.md, Cars: Game data, Switching), on every body as it
// starts and with as much fitted as it takes: the game data in the
// file's axes (seats at their nodes, lamps at their pieces, the engine
// bay's box, the centre of mass), each wheel's radius and drive, and,
// hidden, the engine bay, each lamp's lit look and the underglow's light.
// Read back with engine3d's loader and switched with CarGlbSwitches, the
// file draws what the creator draws: shut, every light on, the bay open.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson, turnNoseXToZ;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// The triangles drawn of [n] and what is under it.
int _drawn(Node n) => !n.visible
    ? 0
    : (n.mesh?.triangleCount ?? 0) +
          n.children.fold(0, (s, c) => s + _drawn(c));

List<double> _l(Object? v) => [for (final x in v! as List) (x as num) * 1.0];

void _near(List<double> a, List<double> b, String why, [double tol = 2e-3]) {
  for (var k = 0; k < 3; k++) {
    expect(a[k], closeTo(b[k], tol), reason: '$why [$k]');
  }
}

/// Everything on: both beams, brakes, reverse, fogs, the roof lamps,
/// both indicators lit, the glow.
const _allOn = CarLights(
  beam: Beam.high,
  brake: true,
  reverse: true,
  indicate: Indicate.hazard,
  blink: true,
  fogs: true,
  roof: true,
  dials: true,
  glow: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rows = <String>[];
  for (final b in carBodies) {
    for (final (kind, d) in [
      ('plain', plainCar(b.id)),
      ('kitted', kittedCar(b.id)),
    ]) {
      final why = '${b.id} $kind';
      test(why, () async {
        final m = buildCarModel(d);
        final glb = exportCarGlb(m);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;
        final nodes = (json['nodes'] as List).cast<Map>();
        Map node(String name) => nodes.firstWhere(
          (n) => n['name'] == name,
          orElse: () => fail('$why: no node $name'),
        );

        // Every node named once (a reader finds them by name), but for a
        // part that opens and its panel under it, which share its id.
        final names = [
          for (final n in nodes)
            if ((n['extras'] as Map?)?['opens'] != true) n['name'],
        ];
        final twice = names
            .where((x) => names.indexOf(x) != names.lastIndexOf(x))
            .toSet();
        expect(twice, isEmpty, reason: '$why: names used twice');

        // The game data, in the file's axes.
        final g = extras['gameData'] as Map;
        expect(g['drive'], m.gameData['drive'], reason: why);
        expect(g['drivetrain'], m.gameData['drivetrain'], reason: why);
        expect(g['livery'], m.gameData['livery'], reason: why);
        expect(g['glow'], m.gameData['glow'], reason: why);
        final seats = (g['seats'] as List).cast<Map>();
        expect(seats, hasLength(m.seats.length), reason: why);
        for (final (i, s) in m.seats.indexed) {
          final hip = turnNoseXToZ(s.hip.x, s.hip.y, s.hip.z);
          _near(_l(seats[i]['hip']), hip, '$why seat ${s.id}');
          final n = node(seats[i]['node'] as String);
          _near(_l(n['translation']), hip, '$why seat node ${s.id}');
          expect(
            (n['extras'] as Map)['cushionY'],
            closeTo(s.cushionY, 1e-3),
            reason: '$why seat ${s.id} cushion',
          );
        }
        final mc = _l((m.gameData['mass'] as Map)['centre']);
        _near(
          _l((g['mass'] as Map)['centre']),
          turnNoseXToZ(mc[0], mc[1], mc[2]),
          '$why mass',
        );
        if ((m.gameData['engine'] as Map)['bay'] case final Map bay) {
          final fb = (g['engine'] as Map)['bay'] as Map;
          final lo = _l(fb['min']), hi = _l(fb['max']);
          final mlo = _l(bay['min']), mhi = _l(bay['max']);
          _near(lo, [-mhi[2], mlo[1], mlo[0]], '$why bay min');
          _near(hi, [-mlo[2], mhi[1], mhi[0]], '$why bay max');
        }
        final lights = (g['lights'] as List).cast<Map>();
        expect(lights, hasLength(m.lightsData.length), reason: why);
        for (final (i, l) in m.lightsData.indexed) {
          final p = _l(l['position']), w = _l(l['direction']);
          _near(_l(lights[i]['position']), turnNoseXToZ(p[0], p[1], p[2]), why);
          _near(
            _l(lights[i]['direction']),
            turnNoseXToZ(w[0], w[1], w[2]),
            why,
          );
          // Its piece and its lit look, in the file.
          final unlit = node(l['node'] as String);
          final lit = node(lights[i]['litNode'] as String);
          expect((unlit['extras'] as Map)['litNode'], lit['name']);
          expect((lit['extras'] as Map)['visible'], false, reason: why);
        }

        // Wheels: their radius and width (the tyre's: measured on the same
        // car's wheels without studs, a hub spike or covers), which are driven.
        final tyres = {
          for (final p in buildCarModel(
            d.copyWith(
              parts: {
                ...d.parts,
                TyreArmour.slot: TyreArmour.none.name,
                WheelArmour.slot: WheelArmour.none.name,
              },
            ),
          ).pieces)
            if (p.wheel) p.name: p.mesh.bounds,
        };
        final driven = (m.gameData['drivetrain'] as Map)['driven'];
        for (final p in m.pieces.where((p) => p.wheel)) {
          final e = node(p.name)['extras'] as Map;
          final bb = tyres[p.name]!;
          expect(e['radius'], closeTo((bb[4] - bb[1]) / 2, 1e-3));
          expect(
            e['width'],
            closeTo(bb[5] - bb[2], 1e-3),
            reason: '$why width',
          );
          expect(e['width'], greaterThan(0));
          expect(e['drive'], isA<bool>());
          expect(
            e['radius'],
            closeTo(p.position.y, 0.02),
            reason: '$why ${p.name}: on the ground',
          );
          expect(
            e['drive'],
            driven == 'all' || p.name.contains('.$driven.'),
            reason: '$why ${p.name}',
          );
        }

        // The look's numbers, for a game to match.
        final render = extras['render'] as Map;
        expect(render['lowResHeight'], greaterThan(0), reason: why);
        expect(render['textureFilter'], extras['textureFilter'], reason: why);
        expect((render['fog'] as Map)['far'], greaterThan(0), reason: why);

        // Hidden parts, counted.
        final bayCount = m.bayTriangleCount;
        final glowCount = m.pieces.fold(
          0,
          (n, p) => n + (p.ground ? p.mesh.triangleCount : 0),
        );
        if (bayCount > 0) {
          expect((extras['bay'] as Map)['triangles'], bayCount);
          expect((extras['bay'] as Map)['shownWhenOpen'], m.bayAccess);
        }
        if (glowCount > 0) {
          expect((extras['underglow'] as Map)['triangles'], glowCount);
        }

        // Read back and switched as the creator switches its car.
        final car = await instantiateCar(m);
        final loaded = await loadGltfModel(glb, name: why);
        final sw = CarGlbSwitches(loaded.node, glb);
        final shut = carExportTriangles(m);
        expect(_drawn(car.root), shut, reason: '$why creator shut');
        expect(_drawn(loaded.node), shut, reason: '$why file shut');
        car.lights = _allOn;
        sw.lights = _allOn;
        final lit = _drawn(car.root);
        expect(_drawn(loaded.node), lit, reason: '$why every light on');
        car.pose = CarPose({m.bayAccess: 1}, _allOn);
        sw.bayShown = true;
        final open = _drawn(car.root);
        // (Chains over the lid are off while it is open.)
        final chained = m.derby.keepsShut.contains(m.bayAccess)
            ? m.pieces
                  .where((p) => p.name.startsWith('derby.chains'))
                  .fold(0, (n, p) => n + p.mesh.triangleCount)
            : 0;
        expect(open, lit + bayCount - chained, reason: '$why creator bay');
        expect(_drawn(loaded.node), open, reason: '$why file bay open');
        // Each lit lamp shows its lit look in the file.
        var lamps = 0;
        void walk(Node n) {
          if (n.name.endsWith('.lit') && n.visible && n.mesh == null) {
            lamps++;
          }
          n.children.forEach(walk);
        }

        walk(loaded.node);
        car.dispose();
        rows.add(
          '$why: ${seats.length} seats, ${lights.length} lights '
          '($lamps lit pieces), bay $bayCount, glow $glowCount triangles',
        );
      });
    }
  }
  tearDownAll(() {
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
