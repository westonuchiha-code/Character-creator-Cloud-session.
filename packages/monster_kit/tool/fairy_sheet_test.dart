// Approval sheets for the fairy. What to draw is read from the
// environment (so every run shares one build):
//   views.png    each of WHO (ready-made names): front, three-quarter,
//                side, back and her face
//   scale.png    WHO in the air beside a grown woman
//   <move>.png   each of WHO through MOVES, FPS pictures a second, CELL wide,
//                SPAN of her heights in view
//   still_<name>.png  each of WHO big, from her front corner and behind
//   parts.png    PARTS ('slot=option+slot=option@shot', by commas; shots
//                face, full, legs, arms, back, side) on the start fairy
//
//   OUT=/some/dir MODE=views,scale WHO='Coal Fairy' \
//     flutter test --enable-impeller --enable-flutter-gpu \
//     tool/fairy_sheet_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _sky = 0xFF2A2D33, _ground = 0xFF3A3E42;

Camera _shot(Vector3 target, double span, double pitch, double yaw) {
  const fov = 24.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.005);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

void _draw(ui.Canvas canvas, ui.Rect at, List<Node> nodes, Camera cam) {
  final renderer = GpuRenderer();
  canvas.save();
  canvas.translate(at.left, at.top);
  canvas.clipRect(ui.Rect.fromLTWH(0, 0, at.width, at.height));
  final scene = Scene(sky: _sky, fogNear: 200, fogFar: 400)
    ..root.add(
      Node(
        name: 'ground',
        mesh: planeMesh(60, 60),
        material: Surface(color: _ground, lit: false),
        layer: -2,
      ),
    );
  nodes.forEach(scene.root.add);
  renderer.paint(canvas, at.size, scene, cam, RenderOptions.clean);
  canvas.restore();
  renderer.clearCache();
}

void _words(ui.Canvas c, String text, double x, double y, [double size = 26]) {
  final b = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: size))
    ..pushStyle(
      ui.TextStyle(fontFamily: 'words', color: const ui.Color(0xFFFFFFFF)),
    )
    ..addText(text);
  c.drawParagraph(
    b.build()..layout(const ui.ParagraphConstraints(width: 1600)),
    ui.Offset(x, y),
  );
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

/// A grown woman, dressed, to see how small they are.
Future<Node> _woman() async {
  const d = RealisticDesign(
    sex: RealisticSex.female,
    outfit: ROutfit.cropTank,
    face: RFaceLook(head: 6),
  );
  final b = RealisticBody.build(d);
  final p = b.ps2!.part(b.spec);
  Uint32List argb(Uint8List p) => Uint32List.fromList([
    for (var i = 0; i < p.length; i += 4)
      p[i + 3] << 24 | p[i] << 16 | p[i + 1] << 8 | p[i + 2],
  ]);
  final page = await imageFromArgb(
    argb(Ps2Picture.of(b.ps2!, d.face).rgba),
    512,
    512,
  );
  return Node(
    name: 'woman',
    mesh: Mesh(
      positions: Float32List.fromList(p.pos),
      normals: Float32List.fromList(p.nor),
      uvs: Float32List.fromList(p.uv),
      indices: Uint32List.fromList(p.idx),
      colors: Uint32List.fromList([
        for (var i = 0; i < p.count; i++)
          () {
            final s =
                (facetShade(
                          Vector3(
                            p.nor[i * 3],
                            p.nor[i * 3 + 1],
                            p.nor[i * 3 + 2],
                          ),
                        ).clamp(0.0, 1.0) *
                        255)
                    .round();
            return 0xFF000000 | s << 16 | s << 8 | s;
          }(),
      ]),
    ),
    material: Surface(texture: page, lit: false, name: 'woman'),
  );
}

