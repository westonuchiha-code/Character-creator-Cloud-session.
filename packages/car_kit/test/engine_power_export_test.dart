// Every body's power, read back from its exported .glb: no two stock cars
// give the same, the sports cars the most and the truck the least for
// their weight, and a bigger engine is always more than the stock one.
import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show glbJson;

Map _data(String body, [Map<String, String> parts = const {}]) {
  final json = glbJson(
    exportCarGlb(
      buildCarModel(CarKit.repair(CarDesign(parts: {'body': body, ...parts}))),
    ),
  );
  return (json['extras']! as Map)['gameData'] as Map;
}

num _kw(Map g) => (g['engine'] as Map)['powerKw'] as num;

void main() {
  test('no two stock cars have the same power', () {
    final kw = <String, num>{}, perTonne = <String, double>{};
    for (final b in carBodies) {
      final g = _data(b.id);
      expect((g['engine'] as Map)['id'], 'stockThree', reason: b.id);
      kw[b.id] = _kw(g);
      perTonne[b.id] = _kw(g) / ((g['mass'] as Map)['kerbKg'] as num) * 1000;
      expect(
        _kw(_data(b.id, {'engine': 'turboThree'})),
        greaterThan(kw[b.id]!),
      );
    }
    // ignore: avoid_print
    print(perTonne.map((k, v) => MapEntry(k, v.toStringAsFixed(1))));
    expect(kw.values.toSet(), hasLength(carBodies.length));
    final order = perTonne.keys.toList()
      ..sort((a, b) => perTonne[b]!.compareTo(perTonne[a]!));
    expect(order.take(2).toSet(), {'roadster', 'gullwingCoupe'});
    expect(order.last, 'keiTruck');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
