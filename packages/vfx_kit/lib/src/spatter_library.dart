// The spatter recipes: each a small drawing made of blobs, drops, lines
// and wear (spatter.dart's _Pad). Sizes are in texels of the picture.
part of 'spatter.dart';

const _any = ['floor', 'wall', 'object', 'vehicle', 'character'];
const _flat = ['floor', 'wall', 'object', 'vehicle'];
const _floor = ['floor'];
const _wall = ['wall', 'object', 'vehicle'];
const _body = ['character', 'object', 'vehicle'];

const _pi = math.pi;

Spatter _s(
  String id,
  SpatterGroup g,
  String label,
  List<String> on,
  void Function(_Pad p) paint, {
  int w = 64,
  int h = 64,
  bool soft = false,
  String lay = 'anywhere',
}) => Spatter._(
  id,
  g,
  label,
  on,
  paint,
  width: w,
  height: h,
  soft: soft,
  toon: g == SpatterGroup.toon,
  lay: lay,
);

// ------------------------------------------------------------ helpers

/// Drops along an arc round (cx, cy), each drawn out along the way the
/// swing went.
void _arc(
  _Pad p,
  double cx,
  double cy,
  double rad,
  double a0,
  double a1,
  int n, {
  double r0 = 1.5,
  double r1 = 1.5,
  double jitter = 1.2,
  double stretch = 3,
  double gapGrow = 0,
}) {
  for (var i = 0; i < n; i++) {
    var f = n == 1 ? 0.0 : i / (n - 1);
    f = math.pow(f, 1 + gapGrow).toDouble();
    final a = a0 + (a1 - a0) * f;
    final rr = rad + p.rnd(-jitter, jitter);
    final x = cx + math.cos(a) * rr, y = cy + math.sin(a) * rr;
    final r = (r0 + (r1 - r0) * f) * p.rnd(0.75, 1.2);
    final tan = a + (a1 > a0 ? _pi / 2 : -_pi / 2);
    if (r < 0.8) {
      p.fleck(x, y);
    } else {
      p.tear(x, y, r, tan, r * stretch);
    }
  }
}

/// Drops thrown straight out from (cx, cy).
void _radial(
  _Pad p,
  double cx,
  double cy,
  int n,
  double d0,
  double d1, {
  double r0 = 0.8,
  double r1 = 2,
  double stretch = 2.6,
}) {
  for (var i = 0; i < n; i++) {
    final a = p.turn;
    final f = p.rnd();
    final d = d0 + (d1 - d0) * f;
    final r = r0 + (r1 - r0) * p.rnd() * (1 - 0.5 * f);
    final x = cx + math.cos(a) * d, y = cy + math.sin(a) * d;
    if (r < 0.8) {
      p.fleck(x, y);
    } else {
      p.tear(x, y, r, a, r * stretch * (0.6 + f));
    }
  }
}

/// A stroke of many thin lines side by side: [f] gives the place at
/// u (0..1 along it) and v (-1..1 across it).
void _bundle(
  _Pad p,
  (double, double) Function(double u, double v) f, {
  int rows = 8,
  double r = 1.3,
  int steps = 14,
  double k = 1,
  double taper = 0,
  double ragged = 0.12,
}) {
  for (var i = 0; i < rows; i++) {
    final v = (rows == 1 ? 0.0 : -1 + 2 * i / (rows - 1)) + p.rnd(-0.06, 0.06);
    final u0 = p.rnd(0, ragged * 0.5), u1 = 1 - p.rnd(0, ragged);
    final pts = <(double, double, double)>[];
    for (var s = 0; s <= steps; s++) {
      final u = u0 + (u1 - u0) * s / steps;
      final (x, y) = f(u, v);
      pts.add((x, y, math.max(0.4, r * (1 - taper * u) * p.rnd(0.8, 1.15))));
    }
    p.path(pts, k: k);
  }
}

/// Lays [sub] on [p] with its middle at (cx, cy), turned and sized.
void _stamp(
  _Pad p,
  _Pad sub,
  double cx,
  double cy, {
  double rot = 0,
  double scale = 1,
  bool mirror = false,
}) {
  final ca = math.cos(rot), sa = math.sin(rot);
  final half = math.max(sub.w, sub.h) * scale * 0.75;
  for (var y = (cy - half).floor(); y <= (cy + half).ceil(); y++) {
    for (var x = (cx - half).floor(); x <= (cx + half).ceil(); x++) {
      if (x < 0 || y < 0 || x >= p.w || y >= p.h) continue;
      final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
      var u = (dx * ca + dy * sa) / scale;
      final v = (-dx * sa + dy * ca) / scale;
      if (mirror) u = -u;
      final sx = (u + sub.w / 2).floor(), sy = (v + sub.h / 2).floor();
      if (sx < 0 || sy < 0 || sx >= sub.w || sy >= sub.h) continue;
      final val = sub.t[sy * sub.w + sx];
      if (val <= 0) continue;
      final i = y * p.w + x;
      p.t[i] = math.min(3.0, math.max(p.t[i], val));
      if (sub.hi[sy * sub.w + sx] != 0) p.hi[i] = 1;
    }
  }
}

_Pad _sub(_Pad p, int n) => _Pad(64, 64, p.seed + n * 977, false);

/// A right hand, fingers up, in a 64 pad.
_Pad _hand(_Pad p, {bool palm = true, bool worn = true, int n = 1}) {
  final s = _sub(p, n);
  if (palm) {
    s.blob(33, 43, 11.5, lump: 0.07, lobes: 4, sy: 1.08, shine: false);
    s.blob(27, 50, 6, lump: 0.05, shine: false);
    // (The creases of the palm.)
    s.cut(24, 40, 42, 36, 0.7);
    s.cut(25, 46, 40, 45, 0.6);
  }
  const fx = [21.0, 28.5, 36.0, 43.0];
  const top = [15.0, 9.0, 11.0, 18.0];
  for (var f = 0; f < 4; f++) {
    final lean = (f - 1.5) * 0.05;
    for (var j = 0; j < 3; j++) {
      if (!palm && j > 0) continue;
      final y = top[f] + j * 6.6;
      s.blob(
        fx[f] + lean * (30 - y),
        y,
        3.1 - (j == 0 ? 0.3 : 0),
        lump: 0.04,
        sy: 1.25,
        shine: false,
      );
    }
  }
  // (The thumb, out to the side.)
  s.blob(12, 37, 3.3, lump: 0.04, sy: 1.3, rot: -0.6, shine: false);
  if (palm) s.blob(16.5, 43, 3.6, lump: 0.04, sy: 1.3, rot: -0.6, shine: false);
  if (worn) s.wear(0.2, long: 2.6, wide: 0.9, ang: 0.5);
  return s;
}

/// A bare right foot, toes up.
_Pad _foot(_Pad p, {int n = 2}) {
  final s = _sub(p, n);
  s.blob(31, 27, 10, lump: 0.05, sy: 0.82, shine: false);
  s.blob(33, 52, 7.2, lump: 0.05, sy: 1.12, shine: false);
  s.line(39, 31, 37, 48, 3.6, 3.4);
  const tx = [22.0, 29.5, 35.5, 40.5, 44.5];
  const ty = [11.0, 9.5, 11.0, 13.5, 17.0];
  const tr = [4.2, 2.8, 2.6, 2.3, 2.0];
  for (var i = 0; i < 5; i++) {
    s.blob(tx[i], ty[i], tr[i], lump: 0.03, sy: 1.15, shine: false);
  }
  s.wear(0.16, long: 3, wide: 0.9, ang: 0.3);
  return s;
}

/// A shoe's sole, toe up; [lug]: a boot's deep blocks.
_Pad _shoe(_Pad p, {bool lug = false, int n = 3}) {
  final s = _sub(p, n);
  s.line(32, 15, 32.5, 33, lug ? 11.5 : 10.5, 9);
  s.line(33, 34, 32.5, 44, lug ? 7 : 5.2, lug ? 7.5 : 6);
  s.blob(32.5, 52, lug ? 8.6 : 7.6, lump: 0.02, sy: 1.1, shine: false);
  if (lug) {
    for (var y = 8.0; y < 62; y += 6) {
      s.cut(18, y, 48, y + 1.5, 0.9);
    }
    s.cut(27, 4, 27.5, 40, 0.8);
    s.cut(37, 4, 37.5, 40, 0.8);
    s.cut(32.5, 44, 32.5, 62, 0.8);
    s.cut(20, 43, 46, 43, 1.7);
  } else {
    // (A zigzag tread.)
    for (var y = 7.0; y < 40; y += 4.5) {
      for (var x = 18.0; x < 48; x += 6) {
        s.cut(x, y + 2, x + 3, y, 0.6);
        s.cut(x + 3, y, x + 6, y + 2, 0.6);
      }
    }
    for (var y = 46.0; y < 60; y += 3.6) {
      s.cut(22, y, 43, y, 0.6);
    }
  }
  return s;
}

/// A paw, toes up.
_Pad _paw(_Pad p, {int n = 4}) {
  final s = _sub(p, n);
  s.blob(32, 41, 9.5, lump: 0.16, lobes: 3, rot: _pi / 2, shine: false);
  const tx = [17.5, 26.5, 37.5, 46.5];
  const ty = [27.0, 18.0, 18.0, 27.0];
  for (var i = 0; i < 4; i++) {
    s.blob(tx[i], ty[i], 4.6, lump: 0.03, sy: 1.25, shine: false);
  }
  return s;
}

