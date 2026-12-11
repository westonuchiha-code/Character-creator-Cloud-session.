// The clear vinyl jacket's sheets: each tint over contrasting tops, and
// each base body from the front, side, back and three quarters, zipped
// and open, plus a few poses (sorting). In the PS1 look and the clean one.
//
//   cd apps/character_creator && /opt/flutter/bin/flutter test tool/clear_jacket_sheet_test.dart --dart-define=OUT=/some/dir
//
// OUT is a folder: it gets tints, juno, kei, kid and poses (one per look).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;
import 'package:path/path.dart' as p;

const _out = String.fromEnvironment('OUT', defaultValue: 'clear_jacket_sheets');
const _cell = 440, _gap = 6, _head = 28, _perRow = 4;
const _bg = 0xFF4A5058;
const _jacket = 'jacket_clear_vinyl';
final _looks = [FacetLook.ps1, FacetLook.clean];

Camera _camera(Vector3 target, double span, double yaw, {double pitch = 0}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 8.0);

/// One picture: its title, the character, the camera's turn, and a pose.
typedef _Shot = (
  String,
  CharacterDesign,
  double yaw,
  void Function(FacetCharacter c)? pose,
);

Future<void> _sheet(String name, List<_Shot> shots, FacetLook look) async {
  final rows = (shots.length / _perRow).ceil();
  final w = _perRow * (_cell + _gap), h = _head + rows * (_cell + _gap);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text('$name: ${look.label}', 16).paint(canvas, const ui.Offset(6, 4));
  final r = Renderer();
  final keep = <ui.Image>[];
  for (final (i, (title, d, yaw, pose)) in shots.indexed) {
    expect(d.validate(), isEmpty, reason: title);
    final c = await instantiateFacet(FacetModel.build(d.toSpec(), look));
    pose?.call(c);
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(c.root);
    final s = c.model.spec;
    final mid = (s.hipsY + s.neckY) / 2 + 0.02;
    final cam = _camera(Vector3(0, mid, 0), (s.neckY - s.hipsY) * 2.5, yaw);
    final pr = ui.PictureRecorder();
    r.paint(
      ui.Canvas(pr),
      const ui.Size(_cell + 0.0, _cell + 0.0),
      scene,
      cam,
      look.render.copyWith(fog: false),
    );
    final pic = pr.endRecording();
    final img = await pic.toImage(_cell, _cell);
    pic.dispose();
    keep.add(img);
    final x = (i % _perRow) * (_cell + _gap) + 0.0,
        y = _head + (i ~/ _perRow) * (_cell + _gap) + 0.0;
    canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
    _text(title, 13).paint(canvas, ui.Offset(x + 4, y + 3));
    r.clearCache();
    c.dispose();
  }
  final sheet = await rec.endRecording().toImage(w, h);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  final file = File(p.join(_out, '${name}_${look.name}.png'));
  await file.writeAsBytes(png!.buffer.asUint8List());
  for (final i in keep) {
    i.dispose();
  }
  // ignore: avoid_print
  print('wrote ${file.path}');
}

/// [base] in the jacket: its [tint], trim colourway [way], over [top] in
/// that top's colourway [topWay].
CharacterDesign _wear(
  CharacterDesign base,
  String tint,
  int way, {
  String? top,
  int topWay = 0,
  bool open = false,
}) {
  final jacket = FacetParts.top(_jacket)!;
  final topPart = FacetParts.top(top ?? base.top)!;
  return base.copyWith(
    top: top,
    outer: _jacket,
    outerOpen: open,
    clear: {CharacterDesign.outerClear: tint},
    colors: {
      ...base.colors,
      if (topPart.colorways.isNotEmpty)
        ...topPart.colorways[topWay % topPart.colorways.length].colors,
      ...jacket.colorways[way % jacket.colorways.length].colors,
    },
  );
}

const _views = [
  ('front', 0.0),
  ('side', math.pi / 2),
  ('back', math.pi),
  ('3/4', 0.6),
];

/// The tints, each over a top that sets it off (top, its colourway, the
/// jacket's trim colourway).
const _pairs = [
  ('plastic.clear', 'tee_boxy_oversized', 2, 1),
  ('plastic.smoke', 'jersey_basketball_tank', 3, 4),
  ('plastic.purple', 'hoodie_pullover_kangaroo', 1, 3),
  ('plastic.green', 'shirt_chambray_button', 0, 6),
  ('plastic.blue', 'jersey_hockey', 2, 0),
  ('plastic.orange', 'tee_long_pocket', 0, 2),
  ('plastic.pink', 'sweat_crewneck_raglan', 0, 1),
];

