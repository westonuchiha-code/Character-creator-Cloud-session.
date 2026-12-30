/// Cuts away what a realistic thing's pieces hide in each other
/// (real_kit.dart): a rail's end in its post, a cushion's back in the
/// sofa's. No draw order is right where two surfaces run through each
/// other (docs/MODEL_RULES.md, rule 3), so each is cut where it goes into
/// the other and what is inside is left out.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

/// One triangle: its corners (x, y, z, then what goes with them: normal,
/// picture), of [piece] (what was built in one go).
class CarveFace {
  CarveFace(this.corners, this.piece, this.soup);
  final List<List<double>> corners;
  final CarvePiece piece;

  /// Whose list it goes back to.
  final int soup;
}

/// What was built in one go: a block, a skin through outlines.
class CarvePiece {
  CarvePiece(this.group);

  /// What moves together, and the states it is there in (empty: every
  /// one): a piece cuts those that are only there while it is.
  final (String, String) group;

  /// A wire welded to others: where two cross is thinner than shows, so
  /// they are left whole.
  var welded = false;

  bool _cuts(CarvePiece o) =>
      !identical(this, o) &&
      !(welded && o.welded) &&
      group.$1 == o.group.$1 &&
      (group.$2.isEmpty || group.$2 == o.group.$2);

  /// Its closed hull, where it is solid: its own faces and what closes
  /// its open ends. Empty: a sheet, a shade, a cabinet open in front.
  final hull = <List<Vector3>>[];

  late final _lo = Vector3.all(1e9), _hi = Vector3.all(-1e9);
  late final double _size;
  var _measured = false;
  void _measure() {
    if (_measured) return;
    _measured = true;
    for (final t in hull) {
      for (final v in t) {
        Vector3.min(_lo, v, _lo);
        Vector3.max(_hi, v, _hi);
      }
    }
    final d = _hi - _lo;
    _size = hull.isEmpty ? 0 : d.x * d.y * d.z;
  }

  /// Of two that run into each other the smaller is cut (a rail's end,
  /// not the post it goes into): then nothing runs through anything, and
  /// the bigger stays in few triangles.
  bool _yields(CarvePiece o) =>
      hull.isEmpty || _size < o._size || (_size == o._size && _nth < o._nth);

  static var _count = 0;
  final int _nth = _count++;

  /// Do its faces look inward (its outlines go the wrong way round)?
  bool get insideOut {
    var v = 0.0;
    for (final [a, b, c] in hull) {
      v += (a - hull.first.first).dot(
        (b - hull.first.first).cross(c - hull.first.first),
      );
    }
    return v < -1e-9;
  }

  /// Is [p] inside it? By how often a line from it goes through the hull.
  bool holds(Vector3 p) {
    if (p.x < _lo.x || p.y < _lo.y || p.z < _lo.z) return false;
    if (p.x > _hi.x || p.y > _hi.y || p.z > _hi.z) return false;
    // (Three lines, none along an edge things are built on: most say.)
    var yes = 0;
    for (final d in _ways) {
      var n = 0;
      for (final [a, b, c] in hull) {
        final e = b - a, f = c - a, h = d.cross(f);
        final det = e.dot(h);
        if (det.abs() < 1e-14) continue;
        final s = p - a, u = s.dot(h) / det;
        if (u < 0 || u > 1) continue;
        final q = s.cross(e), v = d.dot(q) / det;
        if (v < 0 || u + v > 1) continue;
        if (f.dot(q) / det > 0) n++;
      }
      if (n.isOdd) yes++;
    }
    return yes >= 2;
  }

  static final _ways = [
    Vector3(.3713, .8391, .3977),
    Vector3(-.7127, .2371, .6601),
    Vector3(.1931, -.4513, -.8713),
  ];
}

Vector3 _at(List<double> c) => Vector3(c[0], c[1], c[2]);

/// How far a face goes into another before it is cut (metres).
const _touch = 0.0004;