void main() {
  setUpAll(() async {
    await GpuRenderer.prepare();
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  final out = env['OUT'] ?? '.';
  final modes = (env['MODE'] ?? 'views').split(',');
  final who = env['WHO']?.split(',');
  final t = fairyType;

  test('fairy sheets', () async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (font.existsSync()) {
      final l = FontLoader('words')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await l.load();
    }
    if (modes.contains('parts')) {
      const w = 560.0, h = 620.0;
      final list = env['PARTS']!.split(',');
      final per = int.parse(env['PER'] ?? '5');
      final rows = (list.length / per).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, one) in list.indexed) {
        final [what, shot] = one.split('@');
        final d =
            (env['ON'] == null
                    ? t.start
                    : t.presets.firstWhere((p) => p.name == env['ON']))
                .copyWith();
        final m = await instantiateMonster(
          buildMonsterModel(
            MonsterKit.repair(
              d.copyWith(
                parts: {
                  ...d.parts,
                  for (final o in what.split('+'))
                    o.split('=').first: o.split('=').last,
                },
              ),
            ),
            FacetLook.clean,
          ),
        );
        m.pose(env['POSE'] ?? 'idle', double.parse(env['AT'] ?? '0.5'));
        final u = m.model.facts['bodyHeight']! as double;
        final mid = m.joints['body']!.position;
        final (at, span, pitch, yaw) = switch (shot) {
          'face' => (Vector3(0, 0.38, 0.02), 0.34, -0.02, 0.5),
          'profile' => (Vector3(0, 0.38, 0.05), 0.34, 0.0, math.pi / 2 - 0.1),
          'head' => (Vector3(0, 0.43, 0), 0.5, -0.05, 0.4),
          'legs' => (Vector3(0, -0.25, 0), 0.72, -0.05, 0.9),
          'arms' => (Vector3(0, 0.12, 0.05), 0.85, -0.02, 0.35),
          'back' => (Vector3(0, -0.15, 0), 1.1, -0.15, math.pi - 0.5),
          'side' => (Vector3(0, -0.15, -0.1), 1.1, -0.05, math.pi / 2),
          _ => (Vector3(0, 0, 0), 1.35, -0.08, 0.6),
        };
        _draw(c, ui.Rect.fromLTWH(i % per * w, i ~/ per * h, w, h), [
          m.root,
        ], _shot(mid + at * u, span * u, pitch, yaw));
        _words(
          c,
          '${what.split('+').map((o) => '${t.slot(o.split('=').first)!.label}: '
              '${t.slot(o.split('=').first)!.options.firstWhere((q) => q.id == o.split('=').last).label}').join(', ')}'
          '  (${m.model.triangles})',
          i % per * w + 10,
          i ~/ per * h + 8,
          18,
        );
      }
      await _save(rec, per * w, rows * h, '$out/${env['NAME'] ?? 'parts'}.png');
      return;
    }
    final cast = <Monster>[];
    for (final d in t.presets.where((d) => who?.contains(d.name) ?? true)) {
      final sw = Stopwatch()..start();
      final m = buildMonsterModel(MonsterKit.repair(d), FacetLook.clean);
      // ignore: avoid_print
      print(
        '${d.name}: ${m.triangles} triangles, ${sw.elapsedMilliseconds} ms; '
        '${[for (final p in m.pieces) '${p.name} ${p.mesh.triangleCount}'].join(', ')}',
      );
      cast.add(await instantiateMonster(m));
    }
    double tall(Monster m) => m.model.facts['bodyHeight']! as double;
    Vector3 off(Monster m) => m.joints['body']!.position;

    if (modes.contains('views')) {
      const w = 640.0, h = 800.0;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        m.pose(env['POSE'] ?? 'idle', double.parse(env['AT'] ?? '0.5'));
        final u = tall(m);
        for (final (k, (yaw, pitch)) in const [
          (0.0, -0.04),
          (0.65, -0.1),
          (math.pi / 2, -0.04),
          (math.pi, -0.1),
        ].indexed) {
          _draw(c, ui.Rect.fromLTWH(k * w, r * h, w, h), [
            m.root,
          ], _shot(off(m) + Vector3(0, u * 0.12, 0), u * 1.95, pitch, yaw));
        }
        final world = Matrix4.identity();
        final chain = <String>[];
        for (String? j = 'head'; j != null; j = m.model.joint(j).parent) {
          chain.insert(0, j);
        }
        for (final j in chain) {
          final n = m.joints[j]!;
          world.multiply(Matrix4.compose(n.position, n.rotation, n.scale));
        }
        final face = world.transformed3(Vector3(0, u * 0.055, u * 0.04));
        _draw(c, ui.Rect.fromLTWH(4 * w, r * h, w * 1.4, h), [
          m.root,
        ], _shot(face, u * 0.34, -0.03, 0.3));
        _words(c, m.model.design.name, 14, r * h + 10);
      }
      await _save(
        rec,
        5.4 * w,
        cast.length * h,
        '$out/${env['NAME'] ?? 'views'}.png',
      );
    }
    if (modes.contains('stills')) {
      // Each one big, from her front corner and from behind.
      const w = 1000.0, h = 1300.0;
      for (final m in cast) {
        m.pose(env['POSE'] ?? 'idle', double.parse(env['AT'] ?? '0.5'));
        final u = tall(m);
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        for (final (k, yaw) in const [0.45, math.pi - 0.6].indexed) {
          _draw(c, ui.Rect.fromLTWH(k * w, 0, w, h), [
            m.root,
          ], _shot(off(m) + Vector3(0, u * 0.06, 0), u * 1.36, -0.05, yaw));
        }
        _words(c, m.model.design.name, 16, 12);
        final name = m.model.design.name.toLowerCase().replaceAll(' ', '_');
        await _save(rec, 2 * w, h, '$out/still_$name.png');
      }
    }
    if (modes.contains('scale')) {
      const w = 1500.0, h = 1300.0;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final woman = await _woman();
      woman.position.setValues(0, 0, -0.15);
      for (final (i, m) in cast.indexed) {
        m.pose('idle', 0.5);
        m.root.position.setValues(
          const [-0.66, 0.44, -0.4, 0.72][i % 4],
          const [1.15, 1.2, 0.62, 0.55][i % 4],
          0.1,
        );
      }
      _draw(c, const ui.Rect.fromLTWH(0, 0, w, h), [
        woman,
        for (final m in cast) m.root,
      ], _shot(Vector3(0, 0.88, 0), 1.95, -0.03, 0));
      await _save(rec, w, h, '$out/scale.png');
      for (final m in cast) {
        m.root.position.setZero();
      }
    }
    if (modes.contains('move')) {
      final fps = int.parse(env['FPS'] ?? '10');
      for (final id in (env['MOVES'] ?? 'idle').split(',')) {
        final w = double.parse(env['CELL'] ?? '380'), h = w;
        final clip = cast.first.model.clip(id)!;
        final n = (clip.duration * fps).round() + (clip.loop ? 0 : 1);
        final per = math.min(n, 9);
        final rows = (n / per).ceil();
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        c.drawColor(const ui.Color(0xFF17191C), ui.BlendMode.src);
        for (final (r, m) in cast.indexed) {
          final u = tall(m);
          for (var i = 0; i < n; i++) {
            m.pose(id, i / fps);
            _draw(
              c,
              ui.Rect.fromLTWH(
                i % per * w,
                44 + (r * rows + i ~/ per) * h,
                w,
                h,
              ),
              [m.root],
              _shot(
                Vector3(
                  0,
                  u * (id == 'ko' ? 0.85 : 1.12),
                  u * (id == 'attack' ? 0.3 : 0),
                ),
                u * double.parse(env['SPAN'] ?? '2.75'),
                -0.12,
                double.parse(env['YAW'] ?? '0.8'),
              ),
            );
          }
        }
        _words(
          c,
          '${clip.label} ($id): ${clip.duration.toStringAsFixed(2)} s, '
          '$fps pictures a second',
          12,
          8,
        );
        await _save(rec, per * w, 44 + cast.length * rows * h, '$out/$id.png');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
