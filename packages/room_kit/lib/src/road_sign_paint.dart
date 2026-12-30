/// What road signs are painted with (road_signs.dart): a small painter of
/// flat shapes, its own lettering (drawn as strokes: capitals, figures
/// and the few Japanese characters signs need) and the symbols.
///
/// A picture's units: 1 is half its shorter side, (0, 0) its middle, y
/// up. Everything is flat colour, smoothed at its edges once and kept to
/// 15-bit colour like the other pictures.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'pack_art.dart' show to15;

typedef RsPt = (double, double);

class RsPaint {
  RsPaint(this.w, this.h) : _px = Uint32List(w * _ss * h * _ss);
  static const _ss = 3;
  final int w, h;
  final Uint32List _px;

  // (Where the next shapes go: moved, sized, mirrored, turned.)
  double _ox = 0, _oy = 0, _sx = 1, _sy = 1, _turn = 0;

  /// Draws [what] at ([x], [y]), [size] times as big, mirrored if [flip],
  /// turned [turn] radians.
  void at(
    double x,
    double y,
    double size,
    void Function() what, {
    bool flip = false,
    double turn = 0,
  }) {
    final was = (_ox, _oy, _sx, _sy, _turn);
    final (nx, ny) = _place(x, y);
    _ox = nx;
    _oy = ny;
    _sx *= flip ? -size : size;
    _sy *= size;
    _turn += turn;
    what();
    _ox = was.$1;
    _oy = was.$2;
    _sx = was.$3;
    _sy = was.$4;
    _turn = was.$5;
  }

  RsPt _place(double x, double y) {
    final a = x * _sx, b = y * _sy;
    final c = math.cos(_turn), s = math.sin(_turn);
    return (_ox + a * c - b * s, _oy + a * s + b * c);
  }

  void fill(int c) => _px.fillRange(0, _px.length, c);

  void poly(List<RsPt> pts, int c) {
    final k = math.min(w, h) * _ss / 2;
    final xs = <double>[], ys = <double>[];
    for (final (x, y) in pts) {
      final (a, b) = _place(x, y);
      xs.add(w * _ss / 2 + a * k);
      ys.add(h * _ss / 2 - b * k);
    }
    final top = math.max(0, ys.reduce(math.min).floor());
    final bottom = math.min(h * _ss - 1, ys.reduce(math.max).ceil());
    for (var y = top; y <= bottom; y++) {
      final v = y + 0.5;
      final cuts = <double>[];
      for (var i = 0; i < xs.length; i++) {
        final j = (i + 1) % xs.length;
        if ((ys[i] <= v) == (ys[j] <= v)) continue;
        cuts.add(xs[i] + (v - ys[i]) / (ys[j] - ys[i]) * (xs[j] - xs[i]));
      }
      cuts.sort();
      for (var i = 0; i + 1 < cuts.length; i += 2) {
        final a = math.max(0, (cuts[i] - 0.5).ceil());
        final b = math.min(w * _ss, (cuts[i + 1] - 0.5).ceil());
        if (b > a) _px.fillRange(y * w * _ss + a, y * w * _ss + b, c);
      }
    }
  }

  void disc(double x, double y, double r, int c, {double? ry}) => poly([
    for (var i = 0; i < 40; i++)
      (
        x + r * math.cos(i * math.pi / 20),
        y + (ry ?? r) * math.sin(i * math.pi / 20),
      ),
  ], c);

  /// A ring [t] thick, its outer edge [r] out.
  void ring(double x, double y, double r, double t, int c) => line(
    [
      for (var i = 0; i <= 40; i++)
        (
          x + (r - t / 2) * math.cos(i * math.pi / 20),
          y + (r - t / 2) * math.sin(i * math.pi / 20),
        ),
    ],
    t,
    c,
  );

  void rect(double x, double y, double w, double h, int c, {double r = 0}) {
    final a = w / 2, b = h / 2;
    if (r <= 0) {
      poly([(x - a, y - b), (x + a, y - b), (x + a, y + b), (x - a, y + b)], c);
      return;
    }
    poly([
      for (final (sx, sy, from) in const [
        (1, 1, 0),
        (-1, 1, 1),
        (-1, -1, 2),
        (1, -1, 3),
      ])
        for (var i = 0; i <= 5; i++)
          (
            x + sx * (a - r) + r * math.cos((from + i / 5) * math.pi / 2),
            y + sy * (b - r) + r * math.sin((from + i / 5) * math.pi / 2),
          ),
    ], c);
  }

  /// A line through [pts], [t] thick, its joints round ([round]: its ends
  /// too).
  void line(List<RsPt> pts, double t, int c, {bool round = false}) {
    for (var i = 0; i + 1 < pts.length; i++) {
      final (ax, ay) = pts[i];
      final (bx, by) = pts[i + 1];
      final l = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
      if (l == 0) continue;
      final nx = -(by - ay) / l * t / 2, ny = (bx - ax) / l * t / 2;
      poly([
        (ax + nx, ay + ny),
        (bx + nx, by + ny),
        (bx - nx, by - ny),
        (ax - nx, ay - ny),
      ], c);
    }
    for (var i = round ? 0 : 1; i < pts.length - (round ? 0 : 1); i++) {
      disc(pts[i].$1, pts[i].$2, t / 2, c);
    }
  }

