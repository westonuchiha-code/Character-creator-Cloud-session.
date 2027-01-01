/// The fairy's picture page: her skin (character_kit's own painting of
/// the woman, recoloured, with her clothes, scars, bark or coal painted
/// over it where each texel is on her), her wings, hair, skirt, horns
/// and roots; and what of it glows. Grain comes from the owner's photo
/// tiles.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, TexRect, clothAt, mixColor, weaponTileData;
import 'package:character_kit/realistic.dart' show PAtlas, PRect;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show naturePhotoTile;

import 'rig.dart';

/// How many texels a side the page has at its finest.
const fairyPageTexels = 1024;

/// Where everything is on the page.
abstract final class FairyTex {
  static const body = TexRect(0, 0, 512, 512);
  static const wing = TexRect(512, 0, 512, 512);
  static const hindWing = TexRect(0, 512, 512, 512);
  static const hair = TexRect(512, 512, 256, 256);
  static const skirt = TexRect(768, 512, 256, 256);
  static const horn = TexRect(512, 768, 64, 128);
  static const claw = TexRect(576, 768, 64, 64);
  static const ear = TexRect(640, 768, 64, 64);
  static const root = TexRect(704, 768, 64, 128);
  static const twig = TexRect(768, 768, 64, 128);
  static const leaf = TexRect(832, 768, 64, 64);
  static const tail = TexRect(896, 768, 64, 128);
  static const tuft = TexRect(960, 768, 64, 64);
  static const knob = TexRect(576, 832, 64, 64);
}

/// The square of the wing's own plane each wing picture is of (her
/// metres, from its root: out, up): left, foot, side.
const fairyWingBox = (-0.05, -0.2, 1.08), fairyHindBox = (-0.05, -0.86, 0.94);

