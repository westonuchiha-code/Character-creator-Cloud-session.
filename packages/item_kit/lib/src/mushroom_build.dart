/// Builds mushrooms standing on Y = 0, their front toward +Z: a capped
/// one is one solid turned round its stem (the stem's foot, the stem, the
/// underside, the rim and the cap's top in one outline, so nothing meets
/// anything it could cut through), bent by its lean (the stem swept along
/// a curve, the cap turned with the stem's top). On it: gills (thin
/// wedges hanging a hair below the underside, along its edges), teeth,
/// a ring or skirt round the stem, a cup at its foot, a net veil from the
/// rim, ink drips under the rim, red drops and eyes on facets of the top
/// that bulge out (each set off its own facet's plane, so it touches
/// nothing). The other forms: a puffball, cups, shelf fans stacked off a
/// flat back, coral (every fork splits its branch's end ring in two, so
/// the branches never cut each other), lion's-mane spines, jelly lobes,
/// an earthstar and clubs. One to five stand together, set apart by the
/// room each one takes (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'registry.dart';

/// The most triangles a mushroom (or a cluster) may have: the Item
/// Creator's budget for one item.
const mushTriangleBudget = 1000;

/// The space between parts that sit close (a gill under the cap, a ring
/// round the stem, a drop on the cap): more than the sort slack.
const _gap = 0.0007;

double _h(int a, int b, int s) {
  var h = (a * 374761393 + b * 668265263 + s * 144665) & 0xFFFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF;
  h ^= h >> 16;
  return (h & 0xFFFF) / 0xFFFF;
}

/// The design's choices, worked out once.
class MushPlan {
  MushPlan(GameItemDesign raw) : d = ItemKit.repair(raw) {
    form = mushFormIn(d);
    final f = mushFormOf(form);
    double sl(String id) => ItemKit.slider(id)!.valueIn(d);
    sizeK = math.pow(2.5, sl('mushSize')).toDouble();
    widthK = math.pow(1.4, sl('mushWidth')).toDouble();
    heightK = math.pow(1.9, sl('mushHeight')).toDouble();
    lean = sl('mushLean');
    r0 = f.radius * sizeK;
    stemK = f.stemK;
    seed = mushSeedOf(d);
  }

  final GameItemDesign d;
  late final String form;
  late final double sizeK, widthK, heightK, lean, r0, stemK;
  late final int seed;

  String p(String slot) => ItemKit.slot(slot)!.valueIn(d);
  String get under => p('mushUnder');
  String get stem => p('mushStem');
  String get ring => p('mushRing');
  String get surface => p('mushSurface');
  String get drips => p('mushDrips');
  String get veil => p('mushVeil');
  String get eyes => p('mushEyes');
  bool get glow => p('mushGlow') == 'on';
  String get group => p('mushGroup');
  bool get capped => mushCapped.contains(form);

  int get count => switch (group) {
    'two' => 2,
    'three' => 3,
    'five' => 5,
    _ => 1,
  };
}

// ------------------------------------------------------------ recording

enum _Reg { top, under, stem, body, veil, ring, star }

/// A point of an outline turned round Y: radius, height, how its face is
/// painted, and how far along its region it is (0..1).
class _P {
  _P(this.r, this.y, this.reg, [this.s = 0, this.cap = false]);
  final double r, y;
  final _Reg reg;
  double s;

  /// It moves with the cap (turned), not with the stem (bent).
  bool cap;
}

class _Tri {
  _Tri(this.p, this.uv, this.piece);
  final List<Vector3> p;
  final List<(double, double)> uv;
  final String piece;
}

/// One mushroom's triangles in its own frame, and what room each part
/// of it takes.
class _Rec {
  _Rec(this.lamp);
  final bool lamp;
  final tris = <_Tri>[];
  final groups = <String, List<Vector3>>{};

  int get count => tris.length;

  /// A flat polygon facing away from [inside].
  void poly(
    String piece,
    String group,
    List<Vector3> p,
    List<(double, double)> uv,
    Vector3 inside,
  ) {
    final n = _newell(p);
    if (n.length < 1e-14) return;
    final mid = p.fold(Vector3.zero(), (a, b) => a + b) / p.length.toDouble();
    var pts = p, uvs = uv;
    if (n.dot(mid - inside) < 0) {
      pts = p.reversed.toList();
      uvs = uv.reversed.toList();
    }
    for (var k = 1; k + 1 < pts.length; k++) {
      tri(
        piece,
        group,
        [pts[0], pts[k], pts[k + 1]],
        [uvs[0], uvs[k], uvs[k + 1]],
      );
    }
  }

  /// A triangle already wound outward.
  void tri(
    String piece,
    String group,
    List<Vector3> p,
    List<(double, double)> uv,
  ) {
    if ((p[1] - p[0]).cross(p[2] - p[0]).length < 1e-13) return;
    tris.add(_Tri(p, uv, piece));
    (groups[group] ??= []).addAll(p);
  }
}

Vector3 _newell(List<Vector3> pts) {
  final n = Vector3.zero();
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i], b = pts[(i + 1) % pts.length];
    n.x += (a.y - b.y) * (a.z + b.z);
    n.y += (a.z - b.z) * (a.x + b.x);
    n.z += (a.x - b.x) * (a.y + b.y);
  }
  return n;
}

/// How far [p] is from the Y axis.
double _rad(Vector3 p) => math.sqrt(p.x * p.x + p.z * p.z);

/// The point of [line] (a polyline going out from the axis) at radius
/// [r] (null if it never gets there).
Vector3? _onLine(List<Vector3> line, double r) {
  for (var i = 0; i + 1 < line.length; i++) {
    final p = line[i], q = line[i + 1];
    final rp = _rad(p), rq = _rad(q);
    final lo = math.min(rp, rq), hi = math.max(rp, rq);
    if (r >= lo - 1e-9 && r <= hi + 1e-9) {
      if (hi - lo < 1e-12) return p.clone();
      return p + (q - p) * ((r - rp) / (rq - rp));
    }
  }
  return null;
}

/// The point at radius [r], angle [a] (0 is the front, +Z), height [y].
Vector3 _at(double r, double a, double y) =>
    Vector3(r * math.sin(a), y, r * math.cos(a));

/// The way round at angle [a].
Vector3 _round(double a) => Vector3(math.cos(a), 0, -math.sin(a));

/// [outline] turned round Y in [sides] steps from [a0] through [span]
/// (a closed outline: its segments on the axis are skipped). [wob] moves
/// a point at step k (radius factor, height); [xf] places it; [uv] paints
/// it. Returns the rings as built ([local], before [xf]) and placed.
(List<List<Vector3>>, List<List<Vector3>>) _revolve(
  _Rec rec,
  String piece,
  String group,
  List<_P> outline,
  int sides, {
  double a0 = 0,
  double span = 2 * math.pi,
  (double, double) Function(_P p, int k, double a)? wob,
  required Vector3 Function(Vector3 p, _P o) xf,
  required (double, double) Function(_P o, double u, double a) uv,
}) {
  final full = span >= 2 * math.pi - 1e-9;
  final local = <List<Vector3>>[];
  final placed = <List<Vector3>>[];
  for (final o in outline) {
    final ring = <Vector3>[], out = <Vector3>[];
    for (var k = 0; k <= sides; k++) {
      final a = a0 + span * k / sides;
      final (rk, dy) = wob?.call(o, full ? k % sides : k, a) ?? (1.0, 0.0);
      final q = _at(o.r * rk, a, o.y + dy);
      ring.add(q);
      out.add(xf(q, o));
    }
    local.add(ring);
    placed.add(out);
  }
  var area = 0.0;
  for (var i = 0; i < outline.length; i++) {
    final a = outline[i], b = outline[(i + 1) % outline.length];
    area += a.r * b.y - b.r * a.y;
  }
  final ccw = area >= 0;
  for (var i = 0; i < outline.length; i++) {
    final j = (i + 1) % outline.length;
    final pa = outline[i], pb = outline[j];
    if (pa.r < 1e-9 && pb.r < 1e-9) continue;
    final dr = pb.r - pa.r, dy = pb.y - pa.y;
    if (dr * dr + dy * dy < 1e-16) continue;
    final nr = ccw ? dy : -dy, ny = ccw ? -dr : dr;
    for (var k = 0; k < sides; k++) {
      final am = a0 + span * (k + 0.5) / sides;
      final out = Vector3(math.sin(am) * nr, ny, math.cos(am) * nr);
      final ua = k / sides, ub = (k + 1) / sides;
      final aa = a0 + span * ua, ab = a0 + span * ub;
      final corners = [
        (i, k, pa, ua, aa),
        (i, k + 1, pa, ub, ab),
        (j, k + 1, pb, ub, ab),
        (j, k, pb, ua, aa),
      ];
      for (final t in const [
        [0, 1, 2],
        [0, 2, 3],
      ]) {
        final c = [for (final x in t) corners[x]];
        final l = [for (final x in c) local[x.$1][x.$2]];
        var n = (l[1] - l[0]).cross(l[2] - l[0]);
        if (n.length < 1e-14) continue;
        var cs = c;
        if (n.dot(out) < 0) cs = c.reversed.toList();
        rec.tri(
          piece,
          group,
          [for (final x in cs) placed[x.$1][x.$2]],
          [for (final x in cs) uv(x.$3, x.$4, x.$5)],
        );
      }
    }
  }
  if (!full) {
    // The flat ends of a part turn (a shelf fan's back).
    for (final (k, sign) in [(0, -1.0), (sides, 1.0)]) {
      final a = a0 + span * k / sides;
      final pts = <Vector3>[], uvs = <(double, double)>[];
      for (var i = 0; i < outline.length; i++) {
        final q = placed[i][k];
        if (pts.isNotEmpty && (pts.last - q).length < 1e-9) continue;
        pts.add(q);
        uvs.add(uv(outline[i], k / sides, a));
      }
      if (pts.length > 2 && (pts.first - pts.last).length < 1e-9) {
        pts.removeLast();
        uvs.removeLast();
      }
      if (pts.length < 3) continue;
      final mid =
          pts.fold(Vector3.zero(), (x, y) => x + y) / pts.length.toDouble();
      rec.poly(piece, group, pts, uvs, mid - _round(a) * sign * 0.001);
    }
  }
  return (local, placed);
}

