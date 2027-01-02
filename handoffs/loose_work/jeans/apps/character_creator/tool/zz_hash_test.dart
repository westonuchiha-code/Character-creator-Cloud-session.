import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../packages/character_kit/test/shown_bodies.dart';

// OUT: file of "name picture-hash mesh-hash" lines.
void main() {
  test('x', () {
    const out = String.fromEnvironment('OUT');
    for (final (name, who, bottom, colors, extra) in <(String, String, String, Map<String, int>, Map<String, Object?>)>[
      ('flared_f', 'female', 'low_jeans_flared', {}, {}),
      ('flared_m', 'male', 'low_jeans_flared', {}, {}),
      ('flared_dark', 'female', 'low_jeans_flared', {'bottom': 0xFF1E2A44}, {}),
      ('flared_light', 'female', 'low_jeans_flared', {'bottom': 0xFFA9C4E0}, {}),
      ('flared_red', 'female', 'low_jeans_flared', {'bottom': 0xFF8A2F2A}, {}),
      ('flared_hoodie', 'female', 'low_jeans_flared', {}, {'top': 'low_hoodie_raglan'}),
      ('relaxed_f', 'female', 'low_jeans_relaxed', {}, {}),
      ('relaxed_m', 'male', 'low_jeans_relaxed', {}, {}),
      ('bootcut_f', 'female', 'low_jeans_bootcut', {}, {}),
      ('baggy_m', 'male', 'low_jeans_baggy_cuffed', {}, {}),
      ('track_f', 'female', 'low_track_striped', {}, {}),
      ('pleated_m', 'male', 'low_trousers_pleated', {}, {}),
      ('default_f', 'female', '', {}, {}),
      ('default_m', 'male', '', {}, {}),
    ]) {
      final j = <String, Object?>{
        'kind': 'character', 'version': 2, 'model': 'realistic', 'name': 'x',
        'body': who, 'outfit': who == 'female' ? 'cropTank' : 'hoodie',
        'face': {'head': 0, 'age': 0.2}, 'hair': 'none', 'head': 'none',
        'top': 'low_tank_ribbed', if (bottom != '') 'bottom': bottom,
        'shoes': 'low_shoe_canvas',
        ...shownBodies[who == 'female' ? RealisticSex.female : RealisticSex.male]!,
        'colors': colors, 'pictures': {'bottom': const bool.fromEnvironment('OLD') ? 'plain' : 'finer_denim'}, ...extra,
      };
      final glb = realisticGlbJob((j, const [], false, 1024));
      final bd = ByteData.sublistView(glb);
      final len = bd.getUint32(12, Endian.little);
      final g = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
      final bin = 20 + len + 8;
      List<int> view(int i) {
        final v = (g['bufferViews'] as List)[i] as Map;
        final o = bin + ((v['byteOffset'] ?? 0) as int);
        return glb.sublist(o, o + (v['byteLength'] as int));
      }
      File('$out/$name.png').writeAsBytesSync(view(((g['images'] as List)[0] as Map)['bufferView'] as int));
      final all = <int>[];
      for (final m in g['meshes'] as List) {
        for (final q in m['primitives'] as List) {
          for (final a in [...(q['attributes'] as Map).values, q['indices']]) {
            all.addAll(view(((g['accessors'] as List)[a as int] as Map)['bufferView'] as int));
          }
        }
      }
      File('$out/$name.mesh').writeAsBytesSync(all);
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
