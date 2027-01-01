/// Rock: what a monster grows, or is, when its element is stone. Crystals
/// in points you see into, geodes broken open on a lined hollow, fool's
/// gold in cubes, slabs of slate: shapes that stand on any surface a kind
/// gives ([RockSeat]), rigid on its joints, so every move carries them.
/// And the stones its own skin can be ([rockSkin]), grained with the
/// owner's photo tiles of rock, scree, pebbles and slate.
///
/// Its pictures have a page of their own beside the monster's: the page is
/// made twice as wide and high ([widenForRock]), the monster's in one
/// corner of it, unchanged.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show TexRect, mixColor, photoTile, shadeColor;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show dungeonPhotoTile, naturePhotoTile;

import 'design.dart';
import 'mesher.dart';
import 'model.dart';
import 'registry.dart';

/// What fool's gold is the colour of: paler and greener than gold.
const rockOre = 0xFFAA9758;

const rockOreChannel = MonsterChannel('ore', "Fool's gold", rockOre, [
  rockOre, 0xFFB8863A, 0xFFE0D090, 0xFF9AA0A6, 0xFFB86A4A, //
  0xFF6A7A8A, 0xFF8A9A5A, 0xFFD8D8E0, 0xFF5A4A6A, 0xFF3A3A40,
], area: 'colours');

/// The stones a skin can be.
const rockSkins = [
  MonsterOption('rockSlate', 'Rock: slate'),
  MonsterOption('rockSandstone', 'Rock: sandstone in its beds'),
  MonsterOption('rockBoulder', 'Rock: field stone with lichen'),
  MonsterOption('rockGravel', 'Rock: pebbles set in grit'),
  MonsterOption('rockMud', 'Rock: dried, cracked mud'),
  MonsterOption('rockGold', "Rock: fool's gold"),
];

const _black = 0xFF000000, _white = 0xFFFFFFFF;

/// A place rock stands: on [joint], [size] metres from its middle to its
/// edge. [on]: the surface there, ([x], [y]) metres over it from the
/// middle and [lift] metres off it (the monster's space, at rest).
class RockSeat {
  const RockSeat(
    this.kind,
    this.joint,
    this.size,
    this.on, {
    this.seed = 0,
    this.long = 1,
    this.small = false,
    this.flat = 1,
    this.follow,
    this.rim,
    this.deep = double.infinity,
  });

  /// 'crystal', 'point' (one big crystal, a sting), 'geode', 'gold' or
  /// 'slab'.
  final String kind;
  final String joint;
  final double size;
  final Vector3 Function(double x, double y, double lift) on;
  final int seed;

  /// How much longer than wide it is along y (a geode), or how long a point
  /// is for its width.
  final double long;

  /// A plain one: fewer pieces.
  final bool small;

  /// How high a geode's rim stands, for what it would (a low one: a hole
  /// in the rock it is on).
  final double flat;

  /// On a skin that bends: how much each of its joints carries a place
  /// there ([joint]: the root they hang on). A crystal goes whole, as its
  /// foot does; a geode, which is the skin broken open, gives with it.
  final Map<String, double> Function(Vector3 at)? follow;

  /// A geode that is a stone of the body itself, broken open: the edge of
  /// the break, and how far it is through the stone there.
  final List<Vector3>? rim;
  final double deep;
}

/// Where rock's pictures are, in texels of a page twice the monster's.
abstract final class RockTex {
  static const double page = 256;
  static const rind = TexRect(128, 0, 64, 64);
  static const bands = TexRect(192, 0, 64, 32);
  static const hollow = TexRect(192, 32, 32, 32);
  static const druse = TexRect(224, 32, 32, 32);
  static const crystal = TexRect(128, 64, 48, 64);
  static const root = TexRect(176, 64, 16, 32);
  static const slab = TexRect(0, 128, 64, 64);
  static const slabEdge = TexRect(64, 128, 64, 16);
  static const ore = [
    TexRect(192, 64, 32, 32),
    TexRect(224, 64, 32, 32),
    TexRect(192, 96, 32, 32),
  ];
}

