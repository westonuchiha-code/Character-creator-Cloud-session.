// The Save menu's .glb export paints the face pictures and solves the
// cloth on several isolates first: its file is the same, byte for byte, as
// doing them one at a time while writing (export gap list: parallel faces,
// cloth exports slow).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (what, design, look) in [
    ('plain', junoDesign, FacetLook.ps1),
    ('plain', junoDesign, FacetLook.clean),
    (
      'long skirt',
      junoDesign.copyWith(bottom: 'skirt_long_flowy'),
      FacetLook.ps1,
    ),
  ]) {
    test(
      '$what, ${look.name}: the export made ahead is the same file',
      () async {
        final d = design.toJson();
        final ahead = await facetGlbExportJob((
          d,
          look.index,
          false,
          FaceSets.standard.toJson(),
          false,
          0,
        ));
        expect(ahead, facetGlbJob((d, look.index)));
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }

  // Colour variants (the Save menu's "Colour variants in .glb"; EXPORTS.md,
  // Colour variants): the same file with other colour sets in it, the
  // same ones every time, the person's skin and eyes kept.
  test('colour variants: in the file, the same every time', () async {
    final d = junoDesign;
    final job = (
      d.toJson(),
      FacetLook.ps1.index,
      false,
      FaceSets.standard.toJson(),
      false,
      2,
    );
    final glb = await facetGlbExportJob(job);
    Map<String, Object?> json(Uint8List g) {
      final len = ByteData.sublistView(g).getUint32(12, Endian.little);
      return jsonDecode(utf8.decode(g.sublist(20, 20 + len)))
          as Map<String, Object?>;
    }

    final j = json(glb);
    final variants = ((j['extras']! as Map)['colourVariants']! as List)
        .cast<Map>();
    expect(variants.length, 3);
    expect(variants.first['name'], d.name);
    final plain = json(facetGlbJob((d.toJson(), FacetLook.ps1.index)));
    // (the file's own colours as without variants: the same materials
    // first, the same clips)
    bool blood(Object? m) => '${(m! as Map)['name']}'.startsWith('blood_');
    // (Its shadow's comes after the variants'.)
    bool shadow(Object? m) => (m! as Map)['name'] == groundShadowMaterial;
    expect((j['materials']! as List).where(shadow), hasLength(1));
    final own = [
      for (final m in plain['materials']! as List)
        if (!blood(m) && !shadow(m)) m,
    ];
    final made = j['materials']! as List;
    expect(made.sublist(0, own.length), own);
    // (After them the variants', and every blood it can be given, each
    // where its `extras.blood` says it is.)
    expect(
      [for (final m in made.where(blood)) (m as Map)['name']],
      [
        for (final m in (plain['materials']! as List).where(blood))
          (m as Map)['name'],
      ],
    );
    final looks = ((j['extras']! as Map)['blood']! as Map)['looks']! as Map;
    expect(looks, isNotEmpty);
    for (final e in looks.entries) {
      final at = (e.value as Map)['material'] as int;
      expect((made[at] as Map)['name'], 'blood_${e.key}');
    }
    expect(
      [for (final a in j['animations']! as List) (a as Map)['name']],
      [for (final a in plain['animations']! as List) (a as Map)['name']],
    );
    for (final v in variants.skip(1)) {
      final vd = CharacterDesign.fromJson(
        (v['design']! as Map).cast<String, Object?>(),
      );
      for (final k in colourVariantKeeps) {
        expect(vd.colors[k], d.colors[k], reason: '${v['name']}: $k kept');
      }
      expect(vd.colors, isNot(d.colors));
    }
    expect(await facetGlbExportJob(job), glb, reason: 'the same every time');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
