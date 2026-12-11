part of 'weapons.dart';

// The hilt pass: guards, grips and pommels drawn from the owner's hilt
// and pommel photos (their shapes and construction; our own drawing and
// colours), and the turned shapes they share. The frame is
// weapons_swords.dart's: the grip along z, its back end at -back, the
// guard at [_guardZ], the blade to +z, its edges up (+y) and down (-y, the
// knuckles' side), its flats +-x.

/// A shape turned about the grip's axis: [stations] (z, radius) joined
/// by rings of [sides] sides, [oval] times taller (y) than wide, each
/// side shaded as if lit from one side, every ring [twist] further round
/// than the last. [slots]: the colour of the band after a station (else
/// [slot]); [tones]: a band's side's tone instead of the shading (a
/// pattern); [bump]: a side's radius times this (flutes). The ends are
/// closed ([capLo], [capHi]) unless their radius is 0. All one piece.
void _lathe(
  _Builder b,
  List<(double, double)> stations,
  int slot, {
  int sides = 6,
  double oval = 1.15,
  double tone = 0.45,
  double twist = 0,
  int Function(int band)? slots,
  double Function(int band, int side)? tones,
  double Function(int side)? bump,
  bool capLo = true,
  bool capHi = true,
}) {
  List<Vector3> ring(int j) {
    final (z, r) = stations[j];
    return [
      for (var k = 0; k < sides; k++)
        () {
          final a = (k + 0.5) * 2 * math.pi / sides + twist * j;
          final rr = r * (bump?.call(k) ?? 1);
          return Vector3(rr * math.cos(a), rr * oval * math.sin(a), z);
        }(),
    ];
  }

  b.piece('prism', () {
    for (var j = 0; j + 1 < stations.length; j++) {
      if (stations[j].$2 <= 0 && stations[j + 1].$2 <= 0) continue;
      final a = ring(j), c = ring(j + 1);
      final inside = Vector3(0, 0, (stations[j].$1 + stations[j + 1].$1) / 2);
      final s = slots?.call(j) ?? slot;
      for (var k = 0; k < sides; k++) {
        final n = (k + 1) % sides;
        final t =
            tones?.call(j, k) ??
            tone + 0.25 * math.sin((k + 0.5) * 2 * math.pi / sides + twist * j);
        b.face([a[k], a[n], c[n], c[k]], s, inside: inside, tone: t);
      }
    }
    final last = stations.length - 1;
    for (final (on, j, dir, s) in [
      (capLo, 0, 1.0, slots?.call(0) ?? slot),
      (capHi, last, -1.0, slots?.call(last - 1) ?? slot),
    ]) {
      if (!on || stations[j].$2 <= 0) continue;
      b.face(
        ring(j),
        s,
        inside: Vector3(0, 0, stations[j].$1 + dir * 0.01),
        tone: tone,
      );
    }
  });
}

/// The stations of a grip's metal sleeve (a ferrule) at [z0] (its outer end) toward
/// [z1], [r] the grip's radius: a bevelled sleeve a little wider than
/// the grip.
List<(double, double)> _sleeve(double z0, double z1, double r) {
  final d = z1 > z0 ? 1.0 : -1.0;
  return [
    (z0, r * 0.96),
    (z0 + d * 0.003, r * 1.12),
    (z1 - d * 0.003, r * 1.12),
  ];
}

/// Which band of a grip is metal: the ferrules' three at each end.
int _ferruled(int band, int bands) =>
    band < 3 || band >= bands - 3 ? _metal : _wrap;

// ---- grips (each: the grip from -back to front, r its radius)

/// Wire-wrapped (photos 01, 02): coils of wire reading as ridged rings,
/// turn about light and dark, swelling in the middle as the option says,
/// a metal ferrule at each end.
void _wireGrip(_Builder b, double back, double r, double front, _Opts o) {
  final swell = o['swell'];
  final z0 = -back + 0.012, z1 = front - 0.012;
  final n = math.max(4, ((z1 - z0) / 0.015).round());
  final st = <(double, double)>[
    ..._sleeve(-back, z0, r),
    for (var i = 0; i <= n; i++)
      (
        z0 + (z1 - z0) * i / n,
        r *
            (1 + swell * 0.35 * math.sin(math.pi * i / n)) *
            (i.isOdd ? 0.93 : 1.0),
      ),
    ..._sleeve(front, z1, r).reversed,
  ];
  final bands = st.length - 1;
  _lathe(
    b,
    st,
    _wrap,
    slots: (j) => _ferruled(j, bands),
    tones: (j, k) =>
        (j < 3 || j >= bands - 3 ? 0.35 : (j.isOdd ? 0.3 : 0.6)) +
        0.2 * math.sin((k + 0.5) * math.pi / 3),
  );
}

