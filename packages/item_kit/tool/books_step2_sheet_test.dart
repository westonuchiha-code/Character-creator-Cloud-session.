// Review sheet for books: the Cover Studio's covers (front and spine, at
// the PS1 size, each texel drawn 3 x 3) across its layouts, lettering
// finishes and materials; the wear slider; the finer looks' size; then
// the parts and six ready-made books in 3D from two sides (engine3d's
// renderer, PS1 look), and the picture library in a row. Written as
// books_art_pass2.png.
//
//   flutter test tool/books_step2_sheet_test.dart --dart-define=OUT=/some/dir
//     [--dart-define=PART=covers|parts]   (one half only, for a quick look)
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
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
        'bookEmblem': 'pic_lantern',
      },
      colors: {'bookCover': 0xFF1F7A72, 'bookMetal': 0xFFF0C030},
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
      colors: {'bookCover': 0xFF7A1F26},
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
      colors: {'bookCover': 0xFF234BB8, 'bookPages': 0xFFF4EFE2},
      wear: 0.7,
    ),
  ),
  (
    'full_illustration / ink / glossy',
    _bk(
      'paperback',
      'Neon Orchard',
      {
        'bookLayout': 'full_illustration',
        'bookLetters': 'ink',
        'bookEmblem': 'pic_monorail',
      },
      colors: {
        'bookCover': 0xFF4A38B0,
        'bookAccent': 0xFFE8761E,
        'bookInk': 0xFFF0C445,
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
      colors: {'bookCover': 0xFF3B2418, 'bookMetal': 0xFFD9A93A},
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
        'bookCover': 0xFFDD7C96,
        'bookAccent': 0xFF234BB8,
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
      colors: {'bookCover': 0xFFB9CC36, 'bookAccent': 0xFFE2437F},
    ),
  ),
  (
    'masthead_top / ink / glossy',
    _bk(
      'comic',
      'Comet Kids',
      {
        'bookLayout': 'masthead_top',
        'bookLetters': 'ink',
        'bookEmblem': 'pic_robot',
      },
      colors: {
        'bookCover': 0xFFE8761E,
        'bookAccent': 0xFF234BB8,
        'bookInk': 0xFFF0C445,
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
        'bookEmblem': 'pic_ship',
      },
      colors: {
        'bookCover': 0xFF2A9DB5,
        'bookAccent': 0xFFC8402E,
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
      colors: {'bookCover': 0xFF26262B, 'bookAccent': 0xFFE8761E},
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
        'bookCover': 0xFF234BB8,
        'bookAccent': 0xFFF0C445,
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
      colors: {'bookCover': 0xFFB89C6C},
      wear: 0.9,
    ),
  ),
  (
    'masthead_top / ink / manga',
    _bk(
      'manga',
      'まほうのくに',
      {
        'bookLayout': 'masthead_top',
        'bookLetters': 'ink',
        'bookEmblem': 'pic_cat',
      },
      colors: {
        'bookCover': 0xFF8FCDB0,
        'bookAccent': 0xFFC8402E,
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
      colors: {'bookCover': 0xFF4A38B0, 'bookMetal': 0xFFD9A93A},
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
        'bookEmblem': 'pic_lighthouse',
      },
      colors: {'bookCover': 0xFF1F7A72, 'bookPages': 0xFFE6D9A8},
      wear: 0.6,
    ),
  ),
  (
    'classic band (before) / ink / glossy',
    _bk(
      'paperback',
      'Glass Parade',
      {'bookLayout': 'band', 'bookEmblem': 'pic_tram'},
      colors: {
        'bookCover': 0xFF2A9DB5,
        'bookAccent': 0xFFE2437F,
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
        'bookCover': 0xFF4A38B0,
        'bookAccent': 0xFFB9CC36,
        'bookObi': 0xFFF0C445,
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
      colors: {'bookCover': 0xFFE8761E, 'bookMetal': 0xFFC9CED8},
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
      colors: {'bookCover': 0xFFDD7C96, 'bookMetal': 0xFFD9A93A},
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
      colors: {'bookCover': 0xFF1F7A72, 'bookAccent': 0xFFF0C445},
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
      colors: {'bookCover': 0xFF7A1F26},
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
      colors: {'bookCover': 0xFF234BB8, 'bookAccent': 0xFFE2437F},
    ),
  ),
];

/// One book at steps of the wear slider: (label, design).
List<(String, GameItemDesign)> _wear() => [
  for (final w in [0.0, 0.35, 0.7, 1.0])
    (
      'cloth, gilt: wear ${w.toStringAsFixed(2)}',
      _bk(
        'novel',
        'Paper Lanterns',
        {
          'bookLayout': 'title_top_frame',
          'bookLetters': 'foil',
          'bookMaterial': 'cloth',
          'bookEmblem': 'moth',
        },
        colors: {'bookCover': 0xFF1F2B5C, 'bookMetal': 0xFFD9A93A},
        wear: w,
      ),
    ),
  for (final w in [0.0, 0.5, 1.0])
    (
      'paperback: wear ${w.toStringAsFixed(2)}',
      _bk(
        'paperback',
        'Rust Parade',
        {'bookLayout': 'full_illustration', 'bookLetters': 'ink'},
        colors: {
          'bookCover': 0xFFC8452E,
          'bookAccent': 0xFFF0C445,
          'bookInk': 0xFFF7E9C8,
        },
        wear: w,
      ),
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const part = String.fromEnvironment('PART');

  test('books art pass sheet', () async {
    await _fonts();
    const zoom = 3.0, cellW = 440.0, cellH = 96 * zoom + 46, per = 4;
    final covers = part == 'parts' ? <(String, GameItemDesign)>[] : _covers();
    final wears = part == 'parts' ? <(String, GameItemDesign)>[] : _wear();
    final rows3d = part == 'covers'
        ? <(String, List<(String, GameItemDesign)>)>[]
        : [
            ('Parts, two sides each', _parts()),
            (
              'Ready-made books',
              [
                for (final name in [
                  'Hardcover Novel',
                  'Spell Tome',
                  'Paperback',
                  'Diary',
                  'Pirate Log',
                  'Cookbook',
                ])
                  (
                    name,
                    ItemKit.repair(
                      ItemKit.presetsOf('book')
                          .firstWhere((d) => d.name == name),
                    ),
                  ),
              ],
            ),
          ];
    const pw = 270.0, ph = 270.0;
    const wearH = 96 * zoom + 70, cleanH = 192 * 2 + 70;
    const libCell = 28 * zoom + 12, libPer = 16;
    final libH =
        50 + ((coverPrints.length + libPer - 1) ~/ libPer) * (libCell + 22);
    final coverRows = (covers.length + per - 1) ~/ per;
    final w = math.max(per * cellW + 20, 20 + libPer * (libCell + 12));
    final h =
        60 +
        coverRows * cellH +
        (covers.isEmpty ? 0 : wearH + cleanH + libH) +
        rows3d.length * (60 + 2 * ph + 40);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF4A4560),
    );
    _text(
      c,
      'Books, art pass 2: Cover Studio covers (PS1 size, front + spine, 3x)',
      20,
      14,
      size: 24,
    );
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.none;
    Future<void> draw(CoverImage im, double x, double y, double z) async {
      c.drawImageRect(
        await _image(im),
        ui.Rect.fromLTWH(0, 0, im.w.toDouble(), im.h.toDouble()),
        ui.Rect.fromLTWH(x, y, im.w * z, im.h * z),
        paint,
      );
    }

    for (final (i, (label, d)) in covers.indexed) {
      final x = 10 + (i % per) * cellW, y = 56 + (i ~/ per) * cellH;
      final front = paintCover(d);
      final spine = paintCover(d, side: CoverSide.spine);
      final rtl = d.part('bookType') == 'manga';
      await draw(spine, rtl ? x + front.w * zoom + 4 : x, y, zoom);
      await draw(front, rtl ? x : x + spine.w * zoom + 4, y, zoom);
      _text(c, label, x, y + front.h * zoom + 4, size: 13);
      _text(
        c,
        '${front.w}x${front.h}, ${front.colours.length} colours',
        x,
        y + front.h * zoom + 22,
        size: 12,
      );
    }
    var y = 60 + coverRows * cellH;
    if (covers.isNotEmpty) {
      _text(c, 'The wear slider (PS1 size, 3x)', 20, y, size: 22);
      for (final (i, (label, d)) in wears.indexed) {
        final x = 10 + i * 250.0;
        await draw(paintCover(d), x, y + 34, zoom);
        _text(c, label, x, y + 38 + 96 * zoom, size: 12);
      }
      y += wearH.round();
      _text(
        c,
        'The finer looks\' size (twice the texels each way, 2x)',
        20,
        y,
        size: 22,
      );
      for (final (i, n) in [0, 1, 2, 4, 5, 10].indexed) {
        final x = 10 + i * 290.0;
        await draw(paintCover(covers[n].$2, clean: true), x, y + 34, 2);
      }
      y += cleanH.round();
      _text(
        c,
        'The picture library (each dot a texel, 3x; key, second colour, light)',
        20,
        y,
        size: 22,
      );
      const inks = [0, 0xFF1E1B26, 0xFFC8402E, 0xFFF4EFE2];
      const grounds = [0xFF2A9DB5, 0xFFD9952A, 0xFF8FCDB0, 0xFFDD7C96];
      for (final (i, p) in coverPrints.indexed) {
        final x = 10 + (i % libPer) * (libCell + 12);
        final yy = y + 38 + (i ~/ libPer) * (libCell + 22);
        c.drawRect(
          ui.Rect.fromLTWH(x, yy, libCell, libCell),
          ui.Paint()..color = ui.Color(grounds[i % grounds.length]),
        );
        final ox = x + ((libCell - p.w * zoom) / 2).floorToDouble();
        final oy = yy + ((libCell - p.h * zoom) / 2).floorToDouble();
        for (var py = 0; py < p.h; py++) {
          for (var px = 0; px < p.w; px++) {
            final k = p.at(px, py);
            if (k == 0) continue;
            c.drawRect(
              ui.Rect.fromLTWH(ox + px * zoom, oy + py * zoom, zoom, zoom),
              ui.Paint()..color = ui.Color(inks[k]),
            );
          }
        }
        _text(c, p.label, x, yy + libCell + 3, size: 10);
      }
      y += libH.round();
    }
    final renderer = Renderer();
    for (final (heading, books) in rows3d) {
      _text(c, heading, 20, y, size: 22);
      y += 36;
      for (final (i, (label, d)) in books.indexed) {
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
      y += (2 * ph + 64).round();
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/books_art_pass2.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
