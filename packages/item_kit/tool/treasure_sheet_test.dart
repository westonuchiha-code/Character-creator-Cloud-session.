// Review sheets for keys, coins and gems, drawn with engine3d's renderer
// (PS1 look):
//   keys1   every key bow (first keys)
//   half    bows, bits, shafts, collars, finishes, coins so far
//   books   the Books family: every type (front/spine), the new parts,
//           the ready-made books, titles (English, kana, spine close-up)
//   final   every part per family, the ready-made sets, the Type page
//           is drawn by the app's layout tool
//
//   flutter test tool/treasure_sheet_test.dart --dart-define=OUT=/some/dir
//     --dart-define=SHEET=keys1|half|final|books
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

const _bg = 0xFF4A4560;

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

class _Sheet {
  _Sheet(this.w, this.h, String title) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, title, 20, 14, size: 30);
  }
  final double w, h;
  final rec = ui.PictureRecorder();
  late final canvas = ui.Canvas(rec);
  final renderer = Renderer();

  Future<void> cell(
    GameItemDesign d,
    double x,
    double y,
    double cw,
    double ch, {
    String shot = 'item',
    String? label,
  }) async {
    final v = await buildItemNode(d);
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw, ch));
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, cw, ch),
      ui.Paint()..color = const ui.Color(0xFF6B6584),
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, ch * 0.62, cw, ch * 0.38),
      ui.Paint()..color = const ui.Color(0xFF58A8A0),
    );
    final s = v.shot(shot);
    renderer.paint(
      canvas,
      ui.Size(cw, ch),
      Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)..root.add(v.root),
      ItemShot(
        s.target,
        s.span * 1.05,
        s.pitch,
        s.yaw,
      ).camera(fov: 26 * (ch / cw).clamp(0.5, 1.0)),
      RenderOptions(lowRes: (ch / 1.4).round(), fog: false),
    );
    canvas.restore();
    renderer.clearCache();
    v.dispose();
    if (label != null) _text(canvas, label, x + 6, y + ch - 24, size: 16);
  }

  void heading(String s, double y) => _text(canvas, s, 20, y, size: 24);

  Future<void> save(String path, [double? used]) async {
    final img = await rec.endRecording().toImage(
      w.round(),
      (used ?? h).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

GameItemDesign _k(
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => ItemKit.repair(
  GameItemDesign(
    name: 'k',
    family: 'key',
    parts: parts,
    colors: colors,
    sliders: sliders,
  ),
);

GameItemDesign _c(
  Map<String, String> parts, {
  Map<String, int> colors = const {},
}) => ItemKit.repair(
  GameItemDesign(name: 'c', family: 'coin', parts: parts, colors: colors),
);

GameItemDesign _g(
  Map<String, String> parts, {
  Map<String, int> colors = const {},
}) => ItemKit.repair(
  GameItemDesign(name: 'g', family: 'gem', parts: parts, colors: colors),
);

String _l(String slot, String id) => ItemKit.slot(slot)!.option(id)!.label;

/// Lays [items] out [per] to a row under [title] from [y]; returns the
/// next free y.
Future<double> _grid(
  _Sheet s,
  String title,
  double y,
  List<(GameItemDesign, String)> items, {
  int per = 8,
  double cw = 220,
  double ch = 260,
  String shot = 'item',
}) async {
  s.heading(title, y);
  y += 36;
  for (final (i, (d, label)) in items.indexed) {
    await s.cell(
      d,
      (i % per) * cw,
      y + (i ~/ per) * ch,
      cw,
      ch,
      shot: shot,
      label: label,
    );
  }
  return y + ((items.length + per - 1) ~/ per) * ch + 10;
}

GameItemDesign _bk(
  String type,
  Map<String, String> parts, {
  Map<String, int> colors = const {},
  String text = '',
  String name = 'b',
}) => ItemKit.repair(
  GameItemDesign(
    name: name,
    family: 'book',
    parts: {'bookType': type, ...parts},
    colors: colors,
    text: text,
  ),
);

/// The Books family: types, new parts, ready-made books, titles.
Future<void> _booksSheet(String out) async {
  const cw = 200.0, ch = 250.0, per = 6;
  final types = ItemKit.slot('bookType')!.options;
  final presets = ItemKit.presetsOf('book');
  GameItemDesign ready(String name) =>
      ItemKit.repair(presets.firstWhere((b) => b.name == name));
  final tome = ready('Spell Tome');
  final diary = ready('Diary');
  final plainNovel = _bk(
    'novel',
    {'bookCorners': 'plain', 'bookClosure': 'none', 'bookRibbon': 'none'},
    colors: {
      'bookCover': 0xFF2D6BFF,
      'bookAccent': 0xFFFFE36E,
      'bookInk': 0xFFF4EFE2,
    },
    text: 'Ashen Tides',
  );
  final rows = <(String, List<(GameItemDesign, String, String)>)>[
    (
      'Corners',
      [
        (plainNovel, 'plain', 'item'),
        (plainNovel.withPart('bookCorners', 'caps'), 'metal caps', 'item'),
        (diary.withPart('bookCorners', 'caps'), 'caps on a diary', 'item'),
        (ready('Picture Book'), 'picture book caps', 'item'),
        (tome.withPart('bookCorners', 'plain'), 'tome, no caps', 'item'),
        (tome, 'tome, caps + clasp', 'item'),
      ],
    ),
    (
      'Closures',
      [
        (
          plainNovel.withPart('bookClosure', 'strap'),
          'strap and buckle',
          'item',
        ),
        (plainNovel.withPart('bookClosure', 'clasp'), 'clasp', 'item'),
        (plainNovel.withPart('bookClosure', 'lock'), 'lock', 'item'),
        (diary.withPart('bookClosure', 'lock'), 'diary lock', 'item'),
        (tome.withPart('bookClosure', 'strap'), 'tome strap', 'item'),
        (tome.withPart('bookClosure', 'lock'), 'tome lock', 'item'),
      ],
    ),
    (
      'Ribbon',
      [
        (plainNovel.withPart('bookRibbon', 'ribbon'), 'ribbon', 'item'),
        (diary, 'diary ribbon', 'item'),
        (
          ready('Picture Book').withPart('bookRibbon', 'ribbon'),
          'picture ribbon',
          'item',
        ),
        (tome.withPart('bookRibbon', 'ribbon'), 'tome ribbon', 'item'),
        (
          ItemKit.repair(
            GameItemDesign(
              family: 'book',
              name: 'x',
              parts: {'bookType': 'comic', 'bookRibbon': 'ribbon'},
            ),
          ),
          'comic: none allowed',
          'item',
        ),
        (
          plainNovel.withPart('bookRibbon', 'ribbon'),
          'ribbon, fore-edge side',
          'cap',
        ),
      ],
    ),
    (
      'Emblems and layouts',
      [
        for (final e in [
          'star',
          'moon',
          'eye',
          'sword',
          'flower',
          'skull',
          'sun',
        ])
          (plainNovel.withPart('bookEmblem', e), e, 'front'),
        (plainNovel.withPart('bookLayout', 'plain'), 'big title', 'front'),
        (plainNovel.withPart('bookBorder', 'line'), 'frame', 'front'),
        (plainNovel.withPart('bookBorder', 'double'), 'double frame', 'front'),
        (
          _bk(
            'comic',
            {'bookLayout': 'panels'},
            text: 'Comet Kids',
            colors: {
              'bookCover': 0xFF8A4BFF,
              'bookAccent': 0xFFFFE36E,
              'bookInk': 0xFFF4EFE2,
            },
          ),
          'panels',
          'front',
        ),
        (
          ready('Magazine').withPart('bookLayout', 'panels'),
          'magazine panels',
          'front',
        ),
      ],
    ),
    (
      'Colourways',
      [
        for (final w in bookColorways)
          (
            w.applyTo(
              _bk('novel', {
                'bookEmblem': 'star',
                'bookBorder': 'line',
              }, text: 'Moss & Lantern'),
            ),
            w.label,
            'front',
          ),
      ],
    ),
  ];
  const typeRows = 4;
  var height = 60.0 + typeRows * 340 + 30;
  for (final (_, items) in rows) {
    height += 40 + ((items.length + per - 1) ~/ per) * ch;
  }
  height += 40 + ((presets.length + per - 1) ~/ per) * ch;
  height += 40 + 2 * 300;
  final s = _Sheet(cw * per, height, 'Books - final');
  s.heading('Every type: front and spine side', 56);
  var y = 96.0;
  for (final (i, o) in types.indexed) {
    final d = ItemKit.repair(
      presets.firstWhere((b) => b.part('bookType') == o.id),
    );
    final x = (i % 2) * cw * 3, yy = y + (i ~/ 2) * 340;
    await s.cell(d, x, yy, cw * 1.5, 340, shot: 'item', label: o.label);
    await s.cell(
      d,
      x + cw * 1.5,
      yy,
      cw * 1.5,
      340,
      shot: 'cap',
      label: 'spine side',
    );
  }
  y += typeRows * 340 + 10;
  for (final (title, items) in rows) {
    s.heading(title, y);
    y += 40;
    for (final (i, (d, label, shot)) in items.indexed) {
      await s.cell(
        d,
        (i % per) * cw,
        y + (i ~/ per) * ch,
        cw,
        ch,
        shot: shot,
        label: label,
      );
    }
    y += ((items.length + per - 1) ~/ per) * ch;
  }
  s.heading('Ready-made books', y);
  y += 40;
  for (final (i, b) in presets.indexed) {
    await s.cell(
      ItemKit.repair(b),
      (i % per) * cw,
      y + (i ~/ per) * ch,
      cw,
      ch,
      shot: 'item',
      label: b.name,
    );
  }
  y += ((presets.length + per - 1) ~/ per) * ch;
  s.heading('Titles: English, kana, spines close up', y);
  y += 40;
  const th = 300.0;
  final titled = [
    (ready('Hardcover Novel'), 'label', 'English, on a band'),
    (ready('Magazine'), 'label', 'English, big title'),
    (ready('Manga Volume'), 'label', 'kana'),
    (ready('Robot Manga'), 'label', 'katakana, panels'),
  ];
  for (final (i, (d, shot, label)) in titled.indexed) {
    await s.cell(
      d,
      (i % 4) * (cw * per / 4),
      y,
      cw * per / 4,
      th,
      shot: shot,
      label: label,
    );
  }
  y += th;
  final spines = [
    ready('Hardcover Novel'),
    ready('Spell Tome'),
    ready('Manga Volume'),
    ready('Robot Manga'),
    ready('Diary'),
    ready('Comic Book'),
  ];
  for (final (i, d) in spines.indexed) {
    await s.cell(d, i * cw, y, cw, th, shot: 'cap', label: 'spine: ${d.name}');
  }
  await s.save('$out/books_final.png', y + th);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const which = String.fromEnvironment('SHEET', defaultValue: 'final');
  const finishes = ['brass', 'bronze', 'rusty', 'chrome', 'worn'];

  test('treasure sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    if (which == 'books') {
      await _booksSheet(out);
      return;
    }

    final bows = ItemKit.slot('bow')!.options;
    final bowItems = [
      for (final (i, o) in bows.indexed)
        (
          _k(
            {'bow': o.id, 'keyFinish': finishes[i % 5]},
            colors: {
              'keyCap': const [0xFFFF3EA5, 0xFF19D3F0, 0xFFA8E61D][i % 3],
            },
          ),
          o.label,
        ),
    ];

    if (which == 'keys1') {
      final s = _Sheet(
        220.0 * 8,
        60 + 36 + 260.0 * 2 + 10,
        'Key creator - first keys: every bow (its usual stem and bit)',
      );
      await _grid(s, 'Bows', 60, bowItems);
      await s.save('$out/keysgems_progress.png');
      return;
    }

    final bits = [
      for (final o in ItemKit.slot('bit')!.options)
        (_k({'bow': 'ring', 'bit': o.id}), o.label),
    ];
    final stems = [
      for (final o in ItemKit.slot('shaft')!.options)
        (_k({'bow': 'clover', 'shaft': o.id, 'collar': 'none'}), o.label),
      for (final o in ItemKit.slot('collar')!.options)
        (_k({'bow': 'heart', 'collar': o.id}), 'Collar: ${o.label}'),
    ];
    final looks = [
      for (final f in finishes)
        (_k({'bow': 'crown', 'keyFinish': f}), _l('keyFinish', f)),
      for (final c in ['plastic', 'clear', 'glow'])
        (
          _k({'bow': 'flower', 'bowCover': c}, colors: {'keyCap': 0xFFFF8A1F}),
          _l('bowCover', c),
        ),
      for (final e in ['ring', 'tag', 'charm', 'fob', 'card'])
        (_k({'bow': 'oval', 'keyExtra': e}), _l('keyExtra', e)),
    ];
    final shapes = [
      for (final o in ItemKit.slot('coinShape')!.options)
        (
          _c({'coinShape': o.id, 'faceFront': coinIcons[o.id.length % 12].id}),
          o.label,
        ),
      for (final o in ItemKit.slot('rim')!.options)
        (_c({'rim': o.id, 'coinFinish': 'silver'}), 'Rim: ${o.label}'),
    ];

    if (which == 'half') {
      final s = _Sheet(220.0 * 8, 3000, 'Keys done, coins next - progress 2');
      var y = await _grid(s, 'Bows', 60, bowItems);
      y = await _grid(s, 'Bits', y, bits, shot: 'front');
      y = await _grid(s, 'Shafts and collars', y, stems);
      y = await _grid(
        s,
        'Metals, bow finishes, extras',
        y,
        looks,
        shot: 'full',
      );
      y = await _grid(s, 'Coins: shapes and rims', y, shapes, shot: 'front');
      await s.save('$out/keysgems_progress2.png', y);
      return;
    }

    final faces = [
      for (final o in coinIcons)
        (_c({'faceFront': o.id, 'coinFinish': 'gold'}), o.label),
      for (final st in ['printed', 'holo'])
        for (final bg in ['burst', 'spiral', 'checker', 'stars'])
          (
            _c(
              {
                'coinShape': 'pog',
                'faceStyle': st,
                'faceBg': bg,
                'faceFront': 'skull',
              },
              colors: {
                'coinColor': 0xFFF2E26B,
                'coinInk': 0xFFFF3EA5,
                'coinInk2': 0xFF2E3A6E,
              },
            ),
            '${_l('faceStyle', st)}, ${_l('faceBg', bg)}',
          ),
    ];
    final metals = [
      for (final o in ItemKit.slot('coinFinish')!.options)
        if (o.id != 'card')
          (
            _c(
              {'coinFinish': o.id, 'faceFront': 'crown'},
              colors: {'coinColor': 0xFF2AA39A},
            ),
            o.label,
          ),
      for (final e in ['stack', 'token', 'ticket'])
        (_c({'coinExtra': e}), _l('coinExtra', e)),
    ];
    final cuts = [
      for (final (i, o) in ItemKit.slot('cut')!.options.indexed)
        (
          _g(
            {'cut': o.id},
            colors: {'gem': gemSwatches[i * 2 % gemSwatches.length]},
          ),
          o.label,
        ),
      for (final o in ItemKit.slot('gemClarity')!.options)
        (
          _g({'cut': 'round', 'gemClarity': o.id}, colors: {'gem': 0xFF3460F4}),
          o.label,
        ),
      (
        _g({'cut': 'oval', 'gemGlow': 'on'}, colors: {'gem': 0xFF5FE07A}),
        'Inner glow',
      ),
      for (final c in ['round', 'pear', 'emerald', 'cabochon'])
        for (final st in ['prong', 'bezel'])
          (
            _g(
              {
                'cut': c,
                'setting': st,
                'setFinish': st == 'prong' ? 'gold' : 'silver',
              },
              colors: {'gem': 0xFFE8304E},
            ),
            '${_l('cut', c)}, ${_l('setting', st)}',
          ),
    ];
    final ready = [
      for (final f in ['key', 'coin', 'gem'])
        for (final d in ItemKit.presetsOf(f)) (ItemKit.repair(d), d.name),
    ];
    final s = _Sheet(
      220.0 * 10,
      4420,
      'Keys, coins and gems - every part and the ready-made sets',
    );
    var y = await _grid(s, 'Key bows', 60, bowItems, per: 10);
    y = await _grid(s, 'Key bits, shafts, collars', y, [
      ...bits,
      ...stems,
    ], per: 10);
    y = await _grid(
      s,
      'Key metals, bow finishes, extras',
      y,
      looks,
      per: 10,
      shot: 'full',
    );
    y = await _grid(
      s,
      'Coin shapes and rims',
      y,
      shapes,
      per: 10,
      shot: 'front',
    );
    y = await _grid(
      s,
      'Coin faces: stamped icons, POG prints, holo foil',
      y,
      faces,
      per: 10,
      shot: 'front',
    );
    y = await _grid(
      s,
      'Coin materials and extras',
      y,
      metals,
      per: 10,
      shot: 'full',
    );
    y = await _grid(s, 'Gems: cuts, clarity, glow, settings', y, cuts, per: 10);
    y = await _grid(
      s,
      'Ready-made keys, coins and gems',
      y,
      ready,
      per: 10,
      shot: 'full',
    );
    await s.save('$out/keysgems_parts.png', y);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
