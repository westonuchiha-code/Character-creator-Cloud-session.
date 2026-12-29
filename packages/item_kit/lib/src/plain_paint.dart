part of 'paint.dart';

/// The page of a plain item (medicine, tools, key items, scrap): places
/// handed out as they are asked for, each a material from the owner's
/// photo tiles in its own colour (moulded plastic, rubber, enamel paint,
/// metal, paper, cardboard, leather, cloth), with what is printed or
/// stuck on it drawn over, then its wear (grime, scuffs, scratches,
/// chipped paint, rust, stains) and a darker line round its edge.
class PlainPage {
  PlainPage(this.wear, this.seed);

  /// How used it is, 0 (new) .. 1.
  final double wear;
  final int seed;
  final _Page _p = _blank();
  var _x = 0, _y = 0, _row = 0;
  final _mats = <String, Tex>{};

  Tex _take(int w, int h) {
    if (_x + w > pageTexels) {
      _x = 0;
      _y += _row;
      _row = 0;
    }
    if (_y + h > pageTexels) throw StateError('The page is full');
    final t = Tex(_x.toDouble(), _y.toDouble(), w.toDouble(), h.toDouble());
    _x += w;
    _row = math.max(_row, h);
    return t;
  }

  /// A plain place of [kind] in [color] (the same place for the same
  /// asking). [edge]: where its darker edge line goes ('all', 'v': top
  /// and bottom only, for what goes round something; 'none').
  Tex mat(
    String kind,
    int color, {
    int w = 24,
    int h = 24,
    String edge = 'all',
  }) => _mats.putIfAbsent(
    '$kind $color $w $h $edge',
    () => art(kind, color, w, h, edge: edge),
  );

  /// A place of [kind] in [color] with [draw]'s printing on it.
  Tex art(
    String kind,
    int color,
    int w,
    int h, {
    void Function(PlainArt a)? draw,
    String edge = 'all',
    double wearK = 1,
  }) {
    final t = _take(w, h);
    final a = PlainArt._(this, t, kind, color);
    a.mat(0, 0, w, h, kind, color);
    draw?.call(a);
    a._worn(edge, wear * wearK);
    return t;
  }

  Uint32List finish(int scale) => _scaled(_p, scale);
}

/// The chests' wood grain.
final (int, int, Uint8List) _woodGrain = () {
  final (w, h, b) = chestTileData['grain']!;
  return (w, h, base64Decode(b));
}();

/// [c] as [kind] at texel ([x], [y]).
int _plainTexel(String kind, int c, int x, int y) {
  switch (kind) {
    case 'plastic':
      return _plasticTile.texel(c, x, y, gain: 0.35);
    case 'rubber':
      return _rubberTile.texel(shade(c, 0.95), x, y, gain: 0.6);
    case 'paint':
      return _enamelTile.texel(c, x, y, gain: 0.4);
    case 'metal' || 'rusty' || 'foil' || 'brass':
      return _metalTexel(c, x, y);
    case 'print':
      return _enamelTile.texel(c, x, y, gain: 0.3);
    case 'paper':
      return _paperTile.texel(c, x, y, gain: 1.1);
    case 'board':
      return _boardTile.texel(c, x, y, gain: 1.0);
    case 'leather':
      return _leatherTile.texel(c, x, y, gain: 0.8);
    case 'wood':
      // (The grain runs across.)
      final (w, h, g) = _woodGrain;
      final k = (g[(x % h) * w + y % w] - 128) / 128 * 0.6;
      return k < 0 ? shade(c, 1 + k) : mix(c, 0xFFFFFFFF, k * 0.6);
    case 'gauze' || 'canvas' || 'nylon':
      final k =
          (clothAt(
                kind == 'gauze'
                    ? 'mesh_white'
                    : kind == 'canvas'
                    ? 'denim_black'
                    : 'nylon_crinkle',
                x,
                y,
              ) ??
              0) *
          (kind == 'gauze' ? 0.32 : 0.4);
      return k < 0 ? shade(c, 1 + k * 0.6) : mix(c, 0xFFFFFFFF, k * 0.5);
    default:
      return c;
  }
}

