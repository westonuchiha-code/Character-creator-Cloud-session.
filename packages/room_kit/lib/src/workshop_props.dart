/// A vehicle workshop and a clinic ([workshopObjects]), from the owner's
/// JRPG pictures (2026-12-26): a painted bay for a big vehicle, a blank
/// plate on a stand for its number, an old fuel pump, a trolley jack and
/// an engine hoist; then a clinic bed, a medicine cabinet and a bed
/// curtain on wheels; with their colour slots and colourways
/// ([workshopSlots], [workshopColourways]).
///
/// Built from flat faces and short lengths of bar and tube in three flat
/// tones with the owner's photo grain. Nothing has a word, a number or a
/// sign on it: a game writes its own. Each stands on y = 0, its
/// footprint centred on the origin, its front to +z; nothing runs
/// through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _iron = 'ph_gunmetal', _cloth = 'ph_nylon_crinkle';

typedef _Tones = ({int light, int mid, int dark});

// (Bare steel.)
const _Tones _steel = (light: 0xFFB4B4CC, mid: 0xFF80809C, dark: 0xFF4C4A68);
// (Tyres, a hoist's dark paint.)
const _Tones _rubber = (light: 0xFF645C80, mid: 0xFF4A4060, dark: 0xFF302844);
// (Floor paint: the lines, and the two colours of the hazard band.)
const _Tones _line = (light: 0xFFFFF8E8, mid: 0xFFF4E8D0, dark: 0xFFD8C8B0);
const _Tones _yellow = (light: 0xFFFFDC68, mid: 0xFFF8BC30, dark: 0xFFC0802C);
// (Enamel: coral, cream, teal, aqua, violet.)
const _Tones _coral = (light: 0xFFFF8C70, mid: 0xFFE85C4C, dark: 0xFFA03844);
const _Tones _cream = (light: 0xFFFFF6DC, mid: 0xFFF4E0B8, dark: 0xFFC09C78);
const _Tones _teal = (light: 0xFF78DCCC, mid: 0xFF38B0A8, dark: 0xFF246C78);
const _Tones _aqua = (light: 0xFF90E8F4, mid: 0xFF44BCD8, dark: 0xFF2C7CA0);
const _Tones _violet = (light: 0xFFB494F0, mid: 0xFF845CCC, dark: 0xFF503890);
// (Cloth: a pink blanket, bed linen, a sky-blue curtain, a peach band.)
const _Tones _pink = (light: 0xFFFF7C98, mid: 0xFFEC6498, dark: 0xFFA83C74);
const _Tones _linen = (light: 0xFFFFFCF4, mid: 0xFFECE4DC, dark: 0xFFB8A8A4);
const _Tones _sky = (light: 0xFFA8E0FC, mid: 0xFF6CB8EC, dark: 0xFF4480C0);
const _Tones _peach = (light: 0xFFFFD0A0, mid: 0xFFFCA868, dark: 0xFFC87048);
// (Brown glass.)
const _Tones _amber = (light: 0xFFFFC068, mid: 0xFFE8943C, dark: 0xFFA05C2C);

/// The dark inside a cabinet, behind its glass.
const _inside = 0xFF24405C, _insideTop = 0xFF305878;
// (A lit dial: its rim, its middle, its red end and its needle.)
const _dialRim = 0xFFFFF4C8, _dial = 0xFFFFDC84;
const _dialEnd = 0xFFFF9450, _needle = 0xFFE83C50;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as glowing parts.
void _buildGlow(ShapeKit k, void Function(NtKit n) make) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(
      ShapePart('glow', p.mesh, p.colour, p.transform, map: null, lit: true),
    );
  }
}

/// The tone of [t] for a face looking along [n]: light from above, dark
/// below, behind and on the left.
int _tone(_Tones t, Vector3 n) {
  final s = n.y * 0.85 + n.z * 0.42 + n.x * 0.3;
  return s > 0.55 ? t.light : (s < -0.2 ? t.dark : t.mid);
}

/// A flat face through [p] (in order round it), looking away from
/// [from], in [c], or shaded by where it looks if given [t]. Its
/// picture repeats every half metre.
void _face(
  NtKit n,
  List<Vector3> p,
  Vector3 from, {
  int? c,
  _Tones? t,
  String? tex,
}) {
  var mid = Vector3.zero();
  for (final v in p) {
    mid += v;
  }
  mid /= p.length.toDouble();
  var nn = Vector3.zero();
  for (var i = 1; i + 1 < p.length; i++) {
    nn += (p[i] - p[0]).cross(p[i + 1] - p[0]);
  }
  if (nn.length < 1e-9) return;
  nn.normalize();
  final out = nn.dot(mid - from) > 0;
  if (!out) nn = -nn;
  final col = c ?? _tone(t!, nn);
  (double, double) uv(Vector3 v) => nn.y.abs() > 0.7
      ? (v.x * 2, v.z * 2)
      : (nn.x.abs() > 0.7 ? (v.z * 2, -v.y * 2) : (v.x * 2, -v.y * 2));
  for (var i = 1; i + 1 < p.length; i++) {
    final a = p[0], b = out ? p[i] : p[i + 1], e = out ? p[i + 1] : p[i];
    n.tri(a, b, e, col, tex: tex, ua: uv(a), ub: uv(b), uc: uv(e));
  }
}

/// A flat face in the plane z = [z] looking to the front, its corners
/// [p] as (x, y).
void _front(
  NtKit n,
  double z,
  List<(double, double)> p,
  int c, [
  String? tex,
]) => _face(
  n,
  [for (final (x, y) in p) Vector3(x, y, z)],
  Vector3(p.first.$1, p.first.$2, z - 1),
  c: c,
  tex: tex,
);

/// A rectangle in the plane z = [z] looking to the front.
void _pane(
  NtKit n,
  double z,
  double x0,
  double y0,
  double x1,
  double y1,
  int c, [
  String? tex,
]) => _front(n, z, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], c, tex);

Vector3 _middle(List<Vector3> p) {
  var m = Vector3.zero();
  for (final v in p) {
    m += v;
  }
  return m / p.length.toDouble();
}

/// A closed skin through [loops] (each the same number of points, in the
/// same order), shaded by where each face looks; its ends closed in
/// [first] and [last] if given.
void _sweep(
  NtKit n,
  List<List<Vector3>> loops,
  _Tones t, {
  String? tex,
  int? first,
  int? last,
}) {
  for (var i = 0; i + 1 < loops.length; i++) {
    final a = loops[i], b = loops[i + 1];
    final from = (_middle(a) + _middle(b)) / 2;
    for (var j = 0; j < a.length; j++) {
      final k = (j + 1) % a.length;
      _face(n, [a[j], a[k], b[k], b[j]], from, t: t, tex: tex);
    }
  }
  if (first != null) {
    _face(n, loops.first, _middle(loops[1]), c: first, tex: tex);
  }
  if (last != null) {
    _face(n, loops.last, _middle(loops[loops.length - 2]), c: last, tex: tex);
  }
}

