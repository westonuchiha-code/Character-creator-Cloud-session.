import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every photo tile is square, its grain within -1..1', () {
    expect(
      photoTileIds,
      containsAll(['plastic', 'enamel', 'paper', 'leather']),
    );
    for (final id in photoTileIds) {
      final t = photoTile(id)!;
      expect(t.size * t.size, t.grey.length, reason: id);
      expect(t.ramp, hasLength(6), reason: id);
      for (var y = 0; y < t.size; y++) {
        for (var x = 0; x < t.size; x++) {
          expect(t.at(x, y), inInclusiveRange(-1, 1));
        }
      }
    }
    expect(photoTile('nothing'), isNull);
  });

  test('paper, leather and board are the big tiles, and have a grain', () {
    for (final id in ['paper', 'leather', 'board']) {
      final t = photoTile(id)!;
      expect(t.size, 32);
      final colours = {
        for (var i = 0; i < 64; i++) t.texel(0xFF808080, i, i * 3),
      };
      expect(colours.length, greaterThan(4), reason: id);
      // (It repeats.)
      expect(t.at(3, 5), t.at(3 + 32, 5 + 64));
    }
    expect(photoTile('plastic')!.size, 16);
  });

  test('cloth tiles can be read outside the wardrobe', () {
    for (final m in fabricMaterials) {
      final v = clothAt(m, 5, 9)!;
      expect(v, inInclusiveRange(-1, 1));
    }
    expect(clothAt('no cloth', 0, 0), isNull);
  });
}
