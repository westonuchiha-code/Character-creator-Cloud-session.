// Writes lib/src/scrap_heaps.g.dart: the Room Creator's two scrap heaps
// (scrap_props.dart), piled up from the Car Creator's parts
// (scrap_parts.g.dart), cut where parts run through each other and
// without what never shows. Run it again when those parts change:
//
//   flutter test tool/scrap_heaps_test.dart
//
// It prints how much of each heap's picture (true depth, from ways
// between those it was looked at from) is not as piled up.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/src/scrap_parts.g.dart';
import 'package:room_kit/src/street_objects.dart'
    show ScrapPile, scrapArc, scrapColours;

/// The mound's own colour (by its place in [scrapColours]).
const _core = 6;

/// A triangle stays when at least a square this wide (metres) of it shows.
final _least = double.parse(Platform.environment['LEAST'] ?? '0.005');

void main() {
  test('scrap heaps', () {
    final out = StringBuffer('''
// Written by tool/scrap_heaps_test.dart: do not edit.

''');
    for (final (name, about, pile) in [
      ('scrapHeapBig', 'The big scrap heap', _mound(4.5, 3, 4.4, 104, 5)),
      ('scrapHeap', 'The smaller scrap heap', _mound(2, 2, 1.9, 38, 9)),
    ]) {
      final heap = _cut(pile, core: _core);
      // ignore: avoid_print
      print(
        'HEAP $name: ${pile.length} triangles, ${heap.length} after; '
        'pictures ${(_unlike(pile, heap) * 100).toStringAsFixed(2)}% unlike',
      );
      out.write('''
/// $about: by colour (scrap_props.dart's scrapColours), its triangles'
/// corners (x y z in hundredths of a millimetre, 24 bits each, zlib,
/// base64).
const $name = <(int, String)>[
''');
      for (var c = 0; c < scrapColours.length; c++) {
        final v = [
          for (final p in heap)
            if (p.colour == c)
              for (final q in p.v) ...[q.x, q.y, q.z],
        ];
        if (v.isEmpty) continue;
        final b = Uint8List(v.length * 3);
        for (final (i, x) in v.indexed) {
          final n = (x * 100000).round();
          b[i * 3] = n;
          b[i * 3 + 1] = n >> 8;
          b[i * 3 + 2] = n >> 16;
        }
        final packed = base64Encode(ZLibCodec(level: 9).encode(b));
        out.writeln('  ($c, ');
        for (var i = 0; i < packed.length; i += 72) {
          out.writeln(
            "    '${packed.substring(i, math.min(packed.length, i + 72))}'",
          );
        }
        out.writeln('  ),');
      }
      out.writeln('];\n');
    }
    final path = Platform.environment['OUT'] ?? 'lib/src/scrap_heaps.g.dart';
    File(path).writeAsStringSync(out.toString());
    Process.runSync('dart', ['format', path]);
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Vector3 _at(List<double> p, int i) => Vector3(p[i], p[i + 1], p[i + 2]);

/// A heap [rx] by [rz] (half its size) and about [h] high, of [n] parts.
List<_Piece> _mound(double rx, double rz, double h, int n, int seed) {
  final rnd = math.Random(seed);
  final [pa, pb, pc, steel, pale, ...] = scrapColours;
  final out = ScrapPile();
  // (Two humps, so it is a heap and not a cone.)
  final hump = 0.3 * rx;
  double top(double x, double z) {
    double one(double cx, double cz, double hh, double s) {
      final dx = (x - cx) / (rx * s), dz = (z - cz) / (rz * s);
      final d = math.sqrt(dx * dx + dz * dz);
      return d >= 1 ? 0 : hh * (1 - math.pow(d, 1.5));
    }

    return math.max(
      one(-hump * 0.5, 0, h, 0.84),
      one(hump * 1.4, 0.06 * rz, h * 0.68, 0.6),
    );
  }

  Vector3 normal(double x, double z) {
    const e = 0.08;
    return Vector3(
      (top(x - e, z) - top(x + e, z)) / (2 * e),
      1,
      (top(x, z - e) - top(x, z + e)) / (2 * e),
    )..normalize();
  }

  // The mound itself.
  const cols = 10, rows = 8;
  Vector3 g(int i, int j) {
    final x = (i / cols * 2 - 1) * rx * 0.92,
        z = (j / rows * 2 - 1) * rz * 0.92;
    return Vector3(x, math.max(0, top(x, z) - 0.12), z);
  }

  for (var i = 0; i < cols; i++) {
    for (var j = 0; j < rows; j++) {
      final a = g(i, j), b = g(i + 1, j), c = g(i + 1, j + 1), d = g(i, j + 1);
      if (a.y + b.y + c.y + d.y <= 0) continue;
      out
        ..tri(scrapColours[_core], a, d, c)
        ..tri(scrapColours[_core], a, c, b);
    }
  }
  // The parts, evenly over it (a sunflower's spread), lying the way it
  // slopes, each a little askew.
  const kinds = [
    'door', 'bonnet', 'tyre', 'wing', 'door', 'bumper', 'bonnet', 'tyre',
    'door', 'wing', 'bonnet', 'bumper', 'door', 'bonnet', 'wheel', //
  ];
  final paints = [pa, pb, pc, pa, steel, pb, pale];
  for (var i = 0; i < n; i++) {
    final f = math.sqrt((i + 0.5) / n) * 0.97;
    final a = i * 2.39996 + rnd.nextDouble() * 0.3;
    final x = math.cos(a) * f * (rx - 0.35), z = math.sin(a) * f * (rz - 0.35);
    final kind = kinds[i % kinds.length];
    final paint = paints[rnd.nextInt(paints.length)];
    final up =
        (normal(x, z) +
              Vector3(
                    rnd.nextDouble() - 0.5,
                    rnd.nextDouble() * 0.3,
                    rnd.nextDouble() - 0.5,
                  ) *
                  0.4)
          ..normalize();
    // (Its flat side: a door's, a wing's and a wheel's is z, a bonnet's
    // and a tyre's y; a bumper lies on its back.)
    final flat = switch (kind) {
      'bonnet' || 'tyre' => Vector3(0, 1, 0),
      'bumper' => Vector3(1, 0, 0),
      _ => Vector3(0, 0, 1),
    };
    final q =
        scrapArc(flat, up) *
        Quaternion.axisAngle(flat, rnd.nextDouble() * 2 * math.pi);
    // (Its low corner in the heap, or on the ground at the foot.)
    final at = Vector3(x, top(x, z), z) + up * (rnd.nextDouble() * 0.2);
    var low = double.infinity;
    final m = Matrix4.compose(at, q, Vector3.all(1));
    if (kind != 'tyre') {
      final (corners, _) = scrapParts[kind]!;
      for (var c = 0; c < corners.length; c += 3) {
        low = math.min(
          low,
          m
              .transform3(
                Vector3(
                  corners[c] / 1000,
                  corners[c + 1] / 1000,
                  corners[c + 2] / 1000,
                ),
              )
              .y,
        );
      }
    } else {
      low = at.y - 0.31 * math.sqrt(1 - up.y * up.y) - 0.1 * up.y;
    }
    if (low < 0.01) at.y += 0.01 - low;
    // (None reaches out of the heap's own ground.)
    if (kind == 'tyre') {
      at
        ..x = at.x.clamp(0.36 - rx, rx - 0.36)
        ..z = at.z.clamp(0.36 - rz, rz - 0.36);
    } else {
      final (corners, _) = scrapParts[kind]!;
      final placed = Matrix4.compose(at, q, Vector3.all(1));
      var ox = 0.0, oz = 0.0;
      for (var c = 0; c < corners.length; c += 3) {
        final p = placed.transform3(
          Vector3(
            corners[c] / 1000,
            corners[c + 1] / 1000,
            corners[c + 2] / 1000,
          ),
        );
        if (p.x.abs() - rx + 0.03 > ox.abs()) {
          ox = p.x.sign * (p.x.abs() - rx + 0.03);
        }
        if (p.z.abs() - rz + 0.03 > oz.abs()) {
          oz = p.z.sign * (p.z.abs() - rz + 0.03);
        }
      }
      at
        ..x -= ox
        ..z -= oz;
    }
    if (kind == 'tyre') {
      out.tyre(at, q);
    } else {
      out.part(kind, paint, at, q);
    }
  }
  return [
    for (final MapEntry(key: c, value: p) in out.corners.entries)
      for (var i = 0; i < p.length; i += 9)
        _Piece(
          scrapColours.indexOf(c),
          _at(p, i),
          _at(p, i + 3),
          _at(p, i + 6),
        ),
  ];
}

/// The pieces standing about, found by the half metre of ground they are
/// on.
class _Ground {
  final _cells = <(int, int), Set<_Piece>>{};

  static Iterable<(int, int)> _at(_Piece t) sync* {
    for (var x = (t.lo.x * 2).floor(); x <= (t.hi.x * 2).floor(); x++) {
      for (var z = (t.lo.z * 2).floor(); z <= (t.hi.z * 2).floor(); z++) {
        yield (x, z);
      }
    }
  }

  void add(_Piece t) {
    for (final c in _at(t)) {
      (_cells[c] ??= {}).add(t);
    }
  }

  /// Those whose boxes meet [t]'s.
  Set<_Piece> near(_Piece t) => {
    for (final c in _at(t))
      for (final o in _cells[c] ?? const <_Piece>{})
        if (o.meets(t)) o,
  };
}

/// A triangle, and what it was cut into (none: whole).
class _Cut {
  _Cut(this.whole);
  final _Piece whole;
  List<_Cut> into = const [];

  Iterable<_Piece> get pieces =>
      into.isEmpty ? [whole] : into.expand((c) => c.pieces);

  void by(_Piece o) {
    if (into.isNotEmpty) {
      for (final c in into) {
        c.by(o);
      }
    } else if (o.crosses(whole)) {
      into = [for (final p in whole.cutBy(o)) _Cut(p)];
    }
  }

  void byAll(List<_Piece> o) => o.forEach(by);
}

/// [pile]'s triangles cut where they run through each other, less what
/// nobody can see ([_seen]): the pieces touch along the cuts, so there is
/// an order to draw them in (docs/MODEL_RULES.md, 3), and it looks as it
/// did. The mound's own triangles ([core]) stay whole: what goes into it
/// is cut at them.
List<_Piece> _cut(List<_Piece> pile, {required int core}) {
  final all = _seen(pile);
  // (The mound's first, then the biggest: the smaller of two is cut.)
  all.sort((a, b) {
    final ca = a.colour == core, cb = b.colour == core;
    if (ca != cb) return ca ? -1 : 1;
    return b.size.compareTo(a.size);
  });
  final clashes = _clashes(all);
  final kept = [
    for (final t in all) ...(_Cut(t)..byAll(clashes[t] ?? const [])).pieces,
  ];
  final out = _seen(kept);
  print(
    'N seen ${all.length} cut ${kept.length} seen ${out.length} welded ${_weld(out).length}',
  );
  return Platform.environment['WELD'] == '0' ? out : _weld(out);
}

/// [all] with every corner that lies along another's edge made a corner
/// of that one too, so no hairline opens there.
List<_Piece> _weld(List<_Piece> all) {
  const tight = 0.0002;
  final cells = <(int, int, int), List<Vector3>>{};
  (int, int, int) cell(Vector3 p) =>
      ((p.x * 10).floor(), (p.y * 10).floor(), (p.z * 10).floor());
  final had = <(int, int, int)>{};
  for (final t in all) {
    for (final p in t.v) {
      final k = (
        (p.x * 20000).round(),
        (p.y * 20000).round(),
        (p.z * 20000).round(),
      );
      if (had.add(k)) (cells[cell(p)] ??= []).add(p);
    }
  }
  final out = <_Piece>[];
  for (final t in all) {
    final pad = Vector3.all(tight);
    final (x0, y0, z0) = cell(t.lo - pad);
    final (x1, y1, z1) = cell(t.hi + pad);
    // (Along each edge from its first corner, what lies on it.)
    final on = [
      <(double, Vector3)>[],
      <(double, Vector3)>[],
      <(double, Vector3)>[],
    ];
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        for (var z = z0; z <= z1; z++) {
          for (final p in cells[(x, y, z)] ?? const <Vector3>[]) {
            for (var e = 0; e < 3; e++) {
              final a = t.v[e], d = t.v[(e + 1) % 3] - a;
              final u = (p - a).dot(d) / d.dot(d);
              final l = d.length;
              if (u * l < 0.001 || (1 - u) * l < 0.001) continue;
              if ((a + d * u - p).length > tight) continue;
              on[e].add((u, p));
            }
          }
        }
      }
    }
    var parts = [t.v];
    final ring = <Vector3>[
      for (var e = 0; e < 3; e++) ...[
        t.v[e],
        for (final (_, p) in on[e]..sort((a, b) => a.$1.compareTo(b.$1))) p,
      ],
    ];
    if (ring.length > 3) parts = _fan(ring, t.normal);
    for (final p in parts) {
      out.add(_Piece(t.colour, p[0], p[1], p[2]));
    }
  }
  return out;
}

/// The triangles of [ring] (convex, some corners along its edges): the
/// roundest corner first, none flat.
List<List<Vector3>> _fan(List<Vector3> ring, Vector3 up) {
  final r = [...ring];
  final out = <List<Vector3>>[];
  while (r.length > 3) {
    var best = -1;
    var most = 0.0;
    for (var i = 0; i < r.length; i++) {
      final a = r[(i - 1 + r.length) % r.length], b = r[i];
      final c = r[(i + 1) % r.length];
      final area = (b - a).cross(c - a).dot(up);
      if (area < 1e-9) continue;
      // (What is left must not be flat.)
      final rest = [
        for (var k = 0; k < r.length; k++)
          if (k != i) r[k],
      ];
      var left = 0.0;
      for (var k = 1; k + 1 < rest.length; k++) {
        left += (rest[k] - rest[0]).cross(rest[k + 1] - rest[0]).dot(up);
      }
      if (left < 1e-9) continue;
      final long = math.max(
        (a - b).length,
        math.max((b - c).length, (c - a).length),
      );
      final good = area / (long * long);
      if (good > most) {
        most = good;
        best = i;
      }
    }
    if (best < 0) break;
    out.add([
      r[(best - 1 + r.length) % r.length],
      r[best],
      r[(best + 1) % r.length],
    ]);
    r.removeAt(best);
  }
  if (r.length == 3) out.add(r);
  return out;
}

/// A way of looking at a heap: from [turn] round and [up] over the
/// ground, [px] metres a pixel, [w] pixels each way about the middle of
/// its foot.
class _View {
  _View(double turn, double up, this.px, this.w)
    : eye = Vector3(
        math.sin(turn) * math.cos(up),
        math.sin(up),
        math.cos(turn) * math.cos(up),
      ),
      ex = Vector3(math.cos(turn), 0, -math.sin(turn)) {
    ey = eye.cross(ex);
  }

  final double px;
  final int w;
  final Vector3 eye, ex;
  late final Vector3 ey;

  bool faces(_Piece t) => t.normal.dot(eye) > 0;

  /// Calls [f] with each pixel [t] covers and how near it is there.
  void over(_Piece t, void Function(int i, double near) f) {
    if (!faces(t)) return;
    final [a, b, c] = t.v;
    final ax = ex.dot(a) / px + w / 2, ay = ey.dot(a) / px + w / 2;
    final bx = ex.dot(b) / px + w / 2 - ax, by = ey.dot(b) / px + w / 2 - ay;
    final cx = ex.dot(c) / px + w / 2 - ax, cy = ey.dot(c) / px + w / 2 - ay;
    final area = bx * cy - cx * by;
    if (area.abs() < 1e-9) return;
    final az = eye.dot(a), bz = eye.dot(b) - az, cz = eye.dot(c) - az;
    final x0 = (ax + math.min(0, math.min(bx, cx))).floor();
    final x1 = (ax + math.max(0, math.max(bx, cx))).floor();
    final y0 = (ay + math.min(0, math.min(by, cy))).floor();
    final y1 = (ay + math.max(0, math.max(by, cy))).floor();
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final qx = x + 0.5 - ax, qy = y + 0.5 - ay;
        final l1 = (qx * cy - cx * qy) / area;
        final l2 = (bx * qy - qx * by) / area;
        if (l1 < 0 || l2 < 0 || l1 + l2 > 1) continue;
        f(y * w + x, az + bz * l1 + cz * l2);
      }
    }
  }

  /// Which of [all] is in front in each pixel, by true depth (-1: none).
  Int32List front(List<_Piece> all) {
    final who = Int32List(w * w)..fillRange(0, w * w, -1);
    final near = Float64List(w * w)
      ..fillRange(0, w * w, double.negativeInfinity);
    for (final (i, t) in all.indexed) {
      over(t, (p, d) {
        if (d <= near[p]) return;
        near[p] = d;
        who[p] = i;
      });
    }
    return who;
  }
}