double _soft(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _hash(int x, int y, int seed) {
  var h = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 65535;
}

/// Smooth noise, 0-1.
double _noise(double x, double y, int seed) {
  final i = x.floor(), j = y.floor();
  final fx = _soft(0, 1, x - i), fy = _soft(0, 1, y - j);
  double l(double a, double b, double t) => a + (b - a) * t;
  return l(
    l(_hash(i, j, seed), _hash(i + 1, j, seed), fx),
    l(_hash(i, j + 1, seed), _hash(i + 1, j + 1, seed), fx),
    fy,
  );
}

double _noise3(Vector3 p, double k, int seed) {
  final z = p.z * k + 50, i = z.floor(), t = _soft(0, 1, z - i);
  final a = _noise(p.x * k + 50, p.y * k + 50, seed + i * 7);
  final b = _noise(p.x * k + 50, p.y * k + 50, seed + i * 7 + 7);
  return a + (b - a) * t;
}

/// How near a crack a place is (0: on it), in cells [k] to the metre.
double _crack(double x, double y, int seed) {
  final i = x.floor(), j = y.floor();
  var a = 9.0, b = 9.0;
  for (var dj = -1; dj <= 1; dj++) {
    for (var di = -1; di <= 1; di++) {
      final cx = i + di + 0.15 + 0.7 * _hash(i + di, j + dj, seed);
      final cy = j + dj + 0.15 + 0.7 * _hash(i + di, j + dj, seed + 9);
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      if (d < a) {
        b = a;
        a = d;
      } else if (d < b) {
        b = d;
      }
    }
  }
  return b - a;
}

final _greys = <String, (int, int, Uint8List)>{};

/// The grain (-1 to 1) of a photo tile at ([x], [y]) texels.
double _grain(String id, double x, double y) {
  final (w, h, g) = _greys[id] ??= () {
    if (naturePhotoTile(id) case (final n, final g)?) return (n, n, g);
    final (w, h, d) = weaponTileData[id]!;
    return (w, h, base64Decode(d));
  }();
  final i = x.floor() % w, j = y.floor() % h;
  return ((g[j * w + i] - 128) / 128).clamp(-1.0, 1.0);
}

const _black = 0xFF000000, _white = 0xFFFFFFFF;

/// [c] lighter (over 0) or darker.
int _lift(int c, double k) => k < 0
    ? mixColor(c, _black, (-k).clamp(0.0, 1.0))
    : mixColor(c, _white, k.clamp(0.0, 1.0));

class FairyPaint {
  FairyPaint(this.spec, FacetLook look)
    : size = look == FacetLook.ps1 || look == FacetLook.r360 ? 512 : 1024 {
    _k = size / fairyPageTexels;
    page = Uint32List(size * size);
    _glow = Uint32List(size * size);
    _skin();
    _wing(FairyTex.wing, false);
    _wing(FairyTex.hindWing, true);
    if (spec.hasHair) _hair();
    _skirt();
    _bits();
  }

  final FairySpec spec;
  final int size;
  late final double _k;
  late final Uint32List page, _glow;
  var _glows = false;
  Uint32List? get glowMap => _glows ? _glow : null;

  int _c(String channel) => spec.colors[channel]!;

  /// Paints [r]: [f] gives the colour at (across, down) 0-1 and the
  /// page's own texel (at the finest).
  void _fill(TexRect r, int? Function(double u, double v) f) {
    final x0 = (r.x * _k).round(), y0 = (r.y * _k).round();
    final w = (r.w * _k).round(), h = (r.h * _k).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final c = f((i + 0.5) / w, (j + 0.5) / h);
        if (c != null) page[(y0 + j) * size + x0 + i] = c;
      }
    }
  }

  void _shine(int at, int colour, double k) {
    if (k <= 0.02) return;
    _glows = true;
    _glow[at] = mixColor(
      _glow[at] == 0 ? _black : _glow[at],
      colour,
      k.clamp(0.0, 1.0),
    );
  }

  // ---------------------------------------------------------------- skin

  /// Where on her each texel of the skin's picture is (null: nowhere),
  /// and which way it faces: her left side, where both share it.
  (Float32List, Float32List, Uint8List) _places(int n) {
    final m = spec.figure.full;
    final pos = Float32List(n * n * 3), nor = Float32List(n * n * 3);
    final has = Uint8List(n * n);
    bool right(int t) =>
        m.pos[m.idx[t] * 3] +
            m.pos[m.idx[t + 1] * 3] +
            m.pos[m.idx[t + 2] * 3] <
        0;
    for (final first in const [true, false]) {
      for (var t = 0; t < m.idx.length; t += 3) {
        if (right(t) != first) continue;
        final i = m.idx[t], j = m.idx[t + 1], k = m.idx[t + 2];
        final ax = m.uv[i * 2] * n, ay = m.uv[i * 2 + 1] * n;
        final bx = m.uv[j * 2] * n, by = m.uv[j * 2 + 1] * n;
        final cx = m.uv[k * 2] * n, cy = m.uv[k * 2 + 1] * n;
        final d = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
        if (d.abs() < 1e-9) continue;
        final x0 = [ax, bx, cx].reduce(math.min).floor() - 1;
        final x1 = [ax, bx, cx].reduce(math.max).ceil() + 1;
        final y0 = [ay, by, cy].reduce(math.min).floor() - 1;
        final y1 = [ay, by, cy].reduce(math.max).ceil() + 1;
        // (A little over the edge, for the seams.)
        final over = 1.2 / math.sqrt(d.abs());
        for (var y = math.max(0, y0); y < math.min(n, y1); y++) {
          for (var x = math.max(0, x0); x < math.min(n, x1); x++) {
            final px = x + 0.5 - ax, py = y + 0.5 - ay;
            final u = (px * (cy - ay) - (cx - ax) * py) / d;
            final v = ((bx - ax) * py - px * (by - ay)) / d;
            final inside = u >= 0 && v >= 0 && u + v <= 1;
            if (u < -over || v < -over || u + v > 1 + over) continue;
            final o = y * n + x;
            if (!inside && has[o] == 2) continue;
            has[o] = inside ? 2 : 1;
            for (var q = 0; q < 3; q++) {
              pos[o * 3 + q] =
                  m.pos[i * 3 + q] * (1 - u - v) +
                  m.pos[j * 3 + q] * u +
                  m.pos[k * 3 + q] * v;
              nor[o * 3 + q] =
                  m.nor[i * 3 + q] * (1 - u - v) +
                  m.nor[j * 3 + q] * u +
                  m.nor[k * 3 + q] * v;
            }
          }
        }
      }
    }
    return (pos, nor, has);
  }

  /// How high her clothes come, round her by the angle [a] (0 in front).
  double _neckline(double a) {
    final sh = spec.figure.bind['upperArmL']!.y;
    final front = _soft(1.0, 0.2, a.abs());
    return switch (spec.clothes) {
      // (Heart-shaped in front, its points over the chest.)
      'petal' => sh - 0.052 + 0.026 * front * math.pow(math.sin(a * 5), 2),
      'corset' => sh - 0.052 + 0.016 * front * math.sin(a * 4).abs(),
      'bark' => sh - 0.012 + 0.03 * (_noise(a * 9 + 40, 3, 5) - 0.5),
      _ => sh + 0.075,
    };
  }

  void _skin() {
    final n = (512 * _k).round();
    final f = spec.figure;
    final px = f.skin(n);
    final (pos, nor, has) = _places(n);
    // Her own tone, from the leg.
    final ref = [0.0, 0.0, 0.0];
    var count = 0;
    for (var y = 0.62; y < 0.85; y += 0.01) {
      for (var x = 0.05; x < 0.26; x += 0.01) {
        final p = ((y * n).floor() * n + (x * n).floor()) * 4;
        for (var c = 0; c < 3; c++) {
          ref[c] += px[p + c];
        }
        count++;
      }
    }
    for (var c = 0; c < 3; c++) {
      ref[c] *= 1.12 / count;
    }
    final skin = _c('skin');
    int tinted(int p) {
      int ch(int c, int shift) {
        final k = px[p + c] / ref[c];
        final to = (skin >> shift) & 255;
        return (k <= 1 ? to * k : to + (255 - to) * (1 - 1 / k)).round().clamp(
          0,
          255,
        );
      }

      return _black | ch(0, 16) << 16 | ch(1, 8) << 8 | ch(2, 0);
    }

    bool within(PRect r, double x, double y) =>
        x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
    final hairless = !spec.hasHair;
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        final o = j * n + i, to = j * size + i;
        final x = (i + 0.5) / n * 512, y = (j + 0.5) / n * 512;
        final trunk = within(PAtlas.trunk, x, y);
        final cap = within(PAtlas.cap, x, y);
        final head = within(PAtlas.head, x, y);
        final leg = within(PAtlas.leg, x, y);
        final foot = within(PAtlas.shoe, x, y) || within(PAtlas.heel, x, y);
        final arm = within(PAtlas.arm, x, y);
        final p = Vector3(pos[o * 3], pos[o * 3 + 1], pos[o * 3 + 2]);
        final nn = Vector3(nor[o * 3], nor[o * 3 + 1], nor[o * 3 + 2]);
        final on = has[o] > 0;
        var c = tinted(o * 4);
        // (The leotard at her clothes' edge, and the stubble of a bare
        // head: light and dark alone.)
        final r = px[o * 4], g = px[o * 4 + 1];
        final blue = px[o * 4 + 2];
        final light = (r + g + blue) / (ref[0] + ref[1] + ref[2]) - 1;
        if (!on && !head) c = skin;
        if (trunk) c = _lift(skin, (light * 0.6).clamp(-0.3, 0.15));
        if (hairless && (cap || head && on)) {
          final b = f.bind['head']!.y;
          final crown = cap
              ? 1.0
              : math.max(
                  _soft(0.42, 0.2, nn.z),
                  math.max(0.45, _soft(0.56, 0.68, (p.y - b) / (f.top - b))),
                );
          c = mixColor(c, _lift(skin, (light * 0.8).clamp(-0.5, 0.1)), crown);
        }
        if (cap && !hairless) {
          c = _lift(_c('hair'), ((r + g + blue) / 3 - 90) / 255 - 0.15);
        }
        var glow = 0.0;
        if (on) {
          (c, glow) = _hide(c, p, nn, head: head || cap, limb: arm || leg);
          if (spec.legs == 'stockings' && (leg || foot)) {
            c = _stocking(c, p);
          }
          if (head) c = _face(c, p, nn);
          if (trunk || (leg && p.y > f.bind['upperLegL']!.y - 0.115)) {
            final a = math.atan2(p.x, p.z + 0.01);
            final top = _neckline(a);
            if (p.y < top) {
              final (cc, gg) = _dress(p, a, top);
              c = cc;
              glow = gg;
            } else {
              c = _lift(c, -0.35 * _soft(top + 0.012, top, p.y));
            }
          }
          if (spec.clothes == 'corset' && within(PAtlas.neck, x, y)) {
            final up = f.bind['neck']!.y + 0.03;
            final d = (p.y - up).abs();
            if (d < 0.011) {
              c = _lift(_c('cloth'), d > 0.008 ? 0.25 : -0.1);
            }
          }
        }
        page[to] = c;
        if (glow > 0) _shine(to, _c('trim'), glow);
      }
    }
    _eyes(n);
  }

  /// What her skin is like at [p], and how much it glows there.
  (int, double) _hide(
    int c,
    Vector3 p,
    Vector3 n, {
    required bool head,
    required bool limb,
  }) {
    final face = head && n.z > 0.3 ? 0.45 : 1.0;
    switch (spec.skin) {
      case 'rotted':
        final a = _noise3(p, 16, 3), b = _noise3(p, 45, 11);
        // Bruises, and patches gone raw.
        var out = mixColor(c, 0xFF3E3A44, 0.55 * _soft(0.55, 0.8, a) * face);
        out = mixColor(out, 0xFFB8B080, 0.35 * _soft(0.45, 0.2, a));
        final raw = _soft(0.7, 0.76, a * 0.55 + b * 0.45);
        out = mixColor(out, 0xFF6A2422, 0.85 * raw * (face < 1 ? 0 : 1));
        // Veins.
        final v = (_noise3(p, 30, 23) - 0.5).abs();
        out = mixColor(out, 0xFF2E4038, 0.4 * _soft(0.035, 0.0, v) * face);
        if (limb) out = _stitch(out, p);
        return (out, 0);
      case 'coal':
        final g = _grain('stone', (p.x + p.z) * 420, p.y * 420);
        final x = (p.x.abs() + p.z * 0.8) * 15, y = p.y * 11;
        final d = _crack(x, y, 4);
        final hot =
            _soft(0.09, 0.0, d) * _soft(0.5, 0.75, _noise3(p, 6, 31)) * face;
        final out = _lift(
          mixColor(c, _c('skin'), 0.25),
          g * 0.22 - 0.25 * _soft(0.1, 0.02, d) * face,
        );
        return (mixColor(out, _c('trim'), hot), hot > 0.25 ? hot : 0);
      case 'root':
        // Strands wound round each other, up her body and out her arms.
        final a = math.atan2(p.x.abs() - (limb ? 0.09 : 0), p.z);
        final along = limb && p.x.abs() > 0.2 ? p.x.abs() * 1.3 : p.y;
        final twist = a * 2.6 + along * 9 + 1.6 * _noise3(p, 9, 2);
        final s = (twist - twist.floorToDouble() - 0.5).abs() * 2;
        final g = _grain('bark', twist * 14, along * 260);
        var out = _lift(
          mixColor(c, _c('skin'), 0.3),
          (g * 0.42 - 0.42 * _soft(0.7, 1.0, s) + 0.08) * (face < 1 ? 0.5 : 1),
        );
        // Moss where rain would lie, and in patches.
        final m =
            _soft(0.52, 0.72, _noise3(p, 14, 8) + 0.3 * math.max(0, n.y)) *
            (face < 1 ? 0.35 : 0.9);
        final l = _grain('leaf', (p.x + p.z) * 500, p.y * 500);
        out = mixColor(out, _lift(_c('trim'), l * 0.4 - 0.12), m);
        return (out, 0);
      default:
        // (A little blush of the wings' colour on her knees and elbows.)
        return (c, 0);
    }
  }

  // Thick thread round each wrist and one thigh.
  int _stitch(int c, Vector3 p) {
    final b = spec.figure.bind;
    final hand = b['handL']!, elbow = b['lowerArmL']!;
    final d = (hand - elbow).normalized();
    final q = p - hand;
    final arm = p.x > 0.2;
    final s = arm ? q.dot(d) + 0.02 : p.y - b['lowerLegL']!.y - 0.17;
    if (s.abs() > 0.016) return c;
    final round = arm
        ? math.atan2(q.z, q.y) * 5
        : math.atan2(p.x - 0.09, p.z) * 9;
    final cut = s.abs() < 0.003;
    final thread = (round - round.floorToDouble() - 0.5).abs() < 0.17;
    return cut || thread ? mixColor(c, 0xFF1A1416, 0.9) : c;
  }

  int _stocking(int c, Vector3 p) {
    final b = spec.figure.bind;
    final top = b['upperLegL']!.y - 0.2;
    if (p.y > top) return _lift(c, -0.3 * _soft(top + 0.012, top, p.y));
    final band = p.y > top - 0.03;
    final hole = _noise3(p, 17, 44) + 0.25 * _noise3(p, 60, 45);
    if (!band && hole > 0.86) {
      return _lift(c, -0.35 * _soft(0.92, 0.86, hole));
    }
    final stripe = ((p.y * 17) % 1) < 0.5;
    final a = math.atan2(p.x - 0.09, p.z);
    final g = clothAt('rib_navy', (a * 60).floor(), (p.y * 700).floor()) ?? 0;
    final of = band || stripe
        ? _lift(_c('cloth'), 0.05)
        : mixColor(_c('trim'), _c('cloth'), 0.12);
    return _lift(of, g * 0.3 - 0.12 + (hole > 0.8 && !band ? -0.25 : 0));
  }

  int _face(int c, Vector3 p, Vector3 n) {
    if (n.z < 0.15 || spec.face != 'hollow') return c;
    // Sunk cheeks and eyes.
    final b = spec.figure.bind['head']!, top = spec.figure.top;
    final up = (p.y - b.y) / (top - b.y), side = p.x.abs();
    final cheek = _soft(
      0.022,
      0.0,
      (up - 0.27).abs() / 5 + (side - 0.044).abs(),
    );
    return mixColor(c, 0xFF2A2630, 0.5 * cheek);
  }

  void _eyes(int n) {
    final kind = spec.eyes;
    final eye = _c('eyes');
    for (final (u, v, r0) in spec.figure.eyes()) {
      final x = u * n, y = v * n, r = r0 * n;
      final reach = (r * 5).ceil();
      for (var j = -reach; j <= reach; j++) {
        for (var i = -reach; i <= reach; i++) {
          final px = x.floor() + i, py = y.floor() + j;
          if (px < 0 || py < 0 || px >= n || py >= n) continue;
          final dx = (px + 0.5 - x) / r, dy = (py + 0.5 - y) / r;
          final d = math.sqrt(dx * dx + dy * dy);
          // The opening between the lids, an almond.
          final lid = (dx.abs() / 2.05) * (dx.abs() / 2.05) + (dy.abs() / 0.82);
          final at = py * size + px;
          final old = page[at];
          final open = _soft(1.08, 0.86, lid);
          switch (kind) {
            case 'burning':
              final soot = _soft(4.2, 1.2, d);
              var c = mixColor(old, 0xFF100808, 0.62 * soot);
              final fire = mixColor(eye, 0xFFFFF4C8, _soft(1.3, 0.1, d) * 0.9);
              c = mixColor(c, eye, 0.35 * _soft(2.9, 1.0, d));
              c = mixColor(c, fire, open);
              page[at] = c;
              _shine(at, fire, open);
            case 'milky':
              var c = mixColor(old, 0xFF2A2028, 0.6 * _soft(3.8, 1.4, d));
              final ball = mixColor(
                0xFFD0CEC0,
                eye,
                0.55 * _soft(1.05, 0.7, d),
              );
              c = mixColor(c, _lift(ball, -0.35 * _soft(0.6, 1.1, lid)), open);
              page[at] = mixColor(c, 0xFF90907C, 0.5 * _soft(0.4, 0.2, d));
            case 'black':
              final hole = _soft(3.1, 1.6, math.sqrt(dx * dx * 0.7 + dy * dy));
              page[at] = mixColor(old, 0xFF060406, hole);
              if (d < 0.32) {
                page[at] = eye;
                _shine(at, eye, 1);
              }
            default:
              if (open <= 0) continue;
              final iris = _soft(1.0, 0.8, d);
              var c = mixColor(
                old,
                _lift(eye, d < 0.75 ? 0.12 : -0.3),
                iris * 0.8,
              );
              c = mixColor(c, 0xFF08060A, _soft(0.45, 0.3, d));
              final gx = dx + 0.3, gy = dy - 0.32;
              c = mixColor(
                c,
                _white,
                0.85 * _soft(0.3, 0.12, math.sqrt(gx * gx + gy * gy)),
              );
              page[at] = mixColor(old, c, open);
          }
        }
      }
    }
  }

  // ------------------------------------------------------------- clothes

  /// Her clothes at [p] on her trunk, [a] round it, under their edge at
  /// [top]; and how much of it glows.
  (int, double) _dress(Vector3 p, double a, double top) {
    final cloth = _c('cloth'), trim = _c('trim');
    final waist = spec.figure.bind['spine']!.y;
    // Light from above, darker in at the waist.
    final form = -0.16 * _soft(0.1, 0.0, (p.y - waist).abs());
    final edge = top - p.y;
    switch (spec.clothes) {
      case 'corset':
        final w =
            clothAt('taffeta_smooth', (a * 160).floor(), (p.y * 900).floor()) ??
            0;
        final bone = ((a * 3.2 + 0.5) % 1 - 0.5).abs();
        var c = _lift(
          cloth,
          w * 0.35 + form + 0.13 * _soft(0.12, 0.02, bone) - 0.08,
        );
        // Laced up in front over a paler panel.
        final x = p.x.abs();
        if (p.z > 0 && x < 0.026 && p.y > waist - 0.09) {
          c = _lift(trim, w * 0.3 - 0.35);
          final q = p.y * 26;
          final t = q - q.floorToDouble();
          final cross = ((p.x / 0.026 + 1) / 2 - t).abs();
          final other = ((1 - p.x / 0.026) / 2 - t).abs();
          if (math.min(cross, other) < 0.1) c = 0xFF1C1618;
          if (x > 0.022) c = _lift(cloth, -0.4);
        }
        if (edge < 0.016) {
          final lace = ((a * 11) % 1 - 0.5).abs() * 0.012;
          c = _lift(trim, edge < 0.006 + lace ? 0.1 : -0.25);
        }
        return (c, 0);
      case 'bark':
        // Long plates of bark, moss in the gaps.
        final u = a * 2.4 + 0.5 * _noise(p.y * 14, 2, 6);
        final col = u.floorToDouble();
        final v = p.y * 7 + 0.7 * _hash(col.toInt() + 20, 3, 9);
        final gap = math.min(
          0.5 - (u - col - 0.5).abs(),
          (0.5 - (v - v.floorToDouble() - 0.5).abs()) * 1.2,
        );
        final g = _grain('bark', a * 46, p.y * 300);
        var c = _lift(
          cloth,
          g * 0.55 +
              form +
              0.1 * (_hash(col.toInt() + 20, v.floor(), 3) - 0.5) +
              0.12 * _soft(0.2, 0.08, gap) -
              0.05,
        );
        final l = _grain('leaf', a * 60, p.y * 420);
        c = mixColor(c, _lift(trim, l * 0.45 - 0.25), _soft(0.1, 0.03, gap));
        if (edge < 0.02 + 0.02 * _noise(a * 14 + 30, 1, 8)) {
          c = _lift(trim, l * 0.5 - 0.05);
        }
        return (c, 0);
      case 'shell':
        // Bands of plate like a beetle's, hot between.
        final q = (top - p.y) * 15 + 0.35 * math.cos(a * 2);
        final v = q - q.floorToDouble();
        final keel = (a.abs() < 1.57 ? a.abs() : math.pi - a.abs());
        final g = _grain('plate', a * 70, p.y * 380);
        var c = _lift(
          mixColor(cloth, 0xFF6A6470, 0.35 * _soft(0.55, 0.12, v)),
          g * 0.25 + form * 0.6 - 0.45 * _soft(0.72, 1.0, v),
        );
        if (keel < 0.05) c = _lift(c, 0.12);
        final seam = _soft(0.93, 0.98, v) + _soft(0.035, 0.0, v);
        final hot = seam.clamp(0.0, 1.0) * _soft(0.35, 0.6, _noise3(p, 9, 17));
        c = mixColor(c, trim, hot * 0.95);
        return (c, hot > 0.3 ? hot : 0);
      default:
        // Petals laid over each other, points up, a leaf-green under.
        final row = ((top - p.y) * 13).floorToDouble();
        final v = (top - p.y) * 13 - row;
        final u = a * 2.2 + (row % 2) * 0.5;
        final s = (u - u.floorToDouble() - 0.5) * 2;
        final petal = v - 0.35 * s * s;
        final vein = _soft(0.09, 0.0, (s.abs() - 0.0).abs()) * 0.1;
        final l = _grain('leaf', a * 34, p.y * 260);
        var c = _lift(
          mixColor(cloth, trim, 0.25 * _soft(3, 0, row)),
          l * 0.12 + form + vein + 0.1 * (0.5 - petal),
        );
        if (petal < 0.06) c = _lift(c, -0.3);
        if (edge < 0.012) c = _lift(trim, 0.05 - (edge > 0.009 ? 0.35 : 0));
        return (c, 0);
    }
  }

  void _skirt() {
    final cloth = _c('cloth'), trim = _c('trim');
    _fillAt(FairyTex.skirt, (u, v, at) {
      switch (spec.clothes) {
        case 'corset':
          // Two torn layers.
          final n = _noise(u * 26, 1, 3), m = _noise(u * 60, 4, 5);
          final strip = _noise(u * 11 + 5, 9, 2);
          final hem = 0.56 + 0.42 * strip - 0.2 * n * m;
          final under = 0.72 + 0.28 * _noise(u * 17 + 9, 2, 8) - 0.1 * m;
          final top = v < hem;
          if (!top && v > under) return 0;
          final hole = _noise(u * 15, v * 11, 14);
          if (hole > 0.83 && v > 0.3) return 0;
          final g =
              clothAt(
                top ? 'denim_black' : 'mesh_white',
                (u * 256).floor(),
                (v * 256).floor(),
              ) ??
              0;
          final fold = math.sin(u * math.pi * 26 + 2 * n) * 0.12;
          final near = top ? hem - v : under - v;
          return _lift(
            top ? trim : mixColor(cloth, trim, 0.2),
            g * 0.35 +
                fold -
                0.12 -
                (near < 0.02 || hole > 0.79 && v > 0.3 ? 0.35 : 0) -
                0.2 * _soft(0.08, 0, v) -
                0.3 * _soft(0.55, 0.95, v) * _noise(u * 9, v * 6, 4),
          );
        case 'bark':
          // Rows of leaves, the last ones' points hanging.
          int? hit;
          for (var row = 0; row < 4; row++) {
            final v0 = row * 0.2 - 0.03, l = 0.4;
            final w = u * 11 + (row % 2) * 0.5;
            final i = w.floor() % 11;
            final long = l * (0.8 + 0.28 * _hash(i, row, 6));
            final t = (v - v0) / long;
            if (t < 0 || t > 1) continue;
            final s = (w - w.floorToDouble() - 0.5) * 2;
            final wide =
                1.04 * math.sqrt(math.sin(math.pi * (0.22 + 0.78 * t)));
            if (s.abs() > wide) continue;
            final k = _hash(i, row, 12);
            final of = k > 0.72
                ? mixColor(trim, 0xFFB07828, 0.65)
                : k > 0.45
                ? mixColor(trim, cloth, 0.3)
                : trim;
            final g = _grain('leaf', u * 300, v * 260);
            final rib = s.abs() < 0.07 ? 0.22 : 0.0;
            final side = ((t * 7 + s.abs() * 1.6) % 1) < 0.18 ? 0.08 : 0.0;
            hit = _lift(
              of,
              g * 0.3 +
                  rib +
                  side -
                  0.4 * _soft(wide - 0.22, wide, s.abs()) -
                  0.18 * _soft(0.5, 0, t),
            );
          }
          return hit ?? 0;
        case 'shell':
          // Burnt strips, still glowing at their ends.
          final w = u * 13, i = w.floor();
          final s = (w - i - 0.5).abs() * 2;
          final hem =
              0.45 +
              0.52 * _hash(i, 2, 4) -
              0.1 * _noise(u * 90, 3, 3) -
              0.16 * s * s;
          final gap = v > 0.18 && s > 0.9 - 0.25 * v;
          if (v > hem || gap) return 0;
          if (v > 0.35 && _noise(u * 34, v * 20, 9) > 0.86) return 0;
          final g = _grain('leather', u * 200, v * 200);
          final burn = _soft(0.05, 0.0, hem - v);
          if (burn > 0.2) _shine(at, trim, burn);
          return mixColor(
            _lift(cloth, g * 0.35 + 0.1 - 0.2 * s - 0.2 * v),
            trim,
            burn,
          );
        default:
          // Big petals, a second row showing between them.
          int? petal(double shift, double long, int n, double dark) {
            final w = u * n + shift;
            final i = w.floor() % n;
            final s = (w - w.floorToDouble() - 0.5) * 2;
            final hem =
                long * (0.94 + 0.06 * _hash(i, n, 3)) -
                0.3 * math.pow(s.abs(), 2.4);
            if (v > hem) return null;
            final g = _grain('leaf', u * 160, v * 90);
            final vein = ((s * 6 * (1.2 - 0.3 * v)) % 1) < 0.13 ? 0.07 : 0.0;
            final base = mixColor(cloth, trim, _soft(0.02, 0.42, v));
            return _lift(
              mixColor(base, _white, 0.3 * _soft(0.55, 1.0, v / hem)),
              g * 0.08 -
                  vein -
                  dark -
                  0.3 * _soft(0.75, 1.0, s.abs()) -
                  (hem - v < 0.014 ? 0.18 : 0),
            );
          }
          return petal(0, 0.9, 8, 0) ?? petal(0.5, 1.0, 8, 0.2) ?? 0;
      }
    });
  }

  void _fillAt(TexRect r, int? Function(double u, double v, int at) f) {
    final x0 = (r.x * _k).round(), y0 = (r.y * _k).round();
    final w = (r.w * _k).round(), h = (r.h * _k).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final at = (y0 + j) * size + x0 + i;
        final c = f((i + 0.5) / w, (j + 0.5) / h, at);
        if (c != null) page[at] = c;
      }
    }
  }

  // --------------------------------------------------------------- wings

  void _wing(TexRect r, bool hind) {
    final (x0, y0, side) = hind ? fairyHindBox : fairyWingBox;
    _fill(r, (u, v) {
      final x = x0 + u * side, y = y0 + (1 - v) * side;
      return fairyWingTexel(spec, x, y, hind: hind);
    });
  }

  void _hair() {
    final n = (256 * _k).round();
    final px = spec.figure.hairPicture(n)!;
    final hair = _c('hair');
    final ragged = spec.hair == 'ragged';
    _fill(FairyTex.hair, (u, v) {
      final x = (u * n).floor(), y = (v * n).floor();
      final p = (y * n + x) * 4;
      final (r, g, b) = (px[p], px[p + 1], px[p + 2]);
      // (Long hair thins out in locks at its ends.)
      if (spec.hair != 'bob') {
        final deep = ragged ? 0.2 : 0.11;
        final end = v < 0.63 ? 0.63 : 1.0;
        final lock = 0.6 * _noise(u * 34, 2, 3) + 0.4 * _noise(u * 90, 4, 6);
        if (v > end - deep * lock) return 0;
      }
      var c = _lift(hair, ((r + g + b) / 3 - 118) / 190);
      if (ragged) {
        final s = _noise(u * 70, v * 3, 5);
        c = _lift(c, -0.4 * _soft(0.55, 0.8, s));
        c = mixColor(
          c,
          0xFF6A5A40,
          0.35 * _soft(0.6, 0.8, _noise(u * 9, v * 9, 2)),
        );
      }
      return c;
    });
  }

  // Horns, claws, ears, roots, twigs, leaves, tail.
  void _bits() {
    final horn = _c('horn'), skin = _c('skin'), trim = _c('trim');
    final coal = spec.skin == 'coal';
    _fillAt(FairyTex.horn, (u, v, at) {
      // (Along it across the tile: rings, paler to the tip.)
      final g = _grain('bone', v * 60, u * 120);
      final ring = math.sin(u * 60 + 1.5 * _noise(v * 6, u * 6, 3));
      final hot = coal ? _soft(0.75, 1.0, u) * 0.8 : 0.0;
      if (hot > 0.1) _shine(at, trim, hot);
      final c = _lift(horn, g * 0.3 + ring * 0.12 + 0.25 * u * u - 0.08);
      return mixColor(c, trim, hot);
    });
    _fill(
      FairyTex.claw,
      (u, v) => _lift(horn, _grain('bone', u * 40, v * 30) * 0.2 + 0.45 * u),
    );
    _fillAt(FairyTex.ear, (u, v, at) {
      // (u from the head to the tip, v from its front to its back edge.)
      final hollow = _soft(0.5, 0.1, (v - 0.5).abs()) * _soft(1.0, 0.3, u);
      var c = _lift(
        mixColor(skin, 0xFFB04038, coal ? 0.0 : 0.25 * hollow + 0.18 * u),
        -0.4 * hollow + 0.05,
      );
      if (spec.skin == 'root') {
        c = _lift(c, _grain('bark', u * 30, v * 30) * 0.4);
        c = mixColor(c, 0xFF9A3020, 0.4 * _soft(0.35, 1, u));
      }
      if (spec.skin == 'rotted') {
        c = mixColor(
          c,
          0xFF3E3A44,
          0.5 * _soft(0.5, 0.8, _noise(u * 7, v * 5, 3)),
        );
      }
      return c;
    });
    _fill(FairyTex.root, (u, v) {
      final g = _grain('bark', v * 32, u * 64);
      final c = _lift(skin, g * 0.45 + 0.1 * u - 0.05);
      return mixColor(
        c,
        _lift(trim, g * 0.3 - 0.1),
        0.7 * _soft(0.6, 0.75, _noise(u * 9, v * 4, 6)),
      );
    });
    _fill(FairyTex.twig, (u, v) {
      final g = _grain('bark', v * 32, u * 90);
      return _lift(mixColor(_c('hair'), horn, 0.25), g * 0.45 + 0.12 * u);
    });
    _fill(FairyTex.leaf, (u, v) {
      final s = (v - 0.5) * 2;
      if (s.abs() > math.sin(math.pi * (0.06 + 0.9 * u))) return 0;
      final g = _grain('leaf', u * 32, v * 32);
      return _lift(trim, g * 0.35 + (s.abs() < 0.09 ? 0.2 : 0) - 0.05);
    });
    _fillAt(FairyTex.tail, (u, v, at) {
      if (coal) {
        final d = _crack(u * 9, v * 4, 3);
        final hot = _soft(0.1, 0, d) * _soft(0.3, 0.6, _noise(u * 5, 1, 2));
        if (hot > 0.25) _shine(at, trim, hot);
        return mixColor(
          _lift(skin, _grain('stone', u * 60, v * 30) * 0.25),
          trim,
          hot,
        );
      }
      final g = _grain(spec.skin == 'root' ? 'bark' : 'hide', u * 60, v * 30);
      return _lift(skin, g * 0.3 - 0.1);
    });
    _fill(FairyTex.tuft, (u, v) {
      final s = _noise(v * 26, u * 2, 7);
      return _lift(_c('hair'), s * 0.6 - 0.35 + 0.2 * u);
    });
    _fillAt(FairyTex.knob, (u, v, at) {
      final c = mixColor(horn, _c('wingGlow'), 0.7);
      _shine(at, c, 0.6);
      return c;
    });
  }
}

