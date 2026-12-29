/// Grading: man-made ground never bends over curved land.
///
/// Ground laid in a finish that may not bend ([RoomFinish.bends] false:
/// paving, asphalt, concrete, slabs, kerbs) lies in pieces that are each
/// flat or one straight slope, so its slabs stay square: every street
/// (its road, kerbs and pavements) and every path in such a finish. Each
/// such line ([GradeLine]) runs at one straight grade from each of its
/// points to the next, the heights taken from the land there, with a
/// flat landing round each turn and each place where two lines meet (so
/// they meet level), and its pieces broken where it crosses a level or a
/// ramp's edge (landforms.dart: themselves flat pieces) so it lies on
/// them. Across a line the ground is level.
///
/// The land gives way to it: under a line's footprint the land is cut or
/// filled to the line's height, and beside it the land eases back to its
/// own shape over a bank ([soilAtGrid]: the land as graded,
/// [naturalSoilAtGrid]: as sculpted). Terrain painted in such a ground
/// levels itself the same way ([levelledSoilAtGrid]): each patch of it
/// (the points where such grounds weigh at least half) lies on one plane
/// fitted to the land there (flat, or one straight slope), the land
/// round it cut or filled and easing back over a bank. Natural ground (grass, earth, sand,
/// loose gravel) keeps its curves everywhere else.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'design.dart';
import 'finishes.dart' show groundBends;
import 'road_lead.dart';

/// One straight-graded line of man-made ground: a street or a path.
class GradeLine {
  GradeLine._(
    this.pts,
    this.half,
    this.outer,
    this.isStreet,
    this.source, [
    this.stops,
    this.raise,
    this.bridges = const [],
    this.tilt,
    this.tunnels = const [],
  ]) : along = _lengths(pts);

  /// A road's own height over its grade [s] metres along it (its pieces'
  /// rises: an embankment or a cutting; null: none).
  final double Function(double s)? raise;

  /// How much higher than its middle line a banked road is at (x, z)
  /// (level past its pavements' edges; [from]: as it is that far along
  /// it; [past]: leaning on that far past them). Null: level across, all
  /// along it.
  final double Function(double x, double z, {double? from, double past})? tilt;

  /// A road's tunnels (from, to along it; among its [bridges] too: the
  /// land is not graded to it there).
  final List<(double, double)> tunnels;

  /// A road's bridges (from, to along it): the land under them is left
  /// as it is (their ends' embankments easing down under them).
  final List<(double, double)> bridges;

  /// Whether [s] metres along it is on one of its bridges (or within
  /// [margin] metres of one).
  bool _bridged(double s, [double margin = 0]) =>
      bridges.any((b) => s > b.$1 - margin && s < b.$2 + margin);

  /// Its surface's height [s] metres along it: its grade and its raise.
  double surface(double s) => profile(s) + (raise?.call(s) ?? 0);

  /// Which of its points are stations (null: every one, with a landing
  /// round each turn; a road laid in pieces: its pieces' joints, no
  /// landings, its curves smooth).
  final Set<int>? stops;

  /// What it was made from: its street or its path.
  final Object source;

  /// The banked roads it runs onto.
  final ontoBank = <GradeLine>{};

  /// Its middle line's points (room space, metres).
  final List<(double, double)> pts;

  /// How far from its middle line its hard surface reaches (a street's
  /// road), and its whole footprint (with a street's pavements).
  final double half, outer;
  final bool isStreet;

  /// How far along it each point is.
  final List<double> along;

  /// Its stations, in order along it: where (s), how high, and how far
  /// either side it lies flat (a landing).
  final stations = <(double, double, double)>[];

  static List<double> _lengths(List<(double, double)> p) {
    final a = <double>[0];
    for (var i = 1; i < p.length; i++) {
      a.add(
        a.last +
            math.sqrt(
              math.pow(p[i].$1 - p[i - 1].$1, 2) +
                  math.pow(p[i].$2 - p[i - 1].$2, 2),
            ),
      );
    }
    return a;
  }

  double get length => along.last;

  /// The point [s] metres along it, and its direction there.
  (double, double, double, double) at(double s) {
    for (var k = 1; k < pts.length; k++) {
      if (s <= along[k] || k == pts.length - 1) {
        final len = math.max(1e-9, along[k] - along[k - 1]);
        final t = ((s - along[k - 1]) / len).clamp(0.0, 1.0);
        final (ax, az) = pts[k - 1];
        final (bx, bz) = pts[k];
        return (
          ax + (bx - ax) * t,
          az + (bz - az) * t,
          (bx - ax) / len,
          (bz - az) / len,
        );
      }
    }
    final (x, z) = pts.last;
    return (x, z, 1, 0);
  }

  /// How far ([x], [z]) is from its middle line, and how far along it.
  /// (Round a turn, as far as from the two sides' lines: a mitred
  /// corner, as a path's strip is.)
  (double, double) spot(double x, double z) {
    var best = double.infinity, bs = 0.0;
    double across(int k) {
      final (ax, az) = pts[k - 1];
      final (bx, bz) = pts[k];
      final dx = bx - ax, dz = bz - az;
      final len = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      return (((x - ax) * dz - (z - az) * dx) / len).abs();
    }

    for (var k = 1; k < pts.length; k++) {
      final (ax, az) = pts[k - 1];
      final (bx, bz) = pts[k];
      final dx = bx - ax, dz = bz - az;
      final len = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      final raw = ((x - ax) * dx + (z - az) * dz) / len;
      final t = raw.clamp(0.0, len);
      final px = ax + dx / len * t, pz = az + dz / len * t;
      var dist = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      if (!isStreet) {
        if (raw > len && k + 1 < pts.length) {
          dist = math.max(across(k), across(k + 1));
        } else if (raw < 0 && k > 1) {
          dist = math.max(across(k), across(k - 1));
        }
      }
      if (dist < best) {
        best = dist;
        bs = along[k - 1] + t;
      }
    }
    return (best, bs);
  }

  /// Its height [s] metres along it: flat on each station's landing,
  /// one straight slope between landings.
  double profile(double s) {
    final st = stations;
    if (st.isEmpty) return 0;
    if (s <= st.first.$1 + st.first.$3) return st.first.$2;
    for (var k = 0; k + 1 < st.length; k++) {
      final (s0, h0, r0) = st[k];
      final (s1, h1, r1) = st[k + 1];
      if (s <= s0 + r0) return h0;
      if (s < s1 - r1) {
        final t = (s - (s0 + r0)) / math.max(1e-9, (s1 - r1) - (s0 + r0));
        return h0 + (h1 - h0) * t;
      }
      if (s <= s1 + r1) return h1;
    }
    return st.last.$2;
  }

