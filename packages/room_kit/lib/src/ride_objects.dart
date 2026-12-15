/// The fun park's rides (after the owner's 1990s mall rides pack and home
/// videos: RiverFlair's hover-karts, kiddie semi, mini train, biplane
/// ride and carousel), as big set pieces of the Room Creator. Sizes are
/// the pack's game envelopes on our grid (cells 0.5 m; Juno 1.54 m;
/// a kiddie seat 0.31 m over its footwell, an adult's 0.45 m).
///
/// Every ride carries its data for games (the `ride` tag, [RideTag]):
/// moving parts are nodes on pivots ([Movable]: a carousel's platform
/// turning with its horses bobbing on their poles, the biplanes' rotor
/// with each arm rocking and each propeller spinning, wheels), seats with
/// sit spots on the part they ride, and a centreline path on each piece
/// of track or guide lane. A ride is `off` or `running`; running, its
/// bulbs light up and the app turns its parts.
///
/// Built the way the other objects are (docs/MODEL_RULES.md): blocks that
/// meet are pushed into each other so the builder cuts what is inside,
/// layers stand off what they lie on, moving parts clear everything they
/// pass (horses ride round their poles in a slot, never through them).
/// Every picture on them is drawn in code (ride_graphics.dart).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'kg_shapes.dart';
import 'ride_graphics.dart';
import 'skater_art.dart';

const _ink = 0xFF2A2436;
const _rubber = 0xFF2E2A38;
const _chrome = 0xFFC8D0DA;
const _steel = 0xFF8C9096;
const _dark = 0xFF3A3642;
const _white = 0xFFFFFFFF;
const _brown = 0xFF7A4A30;
const _brass = 0xFFD8A838;
const _wood = 0xFF6A4A34;

final _up = Vector3(0, 1, 0);
const _worn = TexMap.mesh();

TexMap _face(double w, double h) => TexMap(w, h, u0: -w / 2, v0: h / 2);

/// [m] placed by [xf] in [group].
void _part(
  ShapeKit k,
  Mesh m,
  int c,
  Matrix4 xf, {
  String group = 'body',
  String? tex,
  TexMap? map,
  bool lit = false,
}) => k.parts.add(
  ShapePart(
    group,
    m,
    c,
    xf,
    tex: tex,
    map: tex == null ? null : map ?? _worn,
    lit: lit,
  ),
);

/// Rings joined into flat facets like [kgLoft], but each panel's texture
/// runs once across it ([uRepeat] times) whatever its width: a picture a
/// facet (a carousel's valance, its striped canopy, a checkered tower).
Mesh _cone(
  List<KgRing> rings,
  int sides, {
  double phase = 0,
  double? apexY,
  bool inward = false,
  double uRepeat = 1,
  double mv = 0.5,
  bool vFit = false,
}) {
  final b = MeshBuilder();
  void tri(
    Vector3 a,
    Vector3 c,
    Vector3 d,
    (double, double) ua,
    (double, double) uc,
    (double, double) ud,
  ) {
    if (inward) {
      (c, d) = (d, c);
      (uc, ud) = (ud, uc);
    }
    final n = (c - a).cross(d - a);
    if (n.length < 1e-10) return;
    n.normalize();
    final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, ua.$1, ua.$2);
    b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, uc.$1, uc.$2);
    b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, ud.$1, ud.$2);
    b.triangle(i, i + 1, i + 2);
  }

  var total = 0.0;
  for (var r = 0; r + 1 < rings.length; r++) {
    total += (rings[r + 1].at(phase) - rings[r].at(phase)).length;
  }
  var v = 0.0;
  for (var r = 0; r + 1 < rings.length; r++) {
    final lo = rings[r], hi = rings[r + 1];
    final len = (hi.at(phase) - lo.at(phase)).length;
    final step = vFit ? len / total : len / mv;
    for (var j = 0; j < sides; j++) {
      final t0 = phase + j * 2 * math.pi / sides;
      final t1 = phase + (j + 1) * 2 * math.pi / sides;
      final l0 = lo.at(t0), l1 = lo.at(t1), h0 = hi.at(t0), h1 = hi.at(t1);
      final u = uRepeat;
      tri(l0, l1, h1, (0, 1 - v), (u, 1 - v), (u, 1 - v - step));
      tri(l0, h1, h0, (0, 1 - v), (u, 1 - v - step), (0, 1 - v - step));
    }
    v += step;
  }
  if (apexY != null) {
    final top = rings.last;
    final c = Vector3(top.cx, apexY, top.cz);
    for (var j = 0; j < sides; j++) {
      final t0 = phase + j * 2 * math.pi / sides;
      final t1 = phase + (j + 1) * 2 * math.pi / sides;
      tri(c, top.at(t0), top.at(t1), (0.5, 0), (0, 1), (1, 1));
    }
  }
  return b.build();
}

/// A closed drum of radius [r], [len] long along its own y, placed by
/// [xf] (turned onto x for a wheel, z for a boiler).
void _drum(
  ShapeKit k,
  double r,
  double len,
  int c,
  Matrix4 xf, {
  int sides = 10,
  double phase = 0,
  String group = 'body',
  String? tex,
  bool top = true,
  bool bottom = true,
  bool lit = false,
}) {
  _part(
    k,
    kgLoft(
      [KgRing(-len / 2, r, r), KgRing(len / 2, r, r)],
      sides,
      phase: phase,
      apexY: top ? len / 2 : null,
    ),
    c,
    xf,
    group: group,
    tex: tex,
    lit: lit,
  );
  if (bottom) {
    _part(
      k,
      kgLoft(
        [KgRing(-len / 2, r, r)],
        sides,
        phase: phase,
        apexY: -len / 2,
        inward: true,
      ),
      c,
      xf,
      group: group,
      tex: tex,
      lit: lit,
    );
  }
}

/// An open band (no ends) of radius [r] from [y0] to [y1]: a ring of
/// trim round a drum, a bulb strip.
void _band(
  ShapeKit k,
  double r,
  double y0,
  double y1,
  int c, {
  int sides = 16,
  double phase = 0,
  String group = 'body',
  String? tex,
  double uRepeat = 1,
  bool lit = false,
  Matrix4? xf,
}) => _part(
  k,
  _cone(
    [KgRing(y0, r, r), KgRing(y1, r, r)],
    sides,
    phase: phase,
    uRepeat: uRepeat,
    vFit: true,
  ),
  c,
  xf ?? Matrix4.identity(),
  group: group,
  tex: tex,
  lit: lit,
);

/// A wheel turning about x: a tyre of radius [r], [w] wide, its middle
/// at ([x], [y], [z]), a hub disc 4 mm off its outer face (the side
/// away from x = 0).
void _wheel(
  ShapeKit k,
  String group,
  double x,
  double y,
  double z,
  double r,
  double w,
  int hub,
) {
  final across = Quaternion.axisAngle(Vector3(0, 0, 1), -math.pi / 2);
  Matrix4 at(double px) =>
      Matrix4.compose(Vector3(px, y, z), across, Vector3.all(1));
  _drum(k, r, w, _rubber, at(x), group: group, sides: 10);
  final s = x.sign;
  _drum(
    k,
    r * 0.55,
    0.01,
    hub,
    at(x + s * (w / 2 + 0.009)),
    group: group,
    sides: 8,
    phase: math.pi / 8,
  );
  _drum(
    k,
    r * 0.18,
    0.01,
    _chrome,
    at(x + s * (w / 2 + 0.019)),
    group: group,
    sides: 6,
  );
}

/// A profile ([s] across, [y] up; left to right over the top) swept
/// along [stations] (each a point and its side: up × forward), [mu]
/// metres of profile and [mv] of path a texture repeat; [closed] joins
/// the last point to the first, [caps] closes the ends (convex profiles).
Mesh _sweep(
  List<(double, double)> profile,
  List<(Vector3, Vector3)> stations, {
  double mu = 0.5,
  double mv = 0.5,
  bool closed = false,
  bool caps = false,
}) {
  final b = MeshBuilder();
  // (The profile's middle: each face is turned to face away from it.)
  var cs = 0.0, cy = 0.0;
  for (final (s, y) in profile) {
    cs += s;
    cy += y;
  }
  cs /= profile.length;
  cy /= profile.length;
  Vector3 p(int i, (double, double) q) {
    final (pos, side) = stations[i];
    return pos + side * q.$1 + Vector3(0, q.$2, 0);
  }

  void quad(
    Vector3 a,
    Vector3 b2,
    Vector3 c,
    Vector3 d,
    Vector3 out,
    List<(double, double)> uv,
  ) {
    var n = (b2 - a).cross(c - a);
    if (n.length < 1e-12) n = (c - a).cross(d - a);
    var pts = [a, b2, c, d];
    var uvs = uv;
    if (n.dot(out) < 0) {
      pts = [a, d, c, b2];
      uvs = [uv[0], uv[3], uv[2], uv[1]];
      n = -n;
    }
    n.normalize();
    final i = b.vertex(
      pts[0].x,
      pts[0].y,
      pts[0].z,
      n.x,
      n.y,
      n.z,
      uvs[0].$1,
      uvs[0].$2,
    );
    for (var k = 1; k < 4; k++) {
      b.vertex(
        pts[k].x,
        pts[k].y,
        pts[k].z,
        n.x,
        n.y,
        n.z,
        uvs[k].$1,
        uvs[k].$2,
      );
    }
    b.triangle(i, i + 1, i + 2);
    b.triangle(i, i + 2, i + 3);
  }

  final segs = closed ? profile.length : profile.length - 1;
  var v = 0.0;
  for (var i = 0; i + 1 < stations.length; i++) {
    final dv = (stations[i + 1].$1 - stations[i].$1).length / mv;
    var u = 0.0;
    for (var j = 0; j < segs; j++) {
      final qa = profile[j], qb = profile[(j + 1) % profile.length];
      final du =
          math.sqrt(math.pow(qb.$1 - qa.$1, 2) + math.pow(qb.$2 - qa.$2, 2)) /
          mu;
      final a0 = p(i, qa), b0 = p(i, qb), a1 = p(i + 1, qa), b1 = p(i + 1, qb);
      final mid = p(i, ((qa.$1 + qb.$1) / 2, (qa.$2 + qb.$2) / 2));
      final out = mid - p(i, (cs, cy));
      quad(a0, a1, b1, b0, out, [
        (u, v),
        (u, v + dv),
        (u + du, v + dv),
        (u + du, v),
      ]);
      u += du;
    }
    v += dv;
  }
  if (caps) {
    for (final (i, sign) in [(0, -1.0), (stations.length - 1, 1.0)]) {
      final f = stations.length < 2
          ? Vector3(0, 0, 1)
          : (stations[math.min(i + 1, stations.length - 1)].$1 -
                    stations[math.max(i - 1, 0)].$1)
                .normalized();
      final out = f * sign;
      final c = p(i, (cs, cy));
      for (var j = 0; j < profile.length; j++) {
        final a = p(i, profile[j]), d = p(i, profile[(j + 1) % profile.length]);
        var n = (a - c).cross(d - c);
        if (n.length < 1e-12) continue;
        var (x1, x2) = (a, d);
        if (n.dot(out) < 0) {
          (x1, x2) = (d, a);
          n = -n;
        }
        n.normalize();
        final k0 = b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, 0, 0);
        b.vertex(x1.x, x1.y, x1.z, n.x, n.y, n.z, 0, 0);
        b.vertex(x2.x, x2.y, x2.z, n.x, n.y, n.z, 0, 0);
        b.triangle(k0, k0 + 1, k0 + 2);
      }
    }
  }
  return b.build();
}

