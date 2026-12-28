// Approval sheets for the dog (package:monster_kit), drawn with engine3d's
// renderer:
//   builds.png       every build from the side, front, three-quarter, back
//   presets.png      every ready-made dog
//   move_<id>.png    frames of a move (MOVES=walk,trot,...) on every build,
//                    from the side
//   film/f_<n>.png   three ready-made ones (WHO=name,name,name) playing MOVES
//                    one after another, a picture a frame at 12 a second
//   heads.png ears.png tails.png coats.png patterns.png collars.png
//
//   flutter test tool/dog_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=builds,moves --dart-define=MOVES=walk,run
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
    double? along,
  }) {
    canvas.save();
    canvas.translate(col * cw, headerH + row * ch);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw, ch));
    final ground = Node(
      name: 'ground',
      mesh: planeMesh(80, 80),
      material: Surface(color: 0xFF6E6E72, lit: false),
      layer: along == null ? -1 : -2,
    );
    // (A film's ground slides by under a walk: a stripe every half body.)
    final stripes = Node(name: 'stripes');
    if (along != null) {
      final step = DogSpec(m.model.design).trunkLength * 0.7;
      final slide = along % (2 * step);
      for (var k = -8; k < 10; k++) {
        stripes.add(
          Node(
            name: 'stripe',
            mesh: planeMesh(80, step),
            material: Surface(color: 0xFF7A7A80, lit: false),
            layer: -1,
          )..position.setValues(0, 0, 2 * step * k - slide),
        );
      }
    }
    renderer.paint(
      canvas,
      ui.Size(cw, ch),
      Scene(sky: grey, fogNear: 200, fogFar: 400)
        ..root.add(ground)
        ..root.add(stripes)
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

/// The whole dog from [yaw] round it.
Camera whole(Monster m, {double yaw = 0.7, double pitch = -0.2, double k = 1}) {
  final s = DogSpec(m.model.design);
  final hi = m.model.bounds.$2.y;
  final at = Vector3(0, hi * 0.5, s.trunkLength * 0.55);
  final span = math.max(hi, s.trunkLength * 1.9) * 1.25;
  return shot(at, span * k, pitch, yaw);
}

/// Close on the head.
Camera face(Monster m, {double yaw = 0.45, double pitch = -0.1}) {
  final s = DogSpec(m.model.design);
  final at = m.model.joint('body').bind + s.head.centre;
  return shot(at + Vector3(0, s.hu * 0.6, 0), s.hu * 7.5, pitch, yaw);
}

Future<Monster> make(MonsterDesign d, {bool ps1 = false}) async {
  final fixed = MonsterKit.repair(d);
  expect(MonsterKit.validate(fixed), isEmpty, reason: d.name);
  return instantiateMonster(
    buildMonsterModel(fixed, ps1 ? FacetLook.ps1 : FacetLook.clean),
  );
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

/// Which animal: the dog, or TYPE=cat.
const type = String.fromEnvironment('TYPE', defaultValue: 'dog');
final kind = MonsterKit.of(type)!;

List<String> options(String slot) => [
  for (final o in kind.slot(slot)!.options) o.id,
];

/// A build each, sized as it would be.
/// (The cat's in a coat that shows its shape; its own start is black.)
MonsterDesign get base => type == 'cat'
    ? kind.colorways
          .firstWhere((w) => w.label == 'Marmalade')
          .applyTo(kind.start)
    : kind.start;

List<MonsterDesign> builds() => [
  for (final (b, size)
      in type == 'cat'
          ? const [
              ('standard', 0.26),
              ('slender', 0.28),
              ('cobby', 0.25),
              ('large', 0.34),
              ('kitten', 0.15),
            ]
          : const [
              ('standard', 0.55),
              ('slender', 0.7),
              ('heavy', 0.75),
              ('longLow', 0.5),
              ('small', 0.3),
            ])
    set(base, {'build': b}, {'size': size}),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'builds');
  // (Where the moves are seen from: side on unless YAW says otherwise.)
  const yawText = String.fromEnvironment('YAW');
  final moveYaw = yawText.isEmpty ? math.pi / 2 : double.parse(yawText);
  const moveList = String.fromEnvironment('MOVES', defaultValue: 'walk');
  final modes = mode.split(',');
  bool want(String m) => modes.contains(m) || modes.contains('all');
  final start = kind.start;

  test('dog sheets', () async {
    await _fonts();
    if (want('builds')) {
      final all = builds();
      const views = [
        ('side', math.pi / 2, -0.05),
        ('front', 0.0, -0.08),
        ('three-quarter', 0.7, -0.22),
        ('back', math.pi * 0.8, -0.2),
        ('above', math.pi / 2, -1.2),
      ];
      final s = Sheet(
        views.length,
        all.length,
        300,
        250,
        '${kind.label}: every build',
      );
      for (final (r, d) in all.indexed) {
        final m = await make(d);
        for (final (c, (name, yaw, pitch)) in views.indexed) {
          s.cell(
            m,
            c,
            r,
            whole(m, yaw: yaw, pitch: pitch),
            label: '${d.parts['build']} / $name',
          );
        }
        m.dispose();
      }
      await s.save('$out/builds.png');
    }
    if (want('presets')) {
      const from = int.fromEnvironment('FROM');
      final list = kind.presets.skip(from).take(5).toList();
      final s = Sheet(list.length, 3, 360, 300, '${kind.label}: ready-made');
      for (final (c, d) in list.indexed) {
        final m = await make(d);
        s.cell(
          m,
          c,
          0,
          whole(m, yaw: math.pi / 2, pitch: -0.05),
          label: d.name,
        );
        s.cell(m, c, 1, whole(m, yaw: 0.75), label: d.name);
        s.cell(m, c, 2, face(m), label: d.name);
        m.dispose();
      }
      await s.save('$out/presets_$from.png');
    }
    if (want('moves')) {
      for (final id in moveList.split(',')) {
        final all = builds();
        const frames = 8;
        final s = Sheet(frames, all.length, 230, 200, '${kind.label}: $id');
        for (final (r, d) in all.indexed) {
          final m = await make(d);
          final clip = m.model.clip(id)!;
          for (var f = 0; f < frames; f++) {
            final t = clip.duration * f / (clip.loop ? frames : frames - 1);
            m.pose(id, t);
            s.cell(
              m,
              f,
              r,
              whole(m, yaw: moveYaw, pitch: -0.06, k: 1.05),
              label:
                  '${d.parts['build']} ${(t / clip.duration * 100).round()}%',
            );
          }
          m.dispose();
        }
        await s.save('$out/move_$id.png');
      }
    }
    if (want('film')) {
      const who = String.fromEnvironment('WHO');
      final cast = [
        for (final n in who.split(','))
          await make(kind.presets.firstWhere((d) => d.name == n)),
      ];
      Directory('$out/film').createSync(recursive: true);
      var n = 0;
      for (final id in moveList.split(',')) {
        // (Loops play for about two seconds and a half, whole.)
        final secs = [
          for (final m in cast)
            m.model.clip(id)!.loop ? 2.5 : m.model.clip(id)!.duration + 0.3,
        ].reduce(math.max);
        for (var f = 0; f < secs * 12; f++, n++) {
          final s = Sheet(cast.length, 1, 320, 280, '');
          for (final (c, m) in cast.indexed) {
            final clip = m.model.clip(id)!;
            final t = f / 12;
            m.pose(
              id,
              clip.loop ? t % clip.duration : math.min(t, clip.duration),
            );
            // (A leap that carries it along: the camera goes with it.)
            final cam = whole(m, yaw: moveYaw, pitch: -0.14, k: 1.3);
            if (clip.rootOffset != null) {
              cam.position.z +=
                  m.joints['body']!.position.z - clip.rootPlace[2];
            }
            s.cell(
              m,
              c,
              0,
              cam,
              label: '${m.model.design.name}: ${clip.label}',
              along: (clip.rootSpeed ?? 0) * t,
            );
          }
          await s.save('$out/film/f_${n.toString().padLeft(3, '0')}.png');
        }
      }
      for (final m in cast) {
        m.dispose();
      }
    }
    for (final (slot, close, extra) in [
      ('head', true, <String, String>{}),
      ('ears', true, <String, String>{}),
      ('eyes', true, <String, String>{}),
      ('tail', false, <String, String>{}),
      ('coat', false, <String, String>{}),
      ('pattern', false, <String, String>{}),
      ('points', false, {'pattern': 'saddle'}),
      ('collar', true, <String, String>{}),
    ]) {
      if (!want(slot)) continue;
      final opts = options(slot);
      final all = builds();
      final s = Sheet(
        opts.length,
        all.length,
        240,
        210,
        '${kind.label}: $slot on every build',
      );
      for (final (r, d) in all.indexed) {
        for (final (c, o) in opts.indexed) {
          final m = await make(set(d, {...extra, slot: o}));
          s.cell(
            m,
            c,
            r,
            close ? face(m) : whole(m, yaw: slot == 'tail' ? 2.2 : 1.0),
            label: '${d.parts['build']} / $o',
          );
          m.dispose();
        }
      }
      await s.save('$out/$slot.png');
    }
    expect(start.type, type);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
