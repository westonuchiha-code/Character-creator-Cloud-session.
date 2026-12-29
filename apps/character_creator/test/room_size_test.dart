// The Room page's Width and Depth: half metres up to 100 m, bigger steps
// past it, and any size typed, with fingers, a keyboard and a controller.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/text_entry.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

/// Pictures of the page and the number keys, when a folder is named.
const _out = String.fromEnvironment('OUT');

const _yard = RoomDesign(name: 'Yard', width: 40, depth: 40, outdoor: true);

void main() {
  NumberRow width(RoomController c) => roomCategories.first
      .rows(RoomCtx(c, onHold: (_) {}))
      .whereType<NumberRow>()
      .first;

  test('steps: half a metre to 100 m, as ever, then bigger ones', () {
    final max = RoomDesign.maxSizeFor(true);
    final s = sizeStops(max);
    expect(s.first, RoomDesign.minSize);
    expect(s.last, max);
    for (var i = 1; i < s.length; i++) {
      expect(s[i], greaterThan(s[i - 1]));
    }
    // (Every half metre there was before is still one press.)
    expect(s.take(195), [for (var v = 6; v <= 200; v++) v]);
    // (Every size of whole 96 m tiles can be stopped at.)
    for (var v = 192; v <= max; v += 192) {
      expect(s, contains(v));
    }
    expect(s.length, lessThan(320));
    // (Indoors nothing changed.)
    expect(sizeStops(RoomDesign.maxSizeFor(false)), [
      for (var v = 6; v <= 80; v++) v,
    ]);
  });

  test('the row steps from any size to the next stop, and the bar agrees', () {
    final c = RoomController(_yard);
    width(c).step(1);
    expect(c.design.width, 41);
    c.set(c.design.copyWith(width: 1000));
    width(c).step(1);
    expect(c.design.width, 1024);
    width(c).step(-1);
    expect(c.design.width, 992);
    // (A typed size between two stops goes to the one on that side.)
    c.set(c.design.copyWith(width: 1003));
    width(c).step(-1);
    expect(c.design.width, 992);
    var presses = 0;
    while (width(c).step(1)) {
      presses++;
    }
    expect(c.design.width, RoomDesign.maxSizeFor(true));
    expect(width(c).step(1), isFalse);
    expect(presses, lessThan(90));
    // The bar: each stop's place on it is that stop again.
    for (final v in [6, 40, 200, 208, 992, 1024]) {
      c.set(c.design.copyWith(width: v));
      final at = width(c).fraction;
      c.set(c.design.copyWith(width: 60));
      width(c).setFraction(at);
      expect(c.design.width, v);
    }
    width(c).setFraction(0);
    expect(c.design.width, RoomDesign.minSize);
    width(c).setFraction(1);
    expect(c.design.width, RoomDesign.maxSizeFor(true));
    expect(width(c).fraction, 1);
  });

  // (The app's own letters, for the pictures.)
  Future<void> fonts() async {
    for (final (family, file) in const [
      ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
      ('Barlow', 'assets/fonts/Barlow-700.ttf'),
      ('MaterialIcons', String.fromEnvironment('ICONS')),
    ]) {
      if (!File(file).existsSync()) continue;
      final l = FontLoader(family)
        ..addFont(
          Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
        );
      await l.load();
    }
  }

  Future<RoomController> open(
    WidgetTester tester,
    InputMode mode, {
    Size size = const Size(1280, 800),
    double ratio = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_size_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    if (_out.isNotEmpty) await tester.runAsync(fonts);
    final c = RoomController(_yard);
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
              roomController: c,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    tester.state<RoomHomeState>(find.byType(RoomHome))
      ..padKindOverride = PadKind.xbox
      ..setInputMode(mode);
    await tester.pump(const Duration(milliseconds: 50));
    return c;
  }

  Future<void> idle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_out.isEmpty) return;
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('shot')),
    );
    await tester.runAsync(() async {
      final im = await b.toImage();
      final png = await im.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('fingers: the keyboard button takes a number, and says when it '
      'is too big', (tester) async {
    final c = await open(tester, InputMode.touch);
    await shot(tester, 'touch');
    await tester.tap(find.byKey(const ValueKey('type:Width')));
    await idle(tester);
    final box = find.byKey(const Key('askText'));
    expect(
      tester.widget<TextField>(box).keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
    await tester.enterText(box, '62,5');
    await shot(tester, 'touch_box');
    await tester.tap(find.text('Done'));
    await idle(tester);
    expect(c.design.width, 125);
    await tester.tap(find.byKey(const ValueKey('type:Width')));
    await idle(tester);
    await tester.enterText(box, '99999');
    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(c.design.width, 125);
    expect(find.textContaining('Width goes from 3 to'), findsOneWidget);
    // (A finger on the bar still sets it, to its very end.)
    final bar = tester.getRect(find.byKey(const ValueKey('value:Width')));
    final key = tester.getRect(find.byKey(const ValueKey('type:Width')));
    expect(key.width, greaterThanOrEqualTo(48));
    await tester.tapAt(Offset(bar.left + 6, bar.center.dy));
    await idle(tester);
    expect(c.design.width, RoomDesign.minSize);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a controller: A opens the figures, the d-pad and A type', (
    tester,
  ) async {
    final c = await open(tester, InputMode.pad);
    final home = tester.state<RoomHomeState>(find.byType(RoomHome));
    final panel = tester.widget<RowPanel>(find.byType(RowPanel)).nav;
    expect(panel.legend().map((l) => l.label), contains('Type it'));
    await shot(tester, 'pad');
    home.handlePad(PadButton.south);
    await idle(tester);
    final keys = tester.state<PadKeyboardState>(find.byType(PadKeyboard));
    expect(keys.text, '');
    // (The cursor starts on 5; up is 2.)
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await idle(tester);
    expect(keys.text, '5');
    for (final k in ['0', '0', 'x']) {
      keys.type(k);
    }
    await idle(tester);
    expect(keys.text, '500');
    await shot(tester, 'pad_keys');
    keys.done();
    await idle(tester);
    expect(c.design.width, 1000);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a keyboard: Enter, the number, Enter', (tester) async {
    final c = await open(tester, InputMode.keys);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await idle(tester);
    expect(find.byKey(const Key('askText')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('askText')), '250');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await idle(tester);
    expect(c.design.width, 500);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a small wide screen (a Retroid): the bar and the button have '
      'room, the figures fit', (tester) async {
    final c = await open(
      tester,
      InputMode.pad,
      size: const Size(1240, 1080),
      ratio: 2.75,
    );
    expect(tester.takeException(), isNull);
    await shot(tester, 'small');
    tester
        .state<RoomHomeState>(find.byType(RoomHome))
        .handlePad(PadButton.south);
    await idle(tester);
    expect(tester.takeException(), isNull);
    final box = tester.getRect(find.byType(PadKeyboard));
    expect(box.height, lessThanOrEqualTo(1080 / 2.75));
    await shot(tester, 'small_keys');
    tester.state<PadKeyboardState>(find.byType(PadKeyboard))
      ..type('9')
      ..done();
    await idle(tester);
    expect(c.design.width, 18);
    // (The longest number there is, still on one line.)
    c.set(c.design.copyWith(width: 2005));
    await idle(tester);
    expect(find.text('1002.5m'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await shot(tester, 'small_long');
    await tester.pumpWidget(const SizedBox());
  });
}
