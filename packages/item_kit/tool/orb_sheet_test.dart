// The review sheet for the orb family, drawn with engine3d's renderer
// (PS1 look): the ready-made orbs from three sides, then the shapes,
// patterns (in clear glass and solid), sparkle, materials, colourways,
// stands, the jar and bowl, and the sizes.
//
//   flutter test tool/orb_sheet_test.dart --dart-define=OUT=/some/dir
//
// Writes orbs_1.png (ready-made) and orbs_2.png (the rows).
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

GameItemDesign _orb(
  String kind, {
  Map<String, String> parts = const {},
  ItemColorway? way,
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => ItemKit.repair(
  GameItemDesign(
    name: 'Sheet',
    family: 'orb',
    parts: {'orbKind': kind, ...parts},
    colors: {...?way?.colors, ...colors},
    sliders: sliders,
  ),
);

const _cw = 210.0, _ch = 190.0, _per = 9;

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

  test('orb family sheet', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    var s = _Sheet('Orb family (Item Creator): ready-made, three sides');
    for (final d in orbPresets) {
      await s.cell(d, d.name);
      await s.cell(d, 'behind', yaw: 3.4, pitch: -0.15);
      await s.cell(d, 'from above', yaw: 1.6, pitch: -1.0);
    }
    await s.save('$out/orbs_1.png');

    s = _Sheet('Orb family (Item Creator): what it is made of');
    s.heading('Shapes, and squash and stretch');
    for (final o in ItemKit.slot('orbShape')!.options) {
      await s.cell(
        _orb(
          'shooter',
          parts: {'orbShape': o.id, 'orbPattern': 'twist'},
          way: orbColorways[6],
        ),
        o.label,
      );
    }
    for (final (v, label) in const [(-1.0, 'squashed'), (1.0, 'stretched')]) {
      await s.cell(
        _orb('bouncy', way: orbColorways[3], sliders: {'orbSquash': v}),
        label,
      );
    }

    s.heading('Patterns in clear glass (the colour is inside)');
    for (final o in ItemKit.slot('orbPattern')!.options) {
      await s.cell(
        _orb(
          'shooter',
          parts: {'orbPattern': o.id, 'orbMaterial': 'core', 'orbMix': 'three'},
          way: orbColorways[0],
        ),
        o.label,
      );
    }
    s.heading('The same patterns, solid glossy');
    for (final o in ItemKit.slot('orbPattern')!.options) {
      await s.cell(
        _orb(
          'shooter',
          parts: {
            'orbPattern': o.id,
            'orbMaterial': 'gloss',
            'orbMix': 'three',
          },
          way: orbColorways[2],
        ),
        o.label,
      );
    }
    s.heading('Twist, pattern size, colours and sparkle');
    for (final (sl, label) in const [
      ({'orbTwist': -1.0}, 'twist: least'),
      ({'orbTwist': 1.0}, 'twist: most'),
      ({'orbDetail': -1.0}, 'small'),
      ({'orbDetail': 1.0}, 'big'),
    ]) {
      await s.cell(
        _orb('marble', way: orbColorways[0], sliders: sl),
        "cat's eye, $label",
      );
    }
    for (final m in const ['one', 'two', 'three']) {
      await s.cell(
        _orb(
          'marble',
          parts: {'orbPattern': 'twist', 'orbMix': m},
          way: orbColorways[3],
        ),
        'stripes: $m',
      );
    }
    for (final (sp, mat) in const [
      ('glitter', 'core'),
      ('aventurine', 'core'),
      ('glitter', 'gloss'),
      ('aventurine', 'tinted'),
    ]) {
      await s.cell(
        _orb(
          'shooter',
          parts: {'orbPattern': 'solid', 'orbSparkle': sp, 'orbMaterial': mat},
          way: orbColorways[5],
        ),
        '$sp ($mat)',
      );
    }

    s.heading('Materials (plain, and with a swirl)');
    for (final o in ItemKit.slot('orbMaterial')!.options) {
      await s.cell(
        _orb(
          'shooter',
          parts: {'orbMaterial': o.id, 'orbPattern': 'solid'},
          way: orbColorways[4],
        ),
        o.label,
      );
    }
    for (final o in ItemKit.slot('orbMaterial')!.options) {
      await s.cell(
        _orb(
          'shooter',
          parts: {'orbMaterial': o.id, 'orbPattern': 'swirl', 'orbMix': 'two'},
          way: orbColorways[8],
        ),
        '${o.label}, swirl',
      );
    }

    s.heading('Colourways (one calm set: River Stone)');
    const looks = [
      ('swirl', 'core'),
      ('lava', 'gloss'),
      ('twist', 'gloss'),
      ('lava', 'glow'),
      ('patch', 'rubber'),
      ('onion', 'gloss'),
      ('wave', 'core'),
      ('agate', 'gloss'),
      ('swirl', 'opal'),
      ('agate', 'stone'),
    ];
    for (final (i, w) in orbColorways.indexed) {
      await s.cell(
        _orb(
          'shooter',
          parts: {
            'orbPattern': looks[i].$1,
            'orbMaterial': looks[i].$2,
            'orbMix': 'three',
          },
          way: w,
        ),
        w.label,
      );
    }

    s.heading('Stands, a jar and a bowl');
    for (final o in ItemKit.slot('orbStand')!.options) {
      if (o.id == 'none') continue;
      await s.cell(
        _orb(
          'crystal',
          parts: {'orbStand': o.id, 'orbPattern': 'swirl', 'orbMix': 'two'},
          way: orbColorways[3],
        ),
        o.label,
      );
    }
    await s.cell(
      _orb(
        'gem',
        parts: {'orbStand': 'claw', 'orbShape': 'egg'},
        way: orbColorways[1],
      ),
      'egg in a claw',
    );
    await s.cell(
      _orb(
        'eye',
        parts: {'orbStand': 'cup', 'orbShape': 'disc'},
        way: orbColorways[2],
      ),
      'lozenge on a cup',
    );
    for (final (kind, group, way) in const [
      ('marble', 'jar', 0),
      ('bouncy', 'jar', 3),
      ('bead', 'bowl', 6),
      ('pearl', 'bowl', 8),
    ]) {
      await s.cell(
        _orb(kind, parts: {'orbGroup': group}, way: orbColorways[way]),
        '$group: ${orbKindOf(kind).label.toLowerCase()}',
      );
    }

    s.heading('Kinds and sizes (each framed to fit)');
    for (final k in orbKinds) {
      final d = _orb(k.id, way: orbColorways[orbKinds.indexOf(k) % 7]);
      await s.cell(
        d,
        '${k.label}, ${buildItemModel(d).info.game['diameterMm']} mm',
      );
    }
    for (final (kind, v) in const [('bead', -1.0), ('crystal', 1.0)]) {
      final d = _orb(kind, way: orbColorways[0], sliders: {'orbSize': v});
      await s.cell(
        d,
        '${orbKindOf(kind).label}, '
        '${buildItemModel(d).info.game['diameterMm']} mm',
      );
    }
    await s.save('$out/orbs_2.png');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
