// What a thing that smashes (or blows up) comes apart into: its own
// model cut up where it would give, a crate into its boards and lid, a
// barrel into its staves, an urn or a bottle into shards. The pieces are
// cut out of the thing as it stands, in its colourway and look, so
// together they fill its place exactly and each has its colours and its
// grain; each gets a back and broken edges, so it looks solid from every
// side. A game hides the thing, puts a copy of each piece where it sat
// (`at`), throws them, and fades them out.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';

/// A flat cut: the side where [n] · p is at most [d].
typedef SmashSide = (Vector3 n, double d);

/// The place one piece is cut from: the space on the kept side of every
/// one of [sides]. [what] it is (`board`, `stave`, `lid`, `shard`...);
/// null: nothing (the dark inside of a crate of fruit).
class SmashCell {
  const SmashCell(this.what, this.sides);
  final String? what;
  final List<SmashSide> sides;

  /// How far [p] is outside it (0 or less: inside).
  double outside(Vector3 p) => sides.fold(
    double.negativeInfinity,
    (m, s) => math.max(m, s.$1.dot(p) - s.$2),
  );
}

/// How a thing comes apart: its [cells] (together, all the space it
/// fills), how [thick] its walls are, its [mass] whole (kg), the
/// [effect] that goes with it (the Effects screen's), if that is
/// [tinted] the thing's colour, and what its small separate parts that
/// are pieces of their own are called ([loose]: the name, or null for
/// one that goes with the piece it is on).
class Smash {
  const Smash(
    this.cells, {
    required this.thick,
    required this.mass,
    required this.effect,
    this.tinted = false,
    this.whole = false,
    this.small = 0.08,
    this.spills = const {},
    this.glass,
    this.loose,
  });
  final List<SmashCell> cells;
  final double thick, mass;
  final String effect;
  final bool tinted;

  /// Made of whole boards and bars: none is cut, each goes with the cell
  /// its middle is in.
  final bool whole;

  /// A block less than this much of the thing's surface is never cut: it
  /// goes whole with the cell its middle is in.
  final double small;

  /// The textures of what is in it that runs out (a drink): in no piece.
  final Set<String> spills;
  final String? Function(Vector3 middle)? loose;

  /// The colour of its glowing glass once it is out, in the pieces (null:
  /// what glows is in no piece).
  final int? glass;
}

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

/// A box's cells (its middle at [cx], [cz], half as wide as [hx] by
/// [hz]): its base below [y0] (null: it has none), its lid above [y1] (null: none) in
/// [lids] boards, and each side in boards one above another, split at
/// [cuts].
List<SmashCell> _boxCells(
  double hx,
  double hz,
  double? y0,
  double? y1, {
  double cx = 0,
  double cz = 0,
  int lids = 1,
  List<double> cuts = const [],
  List<SmashSide> within = const [],
  String side = 'board',
}) {
  final c = Vector3(cx, 0, cz);
  final top = <SmashSide>[
    if (y1 != null) (_y, y1),
    if (y0 != null) (-_y, -y0),
    ...within,
  ];
  final heights = [null, ...cuts, null];
  return [
    if (y0 != null) SmashCell('base', [(_y, y0), ...within]),
    if (y1 != null)
      for (var i = 0; i < lids; i++)
        SmashCell('lid', [
          (-_y, -y1),
          if (i > 0) (-_x, -(cx - hx + 2 * hx * i / lids)),
          if (i < lids - 1) (_x, cx - hx + 2 * hx * (i + 1) / lids),
          ...within,
        ]),
    for (final (out, along) in [
      (_x / hx, _z / hz),
      (-_x / hx, _z / hz),
      (_z / hz, _x / hx),
      (-_z / hz, _x / hx),
    ])
      for (var i = 0; i + 1 < heights.length; i++)
        SmashCell(side, [
          ((along - out), (along - out).dot(c)),
          ((-along - out), (-along - out).dot(c)),
          if (heights[i] case final h?) (-_y, -h),
          if (heights[i + 1] case final h?) (_y, h),
          ...top,
        ]),
  ];
}

