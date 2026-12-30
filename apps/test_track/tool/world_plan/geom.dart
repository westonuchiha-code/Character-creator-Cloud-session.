// The plan's streets worked out: corner points to straights and curves, the
// line sampled every 2 m, ends snapped to what they join, and the land.
library;

import 'dart:math' as math;

import 'plan.dart' as plan;

const gravity = 9.81;

/// The sideways grip the bends are designed for (the cars hold 0.9 to 1 g).
const designGrip = 0.92;

double gripSpeedKmh(double radius) =>
    math.sqrt(designGrip * gravity * radius) * 3.6;

/// A point of a street's middle line.
class Pt {
  Pt(this.x, this.z, this.y, this.s, this.hx, this.hz, this.radius, this.grade);
  final double x, z;
  double y;
  final double s, hx, hz;

  /// 0 on a straight; else the bend's radius, + to the right.
  final double radius;
  double grade;
}

/// A piece as the Room Creator lays it.
class Piece {
  Piece(this.curve, this.length, this.radius, this.angle, this.s0);
  final bool curve;
  final double length, radius;

  /// Degrees, + to the right.
  final double angle;
  final double s0;
  double rise = 0;
  Map<String, Object> toJson() => {
    'kind': curve ? 'curve' : 'straight',
    'length': _r(length, 2),
    if (curve) 'radius': _r(radius, 2),
    if (curve) 'angle': _r(angle, 2),
    'rise': _r(rise, 3),
    'grade': _r(rise / length * 100, 1),
  };
}

double _r(double v, int n) {
  final p = math.pow(10, n);
  return (v * p).round() / p;
}

class Street {
  Street(Map<String, Object> d) : data = {...d};
  final Map<String, Object> data;
  String get id => data['id']! as String;
  String get kind => data['kind']! as String;
  final pieces = <Piece>[];
  final pts = <Pt>[];
  double length = 0;
  late List<List<double>> corners;
  final problems = <String>[];

  /// Half of the road: lanes and median (no pavement).
  double get half {
    final l = (data['lanes']! as List).cast<int>();
    return ((l[0] + l[1]) * (data['lane']! as double) +
                (data['median']! as double)) /
            2 +
        (kind == 'highway' ? 1.5 : 0.3);
  }

  double get halfAll => half + (data['walk']! as double);

  Pt at(double s) {
    final i = (s / 2).floor().clamp(0, pts.length - 2);
    final a = pts[i], b = pts[i + 1];
    final t = ((s - a.s) / (b.s - a.s)).clamp(0.0, 1.0);
    return Pt(
      a.x + (b.x - a.x) * t,
      a.z + (b.z - a.z) * t,
      a.y + (b.y - a.y) * t,
      s,
      a.hx,
      a.hz,
      a.radius,
      a.grade,
    );
  }

  /// The nearest point of the line to (x, z): its station and distance.
  (double s, double d) nearest(double x, double z) {
    var best = double.infinity, bs = 0.0;
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final dx = b.x - a.x, dz = b.z - a.z;
      final l2 = dx * dx + dz * dz;
      final t = l2 == 0
          ? 0.0
          : (((x - a.x) * dx + (z - a.z) * dz) / l2).clamp(0.0, 1.0);
      final px = a.x + dx * t, pz = a.z + dz * t;
      final d = (px - x) * (px - x) + (pz - z) * (pz - z);
      if (d < best) {
        best = d;
        bs = a.s + (b.s - a.s) * t;
      }
    }
    return (bs, math.sqrt(best));
  }

  /// Bridge and tunnel stretches as stations: (kind, name, from, to).
  final spans = <(String, String, double, double)>[];
  String? spanAt(double s) {
    for (final sp in spans) {
      if (s >= sp.$3 && s <= sp.$4) return sp.$1;
    }
    return null;
  }
}