  /// Where along it its pieces meet (a landing's ends, a slope's): its
  /// surface is one plane between each two (and past its ends, flat).
  List<double> get breaks => [
    0,
    length,
    for (final (s, _, r) in stations) ...[
      if (r > 0 && s - r > 1e-6) s - r,
      if (s > 1e-6 && s < length - 1e-6) s,
      if (r > 0 && s + r < length - 1e-6) s + r,
    ],
  ]..sort();
}

/// A design's straight-graded lines (see the library comment).
class GradeNet {
  GradeNet._(this.lines, this.streets);

  final List<GradeLine> lines;
  final StreetNet? streets;

  bool get isEmpty => lines.isEmpty;

  factory GradeNet.of(RoomDesign d) {
    if (!d.outdoor) return GradeNet._(const [], null);
    final lines = <GradeLine>[];
    final net = d.streets.isEmpty ? null : streetNetOf(d);
    for (var i = 0; i < (net?.streets.length ?? 0); i++) {
      final s = net!.streets[i];
      final half = s.byPieces ? net.maxHalf(i) : s.width / 2;
      lines.add(
        GradeLine._(
          net.line(i),
          half,
          half + s.walk,
          true,
          s,
          s.byPieces ? net.stops(i) : null,
          net.raised(i) ? (v) => net.elevAt(i, v) : null,
          net.offLand(i),
          net.banked(i)
              ? (x, z, {from, past = 0}) =>
                    net.tiltAt(i, x, z, from: from, past: past)
              : null,
          net.tunnels(i),
        ),
      );
    }
    for (final p in d.paths) {
      if (p.points.length < 2 || groundBends(p.ground)) continue;
      final half = p.width * RoomDesign.cell / 2;
      lines.add(
        GradeLine._(
          [for (final (x, z) in p.points) d.cellCentre(x, z)],
          half,
          half,
          false,
          p,
        ),
      );
    }
    final g = GradeNet._(lines, net);
    g._grade(d);
    return g;
  }

  /// The land as sculpted, with its levels and ramps (what the lines'
  /// stations are taken from).
  static double _land(RoomDesign d, double x, double z) {
    final gx = (x + d.widthM / 2) / RoomDesign.cell;
    final gz = (z + d.depthM / 2) / RoomDesign.cell;
    final soil = levelledSoilAtGrid(d, gx, gz);
    if (d.landforms.isEmpty) return soil;
    return math.max(soil, landformHeight(d, x, z));
  }

  /// Which lines have their stations (a slip road beside its street takes
  /// that road's, so it is graded after every other).
  late final _done = List.filled(lines.length, false);

  SlipLead? _leadOf(int i) => streets != null && i < streets!.streets.length
      ? streets!.leadOf(i)
      : null;

  void _grade(RoomDesign d) {
    for (final late in const [false, true]) {
      for (var i = 0; i < lines.length; i++) {
        if ((_leadOf(i) != null) != late) continue;
        _gradeLine(d, i);
        _done[i] = true;
      }
    }
  }

