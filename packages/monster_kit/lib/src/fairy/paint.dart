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

import 'figure.dart' show keepLast;
import 'parts.dart' show fairyType;
import 'rig.dart';
import 'shape.dart' show FairyShape, fairyArmShapes, fairyFaceShapes;

part 'clothes_paint.dart';
part 'tears.dart';
part 'wing_paint.dart';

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

  // What only some fairies have (left empty on the others).
  static const fur = TexRect(512, 896, 64, 128);
  static const feather = TexRect(576, 896, 64, 128);
  static const plume = TexRect(640, 896, 64, 128);
  static const moth = TexRect(704, 896, 64, 128);
  static const newt = TexRect(768, 896, 64, 128);
  static const foxTail = TexRect(832, 896, 64, 128);

  /// The pale end of it, for the locks there.
  static const foxTip = TexRect(880, 896, 16, 128);
  static const eyeball = TexRect(896, 896, 64, 64);
  static const fin = TexRect(960, 896, 64, 64);
  static const bat = TexRect(896, 960, 64, 64);
  static const chitin = TexRect(960, 960, 64, 64);
  static const deer = TexRect(640, 832, 64, 32);
  static const collar = TexRect(640, 864, 32, 32);
  static const nose = TexRect(672, 864, 32, 32);
  static const scale = TexRect(832, 832, 64, 64);
  static const hoof = TexRect(960, 832, 64, 64);

  // Small things worn, where her skin's own picture is never shown (the
  // ears she has not got, a fist's hands).
  static const plate = TexRect(272, 320, 64, 64);
  static const ruff = TexRect(336, 320, 64, 64);
  static const charm = TexRect(400, 320, 64, 64);
  static const strap = TexRect(272, 388, 128, 20);
  static const belt = TexRect(272, 410, 128, 20);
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
    _grown();
    _worn();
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
    if (fairyMoreTops.contains(spec.clothes)) return _moreNeck(a, sh);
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
          if (spec.finish != 'none') {
            (c, glow) = _finished(
              c,
              glow,
              p,
              nn,
              head: head || cap,
              limb: arm || leg,
            );
          }
          if (spec.legs == 'stockings' && (leg || foot)) {
            c = _stocking(c, p);
          }
          if (const {'boots', 'wraps'}.contains(spec.legs) && (leg || foot)) {
            c = _legwear(c, p, foot: foot);
          }
          final other = fairyFaceShapes.contains(spec.face);
          final limb =
              arm || !(head || cap || trunk || leg || foot) && p.x.abs() > 0.22;
          c = _kind(c, p, arm: limb, leg: leg || foot);
          if (other && within(PAtlas.neck, x, y)) c = _otherFace(c, p);
          if (head || cap && hairless && other) c = _face(c, p, nn);
          if (arm &&
              const {'scraps', 'silk', 'beetle'}.contains(spec.clothes)) {
            final sh = f.bind['upperArmL']!, e = f.bind['lowerArmL']!;
            final d = (e - sh).normalized();
            final q = Vector3(p.x.abs(), p.y, p.z) - sh;
            final t = q.dot(d) / (e - sh).length;
            final a = math.atan2(q.z, q.dot(d.cross(Vector3(0, 0, 1))));
            if (!spec.clothTorn || !_sleeveGone(t, a, p.x > 0)) {
              c = _sleeve(c, t, a, p);
            }
          }
          // (Breeches go on down her thighs.)
          final low = spec.skirt == 'breeches' ? 0.235 : 0.115;
          final hem = f.bind['upperLegL']!.y - low;
          if (trunk || (leg && p.y > hem)) {
            final a = math.atan2(p.x, p.z + 0.01);
            final top = _neckline(a);
            if (p.y < top) {
              final bare = c;
              final (cc, gg) = _dress(p, a, top);
              c = cc;
              glow = gg;
              if (low > 0.2 && p.y < hem + 0.02) {
                c = _lift(_c('trim'), p.y > hem + 0.016 ? -0.45 : -0.05);
              }
              if (spec.clothTorn) {
                final (g, lined) = _holed(p, a, top - p.y);
                c = _frayed(c, bare, g, lined, p, a);
                if (g > 0) glow = 0;
              }
            } else if (!spec.clothTorn || _holed(p, a, 0.001).$1 <= 0) {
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

  /// Her skin [c] at [p] (glowing [glow]) as what she is painted as
  /// ([FairySpec.finish]): the light and dark of her own skin kept, so
  /// its rot, cracks and strands still read under it.
  (int, double) _finished(
    int c,
    double glow,
    Vector3 p,
    Vector3 n, {
    required bool head,
    required bool limb,
  }) {
    final face = head && n.z > 0.3 ? 0.45 : 1.0;
    final l =
        (((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11) /
        255;
    final sx = p.x.abs() + p.z * 0.8;
    switch (spec.finish) {
      case 'porcelain':
        // A white glaze, crazed all over, and broken: black in the breaks,
        // a chip gone here and there to the dull clay under it.
        final glaze = mixColor(0xFFFCF8F2, _c('skin'), 0.14);
        var out = mixColor(
          _lift(glaze, -0.6),
          glaze,
          (0.25 + 1.05 * l).clamp(0.0, 1.0),
        );
        out = mixColor(out, _white, 0.5 * _soft(0.35, 0.8, n.y) * face);
        final fine = _crack(sx * 46, p.y * 38, 7);
        out = _lift(out, -0.22 * _soft(0.07, 0.0, fine) * face);
        final big = _crack(sx * 9, p.y * 7, 8);
        final chip = _soft(0.74, 0.8, _noise3(p, 10, 41)) * (face < 1 ? 0 : 1);
        out = mixColor(out, 0xFF8A6A58, 0.9 * chip);
        out = mixColor(out, 0xFF140E12, 0.9 * _soft(0.07, 0.025, big) * face);
        return (out, 0);
      case 'birch':
        // White paper bark, black marks across it, its sap (the colour of
        // her trim) running down and lit.
        final a = math.atan2(p.x.abs() - (limb ? 0.09 : 0), p.z);
        final along = limb && p.x.abs() > 0.2 ? p.x.abs() * 1.3 : p.y;
        final bark = mixColor(0xFFF6F2E8, _c('skin'), 0.14);
        final g = _grain('bone', a * 90, along * 420);
        var out = mixColor(
          _lift(bark, -0.55),
          bark,
          (0.35 + 0.9 * l + 0.12 * g).clamp(0.0, 1.0),
        );
        final row = along * 62, at = row.floorToDouble();
        final dash =
            _soft(0.5, 0.18, (row - at - 0.5).abs() * 2) *
            _soft(0.6, 0.72, _noise(a * 3.2 + at * 7.3, at * 0.37, 12));
        out = mixColor(out, 0xFF1C181A, 0.9 * dash * face);
        // (Peeling: a curl of darker, pinker under-bark.)
        final peel = _soft(0.7, 0.78, _noise3(p, 7, 43));
        out = mixColor(out, 0xFFC89880, 0.6 * peel * face);
        final sap =
            _soft(0.7, 0.78, _noise(a * 9 + 3, along * 2.6, 15)) *
            _soft(0.3, 0.55, _noise(a * 9 + 3, along * 16, 16)) *
            (face < 1 ? 0 : 1);
        out = mixColor(out, _c('trim'), 0.92 * sap);
        return (out, math.max(glow, 0.55 * sap));
    }
    return (c, glow);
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

  // ------------------------------------------------- an animal's own parts

  /// Her fur's colour where its hairs run along [u], [v] across them.
  int _furAt(double u, double v) {
    final s = 0.55 * _noise(v * 30, u * 3, 7) + 0.45 * _noise(v * 70, u * 5, 9);
    final tuft = _noise(v * 9, u * 7, 13);
    final c = mixColor(_c('hair'), 0xFF6A5A48, 0.3 * tuft);
    return _lift(c, s * 0.66 - 0.34 - 0.16 * _soft(0.6, 0.3, tuft));
  }

  int _shell(double u, double v) {
    final g = _grain('plate', u, v);
    return _lift(mixColor(_c('horn'), _c('skin'), 0.22), g * 0.28 + 0.02);
  }

  /// Her skin [c] at [p] as it turns to fur, feathers or shell.
  int _kind(int c, Vector3 p, {required bool arm, required bool leg}) {
    final b = spec.figure.bind;
    if (leg && spec.shape.legShape != null) {
      final h = b['upperLegL']!.y, k = b['lowerLegL']!.y;
      final a = math.atan2(p.x.abs() - 0.075, p.z);
      final t = (h - p.y) / (h - k) + 0.3 * (_noise(a * 5 + 20, 2, 5) - 0.5);
      final on = _soft(0.12, 0.28, t);
      if (on <= 0) return c;
      if (spec.legs == 'insect') {
        final q = ((h - p.y) * 9) % 1;
        return mixColor(
          c,
          _lift(_shell(a * 30, p.y * 300), -0.35 * _soft(0.86, 1.0, q)),
          on,
        );
      }
      if (spec.legs == 'bird') {
        // Her feathers thin out down her shin, and its scales show.
        final j = b['footL']!.y;
        final low = (k - p.y) / (k - j) + 0.5 * (_noise(a * 6 + 9, 4, 6) - 0.5);
        final thin = _soft(0.1, 0.62, low);
        final q = (p.y * 62) % 1;
        final bare = _lift(
          mixColor(_c('horn'), _c('wingGlow'), 0.42),
          0.2 * q - 0.14 - (q < 0.14 ? 0.35 : 0),
        );
        return mixColor(
          c,
          mixColor(_down(p.y * (24 + 16 * thin), a * 2.4), bare, thin),
          on,
        );
      }
      return mixColor(c, _furAt(p.y * 4, a * 0.8 + 3), on);
    }
    if (arm && fairyArmShapes.contains(spec.hands)) {
      final sh = b['upperArmL']!, e = b['lowerArmL']!;
      final d = (e - sh).normalized();
      final q = Vector3(p.x.abs(), p.y, p.z) - sh;
      final a = math.atan2(q.z, q.dot(d.cross(Vector3(0, 0, 1))));
      final t =
          q.dot(d) / (e - sh).length + 0.3 * (_noise(a * 4 + 20, 6, 5) - 0.5);
      switch (spec.hands) {
        case 'fur':
          return mixColor(
            c,
            _furAt(t * 1.4, a * 0.8 + 3),
            _soft(0.5, 0.75, t) * _soft(2.25, 1.95, t),
          );
        case 'mantis':
          return mixColor(c, _shell(t * 60, a * 30), _soft(0.6, 0.85, t));
        default:
          // Stained dark from her fingers to her elbows.
          final g = _grain('hide', t * 50, a * 30);
          return mixColor(
            c,
            _lift(_c('horn'), g * 0.25 - 0.3),
            0.92 * _soft(0.95, 1.75, t),
          );
      }
    }
    return c;
  }

  /// Small feathers laid over each other, points down ([u] up, [v] round).
  int _down(double u, double v) {
    final row = u.floorToDouble();
    final w = v + (row % 2) * 0.5;
    final s = (w - w.floorToDouble() - 0.5) * 2, t = u - row;
    final tip = t - 0.45 * s * s;
    final of = mixColor(_c('hair'), _c('wing'), 0.18);
    return _lift(
      of,
      0.3 * t -
          0.16 +
          (s.abs() < 0.08 ? 0.12 : 0) -
          0.28 * _soft(0.1, 0.0, tip) +
          0.15 * (_hash(w.floor(), row.toInt(), 8) - 0.5),
    );
  }

  /// Her face's own marks, where it is drawn out into another kind's.
  int _otherFace(int c, Vector3 p) {
    final h = spec.shape.inHead(p), x = h.x.abs(), y = h.y;
    final front = _soft(0.1, 0.35, h.z);
    double spot(double cx, double cy, double rx, double ry) => math.sqrt(
      (x - cx) * (x - cx) / (rx * rx) + (y - cy) * (y - cy) / (ry * ry),
    );
    final lips = _soft(1.25, 0.8, spot(0, 0.18, 0.17, 0.07));
    switch (spec.face) {
      case 'hag':
        // Creases from her nose to her chin, under her eyes and across her
        // brow; her nose end raw.
        if (front <= 0) return c;
        double crease(double d) => _soft(0.022, 0.0, d.abs()) * front;
        final wob = 0.014 * (_noise(h.x * 14 + 9, y * 14, 3) - 0.5);
        var deep = 0.0;
        for (final at in const [0.1, 0.16, 0.235]) {
          deep = math.max(
            deep,
            crease(x - at - 0.35 * (0.36 - y) * 0.5 + wob) *
                _soft(0.42, 0.3, y) *
                _soft(-0.06, 0.08, y),
          );
        }
        for (final at in const [0.45, 0.49]) {
          deep = math.max(
            deep,
            crease(y - at - 1.6 * (x - 0.21) * (x - 0.21) + wob) *
                _soft(0.06, 0.12, x) *
                _soft(0.36, 0.28, x),
          );
        }
        for (final at in const [0.79, 0.84, 0.9]) {
          deep = math.max(
            deep,
            crease(y - at + 0.25 * x * x + wob) * _soft(0.34, 0.2, x),
          );
        }
        c = _lift(c, -0.42 * deep);
        c = mixColor(
          c,
          0xFF96403A,
          0.4 * front * _soft(1.2, 0.4, spot(0, 0.33, 0.1, 0.1)),
        );
        final wart = math.sqrt(math.pow(h.x - 0.17, 2) + math.pow(y - 0.26, 2));
        return mixColor(c, 0xFF4A2A22, 0.8 * front * _soft(0.024, 0.014, wart));
      case 'beast':
        c = mixColor(c, _lift(_c('skin'), -0.02), 0.75 * lips * front);
        // Fur from her cheeks, brow and jaw back, thinning down her neck.
        final a = math.atan2(h.x, h.z);
        final edge = 0.1 * (_noise(a * 9 + 30, y * 9, 4) - 0.5);
        final round = math.max(
          math.max(
            _soft(0.2, 0.36, x + 0.12 * (y - 0.35).abs() + edge),
            _soft(0.74, 0.86, y + edge),
          ),
          1 - front,
        );
        c = mixColor(
          c,
          _furAt(y * 1.5 - front * x, a * 1.6 + 8),
          0.94 * round * _soft(-0.62, -0.2, y + 2 * edge),
        );
        if (front < 0.3) return c;
        final dark = mixColor(0xFF2A1A1A, _c('skin'), 0.1);
        c = mixColor(
          c,
          dark,
          0.7 * _soft(1.5, 0.9, spot(0, 0.38, 0.085, 0.07)),
        );
        // A pale muzzle, its whiskers' roots, her lips.
        c = _lift(c, 0.14 * front * _soft(1.3, 0.5, spot(0, 0.14, 0.2, 0.14)));
        for (final (wx, wy) in const [
          (0.1, 0.25), (0.135, 0.235), (0.115, 0.21), (0.15, 0.2), //
        ]) {
          final d = math.sqrt(math.pow(x - wx, 2) + math.pow(y - wy, 2));
          c = mixColor(c, dark, 0.7 * _soft(0.011, 0.005, d));
        }
        if (x < 0.011 && y > 0.19 && y < 0.34) c = mixColor(c, dark, 0.8);
        final line = (y - FairyShape.beastMouth(x)).abs();
        return mixColor(
          c,
          dark,
          0.92 * _soft(0.026, 0.008, line) * _soft(0.29, 0.24, x),
        );
      case 'skull':
        final g = _grain('bone', (h.x + h.z) * 130 + 64, y * 130);
        final bone = mixColor(0xFFD2C5A6, _c('skin'), 0.25);
        // (Bare bone, sinking into the skin of her neck.)
        final a = math.atan2(h.x, h.z);
        final end = y + 0.22 * (_noise(a * 5 + 30, y * 3, 4) - 0.5);
        final on = _soft(-0.5, 0.06, end);
        c = mixColor(c, _lift(bone, g * 0.3 - 0.08), 0.94 * on);
        // Sinews down from her jaw, and shade under it.
        final cord = (_noise(a * 7 + 40, y * 1.5, 9) - 0.5).abs();
        final neck = on * _soft(0.12, -0.08, end);
        c = _lift(c, (0.16 * _soft(0.16, 0.05, cord) - 0.34) * neck);
        // The same bone under her hair, in its shade.
        if (spec.hasHair) {
          final under = math.max(_soft(0.72, 0.84, y), _soft(0.33, 0.43, x));
          c = mixColor(c, _lift(_c('hair'), -0.3), 0.62 * under);
        }
        final crack = (h.x - 0.13 - 0.05 * _noise(y * 30, 3, 4)).abs();
        if (y > 0.76 && h.z > 0 && crack < 0.008) c = _lift(c, -0.6);
        if (front < 0.3) return c;
        c = mixColor(
          c,
          0xFF2A1E1C,
          0.6 * _soft(1.2, 0.3, spot(0.3, 0.2, 0.09, 0.13)),
        );
        c = mixColor(
          c,
          0xFF0E0A0C,
          _soft(1.15, 0.8, spot(0.2, 0.6, 0.125, 0.115)),
        );
        // The hole of her nose, a heart upside down.
        final nose = spot(0.028, 0.34 - 0.5 * x, 0.045, 0.075);
        c = mixColor(c, 0xFF0E0A0C, _soft(1.1, 0.8, nose));
        if (x < 0.23 && y > 0.05 && y < 0.285) {
          final top = y > 0.17;
          final n = x * 17 + (top ? 0.5 : 0.35);
          final s = (n - n.floorToDouble() - 0.5).abs() * 2;
          final end = (top ? y - 0.17 : 0.17 - y) / 0.115;
          final gum = _soft(0.85, 1.0, end + 0.35 * s * s);
          c = mixColor(
            c,
            _lift(bone, 0.18 - 0.5 * _soft(0.6, 1.0, s)),
            1 - gum,
          );
          c = mixColor(c, 0xFF1A1010, _soft(0.1, 0.02, end) + 0.4 * gum);
        }
        return c;
      case 'mantis':
        c = mixColor(
          c,
          _shell((h.x + h.z) * 60, y * 60),
          0.6 * math.max(_soft(0.62, 0.82, y), 1 - front) * _soft(-0.5, 0, y),
        );
        if (front < 0.3) return c;
        c = mixColor(c, _c('skin'), 0.85 * lips);
        // A narrow lip over the dark her jaws close on.
        final lip =
            _soft(0.02, 0.0, (y - 0.21 + 1.5 * x * x).abs()) *
            _soft(0.15, 0.1, x);
        final gape = _soft(1.15, 0.7, spot(0, 0.08, 0.085, 0.11));
        return mixColor(c, 0xFF181210, 0.85 * math.max(gape, lip));
    }
    return c;
  }

  /// The tiles of what she alone has.
  void _grown() {
    final skin = _c('skin'), horn = _c('horn'), eye = _c('eyes');
    final wing = _c('wing'), edge = _c('wingEdge'), near = _c('wingGlow');
    final legs = spec.legs, tail = spec.tail;
    if (spec.furred || tail == 'fox') {
      _fill(FairyTex.fur, (u, v) => _lift(_furAt(u, v * 2), 0.12 * u));
    }
    if (legs == 'bird' || tail == 'plume') {
      _fill(FairyTex.feather, (u, v) => _down(-u * 4 + 9, v * 5));
    }
    if (tail == 'plume') {
      _fill(FairyTex.plume, (u, v) {
        final s = (v - 0.5) * 2, x = s.abs();
        final barb = ((u * 15 - x * 1.6) % 1);
        final loose = 0.8 + 0.2 * _noise(u * 22, s.sign * 3 + 5, 4);
        if (x > 0.08 && (x > loose || barb < 0.14 && x > 0.72)) return 0;
        var c = mixColor(
          mixColor(wing, _c('trim'), 0.45),
          edge,
          0.4 * _soft(0.6, 0, u),
        );
        // An eye near its end.
        final d = math.sqrt(math.pow((u - 0.8) * 3.9, 2) + s * s * 0.9);
        c = mixColor(c, near, _soft(0.74, 0.64, d));
        c = mixColor(c, edge, _soft(0.5, 0.42, d));
        c = mixColor(c, _lift(eye, 0.1), _soft(0.27, 0.2, d));
        if (x < 0.07) return _lift(edge, 0.2);
        return _lift(c, barb < 0.3 ? -0.14 : 0.04);
      });
    }
    if (spec.crown == 'moth') {
      _fill(FairyTex.moth, (u, v) {
        final x = ((v - 0.5) * 2).abs();
        final comb = (u * 17 - x * 2.4) % 1;
        if (x > 0.1 && comb > 0.5 - 0.15 * x) return 0;
        return _lift(mixColor(horn, near, 0.3 + 0.45 * x), 0.1 - 0.2 * comb);
      });
    }
    if (tail == 'newt') {
      _fill(FairyTex.newt, (u, v) {
        final a = (v - 0.5).abs() * 2;
        final d = _crack(u * 22, v * 13, 6);
        final spot = _noise(u * 9, v * 6, 12);
        var c = _lift(skin, _grain('hide', u * 60, v * 60) * 0.25 - 0.06);
        c = _lift(c, -0.3 * _soft(0.16, 0.02, d));
        c = mixColor(c, _lift(wing, -0.35), 0.8 * _soft(0.56, 0.66, spot));
        return _lift(c, 0.1 - 0.15 * a);
      });
    }
    if (tail == 'newt' || spec.ears == 'fin') {
      _fill(FairyTex.fin, (u, v) {
        final n = v * 4, s = (n - n.floorToDouble() - 0.5).abs() * 2;
        if (u > 1 - 0.2 * (1 - s) * (1 - s) - 0.03 * _noise(v * 30, 1, 2)) {
          return 0;
        }
        if (s > 0.8) return _lift(mixColor(skin, edge, 0.25 + 0.5 * u), 0.05);
        final c = mixColor(skin, wing, _soft(0.05, 0.6, u));
        return _lift(c, 0.18 * (1 - s) + 0.1 * _grain('glass', u * 60, v * 60));
      });
    }
    if (tail == 'fox') {
      _fill(FairyTex.foxTail, (u, v) {
        final c = _furAt(u * 2, v * 2.4);
        final pale = _soft(0.6, 0.76, u + 0.16 * (_noise(v * 22, 4, 6) - 0.5));
        final g = _noise(v * 50, u * 5, 3);
        return mixColor(c, _lift(0xFFE0D6C2, g * 0.3 - 0.3), 0.85 * pale);
      });
    }
    if (spec.eyes == 'moon' || spec.eyes == 'insect') {
      _fillAt(FairyTex.eyeball, (u, v, at) {
        final x = (u - 0.5) * 2, y = (v - 0.5) * 2;
        final d = math.sqrt(x * x + y * y);
        final gx = x + 0.3, gy = y + 0.34;
        final shine = math.sqrt(gx * gx + gy * gy);
        if (spec.eyes == 'moon') {
          var c = mixColor(0xFFDDE4E2, eye, 0.5 * _soft(0.66, 0.2, d));
          c = _lift(c, -0.45 * _soft(0.55, 1.0, d));
          c = mixColor(c, 0xFF0A080C, _soft(0.17, 0.13, d));
          final glow = 0.75 * _soft(0.62, 0.3, d) * _soft(0.13, 0.17, d);
          _shine(at, c, glow);
          return mixColor(c, _white, 0.9 * _soft(0.11, 0.06, shine));
        }
        final cell = _crack(x * 7 + 20, y * 7 + 20, 21);
        var c = _lift(eye, -0.35 - 0.3 * _soft(0.5, 1, d));
        c = _lift(c, 0.22 * _soft(0.05, 0.4, cell));
        c = mixColor(c, 0xFF0A0808, 0.7 * _soft(0.1, 0.03, cell));
        return mixColor(c, _white, 0.6 * _soft(0.34, 0.05, shine));
      });
    }
    if (spec.ears == 'bat') {
      _fill(FairyTex.bat, (u, v) {
        final rib = ((v - 0.5) * (1.5 - u) * 7).abs() % 1;
        var c = mixColor(skin, 0xFF8A3834, 0.28 * _soft(0.9, 0.2, u));
        c = _lift(c, -0.3 * _soft(0.45, 0, (v - 0.5).abs()) * (1 - u));
        if (rib < 0.16) c = _lift(c, 0.12);
        return _lift(c, _grain('hide', u * 60, v * 60) * 0.2 - 0.12 * u);
      });
    }
    if (spec.ears == 'deer') {
      _fill(FairyTex.deer, (u, v) {
        final x = ((v - 0.5) * 2).abs();
        final inner = _soft(0.75, 0.5, x + 0.25 * _noise(u * 24, v * 9, 5));
        final fur = spec.furred
            ? _furAt(u, v * 2)
            : _lift(skin, _noise(v * 30, u * 4, 6) * 0.3 - 0.2);
        return mixColor(
          fur,
          _lift(mixColor(skin, 0xFFB05048, 0.3), -0.25 * (1 - u)),
          0.9 * inner * _soft(1, 0.85, u),
        );
      });
    }
    if (legs == 'insect' || spec.hands == 'mantis' || spec.face == 'mantis') {
      _fill(FairyTex.chitin, (u, v) {
        final c = _shell(u * 50, v * 40);
        return _lift(
          c,
          0.3 * u * u - 0.12 + 0.14 * _soft(0.2, 0, (v - 0.3).abs()),
        );
      });
    }
    if (const {'moth', 'ram', 'stalks'}.contains(spec.crown)) {
      _fill(FairyTex.collar, (u, v) {
        final g = _grain('hide', u * 50, v * 50);
        final of = spec.crown == 'stalks' ? 0.75 : 0.35;
        return _lift(mixColor(skin, horn, of * u), g * 0.25 - 0.08);
      });
    }
    if (spec.face == 'beast') {
      _fill(FairyTex.nose, (u, v) {
        final x = (u - 0.5).abs(), y = v - 0.5;
        final hole = math.sqrt(
          math.pow((x - 0.24) / 0.13, 2) +
              math.pow((y - 0.07 + 0.25 * (x - 0.24)) / 0.1, 2),
        );
        var c = _lift(0xFF3A2624, _grain('hide', u * 40, v * 40) * 0.2);
        c = mixColor(
          c,
          _white,
          0.28 * _soft(0.3, 0.05, (y + 0.24).abs()) * _soft(0.4, 0, x),
        );
        if (x < 0.03 && y > 0) c = _lift(c, -0.5);
        return mixColor(c, 0xFF060404, _soft(1.1, 0.8, hole));
      });
    }
    if (legs == 'bird') {
      _fill(FairyTex.scale, (u, v) {
        final n = u * 15, t = n - n.floorToDouble();
        final c = mixColor(horn, near, 0.42);
        return _lift(c, 0.2 * t - 0.1 - (t < 0.14 ? 0.35 : 0) - 0.1 * v);
      });
    }
    if (legs == 'faun') {
      _fill(FairyTex.hoof, (u, v) {
        final ring = math.sin(u * 30 + _noise(v * 5, 2, 3) * 2) * 0.07;
        return _lift(horn, ring + _grain('bone', u * 30, v * 60) * 0.25 - 0.06);
      });
    }
  }

  int _face(int c, Vector3 p, Vector3 n) {
    if (fairyFaceShapes.contains(spec.face)) {
      return _otherFace(c, p);
    }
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
            case 'moon' || 'insect':
              // (The ball itself is her own piece: dark round its rim.
              // An insect's own lids are gone into her skin.)
              final bare = kind == 'insect'
                  ? mixColor(old, _c('skin'), _soft(3.6, 2.6, d))
                  : old;
              page[at] = mixColor(
                bare,
                kind == 'insect' ? _lift(_c('skin'), -0.55) : 0xFF140E12,
                (kind == 'insect' ? 0.55 : 0.85) * _soft(2.4, 1.2, d),
              );
            case 'goat':
              var c = mixColor(old, 0xFF241418, 0.45 * _soft(3.4, 1.4, d));
              final ball = _lift(eye, 0.15 - 0.5 * _soft(0.5, 1.9, d));
              c = mixColor(c, ball, open);
              final bar = math.max(dx.abs() / 0.95, dy.abs() / 0.3);
              page[at] = mixColor(c, 0xFF0A0608, open * _soft(1.1, 0.85, bar));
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
    if (fairyMoreTops.contains(spec.clothes)) return _moreDress(p, a, top);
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
    if (spec.skirt == 'breeches') return;
    _fillAt(FairyTex.skirt, (u, v, at) {
      final c = _skirtAt(u, v, at);
      return spec.clothTorn && c != 0 ? _ripped(c, u, v) : c;
    });
    // (Petals and leaves are whole as they are.)
    if (spec.clothTorn || !const {'petal', 'leaves'}.contains(spec.skirt)) {
      _hung();
    }
  }

  int _skirtAt(double u, double v, int at) {
    final cloth = _c('cloth'), trim = _c('trim');
    switch (spec.skirt) {
      case 'rags':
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
      case 'leaves':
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
          final wide = 1.04 * math.sqrt(math.sin(math.pi * (0.22 + 0.78 * t)));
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
      case 'strips':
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
      case 'petal':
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
      default:
        return _newSkirt(u, v, at);
    }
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

  static final _wings = <String, (Uint32List, Uint32List?)>{};

  /// One wing's picture, kept while nothing that it shows is changed.
  void _wing(TexRect r, bool hind) {
    final x0 = (r.x * _k).round(), y0 = (r.y * _k).round();
    final w = (r.w * _k).round(), h = (r.h * _k).round();
    Uint32List cut(Uint32List of) => Uint32List.fromList([
      for (var j = 0; j < h; j++)
        ...Uint32List.sublistView(
          of,
          (y0 + j) * size + x0,
          (y0 + j) * size + x0 + w,
        ),
    ]);
    final (made, glow) = keepLast(
      _wings,
      '$hind $w ${spec.wings} ${spec.torn} ${spec.sheer} ${_c('wing')} '
      '${_c('wingGlow')} ${_c('wingEdge')}'
      '${spec.finish == 'glass' ? ' glass ${_c('trim')} ${_c('cloth')} '
                '${_c('eyes')}' : ''}',
      () {
        final had = _glows;
        _glows = false;
        _paintWing(r, hind);
        final lit = _glows;
        _glows = had;
        return (cut(page), lit ? cut(_glow) : null);
      },
      most: 8,
    );
    if (glow != null) _glows = true;
    for (var j = 0; j < h; j++) {
      final at = (y0 + j) * size + x0;
      page.setRange(at, at + w, made, j * w);
      if (glow != null) _glow.setRange(at, at + w, glow, j * w);
    }
  }

  void _paintWing(TexRect r, bool hind) {
    final (x0, y0, side) = hind ? fairyHindBox : fairyWingBox;
    final ink = FairyWingInk();
    _fillAt(r, (u, v, at) {
      final x = x0 + u * side, y = y0 + (1 - v) * side;
      ink
        ..solid = 0
        ..glow = 0;
      var c = fairyWingTexel(spec, x, y, hind: hind, ink: ink);
      if (c == 0) return 0;
      if (spec.finish == 'glass') c = _glass(c, x, y, hind, ink);
      if (ink.glow > 0) _shine(at, c, ink.glow);
      if (!spec.sheer) return c;
      // See-through: the skin is thin, its veins and edges are not.
      final a = (255 * (0.3 + 0.66 * ink.solid.clamp(0.0, 1.0))).round();
      return c & 0xFFFFFF | a << 24;
    });
    if (spec.torn) _joined(r, -x0 / side, 1 + y0 / side);
  }

  /// A wing's own colour [c] at ([x], [y]) as stained glass: panes of her
  /// colours (wings, clothes, trim, eyes) lit from behind, leaded between.
  int _glass(int c, double x, double y, bool hind, FairyWingInk ink) {
    // (Her own veins and edges are leading already.)
    if (ink.solid > 0.95) return mixColor(c, 0xFF121016, 0.6);
    final seed = hind ? 57 : 51;
    final wx = x * 8.5 + 0.6 * _noise(x * 5, y * 5, seed);
    final wy = y * 8.5 + 0.6 * _noise(x * 5 + 7, y * 5, seed + 1);
    final lead = _crack(wx, wy, seed + 2);
    if (lead < 0.075) {
      ink.solid = 1;
      ink.glow = 0;
      return _lift(0xFF121016, 0.1 * _soft(0.075, 0.02, lead));
    }
    // (Its pane: the cell whose middle is nearest.)
    final i = wx.floor(), j = wy.floor();
    var near = 9.0, id = 0.0;
    for (var dj = -1; dj <= 1; dj++) {
      for (var di = -1; di <= 1; di++) {
        final cx = i + di + 0.15 + 0.7 * _hash(i + di, j + dj, seed + 2);
        final cy = j + dj + 0.15 + 0.7 * _hash(i + di, j + dj, seed + 11);
        final d = (wx - cx) * (wx - cx) + (wy - cy) * (wy - cy);
        if (d < near) {
          near = d;
          id = _hash(i + di, j + dj, seed + 5);
        }
      }
    }
    final panes = [
      _c('wing'),
      _c('wingGlow'),
      _c('trim'),
      _c('wing'),
      _c('cloth'),
      _c('eyes'),
    ];
    final pane = panes[(id * panes.length).floor().clamp(0, panes.length - 1)];
    final l =
        (((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11) /
        255;
    // (Brighter in its middle, bubbled and streaked like old glass.)
    final out = _lift(
      mixColor(pane, c, 0.18),
      0.3 * _soft(0.075, 0.5, lead) +
          0.14 * _grain('glass', x * 140, y * 140) +
          0.2 * (l - 0.5),
    );
    ink.solid = math.max(ink.solid, 0.55);
    ink.glow = math.max(ink.glow, 0.5 + 0.3 * _soft(0.1, 0.5, lead));
    return out;
  }

  /// Keeps of a torn wing in [r] only what still hangs together with its
  /// root at ([u], [v]): a scrap torn right round has fallen off.
  void _joined(TexRect r, double u, double v) {
    final x0 = (r.x * _k).round(), y0 = (r.y * _k).round();
    final w = (r.w * _k).round(), h = (r.h * _k).round();
    var from = -1;
    var near = double.infinity;
    for (var i = 0; i < w * h; i++) {
      if (page[(y0 + i ~/ w) * size + x0 + i % w] == 0) continue;
      final dx = i % w + 0.5 - u * w, dy = i ~/ w + 0.5 - v * h;
      if (dx * dx + dy * dy < near) {
        near = dx * dx + dy * dy;
        from = i;
      }
    }
    if (from < 0) return;
    final kept = Uint8List(w * h)..[from] = 1;
    final next = [from];
    while (next.isNotEmpty) {
      final i = next.removeLast(), x = i % w;
      for (final (o, on) in [
        (i - 1, x > 0),
        (i + 1, x < w - 1),
        (i - w, i >= w),
        (i + w, i < w * (h - 1)),
      ]) {
        if (!on || kept[o] != 0) continue;
        if (page[(y0 + o ~/ w) * size + x0 + o % w] == 0) continue;
        kept[o] = 1;
        next.add(o);
      }
    }
    for (var i = 0; i < w * h; i++) {
      if (kept[i] != 0) continue;
      page[(y0 + i ~/ w) * size + x0 + i % w] = 0;
      _glow[(y0 + i ~/ w) * size + x0 + i % w] = 0;
    }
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
      if (spec.face == 'skull') {
        final g = _grain('bone', u * 50, v * 50);
        c = mixColor(
          c,
          _lift(0xFFC8BA9C, g * 0.3 - 0.1),
          0.8 * _soft(0.7, 0, u),
        );
      }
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
  FairyWingInk? ink,
}) {
  final to = ink ?? FairyWingInk();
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
    final out = _soft(0.25, 0.5, t);
    final bite = (hole - 0.76) * 3 * out;
    // (By her back there are none, so no frayed edge either.)
    final less = fairyMoreWings.contains(s.wings) ? 0.2 * (1 - out) : 0;
    return math.max(rip, bite - less);
  }

  if (fairyMoreWings.contains(s.wings)) {
    return _moreWing(
      s,
      x,
      y,
      hind: hind,
      shapeOnly: shapeOnly,
      gone: gone,
      ink: to,
    );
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
      to.solid = rib
          ? 1
          : side
          ? 0.85
          : 0.6 * _soft(0.8, 1, t);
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
        to.solid = 1;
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
      if (d > 0.84 && d < 0.92 && c > 0) {
        out = mixColor(out, edge, 0.8);
        to.solid = 0.9;
      }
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
      var g0 = gone(t, deg / 9 + 30);
      if (torn && hind) {
        // (Not through the neck its lowest piece hangs by.)
        final dx = x - 0.285, dy = y + 0.455;
        g0 -= 0.25 * _soft(0.1, 0.03, math.sqrt(dx * dx + dy * dy));
      }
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
      to.solid = off < 0.0055 || (t - 0.42).abs() * reach < 0.007
          ? 1
          : 0.9 * dark;
      return out;
  }
}
