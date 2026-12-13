// Review sheet for books, step 2: the Cover Studio's covers (front and
// spine, at the PS1 size, each texel drawn 3 x 3) across its layouts,
// lettering finishes and materials, then the new parts on 3D books from
// two sides (engine3d's renderer, PS1 look).
//
//   flutter test tool/books_step2_sheet_test.dart --dart-define=OUT=/some/dir
//     [--dart-define=PART=covers|parts]   (one half only, for a quick look)
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void _text(ui.Canvas c, String s, double x, double y, {double size = 16}) {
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

GameItemDesign _bk(
  String type,
  String title,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  double wear = 0,
}) => ItemKit.repair(
  GameItemDesign(
    name: title,
    family: 'book',
    parts: {'bookType': type, ...parts},
    colors: colors,
    sliders: {'bookWear': wear},
    text: title,
  ),
);

Future<ui.Image> _image(CoverImage c) async {
  final px = Uint32List(c.w * c.h);
  for (var i = 0; i < px.length; i++) {
    final v = c.px[i];
    // ARGB to the RGBA bytes decodeImageFromPixels reads.
    px[i] = (v & 0xFF00FF00) | ((v >> 16) & 0xFF) | ((v & 0xFF) << 16);
  }
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    px.buffer.asUint8List(),
    c.w,
    c.h,
    ui.PixelFormat.rgba8888,
    done.complete,
  );
  return done.future;
}

/// The covers: (label, design).
List<(String, GameItemDesign)> _covers() => [
  (
    'title_top_frame / gilt / cloth',
    _bk(
      'novel',
      'Moss & Lantern',
      {
        'bookLayout': 'title_top_frame',
        'bookLetters': 'foil',
        'bookMaterial': 'cloth',
      },
      colors: {'bookCover': 0xFF2AA39A, 'bookMetal': 0xFFF0C030},
      wear: 0.5,
    ),
  ),
  (
    'title_center_plain / blind / leather',
    _bk(
      'novel',
      'Quiet Engine',
      {
        'bookLayout': 'title_center_plain',
        'bookLetters': 'pressed',
        'bookMaterial': 'leather',
      },
      colors: {'bookCover': 0xFF8B0F1E},
    ),
  ),
  (
    'label_pasted / ink / cloth',
    _bk(
      'novel',
      'Salt Harbour',
      {
        'bookLayout': 'label_pasted',
        'bookLetters': 'ink',
        'bookMaterial': 'cloth',
      },
      colors: {'bookCover': 0xFF2D6BFF, 'bookPages': 0xFFF4EFE2},
      wear: 0.7,
    ),
  ),
  (
    'full_illustration / ink / glossy',
    _bk(
      'paperback',
      'Neon Orchard',
      {'bookLayout': 'full_illustration', 'bookLetters': 'ink'},
      colors: {
        'bookCover': 0xFF8A4BFF,
        'bookAccent': 0xFFFF8A1F,
        'bookInk': 0xFFFFE36E,
      },
    ),
  ),
  (
    'emblem_center / gilt / leather',
    _bk(
      'tome',
      'Ashen Tides',
      {
        'bookLayout': 'emblem_center',
        'bookLetters': 'foil',
        'bookEmblem': 'eye',
      },
      colors: {'bookCover': 0xFF3B1A12, 'bookMetal': 0xFFD9A93A},
      wear: 0.8,
    ),
  ),
  (
    'border_panel / ink / paper',
    _bk(
      'novel',
      'Fox & Kettle',
      {
        'bookLayout': 'border_panel',
        'bookLetters': 'ink',
        'bookMaterial': 'paper',
        'bookEmblem': 'flower',
      },
      colors: {
        'bookCover': 0xFFF58BB4,
        'bookAccent': 0xFF2D6BFF,
        'bookInk': 0xFF26262B,
      },
    ),
  ),
  (
    'spine_bands / embossed / board',
    _bk(
      'notebook',
      'Science Notes',
      {
        'bookLayout': 'spine_bands',
        'bookLetters': 'raised',
        'bookMaterial': 'board',
      },
      colors: {'bookCover': 0xFFA8E61D, 'bookAccent': 0xFFFF3EA5},
    ),
  ),
  (
    'masthead_top / ink / glossy',
    _bk(
      'comic',
      'Comet Kids',
      {'bookLayout': 'masthead_top', 'bookLetters': 'ink'},
      colors: {
        'bookCover': 0xFFFF8A1F,
        'bookAccent': 0xFF2D6BFF,
        'bookInk': 0xFFFFE36E,
      },
    ),
  ),
  (
    'title_bottom_band / ink / paper',
    _bk(
      'picture',
      'Velvet Meadow',
      {
        'bookLayout': 'title_bottom_band',
        'bookLetters': 'ink',
        'bookMaterial': 'paper',
      },
      colors: {
        'bookCover': 0xFF19D3F0,
        'bookAccent': 0xFFD23A2E,
        'bookInk': 0xFFF4EFE2,
      },
    ),
  ),
  (
    'split_colour / paper label / cloth',
    _bk(
      'novel',
      'Copper Atlas',
      {
        'bookLayout': 'split_colour',
        'bookLetters': 'label',
        'bookMaterial': 'cloth',
      },
      colors: {'bookCover': 0xFF26262B, 'bookAccent': 0xFFFF8A1F},
      wear: 0.4,
    ),
  ),
  (
    'all_over_pattern / gilt / paper',
    _bk(
      'novel',
      'Amber Signal',
      {
        'bookLayout': 'all_over_pattern',
        'bookLetters': 'foil',
        'bookMaterial': 'paper',
      },
      colors: {
        'bookCover': 0xFF2D6BFF,
        'bookAccent': 0xFFFFE36E,
        'bookMetal': 0xFFF0C030,
      },
    ),
  ),
  (
    'title_top_frame / blind / board',
    _bk(
      'notebook',
      'Field Log',
      {
        'bookLayout': 'title_top_frame',
        'bookLetters': 'raised',
        'bookMaterial': 'board',
      },
      colors: {'bookCover': 0xFFC9B48A},
      wear: 0.9,
    ),
  ),
  (
    'masthead_top / ink / manga',
    _bk(
      'manga',
      'まほうのくに',
      {'bookLayout': 'masthead_top', 'bookLetters': 'ink'},
      colors: {
        'bookCover': 0xFFA9E6C9,
        'bookAccent': 0xFFD23A2E,
        'bookInk': 0xFF26262B,
      },
    ),
  ),
  (
    'label_pasted / gilt / leather',
    _bk(
      'notebook',
      'Moon Diary',
      {
        'bookLayout': 'label_pasted',
        'bookLetters': 'foil',
        'bookMaterial': 'leather',
      },
      colors: {'bookCover': 0xFF8A4BFF, 'bookMetal': 0xFFD9A93A},
    ),
  ),
  (
    'emblem_center / paper label / cloth',
    _bk(
      'tome',
      'Wild Compass',
      {
        'bookLayout': 'emblem_center',
        'bookLetters': 'label',
        'bookMaterial': 'cloth',
        'bookEmblem': 'none',
      },
      colors: {'bookCover': 0xFF2AA39A, 'bookPages': 0xFFE6D9A8},
      wear: 0.6,
    ),
  ),
  (
    'classic band (before) / ink / glossy',
    _bk(
      'paperback',
      'Glass Parade',
      {'bookLayout': 'band', 'bookEmblem': 'sun'},
      colors: {
        'bookCover': 0xFF19D3F0,
        'bookAccent': 0xFFFF3EA5,
        'bookInk': 0xFF26262B,
      },
      wear: 0.35,
    ),
  ),
];

