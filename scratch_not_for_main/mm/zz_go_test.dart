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
final who = <String, Map<String, dynamic>>{
  for (final x in (jsonDecode(r'''
{"man_skinny":{"body":"male","proportions":{"legs":1.05,"shoulders":1.0,"build":1.0,"height":0.97},"tweaks":{"torsoWidth":-0.3,"torsoLength":0.2,"hips":0.3,"armWidth":-0.3,"legWidth":0.4,"neckWidth":-0.1,"belly":-0.7,"muscle":-0.3,"feet":0.2},"shape":{"waist":0.0,"seat":-0.3,"thighs":-0.8,"calves":-0.1,"abs":-0.2,"tone":-0.5,"shoulderHeight":-0.2}},
"man_average":{"body":"male","proportions":{"legs":0.96,"shoulders":0.99,"build":1.08,"height":1.03},"tweaks":{"torsoWidth":-0.5,"torsoLength":-0.3,"hips":0.1,"armWidth":-0.1,"legWidth":0.0,"neckWidth":-0.1,"belly":0.0,"muscle":0.0,"feet":0.2},"shape":{"waist":-0.1,"seat":-0.3,"thighs":-0.2,"calves":0.1,"abs":-0.5,"tone":-0.2,"shoulderHeight":0.0}},
"man_athletic":{"body":"male","proportions":{"legs":0.91,"shoulders":1.13,"build":1.08,"height":1.09},"tweaks":{"torsoWidth":-0.8,"torsoLength":-0.8,"hips":0.0,"armWidth":0.2,"legWidth":0.0,"neckWidth":0.5,"belly":-0.6,"muscle":0.0,"feet":0.2},"shape":{"waist":0.0,"seat":-0.3,"thighs":0.0,"calves":0.2,"abs":0.4,"tone":0.6,"shoulderHeight":0.4}},
"man_stocky":{"body":"male","proportions":{"legs":0.89,"shoulders":0.92,"build":1.08,"height":1.08},"tweaks":{"torsoWidth":0.0,"torsoLength":-0.5,"hips":0.3,"armWidth":0.2,"legWidth":0.6,"neckWidth":0.7,"belly":0.4,"muscle":0.1,"feet":0.2},"shape":{"waist":-0.1,"seat":-0.3,"thighs":-0.8,"calves":0.0,"abs":-0.8,"tone":0.0,"shoulderHeight":0.3}},
"man_heavy":{"body":"male","proportions":{"legs":0.85,"shoulders":0.85,"build":1.09,"height":1.13},"tweaks":{"torsoWidth":0.3,"torsoLength":-0.9,"hips":0.3,"armWidth":0.1,"legWidth":0.3,"neckWidth":0.3,"belly":0.6,"muscle":0.0,"feet":0.2},"shape":{"waist":1.0,"seat":-0.3,"thighs":-0.3,"calves":0.1,"abs":-1.0,"tone":-0.7,"shoulderHeight":-0.3}},
"woman_skinny":{"body":"female","proportions":{"legs":0.99,"shoulders":0.94,"build":1.0,"height":0.99,"head":1.04},"tweaks":{"torsoWidth":0.0,"torsoLength":0.6,"hips":-0.2,"armWidth":-0.1,"legWidth":0.2,"neckWidth":-0.1,"belly":-0.1,"muscle":0.0,"bust":-0.5},"shape":{"waist":0.5,"seat":0.0,"thighs":-0.9,"calves":0.2,"abs":0.0,"tone":-0.3,"shoulderHeight":0.0}},
"woman_average":{"body":"female","proportions":{"legs":0.95,"shoulders":0.94,"build":1.1,"height":1.01,"head":1.04},"tweaks":{"torsoWidth":-0.2,"torsoLength":0.5,"hips":-0.1,"armWidth":0.1,"legWidth":0.0,"neckWidth":0.0,"belly":0.3,"muscle":0.0,"bust":0.1},"shape":{"waist":0.0,"seat":0.0,"thighs":-0.4,"calves":0.3,"abs":-0.4,"tone":-0.3,"shoulderHeight":-0.4}},
"woman_athletic":{"body":"female","proportions":{"legs":0.98,"shoulders":1.03,"build":1.08,"height":0.99,"head":1.04},"tweaks":{"torsoWidth":-0.3,"torsoLength":0.6,"hips":-0.2,"armWidth":0.6,"legWidth":0.4,"neckWidth":0.9,"belly":0.0,"muscle":0.0,"bust":-0.1},"shape":{"waist":0.7,"seat":0.0,"thighs":-0.3,"calves":0.4,"abs":0.7,"tone":0.8,"shoulderHeight":0.4}},
"woman_curvy":{"body":"female","proportions":{"legs":0.91,"shoulders":1.02,"build":1.12,"height":1.05,"head":1.04},"tweaks":{"torsoWidth":-0.8,"torsoLength":0.1,"hips":0.1,"armWidth":0.0,"legWidth":0.0,"neckWidth":-0.4,"belly":0.3,"muscle":0.0,"bust":0.7},"shape":{"waist":-0.2,"seat":0.0,"thighs":-0.4,"calves":0.2,"abs":-0.6,"tone":-0.5,"shoulderHeight":-0.3}},
"woman_plus":{"body":"female","proportions":{"legs":0.91,"shoulders":0.94,"build":1.14,"height":1.04,"head":1.04},"tweaks":{"torsoWidth":0.3,"torsoLength":0.3,"hips":0.3,"armWidth":0.6,"legWidth":0.8,"neckWidth":1.0,"belly":1.0,"muscle":0.0,"bust":0.9},"shape":{"waist":0.4,"seat":0.0,"thighs":-0.6,"calves":0.2,"abs":-1.0,"tone":-0.8,"shoulderHeight":-0.6}}}
''') as Map).entries) x.key as String: {...(x.value as Map).cast<String, dynamic>(), 'outfit': (x.value as Map)['body'] == 'male' ? 'hoodie' : 'cropTank', if (e['TOP'] != null) 'top': e['TOP']!},
  'you': {'body': 'male', 'outfit': 'hoodie', 'hair': 'low_hair_pieces_messy', 'top': 'low_jacket_denim', 'bottom': 'low_jeans_straight', 'shoes': 'low_shoe_canvas'},
  'him': {'body': 'male', 'outfit': 'hoodie'},
  'her': {'body': 'female', 'outfit': 'cropTank'},
};

