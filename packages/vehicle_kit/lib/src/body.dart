/// The bodies: each a shell lofted through stations along the mount (so
/// it stretches to any chassis), with the cockpit (and a pickup's bed)
/// cut into its top as tubs, and what stands on it: a roof on pillars, a
/// dome, a roll bar, glass, a hover-kart's bumper ring.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'layout.dart';
import 'paint.dart';

/// One station of a body: at [t] (0 the back, 1 the front of the mount),
/// its top [h] metres above the base, and its half widths at the top and
/// the bottom as shares of the mount's.
class Station {
  const Station(this.t, this.h, this.wt, this.wb);
  final double t, h, wt, wb;
}

enum Cabin { none, rollbar, roof, dome }

class BodySpec {
  const BodySpec(
    this.id,
    this.stations, {
    this.cabin = Cabin.none,
    this.roofToTail = false,
    this.bed = false,
    this.ring = false,
  });
  final String id;
  final List<Station> stations;
  final Cabin cabin;

  /// The roof reaches the back (a van), not just over the seats.
  final bool roofToTail;

  /// A pickup's open bed behind the cab.
  final bool bed;

  /// A bumper ring round the base (the hover-kart).
  final bool ring;
}

const bodySpecs = <String, BodySpec>{
  'kart': BodySpec('kart', [
    Station(0, .15, .72, .66),
    Station(.07, .2, .86, .8),
    Station(.6, .21, .9, .84),
    Station(.85, .17, .8, .74),
    Station(1, .09, .55, .5),
  ]),
  'sports': BodySpec('sports', [
    Station(0, .26, .86, .8),
    Station(.06, .3, .94, .88),
    Station(.55, .3, .95, .9),
    Station(.8, .24, .9, .84),
    Station(1, .13, .7, .64),
  ], cabin: Cabin.rollbar),
  'pickup': BodySpec(
    'pickup',
    [
      Station(0, .34, .92, .9),
      Station(.04, .36, .96, .94),
      Station(.75, .36, .96, .94),
      Station(.92, .32, .92, .9),
      Station(1, .22, .85, .82),
    ],
    cabin: Cabin.roof,
    bed: true,
  ),
  'van': BodySpec(
    'van',
    [
      Station(0, .42, .95, .92),
      Station(.03, .44, .97, .95),
      Station(.85, .42, .97, .95),
      Station(1, .3, .9, .88),
    ],
    cabin: Cabin.roof,
    roofToTail: true,
  ),
  'bug': BodySpec('bug', [
    Station(0, .18, .7, .6),
    Station(.12, .28, .85, .75),
    Station(.5, .32, .92, .8),
    Station(.8, .27, .86, .74),
    Station(1, .12, .6, .5),
  ], cabin: Cabin.dome),
  'speedboat': BodySpec('speedboat', [
    Station(0, .24, .9, .7),
    Station(.2, .26, .94, .72),
    Station(.6, .28, .9, .66),
    Station(.85, .3, .6, .4),
    Station(1, .34, .08, .04),
  ]),
  'cabin': BodySpec('cabin', [
    Station(0, .28, .9, .72),
    Station(.2, .3, .94, .74),
    Station(.6, .32, .9, .68),
    Station(.85, .34, .6, .42),
    Station(1, .38, .08, .04),
  ], cabin: Cabin.roof),
  'monster': BodySpec(
    'monster',
    [
      Station(0, .42, 1, .98),
      Station(.04, .46, 1, 1),
      Station(.72, .46, 1, 1),
      Station(.9, .4, .98, .96),
      Station(1, .3, .94, .92),
    ],
    cabin: Cabin.roof,
    bed: true,
  ),
  'hover': BodySpec('hover', [
    Station(0, .12, .62, .62),
    Station(.1, .18, .74, .72),
    Station(.5, .2, .78, .76),
    Station(.9, .17, .74, .72),
    Station(1, .1, .6, .6),
  ], ring: true),
  'pod': BodySpec(
    'pod',
    [
      Station(0, .3, .8, .7),
      Station(.1, .4, .9, .8),
      Station(.55, .42, .95, .85),
      Station(.85, .34, .88, .78),
      Station(1, .2, .7, .6),
    ],
    cabin: Cabin.dome,
    roofToTail: true,
  ),
};

/// A hole cut into the body's top: [x0]..[x1] along, [hw] each side,
/// its floor at [floorY].
class Hole {
  const Hole(this.x0, this.x1, this.hw, this.floorY);
  final double x0, x1, hw, floorY;
  bool covers(double x) => x > x0 + 1e-6 && x < x1 - 1e-6;
}