  /// [pts] smoothed into a curve.
  static List<RsPt> curve(List<RsPt> pts, {int steps = 6}) {
    RsPt p(int i) => pts[i.clamp(0, pts.length - 1)];
    return [
      for (var i = 0; i + 1 < pts.length; i++)
        for (var s = 0; s < steps; s++)
          () {
            final t = s / steps, t2 = t * t, t3 = t2 * t;
            double f(double a, double b, double c, double d) =>
                0.5 *
                (2 * b +
                    (c - a) * t +
                    (2 * a - 5 * b + 4 * c - d) * t2 +
                    (3 * b - a - 3 * c + d) * t3);
            final (a, b, c, d) = (p(i - 1), p(i), p(i + 1), p(i + 2));
            return (f(a.$1, b.$1, c.$1, d.$1), f(a.$2, b.$2, c.$2, d.$2));
          }(),
      pts.last,
    ];
  }

  /// An arrow along [pts], its head [head] wide at the end.
  void arrow(List<RsPt> pts, double t, int c, {double? head}) {
    final w = head ?? t * 2.6, long = w * 0.85;
    final (bx, by) = pts.last;
    final (ax, ay) = pts[pts.length - 2];
    final l = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    final dx = (bx - ax) / l, dy = (by - ay) / l;
    final (ex, ey) = (bx - dx * long, by - dy * long);
    line([...pts.take(pts.length - 1), (ex + dx * 0.01, ey + dy * 0.01)], t, c);
    poly([
      (bx, by),
      (ex - dy * w / 2, ey + dx * w / 2),
      (ex + dy * w / 2, ey - dx * w / 2),
    ], c);
  }

  /// [s] in capitals [size] high, its middle at ([x], [y]), squeezed to
  /// fit [fit] across; [t] its strokes' thickness (a share of its height).
  void text(
    String s,
    double x,
    double y,
    double size,
    int c, {
    double fit = 1.6,
    double t = 0.17,
  }) {
    double wide(String ch) => ch == ' ' ? 0.28 : _glyph(ch).$1;
    final gap = t + 0.1;
    var len = 0.0;
    for (final ch in s.split('')) {
      len += wide(ch) + gap;
    }
    len -= gap;
    final whole = (len + t) * size;
    final k = whole > fit ? fit / whole : 1.0;
    var at = -len / 2;
    for (final ch in s.split('')) {
      if (ch != ' ') {
        for (final stroke in _glyph(ch).$2) {
          line(
            [
              for (final (gx, gy) in stroke)
                (x + (at + gx) * size * k, y + (gy - 0.5) * size * (1 - t)),
            ],
            t * size * (k < 0.75 ? 0.5 + k / 2 : 1),
            c,
            round: true,
          );
        }
      }
      at += wide(ch) + gap;
    }
  }

  /// Lays [c] round everything painted so far, [t] wide, where nothing is
  /// painted yet (0): an outline round the whole, not each shape.
  void outline(double t, int c) {
    final r = (t * math.min(w, h) * _ss / 2).round();
    final was = Uint32List.fromList(_px);
    final wide = w * _ss, high = h * _ss;
    final spans = [
      for (var dy = -r; dy <= r; dy++) math.sqrt(r * r - dy * dy).floor(),
    ];
    for (var y = 0; y < high; y++) {
      for (var x = 0; x < wide; x++) {
        if (was[y * wide + x] == 0) continue;
        // (Only its edge has bare neighbours.)
        if (x > 0 &&
            x < wide - 1 &&
            y > 0 &&
            y < high - 1 &&
            was[y * wide + x - 1] != 0 &&
            was[y * wide + x + 1] != 0 &&
            was[(y - 1) * wide + x] != 0 &&
            was[(y + 1) * wide + x] != 0) {
          continue;
        }
        for (var dy = -r; dy <= r; dy++) {
          final v = y + dy;
          if (v < 0 || v >= high) continue;
          final s = spans[dy + r];
          for (
            var u = math.max(0, x - s);
            u <= math.min(wide - 1, x + s);
            u++
          ) {
            if (_px[v * wide + u] == 0) _px[v * wide + u] = c;
          }
        }
      }
    }
  }

  /// Fills what is not painted yet (0) with [colour] of its height (1 the
  /// top, -1 the foot): a ground of bands behind everything.
  void behind(int Function(double y) colour) {
    final k = math.min(w, h) * _ss / 2;
    for (var y = 0; y < h * _ss; y++) {
      final c = colour((h * _ss / 2 - y - 0.5) / k);
      for (var i = y * w * _ss; i < (y + 1) * w * _ss; i++) {
        if (_px[i] == 0) _px[i] = c;
      }
    }
  }

  Uint32List pixels() {
    final out = Uint32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var r = 0, g = 0, b = 0;
        for (var j = 0; j < _ss; j++) {
          for (var i = 0; i < _ss; i++) {
            final c = _px[(y * _ss + j) * w * _ss + x * _ss + i];
            r += c >> 16 & 255;
            g += c >> 8 & 255;
            b += c & 255;
          }
        }
        const n = _ss * _ss;
        out[y * w + x] = to15(0xFF000000 | r ~/ n << 16 | g ~/ n << 8 | b ~/ n);
      }
    }
    return out;
  }
}

// ------------------------------------------------------------ lettering

