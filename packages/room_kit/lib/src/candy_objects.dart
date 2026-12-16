/// Candy and ice cream as plain models ([candyObjects]), from the owner's
/// photos: a flow-wrapped candy bar with crimped ends, a long boxed bar,
/// an opened bar (its wrapper behind, the bar broken in two in front, its
/// middle showing), a sweet tin with two wrapped sweets, a counter box of
/// 24 bars, and a pint tub of ice cream closed and open (its lid beside
/// it).
///
/// Their only option is the wrapper or label (the swap and the more
/// looks: candy_art.dart's made-up names, never a real maker's). They
/// have no colourways: the wrappers are art.
///
/// True sizes (mm): the bar 150 × 38 × 14 (crimps included); the boxed
/// bar 190 × 42 × 22; the tin 85 × 55 × 75; the counter box 280 × 200,
/// 45 tall at the front and 160 at its header; a pint 96 across and 100
/// tall. Each stands on y = 0 with its hidden bottom left out; nothing
/// cuts into anything (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop;
import 'candy_art.dart';
import 'catalogue.dart';
import 'colourways.dart';

/// The parts are white: the pictures carry the colour.
const _pic = 0xFFFFFFFF;

typedef _Uv = AgP Function(Vector3 v);

void _q(
  AgGeo g,
  Vector3 a,
  Vector3 b,
  Vector3 c,
  Vector3 d,
  _Uv uv,
  Vector3 out,
) => g.quad(a, b, c, d, uv(a), uv(b), uv(c), uv(d), out);

void _t(AgGeo g, Vector3 a, Vector3 b, Vector3 c, _Uv uv, Vector3 out) =>
    g.tri(a, b, c, uv(a), uv(b), uv(c), out);

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

/// A piece and its picture in each look.
typedef _Pc = (AgGeo, List<String>);

void _add(ShapeKit k, List<_Pc> pcs, [Matrix4? m]) {
  for (final (g, texes) in pcs) {
    if (g.tris.isEmpty) continue;
    k.mesh(
      g.build(m ?? Matrix4.identity()),
      _pic,
      tex: texes[0],
      alt: texes[1],
      looks: texes.sublist(2),
      map: const TexMap.mesh(),
    );
  }
}

// ------------------------------------------------------------ helpers

/// Sections across x ((x, ring of (z, y))) joined by walls; faces lying
/// on the floor left out; the two end rings closed by fans.
void _loftX(AgGeo g, List<(double, List<(double, double)>)> secs, _Uv uv) {
  for (var s = 0; s + 1 < secs.length; s++) {
    final (x0, r0) = secs[s];
    final (x1, r1) = secs[s + 1];
    final n = r0.length;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final a = _v(x0, r0[i].$2, r0[i].$1), b = _v(x0, r0[j].$2, r0[j].$1);
      final c = _v(x1, r1[j].$2, r1[j].$1), d = _v(x1, r1[i].$2, r1[i].$1);
      if ([a, b, c, d].every((p) => p.y < 0.0005)) continue;
      // (Out: from the ring's middle through the edge.)
      final mid = (a + b + c + d) * 0.25;
      final cy = r0.fold(0.0, (m, p) => m + p.$2) / n;
      final out = _v(0, mid.y - cy, mid.z);
      _q(g, a, b, c, d, uv, out);
    }
  }
  for (final (x, r, dir) in [
    (secs.first.$1, secs.first.$2, -1.0),
    (secs.last.$1, secs.last.$2, 1.0),
  ]) {
    final cz = r.fold(0.0, (m, p) => m + p.$1) / r.length;
    final cy = r.fold(0.0, (m, p) => m + p.$2) / r.length;
    final m = _v(x, cy, cz);
    for (var i = 0; i < r.length; i++) {
      final j = (i + 1) % r.length;
      _t(
        g,
        m,
        _v(x, r[i].$2, r[i].$1),
        _v(x, r[j].$2, r[j].$1),
        uv,
        _v(dir, 0, 0),
      );
    }
  }
}

/// [ring] squashed toward its middle height [cy] by [fy], across by [fz].
List<(double, double)> _squash(
  List<(double, double)> ring,
  double cy,
  double fy,
  double fz,
) => [for (final (z, y) in ring) (z * fz, cy + (y - cy) * fy)];

// --------------------------------------------------------------- bars

