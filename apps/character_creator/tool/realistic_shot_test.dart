// Screenshots of the Realistic Character Creator's page: a TV with a
// controller (1280×720), the Retroid Pocket Classic (1240×1080 px at
// 2.75) and a phone (390×844 dp) with fingers.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_shot_test.dart --dart-define=OUT=../../review/realistic
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/realistic/realistic_home.dart';
import 'package:character_creator/src/realistic/realistic_stage.dart';
import 'package:character_creator/src/realistic/realistic_wear.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

const out = String.fromEnvironment('OUT', defaultValue: '.');
const _wait = int.fromEnvironment('WAIT');
const _only = String.fromEnvironment('ONLY');

Future<void> _fonts() async {
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    (
      'MaterialIcons',
      [
        '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ],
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
  testWidgets('realistic creator shots', (t) async {
    await t.runAsync(_fonts);
    await t.runAsync(GpuRenderer.prepare);
    addTearDown(t.view.reset);
    final tmp = (await t.runAsync(
      () => Directory.systemTemp.createTemp('realistic_shot'),
    ))!;
    final services = (await t.runAsync(
      () => ShellServices.create(appConfig, root: tmp),
    ))!;

    final factory = ModelFactory();
    final thumbs = ThumbCache(factory);
    Future<void> shot(
      String name,
      Size size,
      double ratio, {
      PadKind? pad,
      required RealisticDesign design,
      int page = 0,
      int row = 0,
      RealisticShot view = RealisticShot.body,
      String? wear,
      bool grid = false,
      String? open,
      bool ready = false,
    }) async {
      if (_only.isNotEmpty && !name.contains(_only)) return;
      t.view.physicalSize = size * ratio;
      t.view.devicePixelRatio = ratio;
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('s'),
          child: ShellApp(
            services: services,
            home: (_) => Theme(
              data: Cc.theme(),
              child: Studio(
                factory: factory,
                thumbs: thumbs,
                child: Scaffold(
                  backgroundColor: Cc.night,
                  body: RealisticHome(pad: pad, start: design),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 50));
      final s = t.state<RealisticHomeState>(find.byType(RealisticHome));
      s.selectPage(page);
      if (wear != null) {
        s.selectPage(realisticPages.indexOf('Clothes'));
        s.selectWear(realisticWearPages.indexWhere((p) => p.label == wear));
        await t.pump();
        if (grid) s.nav.activate(s.context, s.wearRows(), 0);
        await t.pump();
      } else {
        s.moveTo(row);
      }
      if (open != null) {
        await t.pump();
        final rows = s.nav.rows();
        s.nav.activate(
          s.context,
          rows,
          rows.indexWhere((r) => r.label == open),
        );
        await t.pump();
        // (The marks' pictures are read off the test's clock.)
        for (final e in find.byType(Image).evaluate()) {
          await t.runAsync(() => precacheImage((e.widget as Image).image, e));
        }
        await t.pump();
      }
      s.cam.shot = view;
      final stage = s.stageKey.currentState!;
      for (var i = 0; i < 300 && stage.busy; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
      if (ready) {
        unawaited(s.loadReady());
        await t.pump(const Duration(milliseconds: 400));
      }
      if (grid || ready) {
        // (Until every picture on show is there.)
        for (var i = 0; i < 900; i++) {
          final got = find.byType(RawImage).evaluate().length;
          final all = find.byType(KeptPicture).evaluate().length;
          if (got >= all) break;
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await t.pump(const Duration(milliseconds: 20));
        }
      }
      // (WAIT: milliseconds of the idle played before the picture.)
      for (var ms = 0; ms < _wait; ms += 50) {
        await t.pump(const Duration(milliseconds: 50));
      }
      s.cam.snap();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      final b = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('s')),
      );
      final img = (await t.runAsync(() => b.toImage(pixelRatio: ratio)))!;
      await t.runAsync(() async {
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    for (final (name, size, ratio, pad, open) in const [
      ('face_page_tv', Size(1280, 720), 1.5, PadKind.xbox, null),
      ('face_page_tv_eyes', Size(1280, 720), 1.5, PadKind.xbox, 'Eye shape'),
      ('face_page_tv_nose', Size(1280, 720), 1.5, PadKind.xbox, 'Nose'),
      ('face_page_tv_heads', Size(1280, 720), 1.5, PadKind.xbox, 'Face'),
      ('face_page_retroid', Size(451, 393), 2.75, PadKind.xbox, null),
      ('face_page_phone', Size(390, 844), 2.0, null, 'Lips'),
    ]) {
      await shot(
        name,
        size,
        ratio,
        pad: pad,
        design: mainMan(),
        page: realisticPages.indexOf('Face'),
        view: RealisticShot.face,
        open: open,
      );
    }
    const man = RealisticDesign(name: 'Man');
    const woman = RealisticDesign(name: 'Woman', sex: RealisticSex.female);
    final her = RealisticDesign.dressed(sex: RealisticSex.female);
    for (final (name, size, ratio, pad) in const [
      ('ready_tv', Size(1280, 720), 1.0, PadKind.xbox),
      ('ready_retroid', Size(451, 393), 2.75, PadKind.xbox),
      ('ready_phone', Size(390, 844), 2.0, null),
    ]) {
      await shot(
        name,
        size,
        ratio,
        pad: pad,
        design: her,
        page: realisticPages.indexOf('Save'),
        ready: true,
      );
    }
    await shot(
      'clothes_tv',
      const Size(1280, 720),
      1,
      pad: PadKind.xbox,
      design: her,
      wear: 'Bottoms',
      grid: true,
    );
    await shot(
      'clothes_rows',
      const Size(1280, 720),
      1,
      pad: PadKind.xbox,
      design: her,
      wear: 'Underwear',
    );
    await shot(
      'clothes_retroid',
      const Size(451, 393),
      2.75,
      pad: PadKind.xbox,
      design: her,
      wear: 'Bra',
      grid: true,
    );
    await shot(
      'clothes_phone',
      const Size(390, 844),
      2,
      design: mainMan(),
      wear: 'Top',
      grid: true,
    );
    await shot(
      'realistic_tv_body',
      const Size(1280, 720),
      1,
      pad: PadKind.xbox,
      design: man,
    );
    await shot(
      'realistic_tv_parts_face',
      const Size(1280, 720),
      1,
      pad: PadKind.xbox,
      design: woman,
      page: 1,
      row: 2,
      view: RealisticShot.face,
    );
    await shot(
      'realistic_retroid_save',
      const Size(451, 393),
      2.75,
      pad: PadKind.xbox,
      design: woman,
      page: realisticPages.indexOf('Save'),
      row: 1,
    );
    const worn = {
      'head': 'r_cap_black',
      'face': 'r_shades_black',
      'ears': 'r_studs_gold',
      'neck': 'r_chain_gold',
      'wrists': 'r_watch_steel',
    };
    await shot(
      'realistic_tv_accessories',
      const Size(1280, 720),
      1,
      pad: PadKind.xbox,
      design: man.copyWith(accessories: worn),
      page: realisticPages.indexOf('Clothes'),
    );
    await shot(
      'realistic_retroid_accessories',
      const Size(451, 393),
      2.75,
      pad: PadKind.xbox,
      design: woman.copyWith(accessories: {...worn, 'head': 'r_beanie_rust'}),
      page: realisticPages.indexOf('Clothes'),
      row: 3,
    );
    await shot(
      'realistic_tv_face_beard',
      const Size(1280, 720),
      1,
      pad: PadKind.xbox,
      design: man.copyWith(
        face: man.face.copyWith(beard: RBeard.circle, moustache: true),
      ),
      page: 2,
      view: RealisticShot.face,
    );
    await shot(
      'realistic_retroid_face_goatee',
      const Size(451, 393),
      2.75,
      pad: PadKind.xbox,
      design: man.copyWith(face: man.face.copyWith(beard: RBeard.goatee)),
      page: 2,
      view: RealisticShot.face,
    );
    SkinMark mark(SkinMarkKind k, String area) =>
        SkinMark(k, SkinMarkArea.of(area)!);
    final marked = RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
      skinMarks: [
        mark(SkinMarkKind.wineStain, 'upperArmL'),
        mark(SkinMarkKind.lightFreckles, 'cheekL'),
      ],
    );
    for (final (name, size, ratio, pad) in const [
      ('tv', Size(1280, 720), 1.0, PadKind.xbox),
      ('retroid', Size(451, 393), 2.75, PadKind.xbox),
      ('phone', Size(390, 844), 2.0, null),
    ]) {
      await shot(
        'marks_$name',
        size,
        ratio,
        pad: pad,
        design: marked,
        page: realisticPages.indexOf('Skin marks'),
      );
      await shot(
        'marks_grid_$name',
        size,
        ratio,
        pad: pad,
        design: marked,
        page: realisticPages.indexOf('Skin marks'),
        open: 'Mark',
      );
    }
    await shot('realistic_phone_body', const Size(390, 844), 2, design: man);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => tmp.delete(recursive: true));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
