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

/// A sofa's old figured cloth: pale leaves and flower heads in rows,
/// rubbed nearly away in places. Grey: tinted.
void _damask(_Pic p) => p.each((c, x, y) {
  final u = x / p.w * 4, v = y / p.h * 4;
  final row = v.floor();
  final a = (u + (row.isEven ? 0 : .5)) % 1 - .5, b = v % 1 - .5;
  final far = math.sqrt(a * a + b * b), turn = math.atan2(b, a);
  // (A flower head, a ring round it, a leaf each way between.)
  final head = far < .15 + .05 * math.cos(turn * 6);
  final core = far < .05;
  final ringed = (far - .29 - .02 * math.cos(turn * 12)).abs() < .016;
  final lx = a.abs() - .5, ly = b.abs() - .5;
  final leaf = (lx * lx * 6 + ly * ly * 22) < .32 && (lx + ly * .4).abs() > .02;
  final fig = (head && !core) || ringed || leaf ? 1.0 : 0.0;
  final rub = realNoise(x / p.w * 5, y / p.h * 5, 5, 61);
  final weave =
      ((x.floor() + y.floor() * 2) % 3 == 0 ? .93 : 1.0) *
      (.95 + .09 * realNoise(x / 1.5, y / 1.5, 85, 62));
  final stain = .88 + .14 * realNoise(x / p.w * 3, y / p.h * 3, 3, 63);
  return _grey(206 * (1 + .2 * fig * (.35 + .65 * rub)) * weave * stain);
});

/// Old polished veneer, its grain upright: its lacquer gone thin in
/// places, a few scratches. Grey: tinted.
void _veneer(_Pic p) => p.each((c, x, y) {
  final u = x / p.w, v = y / p.h;
  final sway = realNoise(u * 6, v * 2, 6, 81) * .035;
  final broad = realNoise((u + sway) * 14, v * 2, 14, 82);
  final fine = realNoise((u + sway) * 96, v * 7, 96, 83);
  final pore = realNoise((u + sway * .5) * 128, v * 16, 128, 84);
  final thin = realNoise(u * 3, v * 3, 3, 85);
  final nick = realNoise(u * 110, v * 9, 110, 86) > .955 ? 1.18 : 1.0;
  return _grey(
    206 *
        (.8 + .26 * broad) *
        (.92 + .14 * fine) *
        (pore > .8 ? .88 : 1) *
        (.92 + .15 * thin) *
        nick,
  );
});

/// An old mirror: a dim grey room in it, its silver spotted and gone at
/// the edges.
void _mirror(_Pic p) => p.each((c, x, y) {
  final u = x / p.w, v = y / p.h;
  final n = realNoise(x / 9, y / 9, 128, 71);
  final sheen = realNoise((u + v * .8) * 3, 2, 64, 72);
  final base = _mix(0xFF59605F, 0xFF8E9592, (sheen * .8 + .15).clamp(0.0, 1.0));
  final low = _mix(base, 0xFF4C4A44, (v * v * .6).clamp(0.0, 1.0));
  final e = math.min(math.min(u, 1 - u) * p.w, math.min(v, 1 - v) * p.h);
  final gone = (1 - e / (3 + 9 * n)).clamp(0.0, 1.0);
  final speck = realNoise(x / 1.6, y / 1.6, 128, 73) > .93 - .1 * n ? .6 : 0.0;
  return _mix(low, 0xFF2E2822, math.max(gone * .85, speck));
});

/// An instrument's dial: a needle resting low on a scale, no words.
void _dialFace(_Pic p) {
  final r = p.w / 2;
  p.disc(r, r, r * 1.02, 0xFFCFC6AA);
  for (var i = 0; i <= 20; i++) {
    final a = (150 + i * 12) * math.pi / 180, long = i % 5 == 0;
    p.line(
      r + math.cos(a) * r * (long ? .6 : .7),
      r + math.sin(a) * r * (long ? .6 : .7),
      r + math.cos(a) * r * .84,
      r + math.sin(a) * r * .84,
      long ? 2.4 : 1.1,
      i > 16 ? 0xFF8A3226 : 0xFF2A2622,
    );
  }
  const a = 205 * math.pi / 180;
  p.line(
    r - math.cos(a) * r * .16,
    r - math.sin(a) * r * .16,
    r + math.cos(a) * r * .72,
    r + math.sin(a) * r * .72,
    1.8,
    0xFF1C1A18,
  );
  p.disc(r, r, r * .09, 0xFF26221E);
  p.age(.14, edge: .2, seed: 15);
}

