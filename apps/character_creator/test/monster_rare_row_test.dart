// Rare colours in the Monster Creator: every kind whose ready-made
// monsters have rare looks offers them on its Colourway page, on any
// monster of the kind; picking one lays it over the monster as it is.
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  test('the rare looks of a kind are a row of its Colourway page', () {
    final c = MonsterController();
    final ctx = MonsterCtx(
      c,
      FacetLook.values.first,
      MonsterThumbs(MonsterFactory(), enabled: false),
    );
    ChoiceRow? row() => [
      for (final cat in monsterCategoriesOf(c.type))
        for (final p in cat.pages)
          if (p.label == 'Colourway') ...p.rows(ctx),
    ].whereType<ChoiceRow>().where((r) => r.id == 'rareColours').firstOrNull;

    var kinds = 0;
    for (final t in MonsterKit.types.values) {
      final looks = [
        for (final p in t.presets)
          for (final l in rareLooksOf(p)) (p.name, l),
      ];
      // (On its first monster, and on one that is not the look's own.)
      for (final d in {t.start, t.presets.last}) {
        c.load(d);
        final r = row();
        if (looks.isEmpty) {
          expect(r, isNull, reason: t.id);
          continue;
        }
        expect(
          [for (final ch in r!.choices) ch.label],
          [for (final (name, l) in looks) '$name: ${l.label}'],
          reason: t.id,
        );
        for (final (i, (name, l)) in looks.indexed) {
          c.load(d);
          row()!.choices[i].pick();
          final now = c.design;
          expect(MonsterKit.validate(now), isEmpty, reason: '$name ${l.id}');
          expect(now.name, d.name);
          expect(
            row()!.choices[i].selected,
            isTrue,
            reason: '${d.name} in $name: ${l.label}',
          );
        }
      }
      if (looks.isNotEmpty) kinds++;
    }
    expect(kinds, greaterThan(0));
  });

  test('a ready-made monster\'s rare files, as the creator saves them', () {
    final d = monsterPreset('Fire Cat')!;
    expect(monsterHasRare(d), rareLooksOf(d).isNotEmpty);
    final files = monsterRareJob((
      d.toJson(),
      FacetLook.clean.index,
      'Fire Cat',
    ));
    if (!monsterHasRare(d)) return expect(files, isEmpty);
    expect(files, contains('Fire Cat.rare.json'));
    for (final l in rareLooksOf(d)) {
      expect(files, contains('Fire Cat.rare_${l.id}.png'));
    }
    final as = monsterRareAs(files, 'Fire Cat', 'abc');
    expect(as.keys, {for (final f in files.keys) 'abc${f.substring(8)}'});
    // (One with no rare looks has no files.)
    final plain = MonsterKit.types.values
        .expand((t) => t.presets)
        .where((p) => rareLooksOf(p).isEmpty)
        .firstOrNull;
    if (plain != null) {
      expect(
        monsterRareJob((plain.toJson(), FacetLook.clean.index, 'x')),
        isEmpty,
      );
    }
  });
}
