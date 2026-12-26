// Approval sheets for the rat (package:monster_kit), drawn with engine3d's
// renderer:
//   look.png           one rat from round about (PRESET, POSE, T, PARTS)
//   presets.png        every ready-made rat, front three-quarter
//   presets_faces.png  every ready-made rat close, from the front
//   heads.png          every head with every ear (close, from the front)
//   eyes.png           every eye x look on every head
//   noses.png          every nose on every head, teeth and whiskers cycling
//   teeth.png          every set of teeth on every head, the jaw open
//   whiskers.png       every whisker set on every head
//   bodies.png         every build x coat, small to big
//   markings.png       every marking x fur finish, from above and the side
//   legs.png           every leg kind on every build
//   tails.png          every tail x look
//   colourways_<n>.png every colourway, clean and PS1
//   moves_<n>.png      strips of every move on a spread of builds
//   attacks.png        strips of its attacks (ATTACKS) on BUILDS, FRAMES each
//   shuffle.png        random rats
//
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

/// The whole rat, front three-quarter, a little from above.
Camera whole(
  Monster m, {
  double yaw = 0.7,
  double pitch = -0.35,
  double k = 1,
}) {
  final s = RatSpec(m.model.design);
  final at = m.joints['body']!.position + s.torso.centre;
  final span =
      s.u *
      (1.05 + 0.25 * s.tailPoints.last.distanceTo(s.tailPoints.first) / s.u);
  return shot(at + Vector3(0, 0, -0.05 * s.u), span * k, pitch, yaw);
}

/// Close on the head, from in front.
Camera face(Monster m, {double yaw = 0.35, double pitch = -0.12}) {
  final s = RatSpec(m.model.design);
  final at = m.model.joint('body').bind + s.head.centre;
  final size = math.max(s.head.length * 1.7, s.ear.height * 2.4 + s.hu * 2.4);
  return shot(at + Vector3(0, s.ear.height * 0.45, 0), size, pitch, yaw);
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
  for (final o in ratType.slot(slot)!.options) o.id,
];

MonsterColorway way(int i) => ratType.colorways[i % ratType.colorways.length];

