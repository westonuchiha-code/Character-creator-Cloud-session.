part of 'weapons.dart';

// More shield parts, from the owner's shield photos: a castle top,
// horns, a scalloped top, a tall leaf, a legion rectangle, gothic spikes
// and a flared heater; knotwork, quartered charges, a triskele, chevrons,
// a coiled wyrm, a segmented radial face and a patchwork of scraps; a
// scrolled frame, a strapped rim with clamps and a gold riveted rim; a
// winged cross, a gem star, a skull and a starburst inlay; hanging
// chains and side straps.
//
// Every outline here is star-shaped about the shield's middle (every
// spike points out from it, every notch opens toward it), so the rim
// and the rings draw in without a crease. Everything set on a face or a
// rim stands on it (its foot on the surface, nothing sunk, nothing
// floating) and is sorted out from it, as the studs and bosses are.

// ---- outlines

/// [outline] with points added along any edge longer than [step], so a
/// long straight side is drawn in short faces (each sorts where it is).
List<(double, double)> _subdivided(
  List<(double, double)> outline,
  double step,
) {
  final out = <(double, double)>[];
  for (var k = 0; k < outline.length; k++) {
    final (ax, ay) = outline[k];
    final (bx, by) = outline[(k + 1) % outline.length];
    final l = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    final n = math.max(1, (l / step).ceil());
    for (var i = 0; i < n; i++) {
      out.add((ax + (bx - ax) * i / n, ay + (by - ay) * i / n));
    }
  }
  return out;
}

/// A whole outline from its [right] half (from the top of the middle
/// line down to its bottom, across >= 0): clockwise from the top.
List<(double, double)> _mirrored(List<(double, double)> right) => [
  ...right,
  for (final (a, u) in right.reversed)
    if (a > 0) (-a, u),
];

// ---- shapes

/// A castle top: three merlons over a heater body.
_ShieldOn _castleShape(_Builder b, _ShieldCtx c, _Opts o) {
  const top = 0.27, notch = 0.045;
  return _plateShape(
    b,
    c,
    o,
    outline: _subdivided(
      _mirrored(const [
        (0.0, top),
        (0.04, top),
        (0.058, top - notch),
        (0.082, top - notch),
        (0.1, top),
        (0.19, top),
        (0.19, 0.0),
        (0.165, -0.14),
        (0.11, -0.25),
        (0.0, -0.34),
      ]),
      0.07,
    ),
    centre: (0, -0.03),
    resample: false,
    rings: const [0.66, 0.33],
    bulge: (a, u) => 0.035 * (1 - (a / 0.19) * (a / 0.19)).clamp(0.0, 1.0),
  );
}

/// Horns: the top dips between two horns that sweep up and out.
_ShieldOn _hornedShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: _subdivided(
    _mirrored(const [
      (0.0, 0.16),
      (0.05, 0.21),
      (0.1, 0.2),
      (0.14, 0.18),
      (0.24, 0.3),
      (0.21, 0.17),
      (0.19, 0.0),
      (0.15, -0.16),
      (0.08, -0.27),
      (0.0, -0.34),
    ]),
    0.07,
  ),
  centre: (0, -0.03),
  resample: false,
  rings: const [0.66, 0.33],
  bulge: (a, u) => 0.035 * (1 - (a / 0.21) * (a / 0.21)).clamp(0.0, 1.0),
);

/// A scalloped top: four round scallops over a broad body.
_ShieldOn _scallopedShape(_Builder b, _ShieldCtx c, _Opts o) {
  const top = 0.26, h = 0.035, yc = top - h;
  final right = <(double, double)>[
    for (final x0 in const [0.0, 0.1])
      for (var k = 0; k < 4; k++)
        (x0 + 0.1 * k / 4, yc + h * math.sin(math.pi * k / 4)),
    (0.2, yc),
    (0.2, -0.04),
    (0.175, -0.17),
    (0.11, -0.26),
    (0.0, -0.3),
  ];
  return _plateShape(
    b,
    c,
    o,
    outline: _subdivided(_mirrored(right), 0.07),
    centre: (0, -0.03),
    resample: false,
    rings: const [0.66, 0.33],
    bulge: (a, u) => 0.03 * (1 - (a / 0.2) * (a / 0.2)).clamp(0.0, 1.0),
  );
}

/// A tall leaf: pointed at both ends, widest above the middle, a rib
/// down it.
_ShieldOn _leafShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: _subdivided(
    _mirrored(const [
      (0.0, 0.36),
      (0.06, 0.31),
      (0.12, 0.23),
      (0.16, 0.12),
      (0.17, 0.0),
      (0.155, -0.13),
      (0.12, -0.25),
      (0.07, -0.35),
      (0.0, -0.42),
    ]),
    0.08,
  ),
  centre: (0, -0.03),
  resample: false,
  rings: const [0.7, 0.4],
  bulge: (a, u) =>
      0.03 * (1 - (a / 0.17) * (a / 0.17)).clamp(0.0, 1.0) +
      0.03 * math.max(0.0, 1 - a.abs() / 0.1),
);

/// A legion rectangle: broad, its corners rounded, curved well round
/// the body with a spine down the middle.
_ShieldOn _legionShape(_Builder b, _ShieldCtx c, _Opts o) {
  const hw = 0.21, top = 0.3, bot = -0.34, r = 0.045;
  return _plateShape(
    b,
    c,
    o,
    outline: _subdivided(
      _mirrored(const [
        (0.0, top),
        (hw - r, top),
        (hw - r * 0.3, top - r * 0.3),
        (hw, top - r),
        (hw, bot + r),
        (hw - r * 0.3, bot + r * 0.3),
        (hw - r, bot),
        (0.0, bot),
      ]),
      0.09,
    ),
    centre: (0, (top + bot) / 2),
    resample: false,
    rings: const [0.75, 0.5, 0.25],
    bulge: (a, u) =>
        0.09 * (1 - (a / hw) * (a / hw)).clamp(0.0, 1.0) +
        0.015 * math.max(0.0, 1 - a.abs() / 0.08),
  );
}

