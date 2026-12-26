/// Adventure dressing ([adventureObjects]), from the owner's JRPG
/// pictures (2026-12-26): a treasure chest whose lid opens on gold, a
/// standing brazier and a campfire that light the place, a stone well,
/// a hay heap, a hand cart and a banner on a pole; then a wall torch, a
/// lantern, a wooden scaffold and warning posts for a dungeon, a
/// crystal ball and a round counter for a shop and a thatched hut for a
/// farm; with their colour slots and colourways ([adventureSlots],
/// [adventureColourways]).
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. A chest's lid is its own
/// part on a hinge (`lid`); a fire's flames are a glowing part shown
/// only while it is on. Each stands on y = 0, its footprint centred on
/// the origin; nothing runs through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _wood = 'np_boards', _stone = 'nt_rock', _cloth = 'ph_nylon_crinkle';
const _iron = 'ph_gunmetal', _straw = 'nt_frond';

typedef _Tones = ({int light, int mid, int dark});

// (Chest and cart boards.)
const _Tones _oak = (light: 0xFFD8A070, mid: 0xFFB07848, dark: 0xFF744840);
// (Iron bands, a brazier's bowl.)
const _Tones _band = (light: 0xFF8C8CA0, mid: 0xFF5C5C74, dark: 0xFF3C3850);
// (Brass: a lock plate, studs, coins.)
const _Tones _brass = (light: 0xFFFFE08C, mid: 0xFFF2B43C, dark: 0xFFB8743C);
// (Cut stone.)
const _Tones _ash = (light: 0xFFDCD4C8, mid: 0xFFB4ACA8, dark: 0xFF7C748C);
// (Roof tiles, a banner's cloth.)
const _Tones _red = (light: 0xFFF08C70, mid: 0xFFD45C4C, dark: 0xFF8C3444);
// (A banner's border.)
const _Tones _trim = (light: 0xFFFFF0C0, mid: 0xFFF2D880, dark: 0xFFB89858);
// (Hay.)
const _Tones _hay = (light: 0xFFF6DC84, mid: 0xFFE0B850, dark: 0xFFA87C40);
const _flameHot = 0xFFFFE890, _flame = 0xFFFF9C3C, _flameLow = 0xFFE4543C;
const _coal = 0xFF3A2C34, _dark = 0xFF2A2434, _water = 0xFF2C4C6C;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as parts of [group]: glowing with
/// [lit], shown only in [states] if given.
void _buildAs(
  ShapeKit k,
  String group,
  void Function(NtKit n) make, {
  bool lit = false,
  Set<String>? states,
}) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(
      ShapePart(
        group,
        p.mesh,
        p.colour,
        p.transform,
        tex: lit ? null : p.tex,
        altTex: lit ? null : p.altTex,
        map: lit ? null : p.map,
        lit: lit,
        inStates: states,
      ),
    );
  }
}

NtRing _r(
  double y,
  double r,
  int c,
  String? tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double rough = 0,
  double square = 0,
  double turn = 0,
  int lobes = 0,
  double lobe = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  rough: rough,
  square: square,
  turn: turn,
  lobes: lobes,
  lobe: lobe,
  tex: tex,
);

void _quad(
  NtKit n,
  Vector3 a,
  Vector3 b,
  Vector3 c,
  Vector3 e,
  int col,
  String? tex,
) {
  n.tri(a, b, c, col, tex: tex, ua: (0, 0), ub: (1, 0), uc: (1, 1));
  n.tri(a, c, e, col, tex: tex, ua: (0, 0), ub: (1, 1), uc: (0, 1));
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]): its long sides
/// in [side], its ends in [ends] (or [side]), its top in [top] (none if
/// null) and, with [under], its underside.
void _box(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  int side,
  int? top,
  String? tex, {
  bool under = false,
  int? ends,
}) {
  final e = ends ?? side;
  _quad(
    n,
    Vector3(x0, y0, z1),
    Vector3(x1, y0, z1),
    Vector3(x1, y1, z1),
    Vector3(x0, y1, z1),
    side,
    tex,
  );
  _quad(
    n,
    Vector3(x1, y0, z0),
    Vector3(x0, y0, z0),
    Vector3(x0, y1, z0),
    Vector3(x1, y1, z0),
    side,
    tex,
  );
  _quad(
    n,
    Vector3(x1, y0, z1),
    Vector3(x1, y0, z0),
    Vector3(x1, y1, z0),
    Vector3(x1, y1, z1),
    e,
    tex,
  );
  _quad(
    n,
    Vector3(x0, y0, z0),
    Vector3(x0, y0, z1),
    Vector3(x0, y1, z1),
    Vector3(x0, y1, z0),
    e,
    tex,
  );
  if (top != null) {
    _quad(
      n,
      Vector3(x0, y1, z1),
      Vector3(x1, y1, z1),
      Vector3(x1, y1, z0),
      Vector3(x0, y1, z0),
      top,
      tex,
    );
  }
  if (under) {
    _quad(
      n,
      Vector3(x0, y0, z0),
      Vector3(x1, y0, z0),
      Vector3(x1, y0, z1),
      Vector3(x0, y0, z1),
      side,
      tex,
    );
  }
}

// ---------------------------------------------------------------- chest

const _chW = 0.42, _chD = 0.27, _chH = 0.34;

