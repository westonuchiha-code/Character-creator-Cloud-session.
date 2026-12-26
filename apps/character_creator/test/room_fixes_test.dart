import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/saves.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show FacetLook, junoDesign;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import 'name_answer.dart';

/// Room Creator faults found by the bug check, each with the case that
/// showed it.
void main() {
  final area = repairRoom(
    const RoomDesign(name: 'Area', width: 40, depth: 40, outdoor: true),
  );

  test('a thing bigger than the room goes in hand and says it does not '
      'fit', () {
    final c = RoomController(
      const RoomDesign(name: 'Cupboard', width: 6, depth: 6),
    );
    final big = [
      for (final t in roomObjects)
        if (t.footprint(0).$1 > 6 || t.footprint(0).$2 > 6) t,
    ];
    expect(big, isNotEmpty);
    for (final t in big) {
      c.hold(t.id);
      c
        ..moveCursor(1, 0)
        ..turn(1)
        ..moveCursor(0, -1);
      expect(c.check!.fits, isFalse, reason: t.id);
      c.drop();
    }
  });

  /// The Room Creator on [d], on page [page].
  Future<(RoomHomeState, RoomLibrary, ShellServices)> pump(
    WidgetTester tester,
    RoomDesign d, {
    String page = 'room',
    List<RoomDesign> saved = const [],
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_fixes');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final lib = RoomLibrary(services.storage);
    await tester.runAsync(() async {
      for (final r in saved) {
        await lib.save(r);
      }
    });
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            startSubject: SubjectKind.rooms,
            startCategory: roomCategories.indexWhere((c) => c.id == page),
            roomController: RoomController(d),
            roomLibrary: lib,
          ),
        ),
      ),
    );
    await answerName(tester, '', ask: false);
    return (tester.state<RoomHomeState>(find.byType(RoomHome)), lib, services);
  }

  /// [f]'s answer, pumping while it is made.
  Future<T> done<T>(WidgetTester tester, Future<T> f) async {
    T? v;
    var ready = false;
    unawaited(
      f.then((x) {
        v = x;
        ready = true;
      }),
    );
    for (var i = 0; i < 200 && !ready; i++) {
      await answerName(tester, '', ask: false);
    }
    expect(ready, isTrue);
    return v as T;
  }
}

class _NoContext extends Fake implements BuildContext {}

const _ps1 = FacetLook.ps1;

final _realMake = ReadyRooms.make;

/// One room, named after the isolate that made it.
List<RoomDesign> _whereMade(int _) => [
  RoomDesign(name: 'Made in ${Isolate.current.hashCode}', width: 8, depth: 8),
];
