// The light each lamp throws, read back from the exported files: on all
// nine bodies, with every option of every slot that brings a lamp, each
// lamp that shines out of the car has a beam (colour, range, cone,
// strength, aim) with its own node's entry; the aim is along the road
// and down however the lamp's glass is raked; a wrecked lamp has none.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

const _inside = {'dash', 'dashGlow', 'meter'};

/// The slots with an option that brings a lamp out of the car.
const _slots = {
  'headlights',
  'lightCovers',
  'fogLamps',
  'taillights',
  'cornerLamps',
  'dayLights',
  'nose',
  'noseStrip',
  'rearBar',
  'roofRack',
  'sunVisor',
  'roofShow',
  'roofSign',
  'underglow',
};

Map _file(CarDesign d, {bool damage = true}) =>
    glbJson(exportCarGlb(buildCarModel(d), damage: damage))!;

List<Map> _lights(Map json) =>
    (((json['extras'] as Map)['gameData'] as Map)['lights'] as List)
        .cast<Map>();

void _check(Map json, String why) {
  final nodes = {for (final n in json['nodes'] as List) (n as Map)['name']};
  for (final l in _lights(json)) {
    final kind = l['kind'] as String, at = '$why $kind ${l['node']}';
    if (_inside.contains(kind)) {
      expect(l.containsKey('beam'), isFalse, reason: at);
      continue;
    }
    expect(nodes, containsAll([l['node'], l['litNode']]), reason: at);
    final head = '${l['node']}'.startsWith('light.head.') && kind == 'head';
    expect(l.containsKey('highBeam'), head, reason: at);
    for (final k in ['beam', if (head) 'highBeam']) {
      final b = l[k] as Map;
      expect(
        int.parse((b['colour'] as String).substring(1), radix: 16),
        (l['color'] as int) & 0xFFFFFF,
        reason: at,
      );
      expect(b['range'], inInclusiveRange(1, 80), reason: at);
      expect(b['strength'], inInclusiveRange(0.1, 4), reason: at);
      expect(b['inner'], lessThanOrEqualTo(b['cone'] as num), reason: at);
      expect(b['cone'], inInclusiveRange(10, 180), reason: at);
      expect(b['width'], greaterThan(0), reason: at);
      final d = (b['direction'] as List).cast<num>();
      expect(
        d[0] * d[0] + d[1] * d[1] + d[2] * d[2],
        closeTo(1, 0.01),
        reason: at,
      );
      // Never into the sky; out of the end of the car it is on.
      if (b['cone'] == 180) continue;
      expect(d[1], lessThan(0), reason: at);
      if (kind == 'underglow') continue;
      final face = (l['direction'] as List).cast<num>();
      expect(d[1], greaterThan(-0.3), reason: at);
      if (kind != 'indicator') {
        expect(d[0].abs(), lessThan(1e-3), reason: at);
        expect(d[2] * face[2], greaterThan(0), reason: at);
      }
      final ahead = const {'head', 'high', 'fog', 'roof'}.contains(kind);
      if (ahead) expect(d[2], greaterThan(0.9), reason: at);
      if (const {'tail', 'brake', 'reverse'}.contains(kind)) {
        expect(d[2], lessThan(-0.9), reason: at);
      }
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final body in carBodies) {
    test('${body.id}: every lamp that shines has its beam', () {
      final kinds = <String>{};
      for (final s in CarKit.slots.where((s) => _slots.contains(s.id))) {
        for (final o in s.options) {
          final d = CarKit.repair(
            CarDesign(parts: {'body': body.id, s.id: o.id}),
          );
          if (d.parts[s.id] != o.id) continue;
          final json = _file(d);
          _check(json, '${body.id} ${s.id}.${o.id}');
          kinds.addAll([for (final l in _lights(json)) l['kind'] as String]);
        }
      }
      expect(
        kinds,
        containsAll([
          'head',
          'tail',
          'brake',
          'reverse',
          'indicator',
          'fog',
          'roof',
          'sign',
          'beacon',
          'underglow',
        ]),
      );
    }, timeout: const Timeout.factor(20));
  }

  test('a slot that brings a lamp is one this checks', () {
    // (On one body: which lamps a slot brings is the slot's own.)
    Set<String> lamps(CarDesign d) => {
      for (final l in buildCarModel(d).lightsData)
        if (!_inside.contains(l['kind'])) l['node']! as String,
    };
    final plain = CarKit.repair(const CarDesign(parts: {'body': 'hotHatch'}));
    final had = lamps(plain);
    final missed = <String>{};
    for (final s in CarKit.slots) {
      if (_slots.contains(s.id) || s.id == 'body') continue;
      for (final o in s.options) {
        final d = CarKit.repair(plain.withPart(s.id, o.id));
        if (d.parts[s.id] != o.id) continue;
        // (A lamp moved onto another panel keeps its first three names.)
        String own(String n) => n.split('.').take(3).join('.');
        final more = {for (final n in lamps(d)) own(n)}
            .difference({for (final n in had) own(n)});
        if (more.isNotEmpty) missed.add('${s.id}.${o.id}: $more');
      }
    }
    expect(missed, isEmpty);
  }, timeout: const Timeout.factor(20));

  test('raked glass, high beam, yellow and smoked covers, a wreck', () {
    CarDesign car(Map<String, String> p) => CarKit.repair(CarDesign(parts: p));
    Map head(CarDesign d) =>
        _lights(_file(d)).firstWhere((l) => l['node'] == 'light.head.left');
    // The Gullwing's lamp faces 19 degrees up; its beam does not.
    final g = head(car({'body': 'gullwingCoupe'}));
    expect((g['direction'] as List)[1], greaterThan(0.2));
    expect(((g['beam'] as Map)['direction'] as List)[1], lessThan(0));
    expect(
      (g['highBeam'] as Map)['range'],
      greaterThan((g['beam'] as Map)['range'] as num),
    );
    num strength(String c) =>
        (head(car({'body': 'hotHatch', 'lightCovers': c}))['beam']
                as Map)['strength']
            as num;
    expect(strength('smoked'), lessThan(strength('none')));
    expect(
      (head(car({'body': 'hotHatch', 'lightCovers': 'yellow'}))['beam']
          as Map)['colour'],
      '#FFE07A',
    );
    // Exported as it is, a wrecked lamp: dark, no beam.
    final d = car({'body': 'hotHatch'});
    final part = damagePartsFor(d).firstWhere((p) => p.id == 'headlight.left');
    final wreck = _lights(
      _file(damagePart(d, part.id, DamageStage.wrecked), damage: false),
    );
    for (final l in wreck.where((l) => '${l['node']}'.contains('head.left'))) {
      expect(l['litNode'], isNull);
      expect(l['beam'], isNull, reason: '${l['node']}');
      expect(l['highBeam'], isNull);
    }
  });
}