/// [a] to [b] in [cuts] equal lengths, for [_sweep].
List<List<Vector3>> _cut(List<Vector3> a, List<Vector3> b, int cuts) => [
  for (var i = 0; i <= cuts; i++)
    [for (var j = 0; j < a.length; j++) a[j] + (b[j] - a[j]) * (i / cuts)],
];

/// Rectangles to sweep, lying level, facing along x and facing along z.
List<Vector3> _level(double x, double y, double z, double hx, double hz) => [
  Vector3(x - hx, y, z - hz),
  Vector3(x + hx, y, z - hz),
  Vector3(x + hx, y, z + hz),
  Vector3(x - hx, y, z + hz),
];
List<Vector3> _alongX(double x, double y, double z, double hy, double hz) => [
  Vector3(x, y - hy, z - hz),
  Vector3(x, y + hy, z - hz),
  Vector3(x, y + hy, z + hz),
  Vector3(x, y - hy, z + hz),
];
List<Vector3> _alongZ(double x, double y, double z, double hx, double hy) => [
  Vector3(x - hx, y - hy, z),
  Vector3(x + hx, y - hy, z),
  Vector3(x + hx, y + hy, z),
  Vector3(x - hx, y + hy, z),
];

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]) standing up, its
/// sides cut into [cuts] heights, with a [top] and with [under] an
/// underside.
void _box(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  _Tones t, {
  String? tex,
  int cuts = 1,
  bool top = true,
  bool under = false,
}) {
  final x = (x0 + x1) / 2, z = (z0 + z1) / 2;
  final hx = (x1 - x0) / 2, hz = (z1 - z0) / 2;
  _sweep(
    n,
    _cut(_level(x, y0, z, hx, hz), _level(x, y1, z, hx, hz), cuts),
    t,
    tex: tex,
    first: under ? t.dark : null,
    last: top ? t.light : null,
  );
}

/// Rings for a tube through [pts], which all lie in one plane square to
/// [flat]: [r] thick at each point, [sides] round.
List<List<Vector3>> _tube(
  List<Vector3> pts,
  Vector3 flat,
  List<double> r,
  int sides,
) => [
  for (var i = 0; i < pts.length; i++)
    () {
      final a = pts[math.max(0, i - 1)],
          b = pts[math.min(pts.length - 1, i + 1)];
      final w = (b - a).normalized().cross(flat)..normalize();
      return [
        for (var j = 0; j < sides; j++)
          () {
            final g = (j + 0.5) * 2 * math.pi / sides;
            return pts[i] +
                flat * (math.sin(g) * r[i]) +
                w * (math.cos(g) * r[i]);
          }(),
      ];
    }(),
];

/// A wheel [r] high at ([x0]..[x1], [z]) rolling along z, standing on
/// one of its flats: a tyre in [t], its sides in [hub], or with [rim] a
/// ring of tyre round a hub on the side facing out from the middle.
void _wheel(
  NtKit n,
  double x0,
  double x1,
  double z,
  double r,
  _Tones t,
  int hub, {
  int sides = 6,
  bool rim = false,
}) {
  final flat = r * math.cos(math.pi / sides);
  List<Vector3> at(double x, [double part = 1]) => [
    for (var j = 0; j < sides; j++)
      Vector3(
        x,
        flat - math.cos((j + 0.5) * 2 * math.pi / sides) * r * part,
        z + math.sin((j + 0.5) * 2 * math.pi / sides) * r * part,
      ),
  ];
  final a = at(x0), b = at(x1);
  _sweep(n, [a, b], t, first: rim ? null : hub, last: rim ? null : hub);
  if (!rim) return;
  final out = b, inner = at(x1, 0.55), from = _middle(a);
  for (var j = 0; j < sides; j++) {
    final i = (j + 1) % sides;
    _face(n, [out[j], out[i], inner[i], inner[j]], from, c: t.dark);
  }
  _face(n, inner, from, c: hub);
}

// ------------------------------------------------------------------ bay

/// A vehicle bay painted on the floor, 4 m wide and 7 m long: a line
/// down each side that turns in a little at the open front, and a band
/// of hazard stripes across the closed back. The lines' edges are a
/// little worn.
void _bay(ShapeKit k) => _build(k, (n) {
  const y = 0.004, w = 1.96, l = 3.46, in_ = 1.84;
  final down = Vector3(0, -5, 0);
  void flat(List<(double, double)> p, int c) =>
      _face(n, [for (final (x, z) in p) Vector3(x, y, z)], down, c: c);
  // (How far a line's edge has worn back at each cut.)
  const worn = [0.0, 0.012, 0.004, 0.018, 0.0, 0.008, 0.02, 0.005];
  const tones = [1, 0, 1, 1, 2, 1, 0, 1, 1, 2, 1, 1, 0, 1];
  int tone(int i) => switch (tones[i % tones.length]) {
    0 => _line.light,
    1 => _line.mid,
    _ => _line.dark,
  };
  // (The sides, in half-metre lengths.)
  for (final s in const [-1.0, 1.0]) {
    for (var i = 0; i < 14; i++) {
      final a = -l + 2 * l * i / 14, b = -l + 2 * l * (i + 1) / 14;
      final o = s > 0 ? 3 : 0;
      flat([
        (s * (w - worn[(i + o) % 8]), a),
        (s * (in_ + worn[(i * 3 + o) % 8]), a),
        (s * (in_ + worn[(i * 3 + 3 + o) % 8]), b),
        (s * (w - worn[(i + 1 + o) % 8]), b),
      ], tone(i + o));
    }
    // (The front corners, turned in.)
    final edge = in_ + worn[(42 + (s > 0 ? 3 : 0)) % 8];
    flat([
      (s * (edge - 0.004), l),
      (s * (edge - 0.02), l - 0.12),
      (s * 1.4, l - 0.112),
      (s * 1.41, l - 0.004),
    ], _line.mid);
  }
  // (The back: a line, the stripes, a line.)
  const x0 = -1.8, x1 = 1.8, z0 = -3.32, z1 = -2.78;
  for (final (a, b) in const [(-l, z0 - 0.02), (z1 + 0.02, z1 + 0.12)]) {
    for (var i = 0; i < 7; i++) {
      final p = x0 + (x1 - x0) * i / 7, q = x0 + (x1 - x0) * (i + 1) / 7;
      flat([
        (p, a + worn[i % 8] * 0.5),
        (q, a + worn[(i + 1) % 8] * 0.5),
        (q, b - worn[(i + 3) % 8] * 0.5),
        (p, b - worn[(i + 2) % 8] * 0.5),
      ], tone(i + 4));
    }
  }
  const step = 0.3, slant = 0.45;
  for (var i = -2; i < 12; i++) {
    final a = x0 + i * step, b = a + step;
    // (A leaning stripe, cut off at the band's two ends.)
    var p = <(double, double)>[
      (a, z1),
      (b, z1),
      (b + slant, z0),
      (a + slant, z0),
    ];
    for (final (edge, keepAbove) in const [(x0, true), (x1, false)]) {
      final kept = <(double, double)>[];
      for (var j = 0; j < p.length; j++) {
        final (px, pz) = p[j];
        final (qx, qz) = p[(j + 1) % p.length];
        final pin = keepAbove ? px >= edge : px <= edge;
        final qin = keepAbove ? qx >= edge : qx <= edge;
        if (pin) kept.add((px, pz));
        if (pin != qin) {
          kept.add((edge, pz + (qz - pz) * (edge - px) / (qx - px)));
        }
      }
      p = kept;
    }
    if (p.length < 3) continue;
    flat(
      p,
      i.isEven
          ? (i % 4 == 0 ? _yellow.mid : _yellow.light)
          : (i % 4 == 1 ? _rubber.mid : _rubber.dark),
    );
  }
});

