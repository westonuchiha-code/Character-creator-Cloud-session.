// What is hung on the nose (a chin under the bumper in six forms,
// canards, an exposed oil cooler, a spare wheel): each on every one of
// the nine bodies, with whatever bumper is fitted, in the exported .glb,
// and damaged with the front bumper it hangs from.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _parts = {
  'chin': ['chin'],
  'canards': ['canard.right', 'canard.left'],
  'oilCooler': ['cooler.oil'],
  'noseSpare': ['spare.nose', 'spare.nose.post'],
};

double _front(CarModel m, bool Function(CarPiece) which) {
  var x = -1e9;
  for (final p in m.pieces) {
    if (!which(p) || p.mesh.vertexCount == 0) continue;
    final v = p.mesh.bounds[3] + p.position.x;
    if (v > x) x = v;
  }
  return x;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every nose part fits every body, with every front bumper', () {
    final bumpers = CarKit.slot('bumperF')!.options;
    for (final b in carBodies) {
      for (final slot in _parts.keys) {
        for (final o in CarKit.slot(slot)!.options) {
          if (o.id == 'none') continue;
          for (final bumper in bumpers) {
            final why = '${b.id} $slot.${o.id} on ${bumper.id}';
            final d = _car(b.id, {'bumperF': bumper.id, slot: o.id});
            if (d.parts['bumperF'] != bumper.id) continue;
            expect(d.parts[slot], o.id, reason: why);
            expect(CarKit.validate(d), isEmpty, reason: why);
            final m = buildCarModel(d);
            final names = {for (final p in m.pieces) p.name};
            for (final n in _parts[slot]!) {
              expect(names, contains(n), reason: '$why $n');
            }
            // Off the ground, and ahead of the nose no further than its
            // reach.
            final nose = _front(
              buildCarModel(_car(b.id, {'bumperF': bumper.id})),
              (p) => !p.wheel,
            );
            for (final p in m.pieces) {
              if (!_parts[slot]!.any(
                (n) => p.name.startsWith(n.split('.').first),
              )) {
                continue;
              }
              if (p.mesh.vertexCount == 0) continue;
              expect(
                p.mesh.bounds[1] + p.position.y,
                greaterThan(0.02),
                reason: '$why ${p.name} low',
              );
              expect(
                p.mesh.bounds[3] + p.position.x,
                lessThan(nose + 0.42),
                reason: '$why ${p.name} reach',
              );
            }
          }
        }
      }
    }
  });

  test('a chin stands out ahead of the bumper by about its reach', () {
    for (final b in carBodies) {
      final plain = _front(buildCarModel(_car(b.id)), (p) => !p.wheel);
      for (final c in ChinSpoiler.values) {
        if (c == ChinSpoiler.none) continue;
        final m = buildCarModel(_car(b.id, {'chin': c.name}));
        final x = _front(m, (p) => p.name.startsWith('chin'));
        // (From the bumper's foot, which a nose can overhang a little.)
        expect(x - plain, greaterThan(c.reach - 0.09), reason: '${b.id} $c');
        expect(x - plain, lessThan(c.reach + 0.08), reason: '${b.id} $c');
      }
    }
  });

  test('in the .glb, and damaged with the front bumper', () {
    for (final b in carBodies) {
      final d = _car(b.id, {
        'chin': 'billboard',
        'canards': 'twin',
        'oilCooler': 'front',
        'noseSpare': 'nose',
      });
      final m = buildCarModel(d);
      final json = glbJson(exportCarGlb(m))!;
      final nodes = {for (final n in json['nodes'] as List) (n as Map)['name']};
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      final nose = extras['noseParts'] as Map;
      expect((nose['chin'] as Map)['id'], 'billboard');
      expect((nose['chin'] as Map)['reach'], ChinSpoiler.billboard.reach);
      expect(
        (nose['chin'] as Map)['nodes'],
        containsAll(['chin', 'chin.words']),
      );
      expect((nose['canards'] as Map)['nodes'], [
        'canard.right',
        'canard.left',
      ]);
      expect((nose['oilCooler'] as Map)['nodes'], ['cooler.oil']);
      expect((nose['noseSpare'] as Map)['nodes'], contains('spare.nose'));
      expect(nose['damagePart'], 'bumper.front');
      for (final n in [
        for (final k in ['chin', 'canards', 'oilCooler', 'noseSpare'])
          ...((nose[k] as Map)['nodes'] as List),
      ]) {
        expect(nodes, contains(n), reason: '${b.id} $n');
      }
      final bumper =
          ((extras['damage'] as Map)['parts'] as Map)['bumper.front'] as Map;
      for (final n in [
        'chin',
        'chin.words',
        'canard.right',
        'canard.left',
        'cooler.oil',
        'spare.nose',
      ]) {
        expect(nodes, contains(n), reason: '${b.id} $n');
        expect(
          damagePartOf(m.pieces.firstWhere((p) => p.name == n), b.id),
          'bumper.front',
        );
        for (final s in DamageStage.values.skip(1)) {
          expect(
            (bumper['nodes'] as Map)[s.name],
            contains('$n.${s.name}'),
            reason: '${b.id} $n ${s.name}',
          );
        }
      }
      // Wrecked: every piece of them moved or bent, none through the
      // ground.
      final w = buildCarModel(
        damagePart(d, 'bumper.front', DamageStage.wrecked),
      );
      for (final p in w.pieces) {
        if (p.damagePart != 'bumper.front' || p.mesh.vertexCount == 0) continue;
        expect(
          p.mesh.bounds[1] + p.position.y,
          greaterThan(0.005),
          reason: '${b.id} ${p.name}',
        );
      }
    }
  });

  test('the billboard wears the sign board\'s words', () {
    final a = buildCarModel(_car('hotHatch', {'chin': 'billboard'}));
    final words = a.pieces.firstWhere((p) => p.name == 'chin.words');
    expect(words.engine, isTrue);
    expect(words.mesh.triangleCount, 2);
  });

  test('a three-wheeler\'s cowl takes them away whole, and says so', () {
    for (final b in carBodies) {
      final d = _car(b.id, {
        'nose': 'cowlTwin',
        'chin': 'deppa',
        'canards': 'twin',
        'oilCooler': 'front',
        'noseSpare': 'nose',
      });
      if (!Nose.of(d).isCowl) continue;
      final m = buildCarModel(d);
      for (final p in m.pieces) {
        for (final s in ['chin', 'canard', 'cooler', 'spare.nose']) {
          expect(p.name.startsWith(s), isFalse, reason: '${b.id} ${p.name}');
        }
      }
      final gives = threeWheelMarkers(
        d,
        m.mounts,
      ).firstWhere((x) => x['code'] == 'frontPartsGiveWay');
      expect(gives['text'], contains('chin'));
      expect(
        glbJson(exportCarGlb(m))!.toString(),
        isNot(contains('noseParts')),
      );
    }
  });
}