/// A flow-wrapped bar's section: a pillow [w] across and [h] tall.
List<(double, double)> _pillow(double w, double h) {
  final a = w / 2;
  return [
    (a * 0.63, 0.0),
    (a * 0.97, h * 0.21),
    (a, h * 0.5),
    (a * 0.97, h * 0.79),
    (a * 0.63, h),
    (-a * 0.63, h),
    (-a * 0.97, h * 0.79),
    (-a, h * 0.5),
    (-a * 0.97, h * 0.21),
    (-a * 0.63, 0.0),
  ];
}

/// A wrapped bar [len] long (crimps included), [w] × [h]: the pillow,
/// pinched toward each end into a thin crimped fin. Its wrapper's
/// picture lies once over it from above.
AgGeo _wrapped(double len, double w, double h, {int sides = 10}) {
  final full = sides == 10
      ? _pillow(w, h)
      : [
          (w * 0.48, 0.0),
          (w / 2, h * 0.6),
          (w * 0.4, h),
          (-w * 0.4, h),
          (-w / 2, h * 0.6),
          (-w * 0.48, 0.0),
        ];
  final cy = h / 2, l = len / 2;
  final body = l - len * 0.1, pinch = l - len * 0.07;
  final fin = _squash(full, cy, 0.12, 0.98);
  final g = AgGeo();
  AgP uv(Vector3 v) => ((v.x + l) / len, (v.z + w / 2) / w);
  _loftX(g, [
    (-l, fin),
    (-pinch, fin),
    (-body, _squash(full, cy, 0.9, 1)),
    (-body + len * 0.03, full),
    (body - len * 0.03, full),
    (body, _squash(full, cy, 0.9, 1)),
    (pinch, fin),
    (l, fin),
  ], uv);
  return g;
}

final _wrapPics = [for (final p in candyBarPics) p.$1];
final _coatPics = [for (final p in candyBarPics) p.$2];
final _midPics = [for (final p in candyBarPics) p.$3];

/// The wrapped candy bar.
void _bar(ShapeKit k) {
  _add(k, [(_wrapped(0.15, 0.038, 0.014), _wrapPics)], Matrix4.rotationY(0.15));
}

/// A piece of chocolate bar from [x0] to [x1], 30 mm across and 12 mm
/// tall: its coat round it, its [cut] end (-1: at x0, 1: at x1) showing
/// the middle, the other end coated.
List<_Pc> _piece(double x0, double x1, int cut) {
  const sec = [
    (0.0145, 0.0),
    (0.015, 0.008),
    (0.0135, 0.0115),
    (0.011, 0.012),
    (-0.011, 0.012),
    (-0.0135, 0.0115),
    (-0.015, 0.008),
    (-0.0145, 0.0),
  ];
  final coat = AgGeo(), mid = AgGeo();
  AgP side(Vector3 v) => (v.x / 0.02, (v.z + v.y) / 0.02);
  for (var i = 0; i + 1 < sec.length; i++) {
    final (za, ya) = sec[i];
    final (zb, yb) = sec[i + 1];
    _q(
      coat,
      _v(x0, ya, za),
      _v(x0, yb, zb),
      _v(x1, yb, zb),
      _v(x1, ya, za),
      side,
      _v(0, (ya + yb) / 2 - 0.006, (za + zb) / 2),
    );
  }
  AgP face(Vector3 v) => ((v.z + 0.015) / 0.03, (0.012 - v.y) / 0.012);
  for (final (x, dir) in [(x0, -1), (x1, 1)]) {
    final g = dir == cut ? mid : coat;
    final m = _v(x, 0.006, 0);
    for (var i = 0; i + 1 < sec.length; i++) {
      _t(
        g,
        m,
        _v(x, sec[i].$2, sec[i].$1),
        _v(x, sec[i + 1].$2, sec[i + 1].$1),
        dir == cut ? face : side,
        _v(dir + 0.0, 0, 0),
      );
    }
    // (The bottom edge closes the fan.)
    _t(
      g,
      m,
      _v(x, sec.last.$2, sec.last.$1),
      _v(x, sec.first.$2, sec.first.$1),
      dir == cut ? face : side,
      _v(dir + 0.0, 0, 0),
    );
  }
  return [(coat, _coatPics), (mid, _midPics)];
}

List<_Pc> _moved(List<_Pc> pcs, Matrix4 m) => [
  for (final (g, t) in pcs) (g.moved(m), t),
];

