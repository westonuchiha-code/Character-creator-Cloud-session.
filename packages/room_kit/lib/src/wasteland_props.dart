/// Dry-country pieces for the outdoors ([wastelandObjects]), from the
/// owner's wasteland battle pictures (2026-12-26): a rock mound, a banded
/// butte rock, scattered stones, a spiky desert shrub, a dry bush, and
/// three ruins half sunk in the ground (a broken wall, a leaning frame,
/// a fallen slab), with their colour slots and colourways
/// ([wastelandSlots], [wastelandColourways]: nature_objects.dart hands
/// them on with the plants' and rocks').
///
/// Built like the plants and rocks (nature_shapes.dart): faceted skins
/// in three flat tones with the painted grain, the owner's photo grain
/// as the Photo look. A ruin is flat-faced concrete cut to a broken
/// outline, a band of old paint along its foot; sand lies against it in
/// a drift that stops at its face, so nothing cuts through anything.
/// Each stands on y = 0, its footprint centred on the origin.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _rockTex = 'nt_rock', _frondTex = 'nt_frond', _barkTex = 'nt_bark';

typedef _Tones = ({int light, int mid, int dark});

// (Sun-baked rock: orange faces, a wine shade.)
const _Tones _baked = (light: 0xFFF0C080, mid: 0xFFCC8850, dark: 0xFF8A4A48);
// (A butte's pale bands between its red ones.)
const _Tones _band = (light: 0xFFF6E2B4, mid: 0xFFE4C490, dark: 0xFFB08868);
// (Dusty blue-green blades.)
const _Tones _sage = (light: 0xFFA8D8A0, mid: 0xFF6CAE8C, dark: 0xFF3E6E6C);
// (Dead wood and dry twigs.)
const _Tones _twig = (light: 0xFFD8B480, mid: 0xFFA87C54, dark: 0xFF6C4A44);
// (Old concrete, warm in the sun, violet in the shade.)
const _Tones _crete = (light: 0xFFD8D0C4, mid: 0xFFB0A8A4, dark: 0xFF7A7084);
// (A band of old paint along a wall's foot.)
const _Tones _paint = (light: 0xFF7CD0C4, mid: 0xFF4CA8A4, dark: 0xFF2E6C78);
// (Sand drifted against a ruin.)
const _Tones _drift = (light: 0xFFF0DCA4, mid: 0xFFDCC08A, dark: 0xFFB0906C);
const _rebar = 0xFF8C4A34;
const _flower = 0xFFF2C440;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

NtRing _rock(
  double y,
  double r,
  int c, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double turn = 0,
  double rough = 0.12,
  double lift = 0,
  int lobes = 0,
  double lobe = 0,
  double square = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  turn: turn,
  rough: rough,
  lift: lift,
  lobes: lobes,
  lobe: lobe,
  square: square,
  tex: _rockTex,
);

/// A rock mound, 3.4 m by 2.6 m and 1.5 m tall: a long humped outcrop,
/// steep on one side and running out low on the other.
void _mound(ShapeKit k) => _build(k, (n) {
  const t = _baked;
  n.skin(
    [
      _rock(0, 1.7, t.dark, rz: 1.3, rough: 0.08, lobes: 3, lobe: 0.06),
      _rock(0.35, 1.62, t.mid, rz: 1.2, cx: 0.05, turn: 0.5, lift: 0.06),
      _rock(0.8, 1.25, t.mid, rz: 0.92, cx: 0.22, cz: -0.1, lift: 0.07),
      _rock(1.18, 0.82, t.light, rz: 0.6, cx: 0.42, cz: -0.16, turn: 0.5),
      _rock(1.4, 0.42, t.light, rz: 0.3, cx: 0.55, cz: -0.2, rough: 0.16),
    ],
    9,
    seed: 61,
    apex: 1.5,
    m: 1.2,
  );
});