// ------------------------------------------------------------ uv

(double, double) _polar(Tex t, double s, double a) {
  final cx = t.x + t.w / 2, cy = t.y + t.h / 2, rad = t.w / 2 - 1.2;
  final ss = s.clamp(0.0, 1.0);
  return (cx + ss * rad * math.sin(a), cy + ss * rad * math.cos(a));
}

(double, double) Function(_P o, double u, double a) _uvs(double turn) =>
    (o, u, a) => switch (o.reg) {
      _Reg.top => _polar(MushAtlas.cap, o.s, a + turn),
      _Reg.under => _polar(MushAtlas.under, 0.3 + 0.7 * o.s, a + turn),
      _Reg.star => _polar(MushAtlas.under, o.s, a + turn),
      _Reg.stem => MushAtlas.stem.at(u, o.s),
      _Reg.body => MushAtlas.body.at(u, o.s),
      _Reg.veil => MushAtlas.veil.at(u, o.s),
      _Reg.ring => MushAtlas.ring.at(u, o.s),
    };

/// Sets each point's place along its region (0 at the first).
void _along(List<_P> pts) {
  var total = 0.0;
  final at = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    total += math.sqrt(
      math.pow(pts[i].r - pts[i - 1].r, 2) +
          math.pow(pts[i].y - pts[i - 1].y, 2),
    );
    at.add(total);
  }
  for (var i = 0; i < pts.length; i++) {
    pts[i].s = total <= 0 ? 0 : at[i] / total;
  }
}

/// [pts] without every other middle point (a lighter model).
List<(double, double)> _thin(
  List<(double, double)> pts,
  bool thin, {
  int from = 5,
}) {
  if (!thin || pts.length < from) return pts;
  return [
    for (var i = 0; i < pts.length; i++)
      if (i == 0 || i == pts.length - 1 || i.isEven) pts[i],
  ];
}

// ------------------------------------------------------------ profiles

/// A cap's top from the apex to the rim, and its underside from the lip
/// inward (the stem's top not included), in cap radii, the junction with
/// the stem at height 0.
(List<(double, double)>, List<(double, double)>) _capProfile(String form) =>
    switch (form) {
      'flat' => (
        [(0, .32), (.35, .32), (.65, .27), (.88, .19), (1, .1)],
        [(.96, .04), (.7, .03), (.4, .015)],
      ),
      'bell' => (
        [
          (0, .5),
          (.25, .47),
          (.5, .35),
          (.68, .15),
          (.82, -.1),
          (.92, -.33),
          (1, -.52),
        ],
        [(.92, -.56), (.7, -.27), (.42, -.08)],
      ),
      'cone' => (
        [
          (0, 1.2),
          (.2, .98),
          (.4, .72),
          (.6, .43),
          (.8, .12),
          (.93, -.1),
          (1, -.18),
        ],
        [(.94, -.22), (.7, -.12), (.4, -.04)],
      ),
      'umbrella' => (
        [
          (0, .42),
          (.1, .41),
          (.2, .33),
          (.32, .27),
          (.55, .17),
          (.8, .05),
          (1, -.08),
        ],
        [(.95, -.1), (.6, -.04), (.3, -.01)],
      ),
      'wavy' => (
        [(0, .17), (.3, .17), (.6, .14), (.85, .08), (1, .03)],
        [(.96, -.02), (.65, -.012), (.35, -.004)],
      ),
      'funnel' => (
        [(0, .06), (.3, .12), (.6, .3), (.85, .5), (1, .6)],
        [(.96, .52), (.8, .36), (.6, .18), (.45, .06)],
      ),
      'morel' => (
        [
          (0, 2.0),
          (.35, 1.9),
          (.62, 1.6),
          (.82, 1.12),
          (.92, .62),
          (.94, .22),
          (.88, .03),
        ],
        [(.84, -.02)],
      ),
      _ => (
        [
          (0, .58),
          (.3, .55),
          (.55, .46),
          (.75, .32),
          (.9, .15),
          (.98, -.02),
          (1, -.12),
        ],
        [(.93, -.16), (.75, -.1), (.45, -.04)],
      ),
    };

/// A stem from the ground up to just under the cap, in cap radii across
/// and stem heights up; and the radius at its top.
(List<(double, double)>, double) _stemProfile(String stem) => switch (stem) {
  'stout' => ([(0, 0), (.36, 0), (.37, .1), (.34, .5), (.31, .85)], .3),
  'bulb' => (
    [(0, 0), (.3, 0), (.42, .07), (.42, .18), (.3, .34), (.22, .62)],
    .2,
  ),
  'volva' => ([(0, 0), (.2, 0), (.2, .3), (.18, .65)], .17),
  'shaggy' => ([(0, 0), (.25, 0), (.25, .08), (.23, .4), (.21, .75)], .2),
  _ => ([(0, 0), (.18, 0), (.175, .06), (.155, .45), (.145, .85)], .14),
};

/// The mushroom maker's outlines for another maker (the Monster Creator's
/// walking mushroom): a cap's top from the apex to the rim and its
/// underside from the lip inward, in cap radii, the stem's top at height
/// 0 ([form]: a capped `mushForm`).
(List<(double, double)>, List<(double, double)>) mushCapOutline(String form) =>
    _capProfile(form);

/// A stem's outline from the ground up, in cap radii across and stem
/// heights up, and the radius at its top ([stem]: a `mushStem`).
(List<(double, double)>, double) mushStemOutline(String stem) =>
    _stemProfile(stem);

// ------------------------------------------------------------ one mushroom

/// What one mushroom of a group is: its size against the first, height,
/// lean (metres at the stem's top, toward +X), where its eyes look (the
/// front, in its own frame), how far its paint is turned, and detail.
class _One {
  _One({
    required this.k,
    required this.hk,
    required this.lean,
    required this.eyeAt,
    required this.turn,
    required this.sides,
    required this.wedges,
    required this.seed,
    this.low = false,
    this.least = false,
  });
  final double k, hk, lean, eyeAt, turn;
  final int sides, seed;

  /// Gills as wedges (or only painted).
  final bool wedges;

  /// The fewest triangles: one drip each, the plainest drops and eyes.
  final bool low;

  /// Fewer still (a group's smaller ones at the last step): a plainer
  /// outline, teeth only painted.
  final bool least;
}

/// One mushroom of [plan] as [one] has it.
class _Shroom {
  _Shroom(this.plan, this.one) : rec = _Rec(plan.glow);
  final MushPlan plan;
  final _One one;
  final _Rec rec;

  /// The points a game holds it by, measured as built.
  Vector3 hold = Vector3.zero();
  double holdR = 0;
  double capDia = 0;

  int get sides => one.sides;
  bool get thin => sides <= 8;
  late final turnUv = _uvs(one.turn);

  void build() {
    switch (plan.form) {
      case 'puffball':
        _puffball();
      case 'cup':
        _cup();
      case 'shelf':
        _shelf();
      case 'coral':
        _coral();
      case 'shaggy':
        _shaggy();
      case 'jelly':
        _jelly();
      case 'earthstar':
        _earthstar();
      case 'fingers':
        _fingers();
      default:
        _capped();
    }
  }

  // ---------------------------------------------------------- capped

  late double cr, rs, hs, lean, alpha;

  /// A point of the stem (or what goes round it) at height y bent along
  /// the stem; a point of the cap turned with the stem's top.
  Vector3 bend(Vector3 p) {
    if (lean == 0) return p.clone();
    final t = (p.y / hs).clamp(0.0, 1.0);
    final b = math.atan(2 * lean * t / hs);
    final c = math.cos(b), s = math.sin(b);
    return Vector3(p.x * c + lean * t * t, p.y - p.x * s, p.z);
  }

  Vector3 turnCap(Vector3 p) {
    if (lean == 0) return p.clone();
    final c = math.cos(alpha), s = math.sin(alpha);
    final x = p.x, y = p.y - hs;
    return Vector3(x * c + y * s + lean, hs - x * s + y * c, p.z);
  }

  Vector3 place(Vector3 p, _P o) => o.cap ? turnCap(p) : bend(p);

