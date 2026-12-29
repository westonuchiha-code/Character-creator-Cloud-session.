// Makes the realistic faces' painted creature eyes and mouths (whole
// eyes with their lids and the skin round them, whole mouths with
// their lips) from the pictures painted for them:
//
//   dart run tool/creature_face_tiles.dart <eyes> <mouths> <mouths 1> [dir]
//
// <eyes>: 4 x 4 squares of 384 x 192, a pair of eyes each; rows cat,
// serpent, lens implant, titanium implant; columns rest, angry,
// surprised, closed; see-through away from the eyes.
// <mouths>: 4 x 2 squares of 256; rows orc, shark; columns shut, grin,
// gritted, open; see-through round the lips.
// <mouths 1>: 4 x 5 squares of 256 on green; rows vampire, serpent,
// (unused), (unused), steel teeth; the same columns.
// [dir]: a folder the sheets are written to as PNGs too, to look at.
//
// Then `dart format lib/src/facet/realistic/face_creature.g.dart`.
//
// Every picture is brought down to the faces' own texels (a face is
// 160 x 160: an eye is some twenty texels wide) and laid where the
// faces' own eyes and mouths lie. A fifth pair of eyes is made of each
// kind: the lids half shut (the closed eyes' lid drawn down to the
// middle of the open ones). With each sheet goes a sheet of what is
// what: for the eyes how much of a texel is skin (red) and how much is
// the iris (green); for the mouths how much is lip (red).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

// A picture: straight RGBA, 0..1.
class _Pic {
  _Pic(this.w, this.h) : px = Float32List(w * h * 4);
  final int w, h;
  final Float32List px;

  factory _Pic.of(img.Image from, int x0, int y0, int w, int h) {
    final p = _Pic(w, h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final q = from.getPixel(x0 + x, y0 + y);
        final o = (y * w + x) * 4;
        p.px[o] = q.rNormalized.toDouble();
        p.px[o + 1] = q.gNormalized.toDouble();
        p.px[o + 2] = q.bNormalized.toDouble();
        p.px[o + 3] = q.aNormalized.toDouble();
      }
    }
    return p;
  }

  double at(int x, int y, int c) =>
      px[(y.clamp(0, h - 1) * w + x.clamp(0, w - 1)) * 4 + c];

  // Between the texels (a texel's middle at its number and a half).
  void sample(double x, double y, List<double> out) {
    final fx = (x - 0.5).clamp(0.0, w - 1.0),
        fy = (y - 0.5).clamp(0.0, h - 1.0);
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = math.min(x0 + 1, w - 1), y1 = math.min(y0 + 1, h - 1);
    final a = fx - x0, b = fy - y0;
    for (var c = 0; c < 4; c++) {
      out[c] =
          (at(x0, y0, c) * (1 - a) + at(x1, y0, c) * a) * (1 - b) +
          (at(x0, y1, c) * (1 - a) + at(x1, y1, c) * a) * b;
    }
  }
}

double _smooth(double a, double b, double v) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _lum(double r, double g, double b) => 0.3 * r + 0.59 * g + 0.11 * b;

// ---- the eyes

/// The painted skin's colour.
const eyeSkin = (164 / 255, 107 / 255, 78 / 255);

// A square's eyes: their middles, and a face tile's.
const _eyeSrcX = [106.5, 276.5], _eyeSrcY = 99.0;
const _eyeTileX = [59.8, 100.2], _eyeTileY = 73.5;
const _eyeScale = (100.2 - 59.8) / (276.5 - 106.5);

/// The part of a face tile the eyes' pictures cover, and how many
/// pairs a kind has (rest, angry, surprised, closed, half shut), for a
/// man and for a woman (hers a little larger, as her own eyes are).
const eyeX = 30, eyeY = 50, eyeW = 100, eyeH = 46, eyeStates = 5;
const _womanScale = 1.1;

// How much of a colour is the painted skin, lit or shaded.
double _skinness(double r, double g, double b) {
  final qr = r / eyeSkin.$1, qg = g / eyeSkin.$2, qb = b / eyeSkin.$3;
  final hi = math.max(qr, math.max(qg, qb));
  final lo = math.min(qr, math.min(qg, qb));
  final mean = (qr + qg + qb) / 3 + 1e-6;
  return _smooth(0.62, 0.34, (hi - lo) / mean);
}

