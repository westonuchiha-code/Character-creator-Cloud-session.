/// Shape helpers for the kitchen and garage objects (kitchen_objects.dart,
/// garage_objects.dart): lofted rings, picture cut-outs, splayed legs,
/// rods between two points and milk crates, built the way the skater
/// bedroom's are (docs/MODEL_RULES.md: layers stand off each other,
/// blocks that meet are pushed into each other so the builder cuts what
/// is inside).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'skater_art.dart';

/// A ring of a lofted shape: its height [y], radii and middle.
class KgRing {
  const KgRing(this.y, this.rx, this.rz, {this.cx = 0, this.cz = 0});
  final double y, rx, rz, cx, cz;

  Vector3 at(double t) =>
      Vector3(cx + rx * math.sin(t), y, cz + rz * math.cos(t));
}

/// Rings joined into flat facets ([sides] round, bottom to top: faces
/// outward; [inward]: faces in), closed by a fan to ([rings].last's
/// middle, [apexY]) if given. Texture coordinates: u across each panel
/// from 0 ([mu] metres a repeat), v up the profile ([mv]); the fan
/// planar ([mu] × [mv]).
Mesh kgLoft(
  List<KgRing> rings,
  int sides, {
  double phase = 0,
  double? apexY,
  bool inward = false,
  double mu = 0.5,
  double mv = 0.5,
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

  var v = 0.0;
  for (var r = 0; r + 1 < rings.length; r++) {
    final lo = rings[r], hi = rings[r + 1];
    final step = (hi.at(phase) - lo.at(phase)).length / mv;
    for (var j = 0; j < sides; j++) {
      final t0 = phase + j * 2 * math.pi / sides;
      final t1 = phase + (j + 1) * 2 * math.pi / sides;
      final l0 = lo.at(t0), l1 = lo.at(t1), h0 = hi.at(t0), h1 = hi.at(t1);
      final wl = (l1 - l0).length / mu, wh = (h1 - h0).length / mu;
      // (Panels bottom to top: v grows down the texture, so the top of
      // the profile is v = 0 like a picture's top row.)
      tri(l0, l1, h1, (0, -v), (wl, -v), (wh, -v - step));
      tri(l0, h1, h0, (0, -v), (wh, -v - step), (0, -v - step));
    }
    v += step;
  }
  if (apexY != null) {
    final top = rings.last;
    final c = Vector3(top.cx, apexY, top.cz);
    for (var j = 0; j < sides; j++) {
      final t0 = phase + j * 2 * math.pi / sides;
      final t1 = phase + (j + 1) * 2 * math.pi / sides;
      final a = top.at(t0), d = top.at(t1);
      tri(c, a, d, (c.x / mu, c.z / mv), (a.x / mu, a.z / mv), (
        d.x / mu,
        d.z / mv,
      ));
    }
  }
  return b.build();
}

/// A closed drum: a loft from [y0] to [y1] of radius [r] with a top (and
/// a bottom when [bottom]).
void kgDrum(
  ShapeKit k,
  double r,
  double y0,
  double y1,
  int c, {
  double x = 0,
  double z = 0,
  int sides = 8,
  double phase = 0,
  bool bottom = false,
  String group = 'body',
  String? tex,
  TexMap? map,
}) {
  k.mesh(
    kgLoft(
      [KgRing(y0, r, r, cx: x, cz: z), KgRing(y1, r, r, cx: x, cz: z)],
      sides,
      phase: phase,
      apexY: y1,
    ),
    c,
    group: group,
    tex: tex,
    map: map,
  );
  if (bottom) {
    k.mesh(
      kgLoft(
        [KgRing(y0, r, r, cx: x, cz: z)],
        sides,
        phase: phase,
        apexY: y0,
        inward: true,
      ),
      c,
      group: group,
    );
  }
}

/// A picture's cut-out: one flat quad per run of painted texels (rows
/// with the same runs merged), [wm] × [hm] metres, upright (facing +z,
/// standing on y = 0, middle x = 0); [mirror] flips it left to right.
Mesh kgCutout(RoomTexture t, double wm, double hm, {bool mirror = false}) {
  final b = MeshBuilder();
  final rects = <(int, int, int, int)>[];
  var open = <(int, int), int>{};
  for (var y = 0; y <= t.h; y++) {
    final runs = <(int, int)>{};
    if (y < t.h) {
      var x = 0;
      while (x < t.w) {
        if (t.isClear(x, y)) {
          x++;
          continue;
        }
        final s = x;
        while (x < t.w && !t.isClear(x, y)) {
          x++;
        }
        runs.add((s, x));
      }
    }
    final next = <(int, int), int>{};
    for (final e in open.entries) {
      if (runs.contains(e.key)) {
        next[e.key] = e.value;
      } else {
        rects.add((e.key.$1, e.value, e.key.$2, y));
      }
    }
    for (final r in runs) {
      next.putIfAbsent(r, () => y);
    }
    open = next;
  }
  for (final (x0, y0, x1, y1) in rects) {
    final u0 = x0 / t.w, u1 = x1 / t.w, v0 = y0 / t.h, v1 = y1 / t.h;
    var ax = -wm / 2 + u0 * wm, bx = -wm / 2 + u1 * wm;
    if (mirror) (ax, bx) = (-bx, -ax);
    final (ua, ub) = mirror ? (u1, u0) : (u0, u1);
    final ty = hm - v0 * hm, by = hm - v1 * hm;
    final i = b.vertex(ax, by, 0, 0, 0, 1, ua, v1);
    b.vertex(bx, by, 0, 0, 0, 1, ub, v1);
    b.vertex(bx, ty, 0, 0, 0, 1, ub, v0);
    b.vertex(ax, ty, 0, 0, 0, 1, ua, v0);
    b.triangle(i, i + 1, i + 2);
    b.triangle(i, i + 2, i + 3);
  }
  return b.build();
}

const kgGrain = TexMap(0.5, 0.5);

/// A rod [w] thick from [a] to [b] in [c] (a box turned to lie along
/// it).
void kgRod(
  ShapeKit k,
  Vector3 a,
  Vector3 b,
  double w,
  int c, {
  String group = 'body',
  String? tex,
  double? depth,
}) {
  var d = b - a;
  // (Upward: the turns below keep the box's y axis pointing up.)
  if (d.y < 0) d = -d;
  final len = d.length;
  final u = d / len;
  // (Turns: z first, then x: the box's y axis along the rod.)
  final tz = math.asin((-u.x).clamp(-1.0, 1.0));
  final ct = math.cos(tz);
  final tx = ct < 1e-6 ? 0.0 : math.asin((u.z / ct).clamp(-1.0, 1.0));
  final mid = (a + b) / 2;
  k.box(
    w,
    len,
    depth ?? w,
    c,
    mid.x,
    mid.y,
    mid.z,
    turnX: tx,
    turnZ: tz,
    group: group,
    tex: tex,
    map: tex == null ? null : kgGrain,
  );
}

/// A leg from ([tx], [ty], [tz]) at the top splayed out to ([bx], 0,
/// [bz]): an upper part [w] thick in [colour], a foot [w] + 1 cm thick in
/// [foot], one turn for both (so the builder cuts the upper's end inside
/// the foot).
void kgLeg(
  ShapeKit k,
  double tx,
  double ty,
  double tz,
  double bx,
  double bz,
  double w,
  int colour,
  int foot,
) {
  final d = Vector3(tx - bx, ty, tz - bz);
  final len = d.length;
  final u = d / len;
  final tzA = math.asin(-u.x);
  final txA = math.asin((u.z / math.cos(tzA)).clamp(-1.0, 1.0));
  final tilt = math.max(txA.abs(), tzA.abs());
  void seg(double s0, double s1, double t, int c, {bool worn = true}) {
    final mid = Vector3(bx, 0, bz) + u * ((s0 + s1) / 2);
    k.box(
      t,
      s1 - s0,
      t,
      c,
      mid.x,
      mid.y,
      mid.z,
      turnX: txA,
      turnZ: tzA,
      tex: worn ? 'worn' : null,
      map: kgGrain,
    );
  }

  seg(0.06, len - (w / 2 * math.sin(tilt) + 0.002), w, colour);
  seg(
    (w + 0.01) / 2 * math.sin(tilt) + 0.001,
    0.08,
    w + 0.01,
    foot,
    worn: false,
  );
}

/// A milk crate (0.42 × 0.36 × 0.42, posts 8 mm proud of the rims, the
/// lattice inset), standing on ([x], [y], [z]).
void kgCrate(ShapeKit k, int c, {double x = 0, double y = 0, double z = 0}) {
  void b(double w, double h, double d, double px, double py, double pz) =>
      k.box(w, h, d, c, x + px, y + py, z + pz, tex: 'plastic', map: kgGrain);
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      b(0.06, 0.36, 0.06, sx * 0.178, 0.18, sz * 0.178);
    }
  }
  for (final ry in [0.026, 0.334]) {
    for (final s in [-1.0, 1.0]) {
      b(0.40, 0.04, 0.035, 0, ry, s * 0.1825);
      b(0.035, 0.032, 0.40, s * 0.1825, ry, 0);
    }
  }
  for (final s in [-1.0, 1.0]) {
    for (final sx in [-0.06, 0.06]) {
      b(0.03, 0.29, 0.02, sx, 0.18, s * 0.185);
      b(0.02, 0.29, 0.03, s * 0.185, 0.18, sx);
    }
    b(0.32, 0.03, 0.01, 0, 0.18, s * 0.185);
    b(0.01, 0.03, 0.32, s * 0.185, 0.18, 0);
  }
  b(0.34, 0.02, 0.34, 0, 0.022, 0);
}
