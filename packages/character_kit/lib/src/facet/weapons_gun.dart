part of 'weapons.dart';

// Guns, plain-built ones for the world the characters live in: a gun is
// its body (with its trigger and what slides or turns on it), its barrel,
// its grip, its magazine, its stock, its sights and an extra. Low-poly
// shapes with the detail painted on: every piece has its own part of the
// gun's picture (the page's right half), painted here in the colourway's
// colours over the owner's metal, wood and leather tiles.
//
// Shaped in the gun's own space (metres, for a hand 10.5 cm wide): u to
// the muzzle, v up, x to the shooter's left, the middle of the fist at 0.
// In the file it is held as every weapon is, its grip along +z through the
// fist (the origin): the grip is raked back [swordSlant] from square to the
// barrel, so with the grip seated in the fist the barrel runs on straight
// from the fore arm (-y).
//
// The colourway: main the body, second its other colour, metal the
// fittings, wrap the grip and stock, gem the bright accent.

// ---- colourways (ids are saved in files: never change one)

const _gnTeaHouse = WeaponColors(
  'teaHouse',
  'Tea house',
  main: 0xFF5A3A2C,
  second: 0xFFC8923C,
  metal: 0xFFD9A544,
  wrap: 0xFF8A3E26,
  gem: 0xFF2FB8A6,
);
const _gnNightBus = WeaponColors(
  'nightBus',
  'Night bus',
  main: 0xFF2E3560,
  second: 0xFFE4572E,
  metal: 0xFFB9C2CC,
  wrap: 0xFF23202A,
  gem: 0xFFFFC93C,
);
const _gnMelon = WeaponColors(
  'melon',
  'Melon',
  main: 0xFF3F7A4C,
  second: 0xFFF08A6C,
  metal: 0xFFE8DCC0,
  wrap: 0xFF5A2A3A,
  gem: 0xFFF6E05A,
);
const _gnGrape = WeaponColors(
  'grape',
  'Grape chrome',
  main: 0xFFC3C8D6,
  second: 0xFF6A35A8,
  metal: 0xFF8E94A6,
  wrap: 0xFF3A1D5C,
  gem: 0xFFB6F04A,
);

const _gunDesigns = <WeaponType>[
  WeaponType('pistol', 'Pistol', WeaponCarry.rightHand, [
    _gnTeaHouse,
    _gnNightBus,
    _gnMelon,
    _gnGrape,
  ], gun: true),
];

// ---- parts

const _gnMaterial = WeaponOption.material('material', 'Material');
const _gnWear = WeaponOption.choice('wear', 'Wear', [
  'New',
  'Used',
  'Worn',
  'Battered',
], value: 1);
const _gnDamage = WeaponOption.choice('damage', 'Damage', [
  'None',
  'Scratched',
  'Dented',
  'Shot up',
]);
const _gnPaint = WeaponOption.choice('paintJob', 'Paint job', [
  'Plain',
  'Two-tone',
  'Stripes',
  'Flames',
]);
const _gnLength = WeaponOption(
  'length',
  'Length',
  min: 0.7,
  max: 1.5,
  value: 1,
);

const _gunBodies = <WeaponPart>[
  WeaponPart(
    'slide',
    'Slide',
    WeaponSlot.gunBody,
    'slide',
    options: [_gnPaint, _gnWear, _gnDamage, _gnMaterial],
  ),
];
const _gunBarrels = <WeaponPart>[
  WeaponPart(
    'short',
    'Short',
    WeaponSlot.barrel,
    'short',
    options: [_gnLength, _gnMaterial],
  ),
];
const _gunGrips = <WeaponPart>[
  WeaponPart(
    'wood',
    'Wood panels',
    WeaponSlot.gunGrip,
    'wood',
    options: [_gnMaterial],
  ),
];
const _gunMagazines = <WeaponPart>[
  WeaponPart(
    'inGrip',
    'In the grip',
    WeaponSlot.magazine,
    'inGrip',
    options: [_gnMaterial],
  ),
  WeaponPart('none', 'None', WeaponSlot.magazine, 'none'),
];
const _gunStocks = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.stock, 'none'),
];
const _gunSights = <WeaponPart>[
  WeaponPart('post', 'Post', WeaponSlot.sights, 'post', options: [_gnMaterial]),
  WeaponPart('none', 'None', WeaponSlot.sights, 'none'),
];
const _gunExtras = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.gunExtra, 'none'),
];