  void _gradeLine(RoomDesign d, int i) {
    final l = lines[i];
    final lead = _leadOf(i);
    final found = <(double, double, double, int)>[];
    final offBank = <(double, double)>[];
    // Its own points: a landing round each turn.
    for (var k = 0; k < l.pts.length; k++) {
      if (l.stops != null && !l.stops!.contains(k)) continue;
      // (Through a hill it runs straight, whatever stands over it.)
      if (l.tunnels.any(
        (t) => l.along[k] > t.$1 + 0.1 && l.along[k] < t.$2 - 0.1,
      )) {
        continue;
      }
      final (x, z) = l.pts[k];
      final turn = l.stops == null && k > 0 && k < l.pts.length - 1;
      found.add((
        l.along[k],
        _heightFor(d, i, x, z),
        turn ? l.outer * 2 + 1 : 0,
        turn ? 1 : 0,
      ));
    }
    // Where other lines meet it: a landing both share.
    for (var j = 0; j < lines.length; j++) {
      if (j == i) continue;
      final o = lines[j];
      final meet = <(double, double)>[
        for (final (x, z) in o.pts)
          if (l.spot(x, z).$1 < l.half + 1e-6) (x, z),
        for (final (x, z) in l.pts)
          if (o.spot(x, z).$1 < o.half + 1e-6) (x, z),
        ..._crossings(l, o),
      ];
      for (final (x, z) in meet) {
        final (_, s) = l.spot(x, z);
        final (px, pz, _, _) = l.at(s);
        // (One passing over the other on a bridge: they don't meet.)
        if (l._bridged(s, 1) || o._bridged(o.spot(px, pz).$2, 1)) continue;
        if (o.tilt != null) {
          // (A banked road: it is not level across, so this one comes
          // to the height of its edge on each side.)
          l.ontoBank.add(o);
          final at = _done[j]
              ? o.profile(o.spot(px, pz).$2)
              : _heightFor(d, i, px, pz);
          for (final e in _offBank(l, o, s)) {
            final (ex, ez, _, _) = l.at(e);
            final h = at + o.tilt!(ex, ez);
            found.add((e, h, 1.5, 2));
            offBank.add((e, h));
          }
          continue;
        }
        found.add((
          s,
          _done[j] ? o.profile(o.spot(px, pz).$2) : _heightFor(d, i, px, pz),
          math.max(l.outer, o.outer) + 1.5,
          2,
        ));
      }
    }
    // Where it crosses a level's or a ramp's edge: it lies on them.
    if (d.landforms.isNotEmpty) {
      const step = 0.25;
      double lf(double s) {
        final (x, z, _, _) = l.at(s);
        final h = landformHeight(d, x, z);
        final gx = (x + d.widthM / 2) / RoomDesign.cell;
        final gz = (z + d.depthM / 2) / RoomDesign.cell;
        return h > levelledSoilAtGrid(d, gx, gz) + 1e-6 ? h : double.nan;
      }

      final n = (l.length / step).floor();
      for (var k = 1; k < n; k++) {
        final a = lf((k - 1) * step), b = lf(k * step);
        final c = lf((k + 1) * step);
        final edge = a.isNaN != b.isNaN || b.isNaN != c.isNaN;
        final kink =
            !a.isNaN && !b.isNaN && !c.isNaN && (a - 2 * b + c).abs() > 1e-4;
        if (edge || kink) {
          final (x, z, _, _) = l.at(k * step);
          found.add((k * step, _land(d, x, z), 0, 0));
        }
      }
    }
    if (lead != null) {
      // (Beside its street: that road's own grade, every metre.)
      final host = lines[lead.host];
      found.removeWhere((f) => f.$1 < lead.len + 0.3);
      final n = math.max(1, lead.len.ceil());
      for (var k = 0; k <= n; k++) {
        final s = lead.len * k / n;
        found.add((s, host.profile(lead.hostS(s)), 0, 3));
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    // (Stations close together are one: the more important kept.)
    final st = <(double, double, double, int)>[];
    for (final f in found) {
      if (st.isNotEmpty && f.$1 - st.last.$1 < 0.3) {
        if (f.$4 > st.last.$4) st[st.length - 1] = f;
        continue;
      }
      st.add(f);
    }
    // Over long rises and dips: more stations where the land leaves the
    // straight grade by much, so the line runs over a hill in a few
    // straight pieces rather than cutting deep through it.
    void follow(int a, int b) {
      final (s0, h0, _, _) = st[a];
      final (s1, h1, _, _) = st[b];
      if (s1 - s0 < gradeMinPiece * 2) return;
      if (lead != null && s1 <= lead.len + 1e-6) return;
      var worst = 0.0, at = 0.0, ah = 0.0;
      for (var t = s0 + gradeMinPiece; t <= s1 - gradeMinPiece; t += 0.5) {
        // (A bridge runs straight over whatever is under it.)
        if (l._bridged(t)) continue;
        final (x, z, _, _) = l.at(t);
        final h = _heightFor(d, i, x, z);
        // (Off a banked road's edge: no steeper than it may run.)
        if (offBank.any(
          (e) => (t - e.$1).abs() * bankRunOff < (h - e.$2).abs(),
        )) {
          continue;
        }
        final dev = (h - (h0 + (h1 - h0) * (t - s0) / (s1 - s0))).abs();
        if (dev > worst) {
          worst = dev;
          at = t;
          ah = h;
        }
      }
      if (worst < gradeTolerance) return;
      st.insert(b, (at, ah, 0, 0));
      follow(b, b + 1);
      follow(a, b);
    }

    for (var k = st.length - 1; k > 0; k--) {
      follow(k - 1, k);
    }
    if (l.tunnels.isNotEmpty) _approach(l, st);
    // (Landings that would overlap: shrunk to leave a slope between.)
    for (var k = 0; k + 1 < st.length; k++) {
      final gap = st[k + 1].$1 - st[k].$1;
      final r0 = st[k].$3, r1 = st[k + 1].$3;
      if (r0 + r1 > gap * 0.8) {
        final f = gap * 0.8 / math.max(1e-9, r0 + r1);
        st[k] = (st[k].$1, st[k].$2, r0 * f, st[k].$4);
        st[k + 1] = (st[k + 1].$1, st[k + 1].$2, r1 * f, st[k + 1].$4);
      }
    }
    l.stations.addAll([for (final (s, h, r, _) in st) (s, h, r)]);
  }

  /// [l]'s stations [st] by its tunnels: a mouth on a hillside is let down
  /// into it, so the road comes out no steeper than [tunnelApproach] and
  /// the land beside it is cut away (back to where it meets another road,
  /// or 60 m).
  static void _approach(GradeLine l, List<(double, double, double, int)> st) {
    void side(double mouth, int way) {
      final out = [
        for (var k = 0; k < st.length; k++)
          if ((mouth - st[k].$1) * way > -0.3 && (mouth - st[k].$1).abs() < 60)
            k,
      ];
      final run = way > 0 ? out : out.reversed.toList();
      final from = run.lastIndexWhere((k) => st[k].$4 == 2);
      for (var q = math.max(0, from) + 1; q < run.length; q++) {
        final (s0, h0, _, _) = st[run[q - 1]];
        final (s1, h1, r, w) = st[run[q]];
        final most = h0 + (s1 - s0).abs() * tunnelApproach;
        if (h1 > most) st[run[q]] = (s1, most, r, w);
      }
    }

    for (final (a, b) in l.tunnels) {
      side(a, 1);
      side(b, -1);
    }
  }

  /// Where [l], meeting the banked road [o] [s] metres along itself,
  /// is past its edges: each way it goes on.
  static List<double> _offBank(GradeLine l, GradeLine o, double s) {
    final out = <double>[];
    for (final way in const [-1.0, 1.0]) {
      for (var e = s; e >= 0 && e <= l.length; e += 0.25 * way) {
        final (x, z, _, _) = l.at(e);
        if (o.spot(x, z).$1 < o.outer) continue;
        out.add(e);
        break;
      }
    }
    return out;
  }

  /// A station's height for line [i] at ([x], [z]): an earlier line's
  /// surface if it lies on one, else the land's.
  double _heightFor(RoomDesign d, int i, double x, double z) {
    final (_, own) = lines[i].spot(x, z);
    for (var j = 0; j < lines.length; j++) {
      if (j == i || !_done[j]) continue;
      final (dist, s) = lines[j].spot(x, z);
      // (Not where one passes over the other on a bridge.)
      if (lines[i]._bridged(own, 1) || lines[j]._bridged(s, 1)) continue;
      if (dist < lines[j].half + 1e-6) {
        return lines[j].profile(s) + (lines[j].tilt?.call(x, z) ?? 0);
      }
    }
    return _land(d, x, z);
  }

  static List<(double, double)> _crossings(GradeLine a, GradeLine b) {
    final out = <(double, double)>[];
    for (var i = 1; i < a.pts.length; i++) {
      for (var j = 1; j < b.pts.length; j++) {
        final (p0x, p0z) = a.pts[i - 1];
        final (p1x, p1z) = a.pts[i];
        final (q0x, q0z) = b.pts[j - 1];
        final (q1x, q1z) = b.pts[j];
        final rx = p1x - p0x, rz = p1z - p0z;
        final sx = q1x - q0x, sz = q1z - q0z;
        final den = rx * sz - rz * sx;
        if (den.abs() < 1e-9) continue;
        final t = ((q0x - p0x) * sz - (q0z - p0z) * sx) / den;
        final u = ((q0x - p0x) * rz - (q0z - p0z) * rx) / den;
        if (t >= 0 && t <= 1 && u >= 0 && u <= 1) {
          out.add((p0x + rx * t, p0z + rz * t));
        }
      }
    }
    return out;
  }

  /// The line made from [source] (a street or a path; null: none, as
  /// a path that may bend).
  GradeLine? lineOf(Object source) {
    for (final l in lines) {
      if (identical(l.source, source)) return l;
    }
    return null;
  }

  /// The creases near ([x], [z]) (within [reach] metres): where the
  /// lines' pieces meet, each as a function zero along it (its line's
  /// way across there).
  List<double Function(double, double)> creasesNear(
    double x,
    double z,
    double reach,
  ) {
    final out = <double Function(double, double)>[];
    for (final l in lines) {
      final (dist, _) = l.spot(x, z);
      if (dist > l.outer + reach) continue;
      for (final s in l.breaks) {
        final (px, pz, ux, uz) = l.at(s);
        double f(double x, double z) => (x - px) * ux + (z - pz) * uz;
        if (f(x, z).abs() > reach) continue;
        out.add(f);
      }
    }
    return out;
  }

  /// The line whose footprint ([x], [z]) is nearest (how far outside it,
  /// below 0 inside), and its height there.
  /// ([past]: a banked road leaning on that far past its edges; [without]:
  /// that street or path left out).
  (double, double, GradeLine) nearest(
    double x,
    double z, {
    double past = 0,
    Object? without,
  }) {
    var best = double.infinity, h = 0.0;
    GradeLine? which;
    for (final l in lines) {
      if (identical(l.source, without)) continue;
      final (dist, s) = l.spot(x, z);
      var o = dist - l.outer;
      var at = s;
      for (final (a, b) in l.bridges) {
        if (s > a && s < b) {
          // (Under a bridge: outside its footprint as far as it is in
          // from the bridge's nearer end, whose height it eases from.)
          o = math.max(o, math.min(s - a, b - s));
          at = s - a < b - s ? a : b;
        }
      }
      if (o < best) {
        best = o;
        // (Its lean where it is truly nearest: round a curve [s] steps
        // with the straight bits its line is measured in.)
        h =
            l.surface(at) +
            (l.tilt?.call(x, z, from: at == s ? null : at, past: past) ?? 0);
        which = l;
      }
    }
    if (which!.ontoBank.isNotEmpty) h = _besideBank(which, x, z, h);
    return (best, h, which);
  }

  /// Whether a banked road (or a street running onto one) lies within
  /// [reach] metres of ([x], [z]).
  bool byBank(double x, double z, double reach) => lines.any(
    (l) => l.tilt != null && l.spot(x, z).$1 - l.outer < bankJoin + 1 + reach,
  );

  /// The height [h] of [l] at ([x], [z]) where it runs onto a banked road:
  /// that road's own all over its footprint, and easing from its edge's to
  /// [l]'s over [bankJoin] metres beside it.
  double _besideBank(GradeLine l, double x, double z, double h) {
    for (final b in l.ontoBank) {
      final (dist, s) = b.spot(x, z);
      final o = dist - b.outer;
      if (o >= bankJoin || b._bridged(s)) continue;
      final edge = b.surface(s) + b.tilt!(x, z);
      final t = (o / bankJoin).clamp(0.0, 1.0);
      h = edge + (h - edge) * t * t * (3 - 2 * t);
    }
    return h;
  }

  /// How far ([x], [z]) is outside every line's footprint (below 0:
  /// inside one; a street's with its joins rounded off).
  double outside(double x, double z) {
    var o = double.infinity;
    final n = streets;
    if (n != null && !n.isEmpty) o = n.outer(x, z);
    for (final l in lines) {
      if (l.isStreet) continue;
      o = math.min(o, l.spot(x, z).$1 - l.outer);
    }
    return o;
  }
}

/// The shortest straight piece a line is broken into over the land,
/// and how far the land may leave its grade before it is (metres).
const gradeMinPiece = 3.0, gradeTolerance = 0.35;

/// Over how far a road that runs onto a banked one eases from that one's
/// lean to its own height (metres).
const bankJoin = 4.0;

/// How far past a graded line's edge the land stays at its height
/// before the bank (metres).
const gradeShoulder = 0.15;

/// The same beside a banked road (metres): its edge is a fold between
/// the road's lean and the land's bank, so the level strip is wider, for
/// the land's finest triangles to lie flat along it.
const bankShoulder = 0.5;

/// How steeply a street that runs onto a banked road's raised or sunk
/// edge leaves it for the land's height (a tenth: metres down a metre
/// along).
const bankRunOff = 0.1;

/// The steepest a road runs up to a tunnel's mouth in a hillside (metres
/// up a metre): the land is cut away for it.
const tunnelApproach = 0.1;

final _grades = Expando<GradeNet>();

/// [d]'s straight-graded lines (made once per design).
GradeNet gradeNetOf(RoomDesign d) => _grades[d.land] ??= GradeNet.of(d);

/// The land at grid point ([gx], [gz]) graded for streets and paths
/// (buildings left out): under a street or a path that may not bend, the
/// line's own height; beside it, easing back to [naturalSoilAtGrid] over
/// a bank as wide as it is high (at least a metre); the land's own
/// elsewhere.
double streetSoilAtGrid(RoomDesign d, double gx, double gz) {
  final soil = levelledSoilAtGrid(d, gx, gz);
  if (!d.outdoor || (d.streets.isEmpty && d.paths.isEmpty)) return soil;
  final g = gradeNetOf(d);
  if (g.isEmpty) return soil;
  final x = gx * RoomDesign.cell - d.widthM / 2;
  final z = gz * RoomDesign.cell - d.depthM / 2;
  final (_, h, line) = g.nearest(x, z);
  // (Level a hand's width past its edge, so its edge sits on it.)
  final o =
      g.outside(x, z) - (line.tilt == null ? gradeShoulder : bankShoulder);
  final graded = _besideRoad(soil, h, o);
  final net = g.streets;
  if (net == null || !net.hasTunnels) return graded;
  // (Closed over its tunnels, road_tunnel.dart; another road running over
  // one lies on it.)
  return tunnelLand(
        d,
        net,
        x,
        z,
        base: (i) {
          final own = net.streets[i];
          if (g.lines.length == 1) return (soil, false);
          final (o, h, other) = g.nearest(x, z, without: own);
          final past = o - (other.tilt == null ? gradeShoulder : bankShoulder);
          return (_besideRoad(soil, h, past), past <= 0);
        },
        road: (i, s) =>
            g.lineOf(net.streets[i])?.surface(s) ?? net.elevAt(i, s),
      ) ??
      graded;
}

/// The land [soil] beside a road at height [h], [o] metres past its
/// level strip (0 or less: on it).
double _besideRoad(double soil, double h, double o) {
  if (o <= 0) return h;
  final bank = ((h - soil).abs() * 1.6 + 0.6).clamp(1.0, 10.0);
  if (o >= bank) return soil;
  final t = o / bank;
  final w = 1 - t * t * (3 - 2 * t);
  return soil + (h - soil) * w;
}

/// The land at grid point ([gx], [gz]) as graded: for streets and paths
/// ([streetSoilAtGrid]), then for buildings: each building on the land
/// stands on a level pad at its ground floor's height, reaching
/// [buildingApron] past its walls (so every door meets level ground),
/// the land cut down to it uphill and filled up to it downhill, easing
/// back to the land's own shape over a bank as wide as the cut or fill
/// is high (at least a metre), as streets do; where pads meet (a
/// terraced row's houses) the land blends from one to the next. Streets
/// and paths keep their own grade.
double soilAtGrid(RoomDesign d, double gx, double gz) {
  final soil = _padSoilAtGrid(d, gx, gz);
  if (!d.outdoor || d.tracks.isEmpty) return soil;
  // (Race tracks last: level under each one, tracks.dart.)
  return trackGrade(
    d,
    gx * RoomDesign.cell - d.widthM / 2,
    gz * RoomDesign.cell - d.depthM / 2,
    soil,
  );
}

/// [soilAtGrid] before race tracks grade it.
double _padSoilAtGrid(RoomDesign d, double gx, double gz) {
  final soil = streetSoilAtGrid(d, gx, gz);
  if (!d.outdoor || d.buildings.isEmpty) return soil;
  final pads = buildingPadsOf(d);
  if (pads.isEmpty) return soil;
  final x = gx * RoomDesign.cell - d.widthM / 2;
  final z = gz * RoomDesign.cell - d.depthM / 2;
  // (Each pad near: its height (a walled compound's only where it cuts),
  // how strongly it holds the land here (all of it on its apron, easing
  // off over its bank), and how near it is: the land takes the nearest
  // pads' height, blended where two meet (a terraced row's steps), so it
  // never jumps.)
  var hold = 0.0, sum = 0.0, weight = 0.0;
  for (final p in pads) {
    if (x < p.x0 || x > p.x1 || z < p.z0 || z > p.z1) continue;
    final e = p.outside(d, x, z);
    final h = p.cutOnly ? math.min(p.floor, soil) : p.floor;
    final o = e - buildingApron;
    final bank = ((h - soil).abs() * 1.6 + 0.6).clamp(1.0, 10.0);
    if (o >= bank) continue;
    final t = (o / bank).clamp(0.0, 1.0);
    final w = 1 - t * t * (3 - 2 * t);
    final near = 1 / math.pow(math.max(e, 0) + 0.05, 6);
    hold = math.max(hold, w);
    sum += w * near * h;
    weight += w * near;
  }
  if (weight <= 0) return soil;
  // (On a street or a graded path: theirs.)
  if (d.streets.isNotEmpty || d.paths.isNotEmpty) {
    final g = gradeNetOf(d);
    if (!g.isEmpty && g.outside(x, z) - gradeShoulder <= 0) return soil;
  }
  return soil + (sum / weight - soil) * hold;
}

/// How far past a building's walls its level pad reaches (metres).
const buildingApron = 1.0;

/// A building piece's level pad: the piece, its ground floor's height
/// ([floor]: the land is levelled to it) and the box it reaches over
/// with its bank (room space metres).
class BuildingPad {
  BuildingPad(
    this.body,
    this.floor,
    this.x0,
    this.z0,
    this.x1,
    this.z1, {
    this.cutOnly = false,
    this.gate = false,
  });
  final AreaBuilding body;
  final double floor, x0, z0, x1, z1;

  /// Only cut down to [floor] where the land is higher, never filled up
  /// (a walled compound's wall ring: it stands on a footing below).
  final bool cutOnly;

  /// A walled compound's gate: its pad is the gateway (through the wall,
  /// half a metre out past it), cut and filled like a door's.
  final bool gate;

  /// How far ([x], [z]) in [d]'s room space is outside it (m; below 0:
  /// inside), before its apron.
  double outside(RoomDesign d, double x, double z) {
    if (!gate) return -buildingInside(d, body, x, z);
    final (rx0, rz0, rx1, rz1) = buildingRect(d, body);
    final s = math.sin(body.facing.yaw), c = math.cos(body.facing.yaw);
    final dx = x - (rx0 + rx1) / 2, dz = z - (rz0 + rz1) / 2;
    final lx = dx * c - dz * s, lz = dx * s + dz * c;
    final p = BuildingPlan(body);
    final hx = p.gate / 2 + 0.3;
    final z0 = p.dz / 2 - BuildingPlan.wallThick, z1 = p.dz / 2 + 0.5;
    final ox = lx.abs() - hx;
    final oz = math.max(z0 - lz, lz - z1);
    if (ox <= 0 && oz <= 0) return math.max(ox, oz);
    return math.sqrt(
      math.pow(math.max(ox, 0.0), 2) + math.pow(math.max(oz, 0.0), 2),
    );
  }
}

final _pads = Expando<List<BuildingPad>>();

/// [d]'s buildings' pads: one for each piece standing on the land (a
/// terraced house its own, a side or back wing at the main body's
/// floor; a roof wing none). A walled compound's is its wall ring, cut
/// only: where the land is higher it is dug down to the gate's level,
/// where lower the wall stands on its footing, and its yard keeps the
/// land's shape; its gate has a pad of its own, cut and filled like a
/// door's, so the gateway meets level ground.
List<BuildingPad> buildingPadsOf(RoomDesign d) => _pads[d.land] ??= [
  for (final b in d.buildings)
    for (final pc in buildingPieces(b))
      if (!pc.onTop)
        () {
          // (At its ground: under a deck, not up on it.)
          final owner = pc.joined ? buildingPieces(b).first.body : pc.body;
          final floor =
              buildingFloorBefore(d, owner) - BuildingPlan(owner).lift;
          final (x0, z0, x1, z1) = buildingRect(d, pc.body);
          const reach = buildingApron + 10.5;
          return BuildingPad(
            pc.body,
            floor,
            x0 - reach,
            z0 - reach,
            x1 + reach,
            z1 + reach,
            cutOnly: pc.body.form == BuildingForm.walled,
          );
        }(),
  for (final b in d.buildings)
    for (final pc in buildingPieces(b))
      if (!pc.onTop && pc.body.form == BuildingForm.walled)
        () {
          final (x0, z0, x1, z1) = buildingRect(d, pc.body);
          const reach = buildingApron + 10.5;
          return BuildingPad(
            pc.body,
            buildingFloorBefore(d, pc.body),
            x0 - reach,
            z0 - reach,
            x1 + reach,
            z1 + reach,
            gate: true,
          );
        }(),
];

/// The ground's height at room-space ([x], [z]) before buildings level
/// it: the land graded for streets and paths, levels and ramps, and a
/// pavement's kerb.
double groundBeforeBuildings(RoomDesign d, double x, double z) {
  final gx = (x + d.widthM / 2) / RoomDesign.cell;
  final gz = (z + d.depthM / 2) / RoomDesign.cell;
  var h = streetSoilAtGrid(d, gx, gz);
  if (d.landforms.isNotEmpty) h = math.max(h, landformHeight(d, x, z));
  return h + streetRaise(d, x, z);
}

/// The height of [b]'s ground floor: the ground (before buildings level
/// it) just in front of its middle, where its door is (the pavement),
/// and a deck's height over it.
double buildingFloorBefore(RoomDesign d, AreaBuilding b) {
  final p = BuildingPlan(b);
  final (fx, _, fz) = buildingToRoom(d, b, 0, 0, 0, p.dz / 2 + 0.4);
  return groundBeforeBuildings(d, fx, fz) + p.lift;
}

/// One patch of terrain painted in grounds that may not bend: its
/// points and the plane it is levelled to (height = [a] + [bx] x +
/// [bz] z, room space).
class LevelledPatch {
  LevelledPatch(this.points, this.a, this.bx, this.bz);

  /// Its terrain points (index j * nx + i).
  final List<int> points;
  final double a, bx, bz;

  double at(double x, double z) => a + bx * x + bz * z;
}

/// A terrain's patches of made ground and its heights with them
/// levelled.
class _Levelled {
  _Levelled(this.heights, this.patches);
  final Float32List? heights;
  final List<LevelledPatch> patches;
}

final _levelled = Expando<_Levelled>();

/// The patches of [d]'s terrain painted in grounds that may not bend
/// ([RoomFinish.bends] false), each levelled to its plane.
List<LevelledPatch> levelledPatches(RoomDesign d) => _levelOf(d).patches;

_Levelled _levelOf(RoomDesign d) => _levelled[d.land] ??= _level(d);

_Levelled _level(RoomDesign d) {
  final t = d.terrain;
  if (!d.outdoor || t == null) return _Levelled(null, const []);
  final nx = t.nx, nz = t.nz, n = nx * nz;
  // (Each point made ground where the grounds that may not bend weigh at
  // least half.)
  final baseMade = !groundBends(d.floor);
  final layerMade = [for (final g in t.grounds) !groundBends(g)];
  if (!baseMade && !layerMade.contains(true)) return _Levelled(null, const []);
  final made = List<bool>.filled(n, false);
  for (var p = 0; p < n; p++) {
    var w = 0, rest = 255;
    for (var l = 0; l < t.grounds.length; l++) {
      final v = t.paint[l * n + p];
      rest -= v;
      if (layerMade[l]) w += v;
    }
    if (baseMade) w += math.max(0, rest);
    made[p] = w >= 128;
  }
  if (!made.contains(true)) return _Levelled(null, const []);
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double px(int p) => (p % nx) * sx - hw;
  double pz(int p) => (p ~/ nx) * sz - hd;
  // The patches: made points joined side to side.
  final owner = List<int>.filled(n, -1);
  final patches = <LevelledPatch>[];
  for (var p0 = 0; p0 < n; p0++) {
    if (!made[p0] || owner[p0] >= 0) continue;
    final k = patches.length;
    final pts = <int>[p0];
    owner[p0] = k;
    for (var q = 0; q < pts.length; q++) {
      final p = pts[q], i = p % nx, j = p ~/ nx;
      for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final ii = i + a, jj = j + b;
        if (ii < 0 || jj < 0 || ii >= nx || jj >= nz) continue;
        final r = jj * nx + ii;
        if (made[r] && owner[r] < 0) {
          owner[r] = k;
          pts.add(r);
        }
      }
    }
    // Its plane: the straight slope nearest the land under it
    // (least squares); flat at its middle height if too small to tell.
    var m = 0.0, mx = 0.0, mz = 0.0;
    for (final p in pts) {
      m += t.heights[p];
      mx += px(p);
      mz += pz(p);
    }
    m /= pts.length;
    mx /= pts.length;
    mz /= pts.length;
    var xx = 0.0, xz = 0.0, zz = 0.0, xh = 0.0, zh = 0.0;
    for (final p in pts) {
      final x = px(p) - mx, z = pz(p) - mz, h = t.heights[p] - m;
      xx += x * x;
      xz += x * z;
      zz += z * z;
      xh += x * h;
      zh += z * h;
    }
    final det = xx * zz - xz * xz;
    var bx = 0.0, bz = 0.0;
    if (pts.length >= 3 && det.abs() > 1e-6 * math.max(1, xx * zz)) {
      bx = (xh * zz - zh * xz) / det;
      bz = (zh * xx - xh * xz) / det;
    }
    patches.add(LevelledPatch(pts, m - bx * mx - bz * mz, bx, bz));
  }
  // The land round them: each point eases from its nearest patch's
  // plane back to its own height over a bank as wide as the step.
  final near = List<int>.filled(n, -1);
  final dist = List<double>.filled(n, double.infinity);
  final queue = <int>[];
  for (var p = 0; p < n; p++) {
    if (owner[p] >= 0) {
      near[p] = p;
      dist[p] = 0;
      queue.add(p);
    }
  }
  // (Nearest made point, spread out step by step.)
  for (var q = 0; q < queue.length; q++) {
    final p = queue[q], i = p % nx, j = p ~/ nx, src = near[p];
    for (var b = -1; b <= 1; b++) {
      for (var a = -1; a <= 1; a++) {
        final ii = i + a, jj = j + b;
        if ((a == 0 && b == 0) || ii < 0 || jj < 0 || ii >= nx || jj >= nz) {
          continue;
        }
        final r = jj * nx + ii;
        final dx = px(r) - px(src), dz = pz(r) - pz(src);
        final dd = math.sqrt(dx * dx + dz * dz);
        if (dd < dist[r] - 1e-9 && dd <= 10.5) {
          dist[r] = dd;
          near[r] = src;
          queue.add(r);
        }
      }
    }
  }
  final out = Float32List.fromList(t.heights);
  for (var p = 0; p < n; p++) {
    if (near[p] < 0) continue;
    final pl = patches[owner[near[p]]];
    final h = pl.at(px(p), pz(p));
    if (owner[p] >= 0) {
      out[p] = h;
      continue;
    }
    final soil = t.heights[p];
    final bank = ((h - soil).abs() * 1.6 + 0.6).clamp(1.0, 10.0);
    // (The first point out counts as the edge: the ground's own picture
    // fades over that square.)
    final o = dist[p] - math.min(sx, sz);
    if (o >= bank) continue;
    final f = math.max(0.0, o) / bank;
    final w = 1 - f * f * (3 - 2 * f);
    out[p] = soil + (h - soil) * w;
  }
  return _Levelled(out, patches);
}

/// The land at grid point ([gx], [gz]) of [d] as sculpted, with each
/// patch of terrain painted in a ground that may not bend levelled (see
/// the library comment); streets and paths not yet graded in
/// ([soilAtGrid] adds them).
double levelledSoilAtGrid(RoomDesign d, double gx, double gz) {
  final soil = plainSoilAtGrid(d, gx, gz);
  if (d.waters.isEmpty || !d.outdoor) return soil;
  // (Dug for the lakes and rivers: water.dart.)
  return digWater(
    d,
    gx * RoomDesign.cell - d.widthM / 2,
    gz * RoomDesign.cell - d.depthM / 2,
    soil,
  );
}

/// The land at grid point ([gx], [gz]) of [d] as sculpted, with each
/// patch of terrain painted in a ground that may not bend levelled;
/// before water digs it ([levelledSoilAtGrid] adds that).
double plainSoilAtGrid(RoomDesign d, double gx, double gz) {
  final t = d.terrain;
  if (t == null || !d.outdoor) return naturalSoilAtGrid(d, gx, gz);
  final h = _levelOf(d).heights;
  if (h == null) return naturalSoilAtGrid(d, gx, gz);
  final fx = (gx / d.width * (t.nx - 1)).clamp(0.0, t.nx - 1.0);
  final fz = (gz / d.depth * (t.nz - 1)).clamp(0.0, t.nz - 1.0);
  if (t.nx < 2 || t.nz < 2) return h.isEmpty ? 0 : h[0];
  final i = math.min(fx.floor(), t.nx - 2), j = math.min(fz.floor(), t.nz - 2);
  final tx = fx - i, tz = fz - j, nx = t.nx;
  final h00 = h[j * nx + i], h10 = h[j * nx + i + 1];
  final h01 = h[(j + 1) * nx + i], h11 = h[(j + 1) * nx + i + 1];
  // (On the square's two triangles, as the terrain is drawn.)
  return tx >= tz
      ? h00 + (h10 - h00) * tx + (h11 - h10) * tz
      : h00 + (h01 - h00) * tz + (h11 - h01) * tx;
}

final _fine = Expando<FineLand>();

/// [d]'s terrain as drawn where it is graded ([FineLand]), made once per
/// design.
FineLand fineLandOf(RoomDesign d) => _fine[d.land] ??= FineLand(d);

/// Whether [d]'s terrain is graded (cut and filled for streets, paths,
/// levelled patches or building pads), so it is drawn as [FineLand].
bool terrainGraded(RoomDesign d) =>
    d.outdoor &&
    d.terrain != null &&
    (d.streets.isNotEmpty ||
        d.paths.isNotEmpty ||
        levelledPatches(d).isNotEmpty ||
        buildingPadsOf(d).isNotEmpty ||
        d.waters.isNotEmpty ||
        d.tracks.isNotEmpty);

/// The land a thing walks or stands on at grid point ([gx], [gz]) of [d]:
/// on a graded terrain, the land exactly as drawn ([FineLand.heightAt]:
/// between the 1 m points too), except on a street or graded path,
/// which lies on its own grade ([soilAtGrid]); elsewhere [soilAtGrid]
/// (the terrain's own triangles, or the patches).
double walkSoilAtGrid(RoomDesign d, double gx, double gz) {
  if (!terrainGraded(d)) return soilAtGrid(d, gx, gz);
  final x = gx * RoomDesign.cell - d.widthM / 2;
  final z = gz * RoomDesign.cell - d.depthM / 2;
  if (d.streets.isNotEmpty || d.paths.isNotEmpty) {
    final g = gradeNetOf(d);
    if (!g.isEmpty && g.outside(x, z) - gradeShoulder <= 0) {
      return soilAtGrid(d, gx, gz);
    }
  }
  // (Under a race track: level at its base.)
  if (d.tracks.isNotEmpty && trackSurfaceAt(d, x, z) != null) {
    return soilAtGrid(d, gx, gz);
  }
  return fineLandOf(d).heightAt(x, z);
}

/// A graded terrain as drawn. The land graded ([surface]: [soilAtGrid])
/// bends faster than the terrain's 1 m squares follow (a pad's bank, two
/// pads close together), so each square where its two triangles miss it
/// by more than [tolerance] is cut in four, and each piece again, down to
/// [n] steps a side. A piece is two triangles (split back left to front
/// right, as the squares), or, where a finer piece next to it (in its
/// square or the next) puts corners on its sides, a fan from its middle
/// through every one of them, so no crack opens. The mesh is built from
/// it (terrain_build.dart) and [heightAt] reads the same triangles, so a
/// game's walking height (the mesh) and the room's ground height agree
/// everywhere.
class FineLand {
  FineLand(this.design)
    : nx = design.terrain!.nx,
      nz = design.terrain!.nz,
      sx = design.widthM / (design.terrain!.nx - 1),
      sz = design.depthM / (design.terrain!.nz - 1),
      hw = design.widthM / 2,
      hd = design.depthM / 2;

