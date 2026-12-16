// Review sheet of the skull-in-specs prints on the tops that take them, on
// every body (and a size of it): one column a body, two rows a top (the
// front, then a three-quarter view for the sleeve); then the skull-badge
// snapback on every body with several hairs, in each colourway; then
// the prints as stickers on a skateboard.
//
//   flutter test tool/skull_specs_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
// (Until the cap is on the wardrobe's list.)
import 'package:character_kit/src/facet/wardrobe/hats.dart'
    show hatSnapbackSkull;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_kit/ride_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _gap = 10, _top = 56, _side = 250;

Future<ui.Image> _draw(Node root, Camera cam, int w, int h) async {
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
  final r = Renderer();
  final img = await r.renderImage(
    scene,
    cam,
    GraphicsSafety.stage(FacetLook.ps1),
    width: w,
    height: h,
  );
  scene.root.children.remove(root);
  r.clearCache();
  return img;
}

Camera _cam(double y, double span, double yaw, {double pitch = -0.05}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov);
  cam.position = Vector3(0, y, 0) - cam.forward * dist;
  return cam;
}

void _label(ui.Canvas c, String text, double x, double y, double w) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x, y));
}

/// (top, chest print, sleeve print, cloth, label).
const _rows = [
  ('tee_boxy_oversized', 'skull_specs', null, 0xFF1E1E24, 'Boxy tee, big'),
  (
    'tee_long_pocket',
    'skull_specs_mark',
    'skull_specs_sleeve',
    0xFFF2F0EA,
    'Long tee, badge + sleeve',
  ),
  (
    'hoodie_pullover_kangaroo',
    'skull_specs_8bit',
    'skull_specs_sleeve',
    0xFF1E1E24,
    'Hoodie, 8-bit + sleeve',
  ),
  ('hoodie_two_tone', 'skull_specs_toxic', null, 0xFF4A2A7A, 'Two-tone, toxic'),
  (
    'sweat_crewneck_raglan',
    'skull_specs_8bit_arcade',
    'skull_specs_sleeve_arcade',
    0xFF23305E,
    'Crewneck, arcade',
  ),
  (
    'knit_crewneck_chunky',
    'skull_specs_toxic_mark',
    null,
    0xFF8C8C92,
    'Knit, toxic badge',
  ),
];

final columns = [
  ('slim', const Proportions(), 'Slim'),
  ('slim', const Proportions(build: 1.15, height: 0.94), 'Slim, big'),
  ('lean', const Proportions(), 'Lean'),
  ('lean', const Proportions(build: 1.15, height: 0.9, legs: 0.9), 'Lean, big'),
  ('lean', const Proportions(build: 0.85, height: 1.08), 'Lean, thin'),
  ('kid', const Proportions(), 'Kid'),
];