/// Lays [st] out from its corner points.
void layOut(Street st) {
  final c = st.corners;
  final n = c.length;
  // Tangent lengths of the rounded corners.
  final tan = List<double>.filled(n, 0);
  final turn = List<double>.filled(n, 0);
  for (var i = 1; i < n - 1; i++) {
    final ax = c[i][0] - c[i - 1][0], az = c[i][1] - c[i - 1][1];
    final bx = c[i + 1][0] - c[i][0], bz = c[i + 1][1] - c[i][1];
    final la = math.sqrt(ax * ax + az * az), lb = math.sqrt(bx * bx + bz * bz);
    final cross = (ax * bz - az * bx) / (la * lb);
    final dot = (ax * bx + az * bz) / (la * lb);
    final ang = math.atan2(cross, dot);
    final r = c[i][3];
    if (r > 0) {
      turn[i] = ang;
      tan[i] = r * math.tan(ang.abs() / 2);
    } else if (ang.abs() > 0.02) {
      st.problems.add(
        'corner $i turns ${(ang * 57.3).toStringAsFixed(1)} degrees with no curve',
      );
    }
  }
  st.pieces.clear();
  st.pts.clear();
  // Height control: (station, y).
  final ctl = <(double, double)>[(0, c[0][2])];
  var s = 0.0;
  final raw = <(double x, double z, double hx, double hz, double r)>[];
  void straight(double x, double z, double hx, double hz, double len) {
    if (len < 0.01) return;
    st.pieces.add(Piece(false, len, 0, 0, s));
    final steps = math.max(1, (len / 0.5).ceil());
    for (var k = 0; k < steps; k++) {
      final d = len * k / steps;
      raw.add((x + hx * d, z + hz * d, hx, hz, 0));
    }
    s += len;
  }

  var px = c[0][0], pz = c[0][1];
  for (var i = 1; i < n; i++) {
    final dx = c[i][0] - c[i - 1][0], dz = c[i][1] - c[i - 1][1];
    final len = math.sqrt(dx * dx + dz * dz);
    final hx = dx / len, hz = dz / len;
    final run = len - tan[i - 1] - tan[i];
    if (run < -0.05) {
      st.problems.add(
        'corners ${i - 1} and $i: curves overlap by ${(-run).toStringAsFixed(1)} m',
      );
    }
    straight(px, pz, hx, hz, math.max(0, run));
    px += hx * math.max(0, run);
    pz += hz * math.max(0, run);
    if (i == n - 1) {
      ctl.add((s, c[i][2]));
      raw.add((px, pz, hx, hz, 0));
      break;
    }
    if (tan[i] == 0) {
      ctl.add((s, c[i][2]));
      continue;
    }
    // The curve: two halves, so the slope can change at its middle.
    final r = c[i][3], a = turn[i], sign = a.sign;
    final cx = px - hz * r * sign, cz = pz + hx * r * sign;
    final arc = r * a.abs();
    for (var h = 0; h < 2; h++) {
      st.pieces.add(Piece(true, arc / 2, r, a * 57.29578 / 2, s + arc / 2 * h));
    }
    final steps = math.max(2, (arc / 0.5).ceil());
    for (var k = 0; k < steps; k++) {
      final t = a * k / steps;
      final ct = math.cos(t), sn = math.sin(t);
      // The spoke from the centre to the start, turned by t.
      final ox = px - cx, oz = pz - cz;
      raw.add((
        cx + ox * ct - oz * sn,
        cz + ox * sn + oz * ct,
        hx * ct - hz * sn,
        hx * sn + hz * ct,
        r * sign,
      ));
    }
    ctl.add((s + arc / 2, c[i][2]));
    s += arc;
    final ox = px - cx, oz = pz - cz;
    px = cx + ox * math.cos(a) - oz * math.sin(a);
    pz = cz + ox * math.sin(a) + oz * math.cos(a);
  }
  st.length = s;
  double yAt(double at) {
    for (var i = 1; i < ctl.length; i++) {
      if (at <= ctl[i].$1 + 1e-6) {
        final a = ctl[i - 1], b = ctl[i];
        final t = b.$1 == a.$1 ? 0.0 : (at - a.$1) / (b.$1 - a.$1);
        return a.$2 + (b.$2 - a.$2) * t;
      }
    }
    return ctl.last.$2;
  }

  // Resample every 2 m of station.
  final rs = <double>[0];
  for (var i = 1; i < raw.length; i++) {
    final dx = raw[i].$1 - raw[i - 1].$1, dz = raw[i].$2 - raw[i - 1].$2;
    rs.add(rs.last + math.sqrt(dx * dx + dz * dz));
  }
  final scale = s / rs.last;
  var j = 0;
  final count = (s / 2).ceil();
  for (var k = 0; k <= count; k++) {
    final at = math.min(s, k * 2.0);
    while (j < raw.length - 2 && rs[j + 1] * scale < at) {
      j++;
    }
    final a = raw[j], b = raw[j + 1];
    final sa = rs[j] * scale, sb = rs[j + 1] * scale;
    final t = sb == sa ? 0.0 : ((at - sa) / (sb - sa)).clamp(0.0, 1.0);
    st.pts.add(
      Pt(
        a.$1 + (b.$1 - a.$1) * t,
        a.$2 + (b.$2 - a.$2) * t,
        yAt(at),
        at,
        a.$3,
        a.$4,
        a.$5,
        (yAt(at + 0.5) - yAt(at - 0.5)),
      ),
    );
  }
  // Pieces split where the slope changes on a straight, and their rises.
  final out = <Piece>[];
  for (final p in st.pieces) {
    final cuts = <double>[
      p.s0,
      for (final c in ctl)
        if (c.$1 > p.s0 + 0.05 && c.$1 < p.s0 + p.length - 0.05) c.$1,
      p.s0 + p.length,
    ];
    for (var i = 0; i < cuts.length - 1; i++) {
      final l = cuts[i + 1] - cuts[i];
      out.add(
        Piece(p.curve, l, p.radius, p.angle * l / p.length, cuts[i])
          ..rise = yAt(cuts[i + 1]) - yAt(cuts[i]),
      );
    }
  }
  st.pieces
    ..clear()
    ..addAll(out);
}