/// Each character's width and strokes, a height of 1: `width|x,y x,y;...`,
/// a stroke starting `~` smoothed into a curve.
const _letters = <String, String>{
  'A': '.6|0,0 .3,1 .6,0;.11,.32 .49,.32',
  'B':
      '.55|0,0 0,1 .34,1 .5,.88 .5,.65 .34,.53 0,.53;'
      '.34,.53 .55,.4 .55,.14 .38,0 0,0',
  'C':
      '.55|~.55,.78 .47,.94 .3,1 .1,.92 0,.7 0,.3 .1,.08 .3,0 .47,.06 '
      '.55,.22',
  'D': '.55|0,0 0,1 .3,1 .48,.88 .55,.65 .55,.35 .48,.12 .3,0 0,0',
  'E': '.48|.48,1 0,1 0,0 .48,0;0,.52 .4,.52',
  'Ê': '.48|.48,1 0,1 0,0 .48,0;0,.52 .4,.52;.08,1.2 .24,1.34 .4,1.2',
  'F': '.46|.46,1 0,1 0,0;0,.52 .4,.52',
  'G':
      '.55|~.55,.8 .46,.94 .3,1 .1,.92 0,.7 0,.3 .1,.08 .3,0 .46,.05 '
      '.55,.16;.55,.14 .55,.46 .33,.46',
  'H': '.55|0,0 0,1;.55,0 .55,1;0,.52 .55,.52',
  'I': '0|0,0 0,1',
  'J': '.42|~.42,1 .42,.6 .42,.22 .33,.04 .18,0 .05,.06 0,.24',
  'K': '.54|0,0 0,1;.52,1 0,.42;.18,.62 .54,0',
  'L': '.46|0,1 0,0 .46,0',
  'M': '.7|0,0 0,1 .35,.3 .7,1 .7,0',
  'N': '.55|0,0 0,1 .55,0 .55,1',
  'O':
      '.6|~.3,1 .1,.92 0,.68 0,.32 .1,.08 .3,0 .5,.08 .6,.32 .6,.68 .5,.92 '
      '.3,1',
  'P': '.52|0,0 0,1 .34,1 .52,.88 .52,.6 .34,.47 0,.47',
  'Q':
      '.6|~.3,1 .1,.92 0,.68 0,.32 .1,.08 .3,0 .5,.08 .6,.32 .6,.68 .5,.92 '
      '.3,1;.36,.28 .6,-.03',
  'R': '.55|0,0 0,1 .34,1 .52,.88 .52,.62 .34,.49 0,.49;.3,.49 .55,0',
  'S':
      '.52|~.5,.82 .42,.95 .26,1 .09,.94 .03,.77 .09,.62 .26,.53 .43,.43 '
      '.52,.26 .44,.06 .26,0 .08,.05 0,.2',
  'T': '.55|0,1 .55,1;.275,1 .275,0',
  'U': '.55|0,1 0,.28 .08,.08 .275,0 .47,.08 .55,.28 .55,1',
  'V': '.6|0,1 .3,0 .6,1',
  'W': '.84|0,1 .2,0 .42,.75 .64,0 .84,1',
  'X': '.55|0,0 .55,1;0,1 .55,0',
  'Y': '.56|0,1 .28,.46 .56,1;.28,.46 .28,0',
  'Z': '.52|0,1 .52,1 0,0 .52,0',
  '0':
      '.52|~.26,1 .08,.92 0,.68 0,.32 .08,.08 .26,0 .44,.08 .52,.32 .52,.68 '
      '.44,.92 .26,1',
  '1': '.24|0,.8 .22,1 .22,0',
  '2':
      '.5|~.02,.76 .1,.94 .26,1 .42,.94 .49,.76 .42,.55 .22,.28 0,0;'
      '0,0 .5,0',
  '3':
      '.5|~.02,.84 .12,.97 .26,1 .42,.93 .47,.76 .4,.59 .2,.53;'
      '~.2,.53 .42,.46 .5,.27 .42,.07 .25,0 .09,.04 0,.18',
  '4': '.55|.42,0 .42,1 0,.3 .55,.3',
  '5':
      '.5|.46,1 .07,1 .03,.56;~.03,.56 .2,.64 .38,.6 .5,.44 .5,.2 .4,.05 '
      '.23,0 .07,.04 0,.16',
  '6':
      '.5|~.44,.9 .3,1 .13,.93 .03,.68 0,.32 .08,.08 .25,0 .42,.07 .5,.28 '
      '.43,.5 .27,.58 .1,.52 .01,.35',
  '7': '.48|0,1 .48,1 .16,0',
  '8':
      '.5|~.25,1 .09,.93 .04,.76 .1,.6 .25,.53 .4,.6 .46,.76 .41,.93 .25,1;'
      '~.25,.53 .07,.43 0,.25 .08,.06 .25,0 .42,.06 .5,.25 .43,.43 .25,.53',
  '9':
      '.5|~.06,.1 .2,0 .37,.07 .47,.32 .5,.68 .42,.92 .25,1 .08,.93 0,.72 '
      '.07,.5 .23,.42 .4,.48 .49,.65',
  '.': '0|0,0 0,.02',
  '+': '.44|0,.48 .44,.48;.22,.26 .22,.7',
  '-': '.3|0,.48 .3,.48',
  "'": '0|0,1 0,.84',
  '"': '.14|0,1 0,.84;.14,1 .14,.84',
  '/': '.4|0,-.05 .4,1.05',
  '%':
      '.62|.06,0 .56,1;~.12,1 .02,.88 .12,.74 .22,.88 .12,1;'
      '~.5,.26 .4,.13 .5,0 .6,.13 .5,.26',
  '?': '.5|~.02,.76 .1,.94 .26,1 .43,.92 .48,.74 .4,.56 .25,.44 .25,.3;.25,.02 .25,0',
  '!': '0|0,1 0,.34;0,.02 0,0',
  // Japanese.
  '止': '.95|.5,.97 .5,.05;.5,.56 .84,.56;.2,.62 .2,.05;.02,.04 .98,.04',
  'ま':
      '.9|.14,.78 .82,.78;.18,.55 .78,.55;'
      '~.5,.97 .5,.6 .5,.24 .4,.07 .22,.08 .16,.2 .3,.29 .54,.24 .84,.07',
  'れ':
      '.98|.24,.97 .24,.02;.06,.7 .38,.7 .04,.24;'
      '~.08,.3 .4,.62 .58,.72 .66,.6 .64,.3 .7,.1 .82,.06 .98,.22',
  '徐':
      '1|.3,.97 .06,.72;.32,.68 .04,.4;.19,.52 .19,.02;'
      '.65,.98 .38,.64;.65,.98 .97,.64;.5,.64 .82,.64;.4,.43 .94,.43;'
      '.66,.64 .66,.05 .56,.09;.52,.32 .4,.12;.8,.32 .94,.12',
  '行':
      '1|.3,.97 .06,.72;.32,.68 .04,.4;.19,.52 .19,.02;.48,.87 .92,.87;'
      '.42,.58 .98,.58;.76,.58 .76,.05 .62,.1',
  '停':
      '1|.27,.97 .04,.5;.17,.7 .17,.02;.65,1 .65,.87;.36,.87 .96,.87;'
      '.48,.75 .83,.75 .83,.6 .48,.6 .48,.75;.36,.34 .36,.47 .96,.47 .96,.34;'
      '.47,.32 .86,.32;.67,.32 .67,.04 .56,.08',
  '国':
      '1|.06,.95 .94,.95 .94,.02 .06,.02 .06,.95;.25,.76 .75,.76;'
      '.29,.5 .71,.5;.22,.22 .78,.22;.5,.76 .5,.22;.62,.4 .7,.31',
  '県':
      '1|.3,.98 .3,.52 .76,.52 .76,.98 .3,.98;.3,.83 .76,.83;.3,.67 '
      '.76,.67;.1,.82 .1,.36 .94,.36;.52,.36 .52,.02;.3,.25 .16,.08;'
      '.72,.25 .88,.08',
  '道':
      '1|.1,.92 .19,.8;.04,.6 .2,.6 .2,.2 .04,.05;.2,.2 .4,.06 .98,.03;'
      '.5,.99 .56,.87;.82,.99 .74,.87;.34,.84 .97,.84;.65,.84 .6,.71;'
      '.45,.71 .87,.71 .87,.18 .45,.18 .45,.71;.45,.53 .87,.53;'
      '.45,.36 .87,.36',
};