/// The ways a heap is looked at: round it at each height, from just
/// under level, and from straight above.
List<_View> _ways(
  List<_Piece> all, {
  required int turns,
  required List<double> ups,
  required double px,
}) => [
  for (final up in ups)
    for (var t = 0; t < (up > 1.5 ? 1 : turns); t++)
      _View(t * 2 * math.pi / turns + up, up, px, _wide(all, px)),
];

const _ups = [-0.12, 0.2, 0.5, 0.85, 1.2, math.pi / 2];

/// The pixels a picture needs for a heap up to [r] metres from the
/// middle of its foot.
int _wide(List<_Piece> all, double px) {
  var r = 0.0;
  for (final t in all) {
    for (final p in t.v) {
      r = math.max(r, p.length);
    }
  }
  return (r * 2 / px).ceil() + 4;
}

/// Those of [all] of which a spot [_least] wide shows from somewhere
/// round the heap.
List<_Piece> _seen(List<_Piece> all) {
  const px = 0.01;
  final most = Int32List(all.length);
  for (final v in _ways(all, turns: 16, ups: _ups, px: px)) {
    final n = Int32List(all.length);
    for (final i in v.front(all)) {
      if (i >= 0) n[i]++;
    }
    for (var i = 0; i < n.length; i++) {
      most[i] = math.max(most[i], n[i]);
    }
  }
  return [
    for (final (i, p) in all.indexed)
      if (most[i] * px * px >= _least * _least) p,
  ];
}

