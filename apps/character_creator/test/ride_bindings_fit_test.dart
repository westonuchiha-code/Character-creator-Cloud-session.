// A snowboard's bindings fitted to the rider's shoes (ride_kit's
// RideFoot): on every base, in every kind of shoe (low, puffy, tall and
// booted) and every binding style, the exported ride .glb has no part
// of its bindings hidden inside the shoe standing in them, the highback
// up behind the heel and a strap over the shoe's top, so the rider reads
// as strapped in. With no rider the bindings are as they were.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

import 'equip_fit_common.dart' show equipBases;
import 'ride_common.dart';

/// Low, puffy, tall and booted (as the trouser hems are checked on).
const _shoes = [
  'skate', 'platform', 'shoe_skate_puffy', 'shoe_sneaker_white_chunky', //
  'shoe_platform_hi_quilted', 'shoe_work_boot_timber',
];

void main() {
  for (final (name, base) in equipBases) {
    test('$name: bindings fitted to every shoe', () async {
      final problems = <String>[];
      for (final shoe in [null, ..._shoes]) {
        final d = shoe == null ? base : base.copyWith(shoes: shoe);
        if (shoe != null && d.validate().isNotEmpty) continue;
        final s = d.toSpec();
        final foot = rideFootOf(s);
        // (The sole's middle the moves stand it on.)
        expect(foot.heelBack, greaterThan(0.05));
        for (final length in ['kid', 'long']) {
          for (final style in ['strap', 'shell', 'plate']) {
            final board = RideKit.repair(
              skateboardType.start.copyWith(
                parts: {
                  ...skateboardType.start.parts,
                  'rideOn': 'snow',
                  'length': length,
                  'bindings': style,
                },
              ),
            );
            final glb = exportRideGlb(
              buildRideModel(board, FacetLook.ps1, const {}, foot),
            );
            for (final p in await bindingsOffShoe(glb, s)) {
              problems.add('${d.shoes} $length $style: $p');
            }
          }
        }
      }
      expect(problems, isEmpty, reason: '${problems.length}');
    });
  }

  test('the fit is in the .glb and comes back out', () {
    final s = equipBases.first.$2.toSpec();
    final foot = rideFootOf(s);
    final board = RideKit.repair(
      skateboardType.start.copyWith(
        parts: {...skateboardType.start.parts, 'rideOn': 'snow'},
      ),
    );
    final m = buildRideModel(board, FacetLook.ps1, const {}, foot);
    expect(m.attach.snow!.fitTo, same(foot));
    expect(RideFoot.fromJson(foot.toJson()).toJson(), foot.toJson());
    // No rider: the board on its own, no fit in its file.
    final alone = buildRideModel(board, FacetLook.ps1);
    expect(alone.attach.snow!.fitTo, isNull);
  });
}
