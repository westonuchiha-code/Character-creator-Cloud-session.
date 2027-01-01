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

Node _box(double x, double y, double z, double w, double h, double d, int c) =>
    Node(
      mesh: boxMesh(w, h, d, split: 1),
      material: Surface(color: c),
      position: Vector3(x, y, z),
    );

List<Node> _furniture(Map<String, Object> extras, double k) {
  final out = <Node>[];
  for (final f in (extras['everyday'] as Map)['furniture'] as List) {
    final at = (f as Map)['at'] as List, size = f['size'] as List;
    final x = at[0] as double, top = at[1] as double, z = at[2] as double;
    final w = size[0] as double, d = size[1] as double;
    final colour = switch (f['kind']) {
      'counter' || 'bench' || 'table' => 0xFF8A5A3A,
      'stool' => 0xFFB04A40,
      'sofa' => 0xFF4F7A68,
      'armchair' => 0xFF9A4A40,
      'bed' => 0xFFB9B6A8,
      _ => 0xFF7C7F88,
    };
    const slab = 0.035;
    if (f['kind'] == 'hatch') {
      // (the opening's rim, flush with the deck: four bars round it, and
      // the deck's own edge behind, where she stands)
      const bar = 0.05;
      const back = 0.6;
      for (final e in [-1, 1]) {
        out.add(
          _box(
            x + e * (w / 2 + bar / 2 * k),
            top - slab / 2 * k,
            z,
            bar * k,
            slab * k,
            d,
            0xFF6F7F5A,
          ),
        );
      }
      out
        ..add(
          _box(
            x,
            top - slab / 2 * k,
            z + d / 2 + bar / 2 * k,
            w + 2 * bar * k,
            slab * k,
            bar * k,
            0xFF6F7F5A,
          ),
        )
        ..add(
          _box(
            x,
            top - slab / 2 * k,
            z - d / 2 - back / 2 * k,
            w + 2 * bar * k,
            slab * k,
            back * k,
            0xFF6F7F5A,
          ),
        );
      continue;
    }
    if (f['kind'] == 'vehicleUnderside') {
      // (what is over the body: a slab from its underside up)
      // (drawn as its outline, so the body under it shows)
      const bar = 0.05;
      for (final e in [-1, 1]) {
        out.add(
          _box(
            x + e * w / 2,
            top + bar / 2 * k,
            z,
            bar * k,
            bar * k,
            d,
            0xFF55606E,
          ),
        );
        out.add(
          _box(
            x,
            top + bar / 2 * k,
            z + e * d / 2,
            w,
            bar * k,
            bar * k,
            0xFF55606E,
          ),
        );
      }
      continue;
    }
    out.add(_box(x, top - slab / 2 * k, z, w, slab * k, d, colour));
    if (f['kind'] == 'creeper') continue;
    for (final sx in [-1, 1]) {
      for (final sz in [-1, 1]) {
        out.add(
          _box(
            x + sx * (w / 2 - 0.03 * k),
            (top - slab * k) / 2,
            z + sz * (d / 2 - 0.03 * k),
            0.03 * k,
            top - slab * k,
            0.03 * k,
            0xFF2A2C31,
          ),
        );
      }
    }
    if (f['kind'] == 'stool') {
      // (its foot rest)
      out.add(
        _box(
          x,
          0.19 * k,
          z + d / 2 + 0.005 * k,
          w,
          0.025 * k,
          0.03 * k,
          0xFF2A2C31,
        ),
      );
    }
    if (f['arms'] case final Map a?) {
      for (final sx in [-1, 1]) {
        out.add(_box(x + sx * (a['out'] as num), (a['top'] as num) / 2, z, 0.11 * k, (a['top'] as num) * 1.0, d, 0xFF8A4038));
      }
      out.add(_box(x, 0.5 * k, z - d / 2 - 0.06 * k, 0.83 * k, 1.0 * k, 0.1 * k, 0xFF7A342E));
    }
    if (f['kind'] == 'sofa') {
      out.add(
        _box(
          x,
          top + 0.2 * k,
          z - d / 2 - 0.05 * k,
          w,
          0.5 * k,
          0.1 * k,
          0xFF3F6455,
        ),
      );
    }
    if (f['kind'] == 'bed') {
      out.add(
        _box(
          x - 0.52 * k,
          top + 0.03 * k,
          z,
          0.34 * k,
          0.06 * k,
          d * 0.7,
          0xFFE8E6DC,
        ),
      );
    }
  }
  return out;
}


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
final glb = who[name] == null ? facetGlbJob(([...facetBaseDesigns, ...castDesigns].firstWhere((d) => d.name.toLowerCase().contains(name)).toJson(), FacetLook.ps1.index)) : realisticGlbJob(({'kind': 'character', 'model': 'realistic', 'name': name, ...who[name]!}, ids, true, 512));
      final json = jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + ByteData.sublistView(glb).getUint32(12, Endian.little)))) as Map;
      for (final id in ids) {
        final x = (json['animations'] as List).firstWhere((a) => a['name'] == id)['extras'] as Map;
        final g = (x['ground'] ?? {}) as Map, v = ((x['rootSpeed'] ?? 0) as num).toDouble(), c = ((x['rootClimb'] ?? 0) as num).toDouble();
        print('$name $id $v ${x["fit"]}');
        final k = ((x['everyday'] as Map)['scale'] as num).toDouble();
        final ground = [_box(0, -0.01, 0, 6, 0.02, 6, 0xFF69737B), ..._furniture(x.cast<String, Object>(), k)];
        final faces = ((x['everyday'] as Map)['faces'] as List? ?? []).cast<Map>();
        final models = <String, GltfModel>{};
        final rec = ui.PictureRecorder(), cv = ui.Canvas(rec);
        const w = 480, h = 270;
        final n = int.parse(e['N'] ?? '20'), fps = double.parse(e['FPS'] ?? '12');
        for (var i = 0; i < n; i++) {
          final t = double.parse(e['T0'] ?? '0') + i / fps, hands = handsAt(glb, id, 0);
          final up = (x['duration'] as num).toDouble();
          var face = 'face_neutral';
          for (final f in faces) if ((f['at'] as num) <= t % up + 1e-6) face = f['face'] as String;
          final m = models['$hands$face'] ??= await loadGltfModel(withFace(withHands(glb, hands), face));
          m.animations[id]!.apply(t % m.animations[id]!.duration);
          final root = Node(position: Vector3.zero(), children: [m.node]);
          updateSkins(root);
          final scene = Scene(sky: 0xFF7C868E, fogNear: 50, fogFar: 90);
          for (final q in ground) scene.root.add(q);
          scene.root.add(root);
          final cam = Camera(yaw: view * math.pi / 180, pitch: double.parse(e['PITCH'] ?? '-0.3'), fov: 20, near: 0.05);
          cam.position = root.position + Vector3(double.parse(e['X'] ?? '0'), double.parse(e['Y'] ?? '0.88'), double.parse(e['Z'] ?? '0')) - cam.forward * (tall / 2 / math.tan(10 * math.pi / 180));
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