/// Gothic spikes: a scooped top between two spikes, a waist, flared
/// side spikes and a long point.
_ShieldOn _gothicShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: _subdivided(
    _mirrored(const [
      (0.0, 0.2),
      (0.07, 0.24),
      (0.13, 0.22),
      (0.2, 0.32),
      (0.21, 0.2),
      (0.18, 0.05),
      (0.15, -0.05),
      (0.18, -0.18),
      (0.22, -0.28),
      (0.12, -0.27),
      (0.0, -0.44),
    ]),
    0.08,
  ),
  centre: (0, -0.03),
  resample: false,
  rings: const [0.66, 0.33],
  bulge: (a, u) =>
      0.03 * (1 - (a / 0.22) * (a / 0.22)).clamp(0.0, 1.0) +
      0.025 * math.max(0.0, 1 - a.abs() / 0.1),
);

/// A heater whose shoulders flare up and out to points.
_ShieldOn _flaredHeaterShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: _subdivided(
    _mirrored(const [
      (0.0, 0.19),
      (0.08, 0.18),
      (0.15, 0.19),
      (0.23, 0.26),
      (0.19, 0.1),
      (0.18, -0.02),
      (0.15, -0.16),
      (0.09, -0.28),
      (0.0, -0.38),
    ]),
    0.08,
  ),
  centre: (0, -0.03),
  resample: false,
  rings: const [0.66, 0.33],
  bulge: (a, u) => 0.035 * (1 - (a / 0.19) * (a / 0.19)).clamp(0.0, 1.0),
);

// ---- faces (painted)

/// Knotwork: two strands woven over and under round a ring, and a
/// smaller knot in the middle.
int _knotwork(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y), a = math.atan2(y, x);
  int? weave(int n, double ring, double swing, double w, double phase) {
    final s = math.sin(n * a + phase);
    final da = (r - (ring + swing * s)).abs();
    final db = (r - (ring - swing * s)).abs();
    // Which strand is on top switches at each crossing.
    final aOver = ((n * a + phase) / math.pi).floor().isEven;
    final (dTop, dUnder) = aOver ? (da, db) : (db, da);
    if (dTop < w) {
      return dTop > w - 0.03 ? _darker(c.second, 0.5) : _rgb(c.second);
    }
    if (dUnder < w) {
      // (Outlined, and in shadow where it dives under the other.)
      return dUnder > w - 0.03 || dTop < w + 0.035
          ? _darker(c.second, 0.5)
          : _rgb(c.second);
    }
    return null;
  }

  return weave(4, 0.66, 0.15, 0.085, 0) ??
      weave(3, 0.24, 0.09, 0.06, math.pi / 2) ??
      (r > 0.9 ? _rgb(c.metal) : _rgb(c.main));
}

/// Quarters, each with its own charge: a star, bars, a ring, a lozenge.
int _quartered(double x, double y, WeaponColors c) {
  if (x.abs() < 0.04 || y.abs() < 0.04) return _rgb(c.metal);
  final q = (x > 0) != (y > 0);
  final base = q ? c.second : c.main;
  final u = x.abs() - 0.52, v = y.abs() - 0.52;
  if (x < 0 && y > 0) {
    if (_star(u, v, 0, 0, 0.32)) return _rgb(c.gem);
  } else if (x > 0 && y > 0) {
    if (u.abs() < 0.36 && v.abs() < 0.36 && ((u - v) * 4 + 10) % 1.0 < 0.4) {
      return _rgb(c.main);
    }
  } else if (x < 0) {
    final rr = math.sqrt(u * u + v * v);
    if (rr > 0.18 && rr < 0.3) return _rgb(c.gem);
  } else {
    final d = u.abs() / 0.22 + v.abs() / 0.3;
    if (d < 0.5) return _rgb(c.gem);
    if (d < 1) return _rgb(c.second);
  }
  return _rgb(base);
}

/// A triskele: three arms curling out from a hub, a stone at each tip.
int _triskele(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  if (r < 0.12) return _rgb(c.gem);
  if (r < 0.17) return _rgb(c.metal);
  if (r > 0.88 && r < 0.94) return _rgb(c.metal);
  final a = math.atan2(y, x);
  const k = 1.3;
  // Each arm: a band whose angle turns as it goes out, narrowing.
  final v = (3 * a / (2 * math.pi) - k * (r - 0.17) + 10) % 1.0;
  var w = 0.42 * (1 - 0.45 * (r - 0.17) / 0.65);
  if (r > 0.78) w *= ((0.86 - r) / 0.08).clamp(0.0, 1.0);
  if (r < 0.84 && v < w) {
    return v < 0.05 || v > w - 0.05 ? _darker(c.second, 0.5) : _rgb(c.second);
  }
  // The stones at the arms' ends.
  for (var i = 0; i < 3; i++) {
    final ta = 2 * math.pi / 3 * (i + k * 0.63 + 0.2);
    final dx = x - 0.8 * math.cos(ta), dy = y - 0.8 * math.sin(ta);
    if (dx * dx + dy * dy < 0.07 * 0.07) return _rgb(c.gem);
  }
  return _rgb(c.main);
}

/// Chevrons stacked down the face, the two colours turn about.
int _chevrons(double x, double y, WeaponColors c) {
  final v = (y - 0.75 * x.abs() + 1.75) / 0.3;
  final band = v.floor(), f = v - band;
  if (f < 0.1) return _rgb(c.metal);
  return band.isEven ? _rgb(c.main) : _rgb(c.second);
}

