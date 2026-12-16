// A pin-up shot: a cast member with a soda bottle from the Item Creator
// (the Potions & drinks family's long-neck soda, with a straw) in her
// right fist, held up by her shoulder the way the creator holds a
// bottle (moves/potion_prop.dart). The bottle is not part of her model:
// it is put in her hand for the picture, as the stage does.
//
//   flutter test tool/pinup_shot_test.dart --dart-define=OUT=/some/dir
//   (--dart-define=WHO=Fizz: the cast member; NAME=66_fizz_pinup: the file)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _who = String.fromEnvironment('WHO', defaultValue: 'Fizz');
const _name = String.fromEnvironment('NAME', defaultValue: '66_fizz_pinup');

const _bg = 0xFFE8A0B4;
const _gap = 12, _top = 64;

/// The soda: the Item Creator's long-neck cola with a straw in it in
/// place of its crown cap (and no opener on it).
GameItemDesign pinupSoda() => gameItemPresets
    .firstWhere((d) => d.name == 'Cola Longneck')
    .withPart('cap', 'straw')
    .withPart('carrier', 'none')
    .withColor('cap2', 0xFFF4F4F0);

/// Puts [item] in [c]'s right fist, the bottle a third of the way up
/// in the grip (potion_prop.dart's place in the hand).
void holdSoda(FacetCharacter c, Item item) {
  var lo = double.infinity, hi = -double.infinity;
  for (final p in item.model.pieces) {
    final b = p.mesh.bounds;
    lo = math.min(lo, b[1] + p.position.y);
    hi = math.max(hi, b[4] + p.position.y);
  }
  final holder = Node(name: 'soda')
    ..children.add(
      item.root..position = Vector3(0, -(lo + (hi - lo) * 0.36), 0),
    );
  holdPotion(c, holder);
  // (The hand's place is sized for the potion: the bottle as made.)
  holder.scale = Vector3.all(1);
}

/// The arm brought up: the elbow by her side, the bottle up by her
/// shoulder.
void raiseSoda(FacetCharacter c) {
  c.joints['upperArmR']!.rotation = Quaternion.axisAngle(
    Vector3(0, 0, 1),
    -14 * math.pi / 180,
  );
  c.joints['lowerArmR']!.rotation = Quaternion.axisAngle(
    Vector3(1, 0, 0),
    -115 * math.pi / 180,
  );
}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pin-up shot', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    final d = castDesigns.firstWhere((d) => d.name == _who);
    final spec = d.toSpec();
    final model = FacetModel.holding(
      spec,
      FacetLook.ps1,
      right: true,
      rightHand: HandShape.fist,
    );
    final c = await instantiateFacet(model);
    relaxArms(c);
    raiseSoda(c);
    final soda = await buildItemNode(pinupSoda());
    holdSoda(c, soda);
    final h = spec.height, head = spec.head.height;
    const pw = 420, ph = 760;
    final shots = [
      for (final yaw in [0.0, -0.6])
        await _draw(c.root, _cam(h * 0.53, h * 1.22, yaw), pw, ph),
      await _draw(
        c.root,
        _cam(h - head * 1.6, head * 3.6, -0.35, pitch: -0.03),
        pw,
        ph,
      ),
    ];
    c.dispose();
    final w = 3 * pw + 4 * _gap, hh = _top + ph + 2 * _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    final tp = TextPainter(
      text: TextSpan(
        text: '$_who, pin-up',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Color(0xFFFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w.toDouble());
    tp.paint(canvas, ui.Offset((w - tp.width) / 2, 12));
    for (final (k, img) in shots.indexed) {
      canvas.drawImage(
        img,
        ui.Offset((_gap + k * (pw + _gap)).toDouble(), (_top + _gap) * 1.0),
        ui.Paint(),
      );
      img.dispose();
    }
    final pic = rec.endRecording();
    final img = await pic.toImage(w, hh);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
    img.dispose();
    pic.dispose();
  });
}
