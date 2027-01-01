/// Bodies made out of stones: chunks with flat broken faces and hard edges,
/// cut from a solid by planes. A big part is broken into stones that fit
/// each other ([Rubble.broken]); a limb is a stone a bone ([Rubble.chunk],
/// [Rubble.shard]). Every stone goes whole with its joint.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show TexRect;
import 'package:engine3d/engine3d.dart';

import 'mesher.dart';
import 'rock.dart';

/// The pictures of a stone body, in texels of a page twice the monster's.
abstract final class StoneTex {
  /// Weathered outside, and a fresh break.
  static const face = TexRect(128, 0, 128, 128);
  static const broken = TexRect(0, 128, 128, 128);

  /// Free: the pictures of crystals, geodes and ore that grow out of it
  /// (the right-hand top quarter of a rock page, moved down).
  static const grown = TexRect(128, 128, 128, 128);
}

/// A flat cut: what is past [d] along [n] is gone. [inner]: it lies against
/// another stone. [open]: it breaks a geode open, and what is in that is
/// drawn there ([openedStones]).
class Cut {
  Cut(
    this.n,
    this.d, {
    this.inner = false,
    this.open = false,
    this.deep = double.infinity,
  });

  /// How far in what it opens may be hollow (another stone is behind that).
  final double deep;

  final Vector3 n;
  final double d;
  final bool inner, open;
}

/// A stone: its faces, each round its edge, and the cut that made it.
class Stone {
  Stone(this.faces, this.cuts);
  final List<(List<Vector3>, Cut)> faces;
  final List<Cut> cuts;

  /// How far [p] is outside it (less than nothing: inside).
  double out(Vector3 p) {
    final x = p.x, y = p.y, z = p.z, l = _planes;
    var far = double.negativeInfinity;
    for (var i = 0; i < l.length; i += 4) {
      final d = z * l[i + 2] + y * l[i + 1] + x * l[i] - l[i + 3];
      if (d > far) far = d;
    }
    return far;
  }

  /// Whether [p] is more than [by] inside it.
  bool deep(Vector3 p, double by) {
    final x = p.x, y = p.y, z = p.z, l = _planes;
    for (var i = 0; i < l.length; i += 4) {
      if (z * l[i + 2] + y * l[i + 1] + x * l[i] - l[i + 3] >= -by) {
        return false;
      }
    }
    return true;
  }

  /// Its faces' planes, four numbers each.
  late final Float64List _planes = () {
    final l = Float64List(faces.length * 4);
    for (final (i, (_, c)) in faces.indexed) {
      l[i * 4] = c.n.x;
      l[i * 4 + 1] = c.n.y;
      l[i * 4 + 2] = c.n.z;
      l[i * 4 + 3] = c.d;
    }
    return l;
  }();

  /// Whether [p] is in it or on it ([out] is nothing or less).
  bool holds(Vector3 p) {
    final x = p.x, y = p.y, z = p.z, l = _planes;
    for (var i = 0; i < l.length; i += 4) {
      if (l[i + 2] * z + l[i + 1] * y + l[i] * x - l[i + 3] > 0) return false;
    }
    return true;
  }

  /// It, carried by [m] (a turn and a shift).
  Stone moved(Matrix4 m) {
    final shift = m.getTranslation();
    final to = <Cut, Cut>{};
    Cut turn(Cut c) => to[c] ??= () {
      final n = m.transformed3(c.n) - shift;
      return Cut(
        n,
        c.d + n.dot(shift),
        inner: c.inner,
        open: c.open,
        deep: c.deep,
      );
    }();
    return Stone(
      [
        for (final (f, c) in faces)
          ([for (final p in f) m.transformed3(p)], turn(c)),
      ],
      [for (final (_, c) in faces) turn(c)],
    );
  }

  /// Its corners.
  Iterable<Vector3> get corners => faces.expand((f) => f.$1);

  /// Where a line from [p] along [way] leaves it (null: it misses it).
  double? leaves(Vector3 p, Vector3 way) {
    var from = double.negativeInfinity, to = double.infinity;
    for (final c in cuts) {
      final v = c.n.dot(way), gap = c.d - c.n.dot(p);
      if (v.abs() < 1e-9) {
        if (gap < 0) return null;
      } else if (v > 0) {
        to = math.min(to, gap / v);
      } else {
        from = math.max(from, gap / v);
      }
    }
    return to < from ? null : to;
  }
}

/// The places over a stone's faces, joined up as its surface is.
class StoneSkin {
  StoneSkin(Stone s, {int deep = 2}) {
    // (Found again by where it is, counted from the first corner.)
    final at = <int, int>{};
    final o = s.faces.first.$1.first;
    final ox = (o.x * 2e5).round() - (1 << 20);
    final oy = (o.y * 2e5).round() - (1 << 20);
    final oz = (o.z * 2e5).round() - (1 << 20);
    int id(Vector3 p) {
      final key =
          ((((p.x * 2e5).round() - ox) & 0x1fffff) << 42) |
          ((((p.y * 2e5).round() - oy) & 0x1fffff) << 21) |
          (((p.z * 2e5).round() - oz) & 0x1fffff);
      final known = at[key];
      if (known != null) return known;
      places.add(p);
      next.add([]);
      area.add(0);
      return at[key] = places.length - 1;
    }

    void join(int i, int j) {
      if (i != j && !next[i].contains(j)) next[i].add(j);
    }

    void tri(Vector3 a, Vector3 b, Vector3 c, int deep) {
      if (deep > 0) {
        final x = Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2);
        final y = Vector3((b.x + c.x) / 2, (b.y + c.y) / 2, (b.z + c.z) / 2);
        final z = Vector3((c.x + a.x) / 2, (c.y + a.y) / 2, (c.z + a.z) / 2);
        tri(a, x, z, deep - 1);
        tri(x, b, y, deep - 1);
        tri(z, y, c, deep - 1);
        tri(x, y, z, deep - 1);
        return;
      }
      final i = id(a), j = id(b), k = id(c);
      join(i, j);
      join(i, k);
      join(j, i);
      join(j, k);
      join(k, i);
      join(k, j);
      final part = (b - a).cross(c - a).length / 6;
      area[i] += part;
      area[j] += part;
      area[k] += part;
    }

    for (final (f, _) in s.faces) {
      for (var k = 1; k + 1 < f.length; k++) {
        tri(f[0], f[k], f[k + 1], deep);
      }
    }
    all = area.fold(0, (a, b) => a + b);
  }

  /// How far its furthest place is from its first.
  double get reach =>
      places.fold(0, (r, p) => math.max(r, (p - places.first).length));
  final places = <Vector3>[];
  final next = <List<int>>[];

  /// How much of the surface each place stands for, and all of it.
  final area = <double>[];
  late final double all;

  /// The bits of it that show, the biggest first, where [out] says how far
  /// each place is outside everything else: (how much, its places).
  List<(double, List<int>)> bits(List<double> out) {
    final seen = Uint8List(places.length);
    final found = <(double, List<int>)>[];
    for (var i = 0; i < places.length; i++) {
      if (seen[i] != 0 || out[i] <= 0) continue;
      final bit = [i];
      seen[i] = 1;
      var size = 0.0;
      for (var k = 0; k < bit.length; k++) {
        size += area[bit[k]];
        for (final q in next[bit[k]]) {
          if (seen[q] == 0 && out[q] > 0) {
            seen[q] = 1;
            bit.add(q);
          }
        }
      }
      found.add((size, bit));
    }
    return found..sort((a, b) => b.$1.compareTo(a.$1));
  }
}

