/// The beanbag family beside the classic round one (skater_objects.dart):
/// a teardrop, a giant corduroy lounger, a ribbed club chair, a nest
/// with a bolster, an inflatable ring chair, a soft cube and a wide
/// worn-leather round ([beanbagObjects]), with their colour slots and
/// colourways ([beanbagSlots], [beanbagColourways]: colourways.dart
/// reads them).
///
/// Each seat is one skin: rings of points from the floor up, over the
/// rim and down into the seat, so nothing cuts through anything (no
/// depth buffer). Straps, loops and handles stand a few mm off the skin
/// on a flat facet of it. Front is +z. Skins are 64 texels for 0.8 m
/// (beanbag_art.dart).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'photo_tiles.dart';

/// A point of a skin: column [j] round it (0 at the front, on through
/// +x), ring [r] along its profile.
typedef _At = Vector3 Function(int j, int r);

/// The quads of a skin between rings [from] and [to] ([keep]: only
/// these), flat facets. Texture: u across each panel from its seam
/// ([panel] columns a panel, the first seam at column [seam0]), in
/// metres over [m], or the whole panel over [fit] of the picture; v
/// along the profile from [from], or [vs] by ring. [planar]: laid flat
/// from above instead. [apex] closes ring [to] with a fan.
Mesh _skin(
  _At at,
  int sides,
  int from,
  int to, {
  bool Function(int j, int r)? keep,
  int panel = 1,
  int seam0 = 0,
  double m = 0.8,
  double? fit,
  List<double>? vs,
  Vector3? apex,
  bool planar = false,
}) {
  final b = MeshBuilder();
  void tri(
    Vector3 a,
    Vector3 c,
    Vector3 d,
    (double, double) ua,
    (double, double) uc,
    (double, double) ud,
  ) {
    final n = (c - a).cross(d - a);
    if (n.length < 1e-10) return;
    n.normalize();
    final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, ua.$1, ua.$2);
    b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, uc.$1, uc.$2);
    b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, ud.$1, ud.$2);
    b.triangle(i, i + 1, i + 2);
  }

  (double, double) uv(int j, int r, int p0) {
    final p = at(j, r);
    if (planar) return (p.x / m, p.z / m);
    var len = 0.0;
    for (var c = p0; c < j; c++) {
      len += (at(c + 1, r) - at(c, r)).length;
    }
    var u = len / m;
    if (fit != null) {
      var w = len;
      for (var c = j; c < p0 + panel; c++) {
        w += (at(c + 1, r) - at(c, r)).length;
      }
      u = w < 1e-9 ? 0 : fit * len / w;
    }
    if (vs != null) return (u, vs[r]);
    var v = 0.0;
    for (var k = from; k < r; k++) {
      v += (at(j, k + 1) - at(j, k)).length;
    }
    return (u, v / m);
  }

  for (var j = 0; j < sides; j++) {
    final p0 = seam0 + ((j - seam0) / panel).floor() * panel;
    for (var r = from; r < to; r++) {
      if (keep != null && !keep(j, r)) continue;
      final l0 = at(j, r), l1 = at(j + 1, r);
      final h0 = at(j, r + 1), h1 = at(j + 1, r + 1);
      final ul0 = uv(j, r, p0), ul1 = uv(j + 1, r, p0);
      final uh0 = uv(j, r + 1, p0), uh1 = uv(j + 1, r + 1, p0);
      tri(l0, l1, h1, ul0, ul1, uh1);
      tri(l0, h1, h0, ul0, uh1, uh0);
    }
    if (apex == null || (keep != null && !keep(j, to))) continue;
    final a = at(j, to), d = at(j + 1, to);
    final ua = uv(j, to, p0), ud = uv(j + 1, to, p0);
    final step = ((apex - a).length + (apex - d).length) / 2 / m;
    final uc = planar
        ? (apex.x / m, apex.z / m)
        : ((ua.$1 + ud.$1) / 2, (ua.$2 + ud.$2) / 2 + step);
    tri(a, d, apex, ua, ud, uc);
  }
  return b.build();
}

