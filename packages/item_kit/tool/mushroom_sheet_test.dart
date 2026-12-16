// The review sheets for the mushroom family, drawn with engine3d's
// renderer (PS1 look): the ready-made mushrooms; the parts, each group on
// its own sheet; and combinations (every cap with every stem, every
// pattern on every form, how many together).
//
//   flutter test tool/mushroom_sheet_test.dart --dart-define=OUT=/some/dir
//   (--dart-define=SHEETS=presets,caps,under,stems,extras,forms,combos)
//
// Writes mushrooms_<sheet>.png.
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

GameItemDesign _m(
  String form, {
  Map<String, String> parts = const {},
  ItemColorway? way,
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
}) => ItemKit.repair(
  GameItemDesign(
    name: 'Sheet',
    family: 'mushroom',
    parts: {'mushForm': form, ...parts},
    colors: {...?(way ?? mushColorways[0]).colors, ...colors},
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

const _capForms = [
  'convex',
  'flat',
  'bell',
  'cone',
  'umbrella',
  'wavy',
  'funnel',
  'morel',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const only = String.fromEnvironment('SHEETS');
  bool want(String s) => only.isEmpty || only.split(',').contains(s);

  test('mushroom family sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    if (want('presets')) {
      final s = _Sheet(
        'Mushrooms (Item Creator): ready-made, front, side and above',
      );
      for (final d in mushPresets) {
        final r = ItemKit.repair(d);
        await s.cell(r, d.name, yaw: 0.35, pitch: -0.2);
        await s.cell(r, 'side', yaw: 1.7, pitch: -0.12);
        await s.cell(r, 'above', yaw: 0.6, pitch: -0.95);
      }
      await s.save('$out/mushrooms_presets.png');
    }

    if (want('forms')) {
      final s = _Sheet('Mushrooms: every kind, in each colourway');
      s.heading('Every kind (its own parts)');
      for (final o in ItemKit.slot('mushForm')!.options) {
        await s.cell(_m(o.id, way: mushColorways[0]), o.label);
      }
      s.heading('Colourways (on a round cap with spots, and on coral)');
      for (final w in mushColorways) {
        await s.cell(
          _m(
            'convex',
            parts: {'mushSurface': 'spots', 'mushRing': 'ring'},
            way: w,
          ),
          w.label,
        );
      }
      for (final w in mushColorways) {
        await s.cell(_m('coral', way: w), w.label);
      }
      s.heading('Sizes and sliders (round cap)');
      for (final (id, v) in const [
        ('mushSize', -1.0),
        ('mushSize', 1.0),
        ('mushWidth', -1.0),
        ('mushWidth', 1.0), //
        ('mushHeight', -1.0),
        ('mushHeight', 1.0),
        ('mushLean', -1.0),
        ('mushLean', 1.0),
      ]) {
        await s.cell(
          _m('convex', parts: {'mushSurface': 'spots'}, sliders: {id: v}),
          '$id $v',
          zoom: 1.4,
        );
      }
      await s.save('$out/mushrooms_forms.png');
    }

    if (want('caps')) {
      final s = _Sheet('Mushrooms: every cap pattern on every form it takes');
      for (final f in ItemKit.slot('mushForm')!.options) {
        s.heading(f.label);
        final probe = _m(f.id);
        for (final o in ItemKit.slot('mushSurface')!.optionsFor(probe)) {
          await s.cell(
            _m(
              f.id,
              parts: {'mushSurface': o.id},
              way:
                  mushColorways[(f.id.length + o.id.length) %
                      mushColorways.length],
            ),
            o.label,
            yaw: 0.4,
            pitch: -0.45,
          );
        }
      }
      await s.save('$out/mushrooms_caps.png');
    }

    if (want('under')) {
      final s = _Sheet('Mushrooms: undersides (from below) on every cap');
      for (final f in _capForms) {
        s.heading(ItemKit.slot('mushForm')!.option(f)!.label);
        final probe = _m(f);
        for (final o in ItemKit.slot('mushUnder')!.optionsFor(probe)) {
          await s.cell(
            _m(
              f,
              parts: {'mushUnder': o.id},
              way: mushColorways[3],
              colors: {'mushUnder': 0xFFF2D7A8},
            ),
            o.label,
            yaw: 0.5,
            pitch: 0.9,
          );
        }
        await s.cell(
          _m(
            f,
            parts: {'mushUnder': 'gills'},
            way: mushColorways[3],
            colors: {'mushUnder': 0xFFF2D7A8},
          ),
          'side',
          yaw: 1.6,
          pitch: -0.05,
        );
      }
      await s.save('$out/mushrooms_under.png');
    }

    if (want('stems')) {
      final s = _Sheet('Mushrooms: stems and rings on every cap');
      for (final f in _capForms) {
        s.heading(ItemKit.slot('mushForm')!.option(f)!.label);
        final probe = _m(f);
        for (final st in ItemKit.slot('mushStem')!.optionsFor(probe)) {
          final rings = ItemKit.slot('mushRing')!
              .optionsFor(_m(f, parts: {'mushStem': st.id}));
          final ring = rings[(st.id.length) % rings.length].id;
          await s.cell(
            _m(
              f,
              parts: {'mushStem': st.id, 'mushRing': ring},
              way: mushColorways[6],
            ),
            '${st.label}${ring == 'none' ? '' : ', $ring'}',
            yaw: 0.5,
            pitch: -0.1,
          );
        }
      }
      await s.save('$out/mushrooms_stems.png');
    }

    if (want('extras')) {
      final s = _Sheet(
        'Mushrooms: drips, drops, net veil, eyes and glow on every form that takes them',
      );
      for (final f in ItemKit.slot('mushForm')!.options) {
        final probe = _m(f.id);
        final drips = ItemKit.slot('mushDrips')!.optionsFor(probe);
        final veils = ItemKit.slot('mushVeil')!.optionsFor(probe);
        final eyes = ItemKit.slot('mushEyes')!.optionsFor(probe);
        if (drips.length + veils.length + eyes.length <= 3) continue;
        s.heading(f.label);
        for (final o in drips.skip(1)) {
          await s.cell(
            _m(
              f.id,
              parts: {'mushDrips': o.id},
              way: mushColorways[o.id == 'ink' ? 7 : 0],
            ),
            o.label,
          );
        }
        for (final o in veils.skip(1)) {
          await s.cell(
            _m(f.id, parts: {'mushVeil': o.id}, way: mushColorways[9]),
            o.label,
          );
        }
        for (final o in eyes.skip(1)) {
          await s.cell(
            _m(f.id, parts: {'mushEyes': o.id}, way: mushColorways[4]),
            o.label,
            yaw: 0.15,
            pitch: -0.15,
          );
        }
      }
      s.heading('Glow (every kind)');
      for (final f in ItemKit.slot('mushForm')!.options) {
        await s.cell(
          _m(f.id, parts: {'mushGlow': 'on'}, way: mushColorways[7]),
          f.label,
        );
      }
      await s.save('$out/mushrooms_extras.png');
    }

    if (want('combos')) {
      final s = _Sheet(
        'Mushrooms: combinations (one to five together; parts at once)',
      );
      for (final f in ItemKit.slot('mushForm')!.options) {
        final probe = _m(f.id);
        final groups = ItemKit.slot('mushGroup')!.optionsFor(probe);
        if (groups.length < 2) continue;
        s.heading(f.label);
        for (final g in groups) {
          await s.cell(
            _m(
              f.id,
              parts: {
                'mushGroup': g.id,
                'mushEyes': f.id == 'bell' ? 'one' : 'none',
              },
              way: mushColorways[(f.id.length) % 10],
              sliders: {'mushLean': 0.3},
            ),
            g.label,
            zoom: 1.15,
          );
        }
      }
      s.heading('Everything at once');
      var i = 0;
      for (final f in _capForms) {
        for (final g in const ['one', 'three', 'five']) {
          i++;
          await s.cell(
            _m(
              f,
              parts: {
                'mushGroup': g,
                'mushSurface': const [
                  'spots',
                  'scales',
                  'frosted',
                  'stripes',
                ][i % 4],
                'mushRing': i.isEven ? 'skirt' : 'ring',
                'mushStem': const [
                  'bulb',
                  'shaggy',
                  'volva',
                  'stout',
                  'slender',
                ][i % 5],
                'mushDrips': i % 3 == 0 ? 'bleeding' : 'ink',
                'mushVeil': 'net',
                'mushEyes': i % 2 == 0 ? 'two' : 'one',
                'mushUnder': i % 3 == 1 ? 'teeth' : 'gills',
              },
              way: mushColorways[i % 10],
              sliders: {'mushLean': i.isEven ? 0.8 : -0.6},
            ),
            '$f, $g',
            zoom: 1.15,
          );
        }
      }
      await s.save('$out/mushrooms_combos.png');
    }
  });
}
