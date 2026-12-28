// The template trousers are painted on, and how a painted picture is found
// and laid on it (`low_panels.dart` puts it on the garment).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// The template's own numbers and how a picture is fitted to it.
abstract final class LowPanels {
  /// The size of a template (and of a picture kept in a design).
  static const width = 1536, height = 1024;

  /// The middle of the front and of the back.
  static const frontX = 384.0, backX = 1152.0;

  /// The belt's top edge, the fork, the knee and the floor, down it.
  static const beltY = 40.0, forkY = 200.0, kneeY = 515.0, floorY = 984.0;

  // (Down the picture, how far from the middle the side seam and the
  // inside seam are.)
  static const _edges = [
    (40.0, 197.0, 0.0),
    (90.0, 215.0, 0.0),
    (150.0, 237.0, 0.0),
    (200.0, 251.0, 0.0),
    (240.0, 260.0, 5.0),
    (310.0, 271.0, 17.0),
    (380.0, 279.0, 40.0),
    (515.0, 285.0, 85.0),
    (750.0, 305.0, 90.0),
    (984.0, 325.0, 75.0),
  ];

  static double _edge(double y, bool side) {
    final e = _edges;
    if (y <= e.first.$1) return side ? e.first.$2 : e.first.$3;
    for (var i = 1; i < e.length; i++) {
      if (y > e[i].$1) continue;
      final t = (y - e[i - 1].$1) / (e[i].$1 - e[i - 1].$1);
      final a = side ? e[i - 1].$2 : e[i - 1].$3;
      final b = side ? e[i].$2 : e[i].$3;
      return a + (b - a) * t;
    }
    return side ? e.last.$2 : e.last.$3;
  }

  /// How far from a panel's middle its side seam is, [y] down it.
  static double side(double y) => _edge(y, true);

  /// How far its inside seam is (0 above the fork).
  static double inside(double y) => _edge(y, false);

  /// A picture file's bytes ([file]: PNG, JPEG...) as a design keeps it:
  /// found on its plain background, laid on the template's own outline
  /// and packed; null when it is no picture. Slow: off the UI thread.
  static String? pack(Uint8List file, {int quality = 92}) {
    img.Image? p;
    try {
      p = img.decodeImage(file);
    } catch (_) {
      return null;
    }
    if (p == null || p.width < 16 || p.height < 16) return null;
    return base64Encode(img.encodeJpg(fit(p), quality: quality));
  }

  /// [from] laid on the template's outline, [width] by [height].
  static img.Image fit(img.Image from) {
    final src = img.Image.from(
      from.convert(numChannels: 4, format: img.Format.uint8),
    );
    final found = _Found.of(src);
    final out = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final back = x >= width ~/ 2;
        final mid = back ? backX : frontX;
        // (Off the cloth: what is on its nearest edge.)
        final ty = (y + 0.5).clamp(beltY, floorY);
        final dx = x + 0.5 - mid;
        final a = inside(ty), b = side(ty);
        final d = dx.abs().clamp(a, b), sign = dx < 0 ? -1.0 : 1.0;
        final (sx, sy) = found == null
            ? ((mid + sign * d) * src.width / width, ty * src.height / height)
            : found.at(back, sign, ty, b > a ? (d - a) / (b - a) : 0);
        final c = _sample(src, sx, sy);
        out.setPixelRgb(x, y, c.$1, c.$2, c.$3);
      }
    }
    return out;
  }

  /// The empty template as a PNG to paint on: plain grey cloth on a flat
  /// background, thin lines where the waistband, the fly and the knees go.
  static Uint8List template() {
    final p = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final back = x >= width ~/ 2;
        final dx = (x + 0.5 - (back ? backX : frontX)).abs();
        final a = inside(y + 0.5), b = side(y + 0.5);
        if (y < beltY || y >= floorY || dx > b || dx < a) {
          p.setPixelRgb(x, y, 255, 0, 255);
          continue;
        }
        final line =
            dx > b - 2 ||
            (a > 0 && dx < a + 2) ||
            y < beltY + 2 ||
            y >= floorY - 2 ||
            (y - _band).abs() < 1 ||
            (y - kneeY).abs() < 1 && x % 16 < 8 ||
            dx < 1 && y < forkY;
        final v = line ? 110 : 190;
        p.setPixelRgb(x, y, v, v, v);
      }
    }
    return img.encodePng(p);
  }

  // The waistband's lower edge.
  static const _band = 78.0;

  static (double, double, double) _sample(img.Image p, double x, double y) {
    final fx = (x - 0.5).clamp(0.0, p.width - 1.0);
    final fy = (y - 0.5).clamp(0.0, p.height - 1.0);
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = math.min(x0 + 1, p.width - 1);
    final y1 = math.min(y0 + 1, p.height - 1);
    final tx = fx - x0, ty = fy - y0;
    var r = 0.0, g = 0.0, b = 0.0;
    for (final (xx, yy, w) in [
      (x0, y0, (1 - tx) * (1 - ty)),
      (x1, y0, tx * (1 - ty)),
      (x0, y1, (1 - tx) * ty),
      (x1, y1, tx * ty),
    ]) {
      final c = p.getPixel(xx, yy);
      r += c.r * w;
      g += c.g * w;
      b += c.b * w;
    }
    return (r, g, b);
  }
}