/// Twisted cord (photo 02): a cable of two cords wound round the grip,
/// read as a chequer that turns a little every ring; ferrules at the
/// ends.
void _twistedGrip(_Builder b, double back, double r, double front, _Opts o) {
  final z0 = -back + 0.012, z1 = front - 0.012;
  final n = math.max(4, ((z1 - z0) / 0.014).round());
  final st = <(double, double)>[
    ..._sleeve(-back, z0, r),
    for (var i = 0; i <= n; i++) (z0 + (z1 - z0) * i / n, r * 1.04),
    ..._sleeve(front, z1, r).reversed,
  ];
  final bands = st.length - 1;
  _lathe(
    b,
    st,
    _wrap,
    twist: 0.42,
    slots: (j) => _ferruled(j, bands),
    tones: (j, k) => j < 3 || j >= bands - 3
        ? 0.35 + 0.2 * math.sin((k + 0.5) * math.pi / 3)
        : ((j + k).isEven ? 0.28 : 0.62),
  );
}

/// Scales (photos 03, 21): a grip chased with scales, the rows offset
/// like a fish's; a jewel-coloured collar at the pommel end, a metal one
/// at the guard.
void _scalesGrip(_Builder b, double back, double r, double front, _Opts o) {
  final z0 = -back + 0.01, z1 = front - 0.01;
  final n = math.max(4, ((z1 - z0) / 0.012).round());
  final st = <(double, double)>[
    ..._sleeve(-back, z0, r),
    for (var i = 0; i <= n; i++) (z0 + (z1 - z0) * i / n, r * 1.02),
    ..._sleeve(front, z1, r).reversed,
  ];
  final bands = st.length - 1;
  _lathe(
    b,
    st,
    _wrap,
    sides: 8,
    twist: math.pi / 8,
    slots: (j) => j < 3 ? _gem : (j >= bands - 3 ? _metal : _wrap),
    tones: (j, k) => j < 3 || j >= bands - 3
        ? 0.35 + 0.2 * math.sin((k + 0.5) * math.pi / 4)
        : ((j + k).isEven ? 0.3 : 0.58) +
              0.1 * math.sin((k + 0.5) * math.pi / 4),
  );
}

/// Leather with risers (photos 04, 10, 11, 26): a leather grip that
/// narrows toward the pommel, with raised rings (risers) under the
/// leather, as many as the option says.
void _leatherGrip(_Builder b, double back, double r, double front, _Opts o) {
  final n = o.i('risers');
  double at(double z) => r * (1 - 0.12 * (front - z) / (front + back));
  final st = <(double, double)>[(-back, at(-back))];
  for (var i = 1; i <= n; i++) {
    final z = -back + (front + back) * i / (n + 1);
    st.addAll([(z - 0.005, at(z)), (z, at(z) * 1.2), (z + 0.005, at(z))]);
  }
  st.add((front, r));
  _lathe(
    b,
    st,
    _wrap,
    sides: 8,
    tones: (j, k) =>
        (j % 3 == 1 && n > 0 ? 0.62 : 0.42) +
        0.22 * math.sin((k + 0.5) * math.pi / 4),
  );
}

/// Turned wood (photo 06): a squared section under the guard, then
/// bulbs turned on a lathe, then a plain shaft to the pommel. Made of
/// wood unless its material says otherwise.
void _turnedGrip(_Builder b, double back, double r, double front, _Opts o) {
  final n = o.i('bulbs');
  final lo = -back + 0.02, hi = front - 0.036;
  final st = <(double, double)>[(-back, r * 0.9), (-back + 0.008, r)];
  for (var i = 0; i < n; i++) {
    final z = lo + (hi - lo) * (i + 0.5) / n;
    st.addAll([
      (z - 0.015, r * 0.78),
      (z - 0.007, r * 1.3),
      (z + 0.007, r * 1.3),
      (z + 0.015, r * 0.78),
    ]);
  }
  st.addAll([(front - 0.03, r * 1.05), (front, r * 1.05)]);
  _lathe(b, st, _wrap, sides: 8, oval: 1.0, tone: 0.42);
}

// ---- pommels (each from the grip's end at -back; o its options)

/// Wheel pommel (photos 04, 11, 14, 22): a disc standing in the blade's
/// plane on a short neck, a raised boss at its middle, or a medallion in
/// the second colour with a jewel.
void _wheelPommel(_Builder b, double back, _Opts o) {
  final medallion = o.i('hub') == 1;
  final zc = -back - 0.036;
  const rr = 0.03;
  Vector3 at(double y, double z, double x) => Vector3(x, y, z);
  b.rod(_yz(0, -back + 0.004), _yz(0, zc + 0.02), 0.012, _metal, sides: 6);
  b.prism(
    [
      for (var k = 0; k < 8; k++)
        (
          rr * math.cos((k + 0.5) * math.pi / 4),
          zc + rr * math.sin((k + 0.5) * math.pi / 4),
        ),
    ],
    -0.008,
    0.008,
    at,
    _metal,
    tone: 0.4,
  );
  for (final x in [1.0, -1.0]) {
    b.tagged(
      WeaponSlot.pommel,
      role: 'hub',
      lift: (Vector3(x, 0, 0), 0.015),
      ownLift: false,
      () {
        final hr = medallion ? 0.019 : 0.014;
        b.prism(
          [
            for (var k = 0; k < 8; k++)
              (
                hr * math.cos((k + 0.5) * math.pi / 4),
                zc + hr * math.sin((k + 0.5) * math.pi / 4),
              ),
          ],
          x * 0.008,
          x * (medallion ? 0.011 : 0.014),
          at,
          medallion ? _second : _metal,
          tone: 0.3,
        );
        if (medallion) {
          b.jewel(
            Vector3(x * 0.011, 0, zc),
            Vector3(x * 0.007, 0, 0),
            Vector3(0, 0.009, 0),
            Vector3(0, 0, 0.009),
            _gem,
            back: Vector3(-x * 0.002, 0, 0),
          );
        }
      },
    );
  }
}