/// A coiled wyrm: its tail in the middle, two turns out to a fierce
/// head, spines down its back, its belly lighter. In the bold outlined
/// shapes of a painted shield.
int _wyrm(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  var a = math.atan2(y, x);
  if (a < 0) a += 2 * math.pi;
  const r0 = 0.07, k = 0.042, end = 12.3;
  // The head: at the end of the coil (two full turns round, so it
  // points straight up), drawn texel by texel on the face's own grid.
  final col = ((x - _wyrmHeadLeft) * 32).floor();
  final row = ((_wyrmHeadTop - y) * 32).floor();
  if (row >= 0 && row < _wyrmHead.length && col >= 0 && col < 14) {
    final head = switch (_wyrmHead[row][col]) {
      'B' => _rgb(c.second),
      'O' => _darker(c.second, 0.55),
      'L' => _lighter(c.second, 0.25),
      'E' => _rgb(c.gem),
      'K' => 0x14101E,
      'M' => _rgb(c.metal),
      _ => null,
    };
    if (head != null) return head;
  }
  // The body: the turn of the coil this point is nearest (it runs on a
  // little under the head, its neck).
  var best = double.infinity, bw = 0.0, bphi = 0.0, bd = 0.0;
  for (var m = 0; m < 3; m++) {
    final phi = a + 2 * math.pi * m;
    if (phi > end + 0.12) break;
    final w = 0.04 + 0.035 * phi / end;
    final d = r - (r0 + k * phi);
    if (d.abs() / w < best) {
      best = d.abs() / w;
      bw = w;
      bphi = phi;
      bd = d;
    }
  }
  if (best < 1) {
    if (best > 1 - 0.028 / bw) return _darker(c.second, 0.55);
    if (bd < 0 && best < 0.45) return _lighter(c.second, 0.3);
    return _rgb(c.second);
  }
  // Spines along its back, out from the coil.
  if (bd > 0 && bphi > 2.5) {
    final f = (bphi * 2.0) % 1.0;
    final tall = 0.07 * (1 - (f - 0.25).abs() / 0.25).clamp(0.0, 1.0);
    if (bd < bw + tall) return _rgb(c.metal);
  }
  return _rgb(c.main);
}

/// Where the wyrm's head is painted: the left edge and the top of its
/// texels on the face (-1 to 1), on the face's own grid of 32 a side.
const _wyrmHeadLeft = 13 / 32, _wyrmHeadTop = 11 / 32;

/// The wyrm's head, a texel a letter, pointing up in profile: a long
/// hooked snout at the top, the jaws gaping to the left on a fang, a
/// slit eye under a brow ridge, a horn swept back and out from the
/// skull, the neck running down into the coil. B its hide, O its
/// outline, L the lighter underside of the jaw, E the eye, K the dark
/// of the mouth and the pupil, M the fang and horn; a dot shows the
/// shield through.
const _wyrmHead = [
  'OO............',
  'OBO...........',
  '.OBOO.........',
  '.OBBBOO.......',
  '..OBBBBOO.....',
  'OMOKBBBBBO...M',
  'OKKKOBBBBO..MM',
  'LOKKKOBOOBO.M.',
  'LLOKKOBEEBOMM.',
  'LLLOKOBKEBOM..',
  'OLLLOOBBBBOO..',
  '.OLLOBBBBBO...',
  '..OOBBBBBO....',
  '...OBBBBO.....',
  '...OBBBBO.....',
  '...OBBBBO.....',
];

/// A radial face in segments: ribs out from a hub, each segment swept
/// and grooved, a ring round the edge.
int _radial(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  if (r < 0.14) return _rgb(c.gem);
  if (r < 0.2) return _rgb(c.metal);
  if (r > 0.88) return _rgb(c.metal);
  final a = math.atan2(y, x);
  const n = 10;
  // (The ribs lean: each segment sweeps round as it goes out.)
  final t = (a / (2 * math.pi) * n - 0.3 * (r - 0.2) + 10) % 1.0;
  final sec = (a / (2 * math.pi) * n - 0.3 * (r - 0.2) + 10).floor();
  final rib = 0.04 / r / (2 * math.pi / n);
  if (t < rib || t > 1 - rib) return _rgb(c.metal);
  final base = sec.isEven ? c.main : c.second;
  // (A groove down each segment, with a stone at its head.)
  final mid = (t - 0.5).abs();
  final groove = 0.028 / r / (2 * math.pi / n);
  if (mid < groove && r > 0.3 && r < 0.74) return _darker(base, 0.45);
  if (mid < groove * 1.8 && r > 0.74 && r < 0.82) return _rgb(c.gem);
  return _rgb(base);
}