/// A round thing's cells (its middle at [cx], [cz]): [n] pieces round it
/// in each of the bands between [cuts], the base below [y0] and the lid
/// above [y1] (null: none) in one piece. [jag]: how far each cut leans
/// (0: straight up, a stave's; else broken, a shard's).
List<SmashCell> _roundCells(
  int n, {
  double cx = 0,
  double cz = 0,
  double? y0,
  double? y1,
  List<double> cuts = const [],
  double jag = 0,
  double turn = 0,
  String side = 'shard',
  String base = 'base',
  String lid = 'lid',
  List<SmashSide> within = const [],
}) {
  // (Each cut across it leans its own way; the bands share it.)
  final across = <SmashSide>[
    for (final (i, y) in cuts.indexed)
      () {
        final a = 1.1 + i * 2.3;
        final m = Vector3(math.sin(a) * jag, 1, math.cos(a) * jag);
        return (m, m.dot(Vector3(cx, y, cz)));
      }(),
  ];
  SmashSide over(SmashSide s) => (-s.$1, -s.$2);
  final heights = [null, ...across, null];
  return [
    if (y0 != null) SmashCell(base, [(_y, y0), ...within]),
    if (y1 != null) SmashCell(lid, [(-_y, -y1), ...within]),
    for (var b = 0; b + 1 < heights.length; b++)
      for (var i = 0; i < n; i++)
        SmashCell(side, [
          for (final (k, sign) in [(i, -1.0), (i + 1, 1.0)])
            () {
              final j = k % n;
              final a =
                  (k + turn + b * 0.5 + (j * 7 % 3 - 1) * jag * 0.45) /
                  n *
                  2 *
                  math.pi;
              // (Through the axis at the band's middle, leaning by turns.)
              final from = heights[b]?.$2 ?? y0 ?? 0;
              final to = heights[b + 1]?.$2 ?? y1 ?? from;
              final m =
                  Vector3(
                    math.cos(a),
                    (j.isEven ? 1 : -1) * jag * 0.8,
                    -math.sin(a),
                  ) *
                  sign;
              return (m, m.dot(Vector3(cx, (from + to) / 2, cz)));
            }(),
          if (heights[b] case final s?) over(s),
          ?heights[b + 1],
          if (y0 != null) (-_y, -y0),
          if (y1 != null) (_y, y1),
          ...within,
        ]),
  ];
}

/// The cells of several things standing together, each at one of [at]:
/// each point belongs to the nearest.
List<SmashCell> _apart(
  List<(double, double)> at,
  List<SmashCell> Function(int i, List<SmashSide> within) cells,
) => [
  for (final (i, (x, z)) in at.indexed)
    ...cells(i, [
      for (final (j, (x2, z2)) in at.indexed)
        if (j != i)
          () {
            final n = Vector3(x2 - x, 0, z2 - z);
            return (n, n.dot(Vector3((x + x2) / 2, 0, (z + z2) / 2)));
          }(),
    ]),
];

final _chevron = Smash(
  [
    // (The board broken across twice and along once, its two legs.)
    for (final (x, what) in [(_x, 'post'), (-_x, 'post')])
      SmashCell(what, [(-x, 0), (_y, 1.095)]),
    for (final up in [1.0, -1.0])
      for (final (a, b) in const [(null, -0.18), (-0.18, 0.2), (0.2, null)])
        SmashCell('board', [
          (-_y, -1.095),
          (Vector3(-0.12, -up, 0), -1.42 * up),
          if (a != null) (Vector3(-1, 0.25, 0), -a + 1.42 * 0.25),
          if (b != null) (Vector3(1, -0.25, 0), b - 1.42 * 0.25),
        ]),
  ],
  thick: 0.02,
  mass: 14,
  effect: 'debris_plastic',
  tinted: true,
);

final _milkCrate = Smash(
  _boxCells(0.2, 0.2, 0.034, null),
  thick: 0.01,
  mass: 1.6,
  effect: 'debris_plastic',
  tinted: true,
  whole: true,
);

