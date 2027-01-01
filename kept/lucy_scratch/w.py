import re
p='lib/src/water.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,(a)
    s=s.replace(a,b,n)
r("""/// surface; [waterSurfaceAt] is the height of the water over a point.
library;
""","""/// surface; [waterSurfaceAt] is the height of the water over a point.
///
/// A sea comes in from chosen sides of the area ([RoomWater.sides], how
/// far from each): it digs a shelving bed there, and fills whatever land
/// joined to those sides lies under its [RoomWater.level], so a coast
/// sculpted in the terrain is its shore. Past the area's edge it goes on
/// to the horizon (sea_build.dart).
library;
""")
r("import 'dart:math' as math;\n","import 'dart:math' as math;\nimport 'dart:typed_data';\n")
r("""/// A lake or a river.
enum WaterKind {
  lake('Lake'),
  river('River');
""","""/// A lake, a river or the open sea.
enum WaterKind {
  lake('Lake'),
  river('River'),

  /// The open sea, from chosen sides of the area out to the horizon.
  sea('Sea');
""")
r("""/// How wide (metres) the bank""","""/// What may stand far off on a sea, against the sky.
enum SeaShape {
  /// Green islets on dark rock.
  islets('Islets'),

  /// A long headland running out to sea, a lighthouse on its end.
  headland('Headland and lighthouse'),

  /// Ships and sailing boats far out.
  ships('Ships');

  const SeaShape(this.label);
  final String label;
}

/// How wide (metres) the bank""")
r("""/// A lake or a river: see the library comment.""","""/// A lake, a river or the sea: see the library comment.""")
r("""    this.frozen = false,
  });
  final String id;""","""    this.frozen = false,
    this.sides = const {},
    this.level,
    this.far = const {},
  });
  final String id;""")
r("""  /// How much a [flat] beach rises""","""  /// A sea's sides of the area, and how far (metres) it comes in from
  /// each, digging its bed; 0: it only fills what already lies under its
  /// [level] there (a coast sculpted in the terrain, or a lake or a river
  /// that reaches the edge).
  final Map<RoomWall, double> sides;

  /// A sea's surface (metres; null: worked out, see [WaterShape.levels]).
  final double? level;

  /// What stands far off on a sea.
  final Set<SeaShape> far;

  /// The farthest a sea comes in from a side (metres).
  static const maxReach = 1000.0;

  /// How much a [flat] beach rises""")
r("""    bool? frozen,
  }) => RoomWater(""","""    bool? frozen,
    Map<RoomWall, double>? sides,
    double? Function()? level,
    Set<SeaShape>? far,
  }) => RoomWater(""")
r("""    frozen: frozen ?? this.frozen,
  );""","""    frozen: frozen ?? this.frozen,
    sides: sides ?? this.sides,
    level: level == null ? this.level : level(),
    far: far ?? this.far,
  );""")
r("""  RoomWater? get fitted {
""","""  RoomWater? get fitted {
    if (kind == WaterKind.sea) {
      if (sides.isEmpty) return null;
      return RoomWater(
        id: id,
        kind: kind,
        points: const [],
        depth: depth.clamp(minDepth, maxDepth),
        beach: beach.clamp(0.0, maxBeach),
        wet: wet.clamp(0.0, maxWet),
        colour: colour | 0xFF000000,
        shore: shore,
        foam: foam,
        flat: flat,
        frozen: frozen,
        // (In one order, so the same sea is always written the same.)
        sides: {
          for (final w in RoomWall.values)
            if (sides[w] case final r?) w: r.clamp(0.0, maxReach),
        },
        level: level?.clamp(RoomTerrain.minHeight, RoomTerrain.maxHeight),
        far: {
          for (final f in SeaShape.values)
            if (far.contains(f)) f,
        },
      );
    }
""")
r("""  /// [maxPoints] (null: none left).""","""  /// [maxPoints]; a sea at least one side (null: none left).""")
r("""    'points': [
      for (final (x, z) in points) [x, z],
    ],
    'width': width,
""","""    if (kind == WaterKind.sea) ...{
      'sides': {for (final e in sides.entries) e.key.name: e.value},
      'level': ?level,
      if (far.isNotEmpty) 'far': [for (final f in far) f.name],
    } else ...{
      'points': [
        for (final (x, z) in points) [x, z],
      ],
      'width': width,
    },
""")
r("""      frozen: j['frozen'] == true,
    ).fitted;""","""      frozen: j['frozen'] == true,
      sides: {
        if (kind == WaterKind.sea && j['sides'] is Map)
          for (final w in RoomWall.values)
            if (numOf((j['sides'] as Map)[w.name]) case final r?)
              w: r.toDouble(),
      },
      level: kind == WaterKind.sea ? numOf(j['level'])?.toDouble() : null,
      far: {
        if (kind == WaterKind.sea && j['far'] is List)
          for (final f in SeaShape.values)
            if ((j['far'] as List).contains(f.name)) f,
      },
    ).fitted;""")