  void _capped() {
    final form = plan.form;
    final morel = form == 'morel';
    cr = plan.r0 * one.k * plan.widthK;
    final base = plan.r0 * one.k;
    var (sp, rTop) = _stemProfile(plan.stem);
    var stemW = base;
    if (form == 'funnel') {
      // (A funnel's stem flares out into its cap: a trumpet.)
      final k = math.max(1.0, 0.5 * plan.widthK / rTop);
      sp = [for (final (r, y) in sp) (r * (1 + (k - 1) * 0.7 * y * y), y)];
      rTop *= k;
    }
    if (morel) {
      // (A morel's stem is nearly as wide as its head.)
      stemW = base * (plan.stem == 'slender' ? 2.6 : 1.8);
    }
    rs = rTop * stemW;
    hs = plan.r0 * one.k * plan.stemK * plan.heightK * one.hk;
    final (topN, underN) = _capProfile(form);
    // (Tall enough that the rim, turned with the lean, stays off the
    // ground; wavy rims and gills hang a little lower.)
    final low = [
      for (final (_, y) in [...topN, ...underN]) y,
    ].reduce(math.min);
    for (var k = 0; k < 3; k++) {
      lean = one.lean * (plan.veil == 'net' ? 0.4 : 1) * 0.35 * hs;
      alpha = math.atan(2 * lean / hs);
      final need = (-low + 0.2) * cr + cr * math.sin(alpha.abs()) + 0.002;
      if (hs >= need) break;
      hs = need;
    }
    final wavy = form == 'wavy';
    final ragged = const {'frosted', 'scales'}.contains(plan.surface);
    final seed = one.seed;

    // The outline: the stem up, the underside out, the top in.
    final stemPts = [
      for (final (r, y) in _thin(_thin(sp, thin), one.least, from: 4))
        _P(r * stemW, y * hs, _Reg.stem),
    ];
    final jStem = _P(rs, hs, _Reg.stem);
    final under = <_P>[
      _P(rs, hs, _Reg.under),
      for (final (r, y) in _thin(
        _thin(underN.reversed.toList(), thin),
        one.least,
        from: 4,
      ))
        if (r * cr > rs * 1.25) _P(r * cr, hs + y * cr, _Reg.under, 0, true),
    ];
    // (The lip, a second time in the top's paint.)
    final lip = under.last;
    final top = <_P>[
      _P(lip.r, lip.y, _Reg.top, 1, true),
      for (final (r, y) in _thin(
        _thin(topN.reversed.toList(), thin),
        one.least,
        from: 4,
      ))
        _P(r * cr, hs + y * cr, _Reg.top, 0, true),
    ];
    // (The stem's top is turned with the cap: the junction.)
    _along([...stemPts, jStem].reversed.toList());
    _along(under);
    final topIn = top.sublist(1).reversed.toList();
    _along(topIn);
    top.first.s = 1;
    final outline = [...stemPts, jStem, ...under, ...top];
    final underLip = under.length - 1;
    final iLip = stemPts.length + 1 + underLip;
    final iTopLip = iLip + 1;
    final iRim = iTopLip + 1;

    (double, double) wobble(_P o, int k, double a) {
      var rk = 1.0, dy = 0.0;
      final w = cr <= 0 ? 0.0 : (o.r / cr).clamp(0.0, 1.0);
      if (o.reg == _Reg.under || o.reg == _Reg.top) {
        if (wavy && o.r > rs * 1.01) {
          dy = 0.14 * cr * w * w * math.sin(6 * a + seed % 7);
        }
        if (ragged && w > 0.8) {
          rk = 1 + 0.08 * (w - 0.8) / 0.2 * (_h(k, 3, seed) - 0.5);
        }
        if (morel && o.reg == _Reg.top && o.s > 0.04 && o.s < 0.96) {
          rk = 1 + 0.12 * (_h(k, (o.y * 1000).round(), seed) - 0.5);
        }
      } else if (o.reg == _Reg.stem && plan.stem == 'shaggy' && o.y > 0) {
        rk = 1 + 0.16 * (_h(k, (o.y * 1e4).round(), seed) - 0.5);
      }
      return (rk, dy);
    }

    final (local, _) = _revolve(
      rec,
      'cap',
      'cap',
      outline,
      sides,
      wob: wobble,
      xf: place,
      uv: turnUv,
    );
    // (The cap's points again, in the stem's group: the stem part.)
    final stemGroup = rec.groups['stem'] ??= [];
    for (var i = 0; i <= stemPts.length; i++) {
      for (final q in local[i]) {
        stemGroup.add(bend(q));
      }
    }

    // The stem's widest, at a height (with its shag).
    double stemMax(double y0, double y1) {
      var m = 0.0;
      for (var i = 0; i <= stemPts.length; i++) {
        final o = outline[i];
        if (o.y < y0 - 1e-9 || o.y > y1 + 1e-9) continue;
        m = math.max(m, o.r);
      }
      // (Between points too: the stem is straight between them.)
      for (var i = 0; i < stemPts.length; i++) {
        final a = outline[i], b = outline[i + 1];
        for (final y in [y0, y1]) {
          if (y >= math.min(a.y, b.y) &&
              y <= math.max(a.y, b.y) &&
              b.y != a.y) {
            m = math.max(m, a.r + (b.r - a.r) * (y - a.y) / (b.y - a.y));
          }
        }
      }
      return m * (plan.stem == 'shaggy' ? 1.09 : 1.0);
    }

    // The underside at step k from the junction to the lip.
    List<Vector3> underAt(int k) => [
      for (var i = stemPts.length + 1; i <= iLip; i++) local[i][k],
    ];
    final hangs = <Vector3>[
      for (var k = 0; k < sides; k++) ...underAt(k),
      for (var k = 0; k < sides; k++) local[iRim][k],
    ];
    final lipR = lip.r;

    // Gills: wedges along the underside's edges.
    if (plan.under == 'gills' && one.wedges && !morel) {
      final w = math.max(0.0003, 0.012 * cr);
      final gd =
          0.15 * (lipR - rs) * (form == 'bell' || form == 'cone' ? 0.8 : 1);
      final r0 = rs + 0.12 * cr, r1 = 0.9 * lipR;
      for (var k = 0; k < sides; k++) {
        final a = 2 * math.pi * k / sides;
        final line = underAt(k);
        // (Out from the stem: the underside's own points between r0 and
        // r1, and a point half way along the long runs.)
        final rads = <double>{r0, r1};
        for (final p in line) {
          final rr = _rad(p);
          if (rr > r0 && rr < r1) rads.add(rr);
        }
        final sorted = rads.toList()..sort();
        final want = <double>[sorted.first];
        for (var i = 1; i < sorted.length; i++) {
          if (!thin && sorted[i] - sorted[i - 1] > 0.3 * cr) {
            want.add((sorted[i] + sorted[i - 1]) / 2);
          }
          if (sorted[i] - want.last > 1e-6) want.add(sorted[i]);
        }
        final run = [for (final rr in want) ?_onLine(line, rr)];
        if (run.length < 2) continue;
        final e = _round(a);
        final down = Vector3(0, -1, 0);
        // (Further than the flush check's 0.8 mm: flat caps' gills lie
        // along the underside.)
        final tops = [for (final p in run) p + down * 0.0011];
        final rr = [for (final p in run) _rad(p)];
        final bots = [
          for (var i = 0; i < run.length; i++)
            tops[i] +
                down *
                    (gd *
                        math
                            .pow(
                              math.sin(
                                math.pi *
                                    ((rr[i] - r0) / (r1 - r0)).clamp(0.0, 1.0),
                              ),
                              0.7,
                            )
                            .toDouble()),
        ];
        final ul = MushAtlas.gill;
        for (var i = 0; i + 1 < run.length; i++) {
          final t0 = (rr[i] - r0) / (r1 - r0),
              t1 = (rr[i + 1] - r0) / (r1 - r0);
          for (final side in [1.0, -1.0]) {
            final q = [
              tops[i] + e * (w * side),
              tops[i + 1] + e * (w * side),
              bots[i + 1],
              bots[i],
            ];
            final uv = [ul.at(t0, 0), ul.at(t1, 0), ul.at(t1, 1), ul.at(t0, 1)];
            final inside =
                (tops[i] + tops[i + 1] + bots[i] + bots[i + 1]) / 4.0;
            final placed = [for (final x in q) turnCap(x)];
            final pIn = turnCap(inside);
            rec.poly('gills', 'cap', placed, uv, pIn);
          }
        }
        hangs.addAll(bots);
      }
    }

    // Teeth: little spines straight down from the underside's points.
    if (plan.under == 'teeth' && !morel && !one.least) {
      final bt = math.max(0.0004, 0.035 * cr);
      for (var i = stemPts.length + 2; i < iLip; i++) {
        for (var k = 0; k < sides; k++) {
          if (thin && (k + i).isOdd) continue;
          final u = local[i][k];
          final rr = math.sqrt(u.x * u.x + u.z * u.z);
          final tl = cr * (0.1 + 0.08 * _h(k, i, one.seed));
          if (rr > 0.86 * lipR) continue;
          if (rr - bt < stemMax(u.y - tl - bt, u.y) + _gap * 2) continue;
          final line = underAt(k);
          double yAt(double r) => _onLine(line, r)?.y ?? u.y;

          final a = math.atan2(u.x, u.z);
          final corners = [
            for (var c = 0; c < 3; c++)
              () {
                final th = a + c * 2 * math.pi / 3;
                final q = u + Vector3(math.sin(th), 0, math.cos(th)) * bt;
                final r = math.sqrt(q.x * q.x + q.z * q.z);
                // (Under the facet there, whichever way it slopes.)
                final y = math.min(yAt(r), u.y) - 2 * _gap - bt * 0.2;
                return Vector3(q.x, y, q.z);
              }(),
          ];
          final tip = Vector3(
            u.x,
            corners.map((c) => c.y).reduce(math.min) - tl,
            u.z,
          );
          final mid = (corners[0] + corners[1] + corners[2] + tip) / 4.0;
          final tx = MushAtlas.spine;
          for (var c = 0; c < 3; c++) {
            final q = [corners[c], corners[(c + 1) % 3], tip];
            rec.poly(
              'gills',
              'cap',
              [for (final x in q) turnCap(x)],
              [tx.at(0, 0.05), tx.at(1, 0.05), tx.at(0.5, 0.97)],
              turnCap(mid),
            );
          }
          hangs.add(tip);
        }
      }
    }

    // What hangs lowest at a radius (the underside, gills, teeth).
    double lowest(double rMax) {
      var y = hs + 10;
      for (final p in hangs) {
        if (math.sqrt(p.x * p.x + p.z * p.z) <= rMax + 2 * _gap) {
          y = math.min(y, p.y);
        }
      }
      return y;
    }

    // A ring or skirt round the stem, under what hangs from the cap.
    if (plan.ring != 'none') {
      final skirt = plan.ring == 'skirt';
      final ro = math.min(rs * (skirt ? 2.7 : 2.3), 0.75 * lipR);
      final th = math.max(0.0012, 0.06 * cr);
      final len = skirt ? 0.22 * hs : th;
      var yt = math.min(0.82 * hs, lowest(ro) - 3 * _gap);
      yt = math.max(yt, len + 0.25 * hs);
      var ri = stemMax(yt - len - th, yt) + _gap * 1.5;
      final pts = one.low
          ? [
              _P(ri, yt, _Reg.ring, 0),
              _P(ro, yt - len, _Reg.ring, 1),
              _P(ri, yt - math.max(th * 1.3, len * 0.6), _Reg.ring, 0.2),
            ]
          : skirt
          ? [
              _P(ri, yt, _Reg.ring, 0),
              _P(ri + 0.45 * (ro - ri), yt - 0.4 * len, _Reg.ring, 0.4),
              _P(ro, yt - len, _Reg.ring, 1),
              _P(ro - th * 0.8, yt - len + th * 0.2, _Reg.ring, 1),
              _P(
                ri + 0.45 * (ro - ri) - th * 0.7,
                yt - 0.4 * len - th * 0.2,
                _Reg.ring,
                0.5,
              ),
              _P(ri, yt - th * 1.3, _Reg.ring, 0.1),
            ]
          : [
              _P(ri, yt, _Reg.ring, 0),
              _P(ro, yt - 0.3 * th, _Reg.ring, 0.5),
              _P(ro * 0.97, yt - th, _Reg.ring, 1),
              _P(ri, yt - 0.85 * th, _Reg.ring, 0.2),
            ];
      // (Never into the stem as it widens below.)
      var push = 0.0;
      for (final o in pts) {
        push = math.max(push, stemMax(o.y - th, o.y) + _gap * 1.5 - o.r);
      }
      final ring = [for (final o in pts) _P(o.r + push, o.y, o.reg, o.s)];
      ri += push;
      _revolve(
        rec,
        'ring',
        'stem',
        ring,
        sides,
        wob: (o, k, a) => skirt && o.y < yt - 0.5 * len
            ? (1 + 0.06 * (_h(k, 9, one.seed) - 0.5), 0.0)
            : (1.0, 0.0),
        xf: (p, o) => bend(p),
        uv: turnUv,
      );
    }

    // A cup round the stem's foot.
    if (plan.stem == 'volva') {
      final hv = math.min(0.28 * hs, 0.7 * cr);
      final ri = stemMax(0, hv) + _gap * 1.5;
      final ro = ri + math.max(0.0025, 0.16 * cr);
      final cup = [
        _P(ri, 0, _Reg.ring, 1),
        _P(ro * 0.92, 0, _Reg.ring, 1),
        if (!one.low) _P(ro, 0.4 * hv, _Reg.ring, 0.6),
        _P(ro * 0.96, hv, _Reg.ring, 0),
        if (!one.low) _P(ri + 0.35 * (ro - ri), hv * 0.97, _Reg.ring, 0),
      ];
      _revolve(
        rec,
        'ring',
        'stem',
        cup,
        sides,
        wob: (o, k, a) => o.y > 0.9 * hv
            ? (
                1 + 0.04 * (_h(k, 4, one.seed) - 0.5),
                -0.25 * hv * _h(k, 5, one.seed),
              )
            : (1.0, 0.0),
        xf: (p, o) => bend(p),
        uv: turnUv,
      );
    }

    // A lace veil from under the rim to near the ground.
    if (plan.veil == 'net') {
      final rt = 0.9 * lipR;
      var yt = lowest(rt + 0.01 * cr) - 2 * _gap;
      // (Just under the cap at that radius: what hangs further in is
      // inside it.)
      var below = hs + 10.0;
      for (final p in hangs) {
        final rr = math.sqrt(p.x * p.x + p.z * p.z);
        if (rr >= rt - 0.02 * cr) below = math.min(below, p.y);
      }
      yt = math.min(yt, below - 2 * _gap);
      final rb = 1.12 * cr * (morel ? 1.25 : 1);
      final tv = math.max(0.0006, 0.02 * cr);
      var yb = 0.12 * hs + 0.003;
      List<_P> veilAt(double yb) {
        final inner = [
          for (final t
              in one.least
                  ? const [0.0, 1.0]
                  : one.low
                  ? const [0.0, 0.5, 1.0]
                  : const [0.0, 0.3, 0.62, 1.0])
            _P(
              rt + (rb - rt) * math.pow(t, 0.6),
              yt + (yb - yt) * t,
              _Reg.veil,
              t,
            ),
        ];
        return [
          ...inner,
          for (final o in inner.reversed) _P(o.r + tv, o.y, _Reg.veil, o.s),
        ];
      }

      // (Lifted off the ground however the cap leans.)
      for (var tries = 0; tries < 8; tries++) {
        final low = math.min(
          turnCap(_at(rb + tv, math.pi / 2, yb)).y,
          turnCap(_at(rb + tv, -math.pi / 2, yb)).y,
        );
        if (low >= 0.003) break;
        yb += 0.003 - low + 0.0005;
      }
      if (yb < yt - 0.1 * hs) {
        _revolve(
          rec,
          'veil',
          'veil',
          veilAt(yb),
          sides,
          xf: (p, o) => turnCap(p),
          uv: turnUv,
        );
      }
    }

    // Ink drips hanging off the rim.
    if (plan.drips == 'ink') {
      // (Fewer drips as the detail drops.)
      final n = one.low
          ? 1
          : sides >= 12
          ? 6
          : sides >= 9
          ? 4
          : sides >= 7
          ? 3
          : 2;
      for (final k in {for (var j = 0; j < n; j++) (j * sides / n).round()}) {
        final rim = local[iRim][k], lp = local[iLip][k];
        final a = 2 * math.pi * k / sides;
        final rr = 0.965 * math.sqrt(rim.x * rim.x + rim.z * rim.z);
        final y0 = math.min(rim.y, lp.y) - _gap * 2;
        final c = _at(rr, a, y0);
        var len = cr * (0.18 + 0.32 * _h(k, 7, one.seed));
        final wd = math.max(0.0007, 0.05 * cr);
        // (Never down to the ground, however the cap leans.)
        for (var tries = 0; tries < 6; tries++) {
          if (turnCap(c - Vector3(0, len + wd * 2.2, 0)).y > 0.003) break;
          len *= 0.6;
        }
        _drip(c, len, wd, a);
      }
    }

    // The cap's top as facets, for drops and eyes: which bulge out.
    final topRings = [for (var i = iRim; i < outline.length; i++) local[i]];
    final allLocal = [for (final r in local) ...r.sublist(0, sides)];
    final used = <int>{};

    // Eyes on the front of the cap.
    if (plan.eyes != 'none') {
      final two = plan.eyes == 'two';
      final want = two ? [one.eyeAt + 0.42, one.eyeAt - 0.42] : [one.eyeAt];
      final placedEyes = <(Vector3, double)>[];
      for (final ang in want) {
        final flatTop = const {'flat', 'umbrella', 'wavy'}.contains(form);
        final f = _bestFacet(
          topRings,
          sides,
          ang,
          form == 'cone' ? 0.22 : (flatTop ? 0.06 : 0.28),
        );
        if (f == null) continue;
        final (fi, fk, c, n) = f;
        var re =
            cr * (two ? 0.25 : 0.34) * (morel ? 0.7 : 1) * (flatTop ? 0.7 : 1);
        final re0 = re;
        final front = Vector3(math.sin(ang), 0, math.cos(ang));
        var centre = c + n * (re + _gap);
        // (Smaller, or further out, until it is clear of everything.)
        for (var tries = 0; tries < 30; tries++) {
          var clear = true;
          for (final v in allLocal) {
            if ((v - centre).length < re + _gap) {
              clear = false;
              break;
            }
          }
          for (final (o, orr) in placedEyes) {
            if ((o - centre).length < re + orr + _gap) clear = false;
          }
          if (clear) break;
          // (Smaller down to half, then further out.)
          if (re > 0.5 * re0) re *= 0.95;
          centre =
              c + n * (re + _gap + (re > 0.5 * re0 ? 0 : 0.04 * re0 * tries));
        }
        placedEyes.add((centre, re));
        used.addAll([
          for (var di = -1; di <= 1; di++)
            for (var dk = -1; dk <= 1; dk++)
              (fi + di) * 1000 + (fk + dk) % sides,
        ]);
        final gaze = (n * 0.12 + front * 0.88 + Vector3(0, -0.06, 0))
            .normalized();
        _eye(centre, re, gaze);
      }
    }

    // Red drops beaded on the top.
    if (plan.drips == 'bleeding') {
      final r = math.Random(one.seed + 3);
      final cands = <(int, int)>[];
      for (var i = 0; i + 1 < topRings.length - 1; i++) {
        for (var k = 0; k < sides; k++) {
          cands.add((i, k));
        }
      }
      cands.shuffle(r);
      final want = one.least ? 1 : (one.low ? 2 : (thin ? 6 : 12));
      var made = 0;
      for (final (i, k) in cands) {
        if (made >= want) break;
        if (used.contains(i * 1000 + k)) continue;
        final f = _facet(topRings, sides, i, k);
        if (f == null) continue;
        final (c, n, inR) = f;
        final rd = 0.8 * inR;
        if (rd < 0.0006) continue;
        _drop(c + n * (_gap + 0.0001), n, rd);
        made++;
        for (var di = -1; di <= 1; di++) {
          for (var dk = -1; dk <= 1; dk++) {
            used.add((i + di) * 1000 + (k + dk) % sides);
          }
        }
      }
    }

    hold = bend(Vector3(0, 0.5 * hs, 0));
    holdR = rs;
    capDia = 2 * cr;
  }

