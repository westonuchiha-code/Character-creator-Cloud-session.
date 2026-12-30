import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'body.dart';
import 'layer.dart' show torsoOutlineAt;
import 'mesh.dart';
import 'parts.dart';
import 'spec.dart';
import 'wardrobe/hats.dart' show HatBuilder;

part 'hair_styles.dart';

const _n = 12;
const _w = Wt(FJ.head);

/// What hangs from one side of the hair's lower edge: a pointed clump
/// reaching [tipY] (head heights above the chin), flaring [flare] outward,
/// its point pushed [shift] along the edge.
class _Clump {
  const _Clump(this.tipY, {this.flare = 0, this.shift = 0});
  final double tipY, flare, shift;
}

/// What a hair style tells the rest of the character once built: where
/// its caps cover the scalp (the head's facets there are never seen, and
/// left out, so they cannot sort over hair lying close on them), and
/// named points accessories can be fixed onto ([attach]): `crown`,
/// `left` and `right` (above the ears), `nape`, `tie0`, `tie1`... (the
/// root of each tail or bun) and the fringe band, `fringe0`..`fringe4`
/// from the figure's right temple to its left. All in metres, on the
/// head joint.
class HairFit {
  HairFit._();

  /// A style with nothing measured (nothing covered).
  static final none = HairFit._();

  final _caps = <List<double>>[];
  final attach = <String, Vector3>{};

  /// The caps' lower edges (head heights, per twelfth of a turn from the
  /// back).
  List<List<double>> get caps => List.unmodifiable(_caps);

  /// Runs [build] (that builds hair) and returns what the hair it built
  /// says about itself.
  static HairFit collect(void Function() build) {
    final outer = _fitSink;
    final fit = _fitSink = HairFit._();
    try {
      build();
    } finally {
      _fitSink = outer;
    }
    for (final h in fit._hairs) {
      h._finish(fit);
    }
    fit._hairs.clear();
    return fit;
  }

  final _hairs = <_Hair>[];

  /// Whether a facet of the head with [corners] (and the middles of its
  /// edges) lies wholly under a cap of hair.
  bool hides(FacetSpec s, List<Vector3> corners) {
    if (_caps.isEmpty) return false;
    final hh = s.head.height;
    bool under(Vector3 p) {
      final y = (p.y - s.chinY) / hh;
      final a = math.atan2(p.x, -(p.z - s.headZ)) * _n / (2 * math.pi);
      for (final e in _caps) {
        if (y >= _edgeAt(e, a) + 0.05) return true;
      }
      return false;
    }

    final n = corners.length;
    for (var i = 0; i < n; i++) {
      if (!under(corners[i])) return false;
      if (!under((corners[i] + corners[(i + 1) % n]) * 0.5)) return false;
    }
    return true;
  }
}

HairFit? _fitSink;

/// The height of a lower edge [edgeY] (per step) at [a] steps round.
double _edgeAt(List<double> edgeY, double a) {
  final k = (a % _n + _n) % _n, i = k.floor();
  final e0 = edgeY[i % _n], e1 = edgeY[(i + 1) % _n];
  return e0 + (e1 - e0) * (k - i);
}

/// A cap of hair over the skull built by [_Hair.dome]: its lower edge,
/// and the shell itself, for what is laid on it to start from.
class _Cap {
  _Cap(this.h, this.edgeY, this.pad, this.topY, this.clear);
  final _Hair h;
  final List<double> edgeY;
  final double pad, topY, clear;

  /// The lower edge's points (one per step, round from the back).
  late final List<int> edge;

  double edgeAt(double a) => _edgeAt(edgeY, a);

  /// How far off the head the shell stands at [a] steps round, [y] head
  /// heights up: close at its edge, its full [pad] a little above it.
  double padAt(double a, double y) {
    final t = ((y - edgeAt(a)) / 0.12).clamp(0.0, 1.0);
    return clear + (pad - clear) * t * t * (3 - 2 * t);
  }

  /// The shell at [y] head heights, out from the middle of the head's
  /// section there toward ([x], [z]), [extra] metres further out.
  Vector3 toward(double x, double z, double y, [double extra = 0]) {
    final s = h.s, hh = h.hh;
    final a = math.atan2(x, -(z - s.headZ)) * _n / (2 * math.pi);
    final p = padAt(a, y) + extra;
    const base = 0.84;
    final yy = math.min(y, topY - 1e-4);
    if (yy <= base) return h.onHead(Vector3(x, s.chinY + yy * hh, z), p);
    // Over the crown: a quarter ellipse from the section at [base].
    final ((bx, bz), (sx, sz)) = headSurfaceToward(s, base, x, z);
    final r0 = math.sqrt((sx - bx) * (sx - bx) + (sz - bz) * (sz - bz));
    final e = ((yy - base) / (topY - base)).clamp(0.0, 1.0);
    final f = math.sqrt(1 - e * e) * (r0 + p) / math.max(r0, 1e-9);
    final q = Vector3(
      bx + (sx - bx) * f,
      s.chinY + yy * hh,
      bz + (sz - bz) * f,
    );
    final (out, head) = h._reach(q);
    return out >= head + p ? q : h.onHead(q, p);
  }