void _arms(FacetCharacter c, double l, double r, {double bend = 0}) {
  c.joints['upperArmL']!.rotation = Quaternion.axisAngle(Vector3(0, 0, 1), l);
  c.joints['upperArmR']!.rotation = Quaternion.axisAngle(Vector3(0, 0, 1), -r);
  for (final n in ['lowerArmL', 'lowerArmR']) {
    c.joints[n]!.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -bend);
  }
}

void main() {
  setUpAll(() async {
    Directory(_out).createSync(recursive: true);
    final font = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (font.existsSync()) {
      final loader = FontLoader('Inter')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await loader.load();
    }
  });

  for (final look in _looks) {
    testWidgets('tints ${look.label}', (t) async {
      await t.runAsync(() async {
        await _sheet('tints', [
          for (final (tint, top, topWay, way) in _pairs)
            (
              '${clearTint(tint)!.label} over ${FacetParts.top(top)!.label}',
              _wear(junoDesign, tint, way, top: top, topWay: topWay),
              0.5,
              null,
            ),
          (
            'Worn as the top (its own vest), strawberry',
            junoDesign.copyWith(
              top: _jacket,
              clear: {CharacterDesign.outerClear: 'plastic.pink'},
              colors: {
                ...junoDesign.colors,
                ...FacetParts.top(_jacket)!.colorways[2].colors,
              },
            ),
            0.5,
            null,
          ),
          for (final (tint, top, topWay, way) in _pairs)
            (
              'Open: ${clearTint(tint)!.label}',
              _wear(
                junoDesign,
                tint,
                way,
                top: top,
                topWay: topWay,
                open: true,
              ),
              -0.45,
              null,
            ),
          (
            'Clear over the base top',
            _wear(junoDesign, 'plastic.clear', 0),
            -0.45,
            null,
          ),
        ], look);
      });
    });
    for (final (name, base, tint, top, way) in [
      ('juno', junoDesign, 'plastic.pink', 'tee_boxy_oversized', 1),
      ('kei', keiDesign, 'plastic.blue', 'hoodie_pullover_kangaroo', 2),
      ('kid', boDesign, 'plastic.green', 'jersey_basketball_tank', 5),
    ]) {
      testWidgets('$name ${look.label}', (t) async {
        await t.runAsync(() async {
          await _sheet(name, [
            for (final open in [false, true])
              for (final (view, yaw) in _views)
                (
                  '${open ? 'Open' : 'Zipped'}, $view',
                  _wear(base, tint, way, top: top, topWay: 2, open: open),
                  yaw,
                  null,
                ),
          ], look);
        });
      });
    }
    testWidgets('poses ${look.label}', (t) async {
      await t.runAsync(() async {
        final d = _wear(
          junoDesign,
          'plastic.orange',
          3,
          top: 'tee_boxy_oversized',
          topWay: 1,
        );
        final open = d.copyWith(outerOpen: true);
        await _sheet('poses', [
          ('Arms out, front', d, 0.0, (c) => _arms(c, 1.2, 1.2)),
          ('Arms out, back', d, math.pi, (c) => _arms(c, 1.2, 1.2)),
          ('Arms up, 3/4', d, 0.6, (c) => _arms(c, 2.4, 0.5, bend: 0.8)),
          ('Elbows bent, side', d, 1.4, (c) => _arms(c, 0.2, 0.2, bend: 1.5)),
          ('Open, arms out', open, 0.0, (c) => _arms(c, 1.2, 1.2)),
          (
            'Open, elbows bent',
            open,
            -0.6,
            (c) => _arms(c, 0.3, 0.3, bend: 1.5),
          ),
          (
            'Open, leaning',
            open,
            0.9,
            (c) {
              c.joints['spine']!.rotation = Quaternion.axisAngle(
                Vector3(1, 0, 0),
                0.5,
              );
              _arms(c, 0.5, 0.5, bend: 0.6);
            },
          ),
          (
            'Zipped, twisting',
            d,
            -0.9,
            (c) {
              c.joints['chest']!.rotation = Quaternion.axisAngle(
                Vector3(0, 1, 0),
                0.6,
              );
              _arms(c, 0.6, 0.3, bend: 1.0);
            },
          ),
        ], look);
      });
    });
  }
}