/// The template a skirt is painted on: one strip that goes all the way
/// round it, the middle of the front in the middle, the middle of the back
/// at both ends, the waist its top edge and the hem its bottom one.
abstract final class LowSkirtStrip {
  /// Where the strip is on the template ([LowPanels.width] by
  /// [LowPanels.height]).
  static const left = 48, top = 272, right = 1488, bottom = 752;

  /// The size of the strip, and of a picture kept in a design.
  static const width = right - left, height = bottom - top;

  /// A picture file's bytes ([file]: PNG, JPEG...) as a design keeps it:
  /// the strip found on its plain background and packed; null when it is
  /// no picture. Slow: off the UI thread.
  static String? pack(Uint8List file, {int quality = 92}) {
    img.Image? p;
    try {
      p = img.decodeImage(file);
    } catch (_) {
      return null;
    }
    if (p == null || p.width < 16 || p.height < 16) return null;
    return base64Encode(img.encodeJpg(fit(p), quality: quality));
  }

  /// The strip in [from], [width] by [height], its two ends meeting.
  static img.Image fit(img.Image from) {
    final src = img.Image.from(
      from.convert(numChannels: 4, format: img.Format.uint8),
    );
    final w = src.width, h = src.height;
    final bare = _ground(src);
    var x0 = 0.0, y0 = 0.0, x1 = w + 0.0, y1 = h + 0.0;
    if (bare != null) {
      // (Rows and columns that are mostly cloth: a stray thread at the hem
      // is no part of it.)
      final rows = List.filled(h, 0), cols = List.filled(w, 0);
      for (var i = 0; i < bare.length; i++) {
        if (bare[i] != 0) continue;
        rows[i ~/ w]++;
        cols[i % w]++;
      }
      final wide = rows.reduce(math.max), high = cols.reduce(math.max);
      if (wide > w * 0.2 && high > h * 0.1) {
        final inset = math.max(2.0, w / 512);
        x0 = cols.indexWhere((n) => n > high * 0.5) + inset;
        x1 = cols.lastIndexWhere((n) => n > high * 0.5) + 1 - inset;
        y0 = rows.indexWhere((n) => n > wide * 0.5) + inset;
        y1 = rows.lastIndexWhere((n) => n > wide * 0.5) + 1 - inset;
        _Found._bleed(src, bare, inset.ceil());
      }
    } else if (w < h * 2) {
      // (No plain background: laid out as the template is.)
      x0 = left * w / LowPanels.width;
      x1 = right * w / LowPanels.width;
      y0 = top * h / LowPanels.height;
      y1 = bottom * h / LowPanels.height;
    }
    final out = img.Image(width: width, height: height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final c = LowPanels._sample(
          src,
          x0 + (x1 - x0) * (x + 0.5) / width,
          y0 + (y1 - y0) * (y + 0.5) / height,
        );
        out.setPixelRgb(x, y, c.$1, c.$2, c.$3);
      }
      // (No line where the ends meet.)
      const soft = 10;
      for (var k = 0; k < soft; k++) {
        final a = out.getPixel(k, y), b = out.getPixel(width - 1 - k, y);
        final by = 0.5 * (1 - k / soft);
        final to = [
          for (final (p, q) in [(a.r, b.r), (a.g, b.g), (a.b, b.b)])
            (p + (q - p) * by, q + (p - q) * by),
        ];
        a.setRgb(to[0].$1, to[1].$1, to[2].$1);
        b.setRgb(to[0].$2, to[1].$2, to[2].$2);
      }
    }
    return out;
  }

  /// The empty template as a PNG to paint on: plain grey cloth on a flat
  /// background, thin lines at the waistband and the middles of the front
  /// and the sides.
  static Uint8List template() {
    final p = img.Image(width: LowPanels.width, height: LowPanels.height);
    for (final c in p) {
      final x = c.x - left, y = c.y - top;
      if (x < 0 || y < 0 || x >= width || y >= height) {
        c.setRgb(255, 0, 255);
        continue;
      }
      final line =
          x < 2 ||
          y < 2 ||
          x >= width - 2 ||
          y >= height - 2 ||
          (y - 48).abs() < 1 ||
          (x - width ~/ 2).abs() < 1 ||
          y % 16 < 8 && (x % (width ~/ 2) - width ~/ 4).abs() < 1;
      final v = line ? 110 : 190;
      c.setRgb(v, v, v);
    }
    return img.encodePng(p);
  }
}

