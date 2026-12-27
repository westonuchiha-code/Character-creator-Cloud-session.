/// The guns themselves.
part of 'weapons_build.dart';

/// Whole rows of a tile, one a side: rows of eight texels.
Tex _row(Tex t, int k) =>
    t.h < 16 ? t : Tex(t.x, t.y + (k % (t.h ~/ 8)) * 8, t.w, 8);

/// The sides between two rings of points, each side a row of [t].
void _band(Facets f, List<Vector3> a, List<Vector3> b, Tex t) {
  final mid =
      (a.fold(Vector3.zero(), (s, v) => s + v) / a.length.toDouble() +
          b.fold(Vector3.zero(), (s, v) => s + v) / b.length.toDouble()) /
      2.0;
  for (var k = 0; k < a.length; k++) {
    final k1 = (k + 1) % a.length;
    final q = [a[k], b[k], b[k1], a[k1]];
    final out = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0 - mid;
    f.face(q, Whole(_row(t, k)), toward: out);
  }
}

/// A round bar from [a] to [b] ([ra], [rb] its radii), [n] sided, its
/// sides [t]; [capA], [capB]: its ends' pictures (null: left open, where
/// nobody sees them).
void _cyl(
  Facets f,
  Vector3 a,
  Vector3 b,
  double ra,
  double rb,
  int n,
  Tex t, {
  Tex? capA,
  Tex? capB,
}) {
  final d = (b - a).normalized();
  final side =
      (d.cross(_up).length < 0.3 ? d.cross(Vector3(1, 0, 0)) : d.cross(_up))
          .normalized();
  final up = side.cross(d).normalized();
  List<Vector3> ring(Vector3 c, double r) => [
    for (var k = 0; k < n; k++)
      c +
          side * (r * math.cos((k + 0.5) * 2 * math.pi / n)) +
          up * (r * math.sin((k + 0.5) * 2 * math.pi / n)),
  ];
  final ga = ring(a, ra), gb = ring(b, rb);
  _band(f, ga, gb, t);
  void cap(List<Vector3> ring, Vector3 c, double r, Tex t, Vector3 way) {
    final (mx, my) = t.mid;
    f.face(
      ring,
      Mapped(
        (p) => (
          mx + (p - c).dot(side) / r * (t.w / 2 - 0.6),
          my - (p - c).dot(up) / r * (t.h / 2 - 0.6),
        ),
      ),
      toward: way,
    );
  }

  if (capA != null) cap(ga, a, ra, capA, -d);
  if (capB != null) cap(gb, b, rb, capB, d);
}

/// A belt of rounds through [path], [half] wide each way along [across],
/// its lengths mitred where it bends.
void _belt(Facets f, List<Vector3> path, Vector3 across, double half) {
  const t = 0.007;
  final n = [
    for (var i = 0; i + 1 < path.length; i++)
      across.cross(path[i + 1] - path[i]).normalized(),
  ];
  // (Half its thickness at each point: along the bend's middle.)
  final off = [
    for (var i = 0; i < path.length; i++)
      if (i == 0)
        n.first * t
      else if (i == path.length - 1)
        n.last * t
      else
        (n[i - 1] + n[i]) * (t / (1 + n[i - 1].dot(n[i]))),
  ];
  for (var i = 0; i + 1 < path.length; i++) {
    final a = path[i], b = path[i + 1], oa = off[i], ob = off[i + 1];
    for (final s in const [1.0, -1.0]) {
      final w = across * half;
      f.face(
        [a + w + oa * s, b + w + ob * s, b - w + ob * s, a - w + oa * s],
        const Whole(rounds),
        toward: n[i] * s,
      );
      final e = across * (s * half);
      f.face(
        [a + e + oa, b + e + ob, b + e - ob, a + e - oa],
        Whole(_row(brass, 0)),
        toward: e,
      );
    }
  }
}

