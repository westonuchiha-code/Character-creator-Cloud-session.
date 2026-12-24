/// The itasha wrap: printed vinyl over the paint, a backdrop of its own
/// (petals, a star burst, ribbons, halftone dots) that is whole at the
/// tail and breaks up toward the nose, and on it a character's picture:
/// one saved in the car's design (a Character Creator character's
/// portrait, or any picture of the owner's), die-cut with a white edge,
/// on each side and big on the bonnet (the roof of a body with none).
/// Like a livery it is measured from the body's own lines, so it fits
/// every body, and it is painted into the car's page once.
library;

import 'dart:math' as math;

import '../design.dart';
import 'finish.dart';
import 'livery.dart';
import 'page.dart';
import 'stickers.dart';
import 'tiles.dart';

/// A wrap's backdrop, in the wrap's two colours (the channels 'wrap1'
/// and 'wrap2') and white.
enum WrapStyle {
  none('None', 'No wrap'),
  petals(
    'Petal storm',
    'Blossoms thick on a field of colour at the tail, blown loose '
        'toward the nose',
  ),
  starburst(
    'Star burst',
    'Rays bursting from behind the character, sparkles between them',
  ),
  ribbons(
    'Ribbons',
    'Ribbons streaming back along the car, thinning to the nose',
  ),
  halftone(
    'Halftone',
    'Printed dots: a field of colour at the tail breaking into dots '
        'that shrink to nothing',
  ),
  flameMural(
    'Airbrushed flames',
    'Fire rising from the sills in airbrushed shades, the first colour '
        'at its heart, the second at its tips',
  ),
  desertMural(
    'Desert sunset',
    'An airbrushed scene the length of the car: the sky shading from '
        'the first colour at the horizon to the second, a low sun, mesas '
        'and cactus in silhouette',
  ),
  picture('Picture only', 'Just the character, no backdrop'),
  mural(
    'Picture mural',
    'Your picture airbrushed across the whole side, soft at its edges '
        '(a wide picture suits it); no backdrop',
  );

  const WrapStyle(this.label, this.note);
  final String label, note;

  static const slot = 'wrap';

  /// The picture's id in [CarDesign.pictures].
  static const pictureId = 'wrap';

  static WrapStyle of(CarDesign d) {
    for (final v in values) {
      if (v.name == d.parts[slot]) return v;
    }
    return none;
  }
}

double _hash(int x, int y, [int seed = 0]) {
  var h = (x * 374761393 + y * 668265263 + seed * 362437) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xFFFF) / 65536;
}

/// Whether ([dx], [dy]) from a blossom's middle is on one of its five
/// round, notched petals ([r]: their reach; [turn]: how it is turned).
/// 2: its eye.
int _blossom(double dx, double dy, double r, double turn) {
  final d = math.sqrt(dx * dx + dy * dy);
  if (d > r) return 0;
  if (d < r * 0.2) return 2;
  const fifth = 2 * math.pi / 5;
  final a = ((math.atan2(dy, dx) + turn) % fifth + fifth) % fifth;
  // (Across one petal: 0 at its middle, 1 at the gap beside it.)
  final t = (a / fifth - 0.5).abs() * 2;
  // A round petal, a small notch cut in its tip.
  final reach = r * (0.5 + 0.5 * math.cos(t * math.pi / 2));
  if (d > reach) return 0;
  return t < 0.14 && d > r * 0.86 ? 0 : 1;
}

/// Whether ([dx], [dy]) is in a four-pointed sparkle reaching [r].
bool _sparkle(double dx, double dy, double r) =>
    math.sqrt(dx.abs() / r) + math.sqrt(dy.abs() / r) < 1;