/// For each of [all], those before it that it runs through where it
/// shows: from some way each is in front of the other somewhere, so no
/// order of the two is right there.
Map<_Piece, List<_Piece>> _clashes(List<_Piece> all) {
  final ground = _Ground(), pairs = <(int, int), int>{};
  final at = {for (final (i, t) in all.indexed) t: i};
  final others = List.generate(all.length, (_) => <int>[]);
  for (final (i, t) in all.indexed) {
    for (final o in ground.near(t)) {
      if (!o.crosses(t)) continue;
      pairs[(at[o]!, i)] = 0;
      others[i].add(at[o]!);
      others[at[o]!].add(i);
    }
    ground.add(t);
  }
  for (final v in _ways(all, turns: 32, ups: _ups, px: 0.01)) {
    final who = v.front(all);
    // (By the one in front and the one under it, in how many pixels.)
    final over = <(int, int), int>{};
    for (final (j, t) in all.indexed) {
      if (others[j].isEmpty) continue;
      final mine = others[j].toSet();
      v.over(t, (p, _) {
        final f = who[p];
        if (mine.contains(f)) over[(f, j)] = (over[(f, j)] ?? 0) + 1;
      });
    }
    for (final MapEntry(key: (f, j), value: n) in over.entries) {
      if (f > j) continue;
      final back = over[(j, f)];
      if (back != null) pairs[(f, j)] = pairs[(f, j)]! + math.min(n, back);
    }
  }
  final out = <_Piece, List<_Piece>>{};
  var c = 0;
  for (final MapEntry(key: (o, t), value: n) in pairs.entries) {
    if (n < _worth) continue;
    c++;
    (out[all[t]] ??= []).add(all[o]);
  }
  print(
    'N clashes ${pairs.length}, seen ${pairs.values.where((n) => n > 0).length}, worth $c',
  );
  return out;
}

