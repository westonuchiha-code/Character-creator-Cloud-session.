// Piles up the Car Creator's real parts, dropped one by one so that each
// lies on what is under it (used by scrap_heaps_test.dart). A part keeps
// its own dents and scrapes; it is made of fewer triangles where that
// does not show ([ScrapPart.lighter]).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';

/// Some triangles of a scrapped car with the page they are skinned from.
class ScrapSkin {
  ScrapSkin(this.page, this.size, this.name);
  final Uint32List page;
  final int size;
  final String name;
}

/// A part to throw on a pile: its triangles by page, about its middle.
class ScrapPart {
  ScrapPart(this.kind, this.name, this.tris, {this.paint = 0});
  final String kind, name;

  /// The car it is off, by number.
  final int paint;

  /// Corner positions (9 a triangle) and page places (6) by skin.
  final Map<ScrapSkin, (List<double>, List<double>)> tris;

  late final Vector3 half = _middle();
  late final List<Vector3> points = _points();

  int get count => tris.values.fold(0, (n, t) => n + t.$1.length ~/ 9);

  /// This part of fewer triangles: corners go one by one, each where the
  /// shape moves by no more than about [off] metres, its edges, its
  /// seams and its pictures staying where they are.
  ScrapPart lighter(double off) {
    final at = <String, int>{}, points = <Vector3>[];
    final tris = <_Tri>[];
    for (final MapEntry(key: skin, value: (p, u)) in this.tris.entries) {
      for (var t = 0; t < p.length ~/ 9; t++) {
        final v = <int>[], uv = <(double, double)>[];
        for (var k = 0; k < 3; k++) {
          final o = t * 9 + k * 3;
          final key = [for (var a = 0; a < 3; a++) (p[o + a] * 2000).round()]
              .join(',');
          v.add(
            at.putIfAbsent(key, () {
              points.add(Vector3(p[o], p[o + 1], p[o + 2]));
              return points.length - 1;
            }),
          );
          uv.add((u[t * 6 + k * 2], u[t * 6 + k * 2 + 1]));
        }
        if (v[0] == v[1] || v[1] == v[2] || v[0] == v[2]) continue;
        tris.add(_Tri(skin, v, uv));
      }
    }
    final of = List.generate(points.length, (_) => <_Tri>{});
    for (final t in tris) {
      for (final v in t.v) {
        of[v].add(t);
      }
    }
    Vector3 cross(_Tri t, [int from = -1, int to = -1]) {
      Vector3 q(int k) => points[t.v[k] == from ? to : t.v[k]];
      return (q(1) - q(0)).cross(q(2) - q(0));
    }

    // (Each corner's planes: those of its triangles, and one up from
    // each open edge, so that an outline keeps its shape.)
    final planes = List.generate(points.length, (_) => <(Vector3, double)>[]);
    bool open(int a, int b) => of[a].where((t) => t.v.contains(b)).length == 1;
    for (final t in tris) {
      final n = cross(t);
      if (n.length < 1e-10) continue;
      n.normalize();
      for (var k = 0; k < 3; k++) {
        final a = t.v[k], b = t.v[(k + 1) % 3];
        planes[a].add((n, n.dot(points[a])));
        if (open(a, b)) {
          final e = n.cross(points[b] - points[a])..normalize();
          planes[a].add((e, e.dot(points[a])));
          planes[b].add((e, e.dot(points[a])));
        }
      }
    }
    // What moving [a] onto [b] costs (metres), or null: it cannot.
    double? cost(int a, int b) {
      final mine = of[a];
      final edge = {
        for (final t in mine)
          for (final v in t.v)
            if (v != a && open(a, v)) v,
      };
      if (edge.isNotEmpty && !edge.contains(b)) return null;
      final uvs = <(ScrapSkin, (double, double))>{}, reach = {...uvs};
      for (final t in mine) {
        final key = (t.skin, t.uv[t.v.indexOf(a)]);
        uvs.add(key);
        if (t.v.contains(b)) reach.add(key);
      }
      if (reach.length < uvs.length) return null;
      for (final t in mine) {
        if (t.v.contains(b)) continue;
        final was = cross(t), now = cross(t, a, b);
        if (now.length < 1e-7) return null;
        if (was.length > 1e-9 && was.dot(now) < 0.5 * was.length * now.length) {
          return null;
        }
      }
      var most = 0.0;
      for (final (n, d) in planes[a]) {
        most = math.max(most, (n.dot(points[b]) - d).abs());
      }
      return most;
    }

    (double, int)? best(int a) {
      (double, int)? out;
      for (final b in {for (final t in of[a]) ...t.v}..remove(a)) {
        final c = cost(a, b);
        if (c == null) continue;
        // (Between two as good, the nearer.)
        final s = c + (points[a] - points[b]).length * 1e-3;
        if (out == null || s < out.$1) out = (s, b);
      }
      return out;
    }

    final next = [for (var a = 0; a < points.length; a++) best(a)];
    while (true) {
      var a = -1;
      for (var i = 0; i < next.length; i++) {
        if (next[i] != null &&
            next[i]!.$1 <= off &&
            (a < 0 || next[i]!.$1 < next[a]!.$1)) {
          a = i;
        }
      }
      if (a < 0) break;
      final b = next[a]!.$2;
      final uv = {
        for (final t in of[a])
          if (t.v.contains(b))
            (t.skin, t.uv[t.v.indexOf(a)]): t.uv[t.v.indexOf(b)],
      };
      final near = {
        for (final t in of[a]) ...t.v,
        for (final t in of[b]) ...t.v,
      };
      for (final t in of[a].toList()) {
        if (t.v.contains(b)) {
          for (final v in t.v) {
            of[v].remove(t);
          }
          tris.remove(t);
          continue;
        }
        final k = t.v.indexOf(a);
        t.uv[k] = uv[(t.skin, t.uv[k])]!;
        t.v[k] = b;
        of[b].add(t);
      }
      of[a].clear();
      planes[b].addAll(planes[a]);
      next[a] = null;
      for (final v in near) {
        if (v != a) next[v] = of[v].isEmpty ? null : best(v);
      }
    }
    final out = <ScrapSkin, (List<double>, List<double>)>{};
    for (final t in tris) {
      final (p, u) = out[t.skin] ??= ([], []);
      for (var k = 0; k < 3; k++) {
        final q = points[t.v[k]];
        p.addAll([q.x, q.y, q.z]);
        u.addAll([t.uv[k].$1, t.uv[k].$2]);
      }
    }
    return ScrapPart(kind, name, out, paint: paint);
  }

