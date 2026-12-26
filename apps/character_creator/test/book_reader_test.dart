// The book reader: the controller turns pages, writes on them, puts pages
// in and takes them out, and closes it; every change is the creator's.
import 'package:character_creator/src/items/book_reader.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/text_entry.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

GameItemDesign _book(String type, List<String> pages) => ItemKit.repair(
  GameItemDesign(
    name: 'Log',
    family: 'book',
    parts: {'bookType': type},
    pages: pages,
  ),
);

Future<BookReaderState> _open(WidgetTester tester, ItemController c) async {
  tester.view.physicalSize = const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: Cc.theme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: const Key('open'),
              onPressed: () => openBookReader(context, c, pad: PadKind.xbox),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('open')));
  await tester.pumpAndSettle();
  return tester.state<BookReaderState>(find.byType(BookReader));
}

Future<void> _press(WidgetTester tester, BookReaderState r, PadButton b) async {
  // (What the reader's PadScope hands it.)
  final scope = tester.widget<PadScope>(
    find.descendant(
      of: find.byType(BookReader),
      matching: find.byType(PadScope),
    ),
  );
  if (!(scope.onButton?.call(b) ?? false)) {
    Navigator.of(tester.element(find.byType(BookReader))).maybePop();
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the d-pad and shoulders turn the pages', (tester) async {
    final c = ItemController(_book('notebook', ['a', 'b', 'c', 'd', 'e']));
    final r = await _open(tester, c);
    expect(r.page, 0);
    expect(r.count, 5);
    await _press(tester, r, PadButton.right);
    expect(r.page, 1);
    await _press(tester, r, PadButton.right);
    expect(r.page, 2, reason: 'past the spread: turned');
    await _press(tester, r, PadButton.r1);
    expect(r.page, 4);
    await _press(tester, r, PadButton.r1);
    expect(r.page, 4, reason: 'no page past the last');
    await _press(tester, r, PadButton.l1);
    expect(r.page, 2);
    await _press(tester, r, PadButton.up);
    expect(r.page, 0);
    expect(find.byKey(const Key('bookPageCaption')), findsOneWidget);
  });

  testWidgets('a manga reads right to left', (tester) async {
    final c = ItemController(_book('manga', ['1', '2', '3']));
    final r = await _open(tester, c);
    // Its first page is on the right: right on the d-pad goes back.
    await _press(tester, r, PadButton.left);
    expect(r.page, 1);
    await _press(tester, r, PadButton.right);
    expect(r.page, 0);
  });

  testWidgets('A writes on the page with the controller keyboard', (
    tester,
  ) async {
    final c = ItemController(_book('novel', const []));
    final r = await _open(tester, c);
    await _press(tester, r, PadButton.right);
    await _press(tester, r, PadButton.south);
    final kb = tester.state<PadKeyboardState>(find.byType(PadKeyboard));
    for (final ch in 'HI'.split('')) {
      kb.type(ch);
    }
    kb.done();
    await tester.pumpAndSettle();
    expect(c.design.pages, ['', 'Hi']);
    // One undo step.
    c.undo();
    expect(c.design.pages, isEmpty);
  });

  testWidgets('Y puts a page in, X takes it out, B closes', (tester) async {
    final c = ItemController(_book('notebook', ['one', 'two']));
    final r = await _open(tester, c);
    await _press(tester, r, PadButton.north);
    expect(c.design.pages, ['one', '', 'two']);
    expect(r.page, 1);
    await _press(tester, r, PadButton.right);
    await _press(tester, r, PadButton.west);
    expect(c.design.pages, ['one', '']);
    expect(r.page, 1, reason: 'kept on a page there is');
    await _press(tester, r, PadButton.east);
    expect(find.byType(BookReader), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pages turned fast are all drawn', (tester) async {
    final c = ItemController(
      _book('notebook', [for (var i = 0; i < 12; i++) 'page $i']),
    );
    final r = await _open(tester, c);
    // (Each picture is made outside the test's clock.)
    Future<void> drawn() async {
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
    }

    await drawn();
    expect(find.byType(RawImage), findsNWidgets(2));
    // (On again before the spread before it is drawn.)
    for (final p in [2, 4, 6, 8]) {
      r.go(p);
    }
    await drawn();
    expect(r.page, 8);
    expect(find.byType(RawImage), findsNWidgets(2), reason: 'both pages');
  });
}
