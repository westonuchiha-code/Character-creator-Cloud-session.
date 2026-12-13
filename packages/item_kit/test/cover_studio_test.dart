import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

GameItemDesign _book(String type, Map<String, String> parts) => ItemKit.repair(
  GameItemDesign(
    name: 'Studio',
    family: 'book',
    text: 'Hollow Thunder Thistle',
    parts: {'bookType': type, ...parts},
  ),
);

void main() {
  final codes = [
    for (final l in classicLayouts) l.id,
    'panels',
    for (final l in coverLayouts) l.id,
  ];

  test('there are 11 Cover Studio layouts, all found by id', () {
    expect(coverLayouts, hasLength(11));
    for (final l in coverLayouts) {
      expect(coverLayoutOf(l.id), same(l));
    }
    expect(coverLayoutOf('panels'), isNull);
  });

  test('every layout code paints front, back and spine at both sizes', () {
    for (final type in ['novel', 'paperback', 'manga', 'notebook']) {
      for (final code in codes) {
        final d = _book(type, {'bookLayout': code});
        if (d.part('bookLayout', '') != code) continue; // Not for this type.
        final (cw, ch, sw) = coverTexels(BookDims(d));
        for (final clean in [false, true]) {
          final q = clean ? 2 : 1;
          for (final side in CoverSide.values) {
            final img = paintCover(d, side: side, clean: clean);
            final what = '$type $code $side clean=$clean';
            expect(img.px, hasLength(img.w * img.h), reason: what);
            if (side == CoverSide.spine) {
              expect(img.h, ch * q, reason: what);
              expect(img.w, greaterThan(0), reason: what);
            } else {
              expect((img.w, img.h), (cw * q, ch * q), reason: what);
            }
            final n = img.colours.length;
            // (At most a PS1 4-bit CLUT's 16: five tones of the cover's
            // material, the accent's, gilt's three, paper, the worn ones.)
            expect(
              n,
              inInclusiveRange(2, coverPaletteSize),
              reason: '$what: $n colours',
            );
            // Same design, same picture.
            final again = paintCover(d, side: side, clean: clean);
            expect(again.px, img.px, reason: what);
          }
        }
      }
    }
  });

  test('every lettering finish and material paints within the palette', () {
    for (final letters in ['ink', 'raised', 'pressed', 'foil', 'label']) {
      for (final mat in ['cloth', 'leather', 'paper', 'board', 'glossy']) {
        for (final layout in ['title_top_frame', 'label_pasted']) {
          final d = _book('novel', {
            'bookLetters': letters,
            'bookMaterial': mat,
            'bookLayout': layout,
          });
          final img = paintCover(d, clean: true);
          expect(img.colours.length, lessThanOrEqualTo(coverPaletteSize));
        }
      }
    }
  });

  test('the picture library: 24 small prints, each paints in every slot', () {
    expect(coverPrints.length, greaterThanOrEqualTo(24));
    expect({for (final p in coverPrints) p.id}, hasLength(coverPrints.length));
    final offered = {for (final o in ItemKit.slot('bookEmblem')!.options) o.id};
    for (final p in coverPrints) {
      expect(p.id, startsWith('pic_'));
      expect(coverPrintOf(p.id), same(p));
      expect(offered, contains(p.id));
      expect(p.w, lessThanOrEqualTo(25), reason: p.id);
      expect(p.h, lessThanOrEqualTo(25), reason: p.id);
      var key = 0;
      for (var y = 0; y < p.h; y++) {
        for (var x = 0; x < p.w; x++) {
          expect(p.at(x, y), inInclusiveRange(0, 3));
          if (p.at(x, y) == 1) key++;
        }
      }
      // (The key block reads alone: it is what gets stamped.)
      expect(key, greaterThan(40), reason: p.id);
      for (final (type, layout, letters) in [
        ('novel', 'emblem_center', 'ink'),
        ('novel', 'border_panel', 'foil'),
        ('notebook', 'emblem_center', 'pressed'),
        ('paperback', 'full_illustration', 'ink'),
        ('manga', 'masthead_top', 'ink'),
        ('picture', 'title_bottom_band', 'ink'),
      ]) {
        final d = _book(type, {
          'bookLayout': layout,
          'bookLetters': letters,
          'bookEmblem': p.id,
        });
        final plain = paintCover(d.withPart('bookEmblem', 'none'));
        for (final clean in [false, true]) {
          final img = paintCover(d, clean: clean);
          final what = '${p.id} $type $layout';
          expect(
            img.colours.length,
            lessThanOrEqualTo(coverPaletteSize),
            reason: what,
          );
          if (!clean && d.part('bookLayout') == layout) {
            expect(img.px, isNot(plain.px), reason: '$what shows the picture');
          }
        }
      }
    }
  });

  test('the new parts build and are reported', () {
    final d = _book('novel', {
      'bookObi': 'obi',
      'bookTabs': 'tabs',
      'bookSticker': 'price',
      'bookLabel': 'library',
      'bookTape': 'tape',
    });
    final m = buildItemModel(d);
    final names = {for (final p in m.pieces) p.name};
    expect(names, containsAll(['obi', 'tabs', 'sticker', 'label', 'tape']));
    final g = m.info.game;
    expect(g['obi'], isTrue);
    expect(g['indexTabs'], isTrue);
    expect(g['tape'], isTrue);
    expect(g['priceSticker'], matches(RegExp(r'^\$\d+\.\d\d$')));
    expect(g['libraryNumber'], matches(RegExp(r'^\d{3}\.\d$')));
    expect(m.clearBody, isNotNull); // The tape is clear.

    final plain = buildItemModel(_book('novel', {}));
    final none = {for (final p in plain.pieces) p.name};
    for (final n in ['obi', 'tabs', 'sticker', 'label', 'tape', 'jacket']) {
      expect(none, isNot(contains(n)), reason: 'books have no $n by default');
    }

    final jacket = buildItemModel(_book('novel', {'bookJacket': 'clear'}));
    expect({for (final p in jacket.pieces) p.name}, contains('jacket'));
    expect(jacket.clearBody, isNotNull);

    final lock = buildItemModel(_book('notebook', {'bookClosure': 'padlock'}));
    expect({for (final p in lock.pieces) p.name}, contains('padlock'));

    final rings = buildItemModel(_book('notebook', {'bookSpine': 'rings'}));
    final rn = {for (final p in rings.pieces) p.name};
    expect(rn, contains('rings'));
    expect(rn, isNot(contains('spine')));
  });
}
