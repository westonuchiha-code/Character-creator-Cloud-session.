// Screenshots of the Car Creator's pages (Car Creator step 11) on a
// desktop window (1280×800), the Retroid Pocket Classic (~451×393 dp)
// and a phone (390×844 dp): each page with its own camera (the bonnet
// open on Engine, the doors on Interior), option grids with their
// pictures, a blocked option's reason, and the night preview.
//
//   flutter test tool/car_shot_test.dart --dart-define=OUT=../../review/cars
//   (--dart-define=ONLY=retroid to take some)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/car_shots');
const only = String.fromEnvironment('ONLY');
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

int _cat(String id) => carCategories.indexWhere((c) => c.id == id);

/// A picture: its name, the category and page, and what is done first
/// ('grid': A on the [row]th row, 'night': the night preview on).
typedef _Shot = (String, String, int, String, int);

const _all = <_Shot>[
  ('body', 'body', 0, '', 0),
  ('wheels_grid', 'wheels', 0, 'grid', 0),
  ('fitment_grid', 'wheels', 1, 'grid', 1),
  ('paint_colourway', 'paint', 0, 'grid', 0),
  ('front', 'front', 0, '', 0),
  ('aero', 'aero', 1, '', 0),
  ('lights', 'lights', 0, '', 1),
  ('lights_night', 'lights', 1, 'night', 0),
  ('interior_seats', 'interior', 0, 'grid', 4),
  ('engine', 'engine', 0, '', 0),
  ('underside', 'engine', 1, '', 0),
  ('livery_plates', 'livery', 2, '', 0),
];

const _phone = {
  'body',
  'wheels_grid',
  'lights_night',
  'interior_seats',
  'engine',
};

/// A tuned car, so the pages have something to show.
final _tuned = CarKit.repair(
  CarKit.colorwaysFor('hotHatch')[1].applyTo(
    const CarDesign(
      name: 'Night Runner',
      parts: {
        'body': 'hotHatch',
        'rim': 'spoke5',
        'wheelSize': '13',
        'bumperF': 'lip',
        'fogLamps': 'roundYellow',
        'wing': 'ducktail',
        'skirts': 'plain',
        'underglow': 'full',
        'dashGlow': 'on',
        'livery': 'twinStripes',
        'number': 'roundel',
        'stickerQuarter': 'bolt',
      },
      texts: {'plate': 'KC-58', 'number': '21'},
    ),
  ),
);

void main() {
  for (final (screen, logical, dpr) in [
    ('desktop', const Size(1280, 800), 1.0),
    ('retroid', const Size(451, 393), 2.0),
    ('phone', const Size(390, 844), 2.0),
  ]) {
    for (final (name, catId, page, step, row) in _all) {
      if (screen == 'phone' && !_phone.contains(name)) continue;
      final file = 'app_${screen}_$name';
      if (only.isNotEmpty && !file.contains(only)) continue;
      testWidgets(file, (tester) async {
        tester.view.physicalSize = logical * dpr;
        tester.view.devicePixelRatio = dpr;
        addTearDown(tester.view.reset);
        final dir = Directory.systemTemp.createTempSync('car_shots');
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
                  startCategory: _cat(catId),
                  startSub: page,
                  startSubject: SubjectKind.cars,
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

        final car = tester.state<CarHomeState>(find.byType(CarHome));
        car.padKindOverride = PadKind.xbox;
        car.setInputMode(InputMode.pad);
        car.ctl.load(_tuned);
        if (step == 'night') car.setNight(true);
        await wait(250);
        for (var i = 0; i < row; i++) {
          car.handlePad(PadButton.down);
          await wait(2);
        }
        if (step == 'grid') {
          car.handlePad(PadButton.south);
          await wait(4);
          car.handlePad(PadButton.right);
          await wait(4);
          car.handlePad(PadButton.right);
        }
        await wait(step == 'grid' ? 500 : 250);
        final b = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('s')),
        );
        await tester.runAsync(() async {
          final img = await b.toImage(pixelRatio: dpr);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory(out).createSync(recursive: true);
          File('$out/$file.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
        await tester.pumpWidget(const SizedBox());
        dir.deleteSync(recursive: true);
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }
}