/// A butte rock, 3.7 m across and 3 m tall: a small flat-topped tower of
/// rock in bands, red and pale, each standing a little proud of or back
/// from the next, on a skirt of fallen scree.
void _butte(ShapeKit k) => _build(k, (n) {
  const t = _baked, b = _band;
  n.skin(
    [
      _rock(0, 1.86, t.dark, rz: 1.63, rough: 0.1, lobes: 4, lobe: 0.05),
      _rock(0.3, 1.52, t.mid, rz: 1.30, turn: 0.5, lift: 0.05),
      _rock(0.62, 1.15, b.dark, rz: 0.96, square: 0.3, rough: 0.07),
      _rock(0.86, 1.21, t.mid, rz: 1.02, square: 0.4, turn: 0.2, rough: 0.06),
      _rock(1.42, 1.12, b.mid, rz: 0.93, square: 0.4, turn: 0.3, rough: 0.06),
      _rock(1.66, 1.19, t.mid, rz: 1.01, square: 0.45, turn: 0.35, rough: 0.05),
      _rock(
        2.2,
        1.12,
        b.light,
        rz: 0.93,
        square: 0.45,
        turn: 0.45,
        rough: 0.05,
      ),
      _rock(2.4, 1.24, t.light, rz: 1.05, square: 0.5, turn: 0.5, rough: 0.05),
      _rock(2.88, 1.15, t.light, rz: 0.96, square: 0.5, turn: 0.55, lift: 0.04),
    ],
    8,
    seed: 67,
    apex: 3.0,
    m: 1.1,
  );
});

/// Scattered stones, over 1.8 m: seven small ones, each its own shape.
void _stones(ShapeKit k) => _build(k, (n) {
  const t = _baked;
  const at = [
    (-0.65, -0.42, 0.22),
    (-0.16, 0.49, 0.17),
    (0.44, -0.16, 0.27),
    (0.73, 0.55, 0.12),
    (-0.57, 0.26, 0.10),
    (0.10, -0.65, 0.14),
    (0.13, 0.03, 0.09),
  ];
  for (final (i, (x, z, r)) in at.indexed) {
    n.skin(
      [
        _rock(0, r, t.dark, rz: r * 0.8, cx: x, cz: z, rough: 0.16),
        _rock(
          r * 0.55,
          r * 0.85,
          i.isEven ? t.mid : t.light,
          rz: r * 0.62,
          cx: x,
          cz: z,
          turn: 0.5,
          rough: 0.2,
        ),
      ],
      5,
      seed: 71 + i * 3,
      apex: r * 0.95,
      m: 0.5,
    );
  }
});

/// A desert shrub, 0.9 m across and 0.6 m tall: a rosette of stiff
/// pointed blades from a short stump, a dry flower spike standing out
/// of its middle.
void _shrub(ShapeKit k) => _build(k, (n) {
  const t = _sage;
  // (The stump the blades grow from.)
  n.skin(
    [
      const NtRing(0, 0.09, 0xFF6C4A44, tex: _barkTex),
      const NtRing(0.1, 0.07, 0xFFA87C54, tex: _barkTex),
    ],
    5,
    seed: 81,
    apex: 0.14,
  );
  const count = 13;
  for (var i = 0; i < count; i++) {
    final a = i * 2 * math.pi / count + (i.isOdd ? 0.2 : 0);
    // (Outer blades lie low, inner ones stand.)
    final up = i % 3 == 0 ? 0.85 : (i % 3 == 1 ? 0.45 : 0.2);
    final len = 0.42 + 0.1 * ((i * 7) % 5) / 4;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(math.cos(a), 0, -math.sin(a));
    // (Each tier leaves the stump at its own height and distance, so
    // no blade crosses another at the root.)
    final tier = i % 3;
    final root =
        dir * (tier == 0 ? 0.045 : (tier == 1 ? 0.07 : 0.09)) +
        Vector3(0, tier == 0 ? 0.16 : (tier == 1 ? 0.13 : 0.1), 0);
    final mid =
        root +
        dir * (len * 0.5 * (1 - up * 0.5)) +
        Vector3(0, len * 0.5 * up + 0.04, 0);
    final tip =
        root + dir * (len * (1 - up * 0.55)) + Vector3(0, len * up * 0.95, 0);
    n.strip(
      [root, mid, tip],
      [0.008, 0.04, 0],
      side,
      i % 3 == 0 ? t.light : (i % 3 == 1 ? t.mid : t.dark),
      tex: _frondTex,
    );
  }
  // (The spike: a dry stalk and its seed head, clear of the blades.)
  final lean = Vector3(0.05, 1, 0.02).normalized();
  n.strip(
    [Vector3(0, 0.16, 0), Vector3(0.025, 0.5, 0.01)],
    [0.012, 0.008],
    Vector3(1, 0, 0),
    _twig.mid,
  );
  n.bud(Vector3(0.03, 0.56, 0.012), lean, 0.04, 0.09, 0.05, 5, _flower);
});

