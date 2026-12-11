// Screenshots of the Room Creator at the TV's full screen (1920×1080):
// each tab with the living room loaded, the Objects grid open, Place
// with a lamp in hand over the table, the Start menu and the Load screen.
//
//   flutter test tool/room_shot_test.dart --dart-define=OUT=build/rooms
import 'dart:async';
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

void main() {
  const screen = Size(1920, 1080);
  int tab(String id) => roomCategories.indexWhere((c) => c.id == id);
  final shots = <(String, int, String)>[
    ('room_1_room', tab('room'), ''),
    ('room_2_openings', tab('openings'), ''),
    ('room_3_objects_grid', tab('objects'), 'grid'),
    ('room_4_place', tab('place'), 'place'),
    ('room_5_logic', tab('logic'), ''),
    ('room_6_menu', tab('room'), 'menu'),
    ('room_7_load', tab('room'), 'load'),
  ];
  for (final (name, c, step) in shots) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('room_shots');
      final services = (await tester.runAsync(() async {
        await _fonts();
        return ShellServices.create(appConfig, root: dir);
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('s'),
          child: ShellApp(
            services: services,
            home: (_) => CreatorApp(
              home: CreatorHome(
                sfx: Sfx(enabled: false),
                library: CharacterLibrary(services.storage)..loaded = true,
                startCategory: c,
                startSubject: SubjectKind.rooms,
                roomController: RoomController(livingRoomSample),
                roomLibrary: RoomLibrary(services.storage)
                  ..loaded = true
                  ..items.add(bedroomSample),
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
      await wait(200);
      switch (step) {
        case 'grid':
          r.handlePad(PadButton.down);
          await wait(4);
          r.handlePad(PadButton.south);
          await wait(120);
        case 'place':
          r.ctl
            ..cursorX = 6
            ..cursorZ = 5;
          r.ctl.hold('tableLamp');
          await wait(60);
        case 'menu':
          r.handlePad(PadButton.start);
          await wait(10);
          r.handlePad(PadButton.down);
          await wait(10);
        case 'load':
          unawaited(r.openLoad());
          await wait(120);
        default:
          r.handlePad(PadButton.down);
          await wait(30);
      }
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
}
