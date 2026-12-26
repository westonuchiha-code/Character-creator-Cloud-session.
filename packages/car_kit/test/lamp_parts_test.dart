// The show lamps (LED strips and halo rings at the headlamps, a light
// strip or a lamp band across the nose, a light bar or louvres across
// the tail): each on every one of the nine bodies, lamps a game can
// switch, in the exported .glb, damaged with the bumper by them.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _options = {
  'dayLights': (['ledStrips', 'halo'], ['lamp.day.', 'light.day.']),
  'noseStrip': (['lightStrip', 'lampBand'], ['lamp.strip', 'light.strip']),
  'rearBar': (['lightBar', 'louvres'], ['lamp.bar', 'light.bar', 'louvre.']),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each is on every body, at its end of the car', () {
    for (final b in carBodies) {
      for (final slot in _options.keys) {
        final (ids, starts) = _options[slot]!;
        for (final id in ids) {
          final why = '${b.id} $slot.$id';
          final d = _car(b.id, {slot: id});
          expect(d.parts[slot], id, reason: why);
          expect(CarKit.validate(d), isEmpty, reason: why);
          final m = buildCarModel(d);
          final own = [
            for (final p in m.pieces)
              if (starts.any(p.name.startsWith)) p,
          ];
          expect(own, isNotEmpty, reason: why);
          final rear = slot == 'rearBar';
          var lamps = 0;
          for (final p in own) {
            expect(p.mesh.triangleCount, greaterThan(0), reason: why);
            // (With the bumper by it, or with the lid it lies on.)
            expect(
              damagePartOf(p, b.id),
              p.mover == null
                  ? (rear ? 'bumper.rear' : 'bumper.front')
                  : isNotNull,
              reason: '$why ${p.name}',
            );
            expect(
              [for (final q in damagePartsFor(d)) q.id],
              contains(damagePartOf(p, b.id)),
              reason: '$why ${p.name}',
            );
            final x = (p.mesh.bounds[0] + p.mesh.bounds[3]) / 2 + p.position.x;
            expect(rear ? x < 0 : x > 0, isTrue, reason: '$why ${p.name}');
            final lamp = CarLamp.of(p.name);
            if (p.name.startsWith('light.')) {
              lamps++;
              expect(
                lamp?.kind,
                rear ? LampKind.tail : LampKind.head,
                reason: '$why ${p.name}',
              );
            } else {
              expect(lamp, isNull, reason: '$why ${p.name}');
            }
          }
          expect(lamps, id == 'louvres' ? 0 : greaterThan(0), reason: why);
          // (At the headlamps: one each side.)
          if (slot == 'dayLights') {
            expect(
              own.where((p) => p.name.startsWith('light.day.right')),
              isNotEmpty,
              reason: why,
            );
            expect(
              own.where((p) => p.name.startsWith('light.day.left')),
              isNotEmpty,
              reason: why,
            );
          }
        }
      }
    }
  });

  test('a halo ring is refused with pop-up lids, and says why', () {
    for (final b in carBodies) {
      final d = CarDesign(
        parts: {'body': b.id, 'headlights': 'popUp', 'dayLights': 'halo'},
      );
      final r = CarKit.repair(d);
      if (r.parts['headlights'] != 'popUp') continue;
      expect(r.parts['dayLights'] ?? 'none', 'none', reason: b.id);
      expect(CarKit.validate(d).join(' '), contains('pop-up'), reason: b.id);
    }
  });

  test('in the .glb, with their damage stages', () {
    for (final b in carBodies) {
      for (final (day, strip, bar) in const [
        ('ledStrips', 'lampBand', 'lightBar'),
        ('halo', 'lightStrip', 'louvres'),
      ]) {
        final d = _car(b.id, {
          'dayLights': day,
          'noseStrip': strip,
          'rearBar': bar,
        });
        final m = buildCarModel(d);
        final json = glbJson(exportCarGlb(m))!;
        final nodes = {
          for (final n in json['nodes'] as List) (n as Map)['name'],
        };
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        final lamps = extras['lampParts'] as Map;
        final parts = (extras['damage'] as Map)['parts'] as Map;
        for (final (k, id) in [
          ('dayLights', day),
          ('noseStrip', strip),
          ('rearBar', bar),
        ]) {
          final e = lamps[k] as Map;
          expect(e['id'], id, reason: b.id);
          expect(e['nodes'] as List, isNotEmpty, reason: '${b.id} $k');
          for (final n in e['nodes'] as List) {
            final part = parts[(e['damageParts'] as Map)[n]] as Map?;
            expect(part, isNotNull, reason: '${b.id} $k $n');
            expect(nodes, contains(n), reason: '${b.id} $n');
            for (final s in DamageStage.values.skip(1)) {
              expect(
                (part!['nodes'] as Map)[s.name],
                contains('$n.${s.name}'),
                reason: '${b.id} $n ${s.name}',
              );
            }
          }
        }
      }
      // (A car without them: no entry.)
      final bare = glbJson(exportCarGlb(buildCarModel(_car(b.id))))!;
      final extras =
          (bare['extras'] ?? ((bare['scenes'] as List).first as Map)['extras'])
              as Map;
      expect(extras.containsKey('lampParts'), isFalse, reason: b.id);
    }
  });
}