// ---------------------------------------------------------------- plate

/// A blank plate on a floor stand, 1 m tall, for a game's own number: a
/// framed panel with cut corners leaning back a little on a steel post,
/// its heavy foot in hazard colours.
void _bayPlate(ShapeKit k) => _build(k, (n) {
  // (The foot: eight sides in turn yellow and dark.)
  List<Vector3> ring(double y, double r) => [
    for (var j = 0; j < 8; j++)
      Vector3(
        math.sin((j + 0.5) * math.pi / 4) * r,
        y,
        math.cos((j + 0.5) * math.pi / 4) * r,
      ),
  ];
  final a = ring(0, 0.235), b = ring(0.035, 0.235);
  final c = ring(0.1, 0.12), e = ring(0.1, 0.034);
  for (var j = 0; j < 8; j++) {
    final i = (j + 1) % 8;
    final t = j.isEven ? _yellow : _rubber;
    _face(n, [a[j], a[i], b[i], b[j]], Vector3.zero(), c: t.dark);
    _face(n, [b[j], b[i], c[i], c[j]], Vector3.zero(), c: t.mid);
    _face(n, [c[j], c[i], e[i], e[j]], Vector3.zero(), c: _rubber.mid);
  }
  // (The post, and the clamp that holds the plate.)
  _sweep(
    n,
    [ring(0.1, 0.03), ring(0.32, 0.026), ring(0.54, 0.026)],
    _steel,
    tex: _iron,
  );
  _box(n, -0.07, 0.54, -0.035, 0.07, 0.6, 0.035, _steel, under: true);
  // (The plate: its frame and its panel in one leaning plane.)
  Vector3 at(double u, double v, double out) =>
      Vector3(u, 0.6 + v, 0.03 + out - v * 0.13);
  List<Vector3> edge(double inset, double out) {
    const hx = 0.24, h = 0.39, cut = 0.06;
    final x = hx - inset, lo = inset, hi = h - inset;
    final q = cut - inset * 0.45;
    return [
      at(-x + q, lo, out),
      at(x - q, lo, out),
      at(x, lo + q, out),
      at(x, hi - q, out),
      at(x - q, hi, out),
      at(-x + q, hi, out),
      at(-x, hi - q, out),
      at(-x, lo + q, out),
    ];
  }

  final rim = edge(0, 0), panel = edge(0.045, 0), back = edge(0, -0.045);
  final behind = at(0, 0.2, -1);
  for (var j = 0; j < 8; j++) {
    final i = (j + 1) % 8;
    _face(
      n,
      [rim[j], rim[i], panel[i], panel[j]],
      behind,
      c: const [1, 5].contains(j) || j == 4 ? _cream.light : _cream.mid,
    );
  }
  _face(n, panel, behind, c: _aqua.mid);
  _sweep(n, [back, rim], _cream, first: _cream.dark);
});

// ------------------------------------------------------------ fuel pump

/// An old fuel pump, 1.7 m tall: a round-shouldered cabinet on a steel
/// plinth, a big lit dial in its head, a striped panel below, and a hose
/// that hangs in a loop down its side to a nozzle in its holder.
void _fuelPump(ShapeKit k) {
  const zf = 0.17, zb = -0.17, w = 0.3, neck = 0.86, cy = 1.2;
  // (The head's outline round the dial, a point for each of 16 turns
  // from straight down.)
  const right = <(double, double)>[
    (0, neck),
    (0.16, neck),
    (w, neck),
    (w, 1.04),
    (w, 1.2),
    (w, 1.35),
    (0.245, 1.49),
    (0.12, 1.58),
    (0, 1.58),
  ];
  final head = <(double, double)>[
    ...right,
    for (var i = 7; i > 0; i--) (-right[i].$1, right[i].$2),
  ];
  List<(double, double)> disc(double r) => [
    for (var i = 0; i < 16; i++)
      (math.sin(i * math.pi / 8) * r, cy - math.cos(i * math.pi / 8) * r),
  ];
  final rim = disc(0.235), glass = disc(0.195), inner = disc(0.13);
  _build(k, (n) {
    _box(n, -0.43, 0, -0.22, 0.47, 0.08, 0.22, _steel, tex: _iron);
    _box(n, -0.34, 0.08, -0.19, 0.34, 0.14, 0.19, _rubber);
    // (The cabinet: its sides and back, over the shoulders.)
    final from = Vector3(0, 0.8, 0);
    for (final (y0, y1) in const [(0.14, 0.5), (0.5, neck)]) {
      for (final x in const [-w, w]) {
        _face(
          n,
          [
            Vector3(x, y0, zb),
            Vector3(x, y0, zf),
            Vector3(x, y1, zf),
            Vector3(x, y1, zb),
          ],
          from,
          t: _coral,
        );
      }
      _face(
        n,
        [
          Vector3(-w, y0, zb),
          Vector3(w, y0, zb),
          Vector3(w, y1, zb),
          Vector3(-w, y1, zb),
        ],
        from,
        t: _coral,
      );
    }
    for (var i = 2; i < 14; i++) {
      final (ax, ay) = head[i];
      final (bx, by) = head[i + 1];
      _face(
        n,
        [
          Vector3(ax, ay, zb),
          Vector3(bx, by, zb),
          Vector3(bx, by, zf),
          Vector3(ax, ay, zf),
        ],
        Vector3(0, 1.1, 0),
        t: _coral,
      );
    }
    _face(
      n,
      [for (final (x, y) in head.sublist(2, 15)) Vector3(x, y, zb)],
      from,
      c: _coral.dark,
    );
    // (The front below the dial, pieces side by side in one plane.)
    for (final s in const [-1.0, 1.0]) {
      _pane(n, zf, s * w, 0.14, s * 0.24, 0.5, _coral.mid);
      _pane(n, zf, s * w, 0.5, s * 0.24, neck, _coral.mid);
    }
    _pane(n, zf, -0.24, 0.14, 0.24, 0.2, _coral.mid);
    _pane(n, zf, -0.24, 0.2, 0.24, 0.52, _cream.mid, _iron);
    _pane(n, zf, -0.24, 0.52, 0.24, 0.57, _coral.mid);
    _pane(n, zf, -0.24, 0.57, 0.24, 0.63, _aqua.mid);
    _pane(n, zf, -0.24, 0.63, 0.24, 0.66, _cream.light);
    _pane(n, zf, -0.24, 0.66, 0.24, 0.72, _aqua.mid);
    _pane(n, zf, -0.24, 0.72, 0.24, 0.75, _cream.light);
    _pane(n, zf, -0.24, 0.75, 0.24, 0.81, _aqua.mid);
    _pane(n, zf, -0.24, 0.81, 0.24, neck, _coral.mid);
    // (The face round the dial, and the dial's steel rim.)
    for (var i = 0; i < 16; i++) {
      final j = (i + 1) % 16;
      _front(n, zf, [head[i], head[j], rim[j], rim[i]], _cream.mid);
      _front(n, zf, [
        rim[i],
        rim[j],
        glass[j],
        glass[i],
      ], i >= 6 && i < 11 ? _steel.light : (i < 3 ? _steel.dark : _steel.mid));
    }
    // (A cap on the crown.)
    _sweep(
      n,
      [
        _level(0, 1.58, 0, 0.1, 0.13),
        _level(0, 1.65, 0, 0.1, 0.13),
        _level(0, 1.7, 0, 0.05, 0.09),
      ],
      _aqua,
      last: _aqua.light,
    );
    // (The hose: out of the cabinet's side, down, and up to the nozzle.)
    const hx = 0.405;
    _box(n, 0.302, 0.66, -0.13, 0.36, 0.74, -0.05, _steel, under: true);
    final hang = <Vector3>[
      Vector3(hx, 0.76, -0.09),
      Vector3(hx, 0.6, -0.1),
      Vector3(hx, 0.4, -0.085),
      Vector3(hx, 0.26, -0.04),
      Vector3(hx, 0.22, 0.02),
      Vector3(hx, 0.27, 0.08),
      Vector3(hx, 0.44, 0.115),
      Vector3(hx, 0.66, 0.11),
      Vector3(hx, 0.88, 0.1),
    ];
    _sweep(
      n,
      _tube(hang, Vector3(1, 0, 0), List.filled(hang.length, 0.027), 5),
      _aqua,
      first: _aqua.light,
    );
    _box(n, 0.362, 0.67, -0.062, 0.379, 0.73, -0.118, _steel, under: true);
    // (The nozzle: a grip, a head and a spout into its holder.)
    _sweep(
      n,
      [
        _level(hx, 0.88, 0.1, 0.034, 0.034),
        _level(hx, 1.04, 0.09, 0.034, 0.038),
        _level(hx, 1.13, 0.075, 0.034, 0.055),
      ],
      _steel,
      first: _steel.dark,
      last: _steel.light,
    );
    _box(n, 0.302, 1.0, 0.02, 0.368, 1.1, 0.13, _rubber, under: true);
  });
  _buildGlow(k, (n) {
    for (var i = 0; i < 16; i++) {
      final j = (i + 1) % 16;
      _front(n, zf, [
        glass[i],
        glass[j],
        inner[j],
        inner[i],
      ], i >= 2 && i < 5 ? _dialEnd : (i.isEven ? _dialRim : _dial));
      _front(n, zf, [
        inner[i],
        inner[j],
        (0, cy),
      ], i == 10 ? _needle : (i.isEven ? _dialRim : _dialRim));
    }
  });
}