  /// The facet of the top nearest angle [ang] at about [s] of the way
  /// from the rim to the apex that bulges out: (ring, step, centre,
  /// outward normal).
  (int, int, Vector3, Vector3)? _bestFacet(
    List<List<Vector3>> rings,
    int sides,
    double ang,
    double s,
  ) {
    final n = rings.length - 1;
    final want = (s * (n - 1)).round().clamp(0, n - 2);
    (int, int, Vector3, Vector3)? best;
    var bestScore = double.infinity;
    for (var i = 0; i < n - 1; i++) {
      for (var k = 0; k < sides; k++) {
        final f = _facet(rings, sides, i, k);
        if (f == null) continue;
        final am = 2 * math.pi * (k + 0.5) / sides;
        var da = (am - ang) % (2 * math.pi);
        if (da > math.pi) da -= 2 * math.pi;
        final score = da.abs() * 3 + (i - want).abs() * 0.6;
        if (score < bestScore) {
          bestScore = score;
          best = (i, k, f.$1, f.$2);
        }
      }
    }
    return best;
  }

  /// The facet between [rings] i and i + 1 at step k, if it bulges out
  /// (its neighbours all behind its plane): its centre (set out past any
  /// corner above it), outward normal and the room inside it.
  (Vector3, Vector3, double)? _facet(
    List<List<Vector3>> rings,
    int sides,
    int i,
    int k,
  ) {
    if (i + 1 >= rings.length) return null;
    final q = [
      rings[i][k],
      rings[i][k + 1],
      rings[i + 1][k + 1],
      rings[i + 1][k],
    ];
    var n = _newell(q);
    if (n.length < 1e-14) return null;
    n = n.normalized();
    final c = q.fold(Vector3.zero(), (a, b) => a + b) / 4.0;
    // (Outward: away from the stem's axis at that height.)
    final ax = Vector3(0, c.y - 0.01, 0);
    if (n.dot(c - ax) < 0) n = -n;
    var above = 0.0;
    for (final v in q) {
      above = math.max(above, (v - c).dot(n));
    }
    for (var di = -1; di <= 2; di++) {
      final ii = i + di;
      if (ii < 0 || ii >= rings.length) continue;
      for (var dk = -1; dk <= 2; dk++) {
        final v = rings[ii][(k + dk) % sides];
        if ((v - c).dot(n) > above + 1e-7) return null;
      }
    }
    var inR = double.infinity;
    for (var e = 0; e < 4; e++) {
      final a = q[e], b = q[(e + 1) % 4];
      final ab = b - a;
      if (ab.length < 1e-9) continue;
      final t = ((c - a).dot(ab) / ab.dot(ab)).clamp(0.0, 1.0);
      inR = math.min(inR, (a + ab * t - c).length);
    }
    return (c + n * above, n, inR);
  }