/// A bar across the pitch pivot out to [far] each side, [lo] to [hi]
/// high, [w] half its width: cut where a yoke's cheeks and trunnions are
/// ([half]: the yoke's), so that nothing runs through anything.
void _crossbar(
  _Rig r,
  double half,
  double far,
  double w,
  double lo,
  double hi,
) {
  final past = half + 0.0245;
  for (final (a, b) in [
    (-far, -past),
    (0.001 - half, half - 0.001),
    (past, far),
  ]) {
    r.gun.box(r.g(-w, lo, a), r.g(w, hi, b), _coat);
  }
}

/// The fork a gun tilts in: a turning head on the yaw pivot, two cheeks
/// up to the pitch pivot [up] over it, [half] from the middle each way,
/// a trunnion through each.
void _yoke(_Rig r, double up, double half, {double k = 1}) {
  final f = r.mount, w = 0.036 * k, t = 0.011 * k;
  final head = 0.016 * k;
  _cyl(
    f,
    r.y(0, 0.002, 0),
    r.y(0, head, 0),
    half * 0.85,
    half * 0.8,
    10,
    steel,
  );
  f.box(
    r.y(-w, head + 0.001, -half - t),
    r.y(w, head + 0.016 * k, half + t),
    _coat,
  );
  for (final s in const [1.0, -1.0]) {
    final z0 = s * (half + 0.0005), z1 = s * (half + t);
    List<Vector3> ring(double z) => [
      r.y(-w, head + 0.017 * k, z),
      r.y(w, head + 0.017 * k, z),
      r.y(w * 0.75, up + 0.012 * k, z),
      r.y(-w * 0.75, up + 0.012 * k, z),
    ];
    f.loft([ring(z0), ring(z1)], _coat);
    _cyl(
      f,
      r.y(0, up, z1 + s * 0.0005),
      r.y(0, up, z1 + s * 0.012 * k),
      0.021 * k,
      0.018 * k,
      8,
      steel,
      capB: bright,
    );
  }
}

