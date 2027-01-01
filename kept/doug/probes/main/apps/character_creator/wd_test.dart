import 'package:car_kit/car_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('x', () {
  print('MON: ${[for (final t in MonsterKit.types.entries) '${t.key}=${t.value.presets.length}']}');
  final h = CarKit.shuffle(CarKit.presets[0], null, 0), t = CarKit.shuffle(CarKit.presets[1], null, 10);
  print('H: ${h.parts}');
  print('T: ${t.parts}');
  for (final f in PipeFinish.values) { final m = buildCarModel(t.withPart('pipeFinish', f.name)); print('T ${f.name}: ${[for (final p in m.pieces) if (p.name.contains('xhaust') || p.name.contains('pipe')) p.name]}'); }
  for (final s in ['trimStyle','twoTone','finish2']) print('S $s ${[for (final o in CarKit.slot(s)!.options) o.id]}');
});
