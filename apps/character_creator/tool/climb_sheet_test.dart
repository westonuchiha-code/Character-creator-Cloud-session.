// Climbing and ledge sheets (moves_climb.dart): each move over time on
// five bodies (the three frames and both extreme sliders), with the
// ledge, the rope or the wall each figure holds drawn in; from the side
// (VIEW=side) or from behind (VIEW=back). [CLOTHES]=1 dresses the rows
// in a long coat, a long skirt, and baggy jeans with a hat (OFFSET=1, 2
// moves the outfits a row on).
//
//   cd apps/character_creator && flutter test tool/climb_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=MOVES=ledgeHang,ropeClimb]
//     [--dart-define=VIEW=back] [--dart-define=CLOTHES=1]
//     [--enable-impeller --enable-flutter-gpu --dart-define=GPU=1]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/climb');
const _only = String.fromEnvironment('MOVES');
const _view = String.fromEnvironment('VIEW', defaultValue: 'side');
const _clothes = String.fromEnvironment('CLOTHES') == '1';
const _offset = int.fromEnvironment('OFFSET');
const _times = String.fromEnvironment('TIMES');

const _cell = int.fromEnvironment('CELL', defaultValue: 220);
const _gap = 4, _head = 34, _label = 22;
const _bg = 0xFF3A3F47;

const _bodies = [
  'Small frame',
  'Large frame',
  'Mini frame',
  'Extreme sliders, tall',
  'Extreme sliders, short',
];

/// The moments shown of each move (seconds).
const _frames = <String, List<double>>{
  'ledgeGrab': [0, 0.1, 0.18, 0.3, 0.45, 0.7, 1.2],
  'ledgeHang': [0, 0.8, 1.6, 2.4],
  'ledgeShimmyLeft': [0, 0.2, 0.4, 0.6, 0.8],
  'ledgeShimmyRight': [0, 0.2, 0.4, 0.6, 0.8],
  'ledgeDrop': [0, 0.08, 0.16, 0.24, 0.32, 0.4],
  'ropeClimb': [0, 0.3, 0.6, 0.9, 1.3, 1.7, 2.0],
  'wallClimb': [0, 0.3, 0.6, 0.9, 1.2, 1.5],
};

double get _yaw => switch (_view) {
  'side' => -math.pi / 2,
  'back' => math.pi - 0.35,
  'front' => 0.6,
  _ => double.parse(_view),
};

Mesh _box(double x0, double x1, double y0, double y1, double z0, double z1) {
  final b = MeshBuilder();
  void quad(Vector3 a, Vector3 c, Vector3 d, Vector3 e, Vector3 n) {
    final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, 0, 0);
    b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, 1, 0);
    b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, 1, 1);
    b.vertex(e.x, e.y, e.z, n.x, n.y, n.z, 0, 1);
    b.triangle(i, i + 1, i + 2);
    b.triangle(i, i + 2, i + 3);
  }

  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  // front (-z), top (+y), back (+z), sides
  quad(v(x0, y0, z0), v(x0, y1, z0), v(x1, y1, z0), v(x1, y0, z0), v(0, 0, -1));
  quad(v(x0, y1, z0), v(x0, y1, z1), v(x1, y1, z1), v(x1, y1, z0), v(0, 1, 0));
  quad(v(x1, y0, z1), v(x1, y1, z1), v(x0, y1, z1), v(x0, y0, z1), v(0, 0, 1));
  quad(v(x0, y0, z1), v(x0, y1, z1), v(x0, y1, z0), v(x0, y0, z0), v(-1, 0, 0));
  quad(v(x1, y0, z0), v(x1, y1, z0), v(x1, y1, z1), v(x1, y0, z1), v(1, 0, 0));
  return b.build();
}