  /// The shell at [k] steps round (as [_Hair.around] counts them).
  Vector3 at(double k, double y, [double extra = 0]) {
    final d = h.around(k, 0.72, 0);
    return toward(d.x, d.z, y, extra);
  }

  /// Whether [p] is inside the shell.
  bool holds(Vector3 p) {
    final s = h.s;
    final y = (p.y - s.chinY) / h.hh;
    final a = math.atan2(p.x, -(p.z - s.headZ)) * _n / (2 * math.pi);
    if (y < edgeAt(a) - 0.02 || y >= topY) return false;
    final q = toward(p.x, p.z, y);
    final (cx, cz) = _mid(y, p.x, p.z);
    double d(double x, double z) =>
        math.sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz));
    return d(p.x, p.z) < d(q.x, q.z);
  }

  (double, double) _mid(double y, double x, double z) {
    final ((cx, cz), _) = headSurfaceToward(h.s, y, x, z);
    return (cx, cz);
  }
}

class _Hair {
  _Hair(this.b, this.s) {
    _fitSink?._hairs.add(this);
  }
  final FacetBuilder b;
  final FacetSpec s;
  double get hh => s.head.height;
  Vector3 get centre => Vector3(0, s.chinY + hh * 0.6, 0);

  /// The cap the style is built over (the last [dome]), if it has one.
  _Cap? cap;

  /// The edges of every closed cap of hair it built (see [HairFit]).
  final _covers = <List<double>>[];

  /// The roots of its tails and buns, and its spikes' feet so far.
  final _ties = <Vector3>[];
  final _feet = <(Vector3, double)>[];

  /// What it tells [fit] once built.
  void _finish(HairFit fit) {
    fit._caps.addAll(_covers);
    final c = cap;
    Vector3 on(double k, double y, double out) =>
        c != null ? c.at(k, y, out) : scalpAlong(around(k, y, 0) - _mid, out);
    fit.attach['crown'] = c != null
        ? c.toward(0, s.headZ - 0.02 * hh, c.topY - 0.01)
        : scalpAlong(Vector3(0, 1, -0.05), 0.01 * hh);
    fit.attach['left'] = on(3, 0.8, 0.01 * hh);
    fit.attach['right'] = on(9, 0.8, 0.01 * hh);
    fit.attach['nape'] = on(0, (c?.edgeAt(0) ?? 0.5) + 0.08, 0.01 * hh);
    for (var i = 0; i < 5; i++) {
      final k = 4.6 + 0.7 * i;
      fit.attach['fringe$i'] = on(k, (c?.edgeAt(k) ?? 0.8) + 0.06, 0.01 * hh);
    }
    for (final (i, t) in _ties.indexed) {
      fit.attach['tie$i'] = t;
    }
  }

  /// The middle of the head, where [scalpAlong] looks out from.
  Vector3 get _mid => Vector3(0, s.chinY + 0.6 * hh, s.headZ);

  /// Whether [p] is inside the head's own facets.
  bool insideHead(Vector3 p) {
    final y = (p.y - s.chinY) / hh;
    if (y < 0 || y > 0.999) return false;
    final (at, head) = _reach(p);
    return at < head;
  }

  /// Whether [p] is inside the head or the cap of hair over it.
  bool insideHair(Vector3 p) => insideHead(p) || (cap?.holds(p) ?? false);

  /// Out from the middle of the head along [dir]: the outside of the head
  /// (or the cap of hair over it, with [hair]), [pad] metres further out.
  Vector3 scalpAlong(Vector3 dir, double pad, {bool hair = false}) {
    final d = dir.normalized(), o = _mid;
    var lo = 0.0, hi = 1.6 * hh;
    for (var i = 0; i < 22; i++) {
      final m = (lo + hi) / 2;
      final q = o + d * m;
      if (hair ? insideHair(q) : insideHead(q)) {
        lo = m;
      } else {
        hi = m;
      }
    }
    return o + d * (hi + pad);
  }

  /// [p] (metres) seated on what is under it, looking out from the middle
  /// of the head: [inset] metres into the cap (or the scalp, with no cap
  /// there) — but only if it was meant to lie on it (within [reach] head
  /// heights of it); else as it is.
  Vector3 seat(Vector3 p, double inset, {double reach = 0.16}) {
    final q = scalpAlong(p - _mid, -inset, hair: true);
    if ((q - p).length > reach * hh + inset) return p;
    return q;
  }

  /// The locks laid so far (triangles, metres), for the next to lie over.
  final _laid = <List<Vector3>>[];

  /// Keeps [poly] (corner points) as laid hair.
  void lay(List<Vector3> poly) {
    for (var k = 1; k + 1 < poly.length; k++) {
      _laid.add([poly[0], poly[k], poly[k + 1]]);
    }
  }

  /// [p] lying over the locks laid before it: if one of them is just
  /// outside it (or less than [gap] metres inside), out from the middle
  /// of the head to [gap] beyond it. Locks stack outward in the order
  /// they are laid, instead of cutting through each other.
  Vector3 over(Vector3 p, double gap) {
    final o = _mid, d = p - o;
    final len = d.length;
    if (len < 1e-9) return p;
    final dir = d / len;
    var far = -1.0;
    for (final t in _laid) {
      final h = _rayHit(o, dir, t[0], t[1], t[2]);
      if (h != null && h > len - gap && h < len + 0.08 * hh && h > far) {
        far = h;
      }
    }
    return far < 0 ? p : o + dir * (far + gap);
  }

