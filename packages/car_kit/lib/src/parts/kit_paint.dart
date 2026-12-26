/// The kit's tiles on the car's page: the headlamp, the taillamp and the
/// grille as their styles draw them, the fog lamps' lens, the accent
/// colour, a steel tread plate, a chromed bar, a pipe's heat tint and a
/// winch's cable. A lamp's tile is what is behind its glass (reflector,
/// flutes, bulbs); the glass is a clear lens before it and the lamp's
/// depth is modelled (parts/kit_build.dart). Nothing here is lettering
/// or a badge.
library;

import 'dart:math' as math;

import '../paint/page.dart';
import '../paint/tiles.dart';
import 'kit.dart';

const _white = 0xFFFFFFFF, _amber = 0xFFF2A030, _red = 0xFFC8281C;
const _hole = 0xFF131317, _rim = 0xFF8A9098;

/// A grey box's grey (its kit parts' paint).
const _greyBody = 0xFFB4B4B8;

/// Paints [k]'s tiles on [page]. [accent]: the accent colour. [greyBox]:
/// the body has no page of its own, so the plain swatches the kit's
/// parts use are painted too.
void paintKit(
  Page page,
  KitSpec k, {
  required int accent,
  bool greyBox = false,
}) {
  final plastic = grain('plastic'), chrome = grain('chrome');
  if (greyBox) {
    page.swatch(Atlas.trim, plastic, 0xFF202226, 0.1);
    page.swatch(Atlas.chrome, chrome, 0xFFC4C8CE, 0.16);
    page.swatch(Atlas.alloy, chrome, 0xFFA4A8AE, 0.14);
    page.swatch(Atlas.iron, grain('gunmetal'), 0xFF50545A, 0.14);
    page.swatch(Atlas.well, grain('rubber'), 0xFF1B1B1F, 0.08);
    page.fill(Atlas.jamb, (_, _, _, _) => _greyBody);
  }
  // The trim as the body's page has it (plastic, chrome or paint).
  final tx0 = Atlas.trim.x.toInt(), ty0 = Atlas.trim.y.toInt();
  final trim = [
    for (var i = 0; i < 256; i++)
      page.px[(ty0 + i ~/ 16) * pageTexels + tx0 + i % 16],
  ];
  int trimAt(int x, int y) => trim[(y & 15) * 16 + (x & 15)];

  page.swatch(Atlas.tread8, grain('chequer'), 0xFF8E9298, 0.3);
  page.fill(Atlas.accent, (x, y, u, v) {
    // Webbing: a fine rib across.
    final c = plastic.tint(accent, x, y, 0.08);
    return y.isEven ? c : shade(c, 0.82);
  });

  // A chromed bar: the sky on its top, a bright line, the dark horizon
  // under its middle, the road's light below.
  const sky = [
    0xFFE9EEF4, 0xFFFFFFFF, 0xFFD2D9E2, 0xFFAEB6C0, //
    0xFF4A4F58, 0xFF6E747C, 0xFF9A9FA6, 0xFF7C8088,
  ];
  page.fill(Atlas.bar, (x, y, u, v) {
    final c = sky[y - Atlas.bar.y.toInt()];
    return chrome.tint(c, x, y, 0.05);
  });
  // A pipe's heat tint: soot at the mouth, blue, purple and straw below
  // it, then plain steel.
  const hot = [
    0xFF2E2C30, 0xFF3C4C78, 0xFF6A4C86, 0xFFA8763C, //
    0xFFBE9E5A, 0xFF8C8E90, 0xFF7E8286, 0xFF767A80,
  ];
  page.fill(Atlas.heat, (x, y, u, v) {
    return chrome.tint(hot[y - Atlas.heat.y.toInt()], x, y, 0.08);
  });
  // A winch drum: dark at its ends, the wire rope's bright turns on it.
  page.fill(Atlas.cable, (x, y, u, v) {
    final tx = x - Atlas.cable.x.toInt();
    if (tx == 0 || tx == 7) return 0xFF24262A;
    return chrome.tint(tx.isOdd ? 0xFFC4C8CC : 0xFF6C7076, x, y, 0.1);
  });

  // --- The headlamp: 32 x 16, its left end outboard. --------------------
  final head = Atlas.head;
  switch (k.headlights) {
    case Headlights.rect ||
        Headlights.slant ||
        Headlights.popUp ||
        Headlights.slim:
      // An indicator at the outer end, a fluted reflector.
      page.fill(head, (x, y, u, v) {
        final tx = x - head.x.toInt(), ty = y - head.y.toInt();
        if (tx == 0 || ty == 0 || tx == 31 || ty == 15) return _rim;
        if (tx < 9) return tx.isEven ? _amber : shade(_amber, 0.82);
        if (tx == 9) return _rim;
        final dx = (tx - 20.5) / 9, dy = (ty - 7.5) / 6;
        final r = dx * dx + dy * dy;
        if (r < 0.08) return _white;
        var c = r < 0.45 ? 0xFFF4F6F8 : 0xFFD4DAE0;
        if (tx % 3 == 0) c = shade(c, 0.86);
        if (ty > 11) c = shade(c, 0.9);
        return c;
      });
    case Headlights.roundSingle ||
        Headlights.roundTwin ||
        Headlights.square ||
        Headlights.boxFour ||
        Headlights.roundPod ||
        Headlights.roundEyes ||
        Headlights.frogEye ||
        Headlights.cutIn:
      final round =
          k.headlights != Headlights.square &&
          k.headlights != Headlights.boxFour;
      page.fill(head, (x, y, u, v) {
        final tx = x - head.x.toInt(), ty = y - head.y.toInt();
        final second = tx >= 16;
        final lx = tx % 16;
        if (second && k.headlights.roundIndicator) {
          // A round indicator: amber rings, a bright rim.
          final dx = lx - 7.5, dy = ty - 7.5;
          final q = math.sqrt(dx * dx + dy * dy);
          if (q > 6.6) return _rim;
          final c = q.floor().isEven ? _amber : shade(_amber, 0.82);
          return dy < -1 && q > 2.5 && q < 5 ? mix(c, _white, 0.3) : c;
        }
        if (second && k.headlights != Headlights.roundTwin) {
          // The indicator: amber flutes in a bright frame.
          if (lx == 0 || ty == 0 || lx == 15 || ty == 15) return _rim;
          final c = lx % 3 == 0 ? shade(_amber, 0.8) : _amber;
          return ty < 4 ? mix(c, _white, 0.25) : c;
        }
        return _beam(lx, ty, round: round, high: second);
      });
  }

  // --- The taillamp: 16 x 24. ---------------------------------------------
  final tail = Atlas.tail;
  int stockTail(int tx, int ty) {
    if (tx == 0 || ty == 0 || tx == 15 || ty == 23) return 0xFF3A1414;
    var c = ty < 7 ? _amber : (ty < 18 ? _red : 0xFFE4E4E0);
    if (ty == 7 || ty == 18) return shade(c, 0.55);
    if (tx % 3 == 0 || ty % 3 == 1) c = shade(c, 0.86);
    if (ty > 8 && ty < 17 && tx > 4 && tx < 11 && (tx + ty).isEven) {
      c = mix(c, _white, 0.25);
    }
    return c;
  }

  page.fill(tail, (x, y, u, v) {
    final tx = x - tail.x.toInt(), ty = y - tail.y.toInt();
    switch (k.taillights) {
      case Taillights.stock:
        return stockTail(tx, ty);
      case Taillights.smoked:
        // The same lamp (its lens is the dark glass).
        return stockTail(tx, ty);
      case Taillights.clear:
        // Bright metal behind clear glass; the bulbs carry the colour.
        if (tx == 0 || ty == 0 || tx == 15 || ty == 23) return 0xFF70767C;
        var c = chrome.tint(0xFFDCE0E4, x, y, 0.14);
        if (tx % 3 == 0) c = shade(c, 0.88);
        // (Each in its own lamp's rows: 0-6, 8-17, 19-23.)
        for (final (cy, r, bulb) in [
          (3.9, 2.5, _amber),
          (12.5, 3.6, _red),
          (20.9, 2.4, 0xFFF4F4F0),
        ]) {
          final q = math.sqrt(
            math.pow(tx + 0.5 - 8, 2) + math.pow(ty + 0.5 - cy, 2),
          );
          if (q < r - 1.2) return mix(bulb, _white, 0.35);
          if (q < r) return bulb;
          if (q < r + 1) c = shade(c, 0.74);
        }
        return c;
      case Taillights.ledBar:
        // Thin bars of points on a dark panel.
        if (tx == 0 || ty == 0 || tx == 15 || ty == 23) return 0xFF101014;
        final inBar = tx > 1 && tx < 14;
        if (inBar && (ty == 4 || ty == 5)) {
          return tx.isEven ? 0xFFFFB040 : shade(_amber, 0.8);
        }
        if (inBar && ((ty >= 9 && ty <= 11) || (ty >= 14 && ty <= 16))) {
          // (Unlit, a deep red: lit, they are the bright ones.)
          return tx.isEven || ty == 10 || ty == 15 ? _red : shade(_red, 0.8);
        }
        if (inBar && ty == 20) return tx.isEven ? 0xFFF4F4F0 : 0xFFB0B4B8;
        return plastic.tint(0xFF24181C, x, y, 0.1);
      case Taillights.round:
        // Two round lamps: red over amber with a white middle.
        final upper = ty < 12;
        final dx = tx + 0.5 - 8, dy = (upper ? ty : ty - 12) + 0.5 - 6;
        final q = math.sqrt(dx * dx + dy * dy);
        if (q > 5.6) return _rim;
        final base = upper ? _red : (q < 2.3 ? 0xFFF0F0EC : _amber);
        if (q > 4.6) return shade(base, 0.6);
        var c = (q.floor()).isEven ? base : shade(base, 0.84);
        if (dy < -1 && dx < 0 && q > 2 && q < 4) c = mix(c, _white, 0.3);
        return c;
    }
  });

  // --- The grille: 32 x 8. ------------------------------------------------
  final gr = Atlas.grille;
  page.fill(gr, (x, y, u, v) {
    final tx = x - gr.x.toInt(), ty = y - gr.y.toInt();
    switch (k.grille) {
      case Grille.mesh:
        // Woven wire: diamonds.
        return (tx + ty) % 4 == 0 || (tx - ty) % 4 == 0
            ? plastic.tint(0xFF4A4E54, x, y, 0.1)
            : 0xFF0C0C10;
      case Grille.ribbed:
        // The vents' punched sheet: bright metal, rows of holes.
        if (tx == 0 || tx == 31 || ty == 0 || ty == 7) {
          return chrome.tint(0xFF8E949A, x, y, 0.08);
        }
        return tx.isOdd && ty.isOdd
            ? 0xFF2A2C32
            : chrome.tint(0xFFD0D4D8, x, y, 0.08);
      case Grille.chromeBar:
        return _hole;
      case Grille.intercooler:
        // Fine fins between flat tubes.
        final c = chrome.tint(0xFFAAB0B6, x, y, 0.1);
        if (ty % 3 == 2) return shade(c, 0.5);
        return tx.isEven ? c : shade(c, 0.7);
      case _:
        // Thin bars across (lighter than black trim, to show).
        if (ty % 3 != 1) return _hole;
        final t = trimAt(x, y);
        final lum = (t >> 16 & 255) + (t >> 8 & 255) + (t & 255);
        return lum < 240 ? mix(t, 0xFF50545A, 0.45) : t;
    }
  });

  // --- The fog lamps' lens: 8 x 8. ----------------------------------------
  final fog = Atlas.fog;
  final fogColor = k.fogs.yellow ? 0xFFF6CC30 : 0xFFF2F4F6;
  page.fill(fog, (x, y, u, v) {
    final tx = x - fog.x.toInt(), ty = y - fog.y.toInt();
    final dx = tx - 3.5, dy = ty - 3.5;
    final q = math.sqrt(dx * dx + dy * dy);
    if (k.fogs.isSquare) {
      if (tx == 0 || ty == 0 || tx == 7 || ty == 7) return _rim;
      return tx.isEven ? fogColor : shade(fogColor, 0.84);
    }
    if (q > 4.3) return _rim;
    if (q < 1.2) return mix(fogColor, _white, 0.6);
    var c = tx.isEven ? fogColor : shade(fogColor, 0.86);
    if (k.fogs == FogLamps.rallyPods && ty.isOdd) c = shade(c, 0.9);
    if (q > 3.3) c = shade(c, 0.8);
    return c;
  });
}