  /// An eyeball of radius [re] round [c], looking along [gaze].
  void _eye(Vector3 c, double re, Vector3 gaze) {
    final up0 = Vector3(0, 1, 0);
    var up = up0 - gaze * up0.dot(gaze);
    if (up.length < 1e-6) up = Vector3(0, 0, -1);
    up = up.normalized();
    final side = gaze.cross(up).normalized();
    final bands = one.low ? 3 : (sides <= 6 ? 4 : 5);
    final s = one.least ? 4 : (sides <= 6 ? 5 : (thin ? 6 : 8));
    final t = MushAtlas.eye;
    Vector3 dir(int b, int k) {
      final th = math.pi * b / bands;
      final ph = 2 * math.pi * k / s;
      return gaze * math.cos(th) +
          (up * math.cos(ph) + side * math.sin(ph)) * math.sin(th);
    }

    (double, double) uvOf(Vector3 d) => d.dot(gaze) < -0.05
        ? t.at(0.02, 0.02)
        : t.at(0.5 + 0.5 * d.dot(side), 0.5 - 0.5 * d.dot(up));
    for (var b = 0; b < bands; b++) {
      for (var k = 0; k < s; k++) {
        final q = <Vector3>[];
        for (final (bb, kk) in [
          (b, k),
          (b, k + 1),
          (b + 1, k + 1),
          (b + 1, k),
        ]) {
          final p = c + dir(bb, kk) * re;
          if (q.isEmpty || (q.last - p).length > 1e-9) q.add(p);
        }
        if ((q.first - q.last).length < 1e-9) q.removeLast();
        if (q.length < 3) continue;
        rec.poly(
          'eyes',
          'cap',
          [for (final p in q) turnCap(p)],
          [for (final p in q) uvOf((p - c).normalized())],
          turnCap(c),
        );
      }
    }
  }