  Vector3 _middle() {
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    for (final (p, _) in tris.values) {
      for (var i = 0; i < p.length; i += 3) {
        final v = Vector3(p[i], p[i + 1], p[i + 2]);
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
    }
    final mid = (lo + hi) * 0.5;
    for (final (p, _) in tris.values) {
      for (var i = 0; i < p.length; i += 3) {
        p[i] -= mid.x;
        p[i + 1] -= mid.y;
        p[i + 2] -= mid.z;
      }
    }
    return (hi - lo) * 0.5;
  }

  List<Vector3> _points() {
    final out = <Vector3>[];
    for (final (p, _) in tris.values) {
      for (var t = 0; t < p.length; t += 9) {
        final a = Vector3(p[t], p[t + 1], p[t + 2]);
        final b = Vector3(p[t + 3], p[t + 4], p[t + 5]) - a;
        final c = Vector3(p[t + 6], p[t + 7], p[t + 8]) - a;
        final n = math.max(
          1,
          (math.max(b.length, math.max(c.length, (b - c).length)) / 0.035)
              .ceil(),
        );
        for (var i = 0; i <= n; i++) {
          for (var j = 0; i + j <= n; j++) {
            out.add(a + b * (i / n) + c * (j / n));
          }
        }
      }
    }
    return out;
  }

  /// The way its painted side faces, when it lies flat.
  Vector3 get outside => switch (kind) {
    'door' || 'wing' => Vector3(0, 0, name.contains('left') ? -1 : 1),
    'bonnet' || 'car' => Vector3(0, 1, 0),
    'bumper' => Vector3(name.contains('front') ? 1 : -1, 0, 0),
    _ => thin,
  };

  /// The way it is thinnest.
  Vector3 get thin => half.x <= half.y && half.x <= half.z
      ? Vector3(1, 0, 0)
      : half.y <= half.z
      ? Vector3(0, 1, 0)
      : Vector3(0, 0, 1);
}

/// The parts of one car at [stage], in [paint], with [plate] on it.
class ScrapCar {
  ScrapCar(this.number, String body, int paint, this.stage, String plate)
    : model = buildCarModel(
        CarKit.repair(
          damageAll(
            CarKit.repair(
              CarDesign(
                name: 'scrap',
                parts: {'body': body},
                colors: {'paint': paint},
                texts: {CarTexts.plate: plate},
              ),
            ),
            stage,
          ),
        ),
      ),
      label = '$body ${stage.name}';

