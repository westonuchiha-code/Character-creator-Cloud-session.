import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('opts', () {
  for (final t in weaponTypesOf(WeaponKind.vape)) print('OPT ${t.id} "${t.label}"');
  for (final s in weaponSlotsOf(WeaponKind.vape)) print('OPT $s');
});