/// [stones] that lie in one another and in what goes round them, with no
/// corner of one that comes out again through its neighbour: each is broken
/// off down inside it. [around]: the other stones near them (in the same
/// space), and how they are carried, at every moment that counts. A stone that shows on two sides
/// ([side] of all its surface) keeps both, if [both]. None is broken off so
/// far in that the room in [keep] (a joint, how far round it) opens.
List<Stone> trimmed(
  List<Stone> stones, {
  List<List<(Matrix4, List<Stone>)>> around = const [],
  double side = 0.08,
  bool both = true,
  List<(Vector3, double)> keep = const [],
}) {
  final out = [...stones];
  final middles = <Stone, (Vector3, double)>{};
  final skins = <Stone, StoneSkin>{};
  (Vector3, double) ball(Stone s) => middles[s] ??= () {
    final c = s.corners.toList();
    final m = c.reduce((a, b) => a + b) / c.length.toDouble();
    return (m, c.fold(0.0, (r, p) => math.max(r, (p - m).length)));
  }();
  bool near(Stone a, Stone b) {
    final (p, r) = ball(a);
    final (q, t) = ball(b);
    return (p - q).length < r + t;
  }

  // (What goes round them, where each moment carries it.)
  final carried = [
    for (final now in around)
      [
        for (final (m, l) in now)
          for (final o in l) o.moved(m),
      ],
  ];

  // (Twice over: what is broken off one may have hidden a bit of another.)
  final touched = {for (var i = 0; i < out.length; i++) i};
  for (var k = 0; k < out.length * 2; k++) {
    final i = k % out.length;
    if (k == out.length && touched.isEmpty) break;
    if (k >= out.length && !touched.any((j) => near(out[i], out[j]))) continue;
    if (k < out.length) touched.remove(i);
    for (var round = 0; round < 24; round++) {
      final me = out[i], skin = skins[me] ??= StoneSkin(me);
      // (1 where a place shows, 0 where one of [others] holds it.)
      List<double> past(List<Stone> others, List<double> from) => [
        for (final (k, p) in skin.places.indexed)
          from[k] > 0 && !others.any((o) => o.holds(p)) ? 1.0 : 0.0,
      ];
      final still = past([
        for (final o in out)
          if (!identical(o, me) && near(o, me)) o,
      ], List.filled(skin.places.length, 1.0));
      final cuts = <Cut>[];
      final (mid, reach) = ball(me);
      for (final now in [const <Stone>[], ...carried]) {
        final beside = [
          for (final o in now)
            if (near(o, me)) o,
        ];
        if (beside.isEmpty && now.isNotEmpty) continue;
        final bits = skin.bits(past(beside, still));
        for (final (size, bit) in bits.skip(1)) {
          if (both && size > side * skin.all) continue;
          // (Square to the way from the rest of it to this corner.)
          Vector3 middle(List<int> bit) =>
              bit.fold(Vector3.zero(), (s, k) => s + skin.places[k]) /
              bit.length.toDouble();
          final n = (middle(bit) - middle(bits.first.$2)).normalized();
          final d = bit.fold(
            double.infinity,
            (d, k) => math.min(d, n.dot(skin.places[k])),
          );
          // (Still coming out after a few goes: broken off well down, not
          // shaved thinner and thinner.)
          var at =
              d - 0.01 * (1 + math.max(0, round - 6)) * math.sqrt(skin.all);
          for (final (c, r) in keep) {
            if (me.holds(c)) at = math.max(at, n.dot(c) + r);
          }
          // (Nothing to gain: it is its joint that shows.)
          if (at >=
              bit.fold(double.negativeInfinity, (far, k) {
                return math.max(far, n.dot(skin.places[k]));
              })) {
            continue;
          }
          cuts.add(Cut(n, at, inner: true));
        }
        if (cuts.isNotEmpty) break;
      }
      if (cuts.isEmpty) break;
      final made = cutStone(mid, reach * 2, [
        for (final (_, c) in me.faces) c,
        ...cuts,
      ]);
      if (made == null) break;
      out[i] = made;
      touched.add(i);
    }
  }
  return out;
}

/// The stone left of a block [size] about [at] when all of [cuts] are made.
Stone? cutStone(Vector3 at, double size, List<Cut> cuts) =>
    _bench.cut(at, size, cuts) ? Stone(_bench.faces(cuts), cuts) : null;

final _bench = _Bench();

/// Where an eye [r] across stands at [at], looking along [n]: the corners
/// of the room that it and the look out of it take, and its middle line.
List<Vector3> eyeRoom(Vector3 at, Vector3 n, double r, {double spare = 1.06}) {
  var a = n.cross(Vector3(0, 1, 0));
  if (a.length < 0.1) a = Vector3(1, 0, 0);
  a.normalize();
  final b = n.cross(a);
  return [
    for (final up in const [-0.08, 0.45, 0.85]) ...[
      at + n * (r * up),
      for (var k = 0; k < 12; k++)
        at +
            n * (r * up) +
            (a * math.cos(k * math.pi / 6) + b * math.sin(k * math.pi / 6)) *
                (r * spare * (up > 0.8 ? 0.8 : 1)),
    ],
  ];
}

/// What lies before that eye as it is looked at from in front: a stone of
/// its own body that comes up there would hide it.
List<Vector3> eyeLane(Vector3 at, Vector3 n, double r, {bool ahead = false}) {
  final way = n + Vector3(0, 0, 0.5);
  way
    ..y = 0.2 * Vector3(way.x, 0, way.z).length
    ..normalize();
  final side = Vector3(0, 1, 0).cross(way)..normalize();
  final front = Vector3(0, 0.2, 1)..normalize();
  return [
    for (final far in const [1.2, 2.0, 2.8])
      for (final x in const [-0.7, 0.0, 0.7])
        at + n * (r * 0.45) + way * (r * far) + side * (r * x),
    // ([ahead]: nor from dead ahead, its lower half too.)
    if (ahead)
      for (final far in const [1.2, 2.0, 3.0, 4.0, 5.5, 7.0, 9.0])
        for (final x in const [-0.6, 0.0, 0.6])
          for (final y in const [-0.85, 0.0])
            at + n * (r * 0.45) + front * (r * far) + Vector3(x, y, 0) * r,
  ];
}

/// [s] with no part of it in the room of an eye ([eyeRoom]): broken off
/// beside it, or flat under it, whichever takes the least of it. Itself, if
/// it is clear already.
Stone clearOfEye(
  Stone s,
  Vector3 at,
  Vector3 n,
  double r, {
  bool ahead = false,
}) {
  final near = _clearOfEye(s, at, n, r, [
    ...eyeRoom(at, n, r),
    ...eyeRoom(at, n, r, spare: 1),
  ], false);
  return _clearOfEye(near, at, n, r, eyeLane(at, n, r, ahead: ahead), true);
}

