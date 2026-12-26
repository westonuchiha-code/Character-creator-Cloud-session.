/// The interior parts' tiles: the cabin page (seat covers from the
/// owner's cloth, leather and vinyl photo tiles, the steering wheel's
/// rim, dials, a screen, mats, a cage's paint, harness webbing) and the
/// door cards on the body's page, panelled in the seat cover. Dials are
/// ticks and a needle: nothing here is lettering, a number or a badge.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../mounts.dart' show CabinMount;
import '../paint/cabin_page.dart';
import '../paint/page.dart';
import '../paint/tiles.dart';
import 'interior.dart';

const _white = 0xFFFFFFFF, _hole = 0xFF131317;

/// The cabin's colours.
class CabinColors {
  const CabinColors({
    required this.interior,
    required this.seat,
    required this.seat2,
    this.seat3 = 0xFFF4ECD2,
    required this.accent,
    required this.body,
    this.curtain = 0xFFE8C860,
  });

  /// Trim, dash and carpet; the seats' sides and their panels; a seat
  /// pattern's own colour (a tartan's stripes, zebra stripes, motifs);
  /// the accent (harness, a chequer mat, a clear knob); the body's paint
  /// (a cage is painted with the shell).
  final int interior, seat, seat2, seat3, accent, body;

  /// The curtains' cloth.
  final int curtain;
}

/// What the seats are covered in, for the game data: the seats, the
/// panels' cover and its material, the sides' material, whether the
/// pattern runs right round the seat, and the colours of the sides, the
/// panels and the pattern (ARGB).
Map<String, Object?> upholsteryGameData(InteriorSpec s, CabinColors k) {
  final sides = SeatSides.resolve(s.sides, s.cover);
  return {
    'seats': s.seats.name,
    'cover': s.cover.name,
    'material': s.cover.material,
    'sides': sides == SeatSides.match ? s.cover.material : sides.name,
    'wholeSeat': sides == SeatSides.match,
    'colors': {'sides': k.seat, 'panels': k.seat2, 'pattern': k.seat3},
  };
}

/// The cabin's ornament and curtains, for the game data: 'ornament'
/// (its name; node `dash.ornament`) and 'curtains' ('style'; 'place':
/// `sides` down the side windows behind the front seats, `back` across
/// the back glass (a two-seater, a truck's cab, a van with panelled
/// sides: [sideGlass] false), null with none; 'color', ARGB; nodes
/// `curtain.*`).
Map<String, Object?> cabinExtrasGameData(
  InteriorSpec s,
  CabinMount c,
  CabinColors k, {
  bool sideGlass = true,
}) => {
  'ornament': s.ornament.name,
  'curtains': {
    'style': s.curtains.name,
    'place': s.curtains == Curtains.none
        ? null
        : (curtainRun(c, sideGlass: sideGlass) == null ? 'back' : 'sides'),
    'color': k.curtain,
  },
};

