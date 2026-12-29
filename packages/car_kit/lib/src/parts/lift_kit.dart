/// The suspension that shows under a car lifted high (the ride heights of
/// [liftKitFrom] and over): a solid axle at each end between the wheels,
/// truss arms from it to the frame, long coils over shocks up to the body
/// and the shafts between. Stood on the finished car (its underside probed
/// from below), so one builder serves every body.
part of 'weapons_build.dart';

/// The half of an axle that stays with the wheel [wheel] ('front.right').
String axleNodeOf(String wheel) => 'axle.$wheel';

/// The lift kit of a car standing [ride] over stock on [w] (empty: not
/// lifted that far), its painted parts in [paint]:
///  * `axle.<wheel>`: each wheel's half of its axle, half the housing,
///    the brackets and the shock's rod; it stays with its wheel (it does
///    not steer);
///  * `lift.springs`, `lift.arms`, `lift.shafts`: the body's.
List<CarPiece> buildLiftKit(
  WheelSpec w,
  CarMounts m, {
  required List<CarPiece> car,
  required int paint,
}) {
  if (w.ride < liftKitFrom) return const [];
  final below = _Skin(
    [
      for (final p in car)
        if (!p.unsprung) p,
    ],
    1,
    -1,
    cabin: true,
  );
  // The lowest of the car over a square round a point.
  double floor(double x, double z, double r) {
    double? low;
    for (final dx in [-r, 0.0, r]) {
      for (final dz in [-r, 0.0, r]) {
        final y = below.at(x + dx, z + dz);
        if (y != null && (low == null || y < low)) low = y;
      }
    }
    return low ?? w.ride + m.cabin.floorY - 0.05;
  }

  final room = 'tex:${registerWeaponTexture(WeaponFinish.painted)}';
  final out = <CarPiece>[];
  void add(String name, Facets f, {Vector3? at}) {
    final mesh = f.build();
    final o = at ?? Vector3.zero();
    final v = mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      v[i] -= o.x;
      v[i + 1] -= o.y;
      v[i + 2] -= o.z;
    }
    _tint(mesh, paint);
    out.add(
      CarPiece(
        name,
        mesh,
        position: o.clone(),
        room: room,
        extra: true,
        unsprung: at != null,
      ),
    );
  }

  // A long bar in short lengths, end to end: a renderer that sorts by each
  // face's middle draws it in order beside the pipes and axles it passes.
  void run(Facets f, Vector3 a, Vector3 b, double t, Cover cover) {
    final n = ((b - a).length / 0.12).ceil();
    Vector3 at(int i) => a + (b - a) * (i / n);
    for (var i = 0; i < n; i++) {
      final first = i == 0, last = i == n - 1;
      f.bar(
        at(i),
        at(i + 1),
        t,
        cover,
        open: first && last
            ? ''
            : first
            ? 'last'
            : last
            ? 'first'
            : 'both',
      );
    }
  }

  final springs = Facets(page: weaponPage), arms = Facets(page: weaponPage);
  final shafts = Facets(page: weaponPage);
  final arches = [
    for (final a in m.arches)
      if (a.side != CarSide.centre) a,
  ];
  final xs = arches.map((a) => a.hub.x);
  final front = xs.reduce(math.max), rear = xs.reduce(math.min);
  final middle = (front + rear) / 2, reach = (front - rear) * 0.27;
  final hubs = {
    for (final p in car)
      if (p.wheel) p.name: p.position,
  };
  for (final a in arches) {
    final id = wheelIdOf(a), s = a.side.sign;
    final hub =
        hubs['wheel.$id'] ?? Vector3(a.hub.x, w.reach, a.hub.z + s * w.offset);
    final x = hub.x, y = hub.y;
    // Toward the car's middle.
    final way = x > middle ? -1.0 : 1.0;
    // (The wheel's inner face; clear of a front tyre at full lock.)
    final zi = hub.z.abs() - w.h * math.cos(w.camber) - 0.012;
    final zs = zi - (a.steers ? 0.1 : 0.065);
    final za = zi - (a.steers ? 0.26 : 0.17);
    final over = floor(x, 0, 0.09);
    // The housing, as big as there is room for under the car.
    final big = (over - y - 0.012).clamp(0.045, 0.092);
    final tube = math.min(0.03, big * 0.6);

    final half = Facets(page: weaponPage);
    List<Vector3> ring(double z, double r) => [
      for (var k = 0; k < 6; k++)
        Vector3(
          x + r * math.cos(math.pi * (2 * k + 1) / 6),
          y + r * math.sin(math.pi * (2 * k + 1) / 6),
          s * z,
        ),
    ];
    half.loft(
      [
        ring(0, big),
        ring(0.05, big * 0.92),
        ring(0.1, tube * 1.25),
        ring(0.13, tube),
        ring(zi - 0.02, tube),
      ],
      _steel,
      open: 'both',
    );
    // The knuckle at the wheel.
    half.box(
      Vector3(x - 0.05, y - 0.06, math.min(s * (zi - 0.035), s * zi)),
      Vector3(x + 0.05, y + 0.06, math.max(s * (zi - 0.035), s * zi)),
      _coat,
    );
    // The brackets the arms and the shock stand on.
    half.box(
      Vector3(x - tube - 0.022, y - 0.055, s * za - 0.02),
      Vector3(x + tube + 0.022, y + tube + 0.022, s * za + 0.02),
      _coat,
    );
    half.box(
      Vector3(x - 0.055, y + tube * 0.6, s * zs - 0.05),
      Vector3(x + 0.055, y + tube * 0.6 + 0.024, s * zs + 0.05),
      _coat,
    );
    // The steering's bar (ahead of the axle, out of the arms' way).
    if (a.steers) {
      half.bar(
        Vector3(x - way * (big + 0.03), y - 0.01, 0),
        Vector3(x - way * (big + 0.03), y - 0.01, s * (zi - 0.02)),
        0.026,
        _bright,
      );
    }

    // The coil over its shock, up to the body.
    final foot = y + tube * 0.6 + 0.024;
    final head = floor(x, s * zs, 0.045) - 0.006;
    final tall = head - foot;
    if (tall > 0.05) {
      final c = Vector3(x, 0, s * zs);
      Vector3 at(double h) => Vector3(c.x, h, c.z);
      half.bar(at(foot), at(foot + tall * 0.6), 0.02, _bright);
      springs.bar(
        at(foot + tall * 0.45),
        at(head - 0.01),
        0.042,
        _steel,
        open: 'last',
      );
      // Its top plate.
      springs.box(
        Vector3(x - 0.055, head - 0.02, c.z - 0.05),
        Vector3(x + 0.055, head, c.z + 0.05),
        _coat,
      );
      final turns = (tall / 0.055).round().clamp(2, 8), n = turns * 5;
      const r = 0.045, bar = 0.017;
      final from = foot + bar / 2, rise = (tall - 0.02 - bar) / n;
      Vector3 coil(int i) => Vector3(
        c.x + r * math.cos(2 * math.pi * i / 5),
        from + rise * i,
        c.z + r * math.sin(2 * math.pi * i / 5),
      );
      for (var i = 0; i < n; i++) {
        springs.bar(coil(i), coil(i + 1), bar, _coat, open: 'both');
      }
    }

    // The truss arm: two bars to one place on the frame, a strut between.
    final fx = x + way * reach, fz = s * za * 0.92;
    final under = floor(fx, fz, 0.03) - 0.004;
    final eye = Vector3(fx, under - 0.045, fz);
    arms.box(
      Vector3(fx - 0.04, under - 0.075, fz - 0.024),
      Vector3(fx + 0.04, under, fz + 0.024),
      _coat,
    );
    final low = Vector3(x + way * (tube + 0.01), y - 0.035, s * za);
    final up = Vector3(x + way * (tube + 0.01), y + tube, s * za);
    run(arms, low, eye - Vector3(0, 0.018, 0), 0.026, _coat);
    run(arms, up, eye + Vector3(0, 0.018, 0), 0.026, _coat);
    for (final (p, q) in [(0.3, 0.3), (0.3, 0.55)]) {
      arms.bar(
        low + (eye - Vector3(0, 0.018, 0) - low) * p,
        up + (eye + Vector3(0, 0.018, 0) - up) * q,
        0.016,
        _coat,
      );
    }
    add(axleNodeOf(id), half, at: Vector3(x, y, hub.z));

    // The shaft from the car's middle, once to an axle.
    if (a.side == CarSide.right) {
      final joint = Vector3(
        middle - way * 0.08,
        floor(middle - way * 0.08, 0, 0.03) - 0.034,
        0,
      );
      shafts.box(
        joint - Vector3(0.035, 0.035, 0.035),
        joint + Vector3(0.035, 0.034, 0.035),
        _steel,
      );
      shafts.bar(joint, Vector3(x + way * big * 0.8, y, 0), 0.036, _steel);
    }
  }
  add('lift.springs', springs);
  add('lift.arms', arms);
  add('lift.shafts', shafts);
  return out;
}