/// A patchwork of scraps of other shields nailed over a dark plate: each
/// its own pattern, the later ones over the earlier.
int _patchwork(double x, double y, WeaponColors c) {
  const scraps = <(double, double, double, double, double, int)>[
    (0.0, 0.05, 0.3, 0.36, 0.15, 4),
    (-0.44, 0.44, 0.34, 0.3, 0.35, 0),
    (0.46, 0.5, 0.3, 0.28, -0.5, 1),
    (-0.5, -0.4, 0.3, 0.34, -0.25, 2),
    (0.5, -0.45, 0.32, 0.3, 0.4, 3),
    (-0.02, -0.76, 0.42, 0.2, 0.05, 5),
    (0.05, 0.82, 0.36, 0.16, -0.08, 1),
  ];
  for (final (cx, cy, hw, hh, ang, pat) in scraps) {
    final dx = x - cx, dy = y - cy;
    final ca = math.cos(ang), sa = math.sin(ang);
    final u = (dx * ca + dy * sa) / hw, v = (-dx * sa + dy * ca) / hh;
    if (u.abs() > 1 || v.abs() > 1) continue;
    final edge = u.abs() > 1 - 0.035 / hw || v.abs() > 1 - 0.035 / hh;
    final int col;
    switch (pat) {
      case 0:
        col = (((u + 1) * 2).floor() + ((v + 1) * 2).floor()).isEven
            ? _rgb(c.second)
            : _rgb(c.gem);
      case 1:
        col = ((u + 1) * 2.5) % 1.0 < 0.5 ? _rgb(c.main) : _rgb(c.second);
      case 2:
        final row = ((v + 1) * 2.5).floor();
        final fu = ((u + 1) * 2.5 + (row.isOdd ? 0.5 : 0)) % 1.0;
        final fv = ((v + 1) * 2.5) % 1.0;
        final d = math.sqrt((fu - 0.5) * (fu - 0.5) + fv * fv);
        col = d > 0.5
            ? _darker(c.second, 0.3)
            : d > 0.4
            ? _darker(c.second, 0.55)
            : _rgb(c.second);
      case 3:
        col =
            (((u + 1) * 2) % 1.0 - 0.5).abs() +
                    (((v + 1) * 2) % 1.0 - 0.5).abs() <
                0.42
            ? _rgb(c.gem)
            : _rgb(c.main);
      case 4:
        col = _star(u, v, 0, 0, 0.6) ? _rgb(c.metal) : _rgb(c.second);
      default:
        col = (u > 0) != (v > 0) ? _rgb(c.main) : _rgb(c.second);
    }
    return edge ? _darker(col, 0.55) : col;
  }
  final gx = ((x + 1) * 3) % 1.0, gy = ((y + 1) * 3) % 1.0;
  if ((gx - 0.5).abs() < 0.1 && (gy - 0.5).abs() < 0.1) return _rgb(c.metal);
  return _darker(c.main, 0.4);
}

// ---- rims (what they carry on their top)

/// The way round a rim's top, from the [m] points [edge] gives: its
/// outer and inner edges at any distance along it.
class _RimWalk {
  _RimWalk(int m, _RimEdge edge) {
    for (var k = 0; k < m; k++) {
      final (o, i) = edge(k);
      outer.add(o);
      inner.add(i);
    }
    var s = 0.0;
    for (var k = 0; k < m; k++) {
      len.add(s);
      s += (outer[(k + 1) % m] - outer[k]).length;
    }
    total = s;
  }
  final outer = <Vector3>[], inner = <Vector3>[], len = <double>[];
  late final double total;

  /// The outer and inner edge [s] of the way along (wrapping).
  (Vector3, Vector3) at(double s) {
    final n = outer.length;
    s %= total;
    if (s < 0) s += total;
    var k = 0;
    while (k + 1 < n && len[k + 1] <= s) {
      k++;
    }
    final a = len[k], e = k + 1 < n ? len[k + 1] : total;
    final t = e > a ? (s - a) / (e - a) : 0.0;
    final k1 = (k + 1) % n;
    return (
      outer[k] + (outer[k1] - outer[k]) * t,
      inner[k] + (inner[k1] - inner[k]) * t,
    );
  }

  /// The middle of the stretch of rim [s] falls in: a piece set there
  /// lies flat on it, not over a corner.
  double snap(double s) {
    final n = outer.length;
    s %= total;
    if (s < 0) s += total;
    var k = 0;
    while (k + 1 < n && len[k + 1] <= s) {
      k++;
    }
    final e = k + 1 < n ? len[k + 1] : total;
    return (len[k] + e) / 2;
  }

  /// The stretch of rim [s] falls in: its outer and inner edge at each
  /// end, and how far along it [s] is.
  (Vector3, Vector3, Vector3, Vector3, double) quad(double s) {
    final n = outer.length;
    s %= total;
    if (s < 0) s += total;
    var k = 0;
    while (k + 1 < n && len[k + 1] <= s) {
      k++;
    }
    final a = len[k], e = k + 1 < n ? len[k + 1] : total;
    final k1 = (k + 1) % n;
    return (
      outer[k],
      inner[k],
      outer[k1],
      inner[k1],
      e > a ? (s - a) / (e - a) : 0.5,
    );
  }

  /// Whether the stretch of rim [s] falls in lies flat: its inner edge
  /// runs the way its outer edge does, and is not pinched (in a notch
  /// of the outline a wide rim's top folds, and nothing can sit on it).
  bool flat(double s) {
    final n = outer.length;
    s %= total;
    if (s < 0) s += total;
    var k = 0;
    while (k + 1 < n && len[k + 1] <= s) {
      k++;
    }
    final k1 = (k + 1) % n;
    final o = outer[k1] - outer[k], i = inner[k1] - inner[k];
    return i.length > 0.3 * o.length && o.dot(i) > 0.5 * o.length * i.length;
  }

  /// The frame at [s]: along the rim, from its outer edge in, and out
  /// of its top.
  (Vector3, Vector3, Vector3) frame(double s) {
    final (o0, i0) = at(s - 0.004);
    final (o1, i1) = at(s + 0.004);
    final along = (o1 - o0)..normalize();
    final across = (i0 + i1 - o0 - o1)..normalize();
    final n = along.cross(across)..normalize();
    if (n.x < 0) n.negate();
    return (along, across, n);
  }
}