/// A belt-fed machine gun lying at [o] from the pitch pivot (its pivot
/// under its receiver), [k] its size: receiver, feed cover, sights, a
/// drilled sleeve [sleeveLong], the barrel [barrel] on past it, grips at
/// the back, an ammunition box on its [side] (-1: its left) with the
/// belt running in. [slim]: a lighter gun, its box slung lower.
void _machineGun(
  _Rig r,
  Vector3 o,
  double k, {
  double side = -1,
  required double sleeveLong,
  required double barrel,
  bool slim = false,
}) {
  final f = r.gun;
  Vector3 g(double x, double y, double z) =>
      r.g(o.x + x * k, o.y + y * k, o.z + z * k);
  void box(
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Cover c, {
    Map<String, Cover> covers = const {},
    Set<String> skip = const {},
  }) => f.box(g(x0, y0, z0), g(x1, y1, z1), c, covers: covers, skip: skip);
  const flank = {'+z': Whole(coatSide), '-z': Whole(coatSide)};
  // The cradle it is clamped in.
  box(-0.07, 0.11, slim ? 0.0 : -0.012, 0.03, -0.03, 0.03, _steel);
  // The receiver.
  box(-0.24, 0.14, 0.032, 0.15, -0.045, 0.045, _coat, covers: flank);
  // The feed cover, its front edge sloped down.
  f.loft([
    for (final z in const [-0.041, 0.041])
      [
        g(-0.1, 0.151, z),
        g(0.136, 0.151, z),
        g(0.12, 0.17, z),
        g(-0.09, 0.182, z),
      ],
  ], _coat);
  // The rear sight on its block; the front one on the sleeve.
  box(-0.165, -0.135, 0.151, 0.172, -0.018, 0.018, _steel);
  for (final z in const [-0.013, 0.013]) {
    box(-0.155, -0.145, 0.173, 0.198, z - 0.004, z + 0.004, _steel);
  }
  // The bolt handle, on the side away from the belt.
  box(-0.05, -0.034, 0.1, 0.114, -side * 0.046, -side * 0.085, _bright);
  // The back plate, two hand grips in their frame.
  box(-0.258, -0.241, 0.025, 0.158, -0.052, 0.052, _steel);
  for (final z in const [-0.036, 0.036]) {
    _cyl(
      f,
      g(-0.312, 0.046, z),
      g(-0.312, 0.138, z),
      0.0145 * k,
      0.0145 * k,
      6,
      grip,
    );
  }
  box(-0.33, -0.259, 0.034, 0.045, -0.052, 0.052, _steel);
  box(-0.33, -0.259, 0.139, 0.15, -0.052, 0.052, _steel);
  // The sleeve, the barrel, its muzzle.
  final y = 0.088, s0 = 0.141, s1 = s0 + sleeveLong;
  final rs = slim ? 0.031 : 0.036, rb = slim ? 0.013 : 0.0165;
  const hole = 0.029;
  _cyl(
    f,
    g(s0, y, 0),
    g(s0 + 0.03, y, 0),
    (rs + 0.007) * k,
    (rs + 0.007) * k,
    8,
    steel,
    capB: steel,
  );
  // (Sleeve lengths of six holes.)
  final cuts = math.max(1, (sleeveLong - 0.03) ~/ (hole * 5));
  for (var i = 0; i < cuts; i++) {
    final len = (sleeveLong - 0.03) / cuts;
    _cyl(
      f,
      g(s0 + 0.031 + len * i, y, 0),
      g(s0 + 0.031 + len * (i + 1), y, 0),
      rs * k,
      rs * k,
      8,
      sleeve,
      capB: i == cuts - 1 ? steel : null,
    );
  }
  box(
    s1 - 0.022,
    s1 - 0.012,
    y + rs + 0.001,
    y + rs + 0.03,
    -0.004,
    0.004,
    _steel,
  );
  final b0 = s1 + 0.002, b1 = b0 + barrel;
  _cyl(f, g(b0, y, 0), g(b1, y, 0), rb * k, rb * 0.9 * k, 8, steel);
  final rm = slim ? 0.024 : 0.025;
  _cyl(
    f,
    g(b1 + 0.0005, y, 0),
    g(b1 + 0.05, y, 0),
    rm * k,
    rm * 0.92 * k,
    8,
    steel,
    capA: steel,
    capB: bore,
  );
  r.muzzles.add(
    WeaponPoint(
      'pitch',
      g(b1 + 0.05, y, 0),
      Vector3(1, 0, 0),
      size: 2 * rb * 0.7 * k,
    ),
  );
  r.ejects.add(
    WeaponPoint(
      'pitch',
      g(0.02, 0.05, -side * 0.05),
      Vector3(0, -0.5, -side * r.flip).normalized(),
    ),
  );
  // The ammunition box on its bracket, a belt over into the feed.
  final (x0, x1) = slim ? (-0.12, 0.1) : (-0.05, 0.13);
  final top = slim ? 0.06 : 0.085, low = slim ? -0.13 : -0.085;
  final zi = side * (slim ? 0.108 : 0.096), zo = side * (slim ? 0.2 : 0.19);
  box(
    x0,
    x1,
    low,
    top,
    zi,
    zo,
    const Whole(ammoSide),
    covers: const {'+y': Whole(ammoTop)},
  );
  box(0.0, 0.05, 0.034, 0.048, side * 0.046, side * (zi.abs() - 0.001), _steel);
  final m = (x0 + x1) / 2 + 0.02, zc = (zi + zo) / 2;
  final across = Vector3(1, 0, 0);
  _belt(
    f,
    [
      g(m, top + 0.002, zc),
      g(m, top + 0.05, zc - side * 0.004),
      g(m, 0.148, side * 0.088),
      g(m, 0.13, side * 0.047),
    ],
    across,
    0.034 * k,
  );
}

