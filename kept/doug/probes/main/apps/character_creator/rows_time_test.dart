import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('t', (tester) async {
    final ctl = CreatorController();
    final ctx = TabCtx(ctl, FacetLook.ps1);
    final out = <(int, String, int)>[];
    for (final c in categories) {
      for (final s in c.subs) {
        s.rows(ctx);
        final w = Stopwatch()..start();
        var n = 0;
        for (var i = 0; i < 3; i++) { n = s.rows(ctx).fold(0, (a, r) => a + (r is ChoiceRow ? r.choices.length : 1)); }
        out.add((w.elapsedMicroseconds ~/ 3, '${c.id}/${s.label}', n));
      }
    }
    out.sort((a, b) => b.$1.compareTo(a.$1));
    for (final o in out.take(14)) print(o);
  });
}