  final RoomDesign design;
  final int nx, nz;
  final double sx, sz, hw, hd;

  /// Steps a side of a square at the finest cut (a quarter metre).
  static const n = 4;

  /// How far (metres) the land drawn may miss the land graded on a
  /// building's pad and just past it, where its doors meet the ground,
  /// and along a banked road's edge.
  /// (Its banks and the land's own shape keep the 1 m squares: walked
  /// as drawn, a piece of bank only a little flatter or fuller.)
  static const tolerance = 0.05;

  late final _mouths = design.streets.isEmpty
      ? const <TunnelEnd>[]
      : tunnelMouthsOf(design, streetNetOf(design));

  late final _banked = [
    if (design.streets.isNotEmpty)
      for (final l in gradeNetOf(design).lines)
        if (l.tilt != null) l,
  ];

  /// Whether ([x], [z]) is by a building's door (on its pad or within a
  /// quarter metre past it) or along a banked road's edge.
  bool _close(double x, double z) {
    for (final l in _banked) {
      final o = l.spot(x, z).$1 - l.outer;
      if (o > -0.5 && o < bankShoulder + 0.25) return true;
    }
    // (Or by a tunnel's mouth, where the land steps up behind its wall.)
    if (_mouths.isNotEmpty &&
        tunnelMouthAt(design, streetNetOf(design), x, z) > -0.6) {
      return true;
    }
    for (final p in buildingPadsOf(design)) {
      if (x < p.x0 || x > p.x1 || z < p.z0 || z > p.z1) continue;
      if (p.outside(design, x, z) < buildingApron + 0.25) return true;
    }
    return false;
  }

