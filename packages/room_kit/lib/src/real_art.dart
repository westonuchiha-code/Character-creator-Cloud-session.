/// The pictures drawn for the realistic style's things ([realTextures],
/// `re_<name>`): dials, screens, clock faces, woven cloth. Drawn in code,
/// soft-edged and dirty, no words or makers' names. The grey ones are
/// tinted by the part they are on, so a colourway changes them.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'realistic_look.dart' show realNoise;
import 'skater_art.dart' show RoomTexture;

/// A picture being drawn, by the metre-less 0..1 way across and down.
class _Pic {
  _Pic(this.w, this.h, int fill)
    : px = Uint32List(w * h)..fillRange(0, w * h, fill);
  final int w, h;
  final Uint32List px;

  /// Every texel [c] of its colour and place.
  void each(int Function(int c, double x, double y) c) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        px[y * w + x] = c(px[y * w + x], x + 0.5, y + 0.5);
      }
    }
  }

  /// [c] laid where [far] (texels outside its edge) is under 0, its edge
  /// soft, [k] as strong.
  void shape(
    int c,
    double Function(double x, double y) far, {
    double k = 1,
    double soft = 1,
  }) => each((o, x, y) {
    final a = (0.5 - far(x, y) / soft).clamp(0.0, 1.0) * k;
    return a <= 0 ? o : _mix(o, c, a);
  });

  void box(num x0, num y0, num x1, num y1, int c, {double k = 1}) => shape(
    c,
    (x, y) => math.max(math.max(x0 - x, x - x1), math.max(y0 - y, y - y1)),
    k: k,
  );

  void disc(num cx, num cy, num r, int c, {double k = 1, double soft = 1}) =>
      shape(
        c,
        (x, y) => math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) - r,
        k: k,
        soft: soft,
      );

  void ring(num cx, num cy, num r, num wide, int c, {double k = 1}) => shape(
    c,
    (x, y) =>
        (math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) - r).abs() -
        wide / 2,
    k: k,
  );

  void line(num x0, num y0, num x1, num y1, num wide, int c, {double k = 1}) {
    final dx = x1 - x0, dy = y1 - y0, l2 = dx * dx + dy * dy;
    shape(c, (x, y) {
      final t = (((x - x0) * dx + (y - y0) * dy) / l2).clamp(0.0, 1.0);
      final a = x - x0 - dx * t, b = y - y0 - dy * t;
      return math.sqrt(a * a + b * b) - wide / 2;
    }, k: k);
  }

  /// Old: mottled by [k], darker toward its edges by [edge].
  void age(double k, {double edge = 0, int seed = 1}) => each((c, x, y) {
    final u = x / w, v = y / h;
    final n =
        realNoise(u * 5, v * 5, 5, seed) * 0.5 +
        realNoise(u * 13, v * 13, 13, seed + 1) * 0.3 +
        realNoise(u * 41, v * 41, 41, seed + 2) * 0.2;
    final e = math.max((u * 2 - 1).abs(), (v * 2 - 1).abs());
    return _times(c, 1 + (n - 0.5) * 2 * k - edge * math.pow(e, 4));
  });
}

int _c(num v) => v.round().clamp(0, 255);
int _grey(num v) => 0xFF000000 | _c(v) << 16 | _c(v) << 8 | _c(v);
int _mix(int a, int b, double k) {
  int m(int s) => _c((a >> s & 255) * (1 - k) + (b >> s & 255) * k) << s;
  return 0xFF000000 | m(16) | m(8) | m(0);
}

int _times(int c, double k) =>
    0xFF000000 |
    _c((c >> 16 & 255) * k) << 16 |
    _c((c >> 8 & 255) * k) << 8 |
    _c((c & 255) * k);

RoomTexture _pic(String id, int w, int h, int fill, void Function(_Pic p) d) =>
    RoomTexture.made(id, w, h, () {
      final p = _Pic(w, h, fill);
      d(p);
      return p.px;
    });

