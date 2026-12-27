// A greyed-out choice says why in full, on the smallest panel too: its
// tile has room for two short lines only, and a finger or a controller
// has no tooltip.
import 'dart:io';

import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const why =
      'Too tall for the arches by 28 mm: needs more ride height or '
      'smaller wheels';
  for (final (name, size) in [
    ('phone', const Size(340, 300)),
    ('desktop', const Size(460, 600)),
  ]) {
    testWidgets('the reason is readable: $name', (tester) async {
      final nav = PanelNav()..page = 'p';
      addTearDown(nav.dispose);
      var picked = 0;
      List<PageRow> rows() => [
        ChoiceRow('Tyre', [
          for (var i = 0; i < 12; i++)
            Choice(
              'Tyre $i',
              selected: i == 0,
              pick: () => picked++,
              picture: () => const SizedBox(),
              blocked: i == 10 ? () => why : null,
            ),
        ]),
      ];
      nav.source = rows;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.fromSize(
                size: size,
                child: ListenableBuilder(
                  listenable: nav,
                  builder: (_, _) => RowPanel(
                    nav: nav,
                    rows: rows(),
                    showCursor: true,
                    compact: name == 'phone',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      nav.activate(tester.element(find.byType(RowPanel)), rows(), 0);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gridNote')), findsNothing);
      nav.pickCell(10);
      await tester.pumpAndSettle();
      expect(picked, 0);
      expect(nav.layer, isNotNull, reason: 'the grid stays');
      final said = find.descendant(
        of: find.byKey(const Key('gridNote')),
        matching: find.textContaining(why),
      );
      expect(said, findsOneWidget);
      final text = tester.widget<Text>(said);
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      final box = tester.getRect(find.byType(RowPanel));
      expect(box.contains(tester.getBottomRight(said)), isTrue);
      expect(tester.takeException(), isNull);
      nav.setCell(1);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gridNote')), findsNothing);
    });
  }

  testWidgets('long names are whole on a narrow panel', (tester) async {
    const long = 'Ladder rack over the cab roof';
    final nav = PanelNav()..page = 'p';
    addTearDown(nav.dispose);
    List<PageRow> rows() => [
      ChoiceRow('A much longer name for a row', [
        for (final (i, name) in ['Short', long].indexed)
          Choice(
            name,
            selected: i == 0,
            pick: () {},
            picture: () => const SizedBox(),
          ),
      ]),
    ];
    nav.source = rows;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 170,
              height: 300,
              child: ListenableBuilder(
                listenable: nav,
                builder: (_, _) => RowPanel(
                  nav: nav,
                  rows: rows(),
                  showCursor: true,
                  compact: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final name = tester.renderObject<RenderParagraph>(
      find.text('A much longer name for a row'),
    );
    expect(name.didExceedMaxLines, isFalse);
    expect(
      name.size.width,
      greaterThanOrEqualTo(name.getMaxIntrinsicWidth(99)),
    );
    nav.activate(tester.element(find.byType(RowPanel)), rows(), 0);
    nav.setCell(1);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('gridNote')),
        matching: find.text(long),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('long names are whole on a wide panel', (tester) async {
    const row = 'JRPG battle: enter, step out and flee';
    const long =
        'White pocket tee, black wide trousers, black embroidered '
        'bucket hat, white mask';
    final nav = PanelNav()..page = 'p';
    addTearDown(nav.dispose);
    List<PageRow> rows() => [
      ChoiceRow(row, [
        for (final (i, name) in ['Short', long].indexed)
          Choice(name, selected: i == 0, pick: () {}),
      ], grid: true),
    ];
    nav.source = rows;
    await tester.runAsync(() async {
      final font = FontLoader('Barlow');
      for (final w in ['600', '700']) {
        font.addFont(
          Future.value(
            ByteData.sublistView(
              File('assets/fonts/Barlow-$w.ttf').readAsBytesSync(),
            ),
          ),
        );
      }
      await font.load();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 440,
              height: 500,
              child: ListenableBuilder(
                listenable: nav,
                builder: (_, _) =>
                    RowPanel(nav: nav, rows: rows(), showCursor: true),
              ),
            ),
          ),
        ),
      ),
    );
    final name = tester.renderObject<RenderParagraph>(find.text(row));
    expect(name.didExceedMaxLines, isFalse);
    nav.activate(tester.element(find.byType(RowPanel)), rows(), 0);
    nav.setCell(1);
    await tester.pumpAndSettle();
    final title = tester.renderObject<RenderParagraph>(
      find.text(row.toUpperCase()),
    );
    expect(title.didExceedMaxLines, isFalse);
    expect(
      find.descendant(
        of: find.byKey(const Key('gridNote')),
        matching: find.text(long),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
