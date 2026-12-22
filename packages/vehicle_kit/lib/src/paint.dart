/// A vehicle's texture page: the body's paint (stripes and decals in our
/// own pixel art, painted point by point in world space so a stripe runs
/// on across the shell, the roof and the pillars), tyres, rims, the
/// hull, the flag and plain swatches.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:skid_kit/skid_kit.dart'
    show TreadCell, TreadPattern, treadOfVehicleTread;

import 'design.dart';
import 'geometry.dart';
import 'registry.dart';

/// The page's size in PS1 texels.
const pageTexels = 256;

/// The page's regions.
abstract final class Atlas {
  static const top = Tex(0, 0, 128, 64);
  static const sideR = Tex(0, 64, 128, 48);
  static const sideL = Tex(0, 112, 128, 48);
  static const front = Tex(128, 0, 64, 48);
  static const back = Tex(192, 0, 64, 48);
  static const tread = Tex(128, 48, 64, 16);
  static const rim = Tex(192, 48, 48, 48);
  static const hull = Tex(128, 64, 64, 32);
  static const flag = Tex(128, 96, 32, 24);

  static Tex _sw(int i) => Tex(i * 16.0 % 256, 160 + (i ~/ 16) * 16.0, 16, 16);
  static final under = _sw(0),
      tub = _sw(1),
      frame = _sw(2),
      trim = _sw(3),
      seat = _sw(4),
      glass = _sw(5),
      headLamp = _sw(6),
      tailLamp = _sw(7),
      black = _sw(8),
      chrome = _sw(9),
      rimColour = _sw(10),
      accent = _sw(11),
      motor = _sw(12),
      tyre = _sw(13),
      accent2 = _sw(14),
      body = _sw(15);
}

/// The box the body's paint is mapped over (world space).
class PaintFrame {
  PaintFrame(this.x0, this.x1, this.y0, this.y1, this.w);
  final double x0, x1, y0, y1, w;

  double _u(double x) => (x - x0) / (x1 - x0);
  double _v(double y) => 1 - (y - y0) / (y1 - y0);
  double _z(double z) => (z + w) / (2 * w);

  UvMap get top =>
      (p) => Atlas.top.at(_u(p.x), _z(p.z));
  UvMap get sideR =>
      (p) => Atlas.sideR.at(_u(p.x), _v(p.y));
  UvMap get sideL =>
      (p) => Atlas.sideL.at(1 - _u(p.x), _v(p.y));
  UvMap get front =>
      (p) => Atlas.front.at(1 - _z(p.z), _v(p.y));
  UvMap get back =>
      (p) => Atlas.back.at(_z(p.z), _v(p.y));

  /// The body's paint for a face facing [n].
  UvMap byNormal(Vector3 n) {
    final ax = n.x.abs(), ay = n.y.abs(), az = n.z.abs();
    if (ay >= ax && ay >= az) return n.y > 0 ? top : flat(Atlas.under);
    if (az >= ax) return n.z > 0 ? sideR : sideL;
    return n.x > 0 ? front : back;
  }
}

/// What the body's paint shows, and where (world space).
class PaintPlan {
  PaintPlan({
    required this.design,
    required this.frame,
    required this.baseY,
    required this.beltY,
    required this.hoodX,
    required this.doorX,
    required this.doorY,
    required this.halfW,
  });
  final VehicleDesign design;
  final PaintFrame frame;

  /// The body's base and its top at the doors; where the decal goes on
  /// the hood (along X) and on the doors.
  final double baseY, beltY, hoodX, doorX, doorY, halfW;
}

int _col(VehicleDesign d, String id) =>
    VehicleKit.channel(id)!.valueIn(d) | 0xFF000000;

