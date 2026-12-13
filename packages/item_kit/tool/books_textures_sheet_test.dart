// Before/after sheet for the books' textures (the owner's photo tiles:
// cloth, leather, paper, gloss, metal) and the embossed / foil
// lettering, close up, drawn with engine3d's renderer (PS1 look).
//
// Run once on the old code with MODE=before (it keeps each picture in
// <OUT>/before), then on the new code with MODE=after: the sheet
// <OUT>/books_textures.png puts each before beside its after.
//
//   flutter test tool/books_textures_sheet_test.dart \
//     --dart-define=OUT=/some/dir --dart-define=MODE=before|after
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

const _cw = 300.0, _ch = 300.0;

void _text(ui.Canvas c, String s, double x, double y, {double size = 18}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4EFE2)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 3000));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

GameItemDesign _ready(String name) =>
    ItemKit.repair(ItemKit.presetsOf('book').firstWhere((b) => b.name == name));

/// The books on the sheet: (label, design, its lettering when the new
/// code has the style).
List<(String, GameItemDesign, String)> _books() => [
  (
    'Cloth novel, clasp',
    _ready('Hardcover Novel')
        .withPart('bookClosure', 'clasp')
        .withPart('bookCorners', 'caps'),
    'raised',
  ),
  ('Leather tome, gilt', _ready('Spell Tome'), 'foil'),
  ('Leather log, lock', _ready('Pirate Log'), 'pressed'),
  (
    'Paper cover',
    _ready('Cookbook').withPart('bookMaterial', 'paper'),
    'pressed',
  ),
  ('Glossy paperback', _ready('Paperback'), 'ink'),
  ('Spiral notebook', _ready('School Notebook'), 'foil'),
  ('Stapled comic', _ready('Comic Book'), 'ink'),
  ('Diary, strap', _ready('Diary'), 'raised'),
];

/// The close-ups: the cover, its hardware or corner, the spine.
const _views = ['cover', 'close', 'spine'];

ItemShot _shot(Item v, String view) {
  final (lo, hi) = v.model.info.bounds;
  switch (view) {
    case 'cover':
      return v.shot('label');
    case 'spine':
      final s = v.shot('cap');
      return ItemShot(s.target, s.span * 0.8, s.pitch, s.yaw);
    default:
      // The fore-edge's top corner and the middle of it, from the front
      // and a little to the fore side.
      final spine = v.model.info.points['spine']!;
      final foreX = spine.x < (lo.x + hi.x) / 2 ? hi.x : lo.x;
      final h = hi.y - lo.y;
      return ItemShot(
        Vector3(foreX - (foreX - spine.x) * 0.22, lo.y + h * 0.7, hi.z),
        math.max(0.07, h * 0.62),
        -0.3,
        foreX > spine.x ? 0.35 : -0.35,
      );
  }
}

Future<ui.Image> _render(GameItemDesign d, String view) async {
  final v = await buildItemNode(d);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    const ui.Rect.fromLTWH(0, 0, _cw, _ch),
    ui.Paint()..color = const ui.Color(0xFF6B6584),
  );
  c.drawRect(
    const ui.Rect.fromLTWH(0, _ch * 0.62, _cw, _ch * 0.38),
    ui.Paint()..color = const ui.Color(0xFF58A8A0),
  );
  final s = _shot(v, view);
  Renderer().paint(
    c,
    const ui.Size(_cw, _ch),
    Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)..root.add(v.root),
    s.camera(fov: 26),
    RenderOptions(lowRes: (_ch / 1.2).round(), fog: false),
  );
  v.dispose();
  return rec.endRecording().toImage(_cw.round(), _ch.round());
}

Future<void> _png(ui.Image img, String path) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'after');

  test('books textures sheet', () async {
    await _fonts();
    final books = _books();
    if (mode == 'before') {
      Directory('$out/before').createSync(recursive: true);
      for (final (i, (_, d, _)) in books.indexed) {
        for (final view in _views) {
          await _png(await _render(d, view), '$out/before/${i}_$view.png');
        }
      }
      return;
    }
    const head = 70.0, labelW = 150.0, gap = 16.0;
    final w = labelW + 2 * _views.length * _cw + gap;
    final h = head + books.length * (_ch + 8);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF4A4560),
    );
    _text(
      c,
      'Books: the owner\'s photo tiles and stamped lettering',
      20,
      8,
      size: 26,
    );
    _text(c, 'BEFORE: cover, hardware / corner, spine', labelW, 44);
    _text(c, 'AFTER: the same', labelW + _views.length * _cw + gap, 44);
    for (final (i, (label, d, letters)) in books.indexed) {
      final y = head + i * (_ch + 8);
      _text(c, label, 8, y + 8, size: 15);
      _text(c, 'letters: $letters', 8, y + 30, size: 13);
      final after = ItemKit.slot('bookLetters') == null
          ? d
          : ItemKit.repair(d.withPart('bookLetters', letters));
      for (final (k, view) in _views.indexed) {
        final f = File('$out/before/${i}_$view.png');
        if (f.existsSync()) {
          final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
          final img = (await codec.getNextFrame()).image;
          c.drawImage(img, ui.Offset(labelW + k * _cw, y), ui.Paint());
        }
        c.drawImage(
          await _render(after, view),
          ui.Offset(labelW + (_views.length + k) * _cw + gap, y),
          ui.Paint(),
        );
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    await _png(img, '$out/books_textures.png');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