// The lids half shut: [closed]'s lid and lashes drawn down to the
// middle of [rest]'s open eye, the open eye under it.
_Pic _halfShut(_Pic rest, _Pic closed) {
  final out = _Pic(rest.w, rest.h)..px.setAll(0, rest.px);
  final a = List<double>.filled(4, 0), b = List<double>.filled(4, 0);
  for (final cx in _eyeSrcX) {
    // The closed eye's line of lashes: the darkest of each column.
    final x0 = (cx - 62).round(), x1 = (cx + 62).round();
    final line = <int, double>{};
    for (var x = x0; x <= x1; x++) {
      var best = 1e9, at = 106.0;
      for (var y = 92; y <= 120; y++) {
        var v = 0.0;
        for (var d = -1; d <= 1; d++) {
          v += _lum(
            closed.at(x, y + d, 0),
            closed.at(x, y + d, 1),
            closed.at(x, y + d, 2),
          );
        }
        if (v < best) {
          best = v;
          at = y + 0.5;
        }
      }
      // (Past its ends there is no line: the last of it.)
      line[x] = best < 3 * 0.3 ? at : -1;
    }
    var first = x0, last = x1;
    while (first < x1 && line[first]! < 0) {
      first++;
    }
    while (last > x0 && line[last]! < 0) {
      last--;
    }
    double lineAt(int x) {
      var v = 0.0, n = 0;
      for (var d = -4; d <= 4; d++) {
        final l = line[(x + d).clamp(first, last)]!;
        if (l < 0) continue;
        v += l;
        n++;
      }
      return n == 0 ? 106 : v / n;
    }

    for (var x = x0; x <= x1; x++) {
      // (Where the lid's edge is now: at the corners where the open
      // eye's are, in the middle a little above its middle.)
      final e = ((x + 0.5 - cx) / 46).clamp(-1.0, 1.0);
      final edge = 100.5 - 1.5 * math.cos(e * math.pi / 2);
      final down = lineAt(x) - edge;
      final wx =
          _smooth(first - 14.0, first - 2.0, x + 0.5) *
          _smooth(last + 14.0, last + 2.0, x + 0.5);
      if (wx <= 0) continue;
      for (var y = 40; y < 150; y++) {
        final fy = y + 0.5;
        // (The lashes' line is some three texels thick.)
        final w =
            wx *
            _smooth(edge + 3.5, edge + 1.5, fy) *
            _smooth(edge - 52, edge - 30, fy);
        if (w <= 0) continue;
        closed.sample(x + 0.5, fy + down, a);
        rest.sample(x + 0.5, fy, b);
        final o = (y * out.w + x) * 4;
        for (var c = 0; c < 3; c++) {
          out.px[o + c] = b[c] + (a[c] - b[c]) * w;
        }
      }
    }
  }
  return out;
}

// The middle of the pupil of a natural eye about ([cx], [cy]): the
// middle of what is black there.
(double, double) _pupil(_Pic p, double cx, double cy) {
  var x = cx, y = cy;
  for (var pass = 0; pass < 4; pass++) {
    var sx = 0.0, sy = 0.0, n = 0.0;
    final r = pass == 0 ? 20.0 : 11.0;
    for (var yy = (y - r).floor(); yy <= y + r; yy++) {
      for (var xx = (x - r).floor(); xx <= x + r; xx++) {
        final d = math.sqrt(
          (xx + 0.5 - x) * (xx + 0.5 - x) + (yy + 0.5 - y) * (yy + 0.5 - y),
        );
        if (d > r) continue;
        final l = _lum(p.at(xx, yy, 0), p.at(xx, yy, 1), p.at(xx, yy, 2));
        // (A pupil is a blot, a lash a line: the blot's own middle
        // counts most.)
        final w = _smooth(0.09, 0.04, l) * (pass == 0 ? 1 : 1.5 - d / r);
        sx += (xx + 0.5) * w;
        sy += (yy + 0.5) * w;
        n += w;
      }
    }
    if (n < 4) break;
    x = sx / n;
    y = sy / n;
  }
  return (x, y);
}