/// A six-barrel gun, its pivot in the middle of its housing, [k] its
/// size: the barrels in their clamps spin together. [belt]: rounds
/// hanging down from its feeder to a can beside its foot; [handle]: a
/// carry handle over it, else two cooling pods at its sides.
void _minigun(_Rig r, double k, {required bool belt, required bool handle}) {
  final f = r.gun;
  Vector3 g(double x, double y, double z) => r.g(x * k, y * k, z * k);
  void box(
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Cover c, {
    Map<String, Cover> covers = const {},
  }) => f.box(g(x0, y0, z0), g(x1, y1, z1), c, covers: covers);
  // The housing, the motor behind it, the cradle under.
  _cyl(
    f,
    g(-0.05, 0, 0),
    g(0.09, 0, 0),
    0.062 * k,
    0.062 * k,
    10,
    coatSide,
    capA: steel,
    capB: dark,
  );
  _cyl(f, g(-0.105, 0, 0), g(-0.051, 0, 0), 0.04 * k, 0.052 * k, 10, steel);
  _cyl(
    f,
    g(-0.19, 0, 0),
    g(-0.106, 0, 0),
    0.036 * k,
    0.036 * k,
    8,
    coat,
    capA: nozzle,
  );
  box(-0.03, 0.06, -0.085, -0.0635, -0.03, 0.03, _steel);
  // The feeder on its left.
  box(
    -0.035,
    0.05,
    -0.03,
    0.04,
    -0.118,
    -0.064,
    _coat,
    covers: const {'-z': Whole(coatPlate), '+z': Whole(coatPlate)},
  );
  // The barrels: three lengths each between the clamps.
  final spin = r.spinAt = r.pitchAt.clone();
  final b = r.part('barrels', 'spin');
  const clamps = [0.1, 0.27, 0.45], thin = 0.016, ends = 0.51;
  const ring = 0.0345, rb = 0.0125;
  for (final (i, x) in clamps.indexed) {
    _cyl(
      b,
      g(x, 0, 0),
      g(x + thin, 0, 0),
      (i == 0 ? 0.052 : 0.05) * k,
      (i == 0 ? 0.052 : 0.05) * k,
      10,
      bright,
      capA: steel,
      capB: steel,
    );
  }
  for (var n = 0; n < 6; n++) {
    final a = (n + 0.5) * math.pi / 3;
    final y = ring * math.sin(a), z = ring * math.cos(a);
    for (var i = 0; i < 3; i++) {
      final x0 = clamps[i] + thin + 0.0005;
      final x1 = i == 2 ? ends : clamps[i + 1] - 0.0005;
      _cyl(
        b,
        g(x0, y, z),
        g(x1, y, z),
        rb * k,
        rb * k,
        5,
        steel,
        capB: i == 2 ? bore : null,
      );
    }
  }
  // (The hub the barrels turn on, in the gap by the housing.)
  _cyl(b, g(0.0905, 0, 0), g(0.0995, 0, 0), 0.03 * k, 0.03 * k, 8, steel);
  // (It fires from the barrel at the top: over the gun's middle line.)
  r.muzzles.add(
    WeaponPoint(
      'pitch',
      spin + Vector3(ends * k, ring * k, 0),
      Vector3(1, 0, 0),
      size: 2 * rb * 0.6 * k,
    ),
  );
  r.ejects.add(
    WeaponPoint(
      'pitch',
      g(0.01, -0.03, -0.12),
      Vector3(0, -0.6, -r.flip).normalized(),
    ),
  );
  if (handle) {
    for (final x in const [-0.035, 0.06]) {
      box(x - 0.007, x + 0.007, 0.0615, 0.108, -0.009, 0.009, _steel);
    }
    _cyl(
      f,
      g(-0.055, 0.117, 0),
      g(0.1, 0.117, 0),
      0.0135 * k,
      0.0135 * k,
      6,
      grip,
      capA: dark,
      capB: dark,
    );
    // (A sight ahead of it.)
    box(0.0685, 0.0845, 0.0615, 0.09, -0.016, 0.016, _steel);
  } else {
    // A round pod under each side of the housing (its drive and its
    // rounds), as the photo's.
    _cyl(
      f,
      g(-0.1, -0.012, 0.1),
      g(0.03, -0.012, 0.1),
      0.034 * k,
      0.034 * k,
      8,
      coatSide,
      capA: nozzle,
      capB: dark,
    );
    box(-0.05, -0.01, 0.064, 0.09, -0.028, 0.028, _coat);
  }
  if (!belt) return;
  // The belt hangs from the feeder to a can on the turning head.
  final can = r.mount;
  const cz = -0.17;
  final foot = r.yawAt.y - r.pitchAt.y;
  double down(double t) => (foot + t) / k;
  can.box(
    g(-0.045, down(0.018), cz - 0.04),
    g(0.065, down(0.085), cz + 0.04),
    const Whole(ammoSide),
    covers: const {'+y': Whole(ammoTop)},
  );
  can.box(
    g(-0.02, down(0.002), cz - 0.03),
    g(0.04, down(0.016), -0.075),
    _steel,
  );
  _belt(
    f,
    [
      g(0.008, 0.02, -0.1185),
      g(0.008, 0.018, -0.15),
      g(0.008, -0.012, -0.174),
      g(0.008, down(0.088), cz),
    ],
    Vector3(1, 0, 0),
    0.032 * k,
  );
}