/// A treasure chest, 0.84 m wide, 0.54 m deep and 0.56 m tall with its
/// lid shut: a boarded box in iron bands with a brass lock plate, open
/// at the top on a dark inside; its arched lid is its own part (`lid`),
/// hinged along the back; a heap of coins shows while it is `open`.
void _chest(ShapeKit k) {
  const t = _oak, b = _band, g = _brass;
  _build(k, (n) {
    _box(
      n,
      -_chW,
      0,
      -_chD,
      _chW,
      _chH,
      _chD,
      t.mid,
      null,
      _wood,
      ends: t.dark,
    );
    // (Its rim, and the dark inside: four walls and a floor.)
    const in0 = 0.035, fy = 0.14;
    final xi = _chW - in0, zi = _chD - in0;
    _quad(
      n,
      Vector3(-_chW, _chH, _chD),
      Vector3(_chW, _chH, _chD),
      Vector3(xi, _chH, zi),
      Vector3(-xi, _chH, zi),
      t.light,
      _wood,
    );
    _quad(
      n,
      Vector3(_chW, _chH, -_chD),
      Vector3(-_chW, _chH, -_chD),
      Vector3(-xi, _chH, -zi),
      Vector3(xi, _chH, -zi),
      t.light,
      _wood,
    );
    _quad(
      n,
      Vector3(_chW, _chH, _chD),
      Vector3(_chW, _chH, -_chD),
      Vector3(xi, _chH, -zi),
      Vector3(xi, _chH, zi),
      t.light,
      _wood,
    );
    _quad(
      n,
      Vector3(-_chW, _chH, -_chD),
      Vector3(-_chW, _chH, _chD),
      Vector3(-xi, _chH, zi),
      Vector3(-xi, _chH, -zi),
      t.light,
      _wood,
    );
    _quad(
      n,
      Vector3(xi, fy, zi),
      Vector3(-xi, fy, zi),
      Vector3(-xi, _chH, zi),
      Vector3(xi, _chH, zi),
      _dark,
      null,
    );
    _quad(
      n,
      Vector3(-xi, fy, -zi),
      Vector3(xi, fy, -zi),
      Vector3(xi, _chH, -zi),
      Vector3(-xi, _chH, -zi),
      _dark,
      null,
    );
    _quad(
      n,
      Vector3(xi, fy, -zi),
      Vector3(xi, fy, zi),
      Vector3(xi, _chH, zi),
      Vector3(xi, _chH, -zi),
      _dark,
      null,
    );
    _quad(
      n,
      Vector3(-xi, fy, zi),
      Vector3(-xi, fy, -zi),
      Vector3(-xi, _chH, -zi),
      Vector3(-xi, _chH, zi),
      _dark,
      null,
    );
    _quad(
      n,
      Vector3(-xi, fy, zi),
      Vector3(xi, fy, zi),
      Vector3(xi, fy, -zi),
      Vector3(-xi, fy, -zi),
      _dark,
      null,
    );
    // (Two iron bands up the front and back, proud of the boards, and
    // the lock plate between them.)
    for (final x in const [-0.27, 0.27]) {
      for (final z in const [1.0, -1.0]) {
        final z0 = z > 0 ? _chD : -_chD - 0.012;
        _box(
          n,
          x - 0.035,
          0,
          z0,
          x + 0.035,
          _chH,
          z0 + 0.012,
          b.mid,
          b.light,
          _iron,
          ends: b.dark,
        );
      }
    }
    _box(
      n,
      -0.06,
      0.2,
      _chD,
      0.06,
      _chH,
      _chD + 0.014,
      g.mid,
      g.light,
      null,
      ends: g.dark,
    );
  });
  // (The lid: an arch of five boards from the front edge over to the
  // back, its two ends closed, two bands over it.)
  k.movable(
    'lid',
    Movable(Vector3(0, _chH, -_chD), axis: Vector3(1, 0, 0), angle: -1.75),
  );
  _buildAs(k, 'lid', (n) {
    const steps = 5, rise = 0.21;
    Vector3 at(double x, int i, [double out = 0]) {
      final a = math.pi * i / steps;
      return Vector3(
        x,
        _chH + 0.004 + math.sin(a) * (rise + out),
        math.cos(a) * (_chD + out),
      );
    }

    for (var i = 0; i < steps; i++) {
      final col = i < 2 ? t.mid : (i == 2 ? t.light : t.mid);
      _quad(
        n,
        at(-_chW, i),
        at(_chW, i),
        at(_chW, i + 1),
        at(-_chW, i + 1),
        col,
        _wood,
      );
      // (Its underside, seen when it is open.)
      _quad(
        n,
        at(_chW, i),
        at(-_chW, i),
        at(-_chW, i + 1),
        at(_chW, i + 1),
        _dark,
        null,
      );
      for (final x in const [-0.27, 0.27]) {
        _quad(
          n,
          at(x - 0.035, i, 0.012),
          at(x + 0.035, i, 0.012),
          at(x + 0.035, i + 1, 0.012),
          at(x - 0.035, i + 1, 0.012),
          i < 3 ? b.mid : b.dark,
          _iron,
        );
      }
    }
    // (Its ends: fans.)
    final mid = Vector3(0, _chH + 0.004, 0);
    for (var i = 0; i < steps; i++) {
      n.tri(
        Vector3(_chW, mid.y, 0),
        at(_chW, i),
        at(_chW, i + 1),
        t.dark,
        tex: _wood,
      );
      n.tri(
        Vector3(-_chW, mid.y, 0),
        at(-_chW, i + 1),
        at(-_chW, i),
        t.dark,
        tex: _wood,
      );
    }
  });
  // (The coins: a low heap inside, only while it stands open.)
  _buildAs(
    k,
    'body',
    (n) => n.skin(
      [
        _r(0.14, 0.33, g.dark, null, rz: 0.2, rough: 0.1, square: 0.5),
        _r(0.24, 0.26, g.mid, null, rz: 0.15, rough: 0.18, turn: 0.5),
        _r(0.3, 0.14, g.light, null, rz: 0.09, rough: 0.2),
      ],
      8,
      seed: 41,
      apex: 0.33,
    ),
    states: const {'open'},
  );
}

// ---------------------------------------------------------------- fires

/// Flames [h] tall and [r] wide standing on [y]: one tall licking
/// tongue, red at its foot and hot at its tip, and two small ones
/// beside it, clear of it.
void _flames(
  NtKit n,
  double y,
  double r,
  double h, {
  double oz = 0,
  bool small = true,
}) {
  n.skin(
    [
      _r(y, r * 0.78, _flameLow, null, rough: 0.1, cz: oz),
      _r(y + h * 0.16, r, _flameLow, null, rough: 0.18, turn: 0.5, cz: oz),
      _r(
        y + h * 0.36,
        r * 0.84,
        _flame,
        null,
        rough: 0.2,
        cx: r * 0.12,
        cz: oz,
      ),
      _r(
        y + h * 0.56,
        r * 0.56,
        _flame,
        null,
        rough: 0.22,
        cx: -r * 0.14,
        cz: oz,
        turn: 0.5,
      ),
      _r(
        y + h * 0.76,
        r * 0.3,
        _flameHot,
        null,
        rough: 0.25,
        cx: r * 0.1,
        cz: oz,
      ),
    ],
    6,
    seed: 71,
    apex: y + h,
  );
  if (!small) return;
  for (final (i, f) in const [1.0, -1.0].indexed) {
    final c = r * 1.5 * 0.7071 * f;
    n.skin(
      [
        _r(y, r * 0.27, _flameLow, null, cx: c, cz: c, rough: 0.08),
        _r(y + h * (0.16 - i * 0.04), r * 0.24, _flame, null, cx: c, cz: c),
      ],
      4,
      seed: 73 + i,
      apex: y + h * (0.4 - i * 0.1),
    );
  }
}