/// An oscilloscope's round screen, [on] with a trace across it.
void _scope(_Pic p, bool on) {
  final r = p.w / 2;
  for (var i = 1; i < 8; i++) {
    final c = on ? 0xFF1F4A34 : 0xFF2B332D;
    p.line(p.w * i / 8, 0, p.w * i / 8, p.h, .8, c, k: .8);
    p.line(0, p.h * i / 8, p.w, p.h * i / 8, .8, c, k: .8);
  }
  if (!on) {
    p.disc(r * .7, r * .6, r * .3, 0xFF6C756C, k: .18, soft: r * .4);
    return;
  }
  double y(double x) {
    final t = x / p.w;
    final beat = math.exp(-math.pow((t - .5) / .06, 2));
    return r * (1 - .14 * math.sin(t * 26) - .62 * beat * math.sin(t * 60));
  }

  for (final (wide, c, k) in const [
    (5.0, 0xFF2F9A5C, .4),
    (1.8, 0xFFB4F5C2, 1.0),
  ]) {
    for (var x = 0; x < p.w; x += 2) {
      p.line(x, y(x + 0.0), x + 2, y(x + 2.0), wide, c, k: k);
    }
  }
}

/// The light panel behind a tank: brightest at its middle, dimmed by
/// slime from the bottom up, strings of bubbles in front. Grey: tinted.
void _tankBack(_Pic p) {
  p.each((c, x, y) {
    final u = x / p.w * 2 - 1, v = y / p.h;
    final glow =
        .42 + .58 * math.exp(-(u * u * 1.5 + (v - .45) * (v - .45) * 5));
    final slime =
        realNoise(x / 9, y / 26, 64, 31) * .6 +
        realNoise(x / 3, y / 7, 64, 32) * .4;
    final low = ((v - .62) / .38 + (slime - .5) * .9).clamp(0.0, 1.0);
    return _grey(250 * glow * (1 - .62 * low) * (.88 + .2 * slime));
  });
  for (var s = 0; s < 4; s++) {
    for (var i = 0; i < 11; i++) {
      final at = realNoise(s * 9.1 + .5, i * 3.7 + .5, 64, 33);
      p.ring(
        p.w * (.2 + s * .2 + (at - .5) * .06),
        p.h * (i + at) / 11,
        1 + 1.6 * at,
        1,
        0xFFFFFFFF,
        k: .4,
      );
    }
  }
}

/// Chopped straw and shavings. Grey: tinted.
void _straw(_Pic p) {
  p.each((c, x, y) => _grey(120 + 50 * realNoise(x / 5, y / 5, 26, 51)));
  for (var i = 0; i < 260; i++) {
    double n(int k) => realNoise(i * 2.3 + .5, k * 7.7 + .5, 997, 52);
    final a = n(1) * math.pi * 4, long = 5 + 12 * n(2);
    final x = n(3) * p.w * 1.3 - p.w * .15, y = n(4) * p.h * 1.3 - p.h * .15;
    p.line(
      x,
      y,
      x + math.cos(a) * long,
      y + math.sin(a) * long,
      1 + 1.3 * n(5),
      _grey(150 + 105 * n(6)),
    );
  }
}

/// A sheet of lab notes: ruled, a curve plotted, writing too small to
/// read, a ring from a cup.
void _notes(_Pic p) {
  final w = p.w, h = p.h;
  for (var i = 0; i < 22; i++) {
    final y = h * (.08 + i * .041);
    if (y > h * .4 && y < h * .7) continue;
    var x = w * .1;
    var k = 0;
    while (x < w * (.6 + .3 * realNoise(i * 3.1 + .5, 2.5, 97, 53))) {
      final long = 3 + 7 * realNoise(i * 5.3 + .5, k * 3.3 + .5, 97, 54);
      p.line(x, y, x + long, y + (k.isEven ? .6 : -.6), 1.1, 0xFF3A3E52, k: .7);
      x += long + 2.5;
      k++;
    }
  }
  p.line(w * .14, h * .42, w * .14, h * .67, 1.2, 0xFF2C2A28);
  p.line(w * .14, h * .67, w * .86, h * .67, 1.2, 0xFF2C2A28);
  double curve(double t) =>
      h * (.65 - .2 * math.exp(-math.pow((t - .6) / .16, 2)) - .03 * t);
  for (var i = 0; i < 24; i++) {
    final a = i / 24, b = (i + 1) / 24;
    p.line(
      w * (.14 + a * .7),
      curve(a),
      w * (.14 + b * .7),
      curve(b),
      1.4,
      0xFF8A3226,
    );
  }
  p.ring(w * .72, h * .86, w * .17, 2.2, 0xFF7A5A36, k: .35);
  p.age(.1, edge: .14, seed: 55);
}

