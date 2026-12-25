// What stands on the roof for show (horn fins, a spike crown, a mirror
// ball, air horns, a horn rack; flags, whips, radio masts; a pod,
// luggage, a kayak, surfboards; a sun visor, a lit sign): each on every
// one of the nine bodies, in the exported .glb, damaged as one part.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _options = {
  'roofShow': [
    'hornFins',
    'spikeCrown',
    'mirrorBall',
    'airHorns',
    'hornRack',
    'rollCage',
  ],
  'roofPoles': ['flags', 'whips', 'radio'],
  'roofLoad': ['pod', 'luggage', 'kayak', 'surfboard', 'tentBox', 'boards'],
  'sunVisor': ['visor', 'litSign'],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each stands on every body\'s roof', () {
    for (final b in carBodies) {
      final bare = buildCarModel(_car(b.id));
      var roofTop = 0.0;
      for (final p in bare.pieces) {
        if (p.wheel || p.extra) continue;
        final y = p.mesh.bounds[4] + p.position.y;
        if (y > roofTop) roofTop = y;
      }
      for (final slot in _options.keys) {
        for (final id in _options[slot]!) {
          final why = '${b.id} $slot.$id';
          final d = _car(b.id, {slot: id});
          expect(d.parts[slot], id, reason: why);
          expect(CarKit.validate(d), isEmpty, reason: why);
          final m = buildCarModel(d);
          final own = [
            for (final p in m.pieces)
              if (isRoofGear(p.name)) p,
          ];
          expect(own, isNotEmpty, reason: why);
          var lo = double.infinity, hi = -double.infinity;
          var z0 = double.infinity, z1 = -double.infinity;
          for (final p in own) {
            expect(p.mesh.triangleCount, greaterThan(0), reason: why);
            expect(damagePartOf(p, b.id), 'roofGear', reason: '$why ${p.name}');
            // (A cage's stays run on down the windscreen pillars, by
            // design: they hang from what stands on the roof, and must
            // reach well down the pillar.)
            if (p.name.endsWith('.stays')) {
              expect(
                p.mesh.bounds[1] + p.position.y,
                lessThan(roofTop - 0.15),
                reason: '$why stays',
              );
              continue;
            }
            lo = lo < p.mesh.bounds[1] + p.position.y
                ? lo
                : p.mesh.bounds[1] + p.position.y;
            hi = hi > p.mesh.bounds[4] + p.position.y
                ? hi
                : p.mesh.bounds[4] + p.position.y;
            z0 = z0 < p.mesh.bounds[2] + p.position.z
                ? z0
                : p.mesh.bounds[2] + p.position.z;
            z1 = z1 > p.mesh.bounds[5] + p.position.z
                ? z1
                : p.mesh.bounds[5] + p.position.z;
          }
          // On the roof: its foot near the roof's height (never down
          // in the cabin, never floating far over it); a visor on the
          // windscreen's top.
          expect(lo, greaterThan(roofTop - 0.45), reason: '$why low');
          expect(lo, lessThan(roofTop + 0.12), reason: '$why floats');
          if (slot != 'sunVisor') {
            expect(hi, greaterThan(roofTop + 0.02), reason: '$why high');
          }
          // The same both sides (a load and the masts lie about the
          // middle; the flags differ only in their cloth's wave).
          expect((z0 + z1).abs(), lessThan(0.16), reason: '$why middle');
        }
      }
    }
  });

  test('the roof\'s middle holds one thing at a time, and says why', () {
    final d = _car('hotHatch', {'roofRack': 'basket'});
    final shown = CarKit.repair(d.withPart('roofShow', 'mirrorBall'));
    expect(shown.parts['roofShow'] ?? 'none', 'none');
    final slot = CarKit.extraSlots.firstWhere((s) => s.id == 'roofShow');
    final ball = slot.options.firstWhere((o) => o.id == 'mirrorBall');
    expect(ball.combo!(d), contains('roof basket'));
    final loaded = _car('keiVan', {'roofLoad': 'kayak'});
    expect(loaded.parts['roofLoad'], 'kayak');
    final load = CarKit.extraSlots
        .firstWhere((s) => s.id == 'roofLoad')
        .options
        .firstWhere((o) => o.id == 'kayak');
    expect(
      load.combo!(_car('keiVan', {'roofShow': 'airHorns'})),
      contains('air horns'),
    );
    // Poles and a visor go with anything on the roof.
    final both = _car('keiVan', {
      'roofRack': 'basket',
      'roofPoles': 'flags',
      'sunVisor': 'visor',
    });
    expect(both.parts['roofPoles'], 'flags');
    expect(both.parts['sunVisor'], 'visor');
  });

  test('a car has the part "roofGear" only with something on its roof', () {
    expect(
      damagePartsFor(_car('roadster')).any((p) => p.id == 'roofGear'),
      isFalse,
    );
    final d = _car('roadster', {'roofPoles': 'whips'});
    expect(damagePartsFor(d).any((p) => p.id == 'roofGear'), isTrue);
    // (Without: the damage set on it is dropped.)
    expect(
      CarKit.repair(_car('roadster').copyWith(damage: {'roofGear': 'wrecked'}))
          .damage,
      isEmpty,
    );
  });

  test('in the .glb, with their damage stages; the sign lit', () {
    for (final b in carBodies) {
      for (final (show, poles, load, visor) in const [
        ('spikeCrown', 'flags', 'none', 'litSign'),
        ('none', 'whips', 'luggage', 'visor'),
      ]) {
        final d = _car(b.id, {
          'roofShow': show,
          'roofPoles': poles,
          'roofLoad': load,
          'sunVisor': visor,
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
        final roof = extras['roofParts'] as Map;
        expect(roof['damagePart'], 'roofGear');
        // A load keeps doors that open up over the roof shut.
        if (load != 'none') {
          expect(
            (roof['roofLoad'] as Map)['keepsShut'],
            b.id == 'gullwingCoupe' ? hasLength(2) : isEmpty,
            reason: b.id,
          );
        }
        expect((roof['roofPoles'] as Map)['id'], poles);
        expect((roof['sunVisor'] as Map)['id'], visor);
        if (visor == 'litSign') {
          expect((roof['sunVisor'] as Map)['lamp'], 'light.sign.visor');
          expect(nodes, contains('light.sign.visor'));
        }
        final part =
            ((extras['damage'] as Map)['parts'] as Map)['roofGear'] as Map;
        for (final k in ['roofShow', 'roofPoles', 'roofLoad', 'sunVisor']) {
          final e = roof[k] as Map?;
          if (e == null) continue;
          expect(e['nodes'] as List, isNotEmpty, reason: '${b.id} $k');
          for (final n in e['nodes'] as List) {
            expect(nodes, contains(n), reason: '${b.id} $n');
            for (final s in DamageStage.values.skip(1)) {
              expect(
                (part['nodes'] as Map)[s.name],
                contains('$n.${s.name}'),
                reason: '${b.id} $n ${s.name}',
              );
            }
          }
        }
        if (show != 'none' || load != 'none') {
          final images = [
            for (final i in (json['images'] as List? ?? const []))
              (i as Map)['name'],
          ];
          expect(images, contains('room:car_roof_show'), reason: b.id);
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('damage knocks it down, stage by stage', () {
    for (final b in carBodies) {
      final d = _car(b.id, {'roofShow': 'hornFins', 'roofPoles': 'whips'});
      double top(CarDesign x) {
        var hi = -double.infinity;
        for (final p in buildCarModel(x).pieces) {
          if (p.name.startsWith('roof.')) {
            final y = p.mesh.bounds[4] + p.position.y;
            if (y > hi) hi = y;
          }
        }
        return hi;
      }

      final good = top(d);
      final wrecked = top(damagePart(d, 'roofGear', DamageStage.wrecked));
      final beat = top(damagePart(d, 'roofGear', DamageStage.beatUp));
      expect(beat, lessThanOrEqualTo(good + 0.02), reason: b.id);
      expect(wrecked, lessThan(good - 0.3), reason: b.id);
    }
  });
}
