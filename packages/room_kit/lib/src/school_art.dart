/// The school's pictures ([schoolTextures], spread into roomTextures):
/// the blackboards (wiped clean, chalk drawings, rune writing, a star
/// chart; for the wide board and the one on a frame), two rows of book
/// spines and the framed pictures (school_pictures.g.dart: made in our
/// own creators by the Character Creator's
/// tool/school_pictures_test.dart). No words: the writing is squiggles or
/// font_kit's Runes.
library;

import 'dart:convert';
import 'dart:io' show zlib;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

import 'pack_art.dart' show to15;
import 'school_pictures.g.dart';
import 'skater_art.dart' show RoomTexture;

int _hash(int a, int b, int c) {
  var h = a * 374761393 + b * 668265263 + c * 1274126177;
  h = (h ^ (h >> 13)) * 1103515245 & 0x7FFFFFFF;
  return (h ^ (h >> 16)) & 0x7FFFFFFF;
}

int _mix(int a, int b, double t) {
  int ch(int s) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    return (x + (y - x) * t).round().clamp(0, 255) << s;
  }

  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}

const _white = 0xFFF4F2E8, _pink = 0xFFFF9CC8, _aqua = 0xFF8CECE4;
const _yellow = 0xFFFFE070;

/// A blackboard being drawn on.
class _Chalk {
  _Chalk(this.w, this.h) : px = Uint32List(w * h) {
    const slate = 0xFF26443F, dust = 0xFF5C7C74;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        // (Dust in the duster's wide swipes, more of it low down.)
        final swipe =
            math.sin((y + x * 0.35) * 0.21 + _hash(x ~/ 23, 1, 7) % 3) * 0.5;
        final low = y / h * 0.1;
        final d = 0.05 + math.max(0, swipe - 0.2) * 0.32 + low;
        px[y * w + x] = _mix(slate, dust, d + _hash(x, y, 3) % 100 / 1400);
      }
    }
  }
  final int w, h;
  final Uint32List px;

  /// A dot of chalk: it catches here and misses there.
  void dot(int x, int y, int c, [double k = 1]) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final i = y * w + x;
    px[i] = _mix(px[i], c, k * (_hash(x, y, 11) % 7 == 0 ? 0.45 : 0.92));
  }

  void line(double x0, double y0, double x1, double y1, int c) {
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs()).ceil() + 1;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      dot((x0 + (x1 - x0) * t).round(), (y0 + (y1 - y0) * t).round(), c);
    }
  }

  void path(List<(double, double)> p, int c, {bool shut = false}) {
    for (var i = 0; i + 1 < p.length; i++) {
      line(p[i].$1, p[i].$2, p[i + 1].$1, p[i + 1].$2, c);
    }
    if (shut) line(p.last.$1, p.last.$2, p.first.$1, p.first.$2, c);
  }

  void ring(double cx, double cy, double r, int c, {double squash = 1}) => path(
    [
      for (var i = 0; i < 28; i++)
        (
          cx + r * math.cos(i / 14 * math.pi),
          cy + r * squash * math.sin(i / 14 * math.pi),
        ),
    ],
    c,
    shut: true,
  );

  void star(double cx, double cy, double r, int c) => path(
    [
      for (var i = 0; i < 10; i++)
        (
          cx + (i.isEven ? r : r * 0.45) * math.sin(i / 5 * math.pi),
          cy - (i.isEven ? r : r * 0.45) * math.cos(i / 5 * math.pi),
        ),
    ],
    c,
    shut: true,
  );

  /// A line of squiggles from [x0] to [x1]: writing that is no writing.
  void squiggle(double x0, double x1, double y, int c, int seed) {
    var x = x0;
    var i = 0;
    while (x < x1) {
      final long = 5 + _hash(i, seed, 5) % 9;
      var last = (x, y);
      for (var k = 0; k < long && x < x1; k++) {
        x += 1.5;
        final at = (x, y + (_hash(k, i, seed) % 5 - 2).toDouble());
        line(last.$1, last.$2, at.$1, at.$2, c);
        last = at;
      }
      x += 4;
      i++;
    }
  }

  /// [text] in our runes from ([x], [y]), a little uneven.
  int runes(String text, int x, int y, int c) {
    for (final code in text.codeUnits) {
      final g = _font.glyphs[code];
      if (g == null || code == 0x20) {
        x += 5;
        continue;
      }
      final up = _hash(x, y, 2) % 2;
      for (var gy = 0; gy < g.height; gy++) {
        for (var gx = 0; gx < g.width; gx++) {
          if (g.ink(gx, gy)) dot(x + gx, y + gy + up, c);
        }
      }
      x += g.width + 2;
    }
    return x;
  }
}

final _font = buildRunesFont();