final _cache = <String, (double, List<List<RsPt>>)>{};

(double, List<List<RsPt>>) _glyph(String ch) => _cache[ch] ??= () {
  final def = _letters[ch] ?? (throw ArgumentError('no letter $ch'));
  final [w, strokes] = def.split('|');
  return (
    double.parse(w),
    [
      for (final s in strokes.split(';'))
        () {
          final pts = [
            for (final p in s.replaceFirst('~', '').split(' '))
              if (p.split(',') case [final x, final y])
                (double.parse(x), double.parse(y)),
          ];
          return s.startsWith('~') ? RsPaint.curve(pts, steps: 4) : pts;
        }(),
    ],
  );
}();

// -------------------------------------------------------------- symbols

/// The symbols, each drawn in a square 2 across round the middle, in
/// colour [c]; [bg] is the sign's own colour, for what is cut out of it.
extension RsSymbols on RsPaint {
  void walker(int c) {
    disc(.12, .8, .18, c);
    line([(.08, .48), (-.02, 0)], .34, c, round: true);
    line([(0, 0), (.28, -.38), (.4, -.9)], .22, c, round: true);
    line([(-.04, 0), (-.16, -.42), (-.5, -.85)], .22, c, round: true);
    line([(.12, .5), (.36, .16), (.6, .08)], .14, c, round: true);
    line([(.04, .5), (-.3, .3), (-.42, 0)], .14, c, round: true);
  }

  /// [skirt]: a girl.
  void child(int c, {bool skirt = false}) {
    disc(.1, .78, .2, c);
    line([(.06, .42), (-.02, .05)], .32, c, round: true);
    if (skirt) poly([(.02, .3), (.38, -.2), (-.42, -.2)], c);
    line([(.04, -.05), (.34, -.36), (.26, -.85)], .18, c, round: true);
    line([(-.06, -.05), (-.26, -.45), (-.66, -.58)], .18, c, round: true);
    line([(.1, .4), (.44, .2), (.62, .42)], .13, c, round: true);
    line([(.02, .4), (-.32, .22), (-.5, .42)], .13, c, round: true);
  }

  void children(int c) {
    at(-.45, -.18, .78, () => child(c, skirt: true));
    at(.42, 0, .98, () => child(c));
  }

  void worker(int c) {
    disc(-.02, .72, .17, c);
    line([(-.12, .42), (-.34, -.02)], .3, c, round: true);
    line([(-.34, -.05), (-.1, -.4), (-.16, -.9)], .2, c, round: true);
    line([(-.36, -.05), (-.56, -.45), (-.8, -.9)], .2, c, round: true);
    line([(-.06, .42), (.14, .12), (.32, .02)], .14, c, round: true);
    line([(-.32, .2), (.5, -.5)], .09, c);
    poly([(.42, -.42), (.62, -.6), (.74, -.42), (.56, -.26)], c);
    poly([(.2, -.95), (.42, -.7), (.64, -.72), (1, -.95)], c);
  }

  void flagger(int c) {
    disc(0, .76, .17, c);
    rect(0, .22, .42, .66, c, r: .1);
    line([(-.12, 0), (-.14, -.9)], .2, c, round: true);
    line([(.12, 0), (.14, -.9)], .2, c, round: true);
    line([(-.15, .44), (-.52, .14)], .13, c, round: true);
    line([(.15, .44), (.52, .34)], .13, c, round: true);
    line([(.52, .1), (.52, .95)], .07, c);
    poly([(.54, .95), (1, .95), (1, .5), (.54, .5)], c);
  }

