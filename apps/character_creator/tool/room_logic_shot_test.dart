// A picture of the Room Creator's Logic page at the TV's full screen
// (1920×1080): a room with a wall switch linked to a floor lamp, a key
// linked to a locked chest (a crate) with things in it, a note and a lever
// that opens a locked door; the chest picked, its links as arcs.
//
//   flutter test tool/room_logic_shot_test.dart --dart-define=OUT=build/rooms --dart-define=NAME=logic
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/rooms');
const name = String.fromEnvironment('NAME', defaultValue: 'logic');
const pickId = String.fromEnvironment('PICK', defaultValue: 'crate1');
const downs = int.fromEnvironment('DOWNS', defaultValue: 1);
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: 'C:/src/flutter-3.50.1',
);

Future<void> _fonts() async {
  final icons =
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf';
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('MaterialIcons', [icons]),
    (
      'Roboto',
      ['$flutterRoot/bin/cache/artifacts/material_fonts/roboto-regular.ttf'],
    ),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      if (!File(f).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

/// The room on show.
RoomDesign logicDemo() {
  var d = const RoomDesign(
    name: 'Logic demo',
    width: 10,
    depth: 8,
    floor: 'oak',
    walls: 'cream',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 3,
      ),
    ],
  );
  for (final (type, x, z, turn) in const [
    ('floorLamp', 7, 1, 0),
    ('lgSwitch', 4, 0, 0),
    ('crate', 7, 5, 0),
    ('table', 3, 4, 0),
    ('lgKey', 3, 4, 0),
    ('lgNote', 4, 5, 0),
    ('lgLever', 1, 1, 0),
    ('armchair', 5, 1, 0),
  ]) {
    d = placeObject(d, type, x, z, turn).$1!;
  }
  d = toggleLink(d, 'lgSwitch1', 'floorLamp1').$1!;
  d = toggleLink(d, 'lgKey1', 'crate1').$1!;
  d = toggleLink(d, 'lgLever1', 'door1').$1!;
  d = setLinkAction(d, 'lgLever1', 'door1', 'open');
  d = withValue(d, 'crate1', 'locked');
  d = withValue(d, 'door1', 'locked');
  d = addItem(d, 'crate1', RoomItem.named('Coins', 25)).$1!;
  d = addItem(d, 'crate1', RoomItem.named('Spray can', 2)).$1!;
  d = addItem(d, 'crate1', RoomItem.named('Floppy disk')).$1!;
  d = setText(d, 'lgNote1', 'The key is on the table. Shh!');
  return d;
}

void main() {
  const screen = Size(1920, 1080);
  testWidgets(name, (tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_logic_shot');
    final services = (await tester.runAsync(() async {
      await _fonts();
      return ShellServices.create(appConfig, root: dir);
    }))!;
    final ctl = RoomController(logicDemo());
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('s'),
        child: ShellApp(
          services: services,
          home: (_) => CreatorApp(
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: CharacterLibrary(services.storage)..loaded = true,
              startCategory: roomCategories.indexWhere((c) => c.id == 'logic'),
              startSubject: SubjectKind.rooms,
              roomController: ctl,
              roomLibrary: RoomLibrary(services.storage)..loaded = true,
            ),
          ),
        ),
      ),
    );
    final r = tester.state<RoomHomeState>(find.byType(RoomHome));
    Future<void> wait(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 12)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    r.padKindOverride = PadKind.xbox;
    r.setInputMode(InputMode.pad);
    ctl.pickThing(pickId);
    await wait(200);
    for (var i = 0; i < downs; i++) {
      r.handlePad(PadButton.down);
      await wait(4);
    }
    await wait(30);
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('s')),
    );
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