// The plain background round what is painted in [p] (1 where it is), all of
// it that is joined to the picture's edge; null when it has none.
Uint8List? _ground(img.Image p) {
  final w = p.width, h = p.height;
  final corners = [
    for (final (x, y) in [
      (1, 1),
      (w - 2, 1),
      (1, h - 2),
      (w - 2, h - 2),
      (w ~/ 2, h - 2),
    ])
      p.getPixel(x, y),
  ];
  num off(img.Pixel a, img.Pixel b) => a.a < 40 && b.a < 40
      ? 0
      : (a.a - b.a).abs() +
            (a.r - b.r).abs() +
            (a.g - b.g).abs() +
            (a.b - b.b).abs();
  final ground = corners.first;
  if (corners.any((c) => off(c, ground) > 40)) return null;
  // The background: everything like it that is joined to the edge.
  final bare = Uint8List(w * h);
  final todo = <int>[];
  void look(int x, int y) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final i = y * w + x;
    if (bare[i] != 0 || off(p.getPixel(x, y), ground) > 60) return;
    bare[i] = 1;
    todo.add(i);
  }

  for (var x = 0; x < w; x++) {
    look(x, 0);
    look(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    look(0, y);
    look(w - 1, y);
  }
  while (todo.isNotEmpty) {
    final i = todo.removeLast(), x = i % w, y = i ~/ w;
    look(x - 1, y);
    look(x + 1, y);
    look(x, y - 1);
    look(x, y + 1);
  }
  return bare;
}

// Where the cloth is in a picture: each panel's belt, fork and hem, and
// its edges in each row.
class _Found {
  _Found(this.panels);
  final List<_Panel> panels;

  /// Null when the picture has no plain background to find it on (then it
  /// is taken to be on the template already).
  static _Found? of(img.Image p) {
    final bare = _ground(p);
    if (bare == null) return null;
    final w = p.width, h = p.height;
    final a = _Panel.of(bare, w, h, 0, w ~/ 2);
    final b = _Panel.of(bare, w, h, w ~/ 2, w);
    if (a == null || b == null) return null;
    _bleed(p, bare, a.inset.ceil());
    return _Found([a, b]);
  }

