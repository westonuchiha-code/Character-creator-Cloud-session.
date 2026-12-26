/// The sides and aero parts, built: every part is made from the body's
/// mounts alone (the sills' lines, the arches, the mirror points, the
/// doors' and the hatch's windows, the bonnet with its crown, the roof's
/// edges, the deck), so one builder serves every body. What stands on a
/// panel that opens (a scoop on the bonnet, a wing or louvres on the
/// hatch, a visor or a mirror on a door) is that panel's and moves with
/// it.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'aero.dart';
import 'kit_build.dart' show KitSkin;

/// A smoke visor's tint.
const smokeVisor = 0xFF4A4448;

/// The aero parts [a] on a body with the mounts [m]: their pieces, in
/// car space. [movers]: the parts of the body that open (by id); a piece
/// that stands on one names it.
List<CarPiece> buildAero(
  AeroSpec a,
  CarMounts m,
  KitSkin skin, {
  Set<String> movers = const {},
  Map<String, (double, double)> lids = const {},
}) => (_Aero(a, m, skin, movers, lids)..all()).finish();

final _trim = Fitted(Atlas.trim), _black = Fitted(Atlas.well);
final _chrome = Fitted(Atlas.chrome), _iron = Fitted(Atlas.iron);
final _alloy = Fitted(Atlas.alloy);
const _fin = Fitted(Atlas.aero), _tread = Fitted(Atlas.tread8);
final _none = Mapped((_) => (0.0, 0.0));
final _up = Vector3(0, 1, 0);

/// A tube's section: [n] sides, a flat one on top.
List<(double, double)> _round(double r, int n) => [
  for (var i = 0; i < n; i++)
    (
      r * math.cos(math.pi / 2 + (i + 0.5) * 2 * math.pi / n),
      r * math.sin(math.pi / 2 + (i + 0.5) * 2 * math.pi / n),
    ),
];

List<(double, double)> _rect(double a0, double a1, double b0, double b1) => [
  (a0, b0),
  (a1, b0),
  (a1, b1),
  (a0, b1),
];

/// The section [profile] carried along [path], mitred at its corners. A
/// profile point is (across the path: along tangent x [ref]; along
/// [ref]).
List<List<Vector3>> _rings(
  List<Vector3> path,
  Vector3 ref,
  List<(double, double)> profile, {
  bool closed = false,
}) {
  final n = path.length;
  Vector3 dir(int i) => (path[(i + 1) % n] - path[i % n]).normalized();
  final rings = <List<Vector3>>[];
  for (var i = 0; i < n; i++) {
    final tin = (closed || i > 0) ? dir(i - 1 + n) : dir(i);
    final tout = (closed || i + 1 < n) ? dir(i) : tin;
    var t = tin + tout;
    t = t.length < 1e-6 ? tout : t.normalized();
    final side = t.cross(ref).normalized();
    final was = tin.cross(ref).normalized();
    final k = 1 / math.max(0.3, side.dot(was));
    rings.add([
      for (final (a, b) in profile) path[i] + side * (a * k) + ref * b,
    ]);
  }
  if (closed) rings.add(rings.first);
  return rings;
}

/// [path] with points added so that no stretch is over [most] long.
List<Vector3> _cut(List<Vector3> path, double most) {
  final out = <Vector3>[];
  for (final p in path) {
    if (out.isNotEmpty) {
      final d = (p - out.last).length;
      if (d < 1e-5) continue;
      final n = (d / most).ceil();
      final from = out.last;
      for (var i = 1; i < n; i++) {
        out.add(from + (p - from) * (i / n));
      }
    }
    out.add(p);
  }
  return out;
}

/// A box in the frame ([a], [u], [n]) at [o]; [skip]: faces left out, by
/// name ('-a', '+a', '-u', '+u', '-n', '+n'); [covers]: a face's own.
void _block(
  Facets f,
  Vector3 o,
  Vector3 a,
  Vector3 u,
  Vector3 n,
  double a0,
  double a1,
  double u0,
  double u1,
  double n0,
  double n1,
  Cover? cover, {
  Set<String> skip = const {},
  Map<String, Cover> covers = const {},
  bool lamp = false,
}) {
  Vector3 v(double x, double y, double z) => o + a * x + u * y + n * z;
  void face(String id, List<Vector3> p, Vector3 out) {
    if (skip.contains(id)) return;
    f.face(p, covers[id] ?? cover, toward: out, lamp: lamp);
  }

  face('+a', [v(a1, u1, n1), v(a1, u1, n0), v(a1, u0, n0), v(a1, u0, n1)], a);
  face('-a', [v(a0, u1, n0), v(a0, u1, n1), v(a0, u0, n1), v(a0, u0, n0)], -a);
  face('+u', [v(a0, u1, n0), v(a1, u1, n0), v(a1, u1, n1), v(a0, u1, n1)], u);
  face('-u', [v(a0, u0, n1), v(a1, u0, n1), v(a1, u0, n0), v(a0, u0, n0)], -u);
  face('+n', [v(a0, u1, n1), v(a1, u1, n1), v(a1, u0, n1), v(a0, u0, n1)], n);
  face('-n', [v(a1, u1, n0), v(a0, u1, n0), v(a0, u0, n0), v(a1, u0, n0)], -n);
}

