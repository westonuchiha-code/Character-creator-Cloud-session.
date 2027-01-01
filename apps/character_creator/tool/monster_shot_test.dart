// Screenshots of the Monster Creator's pages on a desktop window
// (1280×800), the Retroid Pocket Classic (~451×393 dp) and a phone
// (390×844 dp): each page with its own camera, option grids with their
// pictures, and a move playing.
//
//   flutter test tool/monster_shot_test.dart --dart-define=OUT=../../review/monsters/spider
//   (--dart-define=ONLY=retroid to take some; --dart-define=TYPE=bat for
//   the bat's pages: OUT=../../review/monsters/bat; TYPE=rat for the
//   rat's: OUT=../../review/monsters/rat; TYPE=slime for the slime's:
//   OUT=../../review/monsters/slime/app; TYPE=fairy for the fairy's)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pad_input/pad_input.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/monster_shots');
const only = String.fromEnvironment('ONLY');
const type = String.fromEnvironment('TYPE', defaultValue: 'spider');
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

int _cat(String id) => (switch (type) {
  'bat' => batCategories,
  'rat' => ratCategories,
  'slime' => slimeCategories,
  'fairy' => fairyCategories,
  _ => monsterCategories,
}).indexWhere((c) => c.id == id);

/// A picture: its name, the category and page, and what is done first
/// ('grid': A on the [row]th row; 'move': the [row]th move playing).
typedef _Shot = (String, String, int, String, int);

const _all = <_Shot>[
  ('body_shape', 'body', 0, '', 0),
  ('body_abdomen_grid', 'body', 0, 'grid', 3),
  ('body_markings_grid', 'body', 2, 'grid', 1),
  ('legs_count_grid', 'legs', 0, 'grid', 0),
  ('legs_type_grid', 'legs', 0, 'grid', 1),
  ('legs_look', 'legs', 1, '', 0),
  ('eyes_grid', 'head', 0, 'grid', 0),
  ('jaws_grid', 'head', 1, 'grid', 0),
  ('colourway_grid', 'colours', 0, 'grid', 0),
  ('colours', 'colours', 1, '', 0),
  ('moves_attack', 'moves', 0, 'move', 4),
];

const _phone = {'body_shape', 'legs_type_grid', 'eyes_grid', 'moves_attack'};

const _bat = <_Shot>[
  ('head', 'head', 0, '', 0),
  ('kind_grid', 'head', 0, 'grid', 0),
  ('head_grid', 'head', 0, 'grid', 1),
  ('ears_grid', 'head', 1, 'grid', 0),
  ('nose_grid', 'head', 1, 'grid', 2),
  ('wings_grid', 'wings', 0, 'grid', 0),
  ('wing_look_grid', 'wings', 1, 'grid', 0),
  ('body_grid', 'body', 0, 'grid', 1),
  ('tail_grid', 'body', 1, 'grid', 0),
  ('colourway_grid', 'colours', 0, 'grid', 0),
  ('moves_hover', 'moves', 0, 'move', 1),
  ('moves_crawl', 'moves', 0, 'move', 5),
  ('moves_hang', 'moves', 0, 'move', 0),
];

const _batPhone = {'head', 'nose_grid', 'wings_grid', 'moves_hover'};

const _rat = <_Shot>[
  ('head', 'head', 0, '', 0),
  ('head_grid', 'head', 0, 'grid', 1),
  ('nose_grid', 'head', 0, 'grid', 2),
  ('ears_grid', 'head', 1, 'grid', 0),
  ('teeth_grid', 'head', 1, 'grid', 1),
  ('build_grid', 'body', 0, 'grid', 0),
  ('coat_grid', 'body', 0, 'grid', 1),
  ('marking_grid', 'body', 1, 'grid', 0),
  ('legs_grid', 'tail', 0, 'grid', 0),
  ('tail_grid', 'tail', 1, 'grid', 0),
  ('colourway_grid', 'colours', 0, 'grid', 0),
  ('moves_walk', 'moves', 0, 'move', 2),
  ('moves_sniff', 'moves', 0, 'move', 5),
  ('moves_threat', 'moves', 0, 'move', 11),
];

const _ratPhone = {'head', 'teeth_grid', 'marking_grid', 'moves_sniff'};