/// The glass of a tube that is off: green-black, the room's window a
/// faint patch on it, dust low down.
void _tubeOff(_Pic p) {
  p.each((c, x, y) {
    final u = x / p.w, v = y / p.h;
    final e = math.max((u * 2 - 1).abs(), (v * 2 - 1).abs());
    return _times(0xFF3A423C, 1.05 - 0.55 * math.pow(e, 3));
  });
  // (A window's light, bent by the glass.)
  p.shape(
    0xFF9AA69C,
    (x, y) {
      final u = x / p.w - 0.27, v = y / p.h - 0.28 - 0.3 * u * u;
      return (math.max(u.abs() / 0.13, v.abs() / 0.17) - 1) * 9;
    },
    k: 0.34,
    soft: 5,
  );
  p.age(0.08, seed: 5);
  p.each((c, x, y) {
    final v = y / p.h;
    return _mix(
      c,
      0xFF8A8474,
      0.16 * math.max(0, v - 0.45) * realNoise(x / 3, y / 3, 64, 9),
    );
  });
}

/// A late film, black and white, no signal to speak of: a road through
/// bare trees under a pale sky, a house with one lit window.
void _tubeFilm(_Pic p) {
  final w = p.w, h = p.h;
  p.each((c, x, y) {
    final v = y / h;
    return _grey(
      v < 0.6
          ? 168 - v * 90 + 40 * realNoise(x / 26, y / 9, 32, 3)
          : 58 + 20 * v,
    );
  });
  // (Far woods.)
  p.shape(
    _grey(74),
    (x, y) => (h * (0.5 - 0.07 * realNoise(x / 5, 0, 64, 6)) - y).abs() < 0
        ? 1
        : math.max(
            h * (0.5 - 0.07 * realNoise(x / 5, 0.5, 64, 6)) - y,
            y - h * 0.62,
          ),
  );
  // (The house.)
  p.box(w * .62, h * .4, w * .82, h * .62, _grey(38));
  p.shape(_grey(28), (x, y) {
    final u = (x - w * .72).abs();
    return math.max(u * 0.75 - (y - h * .24), y - h * .41) * 0.8;
  });
  p.box(w * .665, h * .46, w * .705, h * .53, _grey(236));
  // (The road.)
  p.shape(_grey(122), (x, y) {
    final v = (y / h - 0.61) / 0.39;
    if (v < 0) return 5;
    final mid = w * (0.56 - 0.1 * v), half = w * (0.02 + 0.3 * v);
    return (x - mid).abs() - half;
  });
  // (Near trees.)
  for (final (x, r, l) in const [
    (.1, 5.0, .03),
    (.3, 2.6, -.04),
    (.93, 4.0, -.02),
  ]) {
    p.line(w * x, h * 1.0, w * (x + l), -4, r, _grey(16));
    for (var i = 0; i < 4; i++) {
      final y = h * (.12 + .13 * i), s = i.isEven ? 1 : -1;
      final at = w * (x + l * (1 - y / h));
      p.line(at, y, at + s * w * .11, y - h * .13, 1.4, _grey(20));
      p.line(
        at + s * w * .06,
        y - h * .07,
        at + s * w * .13,
        y - h * .05,
        1,
        _grey(26),
      );
    }
  }
  p.each((c, x, y) {
    final u = x / w, v = y / h;
    final e = math.max((u * 2 - 1).abs(), (v * 2 - 1).abs());
    final line = y.floor().isEven ? 1.0 : 0.82;
    final snow = 0.86 + 0.28 * realNoise(x * 0.9, y * 0.9, 256, 21);
    final bar = 1 + 0.16 * math.exp(-math.pow((v - .72) * 14, 2));
    final k = line * snow * bar * (1.06 - 0.4 * math.pow(e, 5));
    final g = _times(c, k);
    // (The tube's own blue.)
    return 0xFF000000 |
        _c((g >> 16 & 255) * .84) << 16 |
        _c((g >> 8 & 255) * .96) << 8 |
        _c((g & 255) * 1.1 + 8);
  });
}

