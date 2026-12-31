import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

// The colours a haircut names beside its hair's own (its ends, a second
// side, its beads) each change its picture, so each is in what is exported.

String _look(LowPart part, Map<String, int> own) {
  final body = RealisticBody.build(
    RealisticDesign(
      sex: RealisticSex.female,
      outfit: ROutfit.of(RealisticSex.female),
      clothes: {'hair': part.id},
      colors: own,
    ),
  );
  final m = body.ps2!, face = body.design.face;
  // (What is shaved, and a shorn head's hair, are painted on the skin.)
  final skin = Ps2Picture.of(m, face, size: 512).rgba;
  if (m.hairSheets.isEmpty) return '${Object.hashAll(skin)}';
  final hair = LowHeadPicture.of(m, RPage.hair, face).at(512);
  return '${Object.hashAll(skin)} ${Object.hashAll(hair)}';
}

void main() {
  final hairs = [
    for (final p in lowParts)
      if (p.slot == PartSlot.hair && p.listed) p,
  ];

  test('no two haircuts share an id', () {
    final ids = [for (final p in hairs) p.id];
    expect(ids.toSet().length, ids.length);
  });

  test('a painted picture put in its place shows, pieces and all', () {
    // (What is painted better elsewhere: a grey picture the same way laid
    // out, coloured here.)
    const id = 'low_hair_flower_braids';
    final p = hairs.firstWhere((p) => p.id == id);
    final was = _look(p, const {});
    final seen = <String>{was};
    for (final slot in const [false, true]) {
      final paint = img.Image(width: 256, height: 256, numChannels: 4);
      for (final t in paint) {
        final piece = t.y > 0.64 * 256 && t.x < 256 / 8;
        final v = piece == slot
            ? (t.x ~/ 4).isEven
                  ? 40
                  : 230
            : 128;
        t.setRgba(v, v, v, 255);
      }
      LowHairPictures.put(id, img.encodePng(paint));
      seen.add(_look(p, const {}));
    }
    LowHairPictures.put(id, null);
    expect(seen.length, 3);
    expect(_look(p, const {}), was);
  });

  test('changed colours are in the exported file and come back', () {
    for (final id in const [
      'low_hair_long_fade',
      'low_hair_four_colour_braids',
      'low_hair_flower_braids',
      'low_hair_curled_front',
    ]) {
      final p = hairs.firstWhere((p) => p.id == id);
      final own = {
        for (final (i, ch) in p.names.keys.indexed) ch: 0xFF204060 + i * 0x1111,
      };
      expect(ColorChannel.all, containsAll(own.keys));
      final d = RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.of(RealisticSex.female),
        clothes: {'hair': id},
        colors: own,
      );
      final glb = exportRealisticBody(d, faces: false, picture: 128).glb;
      final back = realisticGlbDesign(glb)!;
      expect(back.clothes['hair'], id);
      for (final e in own.entries) {
        expect(back.colors[e.key], e.value, reason: '$id ${e.key}');
      }
    }
  });

  test('every colour a haircut names shows', () {
    final dead = <String>[];
    for (final p in hairs.where((p) => p.names.isNotEmpty)) {
      final was = _look(p, const {});
      for (final ch in p.names.keys) {
        if (_look(p, {ch: 0xFF00FF00}) == was) dead.add('${p.id} $ch');
      }
    }
    debugPrint('${hairs.length} haircuts');
    expect(dead, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
