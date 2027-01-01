// Every page of one creator at one size: a picture each, and every text cut off.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/menu.dart';
import 'package:room_kit/room_kit.dart' show roomSamples;
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';

const out = String.fromEnvironment('OUT');
const which = String.fromEnvironment('WHICH');
const sizeName = String.fromEnvironment('SIZE');
const pics = bool.fromEnvironment('PICS', defaultValue: true);
const only = String.fromEnvironment('ONLY');
const sizes = {'phone': Size(390, 844), 'retroid': Size(451, 393), 'desk': Size(1280, 800)};
const root = '/opt/flutter/bin/cache/artifacts/material_fonts';

Future<void> fonts() async {
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('MaterialIcons', ['$root/MaterialIcons-Regular.otf']),
    ('Roboto', ['$root/Roboto-Regular.ttf']),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  testWidgets('walk $which $sizeName', (tester) async {
    final log = StringBuffer();
    final errors = <String>[];
    tester.view.physicalSize = sizes[sizeName]!;
    tester.view.devicePixelRatio = 1;
    final dir = Directory.systemTemp.createTempSync('walk');
    final services = (await tester.runAsync(() async {
      await fonts();
      return ShellServices.create(appConfig, root: dir);
    }))!;
    final k = SubjectKind.values.byName(which);
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(RepaintBoundary(
      key: const Key('s'),
      child: ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: pics),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            startSubject: k,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    final dynamic v = tester.state(find.byType(switch (k) {
      SubjectKind.rides => RideHome, SubjectKind.weapons => WeaponHome,
      SubjectKind.rooms => RoomHome, SubjectKind.vehicles => VehicleHome,
      SubjectKind.items => ItemHome, SubjectKind.cars => CarHome,
      SubjectKind.monsters => MonsterHome, SubjectKind.character => CreatorHome,
    }));
    final CreatorInput input = v;
    if (sizeName != 'phone') input.setInputMode(InputMode.pad);
    final designs = <(String, Object?)>[
      ...switch (k) {
        SubjectKind.items => [for (final f in itemFamilies) (f.id, gameItemPresets.firstWhere((d) => d.family == f.id, orElse: () => ItemKit.repair(GameItemDesign(name: f.id, family: f.id))))],
        SubjectKind.monsters => [for (final t in MonsterKit.types.values) (t.id, t.start)],
        SubjectKind.rides => [for (final t in RideKit.types.values) (t.id, t.start)],
        SubjectKind.weapons => [for (final kd in WeaponKind.values) (kd.name, WeaponDesign(weaponTypes.firstWhere((t) => t.kind == kd).id, '', kd.name))],
        _ => [('all', null)],
      }
    ];
    Future<void> wait(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 20));
      }
    }
    void texts(String where) {
      for (var x = tester.takeException(); x != null; x = tester.takeException()) errors.add('$x'.split('\n').take(3).join(' | '));
      for (final e in find.byType(RichText).evaluate()) {
        final r = e.renderObject;
        if (r is! RenderParagraph || !r.attached) continue;
        final t = r.text.toPlainText();
        if (r.didExceedMaxLines) log.writeln('CUT $where: "$t" ${r.size}');
      }
      for (final x in errors.toSet()) log.writeln('ERR $where: $x');
      errors.clear();
    }
    Future<void> shot(String name) async {
      if (!pics) return;
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('s')));
      await tester.runAsync(() async {
        final img = await b.toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    v.ctl.load(roomSamples.firstWhere((d) => d.name == 'Mezzanine'));
    await wait(40);
    // The menu's pages.
    v.openMenu();
    await wait(20);
    for (var i = 0; i < 4; i++) {
      texts('menu $i'); await shot('${sizeName}_menu$i');
      final t = find.text(const ['SAVE', 'VIEW', 'MORE', 'ROOM'][i]);
      if (i < 3) await tester.tap(t.first);
      await wait(10);
    }
    Navigator.of(tester.element(find.byType(CreatorMenu))).pop();
    await wait(10);
    // Every page's option grids.
    var n = 0;
    for (var c = 0; ; c++) {
      v.goCategory(c);
      await wait(1);
      if (v.cat != c) break;
      final rows = input.panelNav.rows();
      for (final (i, r) in rows.indexed) {
        if (!(r is ChoiceRow && r.opensGrid && r.choices.isNotEmpty) || n > 26) continue;
        input.panelNav.activate(input.context, rows, i);
        await wait(50);
        texts('${input.panelNav.page} > ${r.label}');
        await shot('${sizeName}_grid${(n++).toString().padLeft(2, '0')}');
        input.panelNav.closeLayers();
        await wait(1);
      }
    }
    for (final x in errors.toSet()) log.writeln('ERR end: $x');
    File('$out/${which}_$sizeName.txt').writeAsStringSync(log.toString());
    await tester.pumpWidget(const SizedBox());
    await wait(3);
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 60)));
}