  /// A drop of radius [rd] sitting at [c] on a facet facing [n].
  void _drop(Vector3 c, Vector3 n, double rd) {
    final a = (n.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0))
        .cross(n)
        .normalized();
    final b = n.cross(a);
    final s = one.low ? 4 : 6;
    final t = MushAtlas.drop;
    List<Vector3> ringAt(double r, double h) => [
      for (var k = 0; k < s; k++)
        c +
            (a * math.cos(2 * math.pi * k / s) +
                    b * math.sin(2 * math.pi * k / s)) *
                r +
            n * h,
    ];
    final r0 = ringAt(rd, 0), r1 = ringAt(rd * 0.78, rd * 0.55);
    final apex = c + n * (rd * 0.82);
    final inside = c + n * (rd * 0.3);
    for (var k = 0; k < s; k++) {
      final k1 = (k + 1) % s;
      rec.poly(
        'drops',
        'cap',
        [
          for (final p in [r0[k], r0[k1], r1[k1], r1[k]]) turnCap(p),
        ],
        [t.at(0.2, 0.8), t.at(0.8, 0.8), t.at(0.8, 0.4), t.at(0.2, 0.4)],
        turnCap(inside),
      );
      rec.poly(
        'drops',
        'cap',
        [
          for (final p in [r1[k], r1[k1], apex]) turnCap(p),
        ],
        [t.at(0.2, 0.4), t.at(0.8, 0.4), t.at(0.5, 0.05)],
        turnCap(inside),
      );
    }
  }

  /// An ink drip from [c] (just under the rim) [len] down, [wd] wide,
  /// thinning to a neck and a drop at its end.
  void _drip(Vector3 c, double len, double wd, double a) {
    final e = _round(a);
    final o = Vector3(math.sin(a), 0, math.cos(a));
    final t = MushAtlas.drip;
    List<Vector3> sq(Vector3 m, double w) => [
      m + e * w + o * w,
      m - e * w + o * w,
      m - e * w - o * w,
      m + e * w - o * w,
    ];
    final neck = c - Vector3(0, len, 0);
    final rings = [
      sq(c, wd * 0.5),
      sq(c - Vector3(0, len * 0.5, 0), wd * 0.32),
      sq(neck, wd * 0.22),
    ];
    final vs = [0.0, 0.45, 0.7];
    for (var j = 0; j + 1 < rings.length; j++) {
      final inside = c - Vector3(0, len * (j + 0.5) / 2, 0);
      for (var k = 0; k < 4; k++) {
        final k1 = (k + 1) % 4;
        rec.poly(
          'drips',
          'cap',
          [
            for (final p in [
              rings[j][k],
              rings[j][k1],
              rings[j + 1][k1],
              rings[j + 1][k],
            ])
              turnCap(p),
          ],
          [
            t.at(0.2, vs[j]),
            t.at(0.8, vs[j]),
            t.at(0.8, vs[j + 1]),
            t.at(0.2, vs[j + 1]),
          ],
          turnCap(inside),
        );
      }
    }
    // The top, against the rim (kept: the drip is closed).
    rec.poly(
      'drips',
      'cap',
      [for (final p in rings.first) turnCap(p)],
      [for (var k = 0; k < 4; k++) t.at(0.5, 0)],
      turnCap(c - Vector3(0, 0.001, 0)),
    );
    // The drop: a little ball below the neck, touching it at most.
    final br = wd * 1.05;
    final bc = neck - Vector3(0, br * 0.95 + _gap, 0);
    final s = one.low ? 4 : 5, bands = one.low ? 2 : 3;
    Vector3 p(int b, int k) {
      final th = math.pi * b / bands, ph = 2 * math.pi * k / s;
      return bc +
          Vector3(
                math.sin(th) * math.cos(ph),
                math.cos(th),
                math.sin(th) * math.sin(ph),
              ) *
              br;
    }

    for (var b = 0; b < bands; b++) {
      for (var k = 0; k < s; k++) {
        final q = <Vector3>[];
        for (final (bb, kk) in [
          (b, k),
          (b, k + 1),
          (b + 1, k + 1),
          (b + 1, k),
        ]) {
          final v = p(bb, kk);
          if (q.isEmpty || (q.last - v).length > 1e-9) q.add(v);
        }
        if ((q.first - q.last).length < 1e-9) q.removeLast();
        if (q.length < 3) continue;
        rec.poly(
          'drips',
          'cap',
          [for (final v in q) turnCap(v)],
          [for (final _ in q) t.at(0.5, 0.9)],
          turnCap(bc),
        );
      }
    }
  }

  // ---------------------------------------------------------- others

  Vector3 keep(Vector3 p, _P o) => p.clone();

  void _puffball() {
    final r = plan.r0 * one.k * plan.widthK;
    final v = 0.8 * r * plan.heightK.clamp(0.7, 1.4);
    final yc = v + 0.03 * r;
    final top = <_P>[
      _P(0, yc + v, _Reg.top),
      for (final deg
          in thin
              ? const [70.0, 35, 0, -35]
              : const [80.0, 58, 35, 12, -12, -35, -55])
        _P(
          r * math.cos(deg * math.pi / 180),
          yc + v * math.sin(deg * math.pi / 180),
          _Reg.top,
        ),
    ];
    _along(top);
    final low = top.last;
    final base = [
      _P(low.r, low.y, _Reg.stem, 0),
      _P(0.5 * r, 0.05 * r, _Reg.stem, 0.6),
      _P(0.26 * r, 0, _Reg.stem, 1),
      _P(0, 0, _Reg.stem, 1),
    ];
    final outline = [...base, ...top.reversed];
    final (local, _) = _revolve(
      rec,
      'cap',
      'cap',
      outline,
      sides,
      xf: keep,
      uv: turnUv,
    );
    // (From low on the ball up to its apex, as a cap's from its rim.)
    final rings = [for (var i = base.length; i < outline.length; i++) local[i]];
    final allLocal = [for (final r in local) ...r.sublist(0, sides)];
    final used = <int>{};
    lean = 0;
    alpha = 0;
    hs = 1;
    if (plan.eyes != 'none') {
      final two = plan.eyes == 'two';
      for (final ang
          in two ? [one.eyeAt + 0.4, one.eyeAt - 0.4] : [one.eyeAt]) {
        final f = _bestFacet(rings, sides, ang, 0.45);
        if (f == null) continue;
        final (fi, fk, c, n) = f;
        var re = r * (two ? 0.16 : 0.22);
        var centre = c + n * (re + _gap);
        for (var tries = 0; tries < 30; tries++) {
          if (allLocal.every((q) => (q - centre).length >= re + _gap)) break;
          re *= 0.92;
          centre = c + n * (re + _gap);
        }
        used.addAll([
          for (var di = -1; di <= 1; di++)
            for (var dk = -1; dk <= 1; dk++)
              (fi + di) * 1000 + (fk + dk) % sides,
        ]);
        _eye(
          centre,
          re,
          (n * 0.35 + Vector3(math.sin(ang), 0, math.cos(ang)) * 0.65)
              .normalized(),
        );
      }
    }
    if (plan.drips == 'bleeding') {
      final rnd = math.Random(one.seed + 3);
      final cands = [
        for (var i = 0; i + 1 < rings.length; i++)
          for (var k = 0; k < sides; k++) (i, k),
      ]..shuffle(rnd);
      var made = 0;
      for (final (i, k) in cands) {
        if (made >= (thin ? 4 : 8)) break;
        if (used.contains(i * 1000 + k)) continue;
        // (Only on the upper half: drops sit, they do not hang.)
        final f = _facet(rings, sides, i, k);
        if (f == null || f.$2.y < 0.3) continue;
        _drop(f.$1 + f.$2 * (_gap + 0.0001), f.$2, 0.55 * f.$3);
        made++;
        for (var di = -1; di <= 1; di++) {
          for (var dk = -1; dk <= 1; dk++) {
            used.add((i + di) * 1000 + (k + dk) % sides);
          }
        }
      }
    }
    hold = Vector3(0, yc, 0);
    holdR = r;
    capDia = 2 * r;
  }

  void _cup() {
    final r = plan.r0 * one.k * plan.widthK;
    final h = r * plan.heightK.clamp(0.6, 1.6);
    final wall = math.max(0.0012, 0.07 * r);
    final outer = <_P>[
      _P(0, 0, _Reg.stem, 1),
      _P(0.13 * r, 0, _Reg.stem, 1),
      _P(0.13 * r, 0.16 * h, _Reg.stem, 0),
      _P(0.13 * r, 0.16 * h, _Reg.top, 0),
      _P(0.5 * r, 0.3 * h, _Reg.top),
      _P(0.85 * r, 0.62 * h, _Reg.top),
      _P(r, 0.95 * h, _Reg.top),
    ];
    _along(outer.sublist(3));
    final inner = <_P>[
      _P(r - wall * 0.9, 0.97 * h, _Reg.star),
      _P(0.85 * r - wall, 0.66 * h, _Reg.star),
      _P(0.48 * r - wall * 0.5, 0.36 * h + wall, _Reg.star),
      _P(0, 0.3 * h + wall, _Reg.star),
    ];
    _along(inner.reversed.toList());
    final ragged = plan.surface == 'frosted';
    _revolve(
      rec,
      'cap',
      'cap',
      [...outer, ...inner],
      sides,
      wob: (o, k, a) {
        if (o.y < 0.9 * h) return (1.0, 0.0);
        final w = ragged ? 0.05 : 0.025;
        return (
          1 + w * (_h(k, 2, one.seed) - 0.5) * 2,
          -0.09 * h * (0.5 + 0.5 * math.sin(5 * a + one.seed % 5)),
        );
      },
      xf: keep,
      uv: turnUv,
    );
    hold = Vector3(0, 0.5 * h, 0);
    holdR = r;
    capDia = 2 * r;
  }

  void _shelf() {
    final r = plan.r0 * one.k * plan.widthK;
    final t0 = 0.3 * r * plan.heightK.clamp(0.6, 1.6);
    var y = 0.0;
    final sizes = const [1.0, 0.8, 0.62];
    for (var j = 0; j < 3; j++) {
      final rr = r * sizes[j], t = t0 * sizes[j];
      final pts = [
        _P(0, 0, _Reg.under, 0),
        _P(0.5 * rr, 0.06 * t, _Reg.under),
        _P(0.9 * rr, 0.22 * t, _Reg.under),
        _P(rr, 0.32 * t, _Reg.under, 1),
        _P(rr, 0.32 * t, _Reg.top, 1),
        _P(0.98 * rr, 0.5 * t, _Reg.top),
        _P(0.82 * rr, 0.72 * t, _Reg.top),
        _P(0.45 * rr, 0.94 * t, _Reg.top),
        _P(0, t, _Reg.top, 0),
      ];
      _along(pts.sublist(0, 4));
      final topPts = pts.sublist(4).reversed.toList();
      _along(topPts);
      for (final o in pts.sublist(4)) {
        o.s = o.r / rr;
      }
      final x0 = (j == 1 ? 0.22 : (j == 2 ? -0.16 : 0.0)) * r;
      final y0 = y;
      final seed = one.seed + j * 7;
      _revolve(
        rec,
        'cap',
        'fan$j',
        pts,
        sides,
        a0: -math.pi / 2,
        span: math.pi,
        wob: (o, k, a) {
          final w = (o.r / rr).clamp(0.0, 1.0);
          return (
            1 +
                0.07 * w * w * math.sin(5 * a + seed) +
                0.03 * w * (_h(k, 1, seed) - 0.5),
            0.05 * t * w * w * math.sin(7 * a + seed * 0.3),
          );
        },
        xf: (p, o) => p + Vector3(x0, y0, 0),
        uv: turnUv,
      );
      y += t + 0.1 * t + _gap * 4;
    }
    hold = Vector3(0, y * 0.4, 0.3 * r);
    holdR = r * 0.5;
    capDia = 2 * r;
  }

  void _coral() {
    final r = plan.r0 * one.k * plan.widthK;
    final hk = plan.heightK.clamp(0.6, 1.8);
    final rnd = math.Random(one.seed);
    final trunks = thin ? 3 : 4;
    final tex = MushAtlas.body;
    final ht = 2.2 * r * hk;
    void segment(List<Vector3> a, List<Vector3> b, double v0, double v1) {
      final inside =
          (a.fold(Vector3.zero(), (x, y) => x + y) / a.length.toDouble() +
              b.fold(Vector3.zero(), (x, y) => x + y) / b.length.toDouble()) /
          2.0;
      for (var k = 0; k < a.length; k++) {
        final k1 = (k + 1) % a.length;
        rec.poly(
          'cap',
          'cap',
          [a[k], a[k1], b[k1], b[k]],
          [
            tex.at(k / a.length, 1 - v0),
            tex.at((k + 1) / a.length, 1 - v0),
            tex.at((k + 1) / a.length, 1 - v1),
            tex.at(k / a.length, 1 - v1),
          ],
          inside,
        );
      }
    }

    Vector3 centreOf(List<Vector3> ring) =>
        ring.fold(Vector3.zero(), (x, y) => x + y) / ring.length.toDouble();

    // A branch from [base] (a ring) along [dir], then forks or a tip.
    void branch(
      List<Vector3> base,
      Vector3 dir,
      double len,
      double v0,
      int level,
    ) {
      final c0 = centreOf(base);
      final c1 = c0 + dir * len;
      final shrink = level == 0 ? 0.8 : 0.82;
      final end = [for (final p in base) c1 + (p - c0) * shrink];
      final v1 = v0 + len / ht;
      segment(base, end, v0, v1);
      if (end.length <= 3 || level >= 2) {
        // A rounded tip.
        final tip = c1 + dir * (len * 0.35);
        final inside = (c1 + tip) / 2.0;
        for (var k = 0; k < end.length; k++) {
          final k1 = (k + 1) % end.length;
          rec.poly(
            'cap',
            'cap',
            [end[k], end[k1], tip],
            [
              tex.at(k / end.length, 1 - v1),
              tex.at((k + 1) / end.length, 1 - v1),
              tex.at((k + 0.5) / end.length, 0.02),
            ],
            inside,
          );
        }
        return;
      }
      // Split the end ring in two along a chord: the halves are the
      // children's feet, so they share the chord and nothing else.
      final n = end.length;
      final half = n ~/ 2;
      final a = [for (var i = 0; i <= half; i++) end[i]];
      final b = [for (var i = half; i <= n; i++) end[i % n]];
      for (final (child, sign) in [(a, 1.0), (b, -1.0)]) {
        final cc = centreOf(child);
        var away = cc - c1;
        away = away.length < 1e-9 ? Vector3(sign, 0, 0) : away.normalized();
        final nd = (dir + away * (0.55 + 0.25 * rnd.nextDouble())).normalized();
        branch(child, nd, len * (0.7 + 0.15 * rnd.nextDouble()), v1, level + 1);
      }
    }

    for (var j = 0; j < trunks; j++) {
      final th = 2 * math.pi * j / trunks + rnd.nextDouble() * 0.4;
      final out = Vector3(math.sin(th), 0, math.cos(th));
      final foot = out * (0.32 * r);
      final w = 0.17 * r;
      final sidesT = thin ? 4 : 6;
      final base = [
        for (var k = 0; k < sidesT; k++)
          foot +
              Vector3(
                    math.sin(th + math.pi / 2 + 2 * math.pi * k / sidesT),
                    0,
                    math.cos(th + math.pi / 2 + 2 * math.pi * k / sidesT),
                  ) *
                  w,
      ];
      // (A trunk's flat foot on the ground.)
      rec.poly('cap', 'cap', base, [
        for (var k = 0; k < sidesT; k++) tex.at(k / sidesT, 1),
      ], foot + Vector3(0, 0.01, 0));
      final dir = (Vector3(0, 1, 0) + out * 0.45).normalized();
      branch(base, dir, 0.85 * r * hk, 0, 0);
    }
    hold = Vector3(0, 0.6 * r * hk, 0);
    holdR = r * 0.4;
    capDia = 2 * r;
  }

  void _shaggy() {
    final r = plan.r0 * one.k * plan.widthK;
    final spine = 0.42 * r * plan.heightK.clamp(0.6, 1.6);
    final stubH = spine + 0.06 * r;
    final v = 0.78 * r;
    final yc = stubH + 0.02 * r + v * 0.92;
    final bodyPts = <_P>[
      _P(0, yc + v, _Reg.top, 0),
      for (final deg
          in thin
              ? const [55.0, 15, -25, -60]
              : const [65.0, 35, 8, -20, -45, -66])
        _P(
          r * math.cos(deg * math.pi / 180),
          yc + v * math.sin(deg * math.pi / 180),
          _Reg.top,
        ),
      _P(0.3 * r, yc - v * 0.92, _Reg.top, 1),
    ];
    _along(bodyPts);
    final stub = [
      _P(0.3 * r, yc - v * 0.92, _Reg.stem, 0),
      _P(0.26 * r, stubH * 0.5, _Reg.stem, 0.5),
      _P(0.3 * r, 0, _Reg.stem, 1),
      _P(0, 0, _Reg.stem, 1),
    ];
    final outline = [...stub, ...bodyPts.reversed];
    final (local, _) = _revolve(
      rec,
      'cap',
      'cap',
      outline,
      sides,
      xf: keep,
      uv: turnUv,
    );
    final tx = MushAtlas.spine;
    // Spines straight down from the lower half's points.
    for (var i = stub.length; i < outline.length; i++) {
      final o = outline[i];
      if (o.y > yc + 0.15 * v || o.r < 0.4 * r) continue;
      for (var k = 0; k < sides; k++) {
        final u = local[i][k];
        final rr = math.sqrt(u.x * u.x + u.z * u.z);
        final bt = 0.06 * r;
        if (rr - bt < 0.3 * r + 2 * _gap) continue;
        final tl = math.min(
          spine * (0.75 + 0.35 * _h(k, i, one.seed)),
          u.y - 0.004,
        );
        // (The foot on the tangent plane there, a hair out.)
        final a = math.atan2(u.x, u.z);
        final nOut = Vector3(
          math.sin(a) * (o.r),
          (o.y - yc) * r / v,
          math.cos(a) * o.r,
        ).normalized();
        final e = _round(a);
        final f = nOut.cross(e).normalized();
        final corners = [
          for (var c = 0; c < 3; c++)
            u +
                nOut * (_gap * 2) +
                (e * math.cos(2 * math.pi * c / 3) +
                        f * math.sin(2 * math.pi * c / 3)) *
                    bt,
        ];
        final low = corners.map((c) => c.y).reduce(math.min);
        final tip = Vector3(u.x, low - tl, u.z) + nOut * (0.15 * tl);
        if (tip.y < 0.003) continue;
        final mid = (corners[0] + corners[1] + corners[2] + tip) / 4.0;
        for (var c = 0; c < 3; c++) {
          rec.poly(
            'gills',
            'cap',
            [corners[c], corners[(c + 1) % 3], tip],
            [tx.at(0, 0.05), tx.at(1, 0.05), tx.at(0.5, 0.97)],
            mid,
          );
        }
      }
    }
    hold = Vector3(0, yc, 0);
    holdR = r;
    capDia = 2 * r;
  }

  void _jelly() {
    final r = plan.r0 * one.k * plan.widthK;
    final h = 0.95 * r * plan.heightK.clamp(0.6, 1.6);
    final pts = <_P>[
      _P(0, 0, _Reg.top, 1),
      _P(0.55 * r, 0, _Reg.top, 1),
      _P(0.88 * r, 0.22 * h, _Reg.top),
      _P(r, 0.52 * h, _Reg.top),
      if (!thin) _P(0.86 * r, 0.8 * h, _Reg.top),
      _P(0.5 * r, 0.97 * h, _Reg.top),
      _P(0, h, _Reg.top, 0),
    ];
    _along(pts.sublist(1).reversed.toList());
    final seed = one.seed;
    _revolve(
      rec,
      'cap',
      'cap',
      pts,
      sides,
      wob: (o, k, a) {
        if (o.r < 1e-9 || o.y <= 0) return (1.0, 0.0);
        final t = o.y / h;
        return (
          1 +
              0.2 * math.sin(5 * a + 5 * t + seed % 5) +
              0.06 * (_h(k, (t * 9).round(), seed) - 0.5),
          0.12 * h * math.sin(4 * a + seed % 3) * t,
        );
      },
      xf: keep,
      uv: turnUv,
    );
    hold = Vector3(0, h * 0.5, 0);
    holdR = r;
    capDia = 2 * r;
  }

  void _earthstar() {
    final r = plan.r0 * one.k * plan.widthK;
    final rays = sides >= 10 ? 8 : (sides >= 7 ? 6 : 5);
    final t = 0.06 * r;
    final star = <_P>[
      _P(0, 0.2 * r, _Reg.stem, 0),
      _P(0.3 * r, 0.17 * r, _Reg.stem),
      _P(0.62 * r, 0.09 * r, _Reg.stem),
      _P(r, 0, _Reg.stem, 1),
      _P(r, 0, _Reg.star, 1),
      _P(0.98 * r, t * 0.6, _Reg.star),
      _P(0.6 * r, 0.09 * r + t, _Reg.star),
      _P(0.3 * r, 0.17 * r + t, _Reg.star),
      _P(0, 0.2 * r + t, _Reg.star, 0),
    ];
    _along(star.sublist(0, 4));
    final topS = star.sublist(4).reversed.toList();
    _along(topS);
    _revolve(
      rec,
      'cap',
      'star',
      star,
      rays * 2,
      wob: (o, k, a) {
        final w = ((o.r / r - 0.25) / 0.75).clamp(0.0, 1.0);
        if (k.isEven) return (1.0, 0.0);
        // (Between the rays: in, and a little up.)
        return (1 - 0.55 * w, 0.05 * r * w);
      },
      xf: keep,
      uv: turnUv,
    );
    // The ball on its middle.
    final br = (0.36 * r * plan.heightK.clamp(0.7, 1.4)).toDouble();
    final yb = 0.2 * r + t + _gap + br * 0.9;
    final ball = <_P>[
      _P(0, yb + br * 1.12, _Reg.top, 0),
      _P(0.1 * br, yb + br * 1.0, _Reg.top),
      for (final deg in const [55.0, 20, -20, -55])
        _P(
          br * math.cos(deg * math.pi / 180),
          yb + 0.9 * br * math.sin(deg * math.pi / 180),
          _Reg.top,
        ),
      _P(0.3 * br, yb - 0.88 * br, _Reg.top, 1),
      _P(0, yb - 0.9 * br, _Reg.top, 1),
    ];
    _along(ball);
    _revolve(
      rec,
      'cap',
      'cap',
      ball.reversed.toList(),
      math.max(6, math.min(9, sides)),
      xf: keep,
      uv: turnUv,
    );
    hold = Vector3(0, yb, 0);
    holdR = br;
    capDia = 2 * r;
  }

  void _fingers() {
    final w = plan.r0 * one.k * plan.widthK;
    final len = 3.2 * plan.r0 * one.k * plan.heightK;
    final rnd = math.Random(one.seed);
    final n = thin ? 4 : 5;
    final clubSides = thin ? 6 : 7;
    final ring = 0.55 * w;
    for (var j = 0; j < n; j++) {
      final centre = j == 0;
      final th = centre
          ? 0.0
          : 2 * math.pi * (j - 1) / (n - 1) + rnd.nextDouble() * 0.5;
      final foot = centre
          ? Vector3.zero()
          : Vector3(math.sin(th), 0, math.cos(th)) * ring;
      final l = len * (centre ? 1.0 : 0.6 + 0.3 * rnd.nextDouble());
      final cw = 0.2 * w;
      final pts = [
        _P(0, 0, _Reg.body, 1),
        _P(cw, 0, _Reg.body, 1),
        _P(cw * 1.05, 0.3 * l, _Reg.body),
        _P(cw * 1.3, 0.72 * l, _Reg.body),
        _P(cw * 1.15, 0.92 * l, _Reg.body),
        _P(cw * 0.55, l * 1.0, _Reg.body),
        _P(0, l * 1.02, _Reg.body, 0),
      ];
      _along(pts.reversed.toList());
      final ln = centre
          ? plan.lean * 0.2 * l
          : (0.25 + 0.75 * plan.lean.abs()) * 0.45 * l;
      final hh = l;
      final out = centre ? 0.0 : th;
      Vector3 bendClub(Vector3 p, _P o) {
        // (Bent outward along a curve, turned to face out.)
        final t = (p.y / hh).clamp(0.0, 1.05);
        final b = math.atan(2 * ln * t / hh);
        final c = math.cos(b), s = math.sin(b);
        final q = Vector3(p.x * c + ln * t * t, p.y - p.x * s, p.z);
        final co = math.cos(out - math.pi / 2),
            so = math.sin(out - math.pi / 2);
        return Vector3(q.x * co + q.z * so, q.y, -q.x * so + q.z * co) + foot;
      }

      _revolve(
        rec,
        'cap',
        'club$j',
        pts,
        clubSides,
        wob: (o, k, a) => (1 + 0.06 * (_h(k, j, one.seed) - 0.5), 0.0),
        xf: bendClub,
        uv: turnUv,
      );
    }
    hold = Vector3(0, len * 0.4, 0);
    holdR = w * 0.6;
    capDia = 2 * w;
  }
}