// ----------------------------------------------------------------- jack

/// A trolley jack: a low frame on four wheels, a lifting arm with a
/// round pad at the front, and a long handle with a crossbar leaning
/// back.
void _jack(ShapeKit k) => _build(k, (n) {
  // (The two side plates, low at the front.)
  for (final s in const [-1.0, 1.0]) {
    _sweep(
      n,
      [
        for (final (z, y0, y1) in const [
          (-0.24, 0.09, 0.2),
          (-0.06, 0.06, 0.27),
          (0.2, 0.05, 0.22),
          (0.46, 0.05, 0.17),
          (0.7, 0.08, 0.14),
        ])
          _alongZ(s * 0.19, (y0 + y1) / 2, z, 0.02, (y1 - y0) / 2),
      ],
      _violet,
      tex: _iron,
      first: _violet.dark,
      last: _violet.mid,
    );
    _wheel(
      n,
      s * 0.213,
      s * 0.29,
      0.55,
      0.085,
      _rubber,
      _steel.light,
      sides: 8,
      rim: true,
    );
    _wheel(
      n,
      s * 0.213,
      s * 0.265,
      -0.15,
      0.06,
      _rubber,
      _steel.light,
      rim: true,
    );
  }
  // (The pump between them, and the axle in front.)
  _box(
    n,
    -0.168,
    0.08,
    -0.22,
    0.168,
    0.22,
    0.0,
    _violet,
    tex: _iron,
    under: true,
  );
  _sweep(n, [
    _alongX(-0.168, 0.085, 0.55, 0.018, 0.018),
    _alongX(0.168, 0.085, 0.55, 0.018, 0.018),
  ], _steel);
  // (The arm, bent up to a level end; the pad on it.)
  _sweep(
    n,
    [
      _alongZ(0, 0.17, 0.02, 0.1, 0.045),
      _alongZ(0, 0.25, 0.21, 0.085, 0.045),
      _alongZ(0, 0.33, 0.4, 0.07, 0.04),
      _alongZ(0, 0.33, 0.6, 0.06, 0.04),
    ],
    _yellow,
    tex: _iron,
    first: _yellow.dark,
    last: _yellow.mid,
  );
  n.skin(
    [
      NtRing(0.37, 0.045, _steel.dark, cz: 0.5),
      NtRing(0.4, 0.045, _steel.dark, cz: 0.5),
      NtRing(0.42, 0.105, _steel.mid, cz: 0.5),
      NtRing(0.45, 0.105, _steel.light, cz: 0.5),
      NtRing(0.45, 0.07, _rubber.mid, cz: 0.5),
    ],
    8,
    apex: 0.44,
  );
  // (The handle: its socket on the pump, the bar, the grip.)
  final side = Vector3(1, 0, 0);
  _sweep(
    n,
    [_level(0, 0.22, -0.11, 0.05, 0.05), _level(0, 0.29, -0.15, 0.045, 0.045)],
    _steel,
    last: _steel.light,
  );
  _sweep(
    n,
    _tube(
      [
        for (var i = 0; i < 4; i++)
          Vector3(0, 0.31 + 0.5 * i / 3, -0.165 - 0.38 * i / 3),
      ],
      side,
      List.filled(4, 0.02),
      5,
    ),
    _yellow,
    first: _yellow.dark,
  );
  _sweep(
    n,
    _tube(
      [Vector3(0, 0.81, -0.545), Vector3(0, 0.97, -0.667)],
      side,
      const [0.032, 0.032],
      5,
    ),
    _rubber,
    first: _rubber.dark,
  );
  _sweep(
    n,
    _cut(
      _alongX(-0.17, 0.995, -0.69, 0.022, 0.022),
      _alongX(0.17, 0.995, -0.69, 0.022, 0.022),
      1,
    ),
    _rubber,
    first: _rubber.light,
    last: _rubber.light,
  );
});

// ---------------------------------------------------------------- hoist