  // Cloth over the ground and [r] dots in from its edge, where the two are
  // mixed: each dot there is as the nearest clean one in its row.
  static void _bleed(img.Image p, Uint8List bare, int r) {
    final w = p.width, h = p.height;
    final off = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (bare[y * w + x] == 0) continue;
        for (var yy = math.max(0, y - r); yy <= math.min(h - 1, y + r); yy++) {
          final to = math.min(w - 1, x + r);
          off.fillRange(yy * w + math.max(0, x - r), yy * w + to + 1, 1);
        }
      }
    }
    for (var y = 0; y < h; y++) {
      final clean = [
        for (var x = 0; x < w; x++)
          if (off[y * w + x] == 0) x,
      ];
      if (clean.isEmpty) continue;
      var k = 0;
      for (var x = 0; x < w; x++) {
        while (k + 1 < clean.length &&
            (clean[k + 1] - x).abs() <= (clean[k] - x).abs()) {
          k++;
        }
        if (off[y * w + x] == 0) continue;
        final c = p.getPixel(clean[k], y);
        p.setPixelRgba(x, y, c.r, c.g, c.b, 255);
      }
    }
  }

  (double, double) at(bool back, double sign, double y, double t) =>
      panels[back ? 1 : 0].at(sign, y, t);
}

class _Panel {
  _Panel(this.top, this.fork, this.bottom, this.rows, this.inset);
  final double top, fork, bottom;

  // Where its hem is on the template: trousers' floor, or the hem of the
  // shorts it is most like by how long its legs are.
  late final double hem = () {
    const a = LowPanels.beltY, b = LowPanels.forkY;
    final long = (bottom - fork) / (fork - top);
    double off(double y) => math.log(long * (b - a) / (y - b)).abs();
    return const [
      370.0,
      520.0,
      650.0,
      745.0,
      LowPanels.floorY,
    ].reduce((x, y) => off(y) < off(x) ? y : x);
  }();

  // Each row's edges: the left side seam, the left leg's inside, the
  // right leg's inside, the right side seam.
  final List<(double, double, double, double)?> rows;
  final double inset;

  static _Panel? of(Uint8List bare, int w, int h, int from, int to) {
    List<(int, int)> runs(int y) {
      final out = <(int, int)>[];
      var start = -1;
      for (var x = from; x <= to; x++) {
        final cloth = x < to && bare[y * w + x] == 0;
        if (cloth && start < 0) start = x;
        if (!cloth && start >= 0) {
          if (x - start > (to - from) * 0.04) out.add((start, x));
          start = -1;
        }
      }
      return out;
    }

    final all = [for (var y = 0; y < h; y++) runs(y)];
    final top = all.indexWhere((r) => r.isNotEmpty);
    final bottom = all.lastIndexWhere((r) => r.isNotEmpty);
    if (top < 0 || bottom - top < h * 0.2) return null;
    // The fork: from where on down there are two legs.
    var fork = bottom + 1;
    while (fork > top && all[fork - 1].length != 1) {
      fork--;
    }
    if (fork < top + (bottom - top) * 0.08 ||
        fork > top + (bottom - top) * 0.7) {
      return null;
    }
    final mid = (all[fork].first.$2 + all[fork].last.$1) / 2;
    final inset = math.max(2.0, w / 512);
    return _Panel(top + 0.0, fork + 0.0, bottom + 1.0, [
      for (var y = 0; y < h; y++)
        if (all[y].isEmpty)
          null
        else if (y < fork)
          (all[y].first.$1 + 0.0, mid, mid, all[y].last.$2 + 0.0)
        else
          (
            all[y].first.$1 + 0.0,
            all[y].first.$2 + 0.0,
            all[y].last.$1 + 0.0,
            all[y].last.$2 + 0.0,
          ),
    ], inset);
  }

  (double, double) at(double sign, double y, double t) {
    const a = LowPanels.beltY, b = LowPanels.forkY;
    final c = hem;
    final sy =
        (y <= b
                ? top + (fork - top) * (y - a) / (b - a)
                : fork + (bottom - fork) * (y - b) / (c - b))
            .clamp(top + inset, bottom - inset - 1);
    var i = sy.floor().clamp(0, rows.length - 1);
    while (rows[i] == null) {
      i += i < rows.length ~/ 2 ? 1 : -1;
    }
    final r = rows[i]!;
    final legs = sy >= fork;
    final inner = sign < 0
        ? r.$2 - (legs ? inset : 0)
        : r.$3 + (legs ? inset : 0);
    final outer = sign < 0 ? r.$1 + inset : r.$4 - inset;
    return (inner + (outer - inner) * t, sy);
  }
}