/// A drop that hit at a slant, going along [ang]: an oval [stretch]
/// times as long as it is wide ([w]: half its width), a thin tail off
/// its far end and, from a shallow one, a small drop thrown on beyond.
void _angled(_Pad p, double x, double y, double w, double ang, double stretch) {
  final l = w * stretch, ca = math.cos(ang), sa = math.sin(ang);
  p.blob(x, y, l, sy: 1 / stretch, rot: ang, lump: 0.05, lobes: 5);
  if (stretch < 1.5) {
    // (Nearly straight down: short fine spines on its far edge.)
    for (var i = -3; i <= 3; i++) {
      final a = ang + i * 0.3;
      final e = l * (1 - 0.08 * i.abs());
      final out = w * p.rnd(0.22, 0.5);
      p.line(
        x + math.cos(a) * e * 0.9,
        y + math.sin(a) * e * 0.9,
        x + math.cos(a) * (e + out),
        y + math.sin(a) * (e + out),
        0.45,
        0.3,
      );
    }
    return;
  }
  final t = l * (0.25 + 0.1 * stretch);
  p.line(
    x + ca * l * 0.9,
    y + sa * l * 0.9,
    x + ca * (l + t),
    y + sa * (l + t),
    math.max(0.5, w * 0.35),
    0.4,
  );
  if (stretch >= 2) {
    final d = l + t + w * p.rnd(1.2, 2.4);
    p.blob(x + ca * d, y + sa * d, math.max(0.8, w * 0.32), lump: 0);
  }
}

// ------------------------------------------------------------ recipes