  final int number;
  final CarModel model;
  final DamageStage stage;
  final String label;
  final _skins = <String, ScrapSkin>{};

  /// Old broken glass, [ScrapSkin] of a square to lay on a window.
  static final glass = ScrapSkin(_brokenGlass(), 32, 'glass');

  ScrapSkin? _skin(CarPiece p) {
    if (p.glass || p.plastic || p.tint != null || p.room != null) return null;
    if (p.ground || p.picture) return null;
    final scraped = model.damagePages[stage.index];
    if (!p.cabin &&
        !p.engine &&
        scraped != null &&
        damagePartOf(p, model.body.id) != null) {
      return _skins['d'] ??= ScrapSkin(scraped, model.pageSize, '$label d');
    }
    if (p.cabin || p.engine) {
      if (model.cabinPage == null) return null;
      return _skins['c'] ??= ScrapSkin(
        model.cabinPage!,
        model.cabinPageSize,
        '$label c',
      );
    }
    return _skins['p'] ??= ScrapSkin(model.page!, model.pageSize, '$label p');
  }

  /// The part of the car [p] is, by its damage part's name.
  String partOf(CarPiece p) => damagePartOf(p, model.body.id) ?? '';

  bool isWindow(CarPiece p) =>
      partOf(p).startsWith('wind') ||
      p.name.startsWith('window') ||
      p.name.startsWith('windscreen');

  /// Those pieces [of] says, as one part. The windows [panes] says are
  /// shut with old broken glass. [below]: nothing that is all over this
  /// height (a door without its window frame).
  ScrapPart? part(
    String kind,
    bool Function(CarPiece) of, {
    double squash = 1,
    String id = '',
    bool Function(CarPiece)? panes,
    double below = double.infinity,
  }) {
    final out = <ScrapSkin, (List<double>, List<double>)>{};
    void put(CarPiece p, ScrapSkin skin, {bool pane = false}) {
      final (pos, uv) = out[skin] ??= ([], []);
      final m = p.mesh;
      Vector3 at(int i) => Vector3(
        m.positions[i * 3] + p.position.x,
        m.positions[i * 3 + 1] + p.position.y,
        m.positions[i * 3 + 2] + p.position.z,
      );
      final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
      if (pane) {
        for (var i = 0; i < m.vertexCount; i++) {
          Vector3.min(lo, at(i), lo);
          Vector3.max(hi, at(i), hi);
        }
      }
      final long = hi.x - lo.x > hi.z - lo.z;
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        var v = [
          for (var k = 0; k < 3; k++)
            () {
              final i = m.indices[t + k], q = at(i);
              return (
                q,
                pane
                    ? (
                        long
                            ? (q.x - lo.x) / (hi.x - lo.x)
                            : (q.z - lo.z) / math.max(1e-6, hi.z - lo.z),
                        1 - (q.y - lo.y) / math.max(1e-6, hi.y - lo.y),
                      )
                    : (m.uvs[i * 2] + 0.0, m.uvs[i * 2 + 1] + 0.0),
              );
            }(),
        ];
        // (Sawn off at [below].)
        if (v.any((c) => c.$1.y > below)) {
          final cut = <(Vector3, (double, double))>[];
          for (var k = 0; k < 3; k++) {
            final (p0, u0) = v[k];
            final (p1, u1) = v[(k + 1) % 3];
            if (p0.y <= below) cut.add(v[k]);
            if ((p0.y <= below) != (p1.y <= below)) {
              final f = (below - p0.y) / (p1.y - p0.y);
              cut.add((
                p0 + (p1 - p0) * f,
                (u0.$1 + (u1.$1 - u0.$1) * f, u0.$2 + (u1.$2 - u0.$2) * f),
              ));
            }
          }
          v = cut;
        }
        for (var c = 1; c + 1 < v.length; c++) {
          for (final (at, (a, b)) in [v[0], v[c], v[c + 1]]) {
            // (Glass a little inside its frame, never flush with it.)
            final q = pane
                ? at - Vector3(at.x.sign, 0.7, at.z.sign) * 0.015
                : at;
            pos.addAll([q.x, q.y * squash, q.z]);
            uv.addAll([a, b]);
          }
        }
      }
    }

