// The side parts (box flares, fat rear arches, fender skirts; mud flaps,
// a strip along each side, ribbed lower sides): each on every one of the
// nine bodies, in the exported .glb, damaged with the panel it is on.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _options = {
  'overfenders': ['box', 'fatRear', 'skirts'],
  'mudFlaps': ['black', 'painted'],
  'sideMoulding': ['rub', 'chrome'],
  'sidePanels': ['ribbed'],
};

const _starts = {
  'overfenders': 'flare.',
  'mudFlaps': 'flap.',
  'sideMoulding': 'moulding.',
  'sidePanels': 'ribs.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each fits every body, both sides alike', () {
    for (final b in carBodies) {
      for (final slot in _options.keys) {
        for (final id in _options[slot]!) {
          final why = '${b.id} $slot.$id';
          final d = _car(b.id, {slot: id});
          expect(d.parts[slot], id, reason: why);
          expect(CarKit.validate(d), isEmpty, reason: why);
          final m = buildCarModel(d);
          final own = [
            for (final p in m.pieces)
              if (p.name.startsWith(_starts[slot]!)) p,
          ];
          expect(own, isNotEmpty, reason: why);
          final right = own.where((p) => p.name.contains('right')).length;
          final left = own.where((p) => p.name.contains('left')).length;
          expect(right, left, reason: why);
          expect(right, greaterThan(0), reason: why);
          for (final p in own) {
            expect(p.mesh.triangleCount, greaterThan(0), reason: why);
            expect(
              p.mesh.bounds[1] + p.position.y,
              greaterThan(0.03),
              reason: '$why ${p.name} off the road',
            );
            // (Every one of them has a panel to be damaged with.)
            expect(damagePartOf(p, b.id), isNotNull, reason: '$why ${p.name}');
          }
          // Rear only: nothing on the front arches.
          if (id == 'fatRear' || id == 'skirts') {
            expect(
              own.any((p) => p.name.startsWith('flare.front')),
              isFalse,
              reason: why,
            );
          }
        }
      }
    }
  });

  test('what lies on a door moves with it', () {
    for (final b in carBodies) {
      final m = buildCarModel(
        _car(b.id, {'sideMoulding': 'chrome', 'sidePanels': 'ribbed'}),
      );
      for (final p in m.pieces) {
        if (!p.name.startsWith('moulding.') && !p.name.startsWith('ribs.')) {
          continue;
        }
        final onDoor = p.name.contains('.door.');
        expect(p.mover != null, onDoor, reason: '${b.id} ${p.name}');
        if (onDoor) {
          expect(
            m.movers.any((x) => x.id == p.mover),
            isTrue,
            reason: '${b.id} ${p.name} ${p.mover}',
          );
        }
      }
    }
  });

  test('in the .glb, with their damage stages', () {
    for (final b in carBodies) {
      final d = _car(b.id, {
        'overfenders': 'box',
        'mudFlaps': 'painted',
        'sideMoulding': 'rub',
        'sidePanels': 'ribbed',
      });
      final m = buildCarModel(d);
      final json = glbJson(exportCarGlb(m))!;
      final nodes = {for (final n in json['nodes'] as List) (n as Map)['name']};
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      final side = extras['sideParts'] as Map;
      expect((side['mudFlaps'] as Map)['id'], 'painted');
      expect((side['sideMoulding'] as Map)['id'], 'rub');
      expect((side['sidePanels'] as Map)['id'], 'ribbed');
      final parts = (extras['damage'] as Map)['parts'] as Map;
      for (final k in ['mudFlaps', 'sideMoulding', 'sidePanels']) {
        for (final n in (side[k] as Map)['nodes'] as List) {
          expect(nodes, contains(n), reason: '${b.id} $n');
          final part = damagePartOf(
            m.pieces.firstWhere((p) => p.name == n),
            b.id,
          );
          expect(parts.keys, contains(part), reason: '${b.id} $n $part');
          for (final s in DamageStage.values.skip(1)) {
            expect(
              ((parts[part] as Map)['nodes'] as Map)[s.name],
              contains('$n.${s.name}'),
              reason: '${b.id} $n ${s.name}',
            );
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