/// A body built to a mount, and where things can go on it.
class BodyShape {
  BodyShape(this.spec, this.mount) {
    _plan();
  }
  final BodySpec spec;
  final Mount mount;

  late final Hole cockpit;
  Hole? bed;

  /// The roof (null: none): along X, its underside, its top at the
  /// middle and its half width.
  double? roofX0, roofX1, roofTop, roofHalfW;
  bool get hasRoof => roofX0 != null;
  bool get flatRoof => hasRoof && spec.cabin == Cabin.roof;

  /// How far bumpers and the like keep off the ends (a ring is in the
  /// way).
  double get endPad => spec.ring ? 0.12 : 0;

  double get x0 => mount.x0;
  double get x1 => mount.x1;
  double get baseY => mount.baseY;

  /// The shell's top, half width at the top and at the bottom at [x].
  (double, double, double) at(double x) {
    final m = mount, st = spec.stations;
    final t = ((x - m.x0) / m.length).clamp(0.0, 1.0);
    var i = 0;
    while (i + 2 < st.length && st[i + 1].t < t) {
      i++;
    }
    final a = st[i], b = st[i + 1];
    final k = ((t - a.t) / (b.t - a.t)).clamp(0.0, 1.0);
    double lerp(double p, double q) => p + (q - p) * k;
    var wt = lerp(a.wt, b.wt) * m.halfW, wb = lerp(a.wb, b.wb) * m.halfW;
    final h = lerp(a.h, b.h);
    // Wide enough round the holes for their walls.
    for (final hole in [cockpitOrNull, bed]) {
      if (hole != null && x >= hole.x0 - 1e-6 && x <= hole.x1 + 1e-6) {
        wt = math.max(wt, hole.hw + 0.06);
        wb = math.max(wb, hole.hw + 0.045);
      }
    }
    return (m.baseY + h, wt, wb);
  }

  Hole? cockpitOrNull;

  double topAt(double x) => at(x).$1;
  double widthAt(double x) => at(x).$2;

  /// The highest the top gets over [xa]..[xb] (something set on it
  /// stands clear of all of it).
  double topOver(double xa, double xb) {
    var y = -1e9;
    for (var i = 0; i <= 8; i++) {
      final x = xa + (xb - xa) * i / 8;
      y = math.max(y, standAt(x));
    }
    return y;
  }

  /// What something set down at [x] stands on: the roof where there is
  /// one, else the shell.
  double standAt(double x) {
    if (hasRoof && x >= roofX0! && x <= roofX1!) return roofTopAt(x);
    return topAt(x);
  }

  double roofTopAt(double x) {
    if (!hasRoof) return topAt(x);
    if (spec.cabin == Cabin.dome) {
      final k = _domeK(x);
      return mount.roofY + 0.04 + 0.12 * k;
    }
    return roofTop!;
  }

  double _domeK(double x) {
    final a = roofX0!, b = roofX1!;
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return math.sin(t * math.pi).clamp(0.0, 1.0);
  }

  void _plan() {
    final m = mount;
    cockpitOrNull = cockpit = Hole(m.ck0, m.ck1, m.ckHalfW, m.floorY);
    if (spec.bed) {
      final bx0 = m.x0 + 0.12, bx1 = m.ck0 - 0.1;
      if (bx1 - bx0 >= 0.2) {
        var w = 1e9;
        for (var i = 0; i <= 6; i++) {
          w = math.min(w, widthAt(bx0 + (bx1 - bx0) * i / 6));
        }
        bed = Hole(bx0, bx1, w - 0.07, m.baseY + 0.05);
      }
    }
    if (spec.cabin == Cabin.roof || spec.cabin == Cabin.dome) {
      roofX1 = m.ck1 - 0.01;
      roofX0 = spec.roofToTail ? m.x0 + 0.05 : m.ck0 + 0.01;
      var w = 1e9;
      for (final x in pillarXs) {
        w = math.min(w, widthAt(x));
      }
      roofHalfW = w - 0.012;
      roofTop = m.roofY + 0.06;
    }
  }

  /// Where the roof's pillars stand along X (front, middle, back).
  List<double> get pillarXs => [
    mount.ck1 - 0.045,
    mount.ck0 + 0.045,
    if (spec.roofToTail) mount.x0 + 0.09,
  ];

  /// The pillars' middle across at [x] (each side).
  double pillarZ(double x) => widthAt(x) - 0.035;