/// A place of a plain item's page being drawn on (texels from its top
/// left corner; nothing leaves it).
class PlainArt {
  PlainArt._(this._page, this.t, this.kind, this.color);
  final PlainPage _page;
  final Tex t;
  final String kind;
  final int color;

  int get w => t.w.toInt();
  int get h => t.h.toInt();
  int get _x0 => t.x.toInt();
  int get _y0 => t.y.toInt();

  /// One texel, as printed on the place's own material.
  void px(int x, int y, int c, {double a = 1, String? as}) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final gx = _x0 + x, gy = _y0 + y;
    final ink = _plainTexel(as ?? kind, c, gx, gy);
    _page._p.set(gx, gy, a >= 1 ? ink : mix(_page._p.get(gx, gy), ink, a));
  }

  /// A block of another material (a metal cap on a paper label).
  void mat(int x, int y, int w, int h, String kind, int c) {
    for (var j = y; j < y + h; j++) {
      for (var i = x; i < x + w; i++) {
        px(i, j, c, as: kind);
      }
    }
  }

  void rect(int x, int y, int w, int h, int c, {double a = 1, String? as}) {
    for (var j = y; j < y + h; j++) {
      for (var i = x; i < x + w; i++) {
        px(i, j, c, a: a, as: as);
      }
    }
  }

  void frame(int x, int y, int w, int h, int c, {double a = 1}) {
    rect(x, y, w, 1, c, a: a);
    rect(x, y + h - 1, w, 1, c, a: a);
    rect(x, y + 1, 1, h - 2, c, a: a);
    rect(x + w - 1, y + 1, 1, h - 2, c, a: a);
  }

  void line(num x0, num y0, num x1, num y1, int c, {double a = 1}) {
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs()).ceil();
    for (var i = 0; i <= n; i++) {
      final k = n == 0 ? 0.0 : i / n;
      px((x0 + (x1 - x0) * k).round(), (y0 + (y1 - y0) * k).round(), c, a: a);
    }
  }

  void disc(num cx, num cy, num r, int c, {double a = 1}) {
    for (var j = (cy - r).floor(); j <= (cy + r).ceil(); j++) {
      for (var i = (cx - r).floor(); i <= (cx + r).ceil(); i++) {
        final dx = i + 0.5 - cx, dy = j + 0.5 - cy;
        if (dx * dx + dy * dy <= r * r) px(i, j, c, a: a);
      }
    }
  }

  void ring(num cx, num cy, num r, num th, int c, {double a = 1}) {
    for (var j = (cy - r).floor(); j <= (cy + r).ceil(); j++) {
      for (var i = (cx - r).floor(); i <= (cx + r).ceil(); i++) {
        final dx = i + 0.5 - cx, dy = j + 0.5 - cy;
        final q = math.sqrt(dx * dx + dy * dy);
        if (q <= r && q >= r - th) px(i, j, c, a: a);
      }
    }
  }

  /// A plus sign [size] across, its arms [th] thick, round ([cx], [cy]).
  void cross(num cx, num cy, int size, int th, int c) {
    final x = (cx - size / 2).round(), y = (cy - size / 2).round();
    final o = (size - th) ~/ 2;
    rect(x + o, y, th, size, c);
    rect(x, y + o, size, th, c);
  }

  /// Stripes [period] apart, [on] wide; [slant]: texels across per texel
  /// down (0: upright bars).
  void stripes(
    int x,
    int y,
    int w,
    int h,
    int c, {
    int period = 4,
    int on = 2,
    double slant = 1,
    double a = 1,
  }) {
    for (var j = y; j < y + h; j++) {
      for (var i = x; i < x + w; i++) {
        final k = (i - x + ((j - y) * slant).round()) % period;
        if (k < on) px(i, j, c, a: a);
      }
    }
  }

  /// Small print nobody can read: [rows] broken lines, a texel high.
  void print(int x, int y, int w, int rows, int c, {int gap = 2, int s = 0}) {
    for (var r = 0; r < rows; r++) {
      var i = 0;
      var k = 0;
      while (i < w) {
        final n = 2 + (_h3(r, k, s, _page.seed + 31) * 4).floor();
        final len = math.min(n, w - i);
        if (!(r == rows - 1 && i > w * 0.6)) {
          rect(x + i, y + r * gap, len, 1, c, a: 0.85);
        }
        i += len + 1;
        k++;
      }
    }
  }

  /// A bar code's bars.
  void bars(int x, int y, int w, int h, int c) {
    for (var i = 0; i < w; i++) {
      if (_h3(i, 3, 1, _page.seed + 9) > 0.45) rect(x + i, y, 1, h, c);
    }
  }

  /// [s] in the page's own little letters (3 by 5), its middle at
  /// ([cx], [cy]).
  void text(String s, num cx, num cy, int c, {int pw = 1, int ph = 1}) {
    final n = s.length;
    final tw = (n * 4 - 1) * pw, th = 5 * ph;
    final x0 = (cx - tw / 2).round(), y0 = (cy - th / 2).round();
    for (var i = 0; i < n; i++) {
      final g = _font[s[i]] ?? _font[' ']!;
      for (var gy = 0; gy < 5; gy++) {
        for (var gx = 0; gx < 3; gx++) {
          if (g.codeUnitAt(gy * 3 + gx) != 0x31) continue;
          rect(x0 + (i * 4 + gx) * pw, y0 + gy * ph, pw, ph, c);
        }
      }
    }
  }

  /// A picture: [at] gives the colour at (u, v) in 0..1 (null: left).
  void picture(
    int x,
    int y,
    int w,
    int h,
    int? Function(double u, double v) at,
  ) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final c = at((i + 0.5) / w, (j + 0.5) / h);
        if (c != null) px(x + i, y + j, c);
      }
    }
  }

  /// Lighter above, darker below (a rounded thing's light), by [k].
  void roundLight(double k) {
    for (var j = 0; j < h; j++) {
      final v = (j + 0.5) / h;
      final s = 1 + k * (0.5 - v) * 1.2 - k * 0.9 * math.pow(2 * v - 1, 4);
      for (var i = 0; i < w; i++) {
        final gx = _x0 + i, gy = _y0 + j;
        final c = _page._p.get(gx, gy);
        _page._p.set(
          gx,
          gy,
          s <= 1 ? shade(c, s) : mix(c, 0xFFFFFFFF, (s - 1).clamp(0.0, 0.6)),
        );
      }
    }
  }

  void _worn(String edge, double wear) {
    if (kind == 'flat') return;
    final p = _page._p, seed = _page.seed;
    final hard = const {
      'plastic',
      'paint',
      'metal',
      'rusty',
      'print',
      'foil',
      'brass',
    }.contains(kind);
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final gx = _x0 + i, gy = _y0 + j;
        var c = p.get(gx, gy);
        final ev = math.min(j, h - 1 - j), eh = math.min(i, w - 1 - i);
        final e = edge == 'all'
            ? math.min(ev, eh)
            : edge == 'v'
            ? ev
            : 99;
        if (kind != 'glass') {
          if (e == 0) {
            c = shade(c, 0.8);
          } else if (e == 1) {
            c = shade(c, 0.92);
          }
        }
        final rustAlways = kind == 'rusty' ? 0.45 : 0.0;
        final wr = math.max(wear, rustAlways);
        if (wr > 0 && kind != 'glass') {
          final n = _n3(gx * 0.13, gy * 0.13, 1.5, seed + 1);
          final n2 =
              _n3(gx * 0.45, gy * 0.45, 4.5, seed + 2) * 0.7 +
              _n3(gx * 0.9, gy * 0.9, 7.5, seed + 3) * 0.3;
          final near = e < 3 ? (3 - e) * 0.07 : 0.0;
          switch (kind) {
            case 'paint':
              final m = n2 + near + n * 0.25;
              final at = 1.14 - 0.4 * wr;
              if (m > at) {
                c = m > at + 0.06
                    ? mix(
                        _metalTexel(0xFF8A8D93, gx, gy),
                        0xFF7A3418,
                        ((m - at - 0.1) * 5).clamp(0.0, 0.75) * wr,
                      )
                    : mix(c, 0xFFE9E6DD, 0.3);
              }
              if (n > 0.8 - 0.2 * wr) c = mix(c, 0xFF2A2420, 0.22 * wr);
            case 'print' || 'foil':
              // (Printed tin or foil: rubbed back to bright metal along
              // creases, dulled; never rust.)
              final m = n2 + near * 1.3 + n * 0.2;
              final at = 1.12 - 0.3 * wr;
              if (m > at && kind == 'print') {
                c = _metalTexel(0xFFC8CDD6, gx, gy);
              }
              final cr = _n3(gx * 0.07, gy * 0.6, 3.5, seed + 6);
              if ((cr - 0.5).abs() < 0.02 + 0.03 * wr) {
                c = (gx + gy).isEven
                    ? mix(c, 0xFFFFFFFF, 0.3 * wr)
                    : shade(c, 1 - 0.25 * wr);
              }
              if (n > 0.78 - 0.2 * wr) c = mix(c, 0xFF2A2420, 0.2 * wr);
            case 'metal' || 'rusty':
              final m = n * 0.75 + n2 * 0.4 + near * 0.6;
              final at = 1.02 - 0.5 * wr;
              if (m > at) {
                final deep = _n3(gx * 0.5, gy * 0.5, 9.5, seed + 4);
                c = mix(
                  c,
                  deep > 0.55 ? 0xFF7A3418 : 0xFFB8532A,
                  ((m - at) * 5 + 0.25).clamp(0.25, 0.9),
                );
                if (deep > 0.72 && _dither(gx, gy, 0.3)) c = 0xFF5A2410;
              }
            case 'brass':
              // (Brass and copper tarnish dark, a little green; no rust.)
              final m = n * 0.8 + n2 * 0.35 + near * 0.5;
              final at = 1.0 - 0.42 * wr;
              if (m > at) {
                c = mix(c, 0xFF4A3A20, ((m - at) * 3 + 0.15).clamp(0.15, 0.6));
                if (m > at + 0.16 && _dither(gx, gy, 0.4)) {
                  c = mix(c, 0xFF4FA88A, 0.45);
                }
              }
            case 'paper' || 'board':
              if (n > 0.72 - 0.25 * wr) {
                c = mix(c, 0xFF8A6A3A, ((n - 0.72 + 0.25 * wr) * 1.4) * wr);
              }
              if (e < 2 && n2 > 0.4) c = mix(c, 0xFF6A5030, 0.35 * wr);
            case 'gauze' || 'canvas' || 'nylon' || 'leather':
              if (n > 0.74 - 0.25 * wr) c = mix(c, 0xFF5A4630, 0.3 * wr);
              if (e < 2 && n2 > 0.45) c = shade(c, 1 - 0.2 * wr);
            default:
              if (n > 0.76 - 0.26 * wr) c = mix(c, 0xFF2A2420, 0.3 * wr);
              if (n2 > 0.74 - 0.14 * wr && _dither(gx, gy, 0.5)) {
                c = mix(c, 0xFFFFFFFF, 0.2 * wr);
              }
              if (e < 2 && n2 > 0.5) c = shade(c, 1 - 0.25 * wr);
          }
        }
        p.set(gx, gy, c);
      }
    }
    if (!(hard || kind == 'glass') || wear <= 0.05) return;
    // (Scratches: a few thin light lines.)
    final count = (wear * w * h / 240).round();
    final r = math.Random(seed * 7919 + _x0 * 31 + _y0);
    for (var s = 0; s < count; s++) {
      final x = r.nextDouble() * w, y = r.nextDouble() * h;
      final a = r.nextDouble() * math.pi, len = 2 + r.nextDouble() * w * 0.16;
      final n = len.ceil();
      for (var k = 0; k <= n; k++) {
        final i = (x + math.cos(a) * k).round(),
            j = (y + math.sin(a) * k).round();
        if (i < 0 || j < 0 || i >= w || j >= h) continue;
        final gx = _x0 + i, gy = _y0 + j;
        p.set(
          gx,
          gy,
          kind == 'paint' || kind == 'plastic' || kind == 'glass'
              ? mix(p.get(gx, gy), 0xFFFFFFFF, 0.16)
              : mix(p.get(gx, gy), 0xFFFFFFFF, 0.26),
        );
      }
    }
  }
}
