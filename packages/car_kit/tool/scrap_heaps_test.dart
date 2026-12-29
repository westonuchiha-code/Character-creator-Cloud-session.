// Writes room_kit's scrap_heaps.g.dart: the junk heaps of the Room
// Creator (scrap_props.dart), piled up from the Car Creator's own parts
// off nine cars, each in its own paint, beat up, damaged or wrecked
// (scrap_pile.dart; room_kit cannot build a car itself: car_kit stands
// on it). Only what can be seen is kept, and each part's paint is baked
// where it lies: dirt and rust low down, shade deep in the heap. Run it
// again when the cars' parts change:
//
//   flutter test tool/scrap_heaps_test.dart
//   dart format ../room_kit/lib/src/scrap_heaps.g.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart' show coplanarLayers;
import 'package:flutter_test/flutter_test.dart';

import 'scrap_pile.dart';

/// The scrapped cars: body, paint, how far gone, plate (made up).
const _cars = [
  ('hotHatch', 0xFFE0508C, DamageStage.damaged, '73-KD'),
  ('keiVan', 0xFFF28A1E, DamageStage.wrecked, 'W 40-9'),
  ('tallWagon', 0xFF22B0A0, DamageStage.damaged, '16-MU'),
  ('roadster', 0xFFD8262C, DamageStage.beatUp, 'QX-207'),
  ('kei4x4', 0xFF8ACC2E, DamageStage.wrecked, '8-LT 3'),
  ('retroCoupe', 0xFF6A48C0, DamageStage.damaged, 'ZE-51'),
  ('gullwingCoupe', 0xFFF4F0E4, DamageStage.beatUp, '902-H'),
  ('microVan', 0xFFF6CC1C, DamageStage.damaged, 'J 66-4'),
  ('keiTruck', 0xFF3A86E0, DamageStage.wrecked, '35-VN'),
];

/// The parts to throw on, big ones among small ones.
List<ScrapPart> _loose(List<ScrapCar> cars, math.Random rnd) {
  final big = <ScrapPart>[], small = <ScrapPart>[];
  for (final c in cars) {
    final ids = {for (final p in c.model.undamaged) c.partOf(p)};
    for (final id in ids) {
      final to = id.startsWith('door') || id == 'bonnet' || id == 'boot'
          ? big
          : id.startsWith('bumper') || id.startsWith('wing.front')
          ? small
          : null;
      // (One door in five has its window's frame still on.)
      final p = to == null ? null : c.group(id, framed: rnd.nextInt(5) == 0);
      if (p != null) to!.add(p.lighter(_lightLoose));
    }
    for (final p in [
      c.named('wheel', 'wheel.front.right'),
      c.named('wheel', 'wheel.rear.left'),
      c.part(
        'seat',
        (p) => p.name.startsWith('seat') && p.name.contains('.front.left'),
      ),
    ]) {
      if (p != null) small.add(p.lighter(_lightLoose));
    }
  }
  big.shuffle(rnd);
  small.shuffle(rnd);
  return [
    for (var i = 0; i < math.max(big.length, small.length); i++) ...[
      if (i < big.length) big[i],
      if (i < small.length) small[i],
    ],
  ];
}

const _lightLoose = 0.02;
const _lightShell = 0.03;

/// [loose] in the order to throw them on: bumpers, seats and wheels
/// first, for the foot, the flat panels last, to lie over the top.
List<ScrapPart> _topped(List<ScrapPart> loose) {
  bool flat(ScrapPart p) =>
      const {'door', 'bonnet', 'boot', 'wing'}.contains(p.kind);
  final n = loose.length * 2 ~/ 3;
  return [
    ...loose.take(n),
    ...loose.skip(n).where((p) => !flat(p)),
    ...loose.skip(n).where(flat),
  ];
}

ScrapPile _small(List<ScrapCar> cars) {
  final pile = ScrapPile(1.98, 1.98, 2.2, 3)..layEarth();
  final loose = _loose(cars, math.Random(4));
  // (One car pressed flat at the bottom, parts all over it.)
  pile.drop(
    cars[2].shell(0.42).lighter(_lightShell),
    x: 0,
    z: 0,
    askew: 0.04,
    up: Vector3(0, 1, 0),
    yaw: 0.75,
  );
  _topped(loose.take(58).toList()).forEach(pile.drop);
  return pile;
}