final _worth = int.parse(Platform.environment['WORTH'] ?? '1');

/// How much of the pictures of [a] shows another colour in [b]'s (0-1),
/// from ways between those [_seen] looks from.
double _unlike(List<_Piece> a, List<_Piece> b) {
  const px = 0.015;
  var all = 0, other = 0;
  for (final v in _ways(a, turns: 7, ups: const [0.05, 0.4, 0.85], px: px)) {
    final pa = v.front(a), pb = v.front(b);
    for (var i = 0; i < pa.length; i++) {
      if (pa[i] < 0) continue;
      all++;
      if (pb[i] < 0 || a[pa[i]].colour != b[pb[i]].colour) other++;
    }
  }
  return other / all;
}

/// A triangle of a heap, to cut where others run through it.
class _Piece {
  _Piece(this.colour, Vector3 a, Vector3 b, Vector3 c) : v = [a, b, c] {
    final n = (b - a).cross(c - a);
    size = n.length;
    normal = size > 1e-12 ? n * (1 / size) : Vector3(0, 1, 0);
    off = normal.dot(a);
    double least(double Function(Vector3 p) of) =>
        math.min(of(a), math.min(of(b), of(c)));
    double most(double Function(Vector3 p) of) =>
        math.max(of(a), math.max(of(b), of(c)));
    lo = Vector3(least((p) => p.x), least((p) => p.y), least((p) => p.z));
    hi = Vector3(most((p) => p.x), most((p) => p.y), most((p) => p.z));
  }