/// A point of a slumped ring: its front at ([zf], [yf]), its back at
/// ([zb], [yb]), [rx] to either side; [t] round from the front. [p]:
/// how late the height comes down toward the front (1: a tilted flat
/// ring; more: the sides stay up, a scoop). [sq]: 2 round, more squarer.
Vector3 _ring(
  double t,
  double zf,
  double yf,
  double zb,
  double yb,
  double rx, {
  double p = 1,
  double sq = 2,
}) {
  var s = math.sin(t), c = math.cos(t);
  final f = math.pow((1 + c) / 2, p).toDouble();
  if (sq != 2) {
    s = s.sign * math.pow(s.abs(), 2 / sq);
    c = c.sign * math.pow(c.abs(), 2 / sq);
  }
  return Vector3(rx * s, yb + (yf - yb) * f, (zf + zb) / 2 + (zf - zb) / 2 * c);
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// The middle of the upright facet between [a] and [b] (its lower
/// corners) at height [y], its outward normal and the turn that faces a
/// box out of it.
(Vector3, Vector3, double) _facet(Vector3 a, Vector3 b, double y) {
  final c = Vector3((a.x + b.x) / 2, y, (a.z + b.z) / 2);
  var n = Vector3(b.z - a.z, 0, a.x - b.x)..normalize();
  if (n.x * c.x + n.z * c.z < 0) n = -n;
  return (c, n, math.atan2(n.x, n.z));
}

/// A box lying on a facet ([f]: [_facet]): [dx] along it, [dy] up it,
/// its back [off] out of it.
void _onFacet(
  ShapeKit k,
  (Vector3, Vector3, double) f,
  double w,
  double h,
  double d,
  int colour,
  double dx,
  double dy,
  double off, {
  required String photo,
}) {
  final (c, n, turn) = f;
  final along = Vector3(math.cos(turn), 0, -math.sin(turn));
  final at = c + n * (off + d / 2) + along * dx;
  final rep = roomPhotos[photo]!.size / propTexels;
  k.box(
    w,
    h,
    d,
    colour,
    at.x,
    c.y + dy,
    at.z,
    turnY: turn,
    tex: photoTexId(photo),
    map: TexMap(rep, rep),
  );
}

const _white = 0xFFFFFFFF;

/// The other panels' shade, and a seat dip's two.
const _shade = 0xFFE6E4DE;
const _dip = 0xFFDCD8D2;
const _dipShade = 0xFFC8C4BE;

double _turn(int j, int sides) => j * 2 * math.pi / sides;
double _back(double t) => (1 - math.cos(t)) / 2;
T _of<T>(List<T> l, int j) => l[(j % l.length + l.length) % l.length];

// ------------------------------------------------------------ teardrop

const _pearSpread = <double>[0, 10, -6, 8, 0, -8, 6, 12, -4, 6];
const _pearLump = <double>[0, 6, 14, -6, 10, 0, 12, -8, 8, -4];

Vector3 _pear(int j, int r) {
  final t = _turn(j, 10);
  final w = _of(_pearSpread, j) / 1000, l = _of(_pearLump, j) / 1000;
  return switch (r) {
    0 => _ring(t, 0.43, 0.004, -0.43, 0.004, 0.43 + w / 2),
    1 => _ring(t, 0.50, 0.10, -0.50, 0.10, 0.49 + w),
    2 => _ring(t, 0.50, 0.24, -0.52, 0.30, 0.49 + w * 0.6),
    // (The seat: long and nearly level, the sides staying up round it.)
    3 => _ring(t, 0.36, 0.33, -0.53, 0.50 + l, 0.47, p: 1.6),
    4 => _ring(t, 0.10, 0.34, -0.52, 0.68 + l, 0.44, p: 2.4),
    5 => _ring(t, -0.06, 0.46, -0.50, 0.84, 0.40, p: 2.2),
    6 => _ring(t, -0.12, 0.70, -0.46, 0.96, 0.34, p: 1.5),
    _ => _ring(t, -0.16, 0.92, -0.38, 1.03, 0.22),
  };
}

/// The scoop: the front four panels from the lip to the back rest.
bool _pearScoop(int j, int r) =>
    r >= 2 && r <= 4 && (j <= 1 || j >= 8) && !(r == 2 && (j == 1 || j == 8));

void _pearShape(ShapeKit k) {
  final top = Vector3(0, 1.06, -0.27);
  for (final p in [0, 1]) {
    k.mesh(
      _skin(
        _pear,
        10,
        0,
        7,
        keep: (j, r) => j % 2 == p && !_pearScoop(j, r),
        apex: top,
      ),
      p == 0 ? _white : _shade,
      tex: 'bb_vinyl',
      map: const TexMap.mesh(),
    );
    k.mesh(
      _skin(_pear, 10, 0, 7, keep: (j, r) => j % 2 == p && _pearScoop(j, r)),
      p == 0 ? _dip : _dipShade,
      tex: 'bb_vinyl_dip',
      map: const TexMap.mesh(),
    );
  }
}

// ------------------------------------------------------------- lounger

const _loungeLump = <double>[0, 10, 22, 4, -8, 12, 0, 18, 6, -6, 14, 0, 8, 20];
const _strapScale = 1.013;
const _orange = 0xFFDC6E26;
const _brass = 0xFFC8A050;

Vector3 _lounge(int j, int r) {
  final t = _turn(j, 16), b = _back(t);
  final l = _of(_loungeLump, j) / 1000;
  Vector3 ring(double rx, double y, {double dz = 0}) =>
      _ring(t, rx * 0.74 + dz, y, -rx * 0.74 + dz, y, rx);
  return switch (r) {
    0 => ring(0.84, 0.004),
    1 => ring(0.93, 0.10),
    // (The strap's facet: upright, cinched a little.)
    2 => ring(0.925, 0.27),
    3 => ring(0.925, 0.37),
    4 => ring(0.945 + l / 2, 0.46),
    5 => ring(0.90 + l / 2, 0.60 + 0.02 * b),
    6 => ring(0.78, 0.70 + 0.03 * b + l),
    7 => ring(0.56, 0.76 + 0.04 * b + l / 2, dz: -0.01),
    _ => ring(0.32, 0.70 + 0.02 * b, dz: -0.03),
  };
}

/// The strap round the lounger: its facets a little out from the
/// lounger's own, between two heights.
Vector3 _strap(int j, int r) {
  final p = _lounge(j, 2);
  return Vector3(p.x * _strapScale, r == 0 ? 0.293 : 0.347, p.z * _strapScale);
}

void _loungeShape(ShapeKit k) {
  for (final p in [0, 1]) {
    k.mesh(
      _skin(_lounge, 16, 0, 7, panel: 2, keep: (j, r) => j ~/ 2 % 2 == p),
      p == 0 ? _white : _shade,
      tex: 'bb_cord',
      map: const TexMap.mesh(),
    );
    k.mesh(
      _skin(
        _lounge,
        16,
        7,
        8,
        panel: 2,
        keep: (j, r) => j ~/ 2 % 2 == p,
        apex: Vector3(0.1, 0.62, -0.05),
      ),
      p == 0 ? _dip : _dipShade,
      tex: 'bb_cord_dip',
      map: const TexMap.mesh(),
    );
  }
  final leather = roomPhotos['leather']!.size / propTexels;
  k.mesh(
    _skin(_strap, 16, 0, 1, panel: 16, m: leather),
    _orange,
    tex: photoTexId('leather'),
    map: const TexMap.mesh(),
  );
  // The strap's loop on the front right: a tab folded over a D ring.
  final f = _facet(_strap(1, 0), _strap(2, 0), 0.32);
  _onFacet(
    k,
    f,
    0.05,
    0.13,
    0.012,
    _orange,
    0,
    -0.025,
    0.002,
    photo: 'leather',
  );
  for (final dx in [-0.034, 0.034]) {
    _onFacet(
      k,
      f,
      0.01,
      0.06,
      0.008,
      _brass,
      dx,
      -0.115,
      0.004,
      photo: 'brass',
    );
  }
  _onFacet(k, f, 0.078, 0.01, 0.009, _brass, 0, -0.142, 0.0035, photo: 'brass');
  _onFacet(k, f, 0.078, 0.01, 0.009, _brass, 0, -0.082, 0.0035, photo: 'brass');
}

// ---------------------------------------------------------- club chair

const _clubSeat = 0.40;
const _sunYellow = 0xFFF0C030;

/// The rim's height round the tub: a low front, arms, a high back.
double _clubRim(double t) {
  final a = math.acos(math.cos(t)) * 180 / math.pi;
  return 0.43 + 0.19 * _smooth(28, 72, a) + 0.22 * _smooth(92, 165, a);
}

Vector3 _club(int j, int r) {
  final t = _turn(j, 20), rim = _clubRim(t);
  // (Every other column is a seam: pulled in, the ones between puffed.)
  final pull = j.isEven ? 0.024 : 0.0;
  Vector3 ring(double rad, double y, {double dz = 0}) =>
      Vector3(rad * math.sin(t), y, dz + rad * 0.97 * math.cos(t));
  return switch (r) {
    0 => ring(0.41 - pull / 2, 0.004),
    1 => ring(0.468 - pull, 0.09),
    2 => ring(0.472 - pull, 0.55 * rim),
    3 => ring(0.455 - pull, rim - 0.05),
    4 => ring(0.40 - pull, rim),
    5 => ring(
      0.335 - pull * 0.7,
      math.max(rim - 0.045, _clubSeat + 0.035),
      dz: 0.02,
    ),
    6 => ring(0.30, _clubSeat + 0.01, dz: 0.03),
    _ => ring(0.20, _clubSeat + 0.04, dz: 0.03),
  };
}

void _clubShape(ShapeKit k) {
  k.mesh(
    _skin(_club, 20, 0, 6, panel: 2, fit: 1),
    _white,
    tex: 'bb_rib',
    map: const TexMap.mesh(),
  );
  k.mesh(
    _skin(
      _club,
      20,
      6,
      7,
      planar: true,
      apex: Vector3(0, _clubSeat + 0.048, 0.04),
    ),
    _shade,
    tex: 'bb_nylon',
    map: const TexMap.mesh(),
  );
  // The carry loop on top of the back: webbing, standing off the rim.
  final y = _clubRim(math.pi) + 0.004;
  final z = _club(10, 4).z;
  final rep = roomPhotos['rib_navy']!.size / propTexels;
  final map = TexMap(rep, rep);
  final tex = photoTexId('rib_navy');
  for (final x in [-0.042, 0.042]) {
    k.box(0.012, 0.06, 0.04, _sunYellow, x, y + 0.03, z, tex: tex, map: map);
  }
  k.box(0.1, 0.014, 0.043, _sunYellow, 0, y + 0.06, z, tex: tex, map: map);
}

// ---------------------------------------------------------------- nest

const _nestLump = <double>[0, 8, -6, 10, 4, -8, 6];
const _mint = 0xFF58D8B0;

Vector3 _nest(int j, int r) {
  final t = _turn(j, 14);
  final a = math.acos(math.cos(t)) * 180 / math.pi;
  // How much bolster there is: all of it behind, none in front, its
  // ends rolled down at the sides.
  final b = _smooth(48, 122, a);
  final l = _of(_nestLump, j) / 1000 * b;
  Vector3 ring(double rad, double y, {double dz = 0}) =>
      Vector3(rad * math.sin(t), y, dz + rad * math.cos(t));
  double mix(double front, double behind) => front + (behind - front) * b;
  return switch (r) {
    0 => ring(0.455, 0.004),
    // (The side wall: upright, the handle lies on it.)
    1 => ring(0.485, 0.07),
    2 => ring(0.485, 0.33),
    3 => ring(mix(0.465, 0.45), 0.40),
    // The bolster's roll: out over the wall, its top, in over the seat.
    4 => ring(mix(0.43, 0.53), mix(0.418, 0.55 + l)),
    5 => ring(mix(0.37, 0.40), mix(0.428, 0.77 + l)),
    6 => ring(mix(0.29, 0.28), mix(0.43, 0.58 + l), dz: 0.01 * b),
    _ => ring(mix(0.19, 0.24), mix(0.425, 0.44), dz: 0.02),
  };
}

void _nestShape(ShapeKit k) {
  k.mesh(
    _skin(_nest, 14, 0, 3, panel: 14),
    _white,
    tex: 'bb_plush',
    map: const TexMap.mesh(),
  );
  // The top and the bolster, then the seat inside it a shade apart.
  k.mesh(
    _skin(_nest, 14, 3, 6, panel: 14),
    _white,
    tex: 'bb_plush',
    map: const TexMap.mesh(),
  );
  k.mesh(
    _skin(_nest, 14, 6, 7, planar: true, apex: Vector3(0, 0.415, 0.03)),
    _shade,
    tex: 'bb_plush_dip',
    map: const TexMap.mesh(),
  );
  // The side handle: a loop of the cloth sewn flat on the wall.
  final f = _facet(_nest(1, 1), _nest(2, 1), 0.2);
  for (final dx in [-0.045, 0.045]) {
    _onFacet(
      k,
      f,
      0.03,
      0.13,
      0.011,
      _mint,
      dx,
      -0.008,
      0.004,
      photo: 'jersey_brushed_brown',
    );
  }
  _onFacet(
    k,
    f,
    0.12,
    0.032,
    0.014,
    _mint,
    0,
    0.05,
    0.003,
    photo: 'jersey_brushed_brown',
  );
}

// ---------------------------------------------------------- ring chair

Vector3 _tube(int j, int r) {
  final t = _turn(j, 16), b = _back(t);
  // (The seat's pleats: a valley on every odd column.)
  final fold = j.isOdd ? -1.0 : 1.0;
  Vector3 ring(double rad, double y, {double dz = 0}) =>
      Vector3(rad * math.sin(t), y, dz + rad * math.cos(t));
  return switch (r) {
    0 => ring(0.40, 0.004),
    1 => ring(0.49, 0.06),
    2 => ring(0.49, 0.19),
    3 => ring(0.425, 0.25 + 0.01 * b),
    4 => ring(0.49, 0.31 + 0.03 * b),
    5 => ring(0.49 + 0.01 * b, 0.43 + 0.11 * b),
    6 => ring(0.42, 0.50 + 0.15 * b),
    7 => ring(0.345, 0.49 + 0.14 * b),
    8 => ring(0.26, 0.405 + 0.09 * b + 0.012 * fold, dz: 0.02),
    _ => ring(0.13, 0.35 + 0.03 * b + 0.007 * fold, dz: 0.03),
  };
}

void _tubeShape(ShapeKit k) {
  k.mesh(
    _skin(
      _tube,
      16,
      0,
      7,
      panel: 16,
      vs: const [0, 0.25, 0.7, 1.0, 1.25, 1.7, 2.0, 2.2],
    ),
    _white,
    tex: 'bb_tyre',
    map: const TexMap.mesh(),
  );
  k.mesh(
    _skin(
      _tube,
      16,
      7,
      9,
      panel: 2,
      seam0: 1,
      fit: 1,
      apex: Vector3(0, 0.335, 0.03),
    ),
    _white,
    tex: 'bb_quilt',
    map: const TexMap.mesh(),
  );
}

// ---------------------------------------------------------------- cube

const _cubeLump = <double>[
  0,
  6,
  14,
  4,
  -6,
  8,
  16,
  2,
  -4,
  10,
  12,
  0,
  6,
  -6,
  14,
  4,
];

Vector3 _cube(int j, int r) {
  final t = _turn(j, 16);
  final l = _of(_cubeLump, j) / 1000;
  // (Slumped: square at the top, rounder and wider at the floor.)
  Vector3 ring(double h, double y, double sq) =>
      _ring(t, h, y, -h, y, h, sq: sq);
  return switch (r) {
    0 => ring(0.385, 0.004, 3.0),
    1 => ring(0.435 + l / 2, 0.075, 3.0),
    2 => ring(0.42, 0.30, 3.6),
    3 => ring(0.385, 0.50 + l, 4.2),
    4 => ring(0.29, 0.575 + l / 2, 3.4),
    _ => ring(0.15, 0.585, 2.6),
  };
}

void _cubeShape(ShapeKit k) {
  for (final p in [0, 1]) {
    k.mesh(
      _skin(
        _cube,
        16,
        0,
        3,
        panel: 4,
        seam0: 2,
        keep: (j, r) => ((j - 2) / 4).floor() % 2 == p,
        vs: const [0.36, 0.45, 0.76, 1.0],
      ),
      p == 0 ? _white : _shade,
      tex: 'bb_print',
      map: const TexMap.mesh(),
    );
  }
  k.mesh(
    _skin(_cube, 16, 3, 5, planar: true, apex: Vector3(0.02, 0.555, -0.02)),
    _dip,
    tex: 'bb_print_top',
    map: const TexMap.mesh(),
  );
}

// ------------------------------------------------------- leather round

const _hideSpread = <double>[0, 14, -8, 10, 4, -10, 8, 16, -6, 6, 12, -4];
const _hideLump = <double>[0, 10, 4, -8, 14, 0, 12, -10, 8, 2, -6, 10];

Vector3 _hide(int j, int r) {
  final t = _turn(j, 12), b = _back(t);
  final w = _of(_hideSpread, j) / 1000, l = _of(_hideLump, j) / 1000;
  Vector3 ring(double rad, double y, {double dz = 0}) =>
      Vector3(rad * math.sin(t), y, dz + rad * math.cos(t));
  return switch (r) {
    0 => ring(0.55 + w / 2, 0.004),
    1 => ring(0.635 + w, 0.085),
    2 => ring(0.60 + w / 2, 0.21),
    3 => ring(0.51, 0.33 + 0.06 * b),
    4 => ring(0.38, 0.415 + 0.09 * b + l, dz: -0.01),
    _ => ring(0.23, 0.375 + 0.05 * b, dz: -0.03),
  };
}

void _hideShape(ShapeKit k) {
  for (final p in [0, 1]) {
    bool mine(int j, int r) => ((j - 1) / 2).floor() % 2 == p;
    k.mesh(
      _skin(_hide, 12, 0, 4, panel: 2, seam0: 1, keep: mine),
      p == 0 ? _white : _shade,
      tex: 'bb_leather',
      map: const TexMap.mesh(),
    );
    k.mesh(
      _skin(
        _hide,
        12,
        4,
        5,
        panel: 2,
        seam0: 1,
        keep: mine,
        apex: Vector3(0.02, 0.33, -0.05),
      ),
      p == 0 ? _dip : _dipShade,
      tex: 'bb_leather_dip',
      map: const TexMap.mesh(),
    );
  }
}

// ----------------------------------------------------------- catalogue

/// The beanbag family (sizes in cells of 0.5 m; a seat's spot is where
/// the hips go, 12 cm over the skin).
final beanbagObjects = <RoomObjectType>[
  // A teardrop of glossy vinyl, 1.07 m tall: a slumped back the panel
  // seams run up to, a scoop to sit in at the front.
  RoomObjectType(
    'skBeanbagPear',
    'Teardrop beanbag',
    'Seats',
    2,
    2,
    1.06,
    _pearShape,
    tags: const RoomTags(seats: [SeatSpot(0, 0.46, 0.12)]),
  ),
  // A giant corduroy lounger, 1.9 m by 1.4 m: a puffed top with a
  // shallow dip, a leather strap round its middle with a loop.
  RoomObjectType(
    'skBeanbagLounger',
    'Giant lounger',
    'Seats',
    4,
    3,
    0.83,
    _loungeShape,
    tags: const RoomTags(
      seats: [SeatSpot(-0.3, 0.84, 0.02), SeatSpot(0.34, 0.84, -0.02)],
    ),
  ),
  // A soft tub chair of puffed nylon panels, a seat cushion, a carry
  // loop on top of the back.
  RoomObjectType(
    'skBeanbagClub',
    'Club beanbag chair',
    'Seats',
    2,
    2,
    0.91,
    _clubShape,
    tags: const RoomTags(seats: [SeatSpot(0, 0.565, 0.06)]),
  ),
  // A plush drum with a rolled bolster round its back half and a handle
  // on its side.
  RoomObjectType(
    'skBeanbagNest',
    'Nest beanbag',
    'Seats',
    2,
    2,
    0.79,
    _nestShape,
    tags: const RoomTags(seats: [SeatSpot(0, 0.54, 0.05)]),
  ),
  // An inflatable chair: two fat dark rings, a quilted, pleated seat
  // dished into the top one, higher behind.
  RoomObjectType(
    'skBeanbagRing',
    'Inflatable ring chair',
    'Seats',
    2,
    2,
    0.65,
    _tubeShape,
    tags: const RoomTags(seats: [SeatSpot(0, 0.46, 0.04)]),
  ),
  // A slumped cube of printed canvas, gathered at its seams: a pouf to
  // sit on top of.
  RoomObjectType(
    'skBeanbagCube',
    'Soft cube',
    'Seats',
    2,
    2,
    0.6,
    _cubeShape,
    tags: const RoomTags(seats: [SeatSpot(0, 0.675, 0)]),
  ),
  // The round one in worn leather: wider and flatter (1.3 m across,
  // six big panels), so it has its own footprint and seat.
  RoomObjectType(
    'skBeanbagLeather',
    'Leather beanbag',
    'Seats',
    3,
    3,
    0.52,
    _hideShape,
    tags: const RoomTags(seats: [SeatSpot(0, 0.46, 0.02)]),
  ),
];

// ---------------------------------------------------------- colourways

/// The family's colour slots: each skin is a picture turned to its
/// slot's colour; straps, loops and handles are photo leather, webbing
/// and brass tinted by theirs.
const beanbagSlots = <String, List<ColourSlot>>{
  'skBeanbagPear': [
    ColourSlot(
      'fabric',
      [_white, _shade, _dip, _dipShade],
      textures: {'bb_vinyl', 'bb_vinyl_dip'},
    ),
  ],
  'skBeanbagLounger': [
    ColourSlot('trim', [_orange]),
    ColourSlot(
      'fabric',
      [_white, _shade, _dip, _dipShade],
      textures: {'bb_cord', 'bb_cord_dip'},
    ),
    ColourSlot('metal', [_brass]),
  ],
  'skBeanbagClub': [
    ColourSlot('trim', [_sunYellow]),
    ColourSlot('fabric', [_white, _shade], textures: {'bb_rib', 'bb_nylon'}),
  ],
  'skBeanbagNest': [
    ColourSlot('trim', [_mint]),
    ColourSlot(
      'fabric',
      [_white, _shade],
      textures: {'bb_plush', 'bb_plush_dip'},
    ),
  ],
  'skBeanbagRing': [
    ColourSlot('trim', [_white], textures: {'bb_tyre'}),
    ColourSlot('fabric', [_white], textures: {'bb_quilt'}),
  ],
  'skBeanbagCube': [
    ColourSlot(
      'fabric',
      [_white, _shade, _dip],
      textures: {'bb_print', 'bb_print_top'},
    ),
  ],
  'skBeanbagLeather': [
    ColourSlot(
      'fabric',
      [_white, _shade, _dip, _dipShade],
      textures: {'bb_leather', 'bb_leather_dip'},
    ),
  ],
};

/// The family's colourways after each one's own look (the look of its
/// reference: the one faithful colourway): bold pairings from the
/// inflatable-furniture, mall and '70s den palettes.
const beanbagColourways = <String, List<RoomColourway>>{
  'skBeanbagPear': [
    RoomColourway('hotMagenta', 'Hot magenta', colours: {'fabric': 0xFFE8389A}),
    RoomColourway('poolBlue', 'Swimming pool', colours: {'fabric': 0xFF28A4DC}),
    RoomColourway('acidLime', 'Acid lime', colours: {'fabric': 0xFF9CD82C}),
    RoomColourway(
      'safetyOrange',
      'Safety orange',
      colours: {'fabric': 0xFFF06A1E},
    ),
  ],
  'skBeanbagLounger': [
    RoomColourway(
      'plumTangerine',
      'Plum and tangerine',
      colours: {'fabric': 0xFF7A429C, 'trim': 0xFFF08A2A, 'metal': 0xFFE0C050},
    ),
    RoomColourway(
      'tealCoral',
      'Teal and coral',
      colours: {'fabric': 0xFF2E9C94, 'trim': 0xFFF06A6A, 'metal': 0xFFC8D0DA},
    ),
    RoomColourway(
      'mustardNavy',
      'Mustard and navy',
      colours: {'fabric': 0xFFDCA628, 'trim': 0xFF2A3A7A, 'metal': 0xFFC8D0DA},
    ),
    RoomColourway(
      'bubblegumLime',
      'Bubblegum and lime',
      colours: {'fabric': 0xFFE87AB0, 'trim': 0xFF8CD848, 'metal': 0xFFE0C050},
    ),
  ],
  'skBeanbagClub': [
    RoomColourway(
      'cherryAqua',
      'Cherry and aqua',
      colours: {'fabric': 0xFFD8303A, 'trim': 0xFF28C8C0},
    ),
    RoomColourway(
      'grapeLime',
      'Grape and lime',
      colours: {'fabric': 0xFF7A48C8, 'trim': 0xFFA8E038},
    ),
    RoomColourway(
      'tangerineTeal',
      'Tangerine and teal',
      colours: {'fabric': 0xFFF07A28, 'trim': 0xFF1E8C8C},
    ),
    RoomColourway(
      'graphite',
      'Graphite, red loop',
      colours: {'fabric': 0xFF44424E, 'trim': 0xFFE84A3A},
      muted: true,
    ),
  ],
  'skBeanbagNest': [
    RoomColourway(
      'orchidMint',
      'Orchid and mint',
      colours: {'fabric': 0xFFB85AD0, 'trim': 0xFF58D8B0},
    ),
    RoomColourway(
      'seafoamCoral',
      'Seafoam and coral',
      colours: {'fabric': 0xFF48C8A0, 'trim': 0xFFF0705A},
    ),
    RoomColourway(
      'sunsetGrape',
      'Sunset and grape',
      colours: {'fabric': 0xFFF0703A, 'trim': 0xFF6A3AA8},
    ),
  ],
  'skBeanbagRing': [
    RoomColourway(
      'limeGrape',
      'Lime on grape',
      colours: {'fabric': 0xFF9CE03A, 'trim': 0xFF4A2A7A},
    ),
    RoomColourway(
      'cyanNavy',
      'Cyan on navy',
      colours: {'fabric': 0xFF30C8E8, 'trim': 0xFF1E2A5A},
    ),
    RoomColourway(
      'pinkTeal',
      'Pink on teal',
      colours: {'fabric': 0xFFF05AA0, 'trim': 0xFF1E6E72},
    ),
    RoomColourway(
      'tangerineCherry',
      'Tangerine on cherry',
      colours: {'fabric': 0xFFF08A2A, 'trim': 0xFF7A1E30},
    ),
  ],
  'skBeanbagCube': [
    RoomColourway('limeZest', 'Lime zest', colours: {'fabric': 0xFFB4E040}),
    RoomColourway(
      'ultraviolet',
      'Ultraviolet',
      colours: {'fabric': 0xFF9A6AE8},
    ),
    RoomColourway('lagoon', 'Lagoon', colours: {'fabric': 0xFF30C0C8}),
    RoomColourway('flamingo', 'Flamingo', colours: {'fabric': 0xFFF06AA0}),
  ],
  'skBeanbagLeather': [
    RoomColourway('oxblood', 'Oxblood', colours: {'fabric': 0xFF8C2028}),
    RoomColourway(
      'bottleGreen',
      'Bottle green',
      colours: {'fabric': 0xFF1E6A48},
    ),
    RoomColourway('cobaltHide', 'Cobalt hide', colours: {'fabric': 0xFF2A4A9A}),
    RoomColourway(
      'mustardHide',
      'Mustard hide',
      colours: {'fabric': 0xFFC89428},
    ),
  ],
};
