/// An eye set in a skin that is not smooth (flesh, folds, stone): a ball that
/// clears what is under it all over, and a lid round it, from the ball down
/// into the skin. So its edge is its lid's, always round, never where the
/// skin's own faces happen to cut through it.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show TexRect;
import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import '../model.dart';

/// How much of an eye shows inside its lid (a share of its half width).
const eyeShows = 0.92;

/// Where its lid ends on top.
const _clear = eyeShows + 0.16;

/// The skin round an eye, to seat it on: the faces of [body] (which stands at
/// the root) near it, and how each of its corners follows the skeleton.
class EyeBed {
  EyeBed(MonsterPiece body, this.at, Vector3 normal, double reach)
    : n = normal.normalized() {
    var a = Vector3(0, 1, 0) - n * n.y;
    if (a.length < 1e-6) a = Vector3(0, 0, 1) - n * n.z;
    up = a..normalize();
    side = n.cross(up);
    final p = body.mesh.positions, idx = body.mesh.indices;
    final skin = body.skin;
    Map<String, double> goes(int i) => {
      if (skin == null)
        body.joint: 1.0
      else
        for (var q = 0; q < 4; q++)
          if (skin.weight[i * 4 + q] > 0)
            skin.joints[skin.index[i * 4 + q]]: skin.weight[i * 4 + q],
    };
    Vector3 place(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]) - at;
    for (var i = 0; i + 2 < idx.length; i += 3) {
      final c = [for (var q = 0; q < 3; q++) place(idx[i + q])];
      if (c.any((v) => v.length < reach)) {
        _near.add((c, [for (var q = 0; q < 3; q++) goes(idx[i + q])]));
      }
      // (Only what faces out as it does, and is under or by it.)
      if ((c[1] - c[0]).cross(c[2] - c[0]).dot(n) <= 0) continue;
      final f = [for (final v in c) (v.dot(up), v.dot(side), v.dot(n))];
      bool past(double Function((double, double, double)) of) =>
          f.every((v) => of(v) > reach) || f.every((v) => of(v) < -reach);
      if (past((v) => v.$1) || past((v) => v.$2)) continue;
      _faces.add(f);
      _goes.add([for (var q = 0; q < 3; q++) goes(idx[i + q])]);
    }
  }
  final Vector3 at, n;
  late final Vector3 up, side;
  final _faces = <List<(double, double, double)>>[];
  final _goes = <List<Map<String, double>>>[];
  final _near = <(List<Vector3>, List<Map<String, double>>)>[];

  /// The place on the skin [far] out at [turn], as the skeleton carries it
  /// ([bind]: where each joint is at rest).
  _Spot? _spot(double far, double turn, Map<String, Vector3> bind) {
    final x = far * math.cos(turn), y = far * math.sin(turn);
    final it = _under(x, y);
    if (it == null) return null;
    final (z, i, u, v) = it;
    final to = <String, (double, Vector3)>{};
    for (final (q, k) in [u, v, 1 - u - v].indexed) {
      final (a, b, c) = _faces[i][q];
      final p = at + up * a + side * b + n * c;
      _goes[i][q].forEach((j, w) {
        final (w0, v0) = to[j] ?? (0.0, Vector3.zero());
        to[j] = (w0 + w * k, v0 + (p - bind[j]!) * (w * k));
      });
    }
    return _Spot(far, turn, at + up * x + side * y + n * z, [
      for (final e in to.entries) (e.key, e.value.$1, e.value.$2),
    ]);
  }

  /// Places all over the skin's own faces within [far], whichever way they
  /// face: a fold beside the eye can come over it.
  Iterable<_Spot> _about(
    double size,
    double far,
    Map<String, Vector3> bind,
  ) sync* {
    final seen = <(int, int, int)>{};
    // (As close together as a third of the eye.)
    List<List<double>> ways(int n) => [
      for (var i = 0; i <= n; i++)
        for (var j = 0; i + j <= n; j++) [i / n, j / n, (n - i - j) / n],
    ];
    final all = [for (var n = 1; n <= 5; n++) ways(n)];
    for (final (c, goes) in _near) {
      final long = math.max(
        (c[0] - c[1]).length,
        math.max((c[1] - c[2]).length, (c[2] - c[0]).length),
      );
      for (final k in all[(long / (0.35 * size)).ceil().clamp(1, 5) - 1]) {
        final p = c[0] * k[0] + c[1] * k[1] + c[2] * k[2];
        // (Nor from deep under it.)
        if (p.length > far || p.dot(n) < -2 * size) continue;
        final fine = p.length < 1.3 * size
            ? 8
            : p.length < 3 * size
            ? 4.5
            : 2.6;
        int cell(double v) => (v / size * fine).round();
        if (!seen.add((cell(p.x), cell(p.y), cell(p.z)))) continue;
        final to = <String, (double, Vector3)>{};
        for (var q = 0; q < 3; q++) {
          if (k[q] == 0) continue;
          goes[q].forEach((j, w) {
            final (w0, v0) = to[j] ?? (0.0, Vector3.zero());
            to[j] = (w0 + w * k[q], v0 + (at + c[q] - bind[j]!) * (w * k[q]));
          });
        }
        final x = p.dot(up), y = p.dot(side);
        yield _Spot(math.sqrt(x * x + y * y), math.atan2(y, x), at + p, [
          for (final e in to.entries) (e.key, e.value.$1, e.value.$2),
        ]);
      }
    }
  }

  /// How high the skin is, along the eye's own way out, [far] from its middle
  /// at [turn] (null: there is none).
  double? high(double far, double turn) => on(far, turn)?.$1;

  /// That, and how the skin there follows the skeleton.
  (double, Map<String, double>)? on(double far, double turn) {
    final top = _under(far * math.cos(turn), far * math.sin(turn));
    if (top == null) return null;
    final (z, i, u, v) = top;
    final sum = <String, double>{};
    for (final (q, k) in [u, v, 1 - u - v].indexed) {
      _goes[i][q].forEach((j, w) => sum[j] = (sum[j] ?? 0) + w * k);
    }
    // (The four that count most, as a corner follows no more.)
    final most = sum.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final four = most.take(4).toList();
    final all = four.fold(0.0, (n, e) => n + e.value);
    return (z, {for (final e in four) e.key: e.value / all});
  }

  /// The skin at ([x], [y]): how high, on which face, and where on it.
  (double, int, double, double)? _under(double x, double y) {
    (double, int, double, double)? top;
    for (final (i, f) in _faces.indexed) {
      final (ax, ay, az) = f[0];
      final (bx, by, bz) = f[1];
      final (cx, cy, cz) = f[2];
      final d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
      if (d.abs() < 1e-14) continue;
      final u = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d;
      final v = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d;
      if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
      final z = u * az + v * bz + (1 - u - v) * cz;
      if (top == null || z > top.$1) top = (z, i, u, v);
    }
    return top;
  }
}