/// Clamps over a strapped rim: metal plates across it, each with two
/// rivets, bent to the rim's curve.
void _clampsDeco(
  _Builder b,
  int m,
  _RimEdge edge,
  int slot,
  int studSlot,
  _Opts o,
) {
  final walk = _RimWalk(m, edge);
  final n = o.i('clamps');
  const len = 0.034, h = 0.006;
  // (One clamp to a stretch of rim: see [_scrollsDeco].)
  final taken = <int>{};
  for (var i = 0; i < n; i++) {
    final s = walk.snap((i + 0.5) / n * walk.total);
    if (!walk.flat(s - len / 2) || !walk.flat(s + len / 2)) continue;
    if (!taken.add((s * 1e5).round())) continue;
    // (Sorted out from the face past the rim, as its studs are.)
    b.tagged(
      WeaponSlot.rim,
      role: 'clamps',
      lift: (Vector3(1, 0, 0), _studLift),
      () {
        final (_, _, nrm) = walk.frame(s);
        final (mo, mi) = walk.at(s);
        final inside = (mo + mi) * 0.5 - nrm * 0.02;
        Vector3 up(Vector3 p) => p + nrm * h;
        // (In two lengths: it bends with the rim.)
        final secs = [
          for (final d in [-len / 2, 0.0, len / 2]) walk.at(s + d),
        ];
        for (var j = 0; j < 2; j++) {
          final (o0, i0) = secs[j];
          final (o1, i1) = secs[j + 1];
          b.face(
            [up(o0), up(o1), up(i1), up(i0)],
            _metal,
            inside: inside,
            tone: 0.3,
          );
          b.face([o0, o1, up(o1), up(o0)], _metal, inside: inside, tone: 0.55);
          b.face([i0, i1, up(i1), up(i0)], _metal, inside: inside, tone: 0.55);
        }
        for (final (oe, ie) in [secs[0], secs[2]]) {
          b.face([oe, ie, up(ie), up(oe)], _metal, inside: inside, tone: 0.7);
        }
        // Two rivets, each on one half of the clamp's top.
        for (final (j, t) in const [(0, 0.46), (1, 0.54)]) {
          final (o0, i0) = secs[j];
          final (o1, i1) = secs[j + 1];
          final r = math.min(0.0055, (i0 - o0).length * 0.4);
          _rimStud(b, up(o0), up(i0), up(o1), up(i1), t, r, _metal, 0.6);
        }
      },
    );
  }
}

/// Scrolls round an ornate frame: curls hooking out past the rim's edge,
/// turn about, a bead between each pair.
void _scrollsDeco(
  _Builder b,
  int m,
  _RimEdge edge,
  int slot,
  int studSlot,
  _Opts o,
) {
  final walk = _RimWalk(m, edge);
  final n = o.i('scrolls');
  const r = 0.0036;
  // (One piece to a stretch of rim: on an outline of a few long
  // stretches, curls and beads snapped onto the same middles, one inside
  // another, and each lost the other.)
  final taken = <int>{};
  bool take(double s) => taken.add((s * 1e5).round());
  for (var i = 0; i < n; i++) {
    final s = walk.snap((i + 0.5) / n * walk.total);
    if (!take(s)) continue;
    final flip = i.isEven ? 1.0 : -1.0;
    b.tagged(
      WeaponSlot.rim,
      role: 'scrolls',
      lift: (Vector3(1, 0, 0), _studLift),
      () {
        final (along, across, nrm) = walk.frame(s);
        final (mo, mi) = walk.at(s);
        final out = -across;
        // The curl: from the rim's top out past its edge, hooking back.
        final p0 = (mo + mi) * 0.5 + nrm * r;
        final pts = [
          p0,
          mo + out * 0.015 + nrm * (r + 0.003) + along * (0.006 * flip),
          mo + out * 0.009 + nrm * (r + 0.004) + along * (0.026 * flip),
        ];
        for (var k = 0; k + 1 < pts.length; k++) {
          b.rod(pts[k], pts[k + 1], r, slot, sides: 3, tone: 0.3);
        }
        // The bead half way to the next curl.
        final half = walk.snap(s + walk.total / n / 2);
        if (!walk.flat(half) || !take(half)) return;
        final (bo, bi, bo1, bi1, bt) = walk.quad(half);
        _rimStud(
          b,
          bo,
          bi,
          bo1,
          bi1,
          bt,
          math.min(0.0085, (bi - bo).length * 0.42),
          studSlot,
          0.9,
        );
      },
    );
  }
}

// ---- bosses

/// A flat piece [h] thick lying on the face: [poly] (across, up; convex)
/// placed by [at], its top looking out whatever the face's curve under
/// it (a wide piece seated on a dome dips at its ends: judged from well
/// inside the shield, its top still looks out).
void _flat(
  _Builder b,
  List<(double, double)> poly,
  Vector3 Function(double a, double u, double d) at,
  double h,
  int slot, {
  double tone = 0.35,
}) {
  b.piece('prism', () {
    var ca = 0.0, cu = 0.0;
    var a0 = double.infinity, a1 = -double.infinity;
    var u0 = double.infinity, u1 = -double.infinity;
    for (final (a, u) in poly) {
      ca += a / poly.length;
      cu += u / poly.length;
      a0 = math.min(a0, a);
      a1 = math.max(a1, a);
      u0 = math.min(u0, u);
      u1 = math.max(u1, u);
    }
    // (In slabs along its length: a long piece sorts where each part of
    // it is, not all at its middle, so a dome over its middle covers it
    // there and it stands clear of the face at its ends.)
    final o = at(0, 0, 0);
    final along = a1 - a0 > u1 - u0 ? at(1, 0, 0) - o : at(0, 1, 0) - o;
    final across = along
      ..normalize()
      ..scale(0.045);
    b.faceSlabs(
      [for (final (a, u) in poly) at(a, u, h)],
      slot,
      inside: at(ca, cu, h) - Vector3(0.05, 0, 0),
      tone: tone,
      across: across,
    );
    final inside = at(ca, cu, h / 2);
    for (var k = 0; k < poly.length; k++) {
      final (pa, pu) = poly[k];
      final (qa, qu) = poly[(k + 1) % poly.length];
      b.face(
        [at(pa, pu, h), at(qa, qu, h), at(qa, qu, 0), at(pa, pu, 0)],
        slot,
        inside: inside,
        tone: tone + 0.2,
      );
    }
  });
}