/// A slot grid: [rows] x [cols] of [start] with the slots set, each
/// photographed by [cam].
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
  final start = ratType.start;

  test('rat sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    if (want('look')) {
      const name = String.fromEnvironment('PRESET');
      const pose = String.fromEnvironment('POSE', defaultValue: 'none');
      const at = String.fromEnvironment('T', defaultValue: '0');
      final d = name.isEmpty
          ? start
          : ratType.presets.firstWhere((p) => p.name == name);
      const parts = String.fromEnvironment(
        'PARTS',
      ); // e.g. head=round;ears=dumbo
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
      final spec = RatSpec(m.model.design);
      final c = m.joints['body']!.position + spec.torso.centre;
      final views = [
        ('front three-quarter', whole(m)),
        ('top', shot(c, spec.u * 1.6, -1.5, 0)),
        ('side', shot(c, spec.u * 1.5, -0.05, math.pi / 2)),
        ('below', shot(c, spec.u * 1.3, 0.6, 0.4)),
        ('face', face(m, yaw: 0.3)),
        ('back', shot(c, spec.u * 1.4, -0.5, math.pi - 0.5)),
      ];
      for (final (i, (l, cam)) in views.indexed) {
        s.cell(m, i % 3, i ~/ 3, cam, label: l);
      }
      await s.save('$out/look.png');
    }

    if (want('presets')) {
      final ps = ratType.presets;
      const cols = 5;
      final rows = (ps.length / cols).ceil();
      final s = Sheet(cols, rows, 320, 240, 'Ready-made rats (clean)');
      for (final (i, d) in ps.indexed) {
        final m = await make(d);
        final sz = (d.sizes['size'] ?? 0.25);
        s.cell(
          m,
          i % cols,
          i ~/ cols,
          whole(m),
          label:
              '${d.name}  ${sz.toStringAsFixed(2)} m  ${m.model.triangles} tris',
        );
      }
      await s.save('$out/presets.png');
    }

    if (want('faces')) {
      final ps = ratType.presets;
      const cols = 5;
      final rows = (ps.length / cols).ceil();
      final s = Sheet(cols, rows, 300, 260, 'Ready-made rats, faces (clean)');
      for (final (i, d) in ps.indexed) {
        final m = await make(d);
        s.cell(m, i % cols, i ~/ cols, face(m, yaw: 0.3), label: d.name);
      }
      await s.save('$out/presets_faces.png');
    }

    if (want('heads')) {
      // Each head from the front, then from the side.
      final hs = options('head'), es = options('ears');
      final s = Sheet(
        es.length,
        hs.length * 2,
        200,
        180,
        'Heads (rows: front, then side) x ears (columns)',
      );
      var i = 0;
      for (final (r, h) in hs.indexed) {
        for (final (c, e) in es.indexed) {
          final m = await make(
            way(i++).applyTo(set(start, {'head': h, 'ears': e})),
          );
          s.cell(m, c, r * 2, face(m), label: '$h / $e');
          s.cell(
            m,
            c,
            r * 2 + 1,
            face(m, yaw: math.pi / 2, pitch: -0.05),
            label: '$h / $e, side',
          );
        }
      }
      await s.save('$out/heads.png');
    }

    if (want('eyes')) {
      final ls = options('eyeLook'), es = options('eyes');
      await grid(
        '$out/eyes.png',
        'Eyes (rows) x look (columns), heads and colourways cycling',
        es,
        ls,
        (e, l, i) => way(i * 3).applyTo(
          set(start, {'eyes': e, 'eyeLook': l, 'head': options('head')[i % 5]}),
        ),
        (m) => face(m, yaw: 0.25),
      );
    }

    if (want('noses')) {
      await grid(
        '$out/noses.png',
        'Heads (rows) x noses (columns), teeth and whiskers cycling',
        options('head'),
        options('nose'),
        (h, n, i) => way(i).applyTo(
          set(start, {
            'head': h,
            'nose': n,
            'teeth': options('teeth')[i % 5],
            'whiskers': options('whiskers')[i % 5],
          }),
        ),
        (m) => face(m, yaw: 0.2),
      );
    }

    if (want('teeth')) {
      await grid(
        '$out/teeth.png',
        'Heads (rows) x teeth (columns), the jaw open (squeal)',
        options('head'),
        options('teeth'),
        (h, n, i) => way(i).applyTo(set(start, {'head': h, 'teeth': n})),
        (m) => face(m, yaw: 0.3, pitch: -0.05),
        pose: 'castMagic',
        t: 0.65,
      );
    }

    if (want('whiskers')) {
      await grid(
        '$out/whiskers.png',
        'Heads (rows) x whiskers (columns)',
        options('head'),
        options('whiskers'),
        (h, w, i) => way(i + 2).applyTo(set(start, {'head': h, 'whiskers': w})),
        (m) => face(m, yaw: 0.5, pitch: -0.5),
      );
    }

    if (want('bodies')) {
      final sizes = [0.08, 0.25, 0.6, 1.2];
      await grid(
        '$out/bodies.png',
        'Builds (rows) x coats (columns), lengths cycling 0.08 / 0.25 / 0.6 / 1.2 m',
        options('build'),
        options('coat'),
        (b, c, i) => way(
          i,
        ).applyTo(set(start, {'build': b, 'coat': c}, {'size': sizes[i % 4]})),
        (m) => whole(m),
        cw: 220,
        ch: 170,
      );
    }

    if (want('markings')) {
      final ms = options('marking'), fs = options('furLook');
      final s = Sheet(
        ms.length,
        fs.length * 2,
        170,
        150,
        'Markings (columns) x fur finish (rows), from above and the side',
      );
      for (final (ci, mk) in ms.indexed) {
        for (final (fi, f) in fs.indexed) {
          final m = await make(
            way(ci * 2 + fi).applyTo(set(start, {'marking': mk, 'furLook': f})),
          );
          final sp = RatSpec(m.model.design);
          final c = m.joints['body']!.position + sp.torso.centre;
          s.cell(
            m,
            ci,
            fi * 2,
            shot(c, sp.u * 1.3, -1.3, 0.3),
            label: '$mk / $f',
          );
          s.cell(m, ci, fi * 2 + 1, shot(c, sp.u * 1.3, -0.15, 1.3));
        }
      }
      await s.save('$out/markings.png');
    }

    if (want('legs')) {
      await grid(
        '$out/legs.png',
        'Builds (rows) x legs (columns), from the side',
        options('build'),
        options('legs'),
        (b, l, i) => way(i).applyTo(set(start, {'build': b, 'legs': l})),
        cw: 320,
        ch: 170,
        (m) {
          final sp = RatSpec(m.model.design);
          final c = m.joints['body']!.position + sp.torso.centre;
          // (Wide enough for the tail.)
          final tl = sp.tailPoints.first.z - sp.tailPoints.last.z;
          return shot(
            c + Vector3(0, 0, -tl * 0.3),
            (sp.u + tl) * 0.55,
            -0.1,
            math.pi / 2 - 0.25,
          );
        },
      );
    }

    if (want('tails')) {
      await grid(
        '$out/tails.png',
        'Tails (rows) x look (columns), from behind and above',
        options('tail'),
        options('tailLook'),
        (tl, lk, i) => way(i).applyTo(set(start, {'tail': tl, 'tailLook': lk})),
        (m) {
          final sp = RatSpec(m.model.design);
          final c = m.joints['body']!.position + sp.torso.centre;
          return shot(
            c + Vector3(0, 0, -0.35 * sp.u),
            sp.u * 1.6,
            -0.75,
            math.pi - 0.6,
          );
        },
      );
    }

    if (want('colourways')) {
      final ws = ratType.colorways;
      const cols = 6;
      final rows = (ws.length / cols).ceil();
      for (final ps1 in [false, true]) {
        final s = Sheet(
          cols,
          rows,
          240,
          190,
          'Colourways (${ps1 ? 'PS1' : 'clean'}), hooded rex rat',
        );
        for (final (i, w) in ws.indexed) {
          final m = await make(
            w.applyTo(
              set(start, {
                'marking': 'hooded',
                'coat': i.isEven ? 'smooth' : 'shaggy',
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
        defaultValue: 'Brown Rat,Kangaroo Rat,Coypu,Dumbo Rat',
      );
      for (final (bi, name) in names.split(',').indexed) {
        final b = ratType.presets.firstWhere((p) => p.name == name);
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
        final spec = RatSpec(m.model.design);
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
              shot(
                Vector3(at.x, spec.standHeight, at.z + 0.1 * spec.u),
                spec.u * 1.15,
                -0.25,
                1.0,
              ),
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
        defaultValue: 'Brown Rat,Kangaroo Rat,Dumbo Rat',
      );
      const ids = String.fromEnvironment(
        'ATTACKS',
        defaultValue: 'pounce,scratch,filthShake,callPack',
      );
      const frames = int.fromEnvironment('FRAMES', defaultValue: 10);
      const around = String.fromEnvironment('YAW', defaultValue: '0.7');
      final builds = names.split(','), moves = ids.split(',');
      final s = Sheet(
        frames,
        builds.length * moves.length,
        240,
        170,
        'Rat attacks: each row one move, the hit marked *',
      );
      for (final (mi, id) in moves.indexed) {
        for (final (bi, name) in builds.indexed) {
          final m = await make(
            ratType.presets.firstWhere((p) => p.name == name),
          );
          final spec = RatSpec(m.model.design);
          final c = m.model.clip(id)!;
          final cues = [for (final e in c.events) e.$1];
          final times = [
            for (var f = 0; f < frames; f++) c.duration * f / (frames - 1),
          ];
          // (The shake is judged on its twists, not between them.)
          if (id == 'filthShake' && frames == 9) {
            for (final (f, k) in const [
              0.0, 0.26, 0.326, 0.38, 0.435, 0.489, 0.77, 0.9, 1.0, //
            ].indexed) {
              times[f] = c.duration * k;
            }
          }
          // (A strip shows each cue's own moment: the nearest frame moves
          // to it.)
          for (final e in cues) {
            var near = 1;
            for (var f = 1; f < frames - 1; f++) {
              if ((times[f] - e).abs() < (times[near] - e).abs()) near = f;
            }
            times[near] = e;
          }
          for (final (f, t) in times.indexed) {
            m.pose(id, t);
            s.cell(
              m,
              f,
              mi * builds.length + bi,
              shot(
                id == 'pounce'
                    ? Vector3(0, spec.standHeight * 1.3, 0.36 * spec.u)
                    : Vector3(0, spec.standHeight * 1.2, 0.04 * spec.u),
                spec.u * (id == 'pounce' ? 1.75 : 1.12),
                -0.25,
                double.parse(around),
                // (A long lens: the same size near and far.)
                fov: 6,
              ),
              label:
                  '${f == 0 ? '$name: $id ' : ''}'
                  '${t.toStringAsFixed(2)}${cues.contains(t) ? ' *' : ''}',
            );
          }
        }
      }
      s.frames();
      await s.save('$out/attacks.png');
    }

    if (want('shuffle')) {
      const cols = 6, rows = 5;
      final s = Sheet(cols, rows, 240, 190, 'Shuffled rats');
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