/// An eye of [radius] on [bed] into [m], [k] round: its ball with the picture
/// [ball], its lid's wet edge with [edge], and the rest of the lid with the
/// skin's own picture ([skin], at a place on it). Its ball and its lid's edge
/// go whole with [joint], which rides on the skin (the [EyeSeat] says where);
/// the lid's foot goes with the skin itself.
EyeSeat seatedEye(
  Mesher m,
  EyeBed bed,
  Map<String, Vector3> bind,
  String joint,
  double radius,
  TexRect ball,
  TexRect edge,
  (double, double) Function(Vector3 p) skin, {
  int k = 12,
  double lid = 1.24,
  bool plain = false,
}) {
  final r = radius;
  final goes = {joint: 1.0};
  double turn(int j) => 2 * math.pi * j / k;
  // How high the skin comes under it: round its rim, and inside it.
  var rim = double.negativeInfinity;
  final under = <(double, double)>[(0, bed.high(0, 0) ?? 0)];
  for (var j = 0; j < 2 * k; j++) {
    final g = math.pi * j / k;
    for (final f in const [0.25, 0.5, 0.7, 0.85, 0.95, 1.05, 1.15]) {
      final z = bed.high(f * r, g);
      if (z == null) continue;
      f < 0.9 ? under.add((f, z)) : rim = math.max(rim, z);
    }
  }
  if (rim.isInfinite) rim = -0.1 * r;
  final z0 = rim + 0.05 * r;
  // Its ball: as round as it must be to clear the rest.
  double cap(double f) => math.sqrt(math.max(0, 1 - 0.8 * f * f)) - _rim;
  var bulge = 0.62 * r;
  for (final (f, z) in under) {
    bulge = math.max(bulge, (z + 0.06 * r - z0) / cap(f));
  }
  Vector3 on(double f, double z, int j) =>
      bed.at +
      bed.up * (math.cos(turn(j)) * f * r) +
      bed.side * (math.sin(turn(j)) * f * r) +
      bed.n * z;
  final mid = bed.at + bed.n * (z0 - r);
  final sort = bed.n * r;
  (double, double) look(double f, int j) {
    final q = f < 0.74 ? f / 0.74 * 0.66 : 0.66 + (f - 0.74) * 0.34 / 0.26;
    return ball.at(
      0.5 + 0.5 * q * math.sin(turn(j)),
      0.5 - 0.5 * q * math.cos(turn(j)),
    );
  }

  m.defaultWeights = goes;
  final rings = plain && k < 7
      ? const [_ball]
      : plain
      ? const [0.55, _ball]
      : const [0.42, 0.76, _ball];
  final apex = bed.at + bed.n * (z0 + bulge * cap(0));
  for (var i = 0; i < rings.length; i++) {
    for (var j = 0; j < k; j++) {
      final f = rings[i], z = z0 + bulge * cap(f);
      if (i == 0) {
        m.face(
          [apex, on(f, z, j), on(f, z, j + 1)],
          [ball.at(0.5, 0.5), look(f, j), look(f, j + 1)],
          inside: mid,
          sort: sort,
        );
        continue;
      }
      final f0 = rings[i - 1], y = z0 + bulge * cap(f0);
      m.face(
        [on(f0, y, j), on(f, z, j), on(f, z, j + 1), on(f0, y, j + 1)],
        [look(f0, j), look(f, j), look(f, j + 1), look(f0, j + 1)],
        inside: mid,
        sort: sort,
      );
    }
  }

  // Its lid: up out of the ball, over, and down into the skin.
  final shows = z0 + bulge * cap(eyeShows);
  // Where it meets the skin: in closer where the body ends before that.
  var loose = false;
  (Vector3, Map<String, double>) foot(int j) {
    for (var f = lid; f > eyeShows + 0.08; f -= 0.04) {
      final it = bed.on(f * r, turn(j));
      if (it != null) return (on(f, it.$1 - 0.05 * r, j), it.$2);
    }
    loose = true;
    return (on(eyeShows + 0.08, z0 - 0.8 * r, j), goes);
  }

  final lidTop = math.max(shows, z0) + 0.08 * r;
  final rows = <(List<Vector3>, List<Map<String, double>>)>[
    (
      [for (var j = 0; j <= k; j++) on(eyeShows, shows - 0.1 * r, j)],
      [for (var j = 0; j <= k; j++) goes],
    ),
    (
      [for (var j = 0; j <= k; j++) on(eyeShows + 0.03, lidTop, j)],
      [for (var j = 0; j <= k; j++) goes],
    ),
    if (!plain)
      (
        [for (var j = 0; j <= k; j++) on(eyeShows + 0.16, lidTop, j)],
        [for (var j = 0; j <= k; j++) goes],
      ),
    () {
      final at = [for (var j = 0; j <= k; j++) foot(j)];
      return ([for (final (p, _) in at) p], [for (final (_, w) in at) w]);
    }(),
  ];
  for (var i = 0; i + 1 < rows.length; i++) {
    final (a, wa) = rows[i];
    final (b, wb) = rows[i + 1];
    for (var j = 0; j < k; j++) {
      final four = [a[j], b[j], b[j + 1], a[j + 1]];
      (double, double) wet(int j, double v) => edge.at((j % 2).toDouble(), v);
      // (Each the same way round: out of the ball, over it, down.)
      final face = (four[2] - four[0]).cross(four[3] - four[1]);
      final c = (four[0] + four[2]) / 2;
      m.face(
        four,
        i == 0
            ? [wet(j, 0.3), wet(j, 0.1), wet(j + 1, 0.1), wet(j + 1, 0.3)]
            : [for (final p in four) skin(p)],
        inside: c - face.normalized() * r,
        weights: [wa[j], wb[j], wb[j + 1], wa[j + 1]],
        sort: sort * 2.4,
      );
    }
  }
  m.defaultWeights = null;

  final spots = <_Spot>[
    for (final f in const [0.0, 0.35, 0.65, 0.9, 1.1, 1.35, 1.65, 2.0, 2.4])
      for (var j = 0; j < (f == 0 ? 1 : 12); j++)
        ?bed._spot(f * r, math.pi * j / 6, bind),
    ...bed._about(r, (plain ? 8 : 2.6) * r, bind),
  ];
  return EyeSeat._(
    joint,
    bed,
    r,
    spots,
    (f) => f > eyeShows + 0.16
        ? lidTop + (f - eyeShows - 0.16) * r
        : f > eyeShows
        ? lidTop - 0.03 * r
        : z0 + bulge * cap(f) - 0.03 * r,
    lidTop,
    [
      for (final f in [0.0, ...rings]) (f * r, z0 + bulge * cap(f)),
      (eyeShows * r, shows - 0.1 * r),
      (eyeShows * r + 0.03 * r, lidTop),
      if (!plain) ((eyeShows + 0.16) * r, lidTop),
      if (loose) ((eyeShows + 0.08) * r, z0 - 0.8 * r),
    ],
  );
}