  /// The land graded at room-space ([x], [z]).
  double surface(double x, double z) => soilAtGrid(
    design,
    (x + hw) / RoomDesign.cell,
    (z + hd) / RoomDesign.cell,
  );

  final _pieces = <int, List<(int, int, int)>>{};
  final _corners = <int, Set<int>>{};
  final _heights = <int, double>{};

  /// Point ([qx], [qz]) (steps) of square ([i], [j]): where it is, its
  /// height.
  (double, double, double) at(int i, int j, int qx, int qz) {
    final gi = i * n + qx, gj = j * n + qz;
    final x = gi / n * sx - hw, z = gj / n * sz - hd;
    final y = _heights[gj * (nx * n + 1) + gi] ??= surface(x, z);
    return (x, y, z);
  }

  /// The land's normal at ([x], [z]).
  (double, double, double) normal(double x, double z) {
    const e = 0.125;
    final dx = (surface(x + e, z) - surface(x - e, z)) / (2 * e);
    final dz = (surface(x, z + e) - surface(x, z - e)) / (2 * e);
    final l = math.sqrt(dx * dx + 1 + dz * dz);
    return (-dx / l, 1 / l, -dz / l);
  }

  /// Whether square ([i], [j]) is drawn other than as its two triangles.
  bool cut(int i, int j) =>
      pieces(i, j).length > 1 || ring(i, j, 0, 0, n).length > 4;

