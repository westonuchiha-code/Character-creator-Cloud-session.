/// Laboratory pieces ([labObjects]), from the owner's JRPG pictures
/// (2026-12-26): a great glowing chamber, a raised walkway and the ramp
/// up to it with lit edges, a machine built round a yellow tank, a bank
/// of generators and a control desk; and a power core to blow up, built
/// of the same parts; with their colour slots and
/// colourways ([labSlots], [labColourways]). The chamber's floor is as
/// high as the walkway's, so they stand edge to edge.
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. Each stands on y = 0, its
/// footprint centred on the origin, its front to +z; nothing runs
/// through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _iron = 'ph_gunmetal', _paint = 'ph_enamel';
typedef _Tones = ({int light, int mid, int dark});

// (Machine housings: a deep teal.)
const _Tones _teal = (light: 0xFF6CB0AC, mid: 0xFF3C7C80, dark: 0xFF20484C);
// (Decks, rims, pipes.)
const _Tones _steel = (light: 0xFFB4B8CC, mid: 0xFF7C809C, dark: 0xFF44465C);
// (The tank.)
const _Tones _yellow = (light: 0xFFFFE070, mid: 0xFFE8B030, dark: 0xFF98682C);
// (Pads and handwheels.)
const _Tones _coral = (light: 0xFFFF9474, mid: 0xFFE8604C, dark: 0xFF943844);
const _dark = 0xFF1A1E2C, _glass = 0xFFB4E8FF;
// (What glows: the chamber's light, an edge, a screen.)
const _beam = 0xFF58C8FF, _beamPale = 0xFFC4F4FF, _beamDeep = 0xFF2880E0;
const _green = 0xFF60FFA8, _greenPale = 0xFFD8FFE4;
// (The power core's glass where it is broken.)
const _coreGlass = 0xFF2C7C5C, _coreGlassDark = 0xFF184838;

/// How high the walkway and the chamber's floor are.
const _floor = 0.45;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as parts of [group]: glowing with
/// [lit], shown only in [states] if given.
void _buildAs(
  ShapeKit k,
  String group,
  void Function(NtKit n) make, {
  bool lit = false,
  Set<String>? states,
}) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(
      ShapePart(
        group,
        p.mesh,
        p.colour,
        p.transform,
        tex: lit ? null : p.tex,
        altTex: lit ? null : p.altTex,
        map: lit ? null : p.map,
        lit: lit,
        inStates: states,
      ),
    );
  }
}

NtRing _r(
  double y,
  double r,
  int c,
  String? tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double rough = 0,
  double square = 0,
  double turn = 0,
  int lobes = 0,
  double lobe = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  rough: rough,
  square: square,
  turn: turn,
  lobes: lobes,
  lobe: lobe,
  tex: tex,
);

/// The flat face [p], turned to look [out].
void _face(NtKit n, List<Vector3> p, Vector3 out, int c, String? tex) {
  final flip = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0;
  final q = flip ? p.reversed.toList() : p;
  final ax = out.x.abs(), ay = out.y.abs(), az = out.z.abs();
  (double, double) uv(Vector3 v) => ay >= ax && ay >= az
      ? (v.x * 1.4, v.z * 1.4)
      : (ax >= az ? (v.z * 1.4, -v.y * 1.4) : (v.x * 1.4, -v.y * 1.4));
  for (var i = 1; i + 1 < q.length; i++) {
    n.tri(
      q[0],
      q[i],
      q[i + 1],
      c,
      tex: tex,
      ua: uv(q[0]),
      ub: uv(q[i]),
      uc: uv(q[i + 1]),
    );
  }
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]), its faces cut
/// into pieces of at most about half a metre so they sort well; its
/// underside only with [under], its top only with [top], its front only
/// with [front] (off where a screen is set in it).
void _cube(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  _Tones t,
  String? tex, {
  bool under = false,
  bool top = true,
  bool front = true,
  double cut = 0.55,
}) {
  final lo = Vector3(x0, y0, z0), hi = Vector3(x1, y1, z1);
  void grid(Vector3 o, Vector3 u, Vector3 v, Vector3 out, int c) {
    final nu = math.max(1, (u.length / cut).ceil());
    final nv = math.max(1, (v.length / cut).ceil());
    Vector3 at(int i, int j) => o + u * (i / nu) + v * (j / nv);
    for (var i = 0; i < nu; i++) {
      for (var j = 0; j < nv; j++) {
        _face(
          n,
          [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)],
          out,
          c,
          tex,
        );
      }
    }
  }

  final dx = Vector3(x1 - x0, 0, 0), dy = Vector3(0, y1 - y0, 0);
  final dz = Vector3(0, 0, z1 - z0);
  if (front) grid(Vector3(x0, y0, z1), dx, dy, Vector3(0, 0, 1), t.mid);
  grid(lo, dx, dy, Vector3(0, 0, -1), t.mid);
  grid(Vector3(x1, y0, z0), dz, dy, Vector3(1, 0, 0), t.mid);
  grid(lo, dz, dy, Vector3(-1, 0, 0), t.mid);
  if (top) grid(Vector3(x0, y1, z0), dx, dz, Vector3(0, 1, 0), t.light);
  if (under) grid(lo, dx, dz, Vector3(0, -1, 0), t.dark);
  assert(hi.y > lo.y);
}

