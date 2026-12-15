// Review sheets of the creator's portrait sets: for every body (and the
// ends of its sliders), the face portrait of each basic emotion, as the
// creator's "Make portraits" saves them, labelled, six to a row.
//
//   cd apps/character_creator && flutter test tool/portrait_set_sheet_test.dart
//     [--dart-define=OUT=dir] [--dart-define=LOOK=ps1]
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/portraits.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment(
  'OUT',
  defaultValue: '../../review/portraits',
);
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _perRow = 6;

const _shortBig = Proportions(
  height: Proportions.min,
  head: Proportions.max,
  legs: Proportions.min,
  shoulders: Proportions.min,
  build: Proportions.min,
);
const _tallSmall = Proportions(
  height: Proportions.max,
  head: Proportions.min,
  legs: Proportions.max,
  shoulders: Proportions.max,
  build: Proportions.max,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('portrait set sheets', () async {
    final l = FontLoader('Sheet');
    for (final p in [
      r'C:\Windows\Fonts\arial.ttf',
      '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    ]) {
      final f = File(p);
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final look = FacetLook.named(_look);
    final bases = [
      for (final d in facetBaseDesigns) ...[
        (d.body, d),
        ('${d.body}_short_bighead', d.copyWith(proportions: _shortBig)),
        ('${d.body}_tall_smallhead', d.copyWith(proportions: _tallSmall)),
      ],
    ];
    for (final (name, d) in bases) {
      final rig = await PortraitRig.build(d, look);
      final cells = <ui.Image>[];
      for (final e in portraitEmotions) {
        final png = await rig.portrait(e);
        final codec = await ui.instantiateImageCodec(png);
        cells.add((await codec.getNextFrame()).image);
      }
      rig.dispose();
      await _sheet('$_out/$name.png', '${d.name} ($name, ${look.name})', cells);
      for (final i in cells) {
        i.dispose();
      }
      // ignore: avoid_print
      print('wrote $_out/$name.png');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

void _label(ui.Canvas c, String s, double x, double y, double size) {
  final p =
      (ui.ParagraphBuilder(
              ui.ParagraphStyle(fontFamily: 'Sheet', fontSize: size),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
            ..addText(s))
          .build()
        ..layout(const ui.ParagraphConstraints(width: 600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _sheet(String path, String title, List<ui.Image> cells) async {
  const cw = 200.0, lab = 22.0, head = 40.0, gap = 12.0;
  final rows = (cells.length / _perRow).ceil();
  const w = gap * 2 + _perRow * cw;
  final h = head + rows * (cw + lab) + gap;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF5A6070),
    );
  _label(c, title, gap, 8, 22);
  for (final (i, img) in cells.indexed) {
    final x = gap + (i % _perRow) * cw, y = head + (i ~/ _perRow) * (cw + lab);
    c.drawRect(
      ui.Rect.fromLTWH(x + 2, y, cw - 4, cw),
      ui.Paint()..color = const ui.Color(0xFF7C8088),
    );
    c.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Rect.fromLTWH(x + 2, y, cw - 4, cw - 4),
      ui.Paint()..filterQuality = ui.FilterQuality.none,
    );
    final e = portraitEmotions[i];
    _label(
      c,
      '${e.label} (${e.mood?.name ?? 'no mood'})',
      x + 4,
      y + cw + 1,
      14,
    );
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
}
