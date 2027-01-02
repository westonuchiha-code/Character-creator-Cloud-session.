import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/realistic/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

// DIR, HAIRS=who/id[/AARRGGBB[/picture.png]],... VIEWS, SIZE
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    const dir = String.fromEnvironment('DIR');
    const hairs = String.fromEnvironment('HAIRS');
    const views = String.fromEnvironment('VIEWS', defaultValue: 'fqs');
    const size = int.fromEnvironment('SIZE', defaultValue: 400);
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    for (final hair in hairs.split(',')) {
      final p = hair.split('|');
      final who = p[0], id = 'low_hair_${p[1]}';
      final j = (jsonDecode(File('$dir/../../hair3/$who.json').readAsStringSync()) as Map).cast<String, Object?>();
      j['hair'] = id;
      j['colors'] = {'hair': int.parse(p.length > 2 && p[2] != '' ? p[2] : 'FFB4B4B6', radix: 16)};
      LowHairPictures.put(id, p.length > 3 ? File(p[3]).readAsBytesSync() : null);
      final tag = p.length > 4 ? p[4] : '${who}_${p[1]}';
      final glb = realisticGlbJob((j, const ['idle'], false, views.contains('g') ? 512 : 1024));
      final bd = ByteData.sublistView(glb);
      final len = bd.getUint32(12, Endian.little);
      final g = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
      final out = StringBuffer();
      for (final m in g['meshes'] as List) {
        for (final q in m['primitives'] as List) {
          if (m['name'] != 'hair') continue;
          out.write('${((g['accessors'] as List)[q['indices'] as int]['count'] as int) ~/ 3}');
        }
      }
      File('$dir/$tag.tris').writeAsStringSync(out.toString());
      File('$dir/$tag.glb').writeAsBytesSync(glb);
      final man = who == 'man';
      final model0Ears = FacetParts.lowIn(PartSlot.hair).firstWhere((q) => q.id == id).id.contains(RegExp('pixie|short_top|buzz'));
      final long = p[1].contains('long');
      final hy = (man ? 1.655 : 1.55) - (long ? 0.09 : 0), tall = long ? 0.54 : 0.35;
      for (final (s, w, h, y, t, yaw) in [('f', size, size, hy, tall, 0.0), ('q', size, size, hy, tall, 0.7), ('s', size, size, hy, tall, 1.57), ('b', size, size, hy, tall, 3.14), ('g', 200, 340, 0.9, 1.95, 0.45), ('c', size, size, hy + 0.075, 0.15, 0.3), ('n', size, size, hy - (long ? 0.2 : model0Ears ? 0.04 : 0.1), long ? 0.3 : 0.17, 2.8)]) {
        if (!views.contains(s)) continue;
        final m = await loadGltfModel(glb, name: 'x');
        m.animations['idle']?.apply(0.2);
        const fov = 9.0;
        final cam = Camera(yaw: yaw, pitch: 0.0, fov: fov, near: 0.5);
        cam.position = Vector3(0, y, 0) - cam.forward * (t / 2 / math.tan(fov / 2 * math.pi / 180));
        final img = await r.renderImage(Scene(sky: 0xFF8E939C, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
        File('$dir/${tag}_$s.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        r.clearCache();
      }
      // Its layout, for the flat picture.
      final sex = man ? RealisticSex.male : RealisticSex.female;
      final model = Ps2Model.of(sex, ROutfit.values[1], null, LowWear.of(ROutfit.values[1], sex, {'hair': id}));
      final base = model.hairSheets.first;
      File('$dir/$tag.json').writeAsStringSync(jsonEncode({
        'cols': base.cols, 'uv': [for (final (u, v) in base.uv!) [u, v]], 'open': model.hair.shape!.plain!.open, 'cut': model.hair.shape!.plain!.cut,
        'strips': [for (final t in model.hair.shape!.plain!.strips) [t.slot, t.label, t.both]],
        'label': model.hair.shape!.plain!.label,
        'rows': base.rows, 'columns': [for (final (az, inHead) in model.hairColumns) [az, inHead]], 'gap': model.hair.shape!.plain!.block?.gap, 'crown': model.hair.shape!.plain!.rootFront == null,
      }));
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
