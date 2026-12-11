part of 'weapons.dart';

// Shields, in parts: each faces +x, its back at x = 0 on the fore arm,
// which runs down y through (-[_armR], 0, 0). Outlines are given as seen
// from the front: (across, up), "across" to the right as seen (-z). The
// shape builds the plate with its rim and painted face; the boss and the
// extras go on the face where the shape says.

/// The bracer a shield is strapped on by, for [attachWeapon]: how far
/// the fore arm's middle is behind the shield.
const _armR = 0.046;

/// What a shield's back shows: two leather straps for the fore arm, two
/// wooden battens, or nothing.
const _backStyle = WeaponOption.choice('back', 'Back', [
  'Straps',
  'Battens',
  'Flat',
]);

/// How far out behind a shield's back its straps and battens sort (see
/// [_shieldBack]).
const _backPieceLift = 0.2;

/// The back plane of every shield (its dark back is drawn here).
const _backX = 0.004;

/// Whether a bar [w] wide at [across] is within the field at height
/// [up], with a little to spare.
bool _backRoom(_ShieldOn s, double across, double up, double w) {
  final e = s.extent(up);
  return e != null &&
      e.$1 + 0.015 < across - w / 2 &&
      e.$2 - 0.015 > across + w / 2;
}

/// A shield's back, [style] 0 straps, 1 battens, 2 flat: simple cartoon
/// pieces lying on the back plane and standing off it behind, sized to
/// the shield and kept within its field. Built with the back as the
/// surface they are seated on, so they sort behind the shield from the
/// front and in front of its back from behind, and never show through.
void _shieldBack(_Builder b, _ShieldOn s, int style) {
  // (A domed or curved shield is hollow behind: a piece across its back
  // bridges the hollow, lying at the depth of the back where its ends
  // touch it, never sunk into the field.)
  double floor(List<(double, double)> along) {
    var x = double.infinity;
    for (final (a, u) in along) {
      x = math.min(x, s.backAt(a, u).x);
    }
    return x;
  }

  final h = s.top - s.bot;
  if (style == 1) {
    // Two battens down the back, a rivet at each end.
    final w = (0.14 * s.hw).clamp(0.02, 0.035);
    const t = 0.012;
    for (final side in [-1.0, 1.0]) {
      final a = side * 0.42 * s.hw;
      var u0 = s.cy + 0.6 * (s.top - s.cy), u1 = s.cy - 0.6 * (s.cy - s.bot);
      while (u0 > s.cy + 0.1 * h && !_backRoom(s, a, u0, w)) {
        u0 -= 0.01;
      }
      while (u1 < s.cy - 0.1 * h && !_backRoom(s, a, u1, w)) {
        u1 += 0.01;
      }
      if (u0 - u1 < 0.06) continue;
      final x0 = floor([
        for (var i = 0; i <= 8; i++) (a, u1 + (u0 - u1) * i / 8),
      ]);
      Vector3 at(double a, double u, double d) => Vector3(x0 + d, u, -a);
      // (No face against the back: it would lie in the back's own plane.)
      b.prism(
        [(a - w / 2, u1), (a + w / 2, u1), (a + w / 2, u0), (a - w / 2, u0)],
        -t,
        0,
        at,
        _backBatten,
        tone: 0.45,
        capHi: false,
      );
      for (final u in [u0 - 0.025, u1 + 0.025]) {
        b.stud(at(a, u, -t), Vector3(-1, 0, 0), 0.007, _metal);
      }
    }
  } else if (style == 0) {
    // Two straps across for the fore arm, buckled at one end.
    final w = (0.12 * s.hw).clamp(0.022, 0.04);
    const t = 0.008;
    for (final u in [
      s.cy + 0.24 * (s.top - s.cy),
      s.cy - 0.3 * (s.cy - s.bot),
    ]) {
      final e = s.extent(u);
      if (e == null) continue;
      final reach = math.min(math.min(-e.$1, e.$2) - 0.02, 0.6 * s.hw);
      if (reach < 0.04) continue;
      final x0 = floor([
        for (var i = 0; i <= 8; i++) (-reach + 2 * reach * i / 8, u),
      ]);
      Vector3 at(double a, double uu, double d) => Vector3(x0 + d, uu, -a);
      // (One closed box, its long faces cut into slabs so each part of
      // it sorts where it is, with no walls doubled inside it.)
      final inside = Vector3(x0 - t / 2, u, 0);
      final step = Vector3(0, 0, reach * 2 / 3);
      b.piece('prism', () {
        b.faceSlabs(
          [
            at(-reach, u - w / 2, -t),
            at(reach, u - w / 2, -t),
            at(reach, u + w / 2, -t),
            at(-reach, u + w / 2, -t),
          ],
          _backStrap,
          inside: inside,
          tone: 0.45,
          across: step,
        );
        for (final dy in [-w / 2, w / 2]) {
          b.faceSlabs(
            [
              at(-reach, u + dy, 0),
              at(reach, u + dy, 0),
              at(reach, u + dy, -t),
              at(-reach, u + dy, -t),
            ],
            _backStrap,
            inside: inside,
            tone: 0.6,
            across: step,
          );
        }
        for (final z in [-reach, reach]) {
          b.face(
            [
              at(z, u - w / 2, 0),
              at(z, u + w / 2, 0),
              at(z, u + w / 2, -t),
              at(z, u - w / 2, -t),
            ],
            _backStrap,
            inside: inside,
            tone: 0.6,
          );
        }
        // (No face against the back: it would lie in the back's own
        // plane.)
      }, own: true);
      // The buckle: a small metal frame on the band near its end.
      // (Sorted a little further out behind than the band it sits on:
      // the band's long faces sort at their middles, which from a slant
      // come nearer than the buckle's small ones and drew over it.)
      final bz = 0.78 * reach, bw = w / 2 + 0.004;
      b.tagged(
        b.slot,
        lift: (Vector3(-1, 0, 0), _backPieceLift + 0.06),
        () => b.prism(
          [
            (bz - 0.008, u - bw),
            (bz + 0.008, u - bw),
            (bz + 0.008, u + bw),
            (bz - 0.008, u + bw),
          ],
          -0.008,
          0,
          (a, uu, d) => at(a, uu, -t + d),
          _metal,
          tone: 0.35,
          capHi: false,
        ),
      );
    }
  }
}

Vector3 _front(double across, double up, double x) => Vector3(x, up, -across);

/// A circle's outline of radius [r] round (0, [cy]).
List<(double, double)> _circle(double r, double cy, [int n = 20]) => [
  for (var k = 0; k < n; k++)
    (
      r * math.sin((k + 0.5) * 2 * math.pi / n),
      cy + r * math.cos((k + 0.5) * 2 * math.pi / n),
    ),
];

/// [pts] (a closed outline) resampled to [n] points evenly round it.
List<(double, double)> _resample(List<(double, double)> pts, int n) {
  final lens = <double>[0];
  for (var k = 0; k < pts.length; k++) {
    final (ax, ay) = pts[k];
    final (bx, by) = pts[(k + 1) % pts.length];
    lens.add(
      lens.last + math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay)),
    );
  }
  final total = lens.last;
  final out = <(double, double)>[];
  var seg = 0;
  for (var i = 0; i < n; i++) {
    final d = total * i / n;
    while (lens[seg + 1] < d) {
      seg++;
    }
    final t = (d - lens[seg]) / (lens[seg + 1] - lens[seg]);
    final (ax, ay) = pts[seg];
    final (bx, by) = pts[(seg + 1) % pts.length];
    out.add((ax + (bx - ax) * t, ay + (by - ay) * t));
  }
  return out;
}

