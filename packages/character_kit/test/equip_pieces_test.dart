// The garment pieces (EXPORTS.md, Garment pieces): every top, jacket,
// bottom, pair of socks and shoes and every accessory as a piece of its
// own on every body and size, skinned to the character's joints, with
// its own picture, its layer and the bare body's zones it hides.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bare_body_test.dart' show bareBases;

/// What is wrong with [p] as a piece (empty: nothing).
List<String> problems(EquipPiece p) {
  final out = <String>[];
  final m = p.mesh.mesh;
  if (m.triangleCount == 0) out.add('no triangles');
  if (p.texture.length != p.textureWidth * p.textureHeight) {
    out.add('picture size');
  }
  for (final v in m.positions) {
    if (!v.isFinite) {
      out.add('position not finite');
      break;
    }
  }
  for (final v in m.uvs) {
    if (v < -1e-4 || v > 1 + 1e-4) {
      out.add('texture coordinate $v off its picture');
      break;
    }
  }
  for (var i = 0; i < p.mesh.joints.length; i += 4) {
    var sum = 0.0;
    for (var k = 0; k < 4; k++) {
      if (p.mesh.joints[i + k] >= facetJoints.length) {
        out.add('joint ${p.mesh.joints[i + k]} not of the skeleton');
      }
      sum += p.mesh.weights[i + k];
    }
    if ((sum - 1).abs() > 1e-3) {
      out.add('weights add to $sum');
      break;
    }
  }
  for (final z in p.hides) {
    if (!bareZoneNames.contains(z)) out.add('hides unknown zone $z');
  }
  if (p.layer < 0 || p.layer >= pieceLayerGap.length) out.add('layer');
  if (p.mount != 'skin' && p.mount != 'attach') out.add('mount');
  return out;
}