double _hash(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Smooth noise round a ring of [n] cells, at [t] turns.
double _ring(double t, int n, int seed) {
  final x = t * n, i = x.floor(), f = _smooth(0, 1, x - i);
  return _hash(i % n, 3, seed) * (1 - f) + _hash((i + 1) % n, 3, seed) * f;
}

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

final _tiles = <String, (int, Uint8List)>{};

/// The grain (-1 to 1) of photo tile [id] at ([x], [y]) of its texels.
double rockGrain(String id, double x, double y) {
  final (n, g) = _tiles[id] ??= naturePhotoTile(id) ?? dungeonPhotoTile(id)!;
  final i = x.floor(), j = y.floor(), fx = x - i, fy = y - j;
  int at(int a, int b) => g[((j + b) % n) * n + (i + a) % n];
  final v =
      (at(0, 0) * (1 - fx) + at(1, 0) * fx) * (1 - fy) +
      (at(0, 1) * (1 - fx) + at(1, 1) * fx) * fy;
  return ((v - 128) / 80).clamp(-1.0, 1.0);
}

/// [c] grained as the owner's photo of brass.
int _brass(int c, double x, double y) =>
    photoTile('brass')?.texel(c, x.floor(), y.floor(), gain: 0.35) ?? c;

/// [c] lighter (over 0) or darker.
int _lift(int c, double k) => k < 0
    ? mixColor(c, _black, (-k).clamp(0.0, 1.0))
    : mixColor(c, _white, k.clamp(0.0, 1.0));

// --------------------------------------------------------------- shapes

/// [seats] as pieces, no more than [budget] triangles in all: made plainer,
/// then fewer, on a body that has none to spare; and the seats there was
/// room for.
({List<MonsterPiece> pieces, List<RockSeat> seats}) rockPieces(
  List<RockSeat> seats,
  Vector3 Function(String joint) bind,
  int budget,
) {
  // (A stone broken open is never left with nothing in it.)
  seats = [
    ...seats.where((s) => s.rim != null),
    ...seats.where((s) => s.rim == null),
  ];
  final opened = seats.where((s) => s.rim != null).length;
  var keep = seats.length;
  for (var plain = 0; ; plain = math.min(plain + 1, 3)) {
    final made = _pieces(seats.take(keep), bind, plain);
    final n = made.fold(0, (n, p) => n + p.mesh.triangleCount);
    if (n <= budget || (keep <= opened && plain == 3)) {
      return (pieces: made, seats: seats.take(keep).toList());
    }
    if (plain == 3) keep--;
  }
}

List<MonsterPiece> _pieces(
  Iterable<RockSeat> seats,
  Vector3 Function(String joint) bind,
  int plain,
) {
  final solid = <String, Mesher>{}, clear = <String, Mesher>{};
  final skins = <String, Map<String, double> Function(Vector3 at)>{};
  for (final (n, s) in seats.indexed) {
    // (One that goes with several joints is a piece of its own.)
    final own = s.follow == null ? s.joint : '${s.joint}${n + 1}';
    if (s.follow case final f?) {
      final foot = f(s.on(0, 0, 0));
      skins[own] = s.kind == 'geode' ? f : (_) => foot;
    }
    Mesher of(Map<String, Mesher> m) =>
        m[own] ??= Mesher(bind(s.joint), texels: RockTex.page);
    switch (s.kind) {
      case 'geode':
        s.rim == null
            ? _geode(of(solid), s, plain)
            : _opened(of(solid), s, s.rim!, plain);
      case 'gold':
        _gold(of(solid), s, plain);
      case 'slab':
        _slab(of(solid), s);
      case 'point':
        _point(of(solid), of(clear), s, plain);
      default:
        _cluster(of(solid), of(clear), s, plain);
    }
  }
  MonsterPiece piece(String kind, String id, Mesher m, {bool clear = false}) {
    final mesh = m.build(), follow = skins[id];
    if (follow == null) {
      return MonsterPiece('${kind}_$id', id, mesh, clear: clear);
    }
    final joint = id.replaceFirst(RegExp(r'\d+$'), '');
    final joints = <String>[], at = bind(joint), pos = mesh.positions;
    final count = mesh.vertexCount;
    final index = Uint16List(count * 4), weight = Float32List(count * 4);
    for (var i = 0; i < count; i++) {
      final on = follow(
        at + Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]),
      ).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final most = on.take(4);
      final all = most.fold(0.0, (n, e) => n + e.value);
      for (final (q, e) in most.indexed) {
        if (!joints.contains(e.key)) joints.add(e.key);
        index[i * 4 + q] = joints.indexOf(e.key);
        weight[i * 4 + q] = e.value / all;
      }
    }
    return MonsterPiece(
      '${kind}_$id',
      joint,
      mesh,
      clear: clear,
      skin: MonsterSkin(joints, index, weight),
    );
  }

  return [
    for (final e in solid.entries)
      if (e.value.triangles > 0) piece('rock', e.key, e.value),
    for (final e in clear.entries)
      if (e.value.triangles > 0) piece('crystal', e.key, e.value, clear: true),
  ];
}

/// Across [s]'s surface at its middle: along x, along y, and out.
(Vector3, Vector3, Vector3) _frame(RockSeat s) {
  final d = s.size * 0.2, o = s.on(0, 0, 0);
  final n = (s.on(0, 0, d) - o).normalized();
  var x = s.on(d, 0, 0) - o;
  x = (x - n * n.dot(x)).normalized();
  return (x, n.cross(x)..normalize(), n);
}

/// A crystal from [at] along [dir], [long] and [r] thick: six uneven sides
/// that end at different heights, cut to a tip off its middle.
void _crystal(
  Mesher m,
  Vector3 at,
  Vector3 dir,
  double long,
  double r,
  int seed, {
  int sides = 6,
  double sink = 0.15,
  TexRect tex = RockTex.crystal,
}) {
  final d = dir.normalized();
  var a = Vector3(0, 0, 1) - d * d.z;
  if (a.length < 0.2) a = Vector3(1, 0, 0) - d * d.x;
  a.normalize();
  final b = d.cross(a), turn = 6.28 * _hash(seed, 1, 31);
  Vector3 side(int j, double w) {
    final t = turn + 2 * math.pi * (j + 0.35 * _hash(seed, j, 33)) / sides;
    final k = r * w * (0.78 + 0.36 * _hash(seed, j, 35));
    return a * (math.cos(t) * k) + b * (math.sin(t) * k);
  }

  final foot = [
    for (var j = 0; j < sides; j++) at - d * (long * sink) + side(j, 1),
  ];
  final top = [
    for (var j = 0; j < sides; j++)
      at + d * (long * (0.62 + 0.24 * _hash(seed, j, 37))) + side(j, 0.84),
  ];
  final tip =
      at + d * long + side(seed % sides, 0.3 + 0.25 * _hash(seed, 2, 39));
  for (var j = 0; j < sides; j++) {
    final k = (j + 1) % sides;
    final u0 = (j + seed) % 6 / 6, u1 = u0 + 1 / 6;
    double v(Vector3 p) =>
        ((p - at).dot(d) / long * 0.85 + 0.15).clamp(0.0, 1.0);
    final mid = at + d * (long * 0.4);
    m.face(
      [foot[j], foot[k], top[k], top[j]],
      [
        tex.at(u0, 0.01),
        tex.at(u1, 0.01),
        tex.at(u1, v(top[k])),
        tex.at(u0, v(top[j])),
      ],
      inside: mid,
      sort: d * (long * 0.3),
    );
    m.face(
      [top[j], top[k], tip],
      [
        tex.at(u0, v(top[j])),
        tex.at(u1, v(top[k])),
        tex.at((u0 + u1) / 2, 0.99),
      ],
      inside: mid,
      sort: d * (long * 0.4),
    );
  }
}