/// A size for a wide flat boss (a star, wings): less room than a dome
/// has, so it stays on the shield.
const _bossSizeFlat = WeaponOption(
  'size',
  'Size',
  min: 0.5,
  max: 1.25,
  value: 1,
  steps: 9,
);

/// A winged cross: a tall cross of pointed bars under a dome, three
/// feathers fanning out each side.
double _wingedCrossBoss(_Builder b, Vector3 base, _Opts o) {
  final s = o['size'], h = o['height'];
  final tip = o.material('tip') ?? _gem;
  Vector3 at(double a, double u, double d) => base + Vector3(d, u, a);
  // (The flat pieces keep their thickness whatever the height: only
  // the dome rises with it.)
  for (final (l, w, tall, t) in [
    (0.15 * s, 0.014 * s, true, 0.005),
    (0.1 * s, 0.012 * s, false, 0.004),
  ]) {
    final e = w * 1.5;
    _flat(
      b,
      tall
          ? [
              (0.0, l),
              (w, l - e),
              (w, -l + e),
              (0.0, -l),
              (-w, -l + e),
              (-w, l - e),
            ]
          : [
              (l, 0.0),
              (l - e, w),
              (-l + e, w),
              (-l, 0.0),
              (-l + e, -w),
              (l - e, -w),
            ],
      at,
      t,
      _metal,
    );
  }
  for (final side in [1.0, -1.0]) {
    // (Thicker than a strap or a bar laid on the face: where they cross,
    // the wing is on top, as it sorts.)
    for (final (i, (len, ang)) in const [
      (0.095, 0.7),
      (0.09, 0.35),
      (0.08, 0.0),
    ].indexed) {
      final ca = math.cos(ang), sa = math.sin(ang);
      final ra = 0.04 * s, ru = 0.03 * s;
      final ta = ra + ca * len * s, tu = ru + sa * len * s;
      final wr = 0.016 * s, wt = 0.01 * s;
      _flat(
        b,
        [
          (side * (ra - sa * wr), ru + ca * wr),
          (side * (ta - sa * wt), tu + ca * wt),
          (side * (ta + sa * wt), tu - ca * wt),
          (side * (ra + sa * wr), ru - ca * wr),
        ],
        at,
        0.0075 - 0.0005 * i,
        _metal,
        tone: 0.3 + 0.1 * i,
      );
    }
  }
  _boss(b, base, 0.05 * s, 0.04 * h, tip: tip);
  return 0.04 * h;
}