/// A standing brazier, 0.72 m across and 1.1 m to its rim: an iron bowl
/// of coals on three legs; flames while it is on.
void _brazier(ShapeKit k) {
  const b = _band;
  _build(k, (n) {
    // (Three legs in short lengths, splayed a little wider at the
    // foot; the bowl's underside rests on their tops.)
    for (var i = 0; i < 3; i++) {
      final a = i * 2 * math.pi / 3 + 0.3;
      for (var j = 0; j < 3; j++) {
        const r = 0.24;
        final x = math.sin(a) * r, z = math.cos(a) * r;
        _box(
          n,
          x - 0.03,
          j * 0.86 / 3,
          z - 0.03,
          x + 0.03,
          (j + 1) * 0.86 / 3,
          z + 0.03,
          j.isEven ? b.mid : b.light,
          null,
          _iron,
          ends: b.dark,
        );
      }
    }
    n.skin(
      [
        _r(0.862, 0.3, b.dark, _iron),
        _r(0.95, 0.34, b.mid, _iron),
        _r(1.08, 0.36, b.mid, _iron),
        _r(1.1, 0.36, b.light, _iron),
        _r(1.1, 0.33, b.light, _iron),
        _r(1.04, 0.31, _coal, null, rough: 0.05),
      ],
      9,
      seed: 3,
      apex: 1.06,
    );
    // (A ring tying the legs, in three flat bars: each from one leg's
    // side to the next one's, touching them and no more.)
    for (var i = 0; i < 3; i++) {
      Vector3 leg(int j) {
        final a = j * 2 * math.pi / 3 + 0.3;
        return Vector3(math.sin(a) * 0.24, 0.42, math.cos(a) * 0.24);
      }

      final from = leg(i), to = leg(i + 1);
      final dir = (to - from).normalized();
      n.strip(
        [from + dir * 0.046, to - dir * 0.046],
        const [0.022, 0.022],
        Vector3(0, 1, 0),
        i == 0 ? b.light : b.mid,
        tex: _iron,
      );
    }
    // (The bowl's underside, over the legs.)
    n.skin([_r(0.862, 0.3, b.dark, _iron)], 9, apex: 0.861);
  });
  _buildAs(
    k,
    'glow',
    (n) => _flames(n, 1.068, 0.17, 0.52),
    lit: true,
    states: const {'on'},
  );
}

/// A campfire, 1 m across: a ring of stones round ash and four logs
/// laid in toward the middle; flames while it is on.
void _campfire(ShapeKit k) {
  const s = _ash, t = _oak;
  _build(k, (n) {
    for (var i = 0; i < 8; i++) {
      final a = i * 2 * math.pi / 8;
      final x = math.sin(a) * 0.4, z = math.cos(a) * 0.4;
      n.skin(
        [
          _r(0, 0.1, s.dark, _stone, cx: x, cz: z, rough: 0.16),
          _r(
            0.07 + (i % 3) * 0.015,
            0.075,
            [s.mid, s.light, s.mid][i % 3],
            _stone,
            cx: x,
            cz: z,
            rough: 0.2,
            turn: 0.5,
          ),
        ],
        6,
        seed: 51 + i,
        apex: 0.12 + (i % 2) * 0.02,
      );
    }
    // (Ash, then the logs: each from the ring in toward the heart,
    // stopping short of the flames and of each other.)
    n.skin([_r(0.004, 0.27, _coal, null, rough: 0.1)], 8, seed: 9, apex: 0.03);
    _box(
      n,
      0.15,
      0.034,
      -0.04,
      0.3,
      0.11,
      0.04,
      t.mid,
      t.light,
      _wood,
      ends: t.dark,
    );
    _box(
      n,
      -0.3,
      0.034,
      -0.04,
      -0.15,
      0.11,
      0.04,
      t.mid,
      t.light,
      _wood,
      ends: t.dark,
    );
    _box(
      n,
      -0.04,
      0.034,
      0.15,
      0.04,
      0.11,
      0.3,
      t.dark,
      t.mid,
      _wood,
      ends: t.mid,
    );
    _box(
      n,
      -0.04,
      0.034,
      -0.3,
      0.04,
      0.11,
      -0.15,
      t.dark,
      t.mid,
      _wood,
      ends: t.mid,
    );
  });
  _buildAs(
    k,
    'glow',
    (n) => _flames(n, 0.034, 0.115, 0.62),
    lit: true,
    states: const {'on'},
  );
}

// ----------------------------------------------------------------- well

/// A stone well, 1.5 m across and 2.3 m to its roof's ridge: a round
/// wall on dark water, two posts, a little tiled roof and a bucket on
/// its rope.
void _well(ShapeKit k) => _build(k, (n) {
  const s = _ash, t = _oak, r = _red;
  n.skin(
    [
      _r(0, 0.66, s.dark, _stone, rough: 0.04),
      _r(0.3, 0.63, s.mid, _stone, rough: 0.04, turn: 0.5),
      _r(0.6, 0.63, s.mid, _stone, rough: 0.04),
      _r(0.78, 0.65, s.light, _stone),
      _r(0.8, 0.62, s.light, _stone),
      _r(0.8, 0.48, s.light, _stone),
      _r(0.4, 0.47, s.dark, _stone),
      _r(0.38, 0.47, _water, null),
    ],
    10,
    seed: 15,
    apex: 0.38,
    m: 0.7,
  );
  for (final x in const [-0.71, 0.71]) {
    _box(
      n,
      x - 0.045,
      0,
      -0.045,
      x + 0.045,
      1.86,
      0.045,
      t.mid,
      null,
      _wood,
      ends: t.dark,
    );
  }
  // (The beam the rope turns on, between the posts.)
  _box(
    n,
    -0.665,
    1.5,
    -0.03,
    0.665,
    1.56,
    0.03,
    t.dark,
    t.mid,
    _wood,
    under: true,
  );
  // (The roof: two slopes, a face under each, its two gables.)
  const y0 = 1.86, y1 = 2.3, hx = 0.88, hz = 0.5;
  for (final z in const [1.0, -1.0]) {
    final a = Vector3(-hx, y0, hz * z), b = Vector3(hx, y0, hz * z);
    final r0 = Vector3(-hx, y1, 0), r1 = Vector3(hx, y1, 0);
    if (z > 0) {
      _quad(n, a, b, r1, r0, r.light, _stone);
      _quad(n, b, a, r0, r1, r.dark, _stone);
    } else {
      _quad(n, b, a, r0, r1, r.mid, _stone);
      _quad(n, a, b, r1, r0, r.dark, _stone);
    }
  }
  for (final x in const [1.0, -1.0]) {
    final a = Vector3(hx * x, y0, hz), b = Vector3(hx * x, y0, -hz);
    final top = Vector3(hx * x, y1, 0);
    if (x > 0) {
      n.tri(a, b, top, t.light, tex: _wood);
    } else {
      n.tri(b, a, top, t.light, tex: _wood);
    }
  }
  // (The rope and the bucket, hanging over the middle.)
  _box(n, -0.01, 1.0, -0.01, 0.01, 1.5, 0.01, _trim.dark, null, null);
  n.skin(
    [
      _r(0.78, 0.085, t.dark, _wood),
      _r(1.0, 0.115, t.mid, _wood),
      _r(1.0, 0.095, t.light, _wood),
      _r(0.9, 0.09, _dark, null),
    ],
    7,
    apex: 0.9,
  );
});

// ------------------------------------------------------------------ hay

