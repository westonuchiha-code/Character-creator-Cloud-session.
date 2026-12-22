// The review sheet for the desk toys (the ray gun vape, for show only),
// drawn with engine3d's renderer (PS1 look): each colourway lying on a
// desk, from the front, from above, from behind and close.
//
//   flutter test tool/desk_sheet_test.dart --dart-define=OUT=/some/dir
//
// Writes desk_toys.png.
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
    double zoom = 1.25,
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

  test('desk toy sheet', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    final s = _Sheet('Desk toys (Item Creator): the ray gun vape, for show');
    for (final d in deskPresets) {
      s.heading(d.name);
      await s.cell(d, 'on the desk', yaw: 0.35, pitch: -0.75);
      await s.cell(d, 'front', yaw: 0, pitch: -0.15);
      await s.cell(d, 'from above', yaw: 0, pitch: -1.45);
      await s.cell(d, 'behind', yaw: 3.4, pitch: -0.4);
    }
    await s.save('$out/desk_toys.png');
  });
}