/// A shield's plate: a raised rim of [rimSlot] round [outline] (star-
/// shaped round [centre]), the painted field inside it, a dark back.
/// [bulge]: how far the face stands out at a point (a dome, a curve
/// round the body). [studs]: rivets round the rim ([studHeight]: how
/// pointed); [deco]: more set on the rim's top. Returns where a point of
/// the face is, for the bosses and bars laid on it, and the rim's inner
/// edge (the field's outline).
(Vector3 Function(double across, double up), List<(double, double)>) _plate(
  _Builder b, {
  required List<(double, double)> outline,
  (double, double) centre = (0, 0),
  int n = 24,
  double rim = 0.9,
  double thick = 0.02,
  double Function(double across, double up)? bulge,
  List<double> rings = const [0.62, 0.3],
  int studs = 0,
  int rimSlot = _metal,
  int? studSlot,
  double studHeight = 0.9,
  void Function(int m, _RimEdge edge)? deco,
  bool resample = true,
  double studMost = _studMost,
  int backRings = 2,
}) {
  final o = resample ? _resample(outline, n) : outline;
  final m = o.length;
  // The rim and rings are the outline drawn in toward a middle; an
  // outline with a notch that the middle cannot see all of would fold
  // over itself (creases), so the rings draw in toward a point that sees
  // all of it.
  final (ca, cu) = _seeingAll(o, centre);
  var a0 = double.infinity, a1 = -double.infinity;
  var u0 = double.infinity, u1 = -double.infinity;
  for (final (a, u) in outline) {
    a0 = math.min(a0, a);
    a1 = math.max(a1, a);
    u0 = math.min(u0, u);
    u1 = math.max(u1, u);
  }
  final ma = (a0 + a1) / 2, mu = (u0 + u1) / 2;
  final ha = (a1 - a0) / 2, hu = (u1 - u0) / 2;
  double h(double a, double u) => bulge == null ? 0 : bulge(a, u);
  Vector3 at(int k, double s, double x) {
    final (oa, ou) = o[k % m];
    final a = ca + (oa - ca) * s, u = cu + (ou - cu) * s;
    return _front(a, u, x + h(a, u));
  }

  (double, double) project(Vector3 p) => ((-p.z - ma) / ha, (p.y - mu) / hu);
  final field = thick - 0.003;
  final steps = <(double, double)>[
    (1, 0.004),
    (1, thick),
    (rim, thick + 0.004),
    (rim, field),
    for (final s in rings) (s, field),
    (0, field),
  ];
  // Which way is out at each edge of the outline (in across, up).
  var area = 0.0;
  for (var k = 0; k < m; k++) {
    final (xa, ya) = o[k];
    final (xb, yb) = o[(k + 1) % m];
    area += xa * yb - xb * ya;
  }
  (double, double) outAt(int k) {
    final (xa, ya) = o[k % m];
    final (xb, yb) = o[(k + 1) % m];
    final dx = xb - xa, dy = yb - ya;
    final l = math.max(1e-9, math.sqrt(dx * dx + dy * dy));
    return area > 0 ? (dy / l, -dx / l) : (-dy / l, dx / l);
  }

  // A point just off edge k of ring s: out (+) or in (-) of it.
  Vector3 off(int k, double s, double x, double by) {
    final p = (at(k, s, x) + at(k + 1, s, x))..scale(0.5);
    final (na, nu) = outAt(k);
    return p + Vector3(0, nu * by, -na * by);
  }

  // The rings the back follows the face's curve in (see below): each
  // where the face stands off the chord from the last one to the middle
  // by more than 5 mm, [backRings] at most (within the PS1 look's count of
  // faces).
  final backAt = <double>[];
  var from = rim;
  for (final r in rings) {
    if (r >= from || backAt.length >= backRings) continue;
    var off = 0.0;
    for (var k = 0; k < m; k++) {
      final x0 = at(k, from, 0).x, x1 = at(k, 0, 0).x;
      final chord = x1 + (x0 - x1) * r / from;
      off = math.max(off, (at(k, r, 0).x - chord).abs());
    }
    if (off > 0.005) {
      backAt.add(r);
      from = r;
    }
  }
  for (var k = 0; k < m; k++) {
    for (var j = 0; j + 1 < steps.length; j++) {
      final (s0, x0) = steps[j];
      final (s1, x1) = steps[j + 1];
      final quad = [
        at(k, s0, x0),
        at(k + 1, s0, x0),
        at(k + 1, s1, x1),
        at(k, s1, x1),
      ];
      final c = (quad[0] + quad[1] + quad[2] + quad[3])..scale(0.25);
      // (The outer side looks out of the outline and the rim's inner wall
      // in toward the field, whatever the outline's shape.)
      final inside = switch (j) {
        0 => off(k, 1, thick / 2, -0.01),
        2 => off(k, rim, field, 0.01),
        _ => c - Vector3(0.1, 0, 0),
      };
      b.tagged(
        j < 3 ? WeaponSlot.rim : WeaponSlot.face,
        // (The rim stands above the field: from the front it sorts in
        // front of it, from behind behind the back. Its outer wall is
        // the shield's edge: it sorts out along its own way, so seen
        // edge on from behind it still covers the field.)
        lift: j == 0
            ? (null, 0.012)
            : j < 3
            ? (Vector3(1, 0, 0), 0.012)
            : null,
        () => b.face(
          quad,
          j < 3 ? rimSlot : _main,
          inside: inside,
          tone: switch (j) {
            0 => 0.75,
            1 => 0.3,
            2 => 0.6,
            _ => 0.5,
          },
          paint: j < 3 ? null : project,
        ),
      );
    }
    // The back: under the rim it is the rim's, folded over the edge (so
    // the rim reads from behind, and a see-through rim is see-through
    // from behind too), the rest the shield's dark back. (Sorted out
    // behind: seen from behind it is in front of the rim's walls and
    // the field, however deep the dome they follow.)
    final ring = [
      at(k, 1, _backX),
      at(k + 1, 1, _backX),
      at(k + 1, rim, _backX),
      at(k, rim, _backX),
    ];
    b.tagged(
      WeaponSlot.rim,
      lift: _backLift,
      () => b.face(
        ring,
        rimSlot,
        inside: ring[0] + Vector3(0.1, 0, 0),
        tone: 0.7,
      ),
    );
    // (In the field's rings, following the face's curve as the field
    // does: one long face from the rim to the middle, a flat chord across
    // a curved shield, sorted as if all of it were well in from the rim,
    // and the field near the edge, seen from behind past it, sorted in
    // front of it (a sliver of the painted field showing at the edge),
    // or came through it where the field dips toward the back. A
    // see-through back is the field's own rings: see [_glassBack].)
    final backRings = !_glassBack(b)
        ? [rim, ...backAt, 0.0]
        : [
            rim,
            for (final r in rings)
              if (r < rim) r,
            0.0,
          ];
    for (var j = 0; j + 1 < backRings.length; j++) {
      final s0 = backRings[j], s1 = backRings[j + 1];
      final back = [
        at(k, s0, _backX),
        at(k + 1, s0, _backX),
        if (s1 > 0) at(k + 1, s1, _backX),
        at(k, s1, _backX),
      ];
      final c = back.reduce((a, b) => a + b)..scale(1 / back.length);
      b.tagged(
        WeaponSlot.shape,
        lift: _glassBack(b) ? _glassBackLift : _backLift,
        () => b.face(back, _dark, inside: c + Vector3(0.1, 0, 0)),
      );
    }
  }
  // (The rim's top: its outer edge, its inner edge.)
  (Vector3, Vector3) edge(int k) =>
      (at(k, 1, thick), at(k, rim, thick + 0.004));
  _rimStuds(
    b,
    studs,
    m,
    edge,
    studSlot ?? (rimSlot == _metal ? _gem : _metal),
    height: studHeight,
    most: studMost,
  );
  deco?.call(m, edge);
  return (
    (a, u) => _front(a, u, field + h(a, u)),
    [for (final (oa, ou) in o) (ca + (oa - ca) * rim, cu + (ou - cu) * rim)],
  );
}

/// A rim's top at point k of the way round: its outer edge, its inner.
typedef _RimEdge = (Vector3, Vector3) Function(int k);

/// Studs round a rim of [m] points, [edge] giving its top's outer and
/// inner edge at each: each sits on the rim's top, facing out from it,
/// no wider than the rim nor than its share of the way round.
void _rimStuds(
  _Builder b,
  int studs,
  int m,
  _RimEdge edge,
  int slot, {
  double height = 0.9,
  double most = _studMost,
}) {
  if (studs <= 0) return;
  var round = 0.0;
  for (var k = 0; k < m; k++) {
    round += (edge(k + 1).$1 - edge(k).$1).length;
  }
  // (One stud to a stretch: with more studs than stretches, two sat in
  // one place, each losing the other.)
  final taken = <int>{};
  for (var i = 0; i < studs; i++) {
    // (Half way along a stretch of the rim, never on a corner of the
    // outline, where it would hang off the bend.)
    final k = (i * m / studs).floor();
    if (!taken.add(k)) continue;
    final (o0, i0) = edge(k);
    final (o1, i1) = edge(k + 1);
    final across = (i0 + i1 - o0 - o1)..scale(0.5);
    final r = math.min(
      most,
      math.min(across.length * 0.42, round / studs * 0.36),
    );
    // (Sorted well out from the face, past the rim it stands on, and
    // further along its own faces: measured, the further out the fewer
    // the frames a stud is lost in or flickers.)
    b.tagged(
      WeaponSlot.rim,
      role: 'studs',
      lift: (Vector3(1, 0, 0), _studLift),
      () => _rimStud(b, o0, i0, o1, i1, 0.5, r, slot, height),
    );
  }
}

/// A rim stud's radius at most, on a shield of the size it was made
/// (a shape drawn smaller or larger scales it).
const _studMost = 0.0085;

/// How far out from the face a rim's studs, beads, clamps and scrolls
/// sort (see [_rimStuds]).
const _studLift = 0.045;

/// A point of one stretch of a rim's top (the quad [o0], [o1], [i1],
/// [i0]: its outer edge, then its inner, as it is drawn), [t] of the way
/// along and [u] of the way in: on the two triangles the stretch is
/// drawn as (split from the corner [_Builder.face] starts at), so a foot
/// set there stands on the drawn top however it twists.
Vector3 _onRimTop(
  Vector3 o0,
  Vector3 i0,
  Vector3 o1,
  Vector3 i1,
  double t,
  double u,
) {
  // (The face is turned to look out, toward +x; turned round, its
  // triangles share the other diagonal.)
  var nx = 0.0;
  final q = [o0, o1, i1, i0];
  for (var k = 0; k < 4; k++) {
    final a = q[k], b = q[(k + 1) % 4];
    nx += (a.y - b.y) * (a.z + b.z);
  }
  if (nx >= 0) {
    return u <= t
        ? o0 + (o1 - o0) * (t - u) + (i1 - o0) * u
        : o0 + (i1 - o0) * t + (i0 - o0) * (u - t);
  }
  return u >= 1 - t
      ? i0 + (i1 - i0) * (t + u - 1) + (o1 - i0) * (1 - u)
      : i0 + (o1 - i0) * t + (o0 - i0) * (1 - t - u);
}

/// A stud of radius [r] on a rim's top, [t] of the way along one
/// stretch of it ([o0], [i0] and [o1], [i1]: the top's outer and inner
/// edge at its ends): its four feet are set on the drawn top itself, so
/// it sits flat on it however the rim bends or twists under it.
void _rimStud(
  _Builder b,
  Vector3 o0,
  Vector3 i0,
  Vector3 o1,
  Vector3 i1,
  double t,
  double r,
  int slot,
  double height,
) {
  final l = ((o1 + i1) * 0.5 - (o0 + i0) * 0.5).length;
  final w = ((i0 + i1) * 0.5 - (o0 + o1) * 0.5).length;
  if (l < 1e-7 || w < 1e-7) return;
  final dt = r / l, du = math.min(0.45, r / w);
  Vector3 on(double tt, double uu) => _onRimTop(o0, i0, o1, i1, tt, uu);
  final p = on(t, 0.5);
  final feet = [
    on(t + dt, 0.5),
    on(t, 0.5 + du),
    on(t - dt, 0.5),
    on(t, 0.5 - du),
  ];
  final n = (feet[0] - feet[2]).cross(feet[1] - feet[3])..normalize();
  if (n.x < 0) n.negate();
  final tip = p + n * (r * height);
  b.piece('stud', () {
    for (var k = 0; k < 4; k++) {
      b.face(
        [feet[k], feet[(k + 1) % 4], tip],
        slot,
        inside: p - n * r,
        tone: k < 2 ? 0.15 : 0.55,
      );
    }
  }, own: true);
}

