/// Mountain roads: any piece of a street laid in pieces can be cut into the
/// hillside it runs through ([RoadPiece.hill]). Where the land beside it is
/// higher it is cut back close to the road, as rock, a retaining wall or
/// steep earth; where it is lower it falls away from the road's edge as one
/// steep slope, solid all the way down, that a car can slide down, with a
/// guardrail along it. A road folded back beside itself (its legs above one
/// another) has that same slope from each leg down to the next one's rock.
///
/// This file: a piece's choices ([RoadHill]), the land they make (grade.dart
/// asks) and where the faces and the drops are. hill_build.dart builds the
/// faces.
library;

import 'dart:math' as math;

import 'design.dart';
import 'near_grid.dart';
import 'read.dart';

/// What the land beside a mountain road is held by.
enum HillFace {
  rock('Cut rock', 75),
  wall('Retaining wall', 84),
  earth('Steep earth', 50);

  const HillFace(this.label, this.steep);
  final String label;

  /// How steep it stands (degrees).
  final double steep;

  double get tan => math.tan(steep * math.pi / 180);

  static HillFace? byName(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// Which side a mountain road's hill is raised on ([RoadHill.high]).
enum HillSide {
  land('As the land lies'),
  left('Left'),
  right('Right');

  const HillSide(this.label);
  final String label;
}

/// How a piece of road lies in a hillside.
class RoadHill {
  const RoadHill({
    this.up = HillFace.rock,
    this.down = HillFace.earth,
    this.slope = 38,
    this.rail = true,
    this.side = HillSide.land,
    this.high = 6,
    this.colourway,
    this.wallColour,
  });

  /// What stands where the land is higher than the road, and where it is
  /// lower ([HillFace.earth]: open ground, [slope] steep).
  final HillFace up, down;

  /// How steep the open drop is (degrees).
  final double slope;

  /// Whether a guardrail runs along the drop (the streets' own rails).
  final bool rail;

  /// The side a hill is raised on where the land has none, at least [high]
  /// metres over the road ([HillSide.land]: neither, only the land's own).
  final HillSide side;
  final double high;

  /// The rock's colourway (the catalogue's cut rock face's; null: its own).
  final String? colourway;

  /// The paint on a retaining wall (null: bare concrete).
  final int? wallColour;

  static const minSlope = 25.0, maxSlope = 60.0;
  static const minHigh = 2.0, maxHigh = 30.0;

  double get tan => math.tan(slope * math.pi / 180);

  RoadHill copyWith({
    HillFace? up,
    HillFace? down,
    double? slope,
    bool? rail,
    HillSide? side,
    double? high,
    String? Function()? colourway,
    int? Function()? wallColour,
  }) => RoadHill(
    up: up ?? this.up,
    down: down ?? this.down,
    slope: slope ?? this.slope,
    rail: rail ?? this.rail,
    side: side ?? this.side,
    high: high ?? this.high,
    colourway: colourway == null ? this.colourway : colourway(),
    wallColour: wallColour == null ? this.wallColour : wallColour(),
  );

  RoadHill get fitted => copyWith(
    slope: slope.clamp(minSlope, maxSlope),
    high: high.clamp(minHigh, maxHigh),
  );

  Map<String, Object?> toJson() => {
    'up': up.name,
    'down': down.name,
    'slope': slope,
    'rail': rail,
    if (side != HillSide.land) ...{'side': side.name, 'high': high},
    'colourway': ?colourway,
    if (wallColour != null) 'wallColour': colourHex(wallColour!),
  };

  static RoadHill? fromJson(Object? j) {
    if (j is! Map) return null;
    const r = RoadHill();
    return RoadHill(
      up: HillFace.byName(j['up']) ?? r.up,
      down: HillFace.byName(j['down']) ?? r.down,
      slope: numOf(j['slope'])?.toDouble() ?? r.slope,
      rail: j['rail'] != false,
      side: HillSide.values.firstWhere(
        (k) => k.name == j['side'],
        orElse: () => r.side,
      ),
      high: numOf(j['high'])?.toDouble() ?? r.high,
      colourway: j['colourway'] is String ? j['colourway'] as String : null,
      wallColour: colourFromHex(j['wallColour']),
    ).fitted;
  }

  @override
  bool operator ==(Object other) =>
      other is RoadHill &&
      other.up == up &&
      other.down == down &&
      other.slope == slope &&
      other.rail == rail &&
      other.side == side &&
      (side == HillSide.land || other.high == high) &&
      other.colourway == colourway &&
      other.wallColour == wallColour;

  @override
  int get hashCode => Object.hash(
    up,
    down,
    slope,
    rail,
    side,
    side == HillSide.land ? 0 : high,
    colourway,
    wallColour,
  );
}

/// Past a mountain road's edge (metres): how far the land stays level
/// before an open drop ([hillVerge]: its guardrail stands there); how far
/// off a rock face or wall stands on the uphill side ([hillFoot]) and at
/// the top of a drop ([hillEdge]); and how far behind a face the land is
/// kept ([hillBehind]: it is drawn in 1 m squares, and never comes through
/// the rock).
const hillVerge = 1.0, hillFoot = 0.5, hillEdge = 2.4, hillBehind = 1.2;

/// Over how much road a hillside's cut and drop begin and end (metres):
/// its ends ease into the ordinary banks beside a road.
const hillEase = 4.0;

/// The least a face is high to be built (metres).
const hillLeast = 0.9;

/// The steepest the land stands to hold up a road (its slope up a metre):
/// where two legs are too close for a face and a slope between them.
const _hillSteepest = 12.0;

/// How far along its road the bit that cuts the land behind a face may be
/// from the face (metres): past that it is another leg's.
const _hillOwn = 10.0;

/// A couple of metres of road in a hillside.
class _HillSeg {
  _HillSeg(this.street, this.look, this.s, this.a, this.b);
  final int street;

  /// Metres along its street to its middle.
  final double s;
  final RoadHill look;
  final _HillEnd a, b;
}

/// Where a [_HillSeg] starts or ends: its middle line's point and height
/// there, how far its edges are to the left and right and how much higher
/// than its middle, how far into the hillside it is (0..1) and how much of
/// the hill raised beside it stands there (0..1).
typedef _HillEnd = ({
  double x,
  double z,
  double y,
  double left,
  double right,
  double upLeft,
  double upRight,
  double ease,
  double raised,
});

/// A point of a hillside's face: [s] metres along its street, its foot
/// (uphill) or its top (at a drop) in the room, the way away from the road
/// ([bx], [bz]), how high it stands, and where the ground takes over past
/// it (uphill: [back] metres out from its foot, at height [backY]).
typedef HillPoint = ({
  double s,
  double x,
  double y,
  double z,
  double bx,
  double bz,
  double height,
  double back,
  double backY,
});

/// A rock face or wall along a side of a street: on its uphill side ([up])
/// or holding up the road at a drop.
class HillRun {
  const HillRun(this.street, this.right, this.up, this.look, this.points);
  final int street;
  final bool right, up;
  final RoadHill look;
  final List<HillPoint> points;

  HillFace get face => up ? look.up : look.down;
}

/// The land beside every mountain road of an area.
class HillLand {
  HillLand._(this._d, this._net) {
    final t = _d.terrain;
    final (low, high) = t == null ? (0.0, 0.0) : t.span;
    for (var i = 0; i < _net.streets.length; i++) {
      final loop = _net.loop(i);
      final len = _net.length(i);
      for (final (a, b, look) in _net.hills(i)) {
        // (How far into the hillside: from the nearest end of its run of
        // such pieces.)
        final (r0, r1) = _net
            .hillRuns(i)
            .firstWhere((r) => a > r.$1 - 1e-6 && b < r.$2 + 1e-6);
        final whole = loop && r0 < 1e-6 && r1 > len - 1e-6;
        // (And the hill raised beside it, from the nearest end of the
        // pieces that raise it on that side.)
        var g0 = a, g1 = b;
        final all = _net.hills(i);
        final own = all.indexWhere((h) => h.$1 == a);
        bool same(int k, double end, bool before) =>
            k >= 0 &&
            k < all.length &&
            all[k].$3.side == look.side &&
            ((before ? all[k].$2 : all[k].$1) - end).abs() < 1e-6;
        for (var k = own - 1; same(k, g0, true); k--) {
          g0 = all[k].$1;
        }
        for (var k = own + 1; same(k, g1, false); k++) {
          g1 = all[k].$2;
        }
        final round = whole && g0 < 1e-6 && g1 > len - 1e-6;
        final taper = hillEase + 6 + look.high;
        _HillEnd at(double s) {
          final (x, z, _, _) = _net.frameAt(i, s);
          final (lo, hi) = roadEdges(_net, i, s);
          final walk = _net.streets[i].walk;
          return (
            x: x,
            z: z,
            y: streetSurfaceAt(_d, _net, i, s) - streetLift,
            left: walk - lo,
            right: walk + hi,
            upLeft: _net.tilt(i, s, lo - walk),
            upRight: _net.tilt(i, s, hi + walk),
            ease: whole
                ? 1
                : _smooth((math.min(s - r0, r1 - s) / hillEase).clamp(0, 1)),
            raised: round
                ? 1
                : _smooth(
                    ((math.min(s - g0, g1 - s) - hillEase) / taper).clamp(0, 1),
                  ),
          );
        }

        final n = math.max(1, ((b - a) / 2).ceil());
        var from = at(a);
        for (var k = 1; k <= n; k++) {
          final to = at(a + (b - a) * k / n);
          _segs.add(_HillSeg(i, look, a + (b - a) * (k - 0.5) / n, from, to));
          from = to;
        }
      }
    }
    var top = high;
    for (final s in _segs) {
      if (s.look.side == HillSide.land) continue;
      top = math.max(top, math.max(s.a.y, s.b.y) + s.look.high + 2);
    }
    final lowest = low - 8;
    _grid = BoxGrid([
      for (final g in _segs)
        () {
          final y = math.max(g.a.y, g.b.y) + 3;
          final l = g.look;
          final wide = [
            g.a.left,
            g.a.right,
            g.b.left,
            g.b.right,
          ].reduce(math.max);
          // (As far as its slope runs down to the lowest land, and its cut
          // up to the highest.)
          final drop = l.down == HillFace.earth ? l.tan : l.down.tan;
          var reach = hillVerge + math.max(0.0, y - lowest) / drop;
          reach = math.max(
            reach,
            hillFoot + hillBehind + math.max(0.0, top - y + 6) / l.up.tan,
          );
          if (l.side != HillSide.land) {
            reach = math.max(
              reach,
              _crest(l) + math.max(0.0, y + l.high - lowest) / l.tan,
            );
          }
          reach += wide + 1;
          return (
            math.min(g.a.x, g.b.x) - reach,
            math.min(g.a.z, g.b.z) - reach,
            math.max(g.a.x, g.b.x) + reach,
            math.max(g.a.z, g.b.z) + reach,
          );
        }(),
    ]);
  }

  final RoomDesign _d;
  final StreetNet _net;
  final _segs = <_HillSeg>[];
  late final BoxGrid _grid;

  static double _smooth(num t) => (t * t * (3 - 2 * t)).toDouble();

  /// How far past the road's edge the hill raised beside it is highest.
  static double _crest(RoadHill l) =>
      hillFoot + hillBehind + l.high / l.up.tan + 1.5;

  /// The land at ([x], [z]) that is [soil] high without its mountain roads,
  /// and which street's such stretch is nearest and how far into the
  /// hillside that is (0..1; outside its road and pavements). Null: none
  /// reaches here.
  (double, int, double)? at(double x, double z, double soil) {
    final v = _at(x, z, soil);
    return v == null ? null : (v.land, v.street, v.ease);
  }

  /// [at], with how high the roads' cuts let the land stand there and
  /// whose cut that is (inside a bend that falls,
  /// not the bit of road straight across: a lower one).
  ({double land, int street, double ease, double cut, _HillSeg? by})? _at(
    double x,
    double z,
    double soil,
  ) {
    final near = _grid.at(x, z);
    if (near.isEmpty) return null;
    var base = soil;
    var lo = double.negativeInfinity, must = double.negativeInfinity;
    var hi = double.infinity;
    var best = double.infinity, ease = 0.0;
    var street = 0;
    _HillSeg? by;
    for (final n in near) {
      final g = _segs[n];
      final a = g.a, b = g.b, l = g.look;
      final dx = b.x - a.x, dz = b.z - a.z;
      final l2 = dx * dx + dz * dz;
      if (l2 < 1e-9) continue;
      final px = x - a.x, pz = z - a.z;
      final t = ((px * dx + pz * dz) / l2).clamp(0.0, 1.0);
      final ex = px - dx * t, ez = pz - dz * t;
      final dist = math.sqrt(ex * ex + ez * ez);
      double mix(double p, double q) => p + (q - p) * t;
      // (How far to its side: 1 or more past its right edge, -1 its left.)
      final off = (pz * dx - px * dz) / math.sqrt(l2);
      final left = mix(a.left, b.left), right = mix(a.right, b.right);
      final q = (off >= 0 ? off / right : off / left).clamp(-1.0, 1.0);
      final half = (left + right) / 2 + (right - left) / 2 * q;
      final d = math.max(0.0, dist - half);
      final y =
          mix(a.y, b.y) +
          (q >= 0
              ? q * mix(a.upRight, b.upRight)
              : -q * mix(a.upLeft, b.upLeft));
      if (dist - half < best) {
        best = dist - half;
        ease = mix(a.ease, b.ease);
        street = g.street;
      }
      final open = l.down == HillFace.earth;
      final past = math.max(
        0.0,
        d - (open ? hillVerge : hillEdge - hillBehind),
      );
      lo = math.max(lo, y - (open ? l.tan : l.down.tan) * past);
      must = math.max(must, y - _hillSteepest * past);
      final cut = l.up == HillFace.earth ? hillVerge : hillFoot + hillBehind;
      final top = y + l.up.tan * math.max(0.0, d - cut);
      if (top < hi) {
        hi = top;
        by = g;
      }
      if (l.side != HillSide.land) {
        final s = l.side == HillSide.right ? q : -q;
        if (s > 0) {
          final up = l.high * s * mix(a.raised, b.raised);
          base = math.max(base, y + up - l.tan * math.max(0.0, d - _crest(l)));
        }
      }
    }
    if (best.isInfinite) return null;
    // (A drop's slope, cut by the rock over a lower leg; and never let go
    // from under a road.)
    final land = math.max(math.min(math.max(base, lo), hi), must);
    return (land: land, street: street, ease: ease, cut: hi, by: by);
  }

  /// The drops beside street [i]: for each metre along it, whether the land
  /// falls away on that side.
  List<bool> _drops(int i, bool right) {
    final len = _net.length(i);
    final n = math.max(2, len.ceil());
    final out = List.filled(n + 1, false);
    for (final (a, b, look) in _net.hills(i)) {
      if (!look.rail) continue;
      for (
        var k = (a / len * n).floor();
        k <= math.min(n, (b / len * n).ceil());
        k++
      ) {
        final s = len * k / n;
        final p = _place(i, s, right);
        final y = p.y;
        bool falls(double d, double by) =>
            _land(p.x + p.bx * d, p.z + p.bz * d) < y - by;
        if (falls(4, 1.3) || falls(8, 3)) out[k] = true;
      }
    }
    // (No gaps of a few metres in it, and a little past each end.)
    var last = -100;
    for (var k = 0; k <= n; k++) {
      if (!out[k]) continue;
      if (k - last <= 10) {
        for (var q = last + 1; q < k; q++) {
          out[q] = true;
        }
      }
      last = k;
    }
    return [
      for (var k = 0; k <= n; k++)
        out.getRange(math.max(0, k - 2), math.min(n + 1, k + 3)).any((v) => v),
    ];
  }

  final _rails = <(int, bool), List<bool>>{};

  /// Whether street [i] has a guardrail for its drop on its [right] (or
  /// left) side, [s] metres along it.
  bool rail(int i, double s, {required bool right}) {
    if (_net.hills(i).isEmpty) return false;
    final v = _rails[(i, right)] ??= _drops(i, right);
    return v[(s / _net.length(i) * (v.length - 1)).round().clamp(
      0,
      v.length - 1,
    )];
  }

  double _land(double x, double z) => soilAtGrid(
    _d,
    (x + _d.widthM / 2) / RoomDesign.cell,
    (z + _d.depthM / 2) / RoomDesign.cell,
  );

  /// The road's edge (its pavement's) on a side [s] metres along it, and
  /// the way out from it.
  ({double x, double y, double z, double bx, double bz}) _place(
    int i,
    double s,
    bool right,
  ) {
    final (x, z, fx, fz) = _net.frameAt(i, s);
    final (lo, hi) = roadEdges(_net, i, s);
    final walk = _net.streets[i].walk;
    final o = right ? hi + walk : lo - walk;
    final sg = right ? 1.0 : -1.0;
    return (
      x: x - fz * o,
      y: streetSurfaceAt(_d, _net, i, s, o) - streetLift,
      z: z + fx * o,
      bx: -fz * sg,
      bz: fx * sg,
    );
  }

  /// Every rock face and wall there is, along each street.
  late final List<HillRun> runs = [
    for (var i = 0; i < _net.streets.length; i++)
      for (final right in const [false, true])
        for (final up in const [true, false]) ..._runs(i, right, up),
  ];

  List<HillRun> _runs(int i, bool right, bool up) {
    final out = <HillRun>[];
    var pts = <HillPoint>[];
    RoadHill? look;
    void flush() {
      if (pts.length >= 3) out.add(HillRun(i, right, up, look!, pts));
      pts = [];
    }

    for (final (a, b, l) in _net.hills(i)) {
      if ((up ? l.up : l.down) == HillFace.earth) {
        flush();
        continue;
      }
      if (look != l || pts.isNotEmpty && (pts.last.s - a).abs() > 1e-6) {
        flush();
      }
      look = l;
      final tight = _net.tightAt(i, (a + b) / 2);
      final n = math.max(1, ((b - a) / (tight.abs() < 40 ? 1.5 : 2.0)).round());
      // (On the inside of a bend: not as far in as its middle.)
      final inside = tight != 0 && tight.isFinite && (tight > 0) == right;
      for (var k = pts.isEmpty ? 0 : 1; k <= n; k++) {
        final s = a + (b - a) * k / n;
        final p = _place(i, s, right);
        final (lo, hi) = roadEdges(_net, i, s);
        final most = inside
            ? (tight.abs() - (right ? hi : -lo) - _net.streets[i].walk) * 0.85
            : 90.0;
        final h = _easeAt(i, s) < 1 ? null : _face(i, s, p, l, up, most);
        if (h == null) {
          final keep = look;
          flush();
          look = keep;
          continue;
        }
        final d = up ? hillFoot : hillEdge;
        pts.add((
          s: s,
          x: p.x + p.bx * d,
          y: p.y,
          z: p.z + p.bz * d,
          bx: p.bx,
          bz: p.bz,
          height: h.$1,
          back: h.$2,
          backY: h.$3,
        ));
      }
    }
    flush();
    return out;
  }

  double _easeAt(int i, double s) {
    if (_net.loop(i)) {
      final r = _net.hillRuns(i);
      if (r.length == 1 &&
          r.first.$1 < 1e-6 &&
          r.first.$2 > _net.length(i) - 1e-6) {
        return 1;
      }
    }
    for (final (a, b) in _net.hillRuns(i)) {
      if (s < a - 1e-6 || s > b + 1e-6) continue;
      return ((math.min(s - a, b - s) + 1e-6) / hillEase).clamp(0.0, 1.0);
    }
    return 0;
  }

  /// Whether the [land] at ([x], [z]) is as high as street [i]'s own cut
  /// by [s] metres along it lets it stand.
  bool _cutAt(int i, double s, double x, double z, double land) {
    final v = _at(x, z, land);
    final by = v?.by;
    if (v == null || by == null || by.street != i || land < v.cut - 0.001) {
      return false;
    }
    var off = (by.s - s).abs();
    if (_net.loop(i)) off = math.min(off, _net.length(i) - off);
    return off < _hillOwn;
  }

  /// How high the face at the road's edge [p] stands, how far from its foot
  /// the ground takes over and how high that is (null: none).
  (double, double, double)? _face(
    int i,
    double s,
    ({double x, double y, double z, double bx, double bz}) p,
    RoadHill l,
    bool up,
    double most,
  ) {
    final hw = _d.widthM / 2, hd = _d.depthM / 2;
    final tan = up ? l.up.tan : l.down.tan;
    // (The land as it follows the face, or lies short of it.)
    final start = up ? hillFoot + hillBehind : hillEdge;
    bool held(double d) {
      final x = p.x + p.bx * d, z = p.z + p.bz * d;
      if (d > most || x.abs() > hw || z.abs() > hd) return false;
      final land = _land(x, z);
      if (!up) return land < p.y - tan * (d - start);
      // (The hill goes on behind it where the land is as high as its own
      // road's cut lets it be: inside a bend that is lower than the line
      // from here, by the road's fall and lean.)
      return land > p.y + tan * (d - start) - 0.05 || _cutAt(i, s, x, z, land);
    }

    const step = 0.25;
    var d = start + step;
    while (held(d)) {
      d += step;
    }
    var a = d - step, b = d;
    for (var k = 0; k < 6; k++) {
      final m = (a + b) / 2;
      if (held(m)) {
        a = m;
      } else {
        b = m;
      }
    }
    var high = tan * (a - start);
    if (up) {
      // (Its top is level with the ground there.)
      final ground = _land(p.x + p.bx * a, p.z + p.bz * a) - p.y;
      if (ground < high - 0.05) high = ground;
    }
    if (high < hillLeast) return null;
    if (!up) return (high, 0, p.y);
    // (Its top runs back onto the ground behind the cut.)
    final back = math.min(a + 1.5, math.max(most, a));
    final land = _land(p.x + p.bx * back, p.z + p.bz * back);
    return (high, back - hillFoot, math.min(land, p.y + high + 1.2) - 0.1);
  }
}

final _hillLands = Expando<HillLand>();

/// [d]'s mountain roads' land (null: it has none).
HillLand? hillLandOf(RoomDesign d) {
  if (!d.outdoor || d.streets.isEmpty) return null;
  final net = streetNetOf(d);
  if (!net.hasHills) return null;
  return _hillLands[d.land] ??= HillLand._(d, net);
}

/// How many points of a face are in one part of it (its node).
const hillSpanPoints = 6;

/// [run]'s spans: the points of each, the ends shared.
Iterable<List<HillPoint>> hillSpans(HillRun run) sync* {
  final p = run.points;
  for (var a = 0; a < p.length - 1;) {
    var b = math.min(p.length - 1, a + hillSpanPoints);
    if (p.length - 1 - b < 2) b = p.length - 1;
    yield p.sublist(a, b + 1);
    a = b;
  }
}

/// The node of span [n] of [d]'s face [k] ([HillLand.runs]).
String hillNode(StreetNet net, List<HillRun> runs, int k, int n) {
  final r = runs[k];
  // (Numbered along each side of its street.)
  final m = runs
      .take(k)
      .where((o) => o.street == r.street && o.right == r.right && o.up == r.up)
      .length;
  return 'street_hill_${net.streets[r.street].id}_'
      '${r.right ? 'right' : 'left'}_${r.up ? '' : 'drop_'}${m}_$n';
}
