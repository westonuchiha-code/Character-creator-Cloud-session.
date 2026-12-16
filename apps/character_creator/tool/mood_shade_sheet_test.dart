// Review sheet of the moods that shade the face (a shade over the eyes,
// a hard cel shadow): each on every body (and its sizes' ends) and cast
// characters with glasses, a beard, a fang, a scar and a mask, from the
// front and turned, in the Creator's own model. TAG names the sheet; with
// BEFORE=<a sheet> the old sheet is put above the new one.
//
//   flutter test tool/mood_shade_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=TAG=after --dart-define=BEFORE=/some/dir/mood_shade_before.png
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _tag = String.fromEnvironment('TAG', defaultValue: 'after');
const _before = String.fromEnvironment('BEFORE');

const _bg = 0xFF3A3F47;
const _tile = 112, _gap = 4, _left = 120, _top = 44;

void _text(ui.Canvas c, String t, double x, double y, double w, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 2,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moods that shade the face', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    final moods = [
      for (final m in Mood.values)
        if (m.face.shadow > 0 || m.face.cel >= 0.5) m,
    ];
    CharacterDesign cast(String n) =>
        castDesigns.firstWhere((d) => d.name == n);
    const small = Proportions(
      height: Proportions.min,
      head: Proportions.max,
      build: Proportions.min,
    );
    const big = Proportions(
      height: Proportions.max,
      head: Proportions.min,
      build: Proportions.max,
    );
    final rows = [
      for (final d in facetBaseDesigns) ...[
        (d.body, d),
        ('${d.body} small', d.copyWith(proportions: small)),
        ('${d.body} big', d.copyWith(proportions: big)),
      ],
      ('Root (glasses)', cast('Root')),
      ('Hush (beard)', cast('Hush')),
      ('Volt (fang)', cast('Volt')),
      ('Redline (scar)', cast('Redline')),
      (
        'Kei (mask)',
        keiDesign.copyWith(
          accessories: {
            ...keiDesign.accessories,
            PartSlot.face: 'mask_face_pleated',
          },
        ),
      ),
    ];
    // (Each mood from the front and turned.)
    final cols = moods.length * 2;
    final w = _left + cols * (_tile + _gap) + _gap;
    final h = _top + rows.length * (_tile + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    for (final (k, m) in moods.indexed) {
      _text(
        canvas,
        m.name,
        (_left + k * 2 * (_tile + _gap)).toDouble(),
        6,
        (2 * _tile).toDouble(),
        16,
      );
    }
    _text(canvas, _tag, 0, 6, _left.toDouble(), 18);
    final r = Renderer();
    for (final (j, (label, d)) in rows.indexed) {
      final spec = d.toSpec();
      final c = await instantiateFacet(FacetModel.build(spec));
      relaxArms(c);
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(c.root);
      final y = (_top + j * (_tile + _gap)).toDouble();
      _text(canvas, label, 4, y + _tile / 2 - 10, (_left - 8).toDouble(), 14);
      for (final (k, m) in moods.indexed) {
        await c.setFaceState(FaceState.mood(m));
        for (final (v, yaw) in [0.0, 0.75].indexed) {
          const fov = 26.0;
          final hh = spec.head.height;
          final cam = Camera(yaw: yaw, pitch: -0.03, fov: fov);
          cam.position =
              Vector3(0, spec.height - hh * 0.55, 0) -
              cam.forward *
                  (hh * 1.45 / 2 / math.tan(fov / 2 * math.pi / 180));
          final shot = await r.renderImage(
            scene,
            cam,
            GraphicsSafety.stage(FacetLook.ps1),
            width: _tile,
            height: _tile,
          );
          r.clearCache();
          canvas.drawImage(
            shot,
            ui.Offset(
              (_left + (k * 2 + v) * (_tile + _gap)).toDouble(),
              y,
            ),
            ui.Paint(),
          );
          shot.dispose();
        }
      }
      c.dispose();
    }
    final now = await rec.endRecording().toImage(w, h);
    ui.Image sheet = now;
    if (_before.isNotEmpty && File(_before).existsSync()) {
      final codec = await ui.instantiateImageCodec(
        File(_before).readAsBytesSync(),
      );
      final old = (await codec.getNextFrame()).image;
      final rec2 = ui.PictureRecorder();
      ui.Canvas(rec2)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), (old.height + 12 + h) * 1.0),
          ui.Paint()..color = const ui.Color(0xFF000000),
        )
        ..drawImage(old, ui.Offset.zero, ui.Paint())
        ..drawImage(now, ui.Offset(0, old.height + 12.0), ui.Paint());
      sheet = await rec2.endRecording().toImage(w, old.height + 12 + h);
    }
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/mood_shade_$_tag.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