/// Every street of the plan, laid out, ends snapped to what they join.
class Network {
  final streets = <String, Street>{};
  final rings = <String, Map<String, Object>>{};
  final problems = <String>[];

  Network() {
    for (final r in plan.roundabouts) {
      rings[r['id']! as String] = r;
    }
    for (final d in plan.streets) {
      final st = Street(d);
      st.corners = [
        for (final p in (d['points']! as List)) [...(p as List).cast<double>()],
      ];
      streets[st.id] = st;
    }
    // Twice: a street may join one laid out after it.
    for (var pass = 0; pass < 3; pass++) {
      for (final st in streets.values) {
        st.problems.clear();
        if (pass > 0) {
          _snap(st, 'from', 0);
          _snap(st, 'to', st.corners.length - 1);
        }
        layOut(st);
      }
    }
    for (final st in streets.values) {
      for (final sp in (st.data['spans'] as List? ?? const [])) {
        final m = sp as Map;
        final a = (m['from'] as List).cast<double>();
        final b = (m['to'] as List).cast<double>();
        final sa = st.nearest(a[0], a[1]), sb = st.nearest(b[0], b[1]);
        if (sa.$2 > 3 || sb.$2 > 3) {
          st.problems.add('span ${m['name']} is off the line');
        }
        st.spans.add((
          m['kind'] as String,
          m['name'] as String,
          math.min(sa.$1, sb.$1),
          math.max(sa.$1, sb.$1),
        ));
      }
      for (final p in st.problems) {
        problems.add('${st.id}: $p');
      }
    }
  }

  void _snap(Street st, String key, int i) {
    final j = st.data[key] as Map?;
    if (j == null) return;
    final c = st.corners[i];
    if (j['roundabout'] != null) {
      final r = rings[j['roundabout']]!;
      final at = (r['at']! as List).cast<double>();
      final rad = r['radius']! as double;
      final dx = c[0] - at[0], dz = c[1] - at[1];
      final l = math.sqrt(dx * dx + dz * dz);
      if ((l - rad).abs() > 1.5) {
        problems.add(
          '${st.id} $key: ${(l - rad).toStringAsFixed(1)} m off the ring',
        );
      }
      c[0] = at[0] + dx / l * rad;
      c[1] = at[1] + dz / l * rad;
      c[2] = r['y']! as double;
    } else if (j['street'] != null) {
      final t = streets[j['street']]!;
      if (j['continues'] == true) {
        final e = key == 'to' ? t.pts.first : t.pts.last;
        c[0] = e.x;
        c[1] = e.z;
        c[2] = e.y;
        return;
      }
      final side = (j['side'] as double?) ?? 0;
      final (s, d) = t.nearest(c[0], c[1]);
      final p = t.at(s);
      if ((d - side.abs()).abs() > 2.5) {
        problems.add(
          '${st.id} $key: ${d.toStringAsFixed(1)} m from ${t.id} (wanted ${side.abs()})',
        );
      }
      c[0] = p.x - p.hz * side;
      c[1] = p.z + p.hx * side;
      c[2] = p.y;
    }
  }

  double get paved =>
      streets.values.fold(0.0, (a, s) => a + s.length) +
      rings.values.fold(
        0.0,
        (a, r) => a + 2 * math.pi * (r['radius']! as double),
      );
}

// --- The land ---------------------------------------------------------