// What is what in a square of eyes of [kind]: skin (0), iris (1).
_Pic _eyeMask(_Pic p, int kind, bool shut) {
  final m = _Pic(p.w, p.h);
  final ref = _lum(eyeSkin.$1, eyeSkin.$2, eyeSkin.$3);
  final pupil = kind == 3 && !shut ? _pupil(p, _eyeSrcX[0], _eyeSrcY) : null;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final o = (y * p.w + x) * 4;
      final r = p.px[o], g = p.px[o + 1], b = p.px[o + 2];
      final l = _lum(r, g, b);
      final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
      final sat = (hi - lo) / (hi + 1e-6);
      var iris = 0.0, white = 0.0;
      if (!shut) {
        final side = x < p.w ~/ 2 ? 0 : 1;
        final dx = x + 0.5 - _eyeSrcX[side], dy = y + 0.5 - _eyeSrcY;
        final near = _smooth(1.0, 0.8, dx * dx / (34 * 34) + dy * dy / 900);
        if (kind < 2) {
          // (The cat's and the serpent's: far stronger a colour than
          // any skin.)
          iris = near * _smooth(0.74, 0.86, sat) * _smooth(0.12, 0.22, l);
        } else if (pupil != null && side == 0) {
          // (The titanium implant's other eye is the face's own:
          // brown round the pupil, between the lids.)
          final d = math.sqrt(
            (x + 0.5 - pupil.$1) * (x + 0.5 - pupil.$1) +
                (y + 0.5 - pupil.$2) * (y + 0.5 - pupil.$2),
          );
          iris =
              _smooth(22.5, 19.5, d) *
              _smooth(0.03, 0.07, l) *
              _smooth(0.5, 0.4, l) *
              _smooth(0.5, 0.62, sat);
        }
        // (The white of an eye, in the lids' shade, and a grey iris:
        // paler a colour than any skin.)
        white =
            _smooth(1.0, 0.8, dx * dx / 2500 + dy * dy / 576) *
            _smooth(0.47, 0.38, sat);
      }
      // (What is dark, a lash, the fold of a lid, stays as dark.)
      final skin =
          _skinness(r, g, b) *
          _smooth(0.3, 0.6, l / ref) *
          (1 - iris) *
          (1 - white);
      m.px[o] = skin;
      m.px[o + 1] = iris;
      m.px[o + 3] = 1;
    }
  }
  if (kind < 2 && !shut) {
    // A slit pupil (2): what is black with the iris on both sides of
    // it. (A lash is as black: it has no iris beside it.)
    for (var y = 0; y < p.h; y++) {
      for (var x = 0; x < p.w; x++) {
        final o = (y * p.w + x) * 4;
        final l = _lum(p.px[o], p.px[o + 1], p.px[o + 2]);
        if (l > 0.16) continue;
        var left = 0.0, right = 0.0;
        for (var d = 2; d <= 12; d++) {
          left = math.max(left, m.at(x - d, y, 1));
          right = math.max(right, m.at(x + d, y, 1));
        }
        m.px[o + 2] = _smooth(0.16, 0.08, l) * math.min(left, right);
      }
    }
  }
  return m;
}

// ---- the mouths

/// The part of a face tile the mouths' pictures cover.
const mouthX = 48, mouthY = 104, mouthW = 64, mouthH = 40;
const _mouthSrcX = 128.0, _mouthSrcY = 102.0;
const _mouthTileX = 80.0, _mouthTileY = 121.0;
const _mouthScale = 18 / 73;

// How much taller a woman's mouth is, shut, in a grin, gritted, open:
// her lips are fuller by much the same whatever is between them (as
// the faces' own mouths are: a man's shut mouth is 9 texels tall and a
// woman's 13, their open ones 26 and 30).
const _womanLips = [1.5, 1.3, 1.3, 1.15];