  /// Square ([i], [j])'s pieces: (back left x, z, size), in steps.
  List<(int, int, int)> pieces(int i, int j) => _pieces[j * nx + i] ??= () {
    final out = <(int, int, int)>[];
    void piece(int x0, int z0, int s) {
      if (s > 1 && !_fits(i, j, x0, z0, s)) {
        final h = s ~/ 2;
        piece(x0, z0, h);
        piece(x0 + h, z0, h);
        piece(x0, z0 + h, h);
        piece(x0 + h, z0 + h, h);
      } else {
        out.add((x0, z0, s));
      }
    }

    piece(0, 0, n);
    return out;
  }();

  /// Whether the piece at ([x0], [z0]) of size [s] (steps) follows the
  /// land as its two triangles.
  bool _fits(int i, int j, int x0, int z0, int s) {
    final (_, a, _) = at(i, j, x0, z0);
    final (_, b, _) = at(i, j, x0 + s, z0);
    final (_, c, _) = at(i, j, x0, z0 + s);
    final (_, e, _) = at(i, j, x0 + s, z0 + s);
    final m = s / n;
    const k = 4;
    for (var v = 0; v <= k; v++) {
      for (var u = 0; u <= k; u++) {
        if ((u == 0 || u == k) && (v == 0 || v == k)) continue;
        final tx = u / k, tz = v / k;
        final flat = tx >= tz
            ? a + (b - a) * tx + (e - b) * tz
            : a + (c - a) * tz + (e - c) * tx;
        final x = (i + x0 / n + tx * m) * sx - hw;
        final z = (j + z0 / n + tz * m) * sz - hd;
        final miss = (surface(x, z) - flat).abs();
        if (miss > tolerance && _close(x, z)) return false;
      }
    }
    return true;
  }