/// A texel's own little number, 0..1, repeating every 32 (bouclé loops,
/// fur strands, flecks).
double _hash(int x, int y) {
  var h = (x & 31) * 374761393 + (y & 31) * 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// Little prints in the quilted motifs' diamonds: a star, a heart.
const _star = ['..#..', '.###.', '#####', '.###.', '#.#.#'];
const _heart = ['.#.#.', '#####', '#####', '.###.', '..#..'];

/// A tartan's sett across 32 threads: 0 the ground ('seat2'), 1 the wide
/// bands ('seat'), 2 the fine lines ('seat3').
int _sett(int i) {
  final t = i & 31;
  if (t < 8) return 1;
  if (t == 11 || t == 26) return 2;
  if (t >= 17 && t < 20) return 1;
  return 0;
}

/// The fur's light and dark over its tile, -1..1 (32 x 32, repeating).
/// Tufts lie over each other like thatch, each a fan of strands of
/// their own lengths: deep in the pile at its root, standing proud and
/// catching the light at its ragged tip, which lies over the roots of
/// the tufts below. Fine strands are combed down every tuft.
final Float32List _furLight = () {
  const n = 32, cols = 6, rows = 9, reach = 3;
  // The tufts: where each is rooted, which way it lies (off straight
  // down: a slow swirl over the tile and its own lean), how long and
  // wide it is, how it curls and how proud it stands.
  final tufts = <List<double>>[
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < cols; c++)
        () {
          final rx =
              (c + 0.5 + (_hash(c, r + 11) - 0.5) * 0.9 + (r.isOdd ? 0.5 : 0)) *
              n /
              cols;
          final ry = (r + 0.5 + (_hash(c + 7, r) - 0.5) * 0.9) * n / rows;
          const tau = 2 * math.pi;
          final swirl =
              0.5 *
              (math.sin(tau * rx / n + 1.3 * math.sin(tau * ry / n)) +
                  0.6 * math.sin(tau * (ry / n * 2 + rx / n) + 2.1));
          return [
            rx,
            ry,
            swirl + (_hash(c + 3, r + 5) - 0.5) * 1.1,
            6 + _hash(c + 13, r + 2) * 3.5,
            3.3 + (_hash(c + 5, r + 17) - 0.5) * 1.6,
            (_hash(c + 9, r + 21) - 0.5) * 0.6,
            _hash(c + 19, r + 23),
          ];
        }(),
  ];
  // The tuft on top at each texel: how high it stands there, how far
  // along it (0 its root, 1 its strand's tip) and which way it runs.
  final height = Float32List(n * n)..fillRange(0, n * n, -0.3);
  final along = Float32List(n * n)..fillRange(0, n * n, -1);
  final lie = Float32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      for (final (t, [rx, ry, th, len, wide, curl, proud]) in tufts.indexed) {
        final dx = (x + 0.5 - rx + n / 2) % n - n / 2;
        final dy = (y + 0.5 - ry + n / 2) % n - n / 2;
        final ux = math.sin(th), uy = math.cos(th);
        final s = (dx * ux + dy * uy) / len;
        if (s < -0.15 || s > 1) continue;
        final sc = math.max(s, 0.0);
        final w = dx * uy - dy * ux - curl * len * sc * sc;
        // Each strand across the tuft has its own length: a ragged tip.
        final j = (w + 8).floor();
        final end = 0.62 + 0.38 * _hash(t * 5 + j, t + j * 3);
        if (sc > end) continue;
        final q = sc / end;
        final half =
            wide *
                math.sqrt(1 - math.pow(q, 2.2)) *
                (s >= 0 ? 1 : 1 + s / 0.15) +
            0.2;
        if (w.abs() > half) continue;
        final z =
            proud * 0.25 + q + 0.25 * math.sqrt(1 - (w / half) * (w / half));
        if (z > height[i]) {
          height[i] = z;
          along[i] = q;
          lie[i] = th + 2 * curl * sc;
        }
      }
    }
  }
  // Strands: the texels' own numbers, run together up and down the lie
  // of the fur.
  final strands = Float32List(n * n);
  var mean = 0.0;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      var sum = 0.0, weight = 0.0;
      for (final way in const [-1, 1]) {
        var px = x + 0.5, py = y + 0.5;
        for (var k = 0; k <= reach; k++) {
          if (way == -1 || k > 0) {
            final w = 1 - k / (reach + 1);
            sum += _hash(px.floor(), py.floor()) * w;
            weight += w;
          }
          final a = lie[(py.floor() & 31) * n + (px.floor() & 31)];
          px += way * math.sin(a);
          py += way * math.cos(a);
        }
      }
      mean += strands[y * n + x] = sum / weight;
    }
  }
  mean /= n * n;
  var spread = 0.0;
  for (final v in strands) {
    spread += (v - mean) * (v - mean);
  }
  spread = math.sqrt(spread / (n * n));
  const bell = [1, 4, 6, 4, 1];
  final light = Float32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      // Soft shade in the hollows: lower than what is round it.
      var round = 0.0;
      for (var b = -2; b <= 2; b++) {
        for (var a = -2; a <= 2; a++) {
          round +=
              bell[a + 2] *
              bell[b + 2] *
              height[((y + b) & 31) * n + ((x + a) & 31)];
        }
      }
      final hollow = (height[i] - round / 256).clamp(-1.6, 1.2);
      // Dark at the root, bright at the tip.
      final q = along[i];
      final rise = q < 0 ? -0.5 : q * q * (3 - 2 * q) - 0.5;
      final strand = ((strands[i] - mean) / spread / 2.2).clamp(-1, 1);
      light[i] = (0.18 * hollow + rise + 0.25 * strand).clamp(-1, 1).toDouble();
    }
  }
  return light;
}();

