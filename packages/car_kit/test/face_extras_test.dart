// The kei faces' small parts (stalk mirrors, a scoop and vents, arch
// flares, side louvres and louvres over the back window, whitewalls, a
// whip aerial, indicators in the bumper's corners): each on every one
// of the nine bodies, and read back from the exported .glb.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

Set<String> _names(Map json) => {
  for (final n in (json['nodes'] as List).cast<Map>()) n['name'] as String,
};

double _ext(CarPiece p, int i) => p.mesh.bounds[i] + p.position[i % 3];

CarPiece _piece(CarModel m, String name) => m.pieces.firstWhere(
  (p) => p.name == name,
  orElse: () {
    fail('${m.design.body} has no $name');
  },
);

/// The parts and what each must build on every body.
const _parts = <(String, String, List<String>)>[
  ('mirrors', 'fender', ['mirror.right', 'mirror.left']),
  ('bonnet', 'scoop', []),
  ('bonnet', 'twinVents', []),
  ('bonnet', 'ventedRace', []),
  ('overfenders', 'riveted', ['flare.front.right', 'flare.rear.left']),
  ('overfenders', 'bubble', ['flare.front.right', 'flare.rear.left']),
  ('overfenders', 'offroad', ['flare.front.right', 'flare.rear.left']),
  ('louvres', 'slats', ['louvres']),
  ('sideLouvres', 'slats', ['louvres.side.right', 'louvres.side.left']),
  ('aerial', 'whip', ['aerial']),
  (
    'cornerLamps',
    'amber',
    [
      'lamp.corner.right',
      'lamp.corner.left',
      'light.corner.right',
      'light.corner.left',
    ],
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every part fits every body: none is refused', () {
    for (final (slot, option, _) in _parts) {
      final o = CarKit.slot(slot)!.option(option)!;
      for (final b in carBodies) {
        expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} $slot');
        final d = _car(b.id, {slot: option});
        expect(d.parts[slot], option, reason: '${b.id} $slot');
        expect(CarKit.validate(d), isEmpty, reason: '${b.id} $slot');
      }
    }
    // (And whitewalls: a tyre, on every body.)
    for (final b in carBodies) {
      final d = _car(b.id, {'tyre': 'whitewall'});
      expect(d.parts['tyre'], 'whitewall', reason: b.id);
    }
  });

  test('each builds its pieces on every body, in the .glb', () {
    for (final b in carBodies) {
      for (final (slot, option, pieces) in _parts) {
        final d = _car(b.id, {slot: option});
        final m = buildCarModel(d);
        final why = '${b.id} $slot $option';
        final names = _names(glbJson(exportCarGlb(m))!);
        final want = [
          ...pieces,
          // (A scoop on a body with no bonnet stands on the roof.)
          if (slot == 'bonnet')
            option == 'scoop' && !hasBonnetPanel(m.mounts)
                ? 'roof.scoop'
                : 'bonnet.addon',
        ];
        for (final n in want) {
          expect(m.pieces.any((p) => p.name == n), isTrue, reason: '$why $n');
          expect(names, contains(n), reason: '$why $n');
          expect(
            _piece(m, n).mesh.indices.length,
            greaterThanOrEqualTo(6),
            reason: '$why $n',
          );
        }
        final json = glbJson(exportCarGlb(m))!;
        final design =
            ((json['extras'] ??
                        ((json['scenes'] as List).first as Map)['extras'])
                    as Map)['design']
                as Map;
        expect((design['parts'] as Map)[slot], option, reason: why);
      }
    }
  });

  test('they stand on the body: within its size, off the ground', () {
    for (final b in carBodies) {
      final m = buildCarModel(
        _car(b.id, {
          'mirrors': 'fender',
          'bonnet': 'scoop',
          'louvres': 'slats',
          'sideLouvres': 'slats',
          'aerial': 'whip',
          'cornerLamps': 'amber',
        }),
      );
      for (final p in m.pieces) {
        if (!const [
          'mirror.',
          'louvres',
          'aerial',
          'lamp.corner',
          'light.corner',
          'roof.scoop',
          'bonnet.addon',
        ].any(p.name.startsWith)) {
          continue;
        }
        final why = '${b.id} ${p.name}';
        expect(_ext(p, 1), greaterThan(0.2), reason: why);
        expect(_ext(p, 5), lessThan(b.width / 2 + 0.2), reason: why);
        expect(_ext(p, 2), greaterThan(-b.width / 2 - 0.2), reason: why);
        expect(_ext(p, 3), lessThan(b.length / 2 + 0.3), reason: why);
        expect(_ext(p, 0), greaterThan(-b.length / 2 - 0.3), reason: why);
      }
      // Side louvres: a side each, mirrored.
      final r = _piece(m, 'louvres.side.right');
      final l = _piece(m, 'louvres.side.left');
      expect(_ext(r, 5), closeTo(-_ext(l, 2), 0.01), reason: b.id);
      expect(_ext(r, 2), greaterThan(0.3), reason: b.id);
      // The aerial: on the passenger's side, tall, over the roof.
      final a = _piece(m, 'aerial');
      final driver = m.mounts.cabin.driverSide.sign;
      expect((_ext(a, 2) + _ext(a, 5)) / 2 * driver, lessThan(0), reason: b.id);
      expect(_ext(a, 4) - _ext(a, 1), greaterThan(0.7), reason: b.id);
      // The corner lamps: at the nose, low, one each side.
      final c = _piece(m, 'light.corner.right');
      expect(_ext(c, 3), greaterThan(b.length / 2 - 0.45), reason: b.id);
      expect(_ext(c, 2), greaterThan(0.25), reason: b.id);
      expect(_ext(c, 4), lessThan(m.mounts.cabin.sideY + 0.3), reason: b.id);
    }
  });

  test('the corner lamps are indicators: lit, in the game data', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id, {'cornerLamps': 'amber'}));
      for (final (side, sign) in [('right', 1), ('left', -1)]) {
        final p = _piece(m, 'light.corner.$side');
        expect(p.lamp?.kind, LampKind.indicator, reason: b.id);
        expect(p.lamp?.side, sign, reason: b.id);
      }
      final json = glbJson(exportCarGlb(m))!;
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      final lights = ((extras['gameData'] as Map)['lights'] as List)
          .cast<Map>();
      final mine = [
        for (final l in lights)
          if ((l['node'] as String).startsWith('light.corner.')) l,
      ];
      expect(mine, hasLength(2), reason: b.id);
      for (final l in mine) {
        expect(l['kind'], 'indicator', reason: b.id);
        expect(l.containsKey('behind'), isFalse, reason: b.id);
        // (Forward, as the head lamps look.)
        final head = lights.firstWhere((x) => x['kind'] == 'head');
        final a = (l['direction'] as List).cast<num>();
        final h = (head['direction'] as List).cast<num>();
        expect(
          a[0] * h[0] + a[1] * h[1] + a[2] * h[2],
          greaterThan(0.3),
          reason: b.id,
        );
      }
      // Its lens is painted on the page, and brighter on the lit page.
      final t = cornerLampTile;
      final i = (t.y.toInt() + 4) * m.pageSize + t.x.toInt() + 4;
      int lum(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
      expect(lum(m.litPage![i]), greaterThan(lum(m.page![i])), reason: b.id);
      // (Off: the page is as it was.)
      final plain = buildCarModel(_car(b.id));
      expect(plain.pieces.any((p) => p.name.contains('corner')), isFalse);
    }
  });

  test('louvres and the mesh guard over the back window lie on it', () {
    for (final b in carBodies) {
      for (final kind in ['slats', 'mesh']) {
        final d = _car(b.id, {'louvres': kind});
        expect(d.parts['louvres'], kind, reason: b.id);
        final m = buildCarModel(d);
        final l = _piece(m, 'louvres');
        expect(l.mesh.triangleCount, greaterThan(20), reason: '${b.id} $kind');
        final glass = m.pieces.firstWhere(
          (p) => p.name == 'glass.hatch' || p.name == 'glass.back',
        );
        for (final i in [0, 1, 2]) {
          expect(_ext(l, i), greaterThan(_ext(glass, i) - 0.08), reason: b.id);
          expect(
            _ext(l, i + 3),
            lessThan(_ext(glass, i + 3) + 0.08),
            reason: b.id,
          );
        }
      }
    }
  });

  test('budget: small parts stay small', () {
    for (final b in carBodies) {
      final m = buildCarModel(
        _car(b.id, {
          'mirrors': 'fender',
          'bonnet': 'ventedRace',
          'louvres': 'slats',
          'sideLouvres': 'slats',
          'aerial': 'whip',
          'cornerLamps': 'amber',
        }),
      );
      int tris(String prefix) => m.pieces
          .where((p) => p.name.startsWith(prefix))
          .fold(0, (s, p) => s + p.mesh.indices.length ~/ 3);
      expect(tris('louvres.side'), lessThanOrEqualTo(160), reason: b.id);
      expect(tris('aerial'), lessThanOrEqualTo(80), reason: b.id);
      expect(tris('lamp.corner'), lessThanOrEqualTo(20), reason: b.id);
      expect(tris('light.corner'), lessThanOrEqualTo(4), reason: b.id);
      expect(tris('mirror.'), lessThanOrEqualTo(80), reason: b.id);
    }
  });
}