/// One sheet: a column a body, two pictures a row.
Future<void> _sheet(
  List<String> heads,
  List<String> rows,
  List<List<ui.Image>> shots,
  String name, {
  int pw = 240,
  int ph = 260,
}) async {
  final l = FontLoader('Inter');
  final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
  final w = _side + heads.length * (pw + _gap) + _gap;
  final hh = _top + rows.length * 2 * (ph + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  for (final (k, r) in rows.indexed) {
    _label(
      canvas,
      r,
      10,
      (_top + _gap + k * 2 * (ph + _gap) + ph - 20).toDouble(),
      _side - 20,
    );
  }
  for (final (k, col) in shots.indexed) {
    final x = (_side + _gap + k * (pw + _gap)).toDouble();
    _label(canvas, heads[k], x, 14, pw.toDouble());
    var y = (_top + _gap).toDouble();
    for (final img in col) {
      canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
      y += img.height + _gap;
      img.dispose();
    }
  }
  final pic = rec.endRecording();
  final img = await pic.toImage(w, hh);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
  pic.dispose();
}

CharacterDesign _base(String body) =>
    facetBaseDesigns.firstWhere((d) => d.body == body);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('skull in specs on every body', () async {
    const pw = 240, ph = 260;
    final shots = <List<ui.Image>>[];
    for (final (body, props, label) in columns) {
      final col = <ui.Image>[];
      for (final (top, chest, sleeve, cloth, _) in _rows) {
        final part = FacetParts.find(PartSlot.top, top)!;
        final d = wardrobeOutfits.first
            .on(_base(body))
            .copyWith(
              proportions: props,
              top: top,
              print: chest,
              sleevePrint: sleeve,
              colors: {
                for (final e in _base(body).colors.entries)
                  if (!e.key.endsWith('Shade')) e.key: e.value,
                ...part.colorways.first.colors,
                ColorChannel.top: cloth,
                ColorChannel.bottom: 0xFF26242A,
              },
            );
        final problems = d.validate();
        // ignore: avoid_print
        print(
          '$label / $top: ${problems.isEmpty ? 'ok' : problems.join('; ')}',
        );
        final spec = d.toSpec();
        final model = FacetModel.build(spec, FacetLook.ps1);
        final c = await instantiateFacet(model);
        relaxArms(c);
        final h = spec.height, head = spec.head.height;
        final y = h - head * 2.4, span = head * 3.6;
        col.add(await _draw(c.root, _cam(y, span, 0), pw, ph));
        col.add(await _draw(c.root, _cam(y, span, 0.95), pw, ph));
        c.dispose();
      }
      shots.add(col);
    }
    await _sheet(
      [for (final c in columns) c.$3],
      [for (final r in _rows) r.$5],
      shots,
      '2_on_tops_every_body.png',
    );
  });

  test('skull-badge snapback on every body and hair', () async {
    FacetParts.register(hatSnapbackSkull);
    const pw = 240, ph = 260;
    final hat = hatSnapbackSkull;
    final shots = <List<ui.Image>>[];
    final rowNames = <String>[];
    for (final (body, props, _) in columns) {
      final hairs = FacetParts.fitting(PartSlot.hair, body);
      final col = <ui.Image>[];
      for (var k = 0; k < 5; k++) {
        final hair = hairs[(k * hairs.length / 5).floor()];
        final way = hat.colorways[k % hat.colorways.length];
        if (shots.isEmpty) rowNames.add('${way.name}\n${hair.label}');
        final d = _base(body).copyWith(
          proportions: props,
          hair: hair.id,
          accessories: {..._base(body).accessories, PartSlot.head: hat.id},
          colors: {
            for (final e in _base(body).colors.entries)
              if (!e.key.endsWith('Shade')) e.key: e.value,
            ...way.colors,
          },
        );
        final problems = d.validate();
        // ignore: avoid_print
        print('$body ${hair.id}: ${problems.isEmpty ? 'ok' : problems}');
        final spec = d.toSpec();
        final c = await instantiateFacet(FacetModel.build(spec, FacetLook.ps1));
        final h = spec.height, head = spec.head.height;
        final y = h - head * 0.55, span = head * 2.1;
        col.add(await _draw(c.root, _cam(y, span, 0, pitch: -0.12), pw, ph));
        col.add(await _draw(c.root, _cam(y, span, 0.9, pitch: -0.12), pw, ph));
        c.dispose();
      }
      shots.add(col);
    }
    await _sheet(
      [for (final c in columns) c.$3],
      rowNames,
      shots,
      '3_skull_snapback_every_body.png',
    );
  });

  test('skull stickers on a skateboard', () async {
    final ids = [
      'skull_specs',
      'skull_specs_toxic',
      'skull_specs_arcade',
      'skull_specs_8bit',
      'skull_specs_8bit_toxic',
      'skull_specs_8bit_arcade',
    ];
    final boards = <List<ui.Image>>[];
    for (final (k, shape) in ['popsicle', 'cruiser'].indexed) {
      final d = RideKit.repair(
        ItemDesign(
          type: 'skateboard',
          parts: {'shape': shape},
          materials: const {'deck': 'painted'},
          decals: [
            for (final (i, id) in ids.indexed)
              if (i < 3)
                ItemDecal(
                  part: 'deckTop',
                  art: ids[i + k * 3],
                  v: 0.3 + i * 0.2,
                  size: 0.8,
                  turn: -math.pi / 2,
                )
              else if (i == 3)
                ItemDecal(
                  part: 'deckBottom',
                  art: id,
                  size: 0.9,
                  turn: -math.pi / 2,
                ),
          ],
        ),
      );
      final ride = await buildRide(d);
      final col = <ui.Image>[];
      for (final pitch in [-1.45, 1.45]) {
        final cam = Camera(yaw: 0, pitch: pitch, fov: 30);
        cam.position = Vector3(0, 0.05, 0) - cam.forward * (k == 0 ? 1.0 : 0.8);
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(ride.root);
        final r = Renderer();
        col.add(
          await r.renderImage(
            scene,
            cam,
            GraphicsSafety.stage(FacetLook.ps1),
            width: 520,
            height: 220,
          ),
        );
        scene.root.children.remove(ride.root);
        r.clearCache();
      }
      ride.dispose();
      boards.add(col);
    }
    await _sheet(
      ['Popsicle', 'Cruiser'],
      ['Deck top, then underside'],
      boards,
      '4_stickers_skateboard.png',
      pw: 520,
      ph: 220,
    );
  });
}