/// A small tooth of crystal.
void _tooth(
  Mesher m,
  Vector3 at,
  Vector3 dir,
  double long,
  double r,
  int seed,
  TexRect tex,
) {
  final d = dir.normalized();
  var a = Vector3(0, 0, 1) - d * d.z;
  if (a.length < 0.2) a = Vector3(1, 0, 0) - d * d.x;
  a.normalize();
  final b = d.cross(a), turn = 6.28 * _hash(seed, 1, 41);
  final tip = at + d * long + a * (r * 0.5 * (_hash(seed, 2, 41) - 0.5));
  const k = 4;
  final foot = [
    for (var j = 0; j < k; j++)
      at -
          d * (long * 0.2) +
          a * (math.cos(turn + 2 * math.pi * j / k) * r) +
          b * (math.sin(turn + 2 * math.pi * j / k) * r),
  ];
  for (var j = 0; j < k; j++) {
    // (Each of its sides another corner of the picture: some catch light.)
    final u = (_hash(seed, j, 43) * 3).floor() / 4;
    final v = (_hash(seed, j, 45) * 3).floor() / 4;
    m.face(
      [foot[j], foot[(j + 1) % k], tip],
      [
        tex.at(u + 0.02, v + 0.23),
        tex.at(u + 0.23, v + 0.23),
        tex.at(u + 0.12, v + 0.02),
      ],
      inside: at,
      sort: d * long,
    );
  }
}

/// A cluster: one or two tall crystals, lesser ones leaning out round them,
/// all out of a crust of small teeth.
void _cluster(Mesher solid, Mesher clear, RockSeat s, int plain) {
  final (x, y, n) = _frame(s);
  final r = s.size;
  final count = (s.small ? 4 : 7) - plain;
  for (var i = 0; i < math.max(count, 2); i++) {
    final h = _hash(i, s.seed, 51);
    final t = s.seed * 1.3 + i * 2.4 + h;
    final off = i == 0 ? 0.08 : (0.3 + 0.55 * math.sqrt(i / 7)) * r;
    final ox = math.cos(t) * off, oy = math.sin(t) * off * s.long;
    final lean = i == 0 ? 0.16 : 0.35 + 0.45 * h;
    final dir = n + x * (math.cos(t) * lean) + y * (math.sin(t) * lean);
    final tall =
        r *
        (i == 0 ? 2.3 : 1.85 - 0.18 * i) *
        (0.8 + 0.4 * _hash(i, 7, s.seed));
    final wide = r * (i == 0 ? 0.5 : 0.4 - 0.03 * i);
    final at = s.on(ox, oy, 0);
    final seed = s.seed * 17 + i;
    _crystal(
      clear,
      at,
      dir,
      tall,
      wide,
      seed,
      sides: plain > 0 || i > 3 ? 5 : 6,
    );
    // (Cloudy at its root: a milky core you see through its clear sides.)
    if (plain < 2 && i < 4) {
      _tooth(solid, at, dir, tall * 0.62, wide * 0.72, seed, RockTex.druse);
    }
  }
  final crust = const [9, 7, 4, 0][plain] - (s.small ? 3 : 0);
  for (var i = 0; i < crust; i++) {
    final t = i * 2 * math.pi / crust + _hash(i, s.seed, 55);
    final off = r * (0.75 + 0.35 * _hash(i, s.seed, 57));
    final at = s.on(math.cos(t) * off, math.sin(t) * off * s.long, 0);
    final out = x * math.cos(t) + y * math.sin(t);
    _tooth(
      solid,
      at,
      n + out * 0.5,
      r * (0.28 + 0.24 * _hash(i, s.seed, 59)),
      r * 0.17,
      s.seed * 23 + i,
      RockTex.druse,
    );
  }
}

/// One crystal as long as [RockSeat.long] of its sizes, for a sting, out of
/// a collar of small ones.
void _point(Mesher solid, Mesher clear, RockSeat s, int plain) {
  final (x, y, n) = _frame(s);
  final r = s.size, at = s.on(0, 0, 0);
  _crystal(clear, at, n, r * s.long, r, s.seed, sides: plain > 1 ? 5 : 6);
  _tooth(solid, at, n, r * s.long * 0.66, r * 0.72, s.seed, RockTex.druse);
  final ring = const [6, 5, 3, 0][plain];
  for (var i = 0; i < ring; i++) {
    final t = i * 2 * math.pi / ring + 0.5 * _hash(i, s.seed, 61);
    final out = x * math.cos(t) + y * math.sin(t);
    final foot = at + out * (r * 0.62);
    final tall = r * (0.9 + 1.1 * _hash(i, s.seed, 63));
    if (i.isEven && plain < 2) {
      _crystal(clear, foot, n + out * 0.55, tall * 1.3, r * 0.36, i, sides: 5);
    } else {
      _tooth(solid, foot, n + out * 0.7, tall, r * 0.34, i, RockTex.druse);
    }
  }
}