final _rim = math.sqrt(0.2);

/// Where its ball ends, just under its lid.
const _ball = eyeShows + 0.02;

/// A place on the skin: [far] from an eye's middle at [turn], [rest] in the
/// world at rest, and how much of each joint it goes with and where that is to
/// it.
class _Spot {
  _Spot(this.far, this.turn, this.rest, this.goes);
  final double far, turn;
  final Vector3 rest;

  /// How much higher than the eye would have it it is at rest, and how far out
  /// (in its radius): less the nearer it comes to the eye.
  double over = 0, from = 0;
  double room(double f) => from <= _clear
      ? over
      : over * ((f - _clear) / (from - _clear)).clamp(0.0, 1.0);
  final List<(String, double, Vector3)> goes;

  Vector3 posed(Map<String, Matrix4> world) {
    var x = 0.0, y = 0.0, z = 0.0;
    for (final (j, w, v) in goes) {
      final m = world[j]!.storage;
      x += m[0] * v.x + m[4] * v.y + m[8] * v.z + m[12] * w;
      y += m[1] * v.x + m[5] * v.y + m[9] * v.z + m[13] * w;
      z += m[2] * v.x + m[6] * v.y + m[10] * v.z + m[14] * w;
    }
    return Vector3(x, y, z);
  }
}

