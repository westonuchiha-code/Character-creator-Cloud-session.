/// The engine bay's and the underside's tiles on the cabin page
/// ([EngineAtlas]): cast iron and alloy, the cam cover in its colour
/// with its ribs and bolts, hoses, cores, a battery, bottles, a pod
/// filter, an inverter's lid, the tank, the exhaust's heat-stained
/// steel, a skid plate. Every surface carries the grain of one of the
/// owner's photo tiles. Nothing here is lettering, a number or a badge:
/// a battery's label is two plain colour bands.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../paint/cabin_page.dart';
import '../paint/tiles.dart';
import 'engine.dart';

const _white = 0xFFFFFFFF, _hole = 0xFF131317;

/// Paints [s]'s tiles on the cabin page [px]: the cam cover (or an
/// inverter's lid) in [cover], the plug leads in [leads], clamps and
/// caps in [accent].
void paintEngine(
  Uint32List px,
  EngineSpec s, {
  required int cover,
  required int leads,
  required int accent,
}) {
  final page = CabinPage(px);
  final plastic = grain('plastic'), rubber = grain('rubber');
  final chrome = grain('chrome'), gun = grain('gunmetal');
  final enamel = grain('enamel'), chequer = grain('chequer');
  final e = s.engine;

  page.swatch(EngineAtlas.iron, gun, 0xFF4C4A48, 0.2);
  page.fill(EngineAtlas.alloy, (x, y, tx, ty) {
    final c = gun.tint(0xFF9A9C9E, x, y, 0.16);
    // Cast ribs.
    return tx % 8 == 0 ? shade(c, 0.8) : (tx % 8 == 1 ? shade(c, 1.1) : c);
  });

  // The cam cover's top: crinkle paint, ribs along it, a bolt at each
  // corner and along its edges; a twin-cam's is plainer.
  page.fill(EngineAtlas.cam, (x, y, tx, ty) {
    final c = enamel.tint(cover, x, y, 0.1);
    if (tx == 0 || tx == 31 || ty == 0 || ty == 15) return shade(c, 0.62);
    final bolt = (tx == 3 || tx == 28 || tx == 15) && (ty == 2 || ty == 13);
    if (bolt) return 0xFFC8CCD0;
    if (e.twinCam) {
      if (ty == 4 || ty == 11) return mix(c, _white, 0.3);
      if (ty == 5 || ty == 12) return shade(c, 0.74);
      return c;
    }
    if (ty >= 5 && ty <= 10 && tx > 4 && tx < 27) {
      return ty.isEven ? mix(c, _white, 0.34) : shade(c, 0.7);
    }
    return c;
  });
  page.fill(EngineAtlas.camSide, (x, y, tx, ty) {
    final c = enamel.tint(cover, x, y, 0.1);
    return ty == 15 ? shade(c, 0.6) : (ty == 0 ? mix(c, _white, 0.2) : c);
  });

  page.fill(EngineAtlas.rubber, (x, y, tx, ty) {
    final c = rubber.tint(0xFF1E1E22, x, y, 0.1);
    return tx % 4 == 0 ? mix(c, _white, 0.12) : c;
  });
  page.swatch(EngineAtlas.plastic, plastic, 0xFF1C1C20, 0.1);

  // A radiator's core: fine fins, a tube every few. The race one bright.
  final race = s.radiator == Radiator.race;
  page.fill(EngineAtlas.core, (x, y, tx, ty) {
    final base = race ? 0xFFA8ACB0 : 0xFF2C2E32;
    final c = chrome.tint(base, x, y, 0.08);
    if (ty % 4 == 0) return shade(c, race ? 0.7 : 1.6);
    return tx.isEven ? c : shade(c, 0.78);
  });

  // The battery's top: two terminals, the cells' caps, the case's band.
  final small = s.battery == CarBattery.race;
  page.fill(EngineAtlas.battery, (x, y, tx, ty) {
    final top = small ? accent : 0xFF2A2C30;
    final c = plastic.tint(top, x, y, 0.1);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.6);
    if (ty >= 2 && ty <= 4) {
      if (tx >= 2 && tx <= 4) return 0xFFC8302C;
      if (tx >= 11 && tx <= 13) return 0xFFB8BCC0;
    }
    if (!small && ty >= 8 && ty <= 9 && tx % 3 == 1 && tx < 14) {
      return 0xFFD8B04A;
    }
    if (small && ty >= 7 && ty <= 11) return shade(c, 0.5);
    return c;
  });

  // Bottles: milky plastic, the liquid's level showing through, a cap.
  page.fill(EngineAtlas.bottle, (x, y, tx, ty) {
    final washer = tx >= 8;
    final c = plastic.tint(0xFFD8D8D0, x, y, 0.08);
    if (ty < 2) return washer ? 0xFF2A50A0 : 0xFF202024;
    if (tx % 8 == 0 || tx % 8 == 7) return shade(c, 0.78);
    if (ty >= 7) return mix(c, washer ? 0xFF5078D0 : 0xFF58B060, 0.55);
    if (ty == 6) return shade(c, 0.8);
    return c;
  });

  // A pod filter: pleated gauze in the accent colour, a band each end.
  page.fill(EngineAtlas.filter, (x, y, tx, ty) {
    if (ty < 2 || ty > 13) return chrome.tint(0xFFC4C8CE, x, y, 0.16);
    final c = grain('jersey_dark_b').tint(accent, x, y, 0.14);
    return tx % 3 == 0
        ? shade(c, 0.6)
        : (tx % 3 == 1 ? mix(c, _white, 0.2) : c);
  });

  // A pulley's face: a rim, a groove, a hub with its bolt.
  page.fill(EngineAtlas.pulley, (x, y, tx, ty) {
    final dx = tx - 7.5, dy = ty - 7.5;
    final q = math.sqrt(dx * dx + dy * dy);
    final c = gun.tint(0xFF6E7074, x, y, 0.14);
    if (q > 7) return 0xFF18181C;
    if (q > 5.6) return mix(c, _white, 0.2);
    if (q > 4.4) return shade(c, 0.5);
    if (q < 1.3) return 0xFFC8CCD0;
    if (q < 2.6) return shade(c, 0.7);
    return c;
  });

  // Steel that has been hot: brown and blue stains on grey.
  page.fill(EngineAtlas.heat, (x, y, tx, ty) {
    final c = gun.tint(0xFF7C746C, x, y, 0.2);
    final k = dither(tx, ty, 0.5) ? 0.4 : 0.2;
    return (tx ~/ 4 + ty ~/ 5).isEven ? mix(c, 0xFF8A5A34, k) : c;
  });
  page.fill(EngineAtlas.polished, (x, y, tx, ty) {
    final c = chrome.tint(0xFFC8CCD2, x, y, 0.16);
    return ty < 4 ? mix(c, _white, 0.3) : (ty > 11 ? shade(c, 0.66) : c);
  });
  page.fill(EngineAtlas.cooler, (x, y, tx, ty) {
    final c = chrome.tint(0xFFB4B8BE, x, y, 0.08);
    if (ty == 0 || ty == 15) return mix(c, _white, 0.3);
    if (ty % 5 == 0) return shade(c, 0.6);
    return tx.isEven ? c : shade(c, 0.74);
  });
  page.fill(EngineAtlas.motor, (x, y, tx, ty) {
    final c = gun.tint(0xFFA4A8AC, x, y, 0.12);
    return tx % 4 == 0
        ? shade(c, 0.6)
        : (tx % 4 == 1 ? mix(c, _white, 0.2) : c);
  });

  page.fill(EngineAtlas.cable, (x, y, tx, ty) {
    final c = rubber.tint(0xFFF07A18, x, y, 0.06);
    return ty == 0 ? mix(c, _white, 0.25) : c;
  });
  page.fill(EngineAtlas.lead, (x, y, tx, ty) {
    final c = rubber.tint(leads, x, y, 0.06);
    return ty == 0 ? mix(c, _white, 0.25) : c;
  });
  page.fill(EngineAtlas.oilCap, (x, y, tx, ty) {
    final c = plastic.tint(mix(accent, 0xFF202024, 0.25), x, y, 0.08);
    // A grip across it.
    return ty >= 3 && ty <= 4 ? shade(c, 0.55) : c;
  });
  page.fill(EngineAtlas.radCap, (x, y, tx, ty) {
    final dx = tx - 3.5, dy = ty - 3.5;
    final q = math.sqrt(dx * dx + dy * dy);
    return q < 1.5 ? 0xFF8A8E94 : chrome.tint(0xFFC8CCD2, x, y, 0.14);
  });

  // An inverter's lid in the cover colour: cooling fins across it, a
  // plain raised panel at one end with its bolts.
  page.fill(EngineAtlas.inverter, (x, y, tx, ty) {
    final c = enamel.tint(cover, x, y, 0.08);
    if (tx == 0 || tx == 31 || ty == 0 || ty == 15) return shade(c, 0.6);
    if (tx >= 21) {
      if ((tx == 22 || tx == 29) && (ty == 2 || ty == 13)) return 0xFFC8CCD0;
      // (An orange flash: high voltage, no words.)
      if (tx >= 24 && tx <= 27 && ty >= 6 && ty <= 9) return 0xFFF07A18;
      return mix(c, _white, 0.08);
    }
    return tx % 3 == 0
        ? shade(c, 0.62)
        : (tx % 3 == 1 ? mix(c, _white, 0.24) : c);
  });

  // The tank: zinc-plated pressed steel, ribs pressed along it, two
  // black straps.
  page.fill(EngineAtlas.tank, (x, y, tx, ty) {
    final c = gun.tint(0xFF7C8288, x, y, 0.14);
    if (tx == 3 || tx == 12) return 0xFF25272B;
    if (ty % 5 == 2) return mix(c, _white, 0.14);
    if (ty % 5 == 3) return shade(c, 0.6);
    return c;
  });
  page.fill(EngineAtlas.silencer, (x, y, tx, ty) {
    final c = chrome.tint(0xFF8E8C88, x, y, 0.16);
    if (tx == 0 || tx == 15) return shade(c, 0.55);
    if (ty == 7) return shade(c, 0.7);
    return (tx ~/ 5 + ty ~/ 6).isOdd ? mix(c, 0xFF7A5234, 0.22) : c;
  });
  // A skid plate: alloy tread plate, slots cut across it, a bolt at each
  // corner.
  page.fill(EngineAtlas.skid, (x, y, tx, ty) {
    final c = chequer.tint(0xFFA6AAAE, x, y, 0.2);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.66);
    if ((tx == 2 || tx == 13) && (ty == 2 || ty == 13)) return 0xFF55585E;
    if ((ty == 6 || ty == 9) && tx >= 4 && tx <= 11) return _hole;
    return c;
  });
  page.swatch(EngineAtlas.chassis, gun, 0xFF5E626A, 0.16);
  page.fill(EngineAtlas.pack, (x, y, tx, ty) {
    final c = gun.tint(0xFF5A5E66, x, y, 0.12);
    if (tx == 0 || ty == 0 || tx == 15 || ty == 15) return shade(c, 0.6);
    if (tx % 5 == 2) return shade(c, 0.72);
    if (tx % 5 == 3) return mix(c, _white, 0.16);
    return c;
  });

  // The air box's lid: ribs across it, a clip at each end.
  page.fill(EngineAtlas.airBox, (x, y, tx, ty) {
    final c = plastic.tint(0xFF202024, x, y, 0.1);
    if (tx == 0 || tx == 31 || ty == 0 || ty == 15) return shade(c, 0.6);
    if ((tx == 2 || tx == 29) && ty >= 6 && ty <= 9) return 0xFFB8BCC0;
    if (tx >= 6 && tx <= 25 && ty % 4 == 1) return mix(c, _white, 0.2);
    if (tx >= 6 && tx <= 25 && ty % 4 == 2) return shade(c, 0.6);
    return c;
  });
  // A fan in its shroud: a dark ring, blades, a hub.
  page.fill(EngineAtlas.fan, (x, y, tx, ty) {
    final dx = tx - 7.5, dy = ty - 7.5;
    final q = math.sqrt(dx * dx + dy * dy);
    final shroud = plastic.tint(0xFF222226, x, y, 0.1);
    if (q > 7.2) return shroud;
    if (q > 6.3) return shade(shroud, 0.5);
    if (q < 1.8) return 0xFF3A3C42;
    final a = math.atan2(dy, dx) + q * 0.12;
    final blade = (a / (math.pi / 3)) - (a / (math.pi / 3)).floorToDouble();
    return blade < 0.55 ? 0xFF3E4046 : _hole;
  });
}