/// Snow on an empty channel, rolling bands in it.
void _tubeSnow(_Pic p) => p.each((c, x, y) {
  final u = x / p.w, v = y / p.h;
  final e = math.max((u * 2 - 1).abs(), (v * 2 - 1).abs());
  final n = realNoise(x * 1.7 + (y.floor() * 13) % 7, y * 1.3, 512, 31);
  final m = realNoise(x * 0.6, y * 1.1, 256, 37);
  final band = 1 + 0.22 * math.sin(v * 15 + 1) * math.sin(v * 4);
  final l =
      (30 + 220 * math.pow(n * .7 + m * .4, 1.6)) *
      band *
      (1.04 - 0.4 * math.pow(e, 5)) *
      (y.floor().isEven ? 1 : 0.84);
  return 0xFF000000 | _c(l * .88) << 16 | _c(l * .97) << 8 | _c(l * 1.05 + 8);
});

/// The set's control side: two channel dials' marks over the slots of a
/// speaker, dust in the corners.
void _tubePanel(_Pic p) {
  final w = p.w.toDouble();
  p.each((c, x, y) => _grey(66 + 14 * realNoise(x / 1.2, y / 22, 128, 3)));
  for (final cy in [w * .52, w * 1.42]) {
    p.disc(w / 2, cy, w * .41, _grey(34));
    p.ring(w / 2, cy, w * .41, 1.6, _grey(150), k: .8);
    for (var i = 0; i < 13; i++) {
      final a = (i / 13 * 2 + .5) * math.pi;
      p.line(
        w / 2 + math.cos(a) * w * .33,
        cy + math.sin(a) * w * .33,
        w / 2 + math.cos(a) * w * .385,
        cy + math.sin(a) * w * .385,
        1.6,
        _grey(206),
        k: .85,
      );
    }
  }
  for (var y = w * 2.28; y < p.h - w * .12; y += w * .125) {
    p.box(w * .12, y, w * .88, y + w * .06, _grey(12));
    p.box(w * .12, y + w * .06, w * .88, y + w * .075, _grey(120), k: .6);
  }
  p.age(.14, edge: .3, seed: 12);
}

/// The strip behind a stove's five knobs: a ring of heat marks round
/// each, grease run down from them. Grey: the enamel's own colour.
void _stoveStrip(_Pic p) {
  final w = p.w, h = p.h;
  for (var i = 0; i < 5; i++) {
    final cx = w * (.1 + .2 * i), cy = h * .5;
    p.ring(cx, cy, h * .36, 1.2, _grey(120), k: .7);
    for (var j = 0; j < 9; j++) {
      final a = (.75 + j / 8 * 1.5) * math.pi;
      p.line(
        cx + math.cos(a) * h * .38,
        cy + math.sin(a) * h * .38,
        cx + math.cos(a) * h * .45,
        cy + math.sin(a) * h * .45,
        j == 0 ? 3 : 1.5,
        _grey(j == 0 ? 20 : 70),
      );
    }
    p.shape(
      _grey(96),
      (x, y) => math.max((x - cx).abs() - h * .2 * (1.3 - y / h), cy - y),
      k: .28,
      soft: 10,
    );
  }
  p.age(.07, edge: .16, seed: 8);
}

