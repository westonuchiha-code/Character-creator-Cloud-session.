import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../test/car_rows.dart';
void main() => test('x', () {
  final k = CarKit.shuffle(CarKit.presets[8], null, 81); print('K ${k.parts['script']} ${k.parts['signwriting']} ${k.parts['wrap']}');
  CarDesign ch(CarDesign d) => d.copyWith(colors: {...d.colors, 'lettering2': 0xFF12FE34});
  for (final p in [CarKit.presets[0], CarKit.presets[2], CarKit.presets[8]]) for (final s in ['script','signwriting']) for (final o in CarKit.slot(s)!.options) { final d = CarKit.repair(p.withPart('script','none').withPart('signwriting','none').withPart(s, o.id)); print('K ${p.name} $s ${o.id} ${carLook(ch(d)) != carLook(d)}'); }
});
