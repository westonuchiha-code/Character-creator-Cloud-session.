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
  final out = StringBuffer();
  for (final (n, d) in equipBases) {
    for (final b in ['skirt_pleated_mini','under_boxers','jeans_skinny','leggings_plain','pants_jogger_cuffed','baggyPants']) {
      if (!FacetParts.fitting(PartSlot.bottom, d.body).any((p) => p.id == b)) continue;
      for (final p in FacetParts.fitting(PartSlot.shoes, d.body)) {
        for (final k in ['plain','tights_opaque','socks_crew_white','armour_greaves']) {
          final w = d.copyWith(bottom: b, shoes: p.id, socks: k);
          for (final (slot, hem) in [('bottoms', null), for (final h in pieceHemEnds) ('bottoms', h), ('socks', null)]) {
            final q = equipPiece(w, slot, hem: hem);
            if (q == null) continue;
            var h = 17;
            final m = q.mesh;
            h = fnv(fnv(fnv(fnv(fnv(h, m.mesh.positions), m.mesh.indices), m.mesh.uvs), m.joints), m.weights);
            out.writeln('$n|$b|$k|${p.id}|$slot|$hem|$h ${m.mesh.triangleCount} ${q.hides}');
          }
        }
      }
    }
  }
  File(po).writeAsStringSync('$out');
}, timeout: const Timeout(Duration(minutes: 60)));