r("""      other.frozen == frozen;
""","""      other.frozen == frozen &&
      other.level == level &&
      other.sides.length == sides.length &&
      sides.entries.every((e) => other.sides[e.key] == e.value) &&
      other.far.length == far.length &&
      other.far.containsAll(far);
""")
r("""    flat,
    frozen,
  );
}
""","""    flat,
    frozen,
    level,
    Object.hashAllUnordered([
      for (final e in sides.entries) Object.hash(e.key, e.value),
    ]),
    Object.hashAllUnordered(far),
  );
}
""")
r("""  /// The box it and its bank""","""  // (A sea: how far each point of the terrain is from its shoreline.)
  _SeaField? _sea;

  /// The box it and its bank""")
r("""  factory WaterShape.of(RoomDesign d, RoomWater w) {
    final s = WaterShape._(w, d);
""","""  /// [w] laid on [d]; [others]: the lakes and rivers laid before it (a
  /// sea takes the level of one that reaches its side).
  factory WaterShape.of(
    RoomDesign d,
    RoomWater w, [
    List<WaterShape> others = const [],
  ]) {
    final s = WaterShape._(w, d);
    if (w.kind == WaterKind.sea) {
      s
        .._layShore()
        .._level = w.level ?? s._seaLevel(others)
        ..x0 = -d.widthM / 2
        ..x1 = d.widthM / 2
        ..z0 = -d.depthM / 2
        ..z1 = d.depthM / 2;
      s._sea = _SeaField.of(s);
      return s;
    }
""")
r("""  (double, double) at(double x, double z) {
""","""  (double, double) at(double x, double z) {
    if (_sea case final f?) return (f.at(x, z), _level);
""")
r("""  List<List<WaterEdgePoint>> edgeRuns([double step = 0.5]) {
""","""  List<List<WaterEdgePoint>> edgeRuns([double step = 0.5]) {
    if (_sea case final f?) return f.runs(_level);
""")
r("""    final (o, level) = at(x, z);
    if (o >= bank) return soil;
""","""    // (A sea digs only where it comes in from its sides: land already
    // under its level is left as it was sculpted.)
    final sea = water.kind == WaterKind.sea;
    final (o, level) = sea ? (_seaBand(x, z), _level) : at(x, z);
    if (o >= bank) return soil;
""")
r("""    final half = water.kind == WaterKind.lake
""","""    final half = sea
        ? _shelving
        : water.kind == WaterKind.lake
""")
r("""  /// A lake's surface; a river's at each of its points.
  List<double> get levels => water.kind == WaterKind.lake
      ? [_level]
      : [for (final i in _marks) _levels[i]];
""","""  /// A lake's surface or a sea's; a river's at each of its points.
  ///
  /// A sea's own [RoomWater.level]; without one, that of a lake or a
  /// river reaching one of its sides; else [waterDrop] under the lowest
  /// land along where it comes in to (as a lake's), or, where it does not
  /// come in, under the lowest of its sides.
  List<double> get levels => water.kind == WaterKind.river
      ? [for (final i in _marks) _levels[i]]
      : [_level];

  // ---- A sea.

  // (How far in it comes from each side, the least and the most of it.)
  late double _seed;
  void _layShore() {
    final seed = water.id.codeUnits.fold(11, (h, c) => (h * 31 + c) & 0xFFFF);
    _seed = seed / 0xFFFF * 2 * math.pi;
  }

  /// Over how much water (metres) a sea's bed goes down to its depth.
  double get _shelving {
    var least = double.infinity;
    for (final r in water.sides.values) {
      if (r > 0) least = math.min(least, r);
    }
    return math.max(2.0, math.min(least, water.depth * 5 + 4));
  }

  /// How far ([x], [z]) is outside the water a sea digs for itself: from
  /// each side as far in as it comes there, its shoreline wandering a
  /// little (the same each time for its id), rounded where two meet.
  double _seaBand(double x, double z) {
    final hw = _d.widthM / 2, hd = _d.depthM / 2;
    double? best;
    for (final MapEntry(key: side, value: r) in water.sides.entries) {
      if (r <= 0) continue;
      final (inland, s) = switch (side) {
        RoomWall.back => (z + hd, x),
        RoomWall.front => (hd - z, x),
        RoomWall.left => (x + hw, z),
        RoomWall.right => (hw - x, z),
      };
      final swing = math.min(r * 0.14, 3.5), p = _seed + side.index * 1.9;
      final o =
          inland -
          r -
          swing *
              (0.6 * math.sin(s / 19 + p) +
                  0.3 * math.sin(s / 8.3 + p * 2.3) +
                  0.1 * math.sin(s / 3.7 + p * 0.7));
      // (Where two sides' waters meet the land between them is rounded.)
      final k = math.min(8.0, r * 0.5);
      if (best == null) {
        best = o;
      } else {
        final h = math.max(0.0, k - (best - o).abs()) / k;
        best = math.min(best, o) - h * h * k / 4;
      }
    }
    return best ?? double.infinity;
  }

  double _seaLevel(List<WaterShape> others) {
    final hw = _d.widthM / 2, hd = _d.depthM / 2;
    // (Along each side: whether a lake or a river lies there, and the
    // lowest land.)
    var low = double.infinity;
    for (final side in water.sides.keys) {
      final along = side == RoomWall.back || side == RoomWall.front;
      final len = along ? _d.widthM : _d.depthM;
      for (var a = 0.5; a < len; a += 1) {
        final (x, z) = switch (side) {
          RoomWall.back => (a - hw, -hd),
          RoomWall.front => (a - hw, hd),
          RoomWall.left => (-hw, a - hd),
          RoomWall.right => (hw, a - hd),
        };
        for (final o in others) {
          if (o.surfaceAt(x, z) case final v?) return v;
        }
        low = math.min(low, _land(_d, x, z));
      }
    }
    // (Where it comes in: the land just beyond its shoreline.)
    var shore = double.infinity;
    if (water.sides.values.any((r) => r > 0)) {
      final t = _d.terrain!;
      for (var j = 0; j < t.nz; j++) {
        for (var i = 0; i < t.nx; i++) {
          final x = i / (t.nx - 1) * _d.widthM - hw;
          final z = j / (t.nz - 1) * _d.depthM - hd;
          final o = _seaBand(x, z);
          if (o >= 0 && o < 1.5) shore = math.min(shore, _land(_d, x, z));
        }
      }
    }
    final lo = shore.isFinite ? shore : low;
    return (lo.isFinite ? lo : 0.0) - waterDrop;
  }
""")
r("""List<WaterShape> waterShapesOf(RoomDesign d) => _shapes[d.land] ??= [
  if (d.outdoor && d.terrain != null)
    for (final w in d.waters) WaterShape.of(d, w),
];
""","""List<WaterShape> waterShapesOf(RoomDesign d) => _shapes[d.land] ??= () {
  final out = <WaterShape>[];
  if (d.outdoor && d.terrain != null) {
    // (The sea last: it takes its level from what reaches its sides.)
    for (final sea in const [false, true]) {
      for (final w in d.waters) {
        if ((w.kind == WaterKind.sea) == sea) out.add(WaterShape.of(d, w, out));
      }
    }
  }
  return out;
}();

/// [d]'s sea as laid on its land (null: none).
WaterShape? seaOf(RoomDesign d) => waterShapesOf(
  d,
).where((s) => s.water.kind == WaterKind.sea).firstOrNull;

/// A sea's shoreline over the area: at each of the terrain's points how
/// far it is from it (metres; below 0: in the water).
class _SeaField {
  _SeaField(this.nx, this.nz, this.sx, this.sz, this.hw, this.hd, this.far);
  final int nx, nz;
  final double sx, sz, hw, hd;
  final Float32List far;

  factory _SeaField.of(WaterShape s) {
    final d = s._d, t = d.terrain!;
    final nx = t.nx, nz = t.nz, n = nx * nz;
    final sx = d.widthM / math.max(1, nx - 1);
    final sz = d.depthM / math.max(1, nz - 1);
    final hw = d.widthM / 2, hd = d.depthM / 2;
    // (The land over the surface, its own bed dug.)
    final over = Float64List(n);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final x = i * sx - hw, z = j * sz - hd;
        over[j * nx + i] = s.dig(x, z, WaterShape._land(d, x, z)) - s._level;
      }
    }
    // (What of it lies under the surface and is joined to its sides.)
    final wet = Uint8List(n);
    final open = <int>[];
    void reach(int p) {
      if (wet[p] == 0 && over[p] < 0) {
        wet[p] = 1;
        open.add(p);
      }
    }

    for (final side in s.water.sides.keys) {
      switch (side) {
        case RoomWall.back:
          for (var i = 0; i < nx; i++) {
            reach(i);
          }
        case RoomWall.front:
          for (var i = 0; i < nx; i++) {
            reach((nz - 1) * nx + i);
          }
        case RoomWall.left:
          for (var j = 0; j < nz; j++) {
            reach(j * nx);
          }
        case RoomWall.right:
          for (var j = 0; j < nz; j++) {
            reach(j * nx + nx - 1);
          }
      }
    }
    while (open.isNotEmpty) {
      final p = open.removeLast(), i = p % nx, j = p ~/ nx;
      if (i > 0) reach(p - 1);
      if (i < nx - 1) reach(p + 1);
      if (j > 0) reach(p - nx);
      if (j < nz - 1) reach(p + nx);
    }
    // (Beside the shoreline: how far off it is, by where the land
    // crosses the surface toward each neighbour.)
    final f = Float32List(n)..fillRange(0, n, 1e6);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final p = j * nx + i;
        double cross(int q, double step) {
          if (wet[q] == wet[p]) return double.infinity;
          final a = over[p].abs(), b = over[q].abs();
          return math.max(1e-4, step * (a + b < 1e-9 ? 0.5 : a / (a + b)));
        }

        final ax = math.min(
          i > 0 ? cross(p - 1, sx) : double.infinity,
          i < nx - 1 ? cross(p + 1, sx) : double.infinity,
        );
        final az = math.min(
          j > 0 ? cross(p - nx, sz) : double.infinity,
          j < nz - 1 ? cross(p + nx, sz) : double.infinity,
        );
        final k = 1 / (ax * ax) + 1 / (az * az);
        if (k > 0) f[p] = 1 / math.sqrt(k);
      }
    }
    // (And from there out over the rest: swept from each corner.)
    final set = [for (final v in f) v < 1e5];
    for (var pass = 0; pass < 2; pass++) {
      for (var way = 0; way < 4; way++) {
        for (var b = 0; b < nz; b++) {
          final j = way & 1 == 0 ? b : nz - 1 - b;
          for (var a = 0; a < nx; a++) {
            final i = way & 2 == 0 ? a : nx - 1 - a;
            final p = j * nx + i;
            if (set[p]) continue;
            final u = math.min(
              i > 0 ? f[p - 1] : 1e6,
              i < nx - 1 ? f[p + 1] : 1e6,
            );
            final v = math.min(
              j > 0 ? f[p - nx] : 1e6,
              j < nz - 1 ? f[p + nx] : 1e6,
            );
            var o = math.min(u + sx, v + sz);
            final kx = 1 / (sx * sx), kz = 1 / (sz * sz);
            final m = kx + kz, h = kx * u + kz * v;
            final q = h * h - m * (kx * u * u + kz * v * v - 1);
            if (q > 0) {
              final w = (h + math.sqrt(q)) / m;
              if (w > u && w > v) o = math.min(o, w);
            }
            if (o < f[p]) f[p] = o;
          }
        }
      }
    }
    for (var p = 0; p < n; p++) {
      if (wet[p] == 1) f[p] = -f[p];
    }
    return _SeaField(nx, nz, sx, sz, hw, hd, f);
  }

  double at(double x, double z) {
    final fx = ((x + hw) / sx).clamp(0.0, nx - 1.0);
    final fz = ((z + hd) / sz).clamp(0.0, nz - 1.0);
    final i = math.min(fx.floor(), nx - 2), j = math.min(fz.floor(), nz - 2);
    final tx = fx - i, tz = fz - j, p = j * nx + i;
    final a = far[p] + (far[p + 1] - far[p]) * tx;
    final b = far[p + nx] + (far[p + nx + 1] - far[p + nx]) * tx;
    return a + (b - a) * tz;
  }

  /// The shoreline in runs, a point where it crosses each line of the
  /// terrain's grid, the water's way out by how the distance rises.
  List<List<WaterEdgePoint>> runs(double level) {
    // (Each crossing: 2p on the line on from point p, 2p+1 on the one
    // toward the front.)
    final next = <int, List<int>>{};
    void join(int a, int b) {
      (next[a] ??= []).add(b);
      (next[b] ??= []).add(a);
    }

    for (var j = 0; j + 1 < nz; j++) {
      for (var i = 0; i + 1 < nx; i++) {
        final p = j * nx + i;
        final w = [far[p] < 0, far[p + 1] < 0, far[p + nx + 1] < 0, far[p + nx] < 0];
        final e = [p * 2, (p + 1) * 2 + 1, (p + nx) * 2, p * 2 + 1];
        final cut = [
          for (var k = 0; k < 4; k++)
            if (w[k] != w[(k + 1) % 4]) e[k],
        ];
        if (cut.length == 2) join(cut[0], cut[1]);
        if (cut.length == 4) {
          // (Two corners wet across from each other: kept apart.)
          final o = w[0] ? 3 : 0;
          join(cut[o], cut[(o + 1) % 4]);
          join(cut[(o + 2) % 4], cut[(o + 3) % 4]);
        }
      }
    }
    (double, double) place(int e) {
      final p = e >> 1, i = p % nx, j = p ~/ nx;
      final q = e.isEven ? p + 1 : p + nx;
      final t = far[p] / (far[p] - far[q]);
      return e.isEven
          ? ((i + t) * sx - hw, j * sz - hd)
          : (i * sx - hw, (j + t) * sz - hd);
    }

    final out = <List<WaterEdgePoint>>[];
    final done = <int>{};
    List<int> follow(int from) {
      final run = [from];
      done.add(from);
      for (;;) {
        final on = next[run.last]!.where((e) => !done.contains(e)).firstOrNull;
        if (on == null) break;
        done.add(on);
        run.add(on);
      }
      return run;
    }

    void add(List<int> run) {
      if (run.length < 2) return;
      final line = <WaterEdgePoint>[];
      var along = 0.0;
      double? px, pz;
      for (final e in run) {
        final (x, z) = place(e);
        final gx = at(x + 0.5, z) - at(x - 0.5, z);
        final gz = at(x, z + 0.5) - at(x, z - 0.5);
        final l = math.max(1e-9, math.sqrt(gx * gx + gz * gz));
        if (px != null) {
          along += math.sqrt((x - px) * (x - px) + (z - pz!) * (z - pz));
        }
        px = x;
        pz = z;
        line.add((
          x: x,
          z: z,
          nx: gx / l,
          nz: gz / l,
          along: along,
          level: level,
        ));
      }
      out.add(line);
    }

    // (Those that end at the area's edge first, then the loops.)
    for (final e in next.keys.toList()) {
      if (next[e]!.length == 1 && !done.contains(e)) add(follow(e));
    }
    for (final e in next.keys.toList()) {
      if (done.contains(e)) continue;
      final run = follow(e);
      add([...run, run.first]);
    }
    return out;
  }
}
""")
open(p,'w').write(s)

p='lib/src/rules.dart'; s=open(p).read()
r("""  for (final w in waters) {
    if (out.length >= maxWaters || !ids.add(w.id)) continue;
""","""  for (final w in waters) {
    if (out.length >= maxWaters || !ids.add(w.id)) continue;
    // (One sea.)
    if (w.kind == WaterKind.sea && out.any((o) => o.kind == WaterKind.sea)) {
      continue;
    }
""")
r("""          // (A shore in a ground there is: pebbles otherwise.)""","""          // (A sea comes in no farther than the area goes.)
          sides: {
            for (final MapEntry(:key, :value) in w.sides.entries)
              key: math.min(
                value,
                key == RoomWall.left || key == RoomWall.right
                    ? d.widthM
                    : d.depthM,
              ),
          },
          // (A shore in a ground there is: pebbles otherwise.)""")
open(p,'w').write(s)