const _gunPresets = <String, _Preset>{
  'pistol': _Preset({
    'gunBody': 'slide',
    'barrel': 'short',
    'gunGrip': 'wood',
    'magazine': 'inGrip',
    'stock': 'none',
    'sights': 'post',
    'gunExtra': 'none',
  }),
};

/// The colour a part is made in.
int? _gunOwn(WeaponPart p) => switch (p.slot) {
  WeaponSlot.gunBody => _main,
  WeaponSlot.gunGrip || WeaponSlot.stock => _wrap,
  WeaponSlot.gunExtra => _second,
  _ => _metal,
};

// ---- the gun's space

final _gunCos = math.cos(swordSlant), _gunSin = math.sin(swordSlant);

/// A point [u] to the muzzle, [v] up, [x] to the left, as it is held.
Vector3 _g(double u, double v, [double x = 0]) =>
    Vector3(x, -u * _gunCos + v * _gunSin, u * _gunSin + v * _gunCos);

/// A point on the grip: [t] up it from the middle of the fist, [s] ahead.
(double, double) _onGrip(double t, double s) =>
    (t * _gunSin + s * _gunCos, t * _gunCos - s * _gunSin);

// ---- the picture

/// Texels a metre.
const _gunTexels = 520.0;

/// Where the pieces' pictures go: the page's right half under the painted
/// face's square.
const _gunX = _faceX, _gunY = _face, _gunW = 256, _gunH = 448;

/// The pieces' places in the picture, shelf by shelf.
class _GunSheet {
  final panels = <(_GunPanel, void Function(_GunPanel g))>[];
  var _x = 0, _y = 0, _shelf = 0;

  (int, int) place(int w, int h) {
    if (_x + w > _gunW) {
      _x = 0;
      _y += _shelf + 1;
      _shelf = 0;
    }
    assert(w <= _gunW && _y + h <= _gunH, 'the gun\'s picture is full');
    final at = (_gunX + _x, _gunY + (_y + h > _gunH ? _gunH - h : _y));
    _x += w + 1;
    if (h > _shelf) _shelf = h;
    return at;
  }

  void paint(Uint32List page, WeaponColors c) {
    for (final (g, art) in panels) {
      g
        ..page = page
        ..colors = c;
      art(g);
    }
  }
}

/// One piece's picture, painted in the gun's own measures.
class _GunPanel {
  _GunPanel(this.x0, this.y0, this.w, this.h, this.u0, this.v1, this.slots);
  final int x0, y0, w, h;

  /// Its left edge and its top, in the gun's space.
  final double u0, v1;

  /// The page slot each of the colourway's colours is drawn in here.
  final List<int> slots;
  late Uint32List page;
  late WeaponColors colors;

  (double, double) texel(double u, double v) =>
      (x0 + 0.5 + (u - u0) * _gunTexels, y0 + 0.5 + (v1 - v) * _gunTexels);

  int color(int own) => _slotColor(colors, own < 5 ? slots[own] : own);

