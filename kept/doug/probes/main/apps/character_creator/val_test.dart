import 'package:character_creator/src/controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
void main() { test('t', () {
  final d = CreatorController().design;
  for (final pass in [0, 1]) {
  var a = 0, b = 0, c = 0, e = 0, f = 0;
  final w = Stopwatch()..start();
  final slow = <(int, String)>[];
  for (final o in wardrobeOutfits) {
    w.reset(); final r = o.on(d); a += w.elapsedMicroseconds;
    w.reset(); r.validate(); final v = w.elapsedMicroseconds; b += v; slow.add((v, '${o.label} ${o.top} ${o.bottom} ${o.shoes}'));
    w.reset(); FacetParts.top(o.top)!.hasShape(d.body); c += w.elapsedMicroseconds;
    w.reset(); FacetParts.bottom(o.bottom)!.hasShape(d.body); e += w.elapsedMicroseconds;
    w.reset(); FacetParts.shoes(o.shoes)!.hasShape(d.body); f += w.elapsedMicroseconds;
  }
  slow.sort((x, y) => y.$1.compareTo(x.$1));
  print('PASS$pass on=$a validate=$b top=$c bottom=$e shoes=$f slow=${slow.take(4)}');
  }
}); }
