import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'hands_shown.dart';

final env = Platform.environment;
String e(String k, String d) => env[k] ?? d;

Map<String, Object?> design(String n) {
  Map<String, Object?> d(String body, String outfit, Map<String, Object?> w) => {
    'kind': 'character', 'model': 'realistic', 'name': n, 'body': body, 'outfit': outfit, ...w,
  };
  return switch (n) {
    'you' => d('male', 'hoodie', {'hair': 'low_hair_pieces_messy', 'top': 'low_jacket_denim', 'bottom': 'low_jeans_straight', 'shoes': 'low_shoe_canvas'}),
    'him' => d('male', 'hoodie', {}),
    'striped' => d('female', 'stripedTee', {}),
    'her' => d('female', 'cropTank', {}),
    'herstripe' => d('female', 'stripedTee', {}),
    'herjeans' => d('female', 'cropTank', {'top': 'low_knit_crew', 'bottom': 'low_jeans_straight', 'shoes': 'low_shoe_moccasin'}),
    _ => d(n.split(':')[0], n.startsWith('m') ? 'hoodie' : 'cropTank', {for (final x in n.split(':').skip(1)) x.split('=')[0]: x.split('=')[1]}),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('film', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final moves = e('MOVES', 'idle').split(',');
    final views = [for (final v in e('VIEWS', '0,90').split(',')) double.parse(v)];
    final fw = int.parse(e('W', '480')), fh = int.parse(e('H', '270'));
    final cols = int.parse(e('COLS', '4')), rows = int.parse(e('ROWS', '5'));
    final fps = double.parse(e('FPS', '12'));
    final z = [for (final v in e('ZOOM', '0.93,2.0').split(',')) double.parse(v)];
    final follow = e('FOLLOW', '') == '1';
    final pw = fw / views.length;
    for (final who in e('WHO', 'you').split(',')) {
      final cache = File('${e('OUT', '')}/$who${e('TAG', '')}.glb'.replaceAll(':', '_').replaceAll('=', '_'));
      final glb = realisticGlbJob((design(who), moves, false, 512));
      if (e('KEEP', '') == '1') cache.writeAsBytesSync(glb);
      final models = <String, GltfModel>{};
      for (final id in moves) {
        final frames = <ui.Image>[];
        final ts = env['TIMES'] == null ? null : [for (final v in env['TIMES']!.split(',')) double.parse(v)];
        for (var i = 0; i < (ts?.length ?? cols * rows); i++) {
          final hands0 = handsAt(glb, id, 0);
          final m0 = models['$hands0'] ??= await loadGltfModel(withHands(glb, hands0));
          final long = m0.animations[id]!.duration;
          final t = ts == null ? (i / fps + double.parse(e('START', '0'))) % long : ts[i] * long;
          final hands = handsAt(glb, id, t);
          final m = models['$hands'] ??= await loadGltfModel(withHands(glb, hands));
          m.animations[id]!.apply(t);
          updateSkins(m.node);
          final scene = Scene(sky: 0xFF7C868E, fogNear: 50, fogFar: 90)..root.add(m.node);
          var y = z[0], x = 0.0, zz = 0.0;
          if (env['AT'] case final j?) {
            m.node.visit(Matrix4.identity(), (n, w) {
              if (n.name == j) { final v = w.getTranslation(); (x, y, zz) = (v.x, v.y, v.z); }
            });
          } else if (follow) {
            final h = m.node.find('hips')!.position;
            (x, y, zz) = (h.x, h.y + z[0], h.z);
          }
          final rec = ui.PictureRecorder();
          final cv = ui.Canvas(rec);
          for (final (k, v) in views.indexed) {
            final cam = Camera(yaw: v * math.pi / 180, pitch: -0.05, fov: 20, near: 0.05);
            cam.position = Vector3(x, y, zz) - cam.forward * (z[1] / 2 / math.tan(10 * math.pi / 180));
            final im = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: (pw * 2).round(), height: fh * 2);
            cv.drawImageRect(im, ui.Rect.fromLTWH(0, 0, im.width * 1.0, im.height * 1.0), ui.Rect.fromLTWH(k * pw, 0, pw, fh * 1.0), ui.Paint()..filterQuality = ui.FilterQuality.medium);
          }
          frames.add(await rec.endRecording().toImage(fw, fh));
          scene.root.children.clear();
        }
        r.clearCache();
        final rec = ui.PictureRecorder();
        final cv = ui.Canvas(rec);
        for (final (i, im) in frames.indexed) {
          cv.drawImage(im, ui.Offset((i % cols) * fw * 1.0, (i ~/ cols) * fh * 1.0), ui.Paint());
        }
        final im = await rec.endRecording().toImage(cols * fw, (frames.length / cols).ceil() * fh);
        final name = '${who}_$id${e('TAG', '')}.png'.replaceAll(':', '_').replaceAll('=', '_');
        File('${e('OUT', '')}/$name').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        print('-> $name');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
