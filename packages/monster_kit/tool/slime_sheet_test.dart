// Approval sheets for the slime (package:monster_kit), drawn with
// engine3d's renderer:
//   look.png           one slime from round about (PRESET, POSE, T, PARTS)
//   presets.png        every ready-made slime, front three-quarter
//   presets_faces.png  every ready-made slime close, from the front
//   shapes.png         every shape x surface
//   finishes.png       every finish x foot on a spread of shapes
//   eyes.png           every eye kind on every shape
//   mouths.png         every mouth on every shape, shut and wide open
//   extras.png         every tendril set x topping, shapes cycling
//   inside.png         everything that floats inside, on every shape
//   colourways_<n>.png every colourway, clean and PS1
//   moves_<n>.png      strips of every move on a spread of slimes
//   attacks.png        strips of its attacks (ATTACKS) on BUILDS, FRAMES each
//   shuffle.png        random slimes
//
//   flutter test tool/slime_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=presets,faces
//   flutter test tool/rat_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=presets,faces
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

/// The whole slime, front three-quarter, a little from above.
Camera whole(
  Monster m, {
  double yaw = 0.6,
  double pitch = -0.32,
  double k = 1,
}) {
  final (lo, hi) = m.model.bounds;
  final at = (lo + hi) / 2;
  final d = hi - lo;
  final span = math.max(d.y * 1.45, math.max(d.x, d.z) * 1.1);
  return shot(at, span * k, pitch, yaw);
}

/// Close on the face, from in front.
Camera face(Monster m, {double yaw = 0.3, double pitch = -0.12}) {
  final s = SlimeSpec(m.model.design);
  final at = s.point(s.faceT - 0.08, 0) - Vector3(0, 0, s.faceU * 0.2);
  return shot(at, s.faceU * 1.9, pitch, yaw);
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
  for (final o in slimeType.slot(slot)!.options) o.id,
];

MonsterColorway way(int i) =>
    slimeType.colorways[i % slimeType.colorways.length];

