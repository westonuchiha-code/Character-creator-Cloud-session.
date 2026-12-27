// The lettering colour is offered on a book where some of it shows, and
// only there: every cover layout in every title stamp.
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void main() {
  test('the lettering colour is offered where it shows', () {
    final base = gameItemPresets.firstWhere((d) => d.family == 'book');
    final ch = ItemKit.channel('bookInk')!;
    final wrong = <String>[];
    for (final l in ItemKit.slot('bookLayout')!.options) {
      for (final s in ItemKit.slot('bookLetters')!.options) {
        final d = ItemKit.repair(
          base.copyWith(
            parts: {...base.parts, 'bookLayout': l.id, 'bookLetters': s.id},
            colors: {...base.colors, 'bookCover': 0xFF7A1F26},
          ),
        );
        List<int> covers(int ink) {
          final x = d.copyWith(colors: {...d.colors, 'bookInk': ink});
          return [
            for (final side in CoverSide.values)
              Object.hashAll(paintCover(x, side: side).px),
          ];
        }

        // (Pale inks and dark ones: only those that read are printed.)
        final shows =
            {
              for (final ink in [
                0xFFF4EFE2,
                0xFFB9FF36,
                0xFF1F3470,
                0xFF16401F,
              ])
                '${covers(ink)}',
            }.length >
            1;
        final offered = ch.when?.call(d) ?? true;
        if (shows != offered) wrong.add('${l.id}/${s.id}: shows $shows');
      }
    }
    expect(wrong, isEmpty);
  });
}