/// Long fluffy fur in [base] (the owner's shag-fur van photos): ragged
/// tufts lying thick over each other, bright at their tips and soft and
/// deep at their roots, fine strands down them.
int _fur(int base, int tx, int ty, int x, int y) {
  final v = grain('foam_teal').tint(base, x, y, 0.05);
  final t = _furLight[(ty & 31) * 32 + (tx & 31)];
  // (Dark fur shows its tufts by their shine, pale fur by its shade,
  // and the palest keeps its shade light: clean, not grey.)
  final lum =
      (((base >> 16) & 255) * 0.3 +
          ((base >> 8) & 255) * 0.59 +
          (base & 255) * 0.11) /
      255;
  if (t > 0) return mix(v, _white, t * (lum < 0.3 ? 0.55 : 0.8));
  final deep = 0.5 - 0.2 * ((lum - 0.7) / 0.2).clamp(0, 1);
  return shade(v, 1 + t * deep);
}

/// The shag fur's texel in [base] (the seat cover's: a shag carpet, a
/// teddy).
int furAt(int base, int tx, int ty, int x, int y) => _fur(base, tx, ty, x, y);

/// A seat panel's texel in the cover [c]: ([tx], [ty]) in the tile
/// (0..31, repeating), ([x], [y]) on the page (the grain's place).
int coverAt(SeatCover c, CabinColors k, int tx, int ty, int x, int y) {
  final s2 = k.seat2, s3 = k.seat3;
  switch (c) {
    case SeatCover.plain:
      final v = grain('vinyl').tint(s2, x, y, 0.14);
      final row = ty % 6;
      return row == 0 ? shade(v, 0.66) : (row == 1 ? mix(v, _white, 0.12) : v);
    case SeatCover.velour:
      final v = grain('jersey_brushed_brown').tint(s2, x, y, 0.2);
      final col = tx % 8;
      return col == 0
          ? shade(v, 0.7)
          : (col == 1 ? mix(v, _white, 0.1) : (col == 7 ? shade(v, 0.88) : v));
    case SeatCover.corduroy:
      final v = grain('rib_navy').tint(s2, x, y, 0.12);
      final col = tx % 3;
      return col == 0 ? shade(v, 0.72) : (col == 1 ? mix(v, _white, 0.1) : v);
    case SeatCover.quilted:
      final v = grain('leather').tint(s2, x, y, 0.1);
      final a = (tx + ty) % 8, b = ((tx - ty) % 8 + 8) % 8;
      if (a == 0 || b == 0) return shade(v, 0.6);
      if (a == 1 || b == 1) return mix(v, _white, 0.16);
      if (a == 7 || b == 7) return shade(v, 0.86);
      return v;
    case SeatCover.check:
      final g = grain('jersey_dark_b');
      final v = tx % 8 < 4, h = ty % 8 < 4;
      var col = v && h
          ? k.seat
          : (v || h ? mix(k.seat, s2, dither(tx, ty, 0.5) ? 0.75 : 0.4) : s2);
      if (tx % 16 == 6 || ty % 16 == 6) col = mix(col, k.accent, 0.8);
      return g.tint(col, x, y, 0.14);
    case SeatCover.leather:
      // Smooth hide, a sheen down the middle, a welted seam every 16.
      final v = grain('leather').tint(s2, x, y, 0.1);
      final row = ty % 16;
      if (row == 0) return shade(v, 0.58);
      if (row == 1) return mix(v, _white, 0.18);
      if (row == 15) return shade(v, 0.84);
      final mid = (tx % 32 - 15.5).abs();
      return mid < 6 ? mix(v, _white, 0.06) : v;
    case SeatCover.pleated:
      // Rolls 8 high: a stitched groove, the roll lit on top, shaded
      // underneath.
      final v = grain('leather').tint(s2, x, y, 0.1);
      final row = ty % 8;
      if (row == 0) return tx.isEven ? shade(v, 0.5) : shade(v, 0.66);
      if (row == 1) return mix(v, _white, 0.2);
      if (row == 2) return mix(v, _white, 0.1);
      if (row == 6) return shade(v, 0.88);
      if (row == 7) return shade(v, 0.74);
      return v;
    case SeatCover.tufted:
      // Diamonds 16 across, puffed: brighter to the middle, creased
      // along the lines, a deep button where they cross.
      final v = grain('leather').tint(s2, x, y, 0.1);
      final a = (tx + ty) % 16, b = ((tx - ty) % 16 + 16) % 16;
      final d = math.min(math.min(a, 16 - a), math.min(b, 16 - b));
      final bx = (tx + 4) % 8 - 4, by = (ty + 4) % 8 - 4;
      final onButton =
          ((tx + 4) ~/ 8 + (ty + 4) ~/ 8).isEven && bx.abs() + by.abs() <= 1;
      if (onButton) return bx == 0 && by == 0 ? shade(v, 0.35) : shade(v, 0.6);
      if (d == 0) return shade(v, 0.62);
      if (d == 1) return shade(v, 0.84);
      if (d >= 5) return mix(v, _white, 0.12);
      if (d >= 3) return mix(v, _white, 0.05);
      return v;
    case SeatCover.suede:
      final v = grain('jersey_brushed_brown').tint(s2, x, y, 0.1);
      // The nap brushed one way: faint lighter streaks.
      final h = _hash(tx ~/ 3, ty);
      return h > 0.82 ? mix(v, _white, 0.07) : (h < 0.1 ? shade(v, 0.92) : v);
    case SeatCover.boucle:
      // Nubbly loops: bright and dark knots in a soft ground, a few
      // flecks in the pattern colour.
      final v = grain('foam_teal').tint(s2, x, y, 0.16);
      final h = _hash(tx, ty), n = _hash(tx + 1, ty + 1);
      if (h > 0.93) return mix(v, s3, 0.7);
      if (h > 0.66 && n > 0.4) return mix(v, _white, 0.2);
      if (h < 0.2) return shade(v, 0.8);
      return v;
    case SeatCover.shag:
      return _fur(s2, tx, ty, x, y);
    case SeatCover.sportCloth:
      // Fine woven cloth, flecked in the pattern colour, channels 8
      // across.
      final v = grain('jersey_dark_b').tint(s2, x, y, 0.16);
      final col = tx % 8;
      if (col == 0) return shade(v, 0.66);
      if (col == 1) return mix(v, _white, 0.1);
      final h = _hash(tx, ty);
      if (h > 0.88) return mix(v, s3, 0.75);
      if (h < 0.08) return mix(v, _white, 0.3);
      return v;
    case SeatCover.tweed:
      // Herringbone: columns of twill 4 wide, each leaning the other way,
      // a light thread and a dark one (the pattern colour in it).
      final band = (tx & 31) ~/ 4;
      final d = band.isEven ? tx % 4 : 3 - tx % 4;
      final on = (ty + d) % 4 < 2;
      final c = on ? mix(s2, _white, 0.12) : mix(shade(s2, 0.58), s3, 0.25);
      return grain('jersey_dark_b').tint(c, x, y, 0.07);
    case SeatCover.tartan:
      // Warp and weft in the same sett, a 2/2 twill: where the bands
      // cross they darken.
      final warp = _sett(tx), weft = _sett(ty);
      int colour(int t) => t == 1 ? k.seat : (t == 2 ? s3 : s2);
      final over = (tx + ty) % 4 < 2;
      var c = colour(over ? warp : weft);
      if (warp == 1 && weft == 1) c = shade(k.seat, 0.78);
      if (warp != weft && warp != 0 && weft != 0) {
        c = mix(colour(warp), colour(weft), over ? 0.3 : 0.7);
      }
      return grain('jersey_dark_b').tint(c, x, y, 0.14);
    case SeatCover.zebra:
      // Wavy stripes 8 apart, each swelling and thinning down the seat.
      final t = 2 * math.pi * (ty & 31) / 32;
      final wave = 1.6 * math.sin(2 * t) + 1.2 * math.sin(t + 1.1);
      final width = 2.6 + math.sin(3 * t + tx * 0.2);
      final u = ((tx + wave + (ty & 31) * 0.25) % 8 + 8) % 8;
      final c = u < width ? s3 : s2;
      return grain('jersey_dark_b').tint(c, x, y, 0.14);
    case SeatCover.harlequin:
      // Diamonds 8 across in the two colours, a fine check in the pale
      // ones, a thread between them.
      final a = (tx + ty) % 8, b = ((tx - ty) % 8 + 8) % 8;
      final cell = ((tx + ty) ~/ 8 + (tx - ty + 32) ~/ 8).isEven;
      var c = cell ? s3 : s2;
      if (!cell && (tx + ty).isEven) c = mix(s2, s3, 0.22);
      if (a == 0 || b == 0) c = mix(c, shade(s2, 0.5), 0.5);
      return grain('jersey_dark_b').tint(c, x, y, 0.14);
    case SeatCover.stripes:
      // Pleats 8 across, a stripe in the pattern colour down each.
      final col = tx % 8;
      final c = col >= 3 && col <= 4 ? s3 : s2;
      final v = grain('vinyl').tint(c, x, y, 0.12);
      if (col == 0) return shade(v, 0.62);
      if (col == 1) return mix(v, _white, 0.14);
      if (col == 7) return shade(v, 0.86);
      return v;
    case SeatCover.motifs:
      // Soft quilting 16 across; a little star or heart printed in the
      // middle of each diamond.
      final v = grain('vinyl').tint(s2, x, y, 0.08);
      final a = (tx + ty) % 16, b = ((tx - ty) % 16 + 16) % 16;
      // The diamonds' middles: (8, 0) and (0, 8) in each 16.
      final mx = (tx + 4) % 8 - 4, my = (ty + 4) % 8 - 4;
      final cx = (tx + 4) ~/ 8, cy = (ty + 4) ~/ 8;
      if ((cx + cy).isOdd && mx.abs() <= 2 && my.abs() <= 2) {
        final art = (cx ~/ 2 + cy ~/ 2).isEven ? _star : _heart;
        if (art[my + 2][mx + 2] == '#') {
          return grain('vinyl').tint(s3, x, y, 0.06);
        }
      }
      if (a == 0 || b == 0) return shade(v, 0.7);
      if (a == 1 || b == 1) return mix(v, _white, 0.18);
      return v;
  }
}