/// A shield's back of [n] corners ([at]: corner k on the outline, or
/// with true at the rim's inner edge): under the rim it is the rim's
/// (see-through from behind with a see-through rim), inside it dark.
void _backUnderRim(
  _Builder b,
  int rimSlot,
  Vector3 Function(int k, bool inner) at,
  int n,
) {
  for (var k = 0; k < n; k++) {
    final q = [at(k, false), at(k + 1, false), at(k + 1, true), at(k, true)];
    b.tagged(
      WeaponSlot.rim,
      lift: _backLift,
      () => b.face(q, rimSlot, inside: q[0] + Vector3(0.1, 0, 0), tone: 0.7),
    );
  }
  // (In a fan from the middle, as the plates' backs are: one big face
  // would sort all at its middle and hide what lies on its far side.)
  final mid = Vector3.zero();
  for (var k = 0; k < n; k++) {
    mid.add(at(k, true));
  }
  mid.scale(1 / n);
  for (var k = 0; k < n; k++) {
    final tri = [at(k, true), at(k + 1, true), mid];
    b.tagged(
      WeaponSlot.shape,
      lift: _glassBack(b) ? _glassBackLift : _backLift,
      () => b.face(tri, _dark, inside: mid + Vector3(0.1, 0, 0)),
    );
  }
}

/// Whether the back being built is a see-through body's. A solid back
/// faces away from the front and is not drawn from there; a see-through
/// one is (the face is seen with the back through it), so it must sort
/// behind the face from the front and in front of it from behind,
/// whatever the angle. Its long faces (one from the rim to the middle,
/// sorted at its middle) came in front of the face's smaller ones round
/// them and drew over them: plain glass shards across the picture. So
/// a plate's back is cut in the face's own rings, each piece right
/// behind a piece of the face and of its size, and every see-through
/// back sorts further out behind ([_glassBackLift]). (The first round
/// and kite shields keep their backs' fans: a fan from the rim's inner
/// edge, out behind so, already stays behind their few broad facets.)
bool _glassBack(_Builder b) => b.plain != null;

/// How a see-through body's back sorts (see [_glassBack]): well out
/// behind, past the thickness of the plate (from the front behind the
/// piece of the face in front of it and the ones next to that).
final _glassBackLift = (Vector3(-1, 0, 0), 0.05);

/// How a shield's back sorts: out behind, so from behind it is in front
/// of the rim's walls and the field.
final _backLift = (Vector3(-1, 0, 0), 0.02);

/// A point near [centre] from which the whole of [outline] can be seen
/// (every edge faces it): [centre] itself if it can, else the nearest
/// such point found on a grid over the outline.
(double, double) _seeingAll(
  List<(double, double)> outline,
  (double, double) centre,
) {
  final m = outline.length;
  var area = 0.0;
  for (var k = 0; k < m; k++) {
    final (xa, ya) = outline[k];
    final (xb, yb) = outline[(k + 1) % m];
    area += xa * yb - xb * ya;
  }
  bool sees(double x, double y) {
    for (var k = 0; k < m; k++) {
      final (xa, ya) = outline[k];
      final (xb, yb) = outline[(k + 1) % m];
      final c = (xb - xa) * (y - ya) - (yb - ya) * (x - xa);
      if (c * area <= 1e-9) return false;
    }
    return true;
  }

  final (cx, cy) = centre;
  if (sees(cx, cy)) return centre;
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity, y1 = -double.infinity;
  for (final (x, y) in outline) {
    x0 = math.min(x0, x);
    x1 = math.max(x1, x);
    y0 = math.min(y0, y);
    y1 = math.max(y1, y);
  }
  (double, double)? best;
  var bd = double.infinity;
  const n = 60;
  for (var i = 0; i <= n; i++) {
    for (var j = 0; j <= n; j++) {
      final x = x0 + (x1 - x0) * i / n, y = y0 + (y1 - y0) * j / n;
      final d = (x - cx) * (x - cx) + (y - cy) * (y - cy);
      if (d < bd && sees(x, y)) {
        bd = d;
        best = (x, y);
      }
    }
  }
  return best ?? centre;
}

/// A domed boss of radius [r] standing [height] out from [base]; [tip]
/// its point's colour.
void _boss(
  _Builder b,
  Vector3 base,
  double r,
  double height, {
  int slot = _metal,
  int tip = _metal,
  int n = 10,
  bool flange = true,
}) {
  Vector3 at(int k, double rr, double x) {
    final a = (k + 0.5) * 2 * math.pi / n;
    return base + Vector3(x, rr * math.cos(a), rr * math.sin(a));
  }

  final prof = <(double, double)>[
    if (flange) (r * 1.3, 0.0),
    if (flange) (r * 1.3, 0.006),
    // (Without a flange its side comes down to the face: no gap under it.)
    if (!flange) (r, 0.0),
    (r, 0.006),
    (r * 0.94, height * 0.5),
    (r * 0.66, height * 0.86),
    (0, height),
  ];
  final inside = base - Vector3(0.05, 0, 0);
  for (var k = 0; k < n; k++) {
    for (var j = 0; j + 1 < prof.length; j++) {
      final (r0, x0) = prof[j];
      final (r1, x1) = prof[j + 1];
      final last = j + 2 == prof.length;
      b.face(
        [at(k, r0, x0), at(k + 1, r0, x0), at(k + 1, r1, x1), at(k, r1, x1)],
        last ? tip : slot,
        inside: inside,
        tone: (0.15 + 0.6 * ((k + 2) % n) / n).clamp(0.1, 0.8),
      );
    }
  }
}

/// A flat bar laid across the face from [a] to [b2] (both on it), [w]
/// wide, with a stud at each end and [studs] between.
void _faceBar(
  _Builder b,
  Vector3 Function(double, double) on,
  (double, double) a,
  (double, double) b2, {
  double w = 0.028,
  int studs = 2,
  int slot = _metal,
  int studSlot = _gem,
  int segs = 4,
  (double, double)? boss,
  double near = 0,
}) {
  final (aa, au) = a;
  final (ba, bu) = b2;
  final da = ba - aa, du = bu - au;
  final l = math.sqrt(da * da + du * du);
  final na = -du / l * w / 2, nu = da / l * w / 2;
  for (var k = 0; k < segs; k++) {
    final t0 = k / segs, t1 = (k + 1) / segs;
    Vector3 p(double t, double s, double lift) {
      final q = on(aa + da * t + na * s, au + du * t + nu * s);
      return q + Vector3(lift, 0, 0);
    }

    b.prism(
      [(-1, t0), (1, t0), (1, t1), (-1, t1)],
      0.0,
      0.006,
      (s, t, d) => p(t, s, d),
      slot,
      tone: 0.3,
      capLo: false,
    );
  }
  for (var i = 0; i <= studs + 1; i++) {
    final t = 0.08 + 0.84 * i / (studs + 1);
    final sa = aa + da * t, su = au + du * t;
    void stud() => b.stud(
      on(sa, su) + Vector3(0.006, 0, 0),
      Vector3(1, 0, 0),
      0.007,
      studSlot,
    );
    // (A stud within [near] of the boss sorts further out from the face,
    // past the boss: the boss's flank faces stand well out and sort
    // further out still, and from a slant they covered it.)
    final (ba, bu) = boss ?? (sa, su);
    final ra = sa - ba, ru = su - bu;
    if (boss == null || math.sqrt(ra * ra + ru * ru) > near) {
      stud();
      continue;
    }
    b.tagged(
      b.slot,
      role: b.role,
      lift: (Vector3(1, 0, 0), _barStudLift),
      stud,
    );
  }
}

/// How far a bar's stud near the boss sorts out from the face (see
/// [_faceBar]; the boss sorts 0.06 out, other extras 0.025).
const _barStudLift = 0.05;

double _dome(double a, double u, double cu, double r, double h) {
  final d = (a * a + (u - cu) * (u - cu)) / (r * r);
  return h * math.max(0.0, 1 - d);
}

// ---- the parts' kinds

class _ShapeDef {
  const _ShapeDef(this.build, {this.settles = false});
  final _ShieldOn Function(_Builder b, _ShieldCtx c, _Opts o) build;

  /// A tall shield: it hangs point down and turns less out to the side.
  final bool settles;
}

class _FaceDef {
  const _FaceDef(this.paint);
  final _Paint paint;
}

class _RimDef {
  const _RimDef(this.slot, {this.studSlot, this.studHeight = 0.9, this.deco});
  final int slot;

  /// Its studs' slot (none: a jewel on a metal rim, else metal) and how
  /// pointed they are (a share of their width; low for a rivet).
  final int? studSlot;
  final double studHeight;

  /// More set on the rim's top (clamps, scrolls).
  final _RimDeco? deco;
}

/// Builds what a rim carries on its top, the way round it given as
/// [_RimEdge] at [m] points: [slot] is the rim's, [studSlot] its studs'.
typedef _RimDeco = void Function(
  _Builder b,
  int m,
  _RimEdge edge,
  int slot,
  int studSlot,
  _Opts o,
);

class _BossDef {
  const _BossDef(this.build, {this.slot = _metal});

  /// Builds it on [base]; gives how far it stands out.
  final double Function(_Builder b, Vector3 base, _Opts o) build;
  final int slot;
}

class _ExtraDef {
  const _ExtraDef(this.build, {this.slot = _metal, required this.material});
  final void Function(_Builder b, _ShieldOn s, _Opts o, double bossTop) build;
  final int slot;

  /// Its material option's id.
  final String material;
}

// ---- options

const _shapeSize = WeaponOption(
  'size',
  'Size',
  min: 0.6,
  max: 1.35,
  value: 1,
  steps: 15,
);
const _shapeWidth = WeaponOption(
  'width',
  'Width',
  min: 0.75,
  max: 1.3,
  value: 1,
  steps: 11,
);
const _shapeCurve = WeaponOption(
  'curve',
  'Curve',
  min: 0,
  max: 3,
  value: 1,
  steps: 12,
);
const _classicCurve = WeaponOption(
  'curve',
  'Depth',
  min: 0.4,
  max: 2,
  value: 1,
  steps: 16,
);
WeaponOption _thick(double v) => WeaponOption(
  'thick',
  'Thickness',
  min: 0.01,
  max: 0.032,
  value: v,
  unit: WeaponUnit.cm,
  steps: 11,
);
List<WeaponOption> _plateOptions([double thick = 0.02]) => [
  _shapeSize,
  _shapeWidth,
  _shapeCurve,
  _thick(thick),
  _bodyMaterial,
  _backStyle,
];