const _slime = <_Shot>[
  ('body', 'body', 0, '', 0),
  ('kind_grid', 'body', 0, 'grid', 0),
  ('shape_grid', 'body', 0, 'grid', 1),
  ('surface_grid', 'body', 0, 'grid', 2),
  ('finish_grid', 'body', 1, 'grid', 0),
  ('foot_grid', 'body', 1, 'grid', 1),
  ('eyes_grid', 'face', 0, 'grid', 0),
  ('mouth_grid', 'face', 0, 'grid', 1),
  ('tendrils_grid', 'extras', 0, 'grid', 0),
  ('top_grid', 'extras', 1, 'grid', 0),
  ('inside_grid', 'inside', 0, 'grid', 0),
  ('colourway_grid', 'colours', 0, 'grid', 0),
  ('moves_walk', 'moves', 0, 'move', 2),
  ('moves_threat', 'moves', 0, 'move', 8),
  ('moves_ko', 'moves', 0, 'move', 14),
];

const _slimePhone = {'body', 'eyes_grid', 'inside_grid', 'moves_threat'};

const _fairy = <_Shot>[
  ('face', 'head', 0, '', 0),
  ('hair_horns', 'head', 1, '', 0),
  ('wings', 'wings', 0, '', 0),
  ('body', 'body', 0, '', 0),
  ('limbs', 'body', 1, '', 0),
  ('moves_attack', 'moves', 0, 'move', 4),
  ('moves_ko', 'moves', 0, 'move', 9),
];

const _fairyPhone = {'face', 'wings', 'moves_attack'};

/// A ready-made spider, so the pages have something to show.
final _tuned = type == 'bat'
    ? MonsterKit.repair(
        batType.presets.firstWhere((d) => d.name == 'Leaf-nosed Bat'),
      )
    : type == 'rat'
    ? MonsterKit.repair(ratType.presets.firstWhere((d) => d.name == 'Coypu'))
    : type == 'slime'
    ? MonsterKit.repair(
        slimeType.presets.firstWhere((d) => d.name == 'Sludge Horror'),
      )
    : type == 'fairy'
    ? MonsterKit.repair(fairyType.presets.first)
    : MonsterKit.repair(
        spiderType.presets.firstWhere((d) => d.name == 'Peacock Jumper'),
      );

void main() {
  for (final (screen, logical, dpr) in [
    ('desktop', const Size(1280, 800), 1.0),
    ('retroid', const Size(451, 393), 2.0),
    ('phone', const Size(390, 844), 2.0),
  ]) {
    for (final (name, catId, page, step, row) in switch (type) {
      'bat' => _bat,
      'rat' => _rat,
      'slime' => _slime,
      'fairy' => _fairy,
      _ => _all,
    }) {
      if (screen == 'phone' &&
          !(switch (type) {
            'bat' => _batPhone,
            'rat' => _ratPhone,
            'slime' => _slimePhone,
            'fairy' => _fairyPhone,
            _ => _phone,
          }).contains(name)) {
        continue;
      }
      final file = 'app_${screen}_$name';
      if (only.isNotEmpty && !file.contains(only)) continue;
      testWidgets(file, (tester) async {
        tester.view.physicalSize = logical * dpr;
        tester.view.devicePixelRatio = dpr;
        addTearDown(tester.view.reset);
        final dir = Directory.systemTemp.createTempSync('monster_shots');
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
                  startSubject: SubjectKind.monsters,
                ),
              ),
            ),
          ),
        );
        // (A fairy takes longer to build the first time.)
        const more = type == 'fairy' ? 4 : 1;
        Future<void> wait(int n) async {
          for (var i = 0; i < n * (n > 100 ? more : 1); i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 12)),
            );
            await tester.pump(const Duration(milliseconds: 16));
          }
        }

        final car = tester.state<MonsterHomeState>(find.byType(MonsterHome));
        car.padKindOverride = PadKind.xbox;
        car.setInputMode(InputMode.pad);
        car.ctl.load(_tuned);
        await tester.pump();
        car.goCategory(_cat(catId), pageIndex: page);
        if (step == 'move') car.setMove(car.ctl.type.moves[row].id);
        await wait(step == 'move' ? 300 : 250);
        for (var i = 0; i < (step == 'move' ? 0 : row); i++) {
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