  void bicycle(int c) {
    ring(-.56, -.3, .42, .1, c);
    ring(.56, -.3, .42, .1, c);
    line(
      [(-.56, -.3), (-.2, .28), (.36, .28), (0, -.3), (-.56, -.3)],
      .09,
      c,
      round: true,
    );
    line([(0, -.3), (-.26, .46)], .09, c, round: true);
    line([(-.42, .47), (-.12, .47)], .12, c, round: true);
    line([(.56, -.3), (.32, .52), (.56, .56)], .09, c, round: true);
  }

  void motorbike(int c) {
    ring(-.58, -.42, .38, .16, c);
    ring(.58, -.42, .38, .16, c);
    poly([(-.75, .02), (-.2, .1), (.3, .12), (.36, -.3), (-.2, -.42)], c);
    line([(.58, -.42), (.3, .24)], .1, c, round: true);
    line([(.2, .26), (.44, .28)], .08, c, round: true);
    disc(.12, .82, .19, c);
    line([(0, .55), (-.26, .14)], .3, c, round: true);
    line([(.02, .56), (.34, .28)], .13, c, round: true);
    line([(-.22, .08), (.14, -.02), (.04, -.4)], .16, c, round: true);
  }

  /// A car from the front.
  void car(int c, int bg) {
    poly([(-.5, .12), (-.38, .6), (.38, .6), (.5, .12)], c);
    poly([(-.38, .14), (-.29, .48), (.29, .48), (.38, .14)], bg);
    rect(0, -.12, 1.34, .52, c, r: .14);
    disc(-.44, -.1, .11, bg);
    disc(.44, -.1, .11, bg);
    rect(-.48, -.46, .24, .28, c);
    rect(.48, -.46, .24, .28, c);
  }

  /// A car from the side, going left.
  void carSide(int c, int bg) {
    poly([
      (-.98, -.3),
      (-.96, 0),
      (-.55, .1),
      (-.26, .42),
      (.4, .42),
      (.68, .1),
      (.96, .06),
      (.98, -.3),
    ], c);
    poly([(-.4, .1), (-.2, .3), (.04, .3), (.04, .1)], bg);
    poly([(.14, .1), (.14, .3), (.34, .3), (.5, .1)], bg);
    for (final x in [-.55, .55]) {
      disc(x, -.32, .24, bg);
      disc(x, -.34, .18, c);
    }
  }

  void truck(int c, int bg) {
    rect(.24, .16, 1.42, .94, c);
    poly([(-.54, -.34), (-.54, .36), (-.84, .36), (-1, .02), (-1, -.34)], c);
    poly([(-.62, .04), (-.62, .26), (-.79, .26), (-.89, .04)], bg);
    rect(0, -.34, 2, .1, c);
    for (final x in [-.68, .3, .7]) {
      disc(x, -.44, .22, bg);
      disc(x, -.46, .17, c);
    }
  }

  void bus(int c, int bg) {
    rect(0, .08, 1.9, .98, c, r: .12);
    for (var i = 0; i < 5; i++) {
      rect(-.72 + i * .36, .24, .27, .32, bg);
    }
    for (final x in [-.55, .55]) {
      disc(x, -.44, .24, bg);
      disc(x, -.46, .18, c);
    }
  }

  void tractor(int c, int bg) {
    disc(.42, -.3, .54, c);
    disc(.42, -.3, .22, bg);
    disc(-.62, -.52, .3, c);
    disc(-.62, -.52, .11, bg);
    poly([(-.88, .2), (-.02, .2), (.2, -.3), (-.88, -.3)], c);
    line([(-.02, .16), (.04, .82), (.62, .82), (.66, .2)], .09, c);
    line([(-.6, .2), (-.6, .62)], .09, c);
  }

  void loco(int c, int bg) {
    rect(-.2, -.02, 1.1, .5, c);
    rect(.56, .2, .54, .96, c);
    rect(.58, .4, .28, .3, bg);
    rect(.56, .7, .7, .1, c);
    poly([(-.62, .2), (-.7, .62), (-.34, .62), (-.42, .2)], c);
    disc(-.02, .26, .14, c);
    poly([(-.7, -.26), (-1, -.62), (-.6, -.62)], c);
    for (final x in [-.4, .02, .56]) {
      disc(x, -.46, .22, c);
    }
    disc(-.6, .84, .14, c);
    disc(-.3, .92, .1, c);
  }

  void tram(int c, int bg) {
    rect(0, 0, 1, 1.3, c, r: .16);
    rect(0, .22, .74, .46, bg);
    disc(-.28, -.4, .1, bg);
    disc(.28, -.4, .1, bg);
    line([(-.3, .95), (0, .7), (.3, .95)], .07, c);
    line([(-.5, .95), (.5, .95)], .07, c);
    line([(-.34, -.7), (-.54, -.95)], .1, c);
    line([(.34, -.7), (.54, -.95)], .1, c);
  }

  void plane(int c) {
    line([(0, .85), (0, -.72)], .24, c, round: true);
    poly([(-.05, .32), (-.98, -.22), (-.98, -.4), (-.05, -.08)], c);
    poly([(.05, .32), (.98, -.22), (.98, -.4), (.05, -.08)], c);
    poly([(0, -.5), (-.42, -.8), (-.42, -.92), (.42, -.92), (.42, -.8)], c);
  }