/// A gem star: a long cut stone on a four-pointed star plate, a small
/// stone between each pair of points.
double _gemStarBoss(_Builder b, Vector3 base, _Opts o) {
  final s = o['size'], h = o['height'];
  Vector3 at(double a, double u, double d) => base + Vector3(d, u, a);
  _flat(
    b,
    [(0.0, 0.17 * s), (0.05 * s, 0.0), (0.0, -0.17 * s), (-0.05 * s, 0.0)],
    at,
    0.006 * h,
    _metal,
  );
  // (The side points start at the tall plate's edge, not under it.)
  for (final side in [1.0, -1.0]) {
    _flat(
      b,
      [
        (side * 0.04 * s, 0.04 * s),
        (side * 0.1 * s, 0.0),
        (side * 0.04 * s, -0.04 * s),
      ],
      at,
      0.0045 * h,
      _metal,
      tone: 0.4,
    );
  }
  b.jewel(
    base + Vector3(0.006 * h, 0, 0),
    Vector3(0.028 * h, 0, 0),
    Vector3(0, 0.055 * s, 0),
    Vector3(0, 0, 0.038 * s),
    _gem,
    back: Vector3(-0.006 * h, 0, 0),
  );
  for (final (a, u) in const [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
    b.stud(
      base + Vector3(0, u * 0.06 * s, a * 0.065 * s),
      Vector3(1, 0, 0),
      0.01 * s,
      _gem,
    );
  }
  return 0.034 * h;
}

/// A skull in bone: a domed cranium, dark eyes and nose, a jaw below
/// with a row of teeth.
double _skullBoss(_Builder b, Vector3 base, _Opts o) {
  final s = o['size'], h = o['height'];
  final r = 0.046 * s, hh = 0.038 * h;
  Vector3 at(double a, double u, double d) => base + Vector3(d, u, a);
  final top = base + Vector3(0, 0.012 * s, 0);
  _boss(b, top, r, hh, slot: 11, tip: 11, n: 10, flange: false);
  _flat(
    b,
    [
      (-0.03 * s, -0.02 * s),
      (0.03 * s, -0.02 * s),
      (0.022 * s, -0.056 * s),
      (-0.022 * s, -0.056 * s),
    ],
    at,
    0.014 * h,
    11,
    tone: 0.45,
  );
  // The eyes and nose: sunk in the dome's front.
  for (final a in [-0.018, 0.018]) {
    b.jewel(
      top + Vector3(0.9 * hh - 0.002, 0.004 * s, a * s),
      Vector3(0.005, 0, 0),
      Vector3(0, 0.011 * s, 0),
      Vector3(0, 0, 0.009 * s),
      _black,
    );
  }
  b.jewel(
    top + Vector3(0.88 * hh - 0.002, -0.012 * s, 0),
    Vector3(0.004, 0, 0),
    Vector3(0, 0.008 * s, 0),
    Vector3(0, 0, 0.005 * s),
    _black,
  );
  for (var i = 0; i < 4; i++) {
    b.stud(
      base + Vector3(0.014 * h, -0.045 * s, (-0.015 + 0.01 * i) * s),
      Vector3(1, 0, 0),
      0.0045 * s,
      6,
    );
  }
  return hh;
}

/// A starburst inlay: twelve flat rays, long and short turn about, the
/// short ones in the jewel's colour, a low cap in the middle.
double _starburstBoss(_Builder b, Vector3 base, _Opts o) {
  final s = o['size'], h = o['height'];
  Vector3 at(double a, double u, double d) => base + Vector3(d, u, a);
  const n = 12;
  for (var k = 0; k < n; k++) {
    final ang = k * 2 * math.pi / n;
    final long = k.isEven;
    final len = (long ? 0.14 : 0.09) * s, w = (long ? 0.013 : 0.01) * s;
    final ca = math.cos(ang), sa = math.sin(ang);
    final r0 = 0.033 * s;
    _flat(
      b,
      [
        (ca * r0 - sa * w, sa * r0 + ca * w),
        (ca * r0 + sa * w, sa * r0 - ca * w),
        (ca * len, sa * len),
      ],
      at,
      (long ? 0.004 : 0.0035) * h,
      long ? _metal : _gem,
    );
  }
  _boss(
    b,
    base,
    0.035 * s,
    0.014 * h,
    n: 10,
    flange: false,
    tip: o.material('tip') ?? _gem,
  );
  return 0.014 * h;
}

// ---- extras

/// How far the field reaches out from the middle on [side] at height
/// [up], less a margin (0: no field there).
double _room(_ShieldOn s, double side, double up, double margin) {
  final e = s.extent(up);
  if (e == null) return 0;
  return math.max(0.0, (side > 0 ? e.$2 : -e.$1) - margin);
}

/// The first height from [from] toward [limit] (by [step]) with room for
/// something [need] out from the middle on [side].
double _heightWithRoom(
  _ShieldOn s,
  double side,
  double from,
  double step,
  double limit,
  double need,
  double margin,
) {
  var u = from;
  while ((step < 0 ? u > limit : u < limit) &&
      _room(s, side, u, margin) < need) {
    u += step;
  }
  return u;
}

/// Chains hanging down each side of the face from a hook near the top
/// to one lower down, in links turn about flat and edge on.
void _chainsExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final n = o.i('links');
  const margin = 0.026;
  for (final side in [1.0, -1.0]) {
    final need = 0.25 * s.hw;
    final uA = _heightWithRoom(
      s,
      side,
      s.cy + 0.7 * (s.top - s.cy),
      -0.01,
      s.cy,
      need,
      margin,
    );
    final uB = _heightWithRoom(
      s,
      side,
      s.cy - 0.45 * (s.cy - s.bot),
      0.01,
      s.cy,
      need,
      margin,
    );
    final xA = _room(s, side, uA, margin), xB = _room(s, side, uB, margin);
    final at = <(double, double)>[];
    for (var i = 0; i <= n; i++) {
      final t = i / n, sag = 4 * t * (1 - t);
      final u = uA + (uB - uA) * t - 0.1 * (s.top - s.bot) * sag;
      // (It bows out a little, and stays within the field all the way.)
      final want = (xA * (1 - t) + xB * t) * 0.96 + 0.012 * sag;
      at.add((side * math.min(want, _room(s, side, u, margin)), u));
    }
    for (var i = 0; i < n; i++) {
      final (a0, u0) = at[i];
      final (a1, u1) = at[i + 1];
      final p0 = s.on(a0, u0), p1 = s.on(a1, u1);
      final d = p1 - p0;
      final len = d.length;
      if (len < 1e-6) continue;
      d.normalize();
      final nrm = s.normal((a0 + a1) / 2, (u0 + u1) / 2);
      final across = d.cross(nrm)..normalize();
      final flat = i.isEven;
      final lift = flat ? 0.004 : 0.01;
      b.jewel(
        (p0 + p1) * 0.5 + nrm * lift,
        d * (len * 0.48),
        flat ? nrm * 0.004 : across * 0.004,
        flat ? across * 0.011 : nrm * 0.01,
        _metal,
      );
    }
    for (final (a, u) in [at.first, at.last]) {
      b.stud(s.on(a, u), s.normal(a, u), 0.008, _metal);
    }
  }
}

/// A leather strap down each side of the face, riveted, hugging the
/// edge.
void _sideStrapsExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final n = o.i('rivets');
  const margin = 0.055;
  for (final side in [1.0, -1.0]) {
    final need = 0.3 * s.hw;
    final u0 = _heightWithRoom(
      s,
      side,
      s.cy + 0.72 * (s.top - s.cy),
      -0.01,
      s.cy + 0.1 * (s.top - s.cy),
      need,
      margin,
    );
    final u1 = _heightWithRoom(
      s,
      side,
      s.cy - 0.62 * (s.cy - s.bot),
      0.01,
      s.cy - 0.1 * (s.cy - s.bot),
      need,
      margin,
    );
    final x0 = _room(s, side, u0, margin), x1 = _room(s, side, u1, margin);
    // (Within the field all the way down: drawn in to the narrowest.)
    var k = 1.0;
    for (var i = 0; i <= 12; i++) {
      final t = i / 12;
      final x = x0 * (1 - t) + x1 * t;
      if (x > 1e-6) {
        k = math.min(k, _room(s, side, u0 + (u1 - u0) * t, margin) / x);
      }
    }
    k = k.clamp(0.0, 1.0);
    _faceBar(
      b,
      s.on,
      (side * x0 * k, u0),
      (side * x1 * k, u1),
      w: 0.028,
      studs: n - 2,
      slot: _wrap,
      studSlot: _metal,
      segs: math.max(4, ((u0 - u1).abs() / 0.04).ceil()),
      // (A broad boss, a winged cross, reaches out under them.)
      boss: (0, s.cy),
      near: double.infinity,
    );
  }
}