// ------------------------------------------------------------ the group

/// The room a part of a mushroom takes: a standing cylinder.
class _Room {
  _Room(this.c, this.r, this.y0, this.y1);
  Vector3 c;
  final double r, y0, y1;
}

List<_Room> _rooms(_Rec rec) => [
  for (final pts in rec.groups.values)
    if (pts.isNotEmpty)
      () {
        var x0 = double.infinity, x1 = -double.infinity;
        var z0 = double.infinity, z1 = -double.infinity;
        var y0 = double.infinity, y1 = -double.infinity;
        for (final p in pts) {
          x0 = math.min(x0, p.x);
          x1 = math.max(x1, p.x);
          z0 = math.min(z0, p.z);
          z1 = math.max(z1, p.z);
          y0 = math.min(y0, p.y);
          y1 = math.max(y1, p.y);
        }
        final c = Vector3((x0 + x1) / 2, 0, (z0 + z1) / 2);
        var r = 0.0;
        for (final p in pts) {
          r = math.max(
            r,
            math.sqrt(math.pow(p.x - c.x, 2) + math.pow(p.z - c.z, 2)),
          );
        }
        return _Room(c, r, y0, y1);
      }(),
];

Vector3 _spin(Vector3 p, double phi) {
  final c = math.cos(phi), s = math.sin(phi);
  return Vector3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
}