Stone _clearOfEye(
  Stone s,
  Vector3 at,
  Vector3 n,
  double r,
  List<Vector3> room,
  bool lane,
) {
  // (A corner of it may come up between those.)
  bool inside(Stone q) =>
      room.any((p) => q.deep(p, r * 0.005)) ||
      !lane &&
          q.corners.any((p) {
            final h = n.dot(p - at);
            return h > r * -0.07 &&
                h < r * 0.85 &&
                (p - at - n * h).length < r * 1.03;
          });
  var out = s;
  for (var round = 0; round < 3 && inside(out); round++) {
    final skin = StoneSkin(out);
    var a = n.cross(Vector3(0, 1, 0));
    if (a.length < 0.1) a = Vector3(1, 0, 0);
    a.normalize();
    final b = n.cross(a);
    Cut? best;
    var least = double.infinity;
    void tries(Vector3 way) {
      final m = way.normalized();
      final d = room.fold(double.infinity, (d, p) => math.min(d, m.dot(p)));
      var gone = 0.0;
      for (final (i, p) in skin.places.indexed) {
        final over = m.dot(p) - d;
        if (over > 0) gone += skin.area[i] * over;
      }
      if (gone < least) {
        least = gone;
        best = Cut(m, d);
      }
    }

    tries(n);
    for (var k = 0; k < 12; k++) {
      final in_ =
          a * -math.cos(k * math.pi / 6) + b * -math.sin(k * math.pi / 6);
      for (final lean in const [0.0, 0.45, 1.0, 2.2]) {
        tries(in_ + n * lean);
      }
    }
    final made = cutStone(skin.places.first, skin.reach * 4, [
      for (final (_, c) in out.faces) c,
      best!,
    ]);
    if (made == null) return out;
    out = made;
  }
  return out;
}

/// [s] broken off flat so that none of [points] is in it, the way that takes
/// the least of it (itself if they are not).
Stone clearOfPoints(Stone s, List<Vector3> points, double spare) {
  final held = [
    for (final p in points)
      if (s.out(p) < spare) p,
  ];
  if (held.isEmpty) return s;
  final skin = StoneSkin(s);
  Cut? best;
  var least = double.infinity;
  for (final m in Rubble(5).ways(150, 0)) {
    final d = held.fold(double.infinity, (d, p) => math.min(d, m.dot(p)));
    var gone = 0.0;
    for (final (i, p) in skin.places.indexed) {
      final over = m.dot(p) - d + spare;
      if (over > 0) gone += skin.area[i] * over;
    }
    if (gone < least) {
      least = gone;
      best = Cut(m, d - spare);
    }
  }
  return cutStone(skin.places.first, skin.reach * 4, [
        for (final (_, c) in s.faces) c,
        best!,
      ]) ??
      s;
}

/// [s] without the faces that are no more than a line along an edge: what
/// lies beside each meets instead, if no corner of it comes further out than
/// [by] for that, nor any lower at all (a foot stands on the ground).
Stone unlined(Stone s, double by) {
  double low(Stone q) => q.corners.fold(1e9, (m, p) => math.min(m, p.y));
  final floor = low(s) - 1e-9;
  var out = s;
  for (var round = 0; round < 4; round++) {
    Stone? plainer;
    for (final (f, c) in out.faces) {
      if (c.open) continue;
      var long = 0.0;
      for (final p in f) {
        for (final q in f) {
          long = math.max(long, (p - q).length);
        }
      }
      var area = 0.0;
      for (var k = 1; k + 1 < f.length; k++) {
        area += (f[k] - f[0]).cross(f[k + 1] - f[0]).length / 2;
      }
      if (area > 0.05 * long * long) continue;
      final skinReach = out.corners.fold(
        0.0,
        (m, p) => math.max(m, (p - f[0]).length),
      );
      final made = cutStone(f[0], skinReach * 4 + 20 * by, [
        for (final (_, o) in out.faces)
          if (!identical(o, c)) o,
      ]);
      if (made != null &&
          low(made) >= floor &&
          made.corners.every((p) => c.n.dot(p) - c.d < by)) {
        plainer = made;
        break;
      }
    }
    if (plainer == null) break;
    out = plainer;
  }
  return out;
}

/// Where stones are cut: every corner a number, its faces runs of them.
/// (A monster takes thousands of cuts.)
class _Bench {
  var _at = Float64List(3 * 1024);
  var _far = Float64List(1024);
  int _points = 0;

  /// The faces' corners, where each face starts, and which cut made it.
  var _ring = Int32List(4096), _next = Int32List(4096);
  final _start = Int32List(512), _by = Int32List(512);
  final _nextStart = Int32List(512), _nextBy = Int32List(512);
  int _count = 0;
  final _ends = Int32List(512);
  final _turn = Float64List(512);

  /// The block's own six sides.
  final _sides = <Cut>[];

  int _point(double x, double y, double z) {
    if (_points * 3 + 3 > _at.length) {
      _at = Float64List(_at.length * 2)..setAll(0, _at);
      _far = Float64List(_far.length * 2)..setAll(0, _far);
    }
    _at[_points * 3] = x;
    _at[_points * 3 + 1] = y;
    _at[_points * 3 + 2] = z;
    return _points++;
  }

  void _block(Vector3 at, double size) {
    _points = _count = 0;
    _sides.clear();
    final axes = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)];
    for (var i = 0; i < 3; i++) {
      for (final w in const [1.0, -1.0]) {
        final a = axes[i] * (w * size);
        final b = axes[(i + 1) % 3] * size, c = axes[(i + 2) % 3] * size;
        _start[_count] = _points;
        _by[_count++] = -_sides.length - 1;
        _sides.add(Cut(axes[i] * w, (at + a).dot(axes[i] * w)));
        for (final p in [
          at + a - b - c,
          at + a + b - c,
          at + a + b + c,
          at + a - b + c,
        ]) {
          _ring[_points] = _points;
          _point(p.x, p.y, p.z);
        }
      }
    }
    _start[_count] = _points;
  }

  /// Makes all of [cuts] in a block: whether anything is left.
  bool cut(Vector3 at, double size, List<Cut> cuts) {
    _block(at, size);
    final eps = size * 1e-7, near = size * size * 1e-10;
    for (var k = 0; k < cuts.length; k++) {
      final n = cuts[k].n, d = cuts[k].d;
      final nx = n.x, ny = n.y, nz = n.z;
      var any = false;
      final all = _start[_count];
      if (all * 2 + 512 > _next.length) {
        _next = Int32List(_next.length * 2);
        _ring = Int32List(_ring.length * 2)..setAll(0, _ring);
      }
      for (var i = 0; i < all; i++) {
        final p = _ring[i];
        final a =
            nz * _at[p * 3 + 2] + ny * _at[p * 3 + 1] + nx * _at[p * 3] - d;
        _far[p] = a;
        if (a > eps) any = true;
      }
      if (!any) continue;
      var count = 0, to = 0, ends = 0;
      for (var f = 0; f < _count; f++) {
        final from = _start[f], end = _start[f + 1], first = to;
        for (var i = from; i < end; i++) {
          final p = _ring[i], q = _ring[i + 1 < end ? i + 1 : from];
          final a = _far[p], b = _far[q];
          if (a <= eps) _next[to++] = p;
          if ((a <= eps) != (b <= eps)) {
            final t = a / (a - b);
            final px = _at[p * 3], py = _at[p * 3 + 1], pz = _at[p * 3 + 2];
            final x = px + (_at[q * 3] - px) * t;
            final y = py + (_at[q * 3 + 1] - py) * t;
            final z = pz + (_at[q * 3 + 2] - pz) * t;
            final made = _point(x, y, z);
            _next[to++] = made;
            // (Its rim, each place once.)
            var known = false;
            for (var e = 0; e < ends && !known; e++) {
              final o = _ends[e] * 3;
              final ex = _at[o] - x, ey = _at[o + 1] - y, ez = _at[o + 2] - z;
              known = ex * ex + ey * ey + ez * ez < near;
            }
            if (!known) _ends[ends++] = made;
          }
        }
        if (to - first > 2) {
          _nextStart[count] = first;
          _nextBy[count++] = _by[f];
        } else {
          to = first;
        }
      }
      if (count == 0) return false;
      if (ends > 2) {
        _round(n, ends);
        _nextStart[count] = to;
        _nextBy[count++] = k;
        for (var e = 0; e < ends; e++) {
          _next[to++] = _ends[e];
        }
      }
      _nextStart[count] = to;
      _start.setRange(0, count + 1, _nextStart);
      _by.setRange(0, count, _nextBy);
      _count = count;
      final spare = _ring;
      _ring = _next;
      _next = spare;
    }
    return true;
  }

  /// Puts the rim's [ends] in order round [n].
  void _round(Vector3 n, int ends) {
    final o = _ends[0] * 3;
    var mx = _at[o], my = _at[o + 1], mz = _at[o + 2];
    for (var e = 1; e < ends; e++) {
      final p = _ends[e] * 3;
      mx += _at[p];
      my += _at[p + 1];
      mz += _at[p + 2];
    }
    final part = 1.0 / ends;
    mx *= part;
    my *= part;
    mz *= part;
    final x = Vector3(_at[o] - mx, _at[o + 1] - my, _at[o + 2] - mz)
      ..normalize();
    final y = n.cross(x);
    final xx = x.x, xy = x.y, xz = x.z, yx = y.x, yy = y.y, yz = y.z;
    for (var e = 0; e < ends; e++) {
      final p = _ends[e];
      final a = _at[p * 3] - mx, b = _at[p * 3 + 1] - my;
      final c = _at[p * 3 + 2] - mz;
      final t = math.atan2(c * yz + b * yy + a * yx, c * xz + b * xy + a * xx);
      var i = e;
      for (; i > 0 && _turn[i - 1] > t; i--) {
        _turn[i] = _turn[i - 1];
        _ends[i] = _ends[i - 1];
      }
      _turn[i] = t;
      _ends[i] = p;
    }
  }

  /// What [cut] left.
  List<(List<Vector3>, Cut)> faces(List<Cut> cuts) {
    final made = <int, Vector3>{};
    return [
      for (var f = 0; f < _count; f++)
        (
          [
            for (var i = _start[f]; i < _start[f + 1]; i++)
              made[_ring[i]] ??= Vector3(
                _at[_ring[i] * 3],
                _at[_ring[i] * 3 + 1],
                _at[_ring[i] * 3 + 2],
              ),
          ],
          _by[f] < 0 ? _sides[-_by[f] - 1] : cuts[_by[f]],
        ),
    ];
  }

  /// Whether every corner it left is as [keep] would have it (each corner,
  /// maybe more than once).
  bool every(bool Function(double x, double y, double z) keep) {
    for (var i = 0; i < _start[_count]; i++) {
      final p = _ring[i] * 3;
      if (!keep(_at[p], _at[p + 1], _at[p + 2])) return false;
    }
    return true;
  }
}