ScrapPile _big(List<ScrapCar> cars) {
  final pile = ScrapPile(4.47, 2.97, 4.9, 5)..layEarth();
  final loose = _loose(cars, math.Random(8));
  void car(
    int i,
    double? x,
    double? z,
    double? yaw,
    double squash,
    double askew, {
    Vector3? up,
  }) {
    final ok = pile.drop(
      cars[i].shell(squash).lighter(_lightShell),
      x: x,
      z: z,
      yaw: yaw,
      tries: 150,
      askew: askew,
      up: up?.normalized(),
    );
    // ignore: avoid_print
    print('HEAP car $i ${ok ? 'at ${pile.lying.last.at.y}' : 'no room'}');
  }

  car(0, -2.0, -1.3, 0.1, 0.55, 0.05, up: Vector3(0, 1, 0));
  car(1, -1.7, 1.2, 0.12, 0.5, 0.05, up: Vector3(0, 1, 0));
  car(4, 2.1, 0.2, 1.3, 0.55, 0.05, up: Vector3(0, 1, 0));
  loose.take(26).forEach(pile.drop);
  car(5, null, null, null, 0.55, 0.1);
  car(8, null, null, null, 0.55, 0.1);
  loose.skip(26).take(6).forEach(pile.drop);
  car(3, null, null, null, 0.55, 0.1);
  loose.skip(32).take(6).forEach(pile.drop);
  car(7, null, null, null, 0.5, 0.1);
  _topped(loose.skip(38).take(44).toList()).forEach(pile.drop);
  return pile;
}

/// A triangle of a heap, where it lies.
class _T {
  _T(this.v, this.uv, this.skin, this.part, this.page)
    : n = (v[1] - v[0]).cross(v[2] - v[0]);
  final List<Vector3> v;
  final List<(double, double)> uv;
  final ScrapSkin? skin;

  /// The part it is of (-1: the earth) and the picture it goes on.
  final int part, page;
  final Vector3 n;
  int front = 0, back = 0;

  /// It is the back of another, with the dark of the page's tile on it.
  bool isBack = false;

  /// Its other side, as a triangle of its own.
  _T get turned => _T([v[0], v[2], v[1]], const [], skin, part, page)
    ..front = back
    ..isBack = true;
}

const _px = 0.012;

/// A triangle that runs through another goes if no more of it shows.
const _worth = 120;

/// How much shows of a triangle that is kept. (The big heap is seen
/// from further off.)
const _shows = (big: 21, small: 9);

/// Counts how much of each of [all] shows, its front and its back, from
/// all round the heap.
void _look(List<_T> all, double reach) {
  final w = (reach * 2 / _px).ceil();
  final near = Float32List(w * w), who = Int32List(w * w);
  for (final up in const [0.02, 0.25, 0.6, 1.0, math.pi / 2]) {
    for (var t = 0; t < (up > 1.5 ? 1 : 16); t++) {
      final yaw = t * math.pi / 8 + up;
      final eye = Vector3(
        math.sin(yaw) * math.cos(up),
        math.sin(up),
        math.cos(yaw) * math.cos(up),
      );
      final ex = Vector3(math.cos(yaw), 0, -math.sin(yaw));
      final ey = eye.cross(ex);
      near.fillRange(0, near.length, -1e9);
      who.fillRange(0, who.length, -1);
      for (final (i, q) in all.indexed) {
        final p = [
          for (final v in q.v)
            (ex.dot(v) / _px + w / 2, ey.dot(v) / _px + w / 2, eye.dot(v)),
        ];
        _fill(p[0], p[1], p[2], w, w, (at, _, _, _, z) {
          if (z <= near[at]) return;
          near[at] = z;
          who[at] = i;
        });
      }
      final f = Int32List(all.length);
      for (final i in who) {
        if (i >= 0) f[i]++;
      }
      for (final (i, q) in all.indexed) {
        if (f[i] == 0) continue;
        if (q.n.dot(eye) > 0) {
          q.front = math.max(q.front, f[i]);
        } else {
          q.back = math.max(q.back, f[i]);
        }
      }
    }
  }
}

