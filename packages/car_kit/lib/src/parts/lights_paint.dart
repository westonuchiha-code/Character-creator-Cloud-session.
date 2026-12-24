/// The lamps lit: the car's lit page and the interior parts' lit page,
/// each a copy of its page with the lamps' tiles painted as they look
/// switched on (made once with the car, never a frame). A lamp piece
/// shows its tile from one page or the other (lights.dart). And the
/// underglow's two tiles on the car's page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../geometry.dart';
import '../paint/cabin_page.dart';
import '../paint/page.dart';
import '../paint/tiles.dart';
import 'back_fit_paint.dart' show litBulbs;
import 'kit.dart';

const _white = 0xFFFFFFFF;

/// The colour each lamp lights in (the game data's too): a headlamp's
/// warm white, a fog lamp's yellow, an indicator's amber, a tail's red,
/// a reverse lamp's white.
const headLight = 0xFFFFF2D6,
    fogYellow = 0xFFFFD23C,
    indicatorAmber = 0xFFFFA628,
    tailRed = 0xFFFF2A18,
    reverseWhite = 0xFFF4F6FF;

/// The dials' backlight.
const dialGlow = 0xFF7CF0D0;

int _lum(int c) => ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 5 + (c & 255) * 2);

/// How bright [c] is, 0..1.
double _bright(int c) => _lum(c) / 2550;

/// A texel of a lamp lit in [light]: the brighter it was (the bulb, the
/// reflector's middle), the nearer white hot (by up to [hot]); dark
/// texels (a rim, a frame, a panel) stay dark, lit a little by the lamp
/// beside them.
int _glow(int c, int light, {double floor = 0.5, double hot = 0.55}) {
  final b = _bright(c);
  if (b < 0.2) return mix(c, light, 0.25);
  final k = floor + (1 - floor) * ((b - 0.2) / 0.8).clamp(0.0, 1.0);
  return mix(shade(light, k), _white, math.pow(k, 4) * hot);
}

/// How near white a lit red lamp's hottest texel goes, and how bright
/// its dimmest is: a red lamp lit is a deeper, brighter red than unlit,
/// never paler (white in it reads pink); only a small warm core.
const _redHot = 0.04, _redFloor = 0.96;

/// The underglow's tiles on [page] (both pages carry them): a frosted
/// tube, pale on top and darker under (the lit page's is bright: its
/// surface gives the colour), and the fall of its light on the ground:
/// white fading out across the tile, premultiplied.
void paintGlowTiles(Page page) {
  final tube = Atlas.glowTube;
  page.fill(tube, (x, y, u, v) => mix(0xFFD2D8DE, 0xFF4A5056, v));
  final fade = Atlas.glowFade;
  for (var y = fade.y.toInt(); y < fade.y + fade.h; y++) {
    for (var x = fade.x.toInt(); x < fade.x + fade.w; x++) {
      final u = (x + 0.5 - fade.x) / fade.w;
      final a = (math.pow(1 - u, 1.7) * 0.9 * 255).round().clamp(0, 255);
      page.px[y * pageTexels + x] = a << 24 | a << 16 | a << 8 | a;
    }
  }
}