/// A shop's goods, drawn shapes and no words: tins (tomatoes, peas, a
/// fish, a pear, paint-plain stripes, a cow's head) over packets (wheat,
/// a sun, diamonds, a leaf, a cup, a plain band).
void _goods(_Pic p) {
  const s = 64.0;
  const back = [
    0xFFB9A98A, 0xFFB4AE8E, 0xFF5F7480, 0xFFA88A4C, 0xFF7C4438, 0xFF6E7A68, //
    0xFFB79A5E, 0xFF8C4A38, 0xFF55685E, 0xFFB5AC94, 0xFF6A4A36, 0xFF7E8478,
  ];
  for (var i = 0; i < 12; i++) {
    final x = (i % 6) * s, y = (i ~/ 6) * s;
    final cx = x + s / 2, cy = y + s / 2;
    p.box(x, y, x + s, y + s, back[i]);
    if (i < 6) {
      // (The tin's bright ends, a rule under each.)
      p.box(x, y, x + s, y + 4, 0xFF9C988E);
      p.box(x, y + s - 4, x + s, y + s, 0xFF8A867C);
      p.box(x, y + 9, x + s, y + 11, 0xFF6A3A2C, k: .8);
      p.box(x, y + s - 11, x + s, y + s - 9, 0xFF6A3A2C, k: .8);
    } else {
      p.box(x + 5, y + 5, x + s - 5, y + 7, 0xFF2E2A24, k: .6);
      p.box(x + 5, y + s - 7, x + s - 5, y + s - 5, 0xFF2E2A24, k: .6);
    }
    switch (i) {
      case 0:
        p.disc(cx, cy + 2, 13, 0xFF8E2F22);
        p.disc(cx - 4, cy - 3, 4, 0xFFC0705C, k: .6);
        for (final a in [-.9, 0.0, .9]) {
          p.line(cx, cy - 10, cx + 8 * math.sin(a), cy - 15, 2.4, 0xFF4E6030);
        }
      case 1:
        p.line(cx - 17, cy + 4, cx + 17, cy - 4, 12, 0xFF4E6A34);
        for (var k = -2; k <= 2; k++) {
          p.disc(cx + k * 6.4, cy - k * 1.5, 3.6, 0xFF8FA858);
        }
      case 2:
        p.shape(0xFFB8B8A8, (a, b) {
          final u = (a - cx + 3) / 17, v = (b - cy) / 7.5;
          return (math.sqrt(u * u + v * v) - 1) * 8;
        });
        p.line(cx + 12, cy, cx + 20, cy - 8, 4, 0xFFB8B8A8);
        p.line(cx + 12, cy, cx + 20, cy + 8, 4, 0xFFB8B8A8);
        p.disc(cx - 13, cy - 1.5, 1.5, 0xFF262422);
      case 3:
        p.disc(cx, cy + 6, 10, 0xFFC4B262);
        p.disc(cx, cy - 4, 6.5, 0xFFC4B262);
        p.line(cx, cy - 10, cx + 3, cy - 17, 2, 0xFF4A3A26);
      case 4:
        for (var k = 0; k < 3; k++) {
          p.box(x, y + 20 + k * 10, x + s, y + 24 + k * 10, 0xFFC2B08A, k: .85);
        }
      case 5:
        p.disc(cx, cy, 15, 0xFFB9AE90);
        p.disc(cx, cy + 5, 6.5, 0xFF8A6A56);
        p.disc(cx - 5, cy - 4, 1.8, 0xFF262422);
        p.disc(cx + 5, cy - 4, 1.8, 0xFF262422);
        p.line(cx - 10, cy - 9, cx - 16, cy - 13, 4, 0xFFB9AE90);
        p.line(cx + 10, cy - 9, cx + 16, cy - 13, 4, 0xFFB9AE90);
      case 6:
        for (final a in [-.35, 0.0, .35]) {
          for (var k = 0; k < 7; k++) {
            final h = 18 - k * 5.5;
            p.disc(cx + math.sin(a) * (18 + h), cy - h * .9, 2.8, 0xFF6E4E26);
          }
          p.line(cx, cy + 22, cx + math.sin(a) * 30, cy - 8, 1.4, 0xFF6E4E26);
        }
      case 7:
        p.disc(cx, cy, 10, 0xFFC9A24E);
        for (var k = 0; k < 12; k++) {
          final a = k * math.pi / 6;
          p.line(
            cx + math.cos(a) * 13,
            cy + math.sin(a) * 13,
            cx + math.cos(a) * 20,
            cy + math.sin(a) * 20,
            2.6,
            0xFFC9A24E,
          );
        }
      case 8:
        for (var a = 0; a < 3; a++) {
          for (var b = 0; b < 3; b++) {
            p.shape(
              (a + b).isEven ? 0xFFB7AB86 : 0xFF8C4A38,
              (u, v) =>
                  (u - x - 14 - a * 18).abs() + (v - y - 15 - b * 17).abs() - 8,
            );
          }
        }
      case 9:
        p.shape(0xFF4E6A40, (a, b) {
          final u = (a - cx) / 10, v = (b - cy) / 18;
          return (u.abs() + v * v - 1) * 9;
        });
        p.line(cx, cy - 16, cx, cy + 20, 1.6, 0xFFB5AC94);
      case 10:
        p.box(cx - 11, cy - 6, cx + 8, cy + 12, 0xFFC2B08A);
        p.ring(cx + 10, cy + 2, 6, 3, 0xFFC2B08A);
        p.line(cx - 6, cy - 10, cx - 3, cy - 19, 2, 0xFFC2B08A, k: .6);
        p.line(cx + 2, cy - 10, cx + 5, cy - 19, 2, 0xFFC2B08A, k: .6);
      default:
        p.box(x, cy - 9, x + s, cy + 9, 0xFFB0A486);
        p.disc(cx, cy, 6, 0xFF7C4438);
    }
  }
  p.age(.2, seed: 61);
}