/// The opened bar: its wrapper lying flat behind (empty and flattened),
/// the bar broken in two in front, the two broken ends turned to show
/// the middle.
void _opened(ShapeKit k) {
  final wrap = _wrapped(0.15, 0.04, 0.007);
  final a = _moved(
    _piece(-0.064, 0, 1),
    Matrix4.translation(_v(-0.004, 0, 0.045)) * Matrix4.rotationY(-0.45),
  );
  final b = _moved(
    _piece(0, 0.044, -1),
    Matrix4.translation(_v(0.026, 0, 0.045)) * Matrix4.rotationY(0.6),
  );
  _add(k, [
    (
      wrap.moved(
        Matrix4.translation(_v(0, 0, -0.03)) * Matrix4.rotationY(0.06),
      ),
      _wrapPics,
    ),
    ...a,
    ...b,
  ]);
}

// ---------------------------------------------------------- boxed bar

/// A box [w] (x) × [d] (z) × [h] (y) on the floor, its bottom left out:
/// its top in [top], its long sides in [side] (each read from outside),
/// its ends in [end].
List<_Pc> _box(
  double w,
  double d,
  double h,
  List<String> top,
  List<String> side,
  List<String> end,
) {
  final x = w / 2, z = d / 2;
  final gt = AgGeo(), gs = AgGeo(), ge = AgGeo();
  _q(
    gt,
    _v(-x, h, -z),
    _v(x, h, -z),
    _v(x, h, z),
    _v(-x, h, z),
    (v) => ((v.x + x) / w, (v.z + z) / d),
    _v(0, 1, 0),
  );
  // Front (+z) and back (-z), read left to right from outside.
  _q(
    gs,
    _v(-x, 0, z),
    _v(x, 0, z),
    _v(x, h, z),
    _v(-x, h, z),
    (v) => ((v.x + x) / w, (h - v.y) / h),
    _v(0, 0, 1),
  );
  _q(
    gs,
    _v(x, 0, -z),
    _v(-x, 0, -z),
    _v(-x, h, -z),
    _v(x, h, -z),
    (v) => ((x - v.x) / w, (h - v.y) / h),
    _v(0, 0, -1),
  );
  // The ends.
  _q(
    ge,
    _v(x, 0, z),
    _v(x, 0, -z),
    _v(x, h, -z),
    _v(x, h, z),
    (v) => ((z - v.z) / d, (h - v.y) / h),
    _v(1, 0, 0),
  );
  _q(
    ge,
    _v(-x, 0, -z),
    _v(-x, 0, z),
    _v(-x, h, z),
    _v(-x, h, -z),
    (v) => ((v.z + z) / d, (h - v.y) / h),
    _v(-1, 0, 0),
  );
  return [(gt, top), (gs, side), (ge, end)];
}

void _boxed(ShapeKit k) {
  _add(
    k,
    _box(
      0.19,
      0.042,
      0.022,
      [for (final p in candyBoxPics) p.$1],
      [for (final p in candyBoxPics) p.$2],
      [for (final p in candyBoxPics) p.$3],
    ),
    Matrix4.rotationY(-0.12),
  );
}

// ---------------------------------------------------------------- tin

/// A rounded rectangle's outline, [hx] × [hz] half, corners [r] (4 steps
/// each), counter-clockwise seen from above: (point, outward normal).
List<(AgP, AgP)> _rounded(double hx, double hz, double r) {
  final out = <(AgP, AgP)>[];
  for (final (cx, cz, a0) in [
    (hx - r, hz - r, 0.0),
    (-hx + r, hz - r, math.pi / 2),
    (-hx + r, -hz + r, math.pi),
    (hx - r, -hz + r, 1.5 * math.pi),
  ]) {
    for (var i = 0; i <= 4; i++) {
      final a = a0 + math.pi / 2 * i / 4;
      out.add((
        (cx + r * math.cos(a), cz + r * math.sin(a)),
        (math.cos(a), math.sin(a)),
      ));
    }
  }
  return out;
}

