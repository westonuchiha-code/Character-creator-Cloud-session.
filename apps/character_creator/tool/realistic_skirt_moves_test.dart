// The non-anime skirts in motion, on both bodies, drawn from the exported
// .glb files read back: standing, walking, running, sitting, and a quick
// turn on the spot (made here to show how one carries a skirt out).
//
//   flutter test tool/realistic_skirt_moves_test.dart \
//     --enable-impeller --enable-flutter-gpu --dart-define=OUT=/dir \
//     [--dart-define=ONLY=low_skirt_tennis] [--dart-define=SEX=female]
//
// TOPS=low_tee_star,low_crop_boxy: those tops in motion instead, each with
// the ONLY bottoms, the arms up and folded too.
// WEAR=shoes:low_boot_knee,socks:low_sock_crew: with these on.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/skirts');
const _only = String.fromEnvironment('ONLY', defaultValue: 'low_skirt');
const _sexes = String.fromEnvironment('SEX', defaultValue: 'female,male');
const _top = String.fromEnvironment('TOP', defaultValue: 'low_tank_crop');
const _tops = String.fromEnvironment('TOPS');
const _wear = String.fromEnvironment('WEAR');
const _bg = 0xFF9A9CA2;

/// [c] (a stand) with one whole turn of the hips in it, from 0.3 to 0.95 s.
FacetClip _turned(FacetClip c) {
  const n = 46;
  final rot = {for (final e in c.rotations.entries) e.key: Float32List(n * 4)};
  final hips = Float32List(n * 3);
  for (var k = 0; k < n; k++) {
    for (final e in c.rotations.entries) {
      rot[e.key]!.setAll(k * 4, e.value.sublist(0, 4));
    }
    hips.setAll(k * 3, c.hips.sublist(0, 3));
    final t = ((k / 30 - 0.3) / 0.65).clamp(0.0, 1.0);
    final a = 2 * math.pi * t * t * (3 - 2 * t);
    final q =
        Quaternion.axisAngle(Vector3(0, 1, 0), a) *
        Quaternion(
          rot['hips']![k * 4],
          rot['hips']![k * 4 + 1],
          rot['hips']![k * 4 + 2],
          rot['hips']![k * 4 + 3],
        );
    rot['hips']!.setAll(k * 4, [q.x, q.y, q.z, q.w]);
  }
  return FacetClip(
    name: 'turn',
    times: Float32List.fromList([for (var k = 0; k < n; k++) k / 30]),
    rotations: rot,
    hips: hips,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('skirts in motion', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    // (move, time, seen from: degrees round)
    const topShots = [
      ('idle', 0.0, 25.0),
      ('walk', 0.5, 205.0),
      ('run', 0.08, 60.0),
      ('run', 0.38, 205.0),
      ('sit', 0.95, 45.0),
      ('sit', 0.95, 215.0),
      ('cheer', 0.5, 20.0),
      ('cheer', 0.5, 200.0),
      ('standArmsCrossed', 1.0, 20.0),
    ];
    const skirtShots = [
      ('idle', 0.0, 25.0),
      ('walk', 0.0, 60.0),
      ('walk', 0.5, 205.0),
      ('run', 0.08, 60.0),
      ('run', 0.38, 205.0),
      ('sit', 0.95, 45.0),
      ('sit', 0.95, 90.0),
      ('sit', 0.95, 215.0),
      ('kneel', 0.95, 90.0),
      ('kneel', 0.95, 215.0),
      ('turn', 0.5, 0.0),
      ('turn', 0.7, 0.0),
      ('turn', 1.1, 0.0),
    ];
    final shots = _tops.isEmpty ? skirtShots : topShots;
    final moves = {for (final (m, _, _) in shots) m}
      ..removeAll({'idle', 'turn'});
    const w = 200, h = 330, k = 2;
    final rows = [
      for (final p in lowParts)
        if (p.slot == PartSlot.bottom && _only.split(',').any(p.id.contains))
          for (final t in _tops.isEmpty ? [_top] : _tops.split(','))
            for (final s in _sexes.split(','))
              (p, t, RealisticSex.values.byName(s)),
    ];
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)..scale(k + 0.0);
    for (final (y, (p, top, sex)) in rows.indexed) {
      final d = RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        clothes: {
          for (final e in _wear.split(','))
            if (e.contains(':')) e.split(':').first: e.split(':').last,
          'bottom': p.id,
          'top': top,
        },
      );
      final body = RealisticBody.build(d);
      final rig = realisticRig(body);
      final idle = bakeRealisticClip('idle', rig);
      final watch = Stopwatch()..start();
      final e = exportRealisticBody(
        d,
        picture: 512,
        faces: false,
        clips: [
          idle,
          for (final m in moves) bakeRealisticClip(m, rig),
          _turned(idle),
        ],
      );
      // ignore: avoid_print
      print('${p.id} ${sex.name}: ${watch.elapsedMilliseconds} ms');
      final model = await loadGltfModel(e.glb, name: p.id);
      for (final (x, (move, at, deg)) in shots.indexed) {
        model.animations[move]!.apply(at);
        const fov = 22.0;
        final cam = Camera(
          yaw: deg * math.pi / 180,
          pitch: -0.06,
          fov: fov,
          near: 0.02,
        );
        cam.position =
            Vector3(0, d.spec.height * 0.45, 0) -
            cam.forward * (1.72 / 2 / math.tan(fov / 2 * math.pi / 180));
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(model.node);
        final img = await r.renderImage(
          scene,
          cam,
          FacetLook.clean.render.copyWith(fog: false),
          width: w * k,
          height: h * k,
        );
        scene.root.children.remove(model.node);
        c.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, w * k + 0.0, h * k + 0.0),
          ui.Rect.fromLTWH(x * w + 0.0, y * h + 0.0, w + 0.0, h + 0.0),
          ui.Paint(),
        );
      }
      r.clearCache();
    }
    final img = await rec.endRecording().toImage(
      shots.length * w * k,
      rows.length * h * k,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/moves_${_only}_$_tops$_sexes.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