int _mix(int a, int b, double t) {
  int ch(int s) =>
      (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t)
          .round()
          .clamp(0, 255);
  return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

int _shade(int c, double k) {
  int ch(int s) => (((c >> s) & 255) * k).round().clamp(0, 255);
  return (c & 0xFF000000) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
bool _dither(int x, int y, double t) =>
    t * 16 > _bayer[(y & 3) * 4 + (x & 3)] + 0.5;

const inkBlack = 0xFF17171B, paperWhite = 0xFFF4EFE2;

/// Paints [plan]'s page: [pageTexels] square, then [scale] times finer
/// (each texel a block). ARGB, not yet premultiplied.
Uint32List paintVehicle(PaintPlan plan, int scale) {
  final d = plan.design;
  final px = Uint32List(pageTexels * pageTexels);
  final body = _col(d, 'body'),
      accent = _col(d, 'accent'),
      accent2 = _col(d, 'accent2'),
      trim = _col(d, 'trim');

  void fill(Tex t, int Function(int x, int y, double u, double v) f) {
    for (var y = t.y.toInt(); y < (t.y + t.h).toInt(); y++) {
      for (var x = t.x.toInt(); x < (t.x + t.w).toInt(); x++) {
        px[y * pageTexels + x] = f(
          x,
          y,
          (x + 0.5 - t.x) / t.w,
          (y + 0.5 - t.y) / t.h,
        );
      }
    }
  }

  final fr = plan.frame;
  double wx(double u) => fr.x0 + u * (fr.x1 - fr.x0);
  double wy(double v) => fr.y0 + (1 - v) * (fr.y1 - fr.y0);
  double wz(double v) => -fr.w + v * 2 * fr.w;
  final painter = _BodyPainter(plan, body, accent, accent2, trim);

  fill(Atlas.top, (x, y, u, v) {
    final c = painter.top(wx(u), wz(v), x, y);
    return c;
  });
  fill(Atlas.sideR, (x, y, u, v) => painter.side(wx(u), wy(v), x, y, 1));
  fill(Atlas.sideL, (x, y, u, v) => painter.side(wx(1 - u), wy(v), x, y, -1));
  fill(Atlas.front, (x, y, u, v) => painter.end(wz(1 - u), wy(v), x, y));
  fill(Atlas.back, (x, y, u, v) => painter.end(wz(u), wy(v), x, y));

  // Tyres: the tread round the band (u round, v across).
  final tyre = _col(d, 'tyre'), rimC = _col(d, 'rim');
  // Every tread from its map (skid_kit; the older choices' maps are the
  // patterns they were first painted with: a line each texel round, a
  // step each texel across). Grooves cut deep and the blocks' leading
  // edges caught by the light, as on the Car Creator's tyres, so the
  // tread reads on the tyre (2026-12-21: at the old 0.62 groove shade
  // and plain blocks it could not be seen on the wheel).
  final map = treadOfVehicleTread(d.part('tread', 'street'));
  fill(Atlas.tread, (x, y, u, v) {
    final across = (v - 0.5).abs();
    final line = (u * 64).floor(), step = (v * TreadPattern.across).floor();
    final c = switch (map.at(line, step)) {
      TreadCell.groove => _shade(tyre, 0.4),
      TreadCell.sipe => _shade(tyre, 0.62),
      TreadCell.rubber =>
        map.at(line - 1, step) == TreadCell.rubber
            ? _mix(tyre, 0xFF6A6A70, 0.16)
            : _mix(tyre, 0xFF8A8A90, 0.3),
    };
    return across > 0.44 ? _shade(c, 0.85) : c;
  });

  // Rims: the wheel's side, a disc in the square (tyre round the edge).
  final rims = d.part('rims', 'star');
  fill(Atlas.rim, (x, y, u, v) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    final a = math.atan2(dy, dx);
    if (r > 0.66) {
      // The tyre's wall, with a lettered band.
      return r > 0.94 ? _shade(tyre, 0.8) : tyre;
    }
    if (r > 0.6) return _shade(rimC, 0.7);
    if (r < 0.12) return _shade(rimC, 1.15);
    if (r < 0.17) return inkBlack;
    final spoke = switch (rims) {
      'dish' => r < 0.5 || (r < 0.56 && (a * 8 / math.pi).round().isEven),
      'spoke5' => _spoke(a, 5, 0.32),
      'wire' => _spoke(a, 16, 0.25) || r > 0.52,
      'steelie' => !(r > 0.3 && r < 0.42 && _spoke(a + 0.3, 6, 0.45)),
      'turbine' => _spoke(a + r * 2.2, 10, 0.5),
      _ => _spoke(a, 5, 0.6) && r < 0.58 || r > 0.52,
    };
    if (!spoke) return _shade(inkBlack, 1.4);
    // A little shine on the upper left.
    final lit = -dx * 0.5 - dy * 0.5;
    return _shade(rimC, 1 + lit * 0.5);
  });

  // The hull: its side above the waterline, a boot stripe, and the
  // antifouling below (v down the hull from deck to keel).
  fill(Atlas.hull, (x, y, u, v) {
    if (v < 0.42) {
      return _dither(x, y, v * 0.6) ? _shade(accent2, 0.9) : accent2;
    }
    if (v < 0.5) return paperWhite;
    return _shade(0xFFB8532A, 0.9);
  });

  // The flag: a checker or the flag colour with a stripe.
  final flagC = _col(d, 'flag');
  fill(Atlas.flag, (x, y, u, v) {
    if (d.part('antenna') == 'flag') {
      return ((u * 6).floor() + (v * 4).floor()).isEven ? inkBlack : paperWhite;
    }
    return (v - 0.5).abs() < 0.12 ? paperWhite : flagC;
  });

  // Plain swatches.
  void swatch(Tex t, int c, {bool dither = false}) => fill(
    t,
    (x, y, u, v) => dither && _dither(x, y, 0.25) ? _shade(c, 0.92) : c,
  );
  swatch(Atlas.under, _shade(_col(d, 'frame'), 0.7));
  swatch(Atlas.tub, _shade(trim, 0.45));
  swatch(Atlas.frame, _col(d, 'frame'));
  swatch(Atlas.trim, trim);
  swatch(Atlas.seat, _col(d, 'seat'), dither: true);
  swatch(Atlas.glass, 0x70A8D8E8);
  swatch(Atlas.headLamp, 0xFFFFF6C8);
  swatch(Atlas.tailLamp, 0xFFFF3A2E);
  swatch(Atlas.black, inkBlack);
  swatch(Atlas.chrome, 0xFFD8DCE4);
  swatch(Atlas.rimColour, rimC);
  swatch(Atlas.accent, accent);
  swatch(Atlas.motor, _shade(accent2, 0.9));
  swatch(Atlas.tyre, tyre);
  swatch(Atlas.accent2, accent2);
  swatch(Atlas.body, body);

  if (scale == 1) return px;
  final n = pageTexels * scale;
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      out[y * n + x] = px[(y ~/ scale) * pageTexels + x ~/ scale];
    }
  }
  return out;
}

