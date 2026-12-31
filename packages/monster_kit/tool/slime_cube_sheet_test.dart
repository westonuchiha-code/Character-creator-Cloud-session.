// Approval sheets for the jelly cubes and what they digest:
//   cubes.png     each of WHO (ready-made names) from its front corner, its
//                 front, its side and above
//   relics.png    everything a slime can have swallowed, by itself, at each
//                 stage of being digested
//   film/f_<n>.png  WHO playing MOVES one after another, side by side, 15
//                 pictures a second
//
//   flutter test tool/slime_cube_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=WHO='Jelly Cube' --dart-define=MODE=cubes,relics,film \
//     --dart-define=MOVES=idle,happy
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/mesher.dart';
import 'package:monster_kit/src/slime/relics.dart';
import 'package:monster_kit/src/slime/round.dart';

const _sky = 0xFF232129, _ground = 0xFF3C3840, _stripe = 0xFF454149;

void _draw(
  ui.Canvas canvas,
  ui.Rect at,
  List<Node> nodes,
  Camera cam,
  double step,
) {
  final renderer = Renderer();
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
  renderer.paint(canvas, at.size, scene, cam, RenderOptions.clean);
  canvas.restore();
  renderer.clearCache();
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

Future<Node> _relic(String id, int stage, bool jaw) async {
  final r = Relic.of(id), patch = relicPatches[id]!;
  final w = (patch.w * 4).round(), h = (patch.h * 4).round();
  final px = r.paint(w, h, stage, bone: 0xFFE0CC9C, steel: 0xFFB8C0C8);
  final m = Mesher(Vector3.zero(), texels: 1);
  for (final t in r.kept(stage, withJaw: jaw)) {
    final c = [for (var k = 0; k < 3; k++) r.corners[t * 3 + k]];
    final uv = [for (var k = 0; k < 3; k++) r.uvs[t * 3 + k]];
    final n = (c[1] - c[0]).cross(c[2] - c[0]), mid = (c[0] + c[1] + c[2]) / 3;
    m.face(c, uv, inside: mid - n);
    if (r.shell && !r.jaw[t]) m.face(c, uv, inside: mid + n);
  }
  return Node(
    name: id,
    mesh: roundOff(m, crease: 0.95).$1,
    material: Surface(
      texture: await imageFromArgb(px, w, h),
      lit: false,
      fogged: false,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const who = String.fromEnvironment('WHO', defaultValue: 'Jelly Cube');
  const moves = String.fromEnvironment('MOVES', defaultValue: 'idle');
  final modes = const String.fromEnvironment(
    'MODE',
    defaultValue: 'cubes',
  ).split(',');

  test('cube sheets', () async {
    if (modes.contains('relics')) {
      const w = 330.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (c, id) in relicPatches.keys.indexed) {
        for (var stage = 0; stage < 3; stage++) {
          final flat = id == 'relicSword' || id == 'shield';
          final node = await _relic(id, stage, stage != 1);
          node.position.setValues(0, 0.6, 0);
          _draw(
            canvas,
            ui.Rect.fromLTWH(c * w, stage * w, w, w),
            [node],
            _shot(Vector3(0, 0.6, 0), 1.35, flat ? -1.0 : -0.1, 0.45),
            0.2,
          );
        }
        // ignore: avoid_print
        print('$id ${Relic.of(id).triangles}');
      }
      await _save(rec, relicPatches.length * w, 3 * w, '$out/relics.png');
    }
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
    Vector3 middle(Monster m) => (m.model.bounds.$1 + m.model.bounds.$2) / 2;
    double span(Monster m) {
      final d = m.model.bounds.$2 - m.model.bounds.$1;
      return math.max(d.y, math.max(d.x, d.z)) * 1.5;
    }

    if (modes.contains('cubes')) {
      const w = 620.0, h = 560.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        // ignore: avoid_print
        print('${m.model.design.name} ${m.model.triangles}');
        m.pose('idle', 0.4);
        for (final (c, (yaw, pitch)) in const [
          (0.6, -0.22),
          (0.0, -0.08),
          (math.pi / 2, -0.08),
          (0.75, -0.8),
        ].indexed) {
          _draw(
            canvas,
            ui.Rect.fromLTWH(c * w, r * h, w, h),
            [m.root],
            _shot(middle(m), span(m), pitch, yaw),
            span(m) * 0.15,
          );
        }
      }
      await _save(rec, 4 * w, cast.length * h, '$out/cubes.png');
    }
    if (modes.contains('film')) {
      Directory('$out/film').createSync(recursive: true);
      var n = 0;
      for (final id in moves.split(',')) {
        final secs = [for (final m in cast) m.model.clip(id)!.duration]
            .reduce(math.max);
        for (var f = 0; f < secs * 15; f++, n++) {
          const w = 400.0, h = 380.0;
          final rec = ui.PictureRecorder();
          final canvas = ui.Canvas(rec);
          for (final (c, m) in cast.indexed) {
            final clip = m.model.clip(id)!;
            final t = f / 15;
            m.pose(
              id,
              clip.loop ? t % clip.duration : math.min(t, clip.duration),
            );
            final cam = _shot(
              middle(m) + Vector3(0, 0.2 * m.model.bounds.$2.y, 0),
              span(m) * 1.35,
              -0.16,
              0.6,
            );
            if (!clip.loop) {
              cam.position.z +=
                  m.joints['body']!.position.z - clip.rootPlace[2];
            }
            _draw(
              canvas,
              ui.Rect.fromLTWH(c * w, 0, w, h),
              [m.root],
              cam,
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
      }
    }
    for (final m in cast) {
      m.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
