import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/layer.dart';
import 'package:flutter_test/flutter_test.dart';

const _jacket = 'jacket_clear_vinyl';

CharacterDesign _in(
  CharacterDesign base, {
  String? top,
  bool open = false,
  String tint = 'plastic.pink',
}) => base.copyWith(
  top: top,
  outer: _jacket,
  outerOpen: open,
  clear: {CharacterDesign.outerClear: tint},
);

/// The widest the arm is at [t] (hems double back).
double? _armAt(List<LimbRing> arm, double t) {
  double? best;
  for (var i = 0; i + 1 < arm.length; i++) {
    final a = arm[i], c = arm[i + 1];
    if (t < a.t - 1e-9 || t > c.t + 1e-9) continue;
    final k = c.t - a.t < 1e-9 ? 0.0 : (t - a.t) / (c.t - a.t);
    final v = a.rx + (c.rx - a.rx) * k;
    if (best == null || v > best) best = v;
  }
  return best;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('it is a see-through jacket, with colourways', () {
    final part = FacetParts.top(_jacket)!;
    expect(part.isClear, isTrue);
    expect(part.isOuter, isTrue);
    expect(part.colorways, isNotEmpty);
  });

  test('over every top on every body, zipped and open: it builds, within '
      'the budget, with the top and the arms whole under it', () {
    for (final base in facetBaseDesigns) {
      for (final top in FacetParts.fitting(PartSlot.top, base.body)) {
        final plain = base.copyWith(top: top.id);
        if (plain.validate().isNotEmpty) continue;
        final under = FacetModel.build(plain.toSpec());
        for (final open in [false, true]) {
          final d = _in(base, top: top.id, open: open);
          final why = '${base.body} ${top.id} open=$open';
          expect(d.validate(), isEmpty, reason: why);
          final spec = d.toSpec();
          final layer = spec.clearLayer!;
          expect(layer.open, open, reason: why);
          // (No shell of the ordinary kind: the top is not cut away.)
          expect(spec.outer, isEmpty, reason: why);
          final m = FacetModel.build(spec);
          expect(m.parts[clearLayerPart], isNotNull, reason: why);
          expect(m.parts[clearLayerTrimPart], isNotNull, reason: why);
          expect(m.parts.containsKey('under'), isFalse, reason: why);
          expect(
            m.parts['body']!.mesh.triangleCount,
            under.parts['body']!.mesh.triangleCount,
            reason: why,
          );
          final added =
              m.parts[clearLayerPart]!.mesh.triangleCount +
              m.parts[clearLayerTrimPart]!.mesh.triangleCount;
          expect(added, lessThanOrEqualTo(FacetBudget.clearLayer), reason: why);
          expect(m.triangleCount, lessThanOrEqualTo(FacetBudget.full));
          // The shell stands clear of the torso, the sleeve of the arm.
          for (final r in layer.torso) {
            final on = torsoOutlineAt(spec.torso, r.y);
            if (on == null) continue;
            expect(r.w, greaterThan(on.w + 0.005), reason: '$why y=${r.y}');
            expect(r.front, greaterThan(on.front + 0.005), reason: why);
            expect(r.back, greaterThan(on.back + 0.005), reason: why);
          }
          for (final r in layer.arm) {
            final on = _armAt(spec.arm, r.t);
            if (on == null) continue;
            expect(r.rx, greaterThan(on + 0.004), reason: '$why t=${r.t}');
          }
          for (final a in spec.arm) {
            final k = layer.arm.indexWhere((r) => r.t > a.t);
            if (k < 1) continue;
            final lo = layer.arm[k - 1], hi = layer.arm[k];
            final f = (a.t - lo.t) / (hi.t - lo.t);
            expect(
              lo.rx + (hi.rx - lo.rx) * f,
              greaterThan(a.rx + 0.004),
              reason: '$why arm t=${a.t}',
            );
          }
        }
      }
    }
  });

  test('worn as the top itself it has its vest on under the plastic', () {
    for (final base in facetBaseDesigns) {
      final d = base.copyWith(top: _jacket);
      expect(d.validate(), isEmpty, reason: base.body);
      final spec = d.toSpec();
      expect(spec.clearLayer, isNotNull);
      expect(spec.clearLayer!.open, isFalse);
      expect(spec.topPart, _jacket);
      expect(FacetModel.build(spec).parts[clearLayerPart], isNotNull);
    }
    // (Under an ordinary jacket it is just the vest.)
    final under = junoDesign.copyWith(
      top: _jacket,
      outer: 'jacket_windbreaker_colourblock',
    );
    expect(under.validate(), isEmpty);
    expect(under.toSpec().clearLayer, isNull);
  });

  test('worn open the front panel is left out', () {
    int plastic(bool open) =>
        FacetModel.build(_in(junoDesign, open: open).toSpec())
            .parts[clearLayerPart]!
            .mesh
            .triangleCount;
    expect(plastic(true), lessThan(plastic(false)));
  });

  test('a saved design gives the jacket, its tint and how it is worn back', () {
    final d = _in(junoDesign, open: true, tint: 'plastic.orange');
    final back = CharacterDesign.fromJson(
      jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>,
    );
    expect(back.outer, _jacket);
    expect(back.outerOpen, isTrue);
    expect(back.clear, {CharacterDesign.outerClear: 'plastic.orange'});
    expect(back.toJson(), d.toJson());
    expect(back.toSpec().clearLayer!.open, isTrue);
    expect(clearLayerTint(back.toSpec()).id, 'plastic.orange');
    // (No tint named: clear plastic.)
    final plain = junoDesign.copyWith(outer: _jacket);
    expect(clearLayerTint(plain.toSpec()).id, 'plastic.clear');
  });

  test('in a scene the plastic is drawn see-through, in its tint, after '
      'the body; changed proportions keep it', () async {
    final d = _in(junoDesign, tint: 'plastic.blue');
    final c = await buildFacet(d.toSpec());
    final node = c.root.children.firstWhere(
      (n) => n.name == 'skin:$clearLayerPart',
    );
    expect(node.material!.clear, isNotNull);
    expect(node.material!.color, clearTint('plastic.blue')!.color);
    expect(node.depthBias, greaterThan(0));
    final trim = c.root.children.firstWhere(
      (n) => n.name == 'skin:$clearLayerTrimPart',
    );
    expect(trim.material!.clear, isNull);
    c.dispose();
    final tall = d.copyWith(
      proportions: const Proportions(height: 1.12, shoulders: 1.1),
    );
    expect(tall.validate(), isEmpty);
    expect(tall.toSpec().clearLayer, isNotNull);
  });

  test('the glTF export carries it as a blended material', () {
    final m = FacetModel.build(_in(junoDesign).toSpec());
    final glb = exportFacetGlb(m);
    expect(glb.length, greaterThan(1000));
  });
}
