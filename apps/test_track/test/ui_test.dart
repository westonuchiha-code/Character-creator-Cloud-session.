// The screens' pieces: the exported files read back, every racing HUD
// style laid out on every screen, what is drawn again and when, and the
// menus gone all the way through with a controller.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/ui_export.dart';
import 'package:test_track/src/exports/ui_look.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/game/input.dart';
import 'package:test_track/src/game/pause_menu.dart';
import 'package:test_track/src/game/pick_page.dart';
import 'package:test_track/src/game/touch_controls.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/ui/hud_layout.dart';
import 'package:test_track/src/ui/hud_view.dart';
import 'package:test_track/src/ui/kit_widgets.dart';
import 'package:test_track/src/ui/last_device.dart';
import 'package:test_track/src/ui/ui_kit.dart';

import '../tool/export_ui.dart';
import 'support/exports.dart';

/// The handheld, a phone held sideways and a big screen: points, and
/// pixels to a point.
const screens = [
  (Size(1240 / 2.75, 1080 / 2.75), 2.75),
  (Size(844, 390), 3.0),
  (Size(932, 430), 3.0),
  (Size(740, 360), 3.0),
  (Size(1920, 1080), 1.0),
];

const styles = [
  'sim',
  'dash',
  'neon',
  'glass',
  'minimal',
  'arcade',
  'retro',
  'tv',
  'sport',
  'lcd',
];

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

/// With every tiled place in the build.
class _Assets extends GameAssets {
  _Assets() : super(bundle: _DiskBundle(), testAreas: true);
  @override
  Future<List<AssetEntry>> worlds() async => [
    for (final w in tiledWorlds)
      AssetEntry(AssetKind.area, w.id, w.name, w.mapFile),
  ];
}