/// What each thing that smashes or blows up comes apart into.
final smashes = <String, Smash>{
  'tkCrate': Smash(
    _boxCells(0.45, 0.45, 0.06, 0.84, lids: 2, cuts: const [0.45]),
    thick: 0.03,
    mass: 30,
    effect: 'debris_wood',
  ),
  'crate': Smash(
    _boxCells(0.235, 0.235, 0.02, 0.42, cuts: const [0.215]),
    small: 0.25,
    thick: 0.02,
    mass: 8,
    effect: 'debris_wood',
  ),
  'skCratePink': _milkCrate,
  'skCrateLime': _milkCrate,
  'skCratePurple': _milkCrate,
  'hlFruitCrate': Smash(
    [
      SmashCell(null, [
        (_x, 0.409),
        (-_x, 0.409),
        (_z, 0.309),
        (-_z, 0.309),
        (-_y, -0.2),
      ]),
      ..._boxCells(0.45, 0.35, null, null, cuts: const [0.12]),
    ],
    thick: 0.02,
    mass: 9,
    effect: 'debris_wood',
    loose: (p) => p.y > 0.26 ? 'fruit' : null,
  ),
  'wcCrateTable': Smash(
    [
      ..._apart(
        const [(-0.3, 0), (0.3, 0)],
        (i, within) => _boxCells(
          0.28,
          0.28,
          null,
          null,
          cx: i == 0 ? -0.3 : 0.3,
          cuts: const [0.28],
          within: [...within, (_y, 0.561)],
        ),
      ),
    ],
    thick: 0.02,
    mass: 16,
    effect: 'debris_wood',
    loose: (p) => p.y > 0.4 ? 'cloth' : null,
  ),
  'dgPallet': Smash(
    const [SmashCell('board', [])],
    thick: 0.02,
    mass: 40,
    effect: 'debris_wood',
    whole: true,
    loose: (p) => p.y > 0.12 ? 'carton' : 'board',
  ),
  'vgBarrel': Smash(
    _roundCells(6, y1: 0.86, side: 'stave'),
    thick: 0.025,
    mass: 25,
    effect: 'debris_wood',
  ),
  'tkBarrel': Smash(
    _roundCells(
      4,
      y0: 0.012,
      y1: 0.868,
      cuts: const [0.44],
      jag: 0.3,
      side: 'sheet',
    ),
    thick: 0.012,
    mass: 20,
    effect: 'debris_metal',
  ),
  'hlUrn': Smash(
    _roundCells(3, y0: 0.07, cuts: const [0.36, 0.64], jag: 0.35, base: 'foot'),
    thick: 0.02,
    mass: 9,
    effect: 'debris_plastic',
    tinted: true,
  ),
  'sdGlass': Smash(
    _roundCells(4, y0: 0.012, y1: 0.17, jag: 0.35, lid: 'neck'),
    thick: 0.003,
    mass: 0.35,
    effect: 'debris_glass',
    spills: const {'sd_fizz'},
  ),
  'tvBottles': Smash(
    _apart(
      const [
        (-0.12, -0.08),
        (-0.02, -0.14),
        (-0.13, 0.06),
        (0, 0),
        (0.13, 0.09),
      ],
      (i, within) => i == 4
          ? [SmashCell('packet', within)]
          : _roundCells(
              2,
              cx: const [-0.12, -0.02, -0.13, 0.0][i],
              cz: const [-0.08, -0.14, 0.06, 0.0][i],
              y1: const [0.3, 0.26, 0.24, 0.28][i] * 0.62,
              jag: 0.4,
              turn: i * 0.3,
              lid: 'neck',
              within: within,
            ),
    ),
    thick: 0.004,
    mass: 2.4,
    effect: 'debris_glass',
  ),
  // (Its base stays: only what is gone in `broken` comes off.)
  'lbPowerCore': Smash(
    [
      for (var i = 0; i < 4; i++)
        SmashCell('plate', [
          (-_y, -1.039),
          for (final a in [i * math.pi / 2, (i + 1) * math.pi / 2])
            (
              Vector3(math.cos(a), 0, -math.sin(a)) *
                  (a == i * math.pi / 2 ? -1.0 : 1.0),
              0,
            ),
        ]),
      for (final c in _roundCells(4, cuts: const [0.66], jag: 0.35))
        SmashCell(c.what, [...c.sides, (_y, 1.039)]),
    ],
    thick: 0.02,
    mass: 60,
    effect: 'debris_metal',
    glass: 0xFF2C7C5C,
    // (Its coils and its cage's hoop fly off whole, as do the bars.)
    loose: (p) => p.x.abs() + p.z.abs() > 0.4
        ? 'bar'
        : [0.47, 0.66, 0.85].any((y) => (p.y - y).abs() < 0.004)
        ? 'ring'
        : null,
  ),
  'tkChevronR': _chevron,
  'tkChevronL': _chevron,
};