  void signal(int c) {
    rect(0, 0, .74, 1.86, c, r: .12);
    disc(0, .58, .24, 0xFFE0302C);
    disc(0, 0, .24, 0xFFF4C020);
    disc(0, -.58, .24, 0xFF2CA850);
  }

  void deer(int c) {
    poly([
      (-.62, .1),
      (-.3, .3),
      (.24, .26),
      (.42, .44),
      (.5, .78),
      (.9, .62),
      (.88, .5),
      (.66, .46),
      (.52, .06),
      (.3, -.14),
      (-.3, -.1),
      (-.56, -.12),
    ], c);
    line([(.34, 0), (.62, -.2), (.9, -.08)], .12, c, round: true);
    line([(.24, -.04), (.42, -.36), (.7, -.4)], .12, c, round: true);
    line([(-.46, 0), (-.62, -.44), (-.96, -.72)], .13, c, round: true);
    line([(-.34, -.04), (-.38, -.5), (-.66, -.86)], .12, c, round: true);
    line([(.56, .74), (.4, 1), (.2, .98)], .07, c, round: true);
    line([(.46, .92), (.5, 1.06)], .06, c, round: true);
    line([(-.6, .1), (-.76, .22)], .1, c, round: true);
  }

  void cow(int c) {
    rect(.12, .08, 1.24, .58, c, r: .12);
    poly([(-.42, .34), (-.6, .52), (-.98, .3), (-.94, .06), (-.42, 0)], c);
    line([(-.62, .48), (-.74, .72)], .08, c, round: true);
    line([(-.5, .46), (-.36, .66)], .08, c, round: true);
    for (final x in [-.38, -.16, .46, .66]) {
      line([(x, -.1), (x, -.78)], .13, c);
    }
    line([(.72, .28), (.92, .1), (.9, -.34)], .07, c, round: true);
    disc(.3, -.26, .13, c);
  }

  void horseRider(int c) {
    poly([
      (-.6, .04),
      (.4, .04),
      (.56, .4),
      (.72, .5),
      (1, .24),
      (.92, .12),
      (.7, .2),
      (.52, -.28),
      (-.56, -.3),
    ], c);
    for (final (a, b, d) in const [
      (-.5, -.62, -.94),
      (-.36, -.3, -.94),
      (.36, .3, -.94),
    ]) {
      line([(a, -.2), (b, -.58), (b + .06, d)], .11, c, round: true);
    }
    line([(.46, -.2), (.78, -.38), (.7, -.68)], .11, c, round: true);
    line([(-.58, 0), (-.82, -.2), (-.84, -.52)], .1, c, round: true);
    disc(.02, .82, .16, c);
    line([(-.02, .54), (-.08, .16)], .24, c, round: true);
    line([(-.04, .1), (.18, -.16), (.1, -.44)], .13, c, round: true);
    line([(.02, .5), (.4, .32)], .1, c, round: true);
  }

  /// A raccoon dog (Japan's animal sign).
  void tanuki(int c, int bg) {
    disc(-.04, -.02, .62, c, ry: .36);
    disc(.6, .28, .32, c);
    poly([(.36, .44), (.4, .76), (.6, .56)], c);
    poly([(.64, .56), (.86, .74), (.88, .42)], c);
    disc(.72, .3, .07, bg);
    disc(.93, .18, .07, c);
    line([(-.56, .1), (-.84, .3), (-.96, .62)], .26, c, round: true);
    line([(-.84, .2), (-.68, .36)], .07, bg);
    for (final (x, y) in const [
      (-.42, -.16),
      (-.16, -.6),
      (.2, -.16),
      (.44, -.6),
    ]) {
      line([(x, -.2), (x + (y == -.6 ? .1 : -.1), -.68)], .16, c, round: true);
    }
  }

  void fallingRocks(int c) {
    poly([
      (-1, .95),
      (-.56, .95),
      (-.4, .4),
      (-.16, .1),
      (-.06, -.5),
      (.1, -.9),
      (-1, -.9),
    ], c);
    poly([(.02, .52), (.26, .62), (.36, .4), (.18, .26), (0, .34)], c);
    poly([(.4, .06), (.68, .14), (.76, -.12), (.54, -.28), (.34, -.16)], c);
    poly([(.24, -.56), (.52, -.46), (.72, -.66), (.66, -.9), (.26, -.9)], c);
    poly([(.82, -.62), (.98, -.66), (1, -.9), (.8, -.9)], c);
  }

  void skidCar(int c, int bg) {
    at(0, .34, .72, () => car(c, bg), turn: .12);
    for (final x in [-.34, .34]) {
      line(
        RsPaint.curve([(x, -.1), (x - .2, -.32), (x + .2, -.6), (x, -.92)]),
        .12,
        c,
      );
    }
  }

  void looseStones(int c, int bg) {
    at(-.22, .1, .72, () => carSide(c, bg), flip: true);
    rect(0, -.42, 1.9, .1, c);
    for (final (x, y, r) in const [
      (-.92, .06, .08),
      (-.98, .3, .06),
      (.62, -.02, .08),
      (.8, .2, .09),
      (.94, -.12, .07),
      (.66, .38, .06),
    ]) {
      disc(x, y, r, c);
    }
  }

  void bump(int c) => poly([
    (-1, -.5),
    ...RsPaint.curve([
      (-.9, -.3),
      (-.45, -.24),
      (0, .24),
      (.45, -.24),
      (.9, -.3),
    ]),
    (1, -.5),
  ], c);

  void dip(int c) => poly([
    (-1, -.5),
    ...RsPaint.curve([(-1, .06), (-.55, .02), (0, -.32), (.55, .02), (1, .06)]),
    (1, -.5),
  ], c);

