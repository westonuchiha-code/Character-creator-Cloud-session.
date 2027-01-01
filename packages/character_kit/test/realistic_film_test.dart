// Clear clothes on the non-anime figures (`LowBeneath`, clear skirts): the
// see-through layer read back from the exported file, on both bodies: a
// piece of its own, blended, with its numbers for a game, and never bare
// skin under it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

RealisticDesign _on(RealisticSex sex, Map<String, String> clothes) =>
    RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: clothes);

void main() {
  final films = <String>{};
  for (final sex in RealisticSex.values) {
    test('${sex.label}: the clear layer is in the file, blended', () {
      for (final p in lowParts) {
        if (p.slot != PartSlot.top && p.slot != PartSlot.bottom) continue;
        final (skirt, through) = switch (p.paint) {
          LowSkirtPaint(clear: true) => (true, true),
          LowTopPaint(:final look) => (false, look?.beneath != null),
          LowBottomPaint(:final clear) => (false, clear),
          _ => (false, false),
        };
        if (!through) continue;
        final d = _on(sex, {p.slot.name: p.id});
        if (!skirt) expect(RealisticBody.build(d).film, isNotNull);
        films.add(p.id);
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final j = _json(glb);
        final node = (j['nodes']! as List).cast<Map>().singleWhere(
          (n) =>
              (n['extras'] as Map?)?['wear'] == p.id &&
              (skirt || (n['extras'] as Map)['clear'] == true),
          orElse: () => fail('${p.id}: no layer'),
        );
        expect(node['skin'], isNotNull, reason: p.id);
        expect((node['extras'] as Map)['slot'], p.slot.name, reason: p.id);
        final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        expect(mat['alphaMode'], 'BLEND', reason: p.id);
        expect(
          (mat['extras'] as Map)['clear'],
          containsPair('kind', 'plastic'),
        );
        final tris =
            ((j['accessors']! as List)[prim['indices'] as int] as Map)['count']
                as int;
        expect(tris ~/ 3, inInclusiveRange(20, 900), reason: p.id);
        // The design comes back as it was.
        expect(realisticGlbDesign(glb)!.clothes[p.slot.name], p.id);
      }
      expect(films, containsAll(['low_clear_tee', 'low_clear_mac']));
      expect(films, contains('low_clear_skirt'));
    });
  }
}