/// A panel cut into cells at [xs] and [ys] on the surface [at]: [cell]
/// gives a cell's colour, or null for one left out. A lit screen and the
/// housing round it are two calls that fill each other's gaps, so no
/// face lies behind a lit one (an exported file's faces are sorted, and
/// one close behind could be drawn over it).
void _cells(
  NtKit n,
  List<double> xs,
  List<double> ys,
  Vector3 Function(double x, double y) at,
  Vector3 out,
  String? tex,
  int? Function(int i, int j) cell,
) {
  for (var j = 0; j + 1 < ys.length; j++) {
    for (var i = 0; i + 1 < xs.length; i++) {
      final c = cell(i, j);
      if (c == null) continue;
      _face(
        n,
        [
          at(xs[i], ys[j]),
          at(xs[i + 1], ys[j]),
          at(xs[i + 1], ys[j + 1]),
          at(xs[i], ys[j + 1]),
        ],
        out,
        c,
        tex,
      );
    }
  }
}

/// A round turned on a level axis from [o] along [axis]: through
/// [rings] (metres along, radius, colour of the band up to the next),
/// [sides] round, its first and last rings closed flat.
void _drum(
  NtKit n,
  Vector3 o,
  Vector3 axis,
  List<(double, double, int)> rings,
  int sides,
  String? tex, {
  int? cap,
}) {
  final up = Vector3(0, 1, 0), side = axis.cross(up);
  Vector3 at((double, double, int) r, int j) {
    final a = (j + 0.5) * 2 * math.pi / sides;
    return o +
        axis * r.$1 +
        up * (math.cos(a) * r.$2) +
        side * (math.sin(a) * r.$2);
  }

  for (var i = 0; i + 1 < rings.length; i++) {
    final a = rings[i], b = rings[i + 1];
    for (var j = 0; j < sides; j++) {
      final p = [at(a, j), at(a, j + 1), at(b, j + 1), at(b, j)];
      final mid = (p[0] + p[1] + p[2] + p[3]) * 0.25;
      final along = (mid - o).dot(axis);
      var out = mid - o - axis * along;
      // (A step's face looks along the axis.)
      if ((b.$1 - a.$1).abs() < 1e-6) out = axis * (a.$2 > b.$2 ? 1.0 : -1.0);
      _face(n, p, out, a.$3, tex);
    }
  }
  for (final (r, s) in [(rings.first, -1.0), (rings.last, 1.0)]) {
    if (r.$2 < 0.005) continue;
    _face(
      n,
      [for (var j = 0; j < sides; j++) at(r, j)],
      axis * s,
      cap ?? r.$3,
      tex,
    );
  }
}

