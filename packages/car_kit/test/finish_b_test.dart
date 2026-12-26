// The car-mods group B parts on every body, read back from the exported
// .glb: riveted flares in three sizes, smoked covers, square yellow fog
// pods, the bonnet bulge, porthole and teardrop windows, the long tail
// and the doors it keeps shut, red front lamps lit as beacons, the
// centre exhaust cluster, a single takeyari, air horns on the dash, the
// oil cooler pipe and the microcar bumper.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, Map<String, String> more) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Each part: what it sets, the node names it must bring to the file.
  const parts = <(String, Map<String, String>, List<String>)>[
    ('rivetedSlim', {'overfenders': 'rivetedSlim'}, ['flare.']),
    ('rivetedWide', {'overfenders': 'rivetedWide'}, ['flare.']),
    ('smoked', {'lightCovers': 'smoked'}, ['cover.head.']),
    ('squareYellow', {'fogLamps': 'squareYellow'}, ['light.fog.']),
    ('bulge', {'bonnet': 'bulge'}, ['bonnet.addon']),
    ('porthole', {'bubbles': 'porthole'}, ['bubble.panel.']),
    ('teardrop', {'bubbles': 'teardrop'}, ['bubble.panel.']),
    ('longTail', {'bumperR': 'longTail'}, ['bumper.rear.longTail']),
    (
      'redLamps',
      {'noseStrip': 'redLamps'},
      ['light.beacon.right.front', 'light.beacon.left.front'],
    ),
    ('centre', {'exhaust': 'centre'}, ['exhaust']),
    ('takeyariSingle', {'exhaust': 'takeyariSingle'}, ['exhaust']),
    ('airHorns', {'ornament': 'airHorns'}, ['dash.ornament']),
    ('oilPipe', {'oilCooler': 'pipe'}, ['cooler.oil']),
    ('micro', {'bumperF': 'micro'}, ['bumper.front.micro']),
  ];

  test('every part on every body, in the .glb', () {
    for (final b in carBodies) {
      for (final (id, set, names) in parts) {
        final d = _car(b.id, set);
        final why = '${b.id} $id';
        for (final e in set.entries) {
          expect(d.parts[e.key], e.value, reason: why);
        }
        expect(CarKit.validate(d), isEmpty, reason: why);
        final m = buildCarModel(d);
        final json = glbJson(exportCarGlb(m))!;
        final nodes = [
          for (final n in (json['nodes'] as List).cast<Map>())
            n['name'] as String,
        ];
        for (var n in names) {
          // (The Micro Van's sides are panels: its shaped window is the
          // dome on the panel, no panel of its own round it.)
          if (n == 'bubble.panel.' && b.id == 'microVan') n = 'bubble.right';
          expect(nodes.any((x) => x.startsWith(n)), isTrue, reason: '$why $n');
        }
      }
    }
  });

  test('the microcar bumper: a moulding across the nose, one colour', () {
    const red = 0xFFC02020, blue = 0xFF2040C0;
    for (final b in carBodies) {
      final m = buildCarModel(
        CarKit.repair(
          CarDesign(
            parts: {'body': b.id, 'bumperF': 'micro', 'twoTone': 'halves'},
            colors: const {'paint': red, 'paint2': blue},
          ),
        ),
      );
      final bm = m.mounts.find(MountKind.bumperF) as BumperMount;
      final line = bm.sections.last.out, half = bm.sections.last.half;
      final bar = m.pieces.firstWhere((p) => p.name == 'bumper.front.micro');
      final bb = bar.mesh.bounds;
      // It stands out of the nose's line, right across and round the
      // corners to the bumper's ends.
      expect(
        bb[3] + bar.position.x,
        closeTo(line + microProud, 1e-4),
        reason: b.id,
      );
      expect(bb[5] + bar.position.z, greaterThan(half), reason: b.id);
      expect(bb[2] + bar.position.z, lessThan(-half), reason: b.id);
      // The plate stands before it.
      final plate = m.pieces.firstWhere((p) => p.name == 'plate.front');
      expect(
        plate.mesh.bounds[0] + plate.position.x,
        greaterThan(line + microProud),
        reason: b.id,
      );
      // Its paint on the car's page: the first colour, though the lower
      // half is in the second. (Read at its foremost vertices: its belly.)
      final pos = bar.mesh.positions, uv = bar.mesh.uvs;
      final size = m.pageSize, page = m.page!;
      var seen = 0;
      for (var i = 0; i * 3 < pos.length; i++) {
        if (pos[i * 3] < bb[3] - 1e-4) continue;
        final x = (uv[i * 2] * size).floor().clamp(0, size - 1);
        final y = (uv[i * 2 + 1] * size).floor().clamp(0, size - 1);
        final c = page[y * size + x];
        expect((c >> 16) & 255, greaterThan(c & 255), reason: b.id);
        seen++;
      }
      expect(seen, greaterThan(3), reason: b.id);
    }
  });

  test('the three riveted flares stand out three widths', () {
    for (final b in carBodies) {
      double out(String kind) {
        final m = buildCarModel(_car(b.id, {'overfenders': kind}));
        var z = 0.0;
        for (final p in m.pieces) {
          if (!p.name.startsWith('flare.')) continue;
          z = z > p.mesh.bounds[5] + p.position.z
              ? z
              : p.mesh.bounds[5] + p.position.z;
        }
        return z;
      }

      final slim = out('rivetedSlim'), mid = out('riveted');
      final wide = out('rivetedWide');
      expect(mid, greaterThan(slim), reason: b.id);
      expect(wide, greaterThan(mid), reason: b.id);
    }
  });

  test('the long tail in the file: nodes, reach, the doors it keeps shut', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id, {'bumperR': 'longTail'}));
      final json = glbJson(exportCarGlb(m))!;
      final x = json['extras'] as Map;
      final t = (x['tailParts'] as Map)['longTail'] as Map;
      final nodes = {
        for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
      };
      expect(t['nodes'] as List, isNotEmpty, reason: b.id);
      for (final n in t['nodes'] as List) {
        expect(nodes, contains(n), reason: '${b.id} $n');
      }
      expect(t['reach'], longTailReach);
      expect(t['fin'], longTailFin);
      expect(t['damagePart'], 'bumper.rear');
      final shut = (t['keepsShut'] as List).cast<String>();
      final opens = {
        for (final n in (json['nodes'] as List).cast<Map>())
          if ((n['extras'] as Map?)?['opens'] == true) n['name'],
      };
      for (final s in shut) {
        expect(opens, contains(s), reason: '${b.id} keeps $s shut');
      }
      // Doors that swing out sideways or drop down go through it; a
      // lifting hatch or a boot lid opens over it.
      final h = m.mounts.find(MountKind.hatch);
      final swings =
          h is DoorMount &&
          (h.door == DoorKind.barn || h.door == DoorKind.dropSide);
      expect(shut.isNotEmpty, swings, reason: b.id);
    }
  });

  test('red front lamps light and flash as beacons', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id, {'noseStrip': 'redLamps'}));
      final json = glbJson(exportCarGlb(m))!;
      final nodes = (json['nodes'] as List).cast<Map>();
      Map node(String name) => nodes.firstWhere(
        (n) => (n['name'] as String).startsWith(name),
        orElse: () => fail('${b.id}: no node $name'),
      );
      for (final (side, at) in const [('right', 1), ('left', -1)]) {
        final e = node('light.beacon.$side.front')['extras'] as Map;
        expect(e['lamp'], 'beacon', reason: b.id);
        expect(e['side'], at, reason: b.id);
      }
      final x = json['extras'] as Map;
      final strip = (x['lampParts'] as Map)['noseStrip'] as Map;
      expect(strip['id'], 'redLamps');
      expect(strip['lampSwitch'], 'beacon');
      final g = x['gameData'] as Map;
      final beacon = (g['service'] as Map)['beacon'] as Map;
      final lit = beacon['nodes'] as Map;
      expect(
        (lit['right'] as List).any((n) => '$n'.contains('.front')),
        isTrue,
        reason: b.id,
      );
      expect(
        (lit['left'] as List).any((n) => '$n'.contains('.front')),
        isTrue,
        reason: b.id,
      );
    }
  });

  test('porthole and teardrop windows keep their glass listed', () {
    for (final b in carBodies) {
      for (final kind in ['porthole', 'teardrop']) {
        final m = buildCarModel(_car(b.id, {'bubbles': kind}));
        final json = glbJson(exportCarGlb(m))!;
        final shell = (json['extras'] as Map)['shellParts'] as Map;
        final bubbles = shell['bubbles'] as Map;
        expect(bubbles['id'], kind);
        final glass = (bubbles['nodes'] as List).cast<String>();
        final panels = ((bubbles['panels'] ?? const []) as List).cast<String>();
        expect(panels.isNotEmpty, b.id != 'microVan', reason: b.id);
        expect(panels.toSet(), hasLength(panels.length), reason: b.id);
        expect(glass, isNotEmpty, reason: '${b.id} $kind');
        final nodes = {
          for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
        };
        for (final n in [...glass, ...panels]) {
          expect(nodes, contains(n), reason: '${b.id} $kind $n');
        }
        expect(
          m.pieces.any((p) => p.name.startsWith('bubble.panel.') && p.paint),
          b.id != 'microVan',
          reason: '${b.id} $kind panel',
        );
      }
    }
  });

  test('the centre exhaust and the single takeyari are named in the file', () {
    for (final b in carBodies) {
      for (final id in ['centre', 'takeyariSingle']) {
        final m = buildCarModel(_car(b.id, {'exhaust': id}));
        final json = glbJson(exportCarGlb(m))!;
        final x = json['extras'] as Map;
        final parts = (x['design'] as Map)['parts'] as Map;
        expect(parts['exhaust'], id, reason: '${b.id} $id');
        if (id == 'takeyariSingle') {
          expect((x['showExhaust'] as Map)['id'], id, reason: b.id);
        }
      }
    }
  });
}