/// [s] with its top broken off square to [n]: down to where the break is
/// [r] across from its middle, or a good part of the way through it. Never
/// past [keep]. Null: there is no room on it.
Stone? brokenOpen(
  Stone s,
  Vector3 n,
  double r, {
  double keep = double.negativeInfinity,
  double deep = double.infinity,
}) {
  var top = double.negativeInfinity, low = double.infinity;
  for (final p in s.corners) {
    top = math.max(top, n.dot(p));
    low = math.min(low, n.dot(p));
  }
  final mid = s.corners.first, size = 4 * (top - low) + 8 * r;
  Stone? best;
  for (var part = 0.1; part < 0.4; part += 0.05) {
    final d = top - (top - low) * part;
    if (d < keep) break;
    final made = cutStone(mid, size, [
      for (final (_, c) in s.faces) c,
      Cut(n, d, open: true, deep: deep),
    ]);
    final face = made == null ? null : openFace(made);
    if (face == null) continue;
    best = made;
    if (roomIn(face.$1, n) >= r) break;
  }
  final face = best == null ? null : openFace(best);
  return face == null || roomIn(face.$1, n) < 0.3 * r ? null : best;
}

/// The face where [s] is broken open.
(List<Vector3>, Cut)? openFace(Stone s) =>
    s.faces.where((f) => f.$2.open).firstOrNull;

double _area(List<Vector3> f) {
  var a = Vector3.zero();
  for (var i = 1; i + 1 < f.length; i++) {
    a += (f[i] - f[0]).cross(f[i + 1] - f[0]);
  }
  return a.length / 2;
}

/// How far the edge of [f] is from its middle, at its nearest.
double roomIn(List<Vector3> f, Vector3 n) {
  final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
  var near = double.infinity;
  for (var i = 0; i < f.length; i++) {
    final a = f[i], e = f[(i + 1) % f.length] - a;
    if (e.length2 < 1e-16) continue;
    near = math.min(near, (mid - a).cross(e).length / e.length);
  }
  return near;
}

/// Those of [stones] that are broken open (each with its joint), for
/// [rockPieces] to fill: geodes, or stones with crystals or cubes ([kind]) in
/// the break, [fit] as they have room there.
List<RockSeat> openedStones(
  List<(String, Stone)> stones,
  String kind, {
  RockSeat Function(RockSeat seat)? fit,
}) => [
  for (final (i, (joint, s)) in stones.indexed)
    if (openFace(s) case (final f, final c)?)
      () {
        final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
        final x = (f.first - mid).normalized(), y = c.n.cross(x);
        // (As deep as the stone lets it be.)
        final deep = s.faces.fold(double.infinity, (m, g) {
          final v = -g.$2.n.dot(c.n);
          if (v < 1e-6) return m;
          return math.min(m, (g.$2.d - g.$2.n.dot(mid)) / v);
        });
        final seat = RockSeat(
          kind,
          joint,
          roomIn(f, c.n),
          (a, b, lift) => mid + x * a + y * b + c.n * lift,
          seed: i,
          rim: f,
          deep: math.min(deep, c.deep),
          holds: s.holds,
        );
        return fit?.call(seat) ?? seat;
      }(),
];

/// Ways all round: six sides and eight corners.
final allRound = [
  for (var k = 0; k < 27; k++)
    if (Vector3(k % 3 - 1, k ~/ 3 % 3 - 1, k ~/ 9 - 1) case final v
        when v.length2 == 1 || v.length2 == 3)
      v.normalized(),
];

/// What of a monster's own stones is broken open on what is in it.
const inBreaks = {'geode', 'crystal', 'gold'};

/// How far what is in a break may stand out of it, and lean apart ([RockSeat.
/// standing]): the best first.
const standings = [
  (1.0, 1.0), (0.8, 1.0), (1.0, 0.4), (0.8, 0.4), (0.62, 1.0), (1.0, 0.0), //
  (0.8, 0.0), (0.62, 0.4), (0.62, 0.0), (0.48, 1.0), (0.48, 0.0),
  (0.36, 1.0), (0.36, 0.0), (0.25, 0.4), (0.12, 0.4), (0.0, 0.4),
];

/// All of what stands in and out of the break [seat] is, as one stone, or null
/// where nothing comes out of it.
Stone? standsOut(RockSeat seat) {
  final o = seat.on(0, 0, 0), n = (seat.on(0, 0, 1) - o).normalized();
  final x = (seat.on(1, 0, 0) - o).normalized(), y = n.cross(x);
  // (Close round it: eight sides, and its top sloped off all round.)
  final ways = [
    n,
    for (final up in const [0.0, 0.3, 0.9])
      for (var k = 0; k < 8; k++)
        (x * math.cos((k + up) * math.pi / 4) +
                y * math.sin((k + up) * math.pi / 4) +
                n * up)
            .normalized(),
  ];
  final pts = <Vector3>[
    for (final p in rockPieces([seat], (_) => Vector3.zero(), 3000).pieces)
      for (var i = 0; i < p.mesh.positions.length; i += 3)
        Vector3(
          p.mesh.positions[i],
          p.mesh.positions[i + 1],
          p.mesh.positions[i + 2],
        ),
  ];
  pts.removeWhere((p) => n.dot(p - o) < -0.3 * seat.size);
  if (pts.every((p) => n.dot(p - o) < 0.02 * seat.size)) return null;
  return cutStone(o, seat.size * 20, [
    ...hullOf(pts, ways),
    Cut(-n, -n.dot(o) - 0.01 * seat.size),
  ]);
}