/// What a shield's body is made of: as made (its painted face), or all
/// of one material (clear plastic and glass among them).
const _bodyMaterial = WeaponOption.material('material', 'Material');

const _swapColours = WeaponOption.choice('swap', 'Swap colours', ['No', 'Yes']);

/// A rim's options: its width (how far in it reaches, a share of the
/// shield's half width: more is wider) and its studs.
List<WeaponOption> _rimOptions(double width, double studs) => [
  WeaponOption('band', 'Width', min: 0.04, max: 0.22, value: width, steps: 9),
  WeaponOption(
    'studs',
    'Studs',
    min: 0,
    max: 24,
    value: studs,
    unit: WeaponUnit.count,
    steps: 24,
  ),
  _material,
];

const _bossSize = WeaponOption(
  'size',
  'Size',
  min: 0.5,
  max: 1.8,
  value: 1,
  steps: 13,
);
const _bossHeight = WeaponOption(
  'height',
  'Height',
  min: 0.4,
  max: 3,
  value: 1,
  steps: 13,
);
const _bossTip = WeaponOption.material('tip', 'Tip');

// ---- the lists

final _shapes = <WeaponPart>[
  const WeaponPart(
    'round',
    'Round (first)',
    WeaponSlot.shape,
    _ShapeDef(_roundShape),
    options: [
      _shapeSize,
      _shapeWidth,
      _classicCurve,
      _bodyMaterial,
      _backStyle,
    ],
  ),
  const WeaponPart(
    'kite',
    'Kite (first)',
    WeaponSlot.shape,
    _ShapeDef(_kiteShape, settles: true),
    options: [
      _shapeSize,
      _shapeWidth,
      _classicCurve,
      _bodyMaterial,
      _backStyle,
    ],
  ),
  WeaponPart(
    'disc',
    'Round',
    WeaponSlot.shape,
    const _ShapeDef(_discShape),
    options: _plateOptions(),
  ),
  WeaponPart(
    'deepDome',
    'Deep dome',
    WeaponSlot.shape,
    const _ShapeDef(_deepDomeShape),
    options: _plateOptions(0.014),
  ),
  WeaponPart(
    'cone',
    'Coiled cone',
    WeaponSlot.shape,
    const _ShapeDef(_coneShape),
    options: _plateOptions(0.012),
  ),
  WeaponPart(
    'heater',
    'Heater',
    WeaponSlot.shape,
    const _ShapeDef(_heaterShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'tower',
    'Tower',
    WeaponSlot.shape,
    const _ShapeDef(_towerShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'hideOval',
    'Pointed oval',
    WeaponSlot.shape,
    const _ShapeDef(_hideOvalShape, settles: true),
    options: _plateOptions(0.012),
  ),
  WeaponPart(
    'wing',
    'Wing',
    WeaponSlot.shape,
    const _ShapeDef(_wingShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'tourney',
    'Tourney',
    WeaponSlot.shape,
    const _ShapeDef(_tourneyShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'pavise',
    'Pavise',
    WeaponSlot.shape,
    const _ShapeDef(_paviseShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'paviseFirst',
    'Pavise (first)',
    WeaponSlot.shape,
    const _ShapeDef(_paviseFirstShape, settles: true),
    options: _plateOptions(),
  ),
  WeaponPart(
    'arch',
    'Arch',
    WeaponSlot.shape,
    const _ShapeDef(_archShape),
    options: _plateOptions(),
  ),
  ..._moreShapes,
];

const _faces = <WeaponPart>[
  WeaponPart(
    'pinwheel',
    'Pinwheel',
    WeaponSlot.face,
    _FaceDef(_pinwheel),
    options: [_swapColours],
  ),
  WeaponPart(
    'quarters',
    'Quarters',
    WeaponSlot.face,
    _FaceDef(_quarters),
    options: [_swapColours],
  ),
  WeaponPart(
    'plain',
    'Plain',
    WeaponSlot.face,
    _FaceDef(_plain),
    options: [_swapColours],
  ),
  WeaponPart(
    'mosaic',
    'Mosaic',
    WeaponSlot.face,
    _FaceDef(_mosaic),
    options: [_swapColours],
  ),
  WeaponPart(
    'mosaicFine',
    'Mosaic (first)',
    WeaponSlot.face,
    _FaceDef(_mosaicFine),
    options: [_swapColours],
  ),
  WeaponPart(
    'rings',
    'Rings',
    WeaponSlot.face,
    _FaceDef(_rings),
    options: [_swapColours],
  ),
  WeaponPart(
    'flutes',
    'Flutes and grille',
    WeaponSlot.face,
    _FaceDef(_flutes),
    options: [_swapColours],
  ),
  WeaponPart(
    'cross',
    'Cross',
    WeaponSlot.face,
    _FaceDef(_cross),
    options: [_swapColours],
  ),
  WeaponPart(
    'sunburst',
    'Sunburst',
    WeaponSlot.face,
    _FaceDef(_sunburst),
    options: [_swapColours],
  ),
  WeaponPart(
    'framed',
    'Framed wings',
    WeaponSlot.face,
    _FaceDef(_framed),
    options: [_swapColours],
  ),
  WeaponPart(
    'chevron',
    'Chevron',
    WeaponSlot.face,
    _FaceDef(_chevron),
    options: [_swapColours],
  ),
  WeaponPart(
    'hide',
    'Hide and lacing',
    WeaponSlot.face,
    _FaceDef(_hide),
    options: [_swapColours],
  ),
  WeaponPart(
    'coil',
    'Coil and rays',
    WeaponSlot.face,
    _FaceDef(_coil),
    options: [_swapColours],
  ),
  WeaponPart(
    'comet',
    'Comet',
    WeaponSlot.face,
    _FaceDef(_comet),
    options: [_swapColours],
  ),
  WeaponPart(
    'lozenge',
    'Lozenge',
    WeaponSlot.face,
    _FaceDef(_lozenge),
    options: [_swapColours],
  ),
  WeaponPart(
    'badge',
    'Badge',
    WeaponSlot.face,
    _FaceDef(_badge),
    options: [_swapColours],
  ),
  WeaponPart(
    'beast',
    'Beast face',
    WeaponSlot.face,
    _FaceDef(_beast),
    options: [_swapColours],
  ),
  ..._moreFaces,
];

final _rims = <WeaponPart>[
  WeaponPart(
    'metal',
    'Metal',
    WeaponSlot.rim,
    const _RimDef(_metal),
    options: _rimOptions(0.1, 0),
  ),
  WeaponPart(
    'studded',
    'Studded metal',
    WeaponSlot.rim,
    const _RimDef(_metal),
    options: _rimOptions(0.08, 16),
  ),
  WeaponPart(
    'broad',
    'Broad lip',
    WeaponSlot.rim,
    const _RimDef(_metal),
    options: _rimOptions(0.15, 0),
  ),
  WeaponPart(
    'wood',
    'Studded wood',
    WeaponSlot.rim,
    const _RimDef(_wrap),
    options: _rimOptions(0.14, 14),
  ),
  WeaponPart(
    'cane',
    'Cane',
    WeaponSlot.rim,
    const _RimDef(_wrap),
    options: _rimOptions(0.06, 0),
  ),
  WeaponPart(
    'hide',
    'Hide',
    WeaponSlot.rim,
    const _RimDef(_second),
    options: _rimOptions(0.05, 0),
  ),
  ..._moreRims,
];

const _bosses = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.boss, _BossDef(_noBoss)),
  WeaponPart(
    'stepped',
    'Stepped cap',
    WeaponSlot.boss,
    _BossDef(_steppedBoss),
    options: [_bossSize, _bossHeight, _material, _bossTip],
  ),
  WeaponPart(
    'jewel',
    'Cut jewel',
    WeaponSlot.boss,
    _BossDef(_jewelBoss, slot: _gem),
    options: [_bossSize, _bossHeight, _material],
  ),
  WeaponPart(
    'dome',
    'Dome',
    WeaponSlot.boss,
    _BossDef(_domeBoss),
    options: [_bossSize, _bossHeight, _material, _bossTip],
  ),
  WeaponPart(
    'plate',
    'Flat plate',
    WeaponSlot.boss,
    _BossDef(_plateBoss),
    options: [_bossSize, _bossHeight, _material, _bossTip],
  ),
  WeaponPart(
    'cap',
    'Small cap',
    WeaponSlot.boss,
    _BossDef(_capBoss),
    options: [_bossSize, _bossHeight, _material, _bossTip],
  ),
  ..._moreBosses,
];

const _extras = <WeaponPart>[
  WeaponPart(
    'bars',
    'Riveted bars',
    WeaponSlot.extras,
    _ExtraDef(_barsExtra, material: 'barsMaterial'),
    options: [WeaponOption.material('barsMaterial', 'Bar material')],
  ),
  WeaponPart(
    'spokes',
    'Spokes',
    WeaponSlot.extras,
    _ExtraDef(_spokesExtra, material: 'spokesMaterial'),
    options: [
      WeaponOption(
        'spokes',
        'Spokes',
        min: 2,
        max: 8,
        value: 4,
        unit: WeaponUnit.count,
        steps: 6,
      ),
      WeaponOption.material('spokesMaterial', 'Spoke material'),
    ],
  ),
  WeaponPart(
    'barrel',
    'Gun barrel',
    WeaponSlot.extras,
    _ExtraDef(_barrelExtra, material: 'barrelMaterial'),
    options: [
      WeaponOption(
        'barrel',
        'Barrel length',
        min: 0.5,
        max: 3,
        value: 1,
        steps: 10,
      ),
      WeaponOption.material('barrelMaterial', 'Barrel material'),
    ],
  ),
  WeaponPart(
    'stick',
    'Stick and tuft',
    WeaponSlot.extras,
    _ExtraDef(_stickExtra, slot: _wrap, material: 'stickMaterial'),
    options: [WeaponOption.material('stickMaterial', 'Stick material')],
  ),
  WeaponPart(
    'eyes',
    'Glinting eyes',
    WeaponSlot.extras,
    _ExtraDef(_eyesExtra, slot: _gem, material: 'eyesMaterial'),
    options: [
      WeaponOption(
        'eyeSize',
        'Eye size',
        min: 0.5,
        max: 2,
        value: 1,
        steps: 15,
      ),
      WeaponOption.material('eyesMaterial', 'Eye material'),
    ],
  ),
  ..._moreExtras,
];

// ---- shapes

/// A plate shape: [outline] (and [centre]) sized and widened by the
/// options, its [bulge] times the curve option.
_ShieldOn _plateShape(
  _Builder b,
  _ShieldCtx c,
  _Opts o, {
  required List<(double, double)> outline,
  required (double, double) centre,
  required double Function(double a, double u) bulge,
  int n = 24,
  bool resample = true,
  List<double> rings = const [0.62, 0.3],
  double? topAt,
  double? botAt,
  int backRings = 2,
}) {
  final s = o['size'], w = o['width'], k = o['curve'];
  final out = [for (final (a, u) in outline) (a * s * w, u * s)];
  final (ca, cu) = centre;
  var hw = 0.0, top = -double.infinity, bot = double.infinity;
  for (final (a, u) in out) {
    hw = math.max(hw, a.abs());
    top = math.max(top, u);
    bot = math.min(bot, u);
  }
  double hh(double a, double u) => k * bulge(a / (s * w), u / s);
  final (on, field) = _plate(
    b,
    outline: out,
    centre: (ca * s * w, cu * s),
    n: n,
    resample: resample,
    rim: c.rim,
    thick: o['thick'],
    bulge: hh,
    rings: rings,
    studs: c.studs,
    rimSlot: c.rimSlot,
    studSlot: c.studSlot,
    studHeight: c.studHeight,
    deco: (m, edge) => c.decorate(b, m, edge),
    // (Its outline is drawn at its size, not warped to it: its studs
    // follow the size here.)
    studMost: _studMost * s,
    backRings: backRings,
  );
  return _ShieldOn(
    on,
    hw: hw,
    top: topAt == null ? top : topAt * s,
    bot: botAt == null ? bot : botAt * s,
    cy: cu * s,
    field: field,
    backAt: (a, u) => _front(a, u, _backX + hh(a, u)),
  );
}

/// The first round shield: a domed plate in steps, a metal rim, the
/// field (a pinwheel of the two colours, in facets) and its own stepped
/// boss with a jewel cap.
_ShieldOn _roundShape(_Builder b, _ShieldCtx c, _Opts o) {
  const n = 10, cy = -0.03, r0 = 0.215;
  final s = o['size'], w = o['width'], k = o['curve'];
  Vector3 warp(Vector3 p) => Vector3(p.x * k, p.y * s, p.z * s * w);
  final own = c.boss == 'stepped';
  final bs = own ? c.bossOpts['size'] : 1.0;
  final bh = own ? c.bossOpts['height'] : 1.0;
  final metal = own ? c.bossOpts.material() ?? _metal : _metal;
  final tip = own ? c.bossOpts.material('tip') ?? _gem : _gem;
  final r1 = r0 * c.rim;
  final rings = [
    (r0, 0.004),
    (r0, 0.022),
    (r1, 0.034),
    (own ? 0.078 * bs : 0.078, 0.056),
    if (own) (0.052 * bs, 0.056 + 0.032 * bh),
    (0.0, own ? 0.056 + 0.048 * bh : 0.064),
  ];
  Vector3 at(int k, double r, double x) {
    final a = (k + 0.5) * 2 * math.pi / n;
    return Vector3(x, cy + r * math.cos(a), r * math.sin(a));
  }

  (double, double) project(Vector3 p) => (-p.z / r0, (p.y - cy) / r0);
  final pinwheel = c.face == 'pinwheel';
  b.with_(warp: warp, () {
    final inside = Vector3(0.02, cy, 0);
    for (var k = 0; k < n; k++) {
      for (var j = 0; j + 1 < rings.length; j++) {
        final (r0, x0) = rings[j];
        final (r1, x1) = rings[j + 1];
        final field = j == 2 || (j == 3 && !own);
        final (slot, tone) = switch (j) {
          0 => (c.rimSlot, 0.75),
          1 => (c.rimSlot, 0.3),
          _ when field => (k.isEven != c.swap ? _main : _second, 0.5),
          3 => (metal, 0.55),
          _ => (tip, 0.3),
        };
        b.tagged(
          j < 2
              ? WeaponSlot.rim
              : field
              ? WeaponSlot.face
              : WeaponSlot.boss,
          () => b.face(
            [
              at(k, r0, x0),
              at(k + 1, r0, x0),
              at(k + 1, r1, x1),
              at(k, r1, x1),
            ],
            pinwheel || !field ? slot : _main,
            inside: inside,
            tone: tone,
            paint: pinwheel || !field ? null : project,
          ),
        );
      }
    }
    _backUnderRim(b, c.rimSlot, (k, s) => at(k, s ? r1 : r0, 0.004), n);
    // (Studs anywhere round: a point of the rim's top, between corners.)
    const fine = 240;
    Vector3 round(int k, double r, double x) {
      final t = (k % fine) * n / fine, k0 = t.floor(), f = t - k0;
      return at(k0, r, x) * (1 - f) + at(k0 + 1, r, x) * f;
    }

    (Vector3, Vector3) edge(int k) =>
        (round(k, r0, 0.022), round(k, r1, 0.034));
    _rimStuds(b, c.studs, fine, edge, c.studSlot, height: c.studHeight);
    c.decorate(b, fine, edge);
  });
  Vector3 on(double a, double u) {
    final la = a / (s * w), lu = u / s;
    final r = math.sqrt(la * la + (lu - cy) * (lu - cy));
    final x = _interp([(0.0, 0.064), (0.078, 0.056), (r1, 0.034)], r);
    return warp(_front(la, lu, x));
  }

  return _ShieldOn(
    on,
    hw: r0 * s * w,
    top: (cy + r0) * s,
    bot: (cy - r0) * s,
    cy: cy * s,
    bossBuilt: own,
    field: _circle(
      r1,
      0,
      24,
    ).map((p) => (p.$1 * s * w, (cy + p.$2) * s)).toList(),
  );
}

/// The first kite shield: a metal rim, the field in quarters rising to a
/// middle ridge (in facets), its own cut jewel on the ridge.
_ShieldOn _kiteShape(_Builder b, _ShieldCtx c, _Opts o) {
  const cy = -0.1;
  const outline = [
    (-0.17, 0.3),
    (0.0, 0.335),
    (0.17, 0.3),
    (0.195, 0.05),
    (0.125, -0.23),
    (0.0, -0.43),
    (-0.125, -0.23),
    (-0.195, 0.05),
  ];
  final s = o['size'], w = o['width'], k = o['curve'];
  Vector3 warp(Vector3 p) => Vector3(p.x * k, p.y * s, p.z * s * w);
  final ring = c.rim;
  Vector3 at(int k, double scale, double x) {
    final (z, y) = outline[k % outline.length];
    return Vector3(x, cy + y * scale - 0.02 * (1 - scale), z * scale);
  }

  final top = Vector3(0.074, cy - 0.01, 0);
  (double, double) project(Vector3 p) =>
      (-p.z / 0.195, (p.y - (cy - 0.0475)) / 0.3825);
  final quarters = c.face == 'quarters';
  b.with_(warp: warp, () {
    final inside = Vector3(0.02, cy, 0);
    for (var k = 0; k < outline.length; k++) {
      b.tagged(WeaponSlot.rim, () {
        b.face(
          [
            at(k, 1, 0.004),
            at(k + 1, 1, 0.004),
            at(k + 1, 1, 0.02),
            at(k, 1, 0.02),
          ],
          c.rimSlot,
          inside: inside,
          tone: 0.75,
        );
        b.face(
          [
            at(k, 1, 0.02),
            at(k + 1, 1, 0.02),
            at(k + 1, ring, 0.032),
            at(k, ring, 0.032),
          ],
          c.rimSlot,
          inside: inside,
          tone: 0.3,
        );
      });
      final (z0, y0) = outline[k];
      final (z1, y1) = outline[(k + 1) % outline.length];
      final quarter = (z0 + z1) * (y0 + y1 + 0.1) > 0;
      // (Each facet in bands toward its peak: the jewel boss sits on the
      // peak, and a facet sorts at its middle, so a whole one sorted in
      // front of the jewel from most sides; the bands near the peak sort
      // where the jewel is.)
      final a = at(k, ring, 0.032), c1 = at(k + 1, ring, 0.032);
      Vector3 toward(Vector3 p, double f) => top + (p - top) * f;
      for (final (f0, f1) in const [(0.0, 0.16), (0.16, 0.4), (0.4, 1.0)]) {
        b.tagged(
          WeaponSlot.face,
          () => b.face(
            [
              toward(a, f1),
              toward(c1, f1),
              if (f0 > 0) ...[toward(c1, f0), toward(a, f0)] else top,
            ],
            quarters ? (quarter != c.swap ? _second : _main) : _main,
            inside: inside,
            tone: y0 + y1 > 0 ? 0.35 : 0.6,
            paint: quarters ? null : project,
          ),
        );
      }
    }
    _backUnderRim(
      b,
      c.rimSlot,
      (k, s) => at(k, s ? ring : 1, 0.004),
      outline.length,
    );
    const fine = 240;
    final n = outline.length;
    Vector3 round(int k, double s, double x) {
      final t = (k % fine) * n / fine, k0 = t.floor(), f = t - k0;
      return at(k0, s, x) * (1 - f) + at(k0 + 1, s, x) * f;
    }

    (Vector3, Vector3) edge(int k) =>
        (round(k, 1, 0.02), round(k, ring, 0.032));
    _rimStuds(b, c.studs, fine, edge, c.studSlot, height: c.studHeight);
    c.decorate(b, fine, edge);
    // (Its jewel boss is the one every shape has, seated on the face at
    // its peak: built here, sunk 12 mm into the face, it was half lost
    // under it and its back half showed through the shield from behind.)
  });
  Vector3 on(double a, double u) {
    final la = a / (s * w), lu = u / s;
    final f = math.sqrt(
      (la / 0.164) * (la / 0.164) +
          ((lu - top.y) / 0.33) * ((lu - top.y) / 0.33),
    );
    return warp(_front(la, lu, 0.074 - 0.042 * f.clamp(0.0, 1.0)));
  }

  return _ShieldOn(
    on,
    hw: 0.195 * s * w,
    top: (cy + 0.335) * s,
    bot: (cy - 0.43) * s,
    cy: top.y * s,
    field: [
      for (final (z, y) in outline)
        (z * ring * s * w, (cy + y * ring - 0.02 * (1 - ring)) * s),
    ],
    backAt: (a, u) => Vector3(_backX * k, u, -a),
  );
}

/// A round plate, domed all over.
_ShieldOn _discShape(_Builder b, _ShieldCtx c, _Opts o) {
  const cy = -0.03, r = 0.22;
  return _plateShape(
    b,
    c,
    o,
    outline: _circle(r, cy, c.face == 'flutes' ? 24 : 20),
    centre: (0, cy),
    // The steps of the dome follow the face painted on it (as the first
    // round shields had them); the middle stays wide enough for a boss.
    rings: switch (c.face) {
      'flutes' => const [0.75, 0.5, 0.25],
      'sunburst' => const [0.7, 0.4],
      _ => const [0.62, 0.3],
    },
    bulge: (a, u) => _dome(a, u, cy, r, 0.018),
  );
}

/// A deep round dome with a broad lip.
_ShieldOn _deepDomeShape(_Builder b, _ShieldCtx c, _Opts o) {
  const cy = -0.03, r = 0.235;
  return _plateShape(
    b,
    c,
    o,
    outline: _circle(r, cy, 24),
    centre: (0, cy),
    rings: const [0.7, 0.45, 0.2],
    bulge: (a, u) => _dome(a, u, cy, r * 0.86, 0.075),
  );
}

/// A shallow cone of coiled cane, in steps.
_ShieldOn _coneShape(_Builder b, _ShieldCtx c, _Opts o) {
  const cy = -0.03, r = 0.225;
  return _plateShape(
    b,
    c,
    o,
    outline: _circle(r, cy, 20),
    centre: (0, cy),
    rings: const [0.82, 0.68, 0.54, 0.4, 0.26, 0.12],
    bulge: (a, u) {
      final d = math.sqrt(a * a + (u - cy) * (u - cy)) / r;
      // (A cone in little steps.)
      final step = (d * 7).floor() / 7;
      return 0.1 * (1 - (d * 0.7 + step * 0.3)).clamp(0.0, 1.0);
    },
  );
}

/// A heater (flat top, sides curving to a point).
_ShieldOn _heaterShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: const [
    (-0.18, 0.22),
    (0.18, 0.22),
    (0.18, 0.04),
    (0.16, -0.1),
    (0.11, -0.22),
    (0.0, -0.36),
    (-0.11, -0.22),
    (-0.16, -0.1),
    (-0.18, 0.04),
  ],
  centre: (0, -0.03),
  n: 26,
  bulge: (a, u) => 0.035 * (1 - (a / 0.18) * (a / 0.18)),
);

/// A tall curved shield that wraps round the body.
_ShieldOn _towerShape(_Builder b, _ShieldCtx c, _Opts o) {
  const hw = 0.19, top = 0.32, bot = -0.46;
  return _plateShape(
    b,
    c,
    o,
    outline: const [
      (-hw, top - 0.02),
      (-hw + 0.02, top),
      (hw - 0.02, top),
      (hw, top - 0.02),
      (hw, bot + 0.02),
      (hw - 0.02, bot),
      (-hw + 0.02, bot),
      (-hw, bot + 0.02),
    ],
    centre: (0, (top + bot) / 2),
    n: 32,
    rings: const [0.75, 0.5, 0.25],
    // (Its back one long face to the middle: with its studs and battens
    // it is at the PS1 look's count of faces already.)
    backRings: 0,
    bulge: (a, u) => 0.07 * (1 - (a / hw) * (a / hw)),
  );
}

/// A tall oval pointed at both ends.
_ShieldOn _hideOvalShape(_Builder b, _ShieldCtx c, _Opts o) {
  const hw = 0.165, top = 0.32, bot = -0.4, cy = (top + bot) / 2;
  return _plateShape(
    b,
    c,
    o,
    outline: [
      for (var k = 0; k < 24; k++)
        () {
          final t = (k + 0.5) / 24 * 2 * math.pi;
          final s = math.sin(t), c = math.cos(t);
          // (Pointed at both ends.)
          final w = hw * math.pow(s.abs(), 0.8).toDouble() * s.sign;
          return (w, cy + (top - cy) * c);
        }(),
    ],
    centre: (0, cy),
    resample: false,
    rings: const [0.7, 0.4],
    topAt: top,
    botAt: bot,
    bulge: (a, u) => 0.04 * (1 - (a / hw) * (a / hw)).clamp(0.0, 1.0),
  );
}

/// A tall shield whose top sweeps up into a wing on one side.
_ShieldOn _wingShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: const [
    (-0.17, 0.16),
    (-0.08, 0.2),
    (0.06, 0.24),
    (0.13, 0.3),
    (0.17, 0.38),
    (0.17, -0.18),
    (0.12, -0.28),
    (0.0, -0.32),
    (-0.12, -0.28),
    (-0.17, -0.18),
  ],
  centre: (0.0, -0.02),
  n: 28,
  bulge: (a, u) => 0.04 * (1 - (a / 0.17) * (a / 0.17)).clamp(0.0, 1.0),
);

/// A tournament shield: waisted, scalloped top and bottom, a notch for
/// the lance high on one side, fluted.
_ShieldOn _tourneyShape(_Builder b, _ShieldCtx c, _Opts o) => _plateShape(
  b,
  c,
  o,
  outline: const [
    (-0.19, 0.2),
    (-0.13, 0.25),
    (-0.06, 0.22),
    (0.0, 0.27),
    (0.06, 0.22),
    (0.13, 0.25),
    (0.19, 0.2),
    (0.18, 0.15),
    (0.11, 0.135),
    (0.095, 0.08),
    (0.15, 0.04),
    (0.17, -0.2),
    (0.2, -0.27),
    (0.11, -0.3),
    (0.0, -0.27),
    (-0.11, -0.3),
    (-0.2, -0.27),
    (-0.16, -0.08),
    (-0.15, 0.06),
  ],
  centre: (0.0, -0.02),
  n: 34,
  rings: const [0.66, 0.33],
  bulge: (a, u) =>
      0.03 * (1 - (a / 0.2) * (a / 0.2)).clamp(0.0, 1.0) +
      0.012 * math.cos(a / 0.2 * 3 * math.pi).abs(),
);

const _paviseHw = 0.21, _paviseTop = 0.34, _paviseBot = -0.5;
double _paviseBulge(double a, double u) =>
    0.03 * (1 - (a / _paviseHw) * (a / _paviseHw)).clamp(0.0, 1.0) +
    0.035 * math.max(0.0, 1 - a.abs() / 0.05);

/// A great standing pavise with a ridge down its middle and three round
/// lobes at the top, the middle one taller.
_ShieldOn _paviseShape(_Builder b, _ShieldCtx c, _Opts o) {
  const hw = _paviseHw, top = _paviseTop, bot = _paviseBot;
  // Three round lobes, the middle one taller, deep notches between.
  // (Each notch's foot a little in toward the middle: the face's rings
  // draw in to its middle, and every point of the outline must be in
  // sight of it, or they fold over themselves at the notch.)
  const base = top - 0.07, r = 0.07;
  return _plateShape(
    b,
    c,
    o,
    outline: [
      for (final (c, lift) in const [
        (-0.14, 0.0),
        (0.0, 0.035),
        (0.14, 0.0),
      ]) ...[
        if (c > -0.1) (c < 0.1 ? -0.063 : 0.063, base - 0.014),
        for (var k = 0; k < 5; k++)
          (
            c + r * math.cos(math.pi * (0.92 - 0.21 * k)),
            base + (r + lift) * math.sin(math.pi * (0.92 - 0.21 * k)),
          ),
      ],
      (hw, base - 0.04),
      (hw, -0.08),
      (hw, bot + 0.03),
      (hw - 0.03, bot),
      (0.0, bot),
      (-hw + 0.03, bot),
      (-hw, bot + 0.03),
      (-hw, -0.08),
      (-hw, base - 0.04),
    ],
    resample: false,
    centre: (0.0, (top + bot) / 2),
    // (A small ring round the middle: its jewel sits on that, not on
    // long faces from the outer ring, which sorted over it from a slant.)
    rings: const [0.75, 0.5, 0.25, 0.1],
    bulge: _paviseBulge,
  );
}

/// The pavise as first drawn: a scalloped top.
_ShieldOn _paviseFirstShape(_Builder b, _ShieldCtx c, _Opts o) {
  const hw = _paviseHw, top = _paviseTop, bot = _paviseBot;
  return _plateShape(
    b,
    c,
    o,
    outline: const [
      (-hw, top - 0.04),
      (-0.13, top),
      (-0.06, top - 0.03),
      (0.0, top + 0.04),
      (0.06, top - 0.03),
      (0.13, top),
      (hw, top - 0.04),
      (hw, bot + 0.03),
      (hw - 0.03, bot),
      (-hw + 0.03, bot),
      (-hw, bot + 0.03),
    ],
    centre: (0.0, (top + bot) / 2),
    n: 34,
    rings: const [0.75, 0.5, 0.25, 0.1],
    bulge: _paviseBulge,
  );
}

/// An arched shield: square below, round above.
_ShieldOn _archShape(_Builder b, _ShieldCtx c, _Opts o) {
  const hw = 0.17, top = 0.25, bot = -0.26, sh = top - hw;
  return _plateShape(
    b,
    c,
    o,
    outline: [
      (-hw, bot),
      (hw, bot),
      (hw, sh),
      for (var k = 1; k < 10; k++)
        (hw * math.cos(k * math.pi / 10), sh + hw * math.sin(k * math.pi / 10)),
      (-hw, sh),
    ],
    centre: (0, (top + bot) / 2),
    n: 30,
    rings: const [0.7, 0.45, 0.2],
    bulge: (a, u) => 0.045 * (1 - (a / hw) * (a / hw)).clamp(0.0, 1.0),
  );
}

// ---- bosses (each on [base], on the face)

double _noBoss(_Builder b, Vector3 base, _Opts o) => 0;

/// A stepped cap with a jewel at its top (the first round shield's, on
/// any other).
double _steppedBoss(_Builder b, Vector3 base, _Opts o) {
  final s = o['size'], h = o['height'];
  final tip = o.material('tip') ?? _gem;
  const n = 10;
  // (Its foot is seated on the face where it is: it starts on it.)
  final prof = [
    (0.078 * s, 0.0),
    (0.078 * s, 0.0),
    (0.052 * s, 0.032 * h),
    (0.0, 0.048 * h),
  ];
  Vector3 at(int k, double r, double x) {
    final a = (k + 0.5) * 2 * math.pi / n;
    return base + Vector3(x, r * math.cos(a), r * math.sin(a));
  }

  for (var k = 0; k < n; k++) {
    for (var j = 0; j + 1 < prof.length; j++) {
      final (r0, x0) = prof[j];
      final (r1, x1) = prof[j + 1];
      b.face(
        [at(k, r0, x0), at(k + 1, r0, x0), at(k + 1, r1, x1), at(k, r1, x1)],
        j == 2 ? tip : _metal,
        inside: base - Vector3(0.05, 0, 0),
        tone: j == 0 ? 0.75 : (j == 1 ? 0.55 : 0.3),
      );
    }
  }
  return 0.048 * h;
}

/// A cut jewel (the first kite shield's, on any other).
double _jewelBoss(_Builder b, Vector3 base, _Opts o) {
  final s = o['size'], h = o['height'];
  // Its girdle lies on the face (seated: it sorts in front of the face,
  // and its back half, which would be inside, is left out).
  // (Its back point stays within the plate, however tall its front, and
  // however thin the plate: the back follows the face's curve, a plate's
  // thickness behind it.)
  b.jewel(
    base,
    Vector3(0.03 * h, 0, 0),
    Vector3(0, 0.07 * s, 0),
    Vector3(0, 0, 0.045 * s),
    _gem,
    back: Vector3(-math.min(0.03 * h, 0.003), 0, 0),
  );
  return 0.036 * h;
}

double _domeBoss(_Builder b, Vector3 base, _Opts o) {
  final h = 0.06 * o['height'];
  _boss(b, base, 0.06 * o['size'], h, tip: o.material('tip') ?? _gem);
  return h;
}

double _plateBoss(_Builder b, Vector3 base, _Opts o) {
  final h = 0.022 * o['height'];
  _boss(b, base, 0.05 * o['size'], h, n: 8, tip: o.material('tip') ?? _metal);
  return h;
}

double _capBoss(_Builder b, Vector3 base, _Opts o) {
  final h = 0.018 * o['height'];
  _boss(
    b,
    base,
    0.028 * o['size'],
    h,
    n: 8,
    flange: false,
    tip: o.material('tip') ?? _gem,
  );
  return h;
}

// ---- extras

/// Riveted bars across the middle, either side of the boss.
void _barsExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final r = s.hw;
  for (final (a0, a1) in [(-0.845, -0.289), (0.289, 0.845)]) {
    _faceBar(
      b,
      s.on,
      (a0 * r, s.cy),
      (a1 * r, s.cy),
      studs: 1,
      boss: (0, s.cy),
      near: 0.45 * r,
    );
  }
}

