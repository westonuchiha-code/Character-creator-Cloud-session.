// The non-anime (low-poly) figures' own clothes: worn through the base
// set's slots, colours and registry, on both bodies, and all of it in
// the exported file.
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

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  test('the two creators share slots and registry, never the clothes', () {
    for (final slot in PartSlot.values) {
      expect(FacetParts.inSlot(slot).whereType<LowPart>(), isEmpty);
    }
    for (final p in lowParts) {
      expect(FacetParts.lowPart(p.slot, p.id), same(p));
      expect(LowWear.slots, contains(p.slot));
      expect(p.fits, {for (final s in RealisticSex.values) s.name});
      expect(ColorChannel.all, containsAll(p.channels));
      for (final w in p.colorways) {
        expect(p.channels, containsAll(w.colors.keys), reason: w.name);
      }
    }
    // Every ready-made outfit is made of parts there are.
    for (final o in ROutfit.values) {
      for (final e in lowOutfits[o]!.entries) {
        final slot = PartSlot.values.byName(e.key);
        expect(FacetParts.lowPart(slot, e.value), isNotNull, reason: e.value);
      }
    }
  });

  for (final sex in RealisticSex.values) {
    test('${sex.label}: every part goes on, alone and mixed, in budget', () {
      for (final o in ROutfit.values) {
        for (final p in lowParts) {
          final d = RealisticDesign(
            sex: sex,
            outfit: o,
            clothes: {p.slot.name: p.id},
          );
          expect(d.wear!.at(p.slot), same(p));
          final m = RealisticBody.build(d).ps2!;
          expect(
            m.triangleCount,
            inInclusiveRange(1500, 3000),
            reason: '${o.name} with ${p.id}',
          );
          for (final c in m.corners) {
            final sum = c.weight.values.fold(0.0, (a, b) => a + b);
            expect(sum, closeTo(1, 1e-6), reason: p.id);
          }
        }
      }
    });

    test('${sex.label}: each outfit is in its exported file', () {
      for (final o in ROutfit.values) {
        final d = RealisticDesign(
          sex: sex,
          outfit: o,
          clothes: const {'neck': 'low_neck_two_chains'},
          colors: const {
            ColorChannel.top: 0xFF9BD12E,
            ColorChannel.bottom: 0xFF5C3F92,
          },
        );
        final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
        final back = realisticGlbDesign(glb)!;
        expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
        expect(back.wear!.paintKey, d.wear!.paintKey);
        final extras = _json(glb)['extras']! as Map;
        final clothes = (extras['clothes'] as List).cast<Map>();
        expect(
          {for (final c in clothes) c['slot']: c['id']},
          {...lowOutfits[o]!, 'neck': 'low_neck_two_chains'},
        );
        for (final c in clothes) {
          final p = FacetParts.lowPart(
            PartSlot.values.byName(c['slot'] as String),
            c['id'] as String,
          )!;
          expect(c['colors'], {
            for (final ch in p.channels) ch: _hex(d.colors[ch] ?? p.own[ch]!),
          });
        }
      }
    });
  }

  test('every colour of every part shows in the picture', () {
    for (final p in lowParts) {
      final base = RealisticDesign(
        outfit: ROutfit.stripedTee,
        // (A bottom's button and cord are seen under a cropped top.)
        clothes: {
          if (p.slot == PartSlot.bottom) 'top': 'low_tank_crop',
          p.slot.name: p.id,
        },
      );
      Uint8List painted(RealisticDesign d) =>
          Ps2Picture.of(RealisticBody.build(d).ps2!, d.face, size: 128).rgba;
      final own = Uint8List.fromList(painted(base));
      for (final ch in p.channels) {
        final other = painted(base.copyWith(colors: {ch: 0xFF00FF40}));
        expect(other, isNot(equals(own)), reason: '${p.id} $ch');
      }
    }
  });

  test('a slot can be bared, an unknown part leaves the outfit\'s own', () {
    final d = RealisticDesign(
      outfit: ROutfit.stripedTee,
      clothes: const {
        'neck': LowWear.bare,
        'top': LowWear.bare,
        'shoes': 'from_a_later_version',
      },
    );
    expect(d.wear!.at(PartSlot.neck), isNull);
    expect(d.wear!.top.id, 'low_tee_layered');
    expect(d.wear!.shoes.id, 'low_shoe_canvas');
    final back = RealisticDesign.fromJson(
      jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>,
    );
    expect(back.wear!.key, d.wear!.key);
  });

  test('files saved before there were parts load as they were', () {
    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.fromJson({
        'kind': 'character',
        'version': 2,
        'model': 'realistic',
        'name': 'Old',
        'body': sex.name,
        'outfit': ROutfit.of(sex).name,
      });
      expect(d.clothes, isEmpty);
      expect(d.wear!.key, LowWear.of(ROutfit.of(sex)).key);
      expect(d.toJson().keys, isNot(contains('colors')));
    }
  });
}
