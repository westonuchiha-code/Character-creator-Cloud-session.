// Screenshots of the Item Creator's book reader (the Read view): a TV
// (1280×720) with a controller on a written spell tome, and the Retroid
// (~451×393 dp) with fingers on a manga, put together in one picture.
//
//   flutter test tool/book_reader_shot_test.dart --dart-define=OUT=../../review
//   (writes <OUT>/books_reader.png)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/items/book_reader.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

const out = String.fromEnvironment('OUT', defaultValue: '.');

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

GameItemDesign _ready(String name, List<String> pages) =>
    ItemKit.repair(ItemKit.presetsOf('book').firstWhere((b) => b.name == name))
        .withPages(pages);

final _tome = _ready('Spell Tome', [
  'Ashen Tides\n\nA book of tides that burn, kept by the lighthouse '
      'keepers of the salt coast.',
  'Chapter One\n\nThe sea went out at noon and did not come back. By '
      'evening the harbour was a field of grey ash, and the boats lay on '
      'it like sleeping dogs.',
  'Nobody in the town would walk on it. Only Wren, who had nothing to '
      'lose, took a lantern and went out to find where the water had gone.',
  'The ash was warm under her boots.',
]);

final _manga = ItemKit.repair(
  ItemKit.presetsOf('book').firstWhere((b) => b.name == 'Robot Manga'),
).withPages(['ロボットが きた!', 'まちを まもれ!', 'The end?']);

Future<ui.Image> _shot(
  WidgetTester tester,
  Size size,
  double ratio,
  GameItemDesign d,
  PadKind? pad,
  List<PadButton> steps,
) async {
  tester.view.physicalSize = size * ratio;
  tester.view.devicePixelRatio = ratio;
  final c = ItemController(d);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('s'),
      child: MaterialApp(
        theme: Cc.theme(),
        debugShowCheckedModeBanner: false,
        home: BookReader(key: ValueKey(d.name), controller: c, pad: pad),
      ),
    ),
  );
  Future<void> wait() async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  await wait();
  final r = tester.state<BookReaderState>(find.byType(BookReader));
  for (final b in steps) {
    switch (b) {
      case PadButton.right:
        r.step(1);
      case PadButton.left:
        r.step(-1);
      default:
        r.turn(b == PadButton.r1 ? 1 : -1);
    }
    await wait();
  }
  final b = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('s')),
  );
  return (await tester.runAsync(() => b.toImage(pixelRatio: ratio)))!;
}

void main() {
  testWidgets('book reader shots', (tester) async {
    await tester.runAsync(_fonts);
    addTearDown(tester.view.reset);
    final tv = await _shot(
      tester,
      const Size(1280, 720),
      1,
      _tome,
      PadKind.xbox,
      [PadButton.right],
    );
    final retroid = await _shot(
      tester,
      const Size(451, 393),
      2.75,
      _manga,
      null,
      const [],
    );
    final w = tv.width + 24 + retroid.width;
    final h = [tv.height, retroid.height].reduce((a, b) => a > b ? a : b) + 24;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w + 24.0, h + 0.0),
      ui.Paint()..color = const ui.Color(0xFF4A4560),
    );
    canvas.drawImage(tv, const ui.Offset(12, 12), ui.Paint());
    canvas.drawImage(retroid, ui.Offset(tv.width + 24.0, 12), ui.Paint());
    await tester.runAsync(() async {
      final img = await rec.endRecording().toImage(w + 24, h);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/books_reader.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