/// Viking lobes (photos 05, 07, 12, 25): a boat-shaped bar across the
/// grip's end, lobes standing on it, the middle one in the jewel's colour.
void _lobedPommel(_Builder b, double back, _Opts o) {
  final n = o.i('lobes');
  final top = -back - 0.013;
  b.prism(
    const [
      (-0.05, 0.0),
      (-0.022, 0.011),
      (0.022, 0.011),
      (0.05, 0.0),
      (0.022, -0.011),
      (-0.022, -0.011),
    ],
    top,
    -back + 0.003,
    (y, x, z) => Vector3(x, y, z),
    _metal,
    tone: 0.4,
  );
  b.tagged(
    WeaponSlot.pommel,
    role: 'lobe',
    lift: (Vector3(0, 0, -1), 0.012),
    ownLift: false,
    () {
      for (var i = 0; i < n; i++) {
        final y = (i - (n - 1) / 2) * (n == 3 ? 0.028 : 0.019);
        final mid = i == n ~/ 2;
        final r = mid ? 0.013 : (n == 3 ? 0.011 : 0.0095);
        final h = mid ? 0.03 : 0.02 - 0.004 * ((i - n ~/ 2).abs() - 1);
        b.rod(
          _yz(y, top + 0.002),
          _yz(y, top - h),
          r,
          mid ? _gem : _metal,
          sides: 5,
          r2: r * 0.45,
          tone: 0.35,
        );
      }
    },
  );
}

/// Brazil nut (photos 09, 12): a flat pommel in the blade's plane,
/// thicker at its middle than its faces: a brazil nut, a cocked hat or a
/// tea-cosy dome.
void _brazilNutPommel(_Builder b, double back, _Opts o) {
  final z0 = -back + 0.003;
  final shape = o.i('shape');
  final outline = switch (shape) {
    1 => const [
      (-0.04, 0.0),
      (0.04, 0.0),
      (0.036, -0.013),
      (0.0, -0.038),
      (-0.036, -0.013),
    ],
    2 => const [
      (-0.038, 0.0),
      (0.038, 0.0),
      (0.036, -0.012),
      (0.022, -0.026),
      (0.0, -0.032),
      (-0.022, -0.026),
      (-0.036, -0.012),
    ],
    _ => const [
      (-0.04, 0.0),
      (0.04, 0.0),
      (0.03, -0.022),
      (0.008, -0.034),
      (-0.008, -0.034),
      (-0.03, -0.022),
    ],
  };
  Vector3 at(double y, double z, double x) {
    final s = 1 - 0.4 * x.abs() / 0.012;
    return Vector3(x, y * s, z0 + z * s);
  }

  b.prism(outline, -0.012, 0, at, _metal, tone: 0.5, capHi: false);
  b.prism(outline, 0, 0.012, at, _metal, tone: 0.35, capLo: false);
}

/// Melon (photos 06, 17, 19): a fluted ball, the flutes straight or
/// spiralling.
void _melonPommel(_Builder b, double back, _Opts o) {
  final n = o.i('flutes');
  final spiral = o.i('twist') == 1;
  _lathe(
    b,
    [
      (-back + 0.004, 0.011),
      (-back - 0.004, 0.013),
      (-back - 0.014, 0.026),
      (-back - 0.028, 0.026),
      (-back - 0.04, 0.014),
      (-back - 0.046, 0.0),
    ],
    _metal,
    sides: n * 2,
    oval: 1.0,
    twist: spiral ? 0.2 : 0,
    bump: (k) => k.isEven ? 1 : 0.8,
    tones: (j, k) =>
        (k.isEven ? 0.22 : 0.66) + 0.12 * math.sin((k + 0.5) * math.pi / n),
  );
}

/// Scent stopper (photos 13, 16, 20, 23, 24, 26): an egg with a button
/// on its end, a pear, a faceted wedge, or a Bronze Age mushroom.
void _scentStopperPommel(_Builder b, double back, _Opts o) {
  final shape = o.i('shape');
  final (st, sides, oval) = switch (shape) {
    1 => (
      const [
        (0.004, 0.011),
        (-0.01, 0.013),
        (-0.024, 0.02),
        (-0.038, 0.025),
        (-0.05, 0.018),
        (-0.056, 0.0),
      ],
      8,
      1.0,
    ),
    2 => (
      const [
        (0.004, 0.012),
        (-0.004, 0.014),
        (-0.03, 0.021),
        (-0.04, 0.012),
        (-0.044, 0.004),
        (-0.048, 0.004),
        (-0.05, 0.0),
      ],
      4,
      1.2,
    ),
    3 => (
      const [
        (0.004, 0.011),
        (-0.004, 0.012),
        (-0.01, 0.03),
        (-0.02, 0.032),
        (-0.03, 0.022),
        (-0.036, 0.0),
      ],
      8,
      1.0,
    ),
    _ => (
      const [
        (0.004, 0.011),
        (-0.006, 0.02),
        (-0.02, 0.023),
        (-0.036, 0.015),
        (-0.043, 0.006),
        (-0.049, 0.006),
        (-0.052, 0.0),
      ],
      8,
      1.0,
    ),
  };
  _lathe(
    b,
    [for (final (z, r) in st) (-back + z, r)],
    _metal,
    sides: sides,
    oval: oval,
    tone: 0.4,
  );
}