/// A geode broken open: a rough rind standing off the body, its broken
/// face in bands, and a hollow lined with crystals that point into it.
void _geode(Mesher m, RockSeat s, int plain) {
  final (x, y, n) = _frame(s);
  final k = const [14, 12, 9, 7][plain];
  final r = s.size;
  final high = r * 0.42 * s.flat;
  // (How far its edge is that way: it is no circle.)
  double edge(double t) =>
      r * (0.62 + 0.42 * _ring(t, 5, s.seed) + 0.2 * _ring(t, k, s.seed + 1));
  Vector3 at(int i, double f, double up, [double rough = 0]) {
    final t = i % k / k, a = 2 * math.pi * t;
    final e = edge(t) * f;
    final j = rough * (_hash(i % k, (f * 10).round(), s.seed) - 0.5);
    return s.on(math.cos(a) * e, math.sin(a) * e * s.long, high * (up + j));
  }

  // (how far out, how high, how rough), from its foot in to its floor.
  const rings = [
    (1.0, -0.25, 0.0),
    (1.06, 0.4, 0.7),
    (0.92, 1.0, 0.6),
    (0.58, 0.8, 0.12),
    (0.46, 0.3, 0.1),
    (0.22, 0.05, 0.1),
  ];
  final pts = [
    for (final (f, up, rough) in rings)
      [for (var i = 0; i < k; i++) at(i, f, up, rough)],
  ];
  final centre = s.on(0, 0, -high), floor = s.on(0, 0, high * 0.06);
  final over = s.on(0, 0, r * 3);
  for (var q = 0; q + 1 < rings.length; q++) {
    for (var i = 0; i < k; i++) {
      final j = (i + 1) % k, u0 = i / k, u1 = (i + 1) / k;
      final (tex, v0, v1, reps) = switch (q) {
        0 => (RockTex.rind, 0.02, 0.5, 2),
        1 => (RockTex.rind, 0.5, 0.96, 2),
        2 => (RockTex.bands, 0.02, 0.98, 1),
        3 => (RockTex.hollow, 0.02, 0.55, 2),
        _ => (RockTex.hollow, 0.55, 0.98, 2),
      };
      // (A picture that goes round more than once starts again between two
      // faces, never inside one.)
      final a0 = (u0 * reps) % 1.0;
      final a1 = a0 + (u1 - u0) * reps;
      final shift = a1 > 1 ? a1 - 1 : 0.0;
      double u(double v) => (v - shift).clamp(0.0, 1.0);
      m.face(
        [pts[q][i], pts[q][j], pts[q + 1][j], pts[q + 1][i]],
        [
          tex.at(u(a0), v0),
          tex.at(u(a1), v0),
          tex.at(u(a1), v1),
          tex.at(u(a0), v1),
        ],
        // (The rind faces out, the broken face and the hollow up and in.)
        inside: q < 2
            ? centre
            : (pts[q][i] + pts[q + 1][j]) -
                  (q == 2 ? over : s.on(0, 0, r * 1.2)),
        sort: n * (high * (q < 3 ? 1.0 : 0.6)),
      );
    }
  }
  for (var i = 0; i < k; i++) {
    m.face(
      [pts.last[i], pts.last[(i + 1) % k], floor],
      [
        RockTex.hollow.at(0.1, 0.9),
        RockTex.hollow.at(0.4, 0.9),
        RockTex.hollow.at(0.25, 0.99),
      ],
      inside: centre - n * r,
      sort: n * (high * 0.5),
    );
  }
  // Its lining: teeth thick round the rim of the hollow, longer and darker
  // down it, all leaning in.
  final teeth = (const [30, 22, 14, 7][plain] * (s.small ? 0.6 : 1)).round();
  for (var i = 0; i < teeth; i++) {
    final outer = i % 5 < 3;
    final big = _hash(i, s.seed, 75);
    final t = (i + 0.6 * _hash(i, s.seed, 71)) / teeth;
    final f = outer
        ? 0.54 + 0.07 * _hash(i, s.seed, 73)
        : 0.05 + 0.4 * _hash(i, s.seed, 73);
    final a = 2 * math.pi * (outer ? t : t * 3);
    final e = edge(a / (2 * math.pi) % 1.0) * f;
    final out = x * math.cos(a) + y * math.sin(a);
    final foot = s.on(
      math.cos(a) * e,
      math.sin(a) * e * s.long,
      high * (outer ? 0.72 : 0.22),
    );
    _tooth(
      m,
      foot,
      outer ? n * (0.45 + 0.9 * big) - out : n - out * 0.35,
      r * (outer ? 0.14 + 0.24 * big : 0.2 + 0.24 * big),
      r * (0.06 + 0.07 * big),
      s.seed * 29 + i,
      outer ? RockTex.druse : RockTex.hollow,
    );
  }
}

