// An equip set's bare body carries the face pictures asked for, as a
// character's own export does (the Creator's "Faces in .glb").
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

int _images(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return (json['images'] as List).length;
}

void main() {
  test('the bare body has the face set asked for', () {
    int body(FaceSets f) {
      final set = exportEquipSet(junoDesign, faceSets: f);
      final file = (set.index['body']! as Map)['file'] as String;
      return _images(set.files[file]!);
    }

    final model = FacetModel.build(
      bareBodyDesign(
        junoDesign,
        Underclothes.worn(junoDesign) ?? Underclothes.boxerShorts,
      ).toSpec(),
    );
    for (final f in [FaceSets.small, FaceSets.standard]) {
      // (The same pictures as the bare body's own export with that set.)
      expect(
        body(f),
        _images(exportFacetGlb(model, faceSets: f, bareZones: true)),
      );
    }
    expect(body(FaceSets.small), lessThan(body(FaceSets.standard)));
  });
}
