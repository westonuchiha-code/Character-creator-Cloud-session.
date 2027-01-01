/// Builds the junkyard ape: a dark frame on its skeleton, plated in
/// single car parts (the Car Creator's own doors, bonnets, bumpers,
/// wings, quarter panels, lamps and wheels, in three paints), with a
/// ridge of cones down its spine. Every plate and loose piece is a piece
/// of its own on a joint of its own, so a move can let it go: its death
/// drops each one to the ground.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart'
    show CarDesign, CarKit, CarModel, buildCarModel;
import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../model.dart';
import 'moves.dart';
import 'rig.dart';

// ------------------------------------------------------------ geometry

/// Flat faces, each with its own corners, in some space.
class _Geo {
  final p = <double>[], n = <double>[], uv = <double>[];
  final idx = <int>[];

  /// A flat face through [pts], facing away from [inside], all of it at
  /// [at] on the page.
  void face(List<Vector3> pts, Vector3 inside, (double, double) at) {
    final nn = Vector3.zero(), mid = Vector3.zero();
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      nn.x += (a.y - b.y) * (a.z + b.z);
      nn.y += (a.z - b.z) * (a.x + b.x);
      nn.z += (a.x - b.x) * (a.y + b.y);
      mid.add(a);
    }
    if (nn.length < 1e-12) return;
    nn.normalize();
    mid.scale(1 / pts.length);
    var order = [for (var i = 0; i < pts.length; i++) i];
    if (nn.dot(mid - inside) < 0) {
      nn.negate();
      order = order.reversed.toList();
    }
    final first = p.length ~/ 3;
    for (final i in order) {
      p.addAll([pts[i].x, pts[i].y, pts[i].z]);
      n.addAll([nn.x, nn.y, nn.z]);
      uv.addAll([at.$1, at.$2]);
    }
    for (var k = 1; k + 1 < pts.length; k++) {
      idx.addAll([first, first + k, first + k + 1]);
    }
  }

  bool get isEmpty => idx.isEmpty;

  /// This with the strip from [y0] to [y1] taken out and what is above
  /// it moved down to close the gap: shorter, nothing squashed.
  _Geo without(double y0, double y1) {
    final out = _Geo();
    List<double> corner(int i) => [
      ...p.sublist(i * 3, i * 3 + 3),
      ...n.sublist(i * 3, i * 3 + 3),
      ...uv.sublist(i * 2, i * 2 + 2),
    ];
    // (What is left of face [f] on one side of [y], in its own order.)
    List<List<double>> side(List<List<double>> f, double y, bool above) {
      bool keeps(List<double> c) => above ? c[1] >= y : c[1] <= y;
      final kept = <List<double>>[];
      for (var i = 0; i < f.length; i++) {
        final a = f[i], b = f[(i + 1) % f.length];
        if (keeps(a)) kept.add(a);
        if (keeps(a) != keeps(b) && a[1] != y && b[1] != y) {
          final k = (y - a[1]) / (b[1] - a[1]);
          kept.add([for (var j = 0; j < 8; j++) a[j] + (b[j] - a[j]) * k]);
        }
      }
      return kept;
    }

    void add(List<List<double>> f, double down) {
      if (f.length < 3) return;
      final first = out.p.length ~/ 3;
      for (final c in f) {
        out.p.addAll([c[0], c[1] - down, c[2]]);
        out.n.addAll(c.sublist(3, 6));
        out.uv.addAll(c.sublist(6));
      }
      for (var k = 1; k + 1 < f.length; k++) {
        out.idx.addAll([first, first + k, first + k + 1]);
      }
    }

    for (var t = 0; t < idx.length; t += 3) {
      final f = [for (var k = 0; k < 3; k++) corner(idx[t + k])];
      add(side(f, y0, false), 0);
      add(side(f, y1, true), y1 - y0);
    }
    return out;
  }

  /// Its box: (min, max).
  (Vector3, Vector3) get box {
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (var i = 0; i + 2 < p.length; i += 3) {
      final v = Vector3(p[i], p[i + 1], p[i + 2]);
      Vector3.min(lo, v, lo);
      Vector3.max(hi, v, hi);
    }
    return (lo, hi);
  }
}

/// A place and a turn for a shape: its own x, y and z turned to [ex],
/// [ey] and [ez], [s] times its size, at [pos].
class _At {
  _At(this.pos, this.ex, this.ey, this.ez, [this.s = 1]);
  _At.plain()
    : pos = Vector3.zero(),
      ex = Vector3(1, 0, 0),
      ey = Vector3(0, 1, 0),
      ez = Vector3(0, 0, 1),
      s = 1;
  final Vector3 pos, ex, ey, ez;
  final double s;

  Vector3 dir(Vector3 v) => ex * v.x + ey * v.y + ez * v.z;
  Vector3 point(Vector3 v) => pos + dir(v) * s;

  /// [child] (given in this one's own space) in the space this is in.
  _At then(_At child) => _At(
    point(child.pos),
    dir(child.ex),
    dir(child.ey),
    dir(child.ez),
    s * child.s,
  );
}

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);

Vector3 _square(Vector3 v, Vector3 to) => (v - to * v.dot(to))..normalize();

/// A door (or a part made like one) at [pos], its outside facing [z],
/// its top as near [y] as that allows.
_At _zy(Vector3 pos, Vector3 z, Vector3 y, [double s = 1.5]) {
  final ez = z.normalized(), ey = _square(y, ez);
  return _At(pos, ey.cross(ez), ey, ez, s);
}

/// A bonnet (or a part made like one) at [pos], its top facing [y], its
/// front edge as near [x] as that allows.
_At _yx(Vector3 pos, Vector3 y, Vector3 x, [double s = 1.5]) {
  final ey = y.normalized(), ex = _square(x, ey);
  return _At(pos, ex, ey, ex.cross(ey), s);
}

/// A bumper (or a part made like one) at [pos], facing [x], its top as
/// near [y] as that allows.
_At _xy(Vector3 pos, Vector3 x, Vector3 y, [double s = 1.5]) {
  final ex = x.normalized(), ey = _square(y, ex);
  return _At(pos, ex, ey, ex.cross(ey), s);
}

/// A door facing [z], its long way [x].
_At _zx(Vector3 pos, Vector3 z, Vector3 x, [double s = 1.5]) =>
    _zy(pos, z, z.cross(x), s);

/// Something made facing +z with its top +y, at [pos], facing [f], its
/// top as near [u] as that allows.
_At _facing(Vector3 pos, Vector3 f, Vector3 u, [double s = 1]) {
  final ez = f.normalized(), ey = _square(u, ez);
  return _At(pos, ey.cross(ez), ey, ez, s);
}

// --------------------------------------------------------------- paint

/// The swatches of the page's own corner (the car pages fill the other
/// three): the frame, rubber, chrome, a wheel's steel, the wrist bands,
/// a cone's orange and white, glass.
enum _Sw { frame, rubber, chrome, steel, band, cone, coneBand, glass, glow }

const _swatchColors = <_Sw, int>{
  _Sw.frame: 0xFF26282C,
  _Sw.rubber: 0xFF1B1B1E,
  _Sw.chrome: 0xFFC9CED6,
  _Sw.steel: 0xFF7E848C,
  _Sw.cone: 0xFFE8752A,
  _Sw.coneBand: 0xFFF2F0E8,
  _Sw.glass: 0xFF9FB8C8,
  _Sw.glow: 0xFFFF9A1F,
};

(double, double) _sw(_Sw s) =>
    (0.5 + (s.index % 4 + 0.5) / 8, 0.5 + (s.index ~/ 4 + 0.5) / 8);

// -------------------------------------------------------- simple shapes

/// A faceted shape lofted through [rings] (each a middle, a half width
/// and a half height), closed at both ends: the frame.
_Geo _loft(List<(Vector3, double, double)> rings, {double chamfer = 0.32}) {
  final g = _Geo(), at = _sw(_Sw.frame);
  final hint = Vector3(1, 0, 0);
  final pts = <List<Vector3>>[];
  for (var i = 0; i < rings.length; i++) {
    final a = rings[math.max(0, i - 1)].$1;
    final c = rings[math.min(rings.length - 1, i + 1)].$1;
    final t = (c - a)..normalize();
    final right = _square(hint, t), up = t.cross(right);
    final (mid, w, h) = rings[i];
    final k = 1 - chamfer;
    pts.add([
      for (final (x, y) in [
        (w, -h * k),
        (w, h * k),
        (w * k, h),
        (-w * k, h),
        (-w, h * k),
        (-w, -h * k),
        (-w * k, -h),
        (w * k, -h),
      ])
        mid + right * x + up * y,
    ]);
  }
  for (var i = 0; i + 1 < rings.length; i++) {
    final inside = (rings[i].$1 + rings[i + 1].$1) / 2.0;
    for (var j = 0; j < 8; j++) {
      final k = (j + 1) % 8;
      g.face([pts[i][j], pts[i][k], pts[i + 1][k], pts[i + 1][j]], inside, at);
    }
  }
  g.face(pts.first, rings[1].$1, at);
  g.face(pts.last, rings[rings.length - 2].$1, at);
  return g;
}

/// A rod from [a] to [b].
_Geo _bar(Vector3 a, Vector3 b, double r, _Sw sw) {
  final g = _Geo(), at = _sw(sw);
  final t = (b - a)..normalize();
  final u = _square(t.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0), t);
  final w = t.cross(u);
  final mid = (a + b) / 2.0;
  Vector3 rim(Vector3 c, int i) {
    final ang = i * math.pi / 3;
    return c + (u * math.cos(ang) + w * math.sin(ang)) * r;
  }

  for (var i = 0; i < 6; i++) {
    g.face([rim(a, i), rim(a, i + 1), rim(b, i + 1), rim(b, i)], mid, at);
  }
  g.face([for (var i = 0; i < 6; i++) rim(a, i)], mid, at);
  g.face([for (var i = 0; i < 6; i++) rim(b, i)], mid, at);
  return g;
}