/// The inside of a stone broken open along [rim]: its bands out to the very
/// edge of the break, then the hollow down in it, full of crystals.
void _opened(Mesher m, RockSeat s, List<Vector3> rim, int plain) {
  final (_, _, n) = _frame(s);
  final mid = s.on(0, 0, 0), r = s.size;
  final deep = math.min(0.62 * r, 0.7 * s.deep);
  // (Its edge, no stretch of it long.)
  final edge = <Vector3>[];
  final step = r * const [0.6, 0.75, 1.0, 3.0][plain];
  for (var i = 0; i < rim.length; i++) {
    final a = rim[i], b = rim[(i + 1) % rim.length];
    final parts = math.max(1, ((b - a).length / step).round());
    for (var j = 0; j < parts; j++) {
      edge.add(a + (b - a) * (j / parts));
    }
  }
  final k = edge.length;
  // (As far in all round as the edge is out, but rounder.)
  Vector3 at(int i, double f, double down, double rough) {
    final d = edge[i] - mid, l = d.length;
    final far = math.min(l, r * 1.6) * (1 - rough * _hash(i, 3, s.seed));
    return mid +
        d * (far * f / math.max(l, 1e-9)) -
        n * (deep * (down + 0.5 * rough * (_hash(i, 5, s.seed) - 0.5)));
  }

  final rings = [
    (0.74, 0.0, 0.14),
    if (plain < 3) (0.62, 0.45, 0.14),
    (0.34, 0.9, 0.2),
  ];
  final pts = [
    edge,
    for (final (f, down, rough) in rings)
      [for (var i = 0; i < k; i++) at(i, f, down, down == 0 ? 0 : rough)],
  ];
  // (Round the edge, by how long it is: its bands run with it.)
  final long = [0.0];
  for (var i = 0; i < k; i++) {
    long.add(long.last + (edge[(i + 1) % k] - edge[i]).length);
  }
  const reps = 2;
  for (var q = 0; q + 1 < pts.length; q++) {
    final (tex, v0, v1) = q == 0
        ? (RockTex.bands, 0.02, 0.98)
        : (RockTex.hollow, q == 1 ? 0.02 : 0.5, q == 1 ? 0.5 : 0.95);
    for (var i = 0; i < k; i++) {
      final j = (i + 1) % k;
      final u0 = long[i] / long.last * reps % 1.0;
      final u1 = u0 + (long[i + 1] - long[i]) / long.last * reps;
      final shift = u1 > 1 ? u1 - 1 : 0.0;
      double u(double v) => (v - shift).clamp(0.0, 1.0);
      m.face(
        [pts[q][i], pts[q][j], pts[q + 1][j], pts[q + 1][i]],
        [
          tex.at(u(u0), v0),
          tex.at(u(u1), v0),
          tex.at(u(u1), v1),
          tex.at(u(u0), v1),
        ],
        // (All of it seen from over it.)
        inside: (pts[q][i] + pts[q + 1][j]) - (mid + n * (r * 2)),
        sort: n * (r * (q == 0 ? 0.3 : 0.1)),
      );
    }
  }
  final floor = mid - n * deep;
  for (var i = 0; i < k; i++) {
    m.face(
      [pts.last[i], pts.last[(i + 1) % k], floor],
      [
        RockTex.hollow.at(0.1, 0.9),
        RockTex.hollow.at(0.4, 0.9),
        RockTex.hollow.at(0.25, 0.99),
      ],
      inside: floor - n * r,
      sort: n * (r * 0.1),
    );
  }
  final teeth = const [26, 18, 11, 5][plain];
  for (var i = 0; i < teeth; i++) {
    final outer = i % 5 < 3;
    final big = _hash(i, s.seed, 75);
    final t = (i + 0.6 * _hash(i, s.seed, 71)) / teeth * (outer ? 1 : 3);
    final e = (t % 1.0 * k).floor() % k;
    final foot = at(
      e,
      outer ? 0.6 + 0.08 * _hash(i, s.seed, 73) : 0.1 + 0.36 * big,
      outer ? 0.34 : 0.92,
      0,
    );
    final out = (edge[e] - mid).normalized();
    _tooth(
      m,
      foot,
      outer ? n * (0.5 + 0.6 * big) - out : n - out * 0.3,
      r * (outer ? 0.16 + 0.2 * big : 0.26 + 0.24 * big),
      r * (0.07 + 0.07 * big),
      s.seed * 29 + i,
      outer ? RockTex.druse : RockTex.hollow,
    );
  }
}

/// Fool's gold: cubes of every size grown through one another, big ones in
/// the middle, crumbs at the edge.
void _gold(Mesher m, RockSeat s, int plain) {
  final (x, y, n) = _frame(s);
  final r = s.size;
  final count = math.max(2, const [15, 11, 7, 4][plain] - (s.small ? 4 : 0));
  for (var i = 0; i < count; i++) {
    final h = _hash(i, s.seed, 81);
    final t = s.seed + i * 2.4 + h;
    final far = i == 0 ? 0.0 : math.sqrt(i / count);
    final side = r * (i == 0 ? 0.62 : (0.6 - 0.42 * far) * (0.7 + 0.6 * h));
    final at = s.on(
      math.cos(t) * far * r * 0.82,
      math.sin(t) * far * r * 0.82 * s.long,
      side * 0.24 + r * 0.2 * (1 - far) * h,
    );
    // (Every one its own way round.)
    final q =
        Quaternion.axisAngle(n, 6.28 * _hash(i, s.seed, 83)) *
        Quaternion.axisAngle(x, 1.5 * (_hash(i, s.seed, 85) - 0.5)) *
        Quaternion.axisAngle(y, 1.5 * (_hash(i, s.seed, 87) - 0.5));
    final e = [
      for (final v in [x, y, n]) q.rotated(v),
    ];
    final long = 1 + 0.35 * _hash(i, s.seed, 89);
    final half = [side / 2, side / 2, side / 2 * long];
    for (var f = 0; f < 6; f++) {
      final a = f ~/ 2, way = f.isEven ? 1.0 : -1.0;
      final out = e[a] * way;
      // (What faces into the body is never seen.)
      if (out.dot(n) < -0.45) continue;
      final b = e[(a + 1) % 3] * half[(a + 1) % 3];
      final c = e[(a + 2) % 3] * half[(a + 2) % 3];
      final mid = at + out * half[a];
      // (Which of them by the way it faces, near enough.)
      final sky = out.y * 1.2 + 0.9 * (_hash(i * 7 + f, s.seed, 91) - 0.5);
      final tex = RockTex.ore[sky > 0.55 ? 0 : (sky > -0.12 ? 1 : 2)];
      // (Small ones show less of the picture, so its grooves keep a size.)
      final w = (side / (r * 0.62)).clamp(0.3, 1.0);
      final o = (1 - w) * _hash(f, i, 93);
      m.face(
        [mid - b - c, mid + b - c, mid + b + c, mid - b + c],
        [
          tex.at(o + 0.02, o + 0.02),
          tex.at(o + w * 0.98, o + 0.02),
          tex.at(o + w * 0.98, o + w * 0.98),
          tex.at(o + 0.02, o + w * 0.98),
        ],
        inside: at,
        sort: n * side,
      );
    }
  }
}

