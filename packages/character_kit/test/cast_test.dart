import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cast's children (the rest are grown-ups).
const _kids = {'Comet', 'Nova'};

void main() {
  test('the cast: grown-ups (and the two space kids), own names, every one '
      'valid', () {
    final names = {for (final d in castDesigns) d.name};
    expect(names.length, castDesigns.length, reason: 'names are unique');
    for (final d in facetBaseDesigns) {
      expect(names, isNot(contains(d.name)), reason: 'not an origin name');
    }
    for (final d in castDesigns) {
      // (The Kid body only for the pair after the space-age kids' film.)
      if (!_kids.contains(d.name)) {
        expect(d.body, isNot('kid'), reason: d.name);
      }
      expect(d.validate(), isEmpty, reason: d.name);
    }
  });

  test('every cast member builds and saves as it is', () {
    for (final d in castDesigns) {
      final back = CharacterDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()), reason: d.name);
      final m = FacetModel.build(d.toSpec(), FacetLook.ps1);
      if (!_kids.contains(d.name)) {
        expect(m.spec.height, greaterThan(1.4), reason: d.name);
      }
    }
  });
}
