// The Openings page's rows for a window's look: each of the five picked,
// its cloth, night and boards, in every window style, and back to the
// style's own glass; all of it in the design's file.
import 'dart:convert';

import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  for (final style in [
    null,
    for (final s in openingStyles)
      if (s.kind == OpeningKind.window) s.id,
  ]) {
    test('a window takes the five looks (${style ?? 'plain'})', () {
      final c = RoomController(
        RoomDesign(
          name: 'Windows',
          width: 12,
          depth: 10,
          openings: [
            RoomOpening(
              id: 'w',
              kind: OpeningKind.window,
              wall: RoomWall.back,
              at: 3,
              width: openingStyle(style)?.cells ?? 3,
              style: style,
            ),
            const RoomOpening(
              id: 'd',
              kind: OpeningKind.door,
              wall: RoomWall.left,
              at: 3,
            ),
          ],
        ),
      );
      List<PageRow> rows() => roomCategories
          .firstWhere((t) => t.id == 'openings')
          .rows(RoomCtx(c, onHold: (_) {}));
      T row<T extends PageRow>(String id) =>
          rows().firstWhere((r) => r.id == id) as T;
      bool has(String id) => rows().any((r) => r.id == id);
      InsideWindow? pane() =>
          c.design.openings.firstWhere((o) => o.id == 'w').pane;
      void saved() => expect(
        RoomDesign.fromJson(jsonDecode(jsonEncode(c.design.toJson()))),
        c.design,
      );

      // (Its own glass until one is picked; a door has no such row.)
      expect(pane(), isNull);
      expect(has('pane:d'), isFalse);
      expect(has('paneNight:w'), isFalse);
      expect(row<ChoiceRow>('pane:w').choices.first.selected, isTrue);
      for (final k in WindowLook.values) {
        row<ChoiceRow>('pane:w').choices
            .firstWhere((x) => x.label == k.label)
            .pick();
        expect(pane()!.look, k);
        expect(
          row<ChoiceRow>('pane:w').choices
              .where((x) => x.selected)
              .map((x) => x.label),
          [k.label],
        );
        // (Only cloth has a colour to pick.)
        expect(
          has('paneCloth:w'),
          k == WindowLook.curtains || k == WindowLook.blinds,
        );
        saved();
      }
      row<ChoiceRow>('pane:w').choices
          .firstWhere((x) => x.label == WindowLook.curtains.label)
          .pick();
      row<ColourRow>('paneCloth:w').onPick(0xFF3E6A6E);
      row<SwitchRow>('paneNight:w').onChanged(true);
      row<SwitchRow>('paneBoards:w').onChanged(true);
      expect(
        pane(),
        const InsideWindow(
          WindowLook.curtains,
          cloth: 0xFF3E6A6E,
          night: true,
          boards: true,
        ),
      );
      saved();
      // (Another look keeps the rest.)
      row<ChoiceRow>('pane:w').choices
          .firstWhere((x) => x.label == WindowLook.dirty.label)
          .pick();
      expect((pane()!.night, pane()!.boards), (true, true));
      row<ChoiceRow>('pane:w').choices.first.pick();
      expect(pane(), isNull);
      expect(has('paneBoards:w'), isFalse);
      saved();
    });
  }
}