/// A slab of stone split off in layers, lying on the body with its back
/// edge raised.
void _slab(Mesher m, RockSeat s) {
  final (_, _, n) = _frame(s);
  const k = 7;
  final r = s.size, thick = r * 0.22;
  List<Vector3> ring(double lift, double grow) => [
    for (var i = 0; i < k; i++)
      () {
        final a = 2 * math.pi * (i + 0.5 * _hash(i, s.seed, 95)) / k;
        final e = r * grow * (0.78 + 0.34 * _hash(i, s.seed, 97));
        final y = math.sin(a) * e * s.long;
        // (Raised toward its back edge: one lies on the next.)
        return s.on(
          math.cos(a) * e,
          y,
          lift + r * 0.5 * (0.5 - y / (2 * r * s.long)),
        );
      }(),
  ];
  // (Two layers, the upper one broken back from the edge.)
  final sheets = [(0.0, 1.0), (thick * 0.55, 0.86 - 0.1 * (s.seed % 2))];
  final inside = s.on(0, 0, -r);
  for (final (from, grow) in sheets) {
    final lo = ring(from - thick * 0.25, grow * 1.02);
    final hi = ring(from + thick * 0.55, grow);
    for (var i = 0; i < k; i++) {
      final j = (i + 1) % k, u = _hash(i, s.seed, 99) * 0.6;
      m.face(
        [lo[i], lo[j], hi[j], hi[i]],
        [
          RockTex.slabEdge.at(u, 0.98),
          RockTex.slabEdge.at(u + 0.35, 0.98),
          RockTex.slabEdge.at(u + 0.35, 0.02),
          RockTex.slabEdge.at(u, 0.02),
        ],
        inside: inside,
        sort: n * thick,
      );
    }
    final turn = 1.7 * s.seed;
    m.face(
      hi,
      [
        for (var i = 0; i < k; i++)
          RockTex.slab.at(
            0.5 + 0.47 * math.cos(turn + 2 * math.pi * i / k),
            0.5 + 0.47 * math.sin(turn + 2 * math.pi * i / k),
          ),
      ],
      inside: inside,
      sort: n * (thick * 1.5),
    );
  }
}

// ---------------------------------------------------------------- paint

/// What the stones are the colour of, whatever they lie on.
const _stoneTint = {
  'rockSlate': 0xFF5C6064,
  'rockSandstone': 0xFFC08A58,
  'rockBoulder': 0xFF8A7C66,
  'rockGravel': 0xFF8C8478,
  'rockMud': 0xFF8A6A4C,
};

int _of(MonsterDesign d, String id, int plain) =>
    0xFF000000 | (d.colors[id] ?? plain);

/// The colour of [d]'s own stone: what its rock skin is of, or the plain
/// brown of a field stone, a little of [own] in it.
int _stone(MonsterDesign d, int own) => d.parts['elementSkin'] == 'rockMade'
    // (Made of it: all of it is the one rock.)
    ? own
    : mixColor(_stoneTint[d.parts['elementSkin']] ?? 0xFF86714E, own, 0.3);

/// One texel of a stone skin [kind] over [base]: at ([tx], [ty]) of a
/// photo tile's texels, [at] on the monster in the cells of its pattern.
/// [crack], [cell]: how far that is from an edge between the stones of a
/// space, and which it is in.
int rockSkin(
  MonsterDesign d,
  String kind,
  int base,
  double tx,
  double ty,
  Vector3 at,
  double Function(double f, int seed) wave,
  double Function(double f, int seed) crack,
  (double, int) Function(double f, int seed) cell,
) {
  double g(String id, [double k = 1]) => rockGrain(id, tx * k, ty * k);
  switch (kind) {
    case 'rockGold':
      // Blocks of brass grown together, each with its grooves its own way
      // and its own share of the light; rust and dirt between them.
      final ore = _of(d, 'ore', rockOre);
      final (_, id) = cell(2.6, 211);
      final edge = crack(2.6, 211);
      final h = _hash(id, 3, 213);
      final a = 3.14 * _hash(id, 5, 215);
      final run = at.x * math.cos(a) + (at.y + at.z) * math.sin(a);
      final groove = math.sin(run * 46 + 5 * h);
      var c = mixColor(ore, base, 0.12);
      c = shadeColor(c, 0.42 + 0.85 * h);
      c = _lift(c, 0.13 * groove * (0.5 + h));
      if (h > 0.84) c = mixColor(c, 0xFFFFF6D8, 0.45);
      c = mixColor(c, 0xFF7A4220, 0.5 * _smooth(0.62, 0.8, wave(1.1, 217)));
      c = mixColor(c, 0xFF17120A, 0.8 * (1 - _smooth(0.02, 0.13, edge)));
      return _brass(c, tx, ty);
    case 'rockMud':
      // Dried out: pale plates curling at their edges, the wet dark still
      // down in the cracks.
      final tint = mixColor(_stoneTint[kind]!, base, 0.28);
      final edge = crack(1.5, 221);
      final (_, id) = cell(1.5, 221);
      var c = shadeColor(tint, 0.92 + 0.28 * _hash(id, 3, 223));
      c = _lift(c, 0.16 * _smooth(0.1, 0.2, edge) * _smooth(0.42, 0.2, edge));
      c = _lift(c, 0.42 * g('caveDirt'));
      return mixColor(c, 0xFF1C120C, 0.88 * (1 - _smooth(0.04, 0.11, edge)));
    case 'rockSandstone':
      // Gritty and worn round, in soft beds of sand and rust that wander,
      // its face pitted where the wind has been at it.
      final tint = mixColor(_stoneTint[kind]!, base, 0.3);
      final h =
          at.y * 0.9 +
          at.z * 0.3 +
          2.2 * (wave(0.55, 231) - 0.5) +
          0.5 * (wave(2.3, 233) - 0.5);
      final bed = h.floor(), t = _smooth(0.25, 0.75, h - bed);
      const sand = [0xFFDDBB88, 0xFFB87848, 0xFFCFA070, 0xFF96563A];
      var c = mixColor(
        tint,
        mixColor(sand[bed & 3], sand[(bed + 1) & 3], t),
        0.55,
      );
      c = _lift(c, 0.4 * g('asphalt') + 0.42 * g('caveDirt', 0.7));
      // (Split here and there along its weakest beds.)
      final split = _smooth(0.5, 0.62, wave(0.8, 235));
      c = mixColor(
        c,
        0xFF3A2014,
        0.7 * split * (1 - _smooth(0.02, 0.1, crack(0.8, 239))),
      );
      return _lift(c, 0.2 * (wave(1.1, 237) - 0.5));
    case 'rockGravel':
      // Pebbles set in a hard grey mud, each its own stone.
      final tint = mixColor(_stoneTint[kind]!, base, 0.28);
      final v = g('pebbles');
      final h = wave(3.2, 241);
      var c = mixColor(
        tint,
        h < 0.42
            ? 0xFF6A5A50
            : h < 0.58
            ? 0xFFB8B0A2
            : 0xFF94604A,
        0.42,
      );
      c = _lift(c, v < 0 ? 0.95 * v : 0.42 * v);
      return c;
    case 'rockSlate':
      // Split in thin leaves; rust has run out of a few of them.
      final tint = mixColor(_stoneTint[kind]!, base, 0.3);
      var c = _lift(tint, 0.5 * g('shingle', 0.7) + 0.4 * g('rock', 0.6));
      final rust = _smooth(0.6, 0.78, wave(0.8, 251));
      c = mixColor(c, 0xFF7A4A2C, 0.34 * rust);
      return _lift(c, 0.14 * (wave(0.5, 253) - 0.5));
    default:
      // A field stone: broken faces, lichen on it.
      final tint = mixColor(_stoneTint['rockBoulder']!, base, 0.3);
      var c = _lift(tint, 0.66 * g('caveRock') + 0.16 * g('asphalt'));
      c = _lift(c, 0.3 * (wave(0.9, 261) - 0.5));
      final spot = _smooth(0.66, 0.74, wave(1.9, 263));
      return mixColor(c, _lift(0xFFA2A56E, 0.4 * g('sod')), 0.42 * spot);
  }
}