/// The chamber, 3 m across and 3.1 m tall: a stepped round base with a
/// lit ring, four ribs up round a tall glass, light rising inside it
/// over three warm pads, and a crown of machinery with a green ring.
void _chamber(ShapeKit k) {
  const t = _teal, s = _steel, c = _coral, top = 2.36;
  _build(k, (n) {
    n.skin(
      [
        _r(0, 1.46, t.dark, _paint),
        _r(0.16, 1.46, t.mid, _paint),
        _r(0.2, 1.4, t.light, _paint),
        _r(0.2, 1.3, s.dark, _iron),
        _r(0.28, 1.3, s.dark, _iron),
        _r(_floor - 0.05, 1.3, s.mid, _iron),
        _r(_floor, 1.26, s.light, _iron),
        _r(_floor, 0.96, s.mid, _iron),
      ],
      16,
      apex: _floor,
    );
    // (The pads to stand on.)
    for (var i = 0; i < 3; i++) {
      final a = i * 2 * math.pi / 3 + math.pi / 3;
      n.skin(
        [
          _r(
            _floor + 0.004,
            0.26,
            c.dark,
            _paint,
            cx: math.sin(a) * 0.46,
            cz: math.cos(a) * 0.46,
          ),
          _r(
            _floor + 0.05,
            0.25,
            c.mid,
            _paint,
            cx: math.sin(a) * 0.46,
            cz: math.cos(a) * 0.46,
          ),
          _r(
            _floor + 0.05,
            0.17,
            c.light,
            _paint,
            cx: math.sin(a) * 0.46,
            cz: math.cos(a) * 0.46,
          ),
        ],
        10,
        apex: _floor + 0.05,
      );
    }
    // (The ribs, clear of the front.)
    for (final deg in const [45.0, 135.0, 225.0, 315.0]) {
      final a = deg * math.pi / 180, x = math.sin(a), z = math.cos(a);
      for (var j = 0; j < 4; j++) {
        final y0 = _floor + (top - _floor) * j / 4 + 0.004;
        final y1 = _floor + (top - _floor) * (j + 1) / 4;
        n.skin([
          _r(
            y0,
            0.1,
            j.isEven ? s.dark : t.dark,
            _iron,
            cx: x * 1.14,
            cz: z * 1.14,
            turn: a,
            square: 1,
          ),
          _r(
            y1,
            0.1,
            j.isEven ? s.mid : t.mid,
            _iron,
            cx: x * 1.14,
            cz: z * 1.14,
            turn: a,
            square: 1,
          ),
        ], 4);
      }
    }
    // (The crown.)
    _face(
      n,
      [
        for (var j = 0; j < 16; j++)
          Vector3(
            math.sin(j * math.pi / 8) * 1.3,
            top + 0.004,
            math.cos(j * math.pi / 8) * 1.3,
          ),
      ],
      Vector3(0, -1, 0),
      _dark,
      null,
    );
    n.skin(
      [
        _r(top + 0.004, 1.3, t.dark, _paint),
        _r(top + 0.12, 1.36, t.mid, _paint),
        _r(top + 0.16, 1.3, s.dark, _iron),
        _r(top + 0.3, 1.3, s.dark, _iron),
        _r(top + 0.34, 1.36, t.light, _paint),
        _r(top + 0.46, 1.2, s.mid, _iron),
        _r(top + 0.5, 0.9, s.light, _iron),
      ],
      16,
      apex: top + 0.5,
    );
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5 + 0.3;
      n.skin(
        [
          _r(
            top + 0.506,
            0.17,
            t.dark,
            _paint,
            cx: math.sin(a) * 0.58,
            cz: math.cos(a) * 0.58,
          ),
          _r(
            top + 0.68,
            0.16,
            t.mid,
            _paint,
            cx: math.sin(a) * 0.58,
            cz: math.cos(a) * 0.58,
          ),
          _r(
            top + 0.7,
            0.1,
            s.light,
            _iron,
            cx: math.sin(a) * 0.58,
            cz: math.cos(a) * 0.58,
          ),
        ],
        6,
        apex: top + 0.74,
      );
    }
  });
  _buildAs(k, 'glow', (n) {
    // (The rings: in the base, in the crown.)
    n.skin([
      _r(0.2 + 0.012, 1.312, _beam, null),
      _r(0.272, 1.312, _beamPale, null),
    ], 16);
    n.skin([
      _r(top + 0.18, 1.312, _green, null),
      _r(top + 0.28, 1.312, _greenPale, null),
    ], 16);
    // (The light: shafts standing inside, each from a pad.)
    for (var i = 0; i < 3; i++) {
      final a = i * 2 * math.pi / 3 + math.pi / 3;
      final x = math.sin(a) * 0.46, z = math.cos(a) * 0.46;
      n.skin(
        [
          _r(_floor + 0.056, 0.13, _beamPale, null, cx: x, cz: z),
          _r(0.95, 0.09, _beam, null, cx: x, cz: z),
          _r(1.6, 0.06, _beam, null, cx: x, cz: z),
          _r(2.2, 0.035, _beamDeep, null, cx: x, cz: z),
        ],
        6,
        apex: 2.34,
      );
    }
    // (Sparks rising.)
    for (final (i, (deg, h, r)) in const [
      (0.0, 0.8, 0.8),
      (50.0, 1.3, 0.72),
      (95.0, 0.7, 0.82),
      (150.0, 1.7, 0.76),
      (200.0, 1.0, 0.8),
      (250.0, 2.0, 0.7),
      (300.0, 1.5, 0.8),
      (330.0, 2.1, 0.78),
    ].indexed) {
      final a = deg * math.pi / 180;
      n.bud(
        Vector3(math.sin(a) * r, h, math.cos(a) * r),
        Vector3(0, 1, 0),
        0.03,
        0.06,
        0.06,
        4,
        i.isEven ? _beamPale : _green,
      );
    }
  }, lit: true);
  _buildAs(k, 'clear', (n) {
    n.skin([
      for (final h in const [_floor + 0.004, 0.95, 1.45, 1.92, top - 0.004])
        _r(h, 0.96, _glass, null),
    ], 16);
  });
}

/// A length of walkway, 2 x 2 m, [_floor] high: a grated deck on a solid
/// skirt with vents, its two long edges ready to light.
void _walkway(ShapeKit k) => _deckOf(k, false);

/// The ramp up to it, 2 m wide and 2 m long, rising from its front (+z)
/// to its back.
void _ramp(ShapeKit k) => _deckOf(k, true);

