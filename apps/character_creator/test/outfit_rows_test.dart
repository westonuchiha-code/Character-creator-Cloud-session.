import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart' show FacetLook, junoDesign;
import 'package:flutter_test/flutter_test.dart';

/// The outfit pages are drawn again on every press: working out which
/// looks the character can wear (each one's triangles counted, over half
/// a second) is done once for a character, not at every press.
void main() {
  test('the Outfits pages answer every press at once', () {
    final ctl = CreatorController();
    final ctx = TabCtx(ctl, FacetLook.ps1);
    final pages = categories.firstWhere((c) => c.id == 'outfits').subs;
    for (final page in pages) {
      final first = page.rows(ctx).whereType<ChoiceRow>().single;
      final w = Stopwatch()..start();
      for (var i = 0; i < 40; i++) {
        page.rows(ctx);
      }
      expect(w.elapsedMilliseconds, lessThan(1500), reason: page.label);

      // A change is still seen: the look picked is the one worn.
      first.choices.last.pick();
      final after = page.rows(ctx).whereType<ChoiceRow>().single;
      expect(after.choices.last.selected, isTrue, reason: page.label);
      ctl.undo();
      final back = page.rows(ctx).whereType<ChoiceRow>().single;
      expect(back.at, first.at);
    }
    expect(ctl.design.toJson()['top'], junoDesign.toJson()['top']);
  });
}