  /// [p] pushed out from the middle of the head until it is at least
  /// [gap] metres outside the head and the cap of hair (a lock lies over
  /// the cap; it never cuts back into it).
  Vector3 clearOf(Vector3 p, double gap) {
    final d = p - _mid;
    if (d.length < 1e-9) return p;
    final q = scalpAlong(d, gap, hair: true);
    return (q - _mid).length > d.length ? q : p;
  }

  /// A point round the head at [angle] steps of 12 from the back (by the
  /// figure's left to the front), [y] head heights up, [pad] metres off the
  /// skull. Below the eyes hair hangs straight instead of following the jaw.
  Vector3 around(double angle, double y, double pad, {double square = 0.2}) {
    final (w, f, bk) = headOutline(s, math.max(y, 0.5));
    final a = 2 * math.pi * angle / _n;
    var sx = math.sin(a), sz = -math.cos(a);
    final e = 1 - 0.7 * square;
    sx = sx.sign * math.pow(sx.abs(), e);
    sz = sz.sign * math.pow(sz.abs(), e);
    return Vector3(
      sx * (w + pad),
      s.chinY + y * hh,
      sz * ((sz > 0 ? f : bk) + pad),
    );
  }

  (double, double) tx(double u, double v) => Tex.hair.at(u, v);

