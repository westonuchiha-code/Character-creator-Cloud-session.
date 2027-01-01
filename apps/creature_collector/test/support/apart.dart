/// Nobody who moves about in the laboratory walks into its two helpers.
library;

import 'dart:math' as math;

import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

void clearOfHelpers(World w) {
  if (w.place.id != 'lab_inside') return;
  final pet = w.rivalsOwn;
  for (final h in w.people.where((p) => p.id.startsWith('lab_'))) {
    double to(double x, double z) =>
        math.sqrt(math.pow(x - h.x, 2) + math.pow(z - h.z, 2));
    for (final p in w.people) {
      if (p == h || p.place != w.place.id) continue;
      expect(to(p.x, p.z), greaterThan(0.6), reason: '${p.id} and ${h.id}');
    }
    expect(to(w.you.x, w.you.z), greaterThan(0.5), reason: 'you and ${h.id}');
    if (pet != null) {
      expect(to(pet.x, pet.z), greaterThan(0.3), reason: 'pet and ${h.id}');
    }
  }
}