void _deckOf(ShapeKit k, bool ramp) {
  const s = _steel, t = _teal, steps = 5;
  double h(double z) => ramp ? 0.03 + (_floor - 0.03) * (1 - z) / 2 : _floor;
  final up = Vector3(0, ramp ? 2.0 : 1.0, ramp ? _floor : 0);
  _build(k, (n) {
    for (var j = 0; j < steps; j++) {
      final z0 = -1 + 2 * j / steps, z1 = -1 + 2 * (j + 1) / steps;
      // (The deck: plates with a dark joint before each.)
      for (final (x0, x1) in const [(-0.84, 0.0), (0.0, 0.84)]) {
        final a = z0 + 0.03;
        _face(
          n,
          [
            Vector3(x0 + 0.02, h(a), a),
            Vector3(x1 - 0.02, h(a), a),
            Vector3(x1 - 0.02, h(z1), z1),
            Vector3(x0 + 0.02, h(z1), z1),
          ],
          up,
          (j + (x0 < -0.5 ? 0 : 1)).isEven ? s.mid : s.light,
          _iron,
        );
      }
      _face(
        n,
        [
          Vector3(-0.84, h(z0), z0),
          Vector3(0.84, h(z0), z0),
          Vector3(0.84, h(z0 + 0.03), z0 + 0.03),
          Vector3(-0.84, h(z0 + 0.03), z0 + 0.03),
        ],
        up,
        _dark,
        null,
      );
      for (final x in const [-0.0, 0.82, -0.84]) {
        final w = x == 0.0 ? 0.02 : 0.02;
        final a = z0 + 0.03;
        _face(
          n,
          [
            Vector3(x == 0.0 ? -w : x, h(a), a),
            Vector3(x + w, h(a), a),
            Vector3(x + w, h(z1), z1),
            Vector3(x == 0.0 ? -w : x, h(z1), z1),
          ],
          up,
          _dark,
          null,
        );
      }
      for (final e in const [-1.0, 1.0]) {
        // (The kerb along each edge, a groove in it for the light.)
        for (final (a, b, c) in [(0.84, 0.88, t.light), (0.96, 1.0, t.light)]) {
          _face(
            n,
            [
              Vector3(e * a, h(z0), z0),
              Vector3(e * b, h(z0), z0),
              Vector3(e * b, h(z1), z1),
              Vector3(e * a, h(z1), z1),
            ],
            up,
            c,
            _paint,
          );
        }
        // (The skirt.)
        _face(
          n,
          [
            Vector3(e, 0, z0),
            Vector3(e, 0, z1),
            Vector3(e, h(z1), z1),
            Vector3(e, h(z0), z0),
          ],
          Vector3(e, 0, 0),
          j.isEven ? t.mid : t.dark,
          _paint,
        );
      }
    }
    for (final e in const [-1.0, 1.0]) {
      for (var i = 0; i < 4; i++) {
        final x0 = -1 + i * 0.5;
        _face(
          n,
          [
            Vector3(x0, 0, e),
            Vector3(x0 + 0.5, 0, e),
            Vector3(x0 + 0.5, h(e), e),
            Vector3(x0, h(e), e),
          ],
          Vector3(0, 0, e),
          t.mid,
          _paint,
        );
      }
    }
  });
  _buildAs(k, 'glow', (n) {
    for (final e in const [-1.0, 1.0]) {
      for (var j = 0; j < steps; j++) {
        final z0 = -1 + 2 * j / steps, z1 = -1 + 2 * (j + 1) / steps;
        _face(
          n,
          [
            Vector3(e * 0.88, h(z0), z0),
            Vector3(e * 0.96, h(z0), z0),
            Vector3(e * 0.96, h(z1), z1),
            Vector3(e * 0.88, h(z1), z1),
          ],
          up,
          j.isEven ? _beam : _beamPale,
          null,
        );
      }
    }
  }, lit: true);
}

// (The tank machine's gauge: a screen over three small lamps.)
const _gaugeX = [0.5, 0.56, 0.58, 0.68, 0.74, 0.84, 0.9, 1.0, 1.04, 1.1];
const _gaugeY = [0.344, 0.42, 0.52, 0.6, 0.9, 0.96];
Vector3 _onGauge(double x, double y) => Vector3(x, y, 0.72);
int? _gauge(int i, int j) => switch ((i, j)) {
  (>= 1 && <= 7, 3) => _green,
  (2 || 6, 1) => _greenPale,
  (4, 1) => _beam,
  _ => null,
};

/// A tank machine, 2.9 m long and 1.75 m tall: a fat yellow tank lying
/// in a teal cradle, four stubby pipes standing on it, a hatch wheel, a
/// gauge box with a lit screen on its front.
void _tank(ShapeKit k) {
  const y = _yellow, t = _teal, s = _steel, cy = 0.94, r = 0.56;
  _build(k, (n) {
    _cube(n, -1.4, 0, -0.62, 1.4, 0.34, 0.62, t, _paint);
    for (final x in const [-1.0, -0.12, 0.76]) {
      _cube(n, x, 0.344, -0.4, x + 0.24, cy - r + 0.0, 0.4, s, _iron);
    }
    _drum(
      n,
      Vector3(-1.36, cy, 0),
      Vector3(1, 0, 0),
      [
        (0, 0.36, y.dark),
        (0.12, r - 0.06, y.dark),
        (0.26, r, y.mid),
        (0.8, r, s.mid),
        (0.8, r + 0.03, s.mid),
        (0.92, r + 0.03, s.dark),
        (0.92, r, y.light),
        (1.36, r, y.light),
        (1.8, r, s.mid),
        (1.8, r + 0.03, s.mid),
        (1.92, r + 0.03, s.dark),
        (1.92, r, y.mid),
        (2.46, r, y.dark),
        (2.6, r - 0.06, y.dark),
        (2.72, 0.36, y.dark),
      ],
      12,
      _paint,
    );
    for (var i = 0; i < 4; i++) {
      final x = -1.0 + i * 0.66 + (i > 1 ? 0.0 : 0.0);
      n.skin(
        [
          _r(cy + r + 0.034, 0.1, s.dark, _iron, cx: x),
          _r(cy + r + 0.16, 0.1, s.mid, _iron, cx: x),
          _r(cy + r + 0.17, 0.14, s.mid, _iron, cx: x),
          _r(cy + r + 0.24, 0.14, s.light, _iron, cx: x),
        ],
        8,
        apex: cy + r + 0.25,
      );
    }
    // (The gauge box, before the tank, its front cut round what glows.)
    _cube(
      n,
      0.5,
      0.344,
      0.64,
      1.1,
      0.96,
      0.72,
      t,
      _paint,
      under: true,
      front: false,
    );
    _cells(
      n,
      _gaugeX,
      _gaugeY,
      _onGauge,
      Vector3(0, 0, 1),
      _paint,
      (i, j) => _gauge(i, j) == null ? t.mid : null,
    );
    _drum(
      n,
      Vector3(-0.6, 0.94, r + 0.024),
      Vector3(0, 0, 1),
      [
        (0, 0.05, s.dark),
        (0.06, 0.05, s.dark),
        (0.06, 0.2, _coral.mid),
        (0.1, 0.2, _coral.light),
      ],
      10,
      _paint,
    );
  });
  _buildAs(k, 'glow', (n) {
    _cells(n, _gaugeX, _gaugeY, _onGauge, Vector3(0, 0, 1), null, _gauge);
  }, lit: true);
}