  /// Every piece corner of square ([i], [j]) (qx * 64 + qz); none
  /// outside the terrain.
  Set<int> _cornersOf(int i, int j) {
    if (i < 0 || j < 0 || i >= nx - 1 || j >= nz - 1) return const {};
    return _corners[j * nx + i] ??= {
      for (final (x0, z0, s) in pieces(i, j)) ...[
        x0 * 64 + z0,
        (x0 + s) * 64 + z0,
        x0 * 64 + z0 + s,
        (x0 + s) * 64 + z0 + s,
      ],
    };
  }

  /// Whether ([qx], [qz]) of square ([i], [j]) is a piece corner there
  /// or, on its sides, in the square next to it.
  bool _isCorner(int i, int j, int qx, int qz) {
    if (_cornersOf(i, j).contains(qx * 64 + qz)) return true;
    if (qx == 0 && _cornersOf(i - 1, j).contains(n * 64 + qz)) return true;
    if (qx == n && _cornersOf(i + 1, j).contains(qz)) return true;
    if (qz == 0 && _cornersOf(i, j - 1).contains(qx * 64 + n)) return true;
    if (qz == n && _cornersOf(i, j + 1).contains(qx * 64)) return true;
    return false;
  }

  /// The corners round the piece at ([x0], [z0]) of size [s]: back left,
  /// along its back, down its right, back along its front and up its
  /// left, with every finer corner on its sides.
  List<(int, int)> ring(int i, int j, int x0, int z0, int s) {
    final out = <(int, int)>[];
    for (var k = 0; k < s; k++) {
      if (k == 0 || _isCorner(i, j, x0 + k, z0)) out.add((x0 + k, z0));
    }
    for (var k = 0; k < s; k++) {
      if (k == 0 || _isCorner(i, j, x0 + s, z0 + k)) {
        out.add((x0 + s, z0 + k));
      }
    }
    for (var k = 0; k < s; k++) {
      if (k == 0 || _isCorner(i, j, x0 + s - k, z0 + s)) {
        out.add((x0 + s - k, z0 + s));
      }
    }
    for (var k = 0; k < s; k++) {
      if (k == 0 || _isCorner(i, j, x0, z0 + s - k)) {
        out.add((x0, z0 + s - k));
      }
    }
    return out;
  }

