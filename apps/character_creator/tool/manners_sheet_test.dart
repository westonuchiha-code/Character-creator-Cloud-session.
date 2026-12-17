// Japanese manners sheets (moves_manners.dart): each move's key frames
// on five bodies (the three frames and both extreme sliders), from the
// side for the bows, three-quarters for the hands; [CLOTHES]=1 puts
// them in a long coat, a long skirt and armour tassets.
//
//   cd apps/character_creator && flutter test tool/manners_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=MOVES=keirei,dogeza]
//     [--dart-define=CLOTHES=1]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_manners.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/manners');
const _only = String.fromEnvironment('MOVES');
const _clothes = String.fromEnvironment('CLOTHES') == '1';

const _cell = int.fromEnvironment('CELL', defaultValue: 220);
const _gap = 4, _head = 34, _label = 22;
const _rows = String.fromEnvironment('ROWS');
const _yaw = String.fromEnvironment('YAW');
const _times = String.fromEnvironment('TIMES');
const _zoom = String.fromEnvironment('ZOOM');
const _hide = String.fromEnvironment('HIDE');
const _bg = 0xFF3A3F47;

/// The bodies on the sheet (of the eleven: the three frames at their own
/// size and both extremes).
const _bodies = [
  'Small frame',
  'Large frame',
  'Mini frame',
  'Extreme sliders, tall',
  'Extreme sliders, short',
];

/// The moments shown of each move (seconds) and the camera's yaw.
const _frames = <String, (List<double>, double)>{
  'eshaku': ([0, 0.5, 0.8, 1.2, 1.75], -math.pi / 2),
  'eshakuFolded': ([0, 0.45, 0.95, 1.6, 2.4], -1.1),
  'keirei': ([0, 0.6, 1.3, 2.3, 3.2], -math.pi / 2),
  'keireiFolded': ([0, 0.45, 1.6, 2.5, 3.75], -1.1),
  'saikeirei': ([0, 0.8, 2.0, 3.6, 4.75], -math.pi / 2),
  'saikeireiFolded': ([0, 0.5, 2.3, 4.0, 5.4], -1.1),
  'seizaBow': ([0, 0.8, 1.3, 2.2, 3.2, 4.2], -1.25),
  'dogeza': ([0, 1.0, 1.6, 3.0, 4.7, 6.4], -1.25),
  'shrineBow': ([1.2, 3.6, 5.4, 5.86, 7.5, 9.9], -1.1),
  'gassho': ([0, 0.4, 0.9, 2.5, 4.0], -0.6),
  'nodSmall': ([0, 0.32, 0.62, 0.9], -0.6),
  'aizuchi': ([0, 0.16, 0.32, 0.48, 0.8], -0.6),
  // (Kneel, to compare: the seiza the kneeling bows start and end in)
  'kneel': ([0, 0.4, 0.8, 1.2], -1.25),
};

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

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 6.0);

final _r = Renderer();

/// The clothes a row wears (by its place on the sheet), if [_clothes].
CharacterDesign _dressed(CharacterDesign d, int row) {
  if (!_clothes) return d;
  bool fits(PartSlot slot, String id) =>
      FacetParts.fitting(slot, d.body).any((p) => p.id == id);
  return switch (row % 3) {
    0 when fits(PartSlot.top, 'coat_long') => d.copyWith(
      outer: 'coat_long',
      outerOpen: false,
    ),
    1 when fits(PartSlot.bottom, 'skirt_long_flowy') => d.copyWith(
      bottom: 'skirt_long_flowy',
    ),
    _ when fits(PartSlot.bottom, 'armour_tassets') => d.copyWith(
      bottom: 'armour_tassets',
    ),
    _ => d,
  };
}

Future<List<ui.Image>> _shoot(
  CharacterDesign design,
  String id,
  List<double> times,
  double yaw,
) async {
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
  final clip = buildClip(moveById(id)!, rig);
  final out = <ui.Image>[];
  final h = c.model.spec.height;
  for (final t in times) {
    restPose(rig);
    clip.apply(math.min(t, clip.duration - 1e-4));
    c.animate(0);
    if (_hide.isNotEmpty) {
      for (final n in c.root.children) {
        if (_hide.split(',').any((h) => n.name == 'skin:$h')) n.visible = false;
      }
    }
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
    final low = floorHands.containsKey(id);
    final target = low
        ? Vector3(0, h * 0.3, 0.3 * h)
        : Vector3(0, h * 0.5, 0.12 * h);
    var span = h * (low ? 1.0 : 1.15);
    if (_zoom.isNotEmpty) {
      // (a close look: ZOOM=y,z,span as parts of the height)
      final z = [for (final v in _zoom.split(',')) double.parse(v)];
      target.setValues(0, h * z[0], h * z[1]);
      span = h * z[2];
    }
    const fov = 26.0;
    final cam = Camera(yaw: yaw, pitch: -0.1, fov: fov);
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
    out.add(await pic.toImage(_cell * 2, _cell * 2));
    pic.dispose();
    scene.root.children.remove(c.root);
  }
  _r.clearCache();
  c.dispose();
  return out;
}

Future<void> _sheet(String id) async {
  final (ownTimes, ownYaw) = _frames[id]!;
  final times = _times.isEmpty
      ? ownTimes
      : [for (final t in _times.split(',')) double.parse(t)];
  final yaw = _yaw.isEmpty ? ownYaw : double.parse(_yaw);
  final bodies = _rows.isEmpty
      ? _bodies
      : [
          for (final r in _rows.split(';'))
            int.tryParse(r) == null ? r : _bodies[int.parse(r)],
        ];
  final m = moveById(id)!;
  final cols = times.length;
  final rows = bodies.length;
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text('${m.label} ($id, ${m.duration} s)', 18)
    ..layout(maxWidth: width - 10.0)
    ..paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (r, name) in bodies.indexed) {
    final d = _dressed(equipBases.firstWhere((b) => b.$1 == name).$2, r);
    final imgs = await _shoot(d, id, times, yaw);
    keep.addAll(imgs);
    for (final (i, img) in imgs.indexed) {
      final x = _gap + i * (_cell + _gap) + 0.0;
      final y = _head + r * (_cell + _label + _gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(
        '${i == 0 ? '$name  ' : ''}${times[i].toStringAsFixed(2)} s',
        12,
      ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/manners_$id${_clothes ? '_clothes' : ''}.png')
      .writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('manners sheets', () async {
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
      File('/usr/share/fonts/truetype/fonts-japanese-gothic.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final ids = _only.isEmpty ? mannerIds : _only.split(',');
    for (final id in ids) {
      await _sheet(id);
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
