// Leftovers of the built-cast run: a top that cannot show a print keeps it
// for the next one that can, a word keeps the chest picture it covered, and
// a jacket's colourway leaves the top's own accent alone.
import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/catalog_wear.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/render.dart' show Framing, shotOf;
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show pumpCreator;

void main() {
  main2();
  test('knit, crop tee, knit again: the knit keeps its print', () {
    final knit = junoDesign.copyWith(top: 'knit_crewneck_chunky');
    final start = withPrints(
      knit,
      print: 'knit_dragon_crest',
      backPrint: null,
      allOver: allOverIds.first,
      treatment: null,
    );
    final crop = withTop(start, 'top_crop_tee');
    expect(crop.print, isNull);
    expect(crop.allOver, isNull);
    final back = withTop(crop, 'knit_crewneck_chunky');
    expect(back.print, 'knit_dragon_crest');
    expect(back.allOver, allOverIds.first);
    expect(back.kept, isEmpty);
    expect(back.toJson(), start.toJson());
    // And it survives a save.
    expect(
      withTop(CharacterDesign.fromJson(crop.toJson()), start.top).print,
      'knit_dragon_crest',
    );
  });

  test('a word over a chest picture, then no word: the picture is back', () {
    final tee = junoDesign.copyWith(top: 'tee_boxy_oversized');
    final pic = withField(tee, 'print', printArtIds.first);
    final word = withWord(pic, 'KEI');
    expect(wordOf(word.print), 'KEI');
    final other = withWord(word, 'ALL CITY');
    expect(other.kept['print'], printArtIds.first);
    final none = withoutWord(other);
    expect(none.print, printArtIds.first);
    expect(none.toJson(), pic.toJson());
    // No picture under the word: nothing comes back; no word: no change.
    expect(withoutWord(withWord(tee, 'KEI')).print, isNull);
    expect(withoutWord(pic).print, printArtIds.first);
  });

  testWidgets('the jacket colourways leave the top\'s own accent', (
    tester,
  ) async {
    await pumpCreator(tester);
    final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));
    const cream = 0xFFF1E6CF;
    final d = junoDesign.copyWith(
      top: 'tee_boxy_oversized',
      outer: 'jacket_windbreaker_colourblock',
      colors: {...junoDesign.colors, 'top:accent': cream},
    );
    expect(d.validate(), isEmpty);
    home.ctl.load(d);
    final clothes = categories.indexWhere((c) => c.id == 'clothes');
    home.goCategory(
      clothes,
      subIndex: categories[clothes].subs.indexWhere((s) => s.label == 'Jacket'),
    );
    await tester.pump();
    ChoiceRow way() => home.nav.rows().whereType<ChoiceRow>().firstWhere(
      (r) => r.id == 'colourway:jacket_windbreaker_colourblock',
    );
    final labels = [for (final c in way().choices) c.label];
    final rwb = labels.indexOf('Red, white and blue');
    expect(rwb, greaterThan(0));
    way().choices[rwb].pick();
    await tester.pump();
    var now = home.ctl.design;
    expect(now.colors['top:accent'], cream);
    expect(now.colorsIn(ColorScope.top)['accent'], cream);
    expect(now.colorsIn(ColorScope.outer)['accent'], 0xFF2F5FC4);
    way().choices[0].pick();
    await tester.pump();
    now = home.ctl.design;
    expect(now.colors['top:accent'], cream);
    expect(now.validate(), isEmpty);
  });
}

void main2() {
  test('the Rings page frames both hands, face on', () {
    for (final d in facetBaseDesigns) {
      final s = d.toSpec();
      final shot = shotOf(s, Framing.hands);
      // Face on (a side view hides the far hand), and wide enough for the
      // hands hanging either side of the body.
      expect(shot.yaw.abs(), lessThan(0.5), reason: d.name);
      final reach = s.shoulderX + (s.upperArm + s.foreArm) * 0.4;
      expect(shot.span / 2, greaterThan(reach), reason: d.name);
    }
  });
}