/// A low armoured turret: its hull and cheeks turn, a short thick cannon
/// tilts between the cheeks. [half]: how wide the hull may be.
void _turret(_Rig r, double half) {
  final f = r.mount, h = half;
  _cyl(
    f,
    r.y(0, 0.002, 0),
    r.y(0, 0.03, 0),
    math.min(0.175, h + 0.01),
    math.min(0.165, h),
    12,
    steel,
    capB: steel,
  );
  // The hull: sloped armour, wider at its foot.
  const y0 = 0.032, ym = 0.09, y1 = 0.185;
  List<Vector3> ring(double y, double xr, double xf, double z, double c) => [
    r.y(xf, y, z - c),
    r.y(xf - c, y, z),
    r.y(xr + c, y, z),
    r.y(xr, y, z - c),
    r.y(xr, y, -z + c),
    r.y(xr + c, y, -z),
    r.y(xf - c, y, -z),
    r.y(xf, y, -z + c),
  ];
  f.loft(
    [
      ring(y0, -0.2, 0.07, h * 0.94, 0.03),
      ring(ym, -0.23, 0.085, h, 0.04),
      ring(y1, -0.17, 0.03, h * 0.68, 0.035),
    ],
    _coat,
    open: 'first',
  );
  // The hatch, the sight box beside it.
  _cyl(
    f,
    r.y(-0.1, y1 + 0.001, h * 0.18),
    r.y(-0.1, y1 + 0.016, h * 0.18),
    h * 0.36,
    h * 0.33,
    10,
    steel,
    capB: coatPlate,
  );
  f.box(
    r.y(-0.05, y1 + 0.001, -h * 0.6),
    r.y(0.02, y1 + 0.058, -h * 0.24),
    _coat,
    covers: const {'+x': Whole(lens)},
  );
  // The bin behind.
  f.box(
    r.y(-0.31, 0.06, -h * 0.72),
    r.y(-0.231, 0.15, h * 0.72),
    const Whole(ammoSide),
    covers: const {'+y': Whole(ammoTop), '-z': _dark, '+z': _dark},
  );
  // The cheeks, a trunnion boss on each.
  const px = 0.16, py = 0.1;
  final cz = math.min(0.085, h * 0.55);
  for (final s in const [1.0, -1.0]) {
    List<Vector3> plate(double z) => [
      r.y(0.09, 0.036, z),
      r.y(px + 0.03, 0.036, z),
      r.y(px + 0.075, py - 0.012, z),
      r.y(px + 0.055, py + 0.05, z),
      r.y(px - 0.03, py + 0.066, z),
      r.y(0.09, py + 0.03, z),
    ];
    f.loft([plate(s * cz), plate(s * (cz + 0.022))], _coat);
    _cyl(
      f,
      r.y(px, py, s * (cz + 0.0225)),
      r.y(px, py, s * (cz + 0.036)),
      0.036,
      0.031,
      10,
      steel,
      capB: bright,
    );
  }
  // The cannon: mantlet, recoil sleeve, barrel, muzzle brake.
  final c = r.gun, m = cz - 0.004;
  _cyl(
    c,
    r.g(0, 0, -m),
    r.g(0, 0, m),
    0.055,
    0.055,
    10,
    coat,
    capA: steel,
    capB: steel,
  );
  // (Out of the drum's face: from just ahead of it.)
  _cyl(
    c,
    r.g(0.0535, 0, 0),
    r.g(0.21, 0, 0),
    0.043,
    0.039,
    10,
    coatSide,
    capB: steel,
  );
  _cyl(c, r.g(0.211, 0, 0), r.g(0.4, 0, 0), 0.028, 0.026, 10, steel);
  _cyl(
    c,
    r.g(0.401, 0, 0),
    r.g(0.43, 0, 0),
    0.044,
    0.044,
    10,
    steel,
    capA: steel,
    capB: steel,
  );
  _cyl(c, r.g(0.431, 0, 0), r.g(0.445, 0, 0), 0.03, 0.03, 10, dark);
  _cyl(
    c,
    r.g(0.446, 0, 0),
    r.g(0.49, 0, 0),
    0.044,
    0.04,
    10,
    steel,
    capA: steel,
    capB: bigBore,
  );
  r.muzzles.add(
    WeaponPoint('pitch', r.g(0.49, 0, 0), Vector3(1, 0, 0), size: 0.05),
  );
  r.ejects.add(
    WeaponPoint('yaw', r.y(-0.2, 0.12, h), Vector3(0, 0.4, 1).normalized()),
  );
}