bool _spoke(double a, int n, double width) {
  final k = (a / (2 * math.pi) * n) % 1;
  return k < width / 2 || k > 1 - width / 2;
}

/// The body's paint at a point (world space).
class _BodyPainter {
  _BodyPainter(this.p, this.body, this.accent, this.accent2, this.trim)
    : stripes = p.design.part('stripes'),
      decal = p.design.part('decal'),
      number = p.design.part('number', '7');
  final PaintPlan p;
  final int body, accent, accent2, trim;
  final String stripes, decal, number;

  double get _len => p.frame.x1 - p.frame.x0;

  int top(double x, double z, int tx, int ty) {
    var c = body;
    final az = z.abs();
    final f = (p.frame.x1 - x) / _len; // 0 at the front
    switch (stripes) {
      case 'racing':
        if (az > 0.05 && az < 0.13) c = accent;
        if (az > 0.13 && az < 0.15) c = accent2;
      case 'flames':
        final reach = 0.42 - f * 0.9 + 0.05 * math.sin(z * 40);
        if (f < 0.42 && az < p.halfW * reach * 1.6) {
          c = az < p.halfW * reach * 0.8 ? accent2 : accent;
        }
      case 'checker':
        if (az < 0.16) {
          c = (((x / 0.05).floor() + (z / 0.05).floor()).isEven)
              ? inkBlack
              : paperWhite;
        }
      case 'retro':
        if (az > 0.02 && az < 0.05) c = accent;
        if (az > 0.07 && az < 0.1) c = accent2;
        if (az > 0.12 && az < 0.15) c = trim;
    }
    final dc = _decal((z) / 0.13, -(x - p.hoodX) / 0.13);
    if (dc != null) c = dc;
    // A worn sheen: a light dither down the middle.
    if (az < 0.04 && _dither(tx, ty, 0.12)) c = _shade(c, 1.06);
    return c;
  }

  int side(double x, double y, int tx, int ty, int s) {
    var c = body;
    final h = y - p.baseY;
    final f = (p.frame.x1 - x) / _len;
    switch (stripes) {
      case 'side':
        if (h > 0.07 && h < 0.11) c = accent;
        if (h > 0.12 && h < 0.135) c = accent2;
      case 'flames':
        final tongue =
            0.16 * (1 - f * 1.7) + 0.03 * math.sin(h * 70 + x * 9) * (1 - f);
        if (f < 0.6 && h > 0.02 && h < 0.02 + tongue * 1.4) {
          c = h < 0.02 + tongue * 0.7 ? accent2 : accent;
        }
      case 'checker':
        if (h > 0.06 && h < 0.14) {
          c = (((x / 0.04).floor() + (h / 0.04).floor()).isEven)
              ? inkBlack
              : paperWhite;
        }
      case 'retro':
        // Three '80s stripes rising towards the back.
        final k = h - (1 - f) * 0.05;
        if (k > 0.06 && k < 0.08) c = accent;
        if (k > 0.09 && k < 0.11) c = accent2;
        if (k > 0.12 && k < 0.14) c = trim;
      case 'twoTone':
        if (h < 0.1) c = accent;
        if (h >= 0.1 && h < 0.115) c = trim;
      case 'wood':
        if (h > 0.04 && y < p.beltY - 0.03) {
          final grain = math.sin(h * 140 + math.sin(x * 7) * 3) * 0.5 + 0.5;
          c = _mix(accent, _shade(accent, 0.75), grain > 0.7 ? 1 : 0);
          if ((h - 0.04).abs() < 0.012 ||
              (y - (p.beltY - 0.03)).abs() < 0.012) {
            c = paperWhite;
          }
        }
    }
    final dc = _decal(s * (x - p.doorX) / 0.11, -(y - p.doorY) / 0.11);
    if (dc != null) c = dc;
    // Grime low down, dithered.
    if (h < 0.04 && _dither(tx, ty, (0.04 - h) / 0.04 * 0.6)) {
      c = _shade(c, 0.82);
    }
    return c;
  }