/// Eight old magazine covers: a band where the name would be, a drawn
/// picture, faded.
void _covers(_Pic p) {
  const w = 64.0, h = 88.0;
  const back = [
    0xFF7E3B2E, 0xFF4C6272, 0xFFB5A47C, 0xFF3C4A40, //
    0xFF9A7C46, 0xFF5E4A5C, 0xFF8A948C, 0xFF2E3238,
  ];
  for (var i = 0; i < 8; i++) {
    final x = (i % 4) * w, y = (i ~/ 4) * h;
    final cx = x + w / 2, cy = y + 52;
    p.box(x, y, x + w, y + h, 0xFFBDB298);
    p.box(x + 3, y + 3, x + w - 3, y + 17, back[(i + 3) % 8]);
    p.box(x + 3, y + 20, x + w - 3, y + h - 3, back[i]);
    switch (i) {
      case 0: // (A house on a hill, one window lit.)
        p.disc(cx, y + 128, 52, 0xFF38302A);
        p.box(cx - 9, cy - 4, cx + 9, cy + 26, 0xFF241E1A);
        p.shape(0xFF241E1A, (a, b) => (a - cx).abs() * .9 - (b - cy + 16));
        p.box(cx - 3, cy + 6, cx + 2, cy + 12, 0xFFE0B860);
      case 1: // (A fish, leaping.)
        p.shape(0xFFB9BDB0, (a, b) {
          final u = (a - cx) / 20, v = (b - cy + (a - cx) * .5) / 8;
          return (math.sqrt(u * u + v * v) - 1) * 9;
        });
        p.box(x + 3, y + 72, x + w - 3, y + h - 3, 0xFF2F4450);
      case 2: // (A moth.)
        for (final s in [-1.0, 1.0]) {
          p.disc(cx + s * 11, cy - 5, 11, 0xFF6A4A36);
          p.disc(cx + s * 9, cy + 9, 8, 0xFF7E5A40);
          p.disc(cx + s * 12, cy - 5, 4, 0xFFC09A58);
        }
        p.line(cx, cy - 14, cx, cy + 16, 4, 0xFF2E2620);
      case 3: // (Fir trees and a moon.)
        p.disc(cx + 13, cy - 16, 8, 0xFFC9C0A0);
        for (final (a, b) in const [(-16, 0), (0, 8), (15, 3)]) {
          p.shape(
            0xFF1C2420,
            (u, v) => math.max(
              (u - cx - a).abs() * 2 - (v - cy + 14 - b),
              v - y - h + 3,
            ),
          );
        }
      case 4: // (An old car from the side.)
        p.box(cx - 22, cy + 2, cx + 22, cy + 13, 0xFF6A342A);
        p.box(cx - 11, cy - 8, cx + 10, cy + 3, 0xFF6A342A);
        p.box(cx - 8, cy - 5, cx + 7, cy + 2, 0xFFB8BDB4);
        for (final a in [-13.0, 13.0]) {
          p.disc(cx + a, cy + 14, 6, 0xFF26221E);
          p.disc(cx + a, cy + 14, 2.4, 0xFF9C988E);
        }
      case 5: // (A flower.)
        p.line(cx, cy, cx + 3, y + h - 4, 2.4, 0xFF55683E);
        for (var k = 0; k < 7; k++) {
          final a = k * math.pi * 2 / 7;
          p.disc(
            cx + math.cos(a) * 11,
            cy + math.sin(a) * 11 - 6,
            6,
            0xFFC49A8C,
          );
        }
        p.disc(cx, cy - 6, 6, 0xFF7A5A2C);
      case 6: // (A dog's head from the side.)
        p.disc(cx + 4, cy - 4, 13, 0xFF4A3C30);
        p.box(cx - 19, cy - 4, cx + 2, cy + 6, 0xFF4A3C30);
        p.line(cx + 12, cy - 10, cx + 15, cy + 8, 8, 0xFF2E261F);
        p.disc(cx - 18, cy - 2, 3, 0xFF1C1816);
        p.box(cx - 4, cy + 4, cx + 14, y + h - 3, 0xFF4A3C30);
      default: // (Rings, out of a dark sky.)
        for (var k = 1; k < 5; k++) {
          p.ring(cx, cy, k * 6.5, 1.8, 0xFF9AB0A4, k: 1 - k * .16);
        }
        p.disc(cx, cy, 3, 0xFFD8D8C0);
    }
    for (var k = 0; k < 2; k++) {
      p.box(
        x + 7,
        y + h - 14 + k * 4,
        x + 26 + k * 8,
        y + h - 12.4 + k * 4,
        0xFFC9C0A6,
        k: .7,
      );
    }
  }
  p.age(.2, seed: 62);
}