/// Boxes of rocket tubes on a crossbeam: two of four with room for them
/// ([wide]), else one of six. Every tube is a real one, a rocket in it.
void _rocketRack(_Rig r, bool wide) {
  final f = r.gun;
  const cell = 0.112, wall = 0.014, long = 0.42, x1 = 0.24;
  const x0 = x1 - long;
  final up = r.pitchAt.y - r.yawAt.y;
  _yoke(r, up, 0.05);
  void rack(double z, int across, int high, double low) {
    final w = across * cell + (across + 1) * wall;
    final h = high * cell + (high + 1) * wall;
    final z0 = z - w / 2, y0 = low;
    // (Outside: five faces; the front is the frame round the tubes.)
    f.box(
      r.g(x0, y0, z0),
      r.g(x1, y0 + h, z0 + w),
      const Whole(coatPlate),
      covers: const {'+z': Whole(coatSide), '-z': Whole(coatSide), '-x': _dark},
      skip: const {'+x'},
    );
    void bar(double ya, double yb, double za, double zb) => f.face(
      [r.g(x1, yb, za), r.g(x1, yb, zb), r.g(x1, ya, zb), r.g(x1, ya, za)],
      _steel,
      toward: Vector3(1, 0, 0),
    );
    for (var i = 0; i <= high; i++) {
      final y = y0 + i * (cell + wall);
      bar(y, y + wall, z0, z0 + w);
    }
    for (var i = 0; i < high; i++) {
      final ya = y0 + wall + i * (cell + wall), yb = ya + cell;
      for (var j = 0; j <= across; j++) {
        final za = z0 + j * (cell + wall);
        bar(ya, yb, za, za + wall);
      }
      for (var j = 0; j < across; j++) {
        final za = z0 + wall + j * (cell + wall), zb = za + cell;
        // The tube: its four walls and its back, dark inside.
        final back = x0 + 0.02;
        Vector3 q(double x, int k) => switch (k % 4) {
          0 => r.g(x, ya, za),
          1 => r.g(x, ya, zb),
          2 => r.g(x, yb, zb),
          _ => r.g(x, yb, za),
        };
        final mid = r.g((x1 + back) / 2, (ya + yb) / 2, (za + zb) / 2);
        for (var k = 0; k < 4; k++) {
          final p = [q(x1, k), q(back, k), q(back, k + 1), q(x1, k + 1)];
          final c = (p[0] + p[2]) / 2.0;
          f.face(p, _dark, toward: mid - c);
        }
        f.face(
          [for (var k = 0; k < 4; k++) q(back, k)],
          const Whole(nozzle),
          toward: Vector3(1, 0, 0),
        );
        final at = r.g(x1 - 0.17, (ya + yb) / 2, (za + zb) / 2);
        final n = r.rockets.length + 1;
        final rk = r.part('rocket.$n', 'pitch', at: at);
        _rocket(rk, at, 0.35, 0.041, fins: 0);
        r.rockets.add(WeaponRocket('${r.id}.rocket.$n', at, 0.35));
        r.muzzles.add(
          WeaponPoint(
            'pitch',
            r.g(x1, (ya + yb) / 2, (za + zb) / 2),
            Vector3(1, 0, 0),
            size: cell,
          ),
        );
      }
    }
  }

  if (wide) {
    const half = (2 * cell + 3 * wall) / 2;
    const z = 0.085 + half;
    _crossbar(r, 0.05, 0.0835, 0.03, -0.028, 0.028);
    for (final s in const [1.0, -1.0]) {
      rack(s * z, 2, 2, -half);
    }
    // (A sight on the beam's middle, its glass forward.)
    f.box(
      r.g(-0.05, 0.0285, -0.035),
      r.g(0.05, 0.1, 0.035),
      _coat,
      covers: const {'+x': Whole(lens)},
    );
  } else {
    f.box(r.g(-0.03, -0.03, -0.045), r.g(0.03, 0.022, 0.045), _coat);
    rack(0, 3, 2, 0.0225);
  }
}