/// The group's mushrooms built at [sides], each with its turn and place.
List<(_Shroom, double, Vector3)> _group(MushPlan plan, int sides, int lod) {
  final n = plan.count;
  final rnd = math.Random(plan.seed);
  const sizes = {
    1: [1.0],
    2: [1.0, 0.72],
    3: [1.0, 0.74, 0.58],
    5: [1.0, 0.8, 0.66, 0.54, 0.46],
  };
  const angles = {
    1: [0.0],
    2: [1.25],
    3: [1.15, -1.3],
    5: [0.9, -1.0, 2.4, -2.5],
  };
  final out = <(_Shroom, double, Vector3)>[];
  final placed = <_Room>[];
  for (var i = 0; i < n; i++) {
    final main = i == 0;
    final back = plan.capped && plan.lean < 0;
    final theta = main
        ? (back ? -math.pi / 2 : math.pi / 2)
        : angles[n]![i - 1] + (rnd.nextDouble() - 0.5) * 0.35;
    final phi = main ? (back ? math.pi : 0.0) : theta - math.pi / 2;
    final leanAmt = main
        ? plan.lean.abs()
        : math.min(1.0, 0.35 + 0.6 * plan.lean.abs() + 0.2 * rnd.nextDouble());
    final k = sizes[n]![i] * (main ? 1.0 : 0.92 + 0.16 * rnd.nextDouble());
    final one = _One(
      k: k,
      hk: main ? 1.0 : 0.85 + 0.25 * rnd.nextDouble(),
      lean: leanAmt,
      eyeAt: -phi,
      turn: rnd.nextDouble() * 6.28,
      sides: main ? sides : math.max(5, sides - (n >= 5 ? 2 : 1)),
      wedges: (main && lod < 10) || lod < 2,
      seed: plan.seed + i * 977,
      low: lod >= 8,
      least: lod >= 10 || (lod >= 9 && !main),
    );
    final s = _Shroom(plan, one)..build();
    final rooms = _rooms(s.rec);
    for (final r in rooms) {
      r.c = _spin(r.c, phi);
    }
    var pos = Vector3.zero();
    if (!main) {
      final dir = Vector3(math.sin(theta), 0, math.cos(theta));
      var d = 0.0;
      for (var step = 0; step < 400; step++) {
        pos = dir * d;
        var ok = true;
        for (final a in rooms) {
          for (final b in placed) {
            if (a.y1 + _gap * 2 < b.y0 || b.y1 + _gap * 2 < a.y0) continue;
            final dx = a.c.x + pos.x - b.c.x, dz = a.c.z + pos.z - b.c.z;
            if (math.sqrt(dx * dx + dz * dz) < a.r + b.r + _gap * 3) {
              ok = false;
              break;
            }
          }
          if (!ok) break;
        }
        if (ok) break;
        d += math.max(0.0005, plan.r0 * 0.03);
      }
    }
    for (final r in rooms) {
      r.c = r.c + pos;
      placed.add(r);
    }
    out.add((s, phi, pos));
  }
  return out;
}

/// [d] (a mushroom, or a few) as a model.
ItemModel buildMushroom(GameItemDesign d, FacetLook look) {
  final plan = MushPlan(d);
  late List<(_Shroom, double, Vector3)> group;
  var lod = 0;
  const tiers = [14, 12, 10, 9, 8, 7, 6, 5, 5, 5, 5];
  for (; lod < tiers.length; lod++) {
    group = _group(plan, tiers[lod], lod);
    final n = group.fold(0, (a, g) => a + g.$1.rec.count);
    if (n <= mushTriangleBudget) break;
  }
  final parts = Parts();
  final surf = {'veil': Surf.solid, 'drops': Surf.gem};
  for (final (s, phi, pos) in group) {
    for (final t in s.rec.tris) {
      final p = [for (final q in t.p) _spin(q, phi) + pos];
      final n = (p[1] - p[0]).cross(p[2] - p[0]);
      if (n.length < 1e-14) continue;
      final mid = (p[0] + p[1] + p[2]) / 3.0;
      final uv = t.uv;
      parts
          .of(t.piece, surf[t.piece] ?? Surf.solid)
          .face(
            p,
            (q) => uv[p.indexOf(q)],
            inside: mid - n.normalized() * 0.001,
            lamp: s.rec.lamp && t.piece != 'drops',
          );
    }
  }
  final pieces = parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final mid = (lo + hi) / 2;
  final big = math.max(hi.x - lo.x, math.max(hi.y - lo.y, hi.z - lo.z));
  final first = group.first.$1;
  final capTop = Vector3(mid.x, hi.y - big * 0.2, mid.z);
  final shots = shotsOf(
    lo,
    hi,
    lo,
    hi,
    detail: (capTop, big * 0.75),
    end: (Vector3(mid.x, lo.y + (hi.y - lo.y) * 0.35, mid.z), big * 0.9),
  );
  final glowCol = ItemKit.channel('mushGlowColor')!.valueIn(plan.d);
  final info = ItemInfo(
    family: 'mushroom',
    material: 'mushroom',
    glow: plan.glow,
    clarity: 'opaque',
    hold: _spin(first.hold, group.first.$2) + group.first.$3,
    holdRadius: first.holdR,
    bounds: (lo, hi),
    points: {
      'top': Vector3(mid.x, hi.y, mid.z),
      'bottom': Vector3(mid.x, 0, mid.z),
    },
    game: {
      'form': plan.form,
      'underside': plan.capped && plan.form != 'morel' ? plan.under : 'none',
      'stem': plan.capped ? plan.stem : 'none',
      'ring': plan.ring,
      'pattern': plan.surface,
      'drips': plan.drips,
      'veil': plan.veil,
      'eyes': switch (plan.eyes) {
        'one' => 1,
        'two' => 2,
        _ => 0,
      },
      'glow': plan.glow,
      'glowColor': plan.glow
          ? '#${(glowCol & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
          : null,
      'count': group.length,
      'heightMm': ((hi.y - lo.y) * 10000).round() / 10,
      'capMm': (first.capDia * 10000).round() / 10,
    },
  );
  return assemble(
    d: plan.d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintMushroomPage(plan.d, look.textureScale)),
    info: info,
    shots: shots,
  );
}