  /// The stations the shell is built through: the spec's, and the
  /// holes' ends.
  List<double> get _xs {
    final m = mount;
    final xs = <double>{
      for (final s in spec.stations) m.x0 + s.t * m.length,
      cockpit.x0,
      cockpit.x1,
      if (bed != null) ...[bed!.x0, bed!.x1],
    }.toList()..sort();
    return xs;
  }

  /// Builds the shell into [f] (and the paint's frame round it).
  void buildShell(Facets f, PaintFrame paint) {
    final xs = _xs;
    final holes = [cockpit, ?bed];
    Hole? holeOver(double a, double b) {
      for (final h in holes) {
        if (h.covers((a + b) / 2)) return h;
      }
      return null;
    }

    final base = baseY;
    final midY = base + 0.05;
    for (var i = 0; i + 1 < xs.length; i++) {
      final xa = xs[i], xb = xs[i + 1];
      final (ta, wta, wba) = at(xa);
      final (tb, wtb, wbb) = at(xb);
      final xm = (xa + xb) / 2;
      final inside = Vector3(xm, midY, 0);
      // Sides.
      for (final s in [1.0, -1.0]) {
        f.face(
          [
            Vector3(xa, ta, s * wta),
            Vector3(xb, tb, s * wtb),
            Vector3(xb, base, s * wbb),
            Vector3(xa, base, s * wba),
          ],
          s > 0 ? paint.sideR : paint.sideL,
          inside: inside,
        );
      }
      // Bottom.
      f.face(
        [
          Vector3(xa, base, -wba),
          Vector3(xb, base, -wbb),
          Vector3(xb, base, wbb),
          Vector3(xa, base, wba),
        ],
        flat(Atlas.under),
        inside: Vector3(xm, base + 1, 0),
      );
      // Top, round a hole.
      final hole = holeOver(xa, xb);
      if (hole == null) {
        f.face(
          [
            Vector3(xa, ta, -wta),
            Vector3(xb, tb, -wtb),
            Vector3(xb, tb, wtb),
            Vector3(xa, ta, wta),
          ],
          paint.top,
          inside: inside,
        );
        continue;
      }
      final hw = hole.hw, fy = hole.floorY;
      for (final s in [1.0, -1.0]) {
        f.face(
          [
            Vector3(xa, ta, s * wta),
            Vector3(xb, tb, s * wtb),
            Vector3(xb, tb, s * hw),
            Vector3(xa, ta, s * hw),
          ],
          paint.top,
          inside: Vector3(xm, (ta + tb) / 2 - 1, s * (hw + wta) / 2),
        );
        // The tub's side wall, facing into the hole.
        f.face(
          [
            Vector3(xa, ta, s * hw),
            Vector3(xb, tb, s * hw),
            Vector3(xb, fy, s * hw),
            Vector3(xa, fy, s * hw),
          ],
          flat(Atlas.tub),
          inside: Vector3(xm, (ta + fy) / 2, s * (hw + 1)),
        );
      }
      f.face(
        [
          Vector3(xa, fy, -hw),
          Vector3(xb, fy, -hw),
          Vector3(xb, fy, hw),
          Vector3(xa, fy, hw),
        ],
        flat(Atlas.tub),
        inside: Vector3(xm, fy - 1, 0),
      );
    }
    // The tubs' end walls.
    for (final h in holes) {
      for (final (x, s) in [(h.x0, -1.0), (h.x1, 1.0)]) {
        final t = topAt(x);
        f.face(
          [
            Vector3(x, t, -h.hw),
            Vector3(x, t, h.hw),
            Vector3(x, h.floorY, h.hw),
            Vector3(x, h.floorY, -h.hw),
          ],
          flat(Atlas.tub),
          inside: Vector3(x + s, (t + h.floorY) / 2, 0),
        );
      }
    }
    // The ends.
    for (final (x, s) in [(xs.first, -1.0), (xs.last, 1.0)]) {
      final (t, wt, wb) = at(x);
      f.face(
        [
          Vector3(x, t, -wt),
          Vector3(x, t, wt),
          Vector3(x, base, wb),
          Vector3(x, base, -wb),
        ],
        s > 0 ? paint.front : paint.back,
        inside: Vector3(x - s, (t + base) / 2, 0),
      );
    }
  }

