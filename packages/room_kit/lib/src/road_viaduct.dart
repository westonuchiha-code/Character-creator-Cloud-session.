/// Long road bridges built as viaducts: a deck on a box girder, round
/// piers a long span apart, a solid barrier either side with low lamps
/// set in it, lamps under the deck for what passes below. How a street's
/// bridges look ([RoomStreet.viaduct]); where everything of one stands,
/// for its meshes (viaduct_build.dart), its lights and the export.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'catalogue.dart' show LightTag;
import 'design.dart';

/// How a street's bridges are built as viaducts (null: plain bridges).
class ViaductLook {
  const ViaductLook({
    this.barrierLamps = true,
    this.underLamps = true,
    this.light = TunnelLight.amber,
    this.lit = false,
  });

  /// Low lamps along the inside of its barriers; lamps under its deck.
  final bool barrierLamps, underLamps;
  final TunnelLight light;

  /// Whether its lamps are on (a time of day switches them with every
  /// other light: time_of_day.dart).
  final bool lit;

  bool get lamps => barrierLamps || underLamps;

  ViaductLook copyWith({
    bool? barrierLamps,
    bool? underLamps,
    TunnelLight? light,
    bool? lit,
  }) => ViaductLook(
    barrierLamps: barrierLamps ?? this.barrierLamps,
    underLamps: underLamps ?? this.underLamps,
    light: light ?? this.light,
    lit: lit ?? this.lit,
  );

  Map<String, Object?> toJson() => {
    'barrierLamps': barrierLamps,
    'underLamps': underLamps,
    'light': light.name,
    if (lit) 'lit': true,
  };

  static ViaductLook? fromJson(Object? j) => j is! Map
      ? null
      : ViaductLook(
          barrierLamps: j['barrierLamps'] != false,
          underLamps: j['underLamps'] != false,
          light:
              TunnelLight.values
                  .where((v) => v.name == j['light'])
                  .firstOrNull ??
              TunnelLight.amber,
          lit: j['lit'] == true,
        );

  @override
  bool operator ==(Object other) =>
      other is ViaductLook &&
      other.barrierLamps == barrierLamps &&
      other.underLamps == underLamps &&
      other.light == light &&
      other.lit == lit;

  @override
  int get hashCode => Object.hash(barrierLamps, underLamps, light, lit);
}

/// A viaduct's barriers' height over its road and their width at the foot,
/// how deep its girder hangs under its deck ([bridgeDeck]), how far apart
/// its piers stand at most and how thick they are (metres).
const viaductBarrier = 1.0, viaductBarrierWidth = 0.45;
const viaductGirder = 0.7, viaductSpan = 24.0, viaductPier = 1.3;

/// How far apart its lamps are: along its barriers, under its deck.
const viaductLampGap = 8.0, viaductUnderGap = 12.0;

/// Street [st]'s bridges' measures: their depth under the road, their
/// parapets' (barriers') height and width, their piers' thickness.
double deckDepth(RoomStreet st) =>
    st.viaduct == null ? bridgeDeck : bridgeDeck + viaductGirder;
double parapetHigh(RoomStreet st) =>
    st.viaduct == null ? bridgeParapet : viaductBarrier;
double parapetWide(RoomStreet st) =>
    st.viaduct == null ? bridgeParapetWidth : viaductBarrierWidth;
double pierWide(RoomStreet st) => st.viaduct == null ? bridgePier : viaductPier;

/// Across a viaduct's deck, [s] metres along street [i] (offsets, right of
/// its middle line more than 0): its edges, and its girder's sides where
/// it hangs from the deck.
({double left, double right, double girderLeft, double girderRight})
viaductAcross(StreetNet net, int i, double s) {
  final (l, r) = bridgeEdges(net, i, s);
  final mid = (r - l) / 2, w = l + r;
  return (
    left: -l,
    right: r,
    girderLeft: mid - w * 0.3,
    girderRight: mid + w * 0.3,
  );
}

/// The piers of street [i]'s viaduct from [a] to [b], as [bridgePiers]:
/// one under a narrow deck, two (three) under a wide one, [viaductSpan] or
/// less apart; where one would stand on a road, all of that row a little
/// along either way, else that one left out.
List<(double, double, double, double, double, double)> viaductPiers(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b,
) {
  final out = <(double, double, double, double, double, double)>[];
  final inner = b - a - 6;
  if (inner <= 0) return out;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  // (At [s]: each of its row, null where it has no room, and whether
  // that is for a road.)
  (List<(double, double, double, double, double, double)>, int) row(double s) {
    final (x, z, fx, fz) = net.frameAt(i, s);
    final e = viaductAcross(net, i, s);
    final w = e.right - e.left, mid = (e.left + e.right) / 2;
    final os = w < 10
        ? [mid]
        : w < 22
        ? [mid - w * 0.17, mid + w * 0.17]
        : [mid - w * 0.21, mid, mid + w * 0.21];
    final here = <(double, double, double, double, double, double)>[];
    var blocked = 0;
    for (final o in os) {
      final top =
          streetSurfaceAt(d, net, i, s, o) -
          streetLift -
          deckDepth(net.streets[i]);
      final px = x - fz * o, pz = z + fx * o;
      if (px.abs() > hw - 0.8 || pz.abs() > hd - 0.8) continue;
      const r = viaductPier / 2;
      var clear = true;
      for (var k = 0; k < 8; k++) {
        final t = k * math.pi / 4;
        if (net.outer(px + r * math.cos(t), pz + r * math.sin(t)) < 0.4) {
          clear = false;
        }
      }
      if (!clear) {
        blocked++;
        continue;
      }
      final foot =
          landAtGrid(
            d,
            (px + hw) / RoomDesign.cell,
            (pz + hd) / RoomDesign.cell,
          ) -
          0.3;
      if (top - foot < 0.5) continue;
      here.add((px, pz, foot, top, fx, fz));
    }
    return (here, blocked);
  }

  final n = math.max(1, (inner / viaductSpan).ceil());
  final along = inner < viaductSpan
      ? [(a + b) / 2]
      : [for (var k = 0; k <= n; k++) a + 3 + inner * k / n];
  final step = inner / n;
  for (final s in along) {
    if (deckCarried(net, i, s)) continue;
    var best = row(s);
    for (var by = 1.0; best.$2 > 0 && by <= step * 0.45; by += 1) {
      for (final q in [s - by, s + by]) {
        if (q < a + 2.5 || q > b - 2.5) continue;
        final r = row(q);
        if (r.$2 < best.$2) best = r;
      }
    }
    out.addAll(best.$1);
  }
  return out;
}

