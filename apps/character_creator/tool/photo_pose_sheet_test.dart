// Model pose sheets (moves_photo.dart): a sheet per pose, a row per body
// (the three frames and both extreme sliders), from the front,
// three-quarters and the side.
//
//   cd apps/character_creator && flutter test tool/photo_pose_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=POSES=poseLookout,poseBelt]
//     [--dart-define=T=0.5] [--dart-define=BODIES=Small frame;Mini frame]
//   --dart-define=ALL=name: one sheet instead, a row per pose and a column
//   per body, from --dart-define=YAW (radians; 0 the front).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_emotion.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/photo_poses');
const _only = String.fromEnvironment('POSES');
const _part = String.fromEnvironment('T');
const _bodiesArg = String.fromEnvironment('BODIES');

const _cell = int.fromEnvironment('CELL', defaultValue: 210);
const _gap = 4, _head = 34, _label = 20;
const _bg = 0xFF3A3F47;

const _bodies = [
  'Small frame',
  'Large frame',
  'Mini frame',
  'Extreme sliders, tall',
  'Extreme sliders, short',
];

Mesh _disc(double r, [int n = 28]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
}

TextPainter _text(String s, double size, [double width = _cell - 6.0]) =>
    TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Sheet',
          fontSize: size,
          color: const Color(0xFFF2F2F4),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);

final _r = Renderer();

const _allName = String.fromEnvironment('ALL');
const _allYaw = String.fromEnvironment('YAW', defaultValue: '0');

const _views = [('front', 0.0), ('three-quarter', -0.62), ('side', -1.5708)];

Future<ui.Image> _shoot(CharacterDesign design, String id, double yaw) async {
  final look = FacetLook.ps1;
  final c = await instantiateFacet(FacetModel.build(design.toSpec(), look));
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = moveById(id)!;
  final clip = buildClip(m, rig);
  if (moodOfMove(id) case final mood?) {
    await c.setFaceState(FaceState.mood(mood));
  }
  final h = c.model.spec.height;
  restPose(rig);
  final part = _part.isEmpty ? 0.0 : double.parse(_part);
  clip.apply(math.min(m.duration * part, clip.duration - 1e-4));
  c.animate(0);
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(
      Node(
        mesh: _disc(1.6),
        material: Surface(color: 0xFF5A6070, lit: false),
        position: Vector3(0, -0.003, 0),
        layer: -1,
      ),
    )
    ..root.add(c.root);
  final hips = rig.joints['hips']!.position;
  final target = Vector3(hips.x, math.min(h * 0.5, hips.y + h * 0.15), hips.z);
  final span = h * 1.18;
  const fov = 26.0;
  final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final pr = ui.PictureRecorder();
  _r.paint(
    ui.Canvas(pr),
    const ui.Size(_cell * 2.0, _cell * 2.0),
    scene,
    cam,
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final out = await pic.toImage(_cell * 2, _cell * 2);
  pic.dispose();
  scene.root.children.remove(c.root);
  _r.clearCache();
  c.dispose();
  return out;
}

/// One sheet of many poses: a row per pose, a column per body, from
/// [yaw].
Future<void> _all(String name, List<String> ids, double yaw) async {
  final bodies = _bodiesArg.isEmpty ? _bodies : _bodiesArg.split(';');
  const nameW = 120;
  final width = nameW + _gap + bodies.length * (_cell + _gap);
  final height = _head + ids.length * (_cell + _gap) + _label + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(name, 15, width - 10.0).paint(canvas, const ui.Offset(8, 4));
  for (final (i, b) in bodies.indexed) {
    _text(b, 12).paint(
      canvas,
      ui.Offset(nameW + _gap + i * (_cell + _gap) + 3.0, _head + 2.0),
    );
  }
  final keep = <ui.Image>[];
  for (final (r, id) in ids.indexed) {
    final y = _head + _label + r * (_cell + _gap) + 0.0;
    _text(id, 12, nameW - 8.0).paint(canvas, ui.Offset(6, y + 6));
    for (final (i, b) in bodies.indexed) {
      final d = equipBases.firstWhere((e) => e.$1 == b).$2;
      final img = await _shoot(d, id, yaw);
      keep.add(img);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(
          nameW + _gap + i * (_cell + _gap) + 0.0,
          y,
          _cell + 0.0,
          _cell + 0.0,
        ),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

Future<void> _sheet(String id) async {
  final bodies = _bodiesArg.isEmpty ? _bodies : _bodiesArg.split(';');
  const nameW = 110;
  final width = nameW + _gap + _views.length * (_cell + _gap);
  final height = _head + bodies.length * (_cell + _gap) + _label + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(
    '$id: ${moveById(id)!.label}',
    13,
    width - 10.0,
  ).paint(canvas, const ui.Offset(8, 4));
  for (final (i, v) in _views.indexed) {
    _text(v.$1, 12).paint(
      canvas,
      ui.Offset(nameW + _gap + i * (_cell + _gap) + 3.0, _head + 2.0),
    );
  }
  final keep = <ui.Image>[];
  for (final (r, name) in bodies.indexed) {
    final y = _head + _label + r * (_cell + _gap) + 0.0;
    _text(name, 12, nameW - 8.0).paint(canvas, ui.Offset(6, y + 6));
    final d = equipBases.firstWhere((b) => b.$1 == name).$2;
    for (final (i, v) in _views.indexed) {
      final img = await _shoot(d, id, v.$2);
      keep.add(img);
      final x = nameW + _gap + i * (_cell + _gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$id.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('model pose sheets', () async {
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final ids = _only.isEmpty ? photoPoseIds : _only.split(',');
    if (_allName.isNotEmpty) {
      await _all(_allName, ids, double.parse(_allYaw));
      return;
    }
    for (final id in ids) {
      await _sheet(id);
    }
  }, timeout: const Timeout(Duration(minutes: 90)));
}
