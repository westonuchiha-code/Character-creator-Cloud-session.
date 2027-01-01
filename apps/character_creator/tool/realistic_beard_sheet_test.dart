// The realistic people's shaped beards on both bodies: front, side, turned
// and close up, drawn from the exported .glb files read back.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_beard_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=BEARDS=low_beard_long,...] [--dart-define=BODIES=male]
//     [--dart-define=HAIR=low_hair_...] [--dart-define=WEAR=top:id,head:id]
//     (more of them, a ';' between: a row each)
//     [--dart-define=MOUSTACHE=false] [--dart-define=COLOR=FF8B8C8E]
//     [--dart-define=FACE=33] (the whole head) [--dart-define=AGE=0.9]
//     [--dart-define=HEIGHT=0.7] [--dart-define=HEAD=1.2] (a child's size)
//     [--dart-define=MORE=true] (from behind and from below too)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/beards');
const _beards = String.fromEnvironment('BEARDS');
const _bodies = String.fromEnvironment('BODIES', defaultValue: 'male,female');
const _hair = String.fromEnvironment('HAIR');
const _wear = String.fromEnvironment('WEAR');
const _moustache = bool.fromEnvironment('MOUSTACHE', defaultValue: true);
const _color = String.fromEnvironment('COLOR');
const _face = int.fromEnvironment('FACE', defaultValue: -1);
const _age = String.fromEnvironment('AGE', defaultValue: '0.2');
const _height = String.fromEnvironment('HEIGHT', defaultValue: '1');
const _more = bool.fromEnvironment('MORE');
const _head = String.fromEnvironment('HEAD', defaultValue: '1');

RealisticDesign _design((String, RealisticSex, String) a) {
  final own = a.$2 == RealisticSex.male ? RFaceLook.man : RFaceLook.woman;
  return RealisticDesign(
    sex: a.$2,
    outfit: ROutfit.of(a.$2),
    proportions: Proportions(
      height: double.parse(_height),
      head: double.parse(_head),
    ),
    face: own.copyWith(
      head: _face < 0 ? null : () => _face,
      age: double.parse(_age),
      moustache: _moustache,
    ),
    colors: {if (_color.isNotEmpty) 'beard': int.parse(_color, radix: 16)},
    clothes: {
      'beard': a.$1,
      if (_hair.isNotEmpty) 'hair': _hair,
      for (final w in a.$3.split(','))
        if (w.contains(':')) w.split(':').first: w.split(':').last,
    },
  );
}

Uint8List _export((String, RealisticSex, String) a) =>
    exportRealisticBody(_design(a), picture: 512, faces: false).glb;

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
    maxLines: 1,
    ellipsis: '...',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('realistic beard sheets', () async {
    final font = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (font.existsSync()) {
      final l = FontLoader('Inter')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await l.load();
    }
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final only = _beards.isEmpty ? null : _beards.split(',').toSet();
    final all = [
      for (final p in FacetParts.lowIn(PartSlot.beard))
        if (only?.contains(p.id) ?? true)
          for (final wear in _wear.split(';')) (p, wear),
    ];
    final sexes = [
      for (final s in RealisticSex.values.reversed)
        if (_bodies.split(',').contains(s.name)) s,
    ];
    // (Its name, which way round, how much of a head's height is in it and
    // how high over the chin its middle is.)
    const views = [
      ('front', 0.0, 2.9, -0.1),
      ('side', math.pi / 2, 2.9, -0.1),
      ('turned', 0.7, 2.9, -0.1),
      ('close', 0.35, 1.25, 0.2),
      if (_more) ('back', math.pi, 2.9, -0.1),
      if (_more) ('under', 0.9, 1.9, -0.1),
    ];
    const w = 300, h = 400, gap = 6;
    final width = views.length * w + 2 * gap;
    for (final sex in sexes) {
      final height = gap + all.length * (h + 44);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      for (final (i, (p, wear)) in all.indexed) {
        final a = (p.id, sex, wear), y0 = gap + i * (h + 44).toDouble();
        final model = await loadGltfModel(
          await compute(_export, a),
          name: p.id,
        );
        hangArms(model.node, 9);
        final f = RealisticBody.build(_design(a)).ps2!.f;
        for (final (v, (look, yaw, tall, up)) in views.indexed) {
          // (Its own height, and its head's size.)
          final tallAs = double.parse(_height);
          final headAs = tallAs * double.parse(_head);
          final target = Vector3(
            0,
            f.chinY * tallAs + up * f.headH * headAs,
            f.headZ * tallAs,
          );
          const fov = 22.0;
          final cam = Camera(
            yaw: yaw,
            pitch: look == 'under' ? 0.6 : -0.03,
            fov: fov,
            near: 0.02,
          );
          cam.position =
              target -
              cam.forward *
                  (tall *
                      f.headH *
                      headAs /
                      2 /
                      math.tan(fov / 2 * math.pi / 180));
          final scene = Scene(sky: 0xFF7C868C, fogNear: 50, fogFar: 90)
            ..root.add(model.node);
          final img = await r.renderImage(
            scene,
            cam,
            FacetLook.clean.render.copyWith(fog: false),
            width: w * 2,
            height: h * 2,
          );
          scene.root.children.remove(model.node);
          c.drawImageRect(
            img,
            const ui.Rect.fromLTWH(0, 0, w * 2.0, h * 2.0),
            ui.Rect.fromLTWH(gap + v * w.toDouble(), y0, w - 4.0, h * 1.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
        r.clearCache();
        _text(c, '${p.label}  $wear', 0, y0 + h + 6, width.toDouble(), 24);
      }
      final img = await rec.endRecording().toImage(width, height);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/beards_${sex.name}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(hours: 1)));
}