/// A hay heap, 1.5 m across and 1.05 m tall: a rough rounded pile, a
/// few stalks standing out of it.
void _hayHeap(ShapeKit k) => _build(k, (n) {
  const h = _hay;
  n.skin(
    [
      _r(0, 0.74, h.dark, _straw, rz: 0.66, rough: 0.1, lobes: 5, lobe: 0.05),
      _r(0.3, 0.7, h.mid, _straw, rz: 0.62, rough: 0.12, turn: 0.5),
      _r(0.62, 0.52, h.mid, _straw, rz: 0.47, rough: 0.2, cx: 0.05),
      _r(
        0.86,
        0.3,
        h.light,
        _straw,
        rz: 0.27,
        rough: 0.24,
        turn: 0.5,
        cx: 0.09,
      ),
    ],
    9,
    seed: 23,
    apex: 1.02,
    m: 0.5,
  );
  for (var i = 0; i < 7; i++) {
    final a = i * 2 * math.pi / 7 + 0.4;
    final dir = Vector3(math.sin(a), 0, math.cos(a));
    final side = Vector3(math.cos(a), 0, -math.sin(a));
    final y = 0.25 + (i % 3) * 0.24;
    final r = 0.72 - y * 0.42;
    final root = dir * (r * 0.9) + Vector3(0, y, 0);
    n.strip(
      [root, root + dir * 0.16 + Vector3(0, 0.03 + (i % 2) * 0.06, 0)],
      [0.014, 0],
      side,
      i.isEven ? h.light : h.mid,
      tex: _straw,
    );
  }
});

// ----------------------------------------------------------------- cart

/// A wheel standing in the y-z plane at ([x], [y], [z]), [r] across
/// its rim and [half] thick either side: an iron tyre, a boarded face
/// each side, a hub.
void _wheel(NtKit n, double x, double y, double z, double r, double half) {
  const t = _oak, b = _band;
  const sides = 10;
  Vector3 p(int i, double rr, double dx) {
    final a = i * 2 * math.pi / sides;
    return Vector3(x + dx, y + math.cos(a) * rr, z + math.sin(a) * rr);
  }

  for (var i = 0; i < sides; i++) {
    // (The tyre; then each face as a fan, light and dark boards.)
    _quad(
      n,
      p(i, r, half),
      p(i, r, -half),
      p(i + 1, r, -half),
      p(i + 1, r, half),
      i < sides ~/ 2 ? b.mid : b.dark,
      _iron,
    );
    final col = i.isEven ? t.mid : t.light;
    n.tri(
      Vector3(x + half, y, z),
      p(i + 1, r, half),
      p(i, r, half),
      col,
      tex: _wood,
    );
    n.tri(
      Vector3(x - half, y, z),
      p(i, r, -half),
      p(i + 1, r, -half),
      col,
      tex: _wood,
    );
  }
  // (The hub, proud of the outer face.)
  final out = x > 0 ? 1.0 : -1.0;
  for (var i = 0; i < sides; i += 2) {
    final a = p(i, r * 0.2, out * (half + 0.03));
    final c = p(i + 2, r * 0.2, out * (half + 0.03));
    final m = Vector3(x + out * (half + 0.03), y, z);
    if (out > 0) {
      n.tri(m, c, a, b.light, tex: _iron);
      _quad(
        n,
        p(i, r * 0.2, half),
        a,
        c,
        p(i + 2, r * 0.2, half),
        b.mid,
        _iron,
      );
    } else {
      n.tri(m, a, c, b.light, tex: _iron);
      _quad(
        n,
        a,
        p(i, r * 0.2, -half),
        p(i + 2, r * 0.2, -half),
        c,
        b.mid,
        _iron,
      );
    }
  }
}

/// A hand cart, 2.1 m long with its shafts and 1.2 m across its wheels:
/// a boarded bed with low sides on two wheels, two shafts to the front
/// and a leg under them to stand it level.
void _cart(ShapeKit k) => _build(k, (n) {
  const t = _oak;
  const y = 0.52;
  // (The bed: a floor and four low sides, open on top.)
  _box(
    n,
    -0.42,
    y,
    -0.7,
    0.42,
    y + 0.05,
    0.55,
    t.dark,
    t.mid,
    _wood,
    under: true,
  );
  _box(
    n,
    -0.42,
    y + 0.05,
    -0.7,
    -0.38,
    y + 0.3,
    0.55,
    t.mid,
    t.light,
    _wood,
    ends: t.dark,
  );
  _box(
    n,
    0.38,
    y + 0.05,
    -0.7,
    0.42,
    y + 0.3,
    0.55,
    t.mid,
    t.light,
    _wood,
    ends: t.dark,
  );
  _box(n, -0.38, y + 0.05, -0.7, 0.38, y + 0.3, -0.66, t.mid, t.light, _wood);
  _box(n, -0.38, y + 0.05, 0.51, 0.38, y + 0.22, 0.55, t.mid, t.light, _wood);
  // (The wheels, clear of the bed's sides.)
  for (final x in const [-0.52, 0.52]) {
    _wheel(n, x, 0.42, -0.1, 0.42, 0.035);
  }
  // (The shafts, forward from under the bed, and the leg.)
  for (final x in const [-0.34, 0.34]) {
    _box(
      n,
      x - 0.03,
      y - 0.06,
      0.55,
      x + 0.03,
      y,
      1.4,
      t.mid,
      t.light,
      _wood,
      under: true,
      ends: t.dark,
    );
  }
  _box(
    n,
    -0.37,
    y - 0.06,
    1.3,
    0.37,
    y - 0.1,
    1.36,
    t.dark,
    null,
    _wood,
    under: true,
  );
  _box(n, -0.03, 0, 0.36, 0.03, y, 0.42, t.dark, null, _wood);
});

// --------------------------------------------------------------- banner

/// A banner on a pole, 3.2 m tall: a long blank cloth with a border
/// and a forked foot, hung from a crossbar.
void _banner(ShapeKit k) => _build(k, (n) {
  const t = _oak, c = _red, e = _trim;
  // (The pole in short lengths, and a stone collar round its foot.)
  for (var j = 0; j < 7; j++) {
    _box(
      n,
      -0.04,
      j * 3.1 / 7,
      -0.04,
      0.04,
      (j + 1) * 3.1 / 7,
      0.04,
      t.mid,
      j == 6 ? t.light : null,
      _wood,
      ends: t.dark,
    );
  }
  n.skin(
    [
      _r(0, 0.2, _ash.dark, _stone, rough: 0.06),
      _r(0.16, 0.13, _ash.mid, _stone, rough: 0.06),
      _r(0.16, 0.07, _ash.light, _stone),
    ],
    6,
    seed: 5,
  );
  n.skin(
    [_r(3.1, 0.06, _brass.mid, null), _r(3.16, 0.05, _brass.light, null)],
    6,
    apex: 3.22,
  );
  // (The crossbar, in front of the pole.)
  _box(
    n,
    -0.42,
    2.9,
    0.04,
    0.42,
    2.95,
    0.08,
    t.dark,
    t.mid,
    _wood,
    under: true,
  );
  // (The cloth, a face each side: a border stripe down each edge, the
  // field between, a forked foot.)
  const top = 2.9, foot = 1.35, fork = 1.1, z = 0.06;
  const xs = [-0.38, -0.3, 0.3, 0.38];
  for (final f in const [1.0, -1.0]) {
    final zz = z + f * 0.004;
    for (var i = 0; i < 3; i++) {
      final col = i == 1 ? (f > 0 ? c.mid : c.dark) : (f > 0 ? e.mid : e.dark);
      final a = Vector3(xs[i], foot, zz), b = Vector3(xs[i + 1], foot, zz);
      final a1 = Vector3(xs[i], top, zz), b1 = Vector3(xs[i + 1], top, zz);
      if (f > 0) {
        _quad(n, a, b, b1, a1, col, _cloth);
      } else {
        _quad(n, b, a, a1, b1, col, _cloth);
      }
    }
    // (The two tails.)
    for (final s in const [1.0, -1.0]) {
      final a = Vector3(0, foot, zz), b = Vector3(0.38 * s, foot, zz);
      final tip = Vector3(0.3 * s, fork, zz);
      if ((s > 0) == (f > 0)) {
        n.tri(a, tip, b, f > 0 ? c.light : c.dark, tex: _cloth);
      } else {
        n.tri(a, b, tip, f > 0 ? c.light : c.dark, tex: _cloth);
      }
    }
  }
});

