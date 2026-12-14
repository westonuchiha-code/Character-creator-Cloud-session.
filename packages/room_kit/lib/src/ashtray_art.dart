/// The ashtrays' pictures ([ashtrayTextures], spread into roomTextures):
/// ash, soot, two drippy glazes (dark rim running into honey, or combed
/// rings), the oval's green glaze (plain or speckled), a pressed tin's
/// steel, the arcade ashtrays' melamine and their printed sides, and the
/// old cube console's sides, top and sooty well.
///
/// Our own art only: no real make, no logos. The names printed on the
/// arcade ashtrays are made up (VOLTARO, KOMETRA), in font_kit's Arcade
/// font (no S, G or W: they read badly in it).
///
/// Grey pictures are painted over the grain of the owner's photo tiles
/// (enamel, plastic, the metal tiles) in flat steps with 15-bit colour:
/// the part's colour tints them. Colour pictures are painted over the
/// same grain: a colourway turns their main colour (the commonest), the
/// rest kept in step.
///
/// Pictures round a dish: u once round it (left to right seen from the
/// front, the front at u = 0.75), v down its side from the rim (row 0
/// at the top).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

// ------------------------------------------------------------ painters

/// How light each texel is against the base (-1 darkest, 0 the base, 1
/// lightest): the grey pictures.
class _Paint {
  _Paint(this.w, this.h) : l = Float32List(w * h);
  final int w, h;
  final Float32List l;

  int _i(int x, int y) => (y % h) * w + x % w;
  void add(int x, int y, double v) => l[_i(x, y)] += v;

  /// A photo tile's grain over everything, [k] strong.
  void grain(String photo, double k) {
    final p = roomPhotos[photo];
    if (p == null) return;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        add(x, y, p.at(x, y) * k);
      }
    }
  }
}

/// A colour picture: each texel's colour and a lightness on top (-1..1).
class _Pic {
  _Pic(this.w, this.h, int bg)
    : c = Uint32List(w * h)..fillRange(0, w * h, bg),
      l = Float32List(w * h);
  final int w, h;
  final Uint32List c;
  final Float32List l;

  /// (Round a dish: x goes round.)
  void set(int x, int y, int col) {
    final wx = x % w;
    if (y >= 0 && y < h) c[y * w + wx] = col;
  }

  int get(int x, int y) => c[(y.clamp(0, h - 1)) * w + x % w];

  void shade(int x, int y, double v) {
    final wx = x % w;
    if (y >= 0 && y < h) l[y * w + wx] += v;
  }

  void rect(int x0, int y0, int x1, int y1, int col) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        set(x, y, col);
      }
    }
  }

  void disc(double cx, double cy, double r, int col) {
    for (var y = (cy - r - 1).floor(); y <= (cy + r + 1).ceil(); y++) {
      for (var x = (cx - r - 1).floor(); x <= (cx + r + 1).ceil(); x++) {
        final dx = x - cx, dy = y - cy;
        if (dx * dx + dy * dy <= r * r) set(x, y, col);
      }
    }
  }

  /// [text] in [font] with its ink's middle at ([x], [y]).
  void print(PixelFont font, String text, int x, int y, int col) {
    final (ink, iw, ih) = _inked(font, text);
    final ox = x - iw ~/ 2, oy = y - ih ~/ 2;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (ink[j * iw + i]) set(ox + i, oy + j, col);
      }
    }
  }

  /// A photo tile's grain over everything, [k] strong; then flat
  /// lightness steps and 15-bit colour.
  Uint32List finish(String photo, double k) {
    final p = roomPhotos[photo];
    final px = Uint32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        final g = p == null ? 0.0 : p.at(x, y) * k;
        final v = ((l[i] + g) / _step).round() * _step;
        px[i] = to15(_lit(c[i], v.clamp(-1.0, 1.0)));
      }
    }
    return px;
  }
}

final _arcade = buildArcadeFont();

