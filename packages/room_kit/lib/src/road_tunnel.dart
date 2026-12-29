/// Road tunnels: any piece of a street laid in pieces can run in one
/// ([RoadPiece.tunnel]), straight or curved, level, climbing or banked, as
/// wide as its road. The land closes over it: a hill that is there already
/// stays whole over the road, and where the land is too low to cover the
/// tunnel it is raised into one. Each end that is not at the area's edge
/// has a mouth, in concrete or in cut rock ([TunnelLook]), and its lamps
/// are lit day and night.
///
/// This file: how a tunnel looks (its choices), its inside's shape, where
/// its lamps are and the land over it (grade.dart asks). tunnel_build.dart
/// builds it.
library;

import 'dart:math' as math;

import 'design.dart';

/// What a tunnel's mouths are made of.
enum TunnelMouth {
  concrete('Concrete'),
  rock('Cut rock');

  const TunnelMouth(this.label);
  final String label;
}

/// The colour a tunnel's lamps burn.
enum TunnelLight {
  amber('Amber', 0xFFFFB45C),
  white('White', 0xFFF4F2E8),
  green('Green', 0xFF8CF0A0),
  blue('Blue', 0xFF86B8FF),
  pink('Pink', 0xFFFF8CC8);

  const TunnelLight(this.label, this.colour);
  final String label;
  final int colour;
}

/// How a street's tunnels look.
class TunnelLook {
  const TunnelLook({
    this.mouth = TunnelMouth.concrete,
    this.light = TunnelLight.amber,
  });
  final TunnelMouth mouth;
  final TunnelLight light;

  Map<String, Object?> toJson() => {'mouth': mouth.name, 'light': light.name};