/// A bank of generators, 2.4 m wide and 1.9 m tall, facing +z: two rows
/// of three finned drums in a teal rack, their ends lit, pipes over the
/// top.
void _generators(ShapeKit k) {
  const t = _teal, s = _steel;
  _build(k, (n) {
    _cube(n, -1.2, 0, -0.48, 1.2, 0.22, 0.48, t, _paint);
    _cube(n, -1.2, 0.224, -0.48, 1.2, 1.66, -0.2, t, _paint);
    for (final y in const [0.58, 1.22]) {
      for (var i = 0; i < 3; i++) {
        final x = -0.78 + i * 0.78;
        _drum(
          n,
          Vector3(x, y, -0.194),
          Vector3(0, 0, 1),
          [
            (0, 0.24, s.dark),
            (0.08, 0.24, s.dark),
            (0.08, 0.31, s.dark),
            (0.16, 0.31, s.light),
            (0.16, 0.24, s.dark),
            (0.24, 0.24, s.dark),
            (0.24, 0.31, s.dark),
            (0.32, 0.31, s.light),
            (0.32, 0.24, s.mid),
            (0.46, 0.24, s.light),
            (0.46, 0.17, s.dark),
            (0.42, 0.17, s.dark),
          ],
          10,
          _iron,
          cap: _dark,
        );
      }
    }
    _cube(n, -1.2, 1.664, -0.44, 1.2, 1.74, 0.0, _steel, _iron, under: true);
    for (final (z, c) in const [(-0.32, _coral), (-0.12, _yellow)]) {
      _drum(
        n,
        Vector3(-1.1, 1.82, z),
        Vector3(1, 0, 0),
        [
          (0, 0.07, c.mid),
          (0.7, 0.07, c.dark),
          (0.7, 0.09, c.dark),
          (0.8, 0.09, c.mid),
          (0.8, 0.07, c.mid),
          (1.4, 0.07, c.dark),
          (1.4, 0.09, c.dark),
          (1.5, 0.09, c.mid),
          (1.5, 0.07, c.mid),
          (2.2, 0.07, c.mid),
        ],
        8,
        _paint,
      );
    }
  });
  _buildAs(k, 'glow', (n) {
    for (final y in const [0.58, 1.22]) {
      for (var i = 0; i < 3; i++) {
        final x = -0.78 + i * 0.78;
        final green = (i + (y > 1 ? 1 : 0)).isEven;
        _drum(
          n,
          Vector3(x, y, 0.232),
          Vector3(0, 0, 1),
          [
            (0, 0.12, green ? _green : _beam),
            (0.02, 0.12, green ? _greenPale : _beamPale),
            (0.05, 0.05, green ? _greenPale : _beamPale),
          ],
          8,
          null,
        );
      }
    }
  }, lit: true);
}

// (The desk's keys: three rows of nine on its board, some left out.)
final _keysX = [
  -0.94,
  for (var i = 0; i < 9; i++) ...[-0.8 + i * 0.18, -0.68 + i * 0.18],
  0.94,
];
const _keysV = [0.0, 0.14, 0.32, 0.41, 0.59, 0.68, 0.86, 1.0];
int? _key(int i, int j) {
  if (i.isEven || j.isEven) return null;
  final at = i ~/ 2, row = j ~/ 2;
  if ((at * 7 + row * 5) % 6 == 0) return null;
  return const [_beam, _green, 0xFFFFC860, 0xFFFF8878][(at * 3 + row) % 4];
}