/// A rope: short round pieces one over another (each sorts on its own).
List<Node> _rope(double z, double y0, double y1, double r) {
  final out = <Node>[];
  const sides = 6, step = 0.06;
  for (var y = y0; y < y1; y += step) {
    final b = MeshBuilder();
    for (var i = 0; i < sides; i++) {
      final a0 = 2 * math.pi * i / sides, a1 = 2 * math.pi * (i + 1) / sides;
      final c0 = math.cos(a0), s0 = math.sin(a0);
      final c1 = math.cos(a1), s1 = math.sin(a1);
      final k = b.vertex(r * c0, y, z + r * s0, c0, 0, s0, 0, 0);
      b.vertex(r * c1, y, z + r * s1, c1, 0, s1, 1, 0);
      b.vertex(r * c1, y + step, z + r * s1, c1, 0, s1, 1, 1);
      b.vertex(r * c0, y + step, z + r * s0, c0, 0, s0, 0, 1);
      b.triangle(k, k + 2, k + 1);
      b.triangle(k, k + 3, k + 2);
    }
    out.add(
      Node(mesh: b.build(), material: Surface(color: 0xFFB89A62), layer: -1),
    );
  }
  return out;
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

/// GPU=1: drawn with the depth buffer, as the app draws them (needs
/// --enable-impeller --enable-flutter-gpu).
const _gpu = String.fromEnvironment('GPU') == '1';
GpuRenderer? _g;

CharacterDesign _dressed(CharacterDesign d, int row) {
  if (!_clothes) return d;
  bool fits(PartSlot slot, String id) =>
      FacetParts.fitting(slot, d.body).any((p) => p.id == id);
  return switch ((row + _offset) % 3) {
    0 when fits(PartSlot.top, 'coat_long') => d.copyWith(
      outer: 'coat_long',
      outerOpen: false,
    ),
    1 when fits(PartSlot.bottom, 'skirt_long_flowy') => d.copyWith(
      bottom: 'skirt_long_flowy',
    ),
    _ => d.copyWith(
      bottom: fits(PartSlot.bottom, 'jeans_baggy_wide')
          ? 'jeans_baggy_wide'
          : d.bottom,
      accessories: {...d.accessories, PartSlot.head: 'hat_bucket_soft'},
    ),
  };
}

Future<List<ui.Image>> _shoot(
  CharacterDesign design,
  String id,
  List<double> times,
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
  final grip = climbGripOf(clip)!;
  final h = c.model.spec.height;
  final props = <Node>[];
  final at = grip.at;
  switch (grip.kind) {
    case 'ledge':
      props.add(
        Node(
          mesh: _box(-1.2, 1.2, at.y - 2.2 * h, at.y, at.z, at.z + 0.8),
          material: Surface(color: 0xFF7D756A),
          layer: -1,
        ),
      );
    case 'rope':
      props.addAll(_rope(at.z, at.y - 1.6 * h, at.y + 0.5 * h, 0.014 * h));
    default:
      props.add(
        Node(
          mesh: _box(-1.2, 1.2, -0.2, at.y + 1.2 * h, at.z, at.z + 0.3),
          material: Surface(color: 0xFF5F6B52),
          layer: -1,
        ),
      );
  }
  // The frame: around the grip for a ledge, around the body otherwise.
  restPose(rig);
  clip.apply(0);
  final hipsY = c.joints['hips']!.position.y;
  final target = grip.kind == 'ledge'
      ? Vector3(0, at.y - 0.5 * h, 0.1 * h)
      : Vector3(0, hipsY + 0.1 * h, 0.08 * h);
  final span = h * 1.45;
  final out = <ui.Image>[];
  for (final t in times) {
    restPose(rig);
    clip.apply(math.min(t, clip.duration - 1e-4));
    c.animate(0);
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90);
    for (final p in props) {
      scene.root.add(p);
    }
    scene.root.add(c.root);
    const fov = 26.0;
    final cam = Camera(yaw: _yaw, pitch: -0.12, fov: fov);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    final g = _g;
    if (g != null) {
      out.add(
        await g.renderImage(
          scene,
          cam,
          look.render.copyWith(fog: false),
          width: _cell * 2,
          height: _cell * 2,
        ),
      );
      scene.root.children.clear();
      continue;
    }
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
    scene.root.children.clear();
  }
  _r.clearCache();
  c.dispose();
  return out;
}

Future<void> _sheet(String id) async {
  final times = _times.isEmpty
      ? _frames[id]!
      : [for (final t in _times.split(',')) double.parse(t)];
  final m = moveById(id)!;
  final cols = times.length;
  final rows = _bodies.length;
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text('${m.label} ($id, ${m.duration} s, $_view)', 18)
    ..layout(maxWidth: width - 10.0)
    ..paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (r, name) in _bodies.indexed) {
    final d = _dressed(equipBases.firstWhere((b) => b.$1 == name).$2, r);
    final imgs = await _shoot(d, id, times);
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
  final tag = _clothes ? '_clothes$_offset' : '';
  File('$_out/climb_${id}_$_view$tag.png')
      .writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('climbing sheets', () async {
    if (_gpu) {
      expect(await GpuRenderer.prepare(), isTrue);
      _g = GpuRenderer();
    }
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
    final ids = _only.isEmpty ? climbIds : _only.split(',');
    for (final id in ids) {
      await _sheet(id);
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