  /// How far [p] is from the middle of the head's section at its height,
  /// and how far the head's own surface is that way (metres).
  (double, double) _reach(Vector3 p) {
    final ((cx, cz), (sx, sz)) = headSurfaceToward(
      s,
      (p.y - s.chinY) / hh,
      p.x,
      p.z,
    );
    double d(double x, double z) =>
        math.sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz));
    return (d(p.x, p.z), d(sx, sz));
  }

  /// Closes what is left between a shell's lower edge [rim] (a ring of
  /// [_n] points round the head) and the head, where [tuck] could not
  /// bring it down onto it (low at the nape, under the bulge of the back
  /// of the skull): an under side from the edge in to the head, in the
  /// picture's row [v] (the edge's own), only where the gap is more than
  /// [gap] head heights. [closed]: the ring goes all the way round (else:
  /// an edge from end to end).
  void seal(
    List<int> rim, {
    double v = 0.42,
    double gap = 0.012,
    bool closed = true,
  }) {
    final cl = 0.006 * hh;
    final inner = <int?>[
      for (final i in rim)
        () {
          final p = b.pos(i);
          final (at, head) = _reach(p);
          if (at - head <= gap * hh) return null;
          return b.vert(onHead(p, cl), _w);
        }(),
    ];
    final n = rim.length;
    for (var k = 0; k < (closed ? n : n - 1); k++) {
      final k1 = (k + 1) % n;
      final a = inner[k], c = inner[k1];
      if (a == null && c == null) continue;
      final u0 = k / n, u1 = (k + 1) / n;
      final pa = b.pos(rim[k]), pc = b.pos(rim[k1]);
      final under = Vector3(0, (pa.y + pc.y) / 2 + 0.6 * hh, s.headZ);
      b.polyFacing(
        [rim[k], rim[k1], ?c, ?a],
        [
          tx(u0, v),
          tx(u1, v),
          if (c != null) tx(u1, math.min(v + 0.04, 0.99)),
          if (a != null) tx(u0, math.min(v + 0.04, 0.99)),
        ],
        under,
      );
    }
  }

  /// The point of the head's own facets [pad] metres off them at the
  /// height of [p], out from the middle of the head's section there
  /// toward [p].
  Vector3 onHead(Vector3 p, [double pad = 0]) {
    final y = (p.y - s.chinY) / hh;
    final ((cx, cz), (hx, hz)) = headSurfaceToward(s, y, p.x, p.z);
    final d = math.sqrt((hx - cx) * (hx - cx) + (hz - cz) * (hz - cz));
    final f = (d + pad) / math.max(d, 1e-9);
    return Vector3(cx + (hx - cx) * f, p.y, cz + (hz - cz) * f);
  }

  /// [rim], a point of the lower edge of a shell of hair, brought in onto
  /// the head (to [clear] metres off it): as close as it can come while
  /// the shell from it up to [next] (the shell's next point above it)
  /// stays clear of the head. A shell's edge standing off the head leaves
  /// a gap that shows the inside of the hair, or the background through
  /// it, from below and from the side.
  Vector3 tuck(Vector3 rim, Vector3 next, {double? clear}) {
    final cl = clear ?? 0.006 * hh;
    bool clearOf(Vector3 r) {
      for (var i = 0; i <= 8; i++) {
        final q = r + (next - r) * (i / 10);
        final (at, head) = _reach(q);
        if (at < head + cl - 1e-6) return false;
      }
      return true;
    }

    final (at, head) = _reach(rim);
    if (at <= head + cl) return rim;
    // Straight in toward the middle of the head at its height.
    final inner = onHead(rim, cl);
    if (clearOf(inner)) return inner;
    var lo = 0.0, hi = 1.0;
    for (var i = 0; i < 14; i++) {
      final m = (lo + hi) / 2;
      if (clearOf(inner + (rim - inner) * m)) {
        hi = m;
      } else {
        lo = m;
      }
    }
    return inner + (rim - inner) * hi;
  }

  /// The cap of hair over the skull: a shell following the head's own
  /// facets [pad] metres off them (close on them at its lower edge, so
  /// no gap shows under it), its lower edge at [edgeY] per step, rounding
  /// over the crown to [topY]. Returns it: what is laid on it starts
  /// from it ([seat], [clearOf]). ([shoulder] and [shoulderY] are no
  /// longer used: the shell follows the head.)
  _Cap dome(
    List<double> edgeY,
    double pad, {
    double topY = 1.08,
    double shoulder = 0.8,
    double shoulderY = 0.95,
    Vector3? topShift,
    bool dark = false,
  }) {
    final c = _Cap(this, edgeY, pad, topY, 0.008 * hh);
    // (Rings from the edge up: one at the bulge of the back of the head,
    // one where the crown begins to round over.)
    const ts = [0.0, 0.36, 0.7];
    final ys = [
      for (var k = 0; k < _n; k++)
        [for (final t in ts) edgeY[k] + (topY - edgeY[k]) * t],
    ];
    final rings = [
      for (var i = 0; i < ts.length; i++)
        [for (var k = 0; k < _n; k++) b.vert(c.at(k.toDouble(), ys[k][i]), _w)],
    ];
    c.edge = rings.first;
    final top = b.vert(
      c.toward(0, s.headZ - 0.04 * hh, topY - 1e-3) +
          (topShift ?? Vector3.zero()),
      _w,
    );
    // (A dark dome takes the bottom of the picture: deep shade.)
    final v0 = dark ? 0.9 : 0.42,
        v1 = dark ? 0.84 : 0.16,
        v2 = dark ? 0.8 : 0.0;
    double v(int i) => i == 0 ? v0 : (i == 1 ? (v0 + v1) / 2 : v1);
    final inside = Vector3(0, s.chinY + 0.55 * hh, s.headZ);
    for (var k = 0; k < _n; k++) {
      final k1 = (k + 1) % _n;
      final u0 = k / _n, u1 = (k + 1) / _n;
      for (var i = 0; i + 1 < ts.length; i++) {
        b.polyFacing(
          [rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]],
          [tx(u0, v(i)), tx(u1, v(i)), tx(u1, v(i + 1)), tx(u0, v(i + 1))],
          inside,
        );
      }
      b.polyFacing(
        [rings.last[k], rings.last[k1], top],
        [tx(u0, v1), tx(u1, v1), tx((u0 + u1) / 2, v2)],
        inside,
      );
    }
    seal(c.edge, v: v0);
    cap = c;
    _covers.add(edgeY);
    return c;
  }

  /// A skin of hair (or a bald scalp's shadow) on the skull itself: from
  /// its edge at [edgeY] (per step, head heights) up the head's own
  /// facets [pad] metres off them, then rounding over the crown to
  /// [topY], so the head is round (its facets come to a point there).
  /// The picture runs as a [dome]'s does.
  void skull(List<double> edgeY, double pad, {double topY = 1.04}) {
    _covers.add(edgeY);
    const base = 0.84, mid = 0.972;
    const ts = [0.0, 0.3, 0.55, 0.75, 0.9];
    Vector3 at(int k, double y) {
      final dir = around(k.toDouble(), 0.72, 0)..y = s.chinY + y * hh;
      if (y <= base) return onHead(dir, pad);
      // Over the crown: a quarter ellipse from the section at [base].
      final ((bx, bz), (sx, sz)) = headSurfaceToward(s, base, dir.x, dir.z);
      final r0 = math.sqrt((sx - bx) * (sx - bx) + (sz - bz) * (sz - bz));
      final e = ((y - base) / (topY - base)).clamp(0.0, 1.0);
      final f = math.sqrt(1 - e * e) * (r0 + pad) / math.max(r0, 1e-9);
      final p = Vector3(bx + (sx - bx) * f, dir.y, bz + (sz - bz) * f);
      // (Never inside the facets.)
      final (out, head) = _reach(p);
      return out >= head + pad ? p : onHead(p, pad);
    }

    double v(int k, double y) {
      final e = edgeY[k];
      if (y <= mid) return 0.42 + (0.16 - 0.42) * ((y - e) / (mid - e));
      return 0.16 * (topY - y) / (topY - mid);
    }

    final ys = [
      for (var k = 0; k < _n; k++)
        [for (final t in ts) edgeY[k] + (topY - edgeY[k]) * t],
    ];
    final rings = [
      for (var i = 0; i < ts.length; i++)
        [for (var k = 0; k < _n; k++) b.vert(at(k, ys[k][i]), _w)],
    ];
    final ((tx0, tz0), _) = headSurfaceToward(s, base, 0, 1);
    final top = b.vert(Vector3(tx0, s.chinY + topY * hh, tz0), _w);
    final inside = Vector3(0, s.chinY + 0.55 * hh, s.headZ);
    for (var k = 0; k < _n; k++) {
      final k1 = (k + 1) % _n;
      final u0 = k / _n, u1 = (k + 1) / _n;
      for (var i = 0; i + 1 < ts.length; i++) {
        b.polyFacing(
          [rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]],
          [
            tx(u0, v(k, ys[k][i])),
            tx(u1, v(k1, ys[k1][i])),
            tx(u1, v(k1, ys[k1][i + 1])),
            tx(u0, v(k, ys[k][i + 1])),
          ],
          inside,
        );
      }
      b.polyFacing(
        [rings.last[k], rings.last[k1], top],
        [
          tx(u0, v(k, ys[k].last)),
          tx(u1, v(k1, ys[k1].last)),
          tx((u0 + u1) / 2, 0),
        ],
        inside,
      );
    }
  }

  /// Hangs [clumps] (one per step, null: nothing) from [edge].
  void hang(List<int> edge, List<_Clump?> clumps, double pad) {
    for (var k = 0; k < _n; k++) {
      final c = clumps[k];
      if (c == null) continue;
      final k1 = (k + 1) % _n;
      final u0 = k / _n, u1 = (k + 1) / _n;
      final tipP = clearOf(
        around(k + 0.5 + c.shift, c.tipY, pad * 0.7 + c.flare * hh),
        0.01 * hh,
      );
      final tip = b.vert(tipP, _w);
      b.polyFacing(
        [edge[k], edge[k1], tip],
        [tx(u0, 0.42), tx(u1, 0.42), tx((u0 + u1) / 2, 0.72)],
        Vector3(0, tipP.y, 0),
      );
    }
  }

  /// A big flat clump with a ridge down its middle (two planes that catch
  /// the light differently): from [root] to the point [tip] (head heights
  /// from the chin's centre), [width] across at its widest, the ridge
  /// standing [ridge] off it; [bow] pushes the middle out from the head.
  void leaf(
    Vector3 root,
    Vector3 tip,
    double width, {
    double ridge = 0.05,
    double mid = 0.45,
    double rootW = 0.7,
    double bow = 0.03,
    double u = 0,
    bool back = true,
  }) {
    final o = Vector3(0, s.chinY, 0);
    // (Its root a little way into the cap it grows from; the rest lies
    // over the cap, never back into it.)
    final a = seat(o + root * hh, 0.012 * hh);
    final t = over(clearOf(o + tip * hh, 0.012 * hh), 0.012 * hh);
    final m0 = over(clearOf(a + (t - a) * mid, 0.02 * hh), 0.016 * hh);
    var n = Vector3(m0.x, 0, m0.z);
    if (n.length < 0.02 * hh) n = Vector3(0, 1, 0);
    n.normalize();
    final axis = (t - a).normalized();
    // Lean the outward direction off the leaf's own line.
    n = (n - axis * n.dot(axis));
    if (n.length < 0.05) n = Vector3(0, 1, 0) - axis * axis.y;
    n.normalize();
    final tan = axis.cross(n)..normalize();
    final m = m0 + n * (bow * hh);
    final w = width * hh / 2;
    final aL = b.vert(a - tan * (w * rootW), _w),
        aC = b.vert(a + n * (ridge * 0.5 * hh), _w),
        aR = b.vert(a + tan * (w * rootW), _w),
        mL = b.vert(m - tan * w, _w),
        mC = b.vert(m + n * (ridge * hh), _w),
        mR = b.vert(m + tan * w, _w),
        ti = b.vert(t, _w);
    final inside = m - n * (0.3 * hh);
    final u1 = u + 0.115, uc = u + 0.0575;
    b.polyFacing(
      [aL, aC, mC, mL],
      [tx(u, 0.06), tx(uc, 0.06), tx(uc, 0.55), tx(u, 0.55)],
      inside,
    );
    b.polyFacing(
      [aC, aR, mR, mC],
      [tx(uc, 0.06), tx(u1, 0.06), tx(u1, 0.55), tx(uc, 0.55)],
      inside,
    );
    b.polyFacing([mL, mC, ti], [tx(u, 0.55), tx(uc, 0.55), tx(uc, 1)], inside);
    b.polyFacing([mC, mR, ti], [tx(uc, 0.55), tx(u1, 0.55), tx(uc, 1)], inside);
    // Its back, in shade: a solid lock, not a card seen from behind.
    // (Not for one lying on the cap ([back] false): its back is never
    // seen, and so close under its front it would cut through it.)
    final outside = m + n * (0.6 * hh);
    if (back) {
      b.polyFacing(
        [aL, aR, mR, mL],
        [tx(u, 0.84), tx(u1, 0.84), tx(u1, 0.9), tx(u, 0.9)],
        outside,
      );
      b.polyFacing(
        [mL, mR, ti],
        [tx(u, 0.9), tx(u1, 0.9), tx(uc, 0.92)],
        outside,
      );
    }
    lay([b.pos(aL), b.pos(aR), b.pos(mR), b.pos(mL)]);
    lay([b.pos(mL), b.pos(mR), b.pos(ti)]);
    lay([b.pos(aC), b.pos(mC), b.pos(ti)]);
  }

  /// [leaf] on both sides of the head.
  void leaves(
    Vector3 root,
    Vector3 tip,
    double width, {
    double ridge = 0.05,
    double bow = 0.03,
    double u = 0,
    bool back = true,
  }) {
    leaf(root, tip, width, ridge: ridge, bow: bow, u: u, back: back);
    leaf(
      Vector3(-root.x, root.y, root.z),
      Vector3(-tip.x, tip.y, tip.z),
      width,
      ridge: ridge,
      bow: bow,
      u: u + 0.5,
      back: back,
    );
  }

  /// Whether [q] lies under the head, the cap or a lock laid so far (or
  /// less than [gap] metres over it), looking out from the middle of the
  /// head.
  bool _under(Vector3 q, double gap) {
    final d = q - _mid;
    final len = d.length;
    if (len < 1e-9) return true;
    final dir = d / len;
    if (insideHair(q - dir * gap)) return true;
    for (final l in _laid) {
      final h = _rayHit(_mid, dir, l[0], l[1], l[2]);
      if (h != null && h > len - gap && h < len + 0.08 * hh) return true;
    }
    return false;
  }

  /// How far a spike from [a] to [t] (its foot's corners [corners]) must
  /// move out sideways from the head, at most [lift] head heights, for
  /// its sides from [from] of the way along to lie clear ([_under]).
  Vector3 _lifted(
    List<Vector3> Function(Vector3) corners,
    Vector3 a,
    Vector3 t,
    int sides,
    double lift,
    double from,
  ) {
    var out = Vector3(a.x, 0, a.z - s.headZ);
    if (out.length < 1e-6) out = Vector3(0, 0, 1);
    out.normalize();
    final gap = 0.008 * hh;
    bool clear(double d) {
      final sh = out * d, c = corners(a + sh), tt = t + sh;
      for (var k = 0; k < sides; k++) {
        final c1 = c[(k + 1) % sides];
        for (final e in [c[k], (c[k] + c1) * 0.5]) {
          for (var i = 0; i <= 6; i++) {
            if (_under(e + (tt - e) * (from + (1 - from) * i / 7), gap)) {
              return false;
            }
          }
        }
      }
      return true;
    }

    if (clear(0)) return Vector3.zero();
    var lo = 0.0, hi = lift * hh;
    if (clear(hi)) {
      for (var i = 0; i < 12; i++) {
        final m = (lo + hi) / 2;
        if (clear(m)) {
          hi = m;
        } else {
          lo = m;
        }
      }
    }
    return out * hi;
  }

  /// A pointed chunk: [base] and [tip] in head heights from the chin's
  /// centre, [r] its half thickness at the base.
  void spike(
    Vector3 base,
    Vector3 tip,
    double r, {
    int sides = 4,
    double u = 0,
    double flat = 1,
    double thin = 1,
    double lift = 0,
    double from = 0.35,
    double split = 0,
  }) {
    final o = Vector3(0, s.chinY, 0);
    var t = o + tip * hh;
    // (Its foot set into the cap or the scalp it stands on, not floating
    // over it.)
    var a = seat(o + base * hh, r * hh * 0.3);
    // (Kept clear of the spikes beside it: its foot no wider than leaves
    // room for theirs.)
    for (final (f, fr) in _feet) {
      final d = (a - f).length / hh;
      if (d < (r + fr) * 0.9) r = math.max(r * 0.5, d * 0.9 - fr * 0.5);
    }
    _feet.add((a, r));
    final axis = (t - a).normalized();
    var side = axis.cross(Vector3(0, 0, 1));
    if (side.length < 0.2) side = axis.cross(Vector3(1, 0, 0));
    side.normalize();
    final up = side.cross(axis)..normalize();
    List<Vector3> corners(Vector3 a) => [
      for (var k = 0; k < sides; k++)
        () {
          final an = 2 * math.pi * (k + 0.5) / sides;
          return a +
              side * (math.cos(an) * r * hh * thin) +
              up * (math.sin(an) * r * hh * flat);
        }(),
    ];
    if (lift > 0) {
      // ([lift]: moved out sideways from the head, at most [lift] head
      // heights, until its sides from [from] of the way along lie outside
      // the head, the cap and the locks laid before it, instead of
      // cutting through them.)
      final d = _lifted(corners, a, t, sides, lift, from);
      a += d;
      t += d;
    }
    final ring = [for (final p in corners(a)) b.vert(p, _w)];
    final ti = b.vert(t, _w);
    for (var k = 0; k < sides; k++) {
      lay([b.pos(ring[k]), b.pos(ring[(k + 1) % sides]), t]);
    }
    // ([split]: its sides cut across that far along, so the short piece
    // by its foot, where it comes out through the hair it grows from, is
    // drawn in order on its own and the long rest clear of it.)
    final mid = split <= 0
        ? null
        : [for (final i in ring) b.vert(b.pos(i) + (t - b.pos(i)) * split, _w)];
    final vm = 0.3 + 0.65 * split;
    for (var k = 0; k < sides; k++) {
      final k1 = (k + 1) % sides;
      final u0 = u + 0.16 * k / sides, u1 = u + 0.16 * (k + 1) / sides;
      if (mid == null) {
        b.polyFacing(
          [ring[k], ring[k1], ti],
          [tx(u0, 0.3), tx(u1, 0.3), tx((u0 + u1) / 2, 0.95)],
          a,
        );
        continue;
      }
      final um0 = u0 + (u1 - u0) * split * 0.5,
          um1 = u1 - (u1 - u0) * split * 0.5;
      b.polyFacing(
        [ring[k], ring[k1], mid[k1], mid[k]],
        [tx(u0, 0.3), tx(u1, 0.3), tx(um1, vm), tx(um0, vm)],
        a,
      );
      b.polyFacing(
        [mid[k], mid[k1], ti],
        [tx(um0, vm), tx(um1, vm), tx((u0 + u1) / 2, 0.95)],
        a,
      );
    }
  }
}