  int end(double z, double y, int tx, int ty) {
    var c = body;
    final az = z.abs();
    final h = y - p.baseY;
    switch (stripes) {
      case 'racing':
        if (az > 0.05 && az < 0.13) c = accent;
      case 'twoTone':
        if (h < 0.1) c = accent;
      case 'side':
        if (h > 0.07 && h < 0.11) c = accent;
    }
    if (h < 0.03 && _dither(tx, ty, 0.5)) c = _shade(c, 0.85);
    return c;
  }

  /// The decal's colour at (u, v) (-1..1 across its box; up is -v), or
  /// null outside it.
  int? _decal(double u, double v) {
    if (u.abs() > 1 || v.abs() > 1) return null;
    final r = math.sqrt(u * u + v * v);
    switch (decal) {
      case 'number':
        if (r > 0.98) return null;
        if (r > 0.86) return accent;
        final w = _textW(number);
        final col = (u * 0.95 + 1) / 2 * (w + 2) - 1;
        final row = (v * 0.95 + 1) / 2 * 9 - 2;
        return _textInk(number, col, row) ? inkBlack : paperWhite;
      case 'star':
        if (_inStar(u, v, 1, 0.45)) return accent2;
        if (_inStar(u, v, 1.18, 0.45)) return inkBlack;
        return null;
      case 'bolt':
        final bolt = [
          (0.2, -1.0), (-0.55, 0.1), (-0.05, 0.1), //
          (-0.3, 1.0), (0.6, -0.2), (0.1, -0.2), (0.45, -1.0),
        ];
        if (_inPoly(u, v, bolt)) return accent2;
        return null;
      case 'heart':
        final hv = -v + 0.25;
        final q = u * u + hv * hv - 0.7;
        if (q * q * q - u * u * hv * hv * hv <= 0) return 0xFFFF3EA5;
        return null;
      case 'smile':
        if (r > 0.95) return null;
        if (r > 0.85) return inkBlack;
        final eye =
            ((u - 0.32).abs() < 0.11 || (u + 0.32).abs() < 0.11) &&
            v > -0.45 &&
            v < -0.12;
        final mouth = r > 0.45 && r < 0.6 && v > 0.15;
        return eye || mouth ? inkBlack : 0xFFF2E26B;
      case 'wing':
        // Two swept wings round a dot.
        if (r < 0.18) return accent2;
        final au = u.abs();
        if (au > 0.2 && v > -0.35 + (au - 0.2) * -0.5 && v < 0.05) {
          final feather = ((au * 9).floor()).isEven;
          return feather ? paperWhite : _shade(paperWhite, 0.85);
        }
        return null;
    }
    return null;
  }
}

bool _inPoly(double x, double y, List<(double, double)> p) {
  var inside = false;
  for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
    final (xi, yi) = p[i];
    final (xj, yj) = p[j];
    if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

bool _inStar(double x, double y, double r, double inner) => _inPoly(x, y, [
  for (var i = 0; i < 10; i++)
    (
      math.sin(i * math.pi / 5) * (i.isEven ? r : r * inner) * 0.95,
      -math.cos(i * math.pi / 5) * (i.isEven ? r : r * inner) * 0.95,
    ),
]);

/// Our chunky digits, five wide and seven high.
const _digits = <String, String>{
  '0': '01110100011001110101110011000101110',
  '1': '00100011000010000100001000010001110',
  '2': '01110100010000100010001000100011111',
  '3': '11110000010000101110000010000111110',
  '4': '00010001100101010010111110001000010',
  '5': '11111100001111000001000011000101110',
  '6': '00110010001000011110100011000101110',
  '7': '11111000010001000100010000100001000',
  '8': '01110100011000101110100011000101110',
  '9': '01110100011000101111000010001001100',
};

int _textW(String t) => t.isEmpty ? 0 : t.length * 6 - 1;

bool _textInk(String t, double col, double row) {
  if (row < 0 || row >= 7 || col < 0) return false;
  final c = col.floor(), i = c ~/ 6, k = c % 6;
  if (i >= t.length || k > 4) return false;
  final g = _digits[t[i]];
  return g != null && g.codeUnitAt(row.floor() * 5 + k) == 0x31;
}