/// [seat] on the faces of [stones] instead of the smooth skin it was
/// measured on, a little down in them.
RockSeat seatOnStone(RockSeat seat, List<Stone> stones) {
  final at = seat.on(0, 0, 0), r = seat.size;
  final n = (seat.on(0, 0, r * 0.2) - at).normalized();
  double? high(Vector3 p) {
    double? out;
    for (final q in stones) {
      if (q.leaves(p, n) case final t?) out = math.max(out ?? t, t);
    }
    return out;
  }

  final mid = (high(at) ?? 0).clamp(-r * 1.5, r * 1.5).toDouble();
  return RockSeat(
    seat.kind,
    seat.joint,
    r,
    (x, y, lift) {
      // (Over a crack it stands as it would beside it.)
      final p = seat.on(x, y, 0);
      final h = (high(p) ?? mid).clamp(mid - r * 0.22, mid + r * 0.22);
      return p + n * (h - r * 0.04 + lift);
    },
    seed: seat.seed,
    long: seat.long,
    small: seat.small,
    flat: seat.flat,
  );
}

/// Where a monster is looked at from: a little over it, from the front to
/// both sides, and from behind.
final _seenFrom = [
  for (final (turn, up) in const [
    (0.75, 0.35),
    (-0.75, 0.35),
    (math.pi, 0.35),
    (math.pi - 0.55, 0.55),
    (math.pi + 0.55, 0.55),
  ])
    Vector3(
      math.sin(turn) * math.cos(up),
      math.sin(up),
      math.cos(turn) * math.cos(up),
    ),
];

/// Which of [all]'s stones are geodes, and what is left of each: those with
/// a side open to view, broken open about [r] wide on that side, until three
/// show from everywhere it is looked at from ([_seenFrom]).
List<(int, Stone)> openToView(
  List<(String, Stone)> all,
  Map<String, Matrix4> world,
  double r,
  double Function(String joint, Stone whole, Vector3 n) keep, {
  bool upward = false,
  int most = 8,
  bool slim = false,
  double ahead = 0,
}) {
  const enough = 3;
  final stand = [for (final (j, q) in all) q.moved(world[j]!)];
  final balls = [
    for (final q in stand)
      () {
        final c = q.corners.toList();
        final m = c.reduce((a, b) => a + b) / c.length.toDouble();
        return (m, c.fold(0.0, (d, p) => math.max(d, (p - m).length)));
      }(),
  ];

  /// How much of a break [f] facing [n] in stone [i] shows along [way].
  double shows(int i, List<Vector3> f, Vector3 n, Vector3 way) {
    // (What stands out of one that opens upward shows from every side.)
    final facing = upward ? 0.75 + 0.25 * n.dot(way) : n.dot(way);
    if (facing < (upward ? 0.6 : 0.35)) return 0;
    final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
    final at = [
      mid,
      for (var k = 0; k < f.length; k++) ...[
        mid + (f[k] - mid) * 0.75,
        mid + ((f[k] + f[(k + 1) % f.length]) / 2 - mid) * 0.5,
      ],
    ];
    var open = 0;
    for (final p in at) {
      final from = p + n * ((upward ? 1.2 : 0.02) * r);
      var free = true;
      for (final (k, (m, reach)) in balls.indexed) {
        if (k == i) continue;
        final to = m - from, along = to.dot(way);
        if (along < -reach) continue;
        if ((to - way * along).length2 > reach * reach) continue;
        if (stand[k].holds(from) || (stand[k].leaves(from, way) ?? -1) > 0) {
          free = false;
          break;
        }
      }
      if (free) open++;
    }
    return open / at.length * facing;
  }

  // (Every big side of a stone that nothing is right in front of.)
  final tries = <(int, Stone, List<double>, double)>[];
  for (final (i, (joint, whole)) in all.indexed) {
    // (The ends that stones turn in stay whole.)
    if (joint.startsWith('foot') || joint == 'tailTip') continue;
    final turn = world[joint]!.getRotation();
    final back = turn.transposed();
    for (final (f, c) in whole.faces) {
      if (c.inner) continue;
      final mid = world[joint]!.transformed3(
        f.reduce((a, b) => a + b) / f.length.toDouble(),
      );
      final flat = turn.transformed(c.n);
      if (_seenFrom.every((w) => shows(i, [mid], flat, w) == 0)) {
        continue;
      }
      // (Square to that side, or tipped to where it is looked at from.)
      // ([upward]: or to the sky, a corner off its top.)
      for (final to in [
        null,
        ..._seenFrom,
        if (upward) ...[Vector3(0, 1, 0), Vector3(0, 1, 0.5)..normalize()],
      ]) {
        final n = to == null ? flat : (flat + to * 0.7).normalized();
        if (to != null && flat.dot(to) < (upward ? -0.1 : 0.3)) continue;
        final own = back.transformed(n);
        // (As big as there is room for.)
        Stone? made;
        var size = r;
        for (final k in [1.0, 0.75, 0.55, 0.42, if (slim) 0.32]) {
          made = brokenOpen(
            whole,
            own,
            size = r * k,
            keep: keep(joint, whole, own),
          );
          if (made != null && roomIn(openFace(made)!.$1, own) >= 0.8 * r * k) {
            break;
          }
          made = null;
        }
        if (made == null) {
          continue;
        }
        final (rim, _) = openFace(made)!;
        final wide = roomIn(rim, own);
        final there = [for (final p in rim) world[joint]!.transformed3(p)];
        final seen = [for (final w in _seenFrom) shows(i, there, n, w)];
        if (seen.every((v) => v < 0.3)) {
          continue;
        }
        // (Hollow no further than to what is behind it there.)
        final m = there.reduce((a, b) => a + b) / there.length.toDouble();
        var deep = wide;
        final far = 2 * wide;
        final floor = [
          m,
          // ([slim]: a stone over its edge alone is no harm.)
          for (final f in slim ? const [0.25, 0.45] : const [0.4, 0.75])
            for (final p in there) m + (p - m) * f,
        ];
        for (final (k, (c, reach)) in balls.indexed) {
          if (k == i || (c - m).length > reach + far) continue;
          for (final p in floor) {
            final up = stand[k].leaves(p - n * far, n);
            if (up == null || up < 0) continue;
            // (What is only over it is not in it.)
            if (up < far) {
              deep = math.min(deep, far - up);
            } else if (stand[k].holds(p)) {
              deep = 0;
            }
          }
          for (final p in stand[k].corners) {
            final q = p - m, out = n.dot(q);
            if (out > -wide &&
                out < 0.15 * wide &&
                (q - n * out).length < (slim ? 0.5 : 0.75) * wide) {
              deep = math.min(deep, -out);
            }
          }
        }
        if (deep < 0.22 * wide) {
          continue;
        }
        if (deep < wide) {
          made = brokenOpen(
            whole,
            own,
            size,
            keep: keep(joint, whole, own),
            deep: deep,
          )!;
        }
        // ([slim]: by all there is of it, as along a leg it is long.)
        final big = slim ? math.sqrt(_area(rim) / math.pi) : wide;
        // ([ahead]: with room to stand out that far, if there is such a one.)
        var free = 1.0;
        for (var t = 1; t <= 6 && free == 1 && ahead > 0; t++) {
          final up = n * (ahead * t / 6);
          if ([m, for (final p in there) m + (p - m) * 0.4].any(
            (p) => stand.indexed.any((o) => o.$1 != i && o.$2.holds(p + up)),
          )) {
            free = 0.3 + 0.7 * (t - 1) / 6;
          }
        }
        tries.add((i, made, seen, math.min(big, r * 1.1) / r * free));
      }
    }
  }

  // (The one that adds the most where fewest show yet, then the next.)
  final out = <(int, Stone)>[], had = List.filled(_seenFrom.length, 0);
  while (out.length < most && had.any((n) => n < enough)) {
    (int, Stone, List<double>, double)? best;
    var worth = 0.0;
    for (final t in tries) {
      if (out.any((o) => o.$1 == t.$1)) continue;
      var v = 0.0;
      for (final (k, s) in t.$3.indexed) {
        if (had[k] >= enough || s < 0.3) continue;
        // (Its front is what a player sees most.)
        v += s * s * (enough - had[k]) * (k < 2 ? 2.2 : 1);
      }
      v *= t.$4 * t.$4;
      // (Not all in one place.)
      for (final o in out) {
        final d = (balls[o.$1].$1 - balls[t.$1].$1).length;
        if (d < 2.5 * r) v *= 0.35 + 0.65 * d / (2.5 * r);
      }
      if (v > worth) (best, worth) = (t, v);
    }
    if (best == null) break;
    out.add((best.$1, best.$2));
    for (final (k, s) in best.$3.indexed) {
      // (A small one, or one on the slant, is not enough.)
      if (s >= 0.4 && best.$4 >= 0.45) had[k]++;
    }
  }
  return out;
}