final _inks = <String, (List<bool>, int, int)>{};

/// [text]'s ink in [font], cropped to its dots: (ink, width, height).
(List<bool>, int, int) _inked(PixelFont font, String text) =>
    _inks['${identityHashCode(font)} $text'] ??= () {
      final buf = PixelBuffer(200, 40);
      font.draw(
        buf,
        text,
        2,
        2,
        style: const PixelTextStyle(color: 0xFF000000),
      );
      var x0 = buf.width, y0 = buf.height, x1 = -1, y1 = -1;
      for (var y = 0; y < buf.height; y++) {
        for (var x = 0; x < buf.width; x++) {
          if (buf.at(x, y) >>> 24 == 0) continue;
          x0 = math.min(x0, x);
          y0 = math.min(y0, y);
          x1 = math.max(x1, x);
          y1 = math.max(y1, y);
        }
      }
      if (x1 < 0) return (const <bool>[], 0, 0);
      final w = x1 - x0 + 1, h = y1 - y0 + 1;
      return (
        [
          for (var y = y0; y <= y1; y++)
            for (var x = x0; x <= x1; x++) buf.at(x, y) >>> 24 != 0,
        ],
        w,
        h,
      );
    }();

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const _step = 1 / 7;

int _lit(int c, double v) {
  int ch(int s) {
    final a = c >> s & 255;
    final o = v < 0 ? a * (1 + v * 0.8) : a + (255 - a) * v * 0.8;
    return o.round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

int _grey(int v) => 0xFF000000 | v << 16 | v << 8 | v;

/// [a] to [b] by [t].
int _mix(int a, int b, double t) {
  int ch(int s) => ((a >> s & 255) + ((b >> s & 255) - (a >> s & 255)) * t)
      .round()
      .clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A grey picture [id], painted in light steps by [paint] round [base].
RoomTexture _gp(
  String id,
  int w,
  int h,
  int base,
  void Function(_Paint p) paint,
) => RoomTexture.made(id, w, h, () {
  final p = _Paint(w, h);
  paint(p);
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.6;
      final q = ((p.l[i] + d) / _step).round() * _step;
      px[i] = to15(_lit(base, q.clamp(-1.0, 1.0)));
    }
  }
  return px;
});

/// A colour picture [id] ([w]×[h] on [bg]) painted by [paint], with
/// [photo]'s grain [k] strong.
RoomTexture _cp(
  String id,
  int w,
  int h,
  int bg,
  String photo,
  double k,
  void Function(_Pic p) paint,
) => RoomTexture.made(id, w, h, () {
  final p = _Pic(w, h, bg);
  paint(p);
  return p.finish(photo, k);
});

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

double _rnd(int x, int y, int s) => (_hash(x, y, s) % 1000) / 1000;

// ------------------------------------------------------------------ ash

/// Ash: soft grey flakes, char-black flecks, a few pale curls and
/// brown shreds of burnt tobacco.
void _ash(_Paint p) {
  p.grain('paper', 0.12);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final r = _rnd(x, y, 31);
      p.add(x, y, (_rnd(x ~/ 2, y ~/ 2, 32) - 0.5) * 0.45);
      if (r < 0.07) p.add(x, y, -0.75);
      if (r > 0.95) p.add(x, y, 0.4);
      // (Grey curls: a flake's lit edge, its shadow under it.)
      if (_rnd(x, y, 33) < 0.05) {
        p.add(x, y, 0.3);
        p.add(x, y + 1, -0.3);
      }
    }
  }
}

/// Soot over a console's plastic: dark, smeared down from the top.
void _soot(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final r = _rnd(x, y ~/ 3, 41);
      p.set(x, y, _mix(0xFF2A2626, 0xFF4A4440, r));
      if (_rnd(x, y, 42) < 0.06) p.set(x, y, 0xFF8A8680);
    }
  }
}

// --------------------------------------------------------------- glazes