/// Ring ball (photo 15): a ball with an engraved band in the second
/// colour, a knob on its end and a ring hanging from that.
void _ringBallPommel(_Builder b, double back, _Opts o) {
  _lathe(
    b,
    [
      (-back + 0.004, 0.01),
      (-back - 0.004, 0.013),
      (-back - 0.012, 0.021),
      (-back - 0.022, 0.024),
      (-back - 0.032, 0.021),
      (-back - 0.04, 0.012),
      (-back - 0.046, 0.0),
    ],
    _metal,
    oval: 1.0,
    tone: 0.4,
    slots: (j) => j == 2 ? _second : _metal,
  );
  b.rod(_yz(0, -back - 0.044), _yz(0, -back - 0.052), 0.004, _metal, sides: 4);
  final rc = -back - 0.062;
  const rr = 0.011;
  for (var k = 0; k < 6; k++) {
    b.rod(
      _yz(rr * math.sin(k * math.pi / 3), rc - rr * math.cos(k * math.pi / 3)),
      _yz(
        rr * math.sin((k + 1) * math.pi / 3),
        rc - rr * math.cos((k + 1) * math.pi / 3),
      ),
      0.003,
      _metal,
      caps: false,
      tone: 0.35,
    );
  }
}

/// Dragon claw (photo 21): three claws from a collar gripping an orb in
/// the jewel's colour.
void _clawOrbPommel(_Builder b, double back, _Opts o) {
  _lathe(
    b,
    [(-back + 0.004, 0.011), (-back - 0.006, 0.016), (-back - 0.013, 0.014)],
    _metal,
    oval: 1.0,
    tone: 0.4,
  );
  final oc = -back - 0.035;
  _lathe(
    b,
    [
      (oc + 0.018, 0.0),
      (oc + 0.014, 0.01),
      (oc + 0.007, 0.017),
      (oc - 0.007, 0.017),
      (oc - 0.014, 0.01),
      (oc - 0.018, 0.0),
    ],
    _gem,
    oval: 1.0,
    tone: 0.35,
  );
  for (var k = 0; k < 3; k++) {
    final a = k * 2 * math.pi / 3 + math.pi / 2;
    Vector3 at(double r, double z) =>
        Vector3(r * math.cos(a), r * math.sin(a), z);
    b.rod(
      at(0.013, -back - 0.012),
      at(0.026, oc + 0.004),
      0.0055,
      _metal,
      r2: 0.004,
      tone: 0.3,
    );
    b.rod(
      at(0.026, oc + 0.004),
      at(0.01, oc - 0.023),
      0.004,
      _metal,
      r2: 0.0012,
      tone: 0.3,
    );
  }
}

// ---- guards (each at _guardZ; back: the grip's length behind the fist)

/// Swept hilt (photo 01): a thin cross whose quillons curl back toward
/// the pommel, arms sweeping forward over the outer flat of the blade to
/// a side ring with jewelled ends.
/// A ball of radius [r] on a bar's end [tip], hanging off it along
/// [axis] (x, y or z, either way): its point touches the bar's end, so
/// neither runs into the other, and it sorts as the bar does (not out
/// along its own faces as a jewel set on a face does: that drew it over
/// the bar it hangs from).
void _endBall(_Builder b, Vector3 tip, Vector3 axis, double r, int slot) =>
    b.tagged(
      b.slot,
      role: b.role,
      ownLift: false,
      () => b.ball(tip + axis * r, r, slot),
    );

void _sweptHiltGuard(_Builder b, double back, _Opts o) => _wide(
  b,
  o['width'],
  () {
    const z = _guardZ;
    _crossGuard(b, lo: -0.085, hi: 0.085, w: 0.016, t: 0.011);
    for (final s in [1.0, -1.0]) {
      b.bar(
        [_yz(s * 0.082, z), _yz(s * 0.1, z - 0.012), _yz(s * 0.094, z - 0.032)],
        0.0065,
        _metal,
      );
      _endBall(b, _yz(s * 0.094, z - 0.032), Vector3(0, 0, -1), 0.009, _metal);
      b.bar(
        [
          _yz(s * 0.06, z + 0.002, 0.012),
          _yz(s * 0.075, z + 0.038, 0.03),
          _yz(s * 0.03, z + 0.064, 0.032),
        ],
        0.0065,
        _metal,
        tone: 0.3,
      );
    }
    b.rod(
      _yz(-0.03, z + 0.064, 0.032),
      _yz(0.03, z + 0.064, 0.032),
      0.0065,
      _metal,
      tone: 0.3,
    );
    // (The jewels on the corners where the side bars meet the cross
    // rod, their points on them, hanging off up the open side, between
    // the two: out along the rod they sat in the side bar curling back,
    // and were lost behind it.)
    for (final s in [1.0, -1.0]) {
      _endBall(
        b,
        _yz(s * 0.03, z + 0.064, 0.032),
        _yz(s * 0.26, 0.966),
        0.009,
        _gem,
      );
    }
  },
);