    for (final p in model.undamaged) {
      if (!of(p) || isWindow(p)) continue;
      if (_skin(p) case final skin?) put(p, skin);
    }
    if (panes != null) {
      for (final p in model.undamaged) {
        if (p.glass && isWindow(p) && panes(p)) put(p, glass, pane: true);
      }
    }
    if (out.isEmpty) return null;
    if (kind != 'wheel' && kind != 'seat') _bend(out, '$label $id');
    return ScrapPart(kind, '$label $kind $id', out, paint: number);
  }

  /// Knocks [tris] out of shape, the harder the worse the car's damage:
  /// all of a part one way at one place, its inner skin with its outer
  /// one, so nothing in it is pushed through anything else.
  void _bend(Map<ScrapSkin, (List<double>, List<double>)> tris, String name) {
    final by = const [0.0, 0.02, 0.05, 0.08][stage.index];
    final seed = name.codeUnits.fold(7, (h, c) => (h * 31 + c) % 9973) * 0.37;
    double wave(double x, double y, double z, double k) =>
        math.sin(x * k + seed) * math.cos(y * k * 1.2 + seed * 2) +
        math.sin(z * k * 1.1 + seed * 3 + y * k * 0.7);
    for (final skin in tris.keys.toList()) {
      final (p, u) = tris[skin]!;
      final pos = <double>[], uv = <double>[];
      // (Long faces in halves first, so that they have where to bend.)
      void put(List<Vector3> v, List<(double, double)> t) {
        for (var k = 0; k < 3; k++) {
          final a = v[k], b = v[(k + 1) % 3], c = v[(k + 2) % 3];
          final l = (b - a).length;
          if (l < _stiff || l < (c - b).length || l < (a - c).length) continue;
          final ta = t[k], tb = t[(k + 1) % 3], tc = t[(k + 2) % 3];
          final m = (a + b) * 0.5;
          final tm = ((ta.$1 + tb.$1) / 2, (ta.$2 + tb.$2) / 2);
          put([a, m, c], [ta, tm, tc]);
          put([m, b, c], [tm, tb, tc]);
          return;
        }
        for (var k = 0; k < 3; k++) {
          final Vector3(:x, :y, :z) = v[k];
          pos.addAll([
            x + by * 0.5 * wave(z, y, x, 4.1),
            y + by * 0.6 * wave(x, z, y, 3.7),
            z + by * 0.7 * wave(x, y, z, 5.3),
          ]);
          uv.addAll([t[k].$1, t[k].$2]);
        }
      }

      for (var t = 0; t < p.length ~/ 9; t++) {
        put(
          [
            for (var k = t * 9; k < t * 9 + 9; k += 3)
              Vector3(p[k], p[k + 1], p[k + 2]),
          ],
          [for (var k = t * 6; k < t * 6 + 6; k += 2) (u[k], u[k + 1])],
        );
      }
      tris[skin] = (pos, uv);
    }
  }

