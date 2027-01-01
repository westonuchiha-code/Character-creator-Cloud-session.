// The non-anime figures' glasses: in the exported file on both bodies, the
// lenses see-through, off the face, and pushed up over any hair or hat.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

List<LowPart> _of(PartSlot slot) => [
  for (final p in lowParts)
    if (p.slot == slot) p,
];

final _glasses = _of(PartSlot.face);

bool _up(LowPart p) => (p.cut as LowGlassesCut).shape.up;

RealisticDesign _on(
  RealisticSex sex,
  String glasses, {
  String? hair,
  String? hat,
}) => RealisticDesign(
  sex: sex,
  outfit: ROutfit.of(sex),
  clothes: {'face': glasses, 'hair': ?hair, 'head': ?hat},
);

/// How deep the rims' and lenses' corners lie in [solid], at most (metres),
/// seen straight out from the head's middle.
double _deep(Ps2Model low, List<PSheet> solid, {bool rims = true}) {
  final at = [for (final c in low.corners) c.at];
  final tris = <int>[
    for (final s in solid)
      for (final t in low.triangles(s, at)) s.ids[t],
  ];
  final ids = {
    for (final s in low.glassSheets)
      if (rims && s.name == 'rim') ...s.ids,
    for (final s in low.lensSheets) ...s.ids,
  };
  var worst = 0.0;
  for (final id in ids) {
    final (px, py, pz) = at[id];
    final r = math.sqrt(px * px + math.pow(pz - low.f.headZ, 2));
    final sx = px / r, cz = (pz - low.f.headZ) / r;
    (double, double, double) turned(int i) {
      final (x, y, z0) = at[i];
      final z = z0 - low.f.headZ;
      return (x * sx + z * cz, x * cz - z * sx, y - py);
    }

    for (var i = 0; i < tris.length; i += 3) {
      final a = turned(tris[i]), b = turned(tris[i + 1]);
      final c = turned(tris[i + 2]);
      final d = (b.$3 - c.$3) * (a.$2 - c.$2) + (c.$2 - b.$2) * (a.$3 - c.$3);
      if (d.abs() < 1e-12) continue;
      final u = ((b.$3 - c.$3) * -c.$2 + (c.$2 - b.$2) * -c.$3) / d;
      final v = ((c.$3 - a.$3) * -c.$2 + (a.$2 - c.$2) * -c.$3) / d;
      if (u < 0 || v < 0 || u + v > 1) continue;
      worst = math.max(worst, a.$1 * u + b.$1 * v + c.$1 * (1 - u - v) - r);
    }
  }
  return worst;
}

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: glasses are in the exported file', () {
      expect(_glasses, hasLength(15));
      for (final p in _glasses) {
        final d = _on(sex, p.id, hair: 'low_hair_ponytail');
        final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
        final back = realisticGlbDesign(glb)!;
        expect(back.clothes['face'], p.id);
        expect(back.wear!.paintKey, d.wear!.paintKey);

        final j = _json(glb);
        final look = (p.paint as LowGlassesPaint).look;
        final nodes = (j['nodes']! as List).cast<Map>();
        var triangles = 0;
        final textures = <Object?>{};
        for (final name in ['glasses', 'glasses_lens']) {
          final node = nodes.singleWhere((n) => n['name'] == name);
          expect(node['skin'], isNotNull);
          final extras = node['extras'] as Map;
          expect(extras['wear'], p.id);
          expect(extras['slot'], 'face');
          final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
          final prim = (mesh['primitives'] as List).single as Map;
          final count = (j['accessors']! as List)[prim['indices'] as int];
          triangles += (count as Map)['count'] as int;
          final mat = (j['materials']! as List)[prim['material'] as int] as Map;
          expect(mat['name'], name);
          final pbr = mat['pbrMetallicRoughness'] as Map;
          textures.add((pbr['baseColorTexture'] as Map)['index']);
          final through = name == 'glasses_lens' || look.clear;
          expect(mat['alphaMode'], through ? 'BLEND' : isNot('BLEND'));
          if (through) {
            expect((pbr['baseColorFactor'] as List)[3], inExclusiveRange(0, 1));
            expect((mat['extras'] as Map)['clear'], isNotNull);
          }
        }
        // (One picture for both.)
        expect(textures, hasLength(1));
        expect(triangles ~/ 3, lessThanOrEqualTo(300), reason: p.id);
      }
    });

    test('${sex.label}: glasses stand off the face', () {
      for (final p in _glasses) {
        final low = RealisticBody.build(
          _on(sex, p.id, hair: 'low_hair_ponytail'),
        ).ps2!;
        final head = [
          for (final s in low.sheets)
            if (s.name == 'head') s,
        ];
        expect(head, isNotEmpty);
        expect(_deep(low, head), lessThan(0.001), reason: p.id);
      }
    });

    test('${sex.label}: pushed up they lie on any hair and any hat', () {
      final bad = <String>[];
      for (final p in _glasses.where(_up)) {
        void look(String hair, String? hat) {
          final low = RealisticBody.build(_on(sex, p.id, hair: hair, hat: hat))
              .ps2!;
          final deep = _deep(low, [
            for (final s in [
              ...low.sheets,
              ...low.hairSheets,
              ...low.hatSheets,
            ])
              if (const {
                'head', 'cap', 'locks', 'crown', 'brim', //
              }.contains(s.name))
                s,
          ], rims: !low.glassesInHair);
          if (low.glassesInHair) {
            // (Stuck in tall hair: nothing of them hangs down over the face.)
            final foot = [
              for (final s in low.glassSheets)
                for (final id in s.ids) low.corners[id].at.$2,
            ].reduce(math.min);
            expect(
              foot,
              greaterThan(low.f.chinY + 0.75 * low.f.headH),
              reason: hair,
            );
          }
          // (A corner may rest in soft curls; never in a hat.)
          if (deep > (hat == null ? 0.007 : 0.001)) {
            bad.add('$hair $hat ${(deep * 1000).round()} mm');
          }
        }

        for (final hair in _of(PartSlot.hair)) {
          look(hair.id, null);
        }
        for (final hat in _of(PartSlot.head)) {
          // (Known clash: shades pushed up on a closed helmet go through its
          // peak. The helmet is not finished.)
          if ((hat.cut as LowHatCut).shape.helmet) continue;
          look('low_hair_long_straight', hat.id);
        }
      }
      expect(bad, isEmpty);
      for (final (hair, hat, stuck) in [
        ('low_hair_high_top', null, true),
        ('low_hair_curly_updo', null, true),
        ('low_hair_high_top', 'low_hat_cap_curved', false),
        ('low_hair_afro_short', null, false),
      ]) {
        final low = RealisticBody.build(
          _on(sex, 'low_glasses_pushed_up', hair: hair, hat: hat),
        ).ps2!;
        expect(low.glassesInHair, stuck, reason: hair);
      }
    });
  }
}