/// How an eye rides on the skin: always round itself, it turns and goes with
/// what is under it, pushed out as far as it must be to stay clear of it.
class EyeSeat {
  EyeSeat._(
    this.joint,
    this.bed,
    this.radius,
    this._spots,
    this._floor,
    this._top,
    this._round,
  ) {
    _rest = _frame([for (final p in _spots) p.rest]);
    for (final p in _spots) {
      // (What stands higher beside it at rest may do so, out there.)
      p
        ..from = p.far / radius
        ..over = math.max(
          0,
          (p.rest - bed.at).dot(bed.n) - _floor(p.far / radius),
        );
    }
  }
  final String joint;
  final EyeBed bed;
  final double radius;
  final List<_Spot> _spots;

  /// How many of them, from the first, are evenly round it and under it.
  late final _even = _spots.takeWhile((s) => s.far < 1.2 * radius).length;

  /// How high the skin may come under it, [far] from its middle (in its
  /// radius).
  final double Function(double far) _floor;
  final double _top;

  /// The circles that go whole with it: how far from its middle line, and how
  /// far out along it.
  final List<(double, double)> _round;
  late final (Vector3, Matrix4) _rest;

  /// The middle of the skin round it, and which way that lies (up, side, out).
  (Vector3, Matrix4) _frame(List<Vector3> at) {
    final mid = Vector3.zero(), u = Vector3.zero(), v = Vector3.zero();
    var n = 0;
    for (var i = 0; i < _even; i++) {
      mid.add(at[i]);
      n++;
    }
    mid.scale(1 / math.max(1, n));
    for (final (i, s) in _spots.indexed) {
      if (i >= _even) continue;
      u.add((at[i] - mid) * (math.cos(s.turn) * s.far));
      v.add((at[i] - mid) * (math.sin(s.turn) * s.far));
    }
    if (u.length < 1e-12 || v.length < 1e-12) {
      return (mid, _axes(bed.up, bed.side, bed.n));
    }
    return (mid, skinFrame(u, v));
  }

