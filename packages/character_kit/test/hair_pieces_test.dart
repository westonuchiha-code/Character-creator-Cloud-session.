import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

// The colours a haircut names beside its hair's own (its ends, a second
// side, its beads) each change its picture, so each is in what is exported.

String _look(LowPart hair, Map<String, int> own) {
  final body = RealisticBody.build(
    RealisticDesign(
      sex: RealisticSex.female,
      outfit: ROutfit.of(RealisticSex.female),
      clothes: {'hair': hair.id},
      colors: own,
    ),
  );
  final picture = Ps2Picture.of(body.ps2!, body.design.face, size: 256);
  return Object.hashAll(picture.whole).toString();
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