/// A clock and minute-timer face, yellowed.
void _clock(_Pic p) {
  final r = p.w / 2;
  p.disc(r, r, r * .98, 0xFFD9CFB4);
  p.ring(r, r, r * .8, 1, 0xFF4A4238, k: .5);
  for (var i = 0; i < 60; i++) {
    final a = i / 30 * math.pi, long = i % 5 == 0;
    p.line(
      r + math.cos(a) * r * (long ? .66 : .75),
      r + math.sin(a) * r * (long ? .66 : .75),
      r + math.cos(a) * r * .8,
      r + math.sin(a) * r * .8,
      long ? 2.4 : 1,
      0xFF2A2622,
    );
  }
  p.line(r, r, r - r * .26, r - r * .36, 3.4, 0xFF1C1A18);
  p.line(r, r, r + r * .1, r + r * .66, 2.2, 0xFF1C1A18);
  p.disc(r, r, r * .08, 0xFF7A2A22);
  p.age(.12, edge: .2, seed: 14);
}

/// An oven door's window: brown-black glass, the racks behind it, baked
/// grease round its edges.
void _ovenGlass(_Pic p) {
  final w = p.w, h = p.h;
  p.each((c, x, y) => _mix(0xFF0E0C0B, 0xFF2A2420, 1 - y / h));
  for (final v in [.36, .66]) {
    p.line(4, h * v, w - 4, h * v, 1.6, 0xFF6A6258, k: .5);
    for (var x = 8.0; x < w - 6; x += 7) {
      p.line(x, h * v, x, h * (v + .06), 1, 0xFF5A5248, k: .3);
    }
  }
  p.shape(
    0xFFB8B4AC,
    (x, y) => ((x + y * .7) - w * .42).abs() - w * .07,
    k: .1,
    soft: 6,
  );
  p.each((c, x, y) {
    final u = x / w, v = y / h;
    final e = math.max((u * 2 - 1).abs(), (v * 2 - 1).abs());
    final n = realNoise(u * 14, v * 14, 14, 4);
    return _mix(
      c,
      0xFF5A3A1E,
      (math.pow(e, 7) * .9 * n + .05).clamp(0, 1).toDouble(),
    );
  });
}

/// A blanket of thick old wool, a broad check in it. Grey: tinted.
void _wool(_Pic p) => p.each((c, x, y) {
  final u = x / p.w, v = y / p.h;
  double band(double t) {
    final s = t * 2 % 1;
    return s < .34 ? .62 : (s > .62 && s < .7 ? .8 : 1);
  }

  final twill = ((x + y).floor() % 4 < 2) ? 1.03 : .96;
  final nap =
      .82 +
      .22 * realNoise(u * 48, v * 48, 48, 2) +
      .14 * realNoise(u * 9, v * 9, 9, 3);
  return _grey(222 * (band(u) + band(v)) / 2 * twill * nap);
});

/// Mattress ticking: narrow stripes, damp marks. Grey: tinted.
void _ticking(_Pic p) => p.each((c, x, y) {
  final u = x / p.w, v = y / p.h;
  final s = u * 13 % 1;
  final line = s < .22 ? .74 : (s > .36 && s < .46 ? .86 : 1.0);
  final n =
      realNoise(u * 4, v * 4, 4, 6) * .7 +
      realNoise(u * 11, v * 11, 11, 7) * .3;
  final damp = n > .56 && n < .62 ? .8 : (n >= .62 ? .9 : 1.0);
  return _grey(
    228 * line * damp * (.94 + .1 * realNoise(u * 60, v * 60, 60, 8)),
  );
});

