/// The Hot Hatch's texture page: paint with its shut lines, crease
/// strip, handles and lamp surrounds laid over the car in world space,
/// then the lamps, plates, the cabin's tiles and the swatches.
/// Every surface carries the grain of one of the owner's photo tiles;
/// nothing here is a badge, a name or lettering.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../design.dart';
import '../paint/finish.dart';
import '../paint/page.dart';
import '../paint/tiles.dart';
import '../registry.dart';
import 'hot_hatch_build.dart' show hatchPaintFrame;
import 'hot_hatch_shape.dart';

typedef _S = HatchShape;

const _white = 0xFFFFFFFF, _amber = 0xFFF2A030, _red = 0xFFC8281C;
const _hole = 0xFF131317, _chrome = 0xFFC4C8CE;

/// Distance from ([px], [py]) to the segment a-b.
double _seg(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final l = dx * dx + dy * dy;
  final t = l < 1e-12
      ? 0.0
      : (((px - ax) * dx + (py - ay) * dy) / l).clamp(0.0, 1.0);
  final qx = ax + dx * t - px, qy = ay + dy * t - py;
  return math.sqrt(qx * qx + qy * qy);
}

/// Distance from a point to the outline of [poly] (closed unless
/// [open]).
double _outline(
  double px,
  double py,
  List<(double, double)> poly, {
  bool open = false,
}) {
  var best = double.infinity;
  for (var i = 0; i + (open ? 1 : 0) < poly.length; i++) {
    final (ax, ay) = poly[i];
    final (bx, by) = poly[(i + 1) % poly.length];
    best = math.min(best, _seg(px, py, ax, ay, bx, by));
  }
  return best;
}

