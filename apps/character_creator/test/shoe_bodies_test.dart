// Shoes on every body: the base set's shoes were each measured on one
// body and refused the others ("No highTop for lean"). Every pair fits
// every base, and the high-tops stand round the ankle and are in the
// exported .glb, with trousers and with bare shins.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildLeg, buildShoe;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// The high-tops, then the base set's other two.
const _baseShoes = ['highTop', 'platform', 'skate'];

/// Where the leg is wider than the collar: the fattest legs over the
/// smallest feet, both sliders at their ends (the shafts of the boots,
/// mid-tops and hi-tops of the wardrobe are too narrow for it too).
const _legTooWide = {
  ('Extreme sliders, short', 'highTop'),
  ('Extreme sliders, short', 'platform'),
};

/// The left shoe of [s] on its own.
FacetMesh _shoe(FacetSpec s) {
  final b = FacetBuilder(Tex.page.toDouble());
  buildShoe(b, s, 1);
  return b.build();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every pair of shoes fits every base', () {
    for (final (name, base) in equipBases) {
      for (final p in FacetParts.inSlot(PartSlot.shoes)) {
        expect(
          base.copyWith(shoes: p.id).validate(),
          isEmpty,
          reason: '${p.id} on $name',
        );
      }
    }
  });

  test('the body a shoe was measured on wears it as measured', () {
    for (final (d, m) in [
      (junoDesign.copyWith(shoes: 'platform'), juno),
      (keiDesign.copyWith(shoes: 'skate'), kei),
      (boDesign.copyWith(shoes: 'highTop'), bo),
    ]) {
      final s = d.toSpec();
      expect(
        (s.footLen, s.footW, s.soleH, s.shoeH),
        (m.footLen, m.footW, m.soleH, m.shoeH),
        reason: d.shoes,
      );
    }
  });

  test('the collar goes round the ankle: the shin goes down into it', () {
    for (final (name, base) in equipBases) {
      for (final shoe in _baseShoes) {
        if (_legTooWide.contains((name, shoe))) continue;
        final s = base.copyWith(bottom: 'under_boxers', shoes: shoe).toSpec();
        final why = '$shoe on $name';
        expect(s.shoeH, greaterThan(s.ankleY), reason: why);
        expect(s.shoeH, lessThan((s.ankleY + s.kneeY) / 2), reason: why);
        final form = ShoeForm.of(s);
        final b = FacetBuilder(Tex.page.toDouble());
        buildLeg(b, s, 1);
        final p = b.build().mesh.positions;
        var inside = 0;
        for (var i = 0; i < p.length; i += 3) {
          if (p[i + 1] > s.shoeH) continue;
          inside++;
          expect(
            form.inOpening(Vector3(p[i], p[i + 1], p[i + 2])),
            isTrue,
            reason: '$why: a point of the leg is outside the collar',
          );
        }
        expect(inside, greaterThan(5), reason: '$why: the leg reaches in');
      }
    }
  });

  test('the high-tops are in the exported .glb', () async {
    for (final (name, base) in equipBases) {
      for (final bottom in ['jeans_baggy_wide', 'shorts_skater_baggy']) {
        final d = base.copyWith(bottom: bottom, shoes: 'highTop');
        final why = '$name in $bottom';
        final s = d.toSpec();
        final bytes = exportFacetGlbInfo(
          FacetModel.build(s),
          design: d.toJson(),
        ).bytes;
        final back = await loadGltfModel(bytes, name: 'x');
        // Every point of the file on the left foot, by millimetre.
        final onFoot = <(int, int, int)>{};
        (int, int, int) key(Float32List p, int i) => (
          (p[i * 3] * 1000).round(),
          (p[i * 3 + 1] * 1000).round(),
          (p[i * 3 + 2] * 1000).round(),
        );
        void walk(Node n) {
          final skin = n.skin, mesh = n.mesh;
          if (skin != null && mesh != null) {
            for (var v = 0; v < mesh.vertexCount; v++) {
              for (var k = 0; k < 4; k++) {
                if (skin.weights[v * 4 + k] > 0.3 &&
                    skin.joints[skin.jointIndices[v * 4 + k]].name ==
                        facetJoints[FJ.footL]) {
                  onFoot.add(key(mesh.positions, v));
                }
              }
            }
          }
          n.children.forEach(walk);
        }

        walk(back.node);
        final shoe = _shoe(s).mesh;
        expect(shoe.vertexCount, greaterThan(40), reason: why);
        final missing = [
          for (var v = 0; v < shoe.vertexCount; v++)
            if (!onFoot.contains(key(shoe.positions, v))) v,
        ];
        expect(missing, isEmpty, reason: '$why: points of the shoe missing');
        expect(glbDesign(bytes)!['shoes'], 'highTop', reason: why);
      }
    }
  });
}