/// What of a wing is at ([x], [y]) metres (out, up) from its root: its
/// colour, 0 where there is none of it. [shapeOnly]: whole, as it was
/// before it tore, for the mesh to be cut to.
int fairyWingTexel(
  FairySpec s,
  double x,
  double y, {
  required bool hind,
  bool shapeOnly = false,
}) {
  final wing = s.colors['wing']!, near = s.colors['wingGlow']!;
  final edge = s.colors['wingEdge']!;
  final r = math.sqrt(x * x + y * y);
  final deg = math.atan2(y, x) * 180 / math.pi;
  final torn = s.torn && !shapeOnly;
  final seed = hind ? 40 : 10;

  // How far in a tear or a hole this place is: over 0 is gone.
  double gone(double t, double turn) {
    if (!torn) return -1;
    // Rips running in from the edge, and holes eaten out.
    final rip =
        t -
        1.02 +
        0.62 * math.pow(_noise(turn, 2, seed), 2.2) +
        0.07 * _noise(turn * 5, 7, seed);
    final hole = _noise(x * 11 + 20, y * 11 + 20, seed + 2);
    final bite = (hole - 0.76) * 3 * _soft(0.25, 0.5, t);
    return math.max(rip, bite);
  }

  switch (s.wings) {
    case 'leaf':
      final a = (hind ? -44 : 36) * math.pi / 180;
      final long = hind ? 0.8 : 1.04, wide = hind ? 0.2 : 0.27;
      final d = (x * math.cos(a) + y * math.sin(a)) / long;
      final c = (-x * math.sin(a) + y * math.cos(a)) / wide;
      if (d < 0 || d > 1) return r < 0.045 ? edge : 0;
      final w =
          math.pow(math.sin(math.pi * math.pow(d, 0.72)), 0.8) *
              (1 - 0.18 * d) +
          0.07 * (1 - d);
      final tooth = 0.05 * (1 - (d * 17) % 1);
      final t = c.abs() / math.max(w + (shapeOnly ? 0.05 : tooth), 1e-6);
      if (t > 1) return 0;
      if (shapeOnly) return edge;
      final far = math.max(t, d);
      final g0 = gone(far, d * 13 + c.sign * 4 + 30);
      final rib = c.abs() * wide < 0.0095 * (1.15 - d);
      final q = d * 9 - c.abs() * 1.9;
      final side = (q - q.floorToDouble() - 0.5).abs() < 0.05;
      // (The ribs outlast what was between them.)
      if (g0 >
          (rib
              ? 0.5
              : side
              ? 0.07
              : 0)) {
        return 0;
      }
      final g = _grain('leaf', x * 260, y * 260);
      final blot = _noise(x * 8 + 9, y * 8 + 9, seed + 5);
      var out = mixColor(near, wing, _soft(0.05, 0.6, d));
      out = mixColor(out, 0xFF4A3420, 0.6 * _soft(0.5, 0.8, blot));
      out = _lift(out, g * 0.3 - 0.25 * _soft(0.72, 1, t));
      if (g0 > -0.06) out = mixColor(out, 0xFF2A1A12, 0.75);
      if (side) out = mixColor(out, edge, 0.75);
      if (rib) out = _lift(edge, 0.08);
      return out;
    case 'dragonfly':
      final a = (hind ? -24 : 19) * math.pi / 180;
      final long = hind ? 0.84 : 1.02;
      final d = (x * math.cos(a) + y * math.sin(a)) / long;
      final c = -x * math.sin(a) + y * math.cos(a);
      if (d < 0 || d > 1) return r < 0.03 ? mixColor(near, edge, 0.35) : 0;
      final wide = (hind ? 0.145 : 0.125) * math.pow(_soft(0, 0.42, d), 0.7);
      final round = math.sqrt(math.max(0, 1 - _soft(0.72, 1.0, d)));
      // (Straighter along the front than behind.)
      final up = 0.012 + wide * 0.55 * round,
          down = 0.012 + wide * 1.25 * round;
      final t = c > 0 ? c / up : -c / down;
      if (t > 1) return 0;
      if (shapeOnly) return edge;
      final net = _crack(d * 17, c * 24 + 8, seed);
      final spar =
          (c - up * 0.72).abs() < 0.007 ||
          (c + down * 0.12 * d).abs() < 0.005 && d < 0.8;
      final rim = t > (c > 0 ? 0.8 : 0.93) || d < 0.05;
      final vein = net < 0.13;
      final g0 = gone(math.max(t * 0.8, d), d * 12 + (c > 0 ? 50 : 20));
      if (g0 >
          (spar
              ? 0.4
              : rim || vein
              ? 0.1
              : 0)) {
        return 0;
      }
      if (spar || rim || vein) {
        return _lift(edge, spar ? 0.12 : 0);
      }
      final cell = _hash((d * 17).floor(), (c * 24 + 8).floor(), seed + 3);
      var out = mixColor(near, wing, _soft(0.02, 0.55, d));
      out = _lift(
        out,
        0.22 * (cell - 0.5) +
            0.16 * _soft(0.1, 0.5, net) +
            0.1 * _grain('glass', x * 160, y * 160),
      );
      // (A dark mark at the front near the tip.)
      if (d > 0.84 && d < 0.92 && c > 0) out = mixColor(out, edge, 0.8);
      return out;
    default:
      const fore = [
        (-14.0, 0.0), (-8.0, 0.44), (4.0, 0.66), (16.0, 0.83), (28.0, 0.98), //
        (38.0, 1.05), (47.0, 1.0), (56.0, 0.78), (66.0, 0.5), (78.0, 0.2),
        (92.0, 0.0),
      ];
      const back = [
        (-104.0, 0.0), (-92.0, 0.3), (-80.0, 0.6), (-68.0, 0.82), //
        (-56.0, 0.84), (-42.0, 0.78), (-26.0, 0.74), (-10.0, 0.62),
        (4.0, 0.36), (16.0, 0.0),
      ];
      final tab = hind ? back : fore;
      var reach = 0.0;
      for (var i = 0; i + 1 < tab.length; i++) {
        final (d0, r0) = tab[i];
        final (d1, r1) = tab[i + 1];
        if (deg >= d0 && deg <= d1) {
          reach = r0 + (r1 - r0) * _soft(d0, d1, deg);
        }
      }
      if (r < 0.03) return shapeOnly ? edge : mixColor(near, edge, 0.2);
      if (!shapeOnly) {
        reach *= 1 - 0.028 * (1 + math.cos(deg / 180 * math.pi * 26));
      }
      final t = r / math.max(reach, 1e-6);
      if (t > 1) return 0;
      if (shapeOnly) return edge;
      final g0 = gone(t, deg / 9 + 30);
      if (g0 > 0) return 0;
      // Veins fanning out, a closed cell by the body.
      final fan = deg / (hind ? 13 : 9.5) + 0.35 * math.sin(r * 6);
      final off = (fan - fan.floorToDouble() - 0.5).abs() * r;
      final dark = _soft(0.7, 0.8, t + 0.05 * math.cos(fan * 2 * math.pi));
      var out = mixColor(near, wing, _soft(0.06, 0.5, t));
      out = mixColor(out, _lift(wing, -0.35), 0.55 * _soft(0.45, 0.78, t));
      out = _lift(out, 0.12 * _grain('glass', x * 120, y * 120));
      if (off < 0.0055) out = mixColor(out, edge, 0.85);
      if ((t - 0.42).abs() * reach < 0.007) out = mixColor(out, edge, 0.8);
      out = mixColor(out, edge, dark);
      if (g0 > -0.03) out = mixColor(out, edge, 0.8);
      // Two rows of pale spots in the dark edge.
      if (dark > 0.6) {
        final q = fan * 1.0;
        final u = (q - q.floorToDouble() - 0.5) * (hind ? 13 : 9.5);
        for (final (at, big) in const [(0.86, 0.017), (0.945, 0.01)]) {
          final dx = u * math.pi / 180 * r, dy = (t - at) * reach;
          if (dx * dx + dy * dy < big * big) {
            out = mixColor(near, _white, 0.55);
          }
        }
      }
      return out;
  }
}