  /// Goes over every texel: its place in the gun's space and its colour.
  void each(int Function(double u, double v, int c) f) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y0 + y) * WeaponModel.pageW + x0 + x;
        page[i] =
            0xFF000000 | f(u0 + x / _gunTexels, v1 - y / _gunTexels, page[i]);
      }
    }
  }

  /// A noise that stays put: 0 to 1, [size] texels across.
  double noise(double u, double v, double size, [int seed = 0]) {
    final a = u * _gunTexels / size + 100, b = v * _gunTexels / size + 100;
    final i = a.floor(), j = b.floor();
    double at(int i, int j) {
      var n = (i * 374761393 + j * 668265263 + seed * 69069) & 0x7fffffff;
      n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
      return ((n ^ (n >> 16)) & 1023) / 1023;
    }

    final x = a - i, y = b - j;
    final sx = x * x * (3 - 2 * x), sy = y * y * (3 - 2 * y);
    return (at(i, j) * (1 - sx) + at(i + 1, j) * sx) * (1 - sy) +
        (at(i, j + 1) * (1 - sx) + at(i + 1, j + 1) * sx) * sy;
  }

  /// The whole of it (or where [where] says) in [own], over the tile of
  /// [finish] ([gain]: how much of it shows; [grain]: which way wood's
  /// runs, radians up from the barrel).
  void fill(
    int own,
    _Finish finish, {
    double gain = 1,
    bool Function(double u, double v)? where,
    double grain = 0,
  }) {
    final slot = own < 5 ? slots[own] : own;
    // (A part made of wood, bone or jade is, whatever it was made in.)
    var f = finish;
    if (slot == 13) f = _Finish.wood;
    f = _ownFinish[slot] ?? f;
    final name = switch (f) {
      _Finish.plate || _Finish.core => 'plateFace',
      _Finish.hide => 'hideFace',
      _ => _looks[f]!.tile,
    };
    final (tw, th, tile) = _tile(name);
    final ramp = _ramp(
      f == _Finish.wood
          ? const _Look('wood', 1, 1, 2.2)
          : _Look(name, 1, 1, _looks[f]!.gain, metal: _looks[f]!.metal),
      color(own),
      gain: gain,
    );
    each((u, v, c) {
      if (where != null && !where(u, v)) return c;
      final x = ((u - u0) * _gunTexels).round() + 7,
          y = ((v1 - v) * _gunTexels).round() + 3;
      if (f == _Finish.wood) {
        // (Its grain: long streaks, wandering a little.)
        final along = (u * math.cos(grain) + v * math.sin(grain)) * _gunTexels;
        final over = (v * math.cos(grain) - u * math.sin(grain)) * _gunTexels;
        final a = (along * 0.45 + 400).round() % th;
        final b = (over + 3 * noise(u, v, 26, 9) + 400).round() % tw;
        return ramp[tile[a * tw + b]];
      }
      final l = tile[(y % th) * tw + x % tw];
      return ramp[l];
    });
  }

  static int times(int c, double k) => k <= 1
      ? mixColor(c, 0xFF0C0A10, 1 - k)
      : mixColor(c, 0xFFFFFFFF, math.min(1, k - 1));

  static double _toSeg(
    double u,
    double v,
    (double, double) a,
    (double, double) b,
  ) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l2 = dx * dx + dy * dy;
    final t = l2 == 0
        ? 0.0
        : (((u - a.$1) * dx + (v - a.$2) * dy) / l2).clamp(0.0, 1.0);
    final x = u - a.$1 - dx * t, y = v - a.$2 - dy * t;
    return math.sqrt(x * x + y * y);
  }

  /// Light from above to below: [top] and [bottom] times its colour.
  void light(double top, double bottom, [double? from, double? to]) {
    final hi = from ?? v1, lo = to ?? v1 - h / _gunTexels;
    each(
      (u, v, c) => times(
        c,
        top + (bottom - top) * ((hi - v) / (hi - lo)).clamp(0.0, 1.0),
      ),
    );
  }

  /// A seam: a dark line, and the light on its lower edge.
  void seam(List<(double, double)> path, {double dark = 0.35, int width = 1}) {
    const t = 1 / _gunTexels;
    each((u, v, c) {
      var d = double.infinity, below = double.infinity;
      for (var i = 0; i + 1 < path.length; i++) {
        d = math.min(d, _toSeg(u, v, path[i], path[i + 1]));
        below = math.min(
          below,
          _toSeg(u - t * width, v + t * width, path[i], path[i + 1]),
        );
      }
      final k = ((0.5 * width + 0.6) - d / t).clamp(0.0, 1.0);
      final l = (1.1 - below / t).clamp(0.0, 1.0) * (1 - k);
      return times(times(c, 1 + 0.3 * l), 1 - (1 - dark) * k);
    });
  }

  /// A sunk box: a dark floor under its top edge, light on its lower one.
  void pit(
    double ua,
    double va,
    double ub,
    double vb, {
    double floor = 0.2,
    int? own,
  }) {
    const t = 1 / _gunTexels;
    each((u, v, c) {
      if (u < ua - t || u > ub + t || v < va - t || v > vb + t) return c;
      if (u < ua || u > ub || v < va || v > vb) {
        return v < va || u > ub ? times(c, 1.35) : times(c, 0.55);
      }
      final k = own == null ? c : color(own);
      return times(k, v > vb - 1.6 * t ? floor * 0.4 : floor);
    });
  }

  /// A big slotted screw.
  void screw(double cu, double cv, double r, {int own = _metal, double a = 0}) {
    const t = 1 / _gunTexels;
    final ca = math.cos(a), sa = math.sin(a);
    each((u, v, c) {
      final x = u - cu, y = v - cv, d = math.sqrt(x * x + y * y);
      if (d > r + t) return c;
      if (d > r) return times(c, 0.35);
      if ((x * sa - y * ca).abs() < 0.8 * t) return times(color(own), 0.22);
      return times(color(own), 1 + 0.35 * (y - x) / r);
    });
  }

  /// Worn bright along the edges of [outline] and here and there on it,
  /// dirt in its hollows ([much]: 0 new to 3).
  void wear(List<(double, double)> outline, int much, {double wide = 0.004}) {
    // (Its edges always catch the light.)
    const t = 1 / _gunTexels;
    final bare = mixColor(color(_metal), 0xFFE8E6E0, 0.55);
    each((u, v, c) {
      var d = double.infinity;
      for (var i = 0; i < outline.length; i++) {
        d = math.min(
          d,
          _toSeg(u, v, outline[i], outline[(i + 1) % outline.length]),
        );
      }
      final n = 0.6 * noise(u, v, 9, 1) + 0.4 * noise(u, v, 3, 2);
      var out = d < 1.4 * t ? times(c, 1.18) : c;
      final reach = wide * much * 0.75 * (n * 1.7 - 0.55);
      if (much > 0 && d < reach) out = mixColor(out, bare, 0.75);
      if (much > 1 && noise(u, v, 7, 5) > 0.93 - 0.05 * much) {
        out = mixColor(out, bare, 0.5);
      }
      final dirt = noise(u, v, 14, 3) * 0.6 + noise(u, v, 5, 4) * 0.4;
      return times(out, 1 - 0.14 * much * math.max(0, dirt * 1.6 - 0.6));
    });
  }

  /// Scratches, then dents, then holes ([much]: 0 none to 3).
  void damage(int much, int seed) {
    if (much == 0) return;
    const t = 1 / _gunTexels;
    final r = math.Random(seed);
    final wide = w / _gunTexels, high = h / _gunTexels;
    final bare = mixColor(color(_metal), 0xFFF0EEE8, 0.6);
    for (var i = 0; i < 3 + 3 * much; i++) {
      final a = (u0 + r.nextDouble() * wide, v1 - r.nextDouble() * high);
      final to = (
        a.$1 + (r.nextDouble() - 0.3) * 0.035,
        a.$2 - (r.nextDouble() - 0.4) * 0.02,
      );
      each(
        (u, v, c) => _toSeg(u, v, a, to) < 0.55 * t
            ? mixColor(c, bare, 0.75)
            : _toSeg(u, v + t, a, to) < 0.55 * t
            ? times(c, 0.6)
            : c,
      );
    }
    if (much < 2) return;
    for (var i = 0; i < 2 * much - 1; i++) {
      final cu = u0 + (0.1 + 0.8 * r.nextDouble()) * wide;
      final cv = v1 - (0.2 + 0.6 * r.nextDouble()) * high;
      final hole = much == 3 && i.isEven;
      final size = hole ? 0.0042 : 0.005 + 0.004 * r.nextDouble();
      each((u, v, c) {
        final x = u - cu, y = v - cv, d = math.sqrt(x * x + y * y) / size;
        if (d > 1.5) return c;
        if (hole && d < 0.75) return 0xFF0E0C10;
        if (hole && d < 1.15) return mixColor(c, bare, 0.8);
        return times(c, 1 - 0.45 * (1.5 - d) * (y + x * 0.4) / size / 1.2);
      });
    }
  }
}

