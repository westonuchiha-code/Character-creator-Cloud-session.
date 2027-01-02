// Approval sheets for the fleshy slimes (meat, brain, maw):
//   stills.png      each of WHO (ready-made names) from its front corner, its
//                   front, its back, above, mid-threat, and a close-up
//   film/f_<n>.png  WHO playing MOVES one after another, side by side, FPS
//                   pictures a second
//   big_<name>.png  one large still of each of WHO
//   views.png       the first of WHO large: corner, top, low on its front
//   sides.png       the first of WHO large, from four sides
//   seams.png       it close up, at rest and mid-threat, from two corners
//   bases.png       PARTS (slot=option,...) on every shape (or SHAPES, large),
//                   at rest and in BASE_MOVE (threat) at BASE_MS
//
//   flutter test tool/flesh_cube_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=WHO='Meat Cube' --dart-define=MODE=stills,big,film,bases \
//     --dart-define=MOVES=idle,threat,attack,ko
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _sky = 0xFF232129, _ground = 0xFF3C3840, _stripe = 0xFF454149;

final _deep = GpuRenderer();

Future<void> _draw(
  ui.Canvas canvas,
  ui.Rect at,
  List<Node> nodes,
  Camera cam,
  double step,
) async {
  // (GPU=true, with Impeller and Flutter GPU on: drawn by depth, as the app does.)
  const gpu = bool.fromEnvironment('GPU');
  final scene = Scene(sky: _sky, fogNear: 200, fogFar: 400)
    ..root.add(
      Node(
        name: 'ground',
        mesh: planeMesh(200, 200),
        material: Surface(color: _ground, lit: false),
        layer: -2,
      ),
    );
  for (var k = -10; k < 12; k++) {
    scene.root.add(
      Node(
        name: 'stripe',
        mesh: planeMesh(200, step),
        material: Surface(color: _stripe, lit: false),
        layer: -1,
      )..position.setValues(0, 0, 2 * step * k),
    );
  }
  nodes.forEach(scene.root.add);
  canvas.save();
  canvas.translate(at.left, at.top);
  canvas.clipRect(ui.Rect.fromLTWH(0, 0, at.width, at.height));
  if (gpu) {
    await GpuRenderer.prepare();
    final img = await _deep.renderImage(
      scene,
      cam,
      RenderOptions.clean,
      width: at.width.round(),
      height: at.height.round(),
    );
    canvas.drawImage(img, ui.Offset.zero, ui.Paint());
    img.dispose();
  } else {
    final renderer = Renderer();
    renderer.paint(canvas, at.size, scene, cam, RenderOptions.clean);
    renderer.clearCache();
  }
  canvas.restore();
}