/// An engine hoist, 2.2 m tall: two legs on wheels, an A-shaped frame at
/// the back, a boom held up by a ram, and a chain with a hook from the
/// boom's end.
void _hoist(ShapeKit k) => _build(k, (n) {
  const b = _coral, zm = -0.55;
  // (The back bar, the legs, their wheels.)
  _sweep(
    n,
    _cut(
      _alongX(-0.56, 0.155, zm, 0.045, 0.05),
      _alongX(0.56, 0.155, zm, 0.045, 0.05),
      2,
    ),
    b,
    tex: _iron,
    first: b.dark,
    last: b.mid,
  );
  for (final s in const [-1.0, 1.0]) {
    _sweep(
      n,
      _cut(
        _alongZ(s * 0.44, 0.155, zm + 0.05, 0.045, 0.045),
        _alongZ(s * 0.6, 0.155, 0.66, 0.04, 0.045),
        3,
      ),
      b,
      tex: _iron,
      last: b.light,
    );
    _wheel(n, s * 0.45, s * 0.51, zm, 0.055, _rubber, _steel.mid);
    _wheel(n, s * 0.56, s * 0.62, 0.58, 0.055, _rubber, _steel.mid);
    // (A slanting post of the frame.)
    _sweep(
      n,
      _cut(
        _level(s * 0.42, 0.2, zm, 0.045, 0.045),
        _level(s * 0.065, 1.62, zm, 0.045, 0.045),
        3,
      ),
      b,
      tex: _iron,
    );
  }
  // (The frame's crosspiece, its ends cut to the slant of the posts.)
  double inner(double y) => 0.42 - 0.355 * (y - 0.2) / 1.42 - 0.046;
  List<Vector3> end(double s) => [
    for (final (y, z) in const [
      (0.78, zm - 0.035),
      (0.88, zm - 0.035),
      (0.88, zm + 0.035),
      (0.78, zm + 0.035),
    ])
      Vector3(s * inner(y), y, z),
  ];
  _sweep(n, [end(-1), end(1)], b, tex: _iron);
  // (The head, with a cheek each side of the boom.)
  _box(n, -0.13, 1.62, -0.65, 0.13, 1.74, -0.45, _rubber, under: true);
  for (final s in const [-1.0, 1.0]) {
    _box(
      n,
      s * 0.083 - 0.015,
      1.74,
      -0.62,
      s * 0.083 + 0.015,
      1.93,
      -0.48,
      _rubber,
    );
  }
  // (The boom, its last length dark.)
  double boom(double z) => 1.8 + 0.3 * (z + 0.68) / 1.24;
  List<Vector3> cut(double z) => _alongZ(0, boom(z), z, 0.055, 0.05);
  _sweep(
    n,
    [cut(-0.68), cut(-0.36), cut(-0.04), cut(0.28)],
    b,
    tex: _iron,
    first: b.dark,
  );
  _sweep(n, [cut(0.28), cut(0.56)], _rubber, last: _rubber.light);
  // (The ram: a fat cylinder on the crosspiece, a thin rod to the boom.)
  List<Vector3> round(double y, double z, double r, {bool slope = false}) => [
    for (var j = 0; j < 6; j++)
      () {
        final dz = math.cos(j * math.pi / 3) * r;
        return Vector3(
          math.sin(j * math.pi / 3) * r,
          slope ? boom(z + dz) - 0.051 : y,
          z + dz,
        );
      }(),
  ];
  _sweep(
    n,
    [round(0.88, zm, 0.034), round(0.97, -0.5, 0.05), round(1.42, -0.27, 0.05)],
    _aqua,
    last: _aqua.light,
  );
  _sweep(n, [
    round(1.42, -0.27, 0.022),
    round(0, 0.0, 0.022, slope: true),
  ], _steel);
  // (The chain: flat links, each turned against the last.)
  const zc = 0.46;
  final top = boom(zc) - 0.051;
  for (var i = 0; i < 5; i++) {
    final y1 = top - i * 0.095, y0 = y1 - 0.095;
    final wide = i.isEven;
    _box(
      n,
      wide ? -0.022 : -0.007,
      y0,
      zc - (wide ? 0.007 : 0.022),
      wide ? 0.022 : 0.007,
      y1,
      zc + (wide ? 0.007 : 0.022),
      _steel,
      top: i > 0,
      under: true,
    );
  }
  // (The hook's block and the hook.)
  final yb = top - 5 * 0.095;
  _sweep(
    n,
    [
      _level(0, yb - 0.12, zc, 0.035, 0.03),
      _level(0, yb - 0.03, zc, 0.06, 0.045),
      _level(0, yb, zc, 0.03, 0.03),
    ],
    _aqua,
    first: _aqua.dark,
    last: _aqua.light,
  );
  final hook = <Vector3>[
    for (final (x, y) in const [
      (0.0, -0.12),
      (0.012, -0.18),
      (0.07, -0.235),
      (0.055, -0.31),
      (-0.02, -0.335),
      (-0.075, -0.28),
      (-0.075, -0.235),
    ])
      Vector3(x, yb + y, zc),
  ];
  _sweep(
    n,
    _tube(hook, Vector3(0, 0, 1), const [
      0.02,
      0.02,
      0.021,
      0.023,
      0.022,
      0.016,
      0.007,
    ], 4),
    _steel,
    last: _steel.light,
  );
});

// ----------------------------------------------------------- clinic bed

