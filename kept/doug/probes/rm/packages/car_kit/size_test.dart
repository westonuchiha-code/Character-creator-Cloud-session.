import 'dart:convert';
import 'dart:typed_data';
import 'package:car_kit/car_kit.dart';
import '../../test/export_designs.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  for (final b in carBodies) {
    for (final kit in [false, true]) for (final dmg in [false, true]) test('${b.id} $kit $dmg', () {
      final glb = exportCarGlb(buildCarModel(kit ? kittedCar(b.id) : plainCar(b.id)), damage: dmg);
      final d = ByteData.sublistView(glb);
      final jl = d.getUint32(12, Endian.little);
      final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + jl))) as Map;
      final bin = 20 + jl + 8;
      final acc = j['accessors'] as List, views = j['bufferViews'] as List;
      var data = 0, json = 0, n = 0;
      final seen = <String>{}; var uniq = 0;
      final use = <int>{}, accs = <int>{};
      for (final m in (j['meshes'] as List).cast<Map>()) {
        if (!(m['name'] as String).endsWith('.halo')) continue;
        n++;
        json += jsonEncode(m).length;
        final p = (m['primitives'] as List).first as Map;
        for (final a in [...(p['attributes'] as Map).values, p['indices']]) {
          final ac = acc[a as int] as Map; final v = views[ac['bufferView'] as int] as Map;
          if (!accs.add(a)) continue;
          json += jsonEncode(ac).length + jsonEncode(v).length + 2;
          if (!use.add(ac['bufferView'] as int)) continue;
          final o = bin + ((v['byteOffset'] ?? 0) as int), l = v['byteLength'] as int;
          data += l;
          if (seen.add(base64.encode(glb.sublist(o, o + l)))) uniq += l;
        }
      }
      for (final nd in (j['nodes'] as List).cast<Map>()) {
        if ('${nd['name']}'.endsWith('.halo')) json += jsonEncode(nd).length + 1;
        if ((nd['extras'] as Map?)?['haloNode'] != null) json += 40;
      }
      final game = jsonEncode((j['extras'] as Map)).split('haloNode').length;
      print('${b.id} ${kit ? 'kitted' : 'plain'} ${dmg ? 'stages' : 'good'} total ${glb.length} halos $n data $data unique $uniq json ~$json gameRefs $game without ~${glb.length - data - json}');
    });
  }
}