void main() {
  final bases = bareBases();
  const under = {
    'under_bra',
    'under_bare_chest',
    'under_vest',
    'under_briefs',
    'under_boxers',
  };

  test('every top, jacket and bottom on every body and size', () {
    for (final (name, d) in bases) {
      for (final top in FacetParts.fitting(PartSlot.top, d.body)) {
        final worn = d.copyWith(top: top.id);
        final p = equipPiece(worn, pieceTop);
        if (under.contains(top.id)) {
          expect(p, isNull, reason: '${top.id}: the bare body\'s');
          continue;
        }
        expect(p, isNotNull, reason: '${top.id} on $name');
        expect(problems(p!), isEmpty, reason: '${top.id} on $name');
        expect(p.layer, 2);
        // Worn as a jacket, open and zipped up.
        if ((top as TopPart).isOuter) {
          for (final open in [true, false]) {
            final j = equipPiece(
              d.copyWith(outer: top.id, outerOpen: open),
              pieceOuter,
            );
            final why = '${top.id} (open $open) on $name';
            expect(j, isNotNull, reason: why);
            expect(problems(j!), isEmpty, reason: why);
            expect(j.layer, 3);
            // (Open, its front shows what is under it; armour over a top
            // is always closed.)
            if (open && !top.isClear && !top.overTop) {
              expect(j.hides.where(bareTrunkZones.contains), isEmpty);
            }
          }
        }
      }
      for (final bottom in FacetParts.fitting(PartSlot.bottom, d.body)) {
        final p = equipPiece(d.copyWith(bottom: bottom.id), pieceBottoms);
        if (under.contains(bottom.id)) {
          expect(p, isNull);
          continue;
        }
        expect(p, isNotNull, reason: '${bottom.id} on $name');
        expect(problems(p!), isEmpty, reason: '${bottom.id} on $name');
        expect(p.layer, 1);
      }
    }
  });

  test('every pair of shoes and socks on every body and size', () {
    for (final (name, d) in bases) {
      for (final shoe in FacetParts.fitting(PartSlot.shoes, d.body)) {
        final p = equipPiece(d.copyWith(shoes: shoe.id), pieceFeet);
        if (shoe.id == barefootId) {
          expect(p, isNull);
          continue;
        }
        expect(p, isNotNull, reason: '${shoe.id} on $name');
        expect(problems(p!), isEmpty, reason: '${shoe.id} on $name');
        expect(p.hides, containsAll(['footL', 'footR']));
      }
      for (final sock in FacetParts.fitting(PartSlot.socks, d.body)) {
        final worn = d.copyWith(socks: sock.id, bottom: 'under_boxers');
        final p = equipPiece(worn, pieceSocks);
        if (sock.id == 'plain') {
          expect(p, isNull, reason: 'as the bottom wears them');
          continue;
        }
        // (Short socks can be all inside the shoe on a body with
        // its sliders at their ends: nothing to show, no piece.)
        if (p == null && !name.contains('default')) continue;
        expect(p, isNotNull, reason: '${sock.id} on $name');
        expect(problems(p!), isEmpty, reason: '${sock.id} on $name');
        // (Greaves go over the bottoms.)
        expect(p.layer, (sock as SockPart).overBottoms ? 2 : 0);
      }
    }
  });

  test('every accessory on every body, and the extremes', () {
    final some = [
      for (final (name, d) in bases)
        if (!name.contains('small') && !name.contains('big')) (name, d),
    ];
    for (final (name, d) in some) {
      for (final slot in pieceAccessorySlots) {
        for (final a in FacetParts.fitting(slot, d.body)) {
          final worn = d.copyWith(accessories: {...d.accessories, slot: a.id});
          // (The necklaces' part stands for the design's list of them: the
          // cast wears those.)
          if (worn.validate().isNotEmpty || a.id == necklacesPartId) continue;
          final p = equipPiece(worn, slot.name);
          final why = '${a.id} on $name';
          expect(p, isNotNull, reason: why);
          expect(problems(p!), isEmpty, reason: why);
          expect(p.layer, 4);
          expect(p.hides, isEmpty);
          expect(p.depthBias, greaterThan(0));
        }
      }
    }
  });

  test('what clothes hide', () {
    final d = keiDesign;
    final jeans = equipPiece(
      d.copyWith(bottom: 'jeans_skinny', shoes: 'shoe_skate_mid'),
      pieceBottoms,
    )!;
    expect(
      jeans.hides,
      containsAll(['hips', 'thighL', 'thighR', 'shinTopL', 'shinTopR']),
    );
    final shorts = equipPiece(d.copyWith(bottom: 'shorts_bike'), pieceBottoms)!;
    expect(shorts.hides, containsAll(['thighL', 'thighR']));
    expect(shorts.hides, isNot(contains('shinBottomL')));
    final knit = equipPiece(d.copyWith(top: 'knit_crewneck_chunky'), pieceTop)!;
    expect(knit.hides, containsAll(['chest', 'belly', 'foreArmL', 'foreArmR']));
    final crop = equipPiece(d.copyWith(top: 'top_crop_tank'), pieceTop)!;
    expect(crop.hides, contains('chest'));
    expect(crop.hides, isNot(contains('belly')));
    expect(crop.hides, isNot(contains('upperArmTopL')));
  });

  test('the tricky ones: see-through jackets, hem ends, hats, plates', () {
    for (final (name, d) in bases) {
      // A see-through jacket: its plastic first, then its trim; it
      // hides nothing, worn as the top or over one, open or zipped.
      for (final (slot, worn) in [
        (pieceTop, d.copyWith(top: 'jacket_clear_vinyl')),
        for (final open in [true, false])
          (
            pieceOuter,
            d.copyWith(outer: 'jacket_clear_vinyl', outerOpen: open),
          ),
      ]) {
        final p = equipPiece(worn, slot)!;
        final why = 'clear $slot ${worn.outerOpen} on $name';
        expect(problems(p), isEmpty, reason: why);
        expect(p.clearTriangles, greaterThan(0), reason: why);
        expect(
          p.clearTriangles,
          lessThan(p.mesh.mesh.triangleCount),
          reason: why,
        );
        expect(p.hides, isEmpty, reason: why);
      }
      // Trousers in each end; tucked in, they stop inside the boot.
      final jeans = d.copyWith(bottom: 'jeans_flared');
      final lows = <String, double>{};
      for (final end in pieceHemEnds) {
        final p = equipPiece(jeans, pieceBottoms, hem: end)!;
        expect(problems(p), isEmpty, reason: '$end on $name');
        expect(p.hem, end);
        var low = double.infinity;
        for (var i = 1; i < p.mesh.mesh.positions.length; i += 3) {
          low = low < p.mesh.mesh.positions[i] ? low : p.mesh.mesh.positions[i];
        }
        lows[end] = low;
      }
      expect(lows[hemInside], greaterThan(lows[hemOver]! + 0.01), reason: name);
      expect(lows[hemInside], greaterThan(lows[hemBare]! + 0.01), reason: name);
      // A hat that presses the hair brings the hair as it is under it.
      final hat = d.copyWith(
        accessories: {...d.accessories, PartSlot.head: 'hat_fedora_band'},
      );
      final h = equipPiece(hat, PartSlot.head.name)!;
      expect(h.hair, isNotNull, reason: name);
      expect(problems(h.hair!), isEmpty, reason: name);
      // Bottoms take the underpants' zones whole: none shows round them.
      final shorts = equipPiece(
        d.copyWith(bottom: 'shorts_bike'),
        pieceBottoms,
      )!;
      expect(
        shorts.hides,
        containsAll(['belly', 'hips', 'thighL', 'thighR']),
        reason: name,
      );
    }
    // Each shoe takes one end, on every body.
    for (final (id, end) in const [
      ('shoe_work_boot_timber', hemInside),
      ('shoe_platform_hi_quilted', hemInside),
      ('shoe_skate_mid', hemInside),
      ('shoe_sneaker_white_chunky', hemOver),
      ('shoe_heel_low', hemOver),
      ('highTop', hemInside),
      ('platform', hemOver),
      ('skate', hemOver),
      (barefootId, hemBare),
    ]) {
      for (final (name, d) in bases) {
        expect(
          shoeHemEnd(d.copyWith(shoes: id).toSpec()),
          end,
          reason: '$id on $name',
        );
      }
      final p = equipPiece(keiDesign.copyWith(shoes: id), pieceFeet);
      if (id != barefootId) expect(p!.hem, end);
    }
    // A top's hems have their dark undersides, as the creator's.
    var plated = 0;
    for (final top in FacetParts.fitting(PartSlot.top, keiDesign.body)) {
      final d = keiDesign.copyWith(top: top.id);
      final p = equipPiece(d, pieceTop);
      if (p == null || (top as TopPart).isClear) continue;
      final shade = FacetModel.build(d.toSpec(), FacetLook.ps1).parts['shade'];
      expect(p.shadeTriangles, shade?.mesh.triangleCount ?? 0, reason: top.id);
      if (p.shadeTriangles > 0) plated++;
    }
    expect(plated, greaterThan(0));
  });

  test('the cast dressed in pieces', () {
    for (final d in castDesigns) {
      final pieces = equipPieces(d);
      final slots = [for (final p in pieces) p.slot];
      expect(slots.toSet().length, slots.length, reason: d.name);
      for (final p in pieces) {
        expect(problems(p), isEmpty, reason: '${d.name} ${p.slot}');
      }
      expect(slots.contains(pieceFeet), d.shoes != barefootId);
    }
  });
}