void main() {
  setUpAll(exports);

  test('the game never imports the creators\' own packages', () {
    const theirs = ['game_ui_kit', 'font_kit', 'car_kit', 'room_kit'];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      for (final p in theirs) {
        expect(text.contains('package:$p/'), isFalse, reason: '${f.path} $p');
      }
    }
  });

  test('every exported piece reads back, its picture the size it says', () {
    final dir = '$exportsFolder/$uiFolder';
    String text(String f) => File('$dir/$f').readAsStringSync();
    expect(jsonDecode(text(uiLookFile)), uiLook.toJson());
    final pieces = (jsonDecode(text(uiListFile)) as Map)['pieces'] as List;
    expect(pieces.length, greaterThan(100));
    for (final p in pieces.cast<Map>()) {
      final f = UiPieceFile.parse(text(p['sidecar'] as String));
      final png = File('$dir/${f.image}').readAsBytesSync();
      final size = ByteData.sublistView(png);
      expect(size.getUint32(16), f.width * f.count, reason: f.name);
      expect(size.getUint32(20), f.height, reason: f.name);
      for (final s in f.slots) {
        final (x, y, w, h) = s.rect;
        expect(x >= 0 && y >= 0, isTrue, reason: '${f.name} ${s.name}');
        expect(x + w <= f.width && y + h <= f.height, isTrue);
      }
    }
    final style = HudStyleFile.parse(text(uiHudFile), uiLook.hud);
    expect(style.layout, isNotEmpty);
  });

  test('a gauge reads its value in its own steps', () {
    final arc = UiGauge.of({
      'centre': [1, 1],
      'zeroAngle': 150,
      'sweep': 240,
      'steps': 4,
      'scales': {
        'kmh': {'min': 0, 'max': 200},
      },
    })!;
    expect(arc.share(0, 'kmh'), 0);
    expect(arc.share(110, 'kmh'), 0.5);
    expect(arc.share(900, 'kmh'), 1);
    expect(UiGauge.of({'slots': <Object>[]}), isNull);
    expect(uiColour('#80FF0000'), 0x80FF0000);
    expect(uiColour('#FF0000'), 0xFFFF0000);
    expect(hudTime(77.429), '1:17.42');
  });

  test('a line of writing is broken between words and cut short', () {
    final f = UiFontFile.parse(
      File('$exportsFolder/ui/${uiLook.text}.bmfont.json').readAsStringSync(),
    );
    const name = 'A car from the Asset Locker';
    expect(f.fit(name, 1e6), [name]);
    for (final wide in [40.0, 70.0, 110.0]) {
      for (final lines in [1, 2, 4]) {
        final got = f.fit(name, wide, lines: lines);
        expect(got.length, lessThanOrEqualTo(lines));
        for (final l in got) {
          expect(f.width(l), lessThanOrEqualTo(wide), reason: '$wide $l');
        }
      }
    }
    expect(f.fit(name, 70, lines: 4).join(' '), name);
  });

  for (final id in styles) {
    testWidgets('the style $id reads, lays out on every screen and draws', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('test_track_ui');
      addTearDown(() => dir.deleteSync(recursive: true));
      final kit = (await tester.runAsync(() {
        exportUi(
          dir.path,
          look: UiLook(hud: id, theme: uiLook.theme),
        );
        return UiKit.load(
          (f) => File('${dir.path}/$uiFolder/$f').readAsBytes(),
        );
      }))!;
      addTearDown(kit.dispose);
      expect(kit.style.id, id);
      final course = HudCourse([
        for (final (x, z) in const [(0, 0), (0, 200), (150, 200), (150, 0)])
          Vec3(x.toDouble(), 0, z.toDouble()),
      ], closed: true);
      final run = HudCourse(const [
        Vec3(0, 0, 0),
        Vec3(0, 0, 200),
        Vec3(150, 0, 200),
      ], closed: false);
      final tick = ValueNotifier(0);
      addTearDown(tick.dispose);
      final values = HudValues()
        ..best = 62.5
        ..last = 62.5
        ..lap = 2
        ..now = 599.99
        ..speedKmh = 188
        ..boost = 1
        ..at = const Vec3(150, 0, 100);
      for (final (size, ratio) in screens) {
        tester.view
          ..physicalSize = size * ratio
          ..devicePixelRatio = ratio;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: TouchControls(kit: kit, input: TouchInput()),
          ),
        );
        final controls = [
          for (final k in touchPictureKeys) tester.getRect(find.byKey(k)),
        ];
        // They are the style's own, all on the screen, a finger wide, off
        // each other and off the car (as wide as in a drift on a phone; as
        // it is seen going straight on a handheld).
        final car = Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 0.68),
          width: (size.width >= 700 ? 190 : 110) * size.height / 390,
          height: 152 * size.height / 390,
        );
        for (final (i, a) in controls.indexed) {
          final why = '$id $size ${touchPictureKeys[i]} $a';
          expect(
            (Offset.zero & size).inflate(1).expandToInclude(a),
            (Offset.zero & size).inflate(1),
            reason: why,
          );
          expect(a.width, greaterThan(34), reason: why);
          expect(a.overlaps(car), isFalse, reason: why);
          for (final b in controls.skip(i + 1)) {
            expect(
              (a.width - a.height).abs() < 0.1 &&
                      (b.width - b.height).abs() < 0.1
                  ? (a.center - b.center).distance > (a.width + b.width) / 2 - 1
                  : !a.overlaps(b),
              isTrue,
              reason: '$why over $b',
            );
          }
        }
        final corner = Rect.fromLTWH(size.width - 124, 8, 112, 51);
        for (final taken in [
          const <Rect>[],
          [corner],
          controls,
        ]) {
          for (final laps in [true, false]) {
            await tester.pumpWidget(
              MaterialApp(
                home: HudView(
                  kit: kit,
                  values: values,
                  tick: tick,
                  course: laps ? course : null,
                  touch: identical(taken, controls),
                  taken: taken,
                ),
              ),
            );
            final placed = tester
                .state<HudViewState>(find.byType(HudView))
                .placed;
            final why = '$id $size laps $laps touch ${taken.isNotEmpty}';
            final shows = {for (final p in placed) p.item.shows};
            expect(shows, contains(HudShows.speed), reason: why);
            if (laps) {
              expect(
                shows,
                containsAll([
                  HudShows.lap,
                  HudShows.now,
                  HudShows.best,
                  HudShows.last,
                  // (TV Broadcast has no map in its layout.)
                  if (id != 'tv') HudShows.map,
                ]),
                reason: why,
              );
            } else {
              expect(
                shows.difference({HudShows.speed, HudShows.boost}),
                isEmpty,
                reason: why,
              );
            }
            final screen = (Offset.zero & size).inflate(1);
            for (final (i, a) in placed.indexed) {
              expect(
                screen.expandToInclude(a.ink),
                screen,
                reason: '$why ${a.item.line.id} ${a.ink}',
              );
              for (final b in placed.skip(i + 1)) {
                expect(
                  a.ink.deflate(0.5).overlaps(b.ink.deflate(0.5)),
                  isFalse,
                  reason: '$why ${a.item.line.id} over ${b.item.line.id}',
                );
              }
              for (final t in taken) {
                expect(a.ink.deflate(0.5).overlaps(t), isFalse, reason: why);
              }
            }
          }
        }
      }
      // A run on an open road: its times, and no lap counter.
      await tester.pumpWidget(
        MaterialApp(
          home: HudView(kit: kit, values: values, tick: tick, course: run),
        ),
      );
      final shows = {
        for (final p in tester.state<HudViewState>(find.byType(HudView)).placed)
          p.item.shows,
      };
      expect(shows, containsAll([HudShows.now, HudShows.best, HudShows.last]));
      expect(shows, isNot(contains(HudShows.lap)));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a piece is drawn again only when it shows something else', (
    tester,
  ) async {
    final kit = (await tester.runAsync(uiKit))!;
    final tick = ValueNotifier(0);
    addTearDown(tick.dispose);
    final v = HudValues()..speedKmh = 50;
    await tester.pumpWidget(
      MaterialApp(
        home: HudView(
          kit: kit,
          values: v,
          tick: tick,
          course: HudCourse(const [
            Vec3(0, 0, 0),
            Vec3(0, 0, 90),
            Vec3(90, 0, 90),
          ], closed: true),
        ),
      ),
    );
    Map<HudShows, int> drawn() => {
      for (final e in find.byType(HudPieceView).evaluate())
        (e.widget as HudPieceView).placed.item.shows:
            ((e as StatefulElement).state as HudPieceViewState).repaints,
    };
    Future<void> next() async {
      tick.value++;
      await tester.pump(const Duration(milliseconds: 16));
    }

    for (var i = 0; i < 5; i++) {
      await next();
    }
    expect(drawn().values, everyElement(0));
    v.now = 1.5;
    await next();
    v.now = 2.5;
    await next();
    final after = drawn();
    expect(after.remove(HudShows.now), 2);
    expect(after.values, everyElement(0));
    v.speedKmh = 90;
    await next();
    expect(drawn()[HudShows.speed], 1);
    expect(drawn()[HudShows.map], 0);
    await tester.pumpWidget(const SizedBox());
  });

  group('with a controller', () {
    late PadInput pad;
    setUp(() => PadInput.instance = pad = PadInput(sources: const []));
    tearDown(() => PadInput.instance = null);

    Future<void> press(WidgetTester tester, PadButton b) async {
      pad.tap(b);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 200));
    }

    /// From every place, every way: all there is to reach.
    Future<Set<FocusNode>> walk(WidgetTester tester) async {
      FocusNode at() => FocusManager.instance.primaryFocus!;
      final seen = <FocusNode>{at()};
      final open = [at()];
      while (open.isNotEmpty) {
        final from = open.removeLast();
        for (final b in [
          PadButton.up,
          PadButton.down,
          PadButton.left,
          PadButton.right,
        ]) {
          from.requestFocus();
          await tester.pump();
          await press(tester, b);
          if (seen.add(at())) open.add(at());
        }
      }
      return seen;
    }

    int under(Set<FocusNode> seen, Type t) =>
        find.byType(t).evaluate().where((e) {
          var found = false;
          for (final s in seen) {
            s.context!.visitAncestorElements((a) {
              found |= a == e;
              return !found;
            });
          }
          return found;
        }).length;

    for (final (size, ratio) in screens) {
      testWidgets('all of the picker is reached at $size', (tester) async {
        tester.view
          ..physicalSize = size * ratio
          ..devicePixelRatio = ratio;
        addTearDown(tester.view.reset);
        final dir = Directory.systemTemp.createTempSync('test_track_ui');
        addTearDown(() => dir.deleteSync(recursive: true));
        final services = (await tester.runAsync(
          () => ShellServices.create(appConfig, root: dir),
        ))!;
        final assets = _Assets();
        await tester.runAsync(() => (assets.catalog(), assets.ui()).wait);
        await tester.pumpWidget(
          ShellApp(
            services: services,
            home: (_) => PickPage(assets: assets),
          ),
        );
        for (
          var i = 0;
          i < 200 && find.byType(KitButton).evaluate().isEmpty;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump(const Duration(milliseconds: 25));
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 220)),
        );
        await tester.pump();
        final all = find.byType(KitButton).evaluate().length;
        expect(all, exports().entries.length + tiledWorlds.length + 2);
        // The race tracks first; every name whole, on one line.
        final names = [
          for (final e in find.byType(KitButton).evaluate())
            (e.widget as KitButton).text,
        ];
        expect(names.skip(9).take(2), ['Switchback', 'Ridge run']);
        final kit = (await tester.runAsync(assets.ui))!;
        final line = kit.text.file.lineHeight * KitScope.dotFor(size, ratio);
        for (final n in names.take(names.length - 2)) {
          final words = find.byWidgetPredicate(
            (w) => w is KitText && w.text == n,
          );
          expect(tester.getSize(words.first).height, line, reason: n);
          expect(
            tester.getSize(words.first).width,
            closeTo(kit.text.file.width(n) * KitScope.dotFor(size, ratio), 0.1),
            reason: n,
          );
        }
        final seen = await walk(tester);
        expect(under(seen, KitButton), all);
        // (Settings and About.)
        expect(under(seen, KitRoundButton), 2);
        // Everything is on the page (or scrolled to, in the lists).
        for (final e in find.byType(KitButton).evaluate()) {
          final box = e.renderObject! as RenderBox;
          expect(box.size.height, greaterThanOrEqualTo(23));
        }
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the pause menu, its prompts for the device used last', (
      tester,
    ) async {
      final kit = (await tester.runAsync(uiKit))!;
      final did = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PauseMenu(
              kit: kit,
              onResume: () => did.add('resume'),
              onRoad: () => did.add('road'),
              onChange: () => did.add('change'),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 220)),
      );
      final seen = await walk(tester);
      expect(under(seen, KitButton), 3);
      int shown(String id) => find
          .byWidgetPredicate((w) => w is KitPicture && w.id == id)
          .evaluate()
          .length;
      expect(LastDevice.instance.value, InputKind.pad);
      expect(shown('face_layout'), 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.pump();
      expect(LastDevice.instance.value, InputKind.keyboard);
      expect(shown('face_layout'), 0);
      expect(
        find.byWidgetPredicate((w) => w is KitText && w.text == 'Esc'),
        findsOneWidget,
      );
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is KitText && w.text == 'Back on the road',
        ),
      );
      await tester.pump();
      expect(did, ['road']);
      expect(LastDevice.instance.value, InputKind.pointer);
      expect(
        find.byWidgetPredicate((w) => w is KitText && w.text == 'Esc'),
        findsNothing,
      );
      await press(tester, PadButton.east);
      expect(did.last, 'resume');
      await tester.pumpWidget(const SizedBox());
    });
  });
}