/// [faces] without what is hidden in another piece of the same group.
List<CarveFace> carve(List<CarveFace> faces) {
  final solid = {
    for (final f in faces)
      if (f.piece.hull.isNotEmpty) f.piece,
  };
  for (final s in solid) {
    s._measure();
  }
  final out = <CarveFace>[];
  for (final f in faces) {
    var parts = [f.corners];
    final p = [for (final c in f.corners) _at(c)];
    final n = (p[1] - p[0]).cross(p[2] - p[0]).normalized();
    final lo = p.fold(Vector3.all(1e9), (l, v) {
      Vector3.min(l, v, l);
      return l;
    });
    final hi = p.fold(Vector3.all(-1e9), (h, v) {
      Vector3.max(h, v, h);
      return h;
    });
    for (final s in solid) {
      if (!s._cuts(f.piece)) continue;
      if (!_near(lo, hi, s._lo, s._hi)) continue;
      parts = f.piece._yields(s)
          ? [for (final q in parts) ..._outside(q, n, s)]
          : [
              for (final q in parts)
                if (!_hidden(q, n, s)) q,
            ];
      if (parts.isEmpty) break;
    }
    parts = _joined(parts, n);
    for (final q in parts) {
      if (q.length == 3) {
        out.add(CarveFace(q, f.piece, f.soup));
        continue;
      }
      // (From the corner that leaves the least thin triangles.)
      var from = 0;
      var best = -1.0;
      for (var i = 0; i < q.length; i++) {
        var least = double.infinity;
        for (var k = 1; k + 1 < q.length; k++) {
          least = math.min(
            least,
            _area(q[i], q[(i + k) % q.length], q[(i + k + 1) % q.length]),
          );
        }
        if (least > best) {
          (best, from) = (least, i);
        }
      }
      for (var k = 1; k + 1 < q.length; k++) {
        final t = [
          q[from],
          q[(from + k) % q.length],
          q[(from + k + 1) % q.length],
        ];
        if (_area(t[0], t[1], t[2]) > 1e-9) {
          out.add(CarveFace(t, f.piece, f.soup));
        }
      }
    }
  }
  return out;
}

double _area(List<double> a, List<double> b, List<double> c) =>
    (_at(b) - _at(a)).cross(_at(c) - _at(a)).length / 2;

bool _near(Vector3 al, Vector3 ah, Vector3 bl, Vector3 bh) =>
    al.x < bh.x &&
    bl.x < ah.x &&
    al.y < bh.y &&
    bl.y < ah.y &&
    al.z < bh.z &&
    bl.z < ah.z;

/// Is all of [face] inside [s]?
bool _hidden(List<List<double>> face, Vector3 n, CarvePiece s) =>
    face.every((c) => s.holds(_at(c) + n * _touch)) &&
    _outside(face, n, s).isEmpty;

/// The pieces of flat [face] (looking along [n]) not inside [s]; [face]
/// itself where it only touches it. Cut no more than it must be: halves
/// that both stay whole are left in one.
List<List<List<double>>> _outside(
  List<List<double>> face,
  Vector3 n,
  CarvePiece s,
) {
  List<List<List<double>>> from(List<List<double>> b, int i) {
    for (; i < s.hull.length; i++) {
      final h = s.hull[i];
      final m = (h[1] - h[0]).cross(h[2] - h[0]);
      if (m.length2 < 1e-20) continue;
      m.normalize();
      final w = m.dot(h[0]);
      if (!_crosses(b, n, h, m, w)) continue;
      final (front, back) = _cut(b, m, w);
      if (front.length < 3 || back.length < 3) continue;
      final f = from(front, i + 1), g = from(back, i + 1);
      if (f.length == 1 &&
          g.length == 1 &&
          identical(f.single, front) &&
          identical(g.single, back)) {
        return [b];
      }
      return _joined([...f, ...g], n);
    }
    // (A little in front of its middle: a face lying on the other is
    // hidden if it looks into it.)
    final c =
        b.fold(Vector3.zero(), (s, v) => s + _at(v)) * (1 / b.length) +
        n * _touch;
    return s.holds(c) ? const [] : [b];
  }

  return from(face, 0);
}