/// A straight path from [a] to [b] (its side: up × forward).
List<(Vector3, Vector3)> _line(Vector3 a, Vector3 b) {
  final f = (b - a)..normalize();
  final side = _up.cross(f)..normalize();
  return [(a, side), (b, side)];
}

/// A quarter turn round ([cx], [cz]) of radius [r]: from the point
/// ([cx] - [r], [cz]) at angle 0 to ([cx], [cz] - [r]) at a quarter
/// turn, [n] steps.
List<(Vector3, Vector3)> _arc(
  double cx,
  double cz,
  double r,
  int n, {
  double y = 0,
}) => [
  for (var i = 0; i <= n; i++)
    () {
      final t = i * math.pi / 2 / n;
      final pos = Vector3(cx - r * math.cos(t), y, cz - r * math.sin(t));
      final f = Vector3(math.sin(t), 0, -math.cos(t));
      return (pos, _up.cross(f)..normalize());
    }(),
];

/// Boxes and meshes placed in a frame of their own: its origin [o] and
/// its turn [turn] about y (a horse on its pole, a plane on its arm),
/// [s] its scale; every block turned alike so the builder cuts what is
/// inside another.
class _Frame {
  _Frame(this.k, this.o, this.turn, {this.group = 'body', this.s = 1});
  final ShapeKit k;
  final Vector3 o;
  final double turn, s;
  final String group;

  Vector3 at(double x, double y, double z) {
    final c = math.cos(turn), sn = math.sin(turn);
    return Vector3(
      o.x + (x * c + z * sn) * s,
      o.y + y * s,
      o.z + (-x * sn + z * c) * s,
    );
  }

  /// A box [w] across, [h] up, [d] along, from its bottom ([y0]) up,
  /// middle ([x], [z]).
  void box(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y0,
    double z, {
    String? tex,
    TexMap? map,
    bool lit = false,
  }) {
    final p = at(x, y0 + h / 2, z);
    k.box(
      w * s,
      h * s,
      d * s,
      c,
      p.x,
      p.y,
      p.z,
      turnY: turn,
      group: group,
      tex: tex,
      map: map,
      lit: lit,
    );
  }

  void mesh(
    Mesh m,
    int c,
    double x,
    double y,
    double z, {
    double extra = 0,
    String? tex,
    TexMap? map,
    bool lit = false,
  }) {
    final p = at(x, y, z);
    _part(
      k,
      m,
      c,
      Matrix4.compose(
        p,
        Quaternion.axisAngle(Vector3(0, 1, 0), turn + extra),
        Vector3.all(s),
      ),
      group: group,
      tex: tex,
      map: map,
      lit: lit,
    );
  }
}

// ================================================================ karts

/// A hover-kart's colours: its hull and seat shell, the stripe on the
/// shell, the band round the bumper ring.
class _KartLook {
  const _KartLook(this.hull, this.stripe, this.band);
  final int hull, stripe, band;
}

/// A hover-kart (1.48 m round, 1.20 m to the top of its seat): a rubber
/// bumper ring with a coloured band, a hull deck inside it, a tall
/// swan-neck seat shell (stepped up to its rounded top) with a dark
/// cushion and seat, side wings with the stripe, two levers with ribbed
/// knobs (`leverL`, `leverR`: a game tilts them). The whole kart (`hull`)
/// bobs a little on its air while running.
void _kart(ShapeKit k, _KartLook c) {
  const g = 'hull';
  k.movable(g, Movable(Vector3.zero(), bob: 0.012, rate: 2.2));
  _part(
    k,
    kgLoft(const [
      KgRing(0.025, 0.60, 0.60),
      KgRing(0.08, 0.70, 0.70),
      KgRing(0.16, 0.74, 0.74),
      KgRing(0.26, 0.72, 0.72),
      KgRing(0.32, 0.64, 0.64),
      KgRing(0.34, 0.585, 0.585),
    ], 20),
    _rubber,
    Matrix4.identity(),
    group: g,
    tex: 'worn',
  );
  _part(
    k,
    kgLoft(const [KgRing(0.17, 0.75, 0.75), KgRing(0.225, 0.75, 0.75)], 20),
    c.band,
    Matrix4.identity(),
    group: g,
  );
  kgDrum(
    k,
    0.57,
    0.22,
    0.36,
    c.hull,
    sides: 20,
    group: g,
    tex: 'worn',
    map: _worn,
  );
  final f = _Frame(k, Vector3.zero(), 0, group: g);
  // The seat shell, stepped up to its rounded top.
  for (final (w, y0, h, d, z) in const [
    (0.60, 0.36, 0.30, 0.14, -0.40),
    (0.54, 0.66, 0.25, 0.14, -0.42),
    (0.44, 0.91, 0.18, 0.13, -0.44),
    (0.30, 1.09, 0.11, 0.12, -0.45),
  ]) {
    f.box(w, h, d, c.hull, 0, y0, z, tex: 'worn', map: kgGrain);
  }
  for (final s in [-1.0, 1.0]) {
    f.box(
      0.07,
      0.22,
      0.40,
      c.hull,
      s * 0.30,
      0.36,
      -0.18,
      tex: 'worn',
      map: kgGrain,
    );
    // The stripe: along the wing, and two swoops up the shell's side.
    f.box(0.008, 0.03, 0.36, c.stripe, s * 0.339, 0.50, -0.18);
    for (final (y, tilt) in const [(0.74, 0.55), (0.83, 0.75)]) {
      k.box(
        0.008,
        0.026,
        0.16,
        c.stripe,
        s * 0.282,
        y,
        -0.42,
        turnX: tilt,
        group: g,
      );
    }
  }
  // Cushion and seat (dark).
  f.box(0.50, 0.09, 0.38, _ink, 0, 0.36, -0.14, tex: 'worn', map: kgGrain);
  f.box(0.42, 0.55, 0.045, _ink, 0, 0.45, -0.3125, tex: 'worn', map: kgGrain);
  // Levers on their blocks.
  for (final (s, name) in const [(-1.0, 'leverL'), (1.0, 'leverR')]) {
    f.box(
      0.10,
      0.12,
      0.16,
      c.hull,
      s * 0.30,
      0.36,
      0.16,
      tex: 'worn',
      map: kgGrain,
    );
    f.box(0.05, 0.02, 0.008, _ink, s * 0.30, 0.40, 0.244);
    k.movable(
      name,
      Movable(Vector3(s * 0.30, 0.48, 0.16), axis: Vector3(1, 0, 0), parent: g),
    );
    final l = _Frame(k, Vector3.zero(), 0, group: name);
    l.box(0.022, 0.20, 0.022, _chrome, s * 0.30, 0.48, 0.16);
    var y = 0.68;
    for (final (w, h) in const [
      (0.056, 0.03),
      (0.046, 0.015),
      (0.056, 0.03),
      (0.046, 0.015),
      (0.05, 0.03),
    ]) {
      l.box(w, h, w, _ink, s * 0.30, y, 0.16);
      y += h;
    }
  }
}

const _kartLooks = <(String, String, _KartLook)>[
  ('Cream', 'cream', _KartLook(0xFFEDE2C4, 0xFFE07A2A, 0xFF3A6EC8)),
  ('Mint', 'mint', _KartLook(0xFF9ED8C0, 0xFFFF5AA8, 0xFF8C5CE8)),
  ('Mustard', 'mustard', _KartLook(0xFFE0A830, 0xFF8A2A3A, 0xFF2EA8B0)),
  ('Pink', 'pink', _KartLook(0xFFF0A8C0, 0xFF38D8F0, 0xFFFFD84A)),
];

/// A piece of the kart rink's floor (3 m square, 2 cm): polished
/// slate-teal (it lies under things like a rug).
void _rinkFloor(ShapeKit k) => k.box(
  2.98,
  0.02,
  2.98,
  _white,
  0,
  0.01,
  0,
  tex: 'rd_rink',
  map: const TexMap(1.6, 1.6),
);

/// A length of the rink's bumper wall (3 m): a dark foot, a padded
/// rubber rail with a yellow band, a teal cap.
void _rinkWall(ShapeKit k, {double l = 3.0}) {
  k.box(l, 0.06, 0.40, _dark, 0, 0.03, 0);
  k.box(l, 0.22, 0.30, _rubber, 0, 0.17, 0, tex: 'worn', map: kgGrain);
  k.box(l, 0.05, 0.31, 0xFFFFD84A, 0, 0.17, 0);
  k.box(l, 0.04, 0.26, rideTeal, 0, 0.30, 0);
}

/// A corner post of the rink's wall: the wall's layers round a post with
/// a ball on top.
void _rinkCorner(ShapeKit k) {
  k.box(0.50, 0.06, 0.50, _dark, 0, 0.03, 0);
  k.box(0.40, 0.26, 0.40, _rubber, 0, 0.19, 0, tex: 'worn', map: kgGrain);
  k.box(0.41, 0.05, 0.41, 0xFFFFD84A, 0, 0.17, 0);
  k.box(0.30, 0.04, 0.30, rideTeal, 0, 0.34, 0);
  k.mesh(
    kgLoft(
      const [
        KgRing(0.36, 0.05, 0.05),
        KgRing(0.40, 0.09, 0.09),
        KgRing(0.46, 0.09, 0.09),
        KgRing(0.50, 0.05, 0.05),
      ],
      8,
      apexY: 0.51,
    ),
    0xFFFFD84A,
  );
}

// ================================================================= semi

