// The review sheet for the box family, drawn with engine3d's renderer
// (PS1 look): every type in every state from two sides, the contents,
// the materials and colourways, the markings close up, wear, the stacks
// and the ready-made boxes.
//
//   flutter test tool/box_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void _text(ui.Canvas c, String s, double x, double y, {double size = 15}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Sheet', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4EFE2)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 3000));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Sheet');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
  }
  await l.load();
}

GameItemDesign _box(
  String type, {
  String state = 'closed',
  Map<String, String> parts = const {},
  ItemColorway? way,
  Map<String, double> sliders = const {},
  String name = 'Sheet',
}) => ItemKit.repair(
  GameItemDesign(
    name: name,
    family: 'box',
    parts: {
      'boxType': type,
      'boxState': state,
      if (way != null) 'boxMaterial': 'printed',
      ...parts,
    },
    colors: way?.colors ?? const {},
    sliders: sliders,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');

  test('box family sheet', () async {
    await _fonts();
    var cw = 190.0, ch = 170.0, per = 10;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final renderer = Renderer();
    const width = 1900.0;
    var y = 50.0;
    var col = 0;

    Future<void> cell(
      GameItemDesign d,
      String label, {
      double yaw = 0.55,
      double pitch = -0.38,
      String? shot,
      double zoom = 1.25,
    }) async {
      final x = col * cw, top = y;
      col++;
      if (col == per) {
        col = 0;
        y += ch;
      }
      final v = await buildItemNode(d);
      canvas.save();
      canvas.translate(x, top);
      canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw, ch));
      canvas.drawRect(
        ui.Rect.fromLTWH(1, 1, cw - 2, ch - 2),
        ui.Paint()..color = const ui.Color(0xFF5A6478),
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(1, ch * 0.66, cw - 2, ch * 0.34 - 1),
        ui.Paint()..color = const ui.Color(0xFF3E8C88),
      );
      final s = v.shot(shot ?? 'full');
      renderer.paint(
        canvas,
        ui.Size(cw, ch),
        Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)..root.add(v.root),
        (shot == null
                ? ItemShot(s.target, s.span * zoom, pitch, yaw)
                : ItemShot(s.target, s.span * zoom, s.pitch, s.yaw))
            .camera(),
        RenderOptions(lowRes: (ch / 1.15).round(), fog: false),
      );
      canvas.restore();
      renderer.clearCache();
      v.dispose();
      _text(canvas, label, x + 5, top + ch - 20, size: 12);
    }

    void heading(String s) {
      if (col != 0) {
        col = 0;
        y += ch;
      }
      _text(canvas, s, 12, y + 8, size: 19);
      y += 36;
    }

    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, width, 4000),
      ui.Paint()..color = const ui.Color(0xFF2E2C3C),
    );
    _text(canvas, 'Box family (Item Creator)', 12, 10, size: 26);

    heading('Every type in every state: from the front, and from behind');
    for (final b in boxSpecs) {
      for (final st in b.states) {
        final d = _box(
          b.id,
          state: st,
          parts: {'boxLabel': 'label', 'boxIcons': 'icons'},
        );
        final name =
            '${b.label}, ${ItemKit.slot('boxState')!.option(st)!.label}';
        await cell(d, name.toLowerCase());
        await cell(d, 'behind, above', yaw: 3.7, pitch: -0.62);
      }
    }

    heading('Contents: empty, packing peanuts, a few things');
    for (final (type, fill) in const [
      ('shipping', 'empty'),
      ('shipping', 'peanuts'),
      ('shipping', 'items'),
      ('lid', 'peanuts'),
      ('lid', 'items'),
      ('mailer', 'peanuts'),
      ('mailer', 'items'),
      ('flat', 'items'),
      ('pizza', 'items'),
      ('flatpack', 'peanuts'),
    ]) {
      await cell(
        _box(type, state: 'open', parts: {'boxFill': fill}),
        '$type: $fill',
        pitch: -0.8,
        yaw: 0.4,
      );
    }

    heading('Materials, and the colourways of a printed box');
    for (final m in const ['kraft', 'white', 'board']) {
      await cell(
        _box('shipping', state: 'half', parts: {'boxMaterial': m}),
        ItemKit.slot('boxMaterial')!.option(m)!.label,
        pitch: -0.55,
      );
    }
    for (final (i, w) in boxColorways.indexed) {
      await cell(
        _box(
          const ['shipping', 'lid', 'mailer', 'carry'][i % 4],
          state: const ['half', 'open', 'open', 'taped'][i % 4],
          way: w,
          parts: {'boxPrint': i.isEven ? 'sparkle' : 'band'},
        ),
        w.label,
        pitch: -0.5,
      );
    }
    await cell(
      _box('mailer', state: 'open', parts: {'boxMaterial': 'white'}),
      'white mailer, brown inside',
      pitch: -0.5,
    );
    await cell(
      _box(
        'pizza',
        state: 'closed',
        way: boxColorways[5],
        parts: {'boxPrint': 'sparkle'},
      ),
      'printed slice box',
      pitch: -0.7,
    );

    heading('Markings close up: tape, label, handling icons, marker, wear');
    cw = 380;
    ch = 300;
    per = 5;
    Future<void> close(
      String label,
      Map<String, String> parts, {
      String state = 'closed',
      double wear = 0,
      double yaw = 0.5,
      double pitch = -0.3,
      String type = 'shipping',
    }) => cell(
      _box(type, state: state, parts: parts, sliders: {'boxWear': wear}),
      label,
      yaw: yaw,
      pitch: pitch,
      zoom: 1.12,
    );
    await close('clear tape', const {}, state: 'taped', pitch: -0.75);
    await close('shipping label', const {'boxLabel': 'label'}, yaw: 0.15);
    await close('handling icons', const {'boxIcons': 'icons'}, yaw: 1.2);
    await close('marker arrow', const {'boxScribble': 'arrow'}, yaw: -1.2);
    await close('marker word', const {'boxScribble': 'word'}, yaw: -1.2);
    await close(
      'label, icons on a lid',
      const {
        'boxLabel': 'label', 'boxIcons': 'icons', 'boxScribble': 'arrow', //
      },
      type: 'lid',
      pitch: -0.9,
    );
    await close('used: scuffs, crushed corner', const {}, wear: 1, yaw: 0.75);
    await close(
      'used: old tape',
      const {'boxLabel': 'label'},
      wear: 0.8,
      yaw: 3.5,
    );
    await close(
      'the cut flute',
      const {},
      state: 'open',
      pitch: -0.6,
      yaw: 0.25,
    );
    await close('lid tape', const {}, state: 'taped', type: 'lid', yaw: 0.2);

    heading('Ready-made');
    cw = 190;
    ch = 170;
    per = 10;
    for (final d in boxPresets) {
      await cell(d, d.name, pitch: -0.45);
    }
    if (col != 0) y += ch;
    final img = await rec.endRecording().toImage(
      width.round(),
      (y + 10).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/box_family.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