/// The parts on 3D books: (label, design).
List<(String, GameItemDesign)> _parts() => [
  (
    'Obi band (manga)',
    _bk(
      'manga',
      'ロボットだいさくせん',
      {'bookObi': 'obi', 'bookLayout': 'masthead_top'},
      colors: {
        'bookCover': 0xFF8A4BFF,
        'bookAccent': 0xFFA8E61D,
        'bookObi': 0xFFFFE36E,
      },
    ),
  ),
  (
    'Index tabs + metal rings',
    _bk(
      'notebook',
      'Service Manual',
      {
        'bookSpine': 'rings',
        'bookTabs': 'tabs',
        'bookMaterial': 'board',
        'bookLayout': 'title_top_frame',
      },
      colors: {'bookCover': 0xFFFF8A1F, 'bookMetal': 0xFFC9CED8},
    ),
  ),
  (
    'Padlock strap (diary)',
    _bk(
      'notebook',
      'Moon Diary',
      {
        'bookClosure': 'padlock',
        'bookLayout': 'emblem_center',
        'bookEmblem': 'moon',
        'bookLetters': 'foil',
      },
      colors: {'bookCover': 0xFFF58BB4, 'bookMetal': 0xFFD9A93A},
    ),
  ),
  (
    'Clear cover + price sticker',
    _bk(
      'paperback',
      'Lazy Kettle',
      {
        'bookJacket': 'clear',
        'bookSticker': 'price',
        'bookLayout': 'full_illustration',
      },
      colors: {'bookCover': 0xFF2AA39A, 'bookAccent': 0xFFFFE36E},
    ),
  ),
  (
    'Library label + tape',
    _bk(
      'novel',
      'Hollow Thunder',
      {
        'bookLabel': 'library',
        'bookTape': 'tape',
        'bookLayout': 'label_pasted',
        'bookSpine': 'rounded',
      },
      colors: {'bookCover': 0xFF8B0F1E},
      wear: 0.6,
    ),
  ),
  (
    'Everything on a novel',
    _bk(
      'novel',
      'Midnight Garden',
      {
        'bookJacket': 'clear',
        'bookObi': 'obi',
        'bookLabel': 'library',
        'bookSticker': 'price',
        'bookTabs': 'tabs',
        'bookTape': 'tape',
        'bookSpine': 'flat',
        'bookLayout': 'split_colour',
      },
      colors: {'bookCover': 0xFF2D6BFF, 'bookAccent': 0xFFFF3EA5},
    ),
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const part = String.fromEnvironment('PART');

  test('books step 2 sheet', () async {
    await _fonts();
    const zoom = 3.0, cellW = 440.0, cellH = 96 * zoom + 46, per = 4;
    final covers = part == 'parts' ? <(String, GameItemDesign)>[] : _covers();
    final parts = part == 'covers' ? <(String, GameItemDesign)>[] : _parts();
    const pw = 270.0, ph = 270.0;
    final coverRows = (covers.length + per - 1) ~/ per;
    final w = per * cellW + 20;
    final h = 60 + coverRows * cellH + (parts.isEmpty ? 0 : 60 + 2 * ph + 40);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF4A4560),
    );
    _text(
      c,
      'Books step 2: Cover Studio covers (PS1 size, front + spine, 3x), '
      'then the new parts',
      20,
      14,
      size: 24,
    );
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.none;
    for (final (i, (label, d)) in covers.indexed) {
      final x = 10 + (i % per) * cellW, y = 56 + (i ~/ per) * cellH;
      final front = paintCover(d);
      final spine = paintCover(d, side: CoverSide.spine);
      final rtl = d.part('bookType') == 'manga';
      final fi = await _image(front), si = await _image(spine);
      final sx = rtl ? x + front.w * zoom + 4 : x;
      final fx = rtl ? x : x + spine.w * zoom + 4;
      c.drawImageRect(
        si,
        ui.Rect.fromLTWH(0, 0, spine.w.toDouble(), spine.h.toDouble()),
        ui.Rect.fromLTWH(sx, y, spine.w * zoom, spine.h * zoom),
        paint,
      );
      c.drawImageRect(
        fi,
        ui.Rect.fromLTWH(0, 0, front.w.toDouble(), front.h.toDouble()),
        ui.Rect.fromLTWH(fx, y, front.w * zoom, front.h * zoom),
        paint,
      );
      _text(c, label, x, y + front.h * zoom + 4, size: 13);
      _text(
        c,
        '${front.w}x${front.h}, ${front.colours.length} colours',
        x,
        y + front.h * zoom + 22,
        size: 12,
      );
    }
    if (parts.isNotEmpty) {
      var y = 60 + coverRows * cellH;
      _text(c, 'New parts, two sides each', 20, y, size: 22);
      y += 36;
      final renderer = Renderer();
      for (final (i, (label, d)) in parts.indexed) {
        final v = await buildItemNode(d);
        final x = 10 + i * (pw + 30) / 1.0;
        // From the spine's side, then from the fore-edge's, higher up.
        final toSpine = d.part('bookType') == 'manga' ? 1.0 : -1.0;
        for (final (k, (yaw, pitch)) in [
          (0.7 * toSpine, -0.22),
          (-0.75 * toSpine, -0.5),
        ].indexed) {
          final cx = x, cy = y + k * (ph + 6);
          c.save();
          c.translate(cx, cy);
          c.clipRect(const ui.Rect.fromLTWH(0, 0, pw, ph));
          c.drawRect(
            const ui.Rect.fromLTWH(0, 0, pw, ph),
            ui.Paint()..color = const ui.Color(0xFF6B6584),
          );
          c.drawRect(
            const ui.Rect.fromLTWH(0, ph * 0.62, pw, ph * 0.38),
            ui.Paint()..color = const ui.Color(0xFF58A8A0),
          );
          final s = v.shot('item');
          renderer.paint(
            c,
            const ui.Size(pw, ph),
            Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)..root.add(v.root),
            ItemShot(s.target, s.span * 1.1, pitch, yaw).camera(fov: 26),
            RenderOptions(lowRes: (ph / 1.2).round(), fog: false),
          );
          c.restore();
          renderer.clearCache();
        }
        _text(c, label, x, y + 2 * ph + 12, size: 14);
        v.dispose();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/books_step2.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