/// A dry bush, 1 m across and 0.55 m tall: a tangle of dead twigs from
/// a short woody stump, each forking once.
void _dryBush(ShapeKit k) => _build(k, (n) {
  const t = _twig;
  n.skin(
    [
      NtRing(0, 0.1, t.dark, tex: _barkTex, rough: 0.2),
      NtRing(0.09, 0.07, t.mid, tex: _barkTex, rough: 0.2, turn: 0.5),
    ],
    5,
    seed: 91,
    apex: 0.13,
  );
  const count = 15;
  for (var i = 0; i < count; i++) {
    final a = i * 2 * math.pi / count + ((i * 5) % 3) * 0.13;
    final up = 0.35 + 0.5 * ((i * 7) % 5) / 4;
    final len = 0.34 + 0.2 * ((i * 3) % 4) / 3;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(math.cos(a), 0, -math.sin(a));
    final root = dir * 0.07 + Vector3(0, 0.1, 0);
    final knee = root + dir * (len * 0.45) + Vector3(0, len * 0.55 * up, 0);
    final tip = knee + dir * (len * 0.55) + Vector3(0, len * 0.3 * up, 0);
    final col = [t.mid, t.light, t.dark][i % 3];
    n.strip([root, knee, tip], [0.006, 0.011, 0], side, col, tex: _frondTex);
    // (Its fork: off to one side from the knee, and up.)
    final off = side * (i.isEven ? 1.0 : -1.0);
    final fork =
        knee + off * 0.12 + dir * (len * 0.2) + Vector3(0, 0.1 + 0.08 * up, 0);
    n.strip(
      // (It leaves the twig's edge, not its middle: the two never cross.)
      [knee + off * 0.016 + Vector3(0, 0.004, 0), fork],
      [0.008, 0],
      dir,
      [t.light, t.mid, t.mid][i % 3],
      tex: _frondTex,
    );
  }
});

// ------------------------------------------------------------------ ruins

(double, double) _uv(double a, double b) => (a / 0.9, -b / 0.9);