void _tin(ShapeKit k) {
  const hx = 0.0425, hz = 0.0275, r = 0.006, body = 0.058, lidTop = 0.075;
  const lo = 0.0015;
  final front = AgGeo(), wall = AgGeo(), lid = AgGeo();
  final o = _rounded(hx, hz, r);
  final ol = _rounded(hx + lo, hz + lo, r + lo);
  final oi = _rounded(hx + lo - 0.0012, hz + lo - 0.0012, r + lo - 0.0012);
  const fw = 2 * (hx - r);
  AgP frontUv(Vector3 v) => v.z > 0
      ? ((v.x + fw / 2) / fw, (body - v.y) / body)
      : ((fw / 2 - v.x) / fw, (body - v.y) / body);
  AgP lidUv(Vector3 v) =>
      ((v.x + hx + lo) / (2 * (hx + lo)), (v.z + hz + lo) / (2 * (hz + lo)));
  var s = 0.0;
  for (var i = 0; i < o.length; i++) {
    final j = (i + 1) % o.length;
    final ((ax, az), _) = o[i];
    final ((bx, bz), _) = o[j];
    final mz = (az + bz) / 2, mx = (ax + bx) / 2;
    final out = _v(mx, 0, mz);
    final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
    final flat = (az - bz).abs() < 1e-9 && az.abs() > hz - 1e-6;
    final s0 = s;
    AgP wallUv(Vector3 v) =>
        ((s0 + (v - _v(ax, v.y, az)).length) / 0.03, (body - v.y) / 0.03);
    _q(
      flat ? front : wall,
      _v(ax, 0, az),
      _v(bx, 0, bz),
      _v(bx, body, bz),
      _v(ax, body, az),
      flat ? frontUv : wallUv,
      out,
    );
    s += len;
    // The lid: its band, the rim under it, a bevel to its top.
    final ((lax, laz), _) = ol[i];
    final ((lbx, lbz), _) = ol[j];
    final ((iax, iaz), _) = oi[i];
    final ((ibx, ibz), _) = oi[j];
    _q(
      lid,
      _v(lax, body, laz),
      _v(lbx, body, lbz),
      _v(lbx, lidTop - 0.0015, lbz),
      _v(lax, lidTop - 0.0015, laz),
      lidUv,
      out,
    );
    _q(
      lid,
      _v(ax, body, az),
      _v(bx, body, bz),
      _v(lbx, body, lbz),
      _v(lax, body, laz),
      lidUv,
      _v(0, -1, 0),
    );
    _q(
      lid,
      _v(lax, lidTop - 0.0015, laz),
      _v(lbx, lidTop - 0.0015, lbz),
      _v(ibx, lidTop, ibz),
      _v(iax, lidTop, iaz),
      lidUv,
      out + _v(0, 1, 0),
    );
    _t(
      lid,
      _v(0, lidTop, 0),
      _v(iax, lidTop, iaz),
      _v(ibx, lidTop, ibz),
      lidUv,
      _v(0, 1, 0),
    );
  }
  final pics = candyTinPics;
  _add(k, [
    (front, [for (final p in pics) p.$1]),
    (wall, [for (final p in pics) p.$3]),
    (lid, [for (final p in pics) p.$2]),
  ]);
  // Two sweets in front.
  final sweet = _sweet();
  final st = [for (final p in pics) p.$4];
  _add(k, [
    (
      sweet.moved(
        Matrix4.translation(_v(0.022, 0, 0.046)) * Matrix4.rotationY(0.4),
      ),
      st,
    ),
    (
      sweet.moved(
        Matrix4.translation(_v(-0.024, 0, 0.05)) * Matrix4.rotationY(-0.25),
      ),
      st,
    ),
  ]);
}

/// A wrapped sweet lying on its side: a round body 15 mm across, its
/// cellophane twisted at both ends and fanned out, 44 mm long.
AgGeo _sweet() {
  const prof = [
    (-0.022, 0.0),
    (-0.021, 0.0045),
    (-0.016, 0.0015),
    (-0.011, 0.0068),
    (-0.006, 0.0075),
    (0.006, 0.0075),
    (0.011, 0.0068),
    (0.016, 0.0015),
    (0.021, 0.0045),
    (0.022, 0.0),
  ];
  const n = 8, cy = 0.0075;
  final g = AgGeo();
  Vector3 at(double x, double r, double a) =>
      _v(x, cy + r * math.sin(a), r * math.cos(a));
  for (var j = 0; j + 1 < prof.length; j++) {
    final (xa, ra) = prof[j];
    final (xb, rb) = prof[j + 1];
    for (var i = 0; i < n; i++) {
      final a0 = 2 * math.pi * i / n, a1 = 2 * math.pi * (i + 1) / n;
      final am = (a0 + a1) / 2;
      AgP uv(Vector3 v) => (
        (v.x + 0.022) / 0.044,
        (math.atan2(v.y - cy, v.z) / (2 * math.pi) + 1) % 1,
      );
      final pa = at(xa, ra, a0), pb = at(xa, ra, a1);
      final pc = at(xb, rb, a1), pd = at(xb, rb, a0);
      final out = _v(0, math.sin(am), math.cos(am));
      if (ra < 1e-9) {
        _t(g, pa, pc, pd, uv, out + _v(-1, 0, 0));
      } else if (rb < 1e-9) {
        _t(g, pa, pb, pc, uv, out + _v(1, 0, 0));
      } else {
        _q(g, pa, pb, pc, pd, uv, out);
      }
    }
  }
  return g;
}

