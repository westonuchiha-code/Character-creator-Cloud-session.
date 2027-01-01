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
/// round it cut or filled and easing back over a bank. Only where the
/// land is near enough to a plane already ([levelledMost], less where a
/// road runs): paint over a hillside never moves the hill or its road;
/// it lies on the land as it is ([hillyPatches]). Natural ground (grass, earth, sand,
/// loose gravel) keeps its curves everywhere else.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'design.dart';
import 'finishes.dart' show FinishUse, groundBends, roomFinish;
import 'near_grid.dart';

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
    this.corners = false,
  ]) : along = _lengths(pts);

  /// Whether a path's turns are mitred only in the corner itself, between
  /// its two sides' ends (an area past 100 m a side). Up to 100 m they are
  /// as they always were: a side's line runs on past its end however far,
  /// so a path of three points nearly in a row is felt all along the line
  /// it points down.
  final bool corners;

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

  /// The streets it forks from, or that fork from it, and where along it
  /// they lie over each other (from, to).
  final forks = <(GradeLine, double, double)>[];

  /// The street it forks from, and how far along it their edges part.
  final forkEnds = <GradeLine, double>{};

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
    if (pts.length < 2) {
      final (x, z) = pts.last;
      return (x, z, 1, 0);
    }
    final k = math.min(
      pts.length - 1,
      1 + firstWhere(pts.length - 1, (i) => s <= along[i + 1]),
    );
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

  /// How far stretch [k] (to point [k]) reaches past its own edge at its
  /// corners, as so many times its reach (a path's mitred corner stands
  /// out further the sharper it is; endless: too sharp to say).
  double _mitre(int k) {
    if (isStreet || pts.length < 3) return 1;
    if (!corners) return double.infinity;
    double corner(int i) {
      if (i < 1 || i > pts.length - 2) return 1;
      final (ax, az) = pts[i - 1];
      final (bx, bz) = pts[i];
      final (cx, cz) = pts[i + 1];
      final ux = ax - bx, uz = az - bz, vx = cx - bx, vz = cz - bz;
      final lu = math.sqrt(ux * ux + uz * uz);
      final lv = math.sqrt(vx * vx + vz * vz);
      if (lu < 1e-6 || lv < 1e-6) return double.infinity;
      final cos = ((ux * vx + uz * vz) / (lu * lv)).clamp(-1.0, 1.0);
      final half = math.sqrt((1 - cos) / 2);
      return half < 0.25 ? double.infinity : 1 / half;
    }

    return math.max(corner(k - 1), corner(k));
  }

  /// The box stretch [k] lies in.
  GroundBox _box(int k) {
    final (ax, az) = pts[k - 1];
    final (bx, bz) = pts[k];
    return (
      math.min(ax, bx),
      math.min(az, bz),
      math.max(ax, bx),
      math.max(az, bz),
    );
  }

  /// How far ([x], [z]) is from stretch [k] itself (its corners round).
  double _off(int k, double x, double z) {
    final (ax, az) = pts[k - 1];
    final (bx, bz) = pts[k];
    final dx = bx - ax, dz = bz - az;
    final l2 = dx * dx + dz * dz;
    final t = l2 < 1e-18
        ? 0.0
        : (((x - ax) * dx + (z - az) * dz) / l2).clamp(0.0, 1.0);
    final ex = x - ax - dx * t, ez = z - az - dz * t;
    return math.sqrt(ex * ex + ez * ez);
  }

  /// The box all of it lies in with [margin] metres round it, its
  /// corners' mitres counted.
  GroundBox _reachBox(double margin) {
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    for (final (x, z) in pts) {
      x0 = math.min(x0, x);
      z0 = math.min(z0, z);
      x1 = math.max(x1, x);
      z1 = math.max(z1, z);
    }
    var m = 1.0;
    for (var k = 1; k < pts.length; k++) {
      m = math.max(m, _mitre(k));
    }
    final r = margin * m + 0.01;
    return (x0 - r, z0 - r, x1 + r, z1 + r);
  }

  /// How far ([x], [z]) is from its middle line, and how far along it.
  /// (Round a turn, as far as from the two sides' lines: a mitred
  /// corner, as a path's strip is.) [stretches]: looking only at these
  /// of it.
  (double, double) spot(double x, double z, [List<int>? stretches]) {
    var best = double.infinity, bs = 0.0;
    double across(int k) {
      final (ax, az) = pts[k - 1];
      final (bx, bz) = pts[k];
      final dx = bx - ax, dz = bz - az;
      final len = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      return (((x - ax) * dz - (z - az) * dx) / len).abs();
    }

    // (How far along side [k]'s line it is, from the side's start.)
    double along_(int k) {
      final (ax, az) = pts[k - 1];
      final (bx, bz) = pts[k];
      final dx = bx - ax, dz = bz - az;
      final len = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      return ((x - ax) * dx + (z - az) * dz) / len;
    }

    final count = stretches?.length ?? pts.length - 1;
    for (var n = 0; n < count; n++) {
      final k = stretches == null ? n + 1 : stretches[n];
      final (ax, az) = pts[k - 1];
      final (bx, bz) = pts[k];
      final dx = bx - ax, dz = bz - az;
      final len = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
      final raw = ((x - ax) * dx + (z - az) * dz) / len;
      final t = raw.clamp(0.0, len);
      final px = ax + dx / len * t, pz = az + dz / len * t;
      var dist = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      if (!isStreet) {
        if (raw > len &&
            k + 1 < pts.length &&
            (!corners || along_(k + 1) < 0)) {
          dist = math.max(across(k), across(k + 1));
        } else if (raw < 0 &&
            k > 1 &&
            (!corners || along_(k - 1) > along[k - 1] - along[k - 2])) {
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
    for (final (a, step, heights) in _rounded) {
      final at = (s - a) / step;
      if (at <= 0 || at >= heights.length - 1) continue;
      final k = at.floor();
      return heights[k] + (heights[k + 1] - heights[k]) * (at - k);
    }
    return _straight(s);
  }

  /// Its stretches rounded off: from where, how far apart, its heights.
  final _rounded = <(double, double, Float64List)>[];

  /// Rounds its crests and dips off between [a] and [b] (a mountain road
  /// runs over the land in long easy waves), but not where it meets
  /// another line ([meets]: from, to) or at its ends.
  void _round(double a, double b, List<(double, double)> meets) {
    const step = 1.0, most = 14.0;
    final n = ((b - a) / step).ceil();
    if (n < 4) return;
    final by = (b - a) / n;
    final out = Float64List(n + 1);
    for (var k = 0; k <= n; k++) {
      final s = a + by * k;
      var w = math.min(most, math.min(s - a, b - s));
      for (final (p, q) in meets) {
        w = math.min(w, math.max(0.0, math.max(p - s, s - q)));
      }
      var sum = 0.0;
      const m = 14;
      for (var q = -m; q <= m; q++) {
        sum += _straight(s + w * q / m);
      }
      out[k] = sum / (2 * m + 1);
    }
    _rounded.add((a, by, out));
  }

  double _straight(double s) {
    final st = stations;
    if (st.isEmpty) return 0;
    if (s <= st.first.$1 + st.first.$3) return st.first.$2;
    // (The first two it is between, or on the second's landing.)
    for (
      var k = firstWhere(
        st.length - 1,
        (i) => s <= st[i + 1].$1 + st[i + 1].$3,
      );
      k + 1 < st.length;
      k++
    ) {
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
  late final List<double> breaks = [
    0,
    length,
    for (final (s, _, r) in stations) ...[
      if (r > 0 && s - r > 1e-6) s - r,
      if (s > 1e-6 && s < length - 1e-6) s,
      if (r > 0 && s + r < length - 1e-6) s + r,
    ],
  ]..sort();
}

/// The street a line takes its first metres' heights from: how many, and
/// how far along that street each of them is.
typedef _Beside = ({int host, double len, double Function(double s) hostS});

/// A design's straight-graded lines (see the library comment).
class GradeNet {
  GradeNet._(this.lines, this.streets);

  final List<GradeLine> lines;
  final StreetNet? streets;

  bool get isEmpty => lines.isEmpty;

  /// How far from a point (metres) its square's list of lines reaches: a
  /// line not in it has its whole footprint at least this far off.
  static const near = 24.0;

  late final LineGrid _nearGrid = LineGrid(
    [for (final l in lines) l.pts.length - 1],
    cell: 16,
    reach: (i, k) => (near + lines[i].outer) * lines[i]._mitre(k + 1) + 0.01,
    box: (i, k) => lines[i]._box(k + 1),
    distance: (i, k, x, z) => lines[i]._off(k + 1, x, z),
    first: 1,
  );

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
          d.limits.big,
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
          null,
          null,
          const [],
          null,
          const [],
          d.limits.big,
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

  /// Which can meet at all: their boxes, each with its half width.
  late final _own = [for (final l in lines) l._reachBox(l.half + 0.01)];
  late final _boxes = BoxGrid(_own, cell: 32);

  /// Which lines have their stations (a slip road beside its street takes
  /// that road's, so it is graded after every other).
  late final _done = List.filled(lines.length, false);

  _Beside? _leadOf(int i) {
    final n = streets;
    if (n == null || i >= n.streets.length) return null;
    if (n.forkOf(i) case final f?) {
      return (host: f.host, len: f.len, hostS: f.hostS);
    }
    final l = n.leadOf(i);
    return l == null ? null : (host: l.host, len: l.len, hostS: l.hostS);
  }

  /// Whether [i] is a fork of [j] and still lies over it where [i] is [s]
  /// metres along.
  bool _forkOver(int i, int j, double x, double z) {
    final n = streets;
    if (n == null || i >= n.streets.length || j >= n.streets.length) {
      return false;
    }
    final f = n.forkOf(i);
    return f?.host == j && lines[i].spot(x, z).$2 < f!.len + 2;
  }

  bool _ring(int i) =>
      streets != null && i < streets!.streets.length && streets!.loop(i);

  void _grade(RoomDesign d) {
    // (0: the streets and paths on their own; then those that take
    // another's heights, each after that one.)
    int turn(int i) {
      final n = streets;
      if (n == null || i >= n.streets.length) return 0;
      return n.after(i) > 1 || _leadOf(i) != null ? n.after(i) : 0;
    }

    final turns = [for (var i = 0; i < lines.length; i++) turn(i)];
    for (var t = 0; t <= turns.fold(0, math.max); t++) {
      for (var i = 0; i < lines.length; i++) {
        if (turns[i] != t) continue;
        _gradeLine(d, i);
        _done[i] = true;
      }
    }
    for (var i = 0; i < (streets?.streets.length ?? 0); i++) {
      final f = streets!.forkOf(i);
      if (f == null) continue;
      final l = lines[i], h = lines[f.host];
      l.ontoBank.add(h);
      l.forkEnds[h] = f.len;
      l.forks.add((h, 0, f.len + forkOff));
      h.forks.add((l, f.over.$1 - forkOff, f.over.$2 + forkOff));
    }
  }

  void _gradeLine(RoomDesign d, int i) {
    final l = lines[i];
    final lead = _leadOf(i);
    final found = <(double, double, double, int)>[];
    final offBank = <(double, double)>[];
    // (Its landings where it meets others: from, to.)
    final level = <(double, double)>[];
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
        turn ? math.max(l.outer * 2 + 1, _wedge(l, k)) : 0,
        turn ? 1 : 0,
      ));
    }
    // Where other lines meet it: a landing both share.
    for (final j in _boxes.over(_own[i])) {
      if (j == i) continue;
      final o = lines[j];
      final meet = <(double, double)>[
        for (final (x, z) in o.pts)
          if (_on(i, x, z)) (x, z),
        for (final (x, z) in l.pts)
          if (_on(j, x, z)) (x, z),
        ..._crossings(i, j),
      ];
      for (final (x, z) in meet) {
        // (One road there: the fork takes its street's heights.)
        if (_forkOver(i, j, x, z) || _forkOver(j, i, x, z)) continue;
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
        var r = math.max(l.outer, o.outer);
        // (A slip road beside its street has that one's heights; a
        // roundabout's arms meet it square.)
        if (_leadOf(i)?.host != j &&
            _leadOf(j)?.host != i &&
            !_ring(i) &&
            !_ring(j)) {
          final both = _shared(l, o, s);
          if (both > r + 0.5) r = both;
          level.add((s - r - 1.5, s + r + 1.5));
        }
        found.add((
          s,
          _done[j] ? o.profile(o.spot(px, pz).$2) : _heightFor(d, i, px, pz),
          r + 1.5,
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
      if (streets!.forkOf(i) != null) {
        // (From there to the land's own height no steeper than off a banked
        // road's edge.)
        final h0 = found.last.$2;
        offBank.add((lead.len, h0));
        for (final (k, (s, h, r, w)) in found.indexed) {
          if (s <= lead.len || w >= 2) continue;
          final by = (s - lead.len) * bankRunOff;
          found[k] = (s, h.clamp(h0 - by, h0 + by), r, w);
        }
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
    final hills = l.isStreet
        ? streets!.hillRuns(i)
        : const <(double, double)>[];
    void follow(int a, int b) {
      final (s0, h0, _, _) = st[a];
      final (s1, h1, _, _) = st[b];
      // (A mountain road cuts and fills its way: longer straights.)
      final inHill = hills.any((r) => s1 > r.$1 && s0 < r.$2);
      final least = inHill ? hillPiece : gradeMinPiece;
      if (s1 - s0 < least * 2) return;
      if (lead != null && s1 <= lead.len + 1e-6) return;
      var worst = 0.0, at = 0.0, ah = 0.0;
      for (var t = s0 + least; t <= s1 - least; t += 0.5) {
        // (A bridge runs straight over whatever is under it.)
        if (l._bridged(t)) continue;
        // (Level where it lies over the road it meets.)
        if (level.any((r) => t > r.$1 && t < r.$2)) continue;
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
      if (worst < (inHill ? hillTolerance : gradeTolerance)) return;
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
    final fork = l.isStreet ? streets!.forkOf(i) : null;
    final rounded = [
      ...hills,
      // (Off its street in one easy wave.)
      if (fork != null &&
          !hills.any((r) => r.$1 < fork.len + 60 && r.$2 > fork.len))
        (math.max(0.0, fork.len - 20), math.min(l.length, fork.len + 60)),
    ];
    for (final (a, b) in rounded) {
      l._round(a, b, [
        for (final (s, _, r, w) in st)
          if (w == 2 || (w > 2 && fork == null)) (s - r, s + r),
      ]);
    }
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

  /// How far along [l] from where it meets [o], [s] metres along it, the
  /// two lie over each other: further the sharper they meet. All of it is
  /// one landing, or each would have its own height there and their
  /// pavements would part in steps. (At most [landingMost].)
  static double _shared(GradeLine l, GradeLine o, double s) {
    var out = 0.0;
    for (final way in const [-1.0, 1.0]) {
      for (var e = 0.0; e <= landingMost; e += 0.25) {
        final at = s + e * way;
        if (at < 0 || at > l.length) break;
        final (x, z, ux, uz) = l.at(at);
        if (![
          -l.outer,
          0.0,
          l.outer,
        ].any((w) => o.spot(x - uz * w, z + ux * w).$1 < o.outer)) {
          break;
        }
        out = math.max(out, e);
      }
    }
    return out;
  }

  /// How far each way from its corner [k] the two arms of [l] lie over
  /// each other, and a little more.
  static double _wedge(GradeLine l, int k) {
    final (ax, az) = l.pts[k - 1];
    final (bx, bz) = l.pts[k];
    final (cx, cz) = l.pts[k + 1];
    final turn = (math.atan2(cx - bx, cz - bz) - math.atan2(bx - ax, bz - az));
    final t = math.atan2(math.sin(turn), math.cos(turn)).abs() / 2;
    return math.min(l.outer * math.tan(t), landingMost) + 1.5;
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
    final mine = lines[i];
    late final own = mine.spot(x, z).$2;
    for (final n in _nearGrid.at(x, z)) {
      final j = n.line;
      if (j == i || !_done[j]) continue;
      final (dist, s) = lines[j].spot(x, z, n.stretches);
      if (dist >= lines[j].half + 1e-6) continue;
      // (Not where one passes over the other on a bridge.)
      if (mine._bridged(own, 1) || lines[j]._bridged(s, 1)) continue;
      return lines[j].profile(s) + (lines[j].tilt?.call(x, z) ?? 0);
    }
    return _land(d, x, z);
  }

  /// Whether ([x], [z]) is on line [i]'s hard surface (asked of its
  /// stretches near there only).
  bool _on(int i, double x, double z) {
    for (final n in _nearGrid.at(x, z)) {
      if (n.line < i) continue;
      return n.line == i &&
          lines[i].spot(x, z, n.stretches).$1 < lines[i].half + 1e-6;
    }
    return false;
  }

  /// Every line's stretches by where they are (a hand's width round).
  late final _stretches = [
    for (final l in lines)
      BoxGrid([
        for (var k = 1; k < l.pts.length; k++)
          () {
            final (x0, z0, x1, z1) = l._box(k);
            return (x0 - 0.1, z0 - 0.1, x1 + 0.1, z1 + 0.1);
          }(),
      ], cell: 32),
  ];

  /// Where lines [la] and [lb] cross.
  List<(double, double)> _crossings(int la, int lb) {
    final a = lines[la], b = lines[lb];
    final out = <(double, double)>[];
    for (var i = 1; i < a.pts.length; i++) {
      for (final j0 in _stretches[lb].over(a._box(i))) {
        final j = j0 + 1;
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
    assert(reach <= near);
    for (final n in _nearGrid.at(x, z)) {
      final l = lines[n.line];
      final (dist, _) = l.spot(x, z, n.stretches);
      if (dist > l.outer + reach) continue;
      // (Past 100 m a side only the joints beside there: a long winding
      // road's far ones, their lines run on, would cut it to slivers.)
      final beside = l.corners ? l.outer + reach + creaseReach : null;
      for (final s in l.breaks) {
        final (px, pz, ux, uz) = l.at(s);
        if (beside != null &&
            (px - x) * (px - x) + (pz - z) * (pz - z) > beside * beside) {
          continue;
        }
        double f(double x, double z) => (x - px) * ux + (z - pz) * uz;
        if (f(x, z).abs() > reach) continue;
        out.add(f);
      }
    }
    return out;
  }

  /// How far ([x], [z]) is outside the nearest graded path (streets left
  /// out; endless: none within [near]).
  double beside(double x, double z) {
    var o = double.infinity;
    for (final n in _nearGrid.at(x, z)) {
      final l = lines[n.line];
      if (l.isStreet) continue;
      o = math.min(o, l.spot(x, z, n.stretches).$1 - l.outer);
    }
    return o;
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
    void look(GradeLine l, [List<int>? stretches]) {
      if (identical(l.source, without)) return;
      final (dist, s) = l.spot(x, z, stretches);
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

    for (final n in _nearGrid.at(x, z)) {
      look(lines[n.line], n.stretches);
    }
    if (best >= near) {
      best = double.infinity;
      lines.forEach(look);
    }
    final line = which!;
    if (line.ontoBank.isNotEmpty) h = _besideBank(line, x, z, h);
    if (best > 0) {
      // (Between a road and its fork: from the one's height to the
      // other's.)
      for (final (o, _, _) in line.forks) {
        if (identical(o.source, without)) continue;
        final (dist, s) = o.spot(x, z);
        final far = dist - o.outer;
        if (far < best || o._bridged(s)) continue;
        var other = o.surface(s) + (o.tilt?.call(x, z, past: past) ?? 0);
        if (o.ontoBank.isNotEmpty) other = _besideBank(o, x, z, other);
        h += (other - h) * 0.5 * best * best / (far * far);
      }
    }
    return (best, h, line);
  }

  /// Whether a banked road (or a street running onto one) lies within
  /// [reach] metres of ([x], [z]).
  bool byBank(double x, double z, double reach) {
    assert(forkJoin + 1 + reach <= near);
    return _nearGrid.at(x, z).any((n) {
      final l = lines[n.line];
      if (l.tilt == null && l.forks.isEmpty) return false;
      final (dist, s) = l.spot(x, z, n.stretches);
      return (l.tilt != null || l.forks.any((f) => s > f.$2 && s < f.$3)) &&
          dist - l.outer < (l.forks.isEmpty ? bankJoin : forkJoin) + 1 + reach;
    });
  }

  /// The height [h] of [l] at ([x], [z]) where it runs onto a banked road:
  /// that road's own all over its footprint, and easing from its edge's to
  /// [l]'s over [bankJoin] metres beside it.
  double _besideBank(GradeLine l, double x, double z, double h) {
    for (final b in l.ontoBank) {
      final (dist, s) = b.spot(x, z);
      final o = dist - b.outer;
      final end = l.forkEnds[b];
      final join = end == null ? bankJoin : forkJoin;
      if (o >= join || b._bridged(s)) continue;
      // (A fork off a banked road: its lean carried on past its edge, so a
      // car leaves it without a crease.)
      final edge =
          b.surface(s) +
          (b.tilt?.call(x, z, past: end == null ? 0 : join) ?? 0);
      final t = (o / join).clamp(0.0, 1.0);
      var by = t * t * (3 - 2 * t);
      if (end != null && o > 0) {
        // (Past where a fork's edge has left its street's: its own.)
        final u = ((l.spot(x, z).$2 - end) / forkOff).clamp(0.0, 1.0);
        by += (1 - by) * u * u * (3 - 2 * u);
      }
      h = edge + (h - edge) * by;
    }
    return h;
  }

  /// How far ([x], [z]) is outside every line's footprint (below 0:
  /// inside one; a street's with its joins rounded off). Past
  /// [gradeReach] any distance past it.
  double outside(double x, double z) {
    var o = double.infinity;
    final n = streets;
    if (n != null && !n.isEmpty) o = n.outer(x, z, past: gradeReach);
    for (final near in _nearGrid.at(x, z)) {
      final l = lines[near.line];
      if (l.isStreet) continue;
      o = math.min(o, l.spot(x, z, near.stretches).$1 - l.outer);
    }
    return o;
  }
}

/// The longest landing (metres each way) where two roads meet at a very
/// sharp angle.
const landingMost = 45.0;

/// How much further off than a road is wide a joint still counts as
/// beside a point on it (metres): round a tight curve's inside.
const creaseReach = 8.0;

/// The shortest straight piece a line is broken into over the land,
/// and how far the land may leave its grade before it is (metres).
const gradeMinPiece = 3.0, gradeTolerance = 0.35;

/// The same for a road in a hillside ([RoadPiece.hill]).
const hillPiece = 15.0, hillTolerance = 2.5;

/// Over how far a road that runs onto a banked one eases from that one's
/// lean to its own height (metres).
const bankJoin = 4.0;

/// The same where a fork spreads out from its street, and over how far
/// along it, once their edges have parted, it lets go of that street's
/// height (metres).
const forkJoin = 10.0, forkOff = 16.0;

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

/// The furthest past a graded line's edge the land is graded for it: its
/// shoulder and its widest bank (metres).
const gradeReach = bankShoulder + 10.0;

final _grades = Expando<GradeNet>();

/// [d]'s straight-graded lines (made once per design).
GradeNet gradeNetOf(RoomDesign d) => _grades[d.land] ??= GradeNet.of(d);

/// The land at grid point ([gx], [gz]) graded for streets and paths
/// (buildings left out): under a street or a path that may not bend, the
/// line's own height; beside it, easing back to [naturalSoilAtGrid] over
/// a bank as wide as it is high (at least a metre); the land's own
/// elsewhere.
double streetSoilAtGrid(RoomDesign d, double gx, double gz) {
  var soil = levelledSoilAtGrid(d, gx, gz);
  if (!d.outdoor || (d.streets.isEmpty && d.paths.isEmpty)) return soil;
  final g = gradeNetOf(d);
  if (g.isEmpty) return soil;
  final x = gx * RoomDesign.cell - d.widthM / 2;
  final z = gz * RoomDesign.cell - d.depthM / 2;
  // (Cut and filled for its mountain roads: road_hill.dart.)
  final hill = hillLandOf(d)?.at(x, z, soil);
  if (hill != null) soil = hill.$1;
  final out = g.outside(x, z);
  // (Past the widest bank: the land's own.)
  var graded = soil;
  if (out < gradeReach) {
    final (_, h, line) = g.nearest(x, z);
    // (Level a hand's width past its edge, so its edge sits on it.)
    final o = out - (line.tilt == null ? gradeShoulder : bankShoulder);
    graded = _besideRoad(soil, h, o);
    if (hill != null &&
        o > 0 &&
        identical(line.source, g.streets!.streets[hill.$2])) {
      graded += (soil - graded) * hill.$3;
    }
  }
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
  double? under;
  for (final k in _padGridOf(d).at(x, z)) {
    final p = pads[k];
    if (x < p.x0 || x > p.x1 || z < p.z0 || z > p.z1) continue;
    final e = p.outside(d, x, z);
    final level = p.floor - (under ??= _underPaving(d, x, z));
    final h = p.cutOnly ? math.min(level, soil) : level;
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

/// How much lower than its floor a building's pad is at ([x], [z]): under
/// its paving (AreaBuilding.paving) by the pavement's kerb, so that the
/// paving, a kerb over the land, lies level with the floor and runs on
/// flat into the street's; easing off over a metre past the paving.
double _underPaving(RoomDesign d, double x, double z) {
  if (d.streets.isEmpty) return 0;
  final net = streetNetOf(d);
  if (net.isEmpty || net.lotBoxes.isEmpty) return 0;
  final t = net.paved(x, z, past: 1) - 0.05;
  if (t >= 1) return 0;
  final kerb = net.kerbAt(x, z);
  return t <= 0 ? kerb : kerb * (1 - t * t * (3 - 2 * t));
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
    this.gate,
  });
  final AreaBuilding body;
  final double floor, x0, z0, x1, z1;

  /// Only cut down to [floor] where the land is higher, never filled up
  /// (a walled compound's wall ring: it stands on a footing below).
  final bool cutOnly;

  /// A walled compound's gate: its pad is the gateway (through the wall,
  /// half a metre out past it), cut and filled like a door's (null: the
  /// pad is not a gate's).
  final BuildingDoor? gate;

  /// How far ([x], [z]) in [d]'s room space is outside it (m; below 0:
  /// inside), before its apron.
  double outside(RoomDesign d, double x, double z) {
    final g = gate;
    if (g == null) return -buildingInside(d, body, x, z);
    final (rx0, rz0, rx1, rz1) = buildingRect(d, body);
    final s = math.sin(body.facing.yaw), c = math.cos(body.facing.yaw);
    final dx = x - (rx0 + rx1) / 2, dz = z - (rz0 + rz1) / 2;
    final lx = dx * c - dz * s, lz = dx * s + dz * c;
    final hx = g.width / 2 + 0.3;
    // (Along its wall, and out from its face.)
    final out = g.side.out(lx - g.x, lz - g.z);
    final ox = g.side.along(lx - g.x, lz - g.z).abs() - hx;
    final oz = math.max(-BuildingPlan.wallThick - out, out - 0.5);
    if (ox <= 0 && oz <= 0) return math.max(ox, oz);
    return math.sqrt(
      math.pow(math.max(ox, 0.0), 2) + math.pow(math.max(oz, 0.0), 2),
    );
  }
}

final _pads = Expando<List<BuildingPad>>();
final _padGrids = Expando<BoxGrid>();

/// Which of [buildingPadsOf] reach over each 8 m of ground.
BoxGrid _padGridOf(RoomDesign d) => _padGrids[d.land] ??= BoxGrid([
  for (final p in buildingPadsOf(d)) (p.x0, p.z0, p.x1, p.z1),
], cell: 8);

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
        for (final gate in buildingDoors(pc.body))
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
              gate: gate,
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
  LevelledPatch(
    this.points,
    this.a,
    this.bx,
    this.bz, {
    this.ground = '',
    this.strays = 0,
  });

  /// The ground most of it is painted in, and the furthest the land
  /// under it (or, left as the land is for its bank, round it) is from
  /// its plane (metres).
  final String ground;
  final double strays;

  LevelledPatch _straying(double by) =>
      LevelledPatch(points, a, bx, bz, ground: ground, strays: by);

  /// Its terrain points (index j * nx + i).
  final List<int> points;
  final double a, bx, bz;

  double at(double x, double z) => a + bx * x + bz * z;

  /// The middle of its points in [d] (room space).
  (double, double) middle(RoomDesign d) {
    final t = d.terrain!;
    var i = 0, j = 0;
    for (final p in points) {
      i += p % t.nx;
      j += p ~/ t.nx;
    }
    return (
      i / points.length * d.widthM / (t.nx - 1) - d.widthM / 2,
      j / points.length * d.depthM / (t.nz - 1) - d.depthM / 2,
    );
  }
}

/// A terrain's patches of made ground and its heights with them
/// levelled.
class _Levelled {
  _Levelled(this.heights, this.patches, [this.hilly = const []]);
  final Float32List? heights;
  final List<LevelledPatch> patches, hilly;
}

/// The furthest (metres) the land is moved to lay a patch of ground that
/// may not bend on its plane, anywhere in the patch; and where a road
/// (or, with a race track in the area, anything) is on it or its bank.
const levelledMost = 1.5, levelledMostByRoad = 0.5;

final _levelled = Expando<_Levelled>();

/// The patches of [d]'s terrain painted in grounds that may not bend
/// ([RoomFinish.bends] false), each levelled to its plane.
List<LevelledPatch> levelledPatches(RoomDesign d) => _levelOf(d).patches;

/// The patches of [d]'s terrain painted in grounds that may not bend
/// where the land is too hilly to level ([levelledMost]): they lie on
/// the land as it is, their slabs bent over it.
List<LevelledPatch> hillyPatches(RoomDesign d) => _levelOf(d).hilly;

/// What to know before [ground] is painted on a terrain (null: nothing,
/// it follows any land).
String? paintedGroundNote(String ground) => groundBends(ground)
    ? null
    : '${roomFinish(ground, FinishUse.floor).label} is laid flat: a patch of '
          'it lies level or on one straight slope. Where the land is more '
          'than $levelledMost m from that ($levelledMostByRoad m by a '
          'road) it follows the hill instead, its pattern bent. It never '
          'moves a hill or a road.';

/// Each of [d]'s [hillyPatches], in words (empty: none).
List<String> hillyPatchNotes(RoomDesign d) => [
  for (final p in hillyPatches(d))
    () {
      final (x, z) = p.middle(d);
      return '${roomFinish(p.ground, FinishUse.floor).label} round '
          '${x.round()}, ${z.round()} (${p.points.length} m²) lies bent '
          'over the hill: the land there is up to '
          '${p.strays.toStringAsFixed(1)} m from flat.';
    }(),
];

_Levelled _levelOf(RoomDesign d) {
  final t = d.terrain;
  if (!d.outdoor || t == null || !d.limits.big) {
    return _levelled[d.land] ??= _level(d);
  }
  // (A big one's is its terrain's own, whatever is laid on it but its
  // roads and tracks: a patch by one is held to less.)
  final key = (d.width, d.depth, d.floor, d.streets, d.tracks);
  final had = _levelledBig[t];
  if (had != null && had.$1 == key) return had.$2;
  final made = _level(d);
  _levelledBig[t] = (key, made);
  return made;
}

final _levelledBig =
    Expando<
      ((int, int, String, List<RoomStreet>, List<RoomTrack>), _Levelled)
    >();

_Levelled _level(RoomDesign d) {
  final t = d.terrain;
  if (!d.outdoor || t == null) return _Levelled(null, const []);
  final nx = t.nx, nz = t.nz, n = nx * nz;
  // (Each point made ground where the grounds that may not bend weigh at
  // least half.)
  final baseMade = !groundBends(d.floor);
  final layerMade = [for (final g in t.grounds) !groundBends(g)];
  if (!baseMade && !layerMade.contains(true)) return _Levelled(null, const []);
  final made = Uint8List(n);
  for (var p = 0; p < n; p++) {
    var w = 0, rest = 255;
    for (var l = 0; l < t.grounds.length; l++) {
      final v = t.paint[l * n + p];
      rest -= v;
      if (layerMade[l]) w += v;
    }
    if (baseMade) w += math.max(0, rest);
    if (w >= 128) made[p] = 1;
  }
  if (!made.contains(1)) return _Levelled(null, const []);
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double px(int p) => (p % nx) * sx - hw;
  double pz(int p) => (p ~/ nx) * sz - hd;
  // The patches: made points joined side to side.
  final owner = Int32List(n)..fillRange(0, n, -1);
  final patches = <LevelledPatch>[], hilly = <LevelledPatch>[];
  final net = d.streets.isEmpty ? null : streetNetOf(d);
  bool tooMuch(double x, double z, double off) =>
      off > levelledMost ||
      off > levelledMostByRoad &&
          (d.tracks.isNotEmpty ||
              net != null && net.outer(x, z, past: gradeReach) < gradeReach);
  for (var p0 = 0; p0 < n; p0++) {
    if (made[p0] == 0 || owner[p0] != -1) continue;
    final k = patches.length;
    final pts = <int>[p0];
    owner[p0] = k;
    for (var q = 0; q < pts.length; q++) {
      final p = pts[q], i = p % nx, j = p ~/ nx;
      for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final ii = i + a, jj = j + b;
        if (ii < 0 || jj < 0 || ii >= nx || jj >= nz) continue;
        final r = jj * nx + ii;
        if (made[r] == 1 && owner[r] == -1) {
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
    final a = m - bx * mx - bz * mz;
    // Whether the land is near enough to it.
    var strays = 0.0, tooFar = false;
    final weights = <String, int>{};
    for (final p in pts) {
      final x = px(p), z = pz(p);
      final off = (a + bx * x + bz * z - t.heights[p]).abs();
      strays = math.max(strays, off);
      tooFar |= tooMuch(x, z, off);
      var rest = 255;
      for (var l = 0; l < t.grounds.length; l++) {
        final v = t.paint[l * n + p];
        rest -= v;
        if (layerMade[l] && v > 0) {
          weights.update(t.grounds[l], (w) => w + v, ifAbsent: () => v);
        }
      }
      if (baseMade && rest > 0) {
        weights.update(d.floor, (w) => w + rest, ifAbsent: () => rest);
      }
    }
    var ground = weights.keys.first;
    for (final e in weights.entries) {
      if (e.value > weights[ground]!) ground = e.key;
    }
    final patch = LevelledPatch(pts, a, bx, bz, ground: ground, strays: strays);
    (tooFar ? hilly : patches).add(patch);
  }
  // (A patch whose bank would move the land, or a road, too far is left
  // as the land is too, and the rest worked out without it.)
  while (true) {
    if (patches.isEmpty) return _Levelled(null, const [], hilly);
    final (out, far) = _banked(d, t, patches, tooMuch);
    if (far.isEmpty) return _Levelled(out, patches, hilly);
    patches.removeWhere(far.containsKey);
    hilly.addAll([for (final e in far.entries) e.key._straying(e.value)]);
  }
}

/// The heights of [d]'s terrain [t] with [patches] on their planes and
/// the land round them easing back to its own, and the patches whose
/// banks move it further than they may ([tooMuch]: by `off` metres at
/// x, z), with how far.
(Float32List, Map<LevelledPatch, double>) _banked(
  RoomDesign d,
  RoomTerrain t,
  List<LevelledPatch> patches,
  bool Function(double x, double z, double off) tooMuch,
) {
  final nx = t.nx, nz = t.nz, n = nx * nz;
  final sx = d.widthM / (nx - 1), sz = d.depthM / (nz - 1);
  final hw = d.widthM / 2, hd = d.depthM / 2;
  double px(int p) => (p % nx) * sx - hw;
  double pz(int p) => (p ~/ nx) * sz - hd;
  final far = <LevelledPatch, double>{};
  final owner = Int32List(n)..fillRange(0, n, -1);
  for (final (k, patch) in patches.indexed) {
    for (final p in patch.points) {
      owner[p] = k;
    }
  }
  // The land round them: each point eases from its nearest patch's
  // plane back to its own height over a bank as wide as the step.
  final near = Int32List(n)..fillRange(0, n, -1);
  final dist = Float64List(n)..fillRange(0, n, double.infinity);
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
    final off = (h - soil).abs() * w;
    if (tooMuch(px(p), pz(p), off)) {
      far[pl] = math.max(off, far[pl] ?? pl.strays);
    }
  }
  return (out, far);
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
  // (A big area's land is drawn coarser where it can be: [FineLand.size].)
  if (!terrainGraded(d) && !(d.limits.big && d.terrain != null)) {
    return soilAtGrid(d, gx, gz);
  }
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
    if (_edgeGrid.at(x, z).isEmpty && _padGrid.at(x, z).isEmpty) return false;
    for (final l in _banked) {
      final o = l.spot(x, z).$1 - l.outer;
      if (o > -0.5 && o < bankShoulder + 0.25) return true;
    }
    // (Or by a tunnel's mouth, where the land steps up behind its wall.)
    if (_mouths.isNotEmpty &&
        tunnelMouthAt(design, streetNetOf(design), x, z) > -0.6) {
      return true;
    }
    for (final k in _padGrid.at(x, z)) {
      final p = _pads[k];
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

  late final _padGrid = _padGridOf(design);
  late final List<BuildingPad> _pads = buildingPadsOf(design);

  /// The banked roads' edges and the tunnels' mouths, each stretch's box
  /// with as far round it as the land is drawn closely there.
  late final _edgeGrid = BoxGrid([
    for (final l in _banked)
      for (var k = 1; k < l.pts.length; k++)
        _round(l._box(k), l.outer + bankShoulder + 0.3),
    for (final m in _mouths)
      _round((m.x, m.z, m.x, m.z), m.left + m.right + tunnelMouthDeep + 1),
  ], cell: 8);

  static GroundBox _round(GroundBox b, double by) =>
      (b.$1 - by, b.$2 - by, b.$3 + by, b.$4 + by);

  /// A square nothing of these reaches is never cut: its two triangles.
  static const _whole = [(0, 0, n)];
  static const _wholeCorners = {0, n, n * 64, n * 64 + n};

  /// Whether no pad, banked edge or tunnel's mouth reaches square ([i],
  /// [j]).
  bool _clear(int i, int j) {
    final x0 = i * sx - hw, z0 = j * sz - hd;
    bool clear(double x, double z) =>
        _padGrid.at(x, z).isEmpty && _edgeGrid.at(x, z).isEmpty;
    return clear(x0, z0) &&
        clear(x0 + sx, z0) &&
        clear(x0, z0 + sz) &&
        clear(x0 + sx, z0 + sz);
  }

  /// The most worked out heights kept (a world built a part at a time
  /// would keep them all).
  static const _keep = 2000000;

  final _pieces = <int, List<(int, int, int)>>{};
  final _corners = <int, Set<int>>{};
  final _heights = <int, double>{};

  /// Point ([qx], [qz]) (steps) of square ([i], [j]): where it is, its
  /// height.
  (double, double, double) at(int i, int j, int qx, int qz) {
    final gi = i * n + qx, gj = j * n + qz;
    final x = gi / n * sx - hw, z = gj / n * sz - hd;
    if (_heights.length > _keep) _heights.clear();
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

  /// How many squares a side a piece of land may have in an area past
  /// 100 m a side, the most first, each with how far (metres) all of it
  /// is from any road, paved path or lot. Not more than 2: in the PS1 look
  /// a triangle's texture bends across it, and 4 m ones smear under a car
  /// driving over them ((4, 13.0) before this one would halve the land
  /// again for a world only ever seen in a clean look).
  static const coarse = [(2, 5.0)];

  /// How far (metres) a piece of several squares may miss the land's own
  /// points under it: little enough to drive over at speed anywhere, on a
  /// road or off it.
  static const coarseTolerance = 0.025;

  late final bool _big = design.outdoor && design.limits.big;
  late final _sizes = Uint8List(_big ? ((nx + 1) ~/ 2) * ((nz + 1) ~/ 2) : 0);

  /// How many squares a side the piece square ([i], [j]) is drawn in has:
  /// 1 (it is drawn by itself, or cut finer), or one of [coarse]'s
  /// (pieces lie on their own multiples, so a world cut in tiles never
  /// cuts one).
  int size(int i, int j) {
    if (!_big || i < 0 || j < 0 || i >= nx - 1 || j >= nz - 1) return 1;
    final k = (j ~/ 2) * ((nx + 1) ~/ 2) + i ~/ 2;
    final had = _sizes[k];
    if (had != 0) return had;
    var s = 1;
    for (final (n, off) in coarse) {
      if (_plain(i ~/ n * n, j ~/ n * n, n, off)) {
        s = n;
        break;
      }
    }
    return _sizes[k] = s;
  }

  /// Whether the piece of [n] squares a side from ([i], [j]) may be drawn
  /// as one: [off] metres from every road, nothing standing in it that
  /// the land is cut for, and the land under it as good as flat.
  bool _plain(int i, int j, int n, double off) {
    final d = design;
    // (The area's own edge keeps every point: its banks hang from them.)
    if (i < n || j < n || i + n > nx - 1 - n || j + n > nz - 1 - n) {
      return false;
    }
    final x = (i + n / 2) * sx - hw, z = (j + n / 2) * sz - hd;
    final half = n * math.max(sx, sz) * math.sqrt1_2;
    if (d.streets.isNotEmpty || d.paths.isNotEmpty) {
      final g = gradeNetOf(d);
      final past = off + half;
      if (!g.isEmpty) {
        final net = g.streets;
        if (net != null && !net.isEmpty && net.paved(x, z, past: past) < past) {
          return false;
        }
        if (g.beside(x, z) < past) return false;
      }
    }
    // (A building's pad, a level or a ramp, a track, a water's edge.)
    final forms = landformsOf(d);
    var own = d.waters.isEmpty && d.tracks.isEmpty;
    for (final (ex, ez) in [(0, 0), (-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      final px = x + ex * (half + 1), pz = z + ez * (half + 1);
      if (_padGrid.at(px, pz).isNotEmpty) return false;
      if (!forms.isEmpty && forms.near(px, pz).isNotEmpty) return false;
      if (d.tracks.isNotEmpty && trackSurfaceAt(d, px, pz) != null) {
        return false;
      }
    }
    if (d.waters.isNotEmpty && waterEdge(d, x, z).$1 < half + 3) return false;
    // (Past every bank the land is its own: read, not worked out.)
    if (off < gradeReach) own = false;
    final land = own ? _levelOf(d).heights ?? d.terrain!.heights : null;
    double h(int a, int b) =>
        land != null ? land[(j + b) * nx + i + a] : at(i + a, j + b, 0, 0).$2;
    final a = h(0, 0), b = h(n, 0), c = h(0, n), e = h(n, n);
    for (var v = 0; v <= n; v++) {
      for (var u = 0; u <= n; u++) {
        final tx = u / n, tz = v / n;
        final flat = tx >= tz
            ? a + (b - a) * tx + (e - b) * tz
            : a + (c - a) * tz + (e - c) * tx;
        if ((h(u, v) - flat).abs() > coarseTolerance) return false;
      }
    }
    return true;
  }

  /// The points round the piece of [n] squares a side from ([i], [j]):
  /// its corners and every corner of the pieces beside it, in [ring]'s
  /// order.
  List<(int, int)> bigRing(int i, int j, int n) {
    // (Side by side only with whole squares: a finer cut keeps a metre
    // from one, [_plain].)
    bool corner(int k, int size) => k % size == 0;
    return [
      for (var k = 0; k < n; k++)
        if (k == 0 || corner(i + k, size(i + k, j - 1))) (i + k, j),
      for (var k = 0; k < n; k++)
        if (k == 0 || corner(j + k, size(i + n, j + k))) (i + n, j + k),
      for (var k = 0; k < n; k++)
        if (k == 0 || corner(i + n - k, size(i + n - k, j + n)))
          (i + n - k, j + n),
      for (var k = 0; k < n; k++)
        if (k == 0 || corner(j + n - k, size(i - 1, j + n - k))) (i, j + n - k),
    ];
  }

  /// [heightAt] in the piece of [n] squares a side from ([i], [j]), at
  /// ([fx], [fz]) in points.
  double _bigHeight(int i, int j, int n, double fx, double fz) {
    double y(int a, int b) => at(a, b, 0, 0).$2;
    final ring = bigRing(i, j, n);
    if (ring.length == 4) {
      final tx = (fx - i) / n, tz = (fz - j) / n;
      final a = y(i, j), b = y(i + n, j), c = y(i, j + n), e = y(i + n, j + n);
      return tx >= tz
          ? a + (b - a) * tx + (e - b) * tz
          : a + (c - a) * tz + (e - c) * tx;
    }
    final mx = i + n ~/ 2, mz = j + n ~/ 2;
    final my = y(mx, mz);
    for (var k = 0; k < ring.length; k++) {
      final (ax, az) = ring[k];
      final (bx, bz) = ring[(k + 1) % ring.length];
      final e1x = ax - mx, e1z = az - mz, e2x = bx - mx, e2z = bz - mz;
      final det = e1x * e2z - e2x * e1z;
      if (det == 0) continue;
      final u = ((fx - mx) * e2z - e2x * (fz - mz)) / det;
      final v = (e1x * (fz - mz) - (fx - mx) * e1z) / det;
      if (u < -1e-9 || v < -1e-9 || u + v > 1 + 1e-9) continue;
      return my + (y(ax, az) - my) * u + (y(bx, bz) - my) * v;
    }
    return my;
  }

  /// Whether square ([i], [j]) is drawn other than as its two triangles.
  bool cut(int i, int j) =>
      pieces(i, j).length > 1 || ring(i, j, 0, 0, n).length > 4;

  /// Square ([i], [j])'s pieces: (back left x, z, size), in steps.
  List<(int, int, int)> pieces(int i, int j) =>
      _clear(i, j) ? _whole : _pieces[j * nx + i] ??= _cutPieces(i, j);

  List<(int, int, int)> _cutPieces(int i, int j) {
    if (_pieces.length > _keep ~/ 8) _pieces.clear();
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
  }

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
    if (_clear(i, j)) return _wholeCorners;
    if (_corners.length > _keep ~/ 8) _corners.clear();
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
    final n0 = size(i, j);
    if (n0 > 1) return _bigHeight(i ~/ n0 * n0, j ~/ n0 * n0, n0, fx, fz);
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