/// A slot grid: [rows] x [cols] of designs, each photographed by [cam].
Future<void> grid(
  String path,
  String title,
  List<String> rows,
  List<String> cols,
  MonsterDesign Function(String r, String c, int i) design,
  Camera Function(Monster m) cam, {
  double cw = 200,
  double ch = 180,
  String? pose,
  double t = 0,
}) async {
  final s = Sheet(cols.length, rows.length, cw, ch, title);
  var i = 0;
  for (final (ri, r) in rows.indexed) {
    for (final (ci, c) in cols.indexed) {
      final m = await make(design(r, c, i++));
      if (pose != null) m.pose(pose, t);
      s.cell(m, ci, ri, cam(m), label: '$r / $c');
    }
  }
  await s.save(path);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'presets');
  final modes = mode.split(',');
  bool want(String m) => modes.contains(m) || modes.contains('all');
  final start = slimeType.start;
  final shapes = options('shape');

  test('slime sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    if (want('look')) {
      const name = String.fromEnvironment('PRESET');
      const pose = String.fromEnvironment('POSE', defaultValue: 'none');
      const at = String.fromEnvironment('T', defaultValue: '0');
      final d = name.isEmpty
          ? start
          : slimeType.presets.firstWhere((p) => p.name == name);
      const parts = String.fromEnvironment(
        'PARTS',
      ); // e.g. shape=cube;eyes=many
      final m = await make(
        parts.isEmpty
            ? d
            : set(d, {
                for (final kv in parts.split(';'))
                  kv.split('=')[0]: kv.split('=')[1],
              }),
      );
      if (pose != 'none') m.pose(pose, double.parse(at));
      final s = Sheet(3, 2, 520, 420, '${d.name} $pose $at');
      final (lo, hi) = m.model.bounds;
      final c = (lo + hi) / 2, span = (hi - lo).length;
      final views = [
        ('front three-quarter', whole(m)),
        ('top', shot(c, span * 0.9, -1.5, 0)),
        ('side', shot(c, span * 0.9, -0.05, math.pi / 2)),
        ('below', shot(c, span * 0.9, 0.5, 0.4)),
        ('face', face(m, yaw: 0.3)),
        ('back', shot(c, span * 0.9, -0.4, math.pi - 0.5)),
      ];
      for (final (i, (l, cam)) in views.indexed) {
        s.cell(m, i % 3, i ~/ 3, cam, label: l);
      }
      await s.save('$out/look.png');
    }

    if (want('presets') || want('faces')) {
      final ps = slimeType.presets;
      const cols = 5;
      final rows = (ps.length / cols).ceil();
      final s = Sheet(cols, rows, 320, 240, 'Ready-made slimes (clean)');
      final f = Sheet(cols, rows, 240, 200, 'Ready-made slimes, faces');
      for (final (i, d) in ps.indexed) {
        final m = await make(d);
        final label = '${d.name}  ${m.model.triangles} tris';
        if (want('presets')) {
          s.cell(m, i % cols, i ~/ cols, whole(m), label: label);
        }
        if (want('faces')) {
          f.cell(m, i % cols, i ~/ cols, face(m), label: d.name);
        }
      }
      if (want('presets')) await s.save('$out/presets.png');
      if (want('faces')) await f.save('$out/presets_faces.png');
    }

    if (want('shapes')) {
      await grid(
        '$out/shapes.png',
        'Shape (rows) x surface (columns), colourways cycling',
        shapes,
        options('surface'),
        (r, c, i) => way(i).applyTo(set(start, {'shape': r, 'surface': c})),
        whole,
      );
    }

    if (want('finishes')) {
      await grid(
        '$out/finishes.png',
        'Finish (rows) x foot (columns), shapes and insides cycling',
        options('finish'),
        [
          for (final b in options('base'))
            for (final x in ['a', 'b']) '$b $x',
        ],
        (r, c, i) => way(i).applyTo(
          set(start, {
            'finish': r,
            'base': c.split(' ')[0],
            'shape': shapes[i % shapes.length],
            'inside': r == 'solid' ? 'none' : (i.isEven ? 'remains' : 'hoard'),
          }),
        ),
        whole,
      );
    }

    if (want('eyes')) {
      await grid(
        '$out/eyes.png',
        'Eyes (rows) x shape (columns), mouths cycling',
        options('eyes'),
        shapes,
        (r, c, i) => way(i).applyTo(
          set(start, {'eyes': r, 'shape': c, 'mouth': options('mouth')[i % 7]}),
        ),
        (m) => whole(m, yaw: 0.25, pitch: -0.15),
        cw: 170,
        ch: 160,
      );
    }

    if (want('mouths')) {
      for (final open in [false, true]) {
        await grid(
          '$out/mouths_${open ? 'open' : 'shut'}.png',
          'Mouth (rows) x shape (columns), ${open ? 'reared up, jaw open' : 'shut'}',
          options('mouth'),
          shapes,
          (r, c, i) => way(i).applyTo(set(start, {'mouth': r, 'shape': c})),
          (m) => whole(m, yaw: 0.25, pitch: -0.15),
          cw: 170,
          ch: 160,
          pose: open ? 'threat' : null,
          t: open ? 0.4 : 0,
        );
      }
    }

    if (want('extras')) {
      await grid(
        '$out/extras.png',
        'Tendrils (rows) x topping (columns), shapes cycling',
        options('tendrils'),
        options('top'),
        (r, c, i) => way(i).applyTo(
          set(start, {
            'tendrils': r,
            'top': c,
            'shape': shapes[i % shapes.length],
          }),
        ),
        whole,
      );
    }

    if (want('inside')) {
      await grid(
        '$out/inside.png',
        'Inside (rows) x shape (columns)',
        options('inside'),
        shapes,
        (r, c, i) => way(i).applyTo(
          set(start, {
            'inside': r,
            'shape': c,
            'eyes': 'none',
            'mouth': 'none',
          }),
        ),
        (m) => whole(m, pitch: -0.2),
        cw: 170,
        ch: 150,
      );
    }

    if (want('colourways')) {
      final ws = slimeType.colorways;
      const cols = 6;
      final rows = (ws.length / cols).ceil();
      for (final ps1 in [false, true]) {
        final s = Sheet(
          cols,
          rows,
          240,
          190,
          'Colourways (${ps1 ? 'PS1' : 'clean'})',
        );
        for (final (i, w) in ws.indexed) {
          final m = await make(
            w.applyTo(
              set(start, {
                'inside': i.isEven ? 'remains' : 'hoard',
                'top': options('top')[i % 7],
                'surface': i % 3 == 0 ? 'bubbly' : 'smooth',
              }),
            ),
            ps1: ps1,
          );
          s.cell(m, i % cols, i ~/ cols, whole(m), ps1: ps1, label: w.label);
        }
        await s.save('$out/colourways_${ps1 ? 1 : 0}.png');
      }
    }

    if (want('moves')) {
      const names = String.fromEnvironment(
        'BUILDS',
        defaultValue: 'Green Blob,Ooze Brute,Tentacle Ooze,Toxic Puddle',
      );
      for (final (bi, name) in names.split(',').indexed) {
        final b = slimeType.presets.firstWhere((p) => p.name == name);
        final m = await make(b);
        final clips = m.model.clips;
        const frames = 6;
        final s = Sheet(
          frames,
          clips.length,
          200,
          150,
          '${b.name}: every move (rows), $frames frames each',
        );
        final (lo, hi) = m.model.bounds;
        final span = math.max((hi - lo).y * 2.0, (hi - lo).x * 1.4);
        for (final (r, c) in clips.indexed) {
          for (var f = 0; f < frames; f++) {
            final t =
                c.duration *
                f /
                (frames - 1) *
                (c.loop ? (frames - 1) / frames : 1);
            m.pose(c.id, t);
            final at = m.joints['body']!.position.clone();
            s.cell(
              m,
              f,
              r,
              shot(Vector3(at.x, (hi.y - lo.y) * 0.45, at.z), span, -0.2, 1.0),
              label: '${c.id} ${t.toStringAsFixed(2)}s',
            );
          }
        }
        await s.save('$out/moves_$bi.png');
      }
    }

    if (want('attacks')) {
      const names = String.fromEnvironment(
        'BUILDS',
        defaultValue: 'Green Blob,Tentacle Ooze,Toxic Puddle',
      );
      const ids = String.fromEnvironment(
        'ATTACKS',
        defaultValue: 'bodySlam,lash,splash,swellUp,callBlobs',
      );
      const frames = int.fromEnvironment('FRAMES', defaultValue: 10);
      const around = String.fromEnvironment('YAW', defaultValue: '0.7');
      final builds = names.isEmpty
          ? [
              for (final i in const [0, 4, 18]) slimeType.presets[i].name,
            ]
          : names.split(',');
      final moves = ids.split(',');
      final s = Sheet(
        frames,
        builds.length * moves.length,
        240,
        170,
        'Slime attacks: each row one move, the hit marked *',
      );
      for (final (mi, id) in moves.indexed) {
        for (final (bi, name) in builds.indexed) {
          final m = await make(
            slimeType.presets.firstWhere((p) => p.name == name),
          );
          final spec = SlimeSpec(m.model.design);
          final tall = id == 'bodySlam' || id == 'callBlobs'
              ? math.max(
                  2.6 * spec.height + 0.5 * spec.u,
                  3 * spec.radius + 0.4 * spec.u,
                )
              : math.max(2.0 * spec.height, 2.7 * spec.radius) + 0.1 * spec.u;
          final c = m.model.clip(id)!;
          final cues = [for (final e in c.events) e.$1];
          final times = [
            for (var f = 0; f < frames; f++) c.duration * f / (frames - 1),
          ];
          // (The call is judged on each wave, not between them.)
          if (id == 'callBlobs' && frames == 9) {
            for (final (f, k) in const [
              0.0, 0.12, 0.24, 0.34, 0.46, 0.58, 0.7, 0.89, 1.0, //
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
              // (The camera stands still: the whole leap is in frame.)
              shot(
                Vector3(
                  0,
                  tall * 0.36,
                  (id == 'bodySlam' ? 0.35 : 0.1) * spec.u,
                ),
                tall,
                -0.25,
                // (A lash is seen from its side.)
                double.parse(around) + (id == 'lash' ? 0.6 : 0),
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
      final s = Sheet(cols, rows, 240, 190, 'Shuffled slimes');
      for (var i = 0; i < cols * rows; i++) {
        final d = MonsterKit.shuffle(start, null, 1000 + i * 17);
        final m = await make(d);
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
  }, timeout: const Timeout(Duration(minutes: 60)));
}