/// The kiddie semi (1.22 × 2.46 m, 1.62 m to its stacks), its front +z:
/// a mustard cab and hood, a chrome grille and bumper with a plate, lit
/// headlights and amber markers, roof markers, mirrors, chrome stacks,
/// steps; behind the cab a footwell with a brown bench (two kids) and
/// grab rails; two axles turning (`axleF`, `axleR`). Its tyres stand on
/// the guide lane's floor (2 cm up).
void _semi(ShapeKit k) {
  const mustard = 0xFFE0A030, mustardDark = 0xFFB87C20;
  const glass = 0xFF3A4A66, amber = 0xFFFFB02A, lamp = 0xFFFFF0C0;
  const base = 0.02, r = 0.20, ay = base + r;
  final f = _Frame(k, Vector3.zero(), 0);
  // Chassis rails, axle bars, steps.
  for (final s in [-1.0, 1.0]) {
    f.box(0.10, 0.14, 2.40, _dark, s * 0.30, 0.30, 0);
    f.box(0.17, 0.10, 0.30, _chrome, s * 0.435, 0.32, 0.10);
  }
  for (final z in [0.62, -0.70]) {
    f.box(0.78, 0.06, 0.06, _dark, 0, ay - 0.03, z);
  }
  // Cab, hood, fenders.
  f.box(1.04, 0.86, 0.75, mustard, 0, 0.44, 0.475, tex: 'worn', map: kgGrain);
  f.box(0.84, 0.40, 0.36, mustard, 0, 0.48, 1.03, tex: 'worn', map: kgGrain);
  for (final s in [-1.0, 1.0]) {
    f.box(0.20, 0.06, 0.52, mustardDark, s * 0.48, 0.48, 0.62);
    for (final z in [0.34, 0.90]) {
      f.box(0.20, 0.14, 0.04, mustardDark, s * 0.48, 0.40, z);
    }
    // A stripe down the cab's side.
    f.box(0.008, 0.05, 0.75, 0xFFE05A2A, s * 0.524, 0.86, 0.475);
  }
  // Grille, bumper, plate, lights.
  f.box(
    0.50,
    0.40,
    0.012,
    _white,
    0,
    0.48,
    1.216,
    tex: 'rd_grille',
    map: _face(0.50, 0.40),
  );
  f.box(1.12, 0.12, 0.10, _chrome, 0, 0.30, 1.25);
  f.box(
    0.20,
    0.08,
    0.01,
    _white,
    0,
    0.32,
    1.305,
    tex: 'rd_plate',
    map: _face(0.20, 0.08),
  );
  for (final s in [-1.0, 1.0]) {
    f.box(0.12, 0.12, 0.02, lamp, s * 0.33, 0.64, 1.22, lit: true);
    f.box(0.08, 0.05, 0.02, amber, s * 0.33, 0.52, 1.22, lit: true);
  }
  for (final x in [-0.30, -0.10, 0.10, 0.30]) {
    f.box(0.07, 0.04, 0.06, amber, x, 1.30, 0.80, lit: true);
  }
  // Glass.
  f.box(0.86, 0.32, 0.012, glass, 0, 0.94, 0.856);
  for (final s in [-1.0, 1.0]) {
    f.box(0.012, 0.30, 0.40, glass, s * 0.526, 0.94, 0.52);
    // Mirror on its arm.
    f.box(0.12, 0.02, 0.02, _chrome, s * 0.58, 1.11, 0.80);
    f.box(0.04, 0.16, 0.07, _chrome, s * 0.66, 1.04, 0.80);
    // Stack beside the cab on two brackets.
    kgDrum(k, 0.045, 0.55, 1.62, _chrome, x: s * 0.585, z: 0.30);
    for (final y in [0.80, 1.20]) {
      f.box(0.018, 0.03, 0.03, _chrome, s * 0.529, y, 0.30);
    }
  }
  // The footwell behind the cab: deck, walls, bench, rails.
  f.box(1.04, 0.06, 1.28, _steel, 0, 0.44, -0.56, tex: 'worn', map: kgGrain);
  for (final s in [-1.0, 1.0]) {
    f.box(
      0.06,
      0.30,
      1.28,
      mustard,
      s * 0.49,
      0.50,
      -0.56,
      tex: 'worn',
      map: kgGrain,
    );
    for (final z in [-0.20, -1.05]) {
      f.box(0.03, 0.12, 0.03, _chrome, s * 0.49, 0.80, z);
    }
    f.box(0.03, 0.03, 0.88, _chrome, s * 0.49, 0.92, -0.625);
  }
  f.box(1.04, 0.30, 0.06, mustard, 0, 0.50, -1.17, tex: 'worn', map: kgGrain);
  f.box(0.80, 0.21, 0.36, _dark, 0, 0.50, -0.70);
  f.box(0.86, 0.10, 0.40, _brown, 0, 0.71, -0.70, tex: 'worn', map: kgGrain);
  f.box(0.86, 0.36, 0.10, _brown, 0, 0.81, -0.95, tex: 'worn', map: kgGrain);
  f.box(0.70, 0.03, 0.03, _chrome, 0, 1.00, 0.085);
  // Axles.
  for (final (name, z) in const [('axleF', 0.62), ('axleR', -0.70)]) {
    k.movable(
      name,
      Movable(Vector3(0, ay, z), axis: Vector3(1, 0, 0), rpm: 57.3),
    );
    for (final s in [-1.0, 1.0]) {
      _wheel(k, name, s * 0.48, ay, z, r, 0.16, _chrome);
    }
  }
}

// =========================================================== track pieces

const _railTop = 0.11, _gauge = 0.60, _laneTop = 0.02;

/// A piece of the mini train's track along [stations]: a gravel bed,
/// wooden ties across it every [tie] metres (each turned to the track),
/// two steel rails 0.60 m apart.
void _rails(
  ShapeKit k,
  List<(Vector3, Vector3)> stations,
  List<(Vector3, double)> ties,
) {
  _part(
    k,
    _sweep(const [
      (-0.48, 0),
      (-0.42, 0.02),
      (0.42, 0.02),
      (0.48, 0),
    ], stations),
    0xFF8A8078,
    Matrix4.identity(),
  );
  for (final (p, turn) in ties) {
    k.box(
      0.86,
      0.04,
      0.12,
      _wood,
      p.x,
      0.04,
      p.z,
      turnY: turn,
      tex: 'wood',
      map: kgGrain,
    );
  }
  for (final s in [-_gauge / 2, _gauge / 2]) {
    _part(
      k,
      _sweep(
        [
          (s - 0.02, 0.06),
          (s - 0.02, _railTop),
          (s + 0.02, _railTop),
          (s + 0.02, 0.06),
        ],
        stations,
        caps: true,
      ),
      0xFFA0A6B0,
      Matrix4.identity(),
    );
  }
}

/// A straight piece of track: 2 m along z.
void _trackStraight(ShapeKit k) {
  _rails(k, _line(Vector3(0, 0, -1), Vector3(0, 0, 1)), [
    for (var i = 0; i < 5; i++) (Vector3(0, 0, -0.8 + i * 0.4), 0.0),
  ]);
}

/// A quarter-turn piece of track (3 m square, the centreline 2.5 m
/// round): in at the front edge 0.5 m from the left, out at the right
/// edge 0.5 m from the back.
void _trackCurve(ShapeKit k) {
  const r = 2.5, c = 1.5;
  _rails(k, _arc(c, c, r, 12), [
    for (var i = 0; i < 10; i++)
      () {
        final t = (i + 0.5) * math.pi / 2 / 10;
        return (
          Vector3(c - r * math.cos(t), 0, c - r * math.sin(t)),
          math.pi - t,
        );
      }(),
  ]);
}

List<(double, double, double)> _pathOf(List<(Vector3, Vector3)> st, double y) =>
    [for (final (p, _) in st) (p.x, y, p.z)];

/// A piece of the semi's guide lane along [stations] (1.5 m wide): the
/// lane's concrete floor 1.2 m wide with a dark guide slot down its
/// middle (steel lips), low banked walls either side with a mustard top.
void _lane(ShapeKit k, List<(Vector3, Vector3)> stations) {
  _part(
    k,
    _sweep(
      const [(-0.60, _laneTop), (-0.05, _laneTop)],
      stations,
      mu: 0.8,
      mv: 0.8,
    ),
    _white,
    Matrix4.identity(),
    tex: 'rd_lane',
  );
  _part(
    k,
    _sweep(
      const [(0.05, _laneTop), (0.60, _laneTop)],
      stations,
      mu: 0.8,
      mv: 0.8,
    ),
    _white,
    Matrix4.identity(),
    tex: 'rd_lane',
  );
  _part(
    k,
    _sweep(const [(-0.05, 0.004), (0.05, 0.004)], stations),
    _ink,
    Matrix4.identity(),
  );
  for (final s in [-1.0, 1.0]) {
    // (A steel lip each side of the slot, its inner face down to the
    // slot's floor.)
    _part(
      k,
      _sweep([
        (s * 0.05 - 0.012, s < 0 ? _laneTop : 0.004),
        (s * 0.05 - 0.012, _laneTop + 0.008),
        (s * 0.05 + 0.012, _laneTop + 0.008),
        (s * 0.05 + 0.012, s < 0 ? 0.004 : _laneTop),
      ], stations),
      _steel,
      Matrix4.identity(),
    );
    final pts = s < 0
        ? const [(-0.75, 0.0), (-0.75, 0.15), (-0.69, 0.17), (-0.60, _laneTop)]
        : const [(0.60, _laneTop), (0.69, 0.17), (0.75, 0.15), (0.75, 0.0)];
    _part(
      k,
      _sweep(s < 0 ? pts.sublist(2) : pts.sublist(0, 2), stations),
      0xFFB4B0A8,
      Matrix4.identity(),
      tex: 'worn',
    );
    _part(
      k,
      _sweep(s < 0 ? pts.sublist(0, 2) : pts.sublist(2), stations),
      0xFFB4B0A8,
      Matrix4.identity(),
      tex: 'worn',
    );
    _part(
      k,
      _sweep(s < 0 ? pts.sublist(1, 3) : pts.sublist(1, 3), stations),
      0xFFE0A030,
      Matrix4.identity(),
    );
  }
}

// ================================================================ train