  /// The land's height at room-space ([x], [z]) on the triangles drawn.
  double heightAt(double x, double z) {
    final fx = ((x + hw) / sx).clamp(0.0, nx - 1.0);
    final fz = ((z + hd) / sz).clamp(0.0, nz - 1.0);
    final i = math.min(fx.floor(), nx - 2), j = math.min(fz.floor(), nz - 2);
    // (In steps from the square's back left point.)
    final qx = (fx - i) * n, qz = (fz - j) * n;
    for (final (x0, z0, s) in pieces(i, j)) {
      if (qx < x0 - 1e-9 || qx > x0 + s + 1e-9) continue;
      if (qz < z0 - 1e-9 || qz > z0 + s + 1e-9) continue;
      double y(int px, int pz) => at(i, j, px, pz).$2;
      final ring = this.ring(i, j, x0, z0, s);
      if (ring.length == 4) {
        final tx = (qx - x0) / s, tz = (qz - z0) / s;
        final a = y(x0, z0), b = y(x0 + s, z0);
        final c = y(x0, z0 + s), e = y(x0 + s, z0 + s);
        return tx >= tz
            ? a + (b - a) * tx + (e - b) * tz
            : a + (c - a) * tz + (e - c) * tx;
      }
      // (The fan: the triangle of the middle and two ring corners
      // holding the point.)
      final mx = x0 + s / 2, mz = z0 + s / 2;
      final my = y(x0 + s ~/ 2, z0 + s ~/ 2);
      for (var k = 0; k < ring.length; k++) {
        final (ax, az) = ring[k];
        final (bx, bz) = ring[(k + 1) % ring.length];
        final e1x = ax - mx, e1z = az - mz, e2x = bx - mx, e2z = bz - mz;
        final det = e1x * e2z - e2x * e1z;
        if (det.abs() < 1e-12) continue;
        final u = ((qx - mx) * e2z - e2x * (qz - mz)) / det;
        final v = (e1x * (qz - mz) - (qx - mx) * e1z) / det;
        if (u < -1e-9 || v < -1e-9 || u + v > 1 + 1e-9) continue;
        return my + (y(ax, az) - my) * u + (y(bx, bz) - my) * v;
      }
    }
    return surface(x, z);
  }
}