/// The glazed ashtray's colours: honey glaze (the commonest), its dark
/// iron rim, the mid brown where they run together, the bare foot.
const glazeHoney = 0xFFD08E3A, _glazeDark = 0xFF3A2012;
const _glazeMid = 0xFF7A4420, _foot = 0xFFE4CCA4;

/// A glazed ashtray's picture: v down from the foot (row 0) over the
/// outside (rows 0..23), the rim (24..31) and down the inside to the
/// middle (32..63). [drips]: the dark rim runs down in tongues both
/// ways; else combed rings round the inside under a short run.
void _glaze(_Pic p, bool drips) {
  final w = p.w;
  // (Each column's run: drips smoothed over three columns.)
  double run(int x, int s, double long) {
    var t = 0.0;
    for (var d = -1; d <= 1; d++) {
      t += _rnd((x + d) ~/ 2, 0, s) * (d == 0 ? 2 : 1);
    }
    t /= 4;
    return t * t * long;
  }

  for (var x = 0; x < w; x++) {
    final outRun = run(x, 51, drips ? 20 : 6);
    final inRun = run(x, 52, drips ? 34 : 8);
    for (var y = 0; y < p.h; y++) {
      int col;
      if (y < 2) {
        col = _foot;
      } else if (y >= 24 && y < 32) {
        col = _glazeDark;
      } else if (y < 24) {
        // (The outside: the rim's dark running down toward the foot.)
        final d = 24 - y;
        col = d < outRun
            ? _glazeDark
            : d < outRun + 3
            ? _glazeMid
            : glazeHoney;
      } else {
        final d = y - 31;
        col = d < inRun
            ? (d < inRun * 0.6 ? _glazeDark : _glazeMid)
            : glazeHoney;
        if (!drips && col == glazeHoney && (y - 32) % 6 < 2) {
          col = _mix(glazeHoney, _glazeMid, 0.45);
        }
      }
      p.set(x, y, col);
      // (Gloss: the glaze pools darker low on each wall, lighter on top.)
      if (y > 50) p.shade(x, y, -0.12);
      if (y == 30 || y == 26) p.shade(x, y, 0.25);
      if (_rnd(x, y, 53) < 0.03) p.shade(x, y, -0.35);
    }
  }
  // Streaks into the honey: thin dark lines down each side.
  for (var i = 0; i < 18; i++) {
    final x = (_rnd(i, 0, 54) * w).floor();
    final len = 6 + (_rnd(i, 1, 54) * (drips ? 18 : 6)).floor();
    for (var d = 0; d < len; d++) {
      p.set(x, 32 + d, d < len - 3 ? _glazeMid : _glazeDark);
    }
  }
}

/// The oval ashtray's greens: the glaze (commonest), thin on its edges.
const ovalGreen = 0xFF4E7A2C, _ovalThin = 0xFF8EAE56, _ovalPool = 0xFF2E4E18;

/// The oval's glaze: rows as [_glaze]'s; lighter where it runs thin over
/// the rim, pooled darker in the bottom. [speckled]: dark and cream
/// flecks all over.
void _oval(_Pic p, bool speckled) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      var col = ovalGreen;
      if (y < 2) col = _foot;
      if (y >= 25 && y < 31) col = _ovalThin;
      if ((y == 24 || y == 31) && _rnd(x ~/ 2, y, 61) < 0.6) {
        col = _ovalThin;
      }
      if (y > 52 && _rnd(x ~/ 3, y ~/ 2, 62) < 0.5) col = _ovalPool;
      p.set(x, y, col);
      if (speckled) {
        final r = _rnd(x, y, 63);
        if (r < 0.06) p.set(x, y, _ovalPool);
        if (r > 0.96) p.set(x, y, 0xFFEAE2C4);
      }
      if (y == 27) p.shade(x, y, 0.2);
    }
  }
}

// ------------------------------------------------------------------ tin