/// [bits] of one flat face, any two with a side in common that make one
/// shape without a dent joined.
List<List<List<double>>> _joined(List<List<List<double>>> bits, Vector3 n) {
  final out = [...bits];
  for (var i = 0; i < out.length; i++) {
    for (var k = i + 1; k < out.length; k++) {
      if (_join(out[i], out[k], n) case final one?) {
        out[i] = one;
        out.removeAt(k);
        k = i;
      }
    }
  }
  return out;
}

List<List<double>>? _join(
  List<List<double>> a,
  List<List<double>> b,
  Vector3 n,
) {
  bool same(List<double> p, List<double> q) =>
      (_at(p) - _at(q)).length2 < 1e-10;
  for (var i = 0; i < a.length; i++) {
    for (var k = 0; k < b.length; k++) {
      if (!same(a[i], b[(k + 1) % b.length]) ||
          !same(a[(i + 1) % a.length], b[k])) {
        continue;
      }
      final all = [
        for (var x = 1; x <= a.length; x++) a[(i + x) % a.length],
        for (var x = 2; x < b.length; x++) b[(k + x) % b.length],
      ];
      final out = <List<double>>[];
      for (var x = 0; x < all.length; x++) {
        final p = _at(all[(x + all.length - 1) % all.length]);
        final q = _at(all[x]), r = _at(all[(x + 1) % all.length]);
        final u = q - p, v = r - q;
        final turn = u.cross(v).dot(n) / math.max(1e-12, u.length * v.length);
        if (turn < -1e-4) return null;
        // (Straight on: no corner there any more.)
        if (turn > 1e-4) out.add(all[x]);
      }
      return out.length < 3 ? null : out;
    }
  }
  return null;
}

/// Does flat [b] (looking along [n]) run through triangle [h] (in the
/// plane [m], [w])?
bool _crosses(
  List<List<double>> b,
  Vector3 n,
  List<Vector3> h,
  Vector3 m,
  double w,
) {
  var up = 0.0, down = 0.0;
  for (final c in b) {
    final d = m.x * c[0] + m.y * c[1] + m.z * c[2] - w;
    up = math.max(up, d);
    down = math.min(down, d);
  }
  if (up < _touch || down > -_touch) return false;
  // (The line both planes share: where along it each is.)
  final along = n.cross(m);
  if (along.length2 < 1e-10) return false;
  along.normalize();
  final v = n.dot(_at(b[0]));
  (double, double)? span(List<Vector3> p, Vector3 q, double at) {
    var a = double.infinity, z = double.negativeInfinity;
    for (var i = 0; i < p.length; i++) {
      final s = p[i], e = p[(i + 1) % p.length];
      final ds = q.dot(s) - at, de = q.dot(e) - at;
      if ((ds < 0) == (de < 0)) continue;
      final t = along.dot(s + (e - s) * (ds / (ds - de)));
      a = math.min(a, t);
      z = math.max(z, t);
    }
    return a > z ? null : (a, z);
  }

  final x = span([for (final c in b) _at(c)], m, w), y = span(h, n, v);
  if (x == null || y == null) return false;
  return math.min(x.$2, y.$2) - math.max(x.$1, y.$1) > 1e-5;
}

/// [b] in two at the plane [m], [w].
(List<List<double>>, List<List<double>>) _cut(
  List<List<double>> b,
  Vector3 m,
  double w,
) {
  final front = <List<double>>[], back = <List<double>>[];
  double far(List<double> c) {
    final d = m.x * c[0] + m.y * c[1] + m.z * c[2] - w;
    // (A corner on it is on it: no slivers.)
    return d.abs() < 2e-5 ? 0 : d;
  }

  for (var i = 0; i < b.length; i++) {
    final a = b[i], c = b[(i + 1) % b.length];
    final da = far(a), dc = far(c);
    if (da >= 0) front.add(a);
    if (da <= 0) back.add(a);
    if ((da > 0 && dc < 0) || (da < 0 && dc > 0)) {
      final t = da / (da - dc);
      final p = [for (var k = 0; k < a.length; k++) a[k] + (c[k] - a[k]) * t];
      front.add(p);
      back.add(p);
    }
  }
  return (front, back);
}