/// Hair for [s]: big angular chunks, all on the head joint; built by its
/// registered part ([FacetParts.hairOf]). A hat goes into [hat] (it is
/// drawn one-sided, so its brim can have a dark under side).
void buildHair(FacetBuilder b, FacetBuilder hat, FacetSpec s) =>
    FacetParts.hairOf(s).build(b, hat, s);

/// The bob (Juno's).
void buildBobHair(FacetBuilder b, FacetBuilder hat, FacetSpec s) {
  final h = _Hair(b, s);
  final hh = s.head.height;
  // An under layer in deep shade, then big clumps over it: a fringe
  // swept from a parting on her left, long locks by the cheeks, a bob
  // that flips out at the back.
  h.dome(
    [0.3, 0.3, 0.34, 0.5, 0.74, 0.8, 0.82, 0.8, 0.74, 0.5, 0.34, 0.3],
    0.045 * hh,
    topY: 1.07,
    shoulder: 0.86,
    shoulderY: 0.98,
    dark: true,
  );
  h.leaf(Vector3(-0.2, 1.02, 0.1), Vector3(-0.47, 0.42, 0.3), 0.28, u: 0.5);
  h.leaf(Vector3(-0.05, 1.05, 0.17), Vector3(-0.36, 0.5, 0.42), 0.34, u: 0.14);
  h.leaf(Vector3(0.28, 1.02, 0.14), Vector3(0.42, 0.48, 0.38), 0.3, u: 0.38);
  h.leaf(Vector3(0.2, 1.04, 0.18), Vector3(0.17, 0.6, 0.5), 0.26, u: 0.26);
  h.leaf(Vector3(0.12, 1.05, 0.2), Vector3(-0.1, 0.56, 0.5), 0.36, u: 0.02);
  // Locks in front of the ears.
  h.leaves(
    Vector3(0.36, 0.98, -0.03),
    Vector3(0.53, 0.0, 0.07),
    0.27,
    ridge: 0.06,
    bow: 0.06,
    u: 0.02,
  );
  // The bob.
  h.leaves(
    Vector3(0.34, 0.98, -0.16),
    Vector3(0.66, 0.06, -0.26),
    0.4,
    ridge: 0.07,
    bow: 0.07,
    u: 0.14,
  );
  h.leaves(
    Vector3(0.18, 1.0, -0.3),
    Vector3(0.4, 0.0, -0.66),
    0.42,
    ridge: 0.07,
    bow: 0.08,
    u: 0.26,
  );
  h.leaf(
    Vector3(0, 1.02, -0.34),
    Vector3(0, -0.04, -0.72),
    0.42,
    ridge: 0.07,
    bow: 0.08,
    u: 0.38,
  );
  // A cowlick.
  h.spike(Vector3(0.1, 1.04, 0.0), Vector3(0.26, 1.2, 0.1), 0.07, sides: 3);
}