  /// The damage part [id]; a door or a boot with its window's frame and
  /// broken glass if [framed], else with the frame off.
  ScrapPart? group(String id, {bool framed = false}) {
    final kind = id.split('.').first;
    bool mine(CarPiece p) {
      final part = partOf(p);
      return part == 'window.$id' || (id == 'boot' && part == 'window.rear');
    }

    var belt = double.infinity;
    for (final p in model.undamaged) {
      if (!p.glass || !mine(p)) continue;
      for (var i = 1; i < p.mesh.positions.length; i += 3) {
        belt = math.min(belt, p.mesh.positions[i] + p.position.y);
      }
    }
    return part(
      kind,
      (p) => partOf(p) == id,
      id: id,
      panes: framed ? mine : null,
      below: framed ? double.infinity : belt + 0.02,
    );
  }

  ScrapPart? named(String kind, String start) =>
      part(kind, (p) => p.name.startsWith(start));

  /// The longest a face is before it is bent (metres).
  static const _stiff = 0.24;

  /// What its broken windows hide.
  static const _inside = ['cabin', 'dash', 'dials', 'pedals', 'headliner'];

  /// The whole car without its wheels and seats, its windows broken,
  /// pressed down to [squash] of its height.
  ScrapPart shell(double squash) => part(
    'car',
    (p) =>
        !p.cabin &&
        !p.engine &&
        !p.bay &&
        !p.wheel &&
        !p.unsprung &&
        !_inside.any(p.name.startsWith),
    squash: squash,
    panes: (_) => true,
  )!;
}

/// Dark glass, cracked from a blow, 32 texels square.
Uint32List _brokenGlass() {
  final px = Uint32List(32 * 32);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final light = (x + y) % 23 < 5 ? 14 : 0;
      px[y * 32 + x] =
          0xFF000000 | (30 + light) << 16 | (36 + light) << 8 | (42 + light);
    }
  }
  final rnd = math.Random(3);
  void line(double x0, double y0, double x1, double y1) {
    for (var i = 0; i <= 40; i++) {
      final x = (x0 + (x1 - x0) * i / 40).round();
      final y = (y0 + (y1 - y0) * i / 40).round();
      if (x < 0 || y < 0 || x > 31 || y > 31) continue;
      px[y * 32 + x] = i < 22 ? 0xFFB8C4C8 : 0xFF7C888E;
    }
  }

  final ends = [
    for (var i = 0; i < 9; i++)
      () {
        final a = i * 0.7 + rnd.nextDouble() * 0.4, r = 9 + rnd.nextInt(10);
        return (13 + math.cos(a) * r, 15 + math.sin(a) * r);
      }(),
  ];
  for (final (i, (x, y)) in ends.indexed) {
    line(13, 15, x, y);
    final (nx, ny) = ends[(i + 1) % ends.length];
    line(
      13 + (x - 13) * 0.4,
      15 + (y - 15) * 0.4,
      13 + (nx - 13) * 0.4,
      15 + (ny - 15) * 0.4,
    );
  }
  return px;
}

class _Tri {
  _Tri(this.skin, this.v, this.uv);
  final ScrapSkin skin;
  final List<int> v;
  final List<(double, double)> uv;
}

/// A part where it came to lie.
class Lying {
  Lying(this.part, this.turn, this.at);
  final ScrapPart part;
  final Matrix4 turn;
  final Vector3 at;
}

/// A pile, [rx] by [rz] (half its size) and [h] high.
class ScrapPile {
  ScrapPile(this.rx, this.rz, this.h, int seed) : rnd = math.Random(seed);
  final double rx, rz, h;
  final math.Random rnd;
  static const cell = 0.05;
  late final int w = (rx * 2 / cell).ceil() + 1, d = (rz * 2 / cell).ceil() + 1;
  late final Float64List top = Float64List(w * d);
  final lying = <Lying>[];

  /// The bare earth it all lies on: low, highest in its middle, down to
  /// nothing before its edge. [cols] by [rows] corners.
  static const cols = 9, rows = 7;
  late final earth = [
    for (var j = 0; j < rows; j++)
      for (var i = 0; i < cols; i++)
        () {
          final u = i / (cols - 1) * 2 - 1, v = j / (rows - 1) * 2 - 1;
          final edge = i == 0 || j == 0 || i == cols - 1 || j == rows - 1;
          // (Round, not square: its corners drawn in.)
          final a = math.sqrt(1 - v * v / 2), b = math.sqrt(1 - u * u / 2);
          final k = 0.9 - (edge ? rnd.nextDouble() * 0.1 : 0);
          final r = math.min(1.0, math.sqrt(u * u + v * v));
          return Vector3(
            u * a * rx * k,
            edge ? 0 : 0.05 + (1 - r) * 0.16 + rnd.nextDouble() * 0.06,
            v * b * rz * k,
          );
        }(),
  ];