// ---- shapes

/// [poly] (counter-clockwise) moved in by [d] on every side.
List<(double, double)> _inset(List<(double, double)> poly, double d) {
  final n = poly.length;
  return [
    for (var i = 0; i < n; i++)
      () {
        final a = poly[(i + n - 1) % n], p = poly[i], b = poly[(i + 1) % n];
        (double, double) way((double, double) a, (double, double) b) {
          final x = b.$1 - a.$1, y = b.$2 - a.$2;
          final l = math.sqrt(x * x + y * y);
          return (x / l, y / l);
        }

        final e = way(a, p), f = way(p, b);
        // (The inward normals, and the corner where both sides meet.)
        final nx = -e.$2 - f.$2, ny = e.$1 + f.$1;
        final k = 1 + e.$1 * f.$1 + e.$2 * f.$2;
        final s = d / math.max(k, 0.35);
        return (p.$1 + nx * s, p.$2 + ny * s);
      }(),
  ];
}

extension _GunBuild on _Builder {
  /// A place in the gun's picture for [u0]..[u1] by [v0]..[v1], painted by
  /// [art].
  _GunPanel panel(
    double u0,
    double v0,
    double u1,
    double v1,
    void Function(_GunPanel g) art, {
    List<int> uses = const [],
  }) {
    final w = ((u1 - u0) * _gunTexels).ceil() + 1,
        h = ((v1 - v0) * _gunTexels).ceil() + 1;
    final (x, y) = gun.place(w, h);
    final key = _partKey(slot!, role);
    for (final own in uses) {
      used?.putIfAbsent(key, () => {}).add(own);
    }
    final g = _GunPanel(x, y, w, h, u0, v1, [
      for (var own = 0; own < 5; own++) zones[key]?[own] ?? remap[own] ?? own,
    ]);
    gun.panels.add((g, art));
    return g;
  }