/// A slab of concrete standing on z = [z0]..[z1]: its outline [top]
/// (x, height) from left to right, down to the ground at each end. A
/// band of old paint up to [paint] along its foot, both faces.
void _wall(
  NtKit n,
  List<(double, double)> top,
  double z0,
  double z1, {
  double paint = 0.32,
}) {
  const c = _crete, p = _paint;
  Vector3 v(double x, double y, double z) => Vector3(x, y, z);
  for (var i = 0; i + 1 < top.length; i++) {
    final (xa, ya) = top[i];
    final (xb, yb) = top[i + 1];
    for (final (z, front) in [(z1, true), (z0, false)]) {
      void quad(double y0a, double y0b, double y1a, double y1b, int col) {
        final a = v(xa, y0a, z), b = v(xb, y0b, z);
        final cc = v(xb, y1b, z), d = v(xa, y1a, z);
        final ua = _uv(xa, y0a), ub = _uv(xb, y0b);
        final uc = _uv(xb, y1b), ud = _uv(xa, y1a);
        if (front) {
          n.tri(a, b, cc, col, tex: _rockTex, ua: ua, ub: ub, uc: uc);
          n.tri(a, cc, d, col, tex: _rockTex, ua: ua, ub: uc, uc: ud);
        } else {
          n.tri(b, a, d, col, tex: _rockTex, ua: ub, ub: ua, uc: ud);
          n.tri(b, d, cc, col, tex: _rockTex, ua: ub, ub: ud, uc: uc);
        }
      }

      final pa = math.min(paint, ya), pb = math.min(paint, yb);
      quad(0, 0, pa, pb, p.mid);
      quad(pa, pb, ya, yb, c.mid);
    }
    // (Its broken top, lit.)
    final a = v(xa, ya, z1), b = v(xb, yb, z1);
    final cc = v(xb, yb, z0), d = v(xa, ya, z0);
    n.tri(
      a,
      b,
      cc,
      c.light,
      tex: _rockTex,
      ua: _uv(xa, z1),
      ub: _uv(xb, z1),
      uc: _uv(xb, z0),
    );
    n.tri(
      a,
      cc,
      d,
      c.light,
      tex: _rockTex,
      ua: _uv(xa, z1),
      ub: _uv(xb, z0),
      uc: _uv(xa, z0),
    );
  }
  // (Its two ends.)
  for (final (i, left) in [(0, true), (top.length - 1, false)]) {
    final (x, y) = top[i];
    final a = v(x, 0, z0), b = v(x, 0, z1), cc = v(x, y, z1), d = v(x, y, z0);
    if (left) {
      n.tri(
        a,
        b,
        cc,
        c.mid,
        tex: _rockTex,
        ua: _uv(z0, 0),
        ub: _uv(z1, 0),
        uc: _uv(z1, y),
      );
      n.tri(
        a,
        cc,
        d,
        c.mid,
        tex: _rockTex,
        ua: _uv(z0, 0),
        ub: _uv(z1, y),
        uc: _uv(z0, y),
      );
    } else {
      n.tri(
        b,
        a,
        d,
        c.mid,
        tex: _rockTex,
        ua: _uv(z1, 0),
        ub: _uv(z0, 0),
        uc: _uv(z0, y),
      );
      n.tri(
        b,
        d,
        cc,
        c.mid,
        tex: _rockTex,
        ua: _uv(z1, 0),
        ub: _uv(z0, y),
        uc: _uv(z1, y),
      );
    }
  }
}

/// Sand drifted against a wall's face at z = [z]: a low ramp from
/// [x0] to [x1], [h] up the wall and [out] metres out from it (to +z, or
/// to -z if negative), its top meeting the face.
void _sandDrift(NtKit n, double x0, double x1, double z, double h, double out) {
  const s = _drift;
  final back = [
    Vector3(x0, 0, z),
    Vector3((x0 + x1) / 2, h, z),
    Vector3(x1, 0, z),
  ];
  final mid = Vector3((x0 + x1) / 2 + 0.1, h * 0.35, z + out * 0.55);
  final foot = [
    Vector3(x0 - 0.1, 0, z + out * 0.5),
    Vector3((x0 + x1) / 2, 0, z + out),
    Vector3(x1 + 0.1, 0, z + out * 0.6),
  ];
  void t(Vector3 a, Vector3 b, Vector3 c, int col) {
    // (Facing up and out, whichever side of the wall it lies.)
    if ((b - a).cross(c - a).y < 0) (b, c) = (c, b);
    n.tri(
      a,
      b,
      c,
      col,
      tex: _rockTex,
      ua: _uv(a.x, a.z),
      ub: _uv(b.x, b.z),
      uc: _uv(c.x, c.z),
    );
  }

  t(back[0], back[1], mid, s.light);
  t(back[1], back[2], mid, s.mid);
  t(back[0], mid, foot[0], s.mid);
  t(foot[0], mid, foot[1], s.light);
  t(mid, foot[2], foot[1], s.mid);
  t(mid, back[2], foot[2], s.dark);
}

/// A bent bar of rusty steel from [a] through [b] to [c].
void _bar(NtKit n, Vector3 a, Vector3 b, Vector3 c) {
  n.strip([a, b, c], [0.012, 0.012, 0.01], Vector3(1, 0, 0), _rebar);
  n.strip([a, b, c], [0.012, 0.012, 0.01], Vector3(0, 0, 1), _rebar);
}