  /// The earth's triangles.
  late final List<List<Vector3>> ground = [
    for (var j = 0; j + 1 < rows; j++)
      for (var i = 0; i + 1 < cols; i++) ...[
        [
          earth[j * cols + i],
          earth[(j + 1) * cols + i],
          earth[(j + 1) * cols + i + 1],
        ],
        [
          earth[j * cols + i],
          earth[(j + 1) * cols + i + 1],
          earth[j * cols + i + 1],
        ],
      ],
  ];

  void layEarth() {
    for (final [a, b, c] in ground) {
      for (var i = 0; i <= 40; i++) {
        for (var j = 0; i + j <= 40; j++) {
          final q = a + (b - a) * (i / 40) + (c - a) * (j / 40);
          final k =
              ((q.z + rz) / cell).floor() * w + ((q.x + rx) / cell).floor();
          top[k] = math.max(top[k], q.y);
        }
      }
    }
  }

  double _top(double x, double z) {
    final i = ((x + rx) / cell).floor(), j = ((z + rz) / cell).floor();
    return i < 0 || j < 0 || i >= w || j >= d ? 0 : top[j * w + i];
  }

  /// Which way the pile slopes at [x], [z], over [r] round it.
  Vector3 _slope(double x, double z, double r) {
    double mean(double cx, double cz) {
      var s = 0.0;
      for (var i = -1; i <= 1; i++) {
        for (var j = -1; j <= 1; j++) {
          s += _top(cx + i * r * 0.3, cz + j * r * 0.3);
        }
      }
      return s / 9;
    }

    return Vector3(
      (mean(x - r, z) - mean(x + r, z)) / (2 * r),
      1,
      (mean(x, z - r) - mean(x, z + r)) / (2 * r),
    )..normalize();
  }