  /// A side view [outline] (counter-clockwise, seen from the gun's left)
  /// [half] thick each way from [x], its edges taken off by [bevel]; both
  /// sides show the same picture ([right]: the right one its own).
  void slab(
    List<(double, double)> outline,
    double half,
    int own,
    void Function(_GunPanel g) art, {
    double bevel = 0,
    double x = 0,
    void Function(_GunPanel g)? right,
    List<int> uses = const [],
    Set<int> open = const {},
  }) {
    var u0 = double.infinity, v0 = double.infinity;
    var u1 = -double.infinity, v1 = -double.infinity;
    var cu = 0.0, cv = 0.0;
    for (final (u, v) in outline) {
      u0 = math.min(u0, u);
      u1 = math.max(u1, u);
      v0 = math.min(v0, v);
      v1 = math.max(v1, v);
      cu += u / outline.length;
      cv += v / outline.length;
    }
    final left = panel(u0, v0, u1, v1, art, uses: uses);
    final other = right == null
        ? left
        : panel(u0, v0, u1, v1, right, uses: uses);
    final top = bevel == 0 ? outline : _inset(outline, bevel);
    final edge = half - bevel * 0.8;
    final n = outline.length;
    const t = 1.5 / _gunTexels;
    // (The sides that run round it show its picture just inside its edge.)
    final rim = _inset(outline, math.max(t, bevel * 0.5));
    final inside = _g(cu, cv, x);
    void quad(List<Vector3> pts, List<(double, double)> at, Vector3 from) =>
        face(pts, own, inside: from, texels: at);
    for (final (side, g) in [(1.0, left), (-1.0, other)]) {
      (double, double) tx((double, double) p) => g.texel(p.$1, p.$2);
      face(
        [for (final (u, v) in top) _g(u, v, x + side * half)],
        own,
        inside: inside,
        texels: [for (final p in top) tx(p)],
        dented: true,
      );
      for (var i = 0; i < n && bevel > 0; i++) {
        final j = (i + 1) % n;
        final a = outline[i], b = outline[j];
        final c = top[j], d = top[i];
        final (mu, mv) = ((c.$1 + d.$1) / 2, (c.$2 + d.$2) / 2);
        final (iu, iv) = (-(b.$2 - a.$2), b.$1 - a.$1);
        quad(
          [
            _g(a.$1, a.$2, x + side * edge),
            _g(b.$1, b.$2, x + side * edge),
            _g(c.$1, c.$2, x + side * half),
            _g(d.$1, d.$2, x + side * half),
          ],
          [tx(a), tx(b), tx(c), tx(d)],
          _g(mu + iu, mv + iv, x),
        );
      }
    }
    for (var i = 0; i < n; i++) {
      if (open.contains(i)) continue;
      final j = (i + 1) % n;
      final (a, b) = (outline[i], outline[j]);
      final (iu, iv) = (-(b.$2 - a.$2), b.$1 - a.$1);
      final (ra, rb) = (rim[i], rim[j]);
      quad(
        [
          _g(a.$1, a.$2, x + edge),
          _g(b.$1, b.$2, x + edge),
          _g(b.$1, b.$2, x - edge),
          _g(a.$1, a.$2, x - edge),
        ],
        [
          left.texel(ra.$1, ra.$2),
          left.texel(rb.$1, rb.$2),
          left.texel(rb.$1, rb.$2),
          left.texel(ra.$1, ra.$2),
        ],
        _g((a.$1 + b.$1) / 2 + iu, (a.$2 + b.$2) / 2 + iv, x),
      );
    }
  }

