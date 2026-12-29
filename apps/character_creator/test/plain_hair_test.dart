import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/realistic/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

// The plain haircuts reach the exported file, and so does the painted
// picture put in for one, in the hair's own colour.
void main() {
  Uint8List export(String hair, [int colour = 0xFF6A4630]) => realisticGlbJob((
    {
      'kind': 'character',
      'version': 2,
      'model': 'realistic',
      'body': 'female',
      'outfit': 'cropTank',
      'hair': hair,
      'head': 'none',
      'top': 'low_tank_ribbed',
      'bottom': 'low_jeans_straight',
      'colors': {'hair': colour},
    },
    const ['idle'],
    false,
    256,
  ));

  (Map<String, Object?>, img.Image, int) hairOf(Uint8List glb) {
    final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
    final g = (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map)
        .cast<String, Object?>();
    final mesh = (g['meshes']! as List).firstWhere((m) => m['name'] == 'hair');
    final p = mesh['primitives'][0] as Map;
    final mat = (g['materials']! as List)[p['material'] as int] as Map;
    final tex = mat['pbrMetallicRoughness']['baseColorTexture']['index'] as int;
    final source = (g['textures']! as List)[tex]['source'] as int;
    final view =
        (g['bufferViews']! as List)[(g['images']! as List)[source]['bufferView']
                as int]
            as Map;
    final at = 28 + len + ((view['byteOffset'] as int?) ?? 0);
    final png = glb.sublist(at, at + (view['byteLength'] as int));
    final tris = (g['accessors']! as List)[p['indices'] as int]['count'] as int;
    return (mat.cast<String, Object?>(), img.decodePng(png)!, tris ~/ 3);
  }

  final cuts = [
    for (final p in FacetParts.lowIn(PartSlot.hair))
      if (p.id.startsWith('low_hair_plain_') ||
          p.id.startsWith('low_hair_solid_'))
        p.id,
  ];

  test('every plain haircut is in the export, small enough', () {
    expect(cuts, hasLength(12));
    for (final id in cuts) {
      final (mat, _, tris) = hairOf(export(id));
      expect(mat['alphaMode'], 'MASK', reason: id);
      expect(tris, inInclusiveRange(300, 1600), reason: id);
    }
  });

  test('a painted picture is what is exported, in the hair colour', () {
    const id = 'low_hair_plain_bob';
    final (_, bare, _) = hairOf(export(id));
    final painted = img.Image(width: 1024, height: 1024, numChannels: 4);
    img.fill(painted, color: img.ColorRgba8(76, 76, 76, 255));
    LowHairPictures.put(id, img.encodePng(painted));
    addTearDown(() => LowHairPictures.put(id, null));
    final (_, dark, _) = hairOf(export(id));
    final (_, red, _) = hairOf(export(id, 0xFFC02020));
    final a = bare.getPixel(128, 40), b = dark.getPixel(128, 40);
    final c = red.getPixel(128, 40);
    expect(b.r, lessThan(a.r * 0.7));
    expect(c.r, greaterThan(b.r));
    expect(c.r / (c.g + 1), greaterThan(4));
  });

  test('a flat picture as it comes back painted is on the hair in the '
      'export: solid, its strands straight down, in the hair colour', () {
    // 1024 square: hair from the top edge down to 730 pixels in strands
    // straight down, plain middle grey below, nothing see-through.
    final flat = img.Image(width: 1024, height: 1024, numChannels: 4);
    for (final p in flat) {
      final strand = p.x ~/ 32 % 2 == 0 ? 190 : 110;
      final g = p.y < 730 ? strand : 150;
      p.setRgba(g, g, g, 255);
    }
    final grey = img.Image(width: 1024, height: 1024, numChannels: 4)
      ..clear(img.ColorRgba8(150, 150, 150, 255));
    for (final id in const ['low_hair_plain_bob', 'low_hair_solid_buzz']) {
      // (Beside a picture of nothing but grey: no strands of its own.)
      LowHairPictures.put(id, img.encodePng(grey));
      final (_, bare, _) = hairOf(export(id));
      LowHairPictures.put(id, img.encodePng(flat));
      addTearDown(() => LowHairPictures.put(id, null));
      final (mat, on, _) = hairOf(export(id, 0xFFC02020));
      expect(mat['alphaMode'], 'MASK', reason: id);
      // Light and dark strands side by side, each the same all the way
      // down the hair, and in the red asked for.
      final w = on.width;
      num red(img.Image of, int strand, int y) =>
          of.getPixel(((strand + 0.5) * w / 32).floor(), y).r;
      for (final y in [w * 10 ~/ 100, w * 25 ~/ 100]) {
        for (var k = 2; k < 30; k += 2) {
          expect(
            red(on, k, y),
            greaterThan(red(on, k + 1, y) * 1.25),
            reason: '$id $k $y',
          );
          expect(
            (red(bare, k, y) - red(bare, k + 1, y)).abs(),
            lessThan(red(bare, k, y) * 0.2),
            reason: id,
          );
        }
        final p = on.getPixel(w ~/ 2, y);
        expect(p.a, 255, reason: id);
        expect(p.r / (p.g + 1), greaterThan(3), reason: id);
      }
    }
  });

  test('every painted picture in the kit is some haircut\'s', () {
    final pictures = {
      for (final p in FacetParts.lowIn(PartSlot.hair))
        if (p.paint case LowHairPaint(look: final look)) ?look?.picture,
    };
    for (final id in LowHairPictures.kit) {
      expect(pictures, contains(id));
      final (_, picture, _) = hairOf(export(id));
      expect(picture.width, 256, reason: id);
    }
  });
}