/// The car's lit page: [page] with [k]'s lamps, the roof lamps, the
/// dash's dials and the underglow's tube lit.
Uint32List litPage(Uint32List page, KitSpec k) {
  final lit = Page(Uint32List.fromList(page));
  int at(int x, int y) => page[y * pageTexels + x];

  // The headlamp: its beam warm white, its indicator amber (a twin set's
  // both lamps white).
  final head = Atlas.head;
  final hx = head.x.toInt();
  final film = k.covers == LightCovers.yellow;
  lit.fill(head, (x, y, u, v) {
    final tx = x - hx;
    final amber = switch (k.headlights) {
      Headlights.rect ||
      Headlights.slant ||
      Headlights.popUp ||
      Headlights.slim => tx < 9,
      Headlights.roundSingle ||
      Headlights.square ||
      Headlights.roundPod ||
      Headlights.roundEyes ||
      Headlights.frogEye ||
      Headlights.cutIn ||
      Headlights.boxFour => tx >= 16,
      Headlights.roundTwin => false,
    };
    final c = at(x, y);
    if (amber) return _glow(c, indicatorAmber);
    // (A yellow film colours it by itself: it is a filter before it.)
    return _glow(c, film ? 0xFFFFF0C0 : headLight, floor: 0.7);
  });

  // The taillamp: each of its lamps in its own colour (rows, or a round
  // lamp's ring and middle), the chrome round a clear lamp's bulb taking
  // the bulb's colour.
  final tail = Atlas.tail;
  final tx0 = tail.x.toInt(), ty0 = tail.y.toInt();
  lit.fill(tail, (x, y, u, v) {
    final tx = x - tx0, ty = y - ty0;
    final int light;
    if (k.taillights == Taillights.round) {
      final upper = ty < 12;
      final dx = tx + 0.5 - 8, dy = (upper ? ty : ty - 12) + 0.5 - 6;
      final q = math.sqrt(dx * dx + dy * dy);
      light = upper ? tailRed : (q < 2.6 ? reverseWhite : indicatorAmber);
    } else {
      light = ty < 7 ? indicatorAmber : (ty < 18 ? tailRed : reverseWhite);
    }
    final c = at(x, y);
    // A frame between them stays dark.
    if (k.taillights != Taillights.round && (ty == 7 || ty == 18)) {
      return shade(light, 0.35);
    }
    if (light == tailRed) {
      return _glow(c, light, floor: _redFloor, hot: _redHot);
    }
    return _glow(c, light, floor: 0.8);
  });

  // The fog lamps and the roof lamps.
  final fogLight = k.fogs == FogLamps.roundYellow ? fogYellow : headLight;
  for (final (t, light) in [
    (Atlas.fog, fogLight),
    (Atlas.roofLamp, headLight),
  ]) {
    lit.fill(t, (x, y, u, v) => _glow(at(x, y), light, floor: 0.72));
  }

  // The dash's dials: backlit faces, glowing rings and ticks, the
  // needles bright.
  _litDials(lit.px, pageTexels, Atlas.dash);

  // The underglow's tube: bright, nearly white (its surface gives the
  // colour).
  final tube = Atlas.glowTube;
  lit.fill(tube, (x, y, u, v) => mix(_white, 0xFFC4C4C4, v * 0.8));
  return lit.px;
}

/// The interior parts' lit page: [page] with the dials, the gauge pod's
/// dials and the screen lit.
Uint32List litCabinPage(Uint32List page) {
  final lit = CabinPage(Uint32List.fromList(page));
  int at(int x, int y) => page[y * cabinTexels + x];
  _litDials(lit.px, cabinTexels, CabinAtlas.dash);
  lit.fill(CabinAtlas.gauge, (x, y, tx, ty) {
    final c = at(x, y);
    final dx = tx - 7.5, dy = ty - 7.5;
    final q = math.sqrt(dx * dx + dy * dy);
    // (The pod's plastic round the dial: in the dials' glow.)
    if (q > 7.6) return shade(c, 0.5);
    return _dial(c);
  });
  lit.fill(CabinAtlas.screen, (x, y, tx, ty) {
    final c = at(x, y);
    return mix(c, _white, _bright(c) * 0.3 + 0.08);
  });
  litBulbs(lit);
  return lit.px;
}

/// A dial's texel lit from behind: its face a deep blue-green, its pale
/// marks glowing, the needle hot.
int _dial(int c) {
  final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
  // The needle (orange).
  if (r > 180 && g < 140 && b < 80) return 0xFFFF7A3A;
  final l = _bright(c);
  if (l > 0.55) return mix(dialGlow, _white, (l - 0.55) * 1.2);
  if (l < 0.12) return 0xFF0E2A2C;
  return mix(0xFF0E2A2C, dialGlow, 0.45);
}

/// The dials of a dash tile [t] on a page [px] ([size] square) lit (the
/// columns cut out as their lamp: the dials' box, rows 2 to 11, and the
/// dash's plastic round it, in their glow).
void _litDials(Uint32List px, int size, Tex t) {
  final x0 = t.x.toInt() + dashDials.first.toInt();
  final x1 = t.x.toInt() + dashDials.last.toInt();
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    final ty = y - t.y.toInt();
    for (var x = x0; x < x1; x++) {
      final c = px[y * size + x];
      px[y * size + x] = to15(
        ty >= 2 && ty <= 11 ? _dial(c) : mix(shade(c, 0.5), dialGlow, 0.08),
      );
    }
  }
}
