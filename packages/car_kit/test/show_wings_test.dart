// The show wings (a plank spoiler, a whale tail, a tall upright wing, a
// shark-fin wing, a goal-post wing, butterfly flaps, a wing on tall
// stands): each on every one of the nine bodies (on the deck, or on a
// pickup's bed rails), in the exported .glb, damaged with the boot or
// tailgate under it.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

final _wings = [
  for (final w in Wing.values)
    if (w.show) w,
];

double _top(CarModel m, bool Function(CarPiece) which) {
  var y = -1e9;
  for (final p in m.pieces) {
    if (!which(p) || p.mesh.vertexCount == 0) continue;
    final v = p.mesh.bounds[4] + p.position.y;
    if (v > y) y = v;
  }
  return y;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('there are seven, and each fits every body', () {
    expect(_wings.length, 7);
    for (final b in carBodies) {
      for (final w in _wings) {
        final why = '${b.id} ${w.name}';
        final d = _car(b.id, {'wing': w.name});
        expect(d.parts['wing'], w.name, reason: why);
        expect(CarKit.validate(d), isEmpty, reason: why);
        final m = buildCarModel(d);
        final own = [
          for (final p in m.pieces)
            if (p.name.startsWith('rearWing.show')) p,
        ];
        expect(own, isNotEmpty, reason: why);
        expect(
          own.fold(0, (s, p) => s + p.mesh.triangleCount),
          inInclusiveRange(20, 220),
          reason: why,
        );
        // It stands over what it is on by about its rise, and on it.
        final mount = m.mounts.find(MountKind.deck);
        final cargo = m.mounts.find(MountKind.cargo);
        final roof = m.mounts.find(MountKind.roof) as PanelMount;
        final base = switch (showWingOn(m.mounts)) {
          'deck' =>
            (mount as PanelMount).outline
                .map((p) => p.y)
                .reduce((a, b) => a > b ? a : b),
          'bedRails' => (cargo as BoxMount).railHeight!,
          // (The roof's back end.)
          _ => roof.outline.reduce((a, b) => a.x < b.x ? a : b).y,
        };
        final top = _top(m, (p) => p.name.startsWith('rearWing.show'));
        final low = own
            .map((p) => p.mesh.bounds[1] + p.position.y)
            .reduce((a, b) => a < b ? a : b);
        expect(top - base, greaterThan(w.rise * 0.6), reason: why);
        expect(top - base, lessThan(w.rise + 0.12), reason: why);
        // (A roof still rises a little ahead of its back end.)
        expect(low, lessThan(base + 0.06), reason: '$why stands on it');
        expect(low, greaterThan(base - 0.25), reason: '$why not sunk');
      }
    }
  });

  test('in the .glb, and damaged with the boot', () {
    for (final b in carBodies) {
      for (final w in [Wing.stands, Wing.whaleTail]) {
        final why = '${b.id} ${w.name}';
        final d = _car(b.id, {'wing': w.name});
        final m = buildCarModel(d);
        final json = glbJson(exportCarGlb(m))!;
        final nodes = {
          for (final n in json['nodes'] as List) (n as Map)['name'],
        };
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        final show = extras['showWing'] as Map;
        expect(show['id'], w.name, reason: why);
        expect(show['rise'], w.rise);
        expect(show['on'], switch (b.id) {
          'keiTruck' => 'bedRails',
          'microVan' || 'kei4x4' => 'roof',
          _ => 'deck',
        }, reason: why);
        expect(show['damagePart'], 'boot');
        for (final n in show['nodes'] as List) {
          expect(nodes, contains(n), reason: '$why $n');
        }
        final boot = ((extras['damage'] as Map)['parts'] as Map)['boot'] as Map;
        for (final s in DamageStage.values.skip(1)) {
          expect(
            (boot['nodes'] as Map)[s.name],
            contains('rearWing.show.${s.name}'),
            reason: '$why ${s.name}',
          );
        }
        final wrecked = buildCarModel(
          damagePart(d, 'boot', DamageStage.wrecked),
        );
        for (final p in wrecked.pieces) {
          if (!(p.base ?? p.name).startsWith('rearWing.show')) continue;
          expect(p.stage, DamageStage.wrecked.index, reason: why);
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