/// A seat's sides and bolsters in [sides] round the cover [c].
int _bolsterAt(
  SeatSides sides,
  SeatCover c,
  CabinColors k,
  int tx,
  int ty,
  int x,
  int y,
) {
  switch (SeatSides.resolve(sides, c)) {
    case SeatSides.match:
      // A whole-seat cloth: its own pattern right round.
      return coverAt(c, k, tx, ty, x, y);
    case SeatSides.vinyl:
      return grain('vinyl').tint(k.seat, x, y, 0.14);
    case SeatSides.leather:
      return grain('leather').tint(k.seat, x, y, 0.12);
    case SeatSides.suede:
      final v = grain('jersey_brushed_brown').tint(k.seat, x, y, 0.1);
      return _hash(tx ~/ 3, ty) > 0.82 ? mix(v, _white, 0.07) : v;
    case SeatSides.cloth:
      return grain('jersey_dark_b').tint(k.seat, x, y, 0.14);
    case SeatSides.velour:
      return grain('jersey_brushed_brown').tint(k.seat, x, y, 0.2);
    case SeatSides.corduroy:
      final v = grain('rib_navy').tint(k.seat, x, y, 0.12);
      return tx % 3 == 0 ? shade(v, 0.76) : v;
  }
}

/// The interior parts' page for [s] in the colours [k].
/// Paints the curtains' cloth and a dash ornament's tiles on [page]
/// (only a car with them carries them).
void paintCabinExtras(CabinPage page, InteriorSpec s, CabinColors k) {
  if (s.curtains != Curtains.none) {
    final cloth = grain('jersey_dark_b');
    // Pleats: light on each fold's crest, dark in its valley; a hem.
    const fold = [1.12, 1.05, 0.96, 0.84, 0.72, 0.84, 0.96, 1.05];
    page.fill(CabinAtlas.curtain, (x, y, tx, ty) {
      final c = shade(cloth.tint(k.curtain, x, y, 0.1), fold[tx % 8]);
      if (ty == 14) return mix(c, _white, 0.4);
      return ty == 15 ? shade(c, 0.7) : c;
    });
  }
  switch (s.ornament) {
    case DashOrnament.none || DashOrnament.charm || DashOrnament.airHorns:
      break;
    case DashOrnament.helmet:
      final enamel = grain('enamel');
      // The shell: a stripe over the top, edged.
      page.fill(CabinAtlas.shell, (x, y, tx, ty) {
        final c = enamel.tint(k.accent, x, y, 0.06);
        if (tx == 3 || tx == 4) return 0xFFF4F1E6;
        return tx == 2 || tx == 5 ? shade(c, 0.55) : c;
      });
      // The visor: dark, a glint across its top.
      page.fill(CabinAtlas.visor, (x, y, tx, ty) {
        if (ty == 1 && tx > 0 && tx < 5) return 0xFF8A98A8;
        return ty == 0 || ty == 7 ? 0xFF0C0D10 : 0xFF1C2028;
      });
    case DashOrnament.figure:
      const coat = 0xFFC8935A, dark = 0xFF2A1C14;
      final fur = grain('carpet');
      page.fill(CabinAtlas.dogCoat, (x, y, tx, ty) {
        // (A collar in the accent colour round its top.)
        if (ty == 0) return k.accent;
        return fur.tint(coat, x, y, 0.12);
      });
      // Its face: two eyes, a pale muzzle, a nose.
      page.fill(CabinAtlas.dogFace, (x, y, tx, ty) {
        if (ty == 2 && (tx == 1 || tx == 6)) return dark;
        if (ty >= 4 && ty <= 6 && tx >= 2 && tx <= 5) {
          if (ty == 4 && (tx == 3 || tx == 4)) return dark;
          return ty == 6 && (tx == 3 || tx == 4) ? 0xFFB04A4A : 0xFFF0E2C8;
        }
        return fur.tint(coat, x, y, 0.12);
      });
  }
}