/// [px] ([size] square, black where [clear] says it is a picture of light)
/// in the corner of a page twice as wide and high.
Uint32List widenPage(Uint32List px, int size) {
  final out = Uint32List(size * size * 4)
    ..fillRange(0, size * size * 4, _black);
  for (var y = 0; y < size; y++) {
    out.setRange(y * size * 2, y * size * 2 + size, px, y * size);
  }
  return out;
}

/// The page of a monster with rock on it: its own [px] in one corner, the
/// rocks' pictures in the rest. [own]: the colour of the body they grow on.
Uint32List widenForRock(
  MonsterDesign d,
  Uint32List px,
  int size,
  int scale, {
  required int own,
}) {
  final out = widenPage(px, size);
  _paintRock(d, out, size * 2, scale, own);
  return out;
}

/// A picture of what glows, to go with [widenForRock]'s page.
Uint32List? widenGlow(Uint32List? glow, int size) =>
    glow == null ? null : widenPage(glow, size);

/// [pieces]' places in the picture on a page twice as wide, but for the
/// rock's own (made for it) and what lights itself (another picture).
void shrinkUvs(List<MonsterPiece> pieces) {
  for (final p in pieces) {
    if (p.glow) continue;
    final uv = p.mesh.uvs;
    for (var i = 0; i < uv.length; i++) {
      uv[i] *= 0.5;
    }
  }
}

/// [pieces]' places in the picture, [x] and [y] of the page over.
void moveUvs(List<MonsterPiece> pieces, double x, double y) {
  for (final p in pieces) {
    final uv = p.mesh.uvs;
    for (var i = 0; i + 1 < uv.length; i += 2) {
      uv[i] += x;
      uv[i + 1] += y;
    }
  }
}