  void uneven(int c) => poly([
    (-1, -.5),
    ...RsPaint.curve([
      (-1, -.3),
      (-.75, -.26),
      (-.42, .2),
      (0, -.24),
      (.42, .2),
      (.75, -.26),
      (1, -.3),
    ]),
    (1, -.5),
  ], c);

  /// Down to the right ([up]: up to it), [grade] written on it.
  void steep(int c, int bg, {bool up = false, String? grade}) {
    poly(
      up ? [(-1, -.62), (1, .5), (1, -.62)] : [(-1, .5), (1, -.62), (-1, -.62)],
      c,
    );
    if (grade != null) {
      text(grade, up ? -.3 : .32, .46, .46, c, fit: 1.1);
    } else {
      at(
        up ? -.06 : .06,
        .34,
        .56,
        () => truck(c, bg),
        turn: up ? .5 : -.5,
        flip: up,
      );
    }
  }

  void snowflake(int c) {
    for (var i = 0; i < 6; i++) {
      at(0, 0, 1, () {
        line([(0, 0), (0, .95)], .12, c, round: true);
        line([(-.24, .84), (0, .58), (.24, .84)], .1, c, round: true);
        line([(-.18, .5), (0, .32), (.18, .5)], .09, c, round: true);
      }, turn: i * math.pi / 3);
    }
  }

  void windsock(int c, int bg) {
    line([(-.72, -.95), (-.72, .8)], .1, c);
    poly([(-.7, .78), (-.7, .2), (.95, .3), (.95, .56)], c);
    poly([(-.3, .74), (-.3, .23), (-.04, .25), (-.04, .71)], bg);
    poly([(.3, .66), (.3, .27), (.55, .28), (.55, .63)], bg);
  }

  void waves(int c, double y) {
    line(
      RsPaint.curve([
        for (var i = 0; i <= 8; i++)
          (-1 + i * .25, y + (i.isEven ? -.07 : .07)),
      ]),
      .11,
      c,
    );
  }

  void quay(int c, int bg) {
    poly([(-1, -.9), (-1, .1), (-.2, .1), (-.2, -.9)], c);
    at(.16, .34, .5, () => carSide(c, bg), flip: true, turn: -.55);
    at(.42, -.5, .58, () => waves(c, 0));
    at(.42, -.76, .58, () => waves(c, 0));
  }

  void openBridge(int c) {
    rect(-.78, -.3, .44, .5, c);
    rect(.78, -.3, .44, .5, c);
    line([(-.6, -.06), (-.12, .62)], .15, c);
    line([(.6, -.06), (.12, .62)], .15, c);
    at(0, -.66, 1, () => waves(c, 0));
  }

  void tunnel(int c, int bg) {
    poly([
      (-.95, -.8),
      for (var i = 0; i <= 16; i++)
        (
          .95 * math.cos(math.pi - i * math.pi / 16),
          -.1 + .95 * math.sin(i * math.pi / 16),
        ),
      (.95, -.8),
    ], c);
    poly([
      (-.62, -.8),
      for (var i = 0; i <= 16; i++)
        (
          .62 * math.cos(math.pi - i * math.pi / 16),
          -.1 + .6 * math.sin(i * math.pi / 16),
        ),
      (.62, -.8),
    ], bg);
    poly([(-.34, -.8), (-.08, .1), (.08, .1), (.34, -.8)], c);
    line([(0, -.7), (0, -.42)], .07, bg);
    line([(0, -.28), (0, -.08)], .05, bg);
  }

  void gate(int c) {
    for (final x in [-.6, -.2, .2, .6]) {
      line([(x, -.62), (x, .6)], .15, c);
    }
    line([(-.92, .3), (.92, .3)], .15, c);
    line([(-.92, -.3), (.92, -.3)], .15, c);
  }

  /// Cars in a line, seen from behind.
  void queue(int c, int bg) {
    at(-.5, .5, .42, () => car(c, bg));
    at(0, .04, .54, () => car(c, bg));
    at(.42, -.5, .66, () => car(c, bg));
  }

  void fuel(int c, int bg) {
    rect(-.2, 0, .92, 1.5, c, r: .1);
    rect(-.2, .4, .6, .42, bg);
    rect(-.2, -.82, 1.2, .16, c);
    line(
      [(.26, .1), (.5, .1), (.5, -.44), (.74, -.44), (.74, .4), (.48, .66)],
      .11,
      c,
      round: true,
    );
  }

  void cutlery(int c) {
    line([(-.4, -.9), (-.4, .4)], .15, c, round: true);
    for (final x in [-.6, -.4, -.2]) {
      line([(x, .3), (x, .92)], .09, c, round: true);
    }
    line([(-.6, .3), (-.2, .3)], .12, c, round: true);
    line([(.4, -.9), (.4, .1)], .15, c, round: true);
    poly([(.32, .95), (.32, -.06), (.62, -.06), (.62, .5)], c);
  }

  void bed(int c) {
    line([(-.92, .52), (-.92, -.62)], .13, c, round: true);
    line([(.92, .02), (.92, -.62)], .13, c, round: true);
    rect(0, -.26, 1.84, .22, c);
    disc(-.56, .14, .2, c);
    poly([(-.3, -.08), (-.3, .28), (.5, .24), (.88, .06), (.88, -.08)], c);
  }

  void phone(int c) => at(0, 0, 1, () {
    line(
      RsPaint.curve([(-.62, .5), (-.44, -.2), (.2, -.62), (.62, -.62)]),
      .24,
      c,
    );
    line([(-.72, .68), (-.38, .52)], .36, c, round: true);
    line([(.56, -.44), (.7, -.76)], .36, c, round: true);
  });