/// A beam's reflector, 16 texels square: round or square, fluted, the
/// bulb bright in its middle ([high]: the inner lamp of a pair).
int _beam(int tx, int ty, {required bool round, required bool high}) {
  final dx = tx - 7.5, dy = ty - 7.5;
  final q = round ? math.sqrt(dx * dx + dy * dy) : math.max(dx.abs(), dy.abs());
  if (q > 7.3) return _rim;
  if (q > 6.3) return 0xFFB8BEC6;
  if (q < (high ? 1.2 : 1.8)) return _white;
  var c = q < 4 ? 0xFFF4F6F8 : 0xFFD6DCE2;
  if (tx % 3 == (high ? 1 : 0)) c = shade(c, 0.86);
  if (ty > 10) c = shade(c, 0.9);
  if (high && q > 2.4 && q < 3.4) c = shade(c, 0.8);
  return c;
}

/// A microcar bumper's moulding on the body's colour [c], [v] up the
/// bumper (0 its bottom, 1 its top): the light along its shoulder, its
/// underside in its own shade, the joint where it meets the nose.
/// [texel]: a texel's height in the same measure.
int microShade(int c, double v, double texel) {
  if (v < microV0 || v > microV1 + texel) return c;
  if (v > microV1) return shade(c, 0.5);
  final t = (v - microV0) / (microV1 - microV0);
  if (t > 0.62) return mix(c, _white, 0.24);
  if (t < 0.34) return shade(c, 0.72);
  return c;
}

/// The texel of a bumper's face at [a] across (signed, 1 the face's
/// edge), [v] up (see [BumperArt]) where one of [art] covers it (null:
/// the bumper's own colour). [x], [y]: the page texel.
int? bumperArtAt(
  List<BumperArt> art,
  double a,
  double v,
  int x,
  int y, {
  required int accent,
}) {
  int? c;
  for (final m in art) {
    if (!m.covers(a, v)) continue;
    c = switch (m.kind) {
      ArtKind.hole => _hole,
      ArtKind.accent => accent,
      ArtKind.mesh => (x + y) % 3 == 0 ? 0xFF3C4046 : 0xFF0C0C10,
      ArtKind.reflector => _red,
      ArtKind.core =>
        y % 3 == 2 ? 0xFF4A4E54 : (x.isEven ? 0xFFAAB0B6 : 0xFF767C82),
    };
  }
  return c;
}
