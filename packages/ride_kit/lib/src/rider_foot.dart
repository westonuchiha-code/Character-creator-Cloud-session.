/// A snowboard's bindings fitted to the rider's shoe (RideFoot).
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetSpec, ShoeForm;
import 'package:engine3d/engine3d.dart' show Vector3;

import 'model.dart';

/// The shoe character [s] wears, as a snowboard's bindings fit it
/// ([buildRideModel]'s `foot`): measured from the middle of its sole
/// (where a riding move stands it on the board: 8 cm in front of the
/// ankle on a figure of the usual size, as the moves put it).
RideFoot rideFootOf(FacetSpec s) {
  final form = ShoeForm.of(s);
  final (lo, hi) = form.box;
  final k = s.ankleY / 0.105;
  final mid = 0.08 * k;
  final tops = <(double, double)>[];
  for (var a = lo.z - mid; a <= hi.z - mid + 1e-9; a += 0.005) {
    // (The highest across it: a strap goes over all of it.)
    var top = 0.0;
    for (var i = -4; i <= 4; i++) {
      final c = s.footX + (hi.x - lo.x) / 2 * i / 4;
      top = math.max(top, form.topAt(Vector3(c, 0, mid + a)) ?? 0);
    }
    tops.add((a, top));
  }
  // The opening's front: along the middle of the shoe from the ankle.
  var open = 0.04 * k - mid;
  for (var a = -mid; a <= hi.z - mid; a += 0.004) {
    if (form.inOpening(Vector3(s.footX, 0, mid + a))) open = a;
  }
  return RideFoot(
    heelBack: mid - lo.z,
    toeFront: hi.z - mid,
    halfWidth: math.max(s.footX - lo.x, hi.x - s.footX),
    openFront: open,
    tops: tops,
  );
}
