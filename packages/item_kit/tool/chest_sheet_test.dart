// The review sheets for the chests (treasure chests, trunks, coffers,
// crates, barrels), drawn with engine3d's renderer (PS1 look): every
// ready-made chest closed, ajar and open, from behind and from above into
// it; every colourway closed and open; every kind in every body.
//
//   flutter test tool/chest_sheet_test.dart --dart-define=OUT=/some/dir
//
// Writes chests.png, chest_colourways.png and chest_bodies.png.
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

const _cw = 260.0, _ch = 220.0, _per = 4;

/// One page of the sheet being drawn.
class _Sheet {
  _Sheet(this.title) {
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, _cw * _per, 8000),
      ui.Paint()..color = const ui.Color(0xFF2E2C3C),
    );
    _text(canvas, title, 12, 10, size: 26);
  }
  final String title;
  final rec = ui.PictureRecorder();
  late final canvas = ui.Canvas(rec);
  final renderer = Renderer();
  var y = 50.0;
  var col = 0;

  Future<void> cell(
    GameItemDesign d,
    String label, {
    double yaw = 0.55,
    double pitch = -0.3,
    double zoom = 1.5,
  }) async {
    final x = col * _cw, top = y;
    col++;
    if (col == _per) {
      col = 0;
      y += _ch;
    }
    final v = await buildItemNode(d);
    canvas.save();
    canvas.translate(x, top);
    canvas.clipRect(const ui.Rect.fromLTWH(0, 0, _cw, _ch));
    // (A real sky and floor behind it, as in a game: clear glass tints
    // what is behind it, which a see-through picture cannot show.)
    final s = v.shot('full');
    final floor = Node(
      name: 'floor',
      mesh: cylinderMesh(s.span * 60, s.span * 0.02, segments: 24),
      material: Surface(color: 0xFF3E8C88, lit: false, fogged: false),
      position: Vector3(0, -s.span * 0.02, 0),
    )..layer = -1;
    renderer.paint(
      canvas,
      const ui.Size(_cw, _ch),
      Scene(sky: 0xFF5A6478, fogNear: 50, fogFar: 90)
        ..root.add(floor)
        ..root.add(v.root),
      ItemShot(s.target, s.span * zoom, pitch, yaw).camera(),
      RenderOptions(lowRes: (_ch / 1.15).round(), fog: false),
    );
    canvas.restore();
    renderer.clearCache();
    v.dispose();
    _text(canvas, label, x + 5, top + _ch - 20, size: 12);
  }

  void heading(String s) {
    if (col != 0) {
      col = 0;
      y += _ch;
    }
    _text(canvas, s, 12, y + 8, size: 19);
    y += 36;
  }

  Future<void> save(String path) async {
    if (col != 0) y += _ch;
    final img = await rec.endRecording().toImage(
      (_cw * _per).round(),
      (y + 10).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  GameItemDesign st(GameItemDesign d, String state) =>
      ItemKit.repair(d.withPart('chestState', state));

  test('chest sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    var s = _Sheet('Chests (Item Creator): every ready-made chest');
    for (final d in chestPresets) {
      s.heading('${d.name} (${d.part('chestState')})');
      await s.cell(d, 'as made');
      await s.cell(st(d, 'ajar'), 'ajar', yaw: 0.2, pitch: -0.32);
      await s.cell(st(d, 'open'), 'open: inside', yaw: 0.3, pitch: -0.85);
      await s.cell(st(d, 'open'), 'open: behind', yaw: 2.6, pitch: -0.35);
    }
    await s.save('$out/chests.png');
    s = _Sheet('Chests: every colourway, closed and open');
    for (final base in [chestPresets[0], chestPresets[9]]) {
      for (final w in chestColorways) {
        final d = w.applyTo(base).copyWith(name: w.label);
        await s.cell(st(d, 'closed'), '${w.label} (${base.name})');
        await s.cell(st(d, 'open'), 'open', yaw: 0.3, pitch: -0.8);
      }
    }
    await s.save('$out/chest_colourways.png');
    s = _Sheet('Chests: every kind in every body it takes');
    for (final k in chestSpecs) {
      s.heading(k.label);
      for (final b in k.bodies) {
        final d = ItemKit.repair(
          ItemKit.startOf('chest')
              .withPart('chestType', k.id)
              .withPart('chestBody', b),
        );
        await s.cell(d, b);
      }
    }
    await s.save('$out/chest_bodies.png');
  });
}