/// One piece of a thing: [what] it is, its parts (their origin the
/// piece's middle), where that sits in the thing's space ([at]) and its
/// share of the thing's [mass].
class SmashPiece {
  SmashPiece(this.what, this.parts, this.at, this.mass);
  final String what;
  final List<ShapePart> parts;
  final Vector3 at;
  final double mass;

  int get triangles => parts.fold(0, (n, p) => n + p.mesh.triangleCount);
}

/// A corner: where it is in the thing's space, its normal, its place on
/// the texture, and the way in to the back of the wall there.
class _V {
  _V(this.p, this.n, this.u, this.v, this.inward, this.c);
  final Vector3 p, n, inward;
  final double u, v;
  final int c;

  _V to(_V o, double t) => _V(
    p + (o.p - p) * t,
    (n + (o.n - n) * t)..normalize(),
    u + (o.u - u) * t,
    v + (o.v - v) * t,
    inward + (o.inward - inward) * t,
    c,
  );
}

typedef _Tri = (int part, List<_V> v);

(int, int, int) _spot(Vector3 p) =>
    ((p.x * 5000).round(), (p.y * 5000).round(), (p.z * 5000).round());

double _areaOf(List<_V> t) =>
    (t[1].p - t[0].p).cross(t[2].p - t[0].p).length / 2;

/// [v] (a convex shape) with what is outside [s] cut off.
List<_V> _clip(List<_V> v, SmashSide s) {
  double off(_V a) => s.$1.dot(a.p) - s.$2;
  final out = <_V>[];
  for (var i = 0; i < v.length; i++) {
    final a = v[i], b = v[(i + 1) % v.length];
    final da = off(a), db = off(b);
    if (da <= 1e-7) out.add(a);
    if ((da < -1e-7 && db > 1e-7) || (da > 1e-7 && db < -1e-7)) {
      out.add(a.to(b, da / (da - db)));
    }
  }
  return out;
}