bool _inside(double px, double py, List<(double, double)> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final (xi, yi) = poly[i];
    final (xj, yj) = poly[j];
    if ((yi > py) != (yj > py) && px < (xj - xi) * (py - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

/// The Hot Hatch's page for [d]: ARGB, `pageTexels` square.
Uint32List paintHotHatch(CarDesign d) {
  int col(String id) => CarKit.channel(id)!.valueIn(d) | 0xFF000000;
  final paint = col('paint'), paint2 = col('paint2'), trim = col('trim');
  final interior = col('interior'), accent = col('accent');
  final finish = PaintFinish.of(d), tone = TwoTone.of(d);
  final trimStyle = TrimStyle.of(d);
  // The paint (panels on the enamel grain, bumpers on the plastic) and
  // the second colour.
  final coat = Coat(finish, paint);
  final coat2 = tone == TwoTone.mono ? coat : Coat(finish, paint2);
  final page = Page();
  final plastic = grain('plastic'), chrome = grain('chrome');
  final rubber = grain('rubber'), vinyl = grain('vinyl');
  final enamel = grain('enamel');
  const fr = hatchPaintFrame;
  const l = _S.length, w2 = _S.w2;

  int line(int c) => shade(c, 0.4);

  // The trim: strips, lamp surrounds, handles, mirrors, window frames.
  final trimBase = switch (trimStyle) {
    TrimStyle.plastic => trim,
    TrimStyle.chrome => _chrome,
    TrimStyle.body => coat.base,
  };
  int trimAt(int x, int y) => switch (trimStyle) {
    TrimStyle.plastic => plastic.tint(trim, x, y, 0.1),
    TrimStyle.chrome => chrome.tint(_chrome, x, y, 0.16),
    TrimStyle.body => coat.at(x, y, 0.6),
  };
  // Black plastic where trim in chrome or paint would be odd (the B
  // pillar); plastic trim keeps its own colour there.
  int pillarAt(int x, int y) => trimStyle == TrimStyle.plastic
      ? plastic.tint(trim, x, y, 0.1)
      : plastic.tint(0xFF1C1C20, x, y, 0.1);
  int accentAt(int x, int y) => enamel.tint(accent, x, y, 0.03);

  // Which coat covers a point low on the car ([h] up from the ground),
  // and whether a joint line runs along the two-tone's split.
  final splitY = tone == TwoTone.halves ? _S.crease : _S.split;
  Coat lowAt(double h) => tone.lower && h < splitY ? coat2 : coat;
  final splitLine = tone == TwoTone.sills || tone == TwoTone.roofSills;
  final roofCoat = tone.top ? coat2 : coat;

  // The paint at a height: the second colour below the split, a soft
  // light under the shoulder (as glossy as the finish) and the ground's
  // shade low down. Bumpers are painted plastic.
  int bodyAt(int x, int y, double s, double h) {
    final belt = _S.beltY(s);
    final bumper = h < _S.crease && (s < 0.34 || s > 3.1);
    final light = ((h - _S.base) / (belt - _S.base)).clamp(0.0, 1.0) * 0.9;
    final co = lowAt(h);
    var c = co.at(x, y, light, on: bumper ? plastic : null);
    if (h <= _S.crease) {
      final t = (_S.crease - h) / (_S.crease - _S.base);
      c = shade(c, 0.97 - 0.13 * t);
      if (splitLine && (h - _S.split).abs() < 0.009) c = line(c);
    } else if (h < belt) {
      final t = (h - _S.crease) / (belt - _S.crease);
      if (t > 0.62 && t < 0.86 && co.gloss > 0) {
        c = mix(c, _white, (dither(x, y, 0.5) ? 0.16 : 0.1) * co.gloss);
      }
    }
    return c;
  }

  // The door's outline on the side (s, y).
  final t0 = _S.beltY(_S.doorS0);
  final doorCut = [
    (_S.doorS0 - 0.002, _S.doorY0 - 0.002),
    (_S.doorS0 - 0.002, t0),
    (_S.frameTopS - 0.002, _S.frameTopY + 0.002),
    (_S.doorS1 + 0.002, _S.frameTopY + 0.002),
    (_S.doorS1 + 0.002, _S.doorY0 - 0.002),
  ];
  const gt = _S.glassTopY;
  final quarter = [
    (_S.quarterS0, _S.beltY(_S.quarterS0)),
    (_S.rearFootS - _S.pillarC, _S.beltY(_S.rearFootS - _S.pillarC)),
    (_S.hatchS(gt) - _S.pillarC, gt),
    (_S.quarterS0, gt),
  ];
  const flap = [(2.64, 0.64), (2.77, 0.64), (2.77, 0.75), (2.64, 0.75)];
  const texel = l / 192;

  for (final left in [false, true]) {
    page.fill(left ? Atlas.sideL : Atlas.sideR, (x, y, u, v) {
      final s = u * l, h = fr.y1 - v * (fr.y1 - fr.y0);
      final belt = _S.beltY(s);
      var c = bodyAt(x, y, s, h);
      if (h > belt + 0.004) {
        // The glasshouse: body-colour pillars, a black B pillar, rubber
        // round the quarter window.
        c = roofCoat.at(x, y, 0.95);
        if (s > _S.doorS1 && s < _S.quarterS0 + 0.004) c = pillarAt(x, y);
        if (_inside(s, h, quarter) || _outline(s, h, quarter) < texel * 0.9) {
          c = rubber.tint(0xFF1A1A1E, x, y, 0.08);
        }
      } else {
        // The crease strip between the arches.
        // (Its upper half a pinstripe in the accent colour.)
        if (h > _S.crease && h < _S.crease + 0.036 && s > 0.34 && s < 3.1) {
          c = h > _S.crease + 0.018 ? accentAt(x, y) : trimAt(x, y);
        }
        // The arches' lips.
        for (final axle in [_S.frontAxle, _S.rearAxle]) {
          final r = math.sqrt(math.pow(s - axle, 2) + math.pow(h - _S.hubY, 2));
          if (r < _S.archR + texel * 1.1 && h > _S.hubY - 0.01) {
            c = shade(c, 0.72);
          }
        }
        // The bumpers' joints, the sill's.
        if ((h - _S.crease).abs() < 0.008 && (s < 0.34 || s > 3.1)) c = line(c);
        if ((h - (_S.sillY + 0.003)).abs() < 0.008 && s > 0.85 && s < 2.585) {
          c = line(c);
        }
        // The door handle, the side repeater, the fuel flap.
        if (s > 1.855 && s < 1.955 && h > 0.695 && h < 0.74) {
          c = h > 0.725 ? shade(trimBase, 0.5) : trimAt(x, y);
        }
        if (s > 0.79 && s < 0.83 && h > 0.6 && h < 0.625) c = _amber;
        if (left && _outline(s, h, flap) < texel * 0.5) c = line(c);
      }
      if (_outline(s, h, doorCut, open: false) < texel * 0.5 &&
          h < _S.frameTopY + 0.01) {
        c = line(bodyAt(x, y, s, h));
      }
      return c;
    });
  }

  // The top: bonnet, scuttle, windscreen surround, roof.
  const bonnet = [
    (_S.bonnetS0, -_S.bonnetNoseZ),
    (_S.bonnetS0, _S.bonnetNoseZ),
    (_S.cornerS, _S.bonnetZ),
    (_S.bonnetS1, _S.bonnetZ),
    (_S.bonnetS1, -_S.bonnetZ),
    (_S.cornerS, -_S.bonnetZ),
  ];
  page.fill(Atlas.top, (x, y, u, v) {
    final s = u * l, z = (v - 0.5) * 2 * w2;
    final roofs = s > _S.cowlS + 0.02;
    var c = (roofs ? roofCoat : coat).at(x, y, roofs ? 1 : 0.85);
    if (_outline(s, z, bonnet) < texel * 0.55) return line(c);
    if (s < _S.bonnetS1) {
      // Washer jets.
      if ((s - 0.6).abs() < 0.012 && (z.abs() - 0.22).abs() < 0.012) {
        return _hole;
      }
      return c;
    }
    if (s > _S.headerS + 0.1 && s < _S.roofRearS) {
      // The roof: pressed ribs, the gutters.
      final a = z.abs();
      if (s > 1.66 && s < 2.86) {
        for (final rib in [0.14, 0.38]) {
          if ((a - rib).abs() < 0.012) c = shade(c, 0.84);
          if ((a - rib - 0.024).abs() < 0.012) c = mix(c, _white, 0.14);
        }
      }
      if (a > 0.552) c = shade(c, 0.8);
    }
    if ((s - (_S.roofRearS + 0.003)).abs() < 0.009) c = line(c);
    return c;
  });

  // The front: bumper (plate between two intakes), the lamp panel.
  page.fill(Atlas.front, (x, y, u, v) {
    final z = (u - 0.5) * 2 * w2, h = fr.y0 + (1 - v) * (fr.frontY1 - fr.y0);
    final a = z.abs();
    final light = 0.3 + 0.5 * (h - fr.y0) / (fr.frontY1 - fr.y0);
    var c = lowAt(h).at(x, y, light, on: h < _S.crease ? plastic : null);
    if (h < _S.crease) {
      if (splitLine && (h - _S.split).abs() < 0.01) c = line(c);
      if (a > 0.21 && a < 0.5 && h > 0.25 && h < 0.335) {
        return (h > 0.283 && h < 0.302) ? accentAt(x, y) : _hole;
      }
      if (a < 0.3 && h > 0.165 && h < 0.2) return _hole;
      if ((h - _S.crease).abs() < 0.01) c = line(c);
      return c;
    }
    if (h < _S.panelY1 + 0.004) {
      // Dark surrounds round the lamps and the grille.
      final lamp =
          a > _S.headZ0 - 0.024 &&
          a < _S.headZ1 + 0.024 &&
          h > _S.headY0 - 0.02 &&
          h < _S.headY1 + 0.02;
      final slot =
          a < _S.grilleZ + 0.024 &&
          h > _S.grilleY0 - 0.02 &&
          h < _S.grilleY1 + 0.02;
      if (lamp || slot) return trimAt(x, y);
    }
    return c;
  });

  // The back: bumper, the lamp panels, the hatch between them.
  page.fill(Atlas.back, (x, y, u, v) {
    final z = (u - 0.5) * 2 * w2, h = fr.y1 - v * (fr.y1 - fr.y0);
    final a = z.abs();
    final light = 0.3 + 0.5 * (h - fr.y0) / (fr.y1 - fr.y0);
    final co = h > _S.rearFootY ? roofCoat : lowAt(h);
    var c = co.at(x, y, light, on: h < _S.crease ? plastic : null);
    const tx = 2 * w2 / 64;
    if (h < _S.crease) {
      if (splitLine && (h - _S.split).abs() < 0.011) c = line(c);
      if (z < -0.33 && z > -0.45 && h < 0.2) return _hole;
      if (a > 0.4 && a < 0.52 && h > 0.385 && h < 0.43) return _red;
      if ((h - _S.crease).abs() < 0.011) c = line(c);
      return c;
    }
    if (h < _S.rearFootY) {
      final lamp =
          a > _S.tailZ0 - 0.024 &&
          a < _S.tailZ1 + 0.024 &&
          h > _S.tailY0 - 0.022 &&
          h < _S.tailY1 + 0.022;
      if (lamp) return trimAt(x, y);
      // The hatch's cut; the grip over the plate.
      if ((a - _S.hatchLowZ).abs() < tx * 0.5 && h > _S.hatchY0) return line(c);
      if ((h - _S.hatchY0).abs() < 0.011 && a < _S.hatchLowZ) return line(c);
      if (a < 0.2 && h > 0.735 && h < 0.78) {
        return h > 0.765 ? shade(trimBase, 0.5) : trimAt(x, y);
      }
      return c;
    }
    if ((h - (_S.rearFootY + 0.003)).abs() < 0.011 && a > _S.hatchLowZ) {
      return line(c);
    }
    return c;
  });

  // The headlamp: indicator at its outer end, a fluted reflector.
  page.fill(Atlas.head, (x, y, u, v) {
    final tx = x - Atlas.head.x.toInt(), ty = y - Atlas.head.y.toInt();
    if (tx == 0 || ty == 0 || tx == 31 || ty == 15) return 0xFF8A9098;
    if (tx < 9) return tx.isEven ? _amber : shade(_amber, 0.82);
    if (tx == 9) return 0xFF8A9098;
    final dx = (tx - 20.5) / 9, dy = (ty - 7.5) / 6;
    final r = dx * dx + dy * dy;
    if (r < 0.08) return _white;
    var c = r < 0.45 ? 0xFFF4F6F8 : 0xFFD4DAE0;
    if (tx % 3 == 0) c = shade(c, 0.86);
    if (ty > 11) c = shade(c, 0.9);
    return c;
  });
  // The tail lamp: indicator, tail and brake, reverse.
  page.fill(Atlas.tail, (x, y, u, v) {
    final tx = x - Atlas.tail.x.toInt(), ty = y - Atlas.tail.y.toInt();
    if (tx == 0 || ty == 0 || tx == 15 || ty == 23) return 0xFF3A1414;
    var c = ty < 7 ? _amber : (ty < 18 ? _red : 0xFFE4E4E0);
    if (ty == 7 || ty == 18) return shade(c, 0.55);
    if (tx % 3 == 0 || ty % 3 == 1) c = shade(c, 0.86);
    if (ty > 8 && ty < 17 && tx > 4 && tx < 11 && (tx + ty).isEven) {
      c = mix(c, _white, 0.25);
    }
    return c;
  });
  page.fill(Atlas.grille, (x, y, u, v) {
    final ty = y - Atlas.grille.y.toInt();
    if (ty % 3 != 1) return _hole;
    return trimStyle == TrimStyle.plastic
        ? plastic.tint(mix(trim, 0xFF50545A, 0.45), x, y, 0.1)
        : trimAt(x, y);
  });
  // A plain plate: no letters until the owner types them.
  page.fill(Atlas.plate, (x, y, u, v) {
    final tx = x - Atlas.plate.x.toInt(), ty = y - Atlas.plate.y.toInt();
    if (tx == 0 || ty == 0 || tx == 23 || ty == 11) return 0xFF5A5E64;
    if (ty == 2 && (tx == 5 || tx == 18)) return 0xFF8A8E94;
    return grain('paper').tint(0xFFF0EDDC, x, y, 0.04);
  });

  // The cabin.
  final cloth = grain('jersey_dark_b');
  final seat = mix(interior, _white, 0.1);
  page.swatch(Atlas.seat, vinyl, seat, 0.14);
  page.fill(Atlas.insert, (x, y, u, v) {
    final tx = x - Atlas.insert.x.toInt(), ty = y - Atlas.insert.y.toInt();
    if (tx < 4 || ty < 4 || tx > 27 || ty > 27) {
      final c = vinyl.tint(seat, x, y, 0.14);
      return (tx == 3 || ty == 3 || tx == 28 || ty == 28) ? shade(c, 0.7) : c;
    }
    final c = cloth.tint(mix(interior, _white, 0.26), x, y, 0.16);
    final row = (ty - 4) % 6;
    return row == 0 ? shade(c, 0.66) : (row == 1 ? mix(c, _white, 0.12) : c);
  });
  page.swatch(Atlas.carpet, grain('carpet'), shade(interior, 0.55), 0.2);
  page.swatch(
    Atlas.headliner,
    grain('paper'),
    mix(interior, 0xFFE8E4DA, 0.78),
    0.06,
  );
  final card = mix(interior, _white, 0.04);
  page.fill(Atlas.doorCard, (x, y, u, v) {
    final tx = x - Atlas.doorCard.x.toInt(), ty = y - Atlas.doorCard.y.toInt();
    var c = vinyl.tint(card, x, y, 0.12);
    if (ty < 4) return plastic.tint(shade(interior, 0.62), x, y, 0.1);
    // A cloth panel, the armrest with its pull, the winder, a pocket.
    if (ty > 5 && ty < 11 && tx > 3 && tx < 44) {
      c = cloth.tint(mix(interior, _white, 0.26), x, y, 0.16);
    }
    if (ty >= 11 && ty <= 13 && tx > 9 && tx < 41) {
      c = ty == 11 ? mix(card, _white, 0.2) : shade(card, 0.55);
    }
    if (ty == 12 && tx > 24 && tx < 34) c = _hole;
    if ((tx - 14).abs() < 2 && (ty - 16).abs() < 2) c = shade(card, 0.5);
    if (tx == 14 && ty == 16) c = 0xFFB8BCC0;
    if (ty == 19 && tx > 5 && tx < 42) c = shade(card, 0.5);
    if (ty > 19 && tx > 5 && tx < 42) c = shade(c, 0.84);
    return c;
  });
  // The dash's face (right-hand drive; left-hand drive shows it
  // mirrored): glovebox, vents and heater, the dials before the driver.
  final dash = shade(interior, 0.62);
  page.fill(Atlas.dash, (x, y, u, v) {
    final tx = x - Atlas.dash.x.toInt(), ty = y - Atlas.dash.y.toInt();
    var c = plastic.tint(dash, x, y, 0.1);
    if (ty == 0) return mix(c, _white, 0.1);
    // Glovebox.
    if (tx >= 5 && tx <= 24 && ty >= 4 && ty <= 13) {
      if (tx == 5 || tx == 24 || ty == 4 || ty == 13) return shade(dash, 0.6);
      if (tx == 15 && ty == 6) return 0xFFB8BCC0;
    }
    // End vents.
    if ((tx == 1 || tx == 2 || tx == 61 || tx == 62) && ty > 2 && ty < 7) {
      return ty.isEven ? _hole : shade(dash, 0.7);
    }
    // The middle: two vents, heater slides, a blanking plate.
    if (tx >= 27 && tx <= 36) {
      if (ty >= 2 && ty <= 4) {
        return (tx == 31 || tx == 32)
            ? c
            : (ty == 3 ? shade(dash, 0.7) : _hole);
      }
      if (ty == 7) return tx.isEven ? 0xFFB8BCC0 : _hole;
      if (ty >= 10 && ty <= 13) {
        return (tx == 27 || tx == 36 || ty == 10 || ty == 13)
            ? shade(dash, 0.55)
            : shade(dash, 0.8);
      }
    }
    // The dials: speed and revs, a small one between.
    if (tx >= 39 && tx <= 59 && ty >= 2 && ty <= 11) {
      for (final (cx, cy, r) in [(44.0, 6.5, 4.0), (54.0, 6.5, 4.0)]) {
        final dx = tx + 0.5 - cx - 0.5, dy = ty + 0.5 - cy - 0.5;
        final q = math.sqrt(dx * dx + dy * dy);
        if (q < r - 0.9) {
          if ((dx - dy).abs() < 0.6 && dx <= 0 && dy <= 0) return 0xFFF06020;
          return 0xFF101014;
        }
        if (q < r) return 0xFFD8DCE0;
      }
      return 0xFF1A1A1E;
    }
    return c;
  });

  // The swatches.
  page.fill(Atlas.trim, (x, y, u, v) => trimAt(x, y));
  page.swatch(Atlas.dark, plastic, dash, 0.1);
  page.swatch(Atlas.under, rubber, 0xFF26272B, 0.1);
  page.swatch(Atlas.bay, enamel, shade(coat.base, 0.74), 0.05);
  page.swatch(Atlas.alloy, grain('chrome'), 0xFFA4A8AE, 0.14);
  page.swatch(Atlas.iron, grain('gunmetal'), 0xFF50545A, 0.14);
  page.fill(Atlas.cover, (x, y, u, v) {
    final c = plastic.tint(0xFF3A3D44, x, y, 0.1);
    return y % 4 == 0
        ? shade(c, 0.62)
        : (y % 4 == 1 ? mix(c, _white, 0.14) : c);
  });
  page.fill(Atlas.battery, (x, y, u, v) {
    final ty = y - Atlas.battery.y.toInt();
    return ty < 5
        ? plastic.tint(0xFFD8D4C8, x, y, 0.08)
        : plastic.tint(0xFF24262C, x, y, 0.1);
  });
  page.fill(Atlas.mirror, (x, y, u, v) => mix(0xFFC4D8E4, 0xFF7890A4, v));
  page.swatch(Atlas.chrome, grain('chrome'), 0xFFC4C8CE, 0.16);
  page.swatch(Atlas.well, rubber, 0xFF1B1B1F, 0.08);
  page.swatch(Atlas.grip, grain('leather'), 0xFF222226, 0.14);
  page.swatch(Atlas.jamb, enamel, shade(coat.base, 0.88), 0.03);
  page.swatch(Atlas.seal, rubber, 0xFF18181C, 0.08);
  page.fill(Atlas.cowl, (x, y, u, v) {
    final c = plastic.tint(0xFF222428, x, y, 0.1);
    return x.isEven ? shade(c, 0.6) : c;
  });
  page.fill(Atlas.radiator, (x, y, u, v) {
    final c = grain('chrome').tint(0xFF70767C, x, y, 0.1);
    return x.isEven ? shade(c, 0.55) : c;
  });
  page.swatch(Atlas.plastic, plastic, interior, 0.1);
  page.fill(Atlas.pedal, (x, y, u, v) {
    final c = rubber.tint(0xFF1C1C20, x, y, 0.08);
    return y % 3 == 0 ? shade(c, 0.6) : c;
  });
  return page.px;
}