  /// The roof, its pillars, the roll bar or the ring into [f] (painted
  /// like the body) and its glass into [glass].
  void buildCabin(Facets f, Facets glass, PaintFrame paint) {
    final m = mount;
    if (spec.ring) _ring(f);
    switch (spec.cabin) {
      case Cabin.none:
        return;
      case Cabin.rollbar:
        final x = m.ck0 + 0.045;
        final z = pillarZ(x);
        final top = m.cushionY + 0.78;
        for (final s in [1.0, -1.0]) {
          f.box(
            Vector3(
              x - 0.025,
              topOver(x - 0.025, x + 0.025) + flushGap,
              s * z - 0.02,
            ),
            Vector3(x + 0.025, top, s * z + 0.02),
            flat(Atlas.trim),
          );
        }
        f.box(
          Vector3(x - 0.03, top + flushGap, -z - 0.03),
          Vector3(x + 0.03, top + flushGap + 0.05, z + 0.03),
          flat(Atlas.trim),
        );
        return;
      case Cabin.roof || Cabin.dome:
        final rY = m.roofY;
        for (final x in pillarXs) {
          final z = pillarZ(x);
          for (final s in [1.0, -1.0]) {
            f.box(
              Vector3(
                x - 0.025,
                topAt(x) + flushGap + _slopeLift(x),
                s * z - 0.02,
              ),
              Vector3(x + 0.025, rY - flushGap, s * z + 0.02),
              null,
            );
          }
        }
        final a = roofX0!, b = roofX1!, hw = roofHalfW!;
        if (spec.cabin == Cabin.roof) {
          f.box(Vector3(a, rY, -hw), Vector3(b, roofTop!, hw), null);
        } else {
          const n = 7;
          f.loft([
            for (var i = 0; i <= n; i++)
              () {
                final x = a + (b - a) * i / n;
                final k = _domeK(x);
                final w = hw * (0.9 + 0.1 * k);
                final crown = 0.04 + 0.12 * k;
                return [
                  Vector3(x, rY, -w),
                  Vector3(x, rY + crown * 0.55, -w * 0.92),
                  Vector3(x, rY + crown, -w * 0.55),
                  Vector3(x, rY + crown, w * 0.55),
                  Vector3(x, rY + crown * 0.55, w * 0.92),
                  Vector3(x, rY, w),
                ];
              }(),
          ], null);
        }
        // The windscreen between the front pillars.
        final px = pillarXs.first;
        final gz = pillarZ(px) - 0.02 - 0.004;
        pane(
          glass,
          m.ck1 - 0.012,
          topAt(m.ck1 - 0.012) + flushGap,
          m.ck1 - 0.11,
          rY - flushGap,
          gz,
        );
    }
  }

  /// How much higher a pillar's foot must be than the top at [x] so it
  /// clears the slope under it.
  double _slopeLift(double x) {
    final y0 = topAt(x - 0.025), y1 = topAt(x + 0.025), y = topAt(x);
    return math.max(0.0, math.max(y0, y1) - y);
  }

  /// The hover-kart's ring: a tube round the base.
  void _ring(Facets f) {
    final m = mount;
    final a = m.length / 2 + 0.06, b = m.halfW * 0.8 + 0.06;
    final cx = (m.x0 + m.x1) / 2, y = m.baseY + 0.05;
    const n = 28, r = 0.045, k = 6;
    final path = <Vector3>[], rings = <List<Vector3>>[];
    for (var i = 0; i < n; i++) {
      final t = i / n * 2 * math.pi;
      final c = math.cos(t), s = math.sin(t);
      // A rounded rectangle (a superellipse).
      final px = a * c.sign * math.pow(c.abs(), 0.4);
      final pz = b * s.sign * math.pow(s.abs(), 0.4);
      final p = Vector3(cx + px, y, pz);
      path.add(p);
      // The way out from the middle, flat.
      final out = Vector3(px / a / a, 0, pz / b / b).normalized();
      rings.add([
        for (var j = 0; j < k; j++)
          p +
              out * (r * math.cos(j / k * 2 * math.pi)) +
              Vector3(0, r * math.sin(j / k * 2 * math.pi), 0),
      ]);
    }
    f.tubeLoop(rings, path, flat(Atlas.accent));
  }
}

/// A pane of glass: a slanted sheet from its foot at ([x0], [y0]) to its
/// head at ([x1], [y1]), [hw] each side, its two faces 6 mm apart.
void pane(Facets g, double x0, double y0, double x1, double y1, double hw) {
  const t = 0.006;
  List<Vector3> ring(double z) => [
    Vector3(x0, y0, z),
    Vector3(x1, y1, z),
    Vector3(x1 - t, y1, z),
    Vector3(x0 - t, y0, z),
  ];
  g.loft([ring(-hw), ring(hw)], flat(Atlas.glass));
}