/// Shell and bow (photo 02): a small-sword's double shell, a lobe over
/// each flat, a knuckle bow round the fingers to the pommel and a short
/// rear quillon with a ball.
void _shellBowGuard(_Builder b, double back, _Opts o) =>
    _wide(b, o['width'], () {
      const z = _guardZ;
      b.prism(
        [
          (-0.022, z - 0.006),
          (0.022, z - 0.006),
          (0.022, z + 0.01),
          (-0.022, z + 0.01),
        ],
        -0.012,
        0.012,
        (y, zz, x) => Vector3(x, y, zz),
        _metal,
        tone: 0.35,
      );
      for (final s in [1.0, -1.0]) {
        b.prism(
          [
            (-0.028, s * 0.012),
            (-0.034, s * 0.03),
            (-0.016, s * 0.046),
            (0.016, s * 0.046),
            (0.034, s * 0.03),
            (0.028, s * 0.012),
          ],
          z - 0.004,
          z + 0.004,
          (y, x, zz) => Vector3(x, y, zz),
          _metal,
          tone: s > 0 ? 0.3 : 0.5,
        );
      }
      double zz(double v) => _zFor(v, back, 0.085);
      b.bar(
        [
          _yz(-0.02, z),
          _yz(-0.05, zz(0.03)),
          _yz(-0.06, zz(-0.02)),
          _yz(-0.045, -back + 0.004),
          _yz(-0.014, -back),
        ],
        0.007,
        _metal,
        tone: 0.3,
      );
      b.rod(_yz(0.02, z), _yz(0.05, z - 0.006), 0.007, _metal);
      _endBall(b, _yz(0.05, z - 0.006), Vector3(0, 1, 0), 0.009, _metal);
    });

/// Scroll cross (photos 03, 27): an enamelled block in the second colour
/// with a round jewel on each flat, quillons scrolling opposite ways (one
/// back, one forward and out past the blade's flat), jewels on their
/// tips.
void _scrollCrossGuard(_Builder b, double back, _Opts o) {
  const z = _guardZ;
  _wide(b, o['width'], () {
    b.prism(
      [
        (-0.03, z - 0.009),
        (0.03, z - 0.009),
        (0.03, z + 0.011),
        (-0.03, z + 0.011),
      ],
      -0.013,
      0.013,
      (y, zz, x) => Vector3(x, y, zz),
      _second,
      tone: 0.4,
    );
    b.bar(
      [
        _yz(0.028, z + 0.001),
        _yz(0.07, z + 0.001),
        _yz(0.092, z - 0.014),
        _yz(0.084, z - 0.034),
      ],
      0.0075,
      _metal,
      tone: 0.35,
    );
    b.ball(_yz(0.08, z - 0.04), 0.01, _gem);
    b.bar(
      [
        _yz(-0.028, z + 0.001),
        _yz(-0.07, z + 0.001),
        _yz(-0.09, z + 0.014, 0.014),
        _yz(-0.084, z + 0.034, 0.022),
      ],
      0.0075,
      _metal,
      tone: 0.35,
    );
    b.ball(_yz(-0.08, z + 0.04, 0.024), 0.01, _gem);
  });
  // (Set on the block's flats, none of them inside it, and no taller
  // than the block.)
  for (final x in [1.0, -1.0]) {
    _seatedGem(
      b,
      Vector3(x * 0.013, 0, z + 0.001),
      Vector3(x * 0.0075, 0, 0),
      Vector3(0, 0.012, 0),
      Vector3(0, 0, 0.0075),
    );
  }
}

/// Flared cross (photos 04, 10, 11, 25, 26): a slim bar from a centre
/// block, its ends flaring, bent toward the blade or the pommel as the
/// bend says.
void _flaredCrossGuard(_Builder b, double back, _Opts o) =>
    _wide(b, o['width'], () {
      const z = _guardZ;
      final bend = o['curve'] * 0.022;
      Vector3 at(double y, double zz, double x) => Vector3(x, y, zz);
      b.prism(
        [
          (-0.028, z - 0.007),
          (0.028, z - 0.007),
          (0.028, z + 0.009),
          (-0.028, z + 0.009),
        ],
        -0.011,
        0.011,
        at,
        _metal,
        tone: 0.35,
      );
      for (final s in [1.0, -1.0]) {
        b.prism(
          [
            (s * 0.028, z - 0.004),
            (s * 0.11, z - 0.008 + bend),
            (s * 0.11, z + 0.008 + bend),
            (s * 0.028, z + 0.006),
          ],
          -0.0075,
          0.0075,
          at,
          _metal,
          tone: s > 0 ? 0.3 : 0.5,
          split: Vector3(0, 0.03, 0),
        );
      }
    });

