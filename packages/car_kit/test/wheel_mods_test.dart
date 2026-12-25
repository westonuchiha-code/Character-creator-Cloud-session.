// The slot mag and wire rims and the bus mirrors: each on every one of
// the nine bodies, and in the exported .glb.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the new rims fit every body and are in the .glb', () {
    for (final b in carBodies) {
      for (final rim in ['slotMag', 'wire']) {
        final why = '${b.id} $rim';
        final d = _car(b.id, {'rim': rim});
        expect(d.parts['rim'], rim, reason: why);
        expect(CarKit.validate(d), isEmpty, reason: why);
        final m = buildCarModel(d);
        final wheels = [
          for (final p in m.pieces)
            if (p.wheel) p,
        ];
        expect(wheels, isNotEmpty, reason: why);
        final json = glbJson(exportCarGlb(m))!;
        final nodes = {
          for (final n in json['nodes'] as List) (n as Map)['name'],
        };
        for (final p in wheels) {
          expect(p.mesh.triangleCount, greaterThan(0), reason: why);
          expect(nodes, contains(p.name), reason: '$why ${p.name}');
        }
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        expect(((extras['design'] as Map)['parts'] as Map)['rim'], rim);
      }
    }
  });

  test('bus mirrors stand out from every body, on its doors', () {
    for (final b in carBodies) {
      final stock = buildCarModel(_car(b.id));
      final d = _car(b.id, {'mirrors': 'bus'});
      expect(d.parts['mirrors'], 'bus', reason: b.id);
      final m = buildCarModel(d);
      final json = glbJson(exportCarGlb(m))!;
      final nodes = {for (final n in json['nodes'] as List) (n as Map)['name']};
      for (final side in ['right', 'left']) {
        final p = m.pieces.firstWhere((q) => q.name == 'mirror.$side');
        final was = stock.pieces.where((q) => q.name == 'mirror.$side');
        expect(nodes, contains(p.name), reason: b.id);
        expect(damagePartOf(p, b.id), isNotNull, reason: '${b.id} ${p.name}');
        // Further out than the stock mirror, and taller.
        final k = side == 'right' ? 1.0 : -1.0;
        double reach(CarPiece q) =>
            k > 0 ? q.mesh.bounds[5] : -q.mesh.bounds[2];
        double tall(CarPiece q) => q.mesh.bounds[4] - q.mesh.bounds[1];
        expect(tall(p), greaterThan(0.2), reason: b.id);
        if (was.isNotEmpty) {
          expect(reach(p), greaterThan(reach(was.first)), reason: b.id);
          expect(p.mover, was.first.mover, reason: b.id);
        }
      }
    }
  });
}