/// A wrap's backdrop being painted: which of its colours covers a point
/// of the car.
class WrapPaint {
  WrapPaint(this.style, this.f, List<int> colors)
    : coats = [
        // (Printed vinyl: a plain gloss, whatever the paint under it.)
        for (final c in [
          ...colors.take(2),
          0xFFF6F4EE,
          // (An airbrush's shades: six from the first colour to the
          // second, then a silhouette's dark and a far one's.)
          for (var i = 0; i < 6; i++) mix(colors[0], colors[1], i / 5),
          shade(colors[1], 0.24),
          mix(colors[1], shade(colors[1], 0.24), 0.55),
        ])
          Coat(PaintFinish.solid, c | 0xFF000000),
      ];

  final WrapStyle style;
  final LiveryFrame f;

  /// The wrap's first and second colour and its white (1 to 3), six
  /// shades from the first to the second (4 to 9), a silhouette's dark
  /// (10) and a far silhouette's (11).
  final List<Coat> coats;

  bool get isNone =>
      style == WrapStyle.none ||
      style == WrapStyle.picture ||
      style == WrapStyle.mural;

  /// ([x], [y]: the point's page texel, for an airbrushed shade's
  /// dither.)
  Coat? coat(
    PanelFace face,
    double s,
    double h,
    double z, [
    int x = 0,
    int y = 0,
  ]) {
    if (isNone) return null;
    final k = channel(face, s, h, z, x, y);
    return k == 0 ? null : coats[k - 1];
  }

  static const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

  /// One motif to a cell of a [pitch] grid over ([p], [q]), each at its
  /// own place in its cell, kept where [keep] of its own number allows:
  /// what [draw] makes of the point from the motif's middle.
  int _scatter(
    double p,
    double q,
    double pitch,
    int seed,
    double Function(double cx, double cy) keep,
    int Function(double dx, double dy, double n) draw,
  ) {
    final i0 = (p / pitch).floor(), j0 = (q / pitch).floor();
    for (var j = j0 - 1; j <= j0 + 1; j++) {
      for (var i = i0 - 1; i <= i0 + 1; i++) {
        final cx = (i + 0.25 + 0.5 * _hash(i, j, seed)) * pitch;
        final cy = (j + 0.25 + 0.5 * _hash(i, j, seed + 1)) * pitch;
        final n = _hash(i, j, seed + 2);
        if (n > keep(cx, cy)) continue;
        final k = draw(p - cx, q - cy, _hash(i, j, seed + 3));
        if (k != 0) return k;
      }
    }
    return 0;
  }