/// A register's price flags, four across: 0, 1, 5 and 0.
void _flags(_Pic p) {
  const w = 32.0;
  for (var i = 0; i < 4; i++) {
    final x = i * w, cx = x + w / 2;
    p.box(x + 1, 1, x + w - 1, 39, 0xFFCDC4AA);
    const ink = 0xFF231F1C;
    if (i == 1) {
      p.line(cx, 9, cx, 31, 4, ink);
      p.line(cx, 9, cx - 5, 14, 3, ink);
    } else if (i == 2) {
      p.line(cx - 6, 9, cx + 6, 9, 3.4, ink);
      p.line(cx - 6, 9, cx - 6, 19, 3.4, ink);
      p.shape(
        ink,
        (a, b) => a < cx - 5 && b < 27
            ? 9
            : (math.sqrt((a - cx) * (a - cx) + (b - 24) * (b - 24)) - 7).abs() -
                  1.8,
      );
    } else {
      p.shape(ink, (a, b) {
        final u = (a - cx) / 7, v = (b - 20) / 11;
        return (math.sqrt(u * u + v * v) - 1).abs() * 8 - 1.8;
      });
    }
  }
  p.age(.12, seed: 63);
}

/// Boiled sweets heaped in a jar, in old colours.
void _sweets(_Pic p) {
  const c = [0xFF9C3E2E, 0xFFB48A3A, 0xFF6E7C3C, 0xFFB9A88A, 0xFF7A4A5A];
  for (var i = 0; i < 90; i++) {
    double n(int k) => realNoise(i * 2.9 + .5, k * 6.1 + .5, 997, 64);
    final x = n(1) * p.w, y = n(2) * p.h, r = 4.4 + n(3) * 1.6;
    p.disc(x, y, r + .8, 0xFF3A2A20, k: .6);
    p.disc(x, y, r, c[i % 5]);
    p.disc(x - r * .3, y - r * .3, r * .3, 0xFFE8DCC4, k: .5);
  }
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
    _pic('re_damask', 128, 128, 0xFFFFFFFF, _damask),
    _pic('re_veneer', 128, 128, 0xFFFFFFFF, _veneer),
    _pic('re_mirror', 64, 256, 0xFF808080, _mirror),
    _pic('re_dial', 64, 64, 0xFF26221E, _dialFace),
    _pic('re_scope', 64, 64, 0xFF0C1F16, (p) => _scope(p, true)),
    _pic('re_scope_off', 64, 64, 0xFF1C231E, (p) => _scope(p, false)),
    _pic('re_tank_back', 64, 128, 0xFFFFFFFF, _tankBack),
    _pic('re_straw', 128, 128, 0xFFFFFFFF, _straw),
    _pic('re_notes', 96, 132, 0xFFC9C0A4, _notes),
    _pic('re_goods', 384, 128, 0xFF808080, _goods),
    _pic('re_covers', 256, 176, 0xFF808080, _covers),
    _pic('re_flags', 128, 40, 0xFF26221E, _flags),
    _pic('re_sweets', 64, 64, 0xFF5A3C2C, _sweets),
    _pic('re_ticking', 128, 128, 0xFFFFFFFF, _ticking),
  ])
    t.id: t,
};
