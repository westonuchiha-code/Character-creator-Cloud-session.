// The window tint: every see-through tint of the suite (character_kit's
// clearTints) on every body's window glass, saved with the design (an
// old car without one is stock), exported in the .glb's glass material;
// lamp lenses keep their own tints.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show clearTints, glbJson;
import 'package:engine3d/engine3d.dart' show linearChannel;
import 'package:flutter_test/flutter_test.dart';

/// [c]'s channels linear, as glTF's colour factors are.
List<double> _rgb(int c) => [
  for (final s in [16, 8, 0]) linearChannel((c >> s) & 255),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final slot = CarKit.slot(CarKit.windowTint)!;

  test('offers stock and every clear tint', () {
    expect(slot.options.first.id, 'stock');
    expect(
      [for (final o in slot.options.skip(1)) o.id],
      [for (final t in clearTints) t.id],
    );
    expect(slot.area, 'paint');
  });

  test('an old car without a tint loads and builds stock', () {
    final old = CarDesign.fromJson({
      'kind': 'car',
      'version': 1,
      'name': 'Old',
      'parts': {'body': carBodies.first.id},
      'colors': <String, int>{},
    });
    expect(CarKit.validate(old), isEmpty);
    expect(slot.valueIn(old), 'stock');
    expect(CarKit.windowTintOf(old), carStockGlass);
    expect(buildCarModel(old).glassTint, carStockGlass);
  });

  test('saved with the design', () {
    final d = CarKit.start.withPart(CarKit.windowTint, 'glass.smoke');
    final back = CarDesign.fromJson(d.toJson());
    expect(back, d);
    expect(slot.valueIn(back), 'glass.smoke');
    expect(CarKit.validate(back), isEmpty);
    expect(CarKit.validate(d.withPart(CarKit.windowTint, 'nope')), isNotEmpty);
  });

  for (final b in carBodies) {
    test('${b.id}: every tint on all its window glass, lenses kept', () {
      final base = CarKit.repair(CarDesign(parts: {'body': b.id}));
      final stock = buildCarModel(base);
      final windows = [
        for (final p in stock.pieces)
          if (p.glass && p.tint == null) p.name,
      ];
      expect(windows, isNotEmpty, reason: '${b.id} has window glass');
      final lenses = [
        for (final p in stock.pieces)
          if ((p.glass || p.plastic) && p.tint != null) '${p.name}:${p.tint}',
      ];
      for (final t in [null, ...clearTints]) {
        final d = base.withPart(CarKit.windowTint, t?.id ?? 'stock');
        expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${t?.id}');
        final m = buildCarModel(d);
        final want = t?.color ?? carStockGlass;
        expect(m.glassTint, want, reason: '${b.id} ${t?.id}');
        expect(
          [
            for (final p in m.pieces)
              if ((p.glass || p.plastic) && p.tint != null)
                '${p.name}:${p.tint}',
          ],
          lenses,
          reason: '${b.id} ${t?.id}: lenses keep their tints',
        );

        // The .glb's glass material carries the tint.
        final json = glbJson(exportCarGlb(m))!;
        final glass = [
          for (final mat in (json['materials'] as List).cast<Map>())
            if (mat['name'] == 'glass') mat,
        ];
        expect(glass, hasLength(1), reason: '${b.id} ${t?.id}');
        final f =
            (glass.single['pbrMetallicRoughness'] as Map)['baseColorFactor']
                as List;
        final rgb = _rgb(want);
        for (var k = 0; k < 3; k++) {
          expect((f[k] as num).toDouble(), closeTo(rgb[k], 0.01));
        }
      }
    });
  }
}