/// A big tyre on its rim, its middle at the origin, its axle along x.
_Geo _tyre(double r, double w) {
  final g = _Geo();
  const k = 12;
  Vector3 at(double x, double rr, int i) {
    final a = i * math.pi * 2 / k;
    return Vector3(x, math.cos(a) * rr, math.sin(a) * rr);
  }

  final o = Vector3.zero();
  for (var i = 0; i < k; i++) {
    g.face(
      [
        at(-w / 2, r, i),
        at(-w / 2, r, i + 1),
        at(w / 2, r, i + 1),
        at(w / 2, r, i),
      ],
      o,
      _sw(_Sw.rubber),
    );
    for (final x in [-w / 2, w / 2]) {
      g.face(
        [
          at(x, r, i),
          at(x, r, i + 1),
          at(x, r * 0.58, i + 1),
          at(x, r * 0.58, i),
        ],
        o,
        _sw(_Sw.rubber),
      );
    }
  }
  for (final x in [-w / 2 - 0.02, w / 2 + 0.02]) {
    g.face(
      [for (var i = 0; i < k; i++) at(x, r * 0.58, i)],
      o,
      _sw(_Sw.chrome),
    );
  }
  return g;
}

/// A traffic cone standing on the origin, [h] tall.
_Geo _cone(double h) {
  final g = _Geo();
  const k = 8, foot = 0.2, r0 = 0.15, r1 = 0.035;
  final mid = Vector3(0, h / 2, 0);
  final c = _sw(_Sw.cone), band = _sw(_Sw.coneBand);
  g.face(
    [
      _v(-foot, 0, -foot),
      _v(foot, 0, -foot),
      _v(foot, 0, foot),
      _v(-foot, 0, foot),
    ],
    mid,
    c,
  );
  g.face(
    [
      _v(-foot, 0.04, -foot),
      _v(foot, 0.04, -foot),
      _v(foot, 0.04, foot),
      _v(-foot, 0.04, foot),
    ],
    Vector3(0, -1, 0),
    c,
  );
  Vector3 at(double f, int i) {
    final a = i * math.pi * 2 / k, r = r0 + (r1 - r0) * f;
    return Vector3(math.cos(a) * r, 0.04 + (h - 0.04) * f, math.sin(a) * r);
  }

  const cuts = [0.0, 0.3, 0.45, 0.6, 0.75, 1.0];
  for (var b = 0; b + 1 < cuts.length; b++) {
    for (var i = 0; i < k; i++) {
      g.face(
        [
          at(cuts[b], i),
          at(cuts[b], i + 1),
          at(cuts[b + 1], i + 1),
          at(cuts[b + 1], i),
        ],
        mid,
        b.isOdd ? band : c,
      );
    }
  }
  g.face([for (var i = 0; i < k; i++) at(1, i)], mid, c);
  return g;
}

// ------------------------------------------------------------ car parts

/// What each kind of part is made of: the car pieces whose names start
/// so. As it lies on the car (its nose +x, its roof +y, its right side
/// +z): a right door's outside faces +z, a bonnet's top +y, a front
/// bumper +x, a wheel's axle runs along z.
const _kinds = <String, List<String>>{
  'door': ['door.right', 'glass.door.right'],
  'doorShort': ['door.right', 'glass.door.right'],
  'bonnet': ['bonnet'],
  'wing': ['wing.right'],
  'wingL': ['wing.left'],
  'quarter': ['quarter.right'],
  'bumper': ['bumper.front'],
  'bumperR': ['bumper.rear'],
  'face': ['panel.front', 'grille', 'light.head', 'lens.head'],
  'wheel': ['wheel.front.right'],
};

/// A part cut shorter: the strip (heights on the car) taken out of it.
/// A forearm's door loses plain panel between its sill and its handle.
const _cutCm = int.fromEnvironment('CUT', defaultValue: 0);
const _cuts = <String, (double, double)>{
  if (_cutCm > 0) 'doorShort': (0.66 - _cutCm / 100, 0.66),
};

bool _isOf(String name, List<String> prefixes) =>
    prefixes.any((p) => name == p || name.startsWith('$p.'));

/// The parts bin: three cars (one a paint), their pages side by side on
/// the monster's page.
class _Bin {
  _Bin(List<int> paints, String wear)
    : cars = [
        for (final c in paints)
          buildCarModel(
            CarKit.repair(
              CarDesign(
                name: 'parts',
                parts: {'body': 'hotHatch', 'wear': wear},
                colors: {'paint': c},
              ),
            ),
          ),
      ];
  final List<CarModel> cars;
  final _made = <String, (_Geo, _Geo)>{};

  int get carPage => cars.first.pageSize;

  /// Part [kind] in paint [paint] (0 to 2), its middle at the origin:
  /// what is solid, and what is glass.
  (_Geo, _Geo) part(String kind, int paint) => _made['$kind $paint'] ??= () {
    final names = _kinds[kind]!;
    final solid = _Geo(), glass = _Geo();
    final qx = paint % 2, qy = paint ~/ 2;
    for (final c in cars[paint].pieces) {
      if (!_isOf(c.name, names) || c.stage != 0) continue;
      final clear = c.glass || c.tint != null || c.plastic;
      final g = clear ? glass : solid;
      final m = c.mesh, first = g.p.length ~/ 3;
      for (var i = 0; i * 3 + 2 < m.positions.length; i++) {
        g.p.addAll([
          m.positions[i * 3] + c.position.x,
          m.positions[i * 3 + 1] + c.position.y,
          m.positions[i * 3 + 2] + c.position.z,
        ]);
        g.n.addAll([
          m.normals[i * 3],
          m.normals[i * 3 + 1],
          m.normals[i * 3 + 2],
        ]);
        if (clear) {
          final (u, v) = _sw(_Sw.glass);
          g.uv.addAll([u, v]);
        } else {
          g.uv.addAll([(m.uvs[i * 2] + qx) / 2, (m.uvs[i * 2 + 1] + qy) / 2]);
        }
      }
      for (final i in m.indices) {
        g.idx.add(first + i);
      }
    }
    if (solid.isEmpty) throw StateError('No car part "$kind"');
    final (lo, hi) = solid.box;
    final mid = (lo + hi) / 2.0;
    for (final g in [solid, glass]) {
      for (var i = 0; i + 2 < g.p.length; i += 3) {
        g.p[i] -= mid.x;
        g.p[i + 1] -= mid.y;
        g.p[i + 2] -= mid.z;
      }
    }
    if (_cuts[kind] case (final y0, final y1)?) {
      return (
        solid.without(y0 - mid.y, y1 - mid.y),
        glass.without(y0 - mid.y, y1 - mid.y),
      );
    }
    return (solid, glass);
  }();
}

// --------------------------------------------------------------- layout

/// One thing on the monster: [geo] (and [glass]) placed by [at], on body
/// joint [joint]. A [loose] one gets a joint of its own.
class _Item {
  _Item(
    this.name,
    this.joint,
    this.geo,
    this.at, {
    this.glass,
    this.loose = true,
    this.bright = false,
    this.share,
    this.slide,
  });
  final String name, joint;
  final _Geo geo;
  final _Geo? glass;
  final _At at;
  final bool loose;

  /// Glowing: drawn at full brightness whichever way it faces.
  final bool bright;

  /// A plate by a joint: the other body joint it also goes with, and by
  /// how much (0 to 1), so that it takes part of the bend and does not
  /// dig into what is on the far side.
  final (String, double)? share;

  /// A plate by the elbow or wrist: the way it slides along the arm, and
  /// how far (metres a radian) as the elbow folds and as the wrist bends.
  final (Vector3, double, double)? slide;
}

const _spine = [
  (2.3, -1.9, 1.0, 0.8),
  (3.3, -1.5, 1.45, 1.15),
  (4.6, -0.5, 2.0, 1.45),
  (5.6, 0.6, 2.4, 1.35),
  (5.9, 1.6, 1.4, 0.85),
];