Camera _shot(Vector3 target, double span, double pitch, double yaw) {
  const fov = 28.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.01);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String to,
) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(to).writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const who = String.fromEnvironment(
    'WHO',
    defaultValue: 'Meat Cube,Brain Cube,Mouth Cube',
  );
  const moves = String.fromEnvironment(
    'MOVES',
    defaultValue: 'idle,threat,attack,ko',
  );
  const parts = String.fromEnvironment('PARTS', defaultValue: 'mouth=maw');
  const fps = int.fromEnvironment('FPS', defaultValue: 15);
  final modes = const String.fromEnvironment(
    'MODE',
    defaultValue: 'stills',
  ).split(',');

  Vector3 middle(Monster m) => (m.model.bounds.$1 + m.model.bounds.$2) / 2;
  double span(Monster m) {
    final d = m.model.bounds.$2 - m.model.bounds.$1;
    return math.max(d.y, math.max(d.x, d.z)) * 1.42;
  }

  test('flesh sheets', () async {
    final kind = MonsterKit.of('slime')!;
    final cast = [
      for (final n in who.split(','))
        await instantiateMonster(
          buildMonsterModel(
            kind.presets.firstWhere((d) => d.name == n),
            FacetLook.clean,
          ),
        ),
    ];
    if (modes.contains('stills')) {
      const w = 560.0, h = 520.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        // ignore: avoid_print
        print('${m.model.design.name} ${m.model.triangles}');
        for (final (c, (yaw, pitch, move, at, close)) in const [
          (0.6, -0.22, 'idle', 0.0, 1.0),
          (0.0, -0.08, 'idle', 0.0, 1.0),
          (2.5, -0.3, 'idle', 0.0, 1.0),
          (0.75, -0.85, 'idle', 0.0, 1.0),
          (0.35, -0.12, 'threat', 0.2, 1.1),
          (0.3, -0.18, 'idle', 0.0, 0.5),
        ].indexed) {
          m.pose(move, at);
          await _draw(
            canvas,
            ui.Rect.fromLTWH(c % 3 * w, (r * 2 + c ~/ 3) * h, w, h),
            [m.root],
            _shot(
              middle(m) + Vector3(0, move == 'threat' ? 0.06 * span(m) : 0, 0),
              span(m) * close,
              pitch,
              yaw,
            ),
            span(m) * 0.15,
          );
        }
      }
      await _save(rec, 3 * w, cast.length * 2 * h, '$out/stills.png');
    }
    if (modes.contains('big')) {
      const w = 1400.0, h = 1300.0;
      for (final m in cast) {
        final rec = ui.PictureRecorder();
        m.pose('idle', 0);
        await _draw(
          ui.Canvas(rec),
          const ui.Rect.fromLTWH(0, 0, w, h),
          [m.root],
          _shot(middle(m), span(m) * 0.95, -0.2, 0.42),
          span(m) * 0.15,
        );
        final name = m.model.design.name.toLowerCase().replaceAll(' ', '_');
        await _save(rec, w, h, '$out/big_$name.png');
      }
    }
    if (modes.contains('views')) {
      const w = 900.0, h = 840.0;
      final m = cast.first, rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      m.pose('idle', 0);
      final low = middle(m)..y = m.model.bounds.$2.y * 0.22;
      for (final (i, (at, much, pitch, yaw)) in [
        (middle(m), 0.95, -0.2, 0.42),
        (middle(m), 1.0, -1.15, 0.42),
        (low, 0.55, -0.3, 0.0),
      ].indexed) {
        await _draw(
          canvas,
          ui.Rect.fromLTWH(i * w, 0, w, h),
          [m.root],
          _shot(at, span(m) * much, pitch, yaw),
          span(m) * 0.15,
        );
      }
      await _save(rec, 3 * w, h, '$out/views.png');
    }
    if (modes.contains('bases')) {
      const only = String.fromEnvironment('SHAPES');
      const w = only == '' ? 420.0 : 840.0, h = only == '' ? 400.0 : 800.0;
      const move = String.fromEnvironment('BASE_MOVE', defaultValue: 'threat');
      const at = int.fromEnvironment('BASE_MS', defaultValue: 200) / 1000;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final shapes = [
        for (final o in kind.slot('shape')!.options)
          if (only == '' || only.split(',').contains(o.id)) o,
      ];
      for (final (i, o) in shapes.indexed) {
        final d = kind.presets.firstWhere(
          (d) => d.name == who.split(',').first,
        );
        final m = await instantiateMonster(
          buildMonsterModel(
            MonsterKit.repair(
              d.copyWith(
                sizes: {
                  ...d.sizes,
                  // (BASE_END: every size at its least, 0, or its most, 1000.)
                  if (const int.fromEnvironment('BASE_END', defaultValue: -1)
                      case final e when e >= 0)
                    for (final z in MonsterKit.of('slime')!.sliders)
                      z.id: z.min + (z.max - z.min) * e / 1000,
                },
                parts: {
                  ...d.parts,
                  'shape': o.id,
                  for (final p in parts.split(','))
                    p.split('=').first: p.split('=').last,
                },
              ),
            ),
            FacetLook.clean,
          ),
        );
        // ignore: avoid_print
        print('${o.id} ${m.model.triangles}');
        for (var q = 0; q < 2; q++) {
          m.pose(q == 0 ? 'idle' : move, q * at);
          await _draw(
            canvas,
            ui.Rect.fromLTWH(i % 5 * w, (i ~/ 5 * 2 + q) * h, w, h),
            [m.root],
            _shot(
              middle(m) + Vector3(0, q * 0.06 * span(m), 0),
              span(m) * (1 + 0.1 * q),
              const int.fromEnvironment('BASE_PITCH', defaultValue: -200) /
                  1000,
              const int.fromEnvironment('BASE_YAW', defaultValue: 450) / 1000,
            ),
            span(m) * 0.15,
          );
        }
        m.dispose();
      }
      await _save(
        rec,
        math.min(5, shapes.length) * w,
        (shapes.length / 5).ceil() * 2 * h,
        '$out/bases.png',
      );
    }
    for (final (name, much, shots) in const [
      (
        'sides',
        1.0,
        [
          ('idle', 0.0, 0.5, -0.2),
          ('idle', 0.0, 2.07, -0.2),
          ('idle', 0.0, 3.64, -0.2),
          ('idle', 0.0, 5.21, -0.2),
        ],
      ),
      (
        'seams',
        0.5,
        [
          ('idle', 0.0, 0.5, -0.1),
          ('threat', 0.4, 0.5, -0.1),
          ('idle', 0.0, 2.3, -0.35),
          ('threat', 0.4, 2.3, -0.35),
        ],
      ),
    ]) {
      if (!modes.contains(name)) continue;
      const w = 900.0, h = 820.0;
      final m = cast.first, rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (c, (move, at, yaw, pitch)) in shots.indexed) {
        m.pose(move, at);
        await _draw(
          canvas,
          ui.Rect.fromLTWH(c % 2 * w, c ~/ 2 * h, w, h),
          [m.root],
          _shot(middle(m), span(m) * much, pitch, yaw),
          span(m) * 0.15,
        );
      }
      await _save(rec, 2 * w, 2 * h, '$out/$name.png');
    }
    if (modes.contains('film')) {
      Directory('$out/film').createSync(recursive: true);
      var n = 0;
      for (final id in moves.split(',')) {
        final secs = [for (final m in cast) m.model.clip(id)!.duration]
            .reduce(math.max);
        for (var f = 0; f < secs * fps; f++, n++) {
          const w = 640.0, h = 560.0;
          final rec = ui.PictureRecorder();
          final canvas = ui.Canvas(rec);
          for (final (c, m) in cast.indexed) {
            final clip = m.model.clip(id)!;
            final t = f / fps;
            m.pose(
              id,
              clip.loop ? t % clip.duration : math.min(t, clip.duration),
            );
            await _draw(
              canvas,
              ui.Rect.fromLTWH(c * w, 0, w, h),
              [m.root],
              _shot(
                middle(m) + Vector3(0, 0.1 * m.model.bounds.$2.y, 0),
                span(m) * 1.4,
                -0.16,
                0.5,
              ),
              span(m) * 0.15,
            );
          }
          await _save(
            rec,
            cast.length * w,
            h,
            '$out/film/f_${n.toString().padLeft(3, '0')}.png',
          );
        }
        // ignore: avoid_print
        print('$id to $n');
      }
    }
    for (final m in cast) {
      m.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