/// Calls [f] for each texel of a [w] by [h] picture whose middle is in
/// the triangle: its place, its shares of the three corners, their third
/// number there.
void _fill(
  (double, double, double) a,
  (double, double, double) b,
  (double, double, double) c,
  int w,
  int h,
  void Function(int at, double ka, double kb, double kc, double z) f, {
  double grow = 0,
}) {
  final bx = b.$1 - a.$1, by = b.$2 - a.$2;
  final cx = c.$1 - a.$1, cy = c.$2 - a.$2;
  final area = bx * cy - cx * by;
  if (area.abs() < 1e-9) return;
  final x0 = math.max(0, (a.$1 + math.min(0, math.min(bx, cx)) - 1).floor());
  final x1 = math.min(w - 1, (a.$1 + math.max(0, math.max(bx, cx)) + 1).ceil());
  final y0 = math.max(0, (a.$2 + math.min(0, math.min(by, cy)) - 1).floor());
  final y1 = math.min(h - 1, (a.$2 + math.max(0, math.max(by, cy)) + 1).ceil());
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final qx = x + 0.5 - a.$1, qy = y + 0.5 - a.$2;
      final kb = (qx * cy - cx * qy) / area, kc = (bx * qy - qx * by) / area;
      final ka = 1 - kb - kc;
      if (ka < -grow || kb < -grow || kc < -grow) continue;
      f(y * w + x, ka, kb, kc, a.$3 * ka + b.$3 * kb + c.$3 * kc);
    }
  }
}