/// The mini train's engine (0.96 × 2.20 m, 1.48 m), its front +z: a red
/// frame with brass rivets on three axles (`axle0`-`axle2`, turning), a
/// blue boiler with brass bands, a smokebox with a lit headlamp, a red
/// and gold flared funnel, a blue steam dome and a brass bell sitting on
/// the boiler's curve, a slatted cowcatcher, a blue cab with gold arches
/// under a stepped yellow canopy, the driver's seat, a coupler.
void _engine(ShapeKit k) {
  const blue = rideBlue, red = rideRed;
  const by = 0.855, br = 0.27;
  final f = _Frame(k, Vector3.zero(), 0);
  final along = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);
  Matrix4 onZ(double z) =>
      Matrix4.compose(Vector3(0, by, z), along, Vector3.all(1));
  // Frame and cowcatcher.
  f.box(
    0.90,
    0.14,
    2.04,
    _white,
    0,
    0.44,
    0,
    tex: 'rd_frame',
    map: const TexMap(0.8, 0.2, v0: 0.07),
  );
  _part(
    k,
    _sweep(
      const [(-1.02, 0.16), (-1.22, 0.16), (-1.02, 0.52)],
      _line(Vector3(-0.40, 0, 0), Vector3(0.40, 0, 0)),
      closed: true,
      caps: true,
      mu: 0.4,
      mv: 0.4,
    ),
    _white,
    Matrix4.identity(),
    tex: 'rd_pilot',
  );
  // Boiler (open at both ends: the smokebox and the cab close it).
  _part(
    k,
    kgLoft(const [KgRing(-0.475, br, br), KgRing(0.475, br, br)], 12),
    blue,
    Matrix4.compose(Vector3(0, by, 0.325), along, Vector3.all(1)),
    tex: 'worn',
  );
  for (final z in [-0.08, 0.10, 0.50]) {
    _band(k, br + 0.014, -0.025, 0.025, rideGold, sides: 12, xf: onZ(z));
  }
  // Smokebox, its front ring, the headlamp.
  _drum(k, 0.29, 0.20, 0xFF4A4656, onZ(0.88), sides: 12, bottom: false);
  _band(k, 0.304, -0.01, 0.01, rideGold, sides: 12, xf: onZ(0.97));
  f.box(0.18, 0.18, 0.10, _brass, 0, 0.69, 1.031);
  f.box(0.12, 0.12, 0.012, 0xFFFFE08A, 0, 0.72, 1.087, lit: true);
  // Funnel, dome, bell: their bases follow the boiler's curve.
  KgRing saddle(double r, double cz) => KgRing(0, r, r, cz: cz);
  Mesh onBoiler(double cz, double r0, List<KgRing> up, double? apex) {
    final b = MeshBuilder();
    final rings = [saddle(r0, cz), ...up];
    const sides = 10;
    for (var ri = 0; ri + 1 < rings.length; ri++) {
      for (var j = 0; j < sides; j++) {
        final t0 = j * 2 * math.pi / sides, t1 = (j + 1) * 2 * math.pi / sides;
        Vector3 pt(int i, double t) {
          final p = rings[i].at(t);
          if (i == 0) {
            final top = by + math.sqrt(math.max(0, br * br - p.x * p.x));
            // (The smokebox is wider: a base over it sits on it.)
            final onBox = cz > 0.78;
            final r = onBox ? 0.29 : br;
            final y = by + math.sqrt(math.max(0, r * r - p.x * p.x)) - 0.002;
            return Vector3(p.x, onBox ? y : math.min(top, y), p.z);
          }
          return p;
        }

        final a = pt(ri, t0),
            c = pt(ri, t1),
            d = pt(ri + 1, t1),
            e = pt(ri + 1, t0);
        for (final (x, y, z) in [(a, c, d), (a, d, e)]) {
          final n = (y - x).cross(z - x);
          if (n.length < 1e-10) continue;
          n.normalize();
          final i = b.vertex(x.x, x.y, x.z, n.x, n.y, n.z, 0, 0);
          b.vertex(y.x, y.y, y.z, n.x, n.y, n.z, 1, 0);
          b.vertex(z.x, z.y, z.z, n.x, n.y, n.z, 1, 1);
          b.triangle(i, i + 1, i + 2);
        }
      }
    }
    if (apex != null) {
      final top = rings.last;
      final c = Vector3(top.cx, apex, top.cz);
      for (var j = 0; j < sides; j++) {
        final a = top.at(j * 2 * math.pi / sides);
        final d = top.at((j + 1) * 2 * math.pi / sides);
        final n = (a - c).cross(d - c)..normalize();
        final i = b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, 0, 0);
        b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, 0, 0);
        b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, 0, 0);
        b.triangle(i, i + 1, i + 2);
      }
    }
    return b.build();
  }

  k.mesh(
    onBoiler(0.86, 0.085, const [KgRing(1.24, 0.075, 0.075, cz: 0.86)], null),
    0xFF4A4656,
  );
  k.mesh(
    kgLoft(const [
      KgRing(1.24, 0.075, 0.075, cz: 0.86),
      KgRing(1.33, 0.15, 0.15, cz: 0.86),
      KgRing(1.385, 0.155, 0.155, cz: 0.86),
    ], 10),
    red,
  );
  k.mesh(
    kgLoft(const [
      KgRing(1.385, 0.155, 0.155, cz: 0.86),
      KgRing(1.42, 0.12, 0.12, cz: 0.86),
    ], 10),
    rideGold,
  );
  k.mesh(
    kgLoft(const [KgRing(1.40, 0.12, 0.12, cz: 0.86)], 10, apexY: 1.40),
    _ink,
  );
  k.mesh(
    onBoiler(0.30, 0.12, const [KgRing(1.16, 0.12, 0.12, cz: 0.30)], null),
    rideGold,
  );
  k.mesh(
    kgLoft(
      const [
        KgRing(1.16, 0.12, 0.12, cz: 0.30),
        KgRing(1.22, 0.105, 0.105, cz: 0.30),
        KgRing(1.27, 0.08, 0.08, cz: 0.30),
        KgRing(1.30, 0.04, 0.04, cz: 0.30),
      ],
      10,
      apexY: 1.31,
    ),
    blue,
  );
  // The bell in its yoke.
  for (final s in [-1.0, 1.0]) {
    f.box(0.02, 0.155, 0.02, _brass, s * 0.075, 1.116, 0.60);
  }
  f.box(0.17, 0.02, 0.02, _brass, 0, 1.271, 0.60);
  k.mesh(
    kgLoft(
      const [
        KgRing(1.15, 0.06, 0.06, cz: 0.60),
        KgRing(1.17, 0.055, 0.055, cz: 0.60),
        KgRing(1.23, 0.04, 0.04, cz: 0.60),
        KgRing(1.26, 0.02, 0.02, cz: 0.60),
      ],
      8,
      apexY: 1.271,
    ),
    _brass,
  );
  // The cab: walls, posts, arches, canopy, seat.
  f.box(0.90, 0.55, 0.06, blue, 0, 0.58, -0.18, tex: 'worn', map: kgGrain);
  for (final s in [-1.0, 1.0]) {
    f.box(
      0.06,
      0.37,
      0.75,
      blue,
      s * 0.42,
      0.58,
      -0.585,
      tex: 'worn',
      map: kgGrain,
    );
    for (final z in [-0.99, -0.60, -0.18]) {
      f.box(0.06, 0.42, 0.06, blue, s * 0.42, 0.95, z);
    }
    for (final z in [-0.795, -0.39]) {
      f.mesh(
        kgCutout(roomTexture('rd_arch')!, 0.33, 0.42),
        _white,
        s * 0.456,
        0.95,
        z,
        extra: s * math.pi / 2,
        tex: 'rd_arch',
        map: _worn,
      );
    }
  }
  f.box(0.90, 0.37, 0.06, blue, 0, 0.58, -0.99, tex: 'worn', map: kgGrain);
  f.mesh(
    kgCutout(roomTexture('rd_arch')!, 0.78, 0.24),
    _white,
    0,
    1.13,
    -0.144,
    tex: 'rd_arch',
    map: _worn,
  );
  f.box(
    1.02,
    0.05,
    0.98,
    0xFFFFD84A,
    0,
    1.37,
    -0.58,
    tex: 'worn',
    map: kgGrain,
  );
  f.box(
    0.70,
    0.04,
    0.98,
    0xFFFFD84A,
    0,
    1.42,
    -0.58,
    tex: 'worn',
    map: kgGrain,
  );
  f.box(0.36, 0.02, 0.98, 0xFFFFD84A, 0, 1.46, -0.58);
  f.box(0.50, 0.20, 0.26, _dark, 0, 0.58, -0.78);
  f.box(0.54, 0.08, 0.30, _brown, 0, 0.78, -0.78, tex: 'worn', map: kgGrain);
  f.box(0.10, 0.08, 0.20, _ink, 0, 0.44, -1.12);
  // Three axles.
  for (final (i, z) in const [0.60, 0.05, -0.55].indexed) {
    final name = 'axle$i';
    k.movable(
      name,
      Movable(Vector3(0, 0.26, z), axis: Vector3(1, 0, 0), rpm: 63.7),
    );
    for (final s in [-1.0, 1.0]) {
      _wheel(k, name, s * _gauge / 2, 0.26, z, 0.15, 0.07, red);
    }
  }
}

/// A teal train car (0.92 × 1.96 m, open top): a red underframe on two
/// axles (`axleF`, `axleR`), a green tub with the scalloped teal band and
/// red star medallions painted on its sides and ends, a cream top rail
/// with a raised bar on posts, two maroon benches for two kids each,
/// couplers.
void _car(ShapeKit k) {
  const green = rideGreen, maroon = 0xFF8A2A3A, cream = rideCream;
  final f = _Frame(k, Vector3.zero(), 0);
  f.box(0.80, 0.10, 1.80, rideRed, 0, 0.33, 0, tex: 'worn', map: kgGrain);
  f.box(0.84, 0.04, 1.80, _dark, 0, 0.43, 0);
  for (final s in [-1.0, 1.0]) {
    f.box(0.05, 0.40, 1.84, green, s * 0.415, 0.43, 0);
    f.box(
      0.012,
      0.40,
      1.84,
      _white,
      s * 0.446,
      0.43,
      0,
      tex: 'rd_car_side',
      map: _face(1.84, 0.40),
    );
    f.box(0.04, 0.04, 1.84, cream, s * 0.415, 0.83, 0);
    for (final z in [-0.85, 0.0, 0.85]) {
      f.box(0.03, 0.14, 0.03, cream, s * 0.415, 0.87, z);
    }
    f.box(0.03, 0.03, 1.73, cream, s * 0.415, 1.01, 0);
    f.box(0.78, 0.40, 0.05, green, 0, 0.43, s * 0.895);
    f.box(
      0.88,
      0.40,
      0.012,
      _white,
      0,
      0.43,
      s * 0.926,
      tex: 'rd_car_end',
      map: _face(0.88, 0.40),
    );
    f.box(0.86, 0.04, 0.04, cream, 0, 0.83, s * 0.895);
    f.box(0.06, 0.06, 0.10, _ink, 0, 0.35, s * 0.95);
    // Bogie bolsters with their axle bars.
    f.box(0.44, 0.12, 0.10, _dark, 0, 0.21, s * 0.62);
    f.box(0.52, 0.03, 0.03, _dark, 0, 0.195, s * 0.62);
  }
  for (final z in [0.30, -0.50]) {
    f.box(0.70, 0.24, 0.26, rideRedDark, 0, 0.47, z);
    f.box(0.74, 0.07, 0.30, maroon, 0, 0.71, z, tex: 'worn', map: kgGrain);
    f.box(
      0.74,
      0.30,
      0.06,
      maroon,
      0,
      0.78,
      z - 0.18,
      tex: 'worn',
      map: kgGrain,
    );
  }
  for (final (name, z) in const [('axleF', 0.62), ('axleR', -0.62)]) {
    k.movable(
      name,
      Movable(Vector3(0, 0.21, z), axis: Vector3(1, 0, 0), rpm: 95.5),
    );
    for (final s in [-1.0, 1.0]) {
      _wheel(k, name, s * _gauge / 2, 0.21, z, 0.10, 0.06, rideRed);
    }
  }
}

// ============================================================== biplanes

const _planes = 6, _planeR = 3.40, _hubY = 4.10, _socketY = 1.70;

/// The biplane ride's arm bulbs: eight a string on each arm, on four
/// circuits, playing the patterns in turn (RideLights).
const _armLights = RideLights(strings: _planes, bulbs: 8, seed: 1990);