  final int colour;
  final List<Vector3> v;
  late final double size, off;
  late final Vector3 normal, lo, hi;

  /// How far through each other two may go and still count as touching
  /// (metres).
  static final touch = double.parse(Platform.environment['TO'] ?? '0.003');

  /// Whether the boxes round the two meet.
  bool meets(_Piece o) =>
      lo.x <= o.hi.x &&
      o.lo.x <= hi.x &&
      lo.y <= o.hi.y &&
      o.lo.y <= hi.y &&
      lo.z <= o.hi.z &&
      o.lo.z <= hi.z;

  /// How far [p] is in front of this one's plane.
  double front(Vector3 p) => normal.dot(p) - off;

  /// Where this one's edges go through [o]'s plane, along [dir] (null:
  /// it does not reach [touch] through it on both sides).
  (double, double)? _through(_Piece o, Vector3 dir) {
    final d = [for (final p in v) o.front(p)];
    if (!d.any((x) => x > touch) || !d.any((x) => x < -touch)) return null;
    var a = double.infinity, b = -double.infinity;
    for (var i = 0; i < 3; i++) {
      final j = (i + 1) % 3;
      if ((d[i] > 0) == (d[j] > 0)) continue;
      final at = dir.dot(v[i] + (v[j] - v[i]) * (d[i] / (d[i] - d[j])));
      a = math.min(a, at);
      b = math.max(b, at);
    }
    return (a, b);
  }