/// Viking boat (photos 05, 09, 12, 25): a thick lower guard shaped like
/// a boat seen from above, an inlaid layer in the second colour on top.
void _boatGuard(_Builder b, double back, _Opts o) => _wide(b, o['width'], () {
  const z = _guardZ;
  const boat = [
    (-0.066, 0.0),
    (-0.026, 0.017),
    (0.026, 0.017),
    (0.066, 0.0),
    (0.026, -0.017),
    (-0.026, -0.017),
  ];
  Vector3 at(double y, double x, double zz) => Vector3(x, y, zz);
  b.prism(boat, z - 0.012, z + 0.004, at, _metal, tone: 0.4, capHi: false);
  b.prism(boat, z + 0.004, z + 0.016, at, _second, tone: 0.35, capLo: false);
});

/// Crescent disc (photo 08): a disc guard with a bite out of its back
/// side, leaving two horns, on a grooved collar.
void _crescentDiscGuard(_Builder b, double back, _Opts o) {
  const z = _guardZ;
  // (The collar widens with the disc, but less: the width option must
  // always make the guard bigger, and the guard's fit to the blade
  // stretches a narrow disc and its collar more than a wide one.)
  final cw = math.sqrt(o['width']);
  b.with_(
    () => _lathe(
      b,
      const [
        (z - 0.022, 0.021),
        (z - 0.02, 0.024),
        (z - 0.013, 0.024),
        (z - 0.012, 0.021),
        (z - 0.011, 0.024),
        (z - 0.005, 0.024),
        (z - 0.004, 0.021),
      ],
      _metal,
      tone: 0.4,
    ),
    warp: (p) => Vector3(p.x, p.y * cw, p.z),
  );
  _wide(b, o['width'], () {
    const rOut = 0.06, rIn = 0.045, cy = 0.03;
    // Rays from the bite's centre: how far out the disc's edge is.
    double out(double a) {
      final id = -cy * math.cos(a);
      return -id + math.sqrt(id * id - cy * cy + rOut * rOut);
    }

    // The horns: where the bite meets the edge.
    var lo = math.pi / 2, hi = math.pi;
    for (var i = 0; i < 24; i++) {
      final m = (lo + hi) / 2;
      if (out(m) > rIn) {
        lo = m;
      } else {
        hi = m;
      }
    }
    final horn = lo;
    const n = 8;
    Vector3 pt(double a, double r, double zz) =>
        Vector3(r * math.sin(a), cy - r * math.cos(a), zz);
    b.piece('prism', () {
      for (var i = 0; i < n; i++) {
        final a0 = -horn + 2 * horn * i / n,
            a1 = -horn + 2 * horn * (i + 1) / n;
        final mid = pt((a0 + a1) / 2, (rIn + out((a0 + a1) / 2)) / 2, z);
        final i0 = pt(a0, rIn, 0), i1 = pt(a1, rIn, 0);
        final o0 = pt(a0, out(a0), 0), o1 = pt(a1, out(a1), 0);
        Vector3 at(Vector3 p, double zz) => Vector3(p.x, p.y, zz);
        for (final (zz, t, dir) in [
          (z + 0.006, 0.3, 1.0),
          (z - 0.006, 0.6, -1.0),
        ]) {
          b.face(
            [at(i0, zz), at(o0, zz), at(o1, zz), at(i1, zz)],
            _metal,
            inside: Vector3(mid.x, mid.y, zz - dir * 0.01),
            tone: t,
          );
        }
        b.face(
          [
            at(o0, z - 0.006),
            at(o1, z - 0.006),
            at(o1, z + 0.006),
            at(o0, z + 0.006),
          ],
          _metal,
          inside: mid,
          tone: 0.45,
        );
        b.face(
          [
            at(i0, z - 0.006),
            at(i1, z - 0.006),
            at(i1, z + 0.006),
            at(i0, z + 0.006),
          ],
          _metal,
          inside: mid,
          tone: 0.5,
        );
        if (i == 0 || i == n - 1) {
          final (ia, oa) = i == 0 ? (i0, o0) : (i1, o1);
          b.face(
            [
              at(ia, z - 0.006),
              at(oa, z - 0.006),
              at(oa, z + 0.006),
              at(ia, z + 0.006),
            ],
            _metal,
            inside: mid,
            tone: 0.4,
          );
        }
      }
    });
  });
}