/// Pictures of things: a flask, a mushroom, a loudspeaker with waves, a
/// moon and arrows between them, and lines of squiggles.
void _drawings(_Chalk p) {
  final w = p.w.toDouble(), h = p.h.toDouble();
  // A flask, its bubbles.
  final fx = w * 0.14, fy = h * 0.3;
  p.path(
    [
      (fx - 3, fy - 12),
      (fx - 3, fy - 3),
      (fx - 11, fy + 11),
      (fx + 11, fy + 11),
      (fx + 3, fy - 3), (fx + 3, fy - 12), //
    ],
    _white,
    shut: true,
  );
  p.line(fx - 7, fy + 4, fx + 7, fy + 4, _pink);
  p.ring(fx - 2, fy + 7, 2, _pink);
  p.ring(fx + 7, fy - 13, 2, _aqua);
  p.ring(fx + 11, fy - 8, 1.5, _aqua);
  void arrow(double x0, double y, double x1) {
    p.line(x0, y, x1, y, _yellow);
    p.line(x1 - 4, y - 3, x1, y, _yellow);
    p.line(x1 - 4, y + 3, x1, y, _yellow);
  }

  arrow(w * 0.25, fy, w * 0.35);
  // A mushroom with spots.
  final mx = w * 0.46;
  p.path(
    [
      for (var i = 0; i <= 10; i++)
        (
          mx - 13 * math.cos(i / 10 * math.pi),
          fy + 1 - 12 * math.sin(i / 10 * math.pi),
        ),
    ],
    _pink,
    shut: true,
  );
  p.path([
    (mx - 4, fy + 2), (mx - 5, fy + 12), (mx + 5, fy + 12), (mx + 4, fy + 2), //
  ], _white);
  p.ring(mx - 5, fy - 4, 2, _white);
  p.ring(mx + 4, fy - 6, 2.5, _white);
  arrow(w * 0.57, fy, w * 0.67);
  // A loudspeaker and its waves.
  final sx = w * 0.8;
  p.path(
    [
      (sx - 9, fy - 12),
      (sx + 5, fy - 12),
      (sx + 5, fy + 12),
      (sx - 9, fy + 12),
    ],
    _white,
    shut: true,
  );
  p.ring(sx - 2, fy + 4, 5, _aqua);
  p.ring(sx - 2, fy - 7, 2.5, _aqua);
  for (final r in const [6.0, 10.0]) {
    p.path([
      for (var i = -3; i <= 3; i++)
        (sx + 6 + r * math.cos(i * 0.28), fy + r * 1.3 * math.sin(i * 0.28)),
    ], _yellow);
  }
  // Notes under them.
  for (var i = 0; i < 3; i++) {
    p.squiggle(
      w * 0.06,
      w * (0.44 - 0.09 * (i % 2)),
      h * (0.64 + i * 0.12),
      i == 1 ? _aqua : _white,
      i + 3,
    );
  }
  // A sum of signs: a ring, a cross, a star and what they make.
  final sy = h * 0.76;
  p.ring(w * 0.58, sy, 6, _yellow);
  p.line(w * 0.66 - 3, sy, w * 0.66 + 3, sy, _white);
  p.line(w * 0.66, sy - 3, w * 0.66, sy + 3, _white);
  p.star(w * 0.74, sy, 7, _pink);
  p.line(w * 0.81, sy - 2, w * 0.81 + 6, sy - 2, _white);
  p.line(w * 0.81, sy + 2, w * 0.81 + 6, sy + 2, _white);
  p.path([
    (w * 0.92 + 3, sy - 9), (w * 0.92 - 4, sy + 1), (w * 0.92 + 1, sy + 1),
    (w * 0.92 - 3, sy + 9), //
  ], _yellow);
}

/// Four lines of runes under a heading, and a ringed sign.
void _runeWriting(_Chalk p) {
  final w = p.w, h = p.h;
  const lines = [
    'WAVES AND SMOKE',
    'TURN THE RECORD',
    'MOON OVER ROOF',
    'SEVEN SPARKS',
  ];
  final to = p.runes(
    'LOUD MAGIC',
    (w * 0.07).round(),
    (h * 0.08).round(),
    _yellow,
  );
  p.line(w * 0.06, h * 0.29, to.toDouble(), h * 0.29, _yellow);
  for (var i = 0; i < 3; i++) {
    // (No further than the sign beside them.)
    var s = lines[i];
    while (s.length * 7 > w * 0.62) {
      s = s.substring(0, s.length - 1);
    }
    p.runes(
      s,
      (w * 0.07).round(),
      (h * (0.36 + i * 0.2)).round(),
      const [_white, _aqua, _white][i],
    );
  }
  final cx = w * 0.84, cy = h * 0.52, r = math.min(w * 0.11, h * 0.3);
  p.ring(cx, cy, r, _pink);
  p.ring(cx, cy, r * 0.72, _pink);
  p.star(cx, cy, r * 0.62, _yellow);
}

