// The Load screen's chosen tab is in sight on a small screen: when it
// opens on its last tab ("My rooms") and as the bumpers flip through.
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/saves.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  for (final (name, size, pad) in const [
    ('phone', Size(390, 844), null),
    ('Retroid', Size(451, 393), PadKind.xbox),
  ]) {
    testWidgets('$name: the chosen tab is whole and in sight', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const labels = ['Ready-made', 'Apartments', 'Dungeons', 'My rooms'];
      await tester.pumpWidget(
        MaterialApp(
          home: LoadDialog<int>(
            title: 'LOAD',
            first: 3,
            pad: pad,
            tabs: [for (final l in labels) LoadTab(l, const [], empty: '-')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      void inSight(int i) {
        final strip = tester.getRect(
          find.ancestor(
            of: find.byKey(ValueKey('pickTab$i')),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        final tab = tester.getRect(find.byKey(ValueKey('pickTab$i')));
        expect(tab.left, greaterThanOrEqualTo(strip.left - 0.5));
        expect(tab.right, lessThanOrEqualTo(strip.right + 0.5));
      }

      inSight(3);
      final dialog = tester.state<LoadDialogState<int>>(
        find.byType(LoadDialog<int>),
      );
      for (final i in [0, 1, 2, 3]) {
        if (pad != null) {
          padScopes.last(PadButton.r1);
        } else {
          dialog.goTab(i);
        }
        await tester.pumpAndSettle();
        expect(dialog.tab, i);
        inSight(i);
      }
    });
  }
}
