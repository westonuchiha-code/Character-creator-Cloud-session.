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
import 'package:engine3d/flush_check.dart' show coplanarLayers;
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
    for (final (name, about, mound) in [
      (
        'scrapHeapBig',
        'The big scrap heap',
        (Map<int, Vector3> moved) => _mound(4.5, 3, 4.4, 104, 5, moved),
      ),
      (
        'scrapHeap',
        'The smaller scrap heap',
        (Map<int, Vector3> moved) => _mound(2, 2, 1.9, 38, 9, moved),
      ),
    ]) {
      final pile = mound(const {});
      final heap = _apart(mound);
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
List<_Piece> _mound(
  double rx,
  double rz,
  double h,
  int n,
  int seed,
  Map<int, Vector3> moved,
) {
  final rnd = math.Random(seed);
  final [pa, pb, pc, steel, pale, ...] = scrapColours;
  final out = <_Piece>[];
  void put(ScrapPile pile, int part) {
    for (final MapEntry(key: c, value: p) in pile.corners.entries) {
      for (var i = 0; i < p.length; i += 9) {
        out.add(
          _Piece(
            scrapColours.indexOf(c),
            part,
            _at(p, i),
            _at(p, i + 3),
            _at(p, i + 6),
          ),
        );
      }
    }
  }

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

  final mound = ScrapPile();
  for (var i = 0; i < cols; i++) {
    for (var j = 0; j < rows; j++) {
      final a = g(i, j), b = g(i + 1, j), c = g(i + 1, j + 1), d = g(i, j + 1);
      if (a.y + b.y + c.y + d.y <= 0) continue;
      mound
        ..tri(scrapColours[_core], a, d, c)
        ..tri(scrapColours[_core], a, c, b);
    }
  }
  put(mound, -1);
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
    at.add(moved[i] ?? Vector3.zero());
    final pile = ScrapPile();
    if (kind == 'tyre') {
      pile.tyre(at, q);
    } else {
      pile.part(kind, paint, at, q);
    }
    put(pile, i);
  }
  return out;
}

/// The heap [mound] piles up, cut ([_cut]), with no two parts lying flat
/// on each other: one of the two goes 3 mm off the other, and again.
List<_Piece> _apart(List<_Piece> Function(Map<int, Vector3> moved) mound) {
  final moved = <int, Vector3>{};
  while (true) {
    final heap = _cut(mound(moved), core: _core);
    final flat = _flat(heap);
    // ignore: avoid_print
    print(
      'HEAP flat: ${[for (final (a, b, area) in flat) '${heap[a].part}/${heap[b].part} ${(area * 1e4).toStringAsFixed(2)}']}',
    );
    final now = <int>{};
    for (final (a, b, _) in flat) {
      final (t, o) = heap[a].part > heap[b].part
          ? (heap[a], heap[b])
          : (heap[b], heap[a]);
      if (t.part == o.part || !now.add(t.part)) continue;
      final side = t.v.map(o.front).reduce((a, b) => a + b);
      moved[t.part] =
          (moved[t.part] ?? Vector3.zero()) +
          o.normal * (side < 0 ? -0.003 : 0.003);
    }
    if (now.isEmpty || moved.length > 40) return heap;
  }
}