/// Cuts stones out of a monster's own measurements.
class Rubble {
  Rubble(this.seed, {this.plain = 0, bool? neat}) : neat = neat ?? plain > 2;
  final int seed;

  /// How many cuts fewer each stone gets.
  final int plain;

  /// Whether each is the one of a few cuts that keeps to its place best.
  final bool neat;
  late math.Random _r = math.Random(seed);
  double _rnd(double a, double b) => a + (b - a) * _r.nextDouble();

  /// [n] ways spread over a ball, none of them even.
  List<Vector3> ways(int n, double rough) {
    final spin = _rnd(0, 6.28);
    return [
      for (var i = 0; i < n; i++)
        () {
          final y = 1 - 2 * (i + 0.5) / n, r = math.sqrt(1 - y * y);
          final a = spin + i * 2.39996;
          return (Vector3(r * math.cos(a), y, r * math.sin(a)) +
                  Vector3(
                    _rnd(-rough, rough),
                    _rnd(-rough, rough),
                    _rnd(-rough, rough),
                  ))
              .normalized();
        }(),
    ];
  }

  /// The one of a few cuts by [make] whose corners stand out least (by
  /// [far]): with few faces, one cut badly sticks far out of its place.
  Stone _neat(Stone Function() make, double Function(Vector3 corner) far) {
    if (!neat) return make();
    Stone? best;
    var least = double.infinity;
    for (var i = 0; i < 9; i++) {
      final made = make();
      final out = made.corners.fold(0.0, (m, c) => math.max(m, far(c)));
      if (out < least) {
        least = out;
        best = made;
      }
    }
    return best!;
  }

  /// One stone about [at], [x], [y] and [z] from its middle to its sides.
  Stone chunk(
    Vector3 at,
    Vector3 x,
    Vector3 y,
    Vector3 z, {
    int cuts = 11,
    double rough = 0.3,
    List<Cut> more = const [],
  }) => _neat(() => _chunk(at, x, y, z, cuts, rough, more), (c) {
    final d = c - at;
    final a = d.dot(x) / x.length2, b = d.dot(y) / y.length2;
    final e = d.dot(z) / z.length2;
    return a * a + b * b + e * e;
  });

  Stone _chunk(
    Vector3 at,
    Vector3 x,
    Vector3 y,
    Vector3 z,
    int cuts,
    double rough,
    List<Cut> more,
  ) {
    final lx = x.length2, ly = y.length2, lz = z.length2;
    return cutStone(at, math.sqrt(lx + ly + lz) * 1.6, [
      ...more,
      for (final w in ways(math.max(6, cuts - plain), rough))
        () {
          final n = x * (w.x / lx) + y * (w.y / ly) + z * (w.z / lz);
          final k = n.length;
          n.scale(1 / k);
          return Cut(n, n.dot(at) + _rnd(0.84, 1.04) / k);
        }(),
    ])!;
  }

  /// The stone with a flat face square to each of [ways], that just holds
  /// every one of [balls] (its middle, how thick).
  Stone holding(List<(Vector3, double)> balls, List<Vector3> ways) {
    final mid =
        balls.fold(Vector3.zero(), (s, b) => s + b.$1) /
        balls.length.toDouble();
    final size = balls.fold(
      0.0,
      (s, b) => math.max(s, (b.$1 - mid).length + b.$2),
    );
    return cutStone(mid, size * 3, [
      for (final n in ways)
        Cut(
          n,
          balls.fold(
            double.negativeInfinity,
            (d, b) => math.max(d, n.dot(b.$1) + b.$2),
          ),
        ),
    ])!;
  }

  /// The stone a joint turns on: a worn lump at [at], nowhere thinner than
  /// [r].
  Stone knob(Vector3 at, double r, {int cuts = 10}) =>
      holding([(at, r)], ways(math.max(8, cuts - plain), 0.16));

  /// A long stone from [a] to [b], cut for the joints at its ends to turn:
  /// round [a] it is worn to a knob nowhere thinner than [ra] (whatever it
  /// turns in stays shut), [thick] in the middle, and its far end is broken
  /// back until every corner of it lies within [socket] of [b]: inside the
  /// knob of the stone that turns there, however that is turned. No corner
  /// can come out through it, and the two never part.
  Stone link(
    Vector3 a,
    double ra,
    double thick,
    Vector3 b,
    double socket, {
    double at = 0.45,
    double flat = 1,
    Vector3? up,
    int sides = 5,
  }) {
    final d = b - a, l2 = d.length2;
    return _neat(
      () => _link(a, ra, thick, b, socket, at, flat, up, sides),
      (c) => (c - a - d * ((c - a).dot(d) / l2).clamp(0.0, 1.0)).length2,
    );
  }

