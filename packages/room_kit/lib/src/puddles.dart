/// Puddles after rain (master list step 10j4, part 1): where water stands
/// on an outdoor area's streets once it has rained, worked out from the
/// streets and the buildings alone, the same each time: along the
/// kerbs (the gutters), in the low points of a road's dips, in
/// potholes on plain roads, on wide pavements, and on the paved lots in
/// front of buildings. The model builds them (shown when the area is wet,
/// [RoomDesign.rainy]; in the file either way, so a game can show them
/// after rain), each tinted by the lights near it (puddle_build.dart).
library;

import 'dart:math' as math;

import 'arena_data.dart' show arenaClear;
import 'design.dart';

/// One puddle: its middle ([x], [z], room space metres), its half
/// sizes along ([along]) and across ([across]) its long way, which
/// points [yaw] radians about +y (0 along +z), the [seed] of its ragged
/// edge, and what it lies in ([kind]: `kerbside`, `dip`, `pothole`,
/// `pavement`, `lot`, `arena`) and on ([street]'s or [building]'s).
class StreetPuddle {
  const StreetPuddle({
    required this.id,
    required this.kind,
    required this.x,
    required this.z,
    required this.along,
    required this.across,
    required this.yaw,
    required this.seed,
    this.street,
    this.building,
  });
  final String id, kind;
  final double x, z, along, across, yaw;
  final int seed;
  final String? street, building;

  /// Whether it lies on a road (else a pavement or a lot).
  bool get onRoad => kind == 'kerbside' || kind == 'dip' || kind == 'pothole';
}

final _cache = Expando<List<StreetPuddle>>();

/// [d]'s puddles (none indoors, or without streets or arenas).
List<StreetPuddle> streetPuddles(RoomDesign d) => _cache[d.land] ??= _place(d);