/// A ruin wall, 2.6 m long and 1.3 m at its highest: a broken run of
/// concrete wall, its top stepped and snapped, bars sticking out of the
/// break, sand against both faces.
void _ruinWall(ShapeKit k) => _build(k, (n) {
  _wall(
    n,
    const [
      (-1.3, 0.34),
      (-1.05, 0.62),
      (-0.7, 0.58),
      (-0.52, 1.02),
      (-0.1, 1.3),
      (0.22, 1.22),
      (0.3, 0.84),
      (0.72, 0.9),
      (0.9, 0.5),
      (1.3, 0.38),
    ],
    -0.11,
    0.11,
  );
  _sandDrift(n, -1.2, -0.2, 0.11, 0.3, 0.42);
  _sandDrift(n, 0.2, 1.25, -0.11, 0.34, -0.46);
  _bar(
    n,
    Vector3(0.26, 1.0, 0),
    Vector3(0.36, 1.26, 0.02),
    Vector3(0.5, 1.34, 0.05),
  );
  _bar(
    n,
    Vector3(0.8, 0.7, 0),
    Vector3(0.9, 0.86, -0.03),
    Vector3(0.94, 1.0, -0.02),
  );
});

/// A ruin frame, 2.1 m wide and 2.2 m tall: two posts of a doorway that
/// has lost its wall, one snapped short, the beam hanging from the tall
/// one down to the ground.
void _ruinFrame(ShapeKit k) => _build(k, (n) {
  // (The tall post, the short one.)
  _wall(
    n,
    const [(-1.05, 2.1), (-0.85, 2.2), (-0.7, 2.14)],
    -0.16,
    0.16,
    paint: 0.4,
  );
  _wall(
    n,
    const [(0.72, 0.7), (0.9, 0.96), (1.05, 0.6)],
    -0.16,
    0.16,
    paint: 0.4,
  );
  // (The beam, fallen at one end: from high on the tall post down to
  // the ground short of the other, clear of both.)
  const c = _crete;
  final a0 = Vector3(-0.66, 1.9, 0), a1 = Vector3(-0.66, 1.62, 0);
  final b0 = Vector3(0.58, 0.3, 0), b1 = Vector3(0.44, 0, 0);
  for (final (z, col, front) in [(0.13, c.mid, true), (-0.13, c.mid, false)]) {
    final off = Vector3(0, 0, z);
    final p = [a1 + off, b1 + off, b0 + off, a0 + off];
    if (front) {
      n.tri(
        p[0],
        p[1],
        p[2],
        col,
        tex: _rockTex,
        ua: _uv(p[0].x, p[0].y),
        ub: _uv(p[1].x, p[1].y),
        uc: _uv(p[2].x, p[2].y),
      );
      n.tri(
        p[0],
        p[2],
        p[3],
        col,
        tex: _rockTex,
        ua: _uv(p[0].x, p[0].y),
        ub: _uv(p[2].x, p[2].y),
        uc: _uv(p[3].x, p[3].y),
      );
    } else {
      n.tri(
        p[1],
        p[0],
        p[3],
        col,
        tex: _rockTex,
        ua: _uv(p[1].x, p[1].y),
        ub: _uv(p[0].x, p[0].y),
        uc: _uv(p[3].x, p[3].y),
      );
      n.tri(
        p[1],
        p[3],
        p[2],
        col,
        tex: _rockTex,
        ua: _uv(p[1].x, p[1].y),
        ub: _uv(p[3].x, p[3].y),
        uc: _uv(p[2].x, p[2].y),
      );
    }
  }
  final zf = Vector3(0, 0, 0.13), zb = Vector3(0, 0, -0.13);
  // (Its top and its underside.)
  n.tri(a0 + zf, b0 + zf, b0 + zb, c.light, tex: _rockTex);
  n.tri(a0 + zf, b0 + zb, a0 + zb, c.light, tex: _rockTex);
  n.tri(a1 + zb, b1 + zb, b1 + zf, c.mid, tex: _rockTex);
  n.tri(a1 + zb, b1 + zf, a1 + zf, c.mid, tex: _rockTex);
  // (Its broken end.)
  n.tri(b1 + zf, b1 + zb, b0 + zb, c.mid, tex: _rockTex);
  n.tri(b1 + zf, b0 + zb, b0 + zf, c.mid, tex: _rockTex);
  _sandDrift(n, -1.0, -0.5, 0.16, 0.3, 0.4);
  _sandDrift(n, 0.6, 1.1, -0.16, 0.26, -0.36);
});

