// A picture of the Room Creator's Buildings page at the TV's full screen
// (1920×1080): a street with a few buildings, one with a dome wing and a
// door linked to a room; DOWNS moves the cursor down the page.
//
//   flutter test tool/room_buildings_shot_test.dart --dart-define=OUT=build/rooms --dart-define=NAME=buildings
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
const name = String.fromEnvironment('NAME', defaultValue: 'buildings');
const downs = int.fromEnvironment('DOWNS', defaultValue: 0);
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

/// The area on show.
RoomDesign buildingsDemo() =>
    const RoomDesign(
      name: 'Buildings demo',
      width: 80,
      depth: 60,
      floor: 'phGrass',
      outdoor: true,
      streets: [
        RoomStreet(
          id: 'main',
          points: [(0, 40), (79, 40)],
          width: 7,
          walk: 2.5,
        ),
      ],
    ).copyWith(
      buildings: [
        BuildingType.shop.make('shop', 6, 18),
        BuildingType.house
            .make('house', 50, 16)
            .copyWith(
              rooms: {'door': 'Living room'},
              wings: const [
                BuildingWing(
                  side: WingSide.right,
                  part: AreaBuilding(
                    id: '',
                    x: 0,
                    z: 0,
                    width: 10,
                    depth: 10,
                    floors: 1,
                    form: BuildingForm.dome,
                    ground: GroundFloor.plain,
                  ),
                ),
              ],
            ),
      ],
    );

void main() {
  const screen = Size(1920, 1080);
  testWidgets(name, (tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_buildings_shot');
    final services = (await tester.runAsync(() async {
      await _fonts();
      return ShellServices.create(appConfig, root: dir);
    }))!;
    final ctl = RoomController(buildingsDemo());
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('s'),
        child: ShellApp(
          services: services,
          home: (_) => CreatorApp(
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: CharacterLibrary(services.storage)..loaded = true,
              startCategory: roomCategories.indexWhere(
                (c) => c.id == 'buildings',
              ),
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
    ctl.pickBuilding('house');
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