double _lerpList(List<List<double>> pts, double v) {
  // pts sorted by [0]; returns [1] at v.
  if (v <= pts.first[0]) return pts.first[1];
  for (var i = 1; i < pts.length; i++) {
    if (v <= pts[i][0]) {
      final a = pts[i - 1], b = pts[i];
      return a[1] + (b[1] - a[1]) * (v - a[0]) / (b[0] - a[0]);
    }
  }
  return pts.last[1];
}

final _east = [...plan.eastShore]..sort((a, b) => a[0].compareTo(b[0]));

/// How far (x, z) is inland of the shore (negative: out at sea), roughly.
double inland(double x, double z) {
  final south = _lerpList(plan.shore, x) - z;
  final east = z < _east.first[0] ? 1e9 : _lerpList(_east, z) - x;
  final cape = x > 172 ? 1e9 : south;
  return math.min(x > 172 ? east : math.min(cape, east), 1e9);
}

/// The base the hills stand on: the town's steps up from the sea.
const _steps = <List<double>>[
  [-192.0, 21.0],
  [-150.0, 16.5],
  [-104.0, 13.2],
  [-76.0, 12.2],
  [-34.0, 11.0],
  [-6.0, 7.8],
  [44.0, 7.4],
  [78.0, 3.8],
  [124.0, 3.4],
  [192.0, 3.0],
];

bool inside(List pts, double x, double z) {
  var c = false;
  for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    final a = (pts[i] as List).cast<double>(),
        b = (pts[j] as List).cast<double>();
    if ((a[1] > z) != (b[1] > z) &&
        x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]) {
      c = !c;
    }
  }
  return c;
}

/// The streets' own heights, which the land is shaped to (set by [Land]).
List<(double x, double z, double lift)> fitPoints = const [];

/// The land the streets lie on: the big shapes, eased toward the streets'
/// heights within 45 m of them, so hills are shaped round their roads.
double naturalHeight(double x, double z) {
  final y = shapeHeight(x, z);
  if (fitPoints.isEmpty || y < 0.3) return y;
  var sw = 0.0, sl = 0.0, near = 1e9;
  for (final p in fitPoints) {
    final dx = p.$1 - x, dz = p.$2 - z;
    final d2 = dx * dx + dz * dz;
    if (d2 > 2500) continue;
    final w = 1 / (d2 * d2 + 400);
    sw += w;
    sl += w * p.$3;
    if (d2 < near) near = d2;
  }
  if (sw == 0) return y;
  final t = ((math.sqrt(near) - 8) / 37).clamp(0.0, 1.0);
  return y + sl / sw * (1 - t * t * (3 - 2 * t));
}

/// The land's big shapes alone.
double shapeHeight(double x, double z) {
  var y = _lerpList(_steps, z);
  for (final h in plan.hills) {
    final at = (h['at']! as List).cast<double>();
    final dx = (x - at[0]) / (h['rx']! as double),
        dz = (z - at[1]) / (h['rz']! as double);
    y += (h['height']! as double) * math.exp(-(dx * dx + dz * dz));
  }
  // The valley of the canal north of the town.
  if (z < -70) {
    final d = (x + 30).abs();
    y -= 3.5 * math.exp(-d * d / 900) * ((-70 - z) / 40).clamp(0.0, 1.0);
  }
  final d = inland(x, z);
  if (d <= 0) return math.max(-3.0, d * 0.22);
  // Beach and cliff: the sand climbs gently, the cape steeply.
  // (The beach is 26 m of gentle sand, then the sea wall.)
  final cap = x > 118 ? d * 1.6 + 0.2 : d * 0.085 + math.max(0.0, d - 26) * 0.7;
  return math.min(y, cap);
}

