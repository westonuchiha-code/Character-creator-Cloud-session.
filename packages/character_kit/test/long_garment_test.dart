// A long skirt and a long coat don't suit many moves, so each one there is
// has to carry its label (clothes_fit_markers.dart's `longGarments`), with
// the moves it is not compatible with. Found by measuring how far down the
// legs each garment hangs, so one added later cannot be missed.
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter_test/flutter_test.dart';

/// How far down the leg [y] is: 0 the hip, 1 the knee, 2 the ankle.
double _down(double y, Map<String, Vector3> at) {
  final hip = at['upperLegL']!.y;
  final knee = at['lowerLegL']!.y;
  final foot = at['footL']!.y;
  return y > knee ? (hip - y) / (hip - knee) : 1 + (knee - y) / (knee - foot);
}

/// A skirt that hangs further than this is long; so is a coat, a cape or a
/// robe further than [_coat].
const _skirt = 0.75, _coat = 0.35;

double _lowest(List<double> pos) {
  var y = double.infinity;
  for (var i = 1; i < pos.length; i += 3) {
    if (pos[i] < y) y = pos[i];
  }
  return y;
}

void main() {
  void held(String id, LongGarment kind, double down, List<String> bodies) {
    expect(
      longGarments[id],
      kind,
      reason:
          '$id hangs ${down.toStringAsFixed(2)} down the leg (1: the '
          'knee): it needs the label "${kind.label}" in longGarments, and '
          'its moves measured (the Character Creator\'s '
          'tool/garment_fit_test.dart)',
    );
    for (final b in bodies) {
      expect(clothesFitChecked(id, b), isTrue, reason: '$id not measured, $b');
    }
  }

  test('every long skirt of a non-anime body has its label', () {
    var skirts = 0;
    for (final sex in RealisticSex.values) {
      for (final p in lowParts) {
        if (p.cut case LowBottomCut(:final skirt?)) {
          final body = RealisticBody.build(
            RealisticDesign(
              sex: sex,
              outfit: ROutfit.of(sex),
              clothes: {'bottom': p.id, 'top': 'low_tank_crop'},
            ),
          );
          expect(skirt.length, greaterThan(0));
          final down = _down(
            _lowest(body.skirt!.mesh.pos),
            facetBindJoints(body.spec),
          );
          skirts++;
          if (down > _skirt) {
            held(p.id, LongGarment.skirt, down, const ['female', 'male']);
          }
        }
      }
    }
    expect(skirts, greaterThan(50));
  });

  test('every long coat of a non-anime body has its label', () {
    for (final p in lowParts) {
      if (p.cut case LowTopCut(:final shape?)) {
        // (`end`: 0 the hips' joint, 1 the crotch, on down the legs.)
        if (shape.end > 1.3) {
          held(p.id, LongGarment.coat, shape.end, const ['female', 'male']);
        }
      }
    }
  });

  test('every long skirt, coat and cape of an anime body has its label', () {
    final base = facetBaseDesigns.first;
    double? hang(CharacterDesign d, bool Function(String part) of) {
      final m = FacetModel.build(d.toSpec(), FacetLook.ps1);
      double? y;
      for (final e in m.parts.entries) {
        final hangs = e.value.hangs;
        final pos = e.value.mesh.positions;
        for (var v = 0; v < e.value.mesh.vertexCount; v++) {
          if (!of(e.key) && !(hangs != null && hangs[v] == 1)) continue;
          final h = pos[v * 3 + 1];
          if (y == null || h < y) y = h;
        }
      }
      return y == null ? null : _down(y, m.bindJoints);
    }

    var seen = 0;
    for (final slot in [PartSlot.top, PartSlot.bottom, PartSlot.back]) {
      for (final p in FacetParts.inSlot(slot)) {
        if (p.fits.isNotEmpty && !p.fits.contains(base.body)) continue;
        final down = hang(
          switch (slot) {
            PartSlot.top => base.copyWith(top: p.id),
            PartSlot.bottom => base.copyWith(bottom: p.id),
            _ => base.copyWith(accessories: {...base.accessories, slot: p.id}),
          },
          (k) =>
              const {'skirt', 'tail'}.contains(k) ||
              slot == PartSlot.back && k == 'gear',
        );
        if (down == null) continue;
        seen++;
        printOnFailure('${p.id} ${down.toStringAsFixed(2)}');
        if (slot == PartSlot.bottom ? down > _skirt : down > _coat) {
          held(
            p.id,
            slot == PartSlot.bottom ? LongGarment.skirt : LongGarment.coat,
            down,
            const ['anime'],
          );
        }
      }
    }
    expect(seen, greaterThan(20));
  });

  test('every label names a part there is, and says it in the creator', () {
    for (final e in longGarments.entries) {
      final p =
          lowParts.where((p) => p.id == e.key).firstOrNull ??
          FacetParts.find(PartSlot.bottom, e.key)!;
      for (final b in clothesFitTable[e.key]!.keys) {
        final note = clothesFitNote(p, b)!;
        expect(note, startsWith(e.value.label.toUpperCase()));
        for (final m in clothesNotFor(e.key, b)) {
          expect(note, contains(m));
        }
      }
    }
  });

  test('the table names real parts and known faults', () {
    final ids = {
      for (final p in lowParts) p.id,
      for (final s in PartSlot.values)
        for (final p in FacetParts.inSlot(s)) p.id,
    };
    for (final e in clothesFitTable.entries) {
      expect(ids, contains(e.key));
      for (final body in e.value.keys) {
        for (final hits in clothesFitOf(e.key, body).values) {
          for (final h in hits) {
            expect(clothesFitCodes, contains(h.code));
            expect(h.says('It'), contains('${h.mm} mm'));
          }
        }
      }
    }
  });
}
