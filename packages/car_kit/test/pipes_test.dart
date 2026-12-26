// The show exhausts (four tips, pipes along the sills, and the tall
// takeyari pipes in their forms): each on every one of the nine bodies,
// laid round what is fitted, and read back from the exported .glb.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

double _ext(CarPiece p, int i) => p.mesh.bounds[i] + p.position[i % 3];

CarPiece _pipes(CarModel m) => m.pieces.firstWhere(
  (p) => p.name == 'exhaust',
  orElse: () {
    fail('${m.design.body} ${m.design.parts['exhaust']} has no exhaust');
  },
);

Map _extras(CarModel m) {
  final json = glbJson(exportCarGlb(m))!;
  return (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
      as Map;
}

final _show = [
  for (final e in Exhaust.values)
    if (e.custom) e,
];

double _roofTop(CarModel m) =>
    (m.mounts.find(MountKind.roof) as PanelMount).outline
        .map((p) => p.y)
        .reduce((a, b) => a > b ? a : b) +
    m.lift;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nine show exhausts, and every one fits every body', () {
    expect(_show.map((e) => e.name), [
      'quad',
      'sidePipes',
      'takeyari',
      'takeyariTall',
      'takeyariCross',
      'takeyariRoof',
      'takeyariZigzag',
      'takeyariOrgan',
      'takeyariSingle',
    ]);
    for (final e in _show) {
      final o = CarKit.slot('exhaust')!.option(e.name)!;
      for (final b in carBodies) {
        expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} ${e.name}');
        final d = _car(b.id, {'exhaust': e.name});
        expect(d.parts['exhaust'], e.name, reason: b.id);
        expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${e.name}');
      }
    }
  });

  test('each builds its pipes on every body, in the .glb', () {
    for (final b in carBodies) {
      for (final e in _show) {
        final m = buildCarModel(_car(b.id, {'exhaust': e.name}));
        final why = '${b.id} ${e.name}';
        final p = _pipes(m);
        expect(p.extra, isTrue, reason: why);
        expect(p.mesh.indices.length, greaterThan(100), reason: why);
        final json = glbJson(exportCarGlb(m))!;
        final node = (json['nodes'] as List).cast<Map>().firstWhere(
          (n) => n['name'] == 'exhaust',
        );
        // (The file's node carries the same pipes.)
        final mesh = (json['meshes'] as List)[node['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final count =
            ((json['accessors'] as List)[prim['indices'] as int]
                    as Map)['count']
                as int;
        expect(count, p.mesh.indices.length, reason: why);
        final x = _extras(m);
        expect((x['design'] as Map)['parts']['exhaust'], e.name, reason: why);
        final show = x['showExhaust'] as Map;
        expect(show['id'], e.name, reason: why);
        expect(show['finish'], 'chrome', reason: why);
        expect(show['node'], 'exhaust', reason: why);
        expect(show['markers'], isA<List>(), reason: why);
        // (The run from the engine still ends at its inlet.)
        expect(
          exhaustInlet(CarKit.kitOf(m.design), m.mounts, modelled: true),
          isNotNull,
          reason: why,
        );
      }
    }
  });

  test('they stand round the car: off the ground, not far from it', () {
    for (final b in carBodies) {
      for (final e in _show) {
        final m = buildCarModel(_car(b.id, {'exhaust': e.name}));
        final p = _pipes(m);
        final why = '${b.id} ${e.name}';
        final roof = _roofTop(m);
        expect(_ext(p, 1), greaterThan(0.04), reason: why);
        expect(
          _ext(p, 0),
          greaterThan(-b.length / 2 - pipeBehind - 0.08),
          reason: why,
        );
        expect(_ext(p, 3), lessThan(b.length / 2 + 0.1), reason: why);
        expect(_ext(p, 4), lessThan(roof + pipeOver + 0.12), reason: why);
        expect(_ext(p, 5), lessThan(b.width / 2 + 0.3), reason: why);
        expect(_ext(p, 2), greaterThan(-b.width / 2 - 0.3), reason: why);
        if (e.tall) {
          // Past the roof.
          expect(_ext(p, 4), greaterThan(roof + 0.15), reason: why);
        } else {
          expect(_ext(p, 4), lessThan(0.6 + m.lift), reason: why);
        }
        // Both corners, or both sills.
        if (const {
          Exhaust.quad,
          Exhaust.sidePipes,
          Exhaust.takeyariCross,
          Exhaust.takeyariOrgan,
        }.contains(e)) {
          expect(_ext(p, 2), lessThan(-0.25), reason: why);
          expect(_ext(p, 5), greaterThan(0.25), reason: why);
        }
        // Over the roof: to past the windscreen's top.
        if (e == Exhaust.takeyariRoof) {
          final roofX = (m.mounts.find(MountKind.roof) as PanelMount).outline
              .map((p) => p.x)
              .reduce((a, b) => a > b ? a : b);
          expect(_ext(p, 3), greaterThan(roofX + 0.2), reason: why);
        }
      }
    }
  });

  test('pipes over the roof clear what is on it', () {
    for (final b in carBodies) {
      final bare = buildCarModel(_car(b.id, {'exhaust': 'takeyariRoof'}));
      final d = _car(b.id, {'exhaust': 'takeyariRoof', 'roofRack': 'basket'});
      if (d.parts['roofRack'] != 'basket') continue;
      final m = buildCarModel(d);
      final rack = m.pieces.where((p) => p.name.startsWith('roof.rack'));
      expect(rack, isNotEmpty, reason: b.id);
      final rackTop = rack
          .map((p) => _ext(p, 4))
          .reduce((a, b) => a > b ? a : b);
      // (A narrow roof's rack is beside the pipes, not under them.)
      final rackSide = rack
          .map((p) => _ext(p, 2))
          .reduce((a, b) => a < b ? a : b);
      if (rackSide > _ext(_pipes(m), 2) + 0.06) {
        expect(_ext(_pipes(m), 4), closeTo(_ext(_pipes(bare), 4), 1e-6));
        continue;
      }
      // (Its highest point is its mouth, ahead of the roof; over the
      // rack it has gone up with it.)
      expect(_ext(_pipes(m), 4), greaterThan(rackTop), reason: b.id);
      expect(
        _ext(_pipes(m), 4),
        greaterThan(_ext(_pipes(bare), 4) + 0.05),
        reason: b.id,
      );
    }
  });

  test('the finish is the pipes\' own: bright, painted or black', () {
    for (final b in carBodies) {
      final uvs = <String>{};
      for (final f in PipeFinish.values) {
        final d = _car(b.id, {'exhaust': 'takeyari', 'pipeFinish': f.name});
        expect(d.parts['pipeFinish'], f.name);
        final m = buildCarModel(d);
        uvs.add(_pipes(m).mesh.uvs.take(24).join(','));
        expect(_extras(m)['showExhaust']['finish'], f.name, reason: b.id);
      }
      expect(uvs.length, 3, reason: b.id);
    }
  });

  test('an electric motor has none; a plain tip is not a show exhaust', () {
    for (final b in carBodies) {
      final d = _car(b.id, {'engine': 'electric', 'exhaust': 'takeyari'});
      expect(d.parts['exhaust'], 'stock', reason: b.id);
      final m = buildCarModel(d);
      expect(m.pieces.where((p) => p.name == 'exhaust'), isEmpty);
      expect(_extras(m).containsKey('showExhaust'), isFalse);
      final plain = buildCarModel(_car(b.id, {'exhaust': 'twin'}));
      expect(_extras(plain).containsKey('showExhaust'), isFalse);
    }
  });

  test('side pipes and a step bar want the same place: said, not built', () {
    final d = CarDesign(
      parts: {'body': 'kei4x4', 'exhaust': 'sidePipes', 'skirts': 'stepBar'},
    );
    final why = CarKit.validate(d);
    expect(why.join('\n'), contains('Side pipes'));
    final r = CarKit.repair(d);
    expect(CarKit.validate(r), isEmpty);
    // (With a plain skirt they hang outside it.)
    for (final b in carBodies) {
      final plain = buildCarModel(_car(b.id, {'exhaust': 'sidePipes'}));
      final s = _car(b.id, {'exhaust': 'sidePipes', 'skirts': 'aero'});
      if (s.parts['skirts'] != 'aero') continue;
      final skirted = buildCarModel(s);
      expect(
        _ext(_pipes(skirted), 5),
        greaterThanOrEqualTo(_ext(_pipes(plain), 5) - 1e-6),
        reason: b.id,
      );
    }
  });

  test('what they do not go well with is marked, never refused', () {
    List<String> codes(String body, String e) => [
      for (final x
          in (_extras(
                    buildCarModel(_car(body, {'exhaust': e})),
                  )['showExhaust']['markers']
                  as List)
              .cast<Map>())
        x['code'] as String,
    ];
    expect(codes('keiVan', 'takeyariZigzag'), ['pipeBesideSlidingDoor']);
    expect(codes('hotHatch', 'takeyariZigzag'), isEmpty);
    expect(codes('hotHatch', 'takeyari'), ['pipesBehindTailgate']);
    expect(codes('hotHatch', 'quad'), isEmpty);
    expect(codes('hotHatch', 'sidePipes'), isEmpty);
    for (final b in carBodies) {
      for (final e in _show) {
        for (final c in pipeMarkers(
          KitSpec(exhaust: e),
          buildCarModel(_car(b.id)).mounts,
        )) {
          expect(c['level'], 'yellow');
          expect(c['text']!.length, greaterThan(20));
        }
      }
    }
  });
}