  static TunnelLook fromJson(Object? j) {
    if (j is! Map) return const TunnelLook();
    return TunnelLook(
      mouth:
          TunnelMouth.values.where((v) => v.name == j['mouth']).firstOrNull ??
          TunnelMouth.concrete,
      light:
          TunnelLight.values.where((v) => v.name == j['light']).firstOrNull ??
          TunnelLight.amber,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TunnelLook && other.mouth == mouth && other.light == light;

  @override
  int get hashCode => Object.hash(mouth, light);
}

/// The strip between a tunnel's road and its wall where the street has no
/// pavement (metres wide, metres high).
const tunnelLedge = 0.75, tunnelLedgeHigh = 0.2;

/// A tunnel's straight walls' height over its road (metres): its arch
/// springs from there.
const tunnelWall = 3.4;

/// How much ground lies over a tunnel's crown at least (metres).
const tunnelCover = 0.8;

/// How deep a tunnel's mouth is (metres): the hill starts behind it.
const tunnelMouthDeep = 1.75;

/// How far apart a tunnel's lamps are along it, and how long each is
/// (metres).
const tunnelLampGap = 9.0, tunnelLampLong = 1.8;

/// A tunnel's inside across, [s] metres along its street: how far its
/// walls stand left and right of the middle line, its middle, its half
/// width and how high its arch rises over its walls.
typedef TunnelSection = ({
  double left,
  double right,
  double mid,
  double half,
  double rise,
});

TunnelSection tunnelSection(StreetNet net, int i, double s) {
  final sc = net.sectionAt(i, s);
  final w = math.max(net.streets[i].walk, tunnelLedge);
  final l = sc.left + w, r = sc.right + w;
  final half = (l + r) / 2;
  return (
    left: l,
    right: r,
    mid: (r - l) / 2,
    half: half,
    rise: (half * 0.4).clamp(1.6, 3.6),
  );
}

/// The arch's height over the road [o] metres right of the middle line.
double tunnelRoofAt(TunnelSection t, double o) {
  final q = ((o - t.mid) / t.half).clamp(-1.0, 1.0);
  return tunnelWall + t.rise * math.sqrt(math.max(0, 1 - q * q));
}

/// Street [i]'s tunnel from [a] to [b]: whether it has a mouth at its
/// start and its end (not where it runs out over the area's edge: the
/// next area's tunnel goes on from there).
(bool, bool) tunnelMouths(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b,
) {
  bool inside(double s) {
    final (x, z, _, _) = net.frameAt(i, s);
    return x.abs() < d.widthM / 2 - 1 && z.abs() < d.depthM / 2 - 1;
  }

  // (A tunnel all round a ring has none.)
  if (net.loop(i) && a < 0.01 && b > net.length(i) - 0.01) {
    return (false, false);
  }
  return (inside(a), inside(b));
}

/// A tunnel's lamps: each one's place along it ([s]), its offset from
/// the middle line and its height over the road (its underside).
List<({double s, double o, double y})> tunnelLamps(
  StreetNet net,
  int i,
  double a,
  double b,
) {
  final n = math.max(1, ((b - a) / tunnelLampGap).round());
  return [
    for (var k = 0; k < n; k++)
      ...() {
        final s = a + (b - a) * (k + 0.5) / n;
        final t = tunnelSection(net, i, s);
        // (One row down the middle; two in a wide one.)
        return [
          for (final f in t.half < 5.6 ? const [0.0] : const [-0.45, 0.45])
            (
              s: s,
              o: t.mid + f * t.half,
              y: tunnelRoofAt(t, t.mid + f * t.half) - 0.16,
            ),
        ];
      }(),
  ];
}

/// The land over [d]'s tunnels at ([x], [z]): null away from them.
/// [base] is the land there as if the tunnel's own street [i] were not
/// there (and whether another road lies on it), [road] that street's surface at a place along it.
double? tunnelLand(
  RoomDesign d,
  StreetNet net,
  double x,
  double z, {
  required (double, bool) Function(int i) base,
  required double Function(int i, double s) road,
}) {
  double? out;
  for (var i = 0; i < net.streets.length; i++) {
    for (final (a, b) in net.tunnels(i)) {
      final sp = net.spot(i, x, z);
      if (sp.s <= a || sp.s >= b) continue;
      final t = tunnelSection(net, i, sp.s);
      final e = (sp.o - t.mid).abs() - t.half - 0.8;
      if (e > 26) continue;
      final (ma, mb) = tunnelMouths(d, net, i, a, b);
      final p = math.min(
        ma ? sp.s - a : double.infinity,
        mb ? b - sp.s : double.infinity,
      );
      // (Its mouth's front: the cutting its road comes in by.)
      if (p < tunnelMouthDeep * 0.45) continue;
      final roof =
          road(i, sp.s) +
          net.tilt(i, sp.s, sp.o.clamp(-t.left, t.right)) +
          tunnelWall +
          t.rise +
          tunnelCover;
      final (was, onRoad) = base(i);
      double h;
      if (onRoad) {
        h = was;
      } else if (was < roof) {
        // Raised over it, easing down beside it.
        final up = roof - was, bank = up * 1.6 + 0.6;
        final q = (e / bank).clamp(0.0, 1.0);
        h = was + up * (1 - q * q * (3 - 2 * q));
      } else {
        // The hill as it is, cut back over a mouth so its wall is no
        // higher than it need be.
        h = p == double.infinity
            ? was
            : math.min(
                was,
                roof +
                    0.3 +
                    math.max(0.0, p - tunnelMouthDeep) +
                    0.8 * math.max(0.0, e),
              );
      }
      if (out == null || h > out) out = h;
    }
  }
  return out;
}

/// How far inside a tunnel's mouth's wall ([x], [z]) is (more than 0:
/// in it, where the land steps up behind it; the land is not drawn).
double tunnelMouthAt(RoomDesign d, StreetNet net, double x, double z) {
  var v = double.negativeInfinity;
  for (final m in tunnelMouthsOf(d, net)) {
    final dx = x - m.x, dz = z - m.z;
    final p = dx * m.wx + dz * m.wz, q = -dx * m.fz + dz * m.fx;
    v = math.max(
      v,
      math.min(
        math.min(p - 0.05, tunnelMouthDeep - 0.05 - p),
        math.min(q + m.left, m.right - q),
      ),
    );
  }
  return v;
}

/// A tunnel's mouth: its street, where along it, the middle line's point
/// there, the way the street is laid there ([fx], [fz]) and the way into
/// the tunnel ([wx], [wz]), and how far its wall reaches left and right
/// of the middle line (as laid).
class TunnelEnd {
  TunnelEnd(
    this.street,
    this.tunnel,
    this.s,
    this.inward,
    this.x,
    this.z,
    this.fx,
    this.fz,
  );
  final int street, tunnel;
  final double s, inward, x, z, fx, fz;
  double get wx => fx * inward;
  double get wz => fz * inward;
  double left = 0, right = 0;

  /// The place [o] metres right of the middle line and [p] metres in.
  (double, double) at(double o, double p) =>
      (x - fz * o + wx * p, z + fx * o + wz * p);
}

final _ends = Expando<List<TunnelEnd>>();

/// [d]'s tunnels' mouths (each wall as wide as the land steps up there).
List<TunnelEnd> tunnelMouthsOf(RoomDesign d, StreetNet net) {
  if (_ends[net] case final had?) return had;
  final out = <TunnelEnd>[];
  for (var i = 0; i < net.streets.length; i++) {
    for (final (k, (a, b)) in net.tunnels(i).indexed) {
      final (ma, mb) = tunnelMouths(d, net, i, a, b);
      for (final (on, s, way) in [(ma, a, 1.0), (mb, b, -1.0)]) {
        if (!on) continue;
        final (x, z, fx, fz) = net.frameAt(i, s);
        final e = TunnelEnd(i, k, s, way, x, z, fx, fz);
        final t = tunnelSection(net, i, s);
        double reach(double sg, double from) {
          var o = from + 1.2;
          for (; o < from + 26; o += 0.5) {
            final (h0, h1) = tunnelStep(d, e, o * sg);
            if (h1 - h0 < 0.12) break;
          }
          return o + 0.3;
        }

        e
          ..left = reach(-1, t.left)
          ..right = reach(1, t.right);
        out.add(e);
      }
    }
  }
  _ends[net] = out;
  return out;
}

/// The land in front of mouth [e]'s wall and behind it, [o] metres right
/// of its middle line.
(double, double) tunnelStep(RoomDesign d, TunnelEnd e, double o) {
  double h(double p) {
    final (x, z) = e.at(o, p);
    return soilAtGrid(
      d,
      (x + d.widthM / 2) / RoomDesign.cell,
      (z + d.depthM / 2) / RoomDesign.cell,
    );
  }

  return (h(-0.05), h(tunnelMouthDeep));
}
