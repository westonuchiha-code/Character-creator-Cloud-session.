// Brow sheet: a close-up of the brows and eyes (the Eyes page's camera,
// Framing.eyes, square-on and from three-quarters) on a few base
// characters, in the PS1 look and the clean one, at rest and in a few
// moods that move the brows. Each picture is drawn as the preview draws
// it on a stage 1280x960 device pixels (a 1080p TV); the band round the
// brows and eyes is cut out and shown at half size (the PS1 look's 240
// lines stay 2 px a line). Run it before and after a change to a brow
// and lay the two sheets side by side.
//
//   cd apps/character_creator && flutter test tool/brow_sheet_test.dart --dart-define=OUT=/some/dir/brows.png
//
// Options (all --dart-define=...):
//   OUT=path.png            where the sheet goes (default brows.png)
//   CAST=Juno,Kei:deep,Bo@browThick=1.6+browSize=1.3
//                           the rows: a base character, ':' a skin tone id,
//                           '@' face settings (key=value, '+' apart; a
//                           colour as 8 hex digits)
//   LOOKS=ps1,clean         FacetLook names (default ps1,clean)
//   YAWS=front,quarter      the camera's turns (default both)
//   MOODS=neutral,anger,sadness,surprise
//                           the columns: Mood names, 'neutral' for none
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _outPath = String.fromEnvironment('OUT', defaultValue: 'brows.png');
const _cast = String.fromEnvironment(
  'CAST',
  defaultValue: 'Juno,Kei,Bo,Kei:deep,Juno:medium@eyes=sharp',
);
const _looks = String.fromEnvironment('LOOKS', defaultValue: 'ps1,clean');
const _yaws = String.fromEnvironment('YAWS', defaultValue: 'front,quarter');
const _moods = String.fromEnvironment(
  'MOODS',
  defaultValue: 'neutral,anger,sadness,surprise',
);

// The stage the picture is drawn on, and the brow band cut from it (the
// eyes sit mid-stage; the brows are above them, raised further in a
// surprise).
const _stageW = 1280, _stageH = 960;
const _cropW = 1040, _cropH = 500, _cropY = 70;
const _cellW = _cropW ~/ 2, _cellH = _cropH ~/ 2;
const _gap = 6, _head = 30, _side = 170;
const _bg = 0xFF3A3F47;

CharacterDesign _design(String entry) {
  var settings = '';
  final at = entry.indexOf('@');
  if (at >= 0) {
    settings = entry.substring(at + 1);
    entry = entry.substring(0, at);
  }
  final parts = entry.split(':');
  var d = facetBaseDesigns.firstWhere((d) => d.name == parts[0]);
  if (parts.length > 1) {
    final tone = skinTones.firstWhere((t) => t.id == parts[1]);
    d = d.copyWith(
      colors: {...d.colors, ColorChannel.skin: tone.color}
        ..remove(ColorChannel.skinShade),
    );
  }
  if (settings.isEmpty) return d;
  final face = {...d.face.toJson()};
  for (final kv in settings.split('+')) {
    final i = kv.indexOf('=');
    final k = kv.substring(0, i), v = kv.substring(i + 1);
    face[k] = k.endsWith('Color')
        ? int.parse(v, radix: 16)
        : (double.tryParse(v) ?? v);
  }
  return d.copyWith(face: FaceDesign.fromJson(face));
}

double _yaw(String name) => switch (name) {
  'front' => 0.0,
  'quarter' => 0.75,
  _ => double.parse(name),
};

Camera _camera(FacetSpec s, double yaw, {double fov = 26}) {
  final shot = shotOf(s, Framing.eyes);
  final dist = shot.span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: shot.pitch, fov: fov);
  cam.position = Vector3(0, shot.y, 0) - cam.forward * dist;
  return cam;
}

TextPainter _text(String s, double size, {int color = 0xFFF2F2F4}) =>
    TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Sheet',
          fontSize: size,
          color: Color(color),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: _side - 8.0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('brow sheet', () async {
    final watch = Stopwatch()..start();
    final l = FontLoader('Sheet');
    var f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (!f.existsSync()) f = File(r'C:\Windows\Fonts\segoeui.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    final cols = <(Mood?, String)>[
      for (final m in _moods.split(','))
        m == 'neutral'
            ? (null, 'Neutral')
            : (Mood.values.byName(m), m[0].toUpperCase() + m.substring(1)),
    ];
    final rows = [
      for (final c in _cast.split(','))
        for (final look in _looks.split(','))
          for (final yaw in _yaws.split(',')) (c, FacetLook.named(look), yaw),
    ];
    final width = _side + cols.length * (_cellW + _gap);
    final height = _head + rows.length * (_cellH + _gap);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    for (final (i, (_, label)) in cols.indexed) {
      final t = _text(label, 15);
      t.paint(
        canvas,
        ui.Offset(_side + i * (_cellW + _gap) + (_cellW - t.width) / 2, 5),
      );
    }
    final r = Renderer();
    final keep = <ui.Image>[];
    FacetCharacter? c;
    FacetModel? model;
    Scene? scene;
    var built = '';
    for (final (j, (who, look, yaw)) in rows.indexed) {
      final y = (_head + j * (_cellH + _gap)).toDouble();
      final o = look.render.copyWith(fog: false);
      final key = '$who/${look.name}';
      if (key != built) {
        c?.dispose();
        model = FacetModel.build(_design(who).toSpec(), look);
        c = await instantiateFacet(model);
        relaxArms(c);
        scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(c.root);
        built = key;
      }
      final cam = _camera(model!.spec, _yaw(yaw));
      _text(
        '$who\n${look.label}, $yaw\neyes: ${model.spec.head.eyes.name}',
        15,
      ).paint(canvas, ui.Offset(6, y + 8));
      for (final (i, (mood, _)) in cols.indexed) {
        if (mood == null) {
          c!.setFace(FacetFace.neutral);
        } else {
          await c!.setFaceState(FaceState.mood(mood));
        }
        final pr = ui.PictureRecorder();
        r.paint(
          ui.Canvas(pr),
          const ui.Size(_stageW + 0.0, _stageH + 0.0),
          scene!,
          cam,
          o,
        );
        final pic = pr.endRecording();
        final img = await pic.toImage(_stageW, _stageH);
        pic.dispose();
        r.clearCache();
        keep.add(img);
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(
            (_stageW - _cropW) / 2,
            _cropY + 0.0,
            _cropW + 0.0,
            _cropH + 0.0,
          ),
          ui.Rect.fromLTWH(
            _side + i * (_cellW + _gap) + 0.0,
            y,
            _cellW + 0.0,
            _cellH + 0.0,
          ),
          ui.Paint()..filterQuality = ui.FilterQuality.none,
        );
      }
    }
    c?.dispose();
    final pic = rec.endRecording();
    final sheet = await pic.toImage(width, height);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final out = File(_outPath);
    out.parent.createSync(recursive: true);
    out.writeAsBytesSync(png!.buffer.asUint8List());
    for (final i in keep) {
      i.dispose();
    }
    sheet.dispose();
    pic.dispose();
    // ignore: avoid_print
    print(
      '${rows.length} rows x ${cols.length} moods -> ${out.path} '
      '(${watch.elapsed.inSeconds} s)',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
