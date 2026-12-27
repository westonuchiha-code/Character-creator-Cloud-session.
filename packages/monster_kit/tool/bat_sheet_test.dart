// Approval sheets for the bat (package:monster_kit), drawn with engine3d's
// renderer:
//   presets.png        every ready-made bat, front three-quarter
//   presets_faces.png every ready-made bat close, from the front
//   heads.png          every head with every ear (close, from the front)
//   eyes.png           every eye x look on every head, from the front
//   ears.png           every ear with every tragus, on three heads
//   noses.png          every nose on every head, with the teeth cycling
//   teeth.png          every set of teeth on every head, the jaw open
//   wings.png          every wing shape x edge, small to big, from above
//   bodies.png         every build x fur, with the fur markings cycling
//   tails.png          every tail on every build, from behind and above
//   colourways_<n>.png every colourway, clean and PS1
//   moves_<n>.png      strips of every move on a spread of builds
//   attacks.png        strips of its attacks (ATTACKS) on BUILDS, FRAMES each
//   shuffle.png        random bats
//
//   flutter test tool/bat_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=presets,heads
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const headerH = 44.0;
const grey = 0xFF8C8C90;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

class Sheet {
  Sheet(this.cols, this.rows, this.cw, this.ch, String title) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(grey),
    );
    _text(canvas, title, 12, 12, size: 17);
  }
  final int cols, rows;
  final double cw, ch;
  final rec = ui.PictureRecorder();
  late final canvas = ui.Canvas(rec);
  final renderer = Renderer();
  double get w => cw * cols;
  double get h => headerH + ch * rows;

  void cell(
    Monster m,
    int col,
    int row,
    Camera cam, {
    bool ps1 = false,
    String? label,
  }) {
    canvas.save();
    canvas.translate(col * cw, headerH + row * ch);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw, ch));
    final ground = Node(
      name: 'ground',
      mesh: planeMesh(80, 80),
      material: Surface(color: 0xFF6E6E72, lit: false),
      layer: -1,
    );
    renderer.paint(
      canvas,
      ui.Size(cw, ch),
      Scene(sky: grey, fogNear: 200, fogFar: 400)
        ..root.add(ground)
        ..root.add(m.root),
      cam,
      ps1 ? RenderOptions(lowRes: ch ~/ 2) : RenderOptions.clean,
    );
    canvas.restore();
    renderer.clearCache();
    if (label != null) {
      _text(
        canvas,
        label,
        col * cw + 6,
        headerH + row * ch + ch - 18,
        size: 11,
      );
    }
  }

  /// A line round every cell.
  void frames() {
    final line = ui.Paint()..color = const ui.Color(0xFF9C9CA2);
    for (var c = 1; c < cols; c++) {
      canvas.drawRect(ui.Rect.fromLTWH(c * cw, headerH, 1, ch * rows), line);
    }
    for (var r = 1; r < rows; r++) {
      canvas.drawRect(ui.Rect.fromLTWH(0, headerH + r * ch, w, 1), line);
    }
  }

  Future<void> save(String path) async {
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }
}

Camera shot(
  Vector3 target,
  double span,
  double pitch,
  double yaw, {
  double fov = 28,
}) {
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.01);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

/// The whole bat, front three-quarter, a little from above.
Camera whole(Monster m, {double yaw = 0.6, double pitch = -0.4, double k = 1}) {
  final s = BatSpec(m.model.design);
  final at = m.model.joint('body').bind;
  return shot(at + Vector3(0, 0, 0), s.u * 1.05 * k, pitch, yaw);
}

/// Close on the tail end, from behind and above.
Camera rear(Monster m) {
  final s = BatSpec(m.model.design);
  final at = m.model.joint('body').bind + Vector3(0, 0, -0.16 * s.u);
  return shot(at, s.u * 0.75, -1.2, math.pi - 0.4);
}

/// Close on the head, from in front.
Camera face(Monster m, {double yaw = 0.35, double pitch = -0.12}) {
  final s = BatSpec(m.model.design);
  final at = m.model.joint('body').bind + s.head.centre;
  final size = math.max(s.head.length * 1.5, s.ear.height * 0.9 + s.hu * 1.6);
  return shot(at + Vector3(0, s.ear.height * 0.3, 0), size, pitch, yaw);
}