/// A control desk, 1.9 m wide and 1.35 m tall, its operator's side to
/// +z: a wedge of a body, a sloping board of lit keys and a wide screen
/// standing at the back with plain bars and a wave on it.
void _desk(ShapeKit k) {
  const t = _teal, s = _steel;
  const y0 = 0.72, y1 = 0.9, zf = 0.3, zb = -0.12;
  Vector3 on(double x, double v, [double up = 0]) =>
      Vector3(x, y0 + (y1 - y0) * v + up, zf + (zb - zf) * v + up * 0.4);
  final out = Vector3(0, zf - zb, y1 - y0);
  _build(k, (n) {
    _cube(n, -0.86, 0, -0.4, 0.86, 0.66, 0.16, t, _paint, top: false);
    // (The board: its slope, its ends, its lip.)
    for (var i = 0; i < 4; i++) {
      final a = -0.94 + i * 0.47;
      _face(
        n,
        [
          Vector3(a, 0.664, zf),
          Vector3(a + 0.47, 0.664, zf),
          on(a + 0.47, 0),
          on(a, 0),
        ],
        Vector3(0, 0, 1),
        t.light,
        _paint,
      );
      _face(
        n,
        [
          Vector3(a, 0.664, zf),
          Vector3(a + 0.47, 0.664, zf),
          Vector3(a + 0.47, 0.664, -0.44),
          Vector3(a, 0.664, -0.44),
        ],
        Vector3(0, -1, 0),
        t.dark,
        _paint,
      );
      _face(
        n,
        [
          on(a, 1),
          on(a + 0.47, 1),
          Vector3(a + 0.47, y1, -0.44),
          Vector3(a, y1, -0.44),
        ],
        Vector3(0, 1, 0),
        t.light,
        _paint,
      );
      _face(
        n,
        [
          Vector3(a, 0.664, -0.44),
          Vector3(a + 0.47, 0.664, -0.44),
          Vector3(a + 0.47, y1, -0.44),
          Vector3(a, y1, -0.44),
        ],
        Vector3(0, 0, -1),
        t.mid,
        _paint,
      );
    }
    _cells(
      n,
      _keysX,
      _keysV,
      on,
      out,
      _iron,
      (i, j) => _key(i, j) == null ? s.mid : null,
    );
    for (final e in const [-0.94, 0.94]) {
      _face(
        n,
        [
          Vector3(e, 0.664, -0.44),
          Vector3(e, 0.664, zf),
          on(e, 0),
          on(e, 1),
          Vector3(e, y1, -0.44),
        ],
        Vector3(e, 0, 0),
        t.mid,
        _paint,
      );
    }
    // (The screen's case on two feet.)
    for (final x in const [-0.5, 0.4]) {
      _cube(n, x, y1 + 0.004, -0.36, x + 0.1, y1 + 0.07, -0.26, s, _iron);
    }
    _cube(
      n,
      -0.8,
      y1 + 0.074,
      -0.38,
      0.8,
      1.52,
      -0.24,
      t,
      _paint,
      under: true,
      front: false,
    );
    _cells(
      n,
      const [-0.8, -0.72, -0.24, 0.24, 0.72, 0.8],
      const [y1 + 0.074, 1.04, 1.46, 1.52],
      (x, y) => Vector3(x, y, -0.24),
      Vector3(0, 0, 1),
      _paint,
      (i, j) => i > 0 && i < 4 && j == 1 ? null : t.mid,
    );
  });
  _buildAs(k, 'glow', (n) {
    // (The screen: upright strips side by side, each cut where its
    // picture starts and ends, so no lit face lies over another.)
    const z = -0.24, x0 = -0.72, y0s = 1.04, y1s = 1.46, wide = 0.06;
    for (var i = 0; i < 24; i++) {
      final x = x0 + i * wide;
      // (Bars on the left half, a wave on the right, gaps between.)
      final (lo, hi, c) = switch (i) {
        >= 1 && <= 11 when i.isOdd => (
          1.08,
          1.14 + 0.07 * ((i * 5 ~/ 2) % 4),
          i % 4 == 1 ? _green : _beam,
        ),
        >= 13 && <= 22 => (
          1.23 + 0.1 * math.sin(i * 0.9),
          1.27 + 0.1 * math.sin(i * 0.9),
          _greenPale,
        ),
        _ => (y0s, y0s, 0),
      };
      void piece(double a, double b, int c) {
        if (b - a < 0.001) return;
        _face(
          n,
          [
            Vector3(x, a, z),
            Vector3(x + wide, a, z),
            Vector3(x + wide, b, z),
            Vector3(x, b, z),
          ],
          Vector3(0, 0, 1),
          c,
          null,
        );
      }

      piece(y0s, lo, 0xFF1C5C78);
      piece(lo, hi, c);
      piece(hi, y1s, 0xFF1C5C78);
    }
    // (The keys: three rows.)
    _cells(n, _keysX, _keysV, on, out, null, _key);
  }, lit: true);
}

// ------------------------------------------------------------ power core

// (Its housing, what is bolted on it, and its hoses.)
const _Tones _orange = (light: 0xFFFFA05C, mid: 0xFFE8702C, dark: 0xFF98441C);
const _Tones _plate = (light: 0xFFFFE488, mid: 0xFFF0C040, dark: 0xFFA47C28);
const _Tones _hose = (light: 0xFF9C70D0, mid: 0xFF7048A8, dark: 0xFF442C70);

// (A yard's machine: chipped paint with rust runs, scratched steel, tread
// plate, from the dungeons' photo tiles.)
const _chipped = 'dg_paint', _worn = 'dg_steel', _tread = 'dg_tread';

/// The power core's base, which stays when the rest is blown off it, up
/// to here.
const _coreBase = 0.3;

/// Its cage's posts stand this far out, one toward each corner.
const _corePost = 0.385;

/// A round bar's ring round the middle at [y]: [r] to its middle, a
/// square [half] each way.
void _hoop(NtKit n, double y, double r, double half, _Tones t, String? tex) =>
    n.skin([
      _r(y - half, r - half, t.dark, tex),
      _r(y - half, r + half, t.mid, tex),
      _r(y + half, r + half, t.light, tex),
      _r(y + half, r - half, t.dark, tex),
      _r(y - half, r - half, t.dark, tex),
    ], 12);