/// Swept clumps and spikes (Kei's).
void buildSpikesHair(FacetBuilder b, FacetBuilder hat, FacetSpec s) {
  final h = _Hair(b, s);
  final hh = s.head.height;
  // Cut short round the ears and the nape (the head's own side
  // picture); on top big clumps: a long fringe falling to his right
  // eye, wings swept back over the ears, a few fat spikes thrown up
  // and back.
  h.dome(
    [0.34, 0.36, 0.5, 0.6, 0.74, 0.8, 0.82, 0.8, 0.74, 0.6, 0.5, 0.36],
    0.05 * hh,
    topY: 1.07,
    shoulder: 0.86,
    shoulderY: 0.98,
    dark: true,
  );
  h.leaf(Vector3(-0.2, 1.03, 0.12), Vector3(-0.46, 0.52, 0.34), 0.3, u: 0.5);
  h.leaf(Vector3(-0.02, 1.05, 0.2), Vector3(-0.14, 0.5, 0.5), 0.36, u: 0.14);
  h.leaf(Vector3(0.16, 1.04, 0.2), Vector3(0.2, 0.64, 0.5), 0.3, u: 0.26);
  h.leaf(Vector3(0.3, 1.0, 0.1), Vector3(0.47, 0.6, 0.32), 0.26, u: 0.38);
  // Wings over the ears.
  h.leaves(
    Vector3(0.36, 0.98, -0.04),
    Vector3(0.64, 0.58, -0.3),
    0.34,
    ridge: 0.06,
    bow: 0.07,
    u: 0.02,
  );
  // The back, to the nape.
  h.leaves(
    Vector3(0.2, 1.0, -0.3),
    Vector3(0.42, 0.3, -0.62),
    0.42,
    ridge: 0.07,
    bow: 0.08,
    u: 0.26,
  );
  h.leaf(
    Vector3(0, 1.02, -0.34),
    Vector3(0, 0.2, -0.66),
    0.42,
    ridge: 0.07,
    bow: 0.08,
    u: 0.38,
  );
  h.spike(Vector3(0.06, 0.98, 0.14), Vector3(0.34, 1.34, 0.3), 0.19);
  h.spike(Vector3(-0.2, 0.98, -0.02), Vector3(-0.52, 1.3, -0.16), 0.19, u: 0.4);
  h.spike(Vector3(0.1, 0.98, -0.2), Vector3(0.26, 1.36, -0.5), 0.2, u: 0.6);
  h.spike(Vector3(0.3, 0.92, -0.14), Vector3(0.74, 1.14, -0.3), 0.17, u: 0.2);
  h.spike(
    Vector3(-0.28, 0.9, -0.22),
    Vector3(-0.66, 1.06, -0.48),
    0.17,
    u: 0.7,
  );
}