int _hash(int a, int b, int c) {
  var h = (a * 374761393 + b * 668265263 + c * 1274126177) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// 0..1 from ([a], [b], [c]), the same each time.
double _u(int a, int b, int c) => (_hash(a, b, c) % 10007) / 10007;

List<StreetPuddle> _place(RoomDesign d) {
  if (!d.outdoor || (d.streets.isEmpty && d.arenas.isEmpty)) return const [];
  final net = streetNetOf(d);
  final out = <StreetPuddle>[];
  final hw = d.widthM / 2, hd = d.depthM / 2;
  bool inside(double x, double z, double r) =>
      x.abs() < hw - r - 0.5 && z.abs() < hd - r - 0.5;

  // (Those laid so far by squares wider than two of the widest reach.)
  const cell = 8.0;
  final laid = <(int, int), List<StreetPuddle>>{};
  void add(
    String kind,
    double x,
    double z,
    double along,
    double across,
    double yaw, {
    String? street,
    String? building,
  }) {
    final r = math.max(along, across);
    if (!inside(x, z, r)) return;
    // (Not over another puddle.)
    final ci = (x / cell).floor(), cj = (z / cell).floor();
    for (var j = cj - 1; j <= cj + 1; j++) {
      for (var i = ci - 1; i <= ci + 1; i++) {
        for (final p in laid[(i, j)] ?? const <StreetPuddle>[]) {
          final dx = p.x - x, dz = p.z - z;
          final rr = math.max(p.along, p.across) + r + 0.3;
          if (dx * dx + dz * dz < rr * rr) return;
        }
      }
    }
    out.add(
      StreetPuddle(
        id: 'puddle_${out.length + 1}',
        kind: kind,
        x: x,
        z: z,
        along: along,
        across: across,
        yaw: yaw,
        seed: _hash(out.length, (x * 10).round(), (z * 10).round()),
        street: street,
        building: building,
      ),
    );
    (laid[(ci, cj)] ??= []).add(out.last);
  }

  for (var i = 0; i < net.streets.length; i++) {
    final st = net.streets[i];
    final len = net.length(i);
    if (len < 6) continue;
    final si = st.id.hashCode & 0xFFFF;
    // (At s, [o] metres right of its line (left below 0): the point,
    // the way along, and whether the whole puddle lies where it should:
    // on its road ([road]) and clear of other streets' roads, or on a
    // pavement or a lot, off every road.)
    (double, double, double)? at(double s, double o, double r, bool road) {
      if (s < 0 || s > len || net.isOffLand(i, s)) return null;
      // (Off a banked curve the water runs away.)
      if (net.bankAt(i, s).abs() > 2) return null;
      final (x, z, fx, fz) = net.frameAt(i, s);
      final px = x - fz * o, pz = z + fx * o;
      for (final j in net.streetsNear(px, pz)) {
        if (j != i && net.roadOf(j, px, pz) < r + 1) return null;
      }
      if (road) {
        if (net.roadOf(i, px, pz) > -r * 0.6) return null;
      } else {
        if (net.road(px, pz, past: 0) < r || net.paved(px, pz, past: 0) > -r) {
          return null;
        }
      }
      return (px, pz, math.atan2(fx, fz));
    }

    // Along the kerbs: the gutters, every 12 m or so, sides in turn.
    if (st.kerb > 0 || st.walk > 0) {
      for (var k = 0; 6 + k * 12.0 < len - 3; k++) {
        if (_u(si, k, 1) < 0.35) continue;
        final s = 6 + k * 12.0 + (_u(si, k, 2) - 0.5) * 4;
        final sc = net.sectionAt(i, s);
        final right = k.isEven;
        final across = 0.32 + 0.18 * _u(si, k, 3);
        final o = right ? sc.right - across - 0.2 : -(sc.left - across - 0.2);
        final p = at(s, o, across, true);
        if (p == null) continue;
        add(
          'kerbside',
          p.$1,
          p.$2,
          0.9 + 0.9 * _u(si, k, 4),
          across,
          p.$3,
          street: st.id,
        );
      }
    }
    // In a road's dips: where it climbs away both ways, water stands.
    const step = 2.0, reach = 10.0;
    final ys = [
      for (var s = 0.0; s <= len; s += step) streetSurfaceAt(d, net, i, s),
    ];
    for (var k = 1; k + 1 < ys.length; k++) {
      if (!(ys[k] < ys[k - 1] && ys[k] <= ys[k + 1])) continue;
      final a = math.max(0, k - (reach / step).round());
      final b = math.min(ys.length - 1, k + (reach / step).round());
      if (ys[a] - ys[k] < 0.25 || ys[b] - ys[k] < 0.25) continue;
      final s = k * step;
      final sc = net.sectionAt(i, s);
      final across = math.min(2.0, (sc.left + sc.right) / 2 - 0.3);
      final p = at(s, (sc.right - sc.left) / 2, across, true);
      if (p != null) {
        add('dip', p.$1, p.$2, 2.6, across, p.$3, street: st.id);
      }
    }
    // Potholes on plain roads (not highways): every 30 m or so, now
    // and then, in a lane.
    if (st.style == StreetStyle.plain && st.median == 0) {
      for (var k = 0; 15 + k * 30.0 < len - 3; k++) {
        if (_u(si, k, 11) < 0.55) continue;
        final s = 15 + k * 30.0 + (_u(si, k, 12) - 0.5) * 10;
        final sc = net.sectionAt(i, s);
        final side = _u(si, k, 13) < 0.5 ? -1.0 : 1.0;
        final o = side > 0 ? sc.right * 0.45 : -sc.left * 0.45;
        final r = 0.45 + 0.25 * _u(si, k, 14);
        final p = at(s, o, r, true);
        if (p == null) continue;
        add('pothole', p.$1, p.$2, r * 1.2, r, p.$3, street: st.id);
      }
    }
    // On wide pavements, now and then.
    if (st.walk >= 1.5) {
      for (var k = 0; 13 + k * 26.0 < len - 3; k++) {
        if (_u(si, k, 21) < 0.6) continue;
        final s = 13 + k * 26.0 + (_u(si, k, 22) - 0.5) * 6;
        final sc = net.sectionAt(i, s);
        final right = _u(si, k, 23) < 0.5;
        final o = right ? sc.right + st.walk / 2 : -(sc.left + st.walk / 2);
        final across = math.min(0.5, st.walk / 2 - 0.25);
        final p = at(s, o, across, false);
        if (p == null) continue;
        add(
          'pavement',
          p.$1,
          p.$2,
          0.7 + 0.4 * _u(si, k, 24),
          across,
          p.$3,
          street: st.id,
        );
      }
    }
  }
  // On the paved lots, in front of each building: where people stand at
  // a shop's door, under its sign.
  for (final b in d.buildings) {
    if (b.paving < 1.5) continue;
    final (x0, z0, x1, z1) = buildingRect(d, b);
    final fx = math.sin(b.facing.yaw), fz = math.cos(b.facing.yaw);
    final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
    final reach = fx.abs() * (x1 - x0) / 2 + fz.abs() * (z1 - z0) / 2;
    final out0 = reach + b.paving * 0.5;
    final bi = b.id.hashCode & 0xFFFF;
    final width = (x1 - x0) * fz.abs() + (z1 - z0) * fx.abs();
    for (var k = 0; k < 2; k++) {
      if (k == 1 && width < 10) break;
      final side = width < 10 ? 0.0 : (k == 0 ? -0.25 : 0.2) * width;
      final px = cx + fx * out0 + fz * side, pz = cz + fz * out0 - fx * side;
      final across = math.min(0.65, b.paving * 0.3);
      final along = 1.0 + 0.6 * _u(bi, k, 31);
      if (net.road(px, pz, past: 0) < along ||
          net.paved(px, pz, past: 0) > -across) {
        continue;
      }
      add(
        'lot',
        px,
        pz,
        along,
        across,
        b.facing.yaw + math.pi / 2,
        building: b.id,
      );
    }
  }
  // On an arena's floor: ruts and hollows full of water, about one to
  // every 120 square metres, clear of its middle and its pools.
  for (final (ai, s) in arenaShapesOf(d).indexed) {
    const each = 11.0;
    var x0 = 0.0, x1 = 0.0, z0 = 0.0, z1 = 0.0;
    for (final e in s.edge) {
      x0 = math.min(x0, e.x - s.cx);
      x1 = math.max(x1, e.x - s.cx);
      z0 = math.min(z0, e.z - s.cz);
      z1 = math.max(z1, e.z - s.cz);
    }
    var k = 0;
    for (var gz = z0 + each / 2; gz < z1; gz += each) {
      for (var gx = x0 + each / 2; gx < x1; gx += each) {
        k++;
        final x = s.cx + gx + (_u(ai, k, 41) - 0.5) * 6;
        final z = s.cz + gz + (_u(ai, k, 42) - 0.5) * 6;
        final along = 0.9 + 1.3 * _u(ai, k, 43);
        if (!arenaClear(d, s, x, z, room: along + 0.4)) continue;
        if (net.streets.isNotEmpty && net.road(x, z) < along) continue;
        add(
          'arena',
          x,
          z,
          along,
          along * (0.45 + 0.3 * _u(ai, k, 44)),
          _u(ai, k, 45) * math.pi,
        );
      }
    }
  }
  return out;
}