/// Riveted spokes out from the boss.
void _spokesExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final r = math.min(s.hw, (s.top - s.bot) / 2);
  final n = o.i('spokes');
  for (var i = 0; i < n; i++) {
    final ang = 0.6 + i * 2 * math.pi / n;
    final ca = math.cos(ang), sa = math.sin(ang);
    _faceBar(
      b,
      s.on,
      (ca * 0.3 * r, s.cy + sa * 0.3 * r),
      (ca * 0.853 * r, s.cy + sa * 0.853 * r),
      w: 0.022,
      studs: 0,
      boss: (0, s.cy),
      near: 0.5 * r,
    );
  }
}

/// A short stub of a gun barrel out of the boss, a ring at its mouth
/// (short enough that it never gets in the way of the shield).
void _barrelExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final base = s.centre;
  final x0 = base.x + bossTop * 0.727, len = 0.05 * o['barrel'];
  final y = base.y, z = base.z;
  b.rod(
    Vector3(x0, y, z),
    Vector3(x0 + len, y, z),
    0.016,
    _metal,
    sides: 8,
    tone: 0.35,
  );
  b.rod(
    Vector3(x0 + len - 0.005, y, z),
    Vector3(x0 + len + 0.012, y, z),
    0.021,
    _metal,
    sides: 8,
    tone: 0.2,
    caps: false,
  );
  // The mouth: dark inside a thin lip.
  b.face(
    [
      for (var k = 0; k < 8; k++)
        Vector3(
          x0 + len + 0.012,
          y + 0.012 * math.cos((k + 0.5) * math.pi / 4),
          z + 0.012 * math.sin((k + 0.5) * math.pi / 4),
        ),
    ],
    _black,
    inside: Vector3(0, y, z),
  );
  b.face(
    [
      for (var k = 0; k < 8; k++)
        Vector3(
          x0 + len + 0.0118,
          y + 0.021 * math.cos((k + 0.5) * math.pi / 4),
          z + 0.021 * math.sin((k + 0.5) * math.pi / 4),
        ),
    ],
    _metal,
    inside: Vector3(0, y, z),
    tone: 0.1,
  );
}

