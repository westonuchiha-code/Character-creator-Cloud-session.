// Review sheets for the potion and drink family, drawn with engine3d's
// renderer (PS1 look):
//   progress   every container as it comes
//   progress2  containers, caps, liquids and floaties
//   final      every container, caps, liquids (Orbitz vs boba side by
//              side), label styles, slider examples, the ready-made set
//
//   flutter test tool/item_sheet_test.dart --dart-define=OUT=/some/dir
//     --dart-define=SHEET=progress|progress2|final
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
    String shot = 'full',
    String? label,
    double time = 0,
  }) async {
    final v = await buildItemNode(d);
    v.animate(time);
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw, ch));
    // (A two-tone back so clear glass reads.)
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

  Future<void> save(String path) async {
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

const _liquids = [
  0xFFE8304E,
  0xFF2D6BFF,
  0xFFA8E61D,
  0xFFFF8A1F,
  0xFF8A4BFF,
  0xFF19D3F0,
  0xFFFF3EA5,
  0xFFF2E26B,
  0xFF5FE07A,
];

GameItemDesign _d(
  String container, {
  Map<String, String> parts = const {},
  Map<String, int> colors = const {},
  Map<String, double> sliders = const {},
  int i = 0,
}) => ItemKit.repair(
  itemColorways[i % itemColorways.length].applyTo(
    GameItemDesign(
      name: container,
      parts: {
        'container': container,
        'label': 'wrap',
        'clarity': 'translucent',
        'brand': brands[i % brands.length],
        'pattern': const [
          'stripes',
          'dots',
          'lightning',
          'fruit',
          'script',
          'stars',
          'waves',
        ][i % 7],
        ...parts,
      },
      colors: {'liquid': _liquids[i % _liquids.length], ...colors},
      sliders: sliders,
    ),
  ),
);

String _label(String slot, String id) => ItemKit.slot(slot)!.option(id)!.label;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const which = String.fromEnvironment('SHEET', defaultValue: 'final');

  test('item sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cw = 200.0, ch = 250.0, per = 9;
    final ids = containerIds;
    final rowsC = (ids.length + per - 1) ~/ per;

    if (which == 'progress') {
      final s = _Sheet(
        cw * per,
        60 + ch * rowsC + 10,
        'Potion & drink creator - progress: every container (its usual cap)',
      );
      for (final (i, c) in ids.indexed) {
        await s.cell(
          _d(c, i: i),
          (i % per) * cw,
          60 + (i ~/ per) * ch,
          cw,
          ch,
          shot: 'item',
          label: containerOf(c).label,
        );
      }
      await s.save('$out/potions_progress.png');
      return;
    }

    var y = 60.0;
    final caps = capOptions.map((o) => o.id).toList();
    const clar = ['clear', 'translucent', 'cloudy', 'opaque'];
    final h = which == 'progress2'
        ? 60 + (40 + ch * rowsC) + (40 + ch * 2) + (40 + ch) + 10
        : 60 + 6 * 36 + ch * 12 + 10;
    final s = _Sheet(
      cw * per,
      h,
      which == 'progress2'
          ? 'Potion & drink creator - progress 2: containers, caps, liquids, floaties'
          : 'Potion & drink creator: containers, caps, liquids, floaties, labels, sliders, ready-made',
    );
    s.heading('Containers', y);
    for (final (i, c) in ids.indexed) {
      await s.cell(
        _d(c, i: i),
        (i % per) * cw,
        y + 36 + (i ~/ per) * ch,
        cw,
        ch,
        shot: 'item',
        label: containerOf(c).label,
      );
    }
    y += 36 + ch * rowsC;
    s.heading('Caps (on a long-neck, a can and a juice box)', y);
    var k = 0;
    for (final cap in caps) {
      final host = cap == 'tab'
          ? 'can12'
          : cap == 'spout'
          ? 'pouch'
          : cap == 'ramune'
          ? 'ramune'
          : 'longneck';
      await s.cell(
        _d(
          host,
          i: k,
          parts: {
            'cap': cap,
            'label': 'none',
            if (host == 'longneck') 'material': 'glass',
          },
        ),
        (k % per) * cw,
        y + 36 + (k ~/ per) * ch,
        cw,
        ch,
        shot: 'cap',
        label: _label('cap', cap),
      );
      k++;
    }
    y += 36 + ch * ((k + per - 1) ~/ per);
    s.heading(
      'Liquids: clear, see-through, cloudy, cola; glow; smoke; fizz; Orbitz vs boba',
      y,
    );
    final liq = [
      for (final c in clar)
        (
          _d('elixir', i: 1, parts: {'clarity': c, 'label': 'none'}),
          _label('clarity', c),
        ),
      (
        _d(
          'flask',
          i: 0,
          parts: {'glow': 'on', 'label': 'none', 'cap': 'cork'},
        ),
        'Glowing',
      ),
      (
        _d(
          'flask',
          i: 4,
          parts: {'smoke': 'on', 'label': 'none', 'clarity': 'clear'},
          colors: {'smoke': 0xFFFF3EA5},
        ),
        'Vape smoke',
      ),
      (
        _d(
          'longneck',
          i: 5,
          parts: {'fizz': 'on', 'label': 'none', 'clarity': 'clear'},
        ),
        'Fizzy',
      ),
      (
        _d(
          'orbitz',
          i: 3,
          parts: {'floaties': 'orbitz', 'label': 'none', 'clarity': 'clear'},
          sliders: {'count': 16},
        ),
        'ORBITZ: drift',
      ),
      (
        _d(
          'milk',
          i: 5,
          parts: {
            'floaties': 'boba',
            'label': 'none',
            'clarity': 'cloudy',
            'cap': 'boba',
          },
          colors: {'liquid': 0xFFD8CDB4, 'floaty': 0xFF26262B},
          sliders: {'count': 16},
        ),
        'BOBA: sink',
      ),
    ];
    for (final (j, (d, name)) in liq.indexed) {
      await s.cell(
        d,
        (j % per) * cw,
        y + 36 + (j ~/ per) * ch,
        cw,
        ch,
        shot: 'item',
        label: name,
      );
    }
    y += 36 + ch * ((liq.length + per - 1) ~/ per);
    if (which == 'progress2') {
      await s.save('$out/potions_progress2.png');
      return;
    }
    s.heading('Label styles, neck label, tag, condensation, frost, emboss', y);
    final labels = [
      for (final l in ['wrap', 'sleeve', 'printed', 'sticker'])
        (_d('pet', i: 2, parts: {'label': l}), _label('label', l)),
      (_d('can16', i: 3, parts: {'label': 'printed'}), 'Printed can'),
      (
        _d('sake', i: 6, parts: {'label': 'none', 'neckLabel': 'tag'}),
        'Hanging tag',
      ),
      (
        _d(
          'longneck',
          i: 1,
          parts: {'label': 'wrap', 'neckLabel': 'band', 'chill': 'drops'},
        ),
        'Neck label + drops',
      ),
      (
        _d('embossed', i: 7, parts: {'label': 'none', 'emboss': 'creature'}),
        'Lizard emboss',
      ),
      (
        _d(
          'embossed',
          i: 4,
          parts: {'label': 'none', 'emboss': 'scales', 'chill': 'frost'},
        ),
        'Scales + frost',
      ),
    ];
    for (final (j, (d, name)) in labels.indexed) {
      await s.cell(
        d,
        (j % per) * cw,
        y + 36,
        cw,
        ch,
        shot: 'item',
        label: name,
      );
    }
    y += 36 + ch;
    s.heading(
      'Sliders: height, width, size, neck length, neck width, shoulder (low / high)',
      y,
    );
    final sl = ['height', 'width', 'size', 'neckLen', 'neckWidth', 'shoulder'];
    var j = 0;
    for (final id in sl) {
      for (final v in [-1.0, 1.0]) {
        if (j >= per * 2) break;
        await s.cell(
          _d('longneck', i: j, sliders: {id: v}),
          (j % per) * cw,
          y + 36 + (j ~/ per) * ch,
          cw,
          ch,
          shot: 'item',
          label: '$id ${v < 0 ? 'low' : 'high'}',
        );
        j++;
      }
    }
    y += 36 + ch * 2;
    s.heading('Ready-made', y);
    for (final (n, d) in gameItemPresets.indexed) {
      await s.cell(
        d,
        (n % per) * cw,
        y + 36 + (n ~/ per) * ch,
        cw,
        ch,
        label: d.name,
      );
    }
    y += 36 + ch * ((gameItemPresets.length + per - 1) ~/ per);
    await s.save('$out/potions_items.png');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
