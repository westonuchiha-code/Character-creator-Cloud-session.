import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
Map<String, int> clips(Uint8List g) {
  final d = ByteData.sublistView(g); final n = d.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(g.sublist(20, 20 + n))) as Map; final bin = 20 + n + 8;
  final acc = j['accessors'] as List, bv = j['bufferViews'] as List;
  int data(int a) { final x = acc[a] as Map, v = bv[x['bufferView'] as int] as Map;
    final ct = x['componentType'] as int; final n = switch (x['type']) {'SCALAR' => 1, 'VEC3' => 3, _ => 4};
    final at = bin + ((v['byteOffset'] ?? 0) as int) + ((x['byteOffset'] ?? 0) as int);
    if (ct != 5126 && ct != 5122) throw 'type $ct';
    var h = 7; for (var i = 0; i < n * (x['count'] as int); i++) { h = (h * 31 + (ct == 5126 ? (d.getFloat32(at + i * 4, Endian.little) * 20000).round() : d.getInt16(at + i * 2, Endian.little))) & 0xFFFFFFFFFFFF; } return h; }
  return {for (final a in (j['animations'] ?? []) as List) a['name'] as String: () {
    final rows = [for (final c in a['channels'] as List) () { final s = a['samplers'][c['sampler']] as Map;
      return '${j['nodes'][c['target']['node']]['name']}/${c['target']['path']}:${data(s['output'] as int)}'; }()]..sort();
    var h = 7; for (final c in '${rows.join()}${jsonEncode(a['extras']?['hands'])}'.codeUnits) { h = (h * 31 + c) & 0xFFFFFFFFFFFF; } return h; }()};
}
void main() { test('c', () async {
  final ids = [for (final m in moves) m.id]; final out = <String, Map>{};
  for (final (n, d) in [('man', {'body': 'male', 'outfit': 'hoodie', 'top': 'low_jacket_denim', 'bottom': 'low_jeans_straight'}), ('woman', {'body': 'female', 'outfit': 'cropTank'})]) {
    out[n] = clips(realisticGlbJob(({'kind': 'character', 'model': 'realistic', 'name': 'x', ...d}, ids, false, 64)));
  }
  out['kei'] = clips(facetGlbAllMovesJob((keiDesign.toJson(), 0)));
  File(Platform.environment['CLIPS']!).writeAsStringSync(jsonEncode(out));
}, timeout: const Timeout(Duration(minutes: 40))); }