/// How far the stick's middle stands off the face where it stands out
/// most: its radius, so it lies on the face there (standing clear of it
/// by a hair, it touched the rim at its ends and closed a thin slit of
/// background between it and the face, seen from the side).
const _stickOff = 0.009;

/// A stick standing through the shield out of both ends, a tuft at the
/// top.
void _stickExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final lo = s.on(0, s.bot + 0.05), hi = s.on(0, s.top - 0.05);
  // (Clear of the face all the way along: a ridge or dome between its
  // ends would bury its middle.)
  var lift = 0.0;
  for (var i = 0; i <= 16; i++) {
    final t = i / 16;
    final u = s.bot + 0.05 + (s.top - s.bot - 0.1) * t;
    final line = lo.x + (hi.x - lo.x) * t;
    lift = math.max(lift, s.on(0, u).x - line);
  }
  lo.x += lift;
  hi.x += lift;
  // (In short lengths: one long piece lying along the face would sort
  // as if all of it were at its middle.)
  final a = Vector3(lo.x + _stickOff, s.bot - 0.06, 0);
  final z = Vector3(hi.x + _stickOff, s.top + 0.07, 0);
  const n = 8;
  for (var i = 0; i < n; i++) {
    b.rod(
      a + (z - a) * (i / n),
      a + (z - a) * ((i + 1) / n),
      0.009,
      _wrap,
      sides: 5,
      caps: i == 0 || i == n - 1,
    );
  }
  b.jewel(
    Vector3(hi.x + _stickOff, s.top + 0.09, 0),
    Vector3(0, 0.035, 0),
    Vector3(0.014, 0, 0),
    Vector3(0, 0, 0.016),
    _gem,
  );
}