// -------------------------------------------------------- counter box

void _display(ShapeKit k) {
  const w = 0.28, d = 0.2, t = 0.004, hf = 0.045, hb = 0.16;
  const x = w / 2, z = d / 2;
  final front = AgGeo(), head = AgGeo(), side = AgGeo();
  double hAt(double zz) => hf + (hb - hf) * (z - zz) / d;
  AgP sideUv(Vector3 v) => ((v.z + z) / d, (hb - v.y) / hb);
  AgP topUv(Vector3 v) => ((v.x + x) / w, (v.z + z) / d);
  // The floor inside.
  _q(
    side,
    _v(-x + t, t, -z + t),
    _v(x - t, t, -z + t),
    _v(x - t, t, z - t),
    _v(-x + t, t, z - t),
    topUv,
    _v(0, 1, 0),
  );
  // The front wall: its print outside, plain inside, its rim and ends.
  _q(
    front,
    _v(-x, 0, z),
    _v(x, 0, z),
    _v(x, hf, z),
    _v(-x, hf, z),
    (v) => ((v.x + x) / w, (hf - v.y) / hf),
    _v(0, 0, 1),
  );
  _q(
    side,
    _v(-x + t, t, z - t),
    _v(x - t, t, z - t),
    _v(x - t, hf, z - t),
    _v(-x + t, hf, z - t),
    topUv,
    _v(0, 0, -1),
  );
  _q(
    side,
    _v(-x, hf, z - t),
    _v(x, hf, z - t),
    _v(x, hf, z),
    _v(-x, hf, z),
    topUv,
    _v(0, 1, 0),
  );
  // The back wall: the header inside, plain outside, its rim.
  _q(
    head,
    _v(-x + t, t, -z + t),
    _v(x - t, t, -z + t),
    _v(x - t, hb, -z + t),
    _v(-x + t, hb, -z + t),
    (v) => ((v.x + x) / w, (hb - v.y) / hb),
    _v(0, 0, 1),
  );
  _q(
    side,
    _v(x, 0, -z),
    _v(-x, 0, -z),
    _v(-x, hb, -z),
    _v(x, hb, -z),
    (v) => ((x - v.x) / w, (hb - v.y) / hb),
    _v(0, 0, -1),
  );
  _q(
    side,
    _v(-x, hb, -z),
    _v(x, hb, -z),
    _v(x, hb, -z + t),
    _v(-x, hb, -z + t),
    topUv,
    _v(0, 1, 0),
  );
  // The sides, sloping up to the back: outside, inside, the rim.
  for (final sx in [-1.0, 1.0]) {
    final xo = sx * x, xi = sx * (x - t);
    final z0 = -z, z1 = z;
    _q(
      side,
      _v(xo, 0, z0),
      _v(xo, 0, z1),
      _v(xo, hAt(z1), z1),
      _v(xo, hAt(z0), z0),
      sideUv,
      _v(sx, 0, 0),
    );
    _q(
      side,
      _v(xi, t, -z + t),
      _v(xi, t, z - t),
      _v(xi, hAt(z - t), z - t),
      _v(xi, hAt(-z + t), -z + t),
      sideUv,
      _v(-sx, 0, 0),
    );
    _q(
      side,
      _v(xo, hAt(-z + t), -z + t),
      _v(xo, hAt(z - t), z - t),
      _v(xi, hAt(z - t), z - t),
      _v(xi, hAt(-z + t), -z + t),
      sideUv,
      _v(0, 1, 0),
    );
  }
  final pics = candyBarPics;
  _add(k, [
    (front, [for (final p in pics) p.$4]),
    (head, [for (final p in pics) p.$5]),
    (side, [for (final p in pics) p.$6]),
  ]);
  // Two columns of six bars lying flat inside.
  final bar = _wrapped(0.12, 0.03, 0.01, sides: 6);
  final bars = AgGeo();
  for (final cx in [-0.067, 0.067]) {
    for (var i = 0; i < 6; i++) {
      bars.tris.addAll(
        bar.moved(Matrix4.translation(_v(cx, t, -0.08 + i * 0.032))).tris,
      );
    }
  }
  // (Each bar's picture from its own spot: the wrapper once over it.)
  final b = AgGeo();
  for (final (a, bb, c, _, _, _) in bars.tris) {
    AgP f(Vector3 v) {
      final lx = v.x - (v.x < 0 ? -0.067 : 0.067);
      final row = ((v.z + 0.08) / 0.032).round();
      final lz = v.z - (-0.08 + row * 0.032);
      return ((lx + 0.06) / 0.12, (lz + 0.015) / 0.03);
    }

    b.tris.add((a, bb, c, f(a), f(bb), f(c)));
  }
  _add(k, [(b, _wrapPics)]);
}

