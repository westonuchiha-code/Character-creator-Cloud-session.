import 'package:character_kit/facet.dart';
import 'package:room_kit/room_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => test('lists', () {
  final by = <String, List<String>>{};
  for (final o in roomObjects) {
    (by[o.group] ??= []).add(o.label);
  }
  print('OBJECTS ${roomObjects.length}');
  by.forEach((g, l) => print('[$g] ${l.join('; ')}'));
  for (final s in PartSlot.values) {
    if ([PartSlot.body, PartSlot.eyes].contains(s)) continue;
    print('{${s.name}} ${FacetParts.inSlot(s).map((p) => p.label).join('; ')}');
  }
});
