/// The interior parts' tiles: the cabin page (seat covers from the
/// owner's cloth, leather and vinyl photo tiles, the steering wheel's
/// rim, dials, a screen, mats, a cage's paint, harness webbing) and the
/// door cards on the body's page, panelled in the seat cover. Dials are
/// ticks and a needle: nothing here is lettering, a number or a badge.
library;

import 'dart:math' as math;
import 'dart:typed_data';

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
    required this.accent,
    required this.body,
  });

  /// Trim, dash and carpet; the seats' sides and their panels; the
  /// accent (harness, a chequer mat, a clear knob); the body's paint (a
  /// cage is painted with the shell).
  final int interior, seat, seat2, accent, body;
}

/// A seat panel's texel in the cover [c]: ([tx], [ty]) in the panel,
/// ([x], [y]) on the page (the grain's place).
int coverAt(SeatCover c, CabinColors k, int tx, int ty, int x, int y) {
  final s2 = k.seat2;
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
  }
}

/// A seat's sides and bolsters in the cover [c].
int _bolsterAt(SeatCover c, CabinColors k, int tx, int ty, int x, int y) {
  switch (c) {
    case SeatCover.plain || SeatCover.check:
      return grain('vinyl').tint(k.seat, x, y, 0.14);
    case SeatCover.velour:
      return grain('jersey_brushed_brown').tint(k.seat, x, y, 0.2);
    case SeatCover.corduroy:
      final v = grain('rib_navy').tint(k.seat, x, y, 0.12);
      return tx % 3 == 0 ? shade(v, 0.76) : v;
    case SeatCover.quilted:
      return grain('leather').tint(k.seat, x, y, 0.12);
  }
}

/// The interior parts' page for [s] in the colours [k].
Uint32List paintCabin(InteriorSpec s, CabinColors k) {
  final page = CabinPage();
  final plastic = grain('plastic'), rubber = grain('rubber');
  final chrome = grain('chrome'), leather = grain('leather');
  final dash = shade(k.interior, 0.62);

  page.fill(CabinAtlas.seat, (x, y, tx, ty) {
    return _bolsterAt(s.cover, k, tx, ty, x, y);
  });
  page.fill(CabinAtlas.insert, (x, y, tx, ty) {
    final c = coverAt(s.cover, k, tx, ty, x, y);
    // The panel's seam.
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