/// A fallen slab, 2 m by 1.5 m: a piece of floor tipped over, one long
/// edge sunk in the ground and the other 0.7 m up on the rubble under
/// it, a corner broken off and a bar sticking out of the break.
void _ruinSlab(ShapeKit k) => _build(k, (n) {
  const c = _crete, p = _paint;
  const th = 0.16;
  // (Its top's corners, round from the low front-left; a bite out of
  // the high right corner.)
  final top = [
    Vector3(-1.0, 0.0, 0.7),
    Vector3(0.95, 0.0, 0.62),
    Vector3(0.9, 0.36, -0.06),
    Vector3(0.45, 0.72, -0.66),
    Vector3(-0.92, 0.7, -0.6),
  ];
  final mid = Vector3(-0.05, 0.37, 0.02);
  Vector3 under(Vector3 v) => Vector3(v.x, math.max(0, v.y - th), v.z);
  for (var i = 0; i < top.length; i++) {
    final a = top[i], b = top[(i + 1) % top.length];
    n.tri(
      a,
      b,
      mid,
      i.isEven ? c.light : c.mid,
      tex: _rockTex,
      ua: _uv(a.x, a.z),
      ub: _uv(b.x, b.z),
      uc: _uv(mid.x, mid.z),
    );
    // (Its underside, and its edge between the two.)
    final a0 = under(a), b0 = under(b), m0 = under(mid);
    n.tri(b0, a0, m0, c.dark, tex: _rockTex);
    if ((a - a0).length > 1e-6 || (b - b0).length > 1e-6) {
      final col = i == 3 ? p.mid : c.mid;
      n.tri(a, a0, b0, col, tex: _rockTex);
      n.tri(a, b0, b, col, tex: _rockTex);
    }
  }
  // (The rubble it lies on: a low heap under its high edge, inside its
  // outline and under its underside.)
  n.skin(
    [
      _rock(0, 0.5, _crete.dark, rz: 0.3, cx: -0.2, cz: -0.42, rough: 0.14),
      _rock(0.2, 0.36, _crete.mid, rz: 0.2, cx: -0.2, cz: -0.46, turn: 0.5),
    ],
    6,
    seed: 97,
    apex: 0.3,
  );
  final bite = top[2];
  _bar(
    n,
    bite + Vector3(-0.05, -0.06, 0),
    bite + Vector3(0.12, 0.05, -0.08),
    bite + Vector3(0.2, 0.2, -0.1),
  );
});

const _photo = RoomTags(swap: 'Photo');