/// [all] without the little of it that runs through, or lies flat on,
/// more of the same part: of two such the one that shows less goes, if
/// that is hardly any. (No two parts run through each other: they were
/// laid so.)
List<_T> _clean(List<_T> all, ScrapPile pile) {
  final gone = <_T>{};
  bool pierces(_T a, _T b) {
    for (var k = 0; k < 3; k++) {
      final p = a.v[k], q = a.v[(k + 1) % 3];
      final dp = b.n.dot(p - b.v[0]), dq = b.n.dot(q - b.v[0]);
      final l = b.n.length;
      if (dp * dq >= 0 || dp.abs() < l * 1e-3 || dq.abs() < l * 1e-3) continue;
      final x = p + (q - p) * (dp / (dp - dq));
      if ([
        for (var i = 0; i < 3; i++)
          (b.v[(i + 1) % 3] - b.v[i]).cross(x - b.v[i]).dot(b.n) > 0,
      ].every((v) => v)) {
        return true;
      }
    }
    return false;
  }

  final cells = <(int, int, int), List<int>>{};
  final seen = <(int, int)>{}, count = <String, int>{};
  int c(double v) => (v / 0.25).floor();
  for (final (i, t) in all.indexed) {
    final lo = t.v[0].clone(), hi = t.v[0].clone();
    for (final v in t.v) {
      Vector3.min(lo, v, lo);
      Vector3.max(hi, v, hi);
    }
    for (var x = c(lo.x); x <= c(hi.x); x++) {
      for (var y = c(lo.y); y <= c(hi.y); y++) {
        for (var z = c(lo.z); z <= c(hi.z); z++) {
          final cell = cells[(x, y, z)] ??= [];
          for (final o in cell) {
            if (!seen.add((o, i))) continue;
            final u = all[o];
            if (gone.contains(t) || gone.contains(u)) continue;
            if (!pierces(t, u) && !pierces(u, t)) continue;
            final less = t.front < u.front ? t : u;
            if (less.front < _worth) {
              gone.add(less);
              continue;
            }
            final a = pile.lying[u.part].part.kind;
            final b = pile.lying[t.part].part.kind;
            final k = u.part == t.part
                ? 'in a $a'
                : ([a, b]..sort()).join(' and ');
            count[k] = (count[k] ?? 0) + 1;
          }
          cell.add(i);
        }
      }
    }
  }
  var flat = 0;
  final left = [
    for (final t in all)
      if (!gone.contains(t)) t,
  ];
  for (final MapEntry(key: pair, value: area) in coplanarLayers(
    Node(
      children: [
        for (final (i, t) in left.indexed)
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
  ).entries) {
    if (area < 2e-6) continue;
    final [a, b] = [for (final n in pair.split(' | ')) left[int.parse(n)]];
    if (gone.contains(a) || gone.contains(b)) continue;
    gone.add(a.front < b.front ? a : b);
    flat++;
  }
  // ignore: avoid_print
  print('HEAP _clean: ${gone.length} gone, $flat of them flat; left $count');
  return [
    for (final t in all)
      if (!gone.contains(t)) t,
  ];
}

/// A piece of a part's picture: where it is in its car's page and on
/// the heap's.
class _Chart {
  _Chart(this.skin, this.part, this.x0, this.y0, this.x1, this.y1);
  final ScrapSkin skin;
  final int part;
  int x0, y0, x1, y1, x = 0, y = 0;
  final tris = <_T>[];
  int get w => x1 - x0;
  int get h => y1 - y0;
  bool meets(_Chart o) => x0 < o.x1 && o.x0 < x1 && y0 < o.y1 && o.y0 < y1;
  void take(_Chart o) {
    x0 = math.min(x0, o.x0);
    y0 = math.min(y0, o.y0);
    x1 = math.max(x1, o.x1);
    y1 = math.max(y1, o.y1);
    tris.addAll(o.tris);
  }
}

double _noise(double x, double y, double z) {
  double at(int i, int j, int k) {
    var h = i * 374761393 + j * 668265263 + k * 1274126177;
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF;
    return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
  }

  final i = x.floor(), j = y.floor(), k = z.floor();
  final u = x - i, v = y - j, w = z - k;
  double mix(double a, double b, double t) => a + (b - a) * t * t * (3 - 2 * t);
  double row(int dj, int dk) =>
      mix(at(i, j + dj, k + dk), at(i + 1, j + dj, k + dk), u);
  return mix(mix(row(0, 0), row(1, 0), v), mix(row(0, 1), row(1, 1), v), w);
}

int _mix(int a, int b, double t) {
  int ch(int s) =>
      ((a >> s & 255) * (1 - t) + (b >> s & 255) * t).round().clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// [v] as the file keeps it: to a fifth of a millimetre.
Vector3 _kept(Vector3 v) => Vector3(
  (v.x * 5000).round() / 5000,
  (v.y * 5000).round() / 5000,
  (v.z * 5000).round() / 5000,
);

/// The heap [pile] as pictures and triangles, as Dart source.
String _heap(String name, String about, ScrapPile pile, int shows) {
  final all = <_T>[for (final t in pile.ground) _T(t, const [], null, -1, -1)];
  var made = 0;
  for (final (n, l) in pile.lying.indexed) {
    final painted = const {
      'door', 'bonnet', 'boot', 'bumper', 'wing', 'car', //
    }.contains(l.part.kind);
    for (final MapEntry(key: skin, value: (p, u)) in l.part.tris.entries) {
      for (var t = 0; t < p.length ~/ 9; t++) {
        made++;
        all.add(
          _T(
            [
              for (var k = t * 9; k < t * 9 + 9; k += 3)
                _kept(
                  l.turn.transform3(Vector3(p[k], p[k + 1], p[k + 2])) + l.at,
                ),
            ],
            [for (var k = t * 6; k < t * 6 + 6; k += 2) (u[k], u[k + 1])],
            skin,
            n,
            painted && skin != ScrapCar.glass ? l.part.paint : _cars.length,
          ),
        );
      }
    }
  }
  _look(all, math.sqrt(pile.rx * pile.rx + pile.rz * pile.rz) + pile.h * 0.6);
  final kept = _clean([
    for (final t in all)
      if (t.part >= 0) ...[
        if (t.front >= shows) t,
        if (t.back >= shows * 2) t.turned,
      ],
  ], pile);
  final front = [
    for (final t in kept)
      if (!t.isBack) t,
  ];
  final back = [
    for (final t in kept)
      if (t.isBack) t,
  ];

  // The pictures: each part's own bits of its car's page, packed.
  final charts = <_Chart>[];
  final by = <(int, ScrapSkin), List<_T>>{};
  for (final t in front) {
    (by[(t.part, t.skin!)] ??= []).add(t);
  }
  for (final MapEntry(key: (part, skin), value: ts) in by.entries) {
    final mine = <_Chart>[];
    for (final t in ts) {
      final xs = [for (final (u, _) in t.uv) u * skin.size];
      final ys = [for (final (_, v) in t.uv) v * skin.size];
      final c = _Chart(
        skin,
        part,
        xs.reduce(math.min).floor().clamp(0, skin.size - 1),
        ys.reduce(math.min).floor().clamp(0, skin.size - 1),
        math.min(skin.size, xs.reduce(math.max).ceil()),
        math.min(skin.size, ys.reduce(math.max).ceil()),
      )..tris.add(t);
      if (c.x1 <= c.x0) c.x1 = c.x0 + 1;
      if (c.y1 <= c.y0) c.y1 = c.y0 + 1;
      for (var again = true; again;) {
        again = false;
        for (final o in mine.toList()) {
          if (!c.meets(o)) continue;
          c.take(o);
          mine.remove(o);
          again = true;
        }
      }
      mine.add(c);
    }
    charts.addAll(mine);
  }
  // (The heap's height, smoothed: how deep in it a place is.)
  double over(double x, double z) {
    var sum = 0.0, n = 0;
    for (var i = -3; i <= 3; i++) {
      for (var j = -3; j <= 3; j++) {
        final a = ((x + pile.rx) / ScrapPile.cell).floor() + i * 2;
        final b = ((z + pile.rz) / ScrapPile.cell).floor() + j * 2;
        n++;
        if (a < 0 || b < 0 || a >= pile.w || b >= pile.d) continue;
        sum += pile.top[b * pile.w + a];
      }
    }
    return sum / n;
  }

  int grimy(int c, Vector3 q) {
    final low = ((0.75 - q.y) / 0.75).clamp(0.0, 1.0);
    final n =
        _noise(q.x * 5, q.y * 5, q.z * 5) * 0.65 +
        _noise(q.x * 17, q.y * 17, q.z * 17) * 0.35;
    // Rust in patches, more of it the lower it lies.
    final rust = n - (0.74 - low * 0.2);
    var out = c;
    if (rust > 0) {
      out = _mix(
        out,
        n > 0.8 ? 0xFF5A3420 : 0xFF8A4E2A,
        math.min(0.85, 0.5 + rust * 4),
      );
    }
    // Earth splashed and settled on the bottom of it.
    final m = _noise(q.x * 9 + 40, q.y * 9, q.z * 9);
    final dirt = low * low * 0.9 + (m - 0.62) * low * 1.6;
    if (dirt > 0) out = _mix(out, 0xFF7A6248, dirt.clamp(0.0, 0.82));
    final deep = ((over(q.x, q.z) - q.y) / 1.1).clamp(0.0, 1.0);
    return _mix(out, 0xFF14100E, deep * 0.5);
  }

  final pages = <int, (int, int, Uint32List)>{};
  final under = <int, (int, int)>{};
  for (var page = 0; page <= _cars.length; page++) {
    final mine = [
      for (final c in charts)
        if (c.tris.first.page == page) c,
    ]..sort((a, b) => b.h.compareTo(a.h));
    if (mine.isEmpty && page < _cars.length) continue;
    // (A texel's margin round each; the last page has a dark tile for
    // the backs of things.)
    final widest = mine.fold(16, (n, c) => math.max(n, c.w)) + 2;
    int pack(int w) {
      var x = 0, y = 0, row = 0;
      void place(int cw, int ch, void Function(int x, int y) at) {
        if (x + cw + 2 > w) {
          x = 0;
          y += row;
          row = 0;
        }
        at(x + 1, y + 1);
        x += cw + 2;
        row = math.max(row, ch + 2);
      }

      if (page == _cars.length) place(16, 16, (a, b) => under[page] = (a, b));
      for (final c in mine) {
        place(c.w, c.h, (a, b) {
          c.x = a;
          c.y = b;
        });
      }
      // (To the next 32: no picture is half empty.)
      return (y + row + 31) ~/ 32 * 32;
    }

    var w = 128;
    for (final o in const [256, 512]) {
      if (w < widest || pack(w) > w * 2) w = o;
    }
    final h = pack(w);
    final paint = page < _cars.length ? _cars[page].$2 : 0xFF26262A;
    final px = Uint32List(w * h)..fillRange(0, w * h, paint);
    if (under[page] case (final ux, final uy)?) {
      for (var j = -1; j < 17; j++) {
        for (var i = -1; i < 17; i++) {
          final n = _noise(i * 0.4, j * 0.4, 3);
          px[(uy + j) * w + ux + i] = _mix(
            0xFF25221F,
            0xFF54382A,
            n > 0.6 ? (n - 0.5) * 1.6 : n * 0.2,
          );
        }
      }
    }
    for (final c in mine) {
      final at = List<Vector3?>.filled(c.w * c.h, null);
      final n = Int32List(c.w * c.h);
      for (final t in c.tris) {
        final p = [
          for (final (u, v) in t.uv)
            (u * c.skin.size - c.x0, v * c.skin.size - c.y0, 0.0),
        ];
        _fill(p[0], p[1], p[2], c.w, c.h, (i, ka, kb, kc, _) {
          final q = t.v[0] * ka + t.v[1] * kb + t.v[2] * kc;
          at[i] = (at[i] ?? Vector3.zero()) + q;
          n[i]++;
        }, grow: 0.12);
      }
      final mid = c.tris.first.v.reduce((a, b) => a + b) * (1 / 3);
      for (var j = -1; j <= c.h; j++) {
        for (var i = -1; i <= c.w; i++) {
          final a = i.clamp(0, c.w - 1), b = j.clamp(0, c.h - 1);
          final k = b * c.w + a;
          final from = c.skin.page[(c.y0 + b) * c.skin.size + c.x0 + a];
          px[(c.y + j) * w + c.x + i] = grimy(
            from | 0xFF000000,
            at[k] == null ? mid : at[k]! * (1 / n[k]),
          );
        }
      }
    }
    pages[page] = (w, h, px);
  }

  final out = StringBuffer('/// $about.\nfinal $name = ScrapHeap([\n');
  final of = {
    for (final c in charts)
      for (final t in c.tris) t: c,
  };
  var tris = 0, texels = 0;
  for (final MapEntry(key: page, value: (w, h, px)) in pages.entries) {
    final data = <int>[];
    void corner(Vector3 v, double u, double t) => data.addAll([
      (v.x * 5000).round(),
      (v.y * 5000).round(),
      (v.z * 5000).round(),
      (u * 32).round(),
      (t * 32).round(),
    ]);
    for (final t in front) {
      if (t.page != page) continue;
      final c = of[t]!;
      for (var k = 0; k < 3; k++) {
        final (u, v) = t.uv[k];
        corner(
          t.v[k],
          u * c.skin.size - c.x0 + c.x,
          v * c.skin.size - c.y0 + c.y,
        );
      }
    }
    if (under[page] case (final ux, final uy)?) {
      for (final t in back) {
        corner(t.v[0], ux + 1, uy + 1);
        corner(t.v[1], ux + 1, uy + 15);
        corner(t.v[2], ux + 15, uy + 1);
      }
    }
    tris += data.length ~/ 15;
    texels += w * h;
    final shorts = Int16List.fromList(data);
    final colours = Uint16List.fromList([
      for (final c in px)
        (c >> 19 & 31) << 10 | (c >> 11 & 31) << 5 | (c >> 3 & 31),
    ]);
    String pack(TypedData d) =>
        base64Encode(ZLibCodec(level: 9).encode(d.buffer.asUint8List()));
    out.writeln('  ($w, $h, r\'${pack(colours)}\', r\'${pack(shorts)}\'),');
  }
  final earth = [
    for (final t in all)
      if (t.part < 0)
        for (final v in t.v) ...[v.x, v.y, v.z],
  ];
  out.writeln('], [${earth.map((v) => (v * 1000).round()).join(', ')}]);\n');
  // ignore: avoid_print
  print(
    'HEAP $name: ${pile.lying.length} parts, $made triangles, '
    '${front.length} seen, ${back.length} from behind, with the earth '
    '${tris + pile.ground.length}; $texels texels; '
    'top ${pile.top.reduce(math.max).toStringAsFixed(2)}',
  );
  return '$out';
}

void main() {
  test('scrap heaps', () {
    final cars = [
      for (final (i, (body, paint, stage, plate)) in _cars.indexed)
        ScrapCar(i, body, paint, stage, plate),
    ];
    File('../room_kit/lib/src/scrap_heaps.g.dart').writeAsStringSync(
      "// Written by car_kit's tool/scrap_heaps_test.dart: do not edit.\n"
      "part of 'street_objects.dart';\n\n"
      '${_heap('_heapBig', 'The big heap', _big(cars), _shows.big)}'
      '${_heap('_heapSmall', 'The smaller heap', _small(cars), _shows.small)}',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
