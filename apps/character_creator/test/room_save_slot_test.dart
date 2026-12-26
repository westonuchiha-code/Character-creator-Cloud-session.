import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import 'name_answer.dart';

/// Which save the room is goes with undo and redo, and Randomise is a
/// new room: saving never writes over a save it is not.
void main() {
  test('undo and redo keep the save each step was', () {
    final c = RoomController(bedroomSample)..savedId = 'mine';
    c.rename('Mine');
    expect(c.savedId, 'mine');
    c
      ..set(livingRoomSample)
      ..startSlot();
    expect(c.savedId, isNull);
    c.undo();
    expect((c.design.name, c.savedId), ('Mine', 'mine'));
    c.undo();
    expect(c.savedId, 'mine');
    c
      ..redo()
      ..redo();
    expect(c.savedId, isNull);
    // (Saved now: every step of this room is that save.)
    c
      ..rename('Two')
      ..savedId = 'two'
      ..undo();
    expect(c.savedId, 'two');
  });

  testWidgets('Randomise, then save: the saved room is kept', (tester) async {
    final make = ReadyRooms.make;
    addTearDown(() {
      ReadyRooms.make = make;
      ReadyRooms.forget();
    });
    ReadyRooms.make = (_) => [bedroomSample];
    ReadyRooms.forget();
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_slot');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final lib = RoomLibrary(services.storage);
    final mine = repairRoom(const RoomDesign(name: 'Mine', width: 8, depth: 8));
    await tester.runAsync(() => lib.save(mine, id: 'mine'));
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            startSubject: SubjectKind.rooms,
            roomController: RoomController(mine),
            roomLibrary: lib,
          ),
        ),
      ),
    );
    await answerName(tester, '', ask: false);
    final r = tester.state<RoomHomeState>(find.byType(RoomHome));
    r.s.savedId = 'mine';

    r.openMenu();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Randomise everything').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(r.ctl.design.name, isNot('Mine'));
    expect(r.s.savedId, isNull, reason: 'a new room');

    unawaited(r.save());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await answerName(tester, 'Another');
    await settleSave(tester, () => lib.items.length == 2);
    expect(lib.items.map(lib.idOf), contains('mine'));
    expect(
      jsonEncode(lib.items.firstWhere((d) => lib.idOf(d) == 'mine').toJson()),
      jsonEncode(mine.toJson()),
    );
    expect(tester.takeException(), isNull);
  });
}
