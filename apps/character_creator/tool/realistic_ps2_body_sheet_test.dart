// The low-poly figures with the body sliders moved, each drawn from its
// exported .glb read back: every slider at both its ends, and whole body
// types made with several of them together.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_ps2_body_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=SEX=female] [--dart-define=SET=sliders,types]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ps2');
const _sexName = String.fromEnvironment('SEX', defaultValue: 'female');
const _set = String.fromEnvironment('SET', defaultValue: 'sliders,types');
const _bg = 0xFF9A9CA2;

RealisticDesign _with(RealisticSex sex, Map<String, double> v) {
  const base = Proportions();
  final p = {for (final e in base.toJson().entries) e.key: e.value};
  final t = <String, double>{}, own = <String, double>{};
  for (final e in v.entries) {
    (p.containsKey(e.key)
            ? p
            : RBodyShape.labels.containsKey(e.key)
            ? own
            : t)[e.key] =
        e.value;
  }
  return RealisticDesign.dressed(sex: sex).copyWith(
    proportions: Proportions.fromJson(p),
    tweaks: BodyTweaks.fromJson(t),
    shape: RBodyShape.fromJson(own),
  );
}

// Whole body types of the games these figures are modelled on.
const _types = <String, Map<String, double>>{
  'adventurer': {
    'legs': 1.05,
    'head': 1.02,
    'bust': 0.75,
    'waist': -0.55,
    'hips': 0.15,
    'seat': 0.3,
    'shoulders': 0.97,
    'armWidth': -0.2,
    'calves': 0.1,
  },
  'big-chested heroine': {
    'legs': 1.06,
    'head': 1.05,
    'bust': 1,
    'waist': -0.8,
    'hips': 0.25,
    'seat': 0.4,
    'armWidth': -0.4,
    'legWidth': -0.2,
  },
  'slight skater': {
    'height': 0.96,
    'head': 1.08,
    'build': 0.92,
    'bust': -0.3,
    'waist': 0.1,
    'hips': -0.4,
    'seat': -0.3,
    'feet': 0.4,
  },
  'athletic': {
    'shoulders': 1.05,
    'muscle': 0.6,
    'bust': 0.1,
    'waist': 0.1,
    'thighs': 0.4,
    'calves': 0.5,
    'seat': 0.3,
  },
  'curvy': {
    'bust': 0.8,
    'waist': 0.1,
    'hips': 0.8,
    'seat': 0.9,
    'thighs': 0.8,
    'belly': 0.2,
    'armWidth': 0.4,
  },
  'heavy': {
    'build': 1.12,
    'belly': 1,
    'waist': 0.9,
    'hips': 0.6,
    'thighs': 0.7,
    'armWidth': 0.8,
    'bust': 0.6,
    'neckWidth': 0.5,
  },
  'tall and long': {
    'height': 1.08,
    'legs': 1.1,
    'head': 0.95,
    'build': 0.92,
    'armLength': 0.4,
    'bust': -0.2,
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the body sliders', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final sex = RealisticSex.named(_sexName);
    const w = 150, h = 380;
    Future<void> sheet(
      String name,
      List<(String, RealisticDesign)> all,
      List<double> yaws,
      int across,
    ) async {
      final rows = (all.length / across).ceil();
      final cw = yaws.length * w + 6;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
      for (final (i, (_, d)) in all.indexed) {
        final e = exportRealisticBody(d, faces: false);
        for (final (k, deg) in yaws.indexed) {
          final m = await loadGltfModel(e.glb, name: d.name);
          const fov = 18.0, span = 2.12;
          final cam = Camera(
            yaw: deg * math.pi / 180,
            pitch: -0.03,
            fov: fov,
            near: 0.02,
          );
          cam.position =
              Vector3(0, 0.96, 0) -
              cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(m.node);
          final img = await r.renderImage(
            scene,
            cam,
            FacetLook.clean.render.copyWith(fog: false),
            width: w,
            height: h,
          );
          canvas.drawImage(
            img,
            ui.Offset(
              (i % across) * cw + k * w.toDouble(),
              (i ~/ across) * (h + 6.0),
            ),
            ui.Paint(),
          );
          r.clearCache();
        }
      }
      final img = await rec.endRecording().toImage(across * cw, rows * (h + 6));
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/body_${name}_${sex.name}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      File('$_out/body_${name}_${sex.name}.txt')
          .writeAsStringSync([for (final (n, _) in all) n].join('\n'));
    }

    if (_set.contains('sliders')) {
      await sheet(
        'sliders',
        [
          ('as it starts', _with(sex, const {})),
          for (final id in ['head', 'legs', 'shoulders', 'build']) ...[
            ('$id -', _with(sex, {id: Proportions.min})),
            ('$id +', _with(sex, {id: Proportions.max})),
          ],
          for (final id in [...RBodyShape.labels.keys, ...BodyTweaks.ids]) ...[
            ('$id -', _with(sex, {id: -1})),
            ('$id +', _with(sex, {id: 1})),
          ],
        ],
        const [0, 90],
        7,
      );
    }
    if (_set.contains('types')) {
      await sheet(
        'types',
        [
          ('as it starts', _with(sex, const {})),
          for (final e in _types.entries) (e.key, _with(sex, e.value)),
        ],
        const [0, 45, 90, 180],
        2,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