  /// 0: the paint shows; 1, 2: the wrap's colours; 3: white; 4 and up:
  /// an airbrush's shades (see [coats]).
  int channel(
    PanelFace face,
    double s,
    double h,
    double z, [
    int x = 0,
    int y = 0,
  ]) {
    // (A texel's own share of a shade's step: -0.5 to 0.5.)
    final dither = (_bayer[(y & 3) * 4 + (x & 3)] + 0.5) / 16 - 0.5;
    final side = face == PanelFace.sideR || face == PanelFace.sideL;
    final top = face == PanelFace.top;
    if (face == PanelFace.front) return 0;
    final b = f.body;
    final l = f.length;
    final fa = b.frontAxleS;
    // Where the backdrop is whole: behind a line that leans forward as
    // it climbs, a little behind the front wheel. Before it, it breaks
    // up over [reach].
    final edge = fa + 0.42 - (h - f.sill) * 0.35;
    const reach = 0.75;
    // 1 where it is whole, falling to 0 where it has gone.
    double cover(double at) => ((at - edge) / reach + 1).clamp(0.0, 1.0);
    final (p, q) = top ? (s, z) : (side ? (s, h) : (z + 7.3, h));
    final seed = top ? 31 : (side ? 11 : 53);
    // (The top carries a scatter only: the bonnet is the picture's.)
    final whole = top ? 0.0 : (face == PanelFace.back ? 1.0 : cover(s));
    final (cs, _, clow, ctop) = signSpot(f);
    switch (style) {
      case WrapStyle.none || WrapStyle.picture || WrapStyle.mural:
        return 0;
      case WrapStyle.flameMural:
        if (top) return 0;
        // Tongues of fire from the body's foot, blown back as they
        // rise, tall at the tail and low at the nose.
        final up = h - f.base;
        final pp = p - up * 0.75;
        double tongue(double k, double ph) =>
            math.pow(math.sin(pp * k + ph).abs(), 0.7).toDouble();
        final lick =
            0.3 +
            0.45 * tongue(5.3, 0.4) * tongue(2.1, 1.3) +
            0.25 * tongue(11.0, 2.2);
        final tall =
            (f.belt(side ? s : l - 0.1) - f.base) *
            (side ? 0.4 + 0.75 * cover(s + 0.3) : 1.1);
        final t = up / (tall * lick);
        if (t < 0 || t >= 1) return 0;
        return 4 + (t * 6 + dither * 0.9).floor().clamp(0, 5);
      case WrapStyle.desertMural:
        if (top) return 0;
        // (Sprayed on: its front edge fades out in a mist.)
        if (whole <= 0 || (whole < 1 && dither + 0.5 > whole)) return 0;
        final horizon = f.sill + 0.15;
        // The ground, a cactus here and there.
        if (q < horizon + 0.012 * math.sin(p * 3.7)) return 10;
        final cell = (p / 0.62).floor();
        if (_hash(cell, 3, seed) < 0.6) {
          final cx = (cell + 0.3 + 0.4 * _hash(cell, 4, seed)) * 0.62;
          final dx = p - cx, dy = q - horizon;
          final arm = _hash(cell, 5, seed) < 0.5 ? 1.0 : -1.0;
          if (dx.abs() < 0.022 && dy < 0.17) return 10;
          if ((dy - 0.075).abs() < 0.016 && dx * arm > 0 && dx * arm < 0.07) {
            return 10;
          }
          if ((dx * arm - 0.062).abs() < 0.016 && dy > 0.075 && dy < 0.13) {
            return 10;
          }
        }
        // Mesas: a near range, flat-topped, and a far one.
        final v = math.sin(p * 2.3 + 1.0) + 0.6 * math.sin(p * 5.1 + 0.3);
        final near = v > 0.75 ? 0.12 : (v > 0.45 ? 0.085 : 0.0);
        if (q < horizon + near) return 10;
        final w2 = math.sin(p * 1.4 + 4.0) + 0.5 * math.sin(p * 3.9 + 2.0);
        final far = w2 > 0.5 ? 0.2 : (w2 > 0.1 ? 0.15 : (w2 > -0.4 ? 0.06 : 0));
        // The sun: low behind the far range, sliced by bars of sky
        // toward its foot.
        final (sp, sq) = side ? (cs, horizon + 0.1) : (7.3, horizon + 0.1);
        final ds = math.sqrt((p - sp) * (p - sp) + (q - sq) * (q - sq));
        final bar = ((q - horizon) / 0.03).floor();
        final sun = ds < 0.19 && (q > sq || bar.isEven);
        if (q < horizon + far) return 11;
        if (sun) return 3;
        // The sky.
        final skyTop = math.max(f.belt(side ? s : l - 0.1), horizon + 0.3);
        final t = ((q - horizon) / (skyTop - horizon)).clamp(0.0, 0.999);
        return 4 + (t * 6 + dither * 0.9).floor().clamp(0, 5);
      case WrapStyle.petals:
        // Blossoms: thick where the field is, thinner before it, a few
        // on the roof and the bonnet.
        final blossom = _scatter(
          p,
          q,
          0.21,
          seed,
          (cx, _) => top ? 0.22 : (side ? 0.12 + 0.7 * cover(cx) : 0.8),
          (dx, dy, n) {
            final k = _blossom(dx, dy, 0.05 + 0.045 * n, n * 6.3);
            return k == 2 ? 2 : (k == 1 ? (whole >= 1 ? 1 : 3) : 0);
          },
        );
        if (blossom != 0) {
          // (On the field: pale blossoms with the field's colour in the
          // eye; loose on the paint: white ones, a coloured eye.)
          return blossom == 2 ? (whole >= 1 ? 2 : 1) : blossom;
        }
        // Single petals blown on ahead.
        final petal = _scatter(
          p,
          q,
          0.13,
          seed + 7,
          (cx, _) {
            final c = top ? 0.3 : cover(cx + 0.35);
            return side || top ? 0.4 * c : 0.0;
          },
          (dx, dy, n) {
            final t = n * math.pi;
            final u = dx * math.cos(t) + dy * math.sin(t);
            final v = -dx * math.sin(t) + dy * math.cos(t);
            return u * u / (0.03 * 0.03) + v * v / (0.014 * 0.014) < 1 ? 1 : 0;
          },
        );
        if (petal != 0) return whole >= 1 ? 3 : 1;
        return whole >= 1 ? 2 : 0;
      case WrapStyle.starburst:
        if (top) {
          return _scatter(
            p,
            q,
            0.3,
            seed,
            (_, _) => 0.4,
            (dx, dy, n) => _sparkle(dx, dy, 0.05 + 0.05 * n) ? 3 : 0,
          );
        }
        // Rays from behind the character.
        final (cp, cq) = side ? (cs, (clow + ctop) / 2) : (7.3, f.sill + 0.3);
        final ang = math.atan2(q - cq, (p - cp) * 0.8);
        final ray = ((ang / (math.pi / 11)).floor()).isEven;
        final spark = _scatter(
          p,
          q,
          0.27,
          seed,
          (cx, _) => side ? 0.5 * cover(cx + 0.3) : 0.5,
          (dx, dy, n) => _sparkle(dx, dy, 0.04 + 0.05 * n) ? 3 : 0,
        );
        if (spark != 0) return spark;
        if (whole >= 1) return ray ? 1 : 2;
        // (Breaking up: the bright rays shoot on over the paint, each
        // narrowing to a point.)
        if (whole <= 0) return 0;
        final w = math.pi / 11;
        final inRay = ((ang / w) % 1 + 1) % 1;
        return ray && (inRay - 0.5).abs() < whole * 0.5 ? 1 : 0;
      case WrapStyle.ribbons:
        if (top) {
          // Two ribbons down the roof and the bonnet.
          for (final (k, zc) in [(1, 0.3), (2, -0.22)]) {
            final mid = zc * f.w2 * 1.2 + 0.07 * math.sin(s * 3.1 + k * 2.0);
            final wide = 0.035 + 0.05 * (s / l);
            if ((z - mid).abs() < wide) return k;
            if ((z - mid).abs() < wide + 0.018) return 3;
          }
          return 0;
        }
        // Bands that wave along the car; before the line each thins to
        // nothing, its white edge last.
        final wave =
            q + 0.07 * math.sin(p * 3.3 + 0.6) + 0.035 * math.sin(p * 7.7);
        const band = 0.13;
        final n = (wave / band).floor();
        final t = wave / band - n;
        final keep = side ? whole : 1.0;
        if (keep <= 0) return 0;
        // (Thinning about each band's own middle.)
        final d = (t - 0.5).abs() * 2;
        if (d > keep) return 0;
        if (keep < 1 && d > keep - 0.22) return 3;
        return switch (n % 3) {
          0 => 1,
          1 => 2,
          _ => n % 6 == 2 ? 3 : 1,
        };
      case WrapStyle.halftone:
        // Dots on a slanted grid: the second colour's, growing to the
        // tail until they close up into the field; on the field the
        // first colour's, big low down and small at the shoulder.
        const pitch = 0.085;
        const rowH = pitch * 0.866;
        double dot(double r) {
          final j0 = (q / rowH).floor();
          for (final j in [j0, j0 + 1]) {
            final off = j.isOdd ? pitch / 2 : 0.0;
            final cx = ((p - off) / pitch).roundToDouble() * pitch + off;
            final dx = p - cx, dy = q - j * rowH;
            if (dx * dx + dy * dy < r * r) return 1;
          }
          return 0;
        }

        if (top) {
          // (The roof's and the bonnet's dots swell toward the tail.)
          final k = ((s / l) - 0.25).clamp(0.0, 1.0);
          return dot(pitch * 0.5 * k) > 0 ? 2 : 0;
        }
        if (whole >= 1) {
          final up = ((h - f.sill) / (f.belt(s) - f.sill)).clamp(0.0, 1.0);
          return dot(pitch * (0.5 - 0.42 * up)) > 0 ? 1 : 2;
        }
        if (whole <= 0) return 0;
        return dot(pitch * 0.62 * whole) > 0 ? 2 : 0;
    }
  }
}