void _paintRock(MonsterDesign d, Uint32List px, int size, int scale, int own) {
  void fill(TexRect r, int Function(double u, double v, double x, double y) f) {
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    // (A photo tile as big on every page: about one and a half across.)
    final k = 1.5 / scale;
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        px[(y0 + j) * size + x0 + i] = _to15(
          f((i + 0.5) / w, (j + 0.5) / h, i * k, j * k),
        );
      }
    }
  }

  final stone = _stone(d, own);
  final heart = _of(d, 'glow', 0xFF7A48B8);
  final pale = _of(d, 'glowHot', 0xFFECE4F4);
  final ore = _of(d, 'ore', rockOre);

  // A rind: rough, darker at its foot, its broken edge pale.
  fill(RockTex.rind, (u, v, x, y) {
    var c = _lift(
      stone,
      0.72 * rockGrain('caveRock', x, y) + 0.2 * rockGrain('asphalt', x, y),
    );
    c = mixColor(c, _black, 0.45 * (1 - _smooth(0.0, 0.3, v)));
    return _lift(c, 0.2 * _smooth(0.82, 0.96, v));
  });
  // The broken face: bands that follow the hollow's outline, wavy and of
  // every width, a crust of gold among them, frosty by the crystals.
  final deep = shadeColor(heart, 0.45);
  final cool = mixColor(heart, 0xFF2E8C96, 0.62);
  fill(RockTex.bands, (u, v, x, y) {
    final t = 2 * math.pi * u;
    final wob =
        0.045 * math.sin(t * 3 + 1) +
        0.03 * math.sin(t * 7 + 2 * v) +
        0.022 * math.sin(t * 11 + 3) +
        0.016 * math.sin(t * 17);
    final q = (v + wob * _smooth(0, 0.3, v) * (1.2 - v)).clamp(0.0, 1.0);
    const stops = [0.0, 0.1, 0.17, 0.24, 0.31, 0.36, 0.45, 0.52, 0.63, 0.72];
    final tones = [
      shadeColor(stone, 0.55),
      mixColor(stone, 0xFFE8D8B8, 0.55),
      cool,
      mixColor(cool, pale, 0.62),
      mixColor(ore, 0xFFB85A1C, 0.35),
      deep,
      mixColor(heart, pale, 0.5),
      heart,
      mixColor(pale, _white, 0.3),
      mixColor(pale, heart, 0.25),
    ];
    var n = 0;
    while (n + 1 < stops.length && q >= stops[n + 1]) {
      n++;
    }
    var c = tones[n];
    // (Each band fine lines itself.)
    c = _lift(c, 0.07 * math.sin(q * 150) + 0.2 * rockGrain('stucco', x, y));
    if (q > 0.78) {
      // (Needles of white quartz pointing in.)
      final line = math.sin(u * 190 + 3 * math.sin(u * 31));
      c = mixColor(c, line > 0 ? _white : heart, 0.3 * _smooth(0.78, 0.9, q));
    }
    return _lift(c, 0.16 * rockGrain('glass', x, y));
  });
  // Facets: flat chips of crystal, each at its own angle to the light;
  // most of them dark, one in a few a flash.
  int facets(double u, double v, double dark, double bright, int seed) {
    const n = 8;
    final gx = (u * n).floor(), gy = (v * n).floor();
    final a = u * n - gx, b = v * n - gy;
    final half = _hash(gx, gy, seed) > 0.5 ? a > b : a + b > 1;
    final h = _hash(gx * 2 + (half ? 1 : 0), gy, seed + 1);
    var c = shadeColor(heart, dark + 0.75 * h);
    c = mixColor(c, pale, bright * h * h);
    if (h > 0.9) c = mixColor(c, _white, 0.75);
    return c;
  }

  fill(RockTex.hollow, (u, v, x, y) {
    final c = facets(u, v, 0.34, 0.4, 101);
    return mixColor(c, shadeColor(heart, 0.12), 0.72 * _smooth(0.3, 1, v));
  });
  // (Each tooth wears a corner of it: light at its foot, deep at its tip.)
  fill(RockTex.druse, (u, v, x, y) {
    final cell = (u * 4).floor() + 4 * (v * 4).floor(), up = (v * 4) % 1.0;
    final h = _hash(cell, 1, 107);
    var c = mixColor(pale, heart, 0.3 + 0.6 * (1 - up));
    c = shadeColor(c, 0.62 + 0.55 * h);
    if (h > 0.72) c = mixColor(c, _white, 0.55);
    return _lift(c, 0.14 * rockGrain('glass', x, y));
  });
  // Up a crystal (v), each of its six sides (u) its own shade, its edges
  // pale; cracks and veils inside it, clouding toward its foot.
  fill(RockTex.crystal, (u, v, x, y) {
    final side = (u * 6).floor(), a = u * 6 - side;
    var c = mixColor(heart, pale, 0.28 + 0.3 * v);
    c = shadeColor(c, 0.76 + 0.44 * _hash(side, 1, 109));
    final veil =
        0.5 * rockGrain('caveRock', x * 0.7, y * 0.5) +
        0.5 * rockGrain('rock', x * 0.6, y * 0.35);
    c = _lift(c, (0.55 - 0.3 * v) * veil);
    c = mixColor(c, pale, 0.55 * (1 - _smooth(0.0, 0.4, v)));
    // (Growth lines across its sides.)
    if (math.sin(v * 70 + 3 * side) > 0.93) c = _lift(c, 0.16);
    final rim = math.min(a, 1 - a);
    return mixColor(c, _white, 0.7 * (1 - _smooth(0.02, 0.12, rim)));
  });
  // Faces of fool's gold: straight grooves, each picture another way to
  // the light: pale, brass, nearly black.
  for (final (n, r) in RockTex.ore.indexed) {
    fill(r, (u, v, x, y) {
      // (Metal: it has no colour of its own but what it mirrors: nearly
      // white where that is the sky, nearly black where it is the ground,
      // and bands of both across a face between the two.)
      final w = n == 1 ? u : v;
      final slant =
          u * 0.8 + v * 0.6 + 0.05 * (_hash((w * 30).floor(), n, 111));
      final band = switch (n) {
        0 => 0.74 + 0.26 * math.sin(slant * 5 + 0.6),
        1 => 0.42 + 0.34 * math.sin(slant * 7.5),
        _ => 0.1 + 0.2 * math.pow(math.sin(slant * 4.6).abs(), 6),
      };
      var c = band < 0.5
          ? mixColor(0xFF15120C, ore, band * 2)
          : mixColor(ore, 0xFFFFFCEE, (band - 0.5) * 1.7);
      // (Straight grooves ruled across it, hair fine, in sets.)
      final set = _hash((w * 7).floor(), 5, 117);
      final line = _hash((w * 48).floor(), n, 113) - 0.5;
      c = _lift(c, line * (0.1 + 0.34 * set * set));
      c = _brass(c, x, y);
      final rim = math.min(math.min(u, 1 - u), math.min(v, 1 - v));
      return _lift(c, 0.36 * (1 - _smooth(0.0, 0.05, rim)));
    });
  }
  // A slab's face and its split edge.
  fill(RockTex.slab, (u, v, x, y) {
    var c = _lift(
      stone,
      0.6 * rockGrain('rock', x * 0.5, y * 0.5) +
          0.28 * rockGrain('caveDirt', x, y),
    );
    final far = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    return _lift(c, 0.22 * _smooth(0.74, 0.96, far));
  });
  fill(RockTex.slabEdge, (u, v, x, y) {
    final c = _lift(stone, -0.2 + 0.85 * rockGrain('shingle', x * 0.7, y));
    return mixColor(c, 0xFF7A4A2C, 0.25 * _hash((u * 9).floor(), 2, 121));
  });
}