/// A rocket [long] with its middle at [at], [r] its radius: body, nose,
/// motor end, [fins] at its tail.
void _rocket(Facets f, Vector3 at, double long, double r, {required int fins}) {
  Vector3 p(double x, [double y = 0, double z = 0]) => at + Vector3(x, y, z);
  final a = -long / 2, b = long / 2 - r * 2.4;
  _cyl(f, p(a), p(b), r, r, 8, rocketSkin, capA: nozzle);
  // (The nose: rounded in two steps.)
  _cyl(f, p(b), p(b + r * 1.3), r, r * 0.74, 8, rocketNose);
  _cyl(
    f,
    p(b + r * 1.3),
    p(long / 2),
    r * 0.74,
    r * 0.2,
    8,
    rocketNose,
    capB: rocketNose,
  );
  for (var k = 0; k < fins; k++) {
    final t = (k + 0.5) * 2 * math.pi / fins;
    final d = Vector3(0, math.sin(t), math.cos(t));
    final n = Vector3(1, 0, 0).cross(d) * 0.0025;
    final i = r * 1.01, o = r * 2.0;
    List<Vector3> side(Vector3 e) => [
      p(a + 0.005) + d * i + e,
      p(a - 0.012) + d * o + e,
      p(a + 0.04) + d * o + e,
      p(a + 0.085) + d * i + e,
    ];
    f.loft([side(n), side(-n)], const Fitted(rocketNose, density: 140));
  }
}

/// Four finned missiles on a launch rail.
void _missileRail(_Rig r, double up) {
  _yoke(r, up, 0.034, k: 0.85);
  final f = r.gun;
  f.box(
    r.g(-0.17, -0.02, -0.022),
    r.g(0.17, 0.05, 0.022),
    _coat,
    covers: const {'+z': Whole(coatSide), '-z': Whole(coatSide)},
  );
  // (Its lock box at the back end.)
  f.box(r.g(-0.215, -0.012, -0.03), r.g(-0.1705, 0.058, 0.03), _steel);
  const rr = 0.034;
  for (final sy in const [1.0, -1.0]) {
    for (final sz in const [1.0, -1.0]) {
      final y = 0.05 + sy * 0.05, z = sz * 0.082;
      // (A lug to each.)
      f.box(
        r.g(-0.05, sy > 0 ? 0.03 : -0.013, sz * 0.0225),
        r.g(0.05, sy > 0 ? 0.043 : 0.0, sz * 0.046),
        _steel,
      );
      final at = r.g(0.03, y + 0.02, z);
      final n = r.rockets.length + 1;
      final k = r.part('rocket.$n', 'pitch', at: at);
      _rocket(k, at, 0.44, rr, fins: 4);
      r.rockets.add(WeaponRocket('${r.id}.rocket.$n', at, 0.44));
      r.muzzles.add(
        WeaponPoint(
          'pitch',
          at + Vector3(0.22, 0, 0),
          Vector3(1, 0, 0),
          size: 2 * rr,
        ),
      );
    }
  }
}

