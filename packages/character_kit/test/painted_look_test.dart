// The painted look (FacetStyle.painted, master list 10n) reaches the
// export: a painted character's .glb, read back, carries its painted
// body and face pictures, its style in its design, and the rounded
// light; the same character in the base set's own look is untouched by
// the switch.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

(Map<String, Object?>, Uint8List) _chunks(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + jsonLen)),
  ) as Map<String, Object?>;
  final o = 20 + jsonLen;
  final binLen = bd.getUint32(o, Endian.little);
  return (json, glb.sublist(o + 8, o + 8 + binLen));
}

/// Image [name] of the file, as ARGB pixels.
Uint32List _picture(Map<String, Object?> json, Uint8List bin, String name) {
  final im = (json['images'] as List).firstWhere(
    (i) => (i as Map)['name'] == name,
  ) as Map;
  final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
  final off = (v['byteOffset'] as int?) ?? 0;
  final png = img.decodePng(bin.sublist(off, off + (v['byteLength'] as int)))!;
  final out = Uint32List(png.width * png.height);
  for (var y = 0; y < png.height; y++) {
    for (var x = 0; x < png.width; x++) {
      final p = png.getPixel(x, y);
      out[y * png.width + x] =
          0xFF000000 | (p.r.toInt() << 16) | (p.g.toInt() << 8) | p.b.toInt();
    }
  }
  return out;
}

void main() {
  test('a painted character exports painted, on every body', () {
    for (final base in facetBaseDesigns) {
      final d = base.copyWith(style: FacetStyle.painted);
      // (The style is the design's own: saved, and read back.)
      expect(d.toJson()['style'], 'painted');
      expect(base.toJson().containsKey('style'), isFalse);
      expect(CharacterDesign.fromJson(d.toJson()).style, FacetStyle.painted);
      expect(CharacterDesign.fromJson(base.toJson()).style, FacetStyle.classic);

      // (Every body in the PS1 look; the first in the clean look too.)
      for (final look in [
        FacetLook.ps1,
        if (base == facetBaseDesigns.first) FacetLook.clean,
      ]) {
        final model = FacetModel.build(d.toSpec(), look);
        final plain = FacetModel.build(base.toSpec(), look);
        expect(model.bodyPage.length, plain.bodyPage.length);
        expect(model.bodyPage, isNot(plain.bodyPage), reason: base.body);
        expect(
          model.faces[FacetFace.neutral],
          isNot(plain.faces[FacetFace.neutral]),
        );
        // The same shape: only the light on it is rounded.
        final mesh = model.parts['body']!.mesh, was = plain.parts['body']!.mesh;
        expect(mesh.positions, was.positions);
        expect(mesh.uvs, was.uvs);
        expect(mesh.normals, isNot(was.normals));

        final (json, bin) = _chunks(
          exportFacetGlb(model, design: d.toJson(), faceSets: FaceSets.small),
        );
        expect(((json['extras'] as Map)['design'] as Map)['style'], 'painted');
        expect(_picture(json, bin, 'body'), model.bodyPage, reason: base.body);
        expect(
          _picture(json, bin, 'face_neutral'),
          model.faces[FacetFace.neutral],
        );
        // (A mood's picture too: every face is painted.)
        expect(
          _picture(json, bin, 'mood_${Mood.values.first.name}'),
          model.paintState(FaceState.mood(Mood.values.first)),
        );
      }
    }
  });

  test('painted clothes are the same pieces, with painted pictures', () {
    final was = equipPieces(junoDesign);
    final now = equipPieces(junoDesign.copyWith(style: FacetStyle.painted));
    expect([for (final p in now) p.slot], [for (final p in was) p.slot]);
    for (final (i, p) in now.indexed) {
      // The same shape and the same cut; its own picture painted.
      expect(p.mesh.mesh.positions, was[i].mesh.mesh.positions, reason: p.slot);
      expect(p.mesh.mesh.indices, was[i].mesh.mesh.indices, reason: p.slot);
      expect(p.mesh.mesh.uvs, was[i].mesh.mesh.uvs, reason: p.slot);
      expect(
        [for (final c in p.texture) c >>> 24 == 0],
        [for (final c in was[i].texture) c >>> 24 == 0],
        reason: p.slot,
      );
      expect(p.texture, isNot(was[i].texture), reason: p.slot);
    }
  });

  test('painted pictures are soft: no dither, no pure black ink', () {
    final d = junoDesign.copyWith(style: FacetStyle.painted);
    final face = FacetModel.build(
      d.toSpec(),
      FacetLook.clean,
    ).faces[FacetFace.neutral]!;
    final plain = FacetModel.build(
      junoDesign.toSpec(),
      FacetLook.clean,
    ).faces[FacetFace.neutral]!;
    int darkest(Uint32List px) {
      var low = 255 * 3;
      for (final c in px) {
        final v = ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255);
        if (v < low) low = v;
      }
      return low;
    }

    // (The ink of the base set's face is all but black; paint is not.)
    expect(darkest(face), greaterThan(darkest(plain) + 30));
    // Many more colours than the flat picture: gradients.
    expect(face.toSet().length, greaterThan(plain.toSet().length * 20));
  });
}