/// Body A of the biplane ride's planes in [f] (its socket under it at
/// the frame's origin, its nose +z), in colourway [n] - 1 (planeLooks):
/// a boxy fuselage tapering to the tail, an open cockpit with a brown
/// coaming and seat back, its racing number [n] on both sides, a
/// cowling, two striped wings on struts, a fin with a bolt, a
/// stabiliser, the yoke it hangs from; its propeller (`prop<i>`) on the
/// nose. (Colourway 0 is the red plane as it always was.)
void _plane(ShapeKit k, _Frame f, int i, int n) {
  final l = planeLooks[n - 1];
  final red = l.main, cream = l.cowl;
  final wingTex = n == 1 ? 'rd_wing' : 'rd_wing_${l.id}';
  final tailTex = n == 1 ? 'rd_tail' : 'rd_tail_${l.id}';
  f.box(0.20, 0.10, 0.30, _dark, 0, 0, 0.15);
  f.box(0.60, 0.46, 1.10, red, 0, 0.10, 0.15, tex: 'worn', map: kgGrain);
  f.box(0.40, 0.34, 0.45, red, 0, 0.20, -0.625, tex: 'worn', map: kgGrain);
  f.box(0.24, 0.22, 0.25, red, 0, 0.29, -0.975, tex: 'worn', map: kgGrain);
  // The cockpit: its floor showing through a coaming, the seat back.
  f.box(0.38, 0.012, 0.41, _ink, 0, 0.56, 0.175);
  for (final s in [-1.0, 1.0]) {
    f.box(0.05, 0.05, 0.51, _brown, s * 0.215, 0.56, 0.175);
    f.box(0.38, 0.05, 0.05, _brown, 0, 0.56, 0.175 + s * 0.23);
  }
  f.box(0.36, 0.26, 0.08, _brown, 0, 0.572, 0.02, tex: 'worn', map: kgGrain);
  // Its number on both sides.
  for (final s in [-1.0, 1.0]) {
    f.mesh(
      kgCutout(roomTexture('rd_plane_$n')!, 0.90, 0.36),
      _white,
      s * 0.306,
      0.19,
      0.15,
      extra: s * math.pi / 2,
      tex: 'rd_plane_$n',
      map: _worn,
    );
  }
  // Cowling (its engine face dark).
  final along = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);
  final cowl = f.at(0, 0.33, 0.81);
  _drum(
    k,
    0.30,
    0.22,
    cream,
    Matrix4.compose(
      cowl,
      Quaternion.axisAngle(_up, f.turn) * along,
      Vector3.all(1),
    ),
    sides: 8,
    phase: math.pi / 8,
    group: f.group,
    bottom: false,
    tex: 'worn',
  );
  f.box(0.30, 0.30, 0.01, 0xFF5A3A2A, 0, 0.18, 0.925);
  // Wings, struts, tail.
  const wing = TexMap(0.8, 0.4);
  f.box(2.94, 0.06, 0.55, _white, 0, 0.98, 0.20, tex: wingTex, map: wing);
  f.box(2.70, 0.06, 0.50, _white, 0, 0.12, 0.25, tex: wingTex, map: wing);
  for (final s in [-1.0, 1.0]) {
    for (final z in [0.05, 0.40]) {
      f.box(0.04, 0.80, 0.04, _ink, s * 1.0, 0.18, z);
    }
    f.box(0.04, 0.42, 0.04, _ink, s * 0.27, 0.56, 0.40);
  }
  f.box(
    0.04,
    0.39,
    0.30,
    red,
    0,
    0.51,
    -0.97,
    tex: tailTex,
    map: _face(0.30, 0.39),
  );
  f.box(0.90, 0.03, 0.28, _white, 0, 0.40, -0.98, tex: wingTex, map: wing);
  f.box(0.30, 0.08, 0.12, _dark, 0, 1.04, 0.20);
  // The propeller: a spinner on two blades with red tips.
  final prop = 'prop$i';
  final nose = f.at(0, 0.33, 0.95);
  final fwd = f.at(0, 0, 1) - f.at(0, 0, 0);
  k.movable(
    prop,
    Movable(nose, axis: fwd..normalize(), rpm: 90, parent: f.group),
  );
  _propeller(k, f, prop, 0.33, 0.955, rideCream, red);
}

/// A plane's propeller in [f] (part [prop]): two blades of [blade] with
/// [tip] tips at height [y], [z] along, a chrome spinner on them.
void _propeller(
  ShapeKit k,
  _Frame f,
  String prop,
  double y,
  double z,
  int blade,
  int tip,
) {
  final along = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);
  final p = _Frame(k, f.o, f.turn, group: prop);
  p.box(0.09, 1.20, 0.025, blade, 0, y - 0.60, z);
  for (final s in [-1.0, 1.0]) {
    p.box(0.095, 0.10, 0.03, tip, 0, y + s * 0.55 - 0.05, z);
  }
  // (The spinner's loft points up its own y: turned onto the nose.)
  _part(
    k,
    kgLoft(
      const [KgRing(0, 0.09, 0.09), KgRing(0.04, 0.085, 0.085)],
      8,
      apexY: 0.15,
    ),
    _chrome,
    Matrix4.compose(
      f.at(0, y, z + 0.013),
      Quaternion.axisAngle(_up, f.turn) * along,
      Vector3.all(1),
    ),
    group: prop,
  );
}

/// [rings] lofted along [f]'s +z (each ring's y is its distance along),
/// centred at height [y].
void _noseLoft(
  ShapeKit k,
  _Frame f,
  List<KgRing> rings,
  double y,
  int c, {
  double? apex,
  String? tex,
}) {
  final along = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);
  _part(
    k,
    kgLoft(rings, 8, phase: math.pi / 8, apexY: apex),
    c,
    Matrix4.compose(
      f.at(0, y, 0),
      Quaternion.axisAngle(_up, f.turn) * along,
      Vector3.all(1),
    ),
    group: f.group,
    tex: tex,
  );
}

/// Where body B's two cockpits are along it (front, back).
const _cockpitsB = [-0.23, -0.75];

/// Body B of the biplane ride's planes in [f] (as [_plane]), in
/// colourway [l]: a two-tone fuselage (its second colour on top, its
/// paint below, a trim pinstripe between), a round nose with a chrome
/// cowl ring round a dark engine face, two tandem open cockpits with
/// ribbed seat backs, upper and lower wings on chrome interplane and cabane
/// struts, a fin with a plain ring and small tailplanes, a chrome grab
/// bar on each side, a short post under its belly, the yoke it hangs
/// from; its propeller (`prop<i>`) in front of the cowl ring.
void _planeB(ShapeKit k, _Frame f, int i, PlaneLook l) {
  final main = l.main, top = l.second;
  const seat = 0xFF3A3642;
  // Post under the belly.
  f.box(0.20, 0.05, 0.24, _dark, 0, 0, 0);
  f.box(0.10, 0.12, 0.10, _steel, 0, 0.04, 0);
  // Fuselage: paint below, the second colour on top, the pinstripe a
  // thin belt between them (a centimetre proud all round: a block
  // between blocks, never a layer on one).
  f.box(0.62, 0.245, 1.35, main, 0, 0.14, -0.375, tex: 'worn', map: kgGrain);
  f.box(0.64, 0.04, 1.33, l.trim, 0, 0.38, -0.375);
  f.box(0.58, 0.205, 1.35, top, 0, 0.415, -0.375, tex: 'worn', map: kgGrain);
  // Tail cone in two tones, its belt, the tail end.
  f.box(0.44, 0.165, 0.52, main, 0, 0.22, -1.29, tex: 'worn', map: kgGrain);
  f.box(0.46, 0.04, 0.52, l.trim, 0, 0.38, -1.29);
  f.box(0.40, 0.155, 0.52, top, 0, 0.415, -1.27, tex: 'worn', map: kgGrain);
  f.box(0.26, 0.22, 0.34, main, 0, 0.30, -1.68, tex: 'worn', map: kgGrain);
  // Round nose, chrome cowl ring, dark engine face (each on the one
  // behind, never through it).
  _noseLoft(
    k,
    f,
    const [KgRing(0.30, 0.32, 0.25), KgRing(0.50, 0.26, 0.20)],
    0.38,
    top,
    apex: 0.50,
    tex: 'worn',
  );
  _noseLoft(
    k,
    f,
    const [KgRing(0.50, 0.27, 0.215), KgRing(0.57, 0.27, 0.215)],
    0.38,
    _chrome,
    apex: 0.57,
  );
  _noseLoft(
    k,
    f,
    const [KgRing(0.57, 0.19, 0.15), KgRing(0.585, 0.19, 0.15)],
    0.38,
    _ink,
    apex: 0.585,
  );
  // Two cockpits: floor, coaming, ribbed seat back.
  const ribs = TexMap(0.32, 0.32);
  for (final zc in _cockpitsB) {
    f.box(0.38, 0.012, 0.41, _ink, 0, 0.62, zc);
    for (final s in [-1.0, 1.0]) {
      f.box(0.05, 0.05, 0.51, main, s * 0.215, 0.62, zc);
      f.box(0.38, 0.05, 0.05, main, 0, 0.62, zc + s * 0.23);
    }
    f.box(
      0.34,
      0.26,
      0.07,
      seat,
      0,
      0.632,
      zc - 0.17,
      tex: 'rd_ribs',
      map: ribs,
    );
  }
  // Wings, cabane struts, N-struts, the yoke.
  f.box(2.80, 0.06, 0.48, main, 0, 0.98, 0.20, tex: 'worn', map: kgGrain);
  f.box(2.60, 0.06, 0.46, main, 0, 0.10, 0.22, tex: 'worn', map: kgGrain);
  // (Struts stand on the wing and fuselage tops and meet the upper
  // wing's underside, as body A's do: never through them.)
  for (final s in [-1.0, 1.0]) {
    for (final z in [0.08, 0.32]) {
      f.box(0.035, 0.36, 0.035, _chrome, s * 0.22, 0.62, z);
    }
    for (final z in [0.04, 0.36]) {
      f.box(0.035, 0.82, 0.035, _chrome, s * 1.0, 0.16, z);
    }
  }
  f.box(0.30, 0.08, 0.12, _dark, 0, 1.04, 0.20);
  // Fin with its ring, tailplanes.
  f.box(0.04, 0.42, 0.34, main, 0, 0.50, -1.71, tex: 'worn', map: kgGrain);
  for (final s in [-1.0, 1.0]) {
    f.mesh(
      kgCutout(roomTexture('rd_ring')!, 0.22, 0.22),
      l.trim,
      s * 0.028,
      0.62,
      -1.72,
      extra: s * math.pi / 2,
      tex: 'rd_ring',
      map: _worn,
    );
  }
  f.box(0.86, 0.03, 0.26, main, 0, 0.44, -1.72, tex: 'worn', map: kgGrain);
  // Grab bars: a rail on two stand-offs.
  for (final s in [-1.0, 1.0]) {
    for (final z in [-0.62, -0.30]) {
      f.box(0.08, 0.03, 0.03, _chrome, s * 0.345, 0.25, z);
    }
    f.box(0.025, 0.025, 0.40, _chrome, s * 0.375, 0.2525, -0.46);
  }
  // The propeller in front of the cowl ring.
  final prop = 'prop$i';
  final fwd = f.at(0, 0, 1) - f.at(0, 0, 0);
  k.movable(
    prop,
    Movable(
      f.at(0, 0.38, 0.615),
      axis: fwd..normalize(),
      rpm: 90,
      parent: f.group,
    ),
  );
  _propeller(k, f, prop, 0.38, 0.615, rideCream, main);
}

/// A plane on its own (body B if [b]) in colourway [look] (planeLooks),
/// as on the ride (its nose +z), for pictures.
void rideBiplane(ShapeKit k, {bool b = false, int look = 0}) {
  k.movable('plane0', Movable(Vector3.zero()));
  final f = _Frame(k, Vector3.zero(), 0, group: 'plane0');
  if (b) {
    _planeB(k, f, 0, planeLooks[look]);
  } else {
    _plane(k, f, 0, look + 1);
  }
}