/// A power core, 1 m across and 1.24 m tall, the same from every side: a
/// heavy eight-sided base with four lit slots, a glass of light standing
/// on it in coils and a cage of bars, and a cap with a big lit eye on
/// top, to be seen from above. `off` and `on` whole; `broken`: the base,
/// blackened, with a jagged stump of the glass and the bars' torn ends.
void _powerCore(ShapeKit k) {
  const t = _orange, s = _steel, p = _plate;
  const whole = {'off', 'on'}, broken = {'broken'};
  (double, double) corner(int i, [double r = _corePost]) {
    final a = (i + 0.5) * math.pi / 2;
    return (math.sin(a) * r, math.cos(a) * r);
  }

  // The base, in every state.
  _build(k, (n) {
    n.skin(
      [
        _r(0, 0.52, s.dark, _worn, turn: 0.5),
        _r(0.05, 0.52, t.mid, _chipped, turn: 0.5),
        _r(0.18, 0.52, t.light, _chipped, turn: 0.5),
        _r(0.23, 0.47, s.light, _tread, turn: 0.5),
        _r(0.23, 0.3, s.dark, _worn, turn: 0.5),
        _r(_coreBase, 0.28, s.light, _worn, turn: 0.5),
      ],
      8,
      apex: _coreBase,
    );
    // (The posts' shoes, bolted on.)
    for (var i = 0; i < 4; i++) {
      final (x, z) = corner(i);
      n.skin(
        [
          _r(0.234, 0.062, p.dark, _chipped, cx: x, cz: z, turn: 0.75),
          _r(0.29, 0.055, p.light, _chipped, cx: x, cz: z, turn: 0.75),
        ],
        6,
        apex: 0.29,
      );
    }
  });
  _buildAs(k, 'glow', (n) {
    // (A slot in each of its four broad sides.)
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final out = Vector3(math.sin(a), 0, math.cos(a));
      final side = Vector3(out.z, 0, -out.x);
      final o = out * (0.52 * math.cos(math.pi / 8) + 0.004);
      _face(
        n,
        [
          o - side * 0.13 + Vector3(0, 0.08, 0),
          o + side * 0.13 + Vector3(0, 0.08, 0),
          o + side * 0.13 + Vector3(0, 0.15, 0),
          o - side * 0.13 + Vector3(0, 0.15, 0),
        ],
        out,
        _greenPale,
        null,
      );
    }
  }, lit: true);

  // Whole: the cage, the coils and the cap.
  _buildAs(k, 'body', (n) {
    for (var i = 0; i < 4; i++) {
      final (x, z) = corner(i);
      n.skin([
        for (final (y, c) in [(0.294, s.mid), (0.65, s.light), (1.036, s.mid)])
          _r(y, 0.032, c, _worn, cx: x, cz: z, turn: 0.75),
      ], 6);
    }
  }, states: whole);
  _buildAs(
    k,
    'body',
    (n) => _hoop(n, 0.66, _corePost + 0.056, 0.02, p, _chipped),
    states: whole,
  );
  for (final y in const [0.47, 0.85]) {
    _buildAs(
      k,
      'body',
      (n) => _hoop(n, y, 0.275, 0.028, _hose, _chipped),
      states: whole,
    );
  }
  _buildAs(k, 'body', (n) {
    n.skin(
      [
        _r(1.04, 0.1, s.dark, _worn, turn: 0.5),
        _r(1.04, 0.48, t.mid, _chipped, turn: 0.5),
        _r(1.12, 0.48, t.light, _chipped, turn: 0.5),
        _r(1.17, 0.4, p.mid, _chipped, turn: 0.5),
        _r(1.17, 0.31, s.mid, _worn, turn: 0.5),
      ],
      8,
      apex: 1.17,
    );
  }, states: whole);
  _buildAs(
    k,
    'glow',
    (n) {
      // (The glass: brightest at its middle. The eye on top.)
      n.skin([
        _r(_coreBase + 0.004, 0.21, _green, null),
        _r(0.5, 0.21, _greenPale, null),
        _r(0.84, 0.21, _green, null),
        _r(1.036, 0.21, _green, null),
      ], 10);
      n.skin(
        [
          _r(1.174, 0.28, _green, null),
          _r(1.215, 0.24, _greenPale, null),
          _r(1.24, 0.13, _greenPale, null),
        ],
        10,
        apex: 1.24,
      );
    },
    lit: true,
    states: whole,
  );

  // Broken: what is left on the base.
  _buildAs(k, 'body', (n) {
    n.skin(
      [
        _r(_coreBase + 0.004, 0.262, _dark, _worn),
        _r(_coreBase + 0.012, 0.25, _dark, _worn),
      ],
      10,
      apex: _coreBase + 0.012,
    );
    for (var i = 0; i < 4; i++) {
      final (x, z) = corner(i);
      final (x1, z1) = corner(i, _corePost + 0.05 + 0.03 * (i % 3));
      final h = const [0.16, 0.3, 0.1, 0.22][i];
      n.skin(
        [
          _r(0.294, 0.032, s.mid, _worn, cx: x, cz: z, turn: 0.75),
          _r(0.29 + h * 0.6, 0.032, s.dark, _worn, cx: x, cz: z, turn: 0.75),
          _r(0.29 + h, 0.018, _dark, _worn, cx: x1, cz: z1, turn: 0.75),
        ],
        6,
        apex: 0.3 + h,
      );
    }
    // (The glass's stump: teeth round it, both sides of them.)
    Vector3 at(int j, double y, double r) {
      final a = j * 2 * math.pi / 10;
      return Vector3(math.sin(a) * r, y, math.cos(a) * r);
    }

    const teeth = [0.2, 0.07, 0.13, 0.04, 0.24, 0.09, 0.16, 0.05, 0.11, 0.06];
    const y = _coreBase + 0.016;
    for (var j = 0; j < 10; j++) {
      final a = at(j, y, 0.21), b = at(j + 1, y, 0.21);
      final a1 = at(j, y + teeth[j], 0.21);
      final b1 = at(j + 1, y + teeth[(j + 1) % 10], 0.21);
      final out = Vector3(a.x + b.x, 0, a.z + b.z);
      _face(n, [a, b, b1, a1], out, _coreGlass, null);
      _face(n, [a, b, b1, a1], -out, _coreGlassDark, null);
    }
  }, states: broken);
}

