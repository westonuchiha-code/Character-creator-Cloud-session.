// Screenshots of each creator's triangle readout: under and over its
// budget on the TV (1920×1080), and over it on a phone and the Retroid.
//
//   flutter test tool/triangle_shot_test.dart \
//     --dart-define=OUT=../../review/triangles --dart-define=FLUTTER_ROOT=...
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' show gameItemPresets;
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart' show vehiclePresets;

const out = String.fromEnvironment('OUT', defaultValue: 'build/triangles');
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: 'C:/src/flutter-3.50.1',
);

Future<void> _fonts() async {
  final icons =
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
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

/// Puts [over] (or the under-budget pick) on the creator's stage.
void _load(Object input, SubjectKind subject, bool over) {
  switch (input) {
    case CreatorHomeState h:
      // (A lean random character; Juno as she starts.)
      h.ctl.load(over ? CharacterDesign.random(9) : junoDesign);
    case WeaponHomeState h:
      h.ctl.load(WeaponDesign(over ? 'giantFork' : 'kopis', ''));
    case ItemHomeState h:
      h.ctl.load(
        gameItemPresets.firstWhere(
          (d) => d.name == (over ? 'Party 12-Pack' : 'Hardcover Novel'),
        ),
      );
    case RoomHomeState h:
      h.ctl.load(over ? funParkSample : startRoom);
    case VehicleHomeState h:
      h.ctl.load(
        vehiclePresets.firstWhere(
          (v) => v.name == (over ? 'Hover Hopper' : 'Pond Runner'),
        ),
      );
    // (Rides: every skateboard is over; the one it starts with.)
  }
}

void main() {
  const tv = Size(1920, 1080), phone = Size(412, 892), retroid = Size(450, 390);
  final shots = <(String, SubjectKind, Size, bool)>[
    for (final (n, s) in [
      ('character', SubjectKind.character),
      ('weapon', SubjectKind.weapons),
      ('item', SubjectKind.items),
      ('room', SubjectKind.rooms),
      ('ride', SubjectKind.rides),
      ('vehicle', SubjectKind.vehicles),
    ]) ...[
      if (s != SubjectKind.rides) ('${n}_tv_under', s, tv, false),
      ('${n}_tv_over', s, tv, true),
      ('${n}_phone', s, phone, true),
      ('${n}_retroid', s, retroid, true),
    ],
  ];
  for (final (name, subject, screen, over) in shots) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('creator_triangles');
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
                startSubject: subject,
              ),
            ),
          ),
        ),
      );
      Future<void> wait(int n) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      await wait(20);
      final input = switch (subject) {
        SubjectKind.rides => tester.state(find.byType(RideHome)),
        SubjectKind.weapons => tester.state(find.byType(WeaponHome)),
        SubjectKind.rooms => tester.state(find.byType(RoomHome)),
        SubjectKind.vehicles => tester.state(find.byType(VehicleHome)),
        SubjectKind.items => tester.state(find.byType(ItemHome)),
        _ => tester.state(find.byType(CreatorHome)),
      };
      _load(input, subject, over);
      await wait(400);
      final readout = find.byKey(const Key('triangleReadout'));
      expect(readout, findsOneWidget);
      final text = tester.widget<Text>(
        find.descendant(of: readout, matching: find.byType(Text)),
      );
      // ignore: avoid_print
      print('$name: ${text.data}');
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
