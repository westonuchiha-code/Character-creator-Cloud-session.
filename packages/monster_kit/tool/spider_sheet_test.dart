// Approval sheets for the spider (package:monster_kit), drawn with
// engine3d's renderer:
//   presets.png        every ready-made spider, front three-quarter
//   bodies.png         every front section x every abdomen
//   legs_<count>.png   every leg type on every body, at that leg count
//   fronts.png         front legs and stances on every body
//   eyes.png           every eye set on every front section, close
//   jaws.png           every jaw and feeler on every front section, close
//   patterns.png       every abdomen pattern on every abdomen
//   colourways_<n>.png every colourway, PS1 and clean
//   moves_<n>.png      strips of every move on a spread of builds
//   shuffle.png        random spiders
//
//   flutter test tool/spider_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=presets,bodies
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
      mesh: planeMesh(40, 40),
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

  Future<void> save(String path) async {
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }
}

/// A camera looking at [target] across [span] metres, from [pitch]
/// (down is negative) and [yaw] (0: from straight in front).
Camera shot(
  Vector3 target,
  double span,
  double pitch,
  double yaw, {
  double fov = 28,
}) {
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

/// The front three-quarter view of a whole spider.
Camera whole(Monster m, {double yaw = 0.7, double pitch = -0.5, double k = 1}) {
  final (lo, hi) = m.model.bounds;
  final span = math.max(hi.x - lo.x, math.max(hi.z - lo.z, hi.y)) * 1.05 * k;
  return shot(
    Vector3((lo.x + hi.x) / 2, hi.y * 0.35, (lo.z + hi.z) / 2),
    span,
    pitch,
    yaw,
  );
}

/// Close on the front section, from in front.
Camera face(Monster m, {double yaw = 0.45}) {
  final body = m.model.joint('body').bind;
  final s = SpiderSpec(m.model.design);
  final c = s.carapace;
  final size = math.max(c.width, c.height) * 2.1 + s.jawLength * 0.8;
  return shot(
    body + Vector3(0, -s.jawLength * 0.35, c.length * 0.42),
    size,
    -0.22,
    yaw,
  );
}

Future<Monster> make(MonsterDesign d, {bool ps1 = false}) async {
  final fixed = MonsterKit.repair(d);
  expect(MonsterKit.validate(fixed), isEmpty, reason: d.name);
  final m = await instantiateMonster(
    buildMonsterModel(fixed, ps1 ? FacetLook.ps1 : FacetLook.clean),
  );
  m.pose('idle', 0);
  return m;
}

MonsterDesign set(
  MonsterDesign d,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
]) => d.copyWith(parts: {...d.parts, ...parts}, sizes: {...d.sizes, ...sizes});