final labObjects = <RoomObjectType>[
  RoomObjectType(
    'lbChamber',
    'Light chamber',
    'Laboratory',
    6,
    6,
    3.1,
    _chamber,
    tags: const RoomTags(
      light: LightTag(0, 1.4, 0, colour: 0xFF60B8F0, range: 6),
    ),
  ),
  RoomObjectType(
    'lbWalkway',
    'Lab walkway',
    'Laboratory',
    4,
    4,
    _floor,
    _walkway,
    tags: const RoomTags(
      surfaceTop: _floor,
      light: LightTag(0, 0.6, 0, colour: 0xFF70D0FF, range: 2),
    ),
  ),
  RoomObjectType(
    'lbRamp',
    'Lab ramp',
    'Laboratory',
    4,
    4,
    _floor,
    _ramp,
    tags: const RoomTags(
      light: LightTag(0, 0.5, 0, colour: 0xFF70D0FF, range: 2),
    ),
  ),
  RoomObjectType(
    'lbTank',
    'Tank machine',
    'Laboratory',
    6,
    3,
    1.75,
    _tank,
    tags: const RoomTags(
      light: LightTag(0.8, 0.8, 1.0, colour: 0xFF80FFB0, range: 2),
    ),
  ),
  RoomObjectType(
    'lbGenerators',
    'Generator bank',
    'Laboratory',
    5,
    2,
    1.91,
    _generators,
    tags: const RoomTags(
      light: LightTag(0, 0.9, 0.8, colour: 0xFF80F0D8, range: 2.5),
    ),
  ),
  RoomObjectType(
    'lbDesk',
    'Control desk',
    'Laboratory',
    4,
    2,
    1.52,
    _desk,
    tags: const RoomTags(
      light: LightTag(0, 1.2, 0.3, colour: 0xFF80E8E0, range: 2.5),
    ),
  ),
  RoomObjectType(
    'lbPowerCore',
    'Power core',
    'Laboratory',
    2,
    2,
    1.24,
    _powerCore,
    tags: const RoomTags(
      light: LightTag(0, 1.3, 0, colour: 0xFF80FFB0, range: 4),
      breaks: BreakTag(
        'explodes',
        speed: 5,
        blast: 3,
        stages: [
          BreakStage('broken', 5, ['off', 'on']),
        ],
      ),
    ),
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the housings, `metal` the decks, rims and
/// drums, `trim` the tank (the power core's hoop, shoes and cap's edge),
/// `accent` pads, wheels and a pipe (its coils). What glows
/// keeps its colour.
final labSlots = <String, List<ColourSlot>>{
  'lbChamber': [
    ColourSlot('body', _all(_teal)),
    ColourSlot('metal', _all(_steel)),
    ColourSlot('accent', _all(_coral)),
  ],
  for (final id in const ['lbWalkway', 'lbRamp', 'lbDesk'])
    id: [ColourSlot('body', _all(_teal)), ColourSlot('metal', _all(_steel))],
  for (final id in const ['lbTank', 'lbGenerators'])
    id: [
      ColourSlot('body', _all(_teal)),
      ColourSlot('trim', _all(_yellow)),
      ColourSlot('accent', _all(_coral)),
      ColourSlot('metal', _all(_steel)),
    ],
  'lbPowerCore': [
    ColourSlot('body', _all(_orange)),
    ColourSlot('trim', _all(_plate)),
    ColourSlot('accent', _all(_hose)),
    ColourSlot('metal', _all(_steel)),
  ],
};

List<RoomColourway> _ways(Set<String> slots) => [
  for (final (id, label, body, trim, accent, metal) in const [
    ('plum', 'Plum and lime', 0xFF6C4888, 0xFFB0DC50, 0xFF48C8C0, 0xFFA8A0C0),
    ('rust', 'Rust and sky', 0xFFB05840, 0xFF68B8E8, 0xFFFFD060, 0xFF8C8890),
    ('ivory', 'Ivory and mint', 0xFFE8DCC8, 0xFF70D8B0, 0xFFF080A0, 0xFFB8B0A8),
    ('navy', 'Navy and orange', 0xFF38508C, 0xFFFF9848, 0xFFF0E0B0, 0xFF7888A8),
  ])
    RoomColourway(
      id,
      label,
      colours: {
        'body': body,
        if (slots.contains('trim')) 'trim': trim,
        if (slots.contains('accent')) 'accent': accent,
        'metal': metal,
      },
    ),
];

/// Their colourways.
final labColourways = <String, List<RoomColourway>>{
  for (final e in labSlots.entries)
    e.key: _ways({for (final s in e.value) s.name}),
  // (Ones that stand out from a yard's dust, as its own orange does.)
  'lbPowerCore': [
    for (final (id, label, body, trim, accent, metal) in const [
      (
        'pink',
        'Hot pink and cobalt',
        0xFFE84890,
        0xFF3860D8,
        0xFFFFC840,
        0xFFA8A8C0,
      ),
      (
        'violet',
        'Violet and lemon',
        0xFF7848C0,
        0xFFF0E050,
        0xFFFF7060,
        0xFF9898B4,
      ),
      (
        'aqua',
        'Aqua and coral',
        0xFF38B8C8,
        0xFFFF7858,
        0xFFF0F0E0,
        0xFF7C889C,
      ),
      ('bone', 'Bone and red', 0xFFE8E0D0, 0xFFD83838, 0xFF404858, 0xFFB0A898),
    ])
      RoomColourway(
        id,
        label,
        colours: {'body': body, 'trim': trim, 'accent': accent, 'metal': metal},
      ),
  ],
};