/// Everything it is made of, where it stands at rest.
List<_Item> _layout(_Bin bin, String Function(String slot) opt) {
  final out = <_Item>[];
  const yellow = 0, teal = 1, cream = 2;
  void part(
    String name,
    String joint,
    String kind,
    int paint,
    _At at, {
    (String, double)? share,
    (Vector3, double, double)? slide,
  }) {
    final (solid, glass) = bin.part(kind, paint);
    out.add(
      _Item(
        name,
        joint,
        solid,
        at,
        glass: glass.isEmpty ? null : glass,
        share: share,
        slide: slide,
      ),
    );
  }

  void frame(String name, String joint, _Geo g) =>
      out.add(_Item(name, joint, g, _At.plain(), loose: false));
  void loose(
    String name,
    String joint,
    _Geo g,
    _At at, {
    (String, double)? share,
  }) => out.add(_Item(name, joint, g, at, share: share));
  _At upright(Vector3 pos, [double s = 1]) =>
      _At(pos, Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), s);

  final t = _v(0, 0.75, 0.66), nf = _v(0, -0.66, 0.75);
  final rings = [for (final (y, z, w, h) in _spine) (_v(0, y, z), w, h)];
  frame('frame_body', 'body', _loft(rings.sublist(0, 3), chamfer: 0.5));
  frame('frame_chest', 'chest', _loft(rings.sublist(2), chamfer: 0.5));

  // Down the back, laid on the frame's own faces so that no plate cuts
  // another: a bonnet on the top face and one on each shoulder face, row
  // over row, a spike on every top plate; on the side faces a quarter
  // panel low and a door high.
  for (final (i, u) in [0.3, 0.95, 1.55, 2.15, 2.75].indexed) {
    final joint = i < 3 ? 'body' : 'chest';
    final k = u.floor(), f = u - k;
    final (y0, z0, w0, h0) = _spine[k];
    final (y1, z1, w1, h1) = _spine[k + 1];
    final mid = _v(0, y0 + (y1 - y0) * f, z0 + (z1 - z0) * f);
    final w = w0 + (w1 - w0) * f, h = h0 + (h1 - h0) * f;
    final (ya, za, _, _) = _spine[math.max(0, (u - 0.5).floor())];
    final (yb, zb, _, _) = _spine[math.min(4, (u + 0.5).floor() + 1)];
    final tg = _v(0, yb - ya, zb - za)..normalize();
    final up = tg.cross(_v(1, 0, 0));
    const c = 0.5;
    // (The rows either side of the waist take part of each other's bend.)
    final waist = i == 2
        ? ('chest', 0.35)
        : i == 3
        ? ('body', 0.35)
        : null;
    part(
      'back_top_$i',
      joint,
      'bonnet',
      teal,
      _yx(mid + up * (h + 0.05), up + tg * 0.14, tg, 2 * w * c * 0.9 / 1.24),
      share: waist,
    );
    final face = (1 - c) * math.sqrt(w * w + h * h);
    for (final sx in [1.0, -1.0]) {
      final s = sx > 0 ? 'L' : 'R';
      final n = (_v(sx * h, 0, 0) + up * w)..normalize();
      final down = _v(sx * w, 0, 0) - up * h;
      final at =
          mid +
          _v(sx * w * (1 + c) / 2, 0, 0) +
          up * (h * (1 + c) / 2) +
          n * 0.05;
      part(
        'back_side_${s}_$i',
        joint,
        'bonnet',
        cream,
        _yx(at, n + tg * 0.14, down, face * 0.9 / 0.67),
        share: waist,
      );
      if (i == 1 || i == 3) {
        part(
          'flank_${s}_$i',
          joint,
          i == 1 ? 'quarter' : 'door',
          i == 1 ? cream : teal,
          _zy(
            mid + _v(sx * (w + 0.06), 0, 0),
            _v(sx, 0, 0),
            up,
            i == 1 ? 1.15 : 2 * h * c * 0.88 / 1.08,
          ),
          share: waist == null ? null : (waist.$1, 0.5),
        );
      }
    }
    final size = 0.95 + i * 0.17;
    final lean = (up - tg * 0.3).normalized();
    switch (opt('spine')) {
      case 'cones' || 'tall':
        loose(
          'spike_$i',
          joint,
          _cone(0.7 * (opt('spine') == 'tall' ? 3.1 : 2.1)),
          _facing(mid + up * (h + 0.1), tg, up - tg * 0.3, size),
          share: waist,
        );
      case 'pipes':
        // (Cut-off exhausts, their tips burnt dark.)
        final foot = mid + up * (h + 0.05), len = 1.15 * size;
        loose(
          'spike_$i',
          joint,
          _bar(foot, foot + lean * len, 0.13 * size, _Sw.chrome),
          _At.plain(),
          share: waist,
        );
        loose(
          'spike_tip_$i',
          joint,
          _bar(
            foot + lean * (len - 0.06),
            foot + lean * (len + 0.22 * size),
            0.17 * size,
            _Sw.frame,
          ),
          _At.plain(),
          share: waist,
        );
    }
  }
  part(
    'rump',
    'body',
    'bumperR',
    yellow,
    _xy(_v(0, 1.75, -2.5), _v(0, -0.5, -1), _v(0, 1, -0.5), 1.5),
  );
  // The belly: bumpers for ribs.
  for (final (i, (y, z)) in [
    (3.95, 1.02),
    (3.4, 0.48),
    (2.85, -0.12),
    (2.4, -0.5),
  ].indexed) {
    part(
      'rib_$i',
      i < 2 ? 'chest' : 'body',
      i.isEven ? 'bumper' : 'bumperR',
      cream,
      _xy(_v(0, y, z), nf, t, 1.6 - i * 0.12),
      share: i == 0
          ? ('body', 0.35)
          : i == 1
          ? ('body', 0.7)
          : null,
    );
  }
  // Its heart, under the chest plates (its second phase bares it): a
  // furnace block bolted to the frame, its grate glowing.
  final heart = _facing(_v(0, 4.95, 1.5), _v(0, -0.25, 0.97), _v(0, 1, 0.25));
  final block = _Geo(), grate = _Geo();
  void box(_Geo g, Vector3 lo, Vector3 hi, _Sw sw) {
    final mid = (lo + hi) / 2.0;
    Vector3 c(int i) => _v(
      i & 1 == 0 ? lo.x : hi.x,
      i & 2 == 0 ? lo.y : hi.y,
      i & 4 == 0 ? lo.z : hi.z,
    );
    for (final f in const [
      [0, 1, 3, 2],
      [4, 5, 7, 6],
      [0, 1, 5, 4],
      [2, 3, 7, 6],
      [0, 2, 6, 4],
      [1, 3, 7, 5],
    ]) {
      g.face([for (final i in f) c(i)], mid, _sw(sw));
    }
  }

  box(block, _v(-0.95, -0.62, -0.3), _v(0.95, 0.62, 0.3), _Sw.steel);
  for (var k = -2; k <= 2; k++) {
    box(
      grate,
      _v(k * 0.34 - 0.11, -0.46, 0.3),
      _v(k * 0.34 + 0.11, 0.46, 0.36),
      _Sw.glow,
    );
  }
  out.add(_Item('heart', 'chest', block, heart, loose: false));
  // The lump of scrap it throws: a crushed wheel stowed inside its chest
  // (its `attackThrow` digs it out).
  part(
    'scrap_lump',
    'chest',
    'wheel',
    yellow,
    _zy(_v(0, 4.9, -0.2), _v(1, 0, 0), _v(0, 1, 0), 2.0),
  );
  out.add(
    _Item('heart_glow', 'chest', grate, heart, loose: false, bright: true),
  );
  // The neck and head: a lamp-and-grille strip for eyes, a bonnet brow,
  // a second bonnet over the crown, wing cheeks, a bumper jaw, cone
  // teeth.
  frame(
    'neck',
    'chest',
    _loft([(_v(0, 5.8, 1.5), 0.9, 0.65), (_v(0, 5.7, 2.6), 0.8, 0.6)]),
  );
  final head = _facing(_v(0, 5.7, 3.25), _v(0, -0.22, 1), _v(0, 1, 0.22), 1.2);
  // (The skull is made where it stands, as the rest of the frame is.)
  frame(
    'skull',
    'head',
    _loft([
      (head.point(_v(0, 0, -0.95)), 0.9 * 1.2, 0.62 * 1.2),
      (head.point(_v(0, 0, 0.55)), 0.8 * 1.2, 0.55 * 1.2),
    ]),
  );
  part(
    'face',
    'head',
    'face',
    yellow,
    head.then(_xy(_v(0, 0.06, 0.92), _v(0, 0, 1), _v(0, 1, 0))),
  );
  part(
    'brow',
    'head',
    'bonnet',
    yellow,
    head.then(_yx(_v(0, 0.66, 0.32), _v(0, 0.92, 0.38), _v(0, -0.38, 1))),
  );
  part(
    'crown',
    'head',
    'bonnet',
    cream,
    head.then(_yx(_v(0, 0.7, -0.6), _v(0, 1, -0.12), _v(0, 0.12, 1))),
  );
  part(
    'cheek_R',
    'head',
    'wing',
    cream,
    head.then(_zy(_v(-0.9, -0.1, 0.05), _v(-1, 0, 0), _v(0, 1, 0))),
  );
  part(
    'cheek_L',
    'head',
    'wingL',
    cream,
    head.then(_zy(_v(0.9, -0.1, 0.05), _v(-1, 0, 0), _v(0, 1, 0))),
  );
  part(
    'jaw',
    'jaw',
    'bumper',
    yellow,
    head.then(_xy(_v(0, -0.6, 0.66), _v(0, -0.25, 1), _v(0, 1, 0.25))),
  );
  final teeth = opt('teeth');
  if (teeth == 'tusks') {
    for (final (i, x) in [-0.78, 0.78].indexed) {
      loose(
        'tusk_$i',
        'jaw',
        _cone(0.7),
        head.then(upright(_v(x, -0.52, 0.98), 0.95)),
      );
    }
  }
  for (var k = -2; teeth != 'none' && k <= 2; k++) {
    if (teeth == 'tusks' && k.abs() == 2) continue;
    loose(
      'tooth_low_${k + 2}',
      'jaw',
      _cone(0.7),
      head.then(upright(_v(k * 0.36, -0.5, 1.02), 0.36)),
    );
  }
  for (var k = -2; teeth != 'none' && k < 2; k++) {
    loose(
      'tooth_top_${k + 2}',
      'head',
      _cone(0.7),
      head.then(
        _At(
          _v(k * 0.36 + 0.18, -0.08, 1.06),
          Vector3(-1, 0, 0),
          Vector3(0, -1, 0),
          Vector3(0, 0, 1),
          0.3,
        ),
      ),
    );
  }
  for (final sx in [1.0, -1.0]) {
    final s = sx > 0 ? 'L' : 'R';
    // The chest: a bonnet a side.
    part(
      'pec_$s',
      'chest',
      'bonnet',
      yellow,
      _yx(
        _v(sx * 1.12, 4.95, 1.86),
        _v(sx * 0.32, -0.25, 0.9),
        _v(0, -1, -0.35),
        1.9,
      ),
    );
    // Exhaust stacks.
    if (opt('stacks') != 'none') {
      loose(
        'stack_$s',
        'chest',
        _bar(
          _v(sx * 1.15, 6.2, -0.4),
          _v(sx * 1.6, 8.4, -1.4),
          0.17,
          _Sw.chrome,
        ),
        _At.plain(),
      );
      loose(
        'stack_tip_$s',
        'chest',
        _bar(
          _v(sx * 1.6, 8.3, -1.4),
          _v(sx * 1.62, 8.7, -1.48),
          0.23,
          _Sw.frame,
        ),
        _At.plain(),
      );
    }
    if (opt('stacks') == 'four') {
      loose(
        'stack_low_$s',
        'chest',
        _bar(
          _v(sx * 1.95, 6.0, -0.2),
          _v(sx * 2.75, 7.7, -1.0),
          0.14,
          _Sw.chrome,
        ),
        _At.plain(),
      );
      loose(
        'stack_low_tip_$s',
        'chest',
        _bar(
          _v(sx * 2.72, 7.62, -0.97),
          _v(sx * 2.84, 7.95, -1.1),
          0.19,
          _Sw.frame,
        ),
        _At.plain(),
      );
    }
    // The shoulder: a tyre capped by a bonnet.
    loose(
      'shoulder_tyre_$s',
      'shoulder_$s',
      _tyre(1.05, 0.9),
      upright(_v(sx * 3.0, 5.7, 0.7)),
    );
    if (opt('shoulders') == 'capped') {
      part(
        'shoulder_cap_$s',
        'shoulder_$s',
        'bonnet',
        yellow,
        _yx(
          _v(sx * 3.2, 6.55, 0.85),
          _v(sx * 0.35, 0.85, 0.35),
          _v(sx * 0.9, -0.4, 0),
          1.6,
        ),
      );
    }
    // The upper arm: a door down its outside, a wing down its front.
    final sh = _v(sx * 2.9, 5.6, 0.8), el = _v(sx * 3.7, 3.6, 1.4);
    frame(
      'upper_arm_$s',
      'shoulder_$s',
      _loft([(sh, 0.52, 0.52), (el, 0.46, 0.46)]),
    );
    final ua = (el - sh).normalized(), am = (sh + el) / 2.0;
    part(
      'upper_arm_door_$s',
      'shoulder_$s',
      'door',
      cream,
      _zx(am + _v(sx * 0.52, 0, -0.1), _v(sx, 0.3, 0), -ua, 1.3),
    );
    part(
      'upper_arm_wing_$s',
      'shoulder_$s',
      'wing',
      teal,
      _zx(am + _v(-sx * 0.1, 0.05, 0.58), _v(0, 0.3, 1), -ua, 1.45),
      slide: (-ua, 0.85, 0),
    );
    loose(
      'elbow_tyre_$s',
      'elbow_$s',
      _tyre(0.72, 0.7),
      upright(_v(sx * 3.75, 3.5, 1.4)),
    );
    // The forearm, flaring to the wrist, in three doors.
    frame(
      'forearm_$s',
      'elbow_$s',
      _loft([
        (_v(sx * 3.7, 3.5, 1.4), 0.5, 0.5),
        (_v(sx * 3.75, 2.3, 2.5), 0.78, 0.74),
        (_v(sx * 3.75, 1.4, 3.2), 0.9, 0.82),
      ]),
    );
    final up = _v(0, 0.76, -0.65), top = _v(0, 0.65, 0.76);
    final mid = _v(sx * 3.75, 2.3, 2.5);
    // (The forearm's doors slide: toward the wrist as the elbow folds,
    // so they clear the upper arm, and back as the wrist bends, so they
    // clear the hand.)
    final fw = (_v(sx * 3.75, 1.4, 3.2) - _v(sx * 3.7, 3.5, 1.4)).normalized();
    final doors = (fw, 0.45, -0.6);
    part(
      'forearm_door_out_$s',
      'elbow_$s',
      'doorShort',
      teal,
      _zy(mid + _v(sx * 0.92, 0, 0), _v(sx, 0, 0), up),
      slide: doors,
    );
    part(
      'forearm_door_top_$s',
      'elbow_$s',
      'doorShort',
      cream,
      _zy(mid + top * 0.9, top, up),
      slide: doors,
    );
    part(
      'forearm_door_in_$s',
      'elbow_$s',
      'doorShort',
      teal,
      _zy(mid + _v(-sx * 0.92, 0, 0), _v(-sx, 0, 0), up),
      slide: doors,
    );
    final band = _loft([
      (_v(sx * 3.75, 1.62, 3.03), 1.05, 0.95),
      (_v(sx * 3.75, 1.4, 3.22), 1.08, 0.98),
    ]);
    for (var i = 0; i + 1 < band.uv.length; i += 2) {
      final (u, v) = _sw(_Sw.band);
      band.uv[i] = u;
      band.uv[i + 1] = v;
    }
    // (The cuff sits between the forearm and the hand, and goes half
    // with each.)
    loose(
      'wrist_band_$s',
      'elbow_$s',
      band,
      _At.plain(),
      share: ('fist_$s', 0.5),
    );
    // The fist: four wheels for knuckles, a bonnet over the back of the
    // hand, a door down each side.
    final fist = _facing(
      _v(sx * 3.75, 0, 3.95),
      _v(-sx * 0.15, 0, 1),
      _v(0, 1, 0),
      1.1,
    );
    frame(
      'hand_$s',
      'fist_$s',
      _loft([
        (fist.point(_v(0, 0.78, -0.8)), 0.92 * 1.1, 0.68 * 1.1),
        (fist.point(_v(0, 0.72, 0.62)), 0.98 * 1.1, 0.62 * 1.1),
      ]),
    );
    if (opt('knuckles') == 'bumper') {
      part(
        'knuckle_${s}_0',
        'fist_$s',
        'bumper',
        yellow,
        fist.then(_xy(_v(0, 0.5, 0.78), _v(0, 0, 1), _v(0, 1, 0), 1.3)),
      );
    }
    for (final (i, k) in [-0.93, -0.31, 0.31, 0.93].indexed) {
      if (opt('knuckles') != 'wheels') break;
      part(
        'knuckle_${s}_$i',
        'fist_$s',
        'wheel',
        yellow,
        fist.then(_zy(_v(k, 0.45, 0.95), _v(1, 0, 0), _v(0, 1, 0), 1.7)),
      );
    }
    part(
      'fist_bonnet_$s',
      'fist_$s',
      'bonnet',
      yellow,
      fist.then(_yx(_v(0, 1.47, 0.12), _v(0, 1, 0.22), _v(0, -0.22, 1), 1.6)),
    );
    for (final (side, name) in [(1.0, 'L'), (-1.0, 'R')]) {
      part(
        'fist_door_${name}_$s',
        'fist_$s',
        'door',
        cream,
        fist.then(
          _zy(_v(side * 1.08, 0.8, -0.15), _v(side, 0, 0), _v(0, 1, 0), 1.15),
        ),
      );
    }
    // Short bowed legs: a quarter panel on the thigh, a wheel for a
    // knee, a door on the shin, a foot of two wheels behind a bumper.
    final hip = _v(sx * 1.0, 2.6, -1.7), knee = _v(sx * 2.0, 1.6, -1.0);
    final ankle = _v(sx * 2.0, 0.7, -1.4);
    frame('thigh_$s', 'hip_$s', _loft([(hip, 0.7, 0.7), (knee, 0.58, 0.58)]));
    frame('shin_$s', 'knee_$s', _loft([(knee, 0.58, 0.58), (ankle, 0.5, 0.5)]));
    part(
      'thigh_plate_$s',
      'hip_$s',
      'quarter',
      teal,
      _zy(
        _v(sx * 2.25, 2.2, -1.3),
        _v(sx, 0.2, 0.3),
        _v(-sx * 0.6, 1, -0.5),
        1.4,
      ),
    );
    loose('knee_tyre_$s', 'knee_$s', _tyre(0.75, 0.7), upright(knee));
    part(
      'shin_door_$s',
      'knee_$s',
      'door',
      cream,
      _zx(
        (knee + ankle) / 2.0 + _v(0, -0.05, 0.6),
        _v(0, 0.3, 1),
        knee - ankle,
        0.95,
      ),
    );
    final yaw = sx * 0.2;
    final foot = _At(
      _v(sx * 2.0, 0, -1.2),
      _v(math.cos(yaw), 0, -math.sin(yaw)),
      _v(0, 1, 0),
      _v(math.sin(yaw), 0, math.cos(yaw)),
    );
    for (final (i, dx) in [-0.5, 0.5].indexed) {
      part(
        'foot_wheel_${s}_$i',
        'foot_$s',
        'wheel',
        yellow,
        foot.then(_zy(_v(dx, 0.5, 0), _v(1, 0, 0), _v(0, 1, 0), 1.9)),
      );
    }
    part(
      'toe_$s',
      'foot_$s',
      'bumper',
      yellow,
      foot.then(_xy(_v(0, 0.36, 0.5), _v(0, 0, 1), _v(0, 1, 0), 0.95)),
    );
  }
  return out;
}