  /// A strap of metal along [path], [thick] deep and [half] wide each way.
  void strap(List<(double, double)> path, double thick, double half, int own) {
    final n = path.length;
    var along = 0.0;
    final far = [0.0];
    for (var i = 1; i < n; i++) {
      final dx = path[i].$1 - path[i - 1].$1, dy = path[i].$2 - path[i - 1].$2;
      along += math.sqrt(dx * dx + dy * dy);
      far.add(along);
    }
    final g = panel(0, 0, along, 2 * half, (g) {
      g
        ..fill(own, _Finish.metal)
        ..wear([(0, 0), (along, 0), (along, 2 * half), (0, 2 * half)], 1);
    });
    // (Its other side at each place: the mitre of the two sides there.)
    final inner = <(double, double)>[];
    for (var i = 0; i < n; i++) {
      final a = path[math.max(0, i - 1)], b = path[math.min(n - 1, i + 1)];
      final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
      final l = math.sqrt(dx * dx + dy * dy);
      inner.add((path[i].$1 - dy / l * thick, path[i].$2 + dx / l * thick));
    }
    for (var i = 0; i + 1 < n; i++) {
      final a = path[i], b = path[i + 1], c = inner[i + 1], d = inner[i];
      final mid = _g(
        (a.$1 + b.$1 + c.$1 + d.$1) / 4,
        (a.$2 + b.$2 + c.$2 + d.$2) / 4,
      );
      for (final (p, q) in [(a, b), (d, c)]) {
        face(
          [
            _g(p.$1, p.$2, half),
            _g(q.$1, q.$2, half),
            _g(q.$1, q.$2, -half),
            _g(p.$1, p.$2, -half),
          ],
          own,
          inside: mid,
          texels: [
            g.texel(far[i], 2 * half),
            g.texel(far[i + 1], 2 * half),
            g.texel(far[i + 1], 0),
            g.texel(far[i], 0),
          ],
        );
      }
      for (final s in [1.0, -1.0]) {
        face(
          [
            _g(a.$1, a.$2, s * half),
            _g(b.$1, b.$2, s * half),
            _g(c.$1, c.$2, s * half),
            _g(d.$1, d.$2, s * half),
          ],
          own,
          inside: mid,
          texels: [
            g.texel(far[i], 0),
            g.texel(far[i + 1], 0),
            g.texel(far[i + 1], thick.abs()),
            g.texel(far[i], thick.abs()),
          ],
        );
      }
    }
  }

  /// A barrel from [ua] to [ub] at height [v], [sides] round; [mouth]: its
  /// end is an open muzzle.
  void tube(
    double ua,
    double ub,
    double v,
    double r,
    int own,
    void Function(_GunPanel g) art, {
    int sides = 8,
    double? r2,
    bool mouth = false,
    List<int> uses = const [],
  }) {
    final rb = r2 ?? r;
    // (Half way round in its picture: the other half the same, mirrored.)
    final round = math.pi * r;
    final g = panel(ua, 0, ub, round, art, uses: uses);
    (double, double) at(int k, double rr) {
      final a = (k + 0.5) * 2 * math.pi / sides;
      return (rr * math.sin(a), v + rr * math.cos(a));
    }

    double down(int k) {
      final a = (k + 0.5) / sides;
      return round * (1 - 2 * (a > 0.5 ? 1 - a : a).clamp(0.0, 0.5));
    }

    final mid = _g((ua + ub) / 2, v);
    for (var k = 0; k < sides; k++) {
      final (x0, v0) = at(k, r);
      final (x1, v1) = at(k + 1, r);
      final (x2, v2) = at(k + 1, rb);
      final (x3, v3) = at(k, rb);
      face(
        [_g(ua, v0, x0), _g(ua, v1, x1), _g(ub, v2, x2), _g(ub, v3, x3)],
        own,
        inside: mid,
        texels: [
          g.texel(ua, down(k)),
          g.texel(ua, down((k + 1) % sides)),
          g.texel(ub, down((k + 1) % sides)),
          g.texel(ub, down(k)),
        ],
      );
    }
    final cap = panel(-rb, -rb, rb, rb, (g) {
      g
        ..fill(own, _Finish.metal)
        ..each((u, v, c) {
          final d = math.sqrt(u * u + v * v) / rb;
          if (!mouth) return _GunPanel.times(c, 0.9);
          if (d < 0.62) return _GunPanel.times(0xFF17141A, 0.5 + 0.5 * d);
          return _GunPanel.times(c, d < 0.74 ? 0.5 : 1.15);
        });
    });
    face(
      [for (var k = 0; k < sides; k++) _g(ub, at(k, rb).$2, at(k, rb).$1)],
      own,
      inside: mid,
      texels: [
        for (var k = 0; k < sides; k++)
          cap.texel(at(k, rb).$1, at(k, rb).$2 - v),
      ],
    );
  }
}

// ---- the guns

