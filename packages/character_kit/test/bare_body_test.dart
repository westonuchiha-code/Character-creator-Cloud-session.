// The bare body a game dresses (EXPORTS.md, Bare body): underclothes and
// bare feet on every body and size, the skin cut into named zones that
// together are exactly the body, the skin painted as the midriff is, and
// the coat's swaying bones always in the file.
import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/wardrobe/underclothes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every body at small, its own and big size, and two characters with
/// every slider at its end.
List<(String, CharacterDesign)> bareBases() {
  final out = <(String, CharacterDesign)>[];
  for (final base in facetBaseDesigns) {
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('default', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ]) {
      out.add(('${base.body} $size', base.copyWith(proportions: p)));
    }
  }
  const most = Proportions(
    height: Proportions.max,
    head: Proportions.min,
    legs: Proportions.max,
    shoulders: Proportions.max,
    build: Proportions.min,
  );
  const least = Proportions(
    height: Proportions.min,
    head: Proportions.max,
    legs: Proportions.min,
    shoulders: Proportions.min,
    build: Proportions.max,
  );
  out
    ..add((
      'lean extreme',
      keiDesign.copyWith(
        proportions: most,
        tweaks: const BodyTweaks(
          torsoWidth: 1,
          torsoLength: 1,
          hips: -1,
          armWidth: -1,
          armLength: 1,
          hands: 1,
          legWidth: -1,
          feet: 1,
          neckLength: 1,
          neckWidth: -1,
        ),
      ),
    ))
    ..add((
      'kid extreme',
      boDesign.copyWith(
        proportions: least,
        tweaks: const BodyTweaks(
          torsoWidth: -1,
          torsoLength: -1,
          hips: 1,
          armWidth: 1,
          armLength: -1,
          hands: -1,
          legWidth: 1,
          feet: -1,
          neckLength: -1,
          neckWidth: 1,
        ),
      ),
    ));
  return out;
}

/// A triangle as text (its corners and texels, rounded), to compare sets.
List<String> _triangles(FacetMesh fm) {
  final m = fm.mesh;
  String c(int i) =>
      '${m.positions[i * 3].toStringAsFixed(5)},'
      '${m.positions[i * 3 + 1].toStringAsFixed(5)},'
      '${m.positions[i * 3 + 2].toStringAsFixed(5)},'
      '${m.uvs[i * 2].toStringAsFixed(5)},'
      '${m.uvs[i * 2 + 1].toStringAsFixed(5)}';
  return [
    for (var t = 0; t < m.indices.length; t += 3)
      '${c(m.indices[t])} ${c(m.indices[t + 1])} ${c(m.indices[t + 2])}',
  ]..sort();
}