Uint8List withFace(Uint8List glb, String face) {
  final was = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + was))) as Map;
  final tex = (json['textures'] as List).indexWhere((t) => t['name'] == face);
  if (tex < 0) { print('DBG no $face'); return glb; }
  for (final m in json['materials'] as List) {
    if (m['name'] == 'face') { m['pbrMetallicRoughness']['baseColorTexture']['index'] = tex; }
  }
  final text = utf8.encode(jsonEncode(json)).toList();
  while (text.length % 4 != 0) text.add(0x20);
  final rest = Uint8List.sublistView(glb, 20 + was);
  final o = Uint8List(20 + text.length + rest.length);
  o.setAll(0, Uint8List.sublistView(glb, 0, 20));
  ByteData.sublistView(o)..setUint32(8, o.length, Endian.little)..setUint32(12, text.length, Endian.little);
  o..setAll(20, text)..setAll(20 + text.length, rest);
  return o;
}

void main() {
  test('ground', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final ids = (e['MOVES'] ?? 'walkUpStairs,walkDownStairs,walkUpSlope,walkDownSlope').split(',');
    for (final name in (e['WHO'] ?? 'you').split(',')) {
final glb = who[name] == null ? facetGlbAllMovesJob(([...facetBaseDesigns, ...castDesigns].firstWhere((d) => d.name.toLowerCase().contains(name)).toJson(), FacetLook.ps1.index)) : realisticGlbJob(({'kind': 'character', 'model': 'realistic', 'name': name, ...who[name]!, if (e['BOTTOM'] != null) 'bottom': e['BOTTOM']!}, ids, true, 512));
      final json = jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + ByteData.sublistView(glb).getUint32(12, Endian.little)))) as Map;
      final pair = e['PAIR'];
      final glb2 = pair == null ? null : realisticGlbJob(({'kind': 'character', 'model': 'realistic', 'name': pair, ...who[pair]!}, const ['walkHandLeft', 'walkHandRight'], true, 512));
      for (final id in ids) {
        final id2 = id == 'walkHandLeft' ? 'walkHandRight' : 'walkHandLeft';
        final x = (json['animations'] as List).firstWhere((a) => a['name'] == id)['extras'] as Map;
        final g = (x['ground'] ?? {}) as Map, v = ((x['rootSpeed'] ?? 0) as num).toDouble(), c = ((x['rootClimb'] ?? 0) as num).toDouble();
        print('$name $id $v ${x["fit"]}');
        final stairs = g['kind'] == 'stairs';
        final run = ((g['run'] ?? 0) as num).toDouble(), rise = ((g['rise'] ?? 0) as num).toDouble(), near = ((g['stepAhead'] ?? 0) as num).toDouble();
        double at(double z) {
          if (g['facing'] != null) return g['facing'] == 'up' ? z * 0.4 : g['facing'] == 'down' ? -z * 0.4 : 0;
          if (!stairs) return v == 0 ? 0 : z * c / v;
          final k = ((z - near) / run + 1e-6).floor();
          return (near + (rise > 0 ? k : k + 1) * run) * rise / run;
        }
        final pos = <double>[], nor = <double>[], idx = <int>[], uv = <double>[], pos2 = <double>[], idx2 = <int>[], pos3 = <double>[], idx3 = <int>[];
        void quad(List<double> p, List<int> ix, List<List<double>> q) {
          final b = p.length ~/ 3;
          for (final a in q) p.addAll(a);
          ix.addAll([b, b + 1, b + 2, b, b + 2, b + 3]);
        }
        final sl = g['facing'] == 'left' ? 0.4 : g['facing'] == 'right' ? -0.4 : 0.0;
        final cam = g['facing'] == 'left' || g['facing'] == 'right' ? 0.7 : g['kind'] == null ? 4.0 : 0.42;
        final wide = sl == 0 ? -4.0 : -0.7;
        final len = stairs ? run : 0.4;
        for (var k = -16; k < 26; k++) {
          final a = near + k * len, b = a + len, m = at((a + b) / 2);
          final ya = stairs ? m : at(a), yb = stairs ? m : at(b);
          quad(k.isEven ? pos : pos2, k.isEven ? idx : idx2, [[wide, ya + sl * wide, a], [wide, yb + sl * wide, b], [cam, yb + sl * cam, b], [cam, ya + sl * cam, a]]);
          if (cam < 0.5) quad(pos3, idx3, [[cam, ya, a], [cam, yb, b], [cam, yb - 1.2, b], [cam, ya - 1.2, a]]);
          if (stairs) {
            final n = at(b + 0.01);
            quad(pos2, idx2, [[-4, ya, b], [-4, n, b], [cam, n, b], [cam, ya, b]]);
          }
        }
        Node part(List<double> p, List<int> ix, int color) => Node(mesh: Mesh(positions: Float32List.fromList(p), normals: Float32List(p.length), uvs: Float32List(p.length ~/ 3 * 2), indices: Uint32List.fromList(ix)), material: Surface(color: color, lit: false, doubleSided: true));
        final ground = [part(pos, idx, 0xFF69737B), part(pos2, idx2, 0xFF58616A), part(pos3, idx3, 0xFF4A525B)];
        final models = <String, GltfModel>{};
        final rec = ui.PictureRecorder(), cv = ui.Canvas(rec);
        const w = 480, h = 270;
        final n = int.parse(e['N'] ?? '20'), fps = double.parse(e['FPS'] ?? '12');
        for (var i = 0; i < n; i++) {
          final t = i / fps, hands = handsAt(glb, id, 0);
          var face = 'face_neutral';
          for (final f in (x['faces'] as List? ?? []).cast<Map>()) if ((f['at'] as num) <= t + 1e-6) face = f['face'] as String;
          final m = models['$hands$face'] ??= await loadGltfModel(withFace(withHands(glb, hands), face));
          m.animations[id]!.apply(t % m.animations[id]!.duration);
          final root = Node(position: Vector3(0, c * t, v * t), children: [m.node]);
          updateSkins(root);
          Node? two;
          if (glb2 != null) {
            final hs = handsAt(glb2, id2, 0);
            final m2 = models['two$hs'] ??= await loadGltfModel(withHands(glb2, hs));
            Map<String, Vector3> pinsOf(Node r) { final p = <String, Vector3>{}; r.visit(Matrix4.identity(), (q, w) { if (q.name != null) p[q.name!] ??= w.getTranslation(); }); return p; }
            final d = m.animations[id]!.duration;
            var gx = 0.0, gz = 0.0;
            for (var k = 0; k < 24; k++) {
              m.animations[id]!.apply(d * k / 24); m2.animations[id2]!.apply(d * k / 24);
              final g = pinsOf(m.node)['grip_L']! - pinsOf(m2.node)['grip_R']!;
              gx += g.x / 24; gz += g.z / 24;
            }
            m.animations[id]!.apply(t % d); m2.animations[id2]!.apply(t % d);
            final g = pinsOf(m.node)['grip_L']! - pinsOf(m2.node)['grip_R']!;
            final a = pinsOf(m.node)['grip_L']!, b = pinsOf(m2.node)['grip_R']!;
            print('DBG his ${a.x.toStringAsFixed(2)} ${a.y.toStringAsFixed(2)} ${a.z.toStringAsFixed(2)} hers ${b.x.toStringAsFixed(2)} ${b.y.toStringAsFixed(2)} ${b.z.toStringAsFixed(2)}');
            if (i % 4 == 0) print('DBG pair apart ${(g.x - gx).toStringAsFixed(3)} ${g.y.toStringAsFixed(3)} ${(g.z - gz).toStringAsFixed(3)} at $gx');
            two = Node(position: Vector3(gx, 0, v * t + gz), children: [m2.node]);
            updateSkins(root); updateSkins(two);
          }
          final scene = Scene(sky: 0xFF7C868E, fogNear: 50, fogFar: 90);
          for (final q in ground) scene.root.add(q);
          scene.root.add(root);
          if (two != null) scene.root.add(two);
          final cam = Camera(yaw: view * math.pi / 180, pitch: double.parse(e['PITCH'] ?? '-0.3'), fov: 20, near: 0.05);
          final pins = <String, Vector3>{};
          root.visit(Matrix4.identity(), (q, w) { if (q.name != null) pins[q.name!] ??= w.getTranslation(); });
          final hp = pins['hips'] ?? Vector3.zero();
          final spot = v != 0 ? root.position : e['STILL'] != null ? Vector3.zero() : Vector3(hp.x, 0, hp.z);
          if ((x['held'] as List?)?.first['item'] == 'helmet') {
            scene.root.add(Node(position: pins['grip_R']!, children: [Node(mesh: sphereMesh(0.145), material: Surface(color: 0xFF1F7A74), position: Vector3(0, -0.17, 0)), Node(mesh: boxMesh(0.16, 0.07, 0.03, split: 1), material: Surface(color: 0xFF1B1C22), position: Vector3(0, -0.17, 0.135)), Node(mesh: boxMesh(0.03, 0.12, 0.02, split: 1), material: Surface(color: 0xFF25262B), position: Vector3(0, -0.02, 0))]));
          } else if (x['held'] != null) for (final q in ['grip_L', 'grip_R']) {
            final a = pins[q]!, up = m.animations[id]!.duration;
            final sway = 0.16 * math.sin(4 * math.pi * (t / up - 0.1));
            Node bx(double y, double w, double hh, double d, int c, [double z = 0]) => Node(mesh: boxMesh(w, hh, d, split: 1), material: Surface(color: c), position: Vector3(0, y, z));
            final col = q == 'grip_L' ? 0xFF2E7D6B : 0xFFC2592E;
            scene.root.add(Node(position: a, rotation: Quaternion.axisAngle(Vector3(1, 0, 0), sway), children: [
              bx(-0.11, 0.012, 0.22, 0.03, 0xFF25262B, 0.0), bx(-0.36, 0.2, 0.28, 0.38, col), bx(-0.3, 0.206, 0.04, 0.386, 0xFFE9E2CF), bx(-0.235, 0.15, 0.05, 0.3, 0xFF25262B)]));
          }
          cam.position = spot + Vector3(0, double.parse(e['Y'] ?? '0.88'), 0) - cam.forward * (tall / 2 / math.tan(10 * math.pi / 180));
          final im = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: w * 2, height: h * 2);
          cv.drawImageRect(im, ui.Rect.fromLTWH(0, 0, w * 2, h * 2), ui.Rect.fromLTWH((i % 4) * 480.0, (i ~/ 4) * 270.0, w * 1.0, h * 1.0), ui.Paint()..filterQuality = ui.FilterQuality.medium);
          root.children.clear();
          two?.children.clear();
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