// A square of a mouth painted on green, the green taken out of it:
// what is wholly mouth keeps its colour; its rim, where the green
// shows through, takes the colour of the mouth just inside it (no
// green line round the lips).
_Pic _keyed(_Pic p) {
  final n = p.w * p.h;
  // What is green ground, and how green each texel is.
  final ground = Uint8List(n);
  for (var i = 0; i < n; i++) {
    final r = p.px[i * 4], g = p.px[i * 4 + 1], b = p.px[i * 4 + 2];
    final green = g - math.max(r, b);
    ground[i] = green > 0.35 ? 1 : 0;
    // (A lip with the green half through it is as green as red.)
    p.px[i * 4 + 3] = _smooth(0.3, -0.12, green);
  }
  // The rim: what is within three texels of the ground. All the rest
  // is the mouth as painted.
  final solid = Uint8List(n);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final i = y * p.w + x;
      var near = ground[i] == 1;
      for (var dy = -3; dy <= 3 && !near; dy++) {
        for (var dx = -3; dx <= 3 && !near; dx++) {
          final xx = x + dx, yy = y + dy;
          if (xx < 0 || yy < 0 || xx >= p.w || yy >= p.h) continue;
          if (ground[yy * p.w + xx] == 1) near = true;
        }
      }
      if (near) {
        if (ground[i] == 1) p.px[i * 4 + 3] = 0;
      } else {
        solid[i] = 1;
        p.px[i * 4 + 3] = 1;
      }
    }
  }
  // Outwards from there: each texel the mean of the ones already
  // filled beside it.
  for (var pass = 0; pass < 6; pass++) {
    final was = Uint8List.fromList(solid);
    for (var y = 1; y < p.h - 1; y++) {
      for (var x = 1; x < p.w - 1; x++) {
        final i = y * p.w + x;
        // (The ground beside the mouth too, see-through as it is: a
        // texel read between the two is of the mouth's colour, not
        // half green.)
        if (was[i] == 1) continue;
        var r = 0.0, g = 0.0, b = 0.0, c = 0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final q = i + dy * p.w + dx;
            if (was[q] == 0) continue;
            r += p.px[q * 4];
            g += p.px[q * 4 + 1];
            b += p.px[q * 4 + 2];
            c++;
          }
        }
        if (c == 0) continue;
        p.px[i * 4] = r / c;
        p.px[i * 4 + 1] = g / c;
        p.px[i * 4 + 2] = b / c;
        solid[i] = 1;
      }
    }
  }
  // (What no pass reached is not mouth.)
  for (var i = 0; i < n; i++) {
    if (solid[i] == 0) p.px[i * 4 + 3] = 0;
  }
  return p;
}

// How much of each texel of a mouth is lip (0): not a tooth (light,
// bone or steel), not a tongue (red).
_Pic _mouthMask(_Pic p) {
  final m = _Pic(p.w, p.h);
  for (var i = 0; i < p.w * p.h; i++) {
    final r = p.px[i * 4], g = p.px[i * 4 + 1], b = p.px[i * 4 + 2];
    final l = _lum(r, g, b);
    final tooth = _smooth(0.71, 0.77, g / (r + 1e-6)) * _smooth(0.18, 0.28, l);
    final tongue = _smooth(1.9, 2.3, r / (g + 1e-6)) * _smooth(0.26, 0.36, l);
    m.px[i * 4] = 1 - math.max(tooth, tongue);
    m.px[i * 4 + 3] = 1;
  }
  return m;
}

// ---- down to the faces' texels