/// The pieces the thing of [parts] (its shape, coloured, in the look it
/// shows) comes apart into by [smash].
List<SmashPiece> smashInto(List<ShapePart> parts, Smash smash) {
  // Its triangles where they stand.
  final tris = <_Tri>[];
  final faces = <(int, int, int), List<Vector3>>{};
  final raw = <(int, List<(Vector3, Vector3, double, double, int)>)>[];
  for (final (i, p) in parts.indexed) {
    if (smash.spills.contains(p.tex)) continue;
    final m = p.mesh;
    for (var t = 0; t < m.indices.length; t += 3) {
      final vs = [
        for (var k = 0; k < 3; k++)
          () {
            final j = m.indices[t + k];
            return (
              p.transform.transformed3(
                Vector3(
                  m.positions[j * 3],
                  m.positions[j * 3 + 1],
                  m.positions[j * 3 + 2],
                ),
              ),
              p.transform.rotated3(
                Vector3(
                  m.normals[j * 3],
                  m.normals[j * 3 + 1],
                  m.normals[j * 3 + 2],
                ),
              )..normalize(),
              m.uvs[j * 2],
              m.uvs[j * 2 + 1],
              m.colors?[j] ?? 0xFFFFFFFF,
            );
          }(),
      ];
      final n = (vs[1].$1 - vs[0].$1).cross(vs[2].$1 - vs[0].$1);
      if (n.length < 1e-10) continue;
      n.normalize();
      for (final v in vs) {
        final l = faces[_spot(v.$1)] ??= [];
        if (l.every((o) => o.dot(n) < 0.999)) l.add(n);
      }
      raw.add((i, vs));
    }
  }
  // (In from every face that meets there: a box's corner in from all
  // three of its sides, a round wall straight in.)
  final inward = {
    for (final MapEntry(:key, value: ns) in faces.entries)
      key: () {
        final a = ns.fold(Vector3.zero(), (s, n) => s + n);
        if (a.length < 1e-6) return Vector3.zero();
        a.normalize();
        final least = ns.map((n) => n.dot(a)).reduce(math.min);
        return a * (-smash.thick / math.max(least, 0.5));
      }(),
  };
  for (final (i, vs) in raw) {
    tris.add((
      i,
      [for (final (p, n, u, v, c) in vs) _V(p, n, u, v, inward[_spot(p)]!, c)],
    ));
  }
  // The separate things it is built of: triangles joined at their corners.
  final up = List.generate(tris.length, (i) => i);
  int root(int i) {
    while (up[i] != i) {
      i = up[i] = up[up[i]];
    }
    return i;
  }

  // (A block or a bar shut on every side is a thing of its own, however
  // it meets the next; a skin in several colours is one.)
  final byPart = <int, List<_Tri>>{};
  for (final t in tris) {
    (byPart[t.$1] ??= []).add(t);
  }
  final block = {
    for (final MapEntry(key: i, value: ts) in byPart.entries)
      if (_shut(_edges(ts))) i,
  };
  final first = <Object, int>{};
  for (final (i, (part, v)) in tris.indexed) {
    for (final c in v) {
      final k = (_spot(c.p), block.contains(part) ? part : -1);
      if (first[k] case final j?) {
        up[root(i)] = root(j);
      } else {
        first[k] = i;
      }
    }
  }
  final things = <int, List<_Tri>>{};
  for (final (i, t) in tris.indexed) {
    (things[root(i)] ??= []).add(t);
  }
  final total = tris.fold(0.0, (s, t) => s + _areaOf(t.$2));

  // Each into its cell: a small whole part with the cell its middle is
  // in, or loose; the rest cut, its walls given a back.
  final skin = <int, List<_Tri>>{}, plain = <int, List<_Tri>>{};
  final alone = <(String, List<_Tri>)>[];
  for (final thing in things.values) {
    final area = thing.fold(0.0, (s, t) => s + _areaOf(t.$2));
    final shut = _shut(_edges(thing));
    var lo = thing.first.$2.first.p.clone(), hi = lo.clone();
    for (final (_, v) in thing) {
      for (final c in v) {
        lo = Vector3(
          math.min(lo.x, c.p.x),
          math.min(lo.y, c.p.y),
          math.min(lo.z, c.p.z),
        );
        hi = Vector3(
          math.max(hi.x, c.p.x),
          math.max(hi.y, c.p.y),
          math.max(hi.z, c.p.z),
        );
      }
    }
    final middle = (lo + hi) * 0.5;
    if (smash.loose?.call(middle) case final what?) {
      // (A cloth has two sides.)
      alone.add((
        what,
        shut || area < total * 0.04 ? thing : [...thing, ..._backed(thing)],
      ));
      continue;
    }
    if (smash.whole ||
        (shut ? area < total * smash.small : area < total * 0.04)) {
      var best = 0, least = double.infinity;
      for (final (i, c) in smash.cells.indexed) {
        final o = c.outside(middle);
        if (o < least) (best, least) = (i, o);
      }
      if (smash.cells[best].what != null) (plain[best] ??= []).addAll(thing);
      continue;
    }
    final wall = area >= total * 0.08;
    for (final (i, c) in smash.cells.indexed) {
      if (c.what == null) continue;
      for (final (part, v) in thing) {
        var shape = v;
        for (final s in c.sides) {
          shape = _clip(shape, s);
          if (shape.length < 3) break;
        }
        // (What a cell of nothing takes is no other cell's.)
        if (shape.length < 3) continue;
        final mid =
            shape.fold(Vector3.zero(), (s, v) => s + v.p) /
            shape.length.toDouble();
        if (smash.cells
            .take(i)
            .any((o) => o.what == null && o.outside(mid) < 0)) {
          continue;
        }
        for (var k = 1; k + 1 < shape.length; k++) {
          final t = [shape[0], shape[k], shape[k + 1]];
          if (_areaOf(t) < 1e-8) continue;
          ((wall ? skin : plain)[i] ??= []).add((part, t));
        }
      }
    }
  }
  final made = <(String, List<_Tri>, double)>[
    for (final (i, c) in smash.cells.indexed)
      if (c.what case final what?)
        if (skin[i] != null || plain[i] != null)
          () {
            final outside = [...?skin[i], ...?plain[i]];
            final area = outside.fold(0.0, (s, t) => s + _areaOf(t.$2));
            return (what, [...outside, ..._backed(skin[i] ?? const [])], area);
          }(),
    for (final (what, t) in alone)
      (what, t, t.fold(0.0, (s, t) => s + _areaOf(t.$2))),
  ];
  final all = made.fold(0.0, (s, m) => s + m.$3);
  return [
    for (final (what, ts, area) in made)
      () {
        var lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
        for (final (_, v) in ts) {
          for (final c in v) {
            lo = Vector3(
              math.min(lo.x, c.p.x),
              math.min(lo.y, c.p.y),
              math.min(lo.z, c.p.z),
            );
            hi = Vector3(
              math.max(hi.x, c.p.x),
              math.max(hi.y, c.p.y),
              math.max(hi.z, c.p.z),
            );
          }
        }
        final at = (lo + hi) * 0.5;
        return SmashPiece(
          what,
          _partsOf(parts, ts, at),
          at,
          smash.mass * area / all,
        );
      }(),
  ];
}

