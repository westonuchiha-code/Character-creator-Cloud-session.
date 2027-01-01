import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'hands_shown.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart' hide Tex;

final e = Platform.environment;
final out = e['OUT']!, tag = e['TAG'] ?? '';
final view = double.parse(e['VIEW'] ?? '62'), tall = double.parse(e['TALL'] ?? '2.3');
const who = {
  'you': {'body': 'male', 'outfit': 'hoodie', 'hair': 'low_hair_pieces_messy', 'top': 'low_jacket_denim', 'bottom': 'low_jeans_straight', 'shoes': 'low_shoe_canvas'},
  'him': {'body': 'male', 'outfit': 'hoodie'},
  'her': {'body': 'female', 'outfit': 'cropTank'},
};

void main() {
  test('ground', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final ids = (e['MOVES'] ?? 'walkUpStairs,walkDownStairs,walkUpSlope,walkDownSlope').split(',');
    for (final name in (e['WHO'] ?? 'you').split(',')) {
final glb = who[name] == null ? facetGlbJob(([...facetBaseDesigns, ...castDesigns].firstWhere((d) => d.name.toLowerCase().contains(name)).toJson(), FacetLook.ps1.index)) : realisticGlbJob(({'kind': 'character', 'model': 'realistic', 'name': name, ...who[name]!}, ids, false, 512));
      final json = jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + ByteData.sublistView(glb).getUint32(12, Endian.little)))) as Map;
      for (final id in ids) {
        final x = (json['animations'] as List).firstWhere((a) => a['name'] == id)['extras'] as Map;
        final g = (x['ground'] ?? {}) as Map, v = ((x['rootSpeed'] ?? 0) as num).toDouble(), c = ((x['rootClimb'] ?? 0) as num).toDouble();
        print('$name $id $v ${x["fit"]}');
        final stairs = g['kind'] == 'stairs';
        final run = ((g['run'] ?? 0) as num).toDouble(), rise = ((g['rise'] ?? 0) as num).toDouble(), near = ((g['stepAhead'] ?? 0) as num).toDouble();
        double at(double z) {
          if (!stairs) return v == 0 ? 0 : z * c / v;
          final k = ((z - near) / run + 1e-6).floor();
          return (near + (rise > 0 ? k : k + 1) * run) * rise / run;
        }
        final pos = <double>[], nor = <double>[], idx = <int>[], uv = <double>[], pos2 = <double>[], idx2 = <int>[];
        void quad(List<double> p, List<int> ix, List<List<double>> q) {
          final b = p.length ~/ 3;
          for (final a in q) p.addAll(a);
          ix.addAll([b, b + 1, b + 2, b, b + 2, b + 3]);
        }
        final len = stairs ? run : 0.4;
        for (var k = -16; k < 26; k++) {
          final a = near + k * len, b = a + len, m = at((a + b) / 2);
          final ya = stairs ? m : at(a), yb = stairs ? m : at(b);
          quad(k.isEven ? pos : pos2, k.isEven ? idx : idx2, [[-0.6, ya, a], [-0.6, yb, b], [0.6, yb, b], [0.6, ya, a]]);
          final low = -30.0;
          quad(k.isEven ? pos2 : pos, k.isEven ? idx2 : idx, [[0.6, ya, a], [0.6, yb, b], [0.6, low, b], [0.6, low, a]]);
          quad(k.isEven ? pos2 : pos, k.isEven ? idx2 : idx, [[-0.6, ya, a], [-0.6, yb, b], [-0.6, low, b], [-0.6, low, a]]);
          if (stairs) {
            final n = at(b + 0.01);
            quad(pos2, idx2, [[-0.6, ya, b], [-0.28, n, b], [0.28, n, b], [0.6, ya, b]]);
          }
        }
        Node part(List<double> p, List<int> ix, int color) => Node(mesh: Mesh(positions: Float32List.fromList(p), normals: Float32List(p.length), uvs: Float32List(p.length ~/ 3 * 2), indices: Uint32List.fromList(ix)), material: Surface(color: color, lit: false, doubleSided: true));
        final ground = [part(pos, idx, 0xFF69737B), part(pos2, idx2, 0xFF58616A)];
        final models = <String, GltfModel>{};
        final rec = ui.PictureRecorder(), cv = ui.Canvas(rec);
        const w = 480, h = 270;
        final n = int.parse(e['N'] ?? '20'), fps = double.parse(e['FPS'] ?? '12');
        for (var i = 0; i < n; i++) {
          final t = i / fps, hands = handsAt(glb, id, 0);
          final m = models['$hands'] ??= await loadGltfModel(withHands(glb, hands));
          m.animations[id]!.apply(t % m.animations[id]!.duration);
          final root = Node(position: Vector3(0, c * t, v * t), children: [m.node]);
          updateSkins(root);
          final scene = Scene(sky: 0xFF7C868E, fogNear: 50, fogFar: 90);
          for (final q in ground) scene.root.add(q);
          scene.root.add(root);
          final cam = Camera(yaw: view * math.pi / 180, pitch: double.parse(e['PITCH'] ?? '-0.3'), fov: 20, near: 0.05);
          cam.position = root.position + Vector3(0, double.parse(e['Y'] ?? '0.88'), 0) - cam.forward * (tall / 2 / math.tan(10 * math.pi / 180));
          final im = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: w * 2, height: h * 2);
          cv.drawImageRect(im, ui.Rect.fromLTWH(0, 0, w * 2, h * 2), ui.Rect.fromLTWH((i % 4) * 480.0, (i ~/ 4) * 270.0, w * 1.0, h * 1.0), ui.Paint()..filterQuality = ui.FilterQuality.medium);
          root.children.clear();
          scene.root.children.clear();
        }
        final im = await rec.endRecording().toImage(1920, (n / 4).ceil() * 270);
        final f = '${name}_$id$tag.png';
        File('$out/$f').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        print('-> $f');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