/// A star chart: rings with worlds on them round a sun, a few star signs
/// joined up, and the moon's phases along the foot.
void _starChart(_Chalk p) {
  final w = p.w.toDouble(), h = p.h.toDouble();
  final cx = w * 0.32, cy = h * 0.42;
  p.star(cx, cy, h * 0.09, _yellow);
  for (final (i, r) in [h * 0.17, h * 0.27, h * 0.37].indexed) {
    p.ring(cx, cy, r, _white);
    final a = 0.7 + i * 2.2;
    for (final q in const [1.0, 2.0, 3.0]) {
      p.ring(
        cx + r * math.cos(a),
        cy + r * math.sin(a),
        q,
        const [_pink, _aqua, _yellow][i],
      );
    }
  }
  final signs = [
    [(0.6, 0.16), (0.68, 0.1), (0.75, 0.2), (0.84, 0.14), (0.93, 0.24)],
    [(0.62, 0.4), (0.7, 0.52), (0.79, 0.44), (0.7, 0.34), (0.62, 0.4)],
    [(0.82, 0.62), (0.9, 0.5), (0.95, 0.62)],
  ];
  for (final (i, s) in signs.indexed) {
    final pts = [for (final (x, y) in s) (x * w, y * h)];
    p.path(pts, _mix(0xFF26443F, _white, 0.55));
    for (final (x, y) in pts) {
      p.star(x, y, 3, const [_aqua, _pink, _yellow][i]);
    }
  }
  for (var i = 0; i < 7; i++) {
    final x = w * (0.12 + i * 0.125), y = h * 0.89;
    const r = 4.0;
    p.ring(x, y, r, _white);
    for (var dy = -r; dy <= r; dy++) {
      final half = math.sqrt(math.max(0, r * r - dy * dy));
      final cut = half * math.cos(i / 6 * math.pi * 1.0);
      for (var dx = -half; dx <= half; dx++) {
        if (dx > cut) p.dot((x + dx).round(), (y + dy).round(), _white, 0.8);
      }
    }
  }
}

RoomTexture _board(String id, int w, int h, void Function(_Chalk p)? draw) =>
    RoomTexture.drawn(id, w, h, () {
      final p = _Chalk(w, h);
      draw?.call(p);
      return Uint32List.fromList([for (final c in p.px) to15(c)]);
    });

/// A row of book spines, 0.92 m of them: every one its own width, colour,
/// bands and little sign.
RoomTexture _spines(String id, int seed) => RoomTexture.drawn(id, 128, 40, () {
  const w = 128, h = 40;
  const covers = [
    0xFFB83C50, 0xFF2C8C94, 0xFF6C48A0, 0xFFE09038, 0xFF3C64B4,
    0xFF5C9C44, 0xFFD85C98, 0xFF70483C, 0xFFE8D090, 0xFF34405C, //
  ];
  final px = Uint32List(w * h)..fillRange(0, w * h, 0xFF2C2028);
  var x = 0;
  for (var i = 0; x < w; i++) {
    final r = _hash(i, seed, 17);
    final wide = 5 + r % 5;
    final c = covers[(r >> 4) % covers.length];
    final light = _mix(c, 0xFFFFF0D0, 0.35), dark = _mix(c, 0xFF201028, 0.45);
    final foil = c == 0xFFE8D090 ? 0xFFA04058 : 0xFFF8D868;
    final band = 4 + (r >> 9) % 5, kind = (r >> 13) % 4;
    for (var k = 0; k < wide && x + k < w; k++) {
      final shade = k == 0 ? light : (k == wide - 1 ? dark : c);
      for (var y = 0; y < h; y++) {
        var col = shade;
        if (k > 0 && k < wide - 1) {
          if (y == band || y == h - 1 - band) col = foil;
          if (kind == 1 && (y == band + 2 || y == h - 3 - band)) col = foil;
          if (kind == 2 && y > 12 && y < 26) col = light;
          // (A sign on the back: a dot, a bolt, a bar.)
          final at = y - 19, mid = k - wide ~/ 2;
          if (kind == 0 && at.abs() + mid.abs() < 2) col = foil;
          if (kind == 2 && at.abs() < 3 && mid == at.sign) col = dark;
          if (kind == 3 && at.abs() < 5 && mid == 0) col = foil;
        }
        if (y == 0) col = _mix(col, 0xFFFFF0D0, 0.25);
        if (y >= h - 2) col = _mix(col, 0xFF201028, 0.4);
        px[y * w + x + k] = to15(col);
      }
    }
    x += wide;
  }
  return px;
});

/// A framed picture kept in school_pictures.g.dart (made again by its
/// tool, so it has no file of its own to edit).
RoomTexture _kept(String id) {
  final (w, h, palette, data) = schoolPictures[id]!;
  return RoomTexture.made('sc_$id', w, h, () {
    final at = zlib.decode(base64Decode(data));
    return Uint32List.fromList([for (final i in at) palette[i]]);
  });
}

/// The school's pictures, by id.
final schoolTextures = <String, RoomTexture>{
  for (final t in [
    for (final (set, w, h) in const [
      ('Wide', 176, 88),
      ('Stand', 128, 88),
    ]) ...[
      _board('sc_board${set}Blank', w, h, null),
      _board('sc_board${set}Chalk', w, h, _drawings),
      _board('sc_board${set}Runes', w, h, _runeWriting),
      _board('sc_board${set}Stars', w, h, _starChart),
    ],
    _spines('sc_spinesA', 5),
    _spines('sc_spinesB', 9),
    for (final id in schoolPictures.keys) _kept(id),
  ])
    t.id: t,
};