/// A clinic bed, 1.95 m long, its head at the back: a round-cornered
/// steel frame on wheels with a coloured panel at each end, a thin
/// mattress, a plump pillow and a striped blanket folded at the foot.
void _clinicBed(ShapeKit k) => _build(k, (n) {
  // (The two ends.)
  for (final (z, h, p0, p1) in const [
    (-0.95, 1.0, 0.64, 0.92),
    (0.95, 0.76, 0.5, 0.69),
  ]) {
    final pts = <Vector3>[
      for (final (x, y) in [
        (-0.44, 0.1),
        (-0.44, 0.48),
        (-0.44, h - 0.1),
        (-0.36, h - 0.022),
        (0.0, h - 0.022),
        (0.36, h - 0.022),
        (0.44, h - 0.1),
        (0.44, 0.48),
        (0.44, 0.1),
      ])
        Vector3(x, y, z),
    ];
    _sweep(
      n,
      _tube(pts, Vector3(0, 0, 1), List.filled(9, 0.028), 4),
      _steel,
      first: _steel.dark,
      last: _steel.dark,
    );
    _sweep(
      n,
      _cut(
        _alongX(-0.415, (p0 + p1) / 2, z, (p1 - p0) / 2, 0.014),
        _alongX(0.415, (p0 + p1) / 2, z, (p1 - p0) / 2, 0.014),
        2,
      ),
      _teal,
    );
    for (final s in const [-1.0, 1.0]) {
      _wheel(
        n,
        s * 0.44 - 0.02,
        s * 0.44 + 0.02,
        z,
        0.049,
        _steel,
        _steel.dark,
      );
    }
  }
  // (The bed's own frame, then the mattress with rounded edges.)
  _sweep(
    n,
    _cut(
      _alongZ(0, 0.43, -0.92, 0.41, 0.03),
      _alongZ(0, 0.43, 0.92, 0.41, 0.03),
      4,
    ),
    _steel,
    first: _steel.dark,
    last: _steel.mid,
  );
  List<Vector3> pad(double z) => [
    for (final (x, y) in const [
      (-0.42, 0.462),
      (0.42, 0.462),
      (0.43, 0.54),
      (0.38, 0.58),
      (-0.38, 0.58),
      (-0.43, 0.54),
    ])
      Vector3(x, y, z),
  ];
  _sweep(
    n,
    _cut(pad(-0.9), pad(0.9), 4),
    _linen,
    tex: _cloth,
    first: _linen.dark,
    last: _linen.mid,
  );
  // (The pillow: fat in the middle, thin at its ends, leaning up a
  // little to the head.)
  List<Vector3> puff(double x, double hz, double h) => [
    Vector3(x, 0.582, -0.66 - hz),
    Vector3(x, 0.582, -0.66 + hz),
    Vector3(x, 0.582 + h * 0.45, -0.66 + hz * 1.02),
    Vector3(x, 0.582 + h, -0.68 + hz * 0.3),
    Vector3(x, 0.582 + h * 0.8, -0.66 - hz * 0.95),
  ];
  _sweep(
    n,
    [
      puff(-0.33, 0.13, 0.05),
      puff(-0.2, 0.17, 0.13),
      puff(0.2, 0.17, 0.13),
      puff(0.33, 0.13, 0.05),
    ],
    _linen,
    tex: _cloth,
    first: _linen.dark,
    last: _linen.mid,
  );
  // (The blanket: two thick folds, a stripe across both.)
  for (final (y0, y1, z0, z1) in const [
    (0.582, 0.645, 0.26, 0.8),
    (0.645, 0.71, 0.28, 0.78),
  ]) {
    List<Vector3> fold(double x) => [
      Vector3(x, y0, z0),
      Vector3(x, y0, z1 - 0.02),
      Vector3(x, (y0 + y1) / 2, z1),
      Vector3(x, y1, z1 - 0.025),
      Vector3(x, y1, z0),
    ];
    _sweep(n, [fold(-0.37), fold(-0.2)], _pink, tex: _cloth, first: _pink.dark);
    _sweep(n, [fold(-0.2), fold(-0.08)], _linen, tex: _cloth);
    _sweep(n, [fold(-0.08), fold(0.37)], _pink, tex: _cloth, last: _pink.mid);
  }
});

// ----------------------------------------------------- medicine cabinet

/// A medicine cabinet, 0.9 m wide and 1.8 m tall: two glazed doors over
/// two solid ones, rows of jars and bottles behind the glass (all of the
/// front lies in one plane, pieces side by side).
void _medCabinet(ShapeKit k) => _build(k, (n) {
  const b = _teal, zf = 0.19, zb = -0.2, w = 0.45;
  _box(n, -0.41, 0, -0.18, 0.41, 0.1, 0.15, _steel, top: false);
  // (The sides and the back, in lengths.)
  const heights = [0.1, 0.66, 1.2, 1.72];
  for (var i = 0; i < 3; i++) {
    final y0 = heights[i], y1 = heights[i + 1];
    for (final (xa, za, xb, z) in const [
      (-w, zf, -w, zb),
      (w, zf, w, zb),
      (-w, zb, w, zb),
    ]) {
      _face(
        n,
        [
          Vector3(xa, y0, za),
          Vector3(xb, y0, z),
          Vector3(xb, y1, z),
          Vector3(xa, y1, za),
        ],
        Vector3(0, (y0 + y1) / 2, 0),
        t: b,
      );
    }
    // (The doors' uprights.)
    for (final (x0, x1) in const [(-w, -0.4), (-0.035, 0.035), (0.4, w)]) {
      _pane(n, zf, x0, y0, x1, y1, b.mid);
    }
  }
  _sweep(
    n,
    [
      _level(0, 1.72, 0.0, 0.47, 0.215),
      _level(0, 1.77, 0.0, 0.47, 0.215),
      _level(0, 1.8, 0.0, 0.43, 0.18),
    ],
    _steel,
    first: _steel.dark,
    last: _steel.light,
  );
  for (final s in const [-1.0, 1.0]) {
    double x(double u) => s < 0 ? -0.4 + u : 0.035 + u;
    const dw = 0.365;
    // (Rails, and the solid door's panel between them.)
    _pane(n, zf, x(0), 0.1, x(dw), 0.16, b.mid);
    _pane(n, zf, x(0), 0.16, x(dw), 0.2, b.dark);
    _pane(n, zf, x(0), 0.2, x(dw), 0.62, b.light, _iron);
    _pane(n, zf, x(0), 0.62, x(dw), 0.74, b.mid);
    _pane(n, zf, x(0), 1.64, x(dw), 1.72, b.mid);
    // (Three shelves of three jars each.)
    for (var r = 0; r < 3; r++) {
      final y = 0.74 + r * 0.3;
      _pane(n, zf, x(0), y, x(dw), y + 0.025, _steel.light);
      _pane(n, zf, x(0), y + 0.255, x(dw), y + 0.3, _insideTop);
      for (var i = 0; i < 3; i++) {
        final kind = (r * 2 + i + (s < 0 ? 0 : 1)) % 3;
        _jar(
          n,
          zf,
          x(dw * i / 3),
          y + 0.025,
          x(dw * (i + 1) / 3),
          y + 0.255,
          (i + r + (s < 0 ? 0 : 1)).isEven ? _amber : _pink,
          kind,
        );
      }
    }
    // (A handle on each door.)
    final hx = s * 0.0175;
    for (final (y0, y1) in const [(0.42, 0.56), (1.1, 1.28)]) {
      _box(
        n,
        hx - 0.011,
        y0,
        zf + 0.002,
        hx + 0.011,
        y1,
        zf + 0.03,
        _steel,
        under: true,
      );
    }
  }
});

/// A jar of [kind] (0 a tall bottle, 1 a wide jar, 2 a round flask) as
/// flat faces filling the pane [x0]..[x1], [y0]..[y1] with the dark
/// behind it.
void _jar(
  NtKit n,
  double z,
  double x0,
  double y0,
  double x1,
  double y1,
  _Tones g,
  int kind,
) {
  final m = (x0 + x1) / 2;
  // (Half widths of the body and the cap, where the shoulder starts and
  // ends.)
  final (hb, hc, ys, yn) = switch (kind) {
    0 => (0.033, 0.014, y0 + 0.12, y0 + 0.17),
    1 => (0.045, 0.038, y0 + 0.12, y0 + 0.135),
    _ => (0.05, 0.016, y0 + 0.06, y0 + 0.15),
  };
  final yt = switch (kind) {
    0 => y1,
    1 => y0 + 0.17,
    _ => y0 + 0.19,
  };
  final foot = kind == 2 ? 0.036 : hb;
  _front(n, z, [
    (m - foot, y0),
    (m + foot, y0),
    (m + hb, ys),
    (m - hb, ys),
  ], g.mid);
  _front(n, z, [
    (m - hb, ys),
    (m + hb, ys),
    (m + hc, yn),
    (m - hc, yn),
  ], g.light);
  _pane(n, z, m - hc, yn, m + hc, yt, _steel.light);
  for (final s in const [-1.0, 1.0]) {
    final e = s < 0 ? x0 : x1;
    _front(n, z, [
      (m + s * hb, ys),
      (m + s * hc, yn),
      (m + s * hc, yt),
      (e, yt),
      (e, y0),
      (m + s * foot, y0),
    ], _inside);
  }
  if (yt < y1) _pane(n, z, x0, yt, x1, y1, _inside);
}

