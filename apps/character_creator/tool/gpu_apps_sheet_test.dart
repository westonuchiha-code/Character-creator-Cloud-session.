// The creators' main 3D views drawn on the graphics card (engine3d's
// GpuRenderer): the real app at 1280×800 on a character, a car, a room,
// an item, a weapon and the Room Creator's big hall, as one review sheet.
// CLASSIC=true draws them with the Classic renderer instead (to compare).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gpu_apps_sheet_test.dart --dart-define=OUT=../../review/gpu/job3_apps.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment(
  'OUT',
  defaultValue: 'build/gpu/job3_apps.png',
);
const classic = bool.fromEnvironment('CLASSIC');
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: '/opt/flutter',
);

Future<void> _fonts() async {
  const mf = '$flutterRoot/bin/cache/artifacts/material_fonts';
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('MaterialIcons', ['$mf/MaterialIcons-Regular.otf']),
    ('Roboto', ['$mf/Roboto-Regular.ttf']),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      if (!File(f).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

/// Each picture: its label, the creator it opens on, and the room.
final _shots = <(String, SubjectKind, RoomDesign)>[
  ('Character', SubjectKind.character, livingRoomSample),
  ('Car', SubjectKind.cars, livingRoomSample),
  ('Room (living room)', SubjectKind.rooms, livingRoomSample),
  ('Item', SubjectKind.items, livingRoomSample),
  ('Weapon', SubjectKind.weapons, livingRoomSample),
  ('Room Creator: big hall', SubjectKind.rooms, bigHallSample),
];

void main() {
  final pictures = <(String, ui.Image)>[];
  const screen = Size(1280, 800);

  setUpAll(() async {
    if (classic) GpuRenderer.enabled = false;
  });

  for (final (label, subject, room) in _shots) {
    testWidgets(label, (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('gpu_apps');
      final services = (await tester.runAsync(() async {
        await _fonts();
        await GpuRenderer.prepare();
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
                startSubject: subject,
                roomController: RoomController(room),
              ),
            ),
          ),
        ),
      );
      for (var k = 0; k < 260; k++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 12)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      final b = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('s')),
      );
      final img = (await tester.runAsync(() => b.toImage(pixelRatio: 1)))!;
      pictures.add((label, img));
      // ignore: avoid_print
      print(
        '$label: card ${GpuRenderer.available && GpuRenderer.enabled} '
        '${GpuRenderer.unavailableReason ?? ''}',
      );
      if (!classic) {
        expect(
          GpuRenderer.available,
          isTrue,
          reason: '${GpuRenderer.unavailableReason}',
        );
      }
      await tester.pumpWidget(const SizedBox());
      dir.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  testWidgets('sheet', (tester) async {
    await tester.runAsync(() async {
      const cols = 2, cw = 640, ch = 400, top = 30;
      final rows = (pictures.length / cols).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          Rect.fromLTWH(0, 0, cols * cw + 0.0, rows * (ch + top) + 0.0),
          Paint()..color = const Color(0xFF101014),
        );
      for (final (k, (label, img)) in pictures.indexed) {
        final x = (k % cols) * cw + 0.0, y = (k ~/ cols) * (ch + top) + 0.0;
        c.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
          Rect.fromLTWH(x, y + top, cw + 0.0, ch + 0.0),
          Paint()..filterQuality = FilterQuality.medium,
        );
        final p =
            (ui.ParagraphBuilder(
                    ui.ParagraphStyle(fontFamily: 'Barlow', fontSize: 18),
                  )
                  ..pushStyle(ui.TextStyle(color: const Color(0xFFFFFFFF)))
                  ..addText(
                    '$label (${classic ? 'Classic' : 'graphics card'})',
                  ))
                .build()
              ..layout(const ui.ParagraphConstraints(width: 600));
        c.drawParagraph(p, Offset(x + 8, y + 5));
      }
      final sheet = await rec.endRecording().toImage(
        cols * cw,
        rows * (ch + top),
      );
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      File(out).parent.createSync(recursive: true);
      File(out).writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