  Stone _link(
    Vector3 a,
    double ra,
    double thick,
    Vector3 b,
    double socket,
    double at,
    double flat,
    Vector3? up,
    int sides,
  ) {
    final (d, s, o) = _frame(a, b, up);
    final turn = _rnd(0, 6.28);
    // (A ring of ways round it, leaning [lean] on toward [b].)
    List<Vector3> ring(int n, double lean, double from, double rough) => [
      for (var i = 0; i < n; i++)
        () {
          final t = from + 2 * math.pi * (i + _rnd(-0.16, 0.16)) / n;
          final l = lean + _rnd(-rough, rough);
          return (s * math.cos(t) + o * math.sin(t)) * math.cos(l) +
              d * math.sin(l);
        }(),
    ];
    final ends = plain > 5
        ? 1
        : plain > 4
        ? 2
        : plain > 1
        ? 3
        : 4;
    final ways = [
      (-d + s * _rnd(-0.2, 0.2) + o * _rnd(-0.2, 0.2)).normalized(),
      ...ring(ends, -0.82, turn + 0.5, 0.12),
      ...ring(math.max(plain > 5 ? 3 : 4, sides - plain ~/ 2), 0, turn, 0.1),
      ...ring(ends, 0.8, turn + 0.9, 0.1),
      d,
    ];
    final long = (b - a).length;
    final m = a + d * (long * (at + _rnd(-0.06, 0.06)));
    // (Uneven: a lump on one side of it.)
    final w = _rnd(0, 6.28);
    final off =
        (s * math.cos(w) + o * math.sin(w)) * (thick * _rnd(0.04, 0.14));
    final heart = [
      (m + off, thick * 0.94),
      if (flat != 1) (m - s * (thick * (1 - flat)), thick * flat),
      if (flat != 1) (m + s * (thick * (1 - flat)), thick * flat),
    ];
    if (flat != 1) heart.removeAt(0);
    // (Cut again and again, its far end a little thinner each time, until it
    // fits: what the rest of it takes stays as it is.)
    final balls = [(a, ra), ...heart];
    final most = [
      for (final n in ways)
        balls.fold(
          double.negativeInfinity,
          (d, b) => math.max(d, n.dot(b.$1) + b.$2),
        ),
    ];
    final tip = b + d * (socket * 0.12);
    final near = socket * 0.95, short = -socket * 0.35;
    final mid =
        (balls.fold(Vector3.zero(), (s, b) => s + b.$1) + tip) /
        (balls.length + 1).toDouble();
    final wide = balls.fold(
      0.0,
      (s, b) => math.max(s, (b.$1 - mid).length + b.$2),
    );
    List<Cut> cut(double e) {
      final cuts = [
        for (final (i, n) in ways.indexed)
          Cut(n, math.max(most[i], n.dot(tip) + e)),
      ];
      _bench.cut(mid, math.max(wide, (tip - mid).length + e) * 3, cuts);
      return cuts;
    }

    bool fits() => _bench.every((x, y, z) {
      final cx = x - b.x, cy = y - b.y, cz = z - b.z;
      return cz * d.z + cy * d.y + cx * d.x < short ||
          math.sqrt(cz * cz + cy * cy + cx * cx) < near;
    });
    // (The thinner it is the better it fits: halved down to the first.)
    final sizes = [socket * 0.8];
    while (sizes.last >= socket * 0.2) {
      sizes.add(sizes.last * 0.94);
    }
    var first = 0, last = sizes.length - 1;
    while (first < last) {
      final half = (first + last) ~/ 2;
      cut(sizes[half]);
      if (fits()) {
        last = half;
      } else {
        first = half + 1;
      }
    }
    final cuts = cut(sizes[first]);
    return Stone(_bench.faces(cuts), cuts);
  }

  /// A long stone worn to a knob round [a], nowhere thinner than [r] there,
  /// running out to a point at [b].
  Stone fang(
    Vector3 a,
    Vector3 b,
    double r, {
    int sides = 5,
    double wide = 1,
    Vector3? up,
  }) {
    final (d, s, o) = _frame(a, b, up);
    if (plain > 4) sides = math.max(4, sides - 1);
    final belly = plain > 4 ? 3 : 4;
    final turn = _rnd(0, 6.28), long = (b - a).length;
    final balls = [
      (a, r),
      if (wide > 1) (a + s * (r * (wide - 1)), r),
      if (wide > 1) (a - s * (r * (wide - 1)), r),
      // (A little belly, so it is no cone.)
      (
        a + d * (long * 0.3) + o * (r * _rnd(-0.1, 0.25)),
        r * (1 - r / long) * _rnd(0.86, 0.94),
      ),
      (b, 0.0),
    ];
    final lean = math.asin((r / long).clamp(0.0, 0.9));
    Vector3 way(double t, double l) =>
        (s * math.cos(t) + o * math.sin(t)) * math.cos(l) + d * math.sin(l);
    return holding(balls, [
      for (var i = 0; i < sides; i++)
        way(
          turn + 2 * math.pi * (i + _rnd(-0.16, 0.16)) / sides,
          lean + _rnd(0.0, 0.05),
        ),
      for (var i = 0; i < belly; i++)
        way(
          turn + 0.6 + 2 * math.pi * (i + _rnd(-0.15, 0.15)) / belly,
          -0.82 + _rnd(-0.1, 0.1),
        ),
      (-d + s * _rnd(-0.2, 0.2) + o * _rnd(-0.2, 0.2)).normalized(),
    ]);
  }

  /// What [make] cuts for a foot [r] thick, made smaller until every corner
  /// of its foot is inside one of [on].
  Stone seated(
    List<Stone> on,
    double r,
    Stone Function(double r) make,
    bool Function(Vector3 c, double r) foot,
  ) {
    final now = _r.nextInt(1 << 30);
    for (var k = r; ; k *= 0.92) {
      _r = math.Random(now);
      final made = make(k);
      if (k < r * 0.3 ||
          made.corners.every(
            (c) => !foot(c, k) || on.any((o) => o.out(c) < -r * 0.02),
          )) {
        return made;
      }
    }
  }

  (Vector3, Vector3, Vector3) _frame(Vector3 a, Vector3 b, Vector3? up) {
    final d = (b - a).normalized();
    var s = (up ?? Vector3(0, 1, 0)).cross(d);
    if (s.length < 0.05) s = Vector3(1, 0, 0) - d * d.x;
    s.normalize();
    return (d, s, d.cross(s));
  }

  /// A splinter [r] thick at [a], split to a point at [b].
  Stone shard(
    Vector3 a,
    Vector3 b,
    double r, {
    double back = 0.5,
    int sides = 5,
    double wide = 1,
    Vector3? up,
  }) {
    final (d, s, o) = _frame(a, b, up);
    final turn = _rnd(0, 6.28), long = (b - a).length;
    final cuts = <Cut>[
      for (var i = 0; i < sides; i++)
        () {
          final t = turn + 2 * math.pi * (i + _rnd(-0.2, 0.2)) / sides;
          final way = s * (math.cos(t) * wide) + o * math.sin(t);
          final k = r * _rnd(0.78, 1.08);
          // (Through the point, and [k] out at its foot.)
          final n = (way.normalized() + d * (k * way.length / long))
            ..normalize();
          return Cut(n, n.dot(b));
        }(),
      Cut(-d, -d.dot(a) + r * back),
      () {
        final n = (-d + s * _rnd(-0.9, 0.9) + o * _rnd(-0.9, 0.9)).normalized();
        return Cut(n, n.dot(a) + r * (back + 0.3));
      }(),
    ];
    return cutStone((a + b) / 2, long + r * 3, cuts)!;
  }