Uint32List paintCabin(InteriorSpec s, CabinColors k) {
  final page = CabinPage();
  final plastic = grain('plastic'), rubber = grain('rubber');
  final chrome = grain('chrome'), leather = grain('leather');
  final dash = shade(k.interior, 0.62);

  page.fill(CabinAtlas.seat, (x, y, tx, ty) {
    return _bolsterAt(s.sides, s.cover, k, tx, ty, x, y);
  });
  page.fill(CabinAtlas.insert, (x, y, tx, ty) {
    final c = coverAt(s.cover, k, tx, ty, x, y);
    // The panel's seam (lost in long fur).
    if (s.cover == SeatCover.shag) return c;
    return tx == 0 || ty == 0 || tx == 31 || ty == 31 ? shade(c, 0.62) : c;
  });

  // Mats.
  page.fill(CabinAtlas.mat, (x, y, tx, ty) {
    final edge = tx == 0 || ty == 0 || tx == 15 || ty == 15;
    switch (s.mats) {
      case Mats.plain:
        final c = rubber.tint(0xFF26272B, x, y, 0.1);
        if (edge) return shade(c, 1.5);
        return ty % 3 == 0 ? shade(c, 0.6) : c;
      case Mats.chequer:
        if (edge) return 0xFF141416;
        final on = ((tx - 1) ~/ 2 + (ty - 1) ~/ 2).isEven;
        return rubber.tint(on ? 0xFF1B1B1F : k.accent, x, y, 0.08);
    }
  });

  // A dial: a pale ring, ticks round it, a needle. No numbers.
  page.fill(CabinAtlas.gauge, (x, y, tx, ty) {
    final dx = tx - 7.5, dy = ty - 7.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (q > 7.6) return plastic.tint(0xFF1A1A1E, x, y, 0.08);
    if (q > 6.4) return 0xFFC8CCD2;
    if (q < 1.2) return 0xFF6A6E74;
    final a = math.atan2(dy, dx);
    // Ticks: every 45 degrees but straight down.
    if (q > 4.4) {
      final step = (a / (math.pi / 4)).round();
      final off = (a - step * math.pi / 4).abs() * q;
      if (off < 0.6 && step != 2) return 0xFFE8ECF0;
    }
    // The needle: up and to the left.
    final along = (-dx - dy) / math.sqrt2, across = (dx - dy) / math.sqrt2;
    if (along > 0 && along < 5 && across.abs() < 0.7) return 0xFFF06020;
    return 0xFF101014;
  });

  // A screen: a map (roads, a route, where the car is), four keys.
  page.fill(CabinAtlas.screen, (x, y, tx, ty) {
    if (tx == 0 || ty == 0 || tx == 31 || ty == 15) return 0xFF0C0C10;
    if (ty >= 12) {
      final key = (tx - 3) % 7;
      return tx > 2 && tx < 30 && key < 4 && ty < 15
          ? (tx < 9 ? k.accent : 0xFF5A6472)
          : 0xFF16181E;
    }
    if (tx == ty + 9 || tx == ty + 10) return 0xFF6FE0D0;
    if ((tx - 14).abs() <= 1 && (ty - 5).abs() <= 1) return 0xFFFFF4C0;
    if (ty == 8 || tx == 7 || tx == 24) return 0xFF34506A;
    if (ty == 3 && tx > 12) return 0xFF34506A;
    return 0xFF14283C;
  });

  // A cage: the body's paint on steel.
  page.swatch(CabinAtlas.cage, grain('enamel'), shade(k.body, 0.94), 0.05);

  // Webbing: woven, stitched along both edges; a buckle.
  page.fill(CabinAtlas.belt, (x, y, tx, ty) {
    final c = grain('jersey_dark_b').tint(k.accent, x, y, 0.12);
    if (ty == 0 || ty == 7) return shade(c, 0.6);
    if ((ty == 2 || ty == 5) && tx.isEven) return mix(c, _white, 0.35);
    return c;
  });
  page.fill(CabinAtlas.buckle, (x, y, tx, ty) {
    if (tx == 0 || ty == 0 || tx == 7 || ty == 7) return 0xFF5A5E64;
    if (tx >= 3 && tx <= 4 && ty >= 2 && ty <= 5) return 0xFFC8302C;
    return chrome.tint(0xFFC4C8CE, x, y, 0.16);
  });
  page.fill(CabinAtlas.charm, (x, y, tx, ty) {
    return (tx + ty).isEven ? mix(k.accent, _white, 0.3) : k.accent;
  });

  // The steering wheel.
  page.fill(CabinAtlas.grip, (x, y, tx, ty) {
    switch (s.wheel) {
      case SteeringWheel.thinRetro:
        final c = grain('board').tint(0xFF8A5630, x, y, 0.2);
        return ty % 5 == 0 ? shade(c, 0.72) : c;
      case SteeringWheel.smallRace:
        return grain('jersey_brushed_brown').tint(0xFF2A2A30, x, y, 0.22);
      case SteeringWheel.deepDish:
        final c = leather.tint(0xFF1E1E22, x, y, 0.14);
        return tx % 4 == 0 && ty.isEven ? mix(c, k.accent, 0.7) : c;
      case SteeringWheel.twoSpoke || SteeringWheel.threeSpoke:
        final c = leather.tint(0xFF26262B, x, y, 0.14);
        return ty % 8 == 0 ? mix(c, _white, 0.18) : c;
    }
  });
  page.fill(CabinAtlas.spoke, (x, y, tx, ty) {
    final slot = ty >= 3 && ty <= 4;
    switch (s.wheel) {
      case SteeringWheel.twoSpoke:
        final c = plastic.tint(mix(dash, _white, 0.14), x, y, 0.1);
        return ty == 0 ? mix(c, _white, 0.2) : c;
      case SteeringWheel.threeSpoke:
        return grain('gunmetal').tint(0xFF3A3C42, x, y, 0.14);
      case SteeringWheel.deepDish:
        if (slot && tx % 4 == 2) return _hole;
        return chrome.tint(0xFFC4C8CE, x, y, 0.16);
      case SteeringWheel.smallRace:
        if (slot && tx % 4 == 2) return 0xFF6A6E74;
        return grain('gunmetal').tint(0xFF24262A, x, y, 0.12);
      case SteeringWheel.thinRetro:
        if (slot && tx > 2 && tx < 13) return _hole;
        return chrome.tint(0xFFC4C8CE, x, y, 0.16);
    }
  });
  page.fill(CabinAtlas.boss, (x, y, tx, ty) {
    if (s.wheel == SteeringWheel.thinRetro ||
        s.wheel == SteeringWheel.deepDish) {
      final c = chrome.tint(0xFFC4C8CE, x, y, 0.16);
      return ty == 0 || ty == 7 ? shade(c, 0.6) : c;
    }
    final c = plastic.tint(mix(dash, _white, 0.1), x, y, 0.1);
    return ty == 0 ? mix(c, _white, 0.22) : c;
  });

  // The swatches.
  page.swatch(CabinAtlas.dark, plastic, dash, 0.1);
  page.swatch(CabinAtlas.chrome, chrome, 0xFFC4C8CE, 0.16);
  page.swatch(CabinAtlas.carpet, grain('carpet'), shade(k.interior, 0.55), 0.2);
  page.swatch(CabinAtlas.knob, plastic, 0xFF1A1A1E, 0.1);
  page.fill(CabinAtlas.board, (x, y, tx, ty) {
    final c = rubber.tint(mix(shade(k.interior, 0.5), 0xFF26272B, 0.5), x, y);
    return ty % 4 == 0 ? shade(c, 0.6) : (ty % 4 == 1 ? shade(c, 1.25) : c);
  });
  page.fill(CabinAtlas.runner, (x, y, tx, ty) {
    final c = chrome.tint(0xFFA4A8AE, x, y, 0.14);
    return ty >= 3 && ty <= 4 && tx % 4 < 2 ? _hole : c;
  });
  page.fill(CabinAtlas.pedal, (x, y, tx, ty) {
    final c = rubber.tint(0xFF1C1C20, x, y, 0.08);
    return ty % 3 == 0 ? shade(c, 0.6) : c;
  });

  // A grey box's dash (right-hand drive; left-hand drive shows it
  // mirrored): a glovebox, vents and heater slides, two dials.
  page.fill(CabinAtlas.dash, (x, y, tx, ty) {
    final c = plastic.tint(dash, x, y, 0.1);
    if (ty == 0) return mix(c, _white, 0.1);
    if (tx >= 5 && tx <= 24 && ty >= 4 && ty <= 13) {
      if (tx == 5 || tx == 24 || ty == 4 || ty == 13) return shade(dash, 0.6);
    }
    if (tx >= 27 && tx <= 36) {
      if (ty >= 2 && ty <= 4) return ty == 3 ? shade(dash, 0.7) : _hole;
      if (ty == 7) return tx.isEven ? 0xFFB8BCC0 : _hole;
    }
    if (tx >= 39 && tx <= 59 && ty >= 2 && ty <= 11) {
      for (final cx in [44.0, 54.0]) {
        final dx = tx - cx, dy = ty - 6.5;
        final q = math.sqrt(dx * dx + dy * dy);
        if (q < 3.1) {
          if ((dx - dy).abs() < 0.6 && dx <= 0 && dy <= 0) return 0xFFF06020;
          return 0xFF101014;
        }
        if (q < 4) return 0xFFD8DCE0;
      }
      return 0xFF1A1A1E;
    }
    return c;
  });
  return page.px;
}