/// Glints in a pair of eyes.
void _eyesExtra(_Builder b, _ShieldOn s, _Opts o, double bossTop) {
  final k = o['eyeSize'];
  final mid = (s.top + s.bot) / 2;
  // Clear of a boss on a narrow shield.
  final x = bossTop > 0
      ? math.max(0.38 * s.hw, math.min(0.09, 0.7 * s.hw))
      : 0.38 * s.hw;
  for (final side in [1.0, -1.0]) {
    final p = s.on(side * x, mid + 0.13 * (s.top - s.bot) / 2);
    // (In front of the faces it is set on from any side they are seen
    // from, however broad: else half lost under them.)
    final out = Vector3(1, 0, 0);
    b.tagged(
      b.slot,
      role: b.role,
      lift: (out, math.max(0.025, b.liftOver(p, out, 0.016 * k))),
      // (Its girdle on the faces as built, not sunk where they curve up.)
      () => b.with_(
        warp: (q) {
          final f = b.frontAt(q.y, q.z);
          return f == null || f <= p.x ? q : q + Vector3(f - p.x, 0, 0);
        },
        () => b.jewel(
          p,
          Vector3(0.014 * k, 0, 0),
          Vector3(0, 0.016 * k, 0),
          Vector3(0, 0, 0.016 * k),
          _gem,
        ),
      ),
    );
  }
}

// ---- faces (painted)

/// Ten wedges of the two colours, turn about.
int _pinwheel(double x, double y, WeaponColors c) {
  final a = math.atan2(-x, y);
  final k = ((a < 0 ? a + 2 * math.pi : a) / (2 * math.pi) * 10).floor();
  return k.isEven ? _rgb(c.main) : _rgb(c.second);
}

/// Quarters of the two colours, a shade darker below.
int _quarters(double x, double y, WeaponColors c) {
  final q = -x * (y * 0.3825 + 0.0025) > 0;
  final base = q ? c.second : c.main;
  return y < 0 ? _darker(base, 0.12) : _rgb(base);
}

int _plain(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  return _mix(c.main, 0xFFFFFFFF, math.max(0.0, 0.18 - r * 0.2));
}

/// The first mosaic: fifteen tiny tiles across, a square of stepped bars
/// and a ring round a tiled middle.
int _mosaicFine(double x, double y, WeaponColors c) {
  const cells = 15;
  final i = ((x + 1) * cells / 2).floor(), j = ((y + 1) * cells / 2).floor();
  final fx = (x + 1) * cells / 2 - i, fy = (y + 1) * cells / 2 - j;
  final grout = fx < 0.14 || fy < 0.14;
  final rr = math.sqrt(x * x + y * y);
  final ax = x.abs(), ay = y.abs();
  final int base;
  if (rr < 0.22) {
    base = c.gem;
  } else if (rr < 0.34) {
    base = c.second;
  } else if (rr < 0.4) {
    base = c.metal;
  } else if ((ax > 0.5 && ax < 0.64 && ay < 0.64) ||
      (ay > 0.5 && ay < 0.64 && ax < 0.64)) {
    base = c.second;
  } else if ((ax < 0.08 || ay < 0.08) && rr < 0.5) {
    base = c.gem;
  } else if (ax > 0.64 && ay > 0.64 && (ax - ay).abs() < 0.12) {
    base = c.second;
  } else {
    base = c.main;
  }
  final k = _hash(i, j);
  final tile = _mix(
    base,
    k < 0.5 ? 0xFFFFFFFF : 0xFF14101E,
    (k - 0.5).abs() * 0.4,
  );
  return grout ? _darker(base, 0.45) : tile;
}