(_Paint?, bool, WeaponColors) _buildGun(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  WeaponPart part(WeaponSlot s) => d.partAt(s)!;
  _Opts opts(WeaponSlot s) => _Opts(d, s, part(s));
  final body = opts(WeaponSlot.gunBody), barrel = opts(WeaponSlot.barrel);
  final wear = body.i('wear'), hurt = body.i('damage');
  final job = body.i('paintJob');

  void made(WeaponSlot s, void Function() f, {String? role}) => b.with_(
    () => b.tagged(s, f, role: role),
    remap: _as(_gunOwn(part(s))!, opts(s).material()),
  );

  // The body's paint job, over its first colour.
  void paintJob(_GunPanel g, double u0, double u1, double v0, double v1) {
    if (job == 0) return;
    g.fill(
      _second,
      _Finish.core,
      gain: 0.7,
      where: (u, v) {
        final a = (u - u0) / (u1 - u0), h = (v - v0) / (v1 - v0);
        return switch (job) {
          1 => a + h * 0.12 > 0.56,
          2 => ((a * 7 + h * 0.8) % 1) < 0.32 && a > 0.4,
          _ =>
            a >
                0.62 -
                    0.3 *
                        math.pow(math.sin(h * math.pi * 2.5 + 0.6).abs(), 1.5),
        };
      },
    );
  }

  final bodySlot = WeaponSlot.gunBody;
  const line = 0.095;
  final muzzle = 0.165 + 0.014 * barrel['length'];

  // ---- the frame, its guard and its trigger
  final frame = [
    (-0.058, 0.071),
    (-0.03, 0.049),
    (0.03, 0.047),
    (0.088, 0.051),
    (0.152, 0.055),
    (0.158, 0.078),
    (-0.05, 0.079),
  ];
  made(bodySlot, () {
    b.slab(frame, 0.0135, _metal, bevel: 0.0035, open: {5}, (g) {
      g
        ..fill(_metal, _Finish.plate, gain: 0.8)
        ..light(1.05, 0.72)
        ..seam([(0.094, 0.05), (0.094, 0.08)])
        ..pit(0.104, 0.0605, 0.142, 0.0655, floor: 0.35)
        ..wear(frame, wear)
        ..damage(hurt, 5)
        ..screw(0.076, 0.0655, 0.0052, a: 0.6)
        ..screw(-0.032, 0.066, 0.0042, a: -0.5);
    });
    b.strap(
      const [
        (0.094, 0.054),
        (0.09, 0.016),
        (0.076, 0.002),
        (0.044, -0.004),
        (0.012, 0.004),
      ],
      -0.0055,
      0.0065,
      _metal,
    );
  });
  made(bodySlot, role: 'trigger', () {
    const shape = [
      (0.046, 0.055),
      (0.052, 0.034),
      (0.062, 0.016),
      (0.067, 0.02),
      (0.06, 0.038),
      (0.06, 0.055),
    ];
    b.slab(shape, 0.0045, _gem, (g) {
      g
        ..fill(_gem, _Finish.metal, gain: 0.7)
        ..light(1.1, 0.75)
        ..wear(shape, math.min(wear, 1));
    });
  });

  // ---- the slide
  const slide = [
    (-0.052, 0.079),
    (0.165, 0.079),
    (0.165, 0.104),
    (0.157, 0.112),
    (-0.046, 0.112),
    (-0.054, 0.1),
  ];
  void slideArt(_GunPanel g, {bool port = false}) {
    g.fill(_main, _Finish.core, gain: 0.9);
    paintJob(g, -0.054, 0.165, 0.079, 0.112);
    g.light(1.16, 0.74);
    // (Ribs to pull it back by.)
    for (var i = 0; i < 5; i++) {
      final u = -0.041 + i * 0.0085;
      g.seam([(u, 0.084), (u + 0.004, 0.106)], dark: 0.3);
    }
    // (A brass line let into it, a step down to the muzzle.)
    g
      ..fill(
        _second,
        _Finish.metal,
        where: (u, v) => u > 0.004 && u < 0.122 && v > 0.0845 && v < 0.0885,
      )
      ..seam([(0.004, 0.0888), (0.122, 0.0888)], dark: 0.4)
      ..seam([(0.129, 0.08), (0.136, 0.112)], dark: 0.25)
      ..seam([(0.142, 0.08), (0.149, 0.112)], dark: 0.45);
    if (port) g.pit(0.03, 0.094, 0.072, 0.1065, floor: 0.75, own: _metal);
    g
      ..wear(slide, wear)
      ..damage(hurt, port ? 11 : 12);
  }

  made(bodySlot, role: 'slide', () {
    b.slab(
      slide,
      0.0165,
      _main,
      slideArt,
      right: (g) => slideArt(g, port: true),
      bevel: 0.0055,
      uses: const [_second],
    );
  });

  // ---- the big round hammer
  made(bodySlot, role: 'hammer', () {
    const cu = -0.066, cv = 0.098, r = 0.0165;
    final ring = [
      for (var k = 0; k < 8; k++)
        (
          cu + r * math.cos((k + 0.5) * math.pi / 4),
          cv + r * math.sin((k + 0.5) * math.pi / 4),
        ),
    ];
    b.slab(ring, 0.0055, _metal, (g) {
      g
        ..fill(_metal, _Finish.metal)
        ..light(1.1, 0.8)
        ..each((u, v, c) {
          final x = u - cu, y = v - cv, d = math.sqrt(x * x + y * y) / r;
          if (d < 0.36) return 0xFF120F14;
          return d < 0.5 ? _GunPanel.times(c, y < 0 ? 1.4 : 0.5) : c;
        })
        ..wear(ring, math.min(wear, 2), wide: 0.003);
    });
  });

  // ---- the barrel
  made(WeaponSlot.barrel, () {
    b.tube(0.15, muzzle, line, 0.0115, _metal, mouth: true, (g) {
      g
        ..fill(_metal, _Finish.metal)
        ..light(1.15, 0.6);
    });
  });

  // ---- the grip
  final gripAt = [
    _onGrip(-0.066, -0.03),
    _onGrip(-0.07, 0.022),
    _onGrip(-0.03, 0.0195),
    _onGrip(0.01, 0.022),
    _onGrip(0.05, 0.024),
    _onGrip(0.056, -0.022),
    _onGrip(0.012, -0.0285),
    _onGrip(-0.03, -0.0245),
  ];
  made(WeaponSlot.gunGrip, () {
    b.slab(gripAt, 0.0185, _wrap, bevel: 0.0065, uses: const [_metal], (g) {
      final panel = _inset(gripAt, 0.0075);
      g
        ..fill(_wrap, _Finish.wood, grain: math.pi / 2 - swordSlant)
        ..light(1.1, 0.72)
        ..seam([...panel, panel.first], dark: 0.4)
        ..wear(gripAt, wear)
        ..damage(math.min(hurt, 2), 21);
      final (a, c) = _onGrip(-0.048, -0.004);
      final (e, f) = _onGrip(0.026, -0.002);
      g
        ..screw(a, c, 0.0055, a: 0.9)
        ..screw(e, f, 0.0055, a: -0.4);
    });
  });

  // ---- the magazine's foot under it
  if (part(WeaponSlot.magazine).id != 'none') {
    made(WeaponSlot.magazine, role: 'magazine', () {
      final foot = [
        _onGrip(-0.081, -0.032),
        _onGrip(-0.085, 0.028),
        _onGrip(-0.0715, 0.027),
        _onGrip(-0.0675, -0.031),
      ];
      b.slab(foot, 0.0165, _metal, (g) {
        g
          ..fill(_metal, _Finish.metal)
          ..light(1.1, 0.7)
          ..wear(foot, wear);
      });
    });
  }

  // ---- the sights
  if (part(WeaponSlot.sights).id != 'none') {
    made(WeaponSlot.sights, role: 'slide', () {
      for (final shape in const [
        [(-0.044, 0.112), (-0.026, 0.112), (-0.03, 0.12), (-0.042, 0.12)],
        [(0.138, 0.112), (0.156, 0.112), (0.152, 0.122), (0.147, 0.122)],
      ]) {
        b.slab(shape, shape.first.$1 < 0 ? 0.009 : 0.0035, _metal, open: {0}, (
          g,
        ) {
          g
            ..fill(_metal, _Finish.metal)
            ..light(1.2, 0.7);
        });
      }
    });
  }

  b.gunPoints = GunInfo(
    muzzle: _g(muzzle, line),
    eject: _g(0.051, 0.1, -0.0165),
    aim: _g(1, 0),
  );
  return (null, false, colors);
}

/// What a gun is to shoot with, in its own axes from the middle of the
/// fist (metres): where its shots leave it ([muzzle]) and which way
/// ([aim], unit), and where its empty shells come out ([eject]).
class GunInfo {
  const GunInfo({required this.muzzle, required this.eject, required this.aim});
  final Vector3 muzzle, eject, aim;
}

/// [d]'s points (null: not a gun).
GunInfo? gunInfo(WeaponDesign d) {
  final t = weaponType(d.type);
  if (t?.kind != WeaponKind.gun) return null;
  final n = d.normalized;
  final b = _Builder()..design = n;
  _buildGun(b, n, t!.colourway(n.colourway));
  return b.gunPoints;
}