/// The biplane ride (10.9 m round, 5.96 m to its vane): a lilac checkered
/// platform with a teal skirt of red lamps, a yellow ball-post railing
/// with cream pickets (a gap to get in at the front), a checkered base
/// under a two-stage lattice tower, a checkered cap with a weathervane
/// (its arrow `vane` swinging) and a little brass plane on top. The
/// blue hub with its ring wheel (`rotor`) turns round the tower; on it
/// six arms (`arm0`-`arm5`), a row of warm bulbs along each, rock up and
/// down out of step, each with a plane hanging from its tip
/// (`plane0`-`plane5`: plane `i` of body [bodies][i], `A` or `B`, in the
/// `i`th colourway) and its propeller spinning (`prop0`-`prop5`).
void _biplanes(ShapeKit k, String bodies) {
  const lilac = rideLilac, blue = 0xFF3A6EC8, yellow = 0xFFFFD84A;
  // Platform and skirt.
  _part(
    k,
    kgLoft(
      const [KgRing(0, 5.45, 5.45), KgRing(0.20, 5.45, 5.45)],
      24,
      apexY: 0.20,
      mu: 2.0,
      mv: 2.0,
    ),
    _white,
    Matrix4.identity(),
    tex: 'rd_plat',
  );
  _band(
    k,
    5.462,
    0.03,
    0.17,
    _white,
    sides: 24,
    tex: 'rd_skirt',
    uRepeat: 6,
    lit: true,
  );
  // Base and tower.
  _part(
    k,
    _cone(
      const [KgRing(0.20, 1.20, 1.20), KgRing(1.05, 0.95, 0.95)],
      8,
      phase: math.pi / 8,
      apexY: 1.05,
      uRepeat: 2,
      mv: 0.43,
    ),
    _white,
    Matrix4.identity(),
    tex: 'rd_checks',
  );
  void stage(double h, double y0, double y1, List<double> levels) {
    for (final sx in [-1.0, 1.0]) {
      for (final sz in [-1.0, 1.0]) {
        k.box(
          0.09,
          y1 - y0,
          0.09,
          lilac,
          sx * h,
          (y0 + y1) / 2,
          sz * h,
          tex: 'worn',
          map: kgGrain,
        );
      }
    }
    for (final y in levels) {
      for (final s in [-1.0, 1.0]) {
        k.box(0.05, 0.05, h * 2, lilac, s * h, y, 0);
        k.box(h * 2, 0.05, 0.05, lilac, 0, y, s * h);
      }
    }
    for (var l = 0; l + 1 < levels.length; l++) {
      final a = levels[l], b = levels[l + 1];
      for (final s in [-1.0, 1.0]) {
        for (final (j, off) in const [0.02, 0.055].indexed) {
          final o = h + 0.045 + off;
          final flip = j == 0 ? 1.0 : -1.0;
          kgRod(
            k,
            Vector3(s * o, a, -h * flip),
            Vector3(s * o, b, h * flip),
            0.03,
            rideLilacDark,
          );
          kgRod(
            k,
            Vector3(-h * flip, a, s * o),
            Vector3(h * flip, b, s * o),
            0.03,
            rideLilacDark,
            depth: 0.03,
          );
        }
      }
    }
  }

  stage(0.40, 1.05, 2.96, const [1.10, 2.0, 2.92]);
  k.box(0.98, 0.08, 0.98, lilac, 0, 3.0, 0);
  stage(0.26, 3.04, 4.40, const [3.09, 3.72, 4.36]);
  k.box(0.64, 0.06, 0.64, lilac, 0, 4.43, 0);
  _part(
    k,
    _cone(
      const [
        KgRing(4.46, 0.42, 0.42),
        KgRing(4.80, 0.40, 0.40),
        KgRing(5.00, 0.30, 0.30),
        KgRing(5.12, 0.12, 0.12),
      ],
      8,
      phase: math.pi / 8,
      apexY: 5.16,
      uRepeat: 1,
      mv: 0.25,
    ),
    _white,
    Matrix4.identity(),
    tex: 'rd_checks',
  );
  // Weathervane: mast, collar, the arrow swinging, the brass plane.
  k.box(0.03, 0.72, 0.03, _brass, 0, 5.52, 0);
  k.box(0.20, 0.03, 0.03, _brass, 0, 5.895, 0);
  k.box(0.04, 0.01, 0.22, _brass, 0.03, 5.915, 0);
  k.box(0.012, 0.05, 0.03, _brass, -0.09, 5.92, 0);
  k.movable(
    'vane',
    Movable(Vector3(0, 5.70, 0), axis: Vector3(0, 1, 0), rock: 0.7, rate: 0.07),
  );
  k.box(0.05, 0.04, 0.05, _brass, 0, 5.70, 0, group: 'vane');
  k.box(0.335, 0.02, 0.02, _brass, 0.1925, 5.70, 0, group: 'vane');
  k.box(0.335, 0.02, 0.02, _brass, -0.1925, 5.70, 0, group: 'vane');
  k.box(
    0.08,
    0.012,
    0.08,
    _brass,
    0.36 + 0.0566,
    5.70,
    0,
    turnY: math.pi / 4,
    group: 'vane',
  );
  k.box(0.14, 0.10, 0.008, _brass, -0.40, 5.70, 0, group: 'vane');
  // Railing.
  _railing(k, 5.30, 24, 0.20, yellow, rideCream);
  // The rotor: hub, ring wheel and spokes, turning.
  k.movable('rotor', Movable(Vector3.zero(), axis: Vector3(0, 1, 0), rpm: 5.5));
  _ring(k, 0.58, 0.80, _hubY - 0.15, _hubY + 0.15, blue, 'rotor');
  _ring(k, 1.45, 1.55, _hubY - 0.05, _hubY + 0.05, blue, 'rotor', sides: 24);
  for (var i = 0; i < 4; i++) {
    final a = (i + 0.5) * math.pi / 2;
    k.box(
      0.06,
      0.05,
      0.65,
      blue,
      math.sin(a) * 1.125,
      _hubY,
      math.cos(a) * 1.125,
      turnY: a,
      group: 'rotor',
    );
  }
  // Arms and planes.
  final tipY = _socketY + 1.22;
  for (var i = 0; i < _planes; i++) {
    final a = i * 2 * math.pi / _planes;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final arm = 'arm$i';
    k.movable(
      arm,
      Movable(
        dir * 0.80 + Vector3(0, _hubY, 0),
        axis: Vector3(math.cos(a), 0, -math.sin(a)),
        rock: 0.15,
        rate: 0.12,
        phase: i * 2 * math.pi / _planes,
        parent: 'rotor',
      ),
    );
    final run = _planeR - 0.90, drop = _hubY - tipY;
    final tilt = math.atan2(drop, run);
    final len = math.sqrt(run * run + drop * drop);
    // (Hinge, girder and tip block turned alike: cut where they meet.)
    final mid = dir * (0.90 + run / 2) + Vector3(0, (_hubY + tipY) / 2, 0);
    k.box(
      0.12,
      0.10,
      len,
      rideCream,
      mid.x,
      mid.y,
      mid.z,
      turnY: a,
      turnX: tilt,
      group: arm,
      tex: 'worn',
      map: kgGrain,
    );
    final hinge = dir * 0.90 + Vector3(0, _hubY, 0);
    k.box(
      0.16,
      0.14,
      0.14,
      blue,
      hinge.x,
      hinge.y,
      hinge.z,
      turnY: a,
      turnX: tilt,
      group: arm,
    );
    final tip = dir * _planeR + Vector3(0, tipY, 0);
    k.box(
      0.16,
      0.14,
      0.14,
      blue,
      tip.x,
      tip.y,
      tip.z,
      turnY: a,
      turnX: tilt,
      group: arm,
    );
    // Bulbs along the arm's top, lit while it runs.
    final along = (tip - hinge)..normalize();
    final up =
        Quaternion.axisAngle(_up, a) *
        Quaternion.axisAngle(Vector3(1, 0, 0), tilt);
    // (Square-cut lamps standing on the beam's top, 5 cm tall, turned
    // with it: on it, never through it.)
    final top = up.rotated(Vector3(0, 0.075, 0));
    // (Each its own part, `bulb<i>_<j>`, for the patterns: _armLights.)
    for (var j = 0; j < _armLights.bulbs; j++) {
      final p = hinge + along * (0.30 + j * (len - 0.55) / 7) + top;
      final name = 'bulb${i}_$j';
      k.movable(name, Movable(p, parent: arm, info: {'string': i, 'bulb': j}));
      // (Warm 2400-2700 K white; worn ones: a dead one grey, a dim one
      // at about 60% and more orange: _armLights.wear.)
      final id = i * _armLights.bulbs + j, w = _armLights.wear;
      final c = w.dead.contains(id)
          ? 0xFF9A8C78
          : w.dim.contains(id)
          ? 0xFFB07A3C
          : 0xFFFFD49A;
      k.box(
        0.07,
        0.05,
        0.07,
        c,
        p.x,
        p.y,
        p.z,
        turnY: a,
        turnX: tilt,
        group: name,
        lit: true,
      );
    }
    final plane = 'plane$i';
    final b = bodies[i] == 'B';
    final look = planeLooks[i];
    k.movable(
      plane,
      Movable(
        tip,
        parent: arm,
        info: {'body': bodies[i], 'look': look.id, 'seats': b ? 2 : 1},
      ),
    );
    final f = _Frame(
      k,
      dir * _planeR + Vector3(0, _socketY, 0),
      a + math.pi / 2,
      group: plane,
    );
    if (b) {
      _planeB(k, f, i, look);
    } else {
      _plane(k, f, i, i + 1);
    }
  }
}

/// A ring (a hub, a ring wheel): outer and inner walls of radii [r1] and
/// [r0] from [y0] to [y1], a top and a bottom.
void _ring(
  ShapeKit k,
  double r0,
  double r1,
  double y0,
  double y1,
  int c,
  String group, {
  int sides = 16,
}) {
  for (final rings in [
    [KgRing(y0, r1, r1), KgRing(y1, r1, r1)],
    [KgRing(y1, r1, r1), KgRing(y1, r0, r0)],
    [KgRing(y0, r0, r0), KgRing(y0, r1, r1)],
  ]) {
    _part(k, kgLoft(rings, sides), c, Matrix4.identity(), group: group);
  }
  _part(
    k,
    kgLoft([KgRing(y0, r0, r0), KgRing(y1, r0, r0)], sides, inward: true),
    c,
    Matrix4.identity(),
    group: group,
  );
}

/// A round railing of [n] posts at radius [r] standing on [y0] (balls on
/// top), cream rails and pickets between them, the bay at the front
/// left open to get in.
void _railing(ShapeKit k, double r, int n, double y0, int post, int rail) {
  for (var i = 0; i < n; i++) {
    final a = (i + 0.5) * 2 * math.pi / n;
    final p = Vector3(math.sin(a) * r, 0, math.cos(a) * r);
    k.box(0.08, 0.80, 0.08, post, p.x, y0 + 0.40, p.z, turnY: a);
    k.mesh(
      kgLoft(
        [
          KgRing(y0 + 0.80, 0.03, 0.03, cx: p.x, cz: p.z),
          KgRing(y0 + 0.83, 0.065, 0.065, cx: p.x, cz: p.z),
          KgRing(y0 + 0.90, 0.065, 0.065, cx: p.x, cz: p.z),
          KgRing(y0 + 0.93, 0.03, 0.03, cx: p.x, cz: p.z),
        ],
        8,
        apexY: y0 + 0.935,
      ),
      post,
    );
    if (i == n - 1) continue; // (the way in: between the last and first)
    final b = (i + 1.5) * 2 * math.pi / n;
    final q = Vector3(math.sin(b) * r, 0, math.cos(b) * r);
    final mid = (p + q) / 2, l = (q - p).length - 0.13;
    final turn = math.atan2(q.x - p.x, q.z - p.z);
    final f = _Frame(k, mid, turn);
    f.box(0.05, 0.05, l, rail, 0, y0 + 0.70, 0, tex: 'worn', map: kgGrain);
    f.box(0.05, 0.05, l, rail, 0, y0 + 0.36, 0, tex: 'worn', map: kgGrain);
    for (var j = 1; j < 6; j++) {
      f.box(0.03, 0.70, 0.03, rail, 0, y0, -l / 2 + j * l / 6);
    }
  }
}

