// My saves with a controller: the bumpers flip the tabs with the cursor
// on the new tab's first save, seen, and X deletes that one.
import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/saves.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  testWidgets('X deletes the save the cursor is on after a flip', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('saves_flip');
    addTearDown(() => dir.deleteSync(recursive: true));
    final storage = AppStorage(dir);
    final chars = CharacterLibrary(storage), rides = RideLibrary(storage);
    await tester.runAsync(() async {
      await chars.load();
      await rides.load();
      await chars.save(junoDesign.copyWith(name: 'Mine'));
      await rides.save(RideController().design.copyWith(name: 'Board'));
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(
              showDialog<void>(
                context: context,
                builder: (_) => SavesDialog(
                  characters: chars,
                  rides: rides,
                  pad: PadKind.xbox,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    Future<void> pump() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await tester.tap(find.text('open'));
    await pump();
    for (final name in ['Board', 'Mine', 'Board']) {
      padScopes.last(name == 'Mine' ? PadButton.l1 : PadButton.r1);
      await pump();
      padScopes.last(PadButton.west);
      await pump();
      expect(find.text('DELETE "$name"?'), findsOneWidget);
      padScopes.last(PadButton.south);
      await pump();
      expect(find.text('DELETE "$name"?'), findsNothing, reason: 'Keep it');
    }
  });
}
