// The Room Creator's own screen on the Room page, its Look tapped over
// to Realistic: a picture before and one after (and the design says so,
// and undo brings the normal look back).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/room_style_shot_test.dart --dart-define=OUT=/some/dir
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
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/room_style');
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
  testWidgets('the look, tapped', (tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_style_shot');
    final services = (await tester.runAsync(() async {
      await _fonts();
      await GpuRenderer.prepare();
      return ShellServices.create(appConfig, root: dir);
    }))!;
    final ctl = RoomController(farmKitchenRoom);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('s'),
        child: ShellApp(
          services: services,
          home: (_) => CreatorApp(
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: CharacterLibrary(services.storage)..loaded = true,
              startCategory: roomCategories.indexWhere((c) => c.id == 'room'),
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

    Future<void> picture(String name) async {
      await wait(160);
      final b = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('s')),
      );
      await tester.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    r.setInputMode(InputMode.touch);
    await picture('screen_normal');
    expect(ctl.design.realistic, isFalse);
    // (The right arrow of the Look row.)
    final row = tester.getCenter(find.text('Look'));
    await tester.tapAt(Offset(779, row.dy));
    await picture('screen_realistic');
    expect(ctl.design.realistic, isTrue);
    expect(ctl.design.copyWith(style: RoomStyle.normal), farmKitchenRoom);
    ctl.undo();
    expect(ctl.design, farmKitchenRoom);
    await tester.pumpWidget(const SizedBox());
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
