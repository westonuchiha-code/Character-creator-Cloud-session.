// Every haircut the realistic people have, on both bodies, front and side,
// with its name: drawn from the exported .glb files read back.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_hair_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=HAIRS=low_hair_a,low_hair_b] [--dart-define=BACK=true] \
//     [--dart-define=QUICK=true]  (the face at rest only: far quicker)
//     [--dart-define=WEAR=head:low_hat_beanie,face:...]  (worn with it)
//     [--dart-define=HEIGHT=0.7] [--dart-define=HEAD=1.2]  (a child's size)
//     [--dart-define=COLOUR=FFE2C48A]  (the hair's colour)
//     [--dart-define=DOWN=1]  (and as far down the back again, in heads)
//     [--dart-define=PITCH=-0.9]  (looked down on, in radians)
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

const _out = String.fromEnvironment('OUT', defaultValue: 'build/hair');
const _hairs = String.fromEnvironment('HAIRS');
const _back = bool.fromEnvironment('BACK');
const _quick = bool.fromEnvironment('QUICK');
const _wear = String.fromEnvironment('WEAR');
const _colour = String.fromEnvironment('COLOUR');
const _down = String.fromEnvironment('DOWN', defaultValue: '0');
const _height = String.fromEnvironment('HEIGHT', defaultValue: '1');
const _head = String.fromEnvironment('HEAD', defaultValue: '1');
const _pitch = String.fromEnvironment('PITCH', defaultValue: '-0.03');

RealisticDesign _design((String, RealisticSex) a) => RealisticDesign(
  sex: a.$2,
  outfit: ROutfit.of(a.$2),
  proportions: Proportions(
    height: double.parse(_height),
    head: double.parse(_head),
  ),
  colors: {if (_colour.isNotEmpty) 'hair': int.parse(_colour, radix: 16)},
  clothes: {
    'hair': a.$1,
    for (final w in _wear.split(','))
      if (w.contains(':')) w.split(':').first: w.split(':').last,
  },
);

Uint8List _export((String, RealisticSex) a) =>
    exportRealisticBody(_design(a), picture: 512, faces: !_quick).glb;

/// The haircuts with a painted picture, which the owner approved.
bool _painted(LowPart p) =>
    LowHairPictures.kit.contains((p.paint as LowHairPaint).look?.picture);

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

  test('realistic hair sheets', () async {
    final font = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (font.existsSync()) {
      final l = FontLoader('Inter')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await l.load();
    }
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final only = _hairs.isEmpty ? null : _hairs.split(',').toSet();
    final all = [
      for (final p in lowParts)
        if (p.slot == PartSlot.hair &&
            p.listed &&
            (only?.contains(p.id) ?? true))
          p,
    ];
    final views = [
      ('front', 0.0),
      ('side', math.pi / 2),
      if (_back) ('back', math.pi),
    ];
    const w = 210, h = 270, gap = 6, across = 3, down = 4;
    final sexes = [RealisticSex.female, RealisticSex.male];
    final n = views.length * sexes.length;
    final cellW = n * w + 24, cellH = h + 40;
    var page = 0;
    for (final (title, hairs) in [
      ('Painted haircuts (approved)', all.where(_painted).toList()),
      ('The other haircuts', all.where((p) => !_painted(p)).toList()),
    ]) {
      for (var at = 0; at < hairs.length; at += across * down) {
        final some = hairs.skip(at).take(across * down).toList();
        final rows = (some.length / across).ceil();
        final width = math.min(across, some.length) * (cellW + gap) + gap;
        final height = 56 + rows * (cellH + gap);
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec)
          ..drawRect(
            ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
            ui.Paint()..color = const ui.Color(0xFF1C1F24),
          );
        _text(c, title, 0, 12, width.toDouble(), 28);
        final files = <(String, RealisticSex), Uint8List>{};
        final todo = [
          for (final p in some)
            for (final sex in sexes) (p.id, sex),
        ];
        await Future.wait([
          for (var worker = 0; worker < 3; worker++)
            () async {
              while (todo.isNotEmpty) {
                final a = todo.removeAt(0);
                files[a] = await compute(_export, a);
              }
            }(),
        ]);
        for (final (i, p) in some.indexed) {
          final x0 = gap + (i % across) * (cellW + gap).toDouble();
          final y0 = 56 + (i ~/ across) * (cellH + gap).toDouble();
          for (final (s, sex) in sexes.indexed) {
            final a = (p.id, sex);
            final path = '$_out/one.glb';
            File(path).writeAsBytesSync(files[a]!);
            final model = await loadGltfModel(
              File(path).readAsBytesSync(),
              name: p.id,
            );
            hangArms(model.node, 9);
            final f = RealisticBody.build(_design(a)).ps2!.f;
            final down = double.parse(_down);
            final span = (2.6 + down) * f.headH;
            final y = f.chinY + (0.66 - down / 2) * f.headH;
            final target = Vector3(0, y, f.headZ);
            for (final (v, (_, yaw)) in views.indexed) {
              const fov = 22.0;
              final cam = Camera(
                yaw: yaw,
                pitch: double.parse(_pitch),
                fov: fov,
                near: 0.02,
              );
              cam.position =
                  target -
                  cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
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
                ui.Rect.fromLTWH(0, 0, w * 2.0, h * 2.0),
                ui.Rect.fromLTWH(
                  x0 + (s * views.length + v) * w + s * 24,
                  y0,
                  w.toDouble(),
                  h.toDouble(),
                ),
                ui.Paint()..filterQuality = ui.FilterQuality.medium,
              );
            }
            r.clearCache();
          }
          _text(c, p.label, x0, y0 + h + 6, cellW.toDouble(), 22);
        }
        final img = await rec.endRecording().toImage(width, height);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/hair_${++page}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('-> hair_$page.png: ${some.map((p) => p.label).join(' | ')}');
      }
    }
    File('$_out/one.glb').deleteSync();
  }, timeout: const Timeout(Duration(hours: 2)));
}
