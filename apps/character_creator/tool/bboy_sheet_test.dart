// B-boy stance sheet: Juno, Kei and Bo in the stance, front and 3/4, one
// row. With BEFORE=an earlier sheet, that one is drawn above this one.
//
//   cd apps/character_creator && flutter test tool/bboy_sheet_test.dart
//     --dart-define=OUT=/some/file.png [--dart-define=BEFORE=/old.png]
//     [--dart-define=AT=0.7]  [--dart-define=TAG=after]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'bboy.png');
const _before = String.fromEnvironment('BEFORE');
const _at = String.fromEnvironment('AT', defaultValue: '0.7');
const _tag = String.fromEnvironment('TAG', defaultValue: 'after');
const _cellW = 260, _cellH = 300, _head = 30;

Camera _camera(Vector3 target, double span, double yaw) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: -0.05, fov: fov);
  cam.position = target - cam.forward * dist;
  return cam;
}

TextPainter _text(String s) => TextPainter(
  text: TextSpan(
    text: s,
    style: const TextStyle(
      fontFamily: 'Sheet',
      fontSize: 17,
      color: Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bboy sheet', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    final look = FacetLook.named('ps1');
    final o = look.render.copyWith(fog: false);
    final m = moveById('stance')!;
    final r = Renderer();
    const cols = 6;
    final width = cols * _cellW, row = _head + _cellH;
    ui.Image? before;
    if (_before.isNotEmpty && File(_before).existsSync()) {
      final codec = await ui.instantiateImageCodec(
        File(_before).readAsBytesSync(),
      );
      before = (await codec.getNextFrame()).image;
    }
    final top = before?.height ?? 0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width + 0.0, top + row + 0.0),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    if (before != null) canvas.drawImage(before, ui.Offset.zero, ui.Paint());
    final keep = <ui.Image>[];
    var k = 0;
    for (final design in facetBaseDesigns) {
      final c = await instantiateFacet(
        FacetModel.holding(design.toSpec(), look, right: false),
      );
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      final clip = buildClip(m, rig);
      final scene = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)
        ..root.add(c.root);
      final h = c.model.spec.height;
      for (final (view, yaw) in [('front', 0.0), ('3/4', 0.75)]) {
        restPose(rig);
        clip.apply(double.parse(_at));
        c.animate(0);
        final pr = ui.PictureRecorder();
        r.paint(
          ui.Canvas(pr),
          const ui.Size(_cellW * 2.0, _cellH * 2.0),
          scene,
          _camera(Vector3(0, h * 0.68, 0), h * 0.62, yaw),
          o,
        );
        final pic = pr.endRecording();
        final img = await pic.toImage(_cellW * 2, _cellH * 2);
        pic.dispose();
        keep.add(img);
        final x = k * _cellW + 0.0;
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, _cellW * 2.0, _cellH * 2.0),
          ui.Rect.fromLTWH(x, top + _head + 0.0, _cellW + 0.0, _cellH + 0.0),
          ui.Paint(),
        );
        _text('$_tag: ${design.name} $view')
            .paint(canvas, ui.Offset(x + 6, top + 6.0));
        r.clearCache();
        k++;
      }
      c.dispose();
    }
    final sheet = await rec.endRecording().toImage(width, top + row);
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File(_out)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
    for (final i in keep) {
      i.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
