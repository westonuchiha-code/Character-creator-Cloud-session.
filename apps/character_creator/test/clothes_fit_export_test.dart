// A garment that doesn't suit every move says so where it is chosen and in
// the exported .glb (EXPORTS.md, Fit markers: Clothes), read back from the
// file a game gets.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/tabs_wear.dart' show garmentFitRow;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _extras(Uint8List g) {
  final len = ByteData.sublistView(g).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(g.sublist(20, 20 + len))) as Map;
  return (json['extras'] as Map).cast();
}

Map<String, Object?>? _clothes(Map<String, Object?> extras) =>
    ((extras['fitMarkers'] as Map?)?['clothes'] as Map?)?.cast();

void main() {
  const moves = ['idle', 'kickFront', 'lie', 'poseArmOnHead'];
  Map<String, Object?> made(RealisticSex sex, Map<String, String> on) =>
      _extras(
        realisticGlbJob((
          RealisticDesign(
            sex: sex,
            outfit: ROutfit.of(sex),
            clothes: {
              'top': 'low_tank_crop',
              'bottom': 'low_jeans_skinny',
              'waist': LowWear.bare,
              'head': LowWear.bare,
              'face': LowWear.bare,
              ...on,
            },
          ).toJson(),
          moves,
          true,
          128,
        )),
      );

  void block(Map<String, Object?> b) {
    expect(b['profile'], 'clothes');
    expect(b['version'], 'fit-profile/1');
    expect(b['blocks'], false);
    expect(b['cutoffs'], {'yellowClipMm': 25, 'redClipMm': 60});
  }

  for (final sex in RealisticSex.values) {
    for (final id in longGarments.keys.where((k) => k.startsWith('low_'))) {
      test('${sex.label}: $id has its label in the file', () {
        final b = _clothes(made(sex, {'bottom': id}))!;
        block(b);
        final g = (b['garments'] as Map)['bottom'] as Map;
        expect(g['id'], id);
        expect(g['label'], 'longSkirt');
        // (Every move it is not made for, in this file or not.)
        expect(g['notCompatibleWith'], clothesNotFor(id, sex.name));
        expect(g['notCompatibleWith'], isNotEmpty);
        expect(b['marker'], 'red');
        for (final c in (g['clips'] as Map).entries) {
          expect(moves, contains(c.key));
          for (final f in (c.value as Map)['conflicts'] as List) {
            expect(clothesFitCodes, contains((f as Map)['code']));
            expect(f['says'], contains('${f['mm']} mm'));
          }
        }
        expect(g['clips'], isNot(contains('idle')));
      });
    }

    test('${sex.label}: a bag and a hat say their moves too', () {
      final b = _clothes(
        made(sex, {'waist': 'low_waist_satchel', 'head': 'low_hat_taco'}),
      )!;
      block(b);
      final g = b['garments'] as Map;
      expect(g.keys, {'waist', 'head'});
      final bag = g['waist'] as Map;
      expect(bag, isNot(contains('label')));
      expect(bag['notCompatibleWith'], contains('lie'));
      expect(((bag['clips'] as Map)['lie'] as Map)['marker'], 'red');
      expect((g['head'] as Map)['notCompatibleWith'], contains(moves.last));
    });

    test('${sex.label}: clothes that suit every move say nothing', () {
      expect(_clothes(made(sex, {'waist': 'low_belt_western'})), isNull);
    });
  }

  test('an anime character in a long skirt has its label in the file', () {
    CharacterDesign wearing(String id) =>
        facetBaseDesigns.first.copyWith(bottom: id);
    Map<String, Object?> file(CharacterDesign d) => _extras(
      exportFacetGlb(
        FacetModel.build(d.toSpec(), FacetLook.ps1),
        design: d.toJson(),
      ),
    );
    final b = _clothes(file(wearing('skirt_long_flowy')))!;
    block(b);
    final g = (b['garments'] as Map)['bottom'] as Map;
    expect(g['label'], 'longSkirt');
    expect(g['notCompatibleWith'], clothesNotFor('skirt_long_flowy', 'anime'));
    expect(_clothes(file(wearing('skirt_pleated_mini'))), isNull);
  });

  test('glasses pushed up before a wide brim say so', () {
    final up = [
      for (final p in lowParts)
        if (p.slot == PartSlot.face && (p.cut as LowGlassesCut).shape.up) p,
    ];
    final ids = {for (final p in lowParts) p.id};
    expect(ids, containsAll(glassesUpNotWith));
    final hat = lowParts.firstWhere((p) => p.id == 'low_hat_tricorn');
    expect(up, isNotEmpty);
    for (final p in up) {
      expect(clothesNotWith(p, [p, hat]), [hat], reason: p.id);
      expect(clothesNotWithNote(p, [p, hat]), contains(hat.label));
      expect(clothesNotWithNote(p, [p]), isNull);
      final b = _clothes(
        made(RealisticSex.female, {'face': p.id, 'head': hat.id}),
      )!;
      block(b);
      expect(((b['garments'] as Map)['face'] as Map)['notWith'], [hat.id]);
    }
  });

  test('the creator writes the label under what is worn', () {
    final full = lowParts.firstWhere((p) => p.id == 'low_skirt_full');
    final row = garmentFitRow(full, 'female')!;
    expect(row.warn, isTrue);
    expect(row.label, startsWith('LONG SKIRT'));
    expect(row.label, contains('kick front'));
    expect(
      garmentFitRow(FacetParts.bottom('skirt_long_flowy'), 'anime')!.label,
      startsWith('LONG SKIRT'),
    );
    final belt = lowParts.firstWhere((p) => p.id == 'low_belt_western');
    expect(garmentFitRow(belt, 'female'), isNull);
    expect(garmentFitRow(null, 'female'), isNull);
  });
}