/// Lugged cross (photo 06): a two-hander's long square bar, its tips
/// turned toward the blade, and parrying lugs a little way up the blade,
/// a plate on each flat pointed out past the edges.
void _lugCrossGuard(_Builder b, double back, _Opts o) =>
    _wide(b, o['width'], () {
      const z = _guardZ;
      Vector3 at(double y, double zz, double x) => Vector3(x, y, zz);
      b.prism(
        [
          (-0.12, z - 0.006),
          (0.12, z - 0.006),
          (0.12, z + 0.008),
          (-0.12, z + 0.008),
        ],
        -0.007,
        0.007,
        at,
        _metal,
        tone: 0.35,
        split: Vector3(0, 0.03, 0),
      );
      for (final s in [1.0, -1.0]) {
        b.prism(
          [
            (s * 0.12, z - 0.006),
            (s * 0.142, z + 0.01),
            (s * 0.136, z + 0.022),
            (s * 0.12, z + 0.008),
          ],
          -0.007,
          0.007,
          at,
          _metal,
          tone: s > 0 ? 0.3 : 0.5,
        );
      }
      // The lugs: over the blade a plate on each flat (its face against
      // the blade left out), past each edge one solid lug, the plates
      // and lugs meeting on the edge itself (their faces there left out):
      // a plate reaching past the edge kept its inside face there, which
      // fought the blade and the other plate.
      const hex = [
        (-0.08, z + 0.048),
        (-0.064, z + 0.04),
        (0.064, z + 0.04),
        (0.08, z + 0.048),
        (0.064, z + 0.056),
        (-0.064, z + 0.056),
      ];
      final k = o['width'], edge = b.bladeEdge;
      // (How far past the edge on [side] a point is: the edge's line
      // from the lug's foot to its top.)
      double Function(double, double)? past(double side) {
        final lo = edge?.call(z + 0.04, side);
        final hi = edge?.call(z + 0.056, side);
        if (lo == null || hi == null) return null;
        return (y, zz) =>
            y * side - (lo + (hi - lo) * (zz - z - 0.04) / 0.016) / k;
      }

      final cuts = [?past(1), ?past(-1)];
      var plate = hex;
      for (final f in cuts) {
        plate = _cutPoly(plate, (y, zz) => -f(y, zz));
      }
      void langet(List<(double, double)> poly, double lo, double hi) =>
          b.tagged(
            WeaponSlot.guard,
            role: 'langet',
            lift: (null, 0.015),
            () => b.prism(
              poly,
              lo,
              hi,
              at,
              _metal,
              tone: 0.25,
              // (Each piece whole: they are short now.)
              split: Vector3(0, 1, 0),
              // (A plate's face against the blade left out; a lug's kept.)
              capLo: lo * hi < 0,
              open: _onCuts(poly, cuts),
            ),
          );
      if (plate.length >= 3) {
        for (final x in [1.0, -1.0]) {
          langet(plate, x * 0.008, x * 0.0115);
        }
      }
      for (final f in cuts) {
        final lug = _cutPoly(hex, f);
        if (lug.length >= 3) langet(lug, -0.0115, 0.0115);
      }
    });

/// The part of the convex outline [poly] (y, z) where [f] is at least 0.
List<(double, double)> _cutPoly(
  List<(double, double)> poly,
  double Function(double y, double z) f,
) {
  final out = <(double, double)>[];
  for (var i = 0; i < poly.length; i++) {
    final (ay, az) = poly[i];
    final (cy, cz) = poly[(i + 1) % poly.length];
    final fa = f(ay, az), fc = f(cy, cz);
    if (fa >= 0) out.add((ay, az));
    if ((fa >= 0) != (fc >= 0)) {
      final t = fa / (fa - fc);
      out.add((ay + (cy - ay) * t, az + (cz - az) * t));
    }
  }
  return out;
}

/// The edges of [poly] (k: point k to the next) lying on one of [cuts]
/// (where it is 0).
Set<int> _onCuts(
  List<(double, double)> poly,
  List<double Function(double, double)> cuts,
) => {
  for (var k = 0; k < poly.length; k++)
    for (final f in cuts)
      if (f(poly[k].$1, poly[k].$2).abs() < 1e-9 &&
          f(
                poly[(k + 1) % poly.length].$1,
                poly[(k + 1) % poly.length].$2,
              ).abs() <
              1e-9)
        k,
};

/// Knot cross (photos 07, 13): a bar inlaid with bands of knotwork in
/// the second colour, a beast's snout at each end.
void _knotCrossGuard(_Builder b, double back, _Opts o) =>
    _wide(b, o['width'], () {
      const z = _guardZ;
      Vector3 at(double y, double zz, double x) => Vector3(x, y, zz);
      b.prism(
        [
          (-0.024, z - 0.011),
          (0.024, z - 0.011),
          (0.024, z + 0.013),
          (-0.024, z + 0.013),
        ],
        -0.013,
        0.013,
        at,
        _metal,
        tone: 0.35,
      );
      for (final s in [1.0, -1.0]) {
        for (final (y0, y1, slot) in [
          (0.024, 0.048, _second),
          (0.048, 0.074, _metal),
          (0.074, 0.1, _second),
        ]) {
          b.prism(
            [
              (s * y0, z - 0.009),
              (s * y1, z - 0.009),
              (s * y1, z + 0.009),
              (s * y0, z + 0.009),
            ],
            -0.011,
            0.011,
            at,
            slot,
            tone: slot == _second ? 0.4 : (s > 0 ? 0.3 : 0.5),
          );
        }
        b.rod(
          _yz(s * 0.1, z),
          _yz(s * 0.122, z - 0.004),
          0.0125,
          _metal,
          r2: 0.007,
          tone: 0.3,
        );
      }
    });

// ---- the parts

const _gripThickHilt = WeaponOption(
  'thick',
  'Thickness',
  min: 0.013,
  max: 0.022,
  value: 0.018,
  unit: WeaponUnit.cm,
  steps: 18,
);

final _woodMaterial = weaponMaterials.indexWhere((m) => m.id == 'wood');