int _mosaic(double x, double y, WeaponColors c) {
  // Nine big tiles across: a stone in the middle, a ring of eight round
  // it, arms out to the rim and the diagonals picked out.
  const cells = 9;
  final i = ((x + 1) * cells / 2).floor(), j = ((y + 1) * cells / 2).floor();
  final fx = (x + 1) * cells / 2 - i, fy = (y + 1) * cells / 2 - j;
  final grout = fx < 0.15 || fy < 0.15;
  final di = (i - 4).abs(), dj = (j - 4).abs();
  final int base;
  if (di == 0 && dj == 0) {
    base = c.gem;
  } else if (di <= 1 && dj <= 1) {
    base = c.second;
  } else if (di == 0 || dj == 0) {
    base = c.gem;
  } else if (di == dj) {
    base = c.metal;
  } else {
    base = c.main;
  }
  final k = _hash(i, j);
  final tile = _mix(
    base,
    k < 0.5 ? 0xFFFFFFFF : 0xFF14101E,
    (k - 0.5).abs() * 0.4,
  );
  return grout ? _darker(base, 0.45) : tile;
}

int _rings(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  final plank = ((x + 1) * 4).floor().isEven;
  final wood = plank ? _rgb(c.main) : _darker(c.main, 0.12);
  for (final ring in const [0.42, 0.62, 0.82]) {
    final d = (r - ring).abs();
    if (d < 0.045) {
      final a = math.atan2(y, x);
      final dot =
          ((a / (2 * math.pi) * 16) % 1.0 - 0.5).abs() < 0.12 && d < 0.03;
      return dot ? _rgb(c.metal) : _rgb(c.second);
    }
    if (d < 0.06) return _darker(c.main, 0.4);
  }
  if ((x * 4 + 4) % 1.0 < 0.06) return _darker(c.main, 0.35);
  return wood;
}

int _flutes(double x, double y, WeaponColors c) {
  // The grille above the middle.
  if (x.abs() < 0.2 && y > 0.3 && y < 0.6) {
    final gx = ((x + 0.2) / 0.4 * 4) % 1.0, gy = ((y - 0.3) / 0.3 * 3) % 1.0;
    return gx > 0.25 && gy > 0.25 ? 0x101014 : _rgb(c.metal);
  }
  if (x.abs() < 0.25 && y > 0.25 && y < 0.65) return _rgb(c.metal);
  final r = math.sqrt(x * x + y * y);
  final a = math.atan2(y, x) / (2 * math.pi) * 14;
  final f = a - a.floor();
  if (r > 0.3 && r < 0.36) return _rgb(c.second);
  if (f < 0.07) return _darker(c.second, 0.3);
  final rivet = r > 0.62 && r < 0.68 && (f - 0.5).abs() < 0.07;
  if (rivet) return _rgb(c.metal);
  // Each flute: light on one side, shadowed on the other.
  return f < 0.5
      ? _mix(c.main, 0xFFFFFFFF, 0.25 * (0.5 - f))
      : _mix(c.main, c.second, (f - 0.5) * 0.9);
}

int _cross(double x, double y, WeaponColors c) {
  // The bar sits high; the arms flare a little to their ends.
  const by = 0.28;
  final vw = 0.17 + 0.07 * y.abs(), hw = 0.16 + 0.07 * x.abs();
  final inCross = x.abs() < vw || (y - by).abs() < hw;
  final edge = x.abs() < vw + 0.05 || (y - by).abs() < hw + 0.05;
  if (inCross) {
    return (x.abs() < 0.03 && (y - by).abs() > hw) ||
            ((y - by).abs() < 0.03 && x.abs() > vw)
        ? _lighter(c.second, 0.3)
        : _rgb(c.second);
  }
  if (edge) return _darker(c.main, 0.55);
  return ((x + 3) * 5 % 1.0) < 0.08 ? _darker(c.main, 0.15) : _rgb(c.main);
}

int _sunburst(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  final a = math.atan2(y, x) / (2 * math.pi) * 8;
  final on = (a.floor()).isEven;
  if (r > 0.8 && r < 0.88) return _rgb(c.metal);
  return on ? _rgb(c.main) : _mix(c.main, c.second, 0.6);
}

int _framed(double x, double y, WeaponColors c) {
  final d = math.min(1 - x.abs(), 1 - y.abs());
  if (d > 0.1 && d < 0.15) return _rgb(c.second);
  if (d > 0.22 && d < 0.25) return _rgb(c.gem);
  // The spindle and wings.
  final ay = y.abs(), ax = x.abs();
  if (ay < 0.72 && ax < 0.16 * (1 - ay / 0.72) + 0.02) return _rgb(c.metal);
  if (_inPoly(ax, ay, const [
    (0.1, 0.05),
    (0.62, 0.38),
    (0.5, 0.42),
    (0.08, 0.2),
  ])) {
    return _rgb(c.second);
  }
  if (d > 0.25) {
    return ((y + 2) * 6 % 1.0) < 0.05 ? _darker(c.main, 0.2) : _rgb(c.main);
  }
  return _darker(c.main, 0.18);
}

int _chevron(double x, double y, WeaponColors c) {
  final d = _toLine(x, y, const [(-0.86, -0.42), (0.0, 0.36), (0.86, -0.42)]);
  if (d < 0.11) return _rgb(c.second);
  if (d < 0.15) return _rgb(c.metal);
  final r = math.sqrt(x * x + y * y);
  return _mix(c.main, 0xFFFFFFFF, math.max(0.0, 0.25 - r * 0.3));
}

int _hide(double x, double y, WeaponColors c) {
  // The lacing: two columns of short bars.
  if (x.abs() < 0.2 && y.abs() < 0.86) {
    final row = ((y + 1) * 9) % 1.0;
    if (row < 0.55 && x.abs() > 0.03) return _rgb(c.metal);
    return _darker(c.second, 0.2);
  }
  var patch = false;
  for (final (px, py, r) in const [
    (-0.6, 0.55, 0.42),
    (0.55, 0.1, 0.5),
    (-0.45, -0.35, 0.38),
    (0.5, -0.7, 0.3),
    (0.4, 0.75, 0.25),
  ]) {
    final dx = x - px, dy = (y - py) * 1.6;
    final wob = 0.06 * math.sin(x * 9 + y * 7);
    if (dx * dx + dy * dy < (r + wob) * (r + wob)) patch = true;
  }
  return patch ? _rgb(c.second) : _rgb(c.main);
}

int _coil(double x, double y, WeaponColors c) {
  final r = math.sqrt(x * x + y * y);
  final a = math.atan2(y, x);
  final band = ((r * 14) % 1.0) < 0.5;
  final ray =
      ((a / (2 * math.pi) * 6 + 0.25) % 1.0 - 0.5).abs() < 0.16 * r + 0.02;
  final base = ray && r > 0.22 && r < 0.94 ? c.second : c.main;
  return band ? _rgb(base) : _darker(base, 0.22);
}

int _comet(double x, double y, WeaponColors c) {
  final d = _toSeg(x, y, -0.55, -0.85, 0.75, 0.95);
  final along = ((x + 0.55) / 1.3).clamp(0.0, 1.0);
  if (d < 0.05 + 0.12 * along) return d < 0.035 ? _rgb(c.gem) : _rgb(c.second);
  for (final (sx, sy, r) in const [
    (-0.5, 0.35, 0.22),
    (0.5, -0.4, 0.26),
    (-0.15, -0.65, 0.16),
  ]) {
    if (_star(x, y, sx, sy, r)) return _rgb(c.second);
  }
  return _rgb(c.main);
}

int _lozenge(double x, double y, WeaponColors c) {
  final d = x.abs() / 0.5 + (y + 0.05).abs() / 0.68;
  if (d < 0.42) return _rgb(c.gem);
  if (d < 0.52) return _rgb(c.metal);
  if (d < 1) return _rgb(c.second);
  if (d < 1.08) return _rgb(c.metal);
  if ((x.abs() - 0.62).abs() < 0.03) return _darker(c.main, 0.3);
  return _rgb(c.main);
}

int _badge(double x, double y, WeaponColors c) {
  // The badge: a shield shape high up, banded on the slant.
  final bx = x / 0.62, by = (y - 0.3) / 0.5;
  final inBadge =
      bx.abs() < 1 && by < 0.8 && (by > 0 || bx.abs() < math.sqrt(1 - by * by));
  if (inBadge) {
    final edge =
        bx.abs() > 0.88 ||
        by > 0.68 ||
        (by < 0 && bx.abs() > math.sqrt(1 - by * by) - 0.12);
    if (edge) return _rgb(c.metal);
    final band = ((bx - by) * 2.2 + 10) % 1.0 < 0.5;
    return band ? _rgb(c.second) : _rgb(c.gem);
  }
  if (x.abs() < 0.07) return _lighter(c.main, 0.15);
  return _rgb(c.main);
}

int _beast(double x, double y, WeaponColors c) {
  final ax = x.abs();
  // Eyes.
  final ex = (ax - 0.38) / 0.24, ey = (y - 0.13) / 0.17;
  final e = ex * ex + ey * ey;
  if (e < 1) return e < 0.3 ? _rgb(c.gem) : _rgb(c.second);
  if (e < 1.5) return _rgb(c.metal);
  // Brows, slanting down to the middle.
  if (_toSeg(ax, y, 0.12, 0.3, 0.7, 0.5) < 0.07) return _rgb(c.metal);
  // Nose.
  if (_inPoly(x, y, const [(-0.12, -0.12), (0.12, -0.12), (0.0, 0.08)])) {
    return _rgb(c.metal);
  }
  // The mouth and its teeth.
  if (ax < 0.66 && y < -0.24 && y > -0.74) {
    final tx = ((x + 0.66) / 1.32 * 7) % 1.0;
    final tooth = (tx - 0.5).abs() * 2;
    if (y > -0.24 - 0.22 * (1 - tooth)) return _rgb(c.second);
    if (y < -0.74 + 0.18 * (1 - tooth)) return _rgb(c.second);
    return 0x14101E;
  }
  if (ax < 0.72 && y < -0.2 && y > -0.8) return _rgb(c.metal);
  // The mane: rays round the edge.
  final r = math.sqrt(x * x + y * y);
  final a = math.atan2(y, x) / (2 * math.pi) * 22;
  if (r > 0.82 && (a % 1.0) < 0.45) return _darker(c.main, 0.3);
  return _rgb(c.main);
}