// ---------------------------------------------------------------- build

double _hash(int a, int b) {
  var h = (a * 374761393 + b * 668265263) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// The shortest turn that takes [a] to [b] (both one long).
Quaternion _arc(Vector3 a, Vector3 b) {
  final d = a.dot(b);
  if (d > 0.9999) return Quaternion.identity();
  if (d < -0.9999) {
    final side = _square(
      a.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 0, 1),
      a,
    );
    return Quaternion.axisAngle(side, math.pi);
  }
  return Quaternion.axisAngle(a.cross(b)..normalize(), math.acos(d));
}

/// A loose piece as its death needs it: the body joint it hangs from,
/// where it rests, the corners of its box from there, and the way it is
/// thinnest (so it can lie flat).
class _Loose {
  _Loose(
    this.joint,
    this.parent,
    this.rest,
    this.corners,
    this.thin, {
    this.share,
    this.slide,
  });
  final String joint, parent;
  final (String, double)? share;
  final (Vector3, double, double)? slide;
  final Vector3 rest;
  final List<Vector3> corners;
  List<Vector3> whole = const [];
  final Vector3 thin;

  /// A forearm door's own corners and its arm's skin (its triangles),
  /// both about [rest].
  List<Vector3> points = const [], skin = const [];

  /// How it moves on its arm, where it is a forearm door.
  _Door? door;
}