/// The triangles of [all] that lie flat on each other, and how much
/// (square metres).
List<(int, int, double)> _flat(List<_Piece> all) {
  final layers = coplanarLayers(
    Node(
      children: [
        for (final (i, t) in all.indexed)
          Node(
            name: '$i',
            mesh: Mesh(
              positions: Float32List.fromList([
                for (final p in t.v) ...[p.x, p.y, p.z],
              ]),
              normals: Float32List(9),
              uvs: Float32List(6),
              indices: Uint32List.fromList(const [0, 1, 2]),
            ),
            material: Surface(color: 0xFFFFFFFF),
          ),
      ],
    ),
  );
  return [
    for (final MapEntry(key: pair, value: area) in layers.entries)
      if (pair.split(' | ') case [final a, final b])
        (int.parse(a), int.parse(b), area),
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

/// [pile] without what nobody can see ([_seen]), each flat face of it
/// made anew with an edge wherever another part runs through it in sight
/// ([_clashes]): so there is an order to draw the triangles in
/// (docs/MODEL_RULES.md, 3), and it looks as it did. The mound's own
/// triangles ([core]) take no edges: what goes into it does.
List<_Piece> _cut(List<_Piece> pile, {required int core}) {
  var now = _seen(pile);
  final points = _Points();
  for (final t in now) {
    for (final p in t.v) {
      points.of(p, t.part);
    }
  }
  final faces = _faces(now, points);
  // (Corners that are only on the way along straight edges go.)
  final corners = {for (final f in faces) ...f.corners(points)};
  final ends = <int>{};
  // Again on what comes of it, as a face made anew has other triangles.
  for (var round = 0; round < _rounds; round++) {
    // (The mound's first, then the biggest: the smaller of two is cut.)
    now.sort((a, b) {
      final ca = a.colour == core, cb = b.colour == core;
      if (ca != cb) return ca ? -1 : 1;
      return b.size.compareTo(a.size);
    });
    final face = {
      for (final f in faces)
        for (final t in round == 0 ? f.of : f.last) t: f,
    };
    var more = 0;
    for (final MapEntry(key: t, value: others) in _clashes(now).entries) {
      for (final o in others) {
        final (a, b) = t.crossing(o)!;
        final i = points.of(a, t.part), j = points.of(b, t.part);
        if (i == j || !face[t]!.lines.add(_edge(i, j))) continue;
        ends.addAll([i, j]);
        more++;
      }
    }
    for (final f in faces) {
      f.last = f.made(points, {...corners, ...ends}, ends);
    }
    now = _seen([for (final f in faces) ...f.last]);
    // ignore: avoid_print
    print('HEAP round $round: $more more edges, ${now.length} triangles');
    if (more == 0) break;
  }
  return now;
}

final _rounds = int.parse(Platform.environment['ROUNDS'] ?? '5');

/// Corners by number: two of one car part within [snap] of each other are
/// one.
class _Points {
  static const snap = 0.0015;
  final at = <Vector3>[];
  final _cells = <(int, int, int, int), List<int>>{};

  static (int, int, int) _cell(Vector3 p) =>
      ((p.x / 0.02).floor(), (p.y / 0.02).floor(), (p.z / 0.02).floor());

  int of(Vector3 p, int part) {
    final (x, y, z) = _cell(p);
    var best = -1;
    var near = snap;
    for (var i = x - 1; i <= x + 1; i++) {
      for (var j = y - 1; j <= y + 1; j++) {
        for (var k = z - 1; k <= z + 1; k++) {
          for (final n in _cells[(part, i, j, k)] ?? const <int>[]) {
            final d = (at[n] - p).length;
            if (d < near) {
              near = d;
              best = n;
            }
          }
        }
      }
    }
    if (best >= 0) return best;
    at.add(p);
    (_cells[(part, x, y, z)] ??= []).add(at.length - 1);
    return at.length - 1;
  }
}

/// Triangles of one colour in one plane, joined along their edges.
class _Face {
  _Face(this.of);
  final List<_Piece> of;

  /// Where others run through it, from corner to corner.
  final lines = <(int, int)>{};

  /// What it was last made into.
  List<_Piece> last = const [];

  _Piece get _big => of.reduce((a, b) => a.size >= b.size ? a : b);

  /// Its outline: each edge that only one of its triangles has.
  Set<(int, int)> _outline(_Points points) {
    final n = <(int, int), int>{};
    for (final t in of) {
      final i = [for (final p in t.v) points.of(p, t.part)];
      for (var k = 0; k < 3; k++) {
        final e = _edge(i[k], i[(k + 1) % 3]);
        if (e.$1 != e.$2) n[e] = (n[e] ?? 0) + 1;
      }
    }
    return {
      for (final MapEntry(key: e, value: c) in n.entries)
        if (c == 1) e,
    };
  }

  /// The corners where its outline turns.
  Set<int> corners(_Points points) {
    final next = <int, List<int>>{};
    for (final (a, b) in _outline(points)) {
      (next[a] ??= []).add(b);
      (next[b] ??= []).add(a);
    }
    return {
      for (final MapEntry(key: p, value: to) in next.entries)
        if (to.length != 2 ||
            _off(points.at[p], points.at[to[0]], points.at[to[1]]) > 0.0003)
          p,
    };
  }

  /// Its triangles made anew, of the [needed] corners only, with the
  /// [ends] of what runs through it or along its outline, and an edge
  /// along each of [lines].
  List<_Piece> made(_Points points, Set<int> needed, Set<int> ends) {
    final big = _big;
    final x = (big.v[1] - big.v[0])..normalize();
    final y = big.normal.cross(x);
    (double, double) flat(int i) => (x.dot(points.at[i]), y.dot(points.at[i]));

    // The outline from needed corner to needed corner.
    final next = <int, List<int>>{};
    for (final (a, b) in _outline(points)) {
      (next[a] ??= []).add(b);
      (next[b] ??= []).add(a);
    }
    final fixed = <(int, int)>{};
    for (final MapEntry(key: from, value: to) in next.entries) {
      if (!needed.contains(from)) continue;
      for (final first in to) {
        var was = from, at = first;
        while (!needed.contains(at)) {
          final n = next[at]!;
          final go = n[0] == was ? n[1] : n[0];
          was = at;
          at = go;
        }
        if (at != from) fixed.add(_edge(from, at));
      }
    }
    fixed.addAll(lines);
    final pts = <int, (double, double)>{
      for (final (a, b) in fixed) ...{a: flat(a), b: flat(b)},
    };
    // (Ends that lie on it from the faces beside it.)
    for (final e in ends) {
      if (pts.containsKey(e)) continue;
      final p = points.at[e];
      if (fixed.any((f) => _on(p, points.at[f.$1], points.at[f.$2]))) {
        pts[e] = flat(e);
      }
    }
    // Lines that cross get a corner there; those that go through a
    // corner end at it.
    final todo = [...fixed], edges = <(int, int)>{};
    var guard = 0;
    while (todo.isNotEmpty) {
      if (guard++ > 20000) throw StateError('A face that does not end');
      final (a, b) = todo.removeLast();
      if (a == b || edges.contains(_edge(a, b))) continue;
      final through = pts.keys.where(
        (p) =>
            p != a && p != b && _on(points.at[p], points.at[a], points.at[b]),
      );
      if (through.isNotEmpty) {
        todo.addAll([(a, through.first), (through.first, b)]);
        continue;
      }
      (int, int)? hit;
      var at = -1;
      for (final e in edges) {
        final u = _meet(pts[a]!, pts[b]!, pts[e.$1]!, pts[e.$2]!);
        if (u == null) continue;
        at = points.of(
          points.at[a] + (points.at[b] - points.at[a]) * u,
          big.part,
        );
        hit = e;
        break;
      }
      if (hit != null && !{a, b}.contains(at)) {
        pts[at] = flat(at);
        if (at != hit.$1 && at != hit.$2) {
          edges.remove(hit);
          todo.addAll([(hit.$1, at), (at, hit.$2)]);
        }
        todo.addAll([(a, at), (at, b)]);
        continue;
      }
      edges.add(_edge(a, b));
    }
    // The shortest edges that cross none, until there is room for no
    // more: all triangles.
    final ids = pts.keys.toList();
    double long((int, int) e) {
      final (ax, ay) = pts[e.$1]!;
      final (bx, by) = pts[e.$2]!;
      return math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
    }

    final more = [
      for (var i = 0; i < ids.length; i++)
        for (var j = i + 1; j < ids.length; j++)
          if (!edges.contains(_edge(ids[i], ids[j]))) _edge(ids[i], ids[j]),
    ]..sort((a, b) => long(a).compareTo(long(b)));
    for (final (a, b) in more) {
      if (edges.any(
        (e) => _meet(pts[a]!, pts[b]!, pts[e.$1]!, pts[e.$2]!) != null,
      )) {
        continue;
      }
      if (ids.any(
        (p) =>
            p != a &&
            p != b &&
            _off(points.at[p], points.at[a], points.at[b]) < 1e-5 &&
            _between(points.at[p], points.at[a], points.at[b]),
      )) {
        continue;
      }
      edges.add((a, b));
    }
    final to = <int, Set<int>>{};
    for (final (a, b) in edges) {
      (to[a] ??= {}).add(b);
      (to[b] ??= {}).add(a);
    }
    bool within((double, double) p, List<(double, double)> t) {
      var plus = false, minus = false;
      for (var k = 0; k < 3; k++) {
        final s = _side(t[k], t[(k + 1) % 3], p);
        if (s > 1e-9) plus = true;
        if (s < -1e-9) minus = true;
      }
      return !(plus && minus);
    }

    final own = [
      for (final t in of) [for (final p in t.v) (x.dot(p), y.dot(p))],
    ];
    final out = <_Piece>[];
    for (final (a, b) in edges) {
      for (final c in to[a]!.intersection(to[b]!)) {
        if (c < b || c < a) continue;
        final t = [pts[a]!, pts[b]!, pts[c]!];
        final s = _side(t[0], t[1], t[2]);
        if (s.abs() < 1e-7) continue;
        final mid = (
          (t[0].$1 + t[1].$1 + t[2].$1) / 3,
          (t[0].$2 + t[1].$2 + t[2].$2) / 3,
        );
        if (!own.any((o) => within(mid, o))) continue;
        if (ids.any((p) => !{a, b, c}.contains(p) && within(pts[p]!, t))) {
          continue;
        }
        out.add(
          _Piece(
            big.colour,
            big.part,
            points.at[a],
            points.at[s > 0 ? b : c],
            points.at[s > 0 ? c : b],
          ),
        );
      }
    }
    return out;
  }
}

(int, int) _edge(int a, int b) => a < b ? (a, b) : (b, a);

/// How far [p] is off the line through [a] and [b].
double _off(Vector3 p, Vector3 a, Vector3 b) =>
    (p - a).cross(b - a).length / math.max(1e-9, (b - a).length);

bool _between(Vector3 p, Vector3 a, Vector3 b) {
  final d = b - a;
  final u = (p - a).dot(d) / math.max(1e-12, d.dot(d));
  return u > 0 && u < 1;
}

/// Whether [p] is on the way from [a] to [b].
bool _on(Vector3 p, Vector3 a, Vector3 b) =>
    _between(p, a, b) && _off(p, a, b) < _Points.snap;

/// Twice the area of the three, more than 0 when they go round to the
/// left.
double _side((double, double) a, (double, double) b, (double, double) c) =>
    (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);

/// How far along [a] to [b] the line [c] to [d] crosses it (null: they
/// meet at an end at most).
double? _meet(
  (double, double) a,
  (double, double) b,
  (double, double) c,
  (double, double) d,
) {
  if (a == c || a == d || b == c || b == d) return null;
  final sc = _side(a, b, c), sd = _side(a, b, d);
  final sa = _side(c, d, a), sb = _side(c, d, b);
  if (sc * sd >= 0 || sa * sb >= 0) return null;
  return sa / (sa - sb);
}

/// [all]'s flat faces.
List<_Face> _faces(List<_Piece> all, _Points points) {
  final by = <(int, int, int), List<int>>{};
  for (final (i, t) in all.indexed) {
    final p = [for (final p in t.v) points.of(p, t.part)];
    for (var k = 0; k < 3; k++) {
      final (a, b) = _edge(p[k], p[(k + 1) % 3]);
      (by[(a, b, t.colour)] ??= []).add(i);
    }
  }
  final top = List.generate(all.length, (i) => i);
  int root(int i) {
    while (top[i] != i) {
      i = top[i];
    }
    return i;
  }

  for (final two in by.values) {
    if (two.length != 2) continue;
    final a = all[two[0]], b = all[two[1]];
    if (a.normal.dot(b.normal) < 0.99999) continue;
    top[root(two[0])] = root(two[1]);
  }
  final out = <int, List<_Piece>>{};
  for (var i = 0; i < all.length; i++) {
    (out[root(i)] ??= []).add(all[i]);
  }
  return [for (final f in out.values) _Face(f)];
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

  /// How near [t]'s plane is in the middle of pixel [x], [y].
  double near(_Piece t, double x, double y) {
    final p = ex * ((x + 0.5 - w / 2) * px) + ey * ((y + 0.5 - w / 2) * px);
    return (t.off - t.normal.dot(p)) / t.normal.dot(eye);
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

/// For each of [all], those before it that it runs through and that
/// would show: the engine draws the two in the order they have in the
/// middle of where they overlap, and what is in front elsewhere is lost.
Map<_Piece, List<_Piece>> _clashes(List<_Piece> all) {
  final ground = _Ground(), pairs = <(int, int), int>{};
  final at = {for (final (i, t) in all.indexed) t: i};
  for (final (i, t) in all.indexed) {
    for (final o in ground.near(t)) {
      if (o.crosses(t)) pairs[(at[o]!, i)] = 0;
    }
    ground.add(t);
  }
  final ways = _ways(all, turns: 24, ups: _ups, px: 0.012);
  final stamp = Int32List(ways.first.w * ways.first.w);
  for (final (k, v) in ways.indexed) {
    final who = v.front(all);
    var was = -1;
    for (final (o, t) in pairs.keys) {
      final a = all[o], b = all[t];
      if (!v.faces(a) || !v.faces(b)) continue;
      final mark = k * all.length + o + 1;
      if (was != o) v.over(a, (p, _) => stamp[p] = mark);
      was = o;
      var n = 0, x = 0, y = 0, aFront = 0, bFront = 0;
      v.over(b, (p, _) {
        if (stamp[p] != mark) return;
        n++;
        x += p % v.w;
        y += p ~/ v.w;
        if (who[p] == o) aFront++;
        if (who[p] == t) bFront++;
      });
      if (n == 0) continue;
      final mx = x / n, my = y / n;
      final lost = v.near(a, mx, my) > v.near(b, mx, my) ? bFront : aFront;
      pairs[(o, t)] = pairs[(o, t)]! + lost;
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
  _Piece(this.colour, this.part, Vector3 a, Vector3 b, Vector3 c)
    : v = [a, b, c] {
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

  /// Its colour and its car part, by number (the mound: -1).
  final int colour, part;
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

  /// Where [o] runs through this one, end to end.
  (Vector3, Vector3)? crossing(_Piece o) {
    final dir = normal.cross(o.normal)..normalize();
    final a = _through(o, dir), b = o._through(this, dir);
    if (a == null || b == null) return null;
    // (A point on both planes, then along.)
    final c = normal.dot(o.normal), det = 1 - c * c;
    final on =
        normal * ((off - o.off * c) / det) +
        o.normal * ((o.off - off * c) / det);
    return (on + dir * math.max(a.$1, b.$1), on + dir * math.min(a.$2, b.$2));
  }
}