/// Seen from a window at dusk: fog, bare trees in it, darker the nearer,
/// and the ground lost in it.
void _viewFogTrees(_Pic p) {
  final w = p.w, h = p.h;
  const sky = 0xFF66707A, low = 0xFF8A9196, ground = 0xFF3A4040;
  final px = [
    for (var y = 0; y < h; y++)
      for (var x = 0; x < w; x++)
        () {
          final v = y / h;
          final n = realNoise(x / 38, y / 13, 512, 41);
          final fog = _mix(sky, low, (v * 1.5 + 0.25 * n).clamp(0.0, 1.0));
          final g = ((v - 0.66) / 0.24 + 0.12 * n).clamp(0.0, 1.0);
          return _mix(fog, ground, g);
        }(),
  ];
  double r(int i, int j) =>
      (realNoise(i * 7.3 + .5, j * 5.1 + .5, 512, 9) + 1) / 2;
  void dot(double x, double y, double wide, int c, double k) {
    for (var i = (x - wide / 2).floor(); i <= (x + wide / 2).ceil(); i++) {
      final yy = y.round();
      if (yy < 0 || yy >= h) continue;
      final cover = (wide / 2 + .5 - (i + .5 - x).abs()).clamp(0.0, 1.0);
      if (cover <= 0) continue;
      final at = yy * w + i % w;
      px[at] = _mix(px[at], c, k * cover);
    }
  }

  void limb(
    double x,
    double y,
    double dx,
    double dy,
    double long,
    double wide,
    int c,
    double k,
    int seed,
    int deep,
  ) {
    var a = x, b = y, vx = dx;
    final steps = long.ceil() * 2;
    for (var i = 0; i < steps; i++) {
      final t = i / steps;
      vx += (r(seed + i ~/ 6, 3) - .5) * .06;
      a += vx * .5;
      b += dy * .5;
      dot(a, b, math.max(.7, wide * (1 - t * .8)), c, k);
      if (deep > 0 && i > steps * .3 && i % 13 == seed % 13) {
        final s = (i ~/ 13).isEven ? 1.0 : -1.0;
        limb(
          a,
          b,
          s * (.5 + .4 * r(seed + i, 5)),
          -.55,
          long * (.3 - .12 * t),
          math.max(.7, wide * .42),
          c,
          k,
          seed + i * 3 + 1,
          deep - 1,
        );
      }
    }
  }

  // (Far to near.)
  for (final (row, count, wide, c, k, foot) in const [
    (0, 17, 2.0, 0xFF59636A, .55, .72),
    (1, 11, 3.6, 0xFF3E474C, .75, .76),
    (2, 6, 7.0, 0xFF23292C, .92, .84),
  ]) {
    for (var i = 0; i < count; i++) {
      final x = (i + .15 + .7 * r(i, row * 11)) * w / count;
      final seed = row * 97 + i * 13;
      limb(
        x,
        h * foot,
        (r(seed, 2) - .5) * .12,
        -1,
        h * (foot - .02 - .16 * r(seed, 7)),
        wide * (.7 + .6 * r(seed, 4)),
        c,
        k,
        seed,
        2,
      );
    }
  }
  // (The fog lies over the trees' feet.)
  p.each((c, x, y) {
    final v = y / h;
    final mist =
        math.exp(-math.pow((v - .78) / .09, 2)) *
        (.55 + .25 * realNoise(x / 26, y / 8, 512, 77));
    return _mix(px[y.floor() * w + x.floor()], low, mist.clamp(0.0, .8));
  });
}

/// The realistic style's pictures by id.
final realTextures = <String, RoomTexture>{
  for (final t in [
    _pic('re_tube_off', 64, 48, 0xFF20241F, _tubeOff),
    _pic('re_tube_film', 128, 96, 0xFF808080, _tubeFilm),
    _pic('re_tube_snow', 128, 96, 0xFF808080, _tubeSnow),
    _pic('re_tube_panel', 48, 160, 0xFF444444, _tubePanel),
    _pic('re_stove_strip', 256, 48, _grey(232), _stoveStrip),
    _pic('re_clock', 64, 64, 0xFFB8AE96, _clock),
    _pic('re_oven_glass', 96, 64, 0xFF14110F, _ovenGlass),
    _pic('re_wool', 128, 128, 0xFFFFFFFF, _wool),
    _pic('re_view_fog_trees', 512, 256, 0xFF808080, _viewFogTrees),
    _pic('re_ticking', 128, 128, 0xFFFFFFFF, _ticking),
  ])
    t.id: t,
};