// [w] x [h] texels of [from] into [to] at ([tx], [ty]): texel (x, y)
// of them is the part of [from] about `at(x + 0.5, y + 0.5)`, [size]
// across. The colour is the mean of what is there ([keep]: all of it,
// the see-through too, as the eyes' skin goes on under their edge).
void _down(
  _Pic from,
  _Pic to,
  int tx,
  int ty,
  int w,
  int h,
  (double, double) Function(double, double) at, {
  bool keep = false,
  double Function(int x, int y)? cover,
  _Pic? heavy,
}) {
  const taps = 6;
  final s = List<double>.filled(4, 0);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var r = 0.0, g = 0.0, b = 0.0, a = 0.0, n = 0.0;
      for (var j = 0; j < taps; j++) {
        for (var i = 0; i < taps; i++) {
          final (sx, sy) = at(x + (i + 0.5) / taps, y + (j + 0.5) / taps);
          if (sx < 0 || sy < 0 || sx >= from.w || sy >= from.h) continue;
          // (What [heavy] marks (2) counts for more: a slit pupil a
          // texel wide stays a black one.)
          var more = 1.0;
          if (heavy != null) {
            heavy.sample(sx, sy, s);
            more += 4 * s[2];
          }
          from.sample(sx, sy, s);
          final k = (keep ? 1.0 : s[3]) * more;
          n += k;
          r += s[0] * k;
          g += s[1] * k;
          b += s[2] * k;
          a += s[3];
        }
      }
      final o = ((ty + y) * to.w + tx + x) * 4;
      if (n > 0) {
        to.px[o] = r / n;
        to.px[o + 1] = g / n;
        to.px[o + 2] = b / n;
      }
      to.px[o + 3] = a / (taps * taps) * (cover?.call(x, y) ?? 1);
    }
  }
}

// A gritted mouth at ([tx], [ty]) of [p] with more between its lips,
// its teeth and the dark round them: the teeth lighter, the dark
// darker, the lips a little deeper (on a pale face the three were
// near one tone).
void _bolder(_Pic p, _Pic what, int tx, int ty) {
  for (var y = 0; y < mouthH; y++) {
    for (var x = 0; x < mouthW; x++) {
      final o = ((ty + y) * p.w + tx + x) * 4;
      if (p.px[o + 3] <= 0) continue;
      final lip = what.px[o];
      final l = _lum(p.px[o], p.px[o + 1], p.px[o + 2]);
      // (Of what is not lip: the light go up, the dark down.)
      final k = l > 0.42 ? 1.2 : 0.5 + 0.5 * _smooth(0.1, 0.42, l);
      final by = lip * 0.78 + (1 - lip) * k;
      for (var c = 0; c < 3; c++) {
        p.px[o + c] = (p.px[o + c] * by).clamp(0.0, 1.0);
      }
    }
  }
}

// The part [w] x [h] at ([tx], [ty]) of [p] made crisper by [much]
// where [what] has no skin or lip (0): each texel further from the
// mean of the ones round it.
void _crisp(_Pic p, _Pic what, int tx, int ty, int w, int h, double much) {
  final was = Float32List.fromList(p.px);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final o = ((ty + y) * p.w + tx + x) * 4;
      final k = much * (1 - what.px[o]);
      if (k <= 0 || was[o + 3] <= 0) continue;
      for (var c = 0; c < 3; c++) {
        var v = 0.0, n = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final xx = (x + dx).clamp(0, w - 1), yy = (y + dy).clamp(0, h - 1);
            final q = ((ty + yy) * p.w + tx + xx) * 4;
            // (Only what is there.)
            final a = was[q + 3] * (dx == 0 || dy == 0 ? 2 : 1);
            v += was[q + c] * a;
            n += a;
          }
        }
        p.px[o + c] = (was[o + c] + (was[o + c] - v / n) * k).clamp(0.0, 1.0);
      }
    }
  }
}

img.Image _image(_Pic p, {bool opaque = false}) {
  final im = img.Image(width: p.w, height: p.h, numChannels: opaque ? 3 : 4);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final o = (y * p.w + x) * 4;
      int v(int c) => (p.px[o + c] * 255).round().clamp(0, 255);
      if (opaque) {
        im.setPixelRgb(x, y, v(0), v(1), v(2));
      } else {
        // (Nothing is kept of what is wholly see-through.)
        final a = v(3);
        im.setPixelRgba(
          x,
          y,
          a == 0 ? 0 : v(0),
          a == 0 ? 0 : v(1),
          a == 0 ? 0 : v(2),
          a,
        );
      }
    }
  }
  return im;
}