// --------------------------------------------------------------- pints

const _pr0 = 0.041, _pr1 = 0.045, _ph = 0.086, _ps = 20;

double _pr(double y) => _pr0 + (_pr1 - _pr0) * y / _ph;

Vector3 _round(double r, double y, double a) =>
    _v(r * math.cos(a), y, r * math.sin(a));

/// The tub's wall up to [top], its label round it (the design's middle
/// toward the front).
AgGeo _tubWall(double top) {
  final g = AgGeo();
  for (var i = 0; i < _ps; i++) {
    final a0 = 2 * math.pi * i / _ps, a1 = 2 * math.pi * (i + 1) / _ps;
    final u0 = 1 - i / _ps, u1 = 1 - (i + 1) / _ps;
    final p = [
      _round(_pr0, 0, a0),
      _round(_pr0, 0, a1),
      _round(_pr(top), top, a1),
      _round(_pr(top), top, a0),
    ];
    g.quad(
      p[0],
      p[1],
      p[2],
      p[3],
      (u0, 1),
      (u1, 1),
      (u1, 1 - top / _ph),
      (u0, 1 - top / _ph),
      _round(1, 0, (a0 + a1) / 2),
    );
  }
  return g;
}

/// A lid from [y0] up: its band [r] round, a bevel, its top; [under]: the
/// rim under its band, down to the tub's [rIn].
AgGeo _lid(double y0, {double? rIn}) {
  const r = 0.0475, band = 0.014;
  final g = AgGeo();
  AgP uv(Vector3 v) => ((v.x + r) / (2 * r), (v.z + r) / (2 * r));
  for (var i = 0; i < _ps; i++) {
    final a0 = 2 * math.pi * i / _ps, a1 = 2 * math.pi * (i + 1) / _ps;
    final out = _round(1, 0, (a0 + a1) / 2);
    _q(
      g,
      _round(r, y0, a0),
      _round(r, y0, a1),
      _round(r, y0 + band, a1),
      _round(r, y0 + band, a0),
      uv,
      out,
    );
    _q(
      g,
      _round(r, y0 + band, a0),
      _round(r, y0 + band, a1),
      _round(r - 0.002, y0 + band + 0.002, a1),
      _round(r - 0.002, y0 + band + 0.002, a0),
      uv,
      out + _v(0, 1, 0),
    );
    _t(
      g,
      _v(0, y0 + band + 0.002, 0),
      _round(r - 0.002, y0 + band + 0.002, a0),
      _round(r - 0.002, y0 + band + 0.002, a1),
      uv,
      _v(0, 1, 0),
    );
    if (rIn != null) {
      _q(
        g,
        _round(rIn, y0, a0),
        _round(rIn, y0, a1),
        _round(r, y0, a1),
        _round(r, y0, a0),
        uv,
        _v(0, -1, 0),
      );
    }
  }
  return g;
}

final _pintWallPics = [for (final p in candyPintPics) p.$1];
final _pintLidPics = [for (final p in candyPintPics) p.$2];
final _pintIcePics = [for (final p in candyPintPics) p.$3];

/// The pint, its lid on.
void _pint(ShapeKit k) {
  const y0 = 0.082;
  _add(k, [
    (_tubWall(y0), _pintWallPics),
    (_lid(y0, rIn: _pr(y0)), _pintLidPics),
  ]);
}

