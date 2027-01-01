import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/moves/moves_turning.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'hands_shown.dart';

final out = Platform.environment['OUT']!, tag = Platform.environment['TAG'] ?? '';
final view = double.parse(Platform.environment['VIEW'] ?? '35');
const who = {
  'you': {'body': 'male', 'outfit': 'hoodie', 'hair': 'low_hair_pieces_messy', 'top': 'low_jacket_denim', 'bottom': 'low_jeans_straight', 'shoes': 'low_shoe_canvas'},
  'her': {'body': 'female', 'outfit': 'cropTank'},
};
typedef At = ({List<(String, double, double)> clips, double x, double z, double yaw});
double wrap(double t, double d) => (t % d + d) % d;

void main() {
  test('turns', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    for (final name in (Platform.environment['WHO'] ?? 'you').split(',')) {
      final glb = realisticGlbJob(({'kind': 'character', 'model': 'realistic', 'name': name, ...who[name]!}, const ['walk', 'run', 'runTurn', ...turningIds], false, 512));
      final m = await loadGltfModel(withHands(glb, handsAt(glb, 'walk', 0)));
      final mr = await loadGltfModel(withHands(glb, handsAt(glb, 'run', 0)));
      Map ex(String id) => (jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + ByteData.sublistView(glb).getUint32(12, Endian.little)))) as Map)['animations'].firstWhere((a) => a['name'] == id)['extras'] as Map;
      double sp(String id) => (ex(id)['rootSpeed'] as num).toDouble();
      // [quarter]: 90 round; else back. [now]: today's.
      At play(String gait, bool quarter, bool now, double t) {
        final v = sp(gait), long = m.animations[gait]!.duration;
        var x = 0.0, z = 0.0, yaw = 0.0;
        if (now || quarter) {
          final rate = gait == 'walk' ? 90.0 : 150.0, total = quarter ? 90.0 : 180.0, begin = 0.3;
          final quick = quarter ? 0.1 : 0.25;
          const ease = 0.15;
          double rAt(double u) {
            if (now) return u < begin || u > begin + quick ? 0 : total / quick;
            final span = total / rate; // (plus the ramps)
            final a = (u - begin) / ease, b = (begin + span + ease - u) / ease;
            return rate * math.max(0, math.min(1, math.min(a, b)));
          }
          const dt = 1 / 960;
          for (var u = 0.0; u < t; u += dt) {
            yaw += rAt(u + dt / 2) * dt;
            x += v * dt * math.sin(yaw * math.pi / 180);
            z += v * dt * math.cos(yaw * math.pi / 180);
          }
          final w = now ? 0.0 : rAt(t) / rate, at = wrap(t, long);
          return (clips: [(gait, at, 1 - w), if (w > 0) ('${gait}TurnLeft', at, w)], x: x, z: z, yaw: yaw);
        }
        final id = gait == 'walk' ? 'walkAboutLeft' : (now ? 'runTurn' : 'runAboutLeft'), begin = 0.25;
        final e = ex(id), from = ((e['from'] as Map)['at'] as num).toDouble(), next = ((e['next'] as Map)['at'] as num).toDouble();
        final d = m.animations[id]!.duration;
        if (t < begin) return (clips: [(gait, wrap(from - begin + t, long), 1)], x: 0, z: v * t, yaw: 0);
        if (t < begin + d) return (clips: [(id, t - begin, 1)], x: 0, z: v * begin, yaw: 0);
        final o = (e['rootOffset'] as List).cast<num>(), past = t - begin - d;
        return (clips: [(gait, wrap(next + past, long), 1)], x: o[0].toDouble(), z: v * begin + o[1] - v * past, yaw: 180);
      }

      void pose(GltfModel m, List<(String, double, double)> clips) {
        final nodes = <Node>[];
        m.node.visit(Matrix4.identity(), (n, _) => nodes.add(n));
        m.animations[clips[0].$1]!.apply(clips[0].$2);
        if (clips.length < 2) return;
        final q = [for (final n in nodes) n.rotation.clone()], p = [for (final n in nodes) n.position.clone()];
        m.animations[clips[1].$1]!.apply(clips[1].$2);
        final w = clips[1].$3;
        for (final (i, n) in nodes.indexed) {
          final a = q[i], b = n.rotation;
          final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1.0 : 1.0;
          n.rotation = Quaternion(a.x + (b.x * s - a.x) * w, a.y + (b.y * s - a.y) * w, a.z + (b.z * s - a.z) * w, a.w + (b.w * s - a.w) * w)..normalize();
          n.position = p[i] + (n.position - p[i]) * w;
        }
      }

      Node floor() {
        final pos = <double>[], nor = <double>[], idx = <int>[], uv = <double>[];
        for (var i = -24; i < 24; i++) {
          for (var k = -24; k < 24; k++) {
            if ((i + k).isOdd) continue;
            final b = pos.length ~/ 3;
            for (final (dx, dz) in const [(0, 0), (0, 1), (1, 1), (1, 0)]) {
              pos.addAll([(i + dx) * 0.5, -0.002, (k + dz) * 0.5]);
              nor.addAll([0, 1, 0]);
              uv.addAll([0, 0]);
            }
            idx.addAll([b, b + 1, b + 2, b, b + 2, b + 3]);
          }
        }
        return Node(mesh: Mesh(positions: Float32List.fromList(pos), normals: Float32List.fromList(nor), uvs: Float32List.fromList(uv), indices: Uint32List.fromList(idx)), material: Surface(color: 0xFF69737B, lit: false, doubleSided: true), layer: -1);
      }

      final ground = floor();
      for (final (gait, quarter) in const [('walk', true), ('run', true), ('walk', false), ('run', false)]) {
        final rec = ui.PictureRecorder(), cv = ui.Canvas(rec);
        const w = 240, h = 270;
        for (var i = 0; i < 20; i++) {
          for (final (side, now) in const [(0, true), (1, false)]) {
            final a = play(gait, quarter, now, i / 12);
            final g = a.clips[0].$1.startsWith('run') ? mr : m;
            pose(g, a.clips);
            final root = Node(position: Vector3(a.x, 0, a.z), rotation: Quaternion.axisAngle(Vector3(0, 1, 0), a.yaw * math.pi / 180), children: [g.node]);
            updateSkins(root);
            final scene = Scene(sky: 0xFF7C868E, fogNear: 50, fogFar: 90)..root.add(ground)..root.add(root);
            final hips = g.node.find('hips')!.position;
            final look = root.position + root.rotation.rotated(Vector3(hips.x, 0, hips.z)) + Vector3(0, 0.88, 0);
            final cam = Camera(yaw: view * math.pi / 180, pitch: -0.28, fov: 20, near: 0.05);
            cam.position = look - cam.forward * (2.25 / 2 / math.tan(10 * math.pi / 180));
            final im = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: w * 2, height: h * 2);
            cv.drawImageRect(im, ui.Rect.fromLTWH(0, 0, w * 2, h * 2), ui.Rect.fromLTWH((i % 4) * 480.0 + side * w, (i ~/ 4) * 270.0, w * 1.0, h * 1.0), ui.Paint()..filterQuality = ui.FilterQuality.medium);
            root.children.clear();
            scene.root.children.clear();
          }
        }
        final im = await rec.endRecording().toImage(1920, 1350);
        final f = '${name}_turn_${gait}_${quarter ? 'quarter' : 'about'}$tag.png';
        File('$out/$f').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        print('-> $f');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