// ============================================================== carousel

const _deckTop = 0.30, _canopyY = 3.10;

/// A carousel horse in [f] (its pole's axis at the origin, the deck at
/// y 0, its nose +z): a body in two halves with a slot for its pole, a
/// saddle in [saddle], a stepped neck, a head with ears, a black plume
/// and a gold mane, legs tucked (front) and stretched (back) with gold
/// hooves, a tail.
void _horse(_Frame f, int coat, int saddle, int mane) {
  // (The slot for the pole: 3 cm either side of its axis.)
  f.box(0.30, 0.30, 0.38, coat, 0, 0.55, 0.22, tex: 'worn', map: kgGrain);
  f.box(0.30, 0.30, 0.44, coat, 0, 0.55, -0.25, tex: 'worn', map: kgGrain);
  f.box(0.32, 0.05, 0.15, saddle, 0, 0.85, 0.105);
  f.box(0.32, 0.05, 0.17, saddle, 0, 0.85, -0.115);
  f.box(0.22, 0.26, 0.16, coat, 0, 0.85, 0.36, tex: 'worn', map: kgGrain);
  f.box(0.20, 0.22, 0.16, coat, 0, 1.05, 0.46, tex: 'worn', map: kgGrain);
  f.box(0.18, 0.18, 0.30, coat, 0, 1.20, 0.65, tex: 'worn', map: kgGrain);
  f.box(0.14, 0.12, 0.12, coat, 0, 1.20, 0.86, tex: 'worn', map: kgGrain);
  f.box(0.012, 0.05, 0.12, rideGold, 0.076, 1.24, 0.86);
  f.box(0.012, 0.05, 0.12, rideGold, -0.076, 1.24, 0.86);
  for (final s in [-1.0, 1.0]) {
    f.box(0.04, 0.07, 0.04, coat, s * 0.06, 1.38, 0.56);
  }
  f.box(0.06, 0.14, 0.06, _ink, 0, 1.38, 0.64);
  f.box(0.06, 0.24, 0.14, mane, 0, 1.10, 0.43);
  for (final s in [-1.0, 1.0]) {
    f.box(0.08, 0.24, 0.08, coat, s * 0.09, 0.33, 0.32);
    f.box(0.08, 0.08, 0.20, coat, s * 0.09, 0.33, 0.42);
    f.box(0.09, 0.09, 0.05, rideGold, s * 0.09, 0.325, 0.545);
    f.box(0.09, 0.24, 0.09, coat, s * 0.09, 0.33, -0.40);
    f.box(0.08, 0.08, 0.22, coat, s * 0.09, 0.33, -0.51);
    f.box(0.09, 0.09, 0.05, rideGold, s * 0.09, 0.325, -0.645);
  }
  f.box(0.06, 0.08, 0.18, mane, 0, 0.72, -0.56);
  f.box(0.06, 0.20, 0.06, mane, 0, 0.54, -0.62);
}

/// The sea dragon in [f]: a teal serpent body in two halves round its
/// pole, rising to a neck and a horned head with a gold jaw, its tail
/// curling up behind, a fin down its back, flippers, a saddle.
void _dragon(_Frame f) {
  const teal = 0xFF3EA890, belly = rideCream, gold = rideGold;
  f.box(0.30, 0.30, 0.34, teal, 0, 0.55, 0.20, tex: 'worn', map: kgGrain);
  f.box(0.30, 0.30, 0.34, teal, 0, 0.55, -0.20, tex: 'worn', map: kgGrain);
  f.box(0.31, 0.06, 0.30, belly, 0, 0.55, 0.20);
  f.box(0.32, 0.05, 0.14, 0xFF8C5CE8, 0, 0.85, 0.09);
  f.box(0.32, 0.05, 0.14, 0xFF8C5CE8, 0, 0.85, -0.10);
  f.box(0.24, 0.30, 0.20, teal, 0, 0.80, 0.42, tex: 'worn', map: kgGrain);
  f.box(0.26, 0.20, 0.34, teal, 0, 1.08, 0.62, tex: 'worn', map: kgGrain);
  f.box(0.22, 0.06, 0.20, gold, 0, 1.02, 0.72);
  for (final s in [-1.0, 1.0]) {
    f.box(0.04, 0.10, 0.04, gold, s * 0.08, 1.28, 0.56);
    f.box(0.20, 0.04, 0.12, teal, s * 0.24, 0.62, 0.18);
  }
  f.box(0.22, 0.22, 0.22, teal, 0, 0.62, -0.47, tex: 'worn', map: kgGrain);
  f.box(0.16, 0.16, 0.20, teal, 0, 0.80, -0.62, tex: 'worn', map: kgGrain);
  f.box(0.12, 0.20, 0.12, teal, 0, 0.96, -0.70, tex: 'worn', map: kgGrain);
  final fin = roomTexture('rd_fin')!;
  for (final s in [-1.0, 1.0]) {
    f.mesh(
      kgCutout(fin, 0.36, 0.26),
      _white,
      s * 0.006,
      0.85,
      -0.30,
      extra: s * math.pi / 2,
      tex: 'rd_fin',
      map: _worn,
    );
  }
}

/// The chariot in [f] (no pole: it rides the deck): a teal body, a pink
/// seat and back, gold-rimmed scroll sides curling up at the front.
void _chariot(_Frame f) {
  f.box(0.70, 0.40, 0.90, rideTeal, 0, 0, 0, tex: 'worn', map: kgGrain);
  f.box(0.60, 0.08, 0.40, ridePink, 0, 0.40, 0.05);
  f.box(0.70, 0.45, 0.10, rideTeal, 0, 0.40, -0.30, tex: 'worn', map: kgGrain);
  f.box(0.62, 0.30, 0.04, ridePink, 0, 0.48, -0.23);
  f.box(0.72, 0.04, 0.12, rideGold, 0, 0.85, -0.30);
  final side = roomTexture('rd_chariot')!;
  for (final s in [-1.0, 1.0]) {
    f.mesh(
      kgCutout(side, 1.0, 0.60, mirror: s > 0),
      _white,
      s * 0.356,
      0,
      -0.03,
      extra: s * math.pi / 2,
      tex: 'rd_chariot',
      map: _worn,
    );
  }
}

/// The carousel's slots: (ring radius, angle, what rides there: 'h' a
/// horse, 'd' the sea dragon, 'c' the chariot), outer ring first.
List<(double, double, String)> _slots() => [
  for (var j = 0; j < 8; j++)
    (2.45, (j + 0.5) * math.pi / 4, j == 2 ? 'c' : (j == 6 ? 'd' : 'h')),
  for (var j = 0; j < 5; j++) (1.55, j * 2 * math.pi / 5, 'h'),
];

/// The carousel (6.96 m round, 4.96 m to its spire), turning (its
/// `platform`, deck, column, canopy, poles and chariot together) inside
/// a still plinth and railing: a rose plank deck with a gold edge, a teal
/// centre column of mirror panels, a canopy of a lit valance (oval "O"
/// cartouches ringed with bulbs) over lit scallops, a pink and cream
/// striped roof, a lit crown and a blue spire; on brass poles eight
/// animals outside (six horses, the sea dragon, the chariot) and five
/// horses inside, each (`horse<i>`, `dragon`) bobbing 0.14 m on its pole,
/// neighbours out of step.
void _carousel(ShapeKit k) {
  const p = 'platform';
  // Still: plinth and railing.
  kgDrum(k, 3.30, 0, 0.12, rideCream, sides: 24, tex: 'worn', map: _worn);
  _railing(k, 3.42, 20, 0, rideGold, rideCream);
  // Turning: the platform.
  k.movable(p, Movable(Vector3.zero(), axis: Vector3(0, 1, 0), rpm: 4.5));
  _part(
    k,
    kgLoft(
      const [KgRing(0.12, 3.10, 3.10), KgRing(_deckTop, 3.10, 3.10)],
      24,
      apexY: _deckTop,
      mu: 0.8,
      mv: 0.8,
    ),
    _white,
    Matrix4.identity(),
    group: p,
    tex: 'rd_deck',
  );
  _band(k, 3.112, 0.15, 0.27, rideGold, sides: 24, group: p);
  _part(
    k,
    _cone(
      const [KgRing(_deckTop, 0.70, 0.70), KgRing(_canopyY, 0.70, 0.70)],
      12,
      mv: 1.4,
    ),
    _white,
    Matrix4.identity(),
    group: p,
    tex: 'rd_column',
  );
  for (final y in [_deckTop + 0.02, _canopyY - 0.08]) {
    _band(k, 0.715, y, y + 0.06, rideGold, sides: 12, group: p);
  }
  // Canopy: underside, valance, scallops, roof, crown, spire.
  const sides = 16, ph = 0.0;
  _part(
    k,
    kgLoft(
      [KgRing(_canopyY, 3.19, 3.19)],
      sides,
      phase: ph,
      apexY: _canopyY,
      inward: true,
    ),
    0xFFE8D8C0,
    Matrix4.identity(),
    group: p,
  );
  _part(
    k,
    _cone(
      const [KgRing(_canopyY, 3.20, 3.20), KgRing(3.70, 3.20, 3.20)],
      sides,
      phase: ph,
      vFit: true,
    ),
    _white,
    Matrix4.identity(),
    group: p,
    tex: 'rd_valance',
    lit: true,
  );
  final apothem = 3.20 * math.cos(math.pi / sides);
  final facet = 2 * 3.20 * math.sin(math.pi / sides);
  final scallop = roomTexture('rd_scallop')!;
  for (var j = 0; j < sides; j++) {
    final a = ph + (j + 0.5) * 2 * math.pi / sides;
    _part(
      k,
      kgCutout(scallop, facet, 0.20),
      _white,
      Matrix4.compose(
        Vector3(math.sin(a), 0, math.cos(a)) * (apothem + 0.004) +
            Vector3(0, _canopyY - 0.20, 0),
        Quaternion.axisAngle(_up, a),
        Vector3.all(1),
      ),
      group: p,
      tex: 'rd_scallop',
      lit: true,
    );
  }
  _part(
    k,
    _cone(
      const [
        KgRing(3.70, 3.20, 3.20),
        KgRing(4.20, 1.40, 1.40),
        KgRing(4.45, 0.58, 0.58),
      ],
      sides,
      phase: ph,
      apexY: 4.45,
      vFit: true,
    ),
    _white,
    Matrix4.identity(),
    group: p,
    tex: 'rd_canopy',
  );
  _drum(
    k,
    0.58,
    0.10,
    rideGold,
    Matrix4.translationValues(0, 4.50, 0),
    sides: 8,
    phase: math.pi / 8,
    group: p,
    bottom: false,
  );
  final crown = roomTexture('rd_crown')!;
  final cAp = 0.58 * math.cos(math.pi / 8),
      cFacet = 2 * 0.58 * math.sin(math.pi / 8);
  for (var j = 0; j < 8; j++) {
    final a = (j + 0.5) * math.pi / 4 + math.pi / 8;
    _part(
      k,
      kgCutout(crown, cFacet, cFacet / 2),
      _white,
      Matrix4.compose(
        Vector3(math.sin(a), 0, math.cos(a)) * (cAp + 0.006) +
            Vector3(0, 4.45, 0),
        Quaternion.axisAngle(_up, a),
        Vector3.all(1),
      ),
      group: p,
      tex: 'rd_crown',
      lit: true,
    );
  }
  _part(
    k,
    kgLoft(
      const [
        KgRing(4.55, 0.30, 0.30),
        KgRing(4.75, 0.32, 0.32),
        KgRing(4.90, 0.12, 0.12),
        KgRing(4.94, 0.04, 0.04),
      ],
      8,
      apexY: 4.96,
    ),
    0xFF3A6EC8,
    Matrix4.identity(),
    group: p,
  );
  _band(
    k,
    0.335,
    4.60,
    4.68,
    _white,
    sides: 8,
    group: p,
    tex: 'rd_bulbs',
    uRepeat: 4,
    lit: true,
  );
  // The riders: poles, animals.
  const coats = [0xFFF4EEDC, 0xFFE8C890, 0xFFC8C8D0, 0xFFF4EEDC, 0xFFF0D8E0];
  const saddles = [0xFFFF5AA8, 0xFF2EA8B0, 0xFF3A6EC8, 0xFF8C5CE8, 0xFFFF8A2A];
  var h = 0;
  for (final (j, (r, a, kind)) in _slots().indexed) {
    final at = Vector3(math.sin(a) * r, _deckTop, math.cos(a) * r);
    final turn = a + math.pi / 2;
    if (kind == 'c') {
      _chariot(_Frame(k, at, turn, group: p));
      continue;
    }
    kgDrum(k, 0.022, _deckTop, _canopyY, rideGold, x: at.x, z: at.z, group: p);
    final name = kind == 'd' ? 'dragon' : 'horse${h++}';
    k.movable(
      name,
      Movable(
        at,
        bob: 0.14,
        rate: 0.3,
        phase: j.isEven ? math.pi / 2 : -math.pi / 2,
        parent: p,
      ),
    );
    final f = _Frame(k, at, turn, group: name, s: r < 2 ? 0.9 : 1);
    if (kind == 'd') {
      _dragon(f);
    } else {
      _horse(
        f,
        coats[j % coats.length],
        saddles[j % saddles.length],
        j % 3 == 0 ? _ink : rideGold,
      );
    }
  }
}

