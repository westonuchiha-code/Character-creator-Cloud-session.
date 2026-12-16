// The GPU renderer against the Classic one on characters: see-through
// plastic (the clear vinyl jacket, glasses' lenses, a clear shield), things
// worn flat on others (glasses on a face, a hem on a shoe: depthBias), a
// character playing a move (skinned), and a thumbnail drawn offscreen
// (renderImage). Each in the PS1 look and the clean one; the pictures
// must be close (the GPU's depth buffer settles overlaps the Classic sort
// gets wrong here and there, so a little difference is allowed).
//
//   flutter test --enable-impeller --enable-flutter-gpu test/gpu_compare_test.dart
//
// Without Flutter GPU it is skipped. --dart-define=OUT=<file.png> also
// writes a review sheet: each case a row, Classic left and GPU right.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/painting.dart';

const _out = String.fromEnvironment('OUT');
const _cell = 300, _gap = 4, _head = 26, _label = 18;
const _bg = 0xFF4A5058;
final _looks = [FacetLook.ps1, FacetLook.clean];

Camera _camera(Vector3 target, double span, double yaw, {double pitch = 0}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// A case: its title and how to set up its scene for a look (the scene,
/// the camera, and what to let go after).
typedef _Case = (
  String,
  Future<(Scene, Camera, void Function())> Function(FacetLook look),
);

Scene _stage(Node root, {int sky = _bg}) =>
    Scene(sky: sky, fogNear: 50, fogFar: 90)..root.add(root);

/// A character's case: [d] posed by [pose], seen by [view].
_Case _figure(
  String title,
  CharacterDesign d,
  Camera Function(FacetSpec s) view, {
  void Function(FacetCharacter c)? pose,
  int sky = _bg,
}) => (
  title,
  (look) async {
    final c = await buildFacet(d.toSpec(), look: look);
    pose?.call(c);
    return (_stage(c.root, sky: sky), view(c.model.spec), c.dispose);
  },
);

Camera _body(FacetSpec s, double yaw) {
  final mid = (s.hipsY + s.neckY) / 2 + 0.02;
  return _camera(Vector3(0, mid, 0), (s.neckY - s.hipsY) * 2.6, yaw);
}

Camera _headView(FacetSpec s, double yaw) => _camera(
  Vector3(0, s.neckY + s.head.height * 0.55, 0),
  s.head.height * 2.2,
  yaw,
);

Camera _whole(FacetSpec s, double yaw) {
  final top = s.neckY + s.head.height * 1.2;
  return _camera(Vector3(0, top / 2, 0), top * 1.1, yaw);
}

CharacterDesign _jacket(String tint, {bool open = false}) {
  const id = 'jacket_clear_vinyl';
  final jacket = FacetParts.top(id)!;
  final top = FacetParts.top('hoodie_pullover_kangaroo')!;
  return junoDesign.copyWith(
    top: 'hoodie_pullover_kangaroo',
    outer: id,
    outerOpen: open,
    clear: {CharacterDesign.outerClear: tint},
    colors: {
      ...junoDesign.colors,
      ...top.colorways[1].colors,
      ...jacket.colorways[3].colors,
    },
  );
}

CharacterDesign _glasses(String id, String tint) => junoDesign.copyWith(
  accessories: {...junoDesign.accessories, PartSlot.face: id},
  clear: {'face': tint},
);

/// A move made of keys: arms swinging, a step and a bent knee.
AnimationClip _stepClip(Map<String, Node> joints) {
  Float32List q(Vector3 axis, List<double> angles) => Float32List.fromList([
    for (final a in angles)
      ...() {
        final r = Quaternion.axisAngle(axis, a);
        return [r.x, r.y, r.z, r.w];
      }(),
  ]);
  final times = Float32List.fromList([0, 0.5, 1]);
  final x = Vector3(1, 0, 0), z = Vector3(0, 0, 1);
  Channel ch(String joint, Vector3 axis, List<double> a) =>
      Channel(joints[joint]!, AnimPath.rotation, times, q(axis, a));
  return AnimationClip('step', [
    ch('upperArmL', z, [1.1, 0.9, 1.1]),
    ch('upperArmR', z, [-1.1, -0.9, -1.1]),
    ch('lowerArmL', x, [-0.2, -1.2, -0.2]),
    ch('lowerArmR', x, [-1.2, -0.2, -1.2]),
    ch('upperLegL', x, [-0.6, 0.4, -0.6]),
    ch('upperLegR', x, [0.4, -0.6, 0.4]),
    ch('lowerLegL', x, [0.9, 0.1, 0.9]),
    ch('lowerLegR', x, [0.1, 0.9, 0.1]),
    ch('spine', Vector3(0, 1, 0), [0.25, -0.25, 0.25]),
  ]);
}

void Function(FacetCharacter) _playing(double t) => (c) {
  final a = Animator({'step': _stepClip(c.joints)})
    ..play('step', fade: 0)
    ..update(0);
  a.update(t);
};

Future<_Case> _shield() async {
  final shapes = weaponPartsOf(WeaponSlot.shape);
  final material = shapes.first.options.firstWhere((o) => o.id == 'material');
  final glass = material.labels.indexOf('Clear plastic').toDouble();
  final d = WeaponDesign(
    'beastFace',
    '',
    '',
    {
      'shape': shapes.first.id,
      'rim': 'broad',
      'boss': 'dome',
      'face': 'chevron',
    },
    {'shape.material': glass},
  ).normalized;
  final model = buildWeaponModel(d)!;
  return (
    'Clear shield (3/4 front)',
    (FacetLook look) async {
      final w = await instantiateWeapon(model);
      final checker = WeaponChecker(size: _cell);
      final (scene, cam, _) = checker.sceneFor(
        model,
        FitView(math.pi + 0.6, -0.15, Quaternion.identity()),
        node: w.node,
      );
      scene.sky = _bg;
      return (scene, cam, w.dispose);
    },
  );
}

/// Mean difference per channel and the share of pixels far apart.
(double, double) _diff(Uint8List a, Uint8List b) {
  var diff = 0, far = 0;
  for (var i = 0; i < a.length; i += 4) {
    var d = 0;
    for (var k = 0; k < 4; k++) {
      d += (a[i + k] - b[i + k]).abs();
    }
    diff += d;
    if (d > 90) far++;
  }
  final pixels = a.length ~/ 4;
  return (diff / pixels / 4, far / pixels);
}

Future<Uint8List> _bytes(ui.Image img) async =>
    (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer
        .asUint8List();

Future<ui.Image> _paint(
  Renderer r,
  Scene scene,
  Camera cam,
  RenderOptions o,
) async {
  final rec = ui.PictureRecorder();
  r.paint(
    ui.Canvas(rec),
    const ui.Size(_cell + 0.0, _cell + 0.0),
    scene,
    cam,
    o,
  );
  final pic = rec.endRecording();
  final img = await pic.toImage(_cell, _cell);
  pic.dispose();
  return img;
}

TextPainter _text(String s, double size, {int color = 0xFFF2F2F4}) =>
    TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          color: Color(color),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: _cell * 2.0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the GPU draws characters as the Classic renderer does', (
    t,
  ) async {
    await t.runAsync(() async {
      if (!await GpuRenderer.prepare()) {
        // (CI runs it with REQUIRE_GPU: there it must start.)
        expect(
          const bool.fromEnvironment('REQUIRE_GPU'),
          isFalse,
          reason: '${GpuRenderer.unavailableReason}',
        );
        markTestSkipped('no Flutter GPU here');
        return;
      }
      if (_out.isNotEmpty) {
        final font = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
        if (font.existsSync()) {
          await (FontLoader('Inter')..addFont(
                Future.value(ByteData.sublistView(font.readAsBytesSync())),
              ))
              .load();
        }
      }
      final cases = <_Case>[
        _figure(
          'Clear jacket, purple, over a hoodie (3/4)',
          _jacket('plastic.purple'),
          (s) => _body(s, 0.5),
        ),
        _figure(
          'Clear jacket open, smoke (side)',
          _jacket('plastic.smoke', open: true),
          (s) => _body(s, math.pi / 2 - 0.2),
        ),
        _figure(
          'Glasses: cobalt lenses on the face (3/4)',
          _glasses('face_round_wood', 'glass.cobalt'),
          (s) => _headView(s, 0.6),
        ),
        _figure(
          'Glasses: smoke lenses (front)',
          _glasses('face_spiral_nerd', 'glass.smoke'),
          (s) => _headView(s, 0),
        ),
        await _shield(),
        _figure(
          'Hem on a shoe: baggy jeans, puffy skate shoes',
          keiDesign.copyWith(
            bottom: 'jeans_baggy_wide',
            shoes: 'shoe_skate_puffy',
          ),
          (s) => _camera(Vector3(0, 0.14, 0.02), 0.62, 0.7, pitch: -0.15),
        ),
        _figure(
          'Hem on a shoe: flared jeans, platforms (side)',
          junoDesign.copyWith(bottom: 'jeans_flared', shoes: 'platform'),
          (s) => _camera(Vector3(0, 0.14, 0.02), 0.62, math.pi / 2),
        ),
        for (final at in [0.15, 0.5, 0.8])
          _figure(
            'Playing a move (skinned), ${at}s',
            keiDesign,
            (s) => _whole(s, 0.5),
            pose: _playing(at),
          ),
      ];
      const thumbTitle = 'Thumbnail, offscreen (renderImage), clear bg';
      final rows = cases.length + 1;
      final w = 4 * (_cell + _gap), h = _head + rows * (_cell + _label + _gap);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      for (final (k, s) in [
        'Classic, PS1',
        'GPU, PS1',
        'Classic, clean',
        'GPU, clean',
      ].indexed) {
        _text(s, 15).paint(canvas, ui.Offset(k * (_cell + _gap) + 6.0, 4));
      }
      final keep = <ui.Image>[];
      final problems = <String>[];
      final classic = Renderer();
      final gpu = GpuRenderer();
      final times = <String, List<double>>{'classic': [], 'gpu': []};

      void place(ui.Image img, int row, int col, String title) {
        final x = col * (_cell + _gap) + 0.0;
        final y = _head + row * (_cell + _label + _gap) + 0.0;
        if (col == 0) _text(title, 13).paint(canvas, ui.Offset(x + 4, y));
        canvas.drawImage(img, ui.Offset(x, y + _label), ui.Paint());
      }

      void check(String what, Uint8List a, Uint8List b, {double share = 0.03}) {
        final (mean, far) = _diff(a, b);
        // ignore: avoid_print
        print(
          '$what: mean ${mean.toStringAsFixed(2)}, '
          'far ${(far * 100).toStringAsFixed(2)}%',
        );
        if (mean > 6 || far > share) {
          problems.add('$what: mean $mean, far $far');
        }
      }

      for (final (row, (title, build)) in cases.indexed) {
        for (final (li, look) in _looks.indexed) {
          final (scene, cam, done) = await build(look);
          final o = look.render.copyWith(fog: false);
          final a = await _paint(classic, scene, cam, o);
          times['classic']!.add(classic.stats.ms);
          final b = await _paint(gpu, scene, cam, o);
          times['gpu']!.add(gpu.stats.ms);
          expect(gpu.onGpu, isTrue, reason: '${GpuRenderer.unavailableReason}');
          check('$title, ${look.label}', await _bytes(a), await _bytes(b));
          place(a, row, li * 2, title);
          place(b, row, li * 2 + 1, title);
          keep.addAll([a, b]);
          classic.clearCache();
          gpu.clearCache();
          done();
        }
      }

      // A thumbnail as the creator makes them: see-through background,
      // no fog, drawn offscreen and kept.
      final row = cases.length;
      for (final (li, look) in _looks.indexed) {
        final c = await buildFacet(
          _jacket('plastic.clear').toSpec(),
          look: look,
        );
        final scene = _stage(c.root, sky: 0x00000000);
        final cam = _whole(c.model.spec, 0.4);
        final o = look.render.copyWith(fog: false, lowRes: 120);
        final a = await classic.renderImage(
          scene,
          cam,
          o,
          width: _cell,
          height: _cell,
        );
        final b = await gpu.renderImage(
          scene,
          cam,
          o,
          width: _cell,
          height: _cell,
        );
        expect(gpu.onGpu, isTrue);
        // (Painting more since must not change the kept picture.)
        final before = await _bytes(b);
        for (var k = 0; k < 4; k++) {
          (await _paint(
            gpu,
            _stage(Node(), sky: 0xFFFF00FF),
            cam,
            o,
          )).dispose();
        }
        expect(await _bytes(b), before, reason: 'the thumbnail is its own');
        final bb = await _bytes(b);
        // (120 pixels high: a texel or an edge a pixel apart weighs more;
        // the clean look's smoothed edges against the see-through
        // background more still.)
        check(
          '$thumbTitle, ${look.label}',
          await _bytes(a),
          bb,
          share: look == FacetLook.clean ? 0.08 : 0.05,
        );
        expect(bb[3], 0, reason: 'its background is see-through');
        // (On a checkerboard, so the see-through background shows.)
        for (final (k, img) in [(0, a), (1, b)]) {
          final x = (li * 2 + k) * (_cell + _gap) + 0.0;
          final y = _head + row * (_cell + _label + _gap) + _label + 0.0;
          for (var cy = 0; cy < _cell; cy += 20) {
            for (var cx = 0; cx < _cell; cx += 20) {
              canvas.drawRect(
                ui.Rect.fromLTWH(x + cx, y + cy, 20, 20),
                ui.Paint()
                  ..color = ui.Color(
                    (cx + cy) ~/ 20 % 2 == 0 ? 0xFF8A8A8A : 0xFF6A6A6A,
                  ),
              );
            }
          }
          place(img, row, li * 2 + k, thumbTitle);
        }
        keep.addAll([a, b]);
        c.dispose();
      }

      // Steady frames of a character playing the move (Dart time a frame,
      // after the first few).
      final steady = <String, double>{};
      {
        final c = await buildFacet(keiDesign.toSpec(), look: FacetLook.ps1);
        final scene = _stage(c.root);
        final cam = _whole(c.model.spec, 0.5);
        final o = FacetLook.ps1.render.copyWith(fog: false);
        final a = Animator({'step': _stepClip(c.joints)})
          ..play('step', fade: 0);
        for (final (name, r) in [('classic', classic), ('gpu', gpu)]) {
          var ms = 0.0;
          for (var k = 0; k < 40; k++) {
            a.update(1 / 30);
            final rec = ui.PictureRecorder();
            r.paint(ui.Canvas(rec), const ui.Size(640, 480), scene, cam, o);
            rec.endRecording().dispose();
            if (k >= 10) ms += r.stats.ms;
          }
          steady[name] = ms / 30;
        }
        c.dispose();
      }
      double avg(List<double> v) => v.reduce((a, b) => a + b) / v.length;
      // ignore: avoid_print
      print(
        'Dart time per picture: Classic ${avg(times['classic']!).toStringAsFixed(1)} ms, '
        'GPU ${avg(times['gpu']!).toStringAsFixed(1)} ms (each a new '
        'character); a character moving: Classic '
        '${steady['classic']!.toStringAsFixed(1)} ms, '
        'GPU ${steady['gpu']!.toStringAsFixed(1)} ms a frame',
      );
      if (_out.isNotEmpty) {
        final sheet = await rec.endRecording().toImage(w, h);
        final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File(_out)
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('wrote $_out');
      }
      for (final i in keep) {
        i.dispose();
      }
      gpu.dispose();
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  });
}