Future<Monster> make(MonsterDesign d, {bool ps1 = false, String? pose}) async {
  final fixed = MonsterKit.repair(d);
  expect(MonsterKit.validate(fixed), isEmpty, reason: d.name);
  final m = await instantiateMonster(
    buildMonsterModel(fixed, ps1 ? FacetLook.ps1 : FacetLook.clean),
  );
  if (pose != null) m.pose(pose, 0);
  return m;
}

MonsterDesign set(
  MonsterDesign d,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
]) => d.copyWith(parts: {...d.parts, ...parts}, sizes: {...d.sizes, ...sizes});

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

List<String> options(String slot) => [
  for (final o in batType.slot(slot)!.options) o.id,
];

MonsterColorway way(int i) => batType.colorways[i % batType.colorways.length];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'presets');
  final modes = mode.split(',');
  bool want(String m) => modes.contains(m) || modes.contains('all');
  final start = batType.start;

  test('bat sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    if (want('look')) {
      // One bat big, from round about (PRESET=name, POSE=move, T=seconds).
      const name = String.fromEnvironment('PRESET');
      const pose = String.fromEnvironment('POSE', defaultValue: 'none');
      const at = String.fromEnvironment('T', defaultValue: '0');
      final d = name.isEmpty
          ? start
          : batType.presets.firstWhere((p) => p.name == name);
      const parts = String.fromEnvironment('PARTS'); // e.g. head=fox;nose=leaf
      final m = await make(
        parts.isEmpty
            ? d
            : set(d, {
                for (final kv in parts.split(';'))
                  kv.split('=')[0]: kv.split('=')[1],
              }, const {}),
      );
      if (pose != 'none') m.pose(pose, double.parse(at));
      final s = Sheet(3, 2, 520, 420, '${d.name} $pose $at');
      final spec = BatSpec(m.model.design);
      final c = m.joints['body']!.position.clone();
      final views = [
        ('front above', shot(c, spec.u * 1.1, -0.6, 0.5)),
        ('top', shot(c, spec.u * 1.1, -1.5, 0)),
        ('side', shot(c, spec.u * 0.7, -0.1, math.pi / 2)),
        (
          'below',
          shot(
            c + Vector3(0, 0, -0.12 * spec.u),
            spec.u * 0.4,
            0.9,
            math.pi - 0.3,
          ),
        ),
        ('face', face(m, yaw: 0.3)),
        (
          'back',
          shot(
            c + Vector3(0, 0, -0.12 * spec.u),
            spec.u * 0.4,
            -0.7,
            math.pi - 0.4,
          ),
        ),
      ];
      for (final (i, (l, cam)) in views.indexed) {
        s.cell(m, i % 3, i ~/ 3, cam, label: l);
      }
      await s.save('$out/look.png');
    }

    if (want('presets')) {
      final ps = batType.presets;
      const cols = 5;
      final rows = (ps.length / cols).ceil();
      final s = Sheet(cols, rows, 320, 260, 'Ready-made bats (clean)');
      for (final (i, d) in ps.indexed) {
        final m = await make(d);
        s.cell(
          m,
          i % cols,
          i ~/ cols,
          whole(m, pitch: -0.75, yaw: 0.4, k: 0.9),
          label: '${d.name}  ${m.model.triangles} tris',
        );
      }
      await s.save('$out/presets.png');
    }

    if (want('faces')) {
      // Every ready-made bat close, head and shoulders, from the front.
      final ps = batType.presets;
      const cols = 5;
      final rows = (ps.length / cols).ceil();
      final s = Sheet(cols, rows, 300, 280, 'Ready-made bats, faces (clean)');
      for (final (i, d) in ps.indexed) {
        final m = await make(d);
        s.cell(m, i % cols, i ~/ cols, face(m, yaw: 0.2), label: d.name);
      }
      await s.save('$out/presets_faces.png');
    }

    if (want('heads')) {
      final hs = options('head'), es = options('ears');
      final s = Sheet(
        es.length,
        hs.length,
        200,
        190,
        'Heads (rows) x ears (columns)',
      );
      for (final (r, h) in hs.indexed) {
        for (final (c, e) in es.indexed) {
          final m = await make(
            way(r + c).applyTo(set(start, {'head': h, 'ears': e})),
          );
          s.cell(m, c, r, face(m), label: '$h / $e');
        }
      }
      await s.save('$out/heads.png');
    }

    if (want('eyes')) {
      // Every eye x look on every head, the colourways cycling (dark and
      // light fur), from the front.
      final hs = options('head'), es = options('eyes'), ls = options('eyeLook');
      final s = Sheet(
        es.length * ls.length,
        hs.length,
        150,
        150,
        'Eyes x look (columns) on every head (rows), colourways cycling',
      );
      for (final (r, h) in hs.indexed) {
        for (final (ei, e) in es.indexed) {
          for (final (li, l) in ls.indexed) {
            final c = ei * ls.length + li;
            final m = await make(
              way(r * 3 + c)
                  .applyTo(set(start, {'head': h, 'eyes': e, 'eyeLook': l})),
            );
            final bs = BatSpec(m.model.design);
            final at = m.model.joint('body').bind + bs.head.centre;
            s.cell(
              m,
              c,
              r,
              shot(at + Vector3(0, 0.1 * bs.hu, 0), bs.hu * 2.4, -0.08, 0),
              label: '$h $e $l',
            );
          }
        }
      }
      await s.save('$out/eyes.png');
    }

    if (want('ears')) {
      final es = options('ears'), ts = options('tragus');
      final heads = ['round', 'fox', 'bulldog'];
      final s = Sheet(
        es.length,
        ts.length * heads.length,
        190,
        180,
        'Ears (columns) x tragus (rows), on a round, fox and bulldog head; ear size 0.5 / 1 / 2 by head',
      );
      for (final (hi, h) in heads.indexed) {
        for (final (r, t) in ts.indexed) {
          for (final (c, e) in es.indexed) {
            final m = await make(
              way(c + r).applyTo(
                set(
                  start,
                  {'head': h, 'ears': e, 'tragus': t},
                  {
                    'ears': const [0.5, 1.0, 2.0][hi],
                  },
                ),
              ),
            );
            s.cell(
              m,
              c,
              hi * ts.length + r,
              face(m, yaw: 0.5),
              label: '$e / $t',
            );
          }
        }
      }
      await s.save('$out/ears.png');
    }

    if (want('noses')) {
      final ns = options('nose'), hs = options('head');
      final ts = options('teeth');
      final s = Sheet(
        ns.length,
        hs.length,
        200,
        190,
        'Noses (columns) on every head (rows); nose size 0.6 / 1 / 1.8 by row',
      );
      for (final (r, h) in hs.indexed) {
        for (final (c, n) in ns.indexed) {
          final m = await make(
            way(r * 3 + c).applyTo(
              set(
                start,
                {'head': h, 'nose': n, 'teeth': ts[(r + c) % ts.length]},
                {
                  'nose': const [0.6, 1.0, 1.8][r % 3],
                },
              ),
            ),
          );
          s.cell(m, c, r, face(m, yaw: 0.25), label: '$n / $h');
        }
      }
      await s.save('$out/noses.png');
    }

    if (want('teeth')) {
      final ts = options('teeth'), hs = options('head');
      final s = Sheet(
        ts.length,
        hs.length,
        200,
        190,
        'Teeth (columns) on every head (rows), mid-screech; fangs 1 / 2 by row',
      );
      for (final (r, h) in hs.indexed) {
        for (final (c, t) in ts.indexed) {
          final m = await make(
            way(r + c * 2).applyTo(
              set(start, {'head': h, 'teeth': t}, {'fangs': r.isEven ? 1 : 2}),
            ),
          );
          final clip = m.model.clip('castMagic')!;
          m.pose('castMagic', clip.duration * 0.5);
          s.cell(m, c, r, face(m, yaw: 0.6, pitch: 0.05), label: '$t / $h');
        }
      }
      await s.save('$out/teeth.png');
    }

    if (want('wings')) {
      final ws = options('wingShape'), es = options('wingEdge');
      final looks = options('membraneLook');
      const sizes = [0.25, 1.0, 5.0];
      final s = Sheet(
        ws.length,
        es.length * sizes.length,
        260,
        200,
        'Wing shapes (columns) x edges (rows), at 0.25 m, 1 m and 5 m; width 0.75 / 1 / 1.35; markings cycle',
      );
      for (final (zi, z) in sizes.indexed) {
        for (final (r, e) in es.indexed) {
          for (final (c, w) in ws.indexed) {
            final m = await make(
              way(c + r * 2 + zi).applyTo(
                set(
                  start,
                  {
                    'wingShape': w,
                    'wingEdge': e,
                    'membraneLook': looks[(c + r) % looks.length],
                    'thumb': options('thumb')[c % 3],
                  },
                  {
                    'size': z,
                    'wingWidth': const [0.75, 1.0, 1.35][r],
                  },
                ),
              ),
            );
            s.cell(
              m,
              c,
              zi * es.length + r,
              whole(m, yaw: 0.25, pitch: -1.2, k: 0.78),
              label: '$w / $e  $z m',
            );
          }
        }
      }
      await s.save('$out/wings.png');
    }

    if (want('bodies')) {
      final bs = options('build'), fs = options('fur');
      final ls = options('furLook');
      final s = Sheet(
        fs.length,
        bs.length,
        240,
        200,
        'Builds (rows) x fur (columns); fur markings cycle; body size 0.7 / 1 / 1.5 / 1',
      );
      for (final (r, b) in bs.indexed) {
        for (final (c, f) in fs.indexed) {
          final m = await make(
            way(r * 2 + c).applyTo(
              set(
                start,
                {'build': b, 'fur': f, 'furLook': ls[(r + c) % ls.length]},
                {
                  'body': const [0.7, 1.0, 1.5, 1.0][r],
                },
              ),
            ),
            pose: 'hover',
          );
          s.cell(
            m,
            c,
            r,
            whole(m, yaw: 0.9, pitch: -0.25, k: 0.75),
            label: '$b / $f / ${ls[(r + c) % ls.length]}',
          );
        }
      }
      await s.save('$out/bodies.png');
    }

    if (want('tails')) {
      final ts = options('tail'), bs = options('build');
      final s = Sheet(
        ts.length,
        bs.length,
        220,
        190,
        'Tails (columns) on every build (rows), from behind and above; tail 0.5 / 1 / 1.6 / 1, legs 0.7 / 1 / 1.5 / 1',
      );
      for (final (r, b) in bs.indexed) {
        for (final (c, t) in ts.indexed) {
          final m = await make(
            way(r + c).applyTo(
              set(
                start,
                {'build': b, 'tail': t},
                {
                  'tail': const [0.5, 1.0, 1.6, 1.0][r],
                  'legs': const [0.7, 1.0, 1.5, 1.0][r],
                },
              ),
            ),
          );
          s.cell(m, c, r, rear(m), label: '$t / $b');
        }
      }
      await s.save('$out/tails.png');
    }

    if (want('colourways')) {
      final ws = batType.colorways;
      final builds = batType.presets;
      for (final (n, ps1) in [(0, false), (1, true)]) {
        const cols = 5;
        final rows = (ws.length / cols).ceil();
        final s = Sheet(
          cols,
          rows,
          300,
          240,
          'Colourways (${ps1 ? 'PS1' : 'clean'})',
        );
        for (final (i, w) in ws.indexed) {
          final d = w
              .applyTo(builds[i % builds.length])
              .copyWith(
                sizes: {...builds[i % builds.length].sizes, 'size': 1.0},
              );
          final m = await make(d, ps1: ps1, pose: 'hover');
          s.cell(
            m,
            i % cols,
            i ~/ cols,
            whole(m),
            ps1: ps1,
            label: '${w.label} on ${builds[i % builds.length].name}',
          );
        }
        await s.save('$out/colourways_$n.png');
      }
    }

    if (want('moves')) {
      final builds = [
        batType.presets[0],
        batType.presets[2],
        batType.presets[4],
        batType.presets[18],
      ];
      for (final (bi, b) in builds.indexed) {
        final m = await make(b);
        final clips = m.model.clips;
        const frames = 6;
        final s = Sheet(
          frames,
          clips.length,
          210,
          170,
          '${b.name}: every move (rows), $frames frames each',
        );
        final spec = BatSpec(m.model.design);
        for (final (r, c) in clips.indexed) {
          for (var f = 0; f < frames; f++) {
            final t =
                c.duration *
                f /
                (frames - 1) *
                (c.loop ? (frames - 1) / frames : 1);
            m.pose(c.id, t);
            s.cell(
              m,
              f,
              r,
              // (Following the body, so every frame is the same size.)
              shot(
                m.joints['body']!.position.clone(),
                spec.u * 1.05,
                -0.3,
                0.9,
              ),
              label: '${c.id} ${t.toStringAsFixed(2)}s',
            );
          }
        }
        await s.save('$out/moves_$bi.png');
      }
    }

    if (want('attacks')) {
      const names = String.fromEnvironment('BUILDS');
      const ids = String.fromEnvironment(
        'ATTACKS',
        defaultValue: 'swoop,wingSlap,gust,dizzySong,callColony,darkFlare',
      );
      const frames = int.fromEnvironment('FRAMES', defaultValue: 10);
      const around = String.fromEnvironment('YAW', defaultValue: '0.7');
      final builds = names.isEmpty
          ? [
              for (final i in const [0, 4, 18]) batType.presets[i].name,
            ]
          : names.split(',');
      final moves = ids.split(',');
      final s = Sheet(
        frames,
        builds.length * moves.length,
        240,
        170,
        'Bat attacks: each row one move, the hit marked *',
      );
      for (final (mi, id) in moves.indexed) {
        for (final (bi, name) in builds.indexed) {
          final m = await make(
            batType.presets.firstWhere((p) => p.name == name),
          );
          final spec = BatSpec(m.model.design);
          final c = m.model.clip(id)!;
          final cues = [for (final e in c.events) e.$1];
          final times = [
            for (var f = 0; f < frames; f++) c.duration * f / (frames - 1),
          ];
          // (The gusts are judged at the top and the foot of each beat.)
          if (id == 'gust' && frames == 9) {
            for (final (f, k) in const [
              0.0, 0.2, 0.29, 0.36, 0.5, 0.56, 0.7, 0.76, 1.0, //
            ].indexed) {
              times[f] = c.duration * k;
            }
          }
          for (final cue in cues) {
            var near = 1;
            for (var f = 1; f < frames - 1; f++) {
              if ((times[f] - cue).abs() < (times[near] - cue).abs()) near = f;
            }
            times[near] = cue;
          }
          for (final (f, t) in times.indexed) {
            m.pose(id, t);
            s.cell(
              m,
              f,
              mi * builds.length + bi,
              // (The camera stands still: the whole dive is in frame.)
              shot(
                Vector3(
                  0,
                  spec.flyHeight + (id == 'callColony' ? 0.15 : 0) * spec.u,
                  (id == 'swoop' ? 0.12 : 0) * spec.u,
                ),
                spec.u *
                    (id == 'swoop' || id == 'callColony'
                        ? 1.1
                        : id == 'darkFlare'
                        ? 0.95
                        : 0.78),
                -0.25,
                double.parse(around),
                fov: 6,
              ),
              label:
                  '${f == 0 ? '$name: $id ' : ''}${t.toStringAsFixed(2)}'
                  '${cues.contains(t) ? ' *' : ''}',
            );
          }
        }
      }
      s.frames();
      await s.save('$out/attacks.png');
    }

    if (want('shuffle')) {
      const cols = 6, rows = 5;
      final s = Sheet(cols, rows, 240, 200, 'Shuffled bats');
      for (var i = 0; i < cols * rows; i++) {
        final d = MonsterKit.shuffle(start, null, 1000 + i * 17);
        final m = await make(d, pose: 'hover');
        s.cell(
          m,
          i % cols,
          i ~/ cols,
          whole(m),
          label: '#${i + 1}  ${m.model.triangles} tris',
        );
      }
      await s.save('$out/shuffle.png');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