  void wheelchair(int c) {
    disc(-.22, .82, .16, c);
    line(
      [(-.2, .54), (-.14, .02), (.36, .02), (.56, -.56), (.76, -.5)],
      .18,
      c,
      round: true,
    );
    line([(-.18, .34), (.3, .3)], .13, c, round: true);
    line(
      [
        for (var i = 0; i <= 20; i++)
          (
            -.06 + .52 * math.cos(2.3 + i * .21),
            -.36 + .52 * math.sin(2.3 + i * .21),
          ),
      ],
      .14,
      c,
      round: true,
    );
  }

  void tent(int c, int bg) {
    poly([(0, .72), (-.96, -.7), (.96, -.7)], c);
    poly([(0, .22), (-.3, -.7), (.3, -.7)], bg);
  }

  void picnic(int c) {
    rect(0, .16, 1.4, .15, c);
    line([(-.36, .16), (-.66, -.62)], .13, c);
    line([(.36, .16), (.66, -.62)], .13, c);
    rect(0, -.2, 1.9, .13, c);
  }

  void cup(int c) {
    poly([(-.6, .3), (.34, .3), (.24, -.5), (-.5, -.5)], c);
    ring(.4, .02, .26, .1, c);
    rect(-.1, -.68, 1.3, .13, c);
    for (final x in [-.34, -.02]) {
      line(
        RsPaint.curve([(x, .44), (x + .1, .6), (x - .06, .74), (x + .04, .92)]),
        .08,
        c,
      );
    }
  }

  void plug(int c) {
    rect(-.2, 0, .92, 1.5, c, r: .1);
    rect(-.2, -.82, 1.2, .16, c);
    line(
      [(.26, .1), (.52, .1), (.52, -.4), (.76, -.4), (.76, .5)],
      .1,
      c,
      round: true,
    );
  }

  void bolt(int c) => poly([
    (.12, .9),
    (-.42, -.1),
    (-.04, -.1),
    (-.14, -.9),
    (.44, .2),
    (.04, .2),
  ], c);

  void spanner(int c, int bg) => at(0, 0, 1, () {
    line([(0, -.8), (0, .5)], .26, c, round: true);
    disc(0, .62, .36, c);
    rect(0, .84, .24, .52, bg);
  }, turn: -.6);

  void man(int c) {
    disc(0, .78, .19, c);
    rect(0, .14, .5, .84, c, r: .1);
    line([(-.13, -.2), (-.13, -.88)], .22, c, round: true);
    line([(.13, -.2), (.13, -.88)], .22, c, round: true);
    line([(-.32, .44), (-.36, -.14)], .12, c, round: true);
    line([(.32, .44), (.36, -.14)], .12, c, round: true);
  }

  void woman(int c) {
    disc(0, .78, .19, c);
    poly([(-.2, .54), (.2, .54), (.46, -.36), (-.46, -.36)], c);
    line([(-.13, -.3), (-.13, -.88)], .18, c, round: true);
    line([(.13, -.3), (.13, -.88)], .18, c, round: true);
    line([(-.26, .46), (-.48, -.06)], .11, c, round: true);
    line([(.26, .46), (.48, -.06)], .11, c, round: true);
  }

  void parentChild(int c) {
    at(-.34, .06, .94, () => woman(c));
    at(.5, -.26, .62, () => man(c));
    line([(.04, .04), (.26, -.12)], .1, c, round: true);
  }

  void horn(int c) {
    poly([
      (-.9, .16),
      (-.9, -.16),
      (-.2, -.16),
      (.5, -.6),
      (.5, .6),
      (-.2, .16),
    ], c);
    for (final r in [.3, .55]) {
      line(
        [
          for (var i = 0; i <= 8; i++)
            (.4 + r * math.cos(-.7 + i * .175), r * math.sin(-.7 + i * .175)),
        ],
        .09,
        c,
      );
    }
  }

  void chains(int c) {
    ring(0, 0, .82, .3, c);
    for (var i = 0; i < 8; i++) {
      at(0, 0, 1, () => rect(0, .72, .3, .44, c, r: .1), turn: i * math.pi / 4);
    }
  }

  void house(int c, int bg) {
    poly([(-.9, .1), (-.4, .6), (.1, .1)], c);
    rect(-.4, -.24, .76, .72, c);
    rect(-.44, -.36, .2, .46, bg);
  }

  /// A divided road (a motorway) under a bridge.
  void motorway(int c, int bg) {
    poly([(-.66, -.92), (-.2, .92), (-.05, .92), (-.09, -.92)], c);
    poly([(.66, -.92), (.2, .92), (.05, .92), (.09, -.92)], c);
    rect(0, .24, 1.7, .32, bg);
    rect(0, .24, 1.7, .18, c);
  }

  /// A no-entry-through stroke for a banned thing.
  void slash(int c, {double r = .9, double t = .16, bool up = false}) => line(
    [
      (-r * .707, up ? -r * .707 : r * .707),
      (r * .707, up ? r * .707 : -r * .707),
    ],
    t,
    c,
  );

  /// Three arrows round.
  void roundabout(int c, {bool left = true, double t = .2}) {
    for (var i = 0; i < 3; i++) {
      final d = left ? 1.0 : -1.0;
      arrow(
        [
          for (var k = 0; k <= 8; k++)
            (
              .68 * math.cos(1.2 + i * 2.094 + d * k * .2),
              .68 * math.sin(1.2 + i * 2.094 + d * k * .2),
            ),
        ],
        t,
        c,
        head: t * 2.5,
      );
    }
  }
}