  /// Drops [part] where it lies best: low, near the middle, resting on
  /// as much as it can.
  bool drop(
    ScrapPart part, {
    int tries = 60,
    double askew = 0.35,
    Vector3? up,
    bool facing = false,
    double? yaw,
    double? x,
    double? z,
  }) {
    final shown = facing || part.kind == 'car' || rnd.nextDouble() < 0.85
        ? 1.0
        : -1.0;
    var best = double.infinity;
    Matrix4? turn;
    Vector3? at;
    // (The best so far: its place, lean and turn, to better it from.)
    var bx = 0.0, bz = 0.0, bn = Vector3(0, 1, 0), by = 0.0;
    final size = math.max(part.half.x, math.max(part.half.y, part.half.z));
    Vector3 any(double r) =>
        Vector3(
          rnd.nextDouble() - 0.5,
          rnd.nextDouble() - 0.5,
          rnd.nextDouble() - 0.5,
        ) *
        (2 * r);
    for (var t = 0; t < tries * 3; t++) {
      final double px, pz, turned;
      final Vector3 n;
      if (t < tries || at == null) {
        final a = rnd.nextDouble() * 2 * math.pi;
        final f = math.sqrt(rnd.nextDouble());
        px = x ?? math.cos(a) * f * (rx - 0.3);
        pz = z ?? math.sin(a) * f * (rz - 0.3);
        final slope = up ?? _slope(px, pz, size * 0.6);
        n = (slope + any(askew))..normalize();
        turned = yaw ?? rnd.nextDouble() * 2 * math.pi;
      } else {
        // (Shuffled a little: it settles.)
        final s = 1 - (t - tries) / (tries * 2.2);
        px = x ?? bx + (rnd.nextDouble() - 0.5) * 0.5 * s;
        pz = z ?? bz + (rnd.nextDouble() - 0.5) * 0.5 * s;
        n = up == null
            ? ((bn + any(0.3 * s))..normalize())
            : ((up + any(askew))..normalize());
        turned = yaw ?? by + (rnd.nextDouble() - 0.5) * 0.6 * s;
      }
      // (No car stands on its nose.)
      if (part.kind == 'car' && n.y < 0.95) continue;
      final m = _turn(part.outside * shown, n, turned);
      final low = <int, double>{};
      var out = false;
      var high = -1e9;
      for (final p in part.points) {
        final q = m.transform3(p.clone());
        final i = ((q.x + px + rx) / cell).floor();
        final j = ((q.z + pz + rz) / cell).floor();
        // (Two centimetres over at the most: never out of its footprint.)
        if (i < 0 || j < 0 || q.x + px > rx + 0.02 || q.z + pz > rz + 0.02) {
          out = true;
          break;
        }
        final k = j * w + i;
        low[k] = math.min(low[k] ?? 1e9, q.y);
        high = math.max(high, q.y);
      }
      if (out) continue;
      var y = -1e9;
      low.forEach((k, v) => y = math.max(y, top[k] - v));
      if (y + high > h) continue;
      final r = math.sqrt(px * px / (rx * rx) + pz * pz / (rz * rz));
      // (Heaped: nothing far out sticks up.)
      if (up == null && part.kind != 'car' && y + high > h * (1.12 - r) + 0.3) {
        continue;
      }
      // What it rests on: the gap under it, and how far its middle is
      // from being between the places it touches.
      var gap = 0.0;
      var x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
      low.forEach((k, v) {
        final g = y + v - top[k];
        gap += g;
        if (g > 0.05) return;
        final cx = (k % w) * cell - rx - px, cz = (k ~/ w) * cell - rz - pz;
        x0 = math.min(x0, cx);
        x1 = math.max(x1, cx);
        z0 = math.min(z0, cz);
        z1 = math.max(z1, cz);
      });
      gap /= low.length;
      final tips =
          math.max(0.0, math.max(x0, -x1)) + math.max(0.0, math.max(z0, -z1));
      // (A car lies on something at both ends and both sides: it does not
      // balance.)
      final rocks = part.kind == 'car'
          ? math.max(0.0, 1.2 - (x1 - x0)) + math.max(0.0, 1.2 - (z1 - z0))
          : 0.0;
      final score =
          (y + high) * 0.6 +
          y * 0.4 +
          h * 0.75 * r +
          gap * (part.kind == 'car' ? 12 : 6) +
          rocks * 1.5 +
          (tips > 0 ? 0.3 + tips * 4 : 0);
      if (score < best) {
        best = score;
        turn = m;
        at = Vector3(px, y + 0.012, pz);
        bx = px;
        bz = pz;
        bn = n;
        by = turned;
      }
    }
    if (at == null) return false;
    lying.add(Lying(part, turn!, at));
    for (final p in part.points) {
      final q = turn.transform3(p.clone())..add(at);
      final k = ((q.z + rz) / cell).floor() * w + ((q.x + rx) / cell).floor();
      top[k] = math.max(top[k], q.y);
    }
    return true;
  }

  static Matrix4 _turn(Vector3 thin, Vector3 n, double yaw) {
    final other = thin.x.abs() > 0.5 ? Vector3(0, 1, 0) : Vector3(1, 0, 0);
    final side = thin.cross(other)..normalize();
    final along = side.cross(thin)..normalize();
    final ref = n.x.abs() > 0.8 ? Vector3(0, 0, 1) : Vector3(1, 0, 0);
    final u = (ref - n * ref.dot(n))..normalize();
    final v = n.cross(u);
    final a = u * math.cos(yaw) + v * math.sin(yaw);
    Matrix4 basis(Vector3 p, Vector3 q) {
      final r = p.cross(q);
      return Matrix4(
        p.x,
        p.y,
        p.z,
        0,
        q.x,
        q.y,
        q.z,
        0, //
        r.x,
        r.y,
        r.z,
        0,
        0,
        0,
        0,
        1,
      );
    }

    return basis(a, n)..multiply(basis(along, thin)..transpose());
  }
}
