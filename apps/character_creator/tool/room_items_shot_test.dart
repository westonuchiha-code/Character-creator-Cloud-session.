// Sheets of Item Creator items in the Room Creator, on a desktop screen
// (1920×1080) and a phone (1080×2400 at 2.625): the Objects page's
// Items grid open (saved items with their pictures), and a room with
// items of different families placed (on a table, a desk and the floor),
// whole and close up.
//
//   flutter test tool/room_items_shot_test.dart \
//     --dart-define=OUT=../../review/rooms/item_import
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment(
  'OUT',
  defaultValue: '../../review/rooms/item_import',
);
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: '/opt/flutter',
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

/// One saved item of every ready family (its first and second
/// ready-made ones), named as they are.
List<GameItemDesign> _items() => [
  for (final f in itemFamilies)
    if (f.ready)
      for (final p in ItemKit.presetsOf(f.id).take(2)) ItemKit.repair(p),
];

/// [d]'s picture as the Item Creator saves it: rendered (renderImage).
Future<Uint8List> _thumb(GameItemDesign d) async {
  final v = await instantiateItem(buildItemModel(d));
  final r = GpuRenderer();
  final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)
    ..root.add(v.root);
  final img = await r.renderImage(
    scene,
    v.shot('full').camera(),
    const RenderOptions(fog: false),
    width: 160,
    height: 160,
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

/// A small shop room: a table and a desk with items on them, more on
/// the floor (one of each family; a turned one).
RoomDesign _room(List<GameItemDesign> items) {
  final c = RoomController(
    const RoomDesign(name: 'Item shop', width: 8, depth: 7),
  );
  void put(String type, int x, int z) {
    c
      ..cursorX = x
      ..cursorZ = z
      ..hold(type);
    expect(c.place(), isTrue, reason: type);
  }

  put('table', 1, 1);
  put('desk', 5, 1);
  final byFamily = <String, GameItemDesign>{};
  for (final d in items) {
    byFamily.putIfAbsent(d.family, () => d);
  }
  final spots = [
    (1, 1),
    (2, 1),
    (3, 1),
    (5, 1),
    (6, 1),
    (7, 1),
    (1, 3),
    (2, 3),
    (3, 3),
    (5, 3),
    (6, 3),
    (7, 3),
    (2, 5),
    (4, 5),
    (6, 5),
  ];
  var i = 0;
  for (final d in byFamily.values) {
    for (; i < spots.length; i++) {
      c
        ..cursorX = spots[i].$1
        ..cursorZ = spots[i].$2;
      if (!c.holdItem(d.toJson())) break;
      if (c.place()) break;
      c.drop();
    }
    i++;
  }
  return c.design;
}

void main() {
  final screens = <(String, Size, double)>[
    ('desktop', const Size(1920, 1080), 1),
    ('phone', const Size(1080, 2400), 2.625),
  ];
  for (final (screen, size, dpr) in screens) {
    for (final step in ['picker', 'room', 'close']) {
      testWidgets('$step $screen', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = dpr;
        addTearDown(tester.view.reset);
        final dir = Directory.systemTemp.createTempSync('room_item_shots');
        final items = _items();
        final services = (await tester.runAsync(() async {
          await _fonts();
          final s = await ShellServices.create(appConfig, root: dir);
          final lib = ItemLibrary(s.storage);
          await lib.load();
          for (final d in items.reversed) {
            await lib.save(d, thumb: await _thumb(d));
          }
          return s;
        }))!;
        final room = step == 'picker' ? null : _room(items);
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
                    (c) => c.id == (step == 'picker' ? 'objects' : 'place'),
                  ),
                  startSubject: SubjectKind.rooms,
                  roomController: RoomController(room),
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
        await wait(150);
        if (step == 'picker') {
          final nav = r.panelNav;
          for (var i = 0; i < 8; i++) {
            final rows = nav.rows();
            final at = nav.cursorIn(rows);
            if (at >= 0 && rowKey(rows[at]) == 'items') break;
            r.handlePad(PadButton.down);
            await wait(3);
          }
          r.handlePad(PadButton.south);
          await wait(120);
        } else {
          // (Closer, so the small things show.)
          // (The whole room, or low and close over the table and desk.)
          if (step == 'close') {
            r.cam.go('low');
            r.cam.zoom(2.2);
          }
          r.ctl
            ..cursorX = 4
            ..cursorZ = step == 'close' ? 2 : 3;
          r.ctl.moveCursor(0, 0);
          await wait(150);
        }
        final b = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('s')),
        );
        await tester.runAsync(() async {
          final img = await b.toImage(pixelRatio: dpr > 1 ? 1.5 : 1);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory(out).createSync(recursive: true);
          File('$out/${step}_$screen.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
        await tester.pumpWidget(const SizedBox());
        dir.deleteSync(recursive: true);
      }, timeout: const Timeout(Duration(minutes: 8)));
    }
  }
}