/// The labels' font: Inter where it is installed, else Windows' Arial.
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
  for (final o in spiderType.slot(slot)!.options) o.id,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'presets');
  final modes = mode.split(',');
  bool want(String m) => modes.contains(m) || modes.contains('all');
  final start = spiderType.start;

  test('spider sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    if (want('presets')) {
      final ps = spiderType.presets;
      const cols = 5;
      final rows = (ps.length / cols).ceil();
      final s = Sheet(cols, rows, 320, 260, 'Ready-made spiders (clean)');
      for (final (i, d) in ps.indexed) {
        final m = await make(d);
        s.cell(
          m,
          i % cols,
          i ~/ cols,
          whole(m),
          label: '${d.name}  ${m.model.triangles} tris',
        );
      }
      await s.save('$out/presets.png');
    }

    if (want('bodies')) {
      final cs = options('carapace'), as = options('abdomen');
      final s = Sheet(
        as.length,
        cs.length,
        240,
        200,
        'Front sections (rows) x abdomens (columns)',
      );
      for (final (r, c) in cs.indexed) {
        for (final (col, a) in as.indexed) {
          final m = await make(set(start, {'carapace': c, 'abdomen': a}));
          s.cell(
            m,
            col,
            r,
            whole(m, yaw: 0.9, pitch: -0.85, k: 0.9),
            label: '$c / $a ${m.model.triangles}',
          );
        }
      }
      await s.save('$out/bodies.png');
    }

    if (want('legs')) {
      for (final count in spiderLegCounts) {
        final ts = options('legType'), cs = options('carapace');
        final abs = ['egg', 'ball', 'long', 'shield', 'flat', 'tiny'];
        final s = Sheet(
          ts.length,
          cs.length,
          230,
          190,
          '$count legs: leg types (columns) on every body (rows)',
        );
        for (final (r, c) in cs.indexed) {
          for (final (col, t) in ts.indexed) {
            final m = await make(
              spiderType.colorways[(r * 3 + 5) % spiderType.colorways.length]
                  .applyTo(
                    set(start, {
                      'carapace': c,
                      'abdomen': abs[r],
                      'legType': t,
                      'legCount': count,
                      'legMarks': 'rings',
                    }),
                  ),
            );
            s.cell(
              m,
              col,
              r,
              whole(m),
              label: '$t / $c+${abs[r]} ${m.model.triangles}',
            );
          }
        }
        await s.save('$out/legs_$count.png');
      }
    }

    if (want('fronts')) {
      final fs = options('frontLegs'), ss = options('stance');
      final bodies = [
        {'carapace': 'dome', 'abdomen': 'egg'},
        {'carapace': 'broad', 'abdomen': 'flat', 'legType': 'furry'},
        {
          'carapace': 'bead',
          'abdomen': 'tiny',
          'legType': 'stilts',
          'legCount': '10',
        },
        {
          'carapace': 'narrow',
          'abdomen': 'long',
          'legType': 'hooked',
          'legCount': '6',
        },
      ];
      final s = Sheet(
        fs.length * ss.length,
        bodies.length,
        170,
        170,
        'Front legs x stances (columns) on four builds (rows)',
      );
      for (final (r, b) in bodies.indexed) {
        for (final (i, f) in fs.indexed) {
          for (final (j, st) in ss.indexed) {
            final m = await make(
              set(start, {...b, 'frontLegs': f, 'stance': st}),
            );
            s.cell(
              m,
              i * ss.length + j,
              r,
              whole(m, yaw: 0.9, pitch: -0.35),
              label: '$f / $st',
            );
          }
        }
      }
      await s.save('$out/fronts.png');
    }

    if (want('eyes')) {
      final es = options('eyes'),
          cs = options('carapace'),
          ls = options('eyeLook');
      final s = Sheet(
        es.length,
        cs.length,
        220,
        200,
        'Eye sets (columns) on every front section (rows); looks: ${ls.join(', ')} by row',
      );
      for (final (r, c) in cs.indexed) {
        for (final (col, e) in es.indexed) {
          final m = await make(
            spiderType.colorways[(r * 3 + col) % spiderType.colorways.length]
                .applyTo(
                  set(start, {
                    'carapace': c,
                    'eyes': e,
                    'eyeLook': ls[r % ls.length],
                    'legFinish': 'solid',
                  }),
                ),
          );
          s.cell(m, col, r, face(m), label: '$e / $c');
        }
      }
      await s.save('$out/eyes.png');
    }

    if (want('jaws')) {
      final js = options('jaws'),
          ps = options('palps'),
          cs = options('carapace');
      final s = Sheet(
        js.length,
        cs.length,
        220,
        200,
        'Jaws (columns) on every front section (rows); feelers cycle',
      );
      for (final (r, c) in cs.indexed) {
        for (final (col, j) in js.indexed) {
          final m = await make(
            set(
              start,
              {'carapace': c, 'jaws': j, 'palps': ps[(r + col) % ps.length]},
              {'jaws': 1.3},
            ),
          );
          s.cell(
            m,
            col,
            r,
            face(m, yaw: 0.8),
            label: '$j / ${ps[(r + col) % ps.length]} / $c',
          );
        }
      }
      await s.save('$out/jaws.png');
    }

    if (want('patterns')) {
      final ps = options('pattern'), as = options('abdomen');
      final s = Sheet(
        ps.length,
        as.length,
        190,
        170,
        'Abdomen patterns (columns) on every abdomen (rows), from above and behind',
      );
      for (final (r, a) in as.indexed) {
        for (final (col, p) in ps.indexed) {
          final m = await make(
            spiderType.colorways[(col + r) % spiderType.colorways.length]
                .applyTo(
                  set(start, {'abdomen': a, 'pattern': p, 'hair': 'smooth'}),
                ),
          );
          s.cell(m, col, r, whole(m, yaw: 2.4, pitch: -0.8, k: 0.85), label: p);
        }
      }
      await s.save('$out/patterns.png');
    }

    if (want('colourways')) {
      final ws = spiderType.colorways;
      final builds = spiderType.presets;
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
          final d = w.applyTo(builds[i % builds.length]);
          final m = await make(d, ps1: ps1);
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
        spiderType.presets[0],
        spiderType.presets[2],
        spiderType.presets[6],
        spiderType.presets[9],
        set(spiderType.presets[15], {'legCount': '4'}),
        set(spiderType.presets[1], {'legCount': '12'}),
      ];
      for (final (bi, b) in builds.indexed) {
        final m = await make(b);
        final clips = m.model.clips;
        const frames = 6;
        final s = Sheet(
          frames,
          clips.length,
          200,
          160,
          '${b.name}, ${b.parts['legCount']} legs: every move (rows), $frames frames each',
        );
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
              whole(m, yaw: 1.3, pitch: -0.25, k: 1.15),
              label: '${c.id} ${t.toStringAsFixed(2)}s',
            );
          }
        }
        await s.save('$out/moves_$bi.png');
      }
    }

    if (want('shuffle')) {
      const cols = 6, rows = 5;
      final s = Sheet(cols, rows, 240, 200, 'Shuffled spiders');
      for (var i = 0; i < cols * rows; i++) {
        final d = MonsterKit.shuffle(start, null, 1000 + i * 17);
        final m = await make(d);
        s.cell(
          m,
          i % cols,
          i ~/ cols,
          whole(m),
          label: '#${i + 1}  ${d.parts['legCount']} legs ${m.model.triangles}',
        );
      }
      await s.save('$out/shuffle.png');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