/// Whether a surface of [edges] has no open edge.
bool _shut(Map<((int, int, int), (int, int, int)), Object> edges) =>
    edges.keys.every((e) => edges.containsKey((e.$2, e.$1)));

/// Each edge of [ts], the way its triangle goes round it.
Map<((int, int, int), (int, int, int)), (int, _V, _V)> _edges(List<_Tri> ts) =>
    {
      for (final (i, (_, v)) in ts.indexed)
        for (var k = 0; k < 3; k++)
          (_spot(v[k].p), _spot(v[(k + 1) % 3].p)): (i, v[k], v[(k + 1) % 3]),
    };

/// The back of the wall [ts] is the front of, and its broken edges.
List<_Tri> _backed(List<_Tri> ts) {
  _V back(_V a) => _V(a.p + a.inward, -a.n, a.u, a.v, Vector3.zero(), a.c);
  final edges = _edges(ts);
  return [
    for (final (part, v) in ts) (part, [back(v[0]), back(v[2]), back(v[1])]),
    for (final MapEntry(key: (a, b), value: (i, va, vb)) in edges.entries)
      if (a != b && !edges.containsKey((b, a)))
        ...() {
          final a2 = back(va), b2 = back(vb);
          final n = (a2.p - va.p).cross(b2.p - va.p);
          if (n.length < 1e-10) return const <_Tri>[];
          n.normalize();
          // (Along the texture by the wall's thickness, so its grain is
          // not smeared into a line.)
          _V at(_V o, double in_) => _V(
            o.p,
            n,
            o.u + in_ * 0.02,
            o.v + in_ * 0.02,
            Vector3.zero(),
            o.c,
          );
          return [
            (ts[i].$1, [at(va, 0), at(a2, 1), at(b2, 1)]),
            (ts[i].$1, [at(va, 0), at(b2, 1), at(vb, 0)]),
          ];
        }(),
  ];
}

/// [ts] as parts like those of [from] they were cut from, about [at].
/// (Each in its own part's space, so its texture lies as it did.)
List<ShapePart> _partsOf(List<ShapePart> from, List<_Tri> ts, Vector3 at) {
  final by = <int, List<List<_V>>>{};
  for (final (part, v) in ts) {
    (by[part] ??= []).add(v);
  }
  return [
    for (final MapEntry(key: i, value: tris) in by.entries)
      () {
        final p = from[i];
        final home = Matrix4.inverted(p.transform);
        final pos = <double>[], nor = <double>[], uv = <double>[];
        final col = <int>[], idx = <int>[];
        final seen = <Object, int>{};
        for (final v in tris) {
          for (final c in v) {
            final key = (
              _spot(c.p),
              (c.n.x * 50).round(),
              (c.n.y * 50).round(),
              (c.n.z * 50).round(),
              (c.u * 4096).round(),
              (c.v * 4096).round(),
              c.c,
            );
            idx.add(
              seen[key] ??= () {
                final q = home.transformed3(c.p);
                final n = home.rotated3(c.n)..normalize();
                pos.addAll([q.x, q.y, q.z]);
                nor.addAll([n.x, n.y, n.z]);
                uv.addAll([c.u, c.v]);
                col.add(c.c);
                return col.length - 1;
              }(),
            );
          }
        }
        return ShapePart(
          p.group == 'clear' ? 'clear' : 'body',
          Mesh(
            positions: Float32List.fromList(pos),
            normals: Float32List.fromList(nor),
            uvs: Float32List.fromList(uv),
            indices: Uint32List.fromList(idx),
            colors: p.mesh.colors == null ? null : Uint32List.fromList(col),
          ),
          p.colour,
          Matrix4.translation(-at) * p.transform,
          tex: p.tex,
          altTex: p.altTex,
          lookTex: p.lookTex,
          map: p.map,
        );
      }(),
  ];
}