/// [pic] drawn [w] x [h] texels (each the middle of the part of the
/// picture it covers), cut where the picture is, with a die-cut white
/// edge a texel wide round it.
Decal wrapArt(CarPicture pic, int w, int h) => _scaled(
  pic,
  w,
  h,
  0,
  0,
  pic.w.toDouble(),
  pic.h.toDouble(),
).edged(0xFFF6F4EE);

/// [pic] filling a panel [w] x [h] texels: the middle of it (of a tall
/// picture: a little above the middle, where a face is), cropped to the
/// panel's shape; no edge.
Decal wrapPanel(CarPicture pic, int w, int h, {double texel = 1}) {
  // (texel: how much wider than tall a texel of the panel is.)
  final shape = w * texel / h;
  var sw = pic.w.toDouble(), sh = pic.h.toDouble();
  if (sw / sh > shape) {
    sw = sh * shape;
  } else {
    sh = sw / shape;
  }
  return _scaled(pic, w, h, (pic.w - sw) / 2, (pic.h - sh) * 0.38, sw, sh);
}

/// The part of [pic] from ([sx], [sy]), [sw] x [sh], drawn [w] x [h].
Decal _scaled(
  CarPicture pic,
  int w,
  int h,
  double sx,
  double sy,
  double sw,
  double sh,
) {
  final d = Decal(w, h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      // (The average of the picture's texels under this one.)
      final x0 = sx + x * sw / w, x1 = sx + (x + 1) * sw / w;
      final y0 = sy + y * sh / h, y1 = sy + (y + 1) * sh / h;
      var r = 0.0, g = 0.0, b = 0.0, n = 0.0, all = 0.0;
      for (var j = y0.floor(); j < y1.ceil(); j++) {
        for (var i = x0.floor(); i < x1.ceil(); i++) {
          final wgt =
              (math.min(x1, i + 1) - math.max(x0, i)) *
              (math.min(y1, j + 1) - math.max(y0, j));
          if (wgt <= 0) continue;
          all += wgt;
          final c = pic.at(i, j);
          if (c >>> 24 < 128) continue;
          n += wgt;
          r += (c >> 16 & 255) * wgt;
          g += (c >> 8 & 255) * wgt;
          b += (c & 255) * wgt;
        }
      }
      if (all <= 0 || n < all * 0.5) continue;
      d.px[y * w + x] =
          0xFF000000 |
          (r / n).round() << 16 |
          (g / n).round() << 8 |
          (b / n).round();
    }
  }
  return d;
}

