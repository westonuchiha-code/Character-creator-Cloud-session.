// The cloth rig (cloth.dart): the bones each hanging garment gets, that at
// rest the skins put every corner where it was built (hanging cloth within
// a hair of it), and that the joint
// count stays game-friendly (under 128 joints a skin, the worst outfit: a
// coat over a long skirt, with long swaying hair).
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final looks = [
    ('long coat', junoDesign.copyWith(outer: 'coat_long', outerOpen: false)),
    (
      'open long coat',
      junoDesign.copyWith(outer: 'coat_long', outerOpen: true),
    ),
    ('long skirt', junoDesign.copyWith(bottom: 'skirt_long_flowy')),
    ('tassets', keiDesign.copyWith(bottom: 'armour_tassets')),
    ('long tee', junoDesign.copyWith(top: 'jersey_hockey')),
    ('plain', boDesign),
  ];

  test('every hanging garment gets its cloth bones', () {
    final panels = {
      for (final (name, d) in looks)
        name: [
          for (final g in ClothRig.of(FacetModel.build(d.toSpec())).grids)
            g.panel.name,
        ],
    };
    // (the Long coat ends at the hips like the other jackets: no cloth)
    expect(panels['long coat'], isNot(contains('coat')));
    expect(panels['open long coat'], isNot(contains('coat')));
    expect(panels['long skirt'], contains('skirt'));
    expect(panels['tassets'], contains('skirt'));
    expect(panels['long tee'], ['tail']);
    expect(panels['plain'], isEmpty);
    // Every figure gets the limb bends: three at each hip, knee and ankle,
    // two at each shoulder, one at each elbow.
    expect(legBends, hasLength(24));
    expect(ClothRig.of(FacetModel.build(boDesign.toSpec())).extraCount, 24);
  });

  test('at rest the skins put every corner where it was built', () async {
    for (final (name, d) in looks) {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      updateSkins(c.root);
      var most = 0.0;
      for (final n in c.root.children) {
        final m = n.mesh, s = n.skin;
        if (m == null || s == null) continue;
        for (var i = 0; i < m.positions.length; i++) {
          most = math.max(most, (m.positions[i] - s.bindPositions[i]).abs());
        }
      }
      // (hanging cloth settles a hair from how it was built: under a
      // millimetre and a half)
      // ignore: avoid_print
      print('$name: ${(most * 1000).toStringAsFixed(2)} mm from the build');
      expect(most, lessThan(0.0015), reason: name);
      c.dispose();
    }
  });

  test('the worst outfit stays under 128 joints a skin', () {
    for (final base in facetBaseDesigns) {
      final d = base.copyWith(
        outer: 'coat_long',
        outerOpen: false,
        bottom: 'skirt_long_flowy',
        hair: 'highPonytail',
      );
      final model = FacetModel.build(d.toSpec());
      final json = exportFacetGlbInfo(model).json;
      for (final s in (json['skins'] as List).cast<Map>()) {
        final n = (s['joints'] as List).length;
        // ignore: avoid_print
        print('${d.name}: $n joints');
        expect(n, lessThan(128), reason: d.name);
      }
    }
  });
}