void main(List<String> args) {
  if (args.length < 3) {
    stderr.writeln(
      'dart run tool/creature_face_tiles.dart <eyes> <mouths> <mouths 1> '
      '[dir]',
    );
    exit(64);
  }
  img.Image read(String path) =>
      img.decodePng(File(path).readAsBytesSync())!.convert(numChannels: 4);
  final eyesIn = read(args[0]), mouthsIn = read(args[1]);
  final mouths1In = read(args[2]);

  // The eyes: a row for each kind for a man, then for a woman; in each
  // the five pairs.
  final eyes = _Pic(eyeW * eyeStates, eyeH * 8);
  final eyesWhat = _Pic(eyes.w, eyes.h);
  for (var kind = 0; kind < 4; kind++) {
    final squares = [
      for (var c = 0; c < 4; c++)
        _Pic.of(eyesIn, c * 384, kind * 192, 384, 192),
    ];
    squares.add(_halfShut(squares[0], squares[3]));
    for (var state = 0; state < eyeStates; state++) {
      final sq = squares[state];
      final what = _eyeMask(sq, kind, state == 3);
      for (var woman = 0; woman < 2; woman++) {
        final scale = _eyeScale * (woman == 1 ? _womanScale : 1);
        (double, double) at(double x, double y) {
          final side = eyeX + x < 80 ? 0 : 1;
          return (
            _eyeSrcX[side] + (eyeX + x - _eyeTileX[side]) / scale,
            _eyeSrcY + (eyeY + y - _eyeTileY) / scale,
          );
        }

        // (Nothing of it at the part's own edge.)
        double cover(int x, int y) =>
            _smooth(-0.5, 2.5, math.min(x, eyeW - 1 - x).toDouble()) *
            _smooth(-0.5, 2.5, math.min(y, eyeH - 1 - y).toDouble());
        final tx = state * eyeW, ty = (woman * 4 + kind) * eyeH;
        _down(
          sq,
          eyes,
          tx,
          ty,
          eyeW,
          eyeH,
          at,
          keep: true,
          cover: cover,
          heavy: what,
        );
        _down(what, eyesWhat, tx, ty, eyeW, eyeH, at, keep: true);
        // (The eye itself, the metal and its rivets crisp at a game's
        // distance; the skin as soft as the face's own.)
        _crisp(eyes, eyesWhat, tx, ty, eyeW, eyeH, 0.8);
      }
    }
  }

  // The mouths, in the order of the teeth's names: vampire, shark,
  // serpent, orc, steel; a man's, then a woman's (her lips fuller, as
  // her own are).
  final mouths = _Pic(mouthW * 5, mouthH * 10);
  final mouthsWhat = _Pic(mouths.w, mouths.h);
  final from = [
    (mouths1In, 0, true),
    (mouthsIn, 1, false),
    (mouths1In, 1, true),
    (mouthsIn, 0, false),
    (mouths1In, 4, true),
  ];
  for (final (kind, (sheet, row, green)) in from.indexed) {
    for (var c = 0; c < 4; c++) {
      var sq = _Pic.of(sheet, c * 256, row * 256, 256, 256);
      if (green) sq = _keyed(sq);
      // (The lips' part of the mask counts by how much is there.)
      final what = _mouthMask(sq);
      for (var i = 0; i < sq.w * sq.h; i++) {
        what.px[i * 4 + 3] = sq.px[i * 4 + 3];
      }
      for (var woman = 0; woman < 2; woman++) {
        final tall = _mouthScale * (woman == 1 ? _womanLips[c] : 1);
        (double, double) at(double x, double y) => (
          _mouthSrcX + (mouthX + x - _mouthTileX) / _mouthScale,
          _mouthSrcY + (mouthY + y - _mouthTileY) / tall,
        );
        final tx = c * mouthW, ty = (woman * 5 + kind) * mouthH;
        _down(sq, mouths, tx, ty, mouthW, mouthH, at);
        _down(what, mouthsWhat, tx, ty, mouthW, mouthH, at);
        // (The teeth crisp, the lips as they are.)
        _crisp(mouths, mouthsWhat, tx, ty, mouthW, mouthH, 0.7);
        if (kind == 3 && c == 2) _bolder(mouths, mouthsWhat, tx, ty);
      }
      // The orc's tusks alone (a fifth picture): they stand up from
      // between a face's own shut lips. Bigger than painted, to be
      // told as tusks from where a game is played.
      if (kind == 3 && c == 0) {
        final tusks = _Pic(sq.w, sq.h), none = _Pic(sq.w, sq.h);
        // (Where the painted tusks stand on the painted lip.)
        const foot = 94.0;
        for (var i = 0; i < sq.w * sq.h; i++) {
          for (var k = 0; k < 3; k++) {
            tusks.px[i * 4 + k] = sq.px[i * 4 + k];
          }
          // (Nothing but the tusks: no light speck of the lips.)
          final a = i ~/ sq.w > foot + 2
              ? 0.0
              : sq.px[i * 4 + 3] * _smooth(0.5, 0.85, 1 - what.px[i * 4]);
          tusks.px[i * 4 + 3] = a;
          none.px[i * 4 + 3] = a;
        }
        // (Their feet in the line between the face's lips.)
        const wide = 1.3, tall = 1.9, line = _mouthTileY + 0.4;
        (double, double) at(double x, double y) => (
          _mouthSrcX + (mouthX + x - _mouthTileX) / (_mouthScale * wide),
          foot + (mouthY + y - line) / (_mouthScale * tall),
        );
        for (var woman = 0; woman < 2; woman++) {
          final tx = 4 * mouthW, ty = (woman * 5 + kind) * mouthH;
          _down(tusks, mouths, tx, ty, mouthW, mouthH, at);
          _down(none, mouthsWhat, tx, ty, mouthW, mouthH, at);
          _crisp(mouths, mouthsWhat, tx, ty, mouthW, mouthH, 0.7);
        }
      }
    }
  }
  for (var i = 0; i < mouthsWhat.w * mouthsWhat.h; i++) {
    mouthsWhat.px[i * 4 + 3] = 1;
  }

  final sheets = {
    'rFaceCreatureEyesPng': _image(eyes),
    'rFaceCreatureEyesWhatPng': _image(eyesWhat, opaque: true),
    'rFaceCreatureMouthsPng': _image(mouths),
    'rFaceCreatureMouthsWhatPng': _image(mouthsWhat, opaque: true),
  };
  final b = StringBuffer()
    ..writeln('// GENERATED by tool/creature_face_tiles.dart from the')
    ..writeln('// pictures painted for the creature eyes and mouths. Do not')
    ..writeln('// edit by hand.')
    ..writeln('//')
    ..writeln('// The eyes: $eyeStates pairs across (rest, angry, surprised,')
    ..writeln('// closed, half shut), each $eyeW x $eyeH; a row for each of')
    ..writeln("// cat, serpent, lens implant, titanium implant, a man's")
    ..writeln("// then a woman's. The mouths: 5 across (shut, grin, gritted,")
    ..writeln(
      "// open, the orc's tusks alone), each $mouthW x $mouthH; a row for each of vampire,",
    )
    ..writeln("// shark, serpent, orc, steel, a man's then a woman's. With")
    ..writeln('// each, what is what in it:')
    ..writeln('// red the skin (of the eyes) or the lips (of the mouths),')
    ..writeln("// green the eyes' irises.")
    ..writeln('// ignore_for_file: lines_longer_than_80_chars');
  b
    ..writeln('/// Where the eyes\' and the mouths\' pictures lie in a face')
    ..writeln('/// tile: left, top, width, height.')
    ..writeln('const rFaceCreatureEyesBox = [$eyeX, $eyeY, $eyeW, $eyeH];')
    ..writeln(
      'const rFaceCreatureMouthsBox = [$mouthX, $mouthY, $mouthW, $mouthH];',
    )
    ..writeln('/// The painted skin round the eyes.')
    ..writeln(
      'const rFaceCreatureSkin = (${eyeSkin.$1}, ${eyeSkin.$2}, ${eyeSkin.$3});',
    );
  sheets.forEach((name, im) {
    final png = img.encodePng(im, level: 9);
    b.writeln("const $name =\n    '${base64.encode(png)}';");
    if (args.length > 3) File('${args[3]}/$name.png').writeAsBytesSync(png);
    stdout.writeln('$name: ${png.length} bytes');
  });
  File('lib/src/facet/realistic/face_creature.g.dart')
      .writeAsStringSync(b.toString());
}