/// One lamp of a viaduct: [s] metres along its street, [o] to the right of
/// its middle line; [at] the middle of its face, [out] the way it shines.
typedef ViaductLamp = ({
  double s,
  double o,
  Vector3 at,
  Vector3 out,
  bool under,
});

/// How far along a viaduct from [a] to [b] its lamps [gap] metres apart
/// are.
List<double> viaductLampSpots(double a, double b, double gap) {
  final n = math.max(1, ((b - a) / gap).round());
  return [for (var k = 0; k < n; k++) a + (b - a) * (k + 0.5) / n];
}

/// The lamps of street [i]'s viaduct from [a] to [b]: set in its barriers'
/// inner faces every [viaductLampGap] metres, and under its deck beside
/// the girder, left and right in turn, every [viaductUnderGap].
List<ViaductLamp> viaductLamps(
  RoomDesign d,
  StreetNet net,
  int i,
  double a,
  double b,
) {
  final st = net.streets[i];
  final look = st.viaduct;
  if (look == null) return const [];
  final out = <ViaductLamp>[];
  Vector3 at(double s, double o, double h) {
    final (x, z, fx, fz) = net.frameAt(i, s);
    return Vector3(
      x - fz * o,
      streetSurfaceAt(d, net, i, s, o) + h,
      z + fx * o,
    );
  }

  List<double> along(double gap) => viaductLampSpots(a, b, gap);

  if (look.barrierLamps) {
    final base = st.walk > 0 ? math.max(st.kerb, 0.0) : 0.0;
    for (final s in along(viaductLampGap)) {
      final e = viaductAcross(net, i, s);
      final (_, _, fx, fz) = net.frameAt(i, s);
      for (final right in const [false, true]) {
        // (None where its barrier has a gap or it is open to a slip road.)
        final whole = st.openTo(right: right, from: s - 0.5, to: s + 0.5);
        if (whole.length != 1 || whole.single != (s - 0.5, s + 0.5)) continue;
        if ([-1.0, 0.0, 1.0].any(
          (q) =>
              deckOpen(d, net, i, (s + q).clamp(a, b).toDouble(), right: right),
        )) {
          continue;
        }
        final way = right ? -1.0 : 1.0;
        final o = right
            ? e.right - viaductBarrierWidth + viaductFace(0.68)
            : e.left + viaductBarrierWidth - viaductFace(0.68);
        out.add((
          s: s,
          o: o,
          at: at(s, o, base + 0.68),
          out: Vector3(-fz * way, 0, fx * way),
          under: false,
        ));
      }
    }
  }
  if (look.underLamps) {
    double wing(double s, bool right) {
      final e = viaductAcross(net, i, s);
      return right
          ? (e.right + e.girderRight) / 2
          : (e.left + e.girderLeft) / 2;
    }

    for (final (k, mid) in along(viaductUnderGap).indexed) {
      var (s, o) = (mid, wing(mid, k.isOdd));
      // (Over the middle of a road that passes under it there.)
      var near = -0.5;
      for (
        var q = mid - viaductUnderGap / 2;
        q <= mid + viaductUnderGap / 2;
        q += 0.5
      ) {
        if (q < a || q > b) continue;
        for (final right in const [false, true]) {
          final x = at(q, wing(q, right), 0);
          for (final j in net.streetsNear(x.x, x.z)) {
            if (j == i || net.roadOf(j, x.x, x.z) >= near) continue;
            if (net.slipOf(j) == i || net.slipOf(i) == j) continue;
            if (net.forkOf(j)?.host == i || net.forkOf(i)?.host == j) continue;
            if (net.isOffLand(j, net.spot(j, x.x, x.z).s)) continue;
            near = net.roadOf(j, x.x, x.z);
            (s, o) = (q, wing(q, right));
          }
        }
      }
      final p = at(s, o, -bridgeDeck - 0.12);
      // (None in the ground, by its ends.)
      if (p.x.abs() > d.widthM / 2 || p.z.abs() > d.depthM / 2) continue;
      final land = landAtGrid(
        d,
        (p.x + d.widthM / 2) / RoomDesign.cell,
        (p.z + d.depthM / 2) / RoomDesign.cell,
      );
      if (p.y - land < 1.5) continue;
      out.add((s: s, o: o, at: p, out: Vector3(0, -1, 0), under: true));
    }
  }
  return out;
}

/// How far a barrier's inner face leans back from its foot, [h] metres up
/// it.
double viaductFace(double h) => h < 0.35
    ? 0.16 * h / 0.35
    : 0.16 + 0.06 * (h - 0.35) / (viaductBarrier - 0.35);

/// How a viaduct's lamps shine: [under] its deck, or from its barriers.
LightTag viaductLight(ViaductLook look, {required bool under}) => under
    ? LightTag(0, 0, 0, colour: look.light.colour, range: 9, power: 2)
    : LightTag(0, 0, 0, colour: look.light.colour, range: 4);