  /// Whether the two run through each other.
  bool crosses(_Piece o) {
    if (!meets(o)) return false;
    final dir = normal.cross(o.normal);
    if (dir.length < 1e-4) return false;
    dir.normalize();
    final a = _through(o, dir);
    if (a == null) return false;
    final b = o._through(this, dir);
    if (b == null) return false;
    return math.min(a.$2, b.$2) - math.max(a.$1, b.$1) > touch;
  }

  /// This one in pieces, cut along [o]'s plane.
  List<_Piece> cutBy(_Piece o) {
    final d = [for (final p in v) o.front(p)];
    // (The corner alone on its side, then the other two.)
    var i = 0;
    while ((d[i] > 0) == (d[(i + 1) % 3] > 0) ||
        (d[i] > 0) == (d[(i + 2) % 3] > 0)) {
      i++;
    }
    final j = (i + 1) % 3, k = (i + 2) % 3;
    final a = v[i], b = v[j], c = v[k];
    final ab = a + (b - a) * (d[i] / (d[i] - d[j]));
    final ac = a + (c - a) * (d[i] / (d[i] - d[k]));
    return [
      for (final (p, q, r) in [(a, ab, ac), (ab, b, c), (ab, c, ac)])
        if ((q - p).cross(r - p).length > 1e-7) _Piece(colour, p, q, r),
    ];
  }
}
