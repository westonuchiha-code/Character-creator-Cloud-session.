import 'dart:io';
import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
Map<String, String> _goesWith(CarOption o) {
  final out = <String, String>{};
  void add(String slot, String id) {
    out[slot] = id;
    final n = CarKit.slot(slot)!.option(id)!;
    n.requires.forEach(add);
    n.requiresAny.forEach((s, ids) => add(s, ids.first));
  }
  o.requires.forEach(add);
  o.requiresAny.forEach((s, ids) => add(s, ids.first));
  return out;
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('six', () async {
    final view = int.tryParse(Platform.environment['VIEW'] ?? '');
    final onlyN = Platform.environment['ONLY6'];
    for (final (b, s, o, n) in const [
      ('tallWagon', 'exhaust', 'takeyariZigzag', 'exhaust'),
      ('kei4x4', 'exhaust', 'takeyariOrgan', 'exhaust'),
      ('hotHatch', 'exhaust', 'takeyariOrgan', 'exhaust'),
      ('retroCoupe', 'overfenders', 'rivetedSlim', 'flare.front.left'),
      ('gullwingCoupe', 'bullets', 'stray', ''),
      ('gullwingCoupe', 'bullets', 'raked', ''),
    ]) {
      final name = '$b.$o';
      if (onlyN != null && onlyN != name) continue;
      final opt = CarKit.slot(s)!.option(o)!;
      final car = await buildCar(CarKit.repair(CarDesign(parts: {'body': b, ..._goesWith(opt), s: o})));
      final scene = Scene(sky: 0xFF000000)..root.add(car.root);
      car.pose = CarPose.shut;
      final sub = n == '' ? car.root : car.root.byName()[n]!;
      final vs = flushViews(pitches: n == '' ? const [-0.45, 0.15] : const [-0.25, 0.1], turns: 8);
      final r = flushCheck(name, scene, subject: sub, views: view == null ? vs : [vs[view]]);
      print('SIX $name ${r.wrongPx} ${r.covered}');
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