// ---- the parts

final _moreShapes = <WeaponPart>[
  WeaponPart(
    'castle',
    'Castle top',
    WeaponSlot.shape,
    const _ShapeDef(_castleShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'horned',
    'Horned',
    WeaponSlot.shape,
    const _ShapeDef(_hornedShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'scalloped',
    'Scalloped top',
    WeaponSlot.shape,
    const _ShapeDef(_scallopedShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'leaf',
    'Tall leaf',
    WeaponSlot.shape,
    const _ShapeDef(_leafShape, settles: true),
    options: _plateOptions(0.016),
  ),
  WeaponPart(
    'legion',
    'Legion',
    WeaponSlot.shape,
    const _ShapeDef(_legionShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'gothic',
    'Gothic spikes',
    WeaponSlot.shape,
    const _ShapeDef(_gothicShape, settles: true),
    options: _plateOptions(0.016),
  ),
  WeaponPart(
    'flaredHeater',
    'Flared heater',
    WeaponSlot.shape,
    const _ShapeDef(_flaredHeaterShape, settles: true),
    options: _plateOptions(),
  ),
];

const _moreFaces = <WeaponPart>[
  WeaponPart(
    'knotwork',
    'Knotwork',
    WeaponSlot.face,
    _FaceDef(_knotwork),
    options: [_swapColours],
  ),
  WeaponPart(
    'quartered',
    'Quartered charges',
    WeaponSlot.face,
    _FaceDef(_quartered),
    options: [_swapColours],
  ),
  WeaponPart(
    'triskele',
    'Triskele',
    WeaponSlot.face,
    _FaceDef(_triskele),
    options: [_swapColours],
  ),
  WeaponPart(
    'chevrons',
    'Chevrons',
    WeaponSlot.face,
    _FaceDef(_chevrons),
    options: [_swapColours],
  ),
  WeaponPart(
    'wyrm',
    'Coiled wyrm',
    WeaponSlot.face,
    _FaceDef(_wyrm),
    options: [_swapColours],
  ),
  WeaponPart(
    'radial',
    'Segmented radial',
    WeaponSlot.face,
    _FaceDef(_radial),
    options: [_swapColours],
  ),
  WeaponPart(
    'patchwork',
    'Patchwork',
    WeaponSlot.face,
    _FaceDef(_patchwork),
    options: [_swapColours],
  ),
];

WeaponOption _rimBand(double v) =>
    WeaponOption('band', 'Width', min: 0.04, max: 0.22, value: v, steps: 9);

final _moreRims = <WeaponPart>[
  WeaponPart(
    'scrolled',
    'Scrolled frame',
    WeaponSlot.rim,
    const _RimDef(_metal, deco: _scrollsDeco),
    options: [
      _rimBand(0.12),
      const WeaponOption(
        'scrolls',
        'Scrolls',
        min: 4,
        max: 10,
        value: 8,
        unit: WeaponUnit.count,
        steps: 6,
      ),
      _material,
    ],
  ),
  WeaponPart(
    'strapped',
    'Strapped, clamped',
    WeaponSlot.rim,
    const _RimDef(_wrap, deco: _clampsDeco, studSlot: _metal),
    options: [
      _rimBand(0.1),
      const WeaponOption(
        'clamps',
        'Clamps',
        min: 3,
        max: 10,
        value: 6,
        unit: WeaponUnit.count,
        steps: 7,
      ),
      _material,
    ],
  ),
  WeaponPart(
    'gilt',
    'Gold, riveted',
    WeaponSlot.rim,
    const _RimDef(9, studSlot: 9, studHeight: 0.5),
    options: _rimOptions(0.12, 20),
  ),
];

const _moreBosses = <WeaponPart>[
  WeaponPart(
    'wingedCross',
    'Winged cross',
    WeaponSlot.boss,
    _BossDef(_wingedCrossBoss),
    options: [_bossSizeFlat, _bossHeight, _material, _bossTip],
  ),
  WeaponPart(
    'gemStar',
    'Gem star',
    WeaponSlot.boss,
    _BossDef(_gemStarBoss, slot: _gem),
    options: [_bossSizeFlat, _bossHeight, _material],
  ),
  WeaponPart(
    'skull',
    'Skull',
    WeaponSlot.boss,
    _BossDef(_skullBoss, slot: 11),
    options: [_bossSize, _bossHeight, _material],
  ),
  WeaponPart(
    'starburst',
    'Starburst inlay',
    WeaponSlot.boss,
    _BossDef(_starburstBoss),
    options: [_bossSizeFlat, _bossHeight, _material, _bossTip],
  ),
];

const _moreExtras = <WeaponPart>[
  WeaponPart(
    'chains',
    'Hanging chains',
    WeaponSlot.extras,
    _ExtraDef(_chainsExtra, material: 'chainsMaterial'),
    options: [
      WeaponOption(
        'links',
        'Links',
        min: 6,
        max: 14,
        value: 10,
        unit: WeaponUnit.count,
        steps: 8,
      ),
      WeaponOption.material('chainsMaterial', 'Chain material'),
    ],
  ),
  WeaponPart(
    'sideStraps',
    'Side straps',
    WeaponSlot.extras,
    _ExtraDef(_sideStrapsExtra, slot: _wrap, material: 'strapsMaterial'),
    options: [
      WeaponOption(
        'rivets',
        'Rivets',
        min: 2,
        max: 8,
        value: 4,
        unit: WeaponUnit.count,
        steps: 6,
      ),
      WeaponOption.material('strapsMaterial', 'Strap material'),
    ],
  ),
];