// -------------------------------------------------------------- curtain

/// A bed curtain, 2 m wide and 1.8 m tall: cloth hanging in folds from a
/// steel rail between two posts, each on a foot with two wheels.
void _curtain(ShapeKit k) => _build(k, (n) {
  for (final s in const [-1.0, 1.0]) {
    final x = s * 0.95;
    _sweep(
      n,
      _cut(
        _alongZ(x, 0.1, -0.21, 0.022, 0.02),
        _alongZ(x, 0.1, 0.21, 0.022, 0.02),
        1,
      ),
      _steel,
      first: _steel.dark,
      last: _steel.light,
    );
    for (final z in const [-0.17, 0.17]) {
      _wheel(n, x - 0.018, x + 0.018, z, 0.039, _steel, _steel.dark);
    }
    _box(
      n,
      x - 0.02,
      0.12,
      -0.02,
      x + 0.02,
      1.75,
      0.02,
      _steel,
      cuts: 3,
      top: false,
    );
  }
  _sweep(
    n,
    _cut(
      _alongX(-0.98, 1.772, 0, 0.022, 0.022),
      _alongX(0.98, 1.772, 0, 0.022, 0.022),
      4,
    ),
    _steel,
    first: _steel.dark,
    last: _steel.mid,
  );
  // (The cloth: 14 leaning strips, deeper folds lower down, a band of
  // another colour across it and a hem.)
  const cols = 14;
  const rows = <(double, double)>[
    (0.2, 0.085),
    (0.3, 0.08),
    (0.62, 0.066),
    (0.88, 0.056),
    (1.7, 0.026),
  ];
  const wide = [1.0, 0.7, 1.15, 0.8, 0.95, 1.2, 0.75, 1.0];
  final at = <double>[0];
  for (var i = 0; i < cols; i++) {
    at.add(at.last + wide[(i * 3) % 8]);
  }
  Vector3 p(int c, int r) {
    final (y, fold) = rows[r];
    final z = (c.isEven ? 1 : -1) * fold * (0.8 + 0.2 * wide[(c * 5) % 8]);
    // (Its top hangs a little lower between the hooks, its foot swings.)
    final dip = r == rows.length - 1
        ? (c.isEven ? 0.0 : 0.018)
        : (r == 0 ? 0.012 * wide[c % 8] : 0.0);
    return Vector3(-0.9 + 1.8 * at[c] / at.last, y - dip, z);
  }

  for (var c = 0; c < cols; c++) {
    for (var r = 0; r + 1 < rows.length; r++) {
      final q = [p(c, r), p(c + 1, r), p(c + 1, r + 1), p(c, r + 1)];
      final t = r == 0 || r == 2 ? _peach : _sky;
      final m = _middle(q);
      // (A fold's sides, one lit and one in shade, seen from both.)
      _face(
        n,
        q,
        m - Vector3(0, 0, 1),
        c: c.isEven ? t.light : t.mid,
        tex: _cloth,
      );
      _face(
        n,
        q,
        m + Vector3(0, 0, 1),
        c: c.isEven ? t.dark : t.mid,
        tex: _cloth,
      );
    }
    // (A hook from the rail at every other fold.)
    if (c.isEven) {
      final h = p(c, rows.length - 1);
      final x = c == 0 ? h.x + 0.012 : h.x;
      final hook = [
        Vector3(x - 0.012, h.y + 0.001, h.z),
        Vector3(x + 0.012, h.y + 0.001, h.z),
        Vector3(x + 0.012, 1.749, 0.012),
        Vector3(x - 0.012, 1.749, 0.012),
      ];
      final m = _middle(hook);
      _face(n, hook, m - Vector3(0, 0, 1), c: _steel.light);
      _face(n, hook, m + Vector3(0, 0, 1), c: _steel.mid);
    }
  }
});

