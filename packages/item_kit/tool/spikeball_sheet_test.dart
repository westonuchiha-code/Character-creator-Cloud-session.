// The review sheet for the spiky ball family, drawn with engine3d's
// renderer (PS1 look): the ready-made balls from three sides, each spike
// type, the bodies, finishes and fittings, the colourways and the sizes.
//
//   flutter test tool/spikeball_sheet_test.dart --dart-define=OUT=/some/dir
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

GameItemDesign _ball(
  String kind, {
  Map<String, String> parts = const {},
  ItemColorway? way,
  Map<String, double> sliders = const {},
}) => ItemKit.repair(
  GameItemDesign(
    name: 'Sheet',
    family: 'spikeball',
    parts: {'spikeKind': kind, ...parts},
    colors: way?.colors ?? const {},
    sliders: sliders,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const file = String.fromEnvironment('FILE', defaultValue: 'spikeballs.png');

  test('spiky ball family sheet', () async {
    await _fonts();
    const cw = 210.0, ch = 190.0, per = 9;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final renderer = Renderer();
    const width = cw * per;
    var y = 50.0;
    var col = 0;

    Future<void> cell(
      GameItemDesign d,
      String label, {
      double yaw = 0.55,
      double pitch = -0.3,
      double zoom = 1.2,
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
        ui.Rect.fromLTWH(1, ch * 0.68, cw - 2, ch * 0.32 - 1),
        ui.Paint()..color = const ui.Color(0xFF3E8C88),
      );
      final s = v.shot('full');
      renderer.paint(
        canvas,
        ui.Size(cw, ch),
        Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)..root.add(v.root),
        ItemShot(s.target, s.span * zoom, pitch, yaw).camera(),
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
      const ui.Rect.fromLTWH(0, 0, width, 6000),
      ui.Paint()..color = const ui.Color(0xFF2E2C3C),
    );
    _text(canvas, 'Spiky ball family (Item Creator)', 12, 10, size: 26);

    heading('Ready-made, from three sides');
    for (final d in spikePresets) {
      await cell(d, d.name);
      await cell(d, 'behind', yaw: 3.4, pitch: -0.15);
      await cell(d, 'from above', yaw: 1.6, pitch: -1.0);
    }

    heading(
      'Spike types (soft cups, ribbed, pegs on collars, horns, '
      'contact horns) and how many',
    );
    for (final t in ItemKit.slot('spikeType')!.options) {
      await cell(
        _ball(
          'toy',
          parts: {'spikeType': t.id, 'spikeBody': 'smooth'},
          way: spikeColorways[0],
        ),
        t.label,
      );
    }
    for (final l in const ['6', '8', '14', '20']) {
      await cell(
        _ball('toy', parts: {'spikeLayout': l}, way: spikeColorways[4]),
        '$l spikes',
      );
    }
    for (final (s, label) in const [
      ({'spikeLength': -1.0}, 'short'),
      ({'spikeLength': 1.0}, 'long'),
      ({'spikeThick': -1.0}, 'thin'),
      ({'spikeThick': 1.0}, 'thick'),
    ]) {
      await cell(
        _ball(
          'sensory',
          parts: {'spikeType': 'horn', 'spikeLayout': '8'},
          way: spikeColorways[1],
          sliders: s,
        ),
        'horns: $label',
      );
    }

    heading('Colourways (one calm set: Olive Drab)');
    for (final (i, w) in spikeColorways.indexed) {
      await cell(
        _ball(
          i < 6 ? 'toy' : 'mine',
          parts: i < 6
              ? {
                  'spikeType': const ['cup', 'ribbed', 'peg'][i % 3],
                }
              : {'spikeFinish': 'military'},
          way: w,
          sliders: i < 6 ? const {} : const {'spikeWear': 0.4},
        ),
        w.label,
      );
    }

    heading('Bodies, finishes and fittings');
    for (final b in ItemKit.slot('spikeBody')!.options) {
      await cell(
        _ball(
          'sensory',
          parts: {'spikeBody': b.id, 'spikeLayout': '8'},
          way: spikeColorways[2],
        ),
        b.label,
      );
    }
    for (final f in ItemKit.slot('spikeFinish')!.options) {
      await cell(
        _ball(
          'mace',
          parts: {'spikeFinish': f.id, 'spikeFitting': 'none'},
          way: spikeColorways[7],
          sliders: const {'spikeWear': 0.6},
        ),
        f.label,
      );
    }
    for (final f in ItemKit.slot('spikeFitting')!.options) {
      await cell(
        _ball(
          'bomb',
          parts: {'spikeFitting': f.id, 'spikeLayout': '8'},
          way: spikeColorways[6],
        ),
        f.label,
      );
    }

    heading(
      'Sizes: a 10 cm toy, a 22 cm bomb, a 90 cm sea mine (each '
      'framed to fit)',
    );
    for (final d in [
      _ball('toy', way: spikeColorways[0]),
      _ball('bomb', way: spikeColorways[6]),
      _ball('mine', way: spikeColorways[7]),
    ]) {
      await cell(
        d,
        '${ItemKit.mainLabel(d)}, '
        '${buildItemModel(d).info.game['diameterMm']} mm',
      );
    }
    if (col != 0) y += ch;
    final img = await rec.endRecording().toImage(
      width.round(),
      (y + 10).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$file').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