final wastelandObjects = <RoomObjectType>[
  RoomObjectType(
    'wlMound',
    'Rock mound',
    'Wasteland',
    8,
    6,
    1.5,
    _mound,
    tags: _photo,
  ),
  RoomObjectType(
    'wlButte',
    'Butte rock',
    'Wasteland',
    8,
    7,
    3.0,
    _butte,
    tags: _photo,
  ),
  RoomObjectType(
    'wlStones',
    'Scattered stones',
    'Wasteland',
    4,
    4,
    0.27,
    _stones,
    tags: _photo,
  ),
  RoomObjectType(
    'wlShrub',
    'Desert shrub',
    'Wasteland',
    2,
    2,
    0.65,
    _shrub,
    tags: _photo,
  ),
  RoomObjectType(
    'wlDryBush',
    'Dry bush',
    'Wasteland',
    3,
    3,
    0.5,
    _dryBush,
    tags: _photo,
  ),
  RoomObjectType(
    'wlRuinWall',
    'Ruin wall',
    'Wasteland',
    6,
    3,
    1.34,
    _ruinWall,
    tags: _photo,
  ),
  RoomObjectType(
    'wlRuinFrame',
    'Ruin frame',
    'Wasteland',
    5,
    3,
    2.2,
    _ruinFrame,
    tags: _photo,
  ),
  RoomObjectType(
    'wlRuinSlab',
    'Fallen slab',
    'Wasteland',
    5,
    3,
    0.72,
    _ruinSlab,
    tags: _photo,
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the rock, blades, twigs or concrete,
/// `trim` a butte's pale bands, a shrub's stump or a ruin's old paint,
/// `accent` a flower head or drifted sand.
final wastelandSlots = <String, List<ColourSlot>>{
  'wlMound': [ColourSlot('body', _all(_baked))],
  'wlButte': [
    ColourSlot('body', _all(_baked)),
    ColourSlot('trim', _all(_band)),
  ],
  'wlStones': [ColourSlot('body', _all(_baked))],
  'wlShrub': [
    ColourSlot('body', _all(_sage)),
    ColourSlot('trim', _all(_twig)),
    const ColourSlot('accent', [_flower]),
  ],
  'wlDryBush': [ColourSlot('body', _all(_twig))],
  for (final id in const ['wlRuinWall', 'wlRuinFrame', 'wlRuinSlab'])
    id: [
      ColourSlot('body', _all(_crete)),
      ColourSlot('trim', _all(_paint)),
      if (id != 'wlRuinSlab') ColourSlot('accent', _all(_drift)),
    ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent},
);

final _rockWays = [
  _way('ochre', 'Pale ochre', 0xFFDCBC78, trim: 0xFFF2E6C0),
  _way('dusk', 'Dusk violet', 0xFF8C6CA8, trim: 0xFFE49C8C),
  _way('copper', 'Green copper', 0xFF5CA894, trim: 0xFFD8C890),
  _way('coal', 'Burnt black', 0xFF4C4450, trim: 0xFFC86A3C),
];

final _ruinWays = [
  _way(
    'brick',
    'Red brick dust',
    0xFFC87C64,
    trim: 0xFFF2E2C4,
    accent: 0xFFDCC08A,
  ),
  _way(
    'mustard',
    'Mustard paint',
    0xFFB4ACA0,
    trim: 0xFFE8B43C,
    accent: 0xFFE4C89C,
  ),
  _way('rose', 'Faded rose', 0xFFD8B8B4, trim: 0xFFD8607C, accent: 0xFFF2DCC0),
  _way(
    'night',
    'Soot and violet',
    0xFF6C6478,
    trim: 0xFF9C7CEA,
    accent: 0xFFB8A49C,
  ),
];

final wastelandColourways = <String, List<RoomColourway>>{
  for (final id in const ['wlMound', 'wlButte', 'wlStones']) id: _rockWays,
  'wlShrub': [
    _way(
      'blue',
      'Blue agave',
      0xFF6C9CC8,
      trim: 0xFF8C6C5C,
      accent: 0xFFF27A9A,
    ),
    _way(
      'lime',
      'Lime yucca',
      0xFFA8D04C,
      trim: 0xFFA87C54,
      accent: 0xFFF2F0E0,
    ),
    _way(
      'plum',
      'Plum blades',
      0xFF9C5C8C,
      trim: 0xFF6C4A44,
      accent: 0xFFF2C440,
    ),
    _way(
      'straw',
      'Sun-dried',
      0xFFD8C078,
      trim: 0xFF8C6448,
      accent: 0xFFE4764C,
    ),
  ],
  'wlDryBush': [
    _way('ash', 'Ash grey', 0xFFA8A4A8),
    _way('rust', 'Rust red', 0xFFB8583C),
    _way('gold', 'Straw gold', 0xFFE0BC5C),
    _way('char', 'Burnt', 0xFF4C4048),
  ],
  for (final id in const ['wlRuinWall', 'wlRuinFrame', 'wlRuinSlab'])
    id: _ruinWays,
};
