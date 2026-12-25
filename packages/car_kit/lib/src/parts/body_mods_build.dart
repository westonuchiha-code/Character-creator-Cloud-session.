part of 'extras_build.dart';

/// What is laid on the body's sides (extras.dart): mud flaps behind the
/// wheels, a strip along each side, ribs pressed along the lower sides.
/// All of it follows the side as built; what lies on a door moves with
/// it.
extension _BodyMods on _Extras {
  void bodyMods() {
    mudFlaps();
    sideStrips();
  }

  void mudFlaps() {
    if (e.mudFlaps == MudFlaps.none) return;
    final long = e.mudFlaps == MudFlaps.painted;
    for (final arch in m.arches) {
      final hub = arch.hub;
      final k = arch.side.sign;
      final sill = m.find(MountKind.sill, arch.side);
      // It hangs under the body behind the wheel: from the lowest of
      // what is over it there.
      final x = hub.x - arch.archRadius - 0.012;
      final half = arch.wheelWidth / 2 + (long ? 0.035 : 0.02);
      final z0 = hub.z.abs() - half, z1 = hub.z.abs() + half;
      var top = sill is LineMount ? sill.groundHeight : hub.y - 0.1;
      for (final z in [z0, (z0 + z1) / 2, z1]) {
        for (final dx in [-0.012, -0.004, 0.004]) {
          final y = _underAll.at(x + dx, k * z);
          if (y != null && y < top) top = y;
        }
      }
      top -= flushGap;
      final low = math.max(long ? 0.05 : 0.07, top - (long ? 0.26 : 0.17));
      if (top - low < 0.03) continue;
      final f = _facets();
      f.box(
        Vector3(x - 0.008, low, k > 0 ? z0 : -z1),
        Vector3(x, top, k > 0 ? z1 : -z0),
        long ? skin.plain : _black,
      );
      _add('flap.${arch.axle.name}.${arch.side.name}', f, paint: long);
    }
  }

  /// The doors on [side]: each its id and where it lies along the car.
  List<(String, double, double, double, double)> _doorsOn(CarSide side) => [
    for (final d in m.all)
      if (d is DoorMount && d.side == side && d.cut.isNotEmpty)
        (
          d.id,
          d.cut.map((p) => p.x).reduce(math.min),
          d.cut.map((p) => p.x).reduce(math.max),
          d.cut.map((p) => p.y).reduce(math.min),
          d.cut.map((p) => p.y).reduce(math.max),
        ),
  ];

  void sideStrips() {
    final strip = e.sideMoulding != SideMoulding.none;
    final ribs = e.sidePanels == SidePanels.ribbed;
    if (!strip && !ribs) return;
    for (final side in [CarSide.right, CarSide.left]) {
      final k = side.sign;
      final arches = [
        for (final a in m.arches)
          if (a.side == side) a,
      ]..sort((a, b) => b.hub.x.compareTo(a.hub.x));
      if (arches.length < 2) continue;
      final fa = arches.first, ra = arches.last;
      // Between the arches, clear of a flare round either.
      final x1 = fa.hub.x - fa.archRadius - 0.11;
      final x0 = ra.hub.x + ra.archRadius + 0.11;
      if (x1 - x0 < 0.3) continue;
      final sill = m.find(MountKind.sill, side);
      final foot = sill is LineMount ? sill.groundHeight : fa.hub.y - 0.1;
      final yStrip = math.max(fa.hub.y + fa.archRadius * 0.62, foot + 0.2);
      final probe = _side(k, glass: false);
      final doors = _doorsOn(side);
      final by = <String, Facets>{};
      final mover = <String, String?>{};
      final painted = <String>{};
      // The cuts along the car at height [y]: a strip is in lengths,
      // each on one panel.
      void lay(
        String name,
        double y,
        double h,
        double out,
        Cover cover, {
        bool paint = false,
        bool ridge = false,
      }) {
        final cuts = <double>{x0, x1};
        for (final (_, a, b, lo, hi) in doors) {
          if (y < lo || y > hi) continue;
          for (final x in [a, b]) {
            if (x > x0 + 0.03 && x < x1 - 0.03) cuts.add(x);
          }
        }
        final xs = cuts.toList()..sort();
        for (var i = 0; i + 1 < xs.length; i++) {
          final a = xs[i] + 0.008, b = xs[i + 1] - 0.008;
          if (b - a < 0.05) continue;
          final mid = (a + b) / 2;
          String? door;
          for (final (id, da, db, lo, hi) in doors) {
            if (mid > da && mid < db && y > lo && y < hi) door = id;
          }
          // (In lengths short enough to follow the side's curve.)
          final n = ((b - a) / 0.3).ceil().clamp(1, 8);
          final rings = <List<Vector3>>[];
          for (var j = 0; j <= n; j++) {
            final x = a + (b - a) * j / n;
            // (Off the side at its widest under the strip.)
            double? z;
            for (final dy in [-h / 2, 0.0, h / 2]) {
              final q = probe.at(x, y + dy);
              if (q != null && (z == null || q * k > z * k)) z = q;
            }
            if (z == null) continue;
            final zi = z + k * flushGap, zo = z + k * out;
            rings.add(
              ridge
                  // (A pressed rib: a ridge, its two faces.)
                  ? [
                      Vector3(x, y - h / 2, zi),
                      Vector3(x, y, zo),
                      Vector3(x, y + h / 2, zi),
                    ]
                  : [
                      Vector3(x, y - h / 2, zi),
                      Vector3(x, y - h / 2 + h * 0.2, zo),
                      Vector3(x, y + h / 2 - h * 0.2, zo),
                      Vector3(x, y + h / 2, zi),
                    ],
            );
          }
          if (rings.length < 2) continue;
          final key = door == null
              ? '$name.${mid > (x0 + x1) / 2 ? 'front' : 'rear'}.${side.name}'
              : '$name.$door';
          mover[key] = door;
          if (paint) painted.add(key);
          final f = by[key] ??= _facets();
          // (Its back, against the panel, is never seen.)
          for (var j = 0; j + 1 < rings.length; j++) {
            final r0 = rings[j], r1 = rings[j + 1];
            for (var q = 0; q + 1 < r0.length; q++) {
              final c = (r0[q] + r0[q + 1] + r1[q] + r1[q + 1]) / 4.0;
              f.face(
                [r0[q], r1[q], r1[q + 1], r0[q + 1]],
                cover,
                toward: Vector3(0, c.y - y, k * 0.5),
              );
            }
          }
          for (final r in [rings.first, rings.last]) {
            f.face(r, cover, toward: Vector3(r == rings.first ? -1 : 1, 0, 0));
          }
        }
      }

      if (strip) {
        lay(
          'moulding',
          yStrip,
          0.032,
          0.014,
          e.sideMoulding == SideMoulding.chrome ? _chrome : _black,
        );
      }
      if (ribs) {
        // Ribs from over the sill up to under the strip's line.
        final lo = foot + 0.07, hi = yStrip - 0.05;
        final n = ((hi - lo) / 0.05).floor().clamp(2, 5);
        final f = <(String, double)>[
          for (var i = 0; i < n; i++)
            ('ribs$i', lo + (hi - lo) * (n == 1 ? 0.5 : i / (n - 1))),
        ];
        for (final (_, y) in f) {
          lay('ribs', y, 0.026, 0.009, skin.plain, paint: true, ridge: true);
        }
      }
      for (final x in by.entries) {
        _add(
          x.key,
          x.value,
          paint: painted.contains(x.key),
          mover: mover[x.key],
        );
      }
    }
  }
}
