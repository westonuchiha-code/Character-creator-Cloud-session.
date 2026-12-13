import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

GameItemDesign _book([Map<String, String> parts = const {}]) => ItemKit.repair(
  GameItemDesign(
    name: 'Log',
    family: 'book',
    parts: {'bookType': 'notebook', ...parts},
  ),
);

void main() {
  test('pages go round JSON; older files without them still load', () {
    final d = _book().withPages(['Day one.', '', 'Day three:\nrain.']);
    final back = GameItemDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
    expect(back.pages, d.pages);
    expect(ItemKit.repair(back).pages, d.pages);
    final old = Map<String, Object?>.from(_book().toJson())..remove('pages');
    expect(GameItemDesign.fromJson(old).pages, isEmpty);
    // (No pages: none written.)
    expect(_book().toJson().containsKey('pages'), isFalse);
    // Junk in the list is a blank page, not a failure.
    final junk = {
      ..._book().toJson(),
      'pages': ['a', 3, null],
    };
    expect(GameItemDesign.fromJson(junk).pages, ['a', '', '']);
  });

  test('repair keeps a book\'s pages, cleaned; other items have none', () {
    final long = 'x' * (bookPageMax + 50);
    final d = ItemKit.repair(_book().withPages(['ok\u0007', long]));
    expect(d.pages, ['ok', 'x' * bookPageMax]);
    final potion = ItemKit.repair(const GameItemDesign(pages: ['not a book']));
    expect(potion.pages, isEmpty);
    expect(cleanPage('a\r\nb\n\n\n\nc'), 'a\nb\n\nc');
  });

  test('pages are set, put in and taken out', () {
    var d = withBookPage(_book(), 2, 'third');
    expect(d.pages, ['', '', 'third']);
    d = withPageInserted(d, 1);
    expect(d.pages, ['', '', '', 'third']);
    d = withBookPage(d, 0, 'first');
    d = withPageRemoved(d, 1);
    expect(d.pages, ['first', '', 'third']);
    // A blank page at the end stays (one was just added to write on).
    d = withPageInserted(d, 3);
    expect(ItemKit.repair(d).pages, hasLength(4));
    expect(withPageRemoved(d, 9).pages, d.pages);
  });

  test('the game data carries the pages', () {
    final d = withBookPage(_book(), 0, 'Hello');
    final j = itemGameJson(buildItemModel(d));
    expect(j['pageTexts'], ['Hello']);
    expect(itemGameJson(buildItemModel(_book()))['pageTexts'], isEmpty);
  });

  test('a page is paper in the book\'s colour, its text written on it', () {
    final blank = paintBookReaderPage(_book(), 0, left: true);
    final (w, h) = bookPageSize(_book());
    expect((blank.width, blank.height), (w, h));
    expect(blank.argb.every((c) => c >> 24 == 0xFF), isTrue);
    final d = withBookPage(_book(), 0, 'The quick brown fox jumps.');
    final written = paintBookReaderPage(d, 0, left: true);
    var inked = 0;
    for (var i = 0; i < written.argb.length; i++) {
      if (written.argb[i] != blank.argb[i]) inked++;
    }
    expect(inked, greaterThan(40));
    expect(written.cut, isFalse);
    // Too much for one page: cut, and said so.
    final full = withBookPage(_book(), 0, List.filled(80, 'words').join(' '));
    expect(paintBookReaderPage(full, 0, left: false).cut, isTrue);
    // Kana are written too.
    final kana = withBookPage(_book(), 0, 'まほうのくに');
    expect(paintBookReaderPage(kana, 0, left: true).argb, isNot(blank.argb));
  });

  test('spreads: two facing pages, a manga starting on the right', () {
    expect(bookPageCount(_book()), 2);
    expect(bookSpreadOf(_book(), 3), (2, 3));
    final manga = ItemKit.repair(
      const GameItemDesign(family: 'book', parts: {'bookType': 'manga'}),
    );
    expect(bookSpreadOf(manga, 0), (1, 0));
  });

  test('titles can be stamped: embossed, debossed, gilt, on a label', () {
    final slot = ItemKit.slot('bookLetters')!;
    expect(
      [for (final o in slot.options) o.id],
      ['ink', 'raised', 'pressed', 'foil', 'label'],
    );
    final metal = ItemKit.channel('bookMetal')!;
    expect(metal.when!(_book({'bookLetters': 'foil'})), isTrue);
    final pages = {
      for (final o in slot.options)
        o.id: buildItemModel(_book({'bookLetters': o.id})).page,
    };
    expect(pages['raised'], isNot(pages['ink']));
    expect(pages['pressed'], isNot(pages['raised']));
    expect(pages['foil'], isNot(pages['pressed']));
    expect(pages['label'], isNot(pages['ink']));
  });
}
