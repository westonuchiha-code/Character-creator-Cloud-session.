// The "Export in tiles" page: what it offers, driven with a controller
// and with fingers, and that its export runs while the page is live.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/world_job.dart';
import 'package:character_creator/src/rooms/world_page.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT');
const _icons = String.fromEnvironment('ICONS');

/// 128 m a side, set to day.
final _field = withTimeOfDay(
  const RoomDesign(
    name: 'Wide field',
    width: 256,
    depth: 256,
    floor: 'phGrass',
    outdoor: true,
  ),
  DayTime.day,
);

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('world_page_test'));
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> open(
    WidgetTester tester,
    InputMode mode, {
    Size size = const Size(1280, 800),
    double ratio = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    final services = (await tester.runAsync(() async {
      if (_out.isNotEmpty) {
        for (final (family, file) in const [
          ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
          ('Barlow', 'assets/fonts/Barlow-700.ttf'),
          ('MaterialIcons', _icons),
        ]) {
          if (!File(file).existsSync()) continue;
          final bytes = File(file).readAsBytesSync();
          await (FontLoader(
            family,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        }
      }
      return ShellServices.create(
        appConfig,
        root: Directory(p.join(root.path, 'app')),
      );
    }))!;
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: ShellApp(
          services: services,
          home: (_) => CreatorApp(
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: CharacterLibrary(services.storage)..loaded = true,
              roomLibrary: RoomLibrary(services.storage)..loaded = true,
              startSubject: SubjectKind.rooms,
              roomController: RoomController(_field),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    tester.state<RoomHomeState>(find.byType(RoomHome))
      ..padKindOverride = PadKind.xbox
      ..setInputMode(mode)
      ..worldPlace = () async => (
        dir: Directory(p.join(root.path, 'out')),
        shown: 'Documents/Character Creator',
        copyTo: null,
      );
  }

  /// Lets real time pass (the job's isolates) until [until].
  Future<void> wait(WidgetTester tester, bool Function() until) async {
    for (var i = 0; i < 1200 && !until(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(until(), isTrue);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_out.isEmpty) return;
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('shot')),
    );
    await tester.runAsync(() async {
      final im = await b.toImage(
        pixelRatio: tester.view.devicePixelRatio == 1 ? 1 : 2,
      );
      final png = await im.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  WorldExportPageState page(WidgetTester tester) =>
      tester.state(find.byType(WorldExportPage));

  Future<void> fromMenu(WidgetTester tester) async {
    tester
        .state<RoomHomeState>(find.byType(RoomHome))
        .handlePad(PadButton.start);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    if (find.text('Export in tiles').evaluate().isEmpty) {
      await tester.tap(find.text('SAVE').first);
      await tester.pump(const Duration(milliseconds: 300));
    }
    final entry = find.byKey(const ValueKey('menu:tiles'));
    await tester.ensureVisible(entry);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(entry);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(WorldExportPage), findsOneWidget);
  }

  testWidgets('from the menu with fingers: tile size, times, export; then '
      'nothing has changed', (tester) async {
    await open(tester, InputMode.touch);
    await fromMenu(tester);
    await wait(tester, () => page(tester).plan != null);
    // (128 m in tiles of 96 m: two each way.)
    expect(find.text('Export 4 of 4 tiles'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await shot(tester, 'choices');
    await tester.tap(find.byKey(const ValueKey('world tile 64')));
    await tester.pump();
    for (final (n, _) in worldTimeNames(_field)) {
      if (n == 'night') continue;
      await tester.ensureVisible(find.byKey(ValueKey('world time $n')));
      await tester.tap(find.byKey(ValueKey('world time $n')));
      await tester.pump();
    }
    expect(page(tester).times, {'night'});
    await wait(tester, () => page(tester).plan != null);
    await tester.ensureVisible(find.byKey(const ValueKey('world export')));
    await tester.tap(find.byKey(const ValueKey('world export')));
    await wait(tester, () => (page(tester).job?.done ?? 0) > 0);
    if (!page(tester).job!.finished) await shot(tester, 'working');
    await wait(tester, () => page(tester).job!.finished);
    expect(page(tester).job!.error, isNull);
    final dir = p.join(root.path, 'out', 'Wide field world');
    expect(File(p.join(dir, 'Wide field.world.json')).existsSync(), isTrue);
    expect(File(p.join(dir, 'tiles/0_0.night.glb')).existsSync(), isTrue);
    expect(File(p.join(dir, 'tiles/0_0.dusk.glb')).existsSync(), isFalse);
    await wait(tester, () => page(tester).plan != null);
    expect(find.text('Export (nothing has changed)'), findsOneWidget);
    expect(
      find.text('Saved in Documents/Character Creator/Wide field world'),
      findsOneWidget,
    );
    await shot(tester, 'done');
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('a controller, on a small screen: the d-pad reaches every '
      'choice, A starts it, Stop stops it, B leaves', (tester) async {
    await open(
      tester,
      InputMode.pad,
      size: const Size(1240, 1080),
      ratio: 2.75,
    );
    await fromMenu(tester);
    await wait(tester, () => page(tester).plan != null);
    expect(tester.takeException(), isNull);
    await shot(tester, 'small');
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'export in tiles');
    String? at() {
      String? key;
      FocusManager.instance.primaryFocus?.context?.visitAncestorElements((e) {
        if (e.widget.key case ValueKey<String>(value: final v)
            when v.startsWith('world ')) {
          key = v;
        }
        return key == null;
      });
      return key;
    }

    // (Down from the top to the last row, noting what is passed.)
    final seen = <String?>{};
    for (var i = 0; i < 40; i++) {
      seen.add(at());
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(seen, contains('world export'));
    expect(seen.where((k) => k?.startsWith('world tile') ?? false), isNotEmpty);
    for (final (n, _) in worldTimeNames(_field)) {
      expect(seen, contains('world time $n'));
    }
    expect(seen, contains('world folder Wide field world'));
    for (var i = 0; i < 40 && at() != 'world export'; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(at(), 'world export');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 50));
    expect(page(tester).job, isNotNull);
    // (Stop has the focus.)
    await wait(tester, () => page(tester).job!.total > 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await wait(tester, () => page(tester).job!.finished);
    expect(page(tester).job!.stopped, isTrue);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Stopped:'), findsOneWidget);
    expect(at(), 'world export');
    padScopes.last(PadButton.east);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(WorldExportPage), findsNothing);
    expect(WorldJob.running, isNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