/// Tufts and a fringe under a bucket hat (Bo's).
void buildHatHair(FacetBuilder b, FacetBuilder hat, FacetSpec s) {
  final h = _Hair(b, s);
  final hh = s.head.height;
  // Hair showing under the hat: a fringe and tufts.
  final pad = 0.035 * hh;
  final edge = [
    for (var k = 0; k < _n; k++) b.vert(h.around(k.toDouble(), 0.72, pad), _w),
  ];
  h.hang(edge, const [
    _Clump(0.3, flare: 0.06),
    _Clump(0.26, flare: 0.08),
    null,
    _Clump(0.44, flare: 0.02, shift: 0.3),
    _Clump(0.5, shift: 0.1),
    null,
    null,
    _Clump(0.52, shift: -0.1),
    _Clump(0.44, flare: 0.02, shift: -0.3),
    null,
    _Clump(0.26, flare: 0.08),
    _Clump(0.3, flare: 0.06),
  ], pad);
  // The brim is turned up at the front: a chunky fringe shows.
  h.leaf(Vector3(-0.16, 0.86, 0.3), Vector3(-0.32, 0.58, 0.42), 0.26, u: 0.5);
  h.leaf(Vector3(0.02, 0.88, 0.34), Vector3(-0.05, 0.54, 0.48), 0.3, u: 0.14);
  h.leaf(Vector3(0.2, 0.86, 0.3), Vector3(0.3, 0.6, 0.42), 0.26, u: 0.26);
  _bucketHat(hat, s);
}