/// A pressed tin's steel (rows as [_glaze]'s): spun rings, rings
/// pressed in the bottom, a few scratches and a scorch in the middle.
void _tin(_Paint p) {
  p.grain('silver_chrome', 0.1);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, (_rnd(0, y, 71) - 0.5) * 0.18);
      if (y > 44 && y % 5 == 0) p.add(x, y, -0.3);
      if (y > 44 && y % 5 == 1) p.add(x, y, 0.2);
      if (y > 56) p.add(x, y, -0.2 * (y - 56) / 8);
    }
  }
  for (var i = 0; i < 10; i++) {
    final x0 = (_rnd(i, 0, 72) * p.w).floor();
    final y0 = 30 + (_rnd(i, 1, 72) * 28).floor();
    for (var d = 0; d < 5; d++) {
      p.add(x0 + d, y0 + d ~/ 2, 0.35);
    }
  }
}

// -------------------------------------------------------------- melamine

/// The arcade ashtrays' melamine red (every picture's commonest).
const melRed = 0xFFD8282C;

/// Plain melamine: the plastic's grain, a few scuffs.
void _mel(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (_rnd(x, y, 81) < 0.04) p.shade(x, y, 0.25);
    }
  }
}

/// A printed side (u once round, the front at u = 0.75; row 0 at the
/// rim): a made-up arcade maker's name and badge in white on the front,
/// its little badge again on the back. [voltaro]: VOLTARO's lightning
/// bolt in a ring; else KOMETRA's comet.
void _melSide(_Pic p, bool voltaro) {
  _mel(p);
  const ink = 0xFFF6F4EE;
  final fx = p.w * 3 ~/ 4, cy = p.h ~/ 2;
  final name = voltaro ? 'VOLTARO' : 'KOMETRA';
  final (_, iw, _) = _inked(_arcade, name);
  final tx = fx + 8;
  p.print(_arcade, name, tx, cy, ink);
  void badge(int bx, int by) {
    if (voltaro) {
      // A ring with a bolt through it.
      for (var a = 0; a < 40; a++) {
        final t = a / 40 * 2 * math.pi;
        p.set(
          (bx + 6.5 * math.cos(t)).round(),
          (by + 6.5 * math.sin(t)).round(),
          ink,
        );
      }
      const bolt = [
        (1, -5), (0, -4), (0, -3), (-1, -2), (-1, -1), (-2, 0), //
        (-1, 0), (0, 0), (1, 0), (2, 0), (1, 1), (1, 2), (0, 3),
        (0, 4), (-1, 5), (2, -1), (-1, 1),
      ];
      for (final (dx, dy) in bolt) {
        p.set(bx + dx, by + dy, ink);
      }
    } else {
      // A comet: a round head, three tails streaming back.
      p.disc(bx + 3.0, by - 2.0, 3.2, ink);
      for (var d = 0; d < 9; d++) {
        p.set(bx + 1 - d, by - 1 + d ~/ 3, ink);
        if (d < 7) p.set(bx + 2 - d, by + 2 + d ~/ 3, ink);
        if (d < 5) p.set(bx + 2 - d, by - 4 + d ~/ 3, ink);
      }
    }
  }

  badge(tx - iw ~/ 2 - 12, cy);
  badge(p.w ~/ 4, cy);
}

// -------------------------------------------------------------- console

/// The console's plastic (every console picture's commonest).
const consoleInk = 0xFF3E3A4A;