  /// Where it is, and how far it has turned, its skeleton at [world] (both in
  /// the world); never lower than [ground].
  (Vector3, Quaternion) ride(Map<String, Matrix4> world, double ground) {
    final at = [for (final s in _spots) s.posed(world)];
    final (mid0, f0) = _rest;
    final (mid, f) = _frame(at);
    final turn = f * (f0.clone()..transpose()) as Matrix4;
    final up = turn.rotated3(bed.up), side = turn.rotated3(bed.side);
    final n = turn.rotated3(bed.n);
    final to = mid + turn.rotated3(bed.at - mid0);
    var push = 0.0;
    for (final (i, p) in at.indexed) {
      final v = p - to;
      final x = v.dot(up), y = v.dot(side);
      final f = math.sqrt(x * x + y * y) / radius;
      final floor = _floor(f) + _spots[i].room(f);
      push = math.max(push, v.dot(n) - floor);
    }
    // (And a little clear of it, its faces being straight between.)
    push += math.min(push, 0.08 * radius);
    to.add(n * push);
    final tip = math.sqrt(math.max(0, 1 - n.y * n.y));
    var low = to.y + n.y * (_top - 0.2 * radius) - 1.08 * radius * tip;
    // (Its own lowest circle: an eye tipped over the edge reaches lower.)
    for (final (far, out) in _round) {
      low = math.min(low, to.y + n.y * out - far * tip);
    }
    if (low < ground) to.y += ground - low;
    return (to, Quaternion.fromRotation(turn.getRotation()));
  }
}

/// The joints of [count] such eyes.
List<String> ballJoints(int count) => [
  for (var i = 0; i < count; i++) 'eyeball${i + 1}',
];

/// A turn whose own ways are [x], [y] and [z].
Matrix4 _axes(Vector3 x, Vector3 y, Vector3 z) => Matrix4.identity()
  ..setValues(x.x, x.y, x.z, 0, y.x, y.y, y.z, 0, z.x, z.y, z.z, 0, 0, 0, 0, 1);

/// The turn of a patch of skin that lies along [u] and along [v]: square, and
/// as near to the one as to the other. Its third way is out of both.
Matrix4 skinFrame(Vector3 u, Vector3 v) {
  final x = u.normalized(), y = v.normalized();
  final out = x.cross(y)..normalize();
  final half = (x + y).normalized(), over = out.cross(half);
  return _axes((half - over).normalized(), (half + over).normalized(), out);
}
