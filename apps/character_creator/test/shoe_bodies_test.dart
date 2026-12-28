// Shoes on every body: the base set's shoes were each measured on one
// body and refused the others ("No highTop for lean"). Every pair fits
// every base, and the high-tops stand round the ankle and are in the
// exported .glb, with trousers and with bare shins. Where a shoe does not
// take the shin (thick legs over small feet) the exported .glb carries the
// shoe marker (EXPORTS.md, Shoe markers).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/shoe_markers.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildLeg, buildShoe;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, expectNoneOnRegular;

/// The high-tops, then the base set's other two.
const _baseShoes = ['highTop', 'platform', 'skate'];

/// The marker block of an exported .glb (null: none).
Map<String, Object?>? _marker(Uint8List glb) =>
    (glbJson(glb)!['extras']! as Map)['shoeMarkers'] as Map<String, Object?>?;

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
        // (A leg wider than the collar: in the file's marker, below.)
        if (legOutOfShoe(base.copyWith(shoes: shoe)).first > shoeClearMm) {
          continue;
        }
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

  test('every shoe on every base takes the shins, or its .glb says it '
      'does not', () async {
    final lines = <String>[];
    for (final (name, base) in equipBases) {
      for (final p in FacetParts.inSlot(PartSlot.shoes)) {
        final d = base.copyWith(
          bottom: 'skirt_pleated_mini',
          socks: 'plain',
          shoes: p.id,
        );
        final why = '${p.id} on $name';
        final model = FacetModel.build(d.toSpec());
        final rig = facetRig(model);
        final glb = exportFacetGlb(
          model,
          clips: [
            for (final m in {for (final (m, _) in shoeMarkerPoses) ?m})
              bakeGlbClip(m, rig),
          ],
          extras: shoeMarkers(d),
          faces: false,
        );
        // How far the legs are out in the file, from its own points and
        // clips: by move (null: standing), mm.
        final file = await loadGltfModel(glb, name: 'file');
        final out = <String?, double>{};
        for (final (move, at) in shoeMarkerPoses) {
          if (move != null) {
            file.animations[move]!.apply(shoePoseTime(move, at));
          }
          updateSkins(file.node);
          for (final f in shoeFeet(file.node, model.spec)) {
            // (No collar round the leg: nothing to stand out of.)
            if (f.lid.isEmpty) {
              expect(['shoe_barefoot', 'shoe_heel_low'], contains(p.id));
              continue;
            }
            final mm = f.outside * 1000;
            if (mm >= (out[move] ?? 0)) out[move] = mm;
          }
        }
        final block = _marker(glb);
        final moves = block?['moves'] as Map? ?? const {};
        for (final MapEntry(key: move, value: mm) in out.entries) {
          final m = move == null ? block : moves[move] as Map?;
          final conflicts = (m?['conflicts'] as List?) ?? const [];
          final at = '$why, ${move ?? 'standing'}: $mm mm';
          final clear = move == null ? shoeClearMm : shoeBentClearMm;
          if (conflicts.isEmpty) {
            // (The file's rounding: under half a mm.)
            expect(mm, lessThanOrEqualTo(clear + 0.5), reason: at);
            continue;
          }
          final c = conflicts.single as Map;
          expect(mm, greaterThan(clear - 0.5), reason: at);
          expect(c['code'], 'shinOutOfShoe', reason: at);
          expect(c['mm'], closeTo(mm, 1), reason: at);
          expect(c['says'], contains('${c['mm']} mm'), reason: at);
          expect(c['level'], (c['mm'] as int) > 10 ? 'red' : 'yellow');
          expect(m!['marker'], c['level'], reason: at);
          lines.add('$at (${c['level']} ${c['mm']})');
        }
        if (block == null) continue;
        expect(block['version'], 'shoe-markers/1', reason: why);
        expect(block['blocks'], isFalse, reason: why);
        expect(block['shoe'], p.id, reason: why);
        expect(block['covered'], isFalse, reason: why);
        // (None without a reason.)
        expect(
          (block['conflicts']! as List).isNotEmpty || moves.isNotEmpty,
          isTrue,
          reason: why,
        );
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('under wide hems the marker is still there, and says it is '
      'hidden', () {
    final base = equipBases.last.$2.copyWith(shoes: 'highTop');
    for (final (bottom, covered) in const [
      ('shorts_skater_baggy', false),
      ('leggings_plain', false),
      ('jeans_skinny', true),
      ('jeans_baggy_wide', true),
      ('overalls_denim_baggy', true),
      ('pants_track_sidestripe', true),
    ]) {
      final block = shoeMarkers(base.copyWith(bottom: bottom))['shoeMarkers'];
      expect(block, isNotNull, reason: bottom);
      final kneel = ((block! as Map)['moves'] as Map)['kneel'] as Map;
      expect((block as Map)['covered'], covered, reason: bottom);
      // (Red as soon as it clearly shows, how far out this body's is.)
      final out = ((block['conflicts'] as List).single as Map)['mm'] as int;
      expect(
        block['marker'],
        out > shoeYellowMm && !covered ? 'red' : 'yellow',
        reason: bottom,
      );
      expect(kneel['marker'], covered ? 'yellow' : 'red', reason: bottom);
    }
  });

  // What a game gets: the creator's own export jobs write it.
  test('the marker is in the files the creator exports', () {
    final thick = equipBases.last.$2.copyWith(shoes: 'highTop');
    final boots = equipBases.last.$2.copyWith(
      shoes: 'shoe_platform_hi_quilted',
    );
    final ps1 = FacetLook.ps1.index;
    for (final d in [thick, boots]) {
      final said = jsonDecode(jsonEncode(shoeMarkers(d)['shoeMarkers']));
      expect(said, isNotNull);
      expect(_marker(facetGlbJob((d.toJson(), ps1))), said);
    }
    final said = jsonDecode(jsonEncode(shoeMarkers(thick)['shoeMarkers']));
    final apart = facetEquipmentJob((
      thick.toJson(),
      ps1,
      FaceSets.standard.toJson(),
      allLoadouts: false,
    ));
    expect(_marker(apart.$1), said);
    // (A character whose shoes take its shins has none: a kid's quilted
    // platforms too, now their shaft bends as the leg in it does.)
    final kid = boDesign.copyWith(shoes: 'shoe_platform_hi_quilted');
    for (final d in [keiDesign, kid]) {
      expect(_marker(facetGlbJob((d.toJson(), ps1))), isNull);
    }
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('the high-tops are in the exported .glb', () async {
    final lost = <String>[];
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
                // (the collar turns on the ankle's own bend joints)
                final joint = skin.joints[skin.jointIndices[v * 4 + k]].name;
                if (skin.weights[v * 4 + k] > 0.3 &&
                    (joint == facetJoints[FJ.footL] ||
                        joint.startsWith('bend_footL_'))) {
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
        if (missing.isNotEmpty) lost.add('$why: shoe points $missing missing');
        expect(glbDesign(bytes)!['shoes'], 'highTop', reason: why);
      }
    }
    expectNoneOnRegular(lost);
  });
}