// ------------------------------------------------- dungeon, shop, farm

const _Tones _glass = (light: 0xFFFFF0B0, mid: 0xFFFFC860, dark: 0xFFE89040);
const _Tones _orb = (light: 0xFFE0FCFF, mid: 0xFF8CE0F0, dark: 0xFF5090D8);
const _Tones _warn = (light: 0xFFFFE070, mid: 0xFFF2C43C, dark: 0xFFB8843C);
const _Tones _plaster = (light: 0xFFFFF0CC, mid: 0xFFF0D8A4, dark: 0xFFC09C78);
const _Tones _velvet = (light: 0xFFC878C8, mid: 0xFF9048A0, dark: 0xFF5C3074);

/// A wall torch, its flame 1.65 m up: an iron plate on the wall behind
/// it (the object's back edge), an arm, a wooden shaft in an iron cup;
/// a flame while it is on.
void _wallTorch(ShapeKit k) {
  const b = _band, t = _oak;
  const z = -0.08;
  _build(k, (n) {
    // (The plate on the wall, the arm out from it to the shaft's back.)
    _box(
      n,
      -0.06,
      1.16,
      -0.245,
      0.06,
      1.46,
      -0.225,
      b.mid,
      b.light,
      _iron,
      under: true,
      ends: b.dark,
    );
    _box(
      n,
      -0.015,
      1.29,
      -0.225,
      0.015,
      1.32,
      z - 0.026,
      b.dark,
      b.mid,
      _iron,
      under: true,
    );
    _box(
      n,
      -0.025,
      1.12,
      z - 0.025,
      0.025,
      1.34,
      z + 0.025,
      t.dark,
      null,
      _wood,
      under: true,
      ends: t.mid,
    );
    _box(
      n,
      -0.025,
      1.34,
      z - 0.025,
      0.025,
      1.55,
      z + 0.025,
      t.mid,
      null,
      _wood,
      ends: t.dark,
    );
    n.skin(
      [
        _r(1.55, 0.04, b.dark, _iron, cz: z),
        _r(1.63, 0.075, b.mid, _iron, cz: z),
        _r(1.65, 0.075, b.light, _iron, cz: z),
        _r(1.65, 0.058, b.light, _iron, cz: z),
        _r(1.62, 0.052, _coal, null, cz: z),
      ],
      7,
      apex: 1.63,
    );
    // (The cup's underside, round the shaft's top.)
    n.skin([_r(1.55, 0.04, b.dark, _iron, cz: z)], 7, apex: 1.549);
  });
  _buildAs(
    k,
    'glow',
    (n) => _flames(n, 1.636, 0.04, 0.26, oz: z, small: false),
    lit: true,
    states: const {'on'},
  );
}

