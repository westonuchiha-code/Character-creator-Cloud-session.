// Size data in the exports (EXPORTS.md, "Size"): every .glb states its
// box in metres, `size` [x, y, z] and `bounds` {min, max}, the same way,
// and it is what the model really reaches. Checked on every body (at the
// sliders' ends, with a tall hat) and every weapon.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

/// [extras]' size data matches [real] (to a millimetre) and itself.
void expectSize(Map extras, ExportBox real, String why) {
  final (lo, hi) = readExportBounds(extras['bounds'])!;
  final size = (extras['size'] as List).cast<num>();
  expect(real.isEmpty, isFalse, reason: why);
  for (var a = 0; a < 3; a++) {
    expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
    expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
    expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: '$why size $a');
  }
}

void main() {
  test('the size format, and the old flat bounds still read', () {
    final b = ExportBox()
      ..add(-0.2, 0, -0.1)
      ..add(0.3, 1.6, 0.15);
    expect(b.toJson(), {
      'size': [0.5, 1.6, 0.25],
      'bounds': {
        'min': [-0.2, 0.0, -0.1],
        'max': [0.3, 1.6, 0.15],
      },
    });
    expect(ExportBox().toJson()['size'], [0.0, 0.0, 0.0]);
    final (lo, hi) = readExportBounds([-1, -2, -3, 1, 2, 3])!;
    expect(lo, [-1, -2, -3]);
    expect(hi, [1, 2, 3]);
    expect(readExportBounds({'min': 1}), isNull);
  });

  test('characters: their real size, every body at the sliders\' ends', () {
    final rows = <String>[];
    for (final body in ['slim', 'lean', 'kid']) {
      final base = CharacterDesign.of(FacetParts.body(body)!.base, body: body);
      final hats = FacetParts.fitting(PartSlot.head, body);
      final hat = hats.any((p) => p.id == 'hat_wizard') ? 'hat_wizard' : null;
      double? plain;
      for (final (label, k) in [
        ('min', Proportions.min),
        ('1.0', 1.0),
        ('max', Proportions.max),
      ]) {
        final p = Proportions(
          height: k,
          head: k,
          legs: k,
          shoulders: k,
          build: k,
        );
        for (final withHat in [false, if (hat != null) true]) {
          final d = base.copyWith(
            proportions: p,
            accessories: {
              ...base.accessories,
              if (withHat) PartSlot.head: hat!,
            },
          );
          final model = FacetModel.build(d.toSpec(), FacetLook.r480);
          final info = exportFacetGlbInfo(model);
          final extras = info.json['extras'] as Map;
          final why = '$body $label${withHat ? ' hat' : ''}';
          final real = glbMeshBox(info.bytes);
          expectSize(extras, real, why);
          // Standing on the ground; its height the box's.
          expect(real.min[1], closeTo(0, 0.02), reason: why);
          expect(
            (extras['size'] as List)[1],
            closeTo(extras['height'] as num, 2e-4),
            reason: why,
          );
          if (!withHat && label == '1.0') plain = real.size[1];
          if (withHat && label == '1.0') {
            expect(real.size[1], greaterThan(plain!), reason: why);
          }
          rows.add('$why: ${exportSizeText(real)}');
        }
      }
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });

  test('weapons and shields: every type\'s size is its mesh', () {
    final rows = <String>[];
    for (final kind in WeaponKind.values) {
      for (final t in weaponTypesOf(kind)) {
        final glb = exportGearGlbInfo(WeaponDesign(t.id))!;
        final real = glbMeshBox(glb.bytes);
        expectSize(glb.json['extras'] as Map, real, t.id);
        rows.add('${kind.name} ${t.id}: ${exportSizeText(real)}');
      }
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });

  test('equipment pieces write the same format', () {
    final spec = facetBaseSet.first;
    final model = FacetModel.build(spec, FacetLook.r480);
    for (final a in FacetParts.accessoriesOf(spec)) {
      final info = exportEquipmentGlbInfo(model, a.slot);
      if (info == null) continue;
      final extras = info.json['extras'] as Map;
      expect(extras['bounds'], isA<Map>(), reason: a.id);
      expect(readExportBounds(extras['bounds']), isNotNull, reason: a.id);
      expect(extras['size'], hasLength(3), reason: a.id);
    }
  });
}
