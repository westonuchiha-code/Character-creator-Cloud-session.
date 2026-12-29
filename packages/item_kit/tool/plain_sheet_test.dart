// The review sheets for the plain items (healing and cures, repairs and
// supplies, key items, scrap), drawn with engine3d's renderer (PS1 look):
// each kind in every colourway, then its first colourway from the front,
// from above, from behind, new and worn out. (Their inventory icons, small:
// apps/character_creator/tool/small_icon_sheet_test.dart.)
//
//   flutter test tool/plain_sheet_test.dart --dart-define=OUT=/some/dir
//       [--dart-define=FAMILY=cure] [--dart-define=ONLY=pillBottle]
//       [--dart-define=WAYS=true]  (only the colourways)
//
// Writes plain_<family>.png.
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

const _cw = 250.0, _ch = 210.0, _per = 6;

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
  const family = String.fromEnvironment('FAMILY');
  const only = String.fromEnvironment('ONLY');
  const waysOnly = bool.fromEnvironment('WAYS');

  test('every kind asked for is a kind', () {
    for (final k in only.split(',').where((k) => k.isNotEmpty)) {
      expect(plainKind(k), isNotNull, reason: 'ONLY=$k is no plain kind');
    }
  });

  for (final (fam, label, _) in plainFamilies) {
    if (family.isNotEmpty && fam != family) continue;
    test('plain item sheet: $fam', () async {
      await _fonts();
      Directory(out).createSync(recursive: true);
      final s = _Sheet('$label (Item Creator, plain items)');
      for (final k in plainKindsOf(fam)) {
        if (only.isNotEmpty && !only.split(',').contains(k.id)) continue;
        GameItemDesign of(PlainWay w, [double wear = plainWearRest]) =>
            GameItemDesign(
              name: k.label,
              family: fam,
              parts: {'${fam}Kind': k.id, '${fam}Way': '${k.id}.${w.id}'},
              sliders: {'${fam}Wear': wear},
            );
        s.heading('${k.label}: ${k.note}');
        final flat = k.rests == 'side';
        for (final w in k.ways) {
          await s.cell(of(w), w.label, yaw: 0.5, pitch: flat ? -0.7 : -0.3);
        }
        if (waysOnly) continue;
        final d = of(k.ways.first);
        await s.cell(d, 'front', yaw: 0, pitch: -0.08);
        await s.cell(d, 'behind', yaw: 3.5, pitch: -0.35);
        if (s.col != 0) {
          s.col = 0;
          s.y += _ch;
        }
        await s.cell(d, 'from above', yaw: 0, pitch: -1.45);
        await s.cell(d, 'side', yaw: 1.57, pitch: -0.15);
        await s.cell(
          of(k.ways.first, 0),
          'new',
          yaw: 0.5,
          pitch: flat ? -0.7 : -0.3,
          zoom: 0.95,
        );
        await s.cell(
          of(k.ways.last, 1),
          'worn out',
          yaw: 0.5,
          pitch: flat ? -0.7 : -0.3,
          zoom: 0.95,
        );
        // (The pictures a photograph can take.)
        if (ItemKit.slot('${fam}Picture') case final pics?
            when pics.when?.call(d) ?? true) {
          if (s.col != 0) {
            s.col = 0;
            s.y += _ch;
          }
          for (final o in pics.options) {
            if (!(pics.allowed?.call(d).contains(o.id) ?? true)) continue;
            await s.cell(
              d.copyWith(parts: {...d.parts, pics.id: o.id}),
              o.label,
              yaw: 0,
              pitch: -1.3,
              zoom: 1.1,
            );
          }
        }
      }
      await s.save('$out/plain_$fam.png');
    });
  }
}