/// A lantern to stand on the ground or a table, 0.4 m tall: a brass
/// foot and cap, four bars, a glowing glass between them, a ring on
/// top.
void _lantern(ShapeKit k) {
  const g = _brass;
  _build(k, (n) {
    _box(
      n,
      -0.095,
      0,
      -0.095,
      0.095,
      0.03,
      0.095,
      g.mid,
      g.light,
      null,
      ends: g.dark,
    );
    for (final (x, z) in const [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
      _box(
        n,
        x * 0.085 - 0.01,
        0.03,
        z * 0.085 - 0.01,
        x * 0.085 + 0.01,
        0.27,
        z * 0.085 + 0.01,
        g.dark,
        null,
        null,
      );
    }
    n.skin(
      [
        _r(0.27, 0.135, g.dark, null, square: 1),
        _r(0.29, 0.135, g.mid, null, square: 1),
        _r(0.33, 0.06, g.light, null, square: 1),
      ],
      8,
      apex: 0.35,
    );
    // (The cap's underside.)
    n.skin([_r(0.27, 0.135, g.dark, null, square: 1)], 8, apex: 0.269);
    _box(n, -0.03, 0.352, -0.006, 0.03, 0.4, 0.006, g.mid, g.light, null);
  });
  // (The glass: a glowing block standing clear of the bars, the foot
  // and the cap.)
  _buildAs(k, 'glow', (n) {
    const c = _glass;
    _box(
      n,
      -0.062,
      0.034,
      -0.062,
      0.062,
      0.15,
      0.062,
      c.mid,
      null,
      null,
      ends: c.dark,
    );
    _box(
      n,
      -0.062,
      0.15,
      -0.062,
      0.062,
      0.264,
      0.062,
      c.light,
      c.mid,
      null,
      ends: c.mid,
    );
  }, lit: true);
}

/// A wooden scaffold, 2 m long, 1 m deep, its deck 1.5 m up: four
/// posts, a boarded deck with a rail along the back and the ends, a
/// brace across the back and a ladder up the front.
void _scaffold(ShapeKit k) => _build(k, (n) {
  const t = _oak;
  const px = 0.9, pz = 0.36, deck = 1.5, top = 2.3;
  // (The posts: under the deck in three lengths; over it, the rail's.)
  for (final x in const [-px, px]) {
    for (final z in const [-pz, pz]) {
      for (var j = 0; j < 3; j++) {
        _box(
          n,
          x - 0.04,
          j * deck / 3,
          z - 0.04,
          x + 0.04,
          (j + 1) * deck / 3,
          z + 0.04,
          j.isEven ? t.mid : t.dark,
          null,
          _wood,
          ends: j.isEven ? t.dark : t.mid,
        );
      }
      if (z < 0 || x < 0) {
        _box(
          n,
          x - 0.04,
          deck + 0.06,
          z - 0.04,
          x + 0.04,
          top,
          z + 0.04,
          t.mid,
          t.light,
          _wood,
          ends: t.dark,
        );
      }
    }
  }
  // (The deck: four boards in two lengths each, on the posts' tops.)
  for (var i = 0; i < 4; i++) {
    final z0 = -0.46 + i * 0.2325;
    for (var j = 0; j < 2; j++) {
      _box(
        n,
        -0.98 + j * 0.98,
        deck,
        z0,
        j * 0.98,
        deck + 0.06,
        z0 + 0.2225,
        t.dark,
        (i + j).isEven ? t.light : t.mid,
        _wood,
        under: true,
        ends: t.dark,
      );
    }
  }
  // (Rails between the posts' tops: along the back, and the left end.)
  for (var j = 0; j < 4; j++) {
    final x0 = -px + 0.04 + j * (2 * px - 0.08) / 4;
    _box(
      n,
      x0,
      top - 0.2,
      -pz - 0.025,
      x0 + (2 * px - 0.08) / 4,
      top - 0.12,
      -pz + 0.025,
      t.mid,
      t.light,
      _wood,
      under: true,
    );
  }
  _box(
    n,
    -px - 0.025,
    top - 0.2,
    -pz + 0.04,
    -px + 0.025,
    top - 0.12,
    pz - 0.04,
    t.mid,
    t.light,
    _wood,
    under: true,
  );
  // (The brace: a flat board slanting between the back posts.)
  n.strip(
    [
      Vector3(-px + 0.04, 0.2, -pz),
      Vector3(-0.3, 0.57, -pz),
      Vector3(0.3, 0.93, -pz),
      Vector3(px - 0.04, 1.3, -pz),
    ],
    const [0.045, 0.045, 0.045, 0.045],
    Vector3(0, 1, 0),
    t.dark,
    tex: _wood,
  );
  // (The ladder, up the front past the deck's edge.)
  for (final x in const [0.3, 0.66]) {
    for (var j = 0; j < 4; j++) {
      _box(
        n,
        x,
        j * 0.49,
        0.47,
        x + 0.035,
        (j + 1) * 0.49,
        0.5,
        t.mid,
        j == 3 ? t.light : null,
        _wood,
        ends: t.dark,
      );
    }
  }
  for (var j = 0; j < 6; j++) {
    final y = 0.24 + j * 0.3;
    _box(
      n,
      0.335,
      y,
      0.475,
      0.66,
      y + 0.03,
      0.495,
      t.light,
      t.light,
      _wood,
      under: true,
    );
  }
});

/// Warning posts, 1.3 m apart and 0.95 m tall: two posts banded in two
/// colours on heavy feet, a rope sagging between them.
void _warnPosts(ShapeKit k) => _build(k, (n) {
  const w = _warn, b = _band;
  for (final x in const [-0.6, 0.6]) {
    _box(n, x - 0.1, 0, -0.1, x + 0.1, 0.05, 0.1, b.dark, b.mid, _iron);
    for (var j = 0; j < 4; j++) {
      final y = 0.05 + j * 0.21;
      final c = j.isEven ? w : b;
      _box(
        n,
        x - 0.045,
        y,
        -0.045,
        x + 0.045,
        y + 0.21,
        0.045,
        c.mid,
        j == 3 ? c.light : null,
        null,
        ends: c.dark,
      );
    }
    n.skin(
      [
        _r(0.892, 0.06, w.mid, null, cx: x),
        _r(0.93, 0.05, w.light, null, cx: x),
      ],
      6,
      apex: 0.96,
    );
  }
  // (The rope: a flat band from post to post.)
  n.strip(
    [
      Vector3(-0.555, 0.78, 0),
      Vector3(-0.28, 0.66, 0),
      Vector3(0, 0.62, 0),
      Vector3(0.28, 0.66, 0),
      Vector3(0.555, 0.78, 0),
    ],
    const [0.024, 0.024, 0.024, 0.024, 0.024],
    Vector3(0, 1, 0),
    _trim.dark,
  );
});

/// A crystal ball on its stand, 1.2 m tall: a turned wooden column, a
/// cushion, a glowing ball.
void _crystalBall(ShapeKit k) {
  const t = _oak, v = _velvet;
  _build(k, (n) {
    n.skin(
      [
        _r(0, 0.17, t.dark, _wood),
        _r(0.05, 0.17, t.mid, _wood),
        _r(0.1, 0.07, t.mid, _wood),
        _r(0.45, 0.055, t.light, _wood),
        _r(0.8, 0.07, t.mid, _wood),
        _r(0.86, 0.14, t.mid, _wood),
        _r(0.9, 0.14, t.light, _wood),
      ],
      8,
      apex: 0.9,
    );
    n.skin(
      [
        _r(0.902, 0.1, v.dark, _cloth),
        _r(0.94, 0.115, v.mid, _cloth),
        _r(0.96, 0.08, v.light, _cloth),
      ],
      8,
      apex: 0.957,
    );
  });
  _buildAs(k, 'glow', (n) {
    const o = _orb, c = 1.08, r = 0.115;
    NtRing at(double deg, int col) {
      final a = deg * math.pi / 180;
      return _r(c - r * math.cos(a), r * math.sin(a), col, null);
    }

    n.skin(
      [
        at(18, o.dark),
        at(45, o.dark),
        at(72, o.mid),
        at(100, o.mid),
        at(128, o.light),
        at(154, o.light),
      ],
      8,
      apex: c + r,
    );
  }, lit: true);
}

/// A round counter, 2.7 m across, round a painted pillar 2.6 m tall: a
/// ring of counter 0.95 m high with a lipped top, the pillar banded in
/// two colours under a wide cap.
void _roundCounter(ShapeKit k) => _build(k, (n) {
  const t = _oak, c = _red, e = _trim;
  n.skin(
    [
      _r(0, 1.3, t.dark, _wood),
      _r(0.45, 1.3, t.mid, _wood),
      _r(0.9, 1.3, t.mid, _wood),
      _r(0.9, 1.35, t.dark, _wood),
      _r(0.95, 1.35, t.light, _wood),
      _r(0.95, 0.9, t.light, _wood),
      _r(0.9, 0.9, t.dark, _wood),
      _r(0.9, 0.95, t.dark, _wood),
      _r(0, 0.95, t.dark, _wood),
    ],
    14,
    m: 0.8,
  );
  n.skin(
    [
      _r(0, 0.34, e.dark, null),
      _r(0.12, 0.34, e.mid, null),
      _r(0.12, 0.3, c.mid, null),
      _r(0.9, 0.3, c.mid, null),
      _r(0.9, 0.3, e.mid, null),
      _r(1.1, 0.3, e.mid, null),
      _r(1.1, 0.3, c.light, null),
      _r(1.9, 0.3, c.mid, null),
      _r(1.9, 0.3, e.mid, null),
      _r(2.1, 0.3, e.light, null),
      _r(2.1, 0.3, c.mid, null),
      _r(2.44, 0.3, c.dark, null),
      _r(2.5, 0.46, e.dark, null),
      _r(2.58, 0.46, e.mid, null),
    ],
    10,
    apex: 2.6,
  );
});

/// A round thatched hut, 3.9 m across its eaves and 3.5 m tall: a
/// plastered wall of twelve flat sides, a dark doorway in a wooden
/// frame on the front one, a steep thatch roof with a tuft on top.
void _hut(ShapeKit k) => _build(k, (n) {
  const w = _plaster, h = _hay, t = _oak;
  const r = 1.6, wallH = 1.72, sides = 12;
  Vector3 at(double a, double y, [double rr = r]) =>
      Vector3(math.sin(a) * rr, y, math.cos(a) * rr);
  const step = 2 * math.pi / sides;
  for (var i = 1; i < sides; i++) {
    final a0 = (i - 0.5) * step, a1 = (i + 0.5) * step;
    final col = [w.mid, w.light, w.mid, w.dark][i % 4];
    // (Each side in two heights: a darker foot.)
    _quad(n, at(a0, 0), at(a1, 0), at(a1, 0.5), at(a0, 0.5), w.dark, _stone);
    _quad(
      n,
      at(a0, 0.5),
      at(a1, 0.5),
      at(a1, wallH),
      at(a0, wallH),
      col,
      _stone,
    );
  }
  // (The front side: the doorway and its frame, side by side in the
  // side's own plane.)
  final z = r * math.cos(step / 2), hw = r * math.sin(step / 2);
  void face(double x0, double y0, double x1, double y1, int col, String? tex) =>
      _quad(
        n,
        Vector3(x0, y0, z),
        Vector3(x1, y0, z),
        Vector3(x1, y1, z),
        Vector3(x0, y1, z),
        col,
        tex,
      );
  const dw = 0.3, dh = 1.4;
  face(-dw, 0, dw, dh, _dark, null);
  face(-hw, 0, -dw - 0.07, wallH, w.light, _stone);
  face(dw + 0.07, 0, hw, wallH, w.light, _stone);
  face(-dw - 0.07, 0, -dw, dh + 0.07, t.mid, _wood);
  face(dw, 0, dw + 0.07, dh + 0.07, t.mid, _wood);
  face(-dw, dh, dw, dh + 0.07, t.light, _wood);
  face(-dw - 0.07, dh + 0.07, dw + 0.07, wallH, w.light, _stone);
  // (The eave's underside, from the wall's top out and down; then the
  // thatch over it, and its tuft.)
  n.skin(
    [_r(wallH, r * 1.01, h.dark, _straw), _r(1.5, 1.95, h.dark, _straw)],
    sides,
    m: 0.6,
  );
  n.skin(
    [
      _r(1.5, 1.95, h.dark, _straw, rough: 0.02),
      _r(2.05, 1.42, h.mid, _straw, turn: 0.5),
      _r(2.65, 0.84, h.mid, _straw),
      _r(3.15, 0.36, h.light, _straw, turn: 0.5),
    ],
    sides,
    seed: 31,
    apex: 3.42,
    m: 0.6,
  );
  n.skin(
    [_r(3.43, 0.1, h.dark, _straw), _r(3.5, 0.13, h.light, _straw)],
    6,
    apex: 3.54,
  );
});

/// The adventure dressing, and the dungeon's, a shop's and a farm's.
final adventureObjects = <RoomObjectType>[
  RoomObjectType(
    'avChest',
    'Treasure chest',
    'Adventure',
    2,
    2,
    0.56,
    _chest,
    tags: const RoomTags(container: 'lid'),
  ),
  RoomObjectType(
    'avBrazier',
    'Standing brazier',
    'Adventure',
    2,
    2,
    1.6,
    _brazier,
    tags: const RoomTags(
      light: LightTag(0, 1.3, 0, colour: 0xFFFFB060, range: 7),
    ),
  ),
  RoomObjectType(
    'avCampfire',
    'Campfire',
    'Adventure',
    2,
    2,
    0.68,
    _campfire,
    tags: const RoomTags(
      light: LightTag(0, 0.4, 0, colour: 0xFFFFB060, range: 8),
    ),
  ),
  RoomObjectType('avWell', 'Stone well', 'Adventure', 4, 3, 2.3, _well),
  RoomObjectType('avHay', 'Hay heap', 'Adventure', 4, 3, 1.05, _hayHeap),
  RoomObjectType('avCart', 'Hand cart', 'Adventure', 3, 6, 0.86, _cart),
  RoomObjectType('avBanner', 'Banner', 'Adventure', 2, 1, 3.22, _banner),
  RoomObjectType(
    'avWallTorch',
    'Wall torch',
    'Dungeon',
    1,
    1,
    1.9,
    _wallTorch,
    tags: const RoomTags(
      light: LightTag(0, 1.75, -0.08, colour: 0xFFFFB060, range: 6),
    ),
  ),
  RoomObjectType(
    'avLantern',
    'Lantern',
    'Dungeon',
    1,
    1,
    0.4,
    _lantern,
    tags: const RoomTags(
      light: LightTag(0, 0.2, 0, colour: 0xFFFFC870, range: 5),
    ),
  ),
  RoomObjectType(
    'avScaffold',
    'Wooden scaffold',
    'Dungeon',
    4,
    2,
    2.3,
    _scaffold,
  ),
  RoomObjectType(
    'avWarnPosts',
    'Warning posts',
    'Dungeon',
    3,
    1,
    0.96,
    _warnPosts,
  ),
  RoomObjectType(
    'avCrystalBall',
    'Crystal ball',
    'Shop',
    1,
    1,
    1.2,
    _crystalBall,
    tags: const RoomTags(
      light: LightTag(0, 1.08, 0, colour: 0xFF9CE4F4, range: 4),
    ),
  ),
  RoomObjectType(
    'avRoundCounter',
    'Round counter',
    'Shop',
    6,
    6,
    2.6,
    _roundCounter,
    tags: const RoomTags(surfaceTop: 0.95),
  ),
  RoomObjectType('avHut', 'Thatched hut', 'Village', 8, 8, 3.54, _hut),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the boards, stone or hay, `trim` the
/// iron, `accent` the brass, a roof or a banner's cloth, `metal` a
/// banner's border.
final adventureSlots = <String, List<ColourSlot>>{
  'avChest': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_band)),
    ColourSlot('accent', _all(_brass)),
  ],
  'avBrazier': [ColourSlot('body', _all(_band))],
  'avCampfire': [
    ColourSlot('body', _all(_ash)),
    ColourSlot('trim', _all(_oak)),
  ],
  'avWell': [
    ColourSlot('body', _all(_ash)),
    ColourSlot('trim', _all(_oak)),
    ColourSlot('accent', _all(_red)),
  ],
  'avHay': [ColourSlot('body', _all(_hay))],
  'avCart': [ColourSlot('body', _all(_oak)), ColourSlot('trim', _all(_band))],
  'avBanner': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_red)),
    ColourSlot('metal', _all(_trim)),
  ],
  'avWallTorch': [
    ColourSlot('body', _all(_band)),
    ColourSlot('trim', _all(_oak)),
  ],
  // (A glow keeps its light in every colourway: a lantern's glass and
  // a crystal ball are in no slot.)
  'avLantern': [ColourSlot('body', _all(_brass))],
  'avScaffold': [ColourSlot('body', _all(_oak))],
  'avWarnPosts': [
    ColourSlot('body', _all(_warn)),
    ColourSlot('trim', _all(_band)),
  ],
  'avCrystalBall': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_velvet)),
  ],
  'avRoundCounter': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_red)),
    ColourSlot('metal', _all(_trim)),
  ],
  'avHut': [
    ColourSlot('body', _all(_plaster)),
    ColourSlot('accent', _all(_hay)),
    ColourSlot('trim', _all(_oak)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
);

final _chestWays = [
  _way('royal', 'Royal blue', 0xFF4860B0, trim: 0xFFE8C058, accent: 0xFFF6E8A0),
  _way('ruby', 'Ruby', 0xFFB84050, trim: 0xFF50485C, accent: 0xFFF0D070),
  _way('jade', 'Jade', 0xFF48A080, trim: 0xFFD8D0C0, accent: 0xFFF0B848),
  _way('violet', 'Violet', 0xFF8058B0, trim: 0xFF90E0D0, accent: 0xFFF6E8A0),
];

final _ironWays = [
  _way('brass', 'Brass', 0xFFD8A040),
  _way('copper', 'Green copper', 0xFF58A890),
  _way('red', 'Red lacquer', 0xFFB84840),
  _way('white', 'Whitewashed', 0xFFD8D4CC),
];

final _stoneWays = [
  _way('sand', 'Sandstone', 0xFFDCC08C, trim: 0xFF8C5C44, accent: 0xFF4C8CA8),
  _way(
    'rose',
    'Rose granite',
    0xFFD4A0A0,
    trim: 0xFFC8A070,
    accent: 0xFF5C6CA8,
  ),
  _way('slate', 'Blue slate', 0xFF7C8CA8, trim: 0xFFD8B078, accent: 0xFFF2C43C),
  _way('jade', 'Jade', 0xFF7CB49C, trim: 0xFF8C5C4C, accent: 0xFF8C5CA8),
];

final _hayWays = [
  _way('green', 'Fresh cut', 0xFFA8C458),
  _way('rust', 'Bracken', 0xFFC87840),
  _way('reed', 'Reed grey', 0xFFB8B490),
  _way('pale', 'Bleached', 0xFFF0E4B0),
];

final _cartWays = [
  _way('blue', 'Painted blue', 0xFF4C7CC0, trim: 0xFFD8D0C0),
  _way('green', 'Painted green', 0xFF58A060, trim: 0xFF50485C),
  _way('red', 'Painted red', 0xFFC0504C, trim: 0xFFE8C058),
  _way('tar', 'Tarred black', 0xFF4C4450, trim: 0xFFC08850),
];

final _bannerWays = [
  _way(
    'blue',
    'Blue and white',
    0xFFB07848,
    accent: 0xFF3C6CC8,
    metal: 0xFFF4F0E4,
  ),
  _way(
    'green',
    'Green and gold',
    0xFF8C5C44,
    accent: 0xFF3C9C5C,
    metal: 0xFFF2C43C,
  ),
  _way(
    'plum',
    'Plum and pink',
    0xFFD8C4A0,
    accent: 0xFF8048A0,
    metal: 0xFFF4A4B8,
  ),
  _way(
    'sun',
    'Yellow and teal',
    0xFFB07848,
    accent: 0xFFF2C43C,
    metal: 0xFF3CA8A4,
  ),
];

final _torchWays = [
  _way('brass', 'Brass', 0xFFD8A040, trim: 0xFF744840),
  _way('copper', 'Green copper', 0xFF58A890, trim: 0xFFD8B078),
  _way('red', 'Red lacquer', 0xFFB84840, trim: 0xFF4C4450),
  _way('white', 'Whitewashed', 0xFFD8D4CC, trim: 0xFF8C5C44),
];

final _lanternWays = [
  _way('sea', 'Sea green', 0xFF48A080),
  _way('rose', 'Rose', 0xFFD06C84),
  _way('iron', 'Blue iron', 0xFF5C6C94),
  _way('violet', 'Violet', 0xFF8058B0),
];

final _scaffoldWays = [
  _way('pale', 'New pine', 0xFFE0C088),
  _way('red', 'Red oxide', 0xFFB8584C),
  _way('green', 'Painted green', 0xFF58A060),
  _way('tar', 'Tarred', 0xFF54485C),
];

final _warnWays = [
  _way('red', 'Red and white', 0xFFD8443C, trim: 0xFFE8E4DC),
  _way('lime', 'Lime and navy', 0xFFA8D840, trim: 0xFF34406C),
  _way('pink', 'Pink and black', 0xFFF070A8, trim: 0xFF3C3440),
  _way('aqua', 'Aqua and orange', 0xFF3CC0C0, trim: 0xFFE8742A),
];

final _ballWays = [
  _way('walnut', 'Walnut and blue', 0xFF8C5C44, trim: 0xFF3C6CA8),
  _way('ebony', 'Ebony and red', 0xFF54485C, trim: 0xFFC84858),
  _way('birch', 'Birch and teal', 0xFFD8C4A0, trim: 0xFF2E8C8A),
  _way('honey', 'Honey and black', 0xFFC08850, trim: 0xFF3C3440),
];

final _counterWays = [
  _way(
    'blue',
    'Blue and white',
    0xFFD8C4A0,
    accent: 0xFF3C6CC8,
    metal: 0xFFF4F0E4,
  ),
  _way(
    'green',
    'Green and gold',
    0xFF8C5C44,
    accent: 0xFF3C9C5C,
    metal: 0xFFF2C43C,
  ),
  _way(
    'plum',
    'Plum and pink',
    0xFF54485C,
    accent: 0xFF8048A0,
    metal: 0xFFF4A4B8,
  ),
  _way(
    'sun',
    'Yellow and teal',
    0xFFB07848,
    accent: 0xFFF2C43C,
    metal: 0xFF3CA8A4,
  ),
];

final _hutWays = [
  _way('clay', 'Red clay', 0xFFD08460, accent: 0xFFE8D088, trim: 0xFF5C4048),
  _way('sky', 'Sky wash', 0xFF9CC4E0, accent: 0xFFC8A458, trim: 0xFFF4F0E4),
  _way('moss', 'Moss roof', 0xFFE8E0C8, accent: 0xFF7CA850, trim: 0xFF8C5C44),
  _way('rose', 'Rose wash', 0xFFE8A8B0, accent: 0xFFB89460, trim: 0xFF74506C),
];

/// Their colourways (each piece's own colours come first, as drawn).
final adventureColourways = <String, List<RoomColourway>>{
  'avChest': _chestWays,
  'avBrazier': _ironWays,
  'avCampfire': _stoneWays,
  'avWell': _stoneWays,
  'avHay': _hayWays,
  'avCart': _cartWays,
  'avBanner': _bannerWays,
  'avWallTorch': _torchWays,
  'avLantern': _lanternWays,
  'avScaffold': _scaffoldWays,
  'avWarnPosts': _warnWays,
  'avCrystalBall': _ballWays,
  'avRoundCounter': _counterWays,
  'avHut': _hutWays,
};