/// Dirt, scuffs and burns over a console picture: grey smudges of ash,
/// brown grime, pale scratches.
void _grime(_Pic p, int seed, {int smudges = 30, bool rowZero = true}) {
  // (Lightness only, so a colourway keeps it the plastic's own colour:
  // ash lighter, grime darker; most of it where ash falls: near row 0,
  // or with [rowZero] off near the last row.)
  for (var i = 0; i < smudges; i++) {
    final cx = _rnd(i, 0, seed) * p.w;
    final f = _rnd(i, 1, seed);
    final cy = rowZero ? p.h * f * f : p.h * (1 - f * f);
    final r = 1.5 + _rnd(i, 2, seed) * 3.5;
    final ash = _rnd(i, 3, seed) < 0.6;
    for (var y = (cy - r).floor(); y <= (cy + r).ceil(); y++) {
      for (var x = (cx - r * 1.6).floor(); x <= (cx + r * 1.6).ceil(); x++) {
        final dx = (x - cx) / 1.6, dy = y - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > r || _rnd(x, y, seed + 1) < 0.3) continue;
        p.shade(x, y, ash ? 0.18 : -0.2);
      }
    }
  }
  for (var i = 0; i < 10; i++) {
    final x0 = (_rnd(i, 4, seed) * p.w).floor();
    final y0 = (_rnd(i, 5, seed) * p.h).floor();
    final len = 3 + (_rnd(i, 6, seed) * 5).floor();
    for (var d = 0; d < len; d++) {
      p.shade(x0 + d, y0 + (d * _rnd(i, 7, seed)).floor(), 0.3);
    }
  }
}

/// A cigarette burn at ([x], [y]), [len] long down the picture: a
/// dark melted groove, a scorched edge and a lit melted lip.
void _burn(_Pic p, int x, int y, int len) {
  // (In the plastic's own colour, darkened: a colourway keeps it in step.)
  for (var d = 0; d < len; d++) {
    final w = d < 1 || d >= len - 1 ? 0 : 1;
    for (var k = -w; k <= w; k++) {
      p.set(x + k, y + d, _mix(p.get(x + k, y + d), 0xFF000000, 0.8));
      if (d % 3 == 1) p.shade(x + k, y + d, -0.4);
    }
    p.set(x - w - 1, y + d, _mix(p.get(x - w - 1, y + d), 0xFF000000, 0.5));
    p.shade(x + w + 1, y + d, 0.3);
  }
}

/// The console's sides (u once round, the front at u = 0.75, its faces a
/// quarter each; row 0 at the top edge): a seam round it, two square pad
/// ports, a round power button, a slot and a light on the front; louvres
/// down the sides; sockets and a fan grille on the back. Then grime and
/// burns.
void _conSide(_Pic p) {
  const dark = 0xFF141218, seam = 0xFF26222E, lip = 0xFF5A5468;
  final q = p.w ~/ 4;
  // (Faces: back x q/2..3q/2, left 3q/2..5q/2, front 5q/2..7q/2, right.)
  final front = 5 * q ~/ 2, back = q ~/ 2, left = 3 * q ~/ 2;
  for (var x = 0; x < p.w; x++) {
    p.set(x, 13, seam);
    p.shade(x, 14, 0.2);
  }
  // Front: two square ports.
  for (final px in [front + 12, front + 26]) {
    p.rect(px, 26, px + 8, 32, dark);
    for (var i = px + 2; i <= px + 6; i++) {
      p.set(i, 29, 0xFF3A3640);
    }
    for (var i = px; i <= px + 8; i++) {
      p.set(i, 25, lip);
    }
  }
  // The power button, its ring, a light; a long slot above.
  p.disc(front + 50.0, 29, 4, dark);
  p.disc(front + 50.0, 29, 2.6, 0xFF6A6478);
  p.shade(front + 49, 28, 0.3);
  p.set(front + 41, 33, 0xFF30C860);
  p.rect(front + 10, 19, front + 54, 20, dark);
  // Sides: louvres.
  for (final sx in [left, front + q]) {
    for (var y = 20; y < 42; y += 3) {
      for (var x = sx + 14; x < sx + q - 14; x++) {
        p.set(x, y, dark);
        p.shade(x, y + 1, 0.2);
      }
    }
  }
  // Back: a fan grille (rings of dots), a round jack, a wide socket.
  for (var r = 2; r <= 8; r += 3) {
    for (var a = 0; a < r * 6; a++) {
      final t = a / (r * 6) * 2 * math.pi;
      p.set(
        (back + 18 + r * math.cos(t)).round(),
        (30 + r * math.sin(t)).round(),
        dark,
      );
    }
  }
  p.disc(back + 38.0, 30, 2.4, dark);
  p.rect(back + 45, 27, back + 56, 32, dark);
  p.rect(back + 47, 29, back + 54, 30, 0xFF7A7488);
  _grime(p, 91, smudges: 22);
  _burn(p, front + 36, 0, 6);
  _burn(p, left + 20, 0, 4);
  _burn(p, back + 50, 1, 5);
  // (A sticky ring where a can stood against it, low on the left.)
  for (var a = 0; a < 30; a++) {
    final t = a / 30 * 2 * math.pi;
    p.set(
      (left + 44 + 5 * math.cos(t)).round(),
      (40 + 3 * math.sin(t)).round(),
      _mix(consoleInk, 0xFF000000, 0.45),
    );
  }
}

