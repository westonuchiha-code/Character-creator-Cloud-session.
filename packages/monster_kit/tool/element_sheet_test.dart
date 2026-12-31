// Approval sheets for elements (elements.dart) on a monster:
//   views.png     each of WHO (ready-made names) from the side, front,
//                 three-quarter, back and its face
//   faces.png     each one's head from the front, three-quarter and side
//   size.png      WHO side by side, at the same scale
//   film/f_<n>.png  WHO playing MOVES, side by side, 15 pictures a second
//
//   flutter test tool/element_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=TYPE=cat --dart-define=WHO='Fire Cat' \
//     --dart-define=MODE=views,film --dart-define=MOVES=idle,walk
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _sky = 0xFF1C1A20, _ground = 0xFF37333A, _stripe = 0xFF3F3B42;

Camera _shot(Vector3 target, double span, double pitch, double yaw) {
  const fov = 28.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.01);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

/// Draws [monsters] in [at] (one picture).
void _draw(
  ui.Canvas canvas,
  ui.Rect at,
  List<Monster> monsters,
  Camera cam, {
  double along = 0,
  double step = 1,
}) {
  final renderer = Renderer();
  final ground = Node(
    name: 'ground',
    mesh: planeMesh(200, 200),
    material: Surface(color: _ground, lit: false),
    layer: -2,
  );
  final stripes = Node(name: 'stripes');
  for (var k = -10; k < 12; k++) {
    stripes.add(
      Node(
        name: 'stripe',
        mesh: planeMesh(200, step),
        material: Surface(color: _stripe, lit: false),
        layer: -1,
      )..position.setValues(0, 0, 2 * step * k - along % (2 * step)),
    );
  }
  canvas.save();
  canvas.translate(at.left, at.top);
  canvas.clipRect(ui.Rect.fromLTWH(0, 0, at.width, at.height));
  final scene = Scene(sky: _sky, fogNear: 200, fogFar: 400)
    ..root.add(ground)
    ..root.add(stripes);
  for (final m in monsters) {
    m.faceEffects(cam);
    scene.root.add(m.root);
  }
  renderer.paint(canvas, at.size, scene, cam, RenderOptions.clean);
  canvas.restore();
  renderer.clearCache();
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

/// The middle of its face, and how much to show of it (metres).
(Vector3, double) _face(Monster m) {
  final d = m.model.design;
  if (m.model.joints.any((j) => j.name == 'head')) {
    final hu = DogSpec(d).hu;
    final at = m.model.joint('head').bind;
    return (at + Vector3(0, hu * 0.25, hu * 0.8), hu * 5);
  }
  final hook = m.model.attach.firstWhere((a) => a.name == 'mouth');
  final wide = d.type == 'scorpionCrab'
      ? ScorpionCrabSpec(d).shell.width * 1.1
      : (m.model.bounds.$2.y - m.model.bounds.$1.y) * 0.8;
  return (m.model.joint(hook.joint).bind + hook.offset, wide);
}

/// SET=slot:option,...: with those parts instead (elementParts:none,...).
MonsterDesign _set(MonsterDesign d) {
  const set = String.fromEnvironment('SET');
  if (set.isEmpty) return d;
  return MonsterKit.repair(
    d.copyWith(
      parts: {
        ...d.parts,
        for (final p in set.split(',')) p.split(':').first: p.split(':').last,
      },
    ),
  );
}

/// PLAIN=true: without its element, in a pale coat, to judge its shape.
MonsterDesign _plain(MonsterDesign d) => !const bool.fromEnvironment('PLAIN')
    ? _set(d)
    : MonsterKit.repair(
        d.copyWith(
          parts: {...d.parts, for (final s in elementSlots) s.id: 'none'},
          colors: {...d.colors, 'coat': 0xFF8A8078, 'under': 0xFFA89C90},
        ),
      );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const type = String.fromEnvironment('TYPE', defaultValue: 'cat');
  const who = String.fromEnvironment('WHO', defaultValue: 'Fire Cat');
  const moves = String.fromEnvironment('MOVES', defaultValue: 'idle,walk');
  final modes = const String.fromEnvironment(
    'MODE',
    defaultValue: 'views',
  ).split(',');

  test('element sheets', () async {
    final kind = MonsterKit.of(type)!;
    final cast = [
      for (final n in who.split(','))
        await instantiateMonster(
          buildMonsterModel(
            _plain(kind.presets.firstWhere((d) => d.name == n)),
            FacetLook.clean,
          ),
        ),
    ];
    Vector3 middle(Monster m) {
      final (lo, hi) = m.model.bounds;
      return (lo + hi) / 2;
    }

    double span(Monster m) {
      final (lo, hi) = m.model.bounds;
      return math.max(hi.y - lo.y, math.max(hi.z - lo.z, hi.x - lo.x) * 0.8) *
          1.15;
    }

    if (modes.contains('views')) {
      const w = 640.0, h = 560.0;
      const views = [
        ('side', math.pi / 2, -0.06),
        ('three', 0.7, -0.2),
        ('front', 0.0, -0.06),
        ('back', 2.5, -0.3),
        ('above', 1.1, -0.95),
      ];
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        m.pose('idle', 0.4);
        m.playEffects(0.4);
        for (final (c, (_, yaw, pitch)) in views.indexed) {
          _draw(
            canvas,
            ui.Rect.fromLTWH((c % 3) * w, (r * 2 + c ~/ 3) * h, w, h),
            [m],
            _shot(middle(m), span(m), pitch, yaw),
            step: span(m) * 0.2,
          );
        }
        final (face, wide) = _face(m);
        _draw(
          canvas,
          ui.Rect.fromLTWH(2 * w, (r * 2 + 1) * h, w, h),
          [m],
          _shot(face, wide * 1.3, -0.06, 0.45),
          step: span(m) * 0.2,
        );
      }
      await _save(rec, 3 * w, cast.length * 2 * h, '$out/views.png');
    }
    if (modes.contains('faces')) {
      const w = 640.0, h = 560.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        m.pose('idle', 0.4);
        m.playEffects(0.4);
        final (face, wide) = _face(m);
        for (final (c, yaw) in const [0.0, 0.75, math.pi / 2].indexed) {
          _draw(
            canvas,
            ui.Rect.fromLTWH(c * w, r * h, w, h),
            [m],
            _shot(face, wide, -0.08, yaw),
            step: span(m) * 0.2,
          );
        }
      }
      await _save(rec, 3 * w, cast.length * h, '$out/faces.png');
    }
    if (modes.contains('size')) {
      const w = 1500.0, h = 860.0;
      final rec = ui.PictureRecorder();
      // (Noses in line, side by side.)
      var x = 0.0, high = 0.0;
      // (Something wider than it is long is seen from its front corner.)
      const broad = type == 'scorpionCrab' || type == 'mushroom';
      for (final m in cast) {
        final (lo, hi) = m.model.bounds;
        m.pose('idle', 0.4);
        m.playEffects(0.4);
        if (broad) {
          m.root.position.setValues(x - lo.x, 0, 0);
          x += (hi.x - lo.x) * 1.1 + 0.6;
          high = math.max(high, hi.y);
          continue;
        }
        m.root.position.setValues(0, 0, x - hi.z);
        x -= (hi.z - lo.z) + 0.1;
        high = math.max(high, hi.y);
      }
      _draw(
        ui.Canvas(rec),
        const ui.Rect.fromLTWH(0, 0, w, h),
        cast,
        _shot(
          broad
              ? Vector3(x / 2, high * 0.45, 0)
              : Vector3(0, high * 0.45, x / 2),
          math.max(high * 1.2, x.abs() * (broad ? 1.3 : 1.12) * h / w),
          broad ? -0.2 : -0.08,
          broad ? 0.35 : math.pi / 2,
        ),
        step: 0.25,
      );
      await _save(rec, w, h, '$out/size.png');
    }
    if (modes.contains('film')) {
      for (final m in cast) {
        m.root.position.setValues(0, 0, 0);
      }
      Directory('$out/film').createSync(recursive: true);
      const yawText = String.fromEnvironment('YAW', defaultValue: '1.05');
      final yaw = double.parse(yawText);
      var n = 0;
      for (final id in moves.split(',')) {
        final secs = [
          for (final m in cast)
            m.model.clip(id)!.loop
                ? math.max(2.0, m.model.clip(id)!.duration)
                : m.model.clip(id)!.duration + 0.2,
        ].reduce(math.max);
        for (var f = 0; f < secs * 15; f++, n++) {
          const w = 480.0, h = 420.0;
          final rec = ui.PictureRecorder();
          final canvas = ui.Canvas(rec);
          for (final (c, m) in cast.indexed) {
            final clip = m.model.clip(id)!;
            final t = f / 15;
            m.pose(
              id,
              clip.loop ? t % clip.duration : math.min(t, clip.duration),
            );
            m.playEffects(n / 15);
            final cam = _shot(middle(m), span(m) * 1.12, -0.16, yaw);
            if (clip.rootOffset != null) {
              cam.position.z +=
                  m.joints['body']!.position.z - clip.rootPlace[2];
            }
            _draw(
              canvas,
              ui.Rect.fromLTWH(c * w, 0, w, h),
              [m],
              cam,
              along: (clip.rootSpeed ?? 0) * t,
              step: span(m) * 0.2,
            );
          }
          await _save(
            rec,
            cast.length * w,
            h,
            '$out/film/f_${n.toString().padLeft(3, '0')}.png',
          );
        }
      }
    }
    for (final m in cast) {
      m.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