  /// The solid inside [hull] broken into a stone about each of [sites], all
  /// of them fitting; each breaks its own way outside, and stands out more or
  /// less of [deep].
  List<Stone> broken(
    List<Cut> hull,
    List<Vector3> sites,
    Vector3 middle,
    double size,
    double deep, {
    List<Cut> more = const [],
  }) {
    final out = <Stone>[];
    for (final (i, p) in sites.indexed) {
      final proud = _rnd(-0.35, 1) * deep;
      final away = (p - middle)
        ..y *= 1.4
        ..normalize();
      final cuts = <Cut>[
        ...more,
        for (final (j, q) in sites.indexed)
          if (i != j)
            () {
              // (A little over the middle, so no crack goes right through;
              // the crack not square to the two, the same for both.)
              final n = (q - p).normalized();
              final tilt = Vector3(
                math.sin(7.0 * (i + j) + 1),
                math.sin(5.0 * (i + j) + 2),
                math.sin(3.0 * (i + j) + 3),
              );
              final m = (n + tilt * (j > i ? 0.16 : -0.16)).normalized();
              return Cut(m, m.dot((p + q) / 2) + deep * 0.12, inner: true);
            }(),
        for (final c in hull)
          Cut(c.n, c.d + proud * math.max(0.0, c.n.dot(away))),
        // (Corners knocked off it, outside.)
        for (var k = plain ~/ 2; k < 3; k++)
          () {
            final n =
                (away +
                        Vector3(
                          _rnd(-0.85, 0.85),
                          _rnd(-0.6, 0.6),
                          _rnd(-0.85, 0.85),
                        ))
                    .normalized();
            var far = double.infinity;
            for (final c in hull) {
              final v = c.n.dot(n);
              if (v > 1e-6) far = math.min(far, (c.d - c.n.dot(p)) / v);
            }
            return Cut(n, n.dot(p) + far * _rnd(0.82, 1.0) + proud);
          }(),
      ];
      final s = cutStone(middle, size, cuts);
      if (s != null) out.add(s);
    }
    return out;
  }

  /// [s] on [m]: every face flat, a piece of the photo on it, as big on a
  /// pebble as the page's texels allow.
  /// [worn]: how much light gets to a place on it (where it meets another
  /// stone, little). [hidden]: whether a face can never be seen, and is
  /// left out. [touching]: how close up against another stone a place
  /// is (1: on it or in it), and so how dark. [sun]: how hard the light from
  /// above is (less on stones that come to lie any way up). [wears]: another
  /// picture on it than its stone.
  void lay(
    Mesher m,
    Stone s, {
    double unit = 0.3,
    bool Function(List<Vector3> face)? hidden,
    double Function(Vector3 p)? touching,
    double Function(Vector3 p)? worn,
    double sun = 1,
    TexRect? wears,
  }) {
    // (Each its own shade of the same rock.)
    final tone = _rnd(0.84, 1.0);
    final inside = Vector3.zero();
    var n = 0, big = 0.0;
    for (final (f, _) in s.faces) {
      for (final p in f) {
        inside.add(p);
        n++;
      }
    }
    inside.scale(1 / n);
    for (final (f, _) in s.faces) {
      for (final p in f) {
        big = math.max(big, (p - inside).length);
      }
    }
    // (Texels a metre: small stones have finer grain, not none.)
    final k = 92 / (unit * math.pow(2 * big / unit, 0.55));
    for (final (f, c) in s.faces) {
      if (c.open || (hidden?.call(f) ?? false)) continue;
      var x = Vector3(0, 1, 0).cross(c.n);
      if (x.length < 0.15) x = Vector3(1, 0, 0) - c.n * c.n.x;
      x.normalize();
      final y = c.n.cross(x);
      var x0 = double.infinity, y0 = double.infinity;
      var x1 = -double.infinity, y1 = -double.infinity;
      for (final p in f) {
        final a = p.dot(x), b = p.dot(y);
        x0 = math.min(x0, a);
        x1 = math.max(x1, a);
        y0 = math.min(y0, b);
        y1 = math.max(y1, b);
      }
      final g = math.min(k, 126 / math.max(1e-9, math.max(x1 - x0, y1 - y0)));
      final ox = _rnd(1, 127 - (x1 - x0) * g),
          oy = _rnd(1, 127 - (y1 - y0) * g);
      final t = _r.nextDouble() < 0.36 ? StoneTex.broken : StoneTex.face;
      m.face(
        f,
        [
          for (final p in f)
            if (wears != null)
              wears.at(
                0.06 + 0.88 * (p.dot(x) - x0) / math.max(1e-9, x1 - x0),
                0.06 + 0.88 * (y1 - p.dot(y)) / math.max(1e-9, y1 - y0),
              )
            else
              (
                t.x + (ox + (p.dot(x) - x0) * g).clamp(0.5, 127.5),
                t.y + (oy + (y1 - p.dot(y)) * g).clamp(0.5, 127.5),
              ),
        ],
        inside: inside,
        light: [
          for (final p in f)
            tone *
                _sun(c.n, sun) *
                (1 - 0.55 * (touching?.call(p) ?? 0)) *
                (worn?.call(p) ?? 1),
        ],
      );
    }
  }

  /// Hard light from above and in front: a stone's faces tell apart.
  static double _sun(Vector3 n, double hard) =>
      0.64 + 0.36 * hard * n.dot(Vector3(-0.3, 0.78, 0.55)).clamp(-0.9, 1.0);
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Cuts that hold all of [pts], one for each of [ways].
List<Cut> hullOf(Iterable<Vector3> pts, Iterable<Vector3> ways) => [
  for (final w in ways)
    Cut(w, pts.fold(-double.infinity, (d, p) => math.max(d, p.dot(w)))),
];

/// The page of a stone body: [px] ([size] square) in its corner, stone of
/// [stone]'s colour in the rest, from our own photo tiles.
Uint32List paintStoneBody(
  Uint32List px,
  int size,
  int scale,
  int stone, {
  Uint32List? rock,
}) {
  final out = widenPage(px, size);
  int mix(int a, int b, double t) {
    int c(int s) =>
        (((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t).round() << s;
    return 0xFF000000 | c(16) | c(8) | c(0);
  }

  int lift(int c, double k) => k < 0
      ? mix(c, 0xFF000000, (-k).clamp(0.0, 1.0))
      : mix(c, 0xFFFFFFFF, k.clamp(0.0, 1.0));
  void fill(TexRect r, int Function(double x, double y) f) {
    final w = (r.w * scale).round();
    for (var j = 0; j < w; j++) {
      for (var i = 0; i < w; i++) {
        out[((r.y * scale).round() + j) * size * 2 +
            (r.x * scale).round() +
            i] = f(
          i / scale,
          j / scale,
        );
      }
    }
  }

  // (A hairline crack where a slow grain crosses nothing.)
  double crack(double x, double y) {
    final v = rockGrain('caveRock', x * 0.33 + 9, y * 0.33 + 4);
    return 1 - _smooth(0.015, 0.07, v.abs());
  }

  fill(StoneTex.face, (x, y) {
    var c = lift(
      stone,
      0.3 * rockGrain('caveRock', x * 0.8, y * 0.8) +
          0.14 * rockGrain('rock', x * 0.5, y * 0.5) +
          0.36 * rockGrain('asphalt', x * 1.5, y * 1.5),
    );
    final stain = rockGrain('caveDirt', x * 0.3, y * 0.3);
    c = mix(c, 0xFF5E4028, 0.3 * _smooth(0.1, 0.6, stain));
    c = mix(c, 0xFF8C8A66, 0.22 * _smooth(0.15, 0.6, -stain));
    return mix(c, 0xFF0C0A09, 0.14 * crack(x, y));
  });
  fill(StoneTex.broken, (x, y) {
    final c = lift(
      mix(stone, 0xFFB8AFA0, 0.3),
      0.26 * rockGrain('rock', x * 0.8, y * 0.8) +
          0.24 * rockGrain('shingle', x * 0.5, y * 0.5) +
          0.14 * rockGrain('asphalt', x, y),
    );
    return mix(c, 0xFF14100E, 0.1 * crack(x + 40, y));
  });
  // (What grows out of it: [rock]'s right-hand top quarter, under that.)
  if (rock != null) {
    final wide = size * 2;
    for (var j = 0; j < size; j++) {
      out.setRange(
        (size + j) * wide + size,
        (size + j) * wide + wide,
        rock,
        j * wide + size,
      );
    }
  }
  return out;
}