List<SeatSpot> _carouselSeats() {
  var h = 0;
  return [
    for (final (r, a, kind) in _slots())
      () {
        final f = _Frame(
          ShapeKit(),
          Vector3(math.sin(a) * r, _deckTop, math.cos(a) * r),
          a + math.pi / 2,
          s: r < 2 ? 0.9 : 1,
        );
        final name = kind == 'c'
            ? 'platform'
            : kind == 'd'
            ? 'dragon'
            : 'horse${h++}';
        final p = kind == 'c' ? f.at(0, 0.48, 0.05) : f.at(0, 0.90, -0.02);
        return SeatSpot(
          _r3(p.x),
          _r3(p.y),
          _r3(p.z),
          facing: a + math.pi / 2,
          part: name,
        );
      }(),
  ];
}

/// The planes' sit spots: one in body A, two in body B (front first).
List<SeatSpot> _planeSeats(String bodies) => [
  for (var i = 0; i < _planes; i++)
    for (final (y, z)
        in bodies[i] == 'B'
            ? [for (final z in _cockpitsB) (0.66, z + 0.02)]
            : const [(0.58, 0.18)])
      () {
        final a = i * 2 * math.pi / _planes;
        final f = _Frame(
          ShapeKit(),
          Vector3(math.sin(a), 0, math.cos(a)) * _planeR +
              Vector3(0, _socketY, 0),
          a + math.pi / 2,
        );
        final p = f.at(0, y, z);
        return SeatSpot(
          _r3(p.x),
          _r3(p.y),
          _r3(p.z),
          facing: a + math.pi / 2,
          part: 'plane$i',
        );
      }(),
];

double _r3(double v) => (v * 1000).roundToDouble() / 1000;

// ============================================================= catalogue

final _trackLine = _line(Vector3(0, 0, -1), Vector3(0, 0, 1));
final _trackArc = _arc(1.5, 1.5, 2.5, 8);
final _laneLine = _line(Vector3(0, 0, -1), Vector3(0, 0, 1));
final _laneArc = _arc(2.0, 2.0, 3.25, 16);

/// The fun park's rides, in the order of the picture grid.
final rideObjects = <RoomObjectType>[
  // Hover-karts: 3 × 3 cells (1.48 m round).
  for (final (label, id, look) in _kartLooks)
    RoomObjectType(
      'rdKart${id[0].toUpperCase()}${id.substring(1)}',
      'Hover-kart: $label',
      'Rides',
      3,
      3,
      1.20,
      (k) => _kart(k, look),
      tags: const RoomTags(
        seats: [SeatSpot(0, 0.45, -0.12, part: 'hull')],
        ride: RideTag('bumper', speed: 1.4, collide: 0.75, sweep: 0.75),
      ),
    ),
  RoomObjectType(
    'rdRinkFloor',
    'Kart rink floor',
    'Rides',
    6,
    6,
    0.02,
    _rinkFloor,
    cover: true,
  ),
  RoomObjectType(
    'rdRinkWall',
    'Kart rink wall',
    'Rides',
    6,
    1,
    0.34,
    _rinkWall,
  ),
  RoomObjectType(
    'rdRinkCorner',
    'Kart rink corner',
    'Rides',
    1,
    1,
    0.51,
    _rinkCorner,
  ),
  // The semi: 3 × 5 cells; its lane: 3 cells wide, straight 2 m or a
  // quarter turn in an 8 × 8 square (3.25 m round its middle).
  RoomObjectType(
    'rdSemi',
    'Kiddie semi',
    'Rides',
    3,
    5,
    1.62,
    _semi,
    tags: const RoomTags(
      seats: [SeatSpot(-0.2, 0.81, -0.70), SeatSpot(0.2, 0.81, -0.70)],
      light: LightTag(0, 0.64, 1.6, colour: 0xFFFFE8B0, range: 3),
      ride: RideTag(
        'track',
        speed: 1.2,
        wheelRadius: 0.20,
        guides: [(0, 0.62), (0, -0.70)],
        sweep: 1.4,
        track: 'lane',
      ),
    ),
  ),
  RoomObjectType(
    'rdLane',
    'Guide lane',
    'Rides',
    3,
    4,
    0.18,
    (k) => _lane(k, _laneLine),
    cover: true,
    tags: RoomTags(
      ride: RideTag(
        'piece',
        path: _pathOf(_laneLine, _laneTop),
        gauge: 1.2,
        track: 'lane',
      ),
    ),
  ),
  RoomObjectType(
    'rdLaneCurve',
    'Guide lane: turn',
    'Rides',
    8,
    8,
    0.18,
    (k) => _lane(k, _laneArc),
    cover: true,
    tags: RoomTags(
      ride: RideTag(
        'piece',
        path: _pathOf(_laneArc, _laneTop),
        gauge: 1.2,
        track: 'lane',
      ),
    ),
  ),
  // The mini train: engine 2 × 5 cells, cars 2 × 4, track 2 wide (2 m
  // straight; a quarter turn in a 6 × 6 square, 2.5 m round).
  RoomObjectType(
    'rdEngine',
    'Mini train engine',
    'Rides',
    2,
    5,
    1.48,
    _engine,
    tags: const RoomTags(
      seats: [SeatSpot(0, 0.86, -0.78)],
      light: LightTag(0, 0.72, 1.3, colour: 0xFFFFE8A0, range: 3),
      ride: RideTag(
        'track',
        speed: 1.0,
        wheelRadius: 0.15,
        guides: [(0, 0.60), (0, -0.55)],
        sweep: 1.25,
        track: 'rail',
        gauge: _gauge,
      ),
    ),
  ),
  RoomObjectType(
    'rdCar',
    'Mini train car',
    'Rides',
    2,
    4,
    1.04,
    _car,
    tags: const RoomTags(
      seats: [
        SeatSpot(-0.18, 0.78, 0.30),
        SeatSpot(0.18, 0.78, 0.30),
        SeatSpot(-0.18, 0.78, -0.50),
        SeatSpot(0.18, 0.78, -0.50),
      ],
      ride: RideTag(
        'track',
        speed: 1.0,
        wheelRadius: 0.10,
        guides: [(0, 0.62), (0, -0.62)],
        sweep: 1.0,
        track: 'rail',
        gauge: _gauge,
      ),
    ),
  ),
  RoomObjectType(
    'rdTrack',
    'Train track',
    'Rides',
    2,
    4,
    0.11,
    _trackStraight,
    cover: true,
    tags: RoomTags(
      ride: RideTag(
        'piece',
        path: _pathOf(_trackLine, _railTop),
        gauge: _gauge,
        track: 'rail',
      ),
    ),
  ),
  RoomObjectType(
    'rdTrackCurve',
    'Train track: turn',
    'Rides',
    6,
    6,
    0.11,
    _trackCurve,
    cover: true,
    tags: RoomTags(
      ride: RideTag(
        'piece',
        path: _pathOf(_trackArc, _railTop),
        gauge: _gauge,
        track: 'rail',
      ),
    ),
  ),
  // The big two: 22 × 22 and 14 × 14 cells.
  // (Its planes: bodies A and B in turn, or all of one body.)
  for (final (id, label, bodies) in const [
    ('rdBiplanes', 'Biplane ride', 'ABABAB'),
    ('rdBiplanesA', 'Biplane ride: planes A', 'AAAAAA'),
    ('rdBiplanesB', 'Biplane ride: planes B', 'BBBBBB'),
  ])
    RoomObjectType(
      id,
      label,
      'Rides',
      22,
      22,
      5.96,
      (k) => _biplanes(k, bodies),
      tags: RoomTags(
        seats: _planeSeats(bodies),
        light: const LightTag(0, 4.0, 0, colour: 0xFFFFD8A0, range: 9),
        ride: const RideTag('spin', sweep: 5.45, lights: _armLights),
      ),
    ),
  RoomObjectType(
    'rdCarousel',
    'Carousel',
    'Rides',
    14,
    14,
    4.96,
    _carousel,
    tags: RoomTags(
      seats: _carouselSeats(),
      light: const LightTag(0, 2.9, 0, colour: 0xFFFFE0A8, range: 8),
      ride: const RideTag('spin', sweep: 3.48),
    ),
  ),
];