/// The hilt pass's grips.
final _hiltGrips = <WeaponPart>[
  const WeaponPart(
    'wire',
    'Wire wrap',
    WeaponSlot.grip,
    _GripDef(null, build: _wireGrip),
    options: [
      _gripLength,
      _gripThickHilt,
      WeaponOption('swell', 'Swell', min: 0, max: 1, value: 0.5),
      _material,
    ],
  ),
  const WeaponPart(
    'twisted',
    'Twisted cord',
    WeaponSlot.grip,
    _GripDef(null, build: _twistedGrip),
    options: [_gripLength, _gripThickHilt, _material],
  ),
  const WeaponPart(
    'scales',
    'Scales',
    WeaponSlot.grip,
    _GripDef(null, build: _scalesGrip),
    options: [_gripLength, _gripThickHilt, _material],
  ),
  const WeaponPart(
    'leather',
    'Leather risers',
    WeaponSlot.grip,
    _GripDef(null, build: _leatherGrip),
    options: [
      _gripLength,
      _gripThickHilt,
      WeaponOption(
        'risers',
        'Risers',
        min: 0,
        max: 3,
        value: 1,
        unit: WeaponUnit.count,
        steps: 3,
      ),
      _material,
    ],
  ),
  WeaponPart(
    'turned',
    'Turned wood',
    WeaponSlot.grip,
    const _GripDef(null, build: _turnedGrip),
    options: [
      _gripLength,
      _gripThickHilt,
      const WeaponOption(
        'bulbs',
        'Bulbs',
        min: 1,
        max: 3,
        value: 2,
        unit: WeaponUnit.count,
        steps: 2,
      ),
      WeaponOption.material(
        'material',
        'Material',
        value: _woodMaterial.toDouble(),
      ),
    ],
  ),
];

/// The hilt pass's pommels.
const _hiltPommels = <WeaponPart>[
  WeaponPart(
    'wheel',
    'Wheel',
    WeaponSlot.pommel,
    _PommelDef(_wheelPommel),
    options: [
      WeaponOption.choice('hub', 'Hub', ['Boss', 'Medallion']),
      _size,
      _material,
    ],
  ),
  WeaponPart(
    'lobed',
    'Viking lobes',
    WeaponSlot.pommel,
    _PommelDef(_lobedPommel),
    options: [
      WeaponOption(
        'lobes',
        'Lobes',
        min: 3,
        max: 5,
        value: 5,
        unit: WeaponUnit.count,
        steps: 2,
      ),
      _size,
      _material,
    ],
  ),
  WeaponPart(
    'brazilNut',
    'Brazil nut',
    WeaponSlot.pommel,
    _PommelDef(_brazilNutPommel),
    options: [
      WeaponOption.choice('shape', 'Shape', [
        'Brazil nut',
        'Cocked hat',
        'Tea cosy',
      ]),
      _size,
      _material,
    ],
  ),
  WeaponPart(
    'melon',
    'Melon',
    WeaponSlot.pommel,
    _PommelDef(_melonPommel),
    options: [
      WeaponOption(
        'flutes',
        'Flutes',
        min: 4,
        max: 8,
        value: 6,
        unit: WeaponUnit.count,
        steps: 4,
      ),
      WeaponOption.choice('twist', 'Flutes run', ['Straight', 'Spiral']),
      _size,
      _material,
    ],
  ),
  WeaponPart(
    'scentStopper',
    'Scent stopper',
    WeaponSlot.pommel,
    _PommelDef(_scentStopperPommel),
    options: [
      WeaponOption.choice('shape', 'Shape', [
        'Egg',
        'Pear',
        'Faceted',
        'Mushroom',
      ]),
      _size,
      _material,
    ],
  ),
  WeaponPart(
    'ringBall',
    'Ring ball',
    WeaponSlot.pommel,
    _PommelDef(_ringBallPommel),
    options: [_size, _material],
  ),
  WeaponPart(
    'clawOrb',
    'Dragon claw',
    WeaponSlot.pommel,
    _PommelDef(_clawOrbPommel),
    options: [_size, _material],
  ),
];

/// The hilt pass's guards.
const _hiltGuards = <WeaponPart>[
  WeaponPart(
    'sweptHilt',
    'Swept hilt',
    WeaponSlot.guard,
    _GuardDef(_sweptHiltGuard, 0.012),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'shellBow',
    'Shell and bow',
    WeaponSlot.guard,
    _GuardDef(_shellBowGuard, 0.01),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'scrollCross',
    'Scroll cross',
    WeaponSlot.guard,
    _GuardDef(_scrollCrossGuard, 0.011),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'flaredCross',
    'Flared cross',
    WeaponSlot.guard,
    _GuardDef(_flaredCrossGuard, 0.009),
    options: [
      _guardWidth,
      WeaponOption('curve', 'Bend', min: -1, max: 1, value: 0),
      _material,
    ],
  ),
  WeaponPart(
    'boatGuard',
    'Viking boat',
    WeaponSlot.guard,
    _GuardDef(_boatGuard, 0.016),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'crescentDisc',
    'Crescent disc',
    WeaponSlot.guard,
    _GuardDef(_crescentDiscGuard, 0.006),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'lugCross',
    'Lugged cross',
    WeaponSlot.guard,
    _GuardDef(_lugCrossGuard, 0.008),
    options: [_guardWidth, _material],
  ),
  WeaponPart(
    'knotCross',
    'Knot cross',
    WeaponSlot.guard,
    _GuardDef(_knotCrossGuard, 0.013),
    options: [_guardWidth, _material],
  ),
];
