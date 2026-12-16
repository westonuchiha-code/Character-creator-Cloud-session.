// Wild tufts sheet: the 'wildTufts' hair (with the mutton chops beard) on
// every base character from the front, 3/4, side and back; a row of its
// colourways; a row under hats; a row on wide and narrow faces.
//
//   cd apps/character_creator && flutter test tool/wild_tufts_sheet_test.dart --dart-define=OUT=../../review/hair/wild_tufts.png
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'wild_tufts.png');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _hair = 'wildTufts';
const _cell = 240, _gap = 6, _label = 22, _head = 30, _margin = 10;
const _bg = 0xFF3A3F47;

Camera _headCamera(FacetSpec s, double yaw, double pitch, {double span = 2.3}) {
  const fov = 26.0;
  final hh = s.head.height;
  final target = Vector3(0, s.height - hh * 0.45, 0);
  final dist = span * hh / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov);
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
)..layout();

CharacterDesign _who(String name) =>
    facetBaseDesigns.firstWhere((d) => d.name == name);

CharacterDesign _dress(
  CharacterDesign d, {
  String? beard = 'muttonChops',
  Map<String, int>? colors,
  String? hat,
  double? width,
}) {
  final colorway = FacetParts.hair(_hair)!.colorways.first.colors;
  // (A colourway sets the hair and its shine; the shade follows them.)
  final own = {...d.colors}
    ..remove(ColorChannel.hairShade)
    ..remove(ColorChannel.hairRoots);
  return d.copyWith(
    hair: _hair,
    colors: {...own, ...colorway, ...?colors},
    face: FaceDesign.fromJson({
      ...d.face.toJson(),
      'beard': ?beard,
      'width': ?width,
    }),
    accessories: hat == null
        ? d.accessories
        : {...d.accessories, PartSlot.head: hat},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('wild tufts sheet', () async {
    final l = FontLoader('Inter');
    for (final path in [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      r'C:\Windows\Fonts\segoeui.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();

    final look = FacetLook.named(_look);
    final options = GraphicsSafety.stage(look).copyWith(fog: false);
    const views = [
      ('front', 0.0),
      ('3/4', 0.75),
      ('side', math.pi / 2),
      ('back', math.pi),
    ];
    final colorways = FacetParts.hair(_hair)!.colorways;
    // (Row title, cells: label, design, yaw.)
    final rows = <(String, List<(String, CharacterDesign, double)>)>[
      for (final who in ['Juno', 'Kei', 'Bo'])
        (
          '$who (slim / lean / kid), mutton chops on',
          [for (final (n, yaw) in views) (n, _dress(_who(who)), yaw)],
        ),
      (
        'Colourways',
        [
          for (final (i, w) in colorways.indexed)
            (
              w.name,
              _dress(
                _who(const ['Kei', 'Juno', 'Bo', 'Kei'][i % 4]),
                colors: w.colors,
                beard: i.isEven ? 'muttonChops' : null,
              ),
              0.75,
            ),
        ],
      ),
      (
        'Under hats',
        [
          ('Top hat, Juno', _dress(_who('Juno'), hat: 'hat_top'), 0.75),
          ('Top hat, Bo', _dress(_who('Bo'), hat: 'hat_top'), 0.75),
          ('Fedora, Kei', _dress(_who('Kei'), hat: 'hat_fedora_band'), 0.75),
          (
            'Flat cap back, Kei',
            _dress(_who('Kei'), hat: 'hat_snapback_flat'),
            2.4,
          ),
        ],
      ),
      (
        'Wide and narrow faces; no beard',
        [
          ('Wide face, Kei', _dress(_who('Kei'), width: 1.15), 0.0),
          ('Narrow face, Juno', _dress(_who('Juno'), width: 0.88), 0.0),
          ('Wide face, Bo', _dress(_who('Bo'), width: 1.15), 0.75),
          ('No beard, Kei', _dress(_who('Kei'), beard: null), 0.75),
        ],
      ),
    ];

    const perRow = 4;
    final rowH = _head + _label + _cell + _gap;
    final width = _margin * 2 + perRow * (_cell + _gap) - _gap;
    final height = _margin * 2 + rows.length * rowH;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    final r = Renderer();
    final keep = <ui.Image>[];
    for (final (ri, (title, cells)) in rows.indexed) {
      final by = (_margin + ri * rowH).toDouble();
      _text(title, 15).paint(canvas, ui.Offset(_margin.toDouble(), by + 6));
      for (final (k, (name, d, yaw)) in cells.indexed) {
        expect(d.validate(), isEmpty, reason: name);
        final model = FacetModel.build(d.toSpec(), look);
        final c = await instantiateFacet(model);
        c.restPose();
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(c.root);
        final img = await r.renderImage(
          scene,
          _headCamera(model.spec, yaw, -0.06),
          options,
          width: _cell * 2,
          height: _cell * 2,
        );
        keep.add(img);
        final x = (_margin + k * (_cell + _gap)).toDouble();
        final y = by + _head;
        _text(name, 12).paint(canvas, ui.Offset(x, y + 3));
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
          ui.Rect.fromLTWH(x, y + _label, _cell + 0.0, _cell + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        r.clearCache();
        c.dispose();
      }
    }
    final pic = rec.endRecording();
    final sheet = await pic.toImage(width, height);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File(_out)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
    for (final i in keep) {
      i.dispose();
    }
    sheet.dispose();
    pic.dispose();
  }, timeout: const Timeout(Duration(minutes: 20)));
}