void _bucketHat(FacetBuilder b, FacetSpec s) {
  final hh = s.head.height;
  final (w, f, bk) = headOutline(s, 0.6);
  const rect = Tex.extra;
  List<int> ring(double y, double k, double extra, {double tilt = 0}) => [
    for (final p in ringPoints(
      Vector3(0, s.chinY + y * hh, 0),
      8,
      (w + extra) * k,
      (f + extra) * k,
      (bk + extra) * k,
      square: 0.15,
    ))
      b.vert(Vector3(p.x, p.y + tilt * p.z, p.z), _w),
  ];
  // Pushed back on the head, the brim flipped up at the front.
  final band = ring(0.72, 1, 0.05 * hh, tilt: 0.14);
  final crown = ring(1.02, 0.86, 0.05 * hh, tilt: 0.12);
  final top = ring(1.1, 0.6, 0.05 * hh, tilt: 0.12);
  final brim = ring(0.7, 1.4, 0.05 * hh, tilt: 0.3);
  b.tube([band, crown, top], rect, [0.62, 0.22, 0.04], capEnd: true);
  final c = Vector3(0, s.chinY + 0.75 * hh, 0);
  for (var k = 0; k < 8; k++) {
    final k1 = (k + 1) % 8;
    final u0 = k / 8, u1 = (k + 1) / 8;
    // Top of the brim, and its dark under side.
    b.polyFacing(
      [band[k], band[k1], brim[k1], brim[k]],
      [
        rect.at(u0, 0.64),
        rect.at(u1, 0.64),
        rect.at(u1, 0.84),
        rect.at(u0, 0.84),
      ],
      c - Vector3(0, 0.5 * hh, 0),
    );
    b.polyFacing(
      [band[k], band[k1], brim[k1], brim[k]],
      [
        rect.at(u0, 0.9),
        rect.at(u1, 0.9),
        rect.at(u1, 0.98),
        rect.at(u0, 0.98),
      ],
      c + Vector3(0, 0.6 * hh, 0),
    );
  }
  HatBuilder(b, s).lining(band, const HatLine(0.756, tilt: 0.14), v: 0.98);
}

/// Where the ray from [o] along [d] meets the triangle [a] [b] [c] (how
/// far along), if it does.
double? _rayHit(Vector3 o, Vector3 d, Vector3 a, Vector3 b, Vector3 c) {
  final e1 = b - a, e2 = c - a;
  final p = d.cross(e2);
  final det = e1.dot(p);
  if (det.abs() < 1e-12) return null;
  final inv = 1 / det;
  final tv = o - a;
  final u = tv.dot(p) * inv;
  if (u < 0 || u > 1) return null;
  final q = tv.cross(e1);
  final v = d.dot(q) * inv;
  if (v < 0 || u + v > 1) return null;
  return e2.dot(q) * inv;
}