/// [d] as plain data (pure: run it with `runInBackground`). [moves]
/// false leaves its clips out (a quick build for a thumbnail).
MonsterModel buildJunkApeModel(
  MonsterDesign d, [
  FacetLook look = FacetLook.ps1,
  bool moves = true,
]) {
  int colour(String id, int start) => 0xFF000000 | (d.colors[id] ?? start);
  final paints = [
    colour('paint', junkApePaint),
    colour('paint2', junkApePaint2),
    colour('paint3', junkApePaint3),
  ];
  String opt(String slot) =>
      d.parts[slot] ?? junkApeSlotStarts[slot] ?? (throw ArgumentError(slot));
  final bin = _Bin(paints, opt('wear'));
  final rig = JunkApeRig();
  final items = _layout(bin, opt);

  // The page: the three cars' pages and a corner of swatches.
  final cp = bin.carPage, size = cp * 2;
  final page = Uint32List(size * size);
  for (var q = 0; q < 3; q++) {
    final src = bin.cars[q].page!;
    final ox = (q % 2) * cp, oy = (q ~/ 2) * cp;
    for (var y = 0; y < cp; y++) {
      page.setRange(
        (oy + y) * size + ox,
        (oy + y) * size + ox + cp,
        src,
        y * cp,
      );
    }
  }
  final cell = cp ~/ 4;
  for (final s in _Sw.values) {
    final c = s == _Sw.band ? paints[0] : _swatchColors[s]!;
    final ox = cp + (s.index % 4) * cell, oy = cp + (s.index ~/ 4) * cell;
    for (var y = 0; y < cell; y++) {
      page.fillRange((oy + y) * size + ox, (oy + y) * size + ox + cell, c);
    }
  }

  // Joints and pieces.
  final joints = <MonsterJoint>[
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  final pieces = <MonsterPiece>[];
  final loose = <_Loose>[];
  // (Each body joint's own corners, for keeping it above the ground.)
  final low = <String, List<Vector3>>{};
  Mesh mesh(_Geo g, _At at, Vector3 origin, {bool bright = false}) {
    final n = g.p.length ~/ 3;
    final pos = Float32List(n * 3), nor = Float32List(n * 3);
    final col = Uint32List(n);
    for (var i = 0; i < n; i++) {
      final p =
          at.point(_v(g.p[i * 3], g.p[i * 3 + 1], g.p[i * 3 + 2])) - origin;
      final nn = at.dir(_v(g.n[i * 3], g.n[i * 3 + 1], g.n[i * 3 + 2]))
        ..normalize();
      pos[i * 3] = p.x;
      pos[i * 3 + 1] = p.y;
      pos[i * 3 + 2] = p.z;
      nor[i * 3] = nn.x;
      nor[i * 3 + 1] = nn.y;
      nor[i * 3 + 2] = nn.z;
      final shade = bright
          ? 255
          : (facetShade(nn).clamp(0.0, 1.0) * 255).round();
      col[i] = 0xFF000000 | (shade << 16) | (shade << 8) | shade;
    }
    return Mesh(
      positions: pos,
      normals: nor,
      uvs: Float32List.fromList(g.uv),
      indices: Uint32List.fromList(g.idx),
      colors: col,
    );
  }

  for (final it in items) {
    final (lo, hi) = it.geo.box;
    final corners = [
      for (final x in [lo.x, hi.x])
        for (final y in [lo.y, hi.y])
          for (final z in [lo.z, hi.z]) it.at.point(_v(x, y, z)),
    ];
    (low[it.joint] ??= []).addAll([
      for (final c in corners) c - rig.bind[it.joint]!,
    ]);
    var joint = it.joint;
    var origin = rig.bind[joint]!;
    if (it.loose) {
      joint = 'p_${it.name}';
      origin = it.at.point((lo + hi) / 2.0);
      joints.add(MonsterJoint(joint, it.joint, origin));
      final ext = hi - lo;
      final thin = ext.x <= ext.y && ext.x <= ext.z
          ? it.at.ex
          : ext.y <= ext.z
          ? it.at.ey
          : it.at.ez;
      loose.add(
        _Loose(
          joint,
          it.joint,
          origin,
          [for (final c in corners) c - origin],
          thin,
          share: it.share,
          slide: it.slide,
        ),
      );
      if (it.name.startsWith('forearm_door')) {
        final (a, b) = bin.part('door', 0).$1.box;
        loose.last.whole = [
          for (final x in [a.x, b.x])
            for (final y in [a.y, b.y])
              for (final z in [a.z, b.z]) it.at.point(_v(x, y, z)) - origin,
        ];
      }
      if (it.slide case (_, _, final byWrist)? when byWrist != 0) {
        final side = it.joint.substring(it.joint.length - 1);
        final arm = items.firstWhere((a) => a.name == 'forearm_$side');
        Vector3 about(_Item a, int i) =>
            a.at.point(
              _v(a.geo.p[i * 3], a.geo.p[i * 3 + 1], a.geo.p[i * 3 + 2]),
            ) -
            origin;
        loose.last
          ..points = {
            for (var i = 0; i < it.geo.p.length ~/ 3; i++) about(it, i),
          }.toList()
          ..skin = [for (final i in arm.geo.idx) about(arm, i)];
      }
    }
    pieces.add(
      MonsterPiece(
        it.name,
        joint,
        mesh(it.geo, it.at, origin, bright: it.bright),
      ),
    );
    if (it.glass case final g?) {
      pieces.add(
        MonsterPiece(
          '${it.name}_glass',
          joint,
          mesh(g, it.at, origin),
          clear: true,
        ),
      );
    }
  }

  final clips = <MonsterClip>[
    if (moves)
      for (final mv in junkApeMoves) _bake(rig, mv, low, loose),
  ];

  Vector3 from(String joint, double x, double y, double z) =>
      _v(x, y, z) - rig.bind[joint]!;
  final attach = <MonsterAttach>[
    MonsterAttach('core', 'chest', from('chest', 0, 4.3, 0)),
    MonsterAttach('chest', 'chest', from('chest', 0, 4.6, 2.0)),
    MonsterAttach('hips', 'body', from('body', 0, 2.8, -1.4)),
    MonsterAttach('back', 'chest', from('chest', 0, 6.9, -0.6)),
    MonsterAttach('head', 'head', from('head', 0, 5.7, 3.3)),
    MonsterAttach('head_top', 'head', from('head', 0, 7.0, 3.0)),
    MonsterAttach('mouth', 'head', from('head', 0, 5.1, 4.5)),
    MonsterAttach('castPoint', 'head', from('head', 0, 5.1, 5.0)),
    MonsterAttach('feet', 'root', Vector3.zero()),
    MonsterAttach('fist_L', 'fist_L', from('fist_L', 3.6, 0.5, 5.0)),
    MonsterAttach('fist_R', 'fist_R', from('fist_R', -3.6, 0.5, 5.0)),
    // (Its heart, bared in its second phase.)
    MonsterAttach('weak_point', 'chest', from('chest', 0, 4.85, 1.9)),
    // (Where its pound's fists land and its shock ring starts; the
    // shoulder its charge rams with; the lump it throws.)
    MonsterAttach('pound', 'root', Vector3(0, 0, 5.9)),
    MonsterAttach(
      'shoulder_L',
      'shoulder_L',
      from('shoulder_L', 3.6, 5.9, 1.4),
    ),
    MonsterAttach('scrap_lump', 'p_scrap_lump', Vector3.zero()),
  ];

  final model = MonsterModel(
    design: d,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = model.bounds;
  model.facts.addAll({
    'rig': 'junkApe',
    'boss': true,
    'height': hi.y,
    'width': hi.x - lo.x,
    'length': hi.z - lo.z,
    'sizeClass': 'huge',
    // (What its death lets go: a game can also drop them one by one.)
    'loosePieces': [for (final l in loose) l.joint],
    // (Its outer armour, which `phase2` bursts off to bare its heart:
    // after that clip a game keeps these joints at scale 0.)
    'phase2Pieces': [
      for (final l in loose)
        if (junkApeSheds(l.joint)) l.joint,
    ],
    'weakPoint': 'weak_point',
    // (What `attackThrow` throws: a game can take the joint over from
    // `release` and fly it where it likes; left alone it lands at
    // `landsAt` ([x, z] metres from where the ape stands) at `land`.)
    'thrown': {
      'clip': 'attackThrow',
      'piece': 'p_scrap_lump',
      'at': 'scrap_lump',
      'release': junkApeThrowRelease,
      'land': junkApeThrowLand,
      'landsAt': junkApeThrowTo,
    },
    // (What a game can knock off it part by part, the same way.)
    'parts': [
      for (final (id, label, at) in _parts)
        {
          'id': id,
          'label': label,
          'at': at,
          'pieces': [
            for (final l in loose)
              if (_partOf(l) == id) l.joint,
          ],
        },
    ],
  });
  return model;
}

/// Whether loose joint [joint] is outer armour, shed in its second
/// phase: the chest and belly plates, the shoulder caps, the plates down
/// the sides of its back and its flanks.
bool junkApeSheds(String joint) => const [
  'p_pec_',
  'p_rib_',
  'p_shoulder_cap_',
  'p_back_side_',
  'p_flank_',
].any(joint.startsWith);

/// The parts a game can damage: (id, label, the attach point to aim at).
const _parts = <(String, String, String)>[
  ('head', 'Head', 'head'),
  ('chest', 'Chest armour', 'chest'),
  ('back', 'Back and spikes', 'back'),
  ('arm_L', 'Left arm', 'fist_L'),
  ('arm_R', 'Right arm', 'fist_R'),
  ('leg_L', 'Left leg', 'hips'),
  ('leg_R', 'Right leg', 'hips'),
];

String _partOf(_Loose l) {
  final j = l.parent;
  if (j == 'head' || j == 'jaw') return 'head';
  for (final s in ['L', 'R']) {
    if (j == 'shoulder_$s' || j == 'elbow_$s' || j == 'fist_$s') {
      return 'arm_$s';
    }
    if (j == 'hip_$s' || j == 'knee_$s' || j == 'foot_$s') return 'leg_$s';
  }
  return l.joint.startsWith('p_pec_') ||
          l.joint.startsWith('p_rib_') ||
          l.joint == 'p_scrap_lump'
      ? 'chest'
      : 'back';
}

/// What each of its slots starts as.
const junkApeSlotStarts = <String, String>{
  'wear': 'scratched',
  'spine': 'cones',
  'stacks': 'two',
  'shoulders': 'capped',
  'knuckles': 'wheels',
  'teeth': 'cones',
};

const junkApePaint = 0xFFE9B31F;
const junkApePaint2 = 0xFF2FA69A;
const junkApePaint3 = 0xFFE9E1C8;

/// The lowest point of what hangs from the body (not the fists and
/// feet, which a pose places itself) in frame [f].
double _lowest(ApeFrame f, Map<String, List<Vector3>> low) {
  var y = double.infinity;
  for (final e in low.entries) {
    if (e.key.startsWith('fist') || e.key.startsWith('foot')) continue;
    final at = f.at[e.key]!, turn = f.turn[e.key]!;
    for (final c in e.value) {
      y = math.min(y, at.y + quatTurn(turn, c).y);
    }
  }
  return y;
}

/// Pose [p] with its body lifted until nothing on it is under the
/// ground, and a fist lifted that a turn of its wrist would push its
/// knuckles under.
ApeFrame _aboveGround(
  JunkApeRig rig,
  ApePose p,
  Map<String, List<Vector3>> low,
) {
  var f = rig.frame(p);
  for (var k = 0; k < 4; k++) {
    var moved = false;
    final y = _lowest(f, low);
    if (y < 0.02) {
      p.body.y += 0.02 - y;
      moved = true;
    }
    for (final (side, fist) in [('L', p.fistL), ('R', p.fistR)]) {
      final at = f.at['fist_$side']!, turn = f.turn['fist_$side']!;
      var fy = double.infinity;
      for (final c in low['fist_$side'] ?? const <Vector3>[]) {
        fy = math.min(fy, at.y + quatTurn(turn, c).y);
      }
      if (fy < -0.005) {
        fist.y -= fy;
        moved = true;
      }
    }
    if (!moved) break;
    f = rig.frame(p);
  }
  return f;
}

/// How far the elbow of side [s] is folded past where it rests in frame
/// [f] (radians, 0 or more).
double _fold(JunkApeRig rig, ApeFrame f, String s) {
  double inner(Vector3 a, Vector3 b, Vector3 c) => math.acos(
    (a - b).normalized().dot((c - b).normalized()).clamp(-1.0, 1.0),
  );
  final now = inner(f.at['shoulder_$s']!, f.at['elbow_$s']!, f.at['fist_$s']!);
  final rest = inner(
    rig.bind['shoulder_$s']!,
    rig.bind['elbow_$s']!,
    rig.bind['fist_$s']!,
  );
  return math.max(0, rest - now);
}

/// How far [p] is from triangle [a] [b] [c].
double _toTriangle(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final n = (b - a).cross(c - a);
  if (n.length2 > 1e-12) {
    n.normalize();
    final on = p - n * (p - a).dot(n);
    if ((b - a).cross(on - a).dot(n) >= 0 &&
        (c - b).cross(on - b).dot(n) >= 0 &&
        (a - c).cross(on - c).dot(n) >= 0) {
      return (p - on).length;
    }
  }
  double edge(Vector3 u, Vector3 v) {
    final uv = v - u;
    if (uv.length2 < 1e-12) return (p - u).length;
    final s = ((p - u).dot(uv) / uv.length2).clamp(0.0, 1.0);
    return (u + uv * s - p).length;
  }

  return math.min(edge(a, b), math.min(edge(b, c), edge(c, a)));
}

double _toSegment(Vector3 p, Vector3 a, Vector3 b) {
  final ab = b - a;
  final t = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
  return (a + ab * t - p).length;
}


double _slid(JunkApeRig rig, _Loose l, ApeFrame f, Map<String, (Vector3, Vector3)> hands) {
  final way = l.slide!.$1;
  final side = l.parent.substring(l.parent.length - 1);
  final turn = f.turn[l.parent]!;
  final at = f.at[l.parent]! + quatTurn(turn, l.rest - rig.bind[l.parent]!);
  var by = 0.0;
      final dir = quatTurn(turn, way);
      final sh = f.at['shoulder_$side']!, el = f.at['elbow_$side']!;
      final fi = f.at['fist_$side']!, ft = f.turn['fist_$side']!;
      final sh0 = rig.bind['shoulder_$side']!, el0 = rig.bind['elbow_$side']!;
      final fi0 = rig.bind['fist_$side']!;
      final (lo, hi) = hands[side]!;
      // (How deep a point is inside the hand's box, the box as it
      // rests: 0 outside it.)
      double inHand(Vector3 rest) {
        var d = double.infinity;
        for (var k = 0; k < 3; k++) {
          d = math.min(d, math.min(rest[k] - lo[k], hi[k] - rest[k]));
        }
        return math.max(0, d);
      }

      // (The plate's corners, the middles of its edges and its middle.)
      final pts = [
        ...l.whole,
        for (var i = 0; i < l.whole.length; i++)
          for (var j = i + 1; j < l.whole.length; j++)
            (l.whole[i] + l.whole[j]) / 2.0,
      ];
      // (No nearer either than it rests.)
      final ru = [
        for (final c in pts)
          math.min(1.05, _toSegment(l.rest + c, sh0, el0) - 0.05),
      ];
      final rh = [for (final c in pts) inHand(l.rest + c) + 0.03];
      double cost(double v) {
        var sum = 0.0;
        for (final (i, c) in pts.indexed) {
          final p = at + quatTurn(turn, c) + dir * v;
          sum += math.max(0, ru[i] - _toSegment(p, sh, el));
          final back = fi0 + quatTurn(ft.conjugated(), p - fi);
          sum += math.max(0, inHand(back) - rh[i]);
        }
        return sum + 0.02 * v.abs();
      }

      var best = cost(0);
      by = 0;
      for (var v = -0.6; v <= 0.9001; v += 0.025) {
        final c = cost(v);
        if (c < best - 1e-9) {
          best = c;
          by = v;
        }
      }
    
  return by;
}

/// Where a forearm door is on its arm: slid along it (m), hinged off it
/// at one end (above 0: the hand's end lifts; below: the elbow's) and
/// swung open on one long edge or the other, as a car's door is (rad).
typedef _DoorPlace = (double, double, double);

/// A forearm door [l] of [rig]: how it moves on its arm.
class _Door {
  _Door(this.rig, this.l) {
    final side = l.parent.substring(l.parent.length - 1);
    way = l.slide!.$1;
    final mid = (rig.bind['elbow_$side']! + rig.bind['fist_$side']!) / 2.0;
    final out = l.rest - mid;
    across = way.cross((out - way * out.dot(way)).normalized());
    (double, double) reach(Vector3 d) {
      var r0 = double.infinity, r1 = -double.infinity;
      for (final c in l.corners) {
        r0 = math.min(r0, c.dot(d));
        r1 = math.max(r1, c.dot(d));
      }
      return (r0, r1);
    }

    final (a0, a1) = reach(way);
    final (b0, b1) = reach(across);
    w0 = a0;
    w1 = a1;
    c0 = b0;
    c1 = b1;
  }
  final JunkApeRig rig;
  final _Loose l;

  /// Along the arm, and across the door, as it rests.
  late final Vector3 way, across;
  late final double w0, w1, c0, c1;

  /// It at [p], held at [at] turned [turn] by its arm: always outward,
  /// off the arm.
  (Vector3, Quaternion) placed(Vector3 at, Quaternion turn, _DoorPlace p) {
    final (v, tilt, open) = p;
    if (v == 0 && tilt == 0 && open == 0) return (at, turn);
    final dir = quatTurn(turn, way), side = quatTurn(turn, across);
    final r = Quaternion.axisAngle(side, tilt);
    final o = Quaternion.axisAngle(dir, -open);
    final pin = dir * (tilt >= 0 ? w0 : w1);
    final edge = side * (open >= 0 ? c0 : c1);
    var q = edge - quatTurn(o, edge);
    q = pin + quatTurn(r, q - pin);
    return (at + dir * v + q, r * o * turn);
  }

  static const _vs = 8, _qs = 7, _all = _vs * _qs * _qs;
  static _DoorPlace _place(int s) => (
    (s ~/ (_qs * _qs) - 3) * 0.2,
    (s ~/ _qs % _qs - 3) * 0.35,
    (s % _qs - 3) * 0.35,
  );

  /// The place that is how it rests.
  static const _asRest = (3 * _qs + 3) * _qs + 3;

  /// What each place costs: for being off how it rests, and, far more
  /// than any clash, for coming off the arm (some part of it is always
  /// within [_hold] of the arm's own skin: never loose in the air).
  late final Float64List _off = Float64List.fromList([
    for (var s = 0; s < _all; s++)
      () {
        final p = _place(s);
        final (at, turn) = placed(Vector3.zero(), Quaternion.identity(), p);
        var least = double.infinity;
        for (final v in l.points) {
          final q = at + quatTurn(turn, v);
          for (var t = 0; t < l.skin.length; t += 3) {
            least = math.min(
              least,
              _toTriangle(q, l.skin[t], l.skin[t + 1], l.skin[t + 2]),
            );
          }
          if (least < _hold) break;
        }
        return 0.02 * p.$1.abs() +
            0.03 * p.$2.abs() +
            0.03 * p.$3.abs() +
            100 * math.max(0, least - _hold);
      }(),
  ]);
  static const _hold = 0.15;

  /// It at every place, in its arm's own space (about where it rests).
  late final plates = [
    for (var s = 0; s < _all; s++)
      () {
        final (at, turn) = placed(
          Vector3.zero(),
          Quaternion.identity(),
          _place(s),
        );
        return _Box(l.corners, at, turn);
      }(),
  ];

  /// Its place at every key of a move ([frames]): the way through the
  /// whole move that keeps it clear of the hand, the upper arm, the
  /// chest and the head, stays nearest to how it rests, and never jumps
  /// (one step of [_place] each way in two keys): it starts out of the
  /// way before the hand gets there.
  List<_DoorPlace> path(
    List<ApeFrame> frames,
    Map<String, List<Vector3>> low, {
    required bool loop,
    required Map<String, (Vector3, Vector3)> hands,
  }) {
    const none = (0.0, 0.0, 0.0);
    final side = l.parent.substring(l.parent.length - 1);
    final still = _Box(l.corners, l.rest, Quaternion.identity());
    // (Each piece it keeps out of, and how deep it is in it at rest: no
    // deeper than that is clear.)
    final keep = <(String, List<Vector3>, double)>[
      for (final j in ['fist_$side', 'shoulder_$side', 'chest', 'head', 'jaw', side == 'L' ? 'elbow_R' : 'elbow_L', side == 'L' ? 'fist_R' : 'fist_L'])
        for (var i = 0; i < (low[j]?.length ?? 0); i += 8)
          () {
            final c = low[j]!.sublist(i, i + 8);
            final box = _Box(c, rig.bind[j]!, Quaternion.identity());
            return (j, c, still.into(box, 0) + 0.02);
          }(),
    ];
    final last = frames.length - 1;
    final caps = [for (final k in keep) k.$3];
    for (final f in frames) {
      final by = _slid(rig, l, f, hands);
      final turn = f.turn[l.parent]!;
      final at = f.at[l.parent]! + quatTurn(turn, l.rest - rig.bind[l.parent]!) + quatTurn(turn, way) * by;
      final box = _Box(l.whole, at, turn);
      for (var i = 0; i < keep.length; i++) {
        final (j, c, _) = keep[i];
        caps[i] = math.max(caps[i], box.into(_Box(c, f.at[j]!, f.turn[j]!), 0));
      }
    }
    final knots = [for (var i = 0; i < last; i += 2) i, last];
    double Function(int) deepAt(int key) {
      final f = frames[key];
      final turn = f.turn[l.parent]!;
      final at = f.at[l.parent]! + quatTurn(turn, l.rest - rig.bind[l.parent]!);
      // (All in the arm's own space, where the door's places are the
      // same at every key.)
      final inv = turn.conjugated();
      final boxes =
          [
            for (final (n, (j, c, rest)) in keep.indexed)
              // (Its own hand and upper arm first: the chest and the head
              // only where that leaves it a choice.)
              (
                _Box(c, quatTurn(inv, f.at[j]! - at), inv * f.turn[j]!),
                rest,
                j.endsWith('_$side') ? 8.0 : 8.0,
            caps[n],
              ),
          ]..removeWhere(
            (b) => b.$1.mid.length > still.radius * 2 + 1.2 + b.$1.radius,
          );
      final down = quatTurn(inv, Vector3(0, -1, 0));
      // (No lower than it would be held as it rests, or than the ground.)
      final ground = math.min(0.0, at.y - plates[_asRest].reachDown(down));
      return (s) {
        var sum = 0.0;
        for (final (box, rest, weight, cap) in boxes) {
          final deep = plates[s].into(box, rest);
          if (deep == 0) continue;
          sum += weight * deep + 60 * math.max(0, deep + rest - cap);
        }
        // (Nor under the ground.)
        final low = at.y - plates[s].reachDown(down);
        return low < ground ? sum + 40 * (ground - low) : sum;
      };
    }

    final deep = [for (var i = 0; i <= last; i++) deepAt(i)];
    // (All but clear the whole way, as it stands breathing: it stays put.)
    if (deep.every((d) => d(_asRest) < 8 * 0.04)) {
      return List.filled(frames.length, none);
    }
    // (How deep every place is at a key; a step's cost is its own key's
    // and the ones either side of it, passed on the way.)
    final seen = <int, Float64List>{};
    Float64List deepIn(int key) => seen[key] ??= Float64List.fromList([
      for (var s = 0; s < _all; s++) deep[key](s),
    ]);
    Float64List costs(int key) {
      final c = Float64List.fromList(_off);
      for (var k = math.max(0, key - 1); k <= math.min(last, key + 1); k++) {
        final d = deepIn(k);
        for (var s = 0; s < _all; s++) {
          c[s] += d[s];
        }
      }
      return c;
    }

    var sum = costs(0);
    // (A move starts and ends with it as it rests, where that is clear,
    // so moves follow one another whole; and a loop ends as it starts.)
    int bestOf(Float64List c) {
      var s = 0;
      for (var o = 1; o < _all; o++) {
        if (c[o] < c[s]) s = o;
      }
      return s;
    }

    final rests = deep.first(_asRest) == 0;
    final start = rests ? _asRest : bestOf(sum);
    if (rests || loop) {
      for (var s = 0; s < _all; s++) {
        if (s != start) sum[s] = double.infinity;
      }
    }
    final from = <Int32List>[];
    for (var k = 1; k < knots.length; k++) {
      final here = costs(knots[k]);
      // (The best step into every place: a step each way or none, one
      // way after another.)
      var best = sum;
      var back = Int32List.fromList([for (var s = 0; s < _all; s++) s]);
      for (final (gap, count) in const [
        (_qs * _qs, _vs),
        (_qs, _qs),
        (1, _qs),
      ]) {
        final b = Float64List(_all), by = Int32List(_all);
        for (var s = 0; s < _all; s++) {
          final i = s ~/ gap % count;
          var o = s;
          var v = best[s];
          if (i > 0 && best[s - gap] + 0.01 < v) {
            v = best[s - gap] + 0.01;
            o = s - gap;
          }
          if (i < count - 1 && best[s + gap] + 0.01 < v) {
            v = best[s + gap] + 0.01;
            o = s + gap;
          }
          b[s] = v;
          by[s] = back[o];
        }
        best = b;
        back = by;
      }
      for (var s = 0; s < _all; s++) {
        best[s] += here[s];
      }
      sum = best;
      from.add(back);
    }
    var s = loop
        ? start
        : deep.last(_asRest) == 0
        ? _asRest
        : bestOf(sum);
    final at = List.filled(knots.length, 0);
    for (var k = knots.length - 1; k >= 0; k--) {
      at[k] = s;
      if (k > 0) s = from[k - 1][s];
    }
    return [
      for (var i = 0; i <= last; i++)
        () {
          final k = math.min(i ~/ 2, knots.length - 2);
          return _between(
            _place(at[k]),
            _place(at[k + 1]),
            (i - knots[k]) / (knots[k + 1] - knots[k]),
          );
        }(),
    ];
  }

  static _DoorPlace _between(_DoorPlace a, _DoorPlace b, double s) => (
    a.$1 + (b.$1 - a.$1) * s,
    a.$2 + (b.$2 - a.$2) * s,
    a.$3 + (b.$3 - a.$3) * s,
  );
}

/// Where loose piece [l] is held in frame [f], and turned how: on its
/// body joint, taking part of the bend of the one it shares with, and
/// slid up the arm as the elbow folds.
(Vector3, Quaternion) _held(
  JunkApeRig rig,
  _Loose l,
  ApeFrame f,
  _DoorPlace door,
) {
  var turn = f.turn[l.parent]!;
  var at = f.at[l.parent]! + quatTurn(turn, l.rest - rig.bind[l.parent]!);
  if (l.share case (final other, final w)?) {
    final t2 = f.turn[other]!;
    final at2 = f.at[other]! + quatTurn(t2, l.rest - rig.bind[other]!);
    at = at + (at2 - at) * w;
    turn = quatSlerp(turn, t2, w);
  }
  if (l.slide case (final way, final byFold, final byWrist)?) {
    // (A forearm door goes where its path over the move has it.)
    if (byWrist != 0) return (l.door ??= _Door(rig, l)).placed(at, turn, door);
    final side = l.parent.substring(l.parent.length - 1);
    final by = (byFold * _fold(rig, f, side)).clamp(-0.6, 0.9);
    at = at + quatTurn(turn, way) * by;
  }
  return (at, turn);
}

/// A piece as a box turned any way: made from its eight corners (as the
/// build lists them: x, then y, then z, low before high) about a place,
/// turned and stood at [at].
class _Box {
  _Box(List<Vector3> corners, Vector3 at, Quaternion turn) {
    final a = quatTurn(turn, corners[0]), b = quatTurn(turn, corners[7]);
    mid = at + (a + b) / 2.0;
    for (final (k, c) in const [4, 2, 1].indexed) {
      final e = quatTurn(turn, corners[c] - corners[0]);
      final len = e.length;
      half[k] = len / 2;
      axes.add(len < 1e-9 ? Vector3.zero() : e / len);
    }
  }
  late final Vector3 mid;
  final axes = <Vector3>[];
  final half = Float64List(3);
  late final double radius = math.sqrt(
    half[0] * half[0] + half[1] * half[1] + half[2] * half[2],
  );

  /// How far this reaches along [way] from its space's middle.
  double reachDown(Vector3 way) =>
      mid.dot(way) +
      half[0] * axes[0].dot(way).abs() +
      half[1] * axes[1].dot(way).abs() +
      half[2] * axes[2].dot(way).abs();

  /// How much deeper than [allowed] this is in [o] (0: it is not): the
  /// least it would have to move to be only that deep.
  double into(_Box o, double allowed) {
    final dx = o.mid.x - mid.x, dy = o.mid.y - mid.y, dz = o.mid.z - mid.z;
    final reach = radius + o.radius;
    if (dx * dx + dy * dy + dz * dz > reach * reach) return 0;
    var least = double.infinity;
    // (True: clear along this way.)
    bool clear(double x, double y, double z) {
      final len = math.sqrt(x * x + y * y + z * z);
      if (len < 1e-4) return false;
      var r = 0.0;
      for (var k = 0; k < 3; k++) {
        final a = axes[k], b = o.axes[k];
        r += half[k] * (a.x * x + a.y * y + a.z * z).abs();
        r += o.half[k] * (b.x * x + b.y * y + b.z * z).abs();
      }
      final deep = (r - (dx * x + dy * y + dz * z).abs()) / len;
      if (deep <= allowed) return true;
      least = math.min(least, deep);
      return false;
    }

    for (var k = 0; k < 3; k++) {
      final a = axes[k], b = o.axes[k];
      if (clear(a.x, a.y, a.z) || clear(b.x, b.y, b.z)) return 0;
    }
    for (final a in axes) {
      for (final b in o.axes) {
        if (clear(
          a.y * b.z - a.z * b.y,
          a.z * b.x - a.x * b.z,
          a.x * b.y - a.y * b.x,
        )) {
          return 0;
        }
      }
    }
    return least - allowed;
  }
}

MonsterClip _bake(
  JunkApeRig rig,
  ApeMove mv,
  Map<String, List<Vector3>> low,
  List<_Loose> loose,
) {
  // (Each hand's box as it rests: what the forearm's plates keep out of.)
  final hands = <String, (Vector3, Vector3)>{};
  for (final side in ['L', 'R']) {
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (final l in loose) {
      if (l.parent != 'fist_$side' || l.share != null) continue;
      for (final c in l.corners) {
        final p = l.rest + c;
        Vector3.min(lo, p, lo);
        Vector3.max(hi, p, hi);
      }
    }
    hands[side] = (lo, hi);
  }
  final n = (mv.duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  // (Its hips move over its planted fists and feet in every move.)
  final places = <String, Float32List>{'body': Float32List((n + 1) * 3)};
  final prev = <String, Quaternion>{};
  void turnKey(String j, int i, Quaternion q) {
    final p = prev[j];
    if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
      q.setValues(-q.x, -q.y, -q.z, -q.w);
    }
    prev[j] = q;
    final o = rot[j]!;
    o[i * 4] = q.x;
    o[i * 4 + 1] = q.y;
    o[i * 4 + 2] = q.z;
    o[i * 4 + 3] = q.w;
  }

  // (Its death lets everything go; its second phase bursts the outer
  // armour off, sooner and further.)
  final burst = mv.id == 'phase2';
  final falls = mv.id == 'ko' || burst;
  final going = [
    for (final l in loose)
      if (!burst || junkApeSheds(l.joint)) l,
  ];
  // A piece's fall: when it lets go, how long it flies, where it comes
  // to lie (flat on the ground) and turned how.
  final drop =
      <_Loose, (double, double, Vector3, Quaternion, Vector3, Quaternion)>{};
  for (final j in loose) {
    if (j.share != null ||
        j.slide != null ||
        (falls && going.contains(j)) ||
        // (The lump it throws has its place in every clip, so that it
        // is back inside its chest whatever plays after the throw.)
        j.joint == 'p_scrap_lump') {
      rot[j.joint] = Float32List((n + 1) * 4);
      places[j.joint] = Float32List((n + 1) * 3);
    }
  }
  // Every key's frame (a loop's last is its first), and each forearm
  // door's way through them.
  final frames = [
    for (var i = 0; i <= n; i++)
      _aboveGround(
        rig,
        mv.pose(
          mv.loop && i == n ? 0 : math.min(mv.duration, i / monsterClipFps),
        ),
        low,
      ),
  ];
  final doors = {
    for (final l in loose)
      if (l.slide case (_, _, final byWrist)? when byWrist != 0)
        l: (l.door ??= _Door(rig, l)).path(frames, low, loop: mv.loop, hands: hands),
  };
  _DoorPlace doorAt(_Loose l, double key) {
    final p = doors[l];
    if (p == null) return (0, 0, 0);
    final i = math.min(key.floor(), n - 1);
    return _Door._between(p[i], p[i + 1], math.min(1, key - i));
  }

  if (falls) {
    for (final (k, l) in going.indexed) {
      final go = burst ? 0.62 + 0.3 * _hash(k, 1) : 0.55 + 1.55 * _hash(k, 1);
      final fly = 0.55 + 0.35 * _hash(k, 2);
      final f = _aboveGround(rig, mv.pose(go), low);
      final (p0, t0) = _held(rig, l, f, doorAt(l, go * monsterClipFps));
      // (Out from the middle of the heap, a little to one side.)
      final out = Vector3(p0.x, 0, p0.z + 0.6);
      if (out.length < 0.2) out.setValues(_hash(k, 3) - 0.5, 0, -1);
      out.normalize();
      final side = Vector3(out.z, 0, -out.x) * (_hash(k, 4) - 0.5);
      final far = burst ? 3.5 + 3.5 * _hash(k, 5) : 0.8 + 2.4 * _hash(k, 5);
      final thin = quatTurn(t0, l.thin);
      final flat = _arc(thin, Vector3(0, thin.y >= 0 ? 1 : -1, 0)) * t0;
      final t1 =
          Quaternion.axisAngle(Vector3(0, 1, 0), (_hash(k, 6) - 0.5) * 2.4) *
                flat
            ..normalize();
      var lowY = double.infinity;
      for (final c in l.corners) {
        lowY = math.min(lowY, quatTurn(t1, c).y);
      }
      final p1 = Vector3(
        p0.x + (out.x + side.x) * far,
        0.02 - lowY,
        p0.z + (out.z + side.z) * far,
      );
      drop[l] = (go, fly, p0, t0, p1, t1);
    }
  }

  for (var i = 0; i <= n; i++) {
    final t = math.min(mv.duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final pose = mv.pose(mv.loop && i == n ? 0 : t);
    final f = frames[i];
    place[i * 3] = pose.root.x;
    place[i * 3 + 1] = pose.root.y;
    place[i * 3 + 2] = pose.root.z;
    final hips = f.at['body']!;
    places['body']!
      ..[i * 3] = hips.x
      ..[i * 3 + 1] = hips.y
      ..[i * 3 + 2] = hips.z;
    final turns = rig.local(f);
    for (final j in rig.joints) {
      turnKey(j, i, turns[j]!);
    }
    for (final l in loose) {
      final o = places[l.joint];
      if (o == null) continue;
      final up = f.at[l.parent]!, upTurn = f.turn[l.parent]!;
      var (at, turn) = _held(rig, l, f, doorAt(l, i.toDouble()));
      if (drop[l]
          case (final go, final fly, final p0, final t0, final p1, final t1)
          when t > go) {
        final s = ((t - go) / fly).clamp(0.0, 1.0);
        at = p0 + (p1 - p0) * s;
        at.y += (0.6 + 0.5 * (p0.y - p1.y).abs() * 0.3) * 4 * s * (1 - s);
        turn = quatSlerp(t0, t1, s * s * (3 - 2 * s));
        // (Never under the ground on the way.)
        var lowY = double.infinity;
        for (final c in l.corners) {
          lowY = math.min(lowY, at.y + quatTurn(turn, c).y);
        }
        if (lowY < 0.02) at.y += 0.02 - lowY;
      }
      if (mv.id == 'attackThrow' && l.joint == 'p_scrap_lump') {
        // In its fist, then through the air to where it lands.
        (Vector3, Quaternion) inFist(ApeFrame g) {
          final ft = g.turn['fist_R']!;
          return (g.at['fist_R']! + quatTurn(ft, Vector3(0, -0.2, 0.9)), ft);
        }

        final (hand, handTurn) = inFist(f);
        at = at + (hand - at) * pose.lumpHold;
        turn = quatSlerp(turn, handTurn, pose.lumpHold);
        if (t > junkApeThrowRelease) {
          final (p0, t0) = inFist(
            _aboveGround(rig, mv.pose(junkApeThrowRelease), low),
          );
          final s =
              ((t - junkApeThrowRelease) /
                      (junkApeThrowLand - junkApeThrowRelease))
                  .clamp(0.0, 1.0);
          final p1 = Vector3(junkApeThrowTo[0], 0, junkApeThrowTo[1]);
          at = p0 + (p1 - p0) * s;
          at.y += 3.0 * 4 * s * (1 - s);
          turn = Quaternion.axisAngle(Vector3(1, 0, 0), -s * 9) * t0;
          var lowY = double.infinity;
          for (final c in l.corners) {
            lowY = math.min(lowY, at.y + quatTurn(turn, c).y);
          }
          if (lowY < 0.02) at.y += 0.02 - lowY;
        }
      }
      final inv = upTurn.conjugated();
      final lp = quatTurn(inv, at - up);
      o[i * 3] = lp.x;
      o[i * 3 + 1] = lp.y;
      o[i * 3 + 2] = lp.z;
      turnKey(l.joint, i, (inv * turn)..normalize());
    }
  }
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: mv.duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: mv.events,
    rootOffset: mv.rootOffset,
    rootSpeed: mv.rootSpeed,
    places: places,
  );
}
