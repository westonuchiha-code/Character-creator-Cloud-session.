// Characters fit the seats (tests only: the Vehicle Creator never shows a
// character). A sample of Character Creator people, small to tall (the
// three base bodies at the proportion sliders' ends and middle), seated
// upright on every seat of every chassis with every body:
// - the hips are on the cushion (and the hips' width on the seat);
// - the head clears the roof;
// - the legs reach the pedal area, and a bent knee stays under the roof.
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

/// (name, spec) for each character of the sample.
List<(String, FacetSpec)> _sample() => [
  for (final (n, d) in [
    ('Juno', junoDesign),
    ('Kei', keiDesign),
    ('Bo', boDesign),
  ])
    for (final k in [Proportions.min, 1.0, Proportions.max])
      (
        '$n x$k',
        d
            .copyWith(
              proportions: Proportions(height: k, legs: k),
            )
            .toSpec(),
      ),
];

void main() {
  test('the sample spans small to tall', () {
    final hs = [for (final (_, s) in _sample()) s.height];
    expect(hs.reduce(math.min), lessThan(1.1));
    expect(hs.reduce(math.max), greaterThan(2.0));
  });

  test('every character fits every seat of every vehicle', () {
    final people = _sample();
    final bad = <String>[];
    for (final c in chassisIds) {
      for (final b in bodyIds) {
        for (final seats in ['1', '2']) {
          final d = VehicleKit.repair(
            VehicleDesign(parts: {'chassis': c, 'body': b, 'seats': seats}),
          );
          final m = buildVehicleModel(d);
          final info = m.info;
          final where = '$c+$b, $seats seat(s)';
          expect(info.seats.length, int.parse(seats), reason: where);
          for (final seat in info.seats) {
            for (final (name, s) in people) {
              final hip = seat.hip;
              // Hips: the joint over the cushion, the hips' width on it.
              final mount = m.shape.mount;
              final onX =
                  hip.x > mount.hipX - 0.13 && hip.x < mount.hipX + 0.22;
              final halfHips = s.legX + 0.06;
              // (The narrower seat, the racing one, is 0.19 each side.)
              final onZ = halfHips <= 0.19;
              if (!onX ||
                  !onZ ||
                  (hip.y - seat.cushionY - Mount.hipLift).abs() > 1e-6) {
                bad.add('$where: $name hips off the seat');
              }
              // Head.
              final headTop = hip.y + (s.height - s.hipsY);
              final roof = info.roofUnderside;
              if (roof != null && headTop + 0.02 > roof) {
                bad.add(
                  '$where: $name head at ${headTop.toStringAsFixed(2)} '
                  'hits the roof at ${roof.toStringAsFixed(2)}',
                );
              }
              // Legs: from the thigh's root to the pedals.
              final thigh = s.legTopY - s.kneeY, shin = s.kneeY - s.ankleY;
              final root = hip.clone()..y -= s.hipsY - s.legTopY;
              final p = info.pedals;
              final pedalY = p.max.y;
              final near = math.sqrt(
                math.pow(p.min.x - root.x, 2) + math.pow(pedalY - root.y, 2),
              );
              if (near > thigh + shin + 0.04) {
                bad.add(
                  '$where: $name legs (${(thigh + shin).toStringAsFixed(2)}) '
                  'do not reach the pedals (${near.toStringAsFixed(2)})',
                );
              }
              // A long leg bends: its knee (2-bone, knee up) at the far
              // end of the pedal area stays under any roof.
              final far = math.sqrt(
                math.pow(p.max.x - root.x, 2) + math.pow(pedalY - root.y, 2),
              );
              final reach = math.min(far, thigh + shin - 1e-6);
              final a =
                  (thigh * thigh - shin * shin + reach * reach) / (2 * reach);
              final rise = math.sqrt(math.max(0, thigh * thigh - a * a));
              final kneeY = root.y + rise;
              if (roof != null && kneeY > roof) {
                bad.add('$where: $name knee hits the roof');
              }
            }
          }
          // The pedal area is in the cockpit, in front of the seat.
          expect(
            info.pedals.min.x,
            greaterThan(info.seats.first.hip.x),
            reason: where,
          );
          expect(info.pedals.max.x, lessThan(m.shape.mount.ck1), reason: where);
        }
      }
    }
    expect(bad, isEmpty, reason: bad.take(20).join('\n'));
  });
}
