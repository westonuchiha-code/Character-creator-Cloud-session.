import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;

const po = String.fromEnvironment('PO');
int fnv(int h, Iterable<num> xs) {
  for (final x in xs) {
    h = ((h ^ x.hashCode) * 0x100000001b3) & 0x7fffffffffffffff;
  }
  return h;
}

void main() => test('sums', () {
  final out = StringBuffer(), uv = StringBuffer();
  for (final (n, d) in equipBases) {
    for (final b in ['skirt_pleated_mini','under_boxers','jeans_skinny','leggings_plain','pants_jogger_cuffed','baggyPants']) {
      if (!FacetParts.fitting(PartSlot.bottom, d.body).any((p) => p.id == b)) continue;
      for (final p in FacetParts.fitting(PartSlot.shoes, d.body)) {
        for (final k in ['plain','tights_opaque','socks_crew_white','armour_greaves']) {
          final m = FacetModel.build(d.copyWith(bottom: b, shoes: p.id, socks: k).toSpec());
          out.writeln('$n|$b|$k|${p.id}|${[
            for (final MapEntry(key: x, value: q) in m.parts.entries)
              '$x:${fnv(fnv(fnv(fnv(17, q.mesh.positions), q.mesh.indices), q.joints), q.weights)}'
          ].join(' ')}');
          uv.writeln('$n|$b|$k|${p.id}|${[
            for (final MapEntry(key: x, value: q) in m.parts.entries)
              '$x:${fnv(fnv(fnv(17, q.mesh.uvs), q.mesh.normals), q.mesh.colors ?? const [])}'
          ].join(' ')}');
        }
      }
    }
  }
  File(po).writeAsStringSync('$out');
  File('$po.uv').writeAsStringSync('$uv');
}, timeout: const Timeout(Duration(minutes: 30)));