/// The pint opened: its rim, a little of the inside, the ice cream
/// scooped a little in the middle; its lid beside it, top up.
void _pintOpen(ShapeKit k) {
  const inner = _pr1 - 0.0015, level = 0.079;
  final wall = _tubWall(_ph), rim = AgGeo(), ice = AgGeo();
  AgP lidUv(Vector3 v) => ((v.x + 0.0475) / 0.095, (v.z + 0.0475) / 0.095);
  AgP iceUv(Vector3 v) =>
      ((v.x + inner) / (2 * inner), (v.z + inner) / (2 * inner));
  // (Ice cream rings: radius, height; lumpy.)
  const rings = [
    (inner, level),
    (0.032, 0.0835),
    (0.018, 0.0845),
    (0.007, 0.082),
  ];
  for (var i = 0; i < _ps; i++) {
    final a0 = 2 * math.pi * i / _ps, a1 = 2 * math.pi * (i + 1) / _ps;
    final out = _round(1, 0, (a0 + a1) / 2);
    // The rim on top, the inside down to the ice cream.
    _q(
      rim,
      _round(inner, _ph, a0),
      _round(inner, _ph, a1),
      _round(_pr1, _ph, a1),
      _round(_pr1, _ph, a0),
      lidUv,
      _v(0, 1, 0),
    );
    _q(
      rim,
      _round(inner, level, a0),
      _round(inner, level, a1),
      _round(inner, _ph, a1),
      _round(inner, _ph, a0),
      lidUv,
      -out,
    );
    double bump(int ring, int k) =>
        ring == 0 ? 0 : 0.0012 * math.sin(k * 2.3 + ring * 1.7);
    for (var j = 0; j + 1 < rings.length; j++) {
      final (ra, ya) = rings[j];
      final (rb, yb) = rings[j + 1];
      _q(
        ice,
        _round(ra, ya + bump(j, i), a0),
        _round(ra, ya + bump(j, i + 1), a1),
        _round(rb, yb + bump(j + 1, i + 1), a1),
        _round(rb, yb + bump(j + 1, i), a0),
        iceUv,
        _v(0, 1, 0),
      );
    }
    final (rl, yl) = rings.last;
    _t(
      ice,
      _v(0, 0.0805, 0),
      _round(rl, yl + bump(3, i), a0),
      _round(rl, yl + bump(3, i + 1), a1),
      iceUv,
      _v(0, 1, 0),
    );
  }
  final m = Matrix4.translation(_v(-0.056, 0, 0));
  _add(k, [
    (wall, _pintWallPics),
    (rim, _pintLidPics),
    (ice, _pintIcePics),
    (_lid(0).moved(Matrix4.translation(_v(0.11, 0, 0.01))), _pintLidPics),
  ], m);
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f,
  List<String> looks,
) => RoomObjectType(
  id,
  label,
  'Small things',
  1,
  1,
  agTop(f),
  f,
  small: true,
  tags: RoomTags(swap: looks[1], looks: looks.sublist(2)),
);

/// The candy and the ice cream.
final candyObjects = <RoomObjectType>[
  _type('cnBar', 'Candy bar', _bar, candyBarNames),
  _type('cnBoxBar', 'Boxed candy bar', _boxed, candyBoxNames),
  _type('cnOpenBar', 'Opened candy bar', _opened, candyBarNames),
  _type('cnTin', 'Sweet tin', _tin, candyTinNames),
  _type('cnDisplay', 'Counter box of candy bars', _display, candyBarNames),
  _type('cnPint', 'Ice cream pint', _pint, candyPintNames),
  _type('cnPintOpen', 'Ice cream pint, opened', _pintOpen, candyPintNames),
];

/// Each one's wrapper or label names, in order: its own, the swap, the
/// more looks.
final candyLookNames = <String, List<String>>{
  for (final t in candyObjects)
    t.id: [
      switch (t.id) {
        'cnBoxBar' => candyBoxNames.first,
        'cnTin' => candyTinNames.first,
        'cnPint' || 'cnPintOpen' => candyPintNames.first,
        _ => candyBarNames.first,
      },
      t.tags.swap!,
      ...t.tags.looks!,
    ],
};

/// No colour slots: the wrappers and labels are art (the swap is the
/// option).
final candySlots = <String, List<ColourSlot>>{
  for (final t in candyObjects) t.id: const [],
};

final candyColourways = <String, List<RoomColourway>>{
  for (final t in candyObjects) t.id: const [],
};