/// The workshop and clinic pieces.
final workshopObjects = <RoomObjectType>[
  RoomObjectType(
    'wkBay',
    'Vehicle bay marking',
    'Workshop',
    8,
    14,
    0.01,
    _bay,
    cover: true,
  ),
  RoomObjectType('wkBayPlate', 'Bay plate', 'Workshop', 1, 1, 1.0, _bayPlate),
  RoomObjectType(
    'wkFuelPump',
    'Fuel pump',
    'Workshop',
    2,
    1,
    1.7,
    _fuelPump,
    tags: const RoomTags(
      light: LightTag(0, 1.2, 0.35, colour: 0xFFFFE0A0, range: 3.5),
    ),
  ),
  RoomObjectType('wkJack', 'Trolley jack', 'Workshop', 2, 3, 1.02, _jack),
  RoomObjectType('wkHoist', 'Engine hoist', 'Workshop', 3, 3, 2.16, _hoist),
  RoomObjectType('wkClinicBed', 'Clinic bed', 'Clinic', 2, 4, 1.01, _clinicBed),
  RoomObjectType(
    'wkMedCabinet',
    'Medicine cabinet',
    'Clinic',
    2,
    1,
    1.8,
    _medCabinet,
  ),
  RoomObjectType('wkCurtain', 'Bed curtain', 'Clinic', 4, 1, 1.8, _curtain),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the biggest painted or cloth part, `trim`
/// and `accent` what is set against it, `metal` the steel. What glows
/// keeps its colour.
final workshopSlots = <String, List<ColourSlot>>{
  'wkBay': [
    ColourSlot('body', _all(_line)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('trim', _all(_rubber)),
  ],
  'wkBayPlate': [
    ColourSlot('body', [_aqua.mid]),
    ColourSlot('trim', _all(_cream)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('metal', [..._all(_steel), ..._all(_rubber)]),
  ],
  'wkFuelPump': [
    ColourSlot('body', _all(_coral)),
    ColourSlot('trim', _all(_cream)),
    ColourSlot('accent', _all(_aqua)),
    ColourSlot('metal', [..._all(_steel), ..._all(_rubber)]),
  ],
  'wkJack': [
    ColourSlot('body', _all(_violet)),
    ColourSlot('accent', _all(_yellow)),
    ColourSlot('trim', _all(_rubber)),
    ColourSlot('metal', _all(_steel)),
  ],
  'wkHoist': [
    ColourSlot('body', _all(_coral)),
    ColourSlot('accent', _all(_aqua)),
    ColourSlot('trim', _all(_rubber)),
    ColourSlot('metal', _all(_steel)),
  ],
  'wkClinicBed': [
    ColourSlot('body', _all(_pink)),
    ColourSlot('trim', _all(_teal)),
    ColourSlot('accent', _all(_linen)),
    ColourSlot('metal', _all(_steel)),
  ],
  'wkMedCabinet': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('trim', _all(_amber)),
    ColourSlot('accent', _all(_pink)),
    ColourSlot('metal', _all(_steel)),
  ],
  'wkCurtain': [
    ColourSlot('body', _all(_sky)),
    ColourSlot('trim', _all(_peach)),
    ColourSlot('metal', _all(_steel)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

/// Their colourways.
final workshopColourways = <String, List<RoomColourway>>{
  'wkBay': [
    _way(
      'aqua',
      'Aqua, with coral and navy',
      0xFF5CD8E0,
      accent: 0xFFFF7868,
      trim: 0xFF2C4080,
    ),
    _way(
      'lime',
      'White, with lime and violet',
      0xFFF4F0FC,
      accent: 0xFFB4E048,
      trim: 0xFF5C3C98,
    ),
    _way(
      'pink',
      'Hot pink, with yellow and navy',
      0xFFFF74A8,
      accent: 0xFFFFD84C,
      trim: 0xFF283C70,
    ),
    _way(
      'worn',
      'Pale stone, with rust',
      0xFFC8BCB4,
      accent: 0xFFC87848,
      trim: 0xFF4C4450,
      muted: true,
    ),
  ],
  'wkBayPlate': [
    _way(
      'orange',
      'Orange and white',
      0xFFFF8C3C,
      trim: 0xFFF8F0E4,
      accent: 0xFF44BCD8,
      metal: 0xFF7C80A0,
    ),
    _way(
      'violet',
      'Violet and mint',
      0xFF8C60D8,
      trim: 0xFFB0F0D0,
      accent: 0xFFFF7CA8,
      metal: 0xFF8C84A8,
    ),
    _way(
      'lime',
      'Lime and navy',
      0xFFB4E048,
      trim: 0xFF34447C,
      accent: 0xFFFF7058,
      metal: 0xFF98A0B8,
    ),
    _way(
      'pink',
      'Pink and gold',
      0xFFFF84B0,
      trim: 0xFFF8C444,
      accent: 0xFF3CB0A4,
      metal: 0xFFA87850,
    ),
  ],
  'wkFuelPump': [
    _way(
      'mint',
      'Mint, cream and orange',
      0xFF54C8A0,
      trim: 0xFFFCF0D4,
      accent: 0xFFFF8C3C,
      metal: 0xFF8088A0,
    ),
    _way(
      'sun',
      'Sunflower and violet',
      0xFFF8BC30,
      trim: 0xFFFFF4DC,
      accent: 0xFF8458CC,
      metal: 0xFF74789C,
    ),
    _way(
      'blue',
      'Electric blue and pink',
      0xFF3C74E0,
      trim: 0xFFFFD0E0,
      accent: 0xFFFF5C94,
      metal: 0xFFA0A4C0,
    ),
    _way(
      'rust',
      'Rust and sand',
      0xFFA86850,
      trim: 0xFFDCC8A8,
      accent: 0xFF5C8888,
      metal: 0xFF78707C,
      muted: true,
    ),
  ],
  'wkJack': [
    _way(
      'red',
      'Red and chrome',
      0xFFE84C48,
      accent: 0xFFC8D0E0,
      trim: 0xFF40384C,
      metal: 0xFF9CA0B8,
    ),
    _way(
      'teal',
      'Teal and orange',
      0xFF30B0A8,
      accent: 0xFFFF8C3C,
      trim: 0xFF34405C,
      metal: 0xFF8C94AC,
    ),
    _way(
      'lime',
      'Lime and pink',
      0xFFA8DC44,
      accent: 0xFFFF6CA4,
      trim: 0xFF4C3C6C,
      metal: 0xFF8884A4,
    ),
    _way(
      'blue',
      'Blue and yellow',
      0xFF3C78DC,
      accent: 0xFFFFD44C,
      trim: 0xFF303858,
      metal: 0xFF9098B8,
    ),
  ],
  'wkHoist': [
    _way(
      'yellow',
      'Yellow and violet',
      0xFFF8BC30,
      accent: 0xFF8C60D8,
      trim: 0xFF40345C,
      metal: 0xFF8488A4,
    ),
    _way(
      'mint',
      'Mint and pink',
      0xFF50CCA4,
      accent: 0xFFFF6CA0,
      trim: 0xFF2C4C64,
      metal: 0xFF949CB4,
    ),
    _way(
      'blue',
      'Blue and orange',
      0xFF3C78DC,
      accent: 0xFFFF943C,
      trim: 0xFF2C345C,
      metal: 0xFFA0A4BC,
    ),
    _way(
      'steel',
      'Slate and red',
      0xFF788098,
      accent: 0xFFD85850,
      trim: 0xFF3C3C50,
      metal: 0xFFA09CAC,
      muted: true,
    ),
  ],
  'wkClinicBed': [
    _way(
      'mint',
      'Mint blanket, coral ends',
      0xFF60D4B0,
      trim: 0xFFFF7C64,
      accent: 0xFFF0ECE0,
      metal: 0xFF8890AC,
    ),
    _way(
      'sun',
      'Sunny blanket, violet ends',
      0xFFFFC83C,
      trim: 0xFF8860D0,
      accent: 0xFFF4ECF8,
      metal: 0xFF9490B0,
    ),
    _way(
      'blue',
      'Blue blanket, yellow ends',
      0xFF4C88E8,
      trim: 0xFFFFCC4C,
      accent: 0xFFE4F0F8,
      metal: 0xFF7C88A8,
    ),
    _way(
      'sage',
      'Sage and oatmeal',
      0xFF94A88C,
      trim: 0xFFC8B090,
      accent: 0xFFE8E0D0,
      metal: 0xFF8C8890,
      muted: true,
    ),
  ],
  'wkMedCabinet': [
    _way(
      'coral',
      'Coral, blue and yellow jars',
      0xFFF47460,
      trim: 0xFF4C90E8,
      accent: 0xFFFFD04C,
      metal: 0xFFA0A0BC,
    ),
    _way(
      'violet',
      'Violet, lime and orange jars',
      0xFF8C64D4,
      trim: 0xFFA8E04C,
      accent: 0xFFFF9440,
      metal: 0xFFA49CC4,
    ),
    _way(
      'cream',
      'Cream, red and green jars',
      0xFFF4E4C0,
      trim: 0xFFE8504C,
      accent: 0xFF40B880,
      metal: 0xFFD8A048,
    ),
    _way(
      'sky',
      'Sky blue, violet and pink jars',
      0xFF64B8F0,
      trim: 0xFF9C6CE8,
      accent: 0xFFFF80B0,
      metal: 0xFF8C98B4,
    ),
  ],
  'wkCurtain': [
    _way(
      'mint',
      'Mint and pink',
      0xFF7CE0BC,
      trim: 0xFFFF80AC,
      metal: 0xFF8C94B0,
    ),
    _way(
      'coral',
      'Coral and cream',
      0xFFFF8470,
      trim: 0xFFFFF0D0,
      metal: 0xFF9C98B4,
    ),
    _way(
      'violet',
      'Violet and lime',
      0xFF9C78E4,
      trim: 0xFFC0E860,
      metal: 0xFF8C88AC,
    ),
    _way(
      'sun',
      'Sunflower and teal',
      0xFFFFCC50,
      trim: 0xFF34B0AC,
      metal: 0xFFA09CB0,
    ),
  ],
};