/// Paints [pic] as a mural on each of [page]'s sides: across the doors
/// between the wheels from the sill to the windows' foot (a blank box
/// side: all of it over the wheel), its edges misted away.
void paintWrapMural(Page page, CarPicture pic, LiveryFrame f) {
  final b = f.body;
  final tx = f.length / Atlas.sideR.w;
  final ty = (f.frame.y1 - f.frame.y0) / Atlas.sideR.h;
  final (cs, room, low, top) = signSpot(f);
  final arch = b.archRadius;
  final boxed = low > f.sill + 0.2;
  final s0 = boxed ? cs - room / 2 : b.frontAxleS + arch + 0.04;
  final s1 = boxed
      ? math.min(f.length - 0.12, cs + room / 2 + 0.5)
      : b.rearAxleS - arch - 0.04;
  final y0 = boxed ? low : f.sill + 0.03;
  final w = math.max(6, ((s1 - s0) / tx).round());
  final h = math.max(4, ((top + 0.02 - y0) / ty).round());
  // As tall as the panel; a wide picture's middle, a narrow one whole.
  final full = math.max(4, (h * (ty / tx) * pic.w / pic.h).round());
  final art = full > w
      ? wrapPanel(pic, w, h, texel: tx / ty)
      : _scaled(pic, full, h, 0, 0, pic.w.toDouble(), pic.h.toDouble());
  final aw = art.w;
  // The mist: fewer texels kept toward each edge.
  const bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < aw; x++) {
      final edge = math.min(
        math.min(x, aw - 1 - x) / 4.0,
        math.min(y, h - 1 - y) / 2.0,
      );
      if (edge < 1 && (bayer[(y & 3) * 4 + (x & 3)] + 0.5) / 16 > edge + 0.2) {
        art.px[y * aw + x] = 0;
      }
    }
  }
  for (final face in [PanelFace.sideR, PanelFace.sideL]) {
    final (x, y) = f.texel(face, (s0 + s1) / 2, (top + 0.02 + y0) / 2);
    stampDecal(
      page,
      art,
      x,
      y,
      flip: face == PanelFace.sideR,
      within: LiveryFrame.region(face),
    );
  }
}