/// The land as planned: the natural land, cut and filled along the streets
/// and the paths, on a grid.
class Land {
  Land(Network net, {this.cell = 2.0})
    : nx = (plan.worldSize[0] / cell).round() + 1,
      nz = (plan.worldSize[1] / cell).round() + 1 {
    h = List<double>.filled(nx * nz, 0);
    fitPoints = const [];
    fitPoints = [
      for (final st in net.streets.values)
        for (final p in st.pts)
          if (p.s % 6 == 0 &&
              st.spanAt(p.s) == null &&
              !st.spans.any(
                (e) => e.$1 == 'tunnel' && p.s > e.$3 - 45 && p.s < e.$4 + 45,
              ))
            (p.x, p.z, p.y - shapeHeight(p.x, p.z)),
    ];
    // Road points in buckets of 16 m.
    final buckets = <int, List<(Pt, double, bool)>>{};
    void put(Pt p, double half, bool soft) {
      final k = ((p.x + 400) ~/ 16) * 1000 + ((p.z + 400) ~/ 16);
      (buckets[k] ??= []).add((p, half, soft));
    }

    for (final st in net.streets.values) {
      for (final p in st.pts) {
        final sp = st.spanAt(p.s);
        if (sp != null) continue;
        put(p, st.halfAll, false);
      }
    }
    for (final r in net.rings.values) {
      final at = (r['at']! as List).cast<double>();
      for (var a = 0; a < 40; a++) {
        final t = a / 40 * 2 * math.pi;
        put(
          Pt(
            at[0] + 14 * math.cos(t),
            at[1] + 14 * math.sin(t),
            r['y']! as double,
            0,
            0,
            0,
            0,
            0,
          ),
          5.5,
          false,
        );
      }
      put(Pt(at[0], at[1], r['y']! as double, 0, 0, 0, 0, 0), 9, false);
    }
    for (final p in plan.paths) {
      final hs = (p['heights'] as List?)?.cast<double>();
      if (hs == null) continue;
      final pts = (p['points']! as List);
      for (var i = 0; i < pts.length - 1; i++) {
        final a = (pts[i] as List).cast<double>(),
            b = (pts[i + 1] as List).cast<double>();
        final len = math.sqrt(
          (b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]),
        );
        for (var d = 0.0; d <= len; d += 2) {
          final t = d / len;
          put(
            Pt(
              a[0] + (b[0] - a[0]) * t,
              a[1] + (b[1] - a[1]) * t,
              hs[i] + (hs[i + 1] - hs[i]) * t,
              0,
              0,
              0,
              0,
              0,
            ),
            (p['width']! as double) / 2,
            true,
          );
        }
      }
    }
    for (var iz = 0; iz < nz; iz++) {
      for (var ix = 0; ix < nx; ix++) {
        final x = -plan.worldSize[0] / 2 + ix * cell,
            z = -plan.worldSize[1] / 2 + iz * cell;
        var y = naturalHeight(x, z);
        var best = double.infinity;
        double? ry;
        var soft = false;
        final bx = (x + 400) ~/ 16, bz = (z + 400) ~/ 16;
        for (var ox = -2; ox <= 2; ox++) {
          for (var oz = -2; oz <= 2; oz++) {
            for (final e in buckets[(bx + ox) * 1000 + bz + oz] ?? const []) {
              final dx = e.$1.x - x, dz = e.$1.z - z;
              final d = math.sqrt(dx * dx + dz * dz) - e.$2;
              // A channel wins inside its own width only.
              if (e.$3 && d > 2.2) continue;
              if (d < best) {
                best = d;
                ry = e.$1.y;
                soft = e.$3;
              }
            }
          }
        }
        if (ry != null && y > -0.5) {
          final reach = soft ? 2.2 : 12.0;
          final t = ((best - 1) / reach).clamp(0.0, 1.0);
          final w = 1 - t * t * (3 - 2 * t);
          y = y + (ry - y) * w;
        }
        h[iz * nx + ix] = y;
      }
    }
  }

  final double cell;
  final int nx, nz;
  late final List<double> h;

  double at(double x, double z) {
    final fx = ((x + plan.worldSize[0] / 2) / cell).clamp(0.0, nx - 1.001),
        fz = ((z + plan.worldSize[1] / 2) / cell).clamp(0.0, nz - 1.001);
    final ix = fx.floor(), iz = fz.floor();
    final tx = fx - ix, tz = fz - iz;
    final a = h[iz * nx + ix], b = h[iz * nx + ix + 1];
    final c = h[(iz + 1) * nx + ix], d = h[(iz + 1) * nx + ix + 1];
    return (a + (b - a) * tx) * (1 - tz) + (c + (d - c) * tx) * tz;
  }
}

/// What a spot of land is painted as: sea, sand, lot, woods, field, rock,
/// grass.
String coverAt(double x, double z, double y, double slope) {
  if (y < 0 && inland(x, z) <= 0) return 'sea';
  for (final a in plan.areas) {
    if (inside(a['outline']! as List, x, z)) {
      final k = a['kind']! as String;
      if (k == 'rock' && slope < 0.5 && y > 4) continue;
      return k;
    }
  }
  if (slope > 0.75) return 'rock';
  return 'grass';
}