void main() {
  final bases = bareBases();

  test('underclothes and bare feet are offered on every body', () {
    for (final (slot, id) in [
      (PartSlot.top, 'under_bra'),
      (PartSlot.top, 'under_bare_chest'),
      (PartSlot.top, 'under_vest'),
      (PartSlot.bottom, 'under_briefs'),
      (PartSlot.bottom, 'under_boxers'),
      (PartSlot.shoes, barefootId),
    ]) {
      final p = FacetParts.find(slot, id);
      expect(p, isNotNull, reason: id);
      for (final body in ['slim', 'lean', 'kid']) {
        expect(p!.fitsBody(body), isTrue, reason: '$id on $body');
        expect(FacetParts.fitting(slot, body), contains(p));
      }
    }
  });

  test('a bare body on every body and size, in every set', () {
    for (final (name, d) in bases) {
      for (final under in Underclothes.values) {
        final bare = bareBodyDesign(d, under);
        final why = '$name, ${under.label}';
        expect(bare.validate(), isEmpty, reason: why);
        expect(Underclothes.worn(bare), under, reason: why);
        expect(bare.shoes, barefootId, reason: why);
        expect(bare.outer, isNull, reason: why);
        expect(
          bare.accessories.keys.where((s) => s != PartSlot.locks),
          isEmpty,
          reason: why,
        );
        // The body, sliders, face, hair and skin are the character's own.
        expect(bare.body, d.body);
        expect(bare.proportions.toJson(), d.proportions.toJson());
        expect(bare.tweaks.toJson(), d.tweaks.toJson());
        expect(bare.hair, d.hair);
        expect(jsonEncode(bare.face.toJson()), jsonEncode(d.face.toJson()));
        expect(bare.colors[ColorChannel.skin], d.colors[ColorChannel.skin]);
      }
    }
  });

  test('the zones are named, complete, and cut on rings', () {
    for (final (name, d) in bases) {
      for (final under in Underclothes.values) {
        final why = '$name, ${under.label}';
        final spec = bareBodyDesign(d, under).toSpec();
        final zones = bareBodyZones(spec);
        // Every zone, each with skin in it.
        expect(zones.keys.toList(), bareZoneNames, reason: why);
        expect(bareZoneNames, hasLength(20));
        for (final e in zones.entries) {
          expect(
            e.value.mesh.triangleCount,
            greaterThan(0),
            reason: '$why: ${e.key}',
          );
        }
        // Together exactly the body's triangles (and the ends of the
        // legs lying on the feet: 'hem').
        final parts = FacetModel.build(spec).parts;
        final all = [for (final z in zones.values) ..._triangles(z)]..sort();
        expect(
          all,
          [
            ..._triangles(parts['body']!),
            if (parts['hem'] case final hem?) ..._triangles(hem),
          ]..sort(),
          reason: '$why: zones = body',
        );
        // No triangle reaches across a zone's edge (more than a hair:
        // the cuts lie on rings).
        final u = spec.neckY - spec.hipsY;
        final trunk = {
          'neck': (spec.shoulderY - 0.012 * u, double.infinity),
          'chest': (
            underLandmarkY(spec, underChestLine),
            spec.shoulderY - 0.012 * u,
          ),
          'belly': (
            spec.hipsY - 0.04 * u,
            underLandmarkY(spec, underChestLine),
          ),
          'hips': (-double.infinity, spec.hipsY - 0.04 * u),
        };
        // (Each trunk triangle goes by its middle: the ring rows between
        // the cuts are not flat.)
        for (final MapEntry(key: z, value: (lo, hi)) in trunk.entries) {
          final m = zones[z]!.mesh;
          final p = m.positions, ix = m.indices;
          for (var t = 0; t < ix.length; t += 3) {
            final y =
                (p[ix[t] * 3 + 1] +
                    p[ix[t + 1] * 3 + 1] +
                    p[ix[t + 2] * 3 + 1]) /
                3;
            expect(
              y,
              inInclusiveRange(lo - 1e-4, hi + 1e-4),
              reason: '$why: $z',
            );
          }
        }
        final knee = spec.kneeY, ankle = spec.ankleY;
        final midShin = knee - 0.5 * (knee - ankle);
        for (final side in const ['L', 'R']) {
          for (final (z, lo, hi) in [
            ('thigh', knee, double.infinity),
            ('shinTop', midShin, knee),
            ('shinBottom', -double.infinity, midShin),
          ]) {
            final p = zones['$z$side']!.mesh.positions;
            for (var i = 1; i < p.length; i += 3) {
              expect(
                p[i],
                inInclusiveRange(lo - 1e-4, hi + 1e-4),
                reason: '$why: $z$side',
              );
            }
          }
          final elbow = spec.shoulderY - spec.upperArm;
          final midArm = spec.shoulderY - 0.5 * spec.upperArm;
          for (final (z, lo, hi) in [
            ('upperArmTop', midArm, double.infinity),
            ('upperArmBottom', elbow, midArm),
            ('foreArm', -double.infinity, elbow),
          ]) {
            final p = zones['$z$side']!.mesh.positions;
            for (var i = 1; i < p.length; i += 3) {
              expect(
                p[i],
                inInclusiveRange(lo - 1e-4, hi + 1e-4),
                reason: '$why: $z$side',
              );
            }
          }
        }
        // Left zones on the left (+x), right on the right.
        for (final z in bareLimbZones) {
          for (final (side, sign) in const [('L', 1.0), ('R', -1.0)]) {
            final p = zones['$z$side']!.mesh.positions;
            var x = 0.0;
            for (var i = 0; i < p.length; i += 3) {
              x += p[i];
            }
            expect(x * sign, greaterThan(0), reason: '$why: $z$side');
          }
        }
      }
    }
  });

  test('the bare skin is the midriff\'s skin', () {
    // A tube top over the same underwear: the bare torso's belly rows,
    // clear of the navels and hems' shadows, are the very same pixels
    // as the crop top's midriff; the bare arms the same as its arms.
    for (final (name, d) in bases) {
      // (The vest covers the belly: no bare skin there to match.)
      for (final under in Underclothes.values.where(
        (u) => u.top != 'under_vest',
      )) {
        final bare = bareBodyDesign(d, under);
        final crop = bare.copyWith(top: 'top_tube');
        final a = FacetModel.build(bare.toSpec());
        final b = FacetModel.build(crop.toSpec());
        final why = '$name, ${under.label}';
        final size = a.pageSize, k = a.look.textureScale;
        int px(FacetModel m, int x, int y) => m.bodyPage[y * size + x];
        // The rows of the torso picture where both are bare skin.
        final sa = a.spec, sb = b.spec;
        double rowOf(FacetSpec s, double y) =>
            (s.torso.last.y - y) /
            (s.torso.last.y - s.torso.first.y) *
            Tex.torso.h;
        final band = rowOf(sa, sa.spineY - 0.1 * (sa.neckY - sa.hipsY));
        final hemA = rowOf(sa, underLandmarkY(sa, underChestLine));
        final hemB = rowOf(sb, underLandmarkY(sb, 2.55));
        final navelB = hemB + (band - hemB) * 0.62;
        final navelA = hemA + (band - hemA) * 0.62;
        var compared = 0;
        for (var r = 0; r < Tex.torso.h; r++) {
          final y = r + 0.5;
          if (y < hemA + 3 || y > band - 1) continue;
          if ((y - navelA).abs() < 2.5) continue;
          // (The crop top's own rows: its hem and navel are elsewhere.)
          final yb = rowOf(
            sb,
            sa.torso.last.y -
                (y / Tex.torso.h) * (sa.torso.last.y - sa.torso.first.y),
          );
          if (yb < hemB + 3 || (yb - navelB).abs() < 2.5) continue;
          compared++;
          for (var x = 0; x < Tex.torso.w * k; x++) {
            final ya = (Tex.torso.y.toInt() + r) * k;
            expect(px(a, x, ya), px(b, x, ya), reason: '$why: belly row $r');
          }
        }
        expect(compared, greaterThan(0), reason: '$why: no rows compared');
        for (var y = Tex.arm.y * k; y < (Tex.arm.y + Tex.arm.h) * k; y++) {
          for (var x = Tex.arm.x * k; x < (Tex.arm.x + Tex.arm.w) * k; x++) {
            expect(
              px(a, x.toInt(), y.toInt()),
              px(b, x.toInt(), y.toInt()),
              reason: '$why: arm',
            );
          }
        }
      }
    }
  });

  test('a bare body export: the zones as meshes, the coat bones in it', () {
    for (final (name, d) in bases) {
      final sets = Underclothes.values;
      final bare = bareBodyDesign(d, sets[name.length % sets.length]);
      final model = FacetModel.build(bare.toSpec());
      final json = exportFacetGlbInfo(model, bareZones: true).json;
      final nodes = (json['nodes'] as List).cast<Map>();
      final names = [for (final n in nodes) n['name'] as String];
      final extras = json['extras'] as Map;
      expect(extras['bodyZones'], bareZoneNames, reason: name);
      for (final z in bareZoneNames) {
        final n = nodes.firstWhere((n) => n['name'] == 'body_$z');
        expect(n['skin'], 0, reason: '$name: body_$z skinned');
        final mesh = (json['meshes'] as List)[n['mesh'] as int] as Map;
        expect((mesh['extras'] as Map)['zone'], z);
        final prim = (mesh['primitives'] as List).first as Map;
        expect(
          ((json['materials'] as List)[prim['material'] as int] as Map)['name'],
          'body',
        );
      }
      expect(names, isNot(contains('mesh_body')), reason: name);
      // The coat's swaying bones, though nothing hangs from the hips yet.
      final chains = [
        for (final c in extras['swayChains'] as List) (c as Map)['name'],
      ];
      expect(chains, containsAll(['coat_back', 'coat_front']), reason: name);
      final skin = ((json['skins'] as List).first as Map)['joints'] as List;
      for (final side in ['back', 'front']) {
        for (var k = 0; k < 3; k++) {
          final i = names.indexOf('coat_${side}_$k');
          expect(i, greaterThan(0), reason: '$name: coat_${side}_$k');
          expect(skin, contains(i));
        }
      }
      // The same file without zones: the body whole, no coat bones.
      final plain = exportFacetGlbInfo(model).json;
      final plainNames = [
        for (final n in plain['nodes'] as List) (n as Map)['name'],
      ];
      expect(plainNames, contains('mesh_body'));
      expect(plainNames.where((n) => '$n'.startsWith('body_')), isEmpty);
      expect(plainNames.where((n) => '$n'.startsWith('coat_')), isEmpty);
      expect((plain['extras'] as Map).containsKey('bodyZones'), isFalse);
    }
  });

  test('characters that wear none of it export as before', () {
    // Nothing new chosen: no zones, no coat bones that a coat does not
    // bring, every mesh named as it always was.
    for (final d in [...facetBaseDesigns, ...castDesigns.take(12)]) {
      if (d.validate().isNotEmpty) continue;
      final json = glbJsonWithoutShadow(
        exportFacetGlbInfo(FacetModel.build(d.toSpec())).json,
      );
      for (final n in json['nodes'] as List) {
        final name = (n as Map)['name'] as String;
        // (Moving parts are nodes named after them: mover_export.dart.)
        if (n['mesh'] != null) expect(name, matches(r'^(mesh|mover)_'));
      }
      expect((json['extras'] as Map).containsKey('bodyZones'), isFalse);
    }
  });
}