/// The console's top (u once round, the front at u = 0.75; v from the
/// outer edge, row 0, in to the well's edge): smudged ash, burns where
/// cigarettes were left on the edge, the broken lid's two hinge slots at
/// the back.
void _conTop(_Pic p) {
  const dark = 0xFF141218;
  final q = p.w ~/ 4;
  for (var x = 0; x < p.w; x++) {
    p.shade(x, 3, 0.25);
    p.shade(x, p.h - 3, -0.2);
  }
  for (final hx in [q - 12, q + 8]) {
    p.rect(hx, p.h - 8, hx + 4, p.h - 1, dark);
  }
  _grime(p, 93, smudges: 34, rowZero: false);
  for (var i = 0; i < 9; i++) {
    final x = (_rnd(i, 0, 94) * p.w).floor();
    _burn(p, x, p.h - 14 + (_rnd(i, 1, 94) * 4).floor(), 10);
  }
}

/// The well the lid shut over: soot, ash stuck to it.
void _conWell(_Pic p) {
  _soot(p);
  for (var x = 0; x < p.w; x++) {
    for (var y = 0; y < 3; y++) {
      p.set(x, y, _mix(consoleInk, 0xFF2A2626, y / 3));
    }
  }
}

/// The ashtrays' pictures, by id.
final ashtrayTextures = <String, RoomTexture>{
  'at_ash': _gp('at_ash', 32, 32, _grey(0xB4), _ash),
  'at_glazeA': _cp('at_glazeA', 128, 64, glazeHoney, 'enamel', 0.05, (p) {
    _glaze(p, true);
  }),
  'at_glazeB': _cp('at_glazeB', 128, 64, glazeHoney, 'enamel', 0.05, (p) {
    _glaze(p, false);
  }),
  'at_ovalA': _cp('at_ovalA', 128, 64, ovalGreen, 'enamel', 0.05, (p) {
    _oval(p, false);
  }),
  'at_ovalB': _cp('at_ovalB', 128, 64, ovalGreen, 'enamel', 0.05, (p) {
    _oval(p, true);
  }),
  'at_tin': _gp('at_tin', 64, 64, _grey(0xC8), _tin),
  'at_mel': _cp('at_mel', 16, 16, melRed, 'plastic', 0.06, _mel),
  'at_melA': _cp('at_melA', 256, 24, melRed, 'plastic', 0.06, (p) {
    _melSide(p, true);
  }),
  'at_melB': _cp('at_melB', 256, 24, melRed, 'plastic', 0.06, (p) {
    _melSide(p, false);
  }),
  'at_conSide': _cp('at_conSide', 256, 48, consoleInk, 'plastic', 0.08, (p) {
    _conSide(p);
  }),
  'at_conTop': _cp('at_conTop', 256, 32, consoleInk, 'plastic', 0.08, (p) {
    _conTop(p);
  }),
  'at_conWell': _cp('at_conWell', 64, 16, 0xFF2A2626, 'plastic', 0.05, (p) {
    _conWell(p);
  }),
};