/// A panel as parts stand on it: [d] from its hinge towards its nose,
/// [z] across, [h] off its skin (which may be crowned).
class _Lid {
  _Lid(this.mount) {
    hinge = (mount.hingeFrom! + mount.hingeTo!) / 2.0;
    var far = -1.0;
    for (final p in mount.outline) {
      far = math.max(far, (p.x - hinge.x).abs());
    }
    final nose = [
      for (final p in mount.outline)
        if ((p.x - hinge.x).abs() > far - 0.02) p,
    ];
    final mid =
        nose.fold(Vector3.zero(), (s, p) => s + p) / nose.length.toDouble();
    final to = Vector3(mid.x - hinge.x, mid.y - hinge.y, 0);
    length = to.length;
    fwd = to.normalized();
    n = Vector3(-fwd.y, fwd.x, 0);
    if (n.y < 0) n = -n;
    half = mount.outline.map((p) => p.z.abs()).reduce(math.max);
    // (A panel that curves along its length: how far its edge stands
    // over the straight line from hinge to nose.)
    rise = [
      for (final p in mount.outline)
        if (p.z.abs() > half - 0.02) ((p - hinge).dot(fwd), (p - hinge).dot(n)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
  }
  final PanelMount mount;
  late final Vector3 hinge, fwd;
  late Vector3 n;
  late final double length, half;
  late final List<(double, double)> rise;

  /// How far the panel stands over its hinge-to-nose line [d] along.
  double riseAt(double d) {
    if (rise.length < 3) return 0;
    if (d <= rise.first.$1) return rise.first.$2;
    for (var i = 0; i + 1 < rise.length; i++) {
      final (d0, h0) = rise[i];
      final (d1, h1) = rise[i + 1];
      if (d <= d1 && d1 > d0) return h0 + (h1 - h0) * (d - d0) / (d1 - d0);
    }
    return rise.last.$2;
  }

  Vector3 at(double d, double z, [double h = 0]) =>
      hinge + fwd * d + Vector3(0, mount.crownAt(z), z) + n * (h + riseAt(d));
}

class _Aero {
  _Aero(this.a, this.m, this.skin, this.movers, this.lids);
  final AeroSpec a;
  final CarMounts m;
  final KitSkin skin;
  final Set<String> movers;

  /// How far along the car each lid that opens reaches (by its mover's
  /// id: the hatch, a boot lid, the cover over a rear engine).
  final Map<String, (double, double)> lids;

  final _facets = <String, Facets>{};
  final _paint = <String>{};
  final _clear = <String, int>{};
  final _mover = <String, String>{};

  /// The piece called [name]. [mover]: the panel it stands on (if the
  /// body has it as a moving part). [fin]: it is in the aero finish
  /// (painted with the body when that is the finish).
  Facets f(
    String name, {
    String? mover,
    bool paint = false,
    bool fin = false,
    int? clear,
  }) {
    if (paint || (fin && a.finish == AeroFinish.paint)) _paint.add(name);
    if (clear != null) _clear[name] = clear;
    if (mover != null && movers.contains(mover)) _mover[name] = mover;
    return _facets[name] ??= Facets(page: pageTexels.toDouble())
      ..byNormal = skin.byNormal;
  }

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(
          e.key,
          e.value.build(),
          extra: true,
          glass: _clear.containsKey(e.key),
          tint: _clear[e.key],
          paint: _paint.contains(e.key),
          mover: _mover[e.key],
        ),
  ];

  void all() {
    skirts();
    overfenders();
    mirrors();
    visors();
    bonnet();
    wing();
    louvres();
    roof();
    snorkel();
  }

  // --- Side skirts --------------------------------------------------------

  /// How far a skirt stops short of the arches (a flare's leg stands
  /// there).
  static const _skirtInset = 0.065;

  void skirts() {
    if (a.skirts == SideSkirts.none) return;
    for (final side in [CarSide.right, CarSide.left]) {
      final sill = m.find(MountKind.sill, side);
      if (sill is! LineMount || sill.length < 0.5) continue;
      final o = sill.outward.normalized();
      final l0 = sill.line.first, l1 = sill.line.last;
      final along = (l1 - l0).normalized();
      final len = (l1 - l0).length;
      final gh = sill.groundHeight;
      // A point of the skirt: [t] along the sill, at the height [y],
      // [off] out of the body's side.
      Vector3 p(double t, double y, double off) =>
          l0 + along * t + _up * (y - l0.y) + o * off;
      const gap = 0.005;
      final t0 = _skirtInset, t1 = len - _skirtInset;
      final name = 'skirt.${side.name}';
      // An open section carried along the sill (its back, against the
      // body, left out), capped at its ends.
      void slab(Facets f, List<(double, double)> section, Cover? cover) {
        final ts = [
          for (final v in _cut([Vector3(t0, 0, 0), Vector3(t1, 0, 0)], 0.62))
            v.x,
        ];
        List<Vector3> ring(double t) => [
          for (final (off, y) in section) p(t, y, off),
        ];
        final inside = section.fold(0.0, (s, e) => s + e.$2) / section.length;
        for (var i = 0; i + 1 < ts.length; i++) {
          final r0 = ring(ts[i]), r1 = ring(ts[i + 1]);
          final mid = p((ts[i] + ts[i + 1]) / 2, inside, 0);
          for (var k = 0; k + 1 < section.length; k++) {
            final q = [r0[k], r1[k], r1[k + 1], r0[k + 1]];
            final c = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0;
            f.face(q, cover, toward: c - mid);
          }
        }
        f.face(ring(t0), cover, toward: -along);
        f.face(ring(t1), cover, toward: along);
      }

      switch (a.skirts) {
        case SideSkirts.none:
          break;
        case SideSkirts.plain:
          final top = l0.y + 0.035, bot = gh - 0.035;
          slab(f(name, paint: true), [
            (gap, top),
            (0.03, top - 0.012),
            (0.03, bot),
            (gap, bot),
          ], null);
        case SideSkirts.aero:
          final top = l0.y + 0.035, bot = gh - 0.055;
          final s = f(name, fin: true);
          slab(s, [
            (gap, top),
            (0.022, top - 0.01),
            (0.06, bot + 0.022),
            (0.06, bot),
            (gap, bot),
          ], _fin);
          // The fin before the rear wheel, standing on the skirt's
          // shoulder.
          List<Vector3> fin(double off) => [
            p(t1 - 0.2, top - 0.006, off),
            p(t1, top - 0.006, off),
            p(t1, top + 0.075, off),
            p(t1 - 0.05, top + 0.075, off),
          ];
          s.loft([fin(0.03), fin(0.042)], _fin);
        case SideSkirts.stepBar:
          // A round tube on two brackets, a tread pad over each.
          const r = 0.03, off = 0.085;
          final y = gh - 0.02;
          final bar = f(name);
          bar.loft(
            _rings(
              _cut([p(t0, y, off), p(t1, y, off)], 0.85),
              o,
              // (Across the path: up or down; along [o]: out.)
              _round(r, 6),
            ),
            _chrome,
            cap: _black,
          );
          for (final t in [t0 + 0.24 * (t1 - t0), t0 + 0.76 * (t1 - t0)]) {
            _block(
              bar,
              p(t, y, 0),
              along,
              _up,
              o,
              -0.022,
              0.022,
              -0.012,
              0.012,
              -0.01,
              off - r * 0.87 - flushGap,
              _iron,
              skip: const {'-n', '+n'},
            );
            final top = y + r * 0.866 + flushGap;
            bar.face(
              [
                p(t - 0.15, top, off - 0.014),
                p(t + 0.15, top, off - 0.014),
                p(t + 0.15, top, off + 0.014),
                p(t - 0.15, top, off + 0.014),
              ],
              _tread,
              toward: _up,
            );
          }
        case SideSkirts.rockSliders:
          // A box rail tucked under the sill, a tube kicked out from it.
          final rail = f(name);
          final y1 = gh - flushGap, y0 = gh - 0.055;
          slab(rail, [
            (-0.02, y1),
            (0.035, y1),
            (0.035, y0),
            (-0.02, y0),
          ], _iron);
          const r = 0.025, off = 0.105;
          final y = gh - 0.03, in0 = 0.035 + flushGap + r;
          rail.loft(
            _rings(
              [
                p(t0 + 0.04, y, in0),
                p(t0 + 0.16, y, off),
                p(t1 - 0.16, y, off),
                p(t1 - 0.04, y, in0),
              ],
              _up,
              _round(r, 4),
            ),
            _iron,
            cap: _black,
          );
      }
    }
  }

  // --- Overfenders --------------------------------------------------------

  /// The body's half width at ([x], [y]) round [arch]: its side, tucked
  /// in low down, cut off round a corner (from the bumper's section).
  double _bodyZ(ArchMount arch, double x, double y) {
    final zs = _sideZ(arch, y);
    final bm = m.find(
      arch.axle == Axle.front ? MountKind.bumperF : MountKind.bumperR,
    );
    if (bm is! BumperMount) return zs;
    // (Only the arch's end toward the bumper: a cab-over's front arch
    // has its bumper ahead and the sill behind.)
    final toward = bm.outward.x < 0 ? -1.0 : 1.0;
    if ((x - arch.hub.x) * toward < 0) return zs;
    final secs = bm.sections;
    var s = secs.last;
    var side = zs;
    if (y <= secs.last.y) {
      s = secs.first;
      for (var i = 0; i + 1 < secs.length; i++) {
        if (y >= secs[i].y) s = secs[i];
      }
      side = math.min(zs, s.end.z);
    }
    final sx = bm.outward.x < 0 ? -1.0 : 1.0;
    final cx = sx * s.out;
    if ((cx - s.end.x).abs() < 1e-6 || (x - s.end.x) * sx <= 0) return side;
    final t = ((x - s.end.x) / (cx - s.end.x)).clamp(0.0, 1.0);
    return side + (math.min(s.half, side) - side) * t;
  }

  /// The body's side round [arch] at height [y]: out to the arch's room,
  /// or further where the side leans out lower down.
  static double _sideZ(ArchMount arch, double y) =>
      math.max(arch.hub.z.abs() + arch.maxWheelWidth / 2, arch.skinAt(y));

  void overfenders() {
    final kind = a.overfenders;
    if (kind == Overfenders.none) return;
    if (kind == Overfenders.skirts) return fenderSkirts();
    const steps = 4, legBand = 0.028;
    final w = kind.stands;
    final band = switch (kind) {
      Overfenders.box => 0.1,
      Overfenders.fatRear => 0.085,
      Overfenders.bubble => 0.07,
      Overfenders.offroad => 0.06,
      Overfenders.rivetedSlim => 0.045,
      Overfenders.rivetedWide => 0.085,
      _ => 0.058,
    };
    for (final arch in m.arches) {
      if (kind.rearOnly && arch.axle == Axle.front) continue;
      final k = arch.side.sign;
      final hub = arch.hub;
      final zs = hub.z.abs() + arch.maxWheelWidth / 2;
      final rv = arch.archRadius / math.cos(math.pi / (2 * steps)) + 0.002;
      final sill = m.find(MountKind.sill, arch.side);
      // (A sill above the hub, a truck's: the legs still run down; one
      // just under it: they stop at the body's foot.)
      final ground =
          (sill is LineMount ? sill.groundHeight : hub.y - 0.45 * rv) + 0.004;
      final yb = ground < hub.y ? ground : hub.y - 0.03;
      // (A box flare stands well off the side: where a hinged door's
      // foot lies over part of the arch, the flare keeps under its shut
      // line there; over the door, the door would swing through it. A
      // door cut right round the arch, as a cab-over's, clears it as
      // it opens.)
      final shut = <(double, double, double)>[];
      if (kind == Overfenders.box || kind == Overfenders.rivetedWide) {
        for (final d in m.all) {
          if (d is! DoorMount || d.side != arch.side || d.cut.isEmpty) continue;
          if (d.door != DoorKind.hinged) continue;
          final x0 = d.cut.map((p) => p.x).reduce(math.min);
          final x1 = d.cut.map((p) => p.x).reduce(math.max);
          final r = arch.archRadius * 0.6;
          if (arch.hub.x - r > x0 && arch.hub.x + r < x1) continue;
          // (Only a door whose foot is up over the arch: one that runs
          // down beside the wheel ends where the flare's leg does.)
          final low = d.cut.map((p) => p.y).reduce(math.min);
          if (low < arch.hub.y + 0.6 * arch.archRadius) continue;
          shut.add((x0, x1, low));
        }
      }
      final fl = f(
        'flare.${arch.axle.name}.${arch.side.name}',
        fin: kind != Overfenders.offroad,
      );
      // Round the arch: down the front leg, over the top, down the back
      // leg. Each ring: (radius, how far out of the body's side or, at
      // the outer edge, out past the arch's side).
      // (A bumper that wraps back past the arch's end, a cab-over's at
      // its nose: the flare starts over it, not through it.)
      final bumper = m.find(hub.x > 0 ? MountKind.bumperF : MountKind.bumperR);
      var clearX = double.infinity, clearY = -double.infinity;
      if (bumper is BumperMount) {
        for (final sec in bumper.sections) {
          clearX = math.min(clearX, sec.end.x.abs());
          clearY = math.max(clearY, sec.y);
        }
      }
      final rings = <List<Vector3>>[];
      final mids = <Vector3>[];
      void ring(double c, double s, double y0, double bw) {
        final x = hub.x + c * (rv + bw);
        // (Under a door's foot: no higher than its shut line.)
        double under(double x, double y) {
          for (final (x0, x1, low) in shut) {
            if (x > x0 - 0.01 && x < x1 + 0.01 && y > low - 0.03) {
              return low - 0.03;
            }
          }
          return y;
        }

        if (x.abs() > clearX &&
            x.abs() > hub.x.abs() &&
            y0 + s * rv < clearY + 0.01) {
          return;
        }
        Vector3 on(double rad, double dz) {
          final x = hub.x + c * rad, y = under(x, y0 + s * rad);
          return Vector3(x, y, k * (_bodyZ(arch, x, y) + dz));
        }

        Vector3 out(double rad, double dz) {
          final y = under(hub.x + c * rad, y0 + s * rad);
          return Vector3(hub.x + c * rad, y, k * (_sideZ(arch, y) + dz));
        }

        // (A box flare: its outer edge square at the shoulders.)
        final sq = math.min(
          1.3,
          1 / math.max(c.abs(), s.abs()).clamp(0.5, 1.0),
        );
        rings.add(switch (kind) {
          Overfenders.box => [
            on((rv + bw) * sq, 0.004),
            out((rv + bw) * sq - 0.016, w),
            out(rv + 0.004, w - 0.004),
            on(rv, 0.003),
          ],
          _ when kind.isRiveted => [
            on(rv + bw, 0.004),
            on(rv + bw - 0.02, 0.007),
            out(rv + 0.008, w),
            on(rv, 0.003),
          ],
          Overfenders.offroad => [
            on(rv + bw, 0.004),
            out(rv + bw - 0.012, w),
            out(rv + 0.004, w - 0.003),
            on(rv, 0.003),
          ],
          _ => [
            on(rv + bw, 0.004),
            out(rv + 0.5 * bw, 0.8 * w),
            out(rv + 0.006, w),
            on(rv, 0.003),
          ],
        });
        // (Inside the flare: under its skin, at the body's side.)
        mids.add(
          Vector3(
            hub.x + c * (rv + 0.3 * bw),
            y0 + s * (rv + 0.3 * bw),
            k * (zs + 0.2 * w),
          ),
        );
      }

      ring(1, 0, yb, legBand);
      for (var j = 0; j <= steps; j++) {
        final t = math.pi * j / steps;
        ring(
          math.cos(t),
          math.sin(t),
          hub.y,
          legBand + (band - legBand) * math.sin(t),
        );
      }
      ring(-1, 0, yb, legBand);
      final face = kind == Overfenders.offroad ? _black : _fin;
      for (var i = 0; i + 1 < rings.length; i++) {
        final r0 = rings[i], r1 = rings[i + 1];
        final inside = (mids[i] + mids[i + 1]) / 2.0;
        for (var j = 0; j < 3; j++) {
          final q = [r0[j], r1[j], r1[j + 1], r0[j + 1]];
          final c = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0;
          if (kind.isRiveted && j == 0) {
            // The flange, a rivet in each end of every stretch of it.
            fl.face(q, const Whole(Atlas.rivet), toward: Vector3(0, 0, k));
          } else if (j == 2) {
            fl.bent(q[0], q[1], q[2], q[3], _black, toward: c - inside);
          } else {
            fl.bent(q[0], q[1], q[2], q[3], face, toward: c - inside);
          }
        }
      }
      fl.face(rings.first, face, toward: -_up);
      fl.face(rings.last, face, toward: -_up);
    }
  }

  /// Fender skirts: a cover over each rear arch, down past the hub.
  void fenderSkirts() {
    const steps = 6;
    for (final arch in m.arches) {
      if (arch.axle == Axle.front) continue;
      final k = arch.side.sign;
      final hub = arch.hub;
      final r = arch.archRadius + 0.014;
      final yb = hub.y - 0.18 * arch.archRadius;
      final fl = f('flare.${arch.axle.name}.${arch.side.name}', fin: true);
      // Round its edge: the chord's front end, over the top, the back.
      final edge = <(double, double)>[
        (hub.x + r, yb),
        for (var j = 0; j <= steps; j++)
          (
            hub.x + r * math.cos(math.pi * j / steps),
            hub.y + r * math.sin(math.pi * j / steps),
          ),
        (hub.x - r, yb),
      ];
      // (Flat, at the side's widest under it.)
      var z = 0.0;
      for (final (_, y) in edge) {
        z = math.max(z, _sideZ(arch, y));
      }
      final lip = [for (final (x, y) in edge) Vector3(x, y, k * (z + 0.003))];
      final face = [
        for (final (x, y) in edge)
          Vector3(
            hub.x + (x - hub.x) * 0.97,
            y == yb ? y : hub.y + (y - hub.y) * 0.97,
            k * (z + 0.012),
          ),
      ];
      // (In strips up from the chord: each sorts by its own middle.)
      for (var i = 0, j = face.length - 1; i + 1 < j; i++, j--) {
        fl.face(
          i + 1 == j - 1
              ? [face[i], face[i + 1], face[j]]
              : [face[i], face[i + 1], face[j - 1], face[j]],
          _fin,
          toward: Vector3(0, 0, k),
        );
      }
      for (var i = 0; i < edge.length; i++) {
        final n = (i + 1) % edge.length;
        final mid = (lip[i] + lip[n]) / 2.0;
        fl.face(
          [lip[i], lip[n], face[n], face[i]],
          _fin,
          toward: mid - Vector3(hub.x, hub.y + 0.1, mid.z),
        );
      }
    }
  }

  // --- Mirrors ------------------------------------------------------------

  /// The door a point on the body's [side] is on, as a moving part's id
  /// (null: it is on the shell).
  String? _doorAt(CarSide side, Vector3 at) {
    for (final d in m.of(MountKind.door)) {
      if (d is! DoorMount || d.side != side) continue;
      final xs = d.cut.map((p) => p.x);
      if (at.x <= xs.reduce(math.max) && at.x >= xs.reduce(math.min)) {
        return d.id;
      }
    }
    return null;
  }

  void mirrors() {
    // (A body with no panels of its own is drawn without its stock
    // mirrors.)
    if (!skin.modelled && a.mirrors == Mirrors.door) return;
    final driver = m.cabin.driverSide;
    for (final side in [CarSide.right, CarSide.left]) {
      final mount = m.find(MountKind.mirror, side);
      if (mount is! PointMount) continue;
      final k = side.sign;
      final out = Vector3(0, 0, k);
      final back = mount.facing.normalized();
      // The glass looks back and in at the driver: a little on the
      // driver's side, more across the car.
      final near = side == driver;
      final yaw = near ? 0.08 : 0.2;
      final n = back * math.cos(yaw) - out * math.sin(yaw);
      final across = out * math.cos(yaw) + back * math.sin(yaw);
      final name = 'mirror.${side.name}';
      final glass = Fitted(Atlas.mirror);
      switch (a.mirrors) {
        case Mirrors.door:
          final at = mount.at;
          final mir = f(name, mover: _doorAt(side, at));
          const stand = 0.0223;
          _block(
            mir,
            at,
            out,
            _up,
            back,
            0.002,
            stand - 0.02 * math.sin(yaw) - 0.001,
            -0.015,
            0.015,
            -0.02,
            0.02,
            _trim,
            skip: const {'-a', '+a'},
          );
          final o = at + out * stand;
          _block(
            mir,
            o,
            across,
            _up,
            n,
            0,
            0.128,
            -0.03,
            0.065,
            -0.035,
            0.035,
            _trim,
          );
          mir.face(
            [
              o + across * 0.013 + _up * 0.052 + n * 0.038,
              o + across * 0.115 + _up * 0.052 + n * 0.038,
              o + across * 0.115 - _up * 0.017 + n * 0.038,
              o + across * 0.013 - _up * 0.017 + n * 0.038,
            ],
            glass,
            toward: n,
          );
        case Mirrors.aero:
          final at = mount.at;
          final mir = f(name, mover: _doorAt(side, at), fin: true);
          const reach = 0.055;
          // A blade arm, then a wedge that tapers to its nose.
          _block(
            mir,
            at,
            out,
            _up,
            back,
            0.002,
            reach - 0.03 * math.sin(yaw) - 0.001,
            -0.007,
            0.007,
            -0.028,
            0.03,
            _fin,
            skip: const {'-a', '+a'},
          );
          final o = at + out * reach;
          List<Vector3> ring(
            double a0,
            double a1,
            double u0,
            double u1,
            double z,
          ) => [
            for (final (x, y) in _rect(a0, a1, u0, u1))
              o + across * x + _up * y + n * z,
          ];
          mir.loft([
            ring(0.012, 0.05, -0.006, 0.014, -0.085),
            ring(0, 0.125, -0.026, 0.044, 0.032),
          ], _fin);
          mir.face(
            [
              o + across * 0.01 + _up * 0.036 + n * 0.035,
              o + across * 0.115 + _up * 0.036 + n * 0.035,
              o + across * 0.115 - _up * 0.018 + n * 0.035,
              o + across * 0.01 - _up * 0.018 + n * 0.035,
            ],
            glass,
            toward: n,
          );
        case Mirrors.bus:
          // A tall mirror standing well out and forward on two long
          // stalks from the door's corner.
          final at = mount.at;
          final mir = f(name, mover: _doorAt(side, at));
          final head = at + out * 0.15 - back * 0.05 + _up * 0.03;
          for (final dy in [0.075, -0.06]) {
            mir.loft(
              _rings(
                // (To the head's inner edge, not into it.)
                [
                  at + out * flushGap + _up * (dy * 0.35),
                  head + _up * dy - across * 0.06,
                ],
                _up,
                _rect(-0.006, 0.006, -0.006, 0.006),
              ),
              _chrome,
              open: 'both',
            );
          }
          List<Vector3> ring(double z) => [
            for (final (x, y) in _rect(-0.05, 0.05, -0.105, 0.105))
              head + across * x + _up * y + n * z,
          ];
          mir.loft([ring(-0.012), ring(0.012)], _chrome);
          mir.face(
            [
              for (final (x, y) in _rect(-0.042, 0.042, -0.097, 0.097))
                head + across * x + _up * y + n * 0.016,
            ],
            glass,
            toward: n,
          );
        case Mirrors.fender:
          // On the wing's top beside the bonnet: the far one further
          // forward, where the driver sees it through the windscreen.
          final lid = m.find(MountKind.bonnet);
          if (lid is! PanelMount || lid.hingeFrom == null) continue;
          final edge = [
            for (final p in lid.outline)
              if (p.z * k >
                  0.6 * lid.outline.map((q) => q.z.abs()).reduce(math.max))
                p,
          ]..sort((p, q) => p.x.compareTo(q.x));
          if (edge.length < 2) continue;
          final rear = edge.first.x < edge.last.x == (back.x < 0)
              ? edge.first
              : edge.last;
          final nose = identical(rear, edge.first) ? edge.last : edge.first;
          // (Along the bonnet's edge as it runs, through its corners.)
          final x = rear.x + (nose.x - rear.x) * (near ? 0.5 : 0.68);
          var on = rear + (nose - rear) * (near ? 0.5 : 0.68);
          for (var i = 0; i + 1 < edge.length; i++) {
            final a = edge[i], b = edge[i + 1];
            if (x >= a.x && x <= b.x && b.x - a.x > 1e-9) {
              on = a + (b - a) * ((x - a.x) / (b.x - a.x));
            }
          }
          final foot = on + out * 0.04;
          final mir = f(name);
          final top = foot + _up * 0.15 + out * 0.028 + back * 0.02;
          mir.loft(
            _rings(
              [foot + _up * flushGap, top],
              back,
              _rect(-0.007, 0.007, -0.007, 0.007),
            ),
            _chrome,
            open: 'both',
          );
          List<Vector3> ring(double hw, double u0, double u1, double z) => [
            for (final (x, y) in _rect(-hw, hw, u0, u1))
              top + across * x + _up * y + n * z,
          ];
          mir.loft([
            ring(0.016, 0.012, 0.04, -0.05),
            ring(0.042, 0.001, 0.058, 0.02),
          ], _chrome);
          mir.face(
            [
              top + across * -0.034 + _up * 0.05 + n * 0.023,
              top + across * 0.034 + _up * 0.05 + n * 0.023,
              top + across * 0.034 + _up * 0.009 + n * 0.023,
              top + across * -0.034 + _up * 0.009 + n * 0.023,
            ],
            glass,
            toward: n,
          );
      }
    }
  }

  // --- Window visors ------------------------------------------------------

  /// A window's outward normal: [g] foot (front, back), top (back,
  /// front) on the body's [k] side.
  static Vector3 _glassOut(List<Vector3> g, double k) {
    var n = (g[1] - g[0]).cross(g[3] - g[0]).normalized();
    if (n.z * k < 0) n = -n;
    return n;
  }

  void visors() {
    if (a.visors == Visors.none) return;
    for (final side in [CarSide.right, CarSide.left]) {
      final door = sideDoor(m, side);
      if (door == null || door.glass.length != 4) continue;
      final g = door.glass;
      final n = _glassOut(g, side.sign);
      final frontTop = g[3], backTop = g[2];
      final along = (backTop - frontTop).normalized();
      final downF = (g[0] - frontTop).normalized();
      final downB = (g[1] - backTop).normalized();
      final lenF = (g[0] - frontTop).length;
      // Along the window's top and part of the way down its front edge:
      // close to the frame at its outer edge, standing off at its lip.
      const near = 0.006, far = 0.042, deep = 0.08;
      final t0 = frontTop - downF * 0.012 - along * 0.012 + n * near;
      final t1 = backTop - downB * 0.012 - along * 0.03 + n * near;
      final b1 = t1 + downB * deep + n * (far - near);
      final c = frontTop + along * 0.055 + downF * 0.055 + n * far;
      final f1 = frontTop + downF * (0.45 * lenF) - along * 0.012 + n * near;
      final f2 = f1 + along * 0.05 + n * (far - near);
      final v = f('visor.${side.name}', mover: door.id, clear: smokeVisor);
      v.bent(t0, t1, b1, c, _none, toward: n - downB * 0.3);
      v.bent(t0, c, f2, f1, _none, toward: n - along * 0.3);
    }
  }

  // --- The bonnet ---------------------------------------------------------

  /// A louvre on [lid]: a wedge that rises to its open, dark back, the
  /// dark slot it opens over ([slot] long) behind it.
  void _wedge(
    Facets f,
    _Lid lid,
    double d0,
    double d1,
    double z0,
    double z1,
    double h, {
    double slot = 0.03,
  }) {
    const g = flushGap;
    final fa = lid.at(d1, z0, g), fb = lid.at(d1, z1, g);
    final ra = lid.at(d0, z0, g), rb = lid.at(d0, z1, g);
    final ta = lid.at(d0, z0, g + h), tb = lid.at(d0, z1, g + h);
    f.face([fa, fb, tb, ta], _fin, toward: lid.n);
    f.face([ra, rb, tb, ta], _black, toward: -lid.fwd);
    f.face(
      [ra, rb, lid.at(d0 - slot, z1, g), lid.at(d0 - slot, z0, g)],
      _black,
      toward: lid.n,
    );
    f.face([fa, ra, ta], _fin, toward: Vector3(0, 0, z0 < z1 ? -1 : 1));
    f.face([fb, rb, tb], _fin, toward: Vector3(0, 0, z0 < z1 ? 1 : -1));
  }

  void bonnet() {
    if (a.bonnet == BonnetStyle.stock) return;
    final mount = m.find(MountKind.bonnet);
    if (mount is! PanelMount || mount.hingeFrom == null) return;
    final lid = _Lid(mount);
    final l = lid.length;
    const g = flushGap;
    final b = f('bonnet.addon', mover: mount.id, fin: true);
    switch (a.bonnet) {
      case BonnetStyle.stock:
        break;
      case BonnetStyle.scoop:
        // Its mouth forward under a short brow, dark inside.
        final d0 = 0.3 * l, d1 = math.min(d0 + 0.3, 0.8 * l);
        final hw = math.min(0.13, lid.half - 0.12);
        // (Lower on a short bonnet, as it is shorter.)
        final hm = l < bonnetRoom
            ? 0.075 * ((d1 - d0) / 0.24).clamp(0.6, 1.0)
            : 0.075;
        const hr = 0.012, deep = 0.04;
        for (final k in [1.0, -1.0]) {
          final z = k * hw, zr = k * hw * 0.8;
          b.face(
            [
              lid.at(d0, zr, g),
              lid.at(d1, z, g),
              lid.at(d1 + 0.012, z, g + hm),
              lid.at(d0, zr, g + hr),
            ],
            _fin,
            toward: Vector3(0, 0, k),
          );
        }
        b.face(
          [
            lid.at(d0, -hw * 0.8, g + hr),
            lid.at(d0, hw * 0.8, g + hr),
            lid.at(d1 + 0.012, hw, g + hm),
            lid.at(d1 + 0.012, -hw, g + hm),
          ],
          _fin,
          toward: lid.n,
        );
        b.face(
          [
            lid.at(d0, -hw * 0.8, g),
            lid.at(d0, hw * 0.8, g),
            lid.at(d0, hw * 0.8, g + hr),
            lid.at(d0, -hw * 0.8, g + hr),
          ],
          _fin,
          toward: -lid.fwd,
        );
        final zi = hw - 0.004, hb = g + hm * (1 - deep / (d1 - d0)) - 0.004;
        b.face(
          [
            lid.at(d1 - deep, -zi, g + 0.001),
            lid.at(d1 - deep, zi, g + 0.001),
            lid.at(d1 - deep, zi, hb),
            lid.at(d1 - deep, -zi, hb),
          ],
          _black,
          toward: lid.fwd,
        );
        b.face(
          [
            lid.at(d1 - deep, -zi, g + 0.001),
            lid.at(d1 - deep, zi, g + 0.001),
            lid.at(d1, zi, g + 0.001),
            lid.at(d1, -zi, g + 0.001),
          ],
          _black,
          toward: lid.n,
        );
      case BonnetStyle.twinVents:
        final zc = math.min(0.27, lid.half - 0.2);
        // (As many as a short bonnet's length takes.)
        final count = ((0.7 * l - 0.062) / 0.095).floor().clamp(0, 2) + 1;
        for (final k in [1.0, -1.0]) {
          for (var i = 0; i < count; i++) {
            final d = 0.2 * l + i * 0.095;
            _wedge(
              b,
              lid,
              d,
              d + 0.062,
              k * (zc - 0.08),
              k * (zc + 0.08),
              0.026,
            );
          }
        }
      case BonnetStyle.ventedRace:
        // A wide duct that lets the heat out behind, louvres beside it.
        final hw = math.min(0.19, lid.half - 0.2);
        final d0 = 0.22 * l;
        final short = l < bonnetRoom;
        final duct = short ? math.min(0.3, 0.9 * l - d0) : 0.3;
        _wedge(b, lid, d0, d0 + duct, -hw, hw, 0.045, slot: 0.045);
        final zc = hw + 0.03 + 0.065;
        for (final k in [1.0, -1.0]) {
          for (var i = 0; i < (short ? 1 : 2); i++) {
            final d = 0.3 * l + i * 0.1;
            _wedge(
              b,
              lid,
              d,
              d + 0.067,
              k * (zc - 0.065),
              k * (zc + 0.065),
              0.024,
            );
          }
        }
      case BonnetStyle.bulge:
        // Down the middle from near the windscreen, tallest at its back
        // (a flat face there), running down into the lid near the nose;
        // its top narrower than its foot (photo 22).
        final hw = math.min(0.24, lid.half - 0.12);
        final d0 = 0.06 * l, d1 = 0.88 * l;
        final h = l < bonnetRoom ? 0.075 : 0.1;
        const steps = 4;
        Vector3 foot(double d, double k) =>
            lid.at(d, k * hw * (1 - 0.15 * (d - d0) / (d1 - d0)), g);
        Vector3 top(double d, double k) {
          final t = (d - d0) / (d1 - d0);
          return lid.at(d, k * hw * 0.62 * (1 - 0.25 * t), g + h * (1 - t * t));
        }

        for (var i = 0; i < steps; i++) {
          final da = d0 + (d1 - d0) * i / steps;
          final db = d0 + (d1 - d0) * (i + 1) / steps;
          b.bent(
            top(da, -1),
            top(da, 1),
            top(db, 1),
            top(db, -1),
            _fin,
            toward: lid.n,
          );
          for (final k in [1.0, -1.0]) {
            b.bent(
              foot(da, k),
              foot(db, k),
              top(db, k),
              top(da, k),
              _fin,
              toward: lid.n + Vector3(0, 0, k),
            );
          }
        }
        // Its back: open toward the windscreen (a dark mouth in a rim).
        scoopMouth(
          b,
          [foot(d0, -1), foot(d0, 1), top(d0, 1), top(d0, -1)],
          lid.fwd,
          _fin,
          _black,
        );
      case BonnetStyle.pins:
        final pins = f('bonnet.pins', mover: mount.id);
        final z = math.min(0.4, lid.half - 0.14), d = l - 0.14;
        for (final k in [1.0, -1.0]) {
          Vector3 p(double dd, double dz, double h) =>
              lid.at(d, k * z, h) + lid.fwd * dd + Vector3(0, 0, dz);
          pins.face(
            [
              p(-0.024, -0.024, g),
              p(0.024, -0.024, g),
              p(0.024, 0.024, g),
              p(-0.024, 0.024, g),
            ],
            _chrome,
            toward: lid.n,
          );
          _block(
            pins,
            lid.at(d, k * z, g + 0.001),
            lid.fwd,
            lid.n,
            Vector3(0, 0, 1),
            -0.006,
            0.006,
            flushGap,
            0.03,
            -0.006,
            0.006,
            _iron,
            skip: const {'-u'},
          );
          // (Its clip, across the pin.)
          pins.face(
            [
              p(-0.004, -0.02, g + 0.02),
              p(0.004, -0.02, g + 0.02),
              p(0.004, 0.02, g + 0.02),
              p(-0.004, 0.02, g + 0.02),
            ],
            _chrome,
            toward: lid.n,
          );
        }
    }
  }

  // --- The wing -----------------------------------------------------------

  /// [chain] (sorted by z) at [z].
  static Vector3 _across(List<Vector3> chain, double z) {
    if (z <= chain.first.z) return chain.first;
    for (var i = 0; i + 1 < chain.length; i++) {
      final p = chain[i], q = chain[i + 1];
      if (z <= q.z && q.z - p.z > 1e-9) {
        return p + (q - p) * ((z - p.z) / (q.z - p.z));
      }
    }
    return chain.last;
  }

  void wing() {
    if (a.wing == Wing.none) return;
    if (a.wing.show) return showWing();
    final deck = m.find(MountKind.deck);
    if (deck is! PanelMount) return;
    final mx = deck.outline.fold(0.0, (s, p) => s + p.x) / deck.outline.length;
    // The deck's edges: the one nearer the cabin and the one at the
    // tail.
    final hatch = m.find(MountKind.hatch);
    final tail = hatch is DoorMount && hatch.cut.isNotEmpty
        ? hatch.cut.fold(0.0, (s, p) => s + p.x) / hatch.cut.length
        : -1.0;
    final e = Vector3(tail <= mx + 0.05 ? -1 : 1, 0, 0);
    List<Vector3> chain(bool rear) => [
      for (final p in deck.outline)
        if (((p.x - mx) * e.x > 0) == rear) p,
    ]..sort((p, q) => p.z.compareTo(q.z));
    final front = chain(false), rear = chain(true);
    if (front.length < 2 || rear.length < 2) return;
    final half = math.min(front.last.z, rear.last.z);
    // It rides on the lid it stands on, whatever that lid is (a hatch,
    // a boot lid, the cover over a rear engine): the one most of the
    // deck is part of. Where the body gives no lids' reach: a hatch
    // that is hinged ahead of it.
    String? mover;
    final d0 = deck.outline.map((p) => p.x).reduce(math.min);
    final d1 = deck.outline.map((p) => p.x).reduce(math.max);
    for (final MapEntry(key: id, value: (l0, l1)) in lids.entries) {
      final shared = math.min(d1, l1) - math.max(d0, l0);
      if (shared >= (d1 - d0) * 0.5 - 1e-6) mover = id;
    }
    if (lids.isEmpty &&
        hatch is DoorMount &&
        (hatch.door == DoorKind.liftgate || hatch.door == DoorKind.bootLid)) {
      final hx = (hatch.hingeFrom.x + hatch.hingeTo.x) / 2;
      final fx = front.fold(0.0, (s, p) => s + p.x) / front.length;
      if ((fx - hx) * e.x >= -0.02) mover = _lidMover(hatch);
    }
    final w = f('rearWing', mover: mover, fin: true);
    final nd = deck.normal.normalized();
    if (!a.wing.blade) {
      // A lip grown from the deck's edges, following them across.
      final zs = <double>{
        for (final p in front) p.z,
        for (final p in rear) p.z,
      }.where((z) => z.abs() <= half + 1e-9).toList()..sort();
      // (Its ends a little in from the lid's: their caps would lie in
      // the lid's own sides.)
      final at = [
        for (final v in _cut([for (final z in zs) Vector3(z, 0, 0)], 0.62))
          v.x.clamp(-half + 0.004, half - 0.004),
      ];
      final duck = a.wing == Wing.ducktail;
      List<Vector3> section(double z) {
        final fr = _across(front, z) + nd * 0.006;
        final rr = _across(rear, z) + nd * 0.005 + e * 0.004;
        return duck
            ? [
                fr,
                fr + e * 0.075 + _up * 0.006,
                fr + e * 0.17 + _up * 0.07,
                fr + e * 0.172 + _up * 0.052,
                rr,
              ]
            : [
                fr,
                fr + e * 0.16 - _up * 0.004,
                fr + e * 0.16 - _up * 0.018,
                rr,
              ];
      }

      final rings = [for (final z in at) section(z)];
      Vector3 inside(List<Vector3> r) =>
          r.fold(Vector3.zero(), (s, v) => s + v) / r.length.toDouble();
      for (var i = 0; i + 1 < rings.length; i++) {
        final r0 = rings[i], r1 = rings[i + 1];
        final mid = (inside(r0) + inside(r1)) / 2.0;
        for (var j = 0; j + 1 < r0.length; j++) {
          final q = [r0[j], r1[j], r1[j + 1], r0[j + 1]];
          final c = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0;
          w.bent(q[0], q[1], q[2], q[3], _fin, toward: c - mid);
        }
      }
      w.face(rings.first, _fin, toward: Vector3(0, 0, -1));
      w.face(rings.last, _fin, toward: Vector3(0, 0, 1));
      return;
    }

    // A blade on two legs that stand on the deck.
    final swan = a.wing == Wing.swanNeck;
    final h = switch (a.wing) {
      Wing.gtLow => 0.13,
      Wing.gtHigh => 0.3,
      _ => 0.27,
    };
    final zl = math.min(0.36, half - 0.1);
    final set = swan ? 0.075 : 0.06;
    final mid0 = (_across(front, 0) + _across(rear, 0)) / 2.0;
    final bc = mid0 + e * set + _up * (h + 0.02);
    // The blade's section: (back from its middle, up).
    const section = [
      (-0.085, 0.004),
      (-0.03, 0.016),
      (0.085, 0.022),
      (0.085, 0.012),
      (-0.03, -0.002),
    ];
    final wb = half + 0.04;
    List<Vector3> blade(double z) => [
      for (final (x, y) in section) bc + e * x + _up * y + Vector3(0, 0, z),
    ];
    w.loft([blade(-wb), blade(0), blade(wb)], _fin, open: swan ? '' : 'both');
    if (!swan) {
      for (final k in [1.0, -1.0]) {
        List<Vector3> plate(double z) => [
          for (final (x, y) in const [
            (-0.1, -0.035),
            (0.1, -0.035),
            (0.1, 0.055),
            (-0.055, 0.055),
          ])
            bc + e * x + _up * y + Vector3(0, 0, z),
        ];
        w.loft([plate(k * (wb + 0.001)), plate(k * (wb + 0.008))], _fin);
      }
    }
    final legs = f('rearWing.legs', mover: mover);
    for (final k in [1.0, -1.0]) {
      final z = k * zl;
      final fr = _across(front, z), rr = _across(rear, z);
      final cm = (fr + rr) / 2.0;
      final run = (rr - fr).length;
      final t = (rr - fr).normalized();
      final fl = math.min(0.02, run / 2 - 0.004);
      final foot0 = cm - t * fl + nd * flushGap;
      final foot1 = cm + t * fl + nd * flushGap;
      // (A point of the wing's own section plane, by the blade.)
      Vector3 p(double x, double y) => Vector3(bc.x, bc.y, z) + e * x + _up * y;
      List<Vector3> at(List<Vector3> outline, double dz) => [
        for (final v in outline) v + Vector3(0, 0, dz),
      ];
      if (!swan) {
        final leg = [foot0, foot1, p(0.03, 0.0043), p(-0.03, -0.003)];
        legs.loft([at(leg, -0.004), at(leg, 0.004)], _alloy);
      } else {
        // Up before the blade's nose, then over it and down onto it.
        final up = [foot0, foot1, p(-0.097, 0.03), p(-0.125, 0.052)];
        legs.loft([at(up, -0.004), at(up, 0.004)], _alloy);
        final neck = [
          p(-0.096, 0.03),
          p(0.0, 0.0186),
          p(0.0, 0.036),
          p(-0.124, 0.052),
        ];
        legs.loft([at(neck, -0.004), at(neck, 0.004)], _alloy);
      }
    }
  }

  /// What a wing on [hatch] lifts with: the hatch, or the lid over a
  /// rear engine where that is what opens there.
  String _lidMover(DoorMount hatch) =>
      !movers.contains(hatch.id) &&
          hatch.door == DoorKind.bootLid &&
          movers.contains('engineCover')
      ? 'engineCover'
      : hatch.id;

  // --- The show wings -----------------------------------------------------

  /// A show wing: on the deck where the body has one (any width), on
  /// the bed's side rails where it has a bed.
  void showWing() {
    final deck = m.find(MountKind.deck);
    final cargo = m.find(MountKind.cargo);
    late final List<Vector3> front, rear;
    late final Vector3 e, nd;
    String? mover;
    // (On rails: the feet at the rails, nothing between them.)
    var rails = false;
    // (A roof rises to its middle.)
    var crown = const <(double, double)>[];
    final on = showWingOn(m);
    if (deck is PanelMount && on == 'deck') {
      final mx =
          deck.outline.fold(0.0, (s, p) => s + p.x) / deck.outline.length;
      final hatch = m.find(MountKind.hatch);
      final tail = hatch is DoorMount && hatch.cut.isNotEmpty
          ? hatch.cut.fold(0.0, (s, p) => s + p.x) / hatch.cut.length
          : -1.0;
      e = Vector3(tail <= mx + 0.05 ? -1 : 1, 0, 0);
      List<Vector3> chain(bool back) => [
        for (final p in deck.outline)
          if (((p.x - mx) * e.x > 0) == back) p,
      ]..sort((p, q) => p.z.compareTo(q.z));
      front = chain(false);
      rear = chain(true);
      nd = deck.normal.normalized();
      // It rides on the lid it stands on, as a plain wing does ([wing]):
      // the one most of the deck is part of (none: the fixed tail
      // behind a rear engine's cover). Where the body gives no lids'
      // reach: a hatch that is hinged ahead of it.
      final d0 = deck.outline.map((p) => p.x).reduce(math.min);
      final d1 = deck.outline.map((p) => p.x).reduce(math.max);
      for (final MapEntry(key: id, value: (l0, l1)) in lids.entries) {
        final shared = math.min(d1, l1) - math.max(d0, l0);
        if (shared >= (d1 - d0) * 0.5 - 1e-6) mover = id;
      }
      if (lids.isEmpty &&
          hatch is DoorMount &&
          (hatch.door == DoorKind.liftgate || hatch.door == DoorKind.bootLid)) {
        final hx = (hatch.hingeFrom.x + hatch.hingeTo.x) / 2;
        final fx = front.fold(0.0, (s, p) => s + p.x) / front.length;
        if ((fx - hx) * e.x >= -0.02) mover = _lidMover(hatch);
      }
    } else if (cargo is BoxMount && on == 'bedRails') {
      rails = true;
      e = Vector3(-1, 0, 0);
      nd = _up;
      final y = cargo.railHeight!, z = cargo.max.z + 0.012;
      final x1 = cargo.min.x + 0.05, x0 = cargo.min.x + 0.3;
      front = [Vector3(x0, y, -z), Vector3(x0, y, z)];
      rear = [Vector3(x1, y, -z), Vector3(x1, y, z)];
    } else {
      // (Side-hung back doors under a roof: on the roof's back end.)
      final roof = m.find(MountKind.roof);
      if (roof is! PanelMount) return;
      rails = true;
      crown = roof.crown;
      e = Vector3(-1, 0, 0);
      nd = _up;
      final side = [
        for (final p in roof.outline)
          if (p.z > 0) p,
      ]..sort((p, q) => p.x.compareTo(q.x));
      if (side.length < 2) return;
      Vector3 at(double x) {
        for (var i = 0; i + 1 < side.length; i++) {
          final p = side[i], q = side[i + 1];
          if (x <= q.x && q.x - p.x > 1e-9) {
            return p + (q - p) * ((x - p.x) / (q.x - p.x)).clamp(0.0, 1.0);
          }
        }
        return side.last;
      }

      final r = at(side.first.x + 0.03), fr = at(side.first.x + 0.29);
      front = [Vector3(fr.x, fr.y, -fr.z), fr];
      rear = [Vector3(r.x, r.y, -r.z), r];
    }
    if (front.length < 2 || rear.length < 2) return;
    final half = math.min(front.last.z, rear.last.z);
    final w = f('rearWing.show', mover: mover, fin: true);
    final legs = f('rearWing.show.legs', mover: mover);
    double rise(double z) {
      if (crown.length < 2) return 0;
      final q = z.abs();
      for (var i = 0; i + 1 < crown.length; i++) {
        final (z0, y0) = crown[i];
        final (z1, y1) = crown[i + 1];
        if (q <= z1) return y0 + (y1 - y0) * ((q - z0) / (z1 - z0));
      }
      return crown.last.$2;
    }

    final mid = (_across(front, 0) + _across(rear, 0)) / 2.0 + _up * rise(0);
    // The feet: where a stand meets the tail at [z], its run along it.
    final zl = rails ? half : math.min(0.4, half - 0.04);
    (Vector3, Vector3) feet(double z, double length) {
      final fr = _across(front, z), rr = _across(rear, z);
      final cm = (fr + rr) / 2.0;
      final t = (rr - fr).normalized();
      final fl = math.min(length / 2, (rr - fr).length / 2 - 0.004);
      final up = nd * flushGap + _up * rise(z);
      return (cm - t * fl + up, cm + t * fl + up);
    }

    // A point over the tail's middle: [x] back, [y] up, at [z].
    // (On a hatch that lifts, all of it behind the hinge: what is
    // ahead of it would swing down into the roof.)
    var shift = 0.0;
    final hatch = m.find(MountKind.hatch);
    if (mover != null && hatch is DoorMount) {
      final hinge = (hatch.hingeFrom.x + hatch.hingeTo.x) / 2;
      // (Its foremost edge, from the tail's middle.)
      final ahead = switch (a.wing) {
        Wing.itappane => -0.06,
        Wing.whaleTail => -0.11,
        Wing.tallUpright => -0.13,
        Wing.sharkFin => -0.1,
        Wing.goalPost => -0.07,
        Wing.stands => -0.15,
        _ => 0.0,
      };
      // (A tall wing on a boot lid under a back window: further back,
      // its plates swing up toward the glass as the lid opens.)
      final clear = hatch.door != DoorKind.bootLid
          ? 0.035
          : switch (a.wing) {
              Wing.tallUpright => 0.14,
              Wing.stands => 0.24,
              _ => 0.035,
            };
      shift = math.max(0.0, clear - ((mid.x - hinge) * e.x + ahead));
    }
    Vector3 p(double x, double y, double z) =>
        mid + e * (x + shift) + _up * y + Vector3(0, 0, z);
    // A slab between two outlines [dz] apart.
    void slab(Facets to, List<Vector3> outline, double z, double t, Cover c) {
      to.loft([
        [for (final v in outline) Vector3(v.x, v.y, z - t / 2)],
        [for (final v in outline) Vector3(v.x, v.y, z + t / 2)],
      ], c);
    }

    // A blade across at [y]: its section (back from the middle, up).
    // ([inFins]: its ends stop inside the fins that carry it.)
    void blade(
      List<(double, double)> section,
      double y,
      double wb, {
      bool inFins = false,
    }) {
      List<Vector3> at(double z) => [
        for (final (sx, sy) in section) p(sx, y + sy, z),
      ];
      // (In short lengths across: each sorts by its own middle against
      // the roof it swings over with a hatch.)
      w.loft(
        [for (var i = -3; i <= 3; i++) at(wb * i / 3)],
        _fin,
        open: inFins ? 'both' : '',
      );
    }

    const wingSection = [
      (-0.1, 0.004),
      (-0.035, 0.018),
      (0.1, 0.026),
      (0.1, 0.014),
      (-0.035, -0.002),
    ];
    final h = a.wing.rise;
    switch (a.wing) {
      case Wing.itappane:
        // A flat plank, a little up at the back, on two low risers.
        blade(
          const [(-0.06, 0.0), (0.16, 0.03), (0.16, 0.016), (-0.06, -0.014)],
          h - 0.02,
          half + 0.03,
        );
        for (final k in [1.0, -1.0]) {
          final (f0, f1) = feet(k * zl, 0.1);
          slab(
            legs,
            [f0, f1, p(0.09, h - 0.022, 0), p(-0.01, h - 0.03, 0)],
            k * zl,
            0.014,
            _black,
          );
        }
      case Wing.whaleTail:
        // A wide tray rising to the back, between two fins that stand
        // on the tail and rise past it.
        final wb = zl - 0.004;
        blade(
          const [
            (-0.09, 0.0),
            (0.06, 0.022),
            (0.2, 0.09),
            (0.23, 0.13),
            (0.22, 0.112),
            (0.18, 0.07),
            (0.06, 0.004),
          ],
          h - 0.14,
          wb,
          inFins: true,
        );
        for (final k in [1.0, -1.0]) {
          final (f0, f1) = feet(k * zl, 0.26);
          slab(
            w,
            [
              f0,
              f1,
              p(0.26, h, 0),
              p(0.15, h - 0.03, 0),
              p(-0.11, h - 0.15, 0),
            ],
            k * zl,
            0.014,
            _fin,
          );
        }
      case Wing.tallUpright:
        // A blade high up between two tall end plates.
        final wb = zl - 0.008 - flushGap;
        blade(wingSection, h - 0.05, wb);
        for (final k in [1.0, -1.0]) {
          final (f0, f1) = feet(k * zl, 0.2);
          slab(
            w,
            [f0, f1, p(0.13, h, 0), p(-0.1, h, 0), p(-0.13, h - 0.1, 0)],
            k * zl,
            0.016,
            _fin,
          );
        }
      case Wing.sharkFin:
        // A blade carried on two swept fins.
        blade(wingSection, h - 0.03, half + 0.05);
        final zf = rails ? half : math.min(0.3, half - 0.06);
        for (final k in [1.0, -1.0]) {
          final (f0, f1) = feet(k * zf, 0.24);
          slab(
            legs,
            [
              f0,
              f1,
              p(0.11, h - 0.012, 0),
              p(0.02, h - 0.024, 0),
              p(-0.05, h * 0.5, 0),
            ],
            k * zf,
            0.016,
            _fin,
          );
        }
      case Wing.goalPost:
        // Two posts, a plank across their tops, a bar across half way.
        for (final k in [1.0, -1.0]) {
          final (f0, f1) = feet(k * zl, 0.04);
          final foot = (f0 + f1) / 2.0;
          legs.bar(foot, p(0.0, h - 0.02, k * zl), 0.03, _alloy, open: 'both');
        }
        legs.bar(
          p(0.0, h * 0.52, -zl + 0.016),
          p(0.0, h * 0.52, zl - 0.016),
          0.022,
          _alloy,
          open: 'both',
        );
        blade(
          const [(-0.07, 0.0), (0.07, 0.014), (0.07, 0.0), (-0.07, -0.014)],
          h,
          zl + 0.05,
        );
      case Wing.butterfly:
        // Two tall panels, leaning out and back from the tail's middle.
        for (final k in [1.0, -1.0]) {
          final z0 = k * math.min(0.1, zl * 0.3), z1 = k * zl;
          final (a0, a1) = feet(z0, 0.03);
          final (b0, b1) = feet(z1, 0.03);
          final base0 = (a0 + a1) / 2.0, base1 = (b0 + b1) / 2.0;
          // (Its top: out and back.)
          final lean = Vector3(0, 0, k * 0.16) + e * 0.12 + _up * h;
          final top0 = base0 + lean * 0.72, top1 = base1 + lean;
          final n = ((base1 - base0).cross(top0 - base0)).normalized() * 0.009;
          w.loft([
            [base0 - n, base1 - n, top1 - n, top0 - n],
            [base0 + n, base1 + n, top1 + n, top0 + n],
          ], _fin);
        }
      case Wing.stands:
        // A big blade on tall stands, each braced from ahead.
        final wb = half + 0.07;
        blade(
          const [
            (-0.13, 0.004),
            (-0.04, 0.022),
            (0.13, 0.034),
            (0.13, 0.02),
            (-0.04, -0.004),
          ],
          h - 0.04,
          wb,
        );
        for (final k in [1.0, -1.0]) {
          slab(
            w,
            [
              p(-0.15, h - 0.09, 0),
              p(0.15, h - 0.09, 0),
              p(0.15, h + 0.03, 0),
              p(-0.08, h + 0.03, 0),
            ],
            k * (wb + 0.006),
            0.01,
            _fin,
          );
          final (f0, f1) = feet(k * zl, 0.26);
          final top = p(0.02, h - 0.045, k * zl);
          legs.bar(f1, top, 0.024, _alloy, open: 'both');
          legs.bar(
            f0,
            f1 + (top - f1) * 0.62 - e * 0.012,
            0.016,
            _alloy,
            open: 'both',
          );
        }
      default:
        return;
    }
  }

  // --- Rear window louvres ------------------------------------------------

  void louvres() {
    if (a.louvres == Louvres.none) return;
    final hatch = m.find(MountKind.hatch);
    if (hatch is! DoorMount || hatch.glass.length != 4) return;
    final g = hatch.glass;
    // (Foot left, right; top right, left.)
    var n = (g[1] - g[0]).cross(g[3] - g[0]).normalized();
    final mid = g.fold(Vector3.zero(), (s, p) => s + p) / 4.0;
    if (n.x * mid.x < 0) n = -n;
    final lv = f('louvres', mover: hatch.id, fin: true);
    // A point of the window: [u] across (0 left, 1 right), [v] up,
    // [off] out of it.
    Vector3 p(double u, double v, double off) {
      final l = g[0] + (g[3] - g[0]) * v, r = g[1] + (g[2] - g[1]) * v;
      return l + (r - l) * u + n * off;
    }

    if (a.louvres == Louvres.mesh) {
      windowMesh(lv, g, n, _fin);
      return;
    }
    final width = (g[1] - g[0]).length;
    final rail = 0.022 / width;
    const count = 5, v0 = 0.06, v1 = 0.94;
    const pitch = (v1 - v0) / count;
    for (var i = 0; i < count; i++) {
      final top = v0 + (i + 1) * pitch;
      final low = top - 0.92 * pitch, root = top - 0.3 * pitch;
      const near = 0.008, far = 0.042;
      final a0 = p(rail, top, near), a1 = p(1 - rail, top, near);
      final o0 = p(rail, low, far), o1 = p(1 - rail, low, far);
      final u0 = p(rail, root, near), u1 = p(1 - rail, root, near);
      lv.face([a0, a1, o1, o0], _fin, toward: n + _up);
      lv.face([o0, o1, u1, u0], _fin, toward: n * 0.3 - _up);
    }
    // Its side rails.
    for (final (ua, ub, way) in [(0.0, rail, -1.0), (1 - rail, 1.0, 1.0)]) {
      final across = (g[1] - g[0]).normalized() * way;
      final r = [
        [p(ua, v0 - 0.02, 0.004), p(ub, v0 - 0.02, 0.004)],
        [p(ua, v1 + 0.01, 0.004), p(ub, v1 + 0.01, 0.004)],
      ];
      List<Vector3> out(List<Vector3> l) => [for (final v in l) v + n * 0.042];
      final o = [out(r[0]), out(r[1])];
      final outer = way < 0 ? 0 : 1;
      lv.face([o[0][0], o[0][1], o[1][1], o[1][0]], _fin, toward: n);
      lv.face(
        [r[0][outer], o[0][outer], o[1][outer], r[1][outer]],
        _fin,
        toward: across,
      );
      lv.face([r[1][0], r[1][1], o[1][1], o[1][0]], _fin, toward: _up);
    }
  }

  // --- The roof -----------------------------------------------------------

  /// A lamp's drum along [n] at [c]: its wall, the bowl inside its rim,
  /// the lens at the bowl's back, its closed back.
  void _pod(Facets body, Facets lens, Vector3 c, Vector3 n, double r) {
    const sides = 6, depth = 0.085;
    final across = _up.cross(n).normalized();
    List<Vector3> ring(double k, double z) => [
      for (var i = 0; i < sides; i++)
        c +
            across * (r * k * math.cos((i + 0.5) * 2 * math.pi / sides)) +
            _up * (r * k * math.sin((i + 0.5) * 2 * math.pi / sides)) +
            n * z,
    ];
    final back = ring(0.82, -depth / 2), mouth = ring(1, depth / 2);
    final inner = ring(0.78, depth / 2 - 0.02);
    body.loft([back, mouth], _black, open: 'last');
    for (var i = 0; i < sides; i++) {
      final j = (i + 1) % sides;
      final mid = (mouth[i] + mouth[j]) / 2.0;
      body.face(
        [mouth[i], mouth[j], inner[j], inner[i]],
        _chrome,
        toward: (c - mid) + n * (c - mid).length,
      );
    }
    lens.face(
      inner,
      Mapped((p) {
        final d = p - c;
        return Atlas.roofLamp.at(
          0.5 + d.dot(across) / (2 * r * 0.78),
          0.5 - d.y / (2 * r * 0.78),
        );
      }),
      toward: n,
      lamp: true,
    );
  }

  void roof() {
    if (a.roof == RoofRack.none) return;
    final mount = m.find(MountKind.roof);
    if (mount is! PanelMount) return;
    // Its right edge, front to back, and its height along that.
    final edge = [
      for (final p in mount.outline)
        if (p.z > 0) p,
    ]..sort((p, q) => q.x.compareTo(p.x));
    if (edge.length < 2) return;
    final xf = edge.first.x, xr = edge.last.x, len = xf - xr;
    final half = edge.map((p) => p.z).reduce(math.min);
    double y(double x) {
      for (var i = 0; i + 1 < edge.length; i++) {
        final p = edge[i], q = edge[i + 1];
        if (x >= q.x && p.x - q.x > 1e-9) {
          return q.y + (p.y - q.y) * ((x - q.x) / (p.x - q.x));
        }
      }
      return edge.last.y;
    }

    final crest = edge.map((p) => p.y).reduce(math.max);
    final fwd = Vector3(1, 0, 0), right = Vector3(0, 0, 1);
    final zf = half - 0.04;
    // A foot under ([x], [z]) up to [top].
    void foot(Facets f, double x, double z, double top, [double hw = 0.028]) {
      _block(
        f,
        Vector3(x, 0, z),
        fwd,
        _up,
        right,
        -hw,
        hw,
        y(x) + flushGap,
        top,
        -0.02,
        0.02,
        _black,
        skip: const {'-u', '+u'},
      );
    }

    final rack = f('roof.rack');
    switch (a.roof) {
      case RoofRack.none:
        break;
      case RoofRack.rack:
        // Two cross bars on four feet.
        final top = crest + 0.055;
        for (final x in [xf - 0.28 * len, xf - 0.86 * len]) {
          final w = half + 0.03;
          rack.loft(
            _rings(
              [
                Vector3(x, top + 0.012, w),
                Vector3(x, top + 0.012, 0),
                Vector3(x, top + 0.012, -w),
              ],
              _up,
              _rect(-0.022, 0.022, -0.011, 0.011),
            ),
            _alloy,
            cap: _black,
          );
          for (final k in [1.0, -1.0]) {
            foot(rack, x, k * zf, top - flushGap);
          }
        }
      case RoofRack.basket:
        // A tray on four feet, a rail round it on corner posts.
        final top = crest + 0.05;
        final x0 = xf - 0.2 * len, x1 = xr + 0.04 * len;
        final w = half - 0.01;
        Vector3 v(double x, double yy, double z) => Vector3(x, yy, z);
        rack.quad(
          v(x0, top + 0.014, -w),
          v(x0, top + 0.014, w),
          v(x1, top + 0.014, w),
          v(x1, top + 0.014, -w),
          _tread,
          toward: _up,
        );
        rack.quad(
          v(x0, top, -w),
          v(x0, top, w),
          v(x1, top, w),
          v(x1, top, -w),
          _black,
          toward: -_up,
        );
        _block(
          rack,
          v(0, top, 0),
          fwd,
          _up,
          right,
          x1,
          x0,
          0,
          0.014,
          -w,
          w,
          _iron,
          skip: const {'-u', '+u'},
        );
        const rh = 0.1, rr = 0.011;
        final loop = [
          v(x0 - rr, top + rh, w - rr),
          v(x1 + rr, top + rh, w - rr),
          v(x1 + rr, top + rh, -w + rr),
          v(x0 - rr, top + rh, -w + rr),
        ];
        rack.loft(
          _rings(loop, _up, _rect(-rr, rr, -rr, rr), closed: true),
          _iron,
          open: 'both',
        );
        for (final c in loop) {
          _block(
            rack,
            Vector3(c.x, 0, c.z),
            fwd,
            _up,
            right,
            -0.008,
            0.008,
            top + 0.014 + flushGap,
            top + rh - rr - 0.001,
            -0.008,
            0.008,
            _iron,
            skip: const {'-u', '+u'},
          );
        }
        for (final x in [x0 - 0.1 * len, x1 + 0.12 * len]) {
          for (final k in [1.0, -1.0]) {
            foot(rack, x, k * zf, top - flushGap);
          }
        }
      case RoofRack.ladder:
        // A work rack: a rail each side on two tall posts, four cross
        // bars; an alloy ladder lying along it, lashed at both ends.
        final top = crest + 0.13;
        final x0 = xf - 0.1 * len, x1 = xr + 0.06 * len;
        final w = half - 0.02;
        const rt = 0.026;
        for (final k in [1.0, -1.0]) {
          rack.bar(
            Vector3(x0 + 0.06, top, k * w),
            Vector3(x1 - 0.06, top, k * w),
            rt,
            _black,
          );
          for (final x in [xf - 0.24 * len, xf - 0.84 * len]) {
            foot(rack, x, k * w, top - rt / 2 - flushGap, 0.02);
          }
        }
        for (var i = 0; i < 4; i++) {
          final x = x0 + (x1 - x0) * i / 3;
          rack.bar(
            Vector3(x, top + rt + flushGap, -w - 0.04),
            Vector3(x, top + rt + flushGap, w + 0.04),
            rt,
            _black,
          );
        }
        // The ladder: two stiles, its rungs.
        final ladder = f('roof.ladder');
        final ly = top + 2 * rt + 2 * flushGap;
        final lz = w * 0.38;
        const lw = 0.17;
        // (A ladder is a ladder's length: on a short roof, the
        // Roadster's, it overhangs the rack both ends.)
        final lc = (x0 + 0.1 + x1 - 0.14) / 2;
        final ll = math.max(x0 + 0.1 - (x1 - 0.14), 1.1);
        final la = lc + ll / 2, lb = lc - ll / 2;
        for (final k in [1.0, -1.0]) {
          _block(
            ladder,
            Vector3(0, ly, lz + k * lw),
            fwd,
            _up,
            right,
            lb,
            la,
            0,
            0.05,
            -0.011,
            0.011,
            _alloy,
          );
        }
        final rungs = ((la - lb) / 0.3).floor().clamp(2, 4);
        for (var i = 0; i < rungs; i++) {
          final x = lb + (la - lb) * (i + 0.5) / rungs;
          ladder.bar(
            Vector3(x, ly + 0.025, lz - lw + 0.012),
            Vector3(x, ly + 0.025, lz + lw - 0.012),
            0.018,
            _alloy,
            open: 'both',
          );
        }
      case RoofRack.lightBar:
        // One long lamp over the windscreen: its lens set back under a
        // brow, in cells.
        final x = xf - 0.1;
        final y0 = y(x) + 0.04, w = half - 0.05;
        const hh = 0.056, d = 0.03, back = 0.01;
        _block(
          rack,
          Vector3(x, y0, 0),
          fwd,
          _up,
          right,
          -d,
          d,
          0,
          hh,
          -w,
          w,
          _black,
          skip: const {'+a'},
        );
        final lens = f('light.roof');
        const cells = 6, e = 0.008;
        for (var i = 0; i < cells; i++) {
          final z0 = -w + e + (2 * w - 2 * e) * i / cells;
          final z1 = -w + e + (2 * w - 2 * e) * (i + 1) / cells;
          lens.face(
            [
              Vector3(x + d - back, y0 + hh - e, z0),
              Vector3(x + d - back, y0 + hh - e, z1),
              Vector3(x + d - back, y0 + e, z1),
              Vector3(x + d - back, y0 + e, z0),
            ],
            const Whole(Atlas.roofLamp),
            toward: fwd,
            lamp: true,
          );
        }
        // The frame round the lens.
        for (final (ya, yb) in [(0.0, e), (hh - e, hh)]) {
          rack.face(
            [
              Vector3(x + d, y0 + ya, -w),
              Vector3(x + d, y0 + ya, w),
              Vector3(x + d, y0 + yb, w),
              Vector3(x + d, y0 + yb, -w),
            ],
            _black,
            toward: fwd,
          );
        }
        for (final k in [1.0, -1.0]) {
          rack.face(
            [
              Vector3(x + d, y0 + e, k * w),
              Vector3(x + d, y0 + e, k * (w - e)),
              Vector3(x + d, y0 + hh - e, k * (w - e)),
              Vector3(x + d, y0 + hh - e, k * w),
            ],
            _black,
            toward: fwd,
          );
          foot(rack, x, k * (w - 0.06), y0 - flushGap, 0.02);
        }
      case RoofRack.podRack:
        // Four round lamps on a bar over the windscreen.
        final x = xf - 0.11;
        // (On a narrow roof the lamps are smaller: four side by side.)
        final r = math.min(0.07, (2 * half - 0.1) / 8);
        const br = 0.018;
        final by = y(x) + 0.05;
        final step = 2 * r + 0.02;
        final w = 1.5 * step + 0.06;
        rack.loft(
          _rings([Vector3(x, by, w), Vector3(x, by, -w)], fwd, _round(br, 4)),
          _iron,
          cap: _black,
        );
        for (final k in [1.0, -1.0]) {
          foot(rack, x, k * (w - 0.035), by - br * 0.71 - flushGap, 0.018);
        }
        final lens = f('light.roof');
        for (final i in [-1.5, -0.5, 0.5, 1.5]) {
          _pod(
            rack,
            lens,
            Vector3(x + 0.01, by + br * 0.71 + flushGap + r, i * step),
            fwd,
            r,
          );
        }
    }
  }

  // --- The snorkel --------------------------------------------------------

  void snorkel() {
    if (a.snorkel == Snorkel.none) return;
    final lid = m.find(MountKind.bonnet);
    // On the side away from the driver.
    final side = m.cabin.driverSide.mirrored;
    final door = sideDoor(m, side);
    if (lid is! PanelMount || lid.hingeFrom == null) return;
    if (door == null || door.glass.length != 4) return;
    final k = side.sign;
    final out = Vector3(0, 0, k);
    final g = door.glass;
    final n = _glassOut(g, k);
    // The bonnet's back corner on that side, and the way to its nose.
    final hinge = lid.hingeFrom!.z * k > 0 ? lid.hingeFrom! : lid.hingeTo!;
    final hm = (lid.hingeFrom! + lid.hingeTo!) / 2.0;
    final nose = lid.outline.reduce(
      (p, q) => (p.x - hm.x).abs() >= (q.x - hm.x).abs() ? p : q,
    );
    final fx = nose.x >= hm.x ? 1.0 : -1.0;
    final fwd = Vector3(fx, 0, 0);
    const hw = 0.024, hh = 0.03, ahead = 0.085;
    // Up the pillar before the door's window, standing off it.
    final slope = (g[3] - g[0]).normalized();
    Vector3 pillar(double y) =>
        g[0] +
        slope * ((y - g[0].y) / slope.y) +
        fwd * ahead +
        n * (hh + flushGap + 0.004);
    final y1 = g[0].y + 0.06, y2 = g[3].y + 0.02;
    var p1 = pillar(y1);
    final p2 = pillar(y2);
    // Its foot comes forward of a door mirror, so the climb passes in
    // front of the mirror and over its top, not through it.
    final mirror = m.find(MountKind.mirror, side);
    if (a.mirrors != Mirrors.fender && mirror is PointMount) {
      final yt = mirror.at.y + 0.075;
      final xc = mirror.at.x * fx + 0.04 + hw + 0.012;
      final mx = mirror.at.x * fx;
      if (yt > y1 && yt < y2 && mx - 0.04 < p1.x * fx + hw) {
        final need = (xc * (y2 - y1) - p2.x * fx * (yt - y1)) / (y2 - yt);
        if (need > p1.x * fx) p1 += fwd * (need - p1.x * fx);
      }
    }
    // From the wing's top beside the bonnet.
    var p0 = hinge + fwd * 0.12 + out * 0.045;
    p0 = Vector3(p0.x, p0.y + flushGap + hw + 0.004, p0.z);
    final s = f('snorkel');
    final path = [p0, p1, p2];
    s.loft(_rings(path, n, _rect(-hw, hw, -hh, hh)), _black, open: 'last');
    // Its head: a box that faces forward, dark in its mouth.
    final top = p2 + slope * 0.012;
    _block(
      s,
      top,
      fwd,
      _up,
      n,
      -0.035,
      0.075,
      0.001,
      0.085,
      -hh - 0.008,
      hh + 0.008,
      _black,
      skip: const {'+a'},
    );
    s.face(
      [
        top + fwd * 0.063 + _up * 0.011 + n * (hh - 0.002),
        top + fwd * 0.063 + _up * 0.075 + n * (hh - 0.002),
        top + fwd * 0.063 + _up * 0.075 - n * (hh - 0.002),
        top + fwd * 0.063 + _up * 0.011 - n * (hh - 0.002),
      ],
      _iron,
      toward: fwd,
    );
    for (final (u0, u1, n0, n1) in [
      (0.001, 0.011, -hh - 0.008, hh + 0.008),
      (0.075, 0.085, -hh - 0.008, hh + 0.008),
      (0.011, 0.075, -hh - 0.008, -hh + 0.002),
      (0.011, 0.075, hh - 0.002, hh + 0.008),
    ]) {
      s.face(
        [
          top + fwd * 0.075 + _up * u0 + n * n0,
          top + fwd * 0.075 + _up * u1 + n * n0,
          top + fwd * 0.075 + _up * u1 + n * n1,
          top + fwd * 0.075 + _up * u0 + n * n1,
        ],
        _black,
        toward: fwd,
      );
    }
  }
}

/// The face [c] (foot left, foot right, top right, top left) made a rim
/// in [rim] round a dark mouth set [into] the part (a bulge's open end).
void scoopMouth(
  Facets f,
  List<Vector3> c,
  Vector3 into,
  Cover rim,
  Cover dark,
) {
  final mid = (c[0] + c[1] + c[2] + c[3]) / 4.0;
  final n = (c[1] - c[0]).cross(c[3] - c[0]);
  final out = n.dot(into) > 0 ? -n : n;
  final inner = [
    for (final (i, v) in c.indexed)
      // (The foot's edge stays a little over the lid.)
      mid +
          (v - mid) * (i < 2 ? 0.7 : 0.72) +
          (i < 2 ? (c[3] - c[0]) * 0.12 : Vector3.zero()),
  ];
  final deep = [for (final v in inner) v + into.normalized() * 0.012];
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    f.face([c[i], c[j], inner[j], inner[i]], rim, toward: out);
    f.face(
      [inner[i], inner[j], deep[j], deep[i]],
      dark,
      toward: mid - (inner[i] + inner[j]) / 2.0,
    );
  }
  f.face(deep, dark, toward: out);
}