/// Paints the wrap's character [pic] on [page]: on each side where a
/// sign would go (facing forward on both), as tall as the side allows,
/// and big on the bonnet, or on the roof of a body with none.
void paintWrapPicture(Page page, CarPicture pic, LiveryFrame f) {
  final b = f.body;
  final tx = f.length / Atlas.sideR.w;
  final ty = (f.frame.y1 - f.frame.y0) / Atlas.sideR.h;
  final tz = 2 * f.w2 / Atlas.top.h;
  final aspect = pic.w / pic.h;
  // The sides.
  final (s, room, low, top) = signSpot(f);
  var high = top - low + 0.04;
  var wide = high * aspect;
  if (wide > room + 0.1) {
    wide = room + 0.1;
    high = wide / aspect;
  }
  final art = wrapArt(
    pic,
    math.max(4, (wide / tx).round()),
    math.max(4, (high / ty).round()),
  );
  for (final face in [PanelFace.sideR, PanelFace.sideL]) {
    final (x, y) = f.texel(face, s, top + 0.02 - high / 2);
    stampDecal(
      page,
      art,
      x,
      y,
      flip: face == PanelFace.sideR,
      within: LiveryFrame.region(face),
    );
  }
  // The top: the bonnet, between its front edge and the screen's foot;
  // with no bonnet, the roof.
  final cowl = b.cabin.first.$1;
  final roof = b.roofSpan;
  // (A box behind the cab, as high as its roof: the box's top is the
  // bigger place.)
  final boxFrom = b.cabin.last.$1 + 0.1, boxTo = f.length - 0.12;
  final boxed =
      boxTo - boxFrom > roof.$2 - roof.$1 &&
      b.lowerTop((boxFrom + boxTo) / 2) > b.top(roof.$1) - 0.2;
  final (from, to, half) = cowl > 0.62
      ? (0.1, cowl - 0.06, f.w2 - 0.14)
      : boxed
      ? (boxFrom, boxTo, f.w2 - 0.16)
      : (roof.$1 + 0.08, roof.$2 - 0.08, b.cabinHalfWidth(1) - 0.08);
  // (Its head toward the tail, as it is read from the nose.)
  var along = math.min(to - from, 1.15);
  var across = along * aspect;
  if (across > 2 * half) {
    across = 2 * half;
    along = across / aspect;
  }
  final big = wrapArt(
    pic,
    math.max(4, (across / tz).round()),
    math.max(4, (along / tx).round()),
  );
  final (x, y) = f.texel(PanelFace.top, (from + to) / 2, 0);
  stampDecal(page, big, x, y, turn: true, within: Atlas.top);
}