/// Two big cannons over a cluttered breech, one higher and further
/// forward; [k] narrows it for a narrow roof.
void _doubleCannon(_Rig r, double k) {
  final m = r.mount, f = r.gun;
  _cyl(m, r.y(0, 0.0, 0), r.y(0, 0.022, 0), 0.135, 0.13, 12, coat, capB: steel);
  final px = r.pitchAt.x - r.yawAt.x, py = r.pitchAt.y - r.yawAt.y;
  final cz = 0.128 * k;
  for (final s in const [1.0, -1.0]) {
    List<Vector3> plate(double z) => [
      r.y(px - 0.09, 0.024, z),
      r.y(px + 0.09, 0.024, z),
      r.y(px + 0.045, py + 0.03, z),
      r.y(px - 0.045, py + 0.03, z),
    ];
    m.loft([plate(s * cz), plate(s * (cz + 0.018))], const Fitted(coat));
    _cyl(
      m,
      r.y(px, py, s * (cz + 0.0185)),
      r.y(px, py, s * (cz + 0.034)),
      0.034,
      0.03,
      10,
      steel,
      capB: bright,
    );
  }
  // The breech block and what is piled on it.
  final h = cz - 0.006;
  f.box(
    r.g(-0.27, -0.055, -h),
    r.g(0.1, 0.085, h),
    _coat,
    covers: const {'+z': Whole(coatSide), '-z': Whole(coatSide)},
  );
  f.box(r.g(-0.33, -0.035, -h * 0.8), r.g(-0.2705, 0.06, h * 0.8), _steel);
  f.box(
    r.g(-0.24, 0.086, 0.02 * k),
    r.g(-0.1, 0.17, h * 0.95),
    const Whole(ammoSide),
    covers: const {'+y': Whole(ammoTop)},
  );
  _cyl(
    f,
    r.g(-0.25, 0.118, -0.055 * k),
    r.g(0.02, 0.118, -0.055 * k),
    0.031,
    0.031,
    8,
    coatSide,
    capA: nozzle,
    capB: steel,
  );
  f.box(
    r.g(-0.07, 0.086, 0.035 * k),
    r.g(0.0, 0.135, 0.1 * k),
    _coat,
    covers: const {'+x': Whole(lens)},
  );
  // (An aerial off its back corner.)
  f.bar(
    r.g(-0.255, 0.086, -0.105 * k),
    r.g(-0.275, 0.33, -0.105 * k),
    0.006,
    _steel,
  );
  // The two barrels.
  for (final (s, y, x) in [(1.0, 0.035, 0.05), (-1.0, -0.01, 0.0)]) {
    final z = s * 0.062 * k;
    final e = x * 1.0;
    _cyl(
      f,
      r.g(0.101, y, z),
      r.g(0.24 + e, y, z),
      0.05 * k,
      0.048 * k,
      10,
      coatSide,
      capB: steel,
    );
    _cyl(
      f,
      r.g(0.241 + e, y, z),
      r.g(0.27 + e, y, z),
      0.055 * k,
      0.055 * k,
      10,
      bright,
      capA: steel,
      capB: steel,
    );
    _cyl(
      f,
      r.g(0.271 + e, y, z),
      r.g(0.52 + e, y, z),
      0.038 * k,
      0.036 * k,
      10,
      steel,
    );
    _cyl(
      f,
      r.g(0.521 + e, y, z),
      r.g(0.64 + e, y, z),
      0.046 * k,
      0.053 * k,
      10,
      coat,
      capA: steel,
      capB: bigBore,
    );
    r.muzzles.add(
      WeaponPoint(
        'pitch',
        r.g(0.64 + e, y, z),
        Vector3(1, 0, 0),
        size: 0.076 * k,
      ),
    );
  }
  // (A thin pipe looped along under each barrel, as the photo's.)
  for (final s in const [1.0, -1.0]) {
    final z = s * 0.112 * k;
    f.bar(r.g(0.101, -0.04, z), r.g(0.2, -0.04, z), 0.014, _bright);
  }
  r.ejects.add(
    WeaponPoint('pitch', r.g(-0.05, 0.03, h), Vector3(0, 0.3, 1).normalized()),
  );
}