/// Every spatter, in the order of their numbers.
final List<Spatter> spatterLibrary = [
  // ---------------------------------------------------------- fine mist
  _s('mist_fine', SpatterGroup.mist, 'Fine mist cloud', _any, (p) {
    p.mist(430, (x, y) {
      final d = (x - 0.5) * (x - 0.5) + (y - 0.5) * (y - 0.5);
      return math.exp(-d * 11);
    });
  }, soft: true),
  _s(
    'mist_cone',
    SpatterGroup.mist,
    'Mist thrown one way',
    _any,
    (p) {
      p.mist(380, (x, y) {
        final a = math.atan2(y - 0.5, x - 0.02).abs();
        return a > 0.5 ? 0 : (1 - a / 0.5) * (1.05 - x);
      });
      p.spray(2, p.h / 2, 0, 0.6, p.w * 0.7, 14, r1: 1.3);
    },
    soft: true,
    lay: 'along x',
  ),
  _s('mist_core', SpatterGroup.mist, 'Mist round a wet middle', _any, (p) {
    p.blob(p.w / 2, p.h / 2, 4.5, k: 1.6, lump: 0.3);
    p.mist(520, (x, y) {
      final d = math.sqrt((x - 0.5) * (x - 0.5) + (y - 0.5) * (y - 0.5));
      return math.exp(-d * 7);
    });
    p.scatter(p.w / 2, p.h / 2, 16, 22, r1: 1.4);
  }, soft: true),
  _s(
    'mist_band',
    SpatterGroup.mist,
    'Band of mist',
    _flat,
    (p) {
      p.mist(420, (x, y) {
        final v = (y - 0.5 - 0.08 * math.sin(x * 7)) / 0.13;
        return math.exp(-v * v) * (0.5 + 0.5 * _noise(x * 6, 0, p.seed));
      });
    },
    soft: true,
    lay: 'along x',
  ),
  _s('mist_coarse', SpatterGroup.mist, 'Coarse mist and small drops', _any, (
    p,
  ) {
    p.mist(130, (x, y) => 1 - ((x - 0.5).abs() + (y - 0.5).abs()));
    p.scatter(p.w / 2, p.h / 2, 26, 44, r0: 0.6, r1: 1.7, power: 1.1);
  }),
  _s(
    'mist_cough',
    SpatterGroup.mist,
    'Coughed flecks in arcs',
    _any,
    (p) {
      for (var k = 0; k < 4; k++) {
        _arc(
          p,
          4,
          p.h - 4,
          14.0 + k * 12,
          -_pi / 2 + 0.1,
          -0.1,
          16 + k * 5,
          r0: 0.7,
          r1: 0.95,
          jitter: 3.5,
          stretch: 2,
        );
      }
      p.mist(90, (x, y) => (1 - x) * y);
    },
    soft: true,
    lay: 'corner',
  ),

  // ---------------------------------------------------------- droplets
  _s('drop_single', SpatterGroup.drops, 'One round drop', _any, (p) {
    p.blob(32, 32, 9, k: 1.5, lump: 0.05, lobes: 4);
    p.blob(47, 24, 1.6, lump: 0);
    p.blob(19, 45, 1.1, lump: 0);
    p.fleck(44, 46);
  }),
  _s(
    'drops_passive',
    SpatterGroup.drops,
    'Drops fallen straight down',
    _floor,
    (p) {
      final placed = <(double, double, double)>[];
      var tries = 0;
      while (placed.length < 8 && tries++ < 300) {
        final r = p.rnd(2, 5.8);
        final x = p.rnd(8, 56), y = p.rnd(8, 56);
        if (placed.any(
          (q) =>
              (q.$1 - x) * (q.$1 - x) + (q.$2 - y) * (q.$2 - y) <
              (q.$3 + r + 4) * (q.$3 + r + 4),
        )) {
          continue;
        }
        placed.add((x, y, r));
        p.blob(x, y, r, k: r > 4 ? 1.5 : 1, lump: 0.05, lobes: 3);
      }
    },
  ),
  _s(
    'drops_trail',
    SpatterGroup.drops,
    'Trail of drops from someone walking',
    _floor,
    (p) {
      var x = 7.0;
      while (x < p.w - 6) {
        final y = p.h / 2 + 9 * math.sin(x / 19) + p.rnd(-3, 3);
        final r = p.rnd(1.8, 3.8);
        p.blob(x, y, r, lump: 0.1, lobes: 6, k: r > 3 ? 1.5 : 1);
        // (Thrown on ahead as it landed moving.)
        if (p.rnd() < 0.7) p.blob(x + r + p.rnd(1.5, 3), y + p.rnd(-1, 1), 0.9);
        x += p.rnd(9, 15);
      }
    },
    w: 128,
    lay: 'along x',
  ),
  _s('drop_crown', SpatterGroup.drops, 'Drop fallen from high up', _floor, (p) {
    p.burst(32, 32, 16, rays: 15, inner: 0.62, sharp: 2, vary: 0.3, k: 1.5);
    for (var i = 0; i < 18; i++) {
      final a = p.turn, d = p.rnd(19, 27);
      p.blob(32 + math.cos(a) * d, 32 + math.sin(a) * d, p.rnd(0.7, 1.5));
    }
  }),
  _s('drops_angled', SpatterGroup.drops, 'Drops that hit at a slant', _any, (
    p,
  ) {
    for (var i = 0; i < 10; i++) {
      final r = p.rnd(1.3, 3.4);
      p.tear(
        p.rnd(6, 44),
        p.rnd(16, 58),
        r,
        -0.5 + p.rnd(-0.12, 0.12),
        r * p.rnd(3, 4.5),
      );
    }
  }),
  _s(
    'drops_cluster',
    SpatterGroup.drops,
    'One big drop and its small ones',
    _any,
    (p) {
      p.blob(28, 30, 8, k: 1.6, lump: 0.1);
      p.blob(45, 40, 4.2, lump: 0.08);
      p.blob(40, 17, 3, lump: 0.08);
      p.scatter(32, 32, 26, 16, r0: 0.6, r1: 1.6, hole: 0.4);
    },
  ),
  _s(
    'drop_scallop',
    SpatterGroup.drops,
    'Fat drop with a scalloped edge',
    _floor,
    (p) {
      p.blob(32, 32, 12.5, k: 1.8, lump: 0.1, lobes: 13);
      for (var i = 0; i < 13; i++) {
        final a = i / 13 * 2 * _pi + p.rnd(-0.1, 0.1);
        p.tear(
          32 + math.cos(a) * 14,
          32 + math.sin(a) * 14,
          1.3,
          a,
          p.rnd(2.5, 6),
        );
      }
      p.scatter(32, 32, 29, 7, r0: 0.6, r1: 1.1, hole: 0.85);
    },
  ),
  _s('drops_rain', SpatterGroup.drops, 'Shower of small drops', _any, (p) {
    for (var i = 0; i < 62; i++) {
      final x = p.rnd(2, 62), y = p.rnd(2, 62);
      final f = 1 - (x + y) / 128;
      final r = 0.5 + 2.6 * f * p.rnd(0.5, 1);
      if (r < 0.8) {
        p.fleck(x, y);
      } else {
        p.blob(x, y, r, lump: 0.08, lobes: 3);
      }
    }
  }),

  // ---------------------------------------------------------- cast-off
  _s('castoff_arc', SpatterGroup.castOff, 'Arc flung off a swing', _flat, (p) {
    _arc(
      p,
      32,
      92,
      70,
      -_pi * 0.68,
      -_pi * 0.32,
      11,
      r0: 1.9,
      r1: 1.5,
      stretch: 2.2,
    );
    p.scatter(32, 27, 30, 7, r1: 0.9, sy: 0.3, power: 1);
  }),
  _s(
    'castoff_double',
    SpatterGroup.castOff,
    'Two arcs, there and back',
    _flat,
    (p) {
      _arc(
        p,
        30,
        96,
        76,
        -_pi * 0.68,
        -_pi * 0.33,
        10,
        r0: 1.9,
        r1: 1.3,
        stretch: 2.2,
      );
      _arc(
        p,
        36,
        104,
        70,
        -_pi * 0.34,
        -_pi * 0.66,
        8,
        r0: 1.4,
        r1: 0.9,
        stretch: 2.2,
      );
    },
  ),
  _s(
    'castoff_taper',
    SpatterGroup.castOff,
    'Arc that thins as it goes',
    _flat,
    (p) {
      _arc(
        p,
        10,
        70,
        52,
        -_pi * 0.52,
        -_pi * 0.04,
        10,
        r0: 3.4,
        r1: 0.8,
        gapGrow: 0.45,
        stretch: 2,
      );
    },
  ),
  _s(
    'castoff_line',
    SpatterGroup.castOff,
    'Long flung line',
    _flat,
    (p) {
      var x = 6.0;
      while (x < p.w - 12) {
        final y = 40 - 14 * math.sin(x / 124 * _pi) + p.rnd(-1.5, 1.5);
        final r = p.rnd(1, 2.2);
        p.tear(x, y, r, -0.08 + (x / 124 - 0.5) * 0.4, r * p.rnd(3.5, 6));
        x += p.rnd(11, 18);
      }
    },
    w: 128,
    lay: 'along x',
  ),
  _s('castoff_heavy', SpatterGroup.castOff, 'Arc with a heavy start', _flat, (
    p,
  ) {
    p.blob(11, 48, 7, k: 1.7, lump: 0.3);
    p.scatter(11, 48, 12, 8, r1: 1.3, hole: 0.6);
    _arc(
      p,
      22,
      92,
      46,
      -_pi * 0.7,
      -_pi * 0.18,
      9,
      r0: 2.4,
      r1: 1,
      gapGrow: 0.3,
    );
  }),
  _s('castoff_whip', SpatterGroup.castOff, 'Whipped S-curve', _flat, (p) {
    _arc(
      p,
      20,
      8,
      26,
      _pi * 0.85,
      _pi * 0.15,
      7,
      r0: 1.5,
      r1: 1.9,
      stretch: 2.2,
    );
    _arc(
      p,
      46,
      46,
      22,
      -_pi * 0.85,
      -_pi * 0.1,
      7,
      r0: 1.9,
      r1: 1,
      stretch: 2.2,
    );
  }),
  _s(
    'castoff_overhead',
    SpatterGroup.castOff,
    'Line thrown up a wall',
    _wall,
    (p) {
      var y = p.h - 8.0;
      while (y > 14) {
        final f = 1 - y / p.h;
        final r = 2.6 - 1.7 * f + p.rnd(-0.3, 0.3);
        p.tear(
          32 + 7 * math.sin(y / 30) + p.rnd(-2, 2),
          y,
          r,
          -_pi / 2 + p.rnd(-0.1, 0.1),
          r * (3 + 3 * f),
        );
        y -= p.rnd(14, 21);
      }
    },
    h: 128,
    lay: 'upright',
  ),

  // ---------------------------------------------------------- impact
  _s('impact_star', SpatterGroup.impact, 'Burst with short rays', _any, (p) {
    p.burst(32, 32, 24, rays: 11, inner: 0.34, sharp: 2.4, k: 1.6);
    p.scatter(32, 32, 30, 34, r1: 1.3, hole: 0.5);
  }),
  _s('impact_rays', SpatterGroup.impact, 'Burst with long thin rays', _any, (
    p,
  ) {
    p.blob(32, 32, 6.5, k: 1.8, lump: 0.3, lobes: 7);
    for (var i = 0; i < 17; i++) {
      final a = i / 17 * 2 * _pi + p.rnd(-0.14, 0.14);
      final l = p.rnd(12, 28);
      final x = 32 + math.cos(a) * l, y = 32 + math.sin(a) * l;
      p.line(32 + math.cos(a) * 4, 32 + math.sin(a) * 4, x, y, 1.5, 0.35);
      if (p.rnd() < 0.7) {
        p.blob(x + math.cos(a) * 2.5, y + math.sin(a) * 2.5, p.rnd(0.7, 1.4));
      }
    }
  }),
  _s('impact_fan', SpatterGroup.impact, 'Burst thrown to one side', _any, (p) {
    p.burst(
      14,
      34,
      30,
      rays: 20,
      inner: 0.26,
      sharp: 2.2,
      from: -0.85,
      sweep: 1.7,
      k: 1.5,
    );
    p.spray(14, 34, 0, 1.5, 46, 40, r1: 1.6, near: 0.5);
  }, lay: 'along x'),
  _s(
    'impact_double',
    SpatterGroup.impact,
    'Two hits, one over the other',
    _any,
    (p) {
      p.burst(26, 28, 19, rays: 10, inner: 0.4, sharp: 2.2);
      p.burst(40, 38, 17, rays: 9, inner: 0.42, sharp: 2.6);
      p.scatter(33, 33, 30, 26, r1: 1.2, hole: 0.6);
    },
  ),
  _s(
    'impact_ring',
    SpatterGroup.impact,
    'Ring left round what was hit',
    _flat,
    (p) {
      p.blob(32, 32, 17, lump: 0.16, lobes: 7, hollow: 0.66, k: 1.4);
      _radial(p, 32, 32, 30, 19, 29, r0: 0.6, r1: 1.6);
    },
  ),
  _s(
    'impact_core_mist',
    SpatterGroup.impact,
    'Wet hit in a halo of mist',
    _any,
    (p) {
      p.blob(32, 32, 8, k: 2, lump: 0.3, lobes: 6);
      p.mist(330, (x, y) {
        final d = math.sqrt((x - 0.5) * (x - 0.5) + (y - 0.5) * (y - 0.5));
        return d < 0.1 ? 0 : math.exp(-d * 6.5);
      });
      _radial(p, 32, 32, 18, 10, 24, r0: 0.6, r1: 1.5);
    },
    soft: true,
  ),
  _s('impact_shot', SpatterGroup.impact, 'Scatter of drops, no middle', _any, (
    p,
  ) {
    _radial(p, 32, 32, 34, 5, 28, r0: 0.9, r1: 2.3, stretch: 2.2);
  }),
  _s('impact_chunks', SpatterGroup.impact, 'Burst with bits in it', _any, (p) {
    p.burst(32, 32, 22, rays: 9, inner: 0.42, sharp: 1.8, k: 1.3);
    for (var i = 0; i < 7; i++) {
      final a = p.turn, d = p.rnd(3, 22);
      p.blob(
        32 + math.cos(a) * d,
        32 + math.sin(a) * d,
        p.rnd(1.6, 3.2),
        k: 2.4,
        lump: 0.4,
        lobes: 3,
        shine: false,
      );
    }
    p.scatter(32, 32, 30, 22, r1: 1.2, hole: 0.6);
  }),
  _s('impact_sharp', SpatterGroup.impact, 'Small sharp burst', _any, (p) {
    p.burst(32, 32, 21, rays: 7, inner: 0.2, sharp: 5, vary: 0.5, k: 1.5);
    p.scatter(32, 32, 24, 9, r1: 1, hole: 0.7);
  }),

  // ---------------------------------------------------------- sprays
  _s(
    'spray_arterial',
    SpatterGroup.spray,
    'Spurts in a wave along a wall',
    _wall,
    (p) {
      final pts = <(double, double, double)>[];
      for (var x = 4.0; x <= p.w - 6; x += 3) {
        final f = x / p.w;
        pts.add((
          x,
          22 + 13 * math.sin(f * 4.2 * _pi) * (1 - 0.5 * f),
          2.4 - f,
        ));
      }
      p.path(pts, k: 1.5);
      for (final (x, y, r) in pts) {
        if (p.rnd() < 0.3) p.run(x, y, p.rnd(8, 30), r * 0.6, bead: 1.4);
        if (p.rnd() < 0.3) p.blob(x + p.rnd(-3, 3), y - p.rnd(3, 7), 0.9);
      }
    },
    w: 128,
    lay: 'upright',
  ),
  _s('spray_cone', SpatterGroup.spray, 'Wide spray one way', _any, (p) {
    p.spray(3, 32, 0, 0.95, 58, 62, r1: 2.3);
    p.blob(4, 32, 3, k: 1.5, lump: 0.3);
  }, lay: 'along x'),
  _s('spray_jet', SpatterGroup.spray, 'Narrow jet', _any, (p) {
    p.line(2, 32, 20, 32.5, 1.5, 0.3, 1.4);
    p.spray(3, 32, 0, 0.22, 60, 44, r1: 1.9, stretch: 3.6, near: 0.25);
  }, lay: 'along x'),
  _s(
    'spray_skid',
    SpatterGroup.spray,
    'Low spray drawn out long',
    _flat,
    (p) {
      for (var i = 0; i < 44; i++) {
        final r = p.rnd(0.9, 2.2);
        p.tear(
          p.rnd(2, 92),
          p.rnd(6, 58),
          r,
          p.rnd(-0.07, 0.07),
          r * p.rnd(5, 9),
        );
      }
    },
    w: 128,
    lay: 'along x',
  ),
  _s('spray_gush', SpatterGroup.spray, 'Gush with a heavy start', _any, (p) {
    p.blob(10, 32, 8, k: 2, lump: 0.3);
    p.path([(10, 32, 5), (24, 30, 3.5), (38, 33, 2), (50, 31, 0.8)], k: 1.4);
    p.spray(8, 32, 0, 0.8, 54, 40, r1: 2.2);
  }, lay: 'along x'),
  _s('spray_pulses', SpatterGroup.spray, 'Three spurts, each weaker', _any, (
    p,
  ) {
    for (var k = 0; k < 3; k++) {
      _arc(
        p,
        2,
        62,
        54.0 - k * 16,
        -_pi / 2 + 0.06,
        -0.08,
        15 - k * 3,
        r0: 2 - k * 0.4,
        r1: 1.1 - k * 0.2,
        jitter: 2.2,
        stretch: 2,
      );
    }
  }, lay: 'corner'),
  _s(
    'spray_back',
    SpatterGroup.spray,
    'Fine spray back from a hit',
    _any,
    (p) {
      p.mist(300, (x, y) {
        final a = math.atan2(y - 0.5, x - 0.04).abs();
        return a > 0.62 ? 0 : (1 - a / 0.62) * (1 - x * 0.8);
      });
      p.spray(3, 32, 0, 1, 40, 36, r0: 0.6, r1: 1.1, stretch: 2);
    },
    soft: true,
    lay: 'along x',
  ),
  _s('spray_streaks', SpatterGroup.spray, 'Long streaks spreading out', _any, (
    p,
  ) {
    for (var i = 0; i < 9; i++) {
      final a = -0.6 + i * 0.15 + p.rnd(-0.05, 0.05);
      final l = p.rnd(22, 58), from = p.rnd(4, 16);
      final x = 3 + math.cos(a) * l, y = 32 + math.sin(a) * l;
      p.line(3 + math.cos(a) * from, 32 + math.sin(a) * from, x, y, 0.3, 0.3);
      p.blob(x, y, p.rnd(1.1, 2.1), lump: 0.1);
      if (p.rnd() < 0.5) {
        p.blob(x + math.cos(a) * 4, y + math.sin(a) * 4, 0.8, lump: 0);
      }
    }
    p.blob(4, 32, 3.5, k: 1.5, lump: 0.3);
  }, lay: 'along x'),
  // ---------------------------------------------------------- splats
  _s('splat_lobed', SpatterGroup.splat, 'Fat splat', _any, (p) {
    p.blob(32, 32, 18, k: 1.8, lump: 0.3, lobes: 6);
    p.scatter(32, 32, 30, 15, r1: 1.7, hole: 0.72);
  }),
  _s('splat_fingers', SpatterGroup.splat, 'Splat with long fingers', _any, (p) {
    p.blob(32, 32, 11, k: 1.8, lump: 0.22, lobes: 5);
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * 2 * _pi + p.rnd(-0.25, 0.25);
      final l = p.rnd(15, 27);
      final x = 32 + math.cos(a) * l, y = 32 + math.sin(a) * l;
      p.line(32 + math.cos(a) * 8, 32 + math.sin(a) * 8, x, y, 2.8, 0.8);
      p.blob(x, y, p.rnd(1.4, 2.4), lump: 0.1);
    }
  }),
  _s('splat_pancake', SpatterGroup.splat, 'Flat round splat', _flat, (p) {
    p.blob(30, 33, 20, k: 1.2, lump: 0.16, lobes: 5, sy: 0.82);
    p.blob(53, 14, 4, lump: 0.23);
    p.scatter(32, 32, 30, 6, r1: 1.1, hole: 0.85);
  }),
  _s(
    'splat_crown',
    SpatterGroup.splat,
    'Big splat dropped from high up',
    _floor,
    (p) {
      p.burst(64, 64, 44, rays: 19, inner: 0.6, sharp: 2.2, vary: 0.3, k: 1.9);
      for (var i = 0; i < 40; i++) {
        final a = p.turn, d = p.rnd(46, 61);
        p.blob(64 + math.cos(a) * d, 64 + math.sin(a) * d, p.rnd(0.8, 2.6));
      }
    },
    w: 128,
    h: 128,
  ),
  _s('splat_gloop', SpatterGroup.splat, 'Gloopy heap of blobs', _any, (p) {
    for (final (x, y, r) in [
      (27.0, 28.0, 11.0),
      (39.0, 33.0, 10.0),
      (30.0, 41.0, 9.0),
      (43.0, 22.0, 6.0),
      (19.0, 38.0, 6.0),
    ]) {
      p.blob(x, y, r, lump: 0.24, lobes: 5);
    }
    p.scatter(32, 32, 29, 8, r1: 1.4, hole: 0.8);
  }),
  _s('splat_tail', SpatterGroup.splat, 'Splat with a tail', _any, (p) {
    p.blob(18, 36, 12, k: 1.8, lump: 0.22);
    p.tear(22, 34, 8, -0.2, 34, k: 1.3, satellite: false);
    p.spray(26, 33, -0.2, 0.5, 34, 18, r1: 1.4);
  }, lay: 'along x'),
  _s('splat_twin', SpatterGroup.splat, 'Two splats joined by a neck', _any, (
    p,
  ) {
    p.blob(20, 24, 11, k: 1.7, lump: 0.22);
    p.blob(45, 42, 9, k: 1.7, lump: 0.25);
    p.path([(24, 28, 4), (33, 34, 2.2), (42, 39, 3.5)]);
    p.scatter(32, 32, 30, 9, r1: 1.2, hole: 0.75);
  }),

  // ---------------------------------------------------------- pools
  _s(
    'pool_round',
    SpatterGroup.pool,
    'Round pool',
    _floor,
    (p) {
      p.blob(64, 64, 46, k: 2, lump: 0.14, lobes: 4);
      p._shine(52, 50, 30);
    },
    w: 128,
    h: 128,
  ),
  _s(
    'pool_kidney',
    SpatterGroup.pool,
    'Lopsided pool',
    _floor,
    (p) {
      p.blob(50, 58, 34, k: 1.3, lump: 0.23, lobes: 3);
      p.blob(82, 76, 28, k: 1.3, lump: 0.28, lobes: 4, shine: false);
      p.blob(66, 68, 22, k: 0.8, lump: 0.23, shine: false);
    },
    w: 128,
    h: 128,
  ),
  _s(
    'pool_tongue',
    SpatterGroup.pool,
    'Pool running off one way',
    _floor,
    (p) {
      p.blob(42, 42, 30, k: 2, lump: 0.23, lobes: 4);
      p.path([(56, 58, 12), (72, 76, 8), (86, 92, 6.5), (98, 104, 7)], k: 1.6);
      p.blob(102, 108, 11, k: 1.6, lump: 0.34);
    },
    w: 128,
    h: 128,
  ),
  _s(
    'pool_spread',
    SpatterGroup.pool,
    'Pool spreading thin at its edge',
    _floor,
    (p) {
      p.blob(64, 64, 52, k: 0.4, lump: 0.34, lobes: 5, shine: false);
      p.blob(62, 62, 36, k: 1.8, lump: 0.28, lobes: 4);
      for (var i = 0; i < 9; i++) {
        final a = p.turn, d = p.rnd(50, 60);
        p.blob(
          64 + math.cos(a) * d,
          64 + math.sin(a) * d,
          p.rnd(2, 4.5),
          k: 0.4,
          shine: false,
        );
      }
    },
    w: 128,
    h: 128,
  ),
  _s(
    'pool_clots',
    SpatterGroup.pool,
    'Pool thick with clots',
    _floor,
    (p) {
      p.blob(
        64,
        64,
        52,
        k: 1.2,
        lump: 0.28,
        lobes: 5,
        sy: 0.58,
        rot: 0.3,
        shine: false,
      );
      for (var i = 0; i < 15; i++) {
        final a = p.turn, d = p.rnd(0, 26);
        p.blob(
          64 + math.cos(a) * d,
          64 + math.sin(a) * d,
          p.rnd(3, 8),
          k: 1.2,
          lump: 0.34,
          lobes: 4,
          shine: i < 4,
        );
      }
    },
    w: 128,
    h: 128,
  ),
  _s(
    'pool_chain',
    SpatterGroup.pool,
    'Puddles strung along',
    _floor,
    (p) {
      const at = [(20.0, 34.0, 15.0), (52.0, 28.0, 11.0), (80.0, 36.0, 9.0)];
      for (final (x, y, r) in at) {
        p.blob(x, y, r, k: 1.8, lump: 0.32, lobes: 4);
      }
      p.blob(104, 30, 6, k: 1.3, lump: 0.32);
      p.blob(119, 34, 3.4, lump: 0.23);
      p.path([(30, 32, 2.5), (44, 29, 1.6), (62, 30, 2), (74, 34, 1.4)]);
      p.path([(86, 35, 1.6), (100, 31, 1.1), (114, 33, 0.8)]);
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'pool_seep',
    SpatterGroup.pool,
    'Pool seeping out from under a wall or door',
    _floor,
    (p) {
      p.blob(64, -4, 44, k: 2, lump: 0.32, lobes: 6, sy: 0.9);
      p.blob(28, -2, 20, k: 1.4, lump: 0.34, shine: false);
      p.blob(102, 0, 16, k: 1.4, lump: 0.34, shine: false);
      p.blob(64, 0, 62, k: 0.4, lump: 0.23, lobes: 7, sy: 0.72, shine: false);
    },
    w: 128,
    lay: 'top edge',
  ),

  // ---------------------------------------------------------- runs
  _s(
    'run_single',
    SpatterGroup.run,
    'One long run',
    _wall,
    (p) {
      p.blob(32, 13, 7, k: 1.6, lump: 0.3);
      p.run(32, 16, 88, 2.6, wander: 1.6, bead: 1.5, k: 1.4);
      p.scatter(32, 13, 14, 7, r1: 1.1, hole: 0.6);
    },
    h: 128,
    lay: 'upright',
  ),
  _s(
    'run_many',
    SpatterGroup.run,
    'Runs down from a smear',
    _wall,
    (p) {
      final pts = <(double, double, double)>[];
      for (var x = 8.0; x <= 120; x += 6) {
        pts.add((x, 12 + 3 * math.sin(x / 13), p.rnd(2.5, 4.5)));
      }
      p.path(pts, k: 1.4);
      for (var i = 0; i < 11; i++) {
        p.run(
          p.rnd(10, 118),
          13,
          p.rnd(14, 104),
          p.rnd(1, 2.4),
          wander: 1.2,
          bead: 1.5,
        );
      }
    },
    w: 128,
    h: 128,
    lay: 'upright',
  ),
  _s(
    'run_splat',
    SpatterGroup.run,
    'Splat on a wall, running',
    _wall,
    (p) {
      p.burst(32, 24, 19, rays: 10, inner: 0.5, sharp: 2.2, k: 1.6);
      for (final x in [22.0, 28.0, 35.0, 41.0, 46.0]) {
        p.run(x, 32 + p.rnd(0, 5), p.rnd(18, 82), p.rnd(1.2, 2.4), bead: 1.5);
      }
      p.scatter(32, 24, 26, 10, r1: 1.1, hole: 0.75);
    },
    h: 128,
    lay: 'upright',
  ),
  _s(
    'run_sheet',
    SpatterGroup.run,
    'Thick sheet coming down',
    _wall,
    (p) {
      p.line(0, 0, 64, 0, 9, 9, 1.6);
      var x = 4.0;
      while (x < 62) {
        final r = p.rnd(3, 6.5);
        p.run(x, 4, p.rnd(30, 112), r, wander: 0.5, bead: 0.9, k: 1.4);
        x += r * p.rnd(1.2, 2);
      }
    },
    h: 128,
    lay: 'top edge',
  ),
  _s(
    'run_spider',
    SpatterGroup.run,
    'Thin spidery runs',
    _wall,
    (p) {
      for (var i = 0; i < 13; i++) {
        final x = p.rnd(6, 58), y = p.rnd(4, 50);
        p.blob(x, y, p.rnd(1, 2), lump: 0.1);
        p.run(x, y, p.rnd(20, 70), 0.75, wander: 2.6, bead: 1.4);
      }
    },
    h: 128,
    lay: 'upright',
  ),
  _s(
    'run_fork',
    SpatterGroup.run,
    'Run that forks',
    _wall,
    (p) {
      p.blob(30, 12, 6.5, k: 1.6, lump: 0.25);
      p.run(30, 14, 44, 2.6, wander: 1, bead: 0, k: 1.4);
      p.path([(31, 58, 1.6), (23, 72, 1.2), (21, 100, 0.8)]);
      p.blob(21, 101, 1.9, lump: 0.05, sy: 1.25);
      p.path([(31, 58, 1.6), (39, 70, 1.3), (42, 86, 1)]);
      p.blob(42, 87, 2.1, lump: 0.05, sy: 1.25);
    },
    h: 128,
    lay: 'upright',
  ),
  _s(
    'run_lip',
    SpatterGroup.run,
    'Drips hanging off an edge',
    _wall,
    (p) {
      final pts = <(double, double, double)>[];
      for (var x = 0.0; x <= 128; x += 8) {
        pts.add((x, 1, p.rnd(3, 5.5)));
      }
      p.path(pts, k: 1.5);
      for (var i = 0; i < 15; i++) {
        final x = p.rnd(4, 124), l = p.rnd(6, 30);
        p.run(x, 3, l, p.rnd(1, 2), wander: 0.3, bead: 1.6);
        // (One let go.)
        if (p.rnd() < 0.35) p.blob(x + p.rnd(-1, 1), l + p.rnd(12, 24), 1.3);
      }
    },
    w: 128,
    lay: 'top edge',
  ),
  _s('run_beads', SpatterGroup.run, 'Short runs with fat beads', _wall, (p) {
    for (final x in [9.0, 19.0, 28.0, 38.0, 47.0, 56.0]) {
      final y = p.rnd(6, 26);
      p.blob(x, y, p.rnd(1.2, 1.9), lump: 0.15);
      p.run(x, y, p.rnd(9, 24), 0.8, wander: 0.6, bead: 2.4);
    }
  }, lay: 'upright'),

  // ---------------------------------------------------------- smears
  _s(
    'smear_palm',
    SpatterGroup.smear,
    'Broad smear of a hand',
    _flat,
    (p) {
      p.blob(16, 34, 10, k: 1.6, lump: 0.25);
      _bundle(
        p,
        (u, v) => (12 + u * 108, 34 + v * 13 - 9 * math.sin(u * _pi) * 0.6),
        rows: 11,
        r: 1.7,
      );
      p.wear(0.4, long: 16, wide: 1.1, edge: 1);
    },
    w: 128,
    lay: 'along x',
  ),
  _s('smear_arc', SpatterGroup.smear, 'Swipe in an arc', _flat, (p) {
    _bundle(
      p,
      (u, v) {
        final a = -_pi * 0.92 + u * _pi * 0.8, rr = 42 + v * 8;
        return (36 + math.cos(a) * rr, 62 + math.sin(a) * rr);
      },
      rows: 8,
      r: 1.5,
    );
    p.wear(0.42, ang: -0.6, long: 12, wide: 1.1, edge: 1);
  }),
  _s(
    'smear_dry',
    SpatterGroup.smear,
    'Dry streaky smear',
    _flat,
    (p) {
      _bundle(
        p,
        (u, v) => (6 + u * 116, 32 + v * 16 + 3 * math.sin(u * 5)),
        rows: 13,
        r: 1.2,
        ragged: 0.4,
      );
      p.wear(0.6, long: 22, wide: 0.8);
      p.matt();
    },
    w: 128,
    lay: 'along x',
  ),
  _s('smear_blob', SpatterGroup.smear, 'Smear pushed up into a heap', _flat, (
    p,
  ) {
    _bundle(p, (u, v) => (5 + u * 42, 32 + v * 10), rows: 8, r: 1.4);
    p.wear(0.4, long: 12, wide: 1);
    p.blob(51, 32, 9, k: 2, lump: 0.25, lobes: 5, sy: 1.3);
  }, lay: 'along x'),
  _s(
    'smear_fingers',
    SpatterGroup.smear,
    'Four fingers dragged down',
    _wall,
    (p) {
      const fx = [14.0, 26.0, 38.0, 49.0];
      const fy = [16.0, 9.0, 11.0, 19.0];
      for (var i = 0; i < 4; i++) {
        p.blob(fx[i], fy[i], 3.6, k: 1.5, lump: 0.05, sy: 1.3);
        final l = p.rnd(60, 100);
        p.path([
          (fx[i], fy[i], 3.2),
          (fx[i] + p.rnd(-2, 2), fy[i] + l * 0.5, 2.6),
          (fx[i] + p.rnd(-4, 4), fy[i] + l, 1),
        ]);
      }
      p.wear(0.36, ang: _pi / 2, long: 14, wide: 0.9, edge: 1.5);
    },
    h: 128,
    lay: 'upright',
  ),
  _s('smear_scrub', SpatterGroup.smear, 'Scrubbed round and round', _flat, (p) {
    for (var k = 0; k < 5; k++) {
      final a0 = p.turn, sw = p.rnd(2.5, 5);
      final rr = 7.0 + k * 4.6;
      _bundle(
        p,
        (u, v) {
          final a = a0 + u * sw;
          return (
            32 + math.cos(a) * (rr + v * 1.6),
            32 + math.sin(a) * (rr + v * 1.6) * 0.86,
          );
        },
        rows: 3,
        r: 1.3,
        steps: 22,
      );
    }
    p.wear(0.4, long: 4, wide: 2.2);
  }),
  _s('smear_smudge', SpatterGroup.smear, 'Smudged patch', _any, (p) {
    p.blob(32, 32, 20, k: 0.95, lump: 0.3, lobes: 5, shine: false);
    p.blob(27, 29, 9, k: 0.7, lump: 0.3, shine: false);
    p.wear(0.4, long: 4, wide: 3.5, edge: 1);
  }),

  // ---------------------------------------------------------- drags
  _s(
    'drag_wide',
    SpatterGroup.drag,
    'Wide drag mark',
    _floor,
    (p) {
      _bundle(
        p,
        (u, v) => (u * 128, 32 + v * 19 + 4 * math.sin(u * 4)),
        rows: 15,
        r: 1.8,
        ragged: 0.02,
      );
      p.wear(0.36, long: 26, wide: 1.2, edge: 1);
      p.matt();
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'drag_heels',
    SpatterGroup.drag,
    'Two heels dragged',
    _floor,
    (p) {
      for (final y0 in [20.0, 44.0]) {
        final ph = p.turn;
        final pts = <(double, double, double)>[];
        for (var x = 0.0; x <= 128; x += 6) {
          pts.add((x, y0 + 2.5 * math.sin(x / 17 + ph), p.rnd(2.2, 3.4)));
        }
        p.path(pts);
      }
      p.wear(0.28, long: 18, wide: 1);
      p.matt();
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'drag_clumps',
    SpatterGroup.drag,
    'Drag mark with clots left along it',
    _floor,
    (p) {
      _bundle(
        p,
        (u, v) => (u * 128, 32 + v * 14 + 5 * math.sin(u * 6)),
        rows: 10,
        r: 1.6,
        ragged: 0.02,
      );
      p.wear(0.34, long: 20, wide: 1.1, edge: 1);
      p.matt();
      for (var i = 0; i < 7; i++) {
        p.blob(
          p.rnd(10, 118),
          32 + p.rnd(-12, 12),
          p.rnd(2.4, 5),
          k: 1.8,
          lump: 0.35,
          lobes: 4,
        );
      }
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'drag_curve',
    SpatterGroup.drag,
    'Drag mark round a bend',
    _floor,
    (p) {
      _bundle(
        p,
        (u, v) {
          final a = _pi + u * _pi / 2, rr = 86 + v * 17;
          return (128 + math.cos(a) * rr, 128 + math.sin(a) * rr);
        },
        rows: 13,
        r: 1.8,
        steps: 22,
        ragged: 0.02,
      );
      p.wear(0.36, ang: -_pi / 4, long: 9, wide: 1.6, edge: 1);
      p.matt();
    },
    w: 128,
    h: 128,
    lay: 'corner',
  ),
  _s(
    'drag_fade',
    SpatterGroup.drag,
    'Drag mark running dry',
    _floor,
    (p) {
      _bundle(
        p,
        (u, v) => (u * 124, 32 + v * (17 - 6 * u) + 3 * math.sin(u * 5)),
        rows: 13,
        r: 1.7,
        taper: 0.5,
        ragged: 0.5,
      );
      p.wear(0.3, long: 22, wide: 1, edge: 1);
      p.mask(
        (x, y) => _hash2(x ~/ 3, y, p.seed) > math.pow(x / 128, 1.4) * 0.9,
      );
      p.matt();
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'drag_pool',
    SpatterGroup.drag,
    'Pool, and the drag away from it',
    _floor,
    (p) {
      _bundle(
        p,
        (u, v) => (26 + u * 100, 32 + v * (17 - 7 * u)),
        rows: 12,
        r: 1.7,
        taper: 0.3,
        ragged: 0.3,
      );
      p.wear(0.36, long: 22, wide: 1.1, edge: 1);
      p.matt();
      p.blob(22, 32, 19, k: 2, lump: 0.14, lobes: 5);
    },
    w: 128,
    lay: 'along x',
  ),

  // ---------------------------------------------------------- prints
  _s('print_hand', SpatterGroup.print, 'Hand print', _any, (p) {
    _stamp(p, _hand(p), 32, 32, rot: 0.12);
  }, lay: 'upright'),
  _s(
    'print_hand_slide',
    SpatterGroup.print,
    'Hand print sliding down',
    _wall,
    (p) {
      for (final (x, y) in [
        (20.0, 22.0),
        (27.5, 16.0),
        (35.0, 18.0),
        (42.0, 25.0),
        (26.0, 50.0),
        (36.0, 52.0),
        (31.0, 54.0),
      ]) {
        p.path([
          (x, y, 2.4),
          (x + p.rnd(-2, 2), y + 30, 2),
          (x + p.rnd(-3, 3), y + p.rnd(44, 68), 0.7),
        ]);
      }
      p.wear(0.42, ang: _pi / 2, long: 13, wide: 0.9, edge: 1);
      _stamp(p, _hand(p, worn: false), 32, 34, mirror: true);
    },
    h: 128,
    lay: 'upright',
  ),
  _s('print_fingers', SpatterGroup.print, 'Fingertips only', _any, (p) {
    _stamp(p, _hand(p, palm: false), 32, 44, scale: 1.25, rot: -0.15);
  }, lay: 'upright'),
  _s('print_foot', SpatterGroup.print, 'Bare foot print', _floor, (p) {
    _stamp(p, _foot(p), 32, 32, rot: 0.1);
  }, lay: 'upright'),
  _s('print_shoe', SpatterGroup.print, 'Shoe print', _floor, (p) {
    _stamp(p, _shoe(p), 32, 32, rot: -0.08);
  }, lay: 'upright'),
  _s(
    'print_boot',
    SpatterGroup.print,
    'Heavy boot print, part worn',
    _floor,
    (p) {
      _stamp(p, _shoe(p, lug: true), 32, 64, scale: 1.8, rot: 0.06);
      p.wear(0.3, long: 5, wide: 4);
      p.scatter(32, 100, 16, 8, r1: 1.2, hole: 0.5);
    },
    h: 128,
    lay: 'upright',
  ),
  _s('print_paw', SpatterGroup.print, 'Paw prints', _floor, (p) {
    _stamp(p, _paw(p), 21, 42, scale: 0.6, rot: -0.2);
    _stamp(p, _paw(p), 44, 22, scale: 0.6, rot: 0.15);
  }, lay: 'upright'),
  _s(
    'print_steps',
    SpatterGroup.print,
    'Shoe prints walking off, fading',
    _floor,
    (p) {
      final shoe = _shoe(p);
      for (var i = 0; i < 3; i++) {
        final q = _Pad(128, 64, p.seed + i, false);
        _stamp(
          q,
          shoe,
          26.0 + i * 38,
          i.isEven ? 19 : 45,
          rot: _pi / 2 + (i.isEven ? -0.08 : 0.08),
          scale: 0.72,
          mirror: i.isOdd,
        );
        if (i > 0) q.wear(0.16 + i * 0.17, long: 4, wide: 3);
        for (var k = 0; k < q.t.length; k++) {
          if (q.t[k] > p.t[k]) p.t[k] = q.t[k];
        }
      }
    },
    w: 128,
    lay: 'along x',
  ),
  _s('print_dabs', SpatterGroup.print, 'Fingertip dabs', _any, (p) {
    for (var i = 0; i < 10; i++) {
      p.blob(
        p.rnd(8, 56),
        p.rnd(8, 56),
        p.rnd(2.4, 3.4),
        lump: 0.05,
        sy: 1.35,
        rot: p.rnd(-0.5, 0.5),
        shine: false,
      );
    }
    p.wear(0.24, long: 2.6, wide: 0.9, ang: 0.6);
  }),

  // ---------------------------------------------------------- wipes
  _s(
    'wipe_swoosh',
    SpatterGroup.wipe,
    'Wiped with a cloth',
    _flat,
    (p) {
      _bundle(
        p,
        (u, v) => (6 + u * 116, 44 + v * (14 - 5 * u) - 20 * math.sin(u * 2.2)),
        rows: 16,
        r: 1.7,
        taper: 0.4,
        ragged: 0.4,
      );
      p.wear(0.4, ang: -0.2, long: 30, wide: 0.75);
      p.matt();
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'wipe_mop',
    SpatterGroup.wipe,
    'Mopped in sweeps',
    _floor,
    (p) {
      for (var k = 0; k < 3; k++) {
        _bundle(
          p,
          (u, v) {
            final a = -_pi * 0.9 + u * _pi * 0.8, rr = 50.0 + v * 11;
            return (
              64 + math.cos(a) * rr,
              76.0 + k * 22 + math.sin(a) * rr * 0.55,
            );
          },
          rows: 11,
          r: 1.6,
          steps: 20,
        );
      }
      p.wear(0.46, long: 16, wide: 1);
      p.matt();
    },
    w: 128,
    h: 128,
  ),
  _s('wipe_through', SpatterGroup.wipe, 'Splat with a wipe through it', _flat, (
    p,
  ) {
    p.blob(32, 32, 20, k: 1.7, lump: 0.28, lobes: 6);
    p.scatter(32, 32, 30, 14, r1: 1.5, hole: 0.72);
    p.cut(2, 46, 62, 20, 6);
    // (What the cloth left in its path.)
    final q = _Pad(64, 64, p.seed + 1, false);
    _bundle(q, (u, v) => (2 + u * 60, 46 - u * 26 + v * 5), rows: 6, r: 0.8);
    q.wear(0.5, ang: -0.41, long: 14, wide: 0.8);
    for (var k = 0; k < q.t.length; k++) {
      if (q.t[k] > p.t[k]) p.t[k] = math.min(q.t[k], 0.7);
    }
  }),
  _s(
    'wipe_zigzag',
    SpatterGroup.wipe,
    'Wiped back and forth',
    _flat,
    (p) {
      const at = [(8.0, 14.0), (112.0, 22.0), (16.0, 36.0), (118.0, 46.0)];
      for (var i = 0; i + 1 < at.length; i++) {
        final (x0, y0) = at[i];
        final (x1, y1) = at[i + 1];
        _bundle(
          p,
          (u, v) => (x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + v * 6),
          rows: 7,
          r: 1.4,
          ragged: 0.05,
        );
      }
      p.wear(0.48, long: 22, wide: 0.85);
      p.matt();
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'wipe_half',
    SpatterGroup.wipe,
    'Pool half wiped away',
    _floor,
    (p) {
      p.blob(52, 64, 40, k: 2, lump: 0.1, lobes: 4);
      p.mask((x, y) => x < 58 + 6 * math.sin(y / 9));
      _bundle(
        p,
        (u, v) => (56 + u * 68, 64 + v * 34 * (1 - 0.3 * u)),
        rows: 18,
        r: 1.5,
        taper: 0.5,
        ragged: 0.6,
      );
      p.wear(0.44, long: 24, wide: 0.9, edge: 2);
    },
    w: 128,
    h: 128,
  ),

  // ---------------------------------------------------------- dried
  _s(
    'dried_pool',
    SpatterGroup.dried,
    'Dried pool, cracked',
    _floor,
    (p) {
      p.blob(64, 64, 46, k: 2, lump: 0.1, lobes: 5, shine: false);
      p.blob(64, 64, 46, k: 0.1, lump: 0.1, hollow: 0.9, shine: false);
      p.crack(11, flake: 0.07);
    },
    w: 128,
    h: 128,
  ),
  _s('dried_flaking', SpatterGroup.dried, 'Splat flaking off', _any, (p) {
    p.blob(32, 32, 19, k: 1.7, lump: 0.28, lobes: 6, shine: false);
    p.scatter(32, 32, 30, 12, r1: 1.4, hole: 0.72);
    p.crack(5.5, flake: 0.34);
  }),
  _s('dried_rings', SpatterGroup.dried, 'Old rings left by drops', _flat, (p) {
    p.blob(26, 28, 16, lump: 0.08, hollow: 0.8, shine: false);
    p.blob(42, 40, 12, lump: 0.1, hollow: 0.78, shine: false);
    p.blob(20, 49, 6, lump: 0.1, hollow: 0.66, shine: false);
    p.blob(49, 17, 4.5, lump: 0.1, hollow: 0.6, shine: false);
  }),
  _s(
    'dried_run',
    SpatterGroup.dried,
    'Old runs, cracked',
    _wall,
    (p) {
      p.blob(32, 12, 9, k: 1.6, lump: 0.3, shine: false);
      for (final x in [24.0, 32.0, 40.0]) {
        p.run(x, 14, p.rnd(50, 100), p.rnd(2.6, 4), bead: 1.3, k: 1.4);
      }
      p.matt();
      p.crack(7, flake: 0.1, gap: 0.07);
    },
    h: 128,
    lay: 'upright',
  ),
  _s('dried_specks', SpatterGroup.dried, 'Old dull specks', _any, (p) {
    p.scatter(32, 32, 30, 80, r0: 0.5, r1: 2, power: 1);
    p.wear(0.3, long: 2, wide: 2);
    p.matt();
  }),
  _s('dried_peel', SpatterGroup.dried, 'Mostly peeled away', _any, (p) {
    p.blob(32, 32, 24, k: 1.3, lump: 0.2, lobes: 5, shine: false);
    p.crack(6.5, flake: 0.6);
  }),
  _s('dried_stain', SpatterGroup.dried, 'Stain soaked in', _any, (p) {
    p.blob(30, 31, 19, k: 0.45, lump: 0.25, lobes: 5, shine: false);
    p.blob(40, 38, 13, k: 0.45, lump: 0.3, shine: false);
    p.blob(30, 31, 19, k: 0.5, lump: 0.25, hollow: 0.86, shine: false);
    p.blob(24, 26, 7, k: 0.5, lump: 0.3, shine: false);
  }, soft: true),

  // ---------------------------------------------------------- edges
  _s(
    'edge_wall_base',
    SpatterGroup.edge,
    'Kicked up the foot of a wall',
    _wall,
    (p) {
      for (var i = 0; i < 60; i++) {
        final x = p.rnd(2, 126), up = math.pow(p.rnd(), 1.7).toDouble() * 56;
        final r = p.rnd(1, 3.2) * (1 - up / 75);
        if (r < 0.8) {
          p.fleck(x, 63 - up);
        } else {
          p.tear(
            x,
            63 - up,
            r,
            -_pi / 2 + p.rnd(-0.35, 0.35),
            r * p.rnd(2.5, 4.5),
          );
        }
      }
      final pts = <(double, double, double)>[];
      for (var x = 0.0; x <= 128; x += 8) {
        pts.add((x, 64, p.rnd(1, 4)));
      }
      p.path(pts, k: 1.4);
      p.mist(170, (x, y) => y * y * y);
    },
    w: 128,
    lay: 'bottom edge',
  ),
  _s(
    'edge_floor_wall',
    SpatterGroup.edge,
    'Pooled along the foot of a wall',
    _floor,
    (p) {
      final pts = <(double, double, double)>[];
      for (var x = 0.0; x <= 128; x += 7) {
        pts.add((x, 0, p.rnd(3.5, 9)));
      }
      p.path(pts, k: 2);
      for (var i = 0; i < 6; i++) {
        p.blob(p.rnd(8, 120), p.rnd(2, 8), p.rnd(5, 11), k: 1.3, lump: 0.25);
      }
      p.line(0, 0, 128, 0, 17, 14, 0.4);
      p.scatter(64, 24, 60, 16, r1: 1.4, sy: 0.3, power: 1);
    },
    w: 128,
    lay: 'top edge',
  ),
  _s('edge_corner', SpatterGroup.edge, 'Burst into a corner', _flat, (p) {
    p.burst(0, 0, 50, rays: 26, inner: 0.3, sharp: 2.4, k: 1.6, shine: false);
    p.spray(0, 0, _pi / 4, 1.5, 60, 46, r1: 1.6, near: 0.45);
  }, lay: 'corner'),
  _s(
    'edge_wrap',
    SpatterGroup.edge,
    'Spray that carries on round a corner',
    _wall,
    (p) {
      p.spray(4, 32, 0, 0.85, 60, 60, r1: 1.8);
      // (Past the fold the wall turns away: the same drops land longer.)
      for (var i = 0; i < 34; i++) {
        final r = p.rnd(0.9, 2);
        p.tear(
          p.rnd(66, 104),
          32 + p.rnd(-26, 26),
          r,
          p.rnd(-0.12, 0.12),
          r * p.rnd(6, 10),
        );
      }
    },
    w: 128,
    lay: 'fold at the middle',
  ),
  _s('edge_lip', SpatterGroup.edge, 'Over the edge of a thing', _body, (p) {
    p.line(0, 0, 64, 0, 4.5, 6, 1.6);
    p.blob(22, 3, 8, k: 1.4, lump: 0.3);
    for (var i = 0; i < 7; i++) {
      p.run(p.rnd(4, 60), 3, p.rnd(8, 40), p.rnd(1, 2), wander: 0.5, bead: 1.6);
    }
    p.scatter(32, 34, 28, 12, r1: 1.2, power: 1);
  }, lay: 'top edge'),
  _s('edge_corner_pool', SpatterGroup.edge, 'Pool in a corner', _floor, (p) {
    p.blob(0, 64, 52, k: 0.4, lump: 0.28, lobes: 9, shine: false);
    p.blob(0, 64, 40, k: 2, lump: 0.23, lobes: 9, shine: false);
    p._shine(22, 48, 12);
  }, lay: 'corner'),

  // ---------------------------------------------------------- cartoon
  _s('toon_splat', SpatterGroup.toon, 'Comic splat', _any, (p) {
    p.burst(31, 32, 25, rays: 9, inner: 0.52, sharp: 1.5, vary: 0.3);
    p.blob(55, 12, 3.4, lump: 0);
    p.blob(9, 52, 2.6, lump: 0);
    p.blob(56, 54, 2, lump: 0);
  }),
  _s(
    'toon_splat_drips',
    SpatterGroup.toon,
    'Comic splat, dripping',
    _wall,
    (p) {
      p.burst(32, 30, 25, rays: 10, inner: 0.56, sharp: 1.6, vary: 0.25);
      for (final (x, l, r) in [
        (20.0, 34.0, 3.4),
        (33.0, 62.0, 4.2),
        (45.0, 22.0, 3.0),
      ]) {
        p.line(x, 38, x, 40 + l, r, r * 0.8);
        p.blob(x, 42 + l, r * 1.5, lump: 0, sy: 1.2);
      }
    },
    h: 128,
    lay: 'upright',
  ),
  _s('toon_drop', SpatterGroup.toon, 'One big round drop', _any, (p) {
    p.blob(32, 40, 15, lump: 0);
    p.line(32, 34, 32, 8, 11, 0.5);
  }, lay: 'upright'),
  _s('toon_drops', SpatterGroup.toon, 'Three flying drops', _any, (p) {
    for (final (x, y, r, a) in [
      (20.0, 42.0, 9.0, -0.9),
      (42.0, 30.0, 6.5, -0.6),
      (52.0, 50.0, 4.0, -0.3),
    ]) {
      p.blob(x, y, r, lump: 0);
      p.line(
        x - math.cos(a) * r * 0.3,
        y - math.sin(a) * r * 0.3,
        x - math.cos(a) * r * 2.2,
        y - math.sin(a) * r * 2.2,
        r * 0.75,
        0.5,
      );
    }
  }),
  _s(
    'toon_ink',
    SpatterGroup.toon,
    'Ink splash',
    _any,
    (p) {
      p.blob(64, 64, 26, lump: 0.12, lobes: 5);
      for (var i = 0; i < 9; i++) {
        final a = i / 9 * 2 * _pi + p.rnd(-0.2, 0.2);
        final l = p.rnd(36, 52);
        final x = 64 + math.cos(a) * l, y = 64 + math.sin(a) * l;
        p.line(64 + math.cos(a) * 18, 64 + math.sin(a) * 18, x, y, 6, 2.6);
        p.blob(x, y, p.rnd(4.5, 7), lump: 0);
        if (i.isEven) {
          p.blob(x + math.cos(a) * 11, y + math.sin(a) * 11, 2.6, lump: 0);
        }
      }
    },
    w: 128,
    h: 128,
  ),
  _s('toon_crown', SpatterGroup.toon, 'Crown splash, from the side', _any, (p) {
    p.blob(32, 52, 22, lump: 0, sy: 0.3);
    for (final (x, top, lean) in [
      (12.0, 30.0, -7.0),
      (22.0, 18.0, -3.0),
      (32.0, 12.0, 0.0),
      (42.0, 18.0, 3.0),
      (52.0, 30.0, 7.0),
    ]) {
      p.line(x, 50, x + lean, top + 6, 4, 2);
      p.blob(x + lean * 1.25, top, 3.6, lump: 0);
    }
  }, lay: 'upright'),
  _s('toon_puddle', SpatterGroup.toon, 'Puddle', _floor, (p) {
    p.blob(32, 36, 24, lump: 0.1, lobes: 4, sy: 0.55);
    p.blob(50, 46, 8, lump: 0, sy: 0.6);
    p._shine(38, 38, 9);
  }),
  _s(
    'toon_goo_edge',
    SpatterGroup.toon,
    'Goo dripping off an edge',
    _wall,
    (p) {
      p.line(0, 0, 128, 0, 9, 9);
      var x = 8.0;
      while (x < 124) {
        final l = p.rnd(8, 40), r = p.rnd(3.5, 6);
        p.line(x, 4, x, 6 + l, r, r * 0.7);
        p.blob(x, 8 + l, r * 1.35, lump: 0, sy: 1.15);
        x += r * 2 + p.rnd(4, 10);
      }
    },
    w: 128,
    lay: 'top edge',
  ),
  _s('toon_burst', SpatterGroup.toon, 'Pointed burst', _any, (p) {
    p.burst(32, 32, 30, rays: 13, inner: 0.42, sharp: 1, vary: 0.2);
  }),
  _s('toon_spurt', SpatterGroup.toon, 'Spurt of blobs', _any, (p) {
    for (var i = 0; i < 7; i++) {
      final a = -_pi * 0.46 + i * 0.2;
      final d = 14.0 + i * 7.4;
      p.blob(
        4 + math.cos(a) * d,
        60 + math.sin(a) * d * 1.02,
        8.4 - i * 0.95,
        lump: 0.04,
      );
    }
  }, lay: 'corner'),
  _s('toon_hand', SpatterGroup.toon, 'Hand print', _any, (p) {
    _stamp(p, _hand(p, worn: false), 32, 33, scale: 1.05, rot: -0.1);
  }, lay: 'upright'),
  _s('toon_foot', SpatterGroup.toon, 'Foot print', _floor, (p) {
    final f = _sub(p, 9);
    f.blob(31, 27, 11, lump: 0, sy: 0.85);
    f.blob(33, 51, 8, lump: 0, sy: 1.1);
    f.line(37, 31, 36, 48, 5, 5);
    for (final (x, y, r) in [
      (21.0, 10.0, 4.6),
      (30.0, 7.5, 3.3),
      (37.0, 9.0, 3.0),
      (43.0, 12.5, 2.7),
      (47.5, 17.5, 2.4),
    ]) {
      f.blob(x, y, r, lump: 0);
    }
    _stamp(p, f, 32, 32, rot: 0.12);
  }, lay: 'upright'),
  _s(
    'toon_smear',
    SpatterGroup.toon,
    'Thick smear',
    _flat,
    (p) {
      p.path([(14, 36, 12), (50, 28, 11), (90, 32, 10), (114, 30, 6)]);
      p.cut(40, 24, 124, 26, 1.4);
      p.cut(58, 36, 124, 35, 1.4);
      p.cut(84, 31, 124, 31, 1.1);
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'toon_fountain',
    SpatterGroup.toon,
    'Fountain, way over the top',
    _any,
    (p) {
      p.blob(32, 116, 20, lump: 0.08, sy: 0.4);
      p.line(32, 112, 32, 40, 7, 9);
      p.blob(32, 30, 17, lump: 0.1, lobes: 5, sy: 0.8);
      for (final (x, y, r) in [
        (10.0, 44.0, 4.5),
        (54.0, 46.0, 4.0),
        (6.0, 66.0, 3.0),
        (58.0, 70.0, 3.2),
        (14.0, 88.0, 2.4),
        (51.0, 92.0, 2.2),
      ]) {
        p.blob(x, y, r, lump: 0);
        p.line(x, y, x + (x < 32 ? 2 : -2), y - r * 2.4, r * 0.7, 0.5);
      }
    },
    h: 128,
    lay: 'upright',
  ),
  _s('toon_blot', SpatterGroup.toon, 'Small blot with a ring of dots', _any, (
    p,
  ) {
    p.blob(32, 32, 13, lump: 0.14, lobes: 5);
    for (var i = 0; i < 7; i++) {
      final a = i / 7 * 2 * _pi + 0.3;
      p.blob(
        32 + math.cos(a) * 23,
        32 + math.sin(a) * 23,
        i.isEven ? 3.6 : 2.4,
        lump: 0,
      );
    }
  }),
  _s('toon_bubbles', SpatterGroup.toon, 'Goo with bubbles', _any, (p) {
    p.blob(32, 34, 24, lump: 0.12, lobes: 4, sy: 0.8);
    for (final (x, y, r) in [
      (22.0, 30.0, 4.5),
      (38.0, 40.0, 3.2),
      (43.0, 27.0, 2.4),
    ]) {
      p.cut(x, y, x, y, r);
    }
    p.blob(52, 10, 4, lump: 0, hollow: 0.45);
    p.blob(12, 12, 2.8, lump: 0);
  }),
  // ---- from the owner's reference pictures (numbers 117 on) ----
  _s(
    'drop_angle_steep',
    SpatterGroup.drops,
    'Drops that hit nearly straight down',
    _any,
    (p) {
      _angled(p, 18, 20, 6.5, _pi / 2, 1.15);
      _angled(p, 44, 26, 5.5, _pi / 2, 1.3);
      _angled(p, 28, 46, 4.2, _pi / 2, 1.2);
    },
    lay: 'upright',
  ),
  _s(
    'drop_angle_mid',
    SpatterGroup.drops,
    'Drops that hit at a middling slant',
    _any,
    (p) {
      _angled(p, 14, 18, 4.6, _pi / 2, 2.1);
      _angled(p, 33, 15, 3.8, _pi / 2, 2.6);
      _angled(p, 51, 20, 3.2, _pi / 2, 2.3);
    },
    lay: 'upright',
  ),
  _s(
    'drop_angle_shallow',
    SpatterGroup.drops,
    'Drops that hit at a shallow slant: long and thin',
    _any,
    (p) {
      _angled(p, 18, 20, 3.0, _pi / 2, 5.2);
      _angled(p, 34, 16, 2.4, _pi / 2, 4.4);
      _angled(p, 49, 22, 2.0, _pi / 2, 6);
    },
    lay: 'upright',
  ),
  _s(
    'impact_converge',
    SpatterGroup.impact,
    'Spatter fanning out from one point',
    _any,
    (p) {
      const ox = 22.0, oy = 116.0;
      for (var i = 0; i < 64; i++) {
        final a = -_pi / 2 + p.rnd(-0.12, 1.25);
        final d = 14 + 92 * math.pow(p.rnd(), 0.8).toDouble();
        final x = ox + math.cos(a) * d, y = oy + math.sin(a) * d;
        if (x < 3 || y < 3 || x > 125 || y > 125) continue;
        final w = p.rnd(0.9, 2.5) * (1.15 - d / 220);
        if (w < 1) {
          p.tear(x, y, 1, a, p.rnd(2, 5));
        } else {
          _angled(p, x, y, w, a, 1.6 + d / 45);
        }
      }
      p.blob(ox + 6, oy - 4, 5.5, lump: 0.2, lobes: 5);
      p.mist(
        120,
        (x, y) =>
            math.exp(-((x - 0.3) * (x - 0.3) + (y - 0.75) * (y - 0.75)) * 9),
      );
    },
    w: 128,
    h: 128,
  ),
  _s(
    'impact_sunburst',
    SpatterGroup.impact,
    'Gunshot sunburst: fine lines out of a dense middle',
    _any,
    (p) {
      for (var i = 0; i < 70; i++) {
        final a = p.turn;
        final d0 = p.rnd(4, 9), d1 = d0 + p.rnd(6, 22) * p.rnd(0.4, 1);
        p.line(
          32 + math.cos(a) * d0,
          32 + math.sin(a) * d0,
          32 + math.cos(a) * d1,
          32 + math.sin(a) * d1,
          0.42,
          0.3,
        );
      }
      p.blob(32, 32, 5, k: 1.7, lump: 0.3, lobes: 9);
      p.mist(70, (x, y) {
        final d = (x - 0.5) * (x - 0.5) + (y - 0.5) * (y - 0.5);
        return d < 0.2 ? 1 - d * 4 : 0;
      });
    },
    soft: true,
  ),
  _s('swipe_hair', SpatterGroup.smear, 'Hair swipe: fine curved lines', _flat, (
    p,
  ) {
    _bundle(
      p,
      (u, v) {
        final a = -2.5 + u * 1.5;
        final r = 44 + v * 9;
        return (58 + math.cos(a) * r, 62 + math.sin(a) * r);
      },
      rows: 17,
      r: 0.45,
      ragged: 0.5,
    );
  }),
  _s(
    'swipe_fabric',
    SpatterGroup.smear,
    "Fabric swipe: a broad band with the cloth's lines in it",
    _flat,
    (p) {
      _bundle(
        p,
        (u, v) {
          final a = -2.75 + u * 1.25;
          final r = 46 + v * 8.5;
          return (66 + math.cos(a) * r, 70 + math.sin(a) * r * 1.2);
        },
        rows: 13,
        r: 1.5,
        taper: 0.35,
        ragged: 0.3,
      );
      p.wear(0.2, ang: -0.9, long: 12, wide: 0.7);
    },
  ),
  _s(
    'swipe_hand_wavy',
    SpatterGroup.smear,
    'Hand swipe: fingers dragged in waves',
    _flat,
    (p) {
      for (var f = 0; f < 4; f++) {
        final pts = <(double, double, double)>[];
        for (var i = 0; i <= 22; i++) {
          final u = i / 22;
          pts.add((
            8 + f * 9.5 + u * 22 + math.sin(u * 9 + f * 0.25) * 4.5,
            8 + u * 48 - f * 1.5,
            (2.7 - f * 0.25) * (1 - 0.55 * u) * p.rnd(0.85, 1.1),
          ));
        }
        p.path(pts);
      }
      p.wear(0.24, ang: 1.1, long: 9, wide: 0.8);
    },
  ),
  _s(
    'void_shadow',
    SpatterGroup.impact,
    'Spatter with a clean shape where something stood',
    _flat,
    (p) {
      for (var i = 0; i < 240; i++) {
        final x = p.rnd(3, 125), y = p.rnd(3, 125);
        final a = math.atan2(y - 150, x - 64);
        final r = p.rnd(0.6, 2.6);
        if (r < 1) {
          p.fleck(x, y);
        } else {
          _angled(p, x, y, r, a, p.rnd(1.3, 2.2));
        }
      }
      p.mist(260, (x, y) => 0.8);
      // (What stood there: a box and the round thing on it.)
      p.mask((x, y) {
        final box = x > 38 && x < 92 && y > 54 && y < 128;
        final dx = x - 65, dy = y - 44;
        return !box && dx * dx + dy * dy > 17 * 17;
      });
    },
    w: 128,
    h: 128,
    lay: 'bottom edge',
  ),
  _s(
    'mist_expired',
    SpatterGroup.mist,
    'Coughed up: fine mist with bubble rings',
    _any,
    (p) {
      p.mist(110, (x, y) {
        final d = (x - 0.45) * (x - 0.45) + (y - 0.5) * (y - 0.5);
        return math.exp(-d * 8);
      });
      for (var i = 0; i < 9; i++) {
        p.blob(
          p.rnd(12, 52),
          p.rnd(12, 52),
          p.rnd(3, 5.5),
          lump: 0,
          hollow: 0.7,
          shine: false,
        );
      }
      for (var i = 0; i < 6; i++) {
        p.blob(p.rnd(10, 54), p.rnd(10, 54), p.rnd(1, 1.8), lump: 0);
      }
    },
    soft: true,
  ),
  _s(
    'drop_into_blood',
    SpatterGroup.drops,
    'Blood dripped into blood: a small pool ringed with tiny drops',
    _floor,
    (p) {
      p.blob(32, 32, 10.5, k: 1.7, lump: 0.16, lobes: 9);
      for (var i = 0; i < 34; i++) {
        final a = p.turn, d = p.rnd(13, 28);
        final r = p.rnd(0.6, 1.9) * (1.2 - d / 40);
        final x = 32 + math.cos(a) * d, y = 32 + math.sin(a) * d;
        if (r < 0.9) {
          p.fleck(x, y);
        } else {
          p.blob(x, y, r, lump: 0.1);
        }
      }
      p.blob(45, 22, 3.4, lump: 0.1);
      p.blob(20, 43, 2.7, lump: 0.1);
    },
  ),
  _s(
    'castoff_dashes',
    SpatterGroup.castOff,
    'Cast-off: a line of slanted dashes',
    _flat,
    (p) {
      for (var i = 0; i < 10; i++) {
        final u = i / 9;
        _angled(
          p,
          10 + u * 104 + p.rnd(-1.5, 1.5),
          46 - math.sin(u * _pi) * 22 + p.rnd(-1.5, 1.5),
          2.5 - u * 1.2,
          -0.95 + u * 0.5,
          2.3 + u * 1.2,
        );
      }
    },
    w: 128,
    lay: 'along x',
  ),
  _s(
    'transfer_cloth',
    SpatterGroup.print,
    'Cloth pressed on: its weave left behind',
    _flat,
    (p) {
      p.blob(
        32,
        32,
        23,
        k: 1.2,
        lump: 0.3,
        lobes: 5,
        sy: 0.8,
        rot: 0.3,
        shine: false,
      );
      p.mask((x, y) => (x + y) % 4 != 0 && (x - y) % 4 != 0);
      p.wear(0.22, ang: 0.3, long: 7, wide: 2.5);
      p.matt();
    },
  ),
  ...sceneSpatters,
];

/// The spatter called [id].
Spatter spatterNamed(String id) => spatterLibrary.firstWhere((s) => s.id == id);