/// The door card on the body's page: trim vinyl, a panel in the seat
/// cover, the armrest with its pull, the winder, a pocket.
void paintDoorCard(Page page, InteriorSpec s, CabinColors k) {
  final vinyl = grain('vinyl'), plastic = grain('plastic');
  final card = mix(k.interior, _white, 0.04);
  final t = Atlas.doorCard;
  page.fill(t, (x, y, u, v) {
    final tx = x - t.x.toInt(), ty = y - t.y.toInt();
    var c = vinyl.tint(card, x, y, 0.12);
    if (ty < 4) return plastic.tint(shade(k.interior, 0.62), x, y, 0.1);
    if (ty > 4 && ty < 11 && tx > 3 && tx < 44) {
      c = ty == 5 || ty == 10 || tx == 4 || tx == 43
          ? shade(coverAt(s.cover, k, tx, ty, x, y), 0.62)
          : coverAt(s.cover, k, tx, ty, x, y);
    }
    if (ty >= 11 && ty <= 13 && tx > 9 && tx < 41) {
      c = ty == 11 ? mix(k.seat, _white, 0.2) : shade(k.seat, 0.6);
    }
    if (ty == 12 && tx > 24 && tx < 34) c = _hole;
    if ((tx - 14).abs() < 2 && (ty - 16).abs() < 2) c = shade(card, 0.5);
    if (tx == 14 && ty == 16) c = 0xFFB8BCC0;
    if (ty == 19 && tx > 5 && tx < 42) c = shade(card, 0.5);
    if (ty > 19 && tx > 5 && tx < 42) c = shade(c, 0.84);
    return c;
  });
}
