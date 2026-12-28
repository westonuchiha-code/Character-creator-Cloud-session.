/// The weapons' own picture (the .glb's image `room:car_weapons_<finish>`,
/// one a finish): painted or bare metal over the owner's photo grain, worn
/// at its edges; a drilled barrel sleeve, brass rounds, an ammunition box,
/// grips, muzzles, rockets. Our own, no words.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../geometry.dart';
import '../paint/tiles.dart';
import 'weapons.dart';

/// The picture's side in texels.
const weaponPage = 128.0;

/// The tiles in the finish's own paint: everything left of [_coatX] and
/// above [_coatY] takes the painted finish's colour.
const _coatX = 96.0, _coatY = 32.0;
const coat = Tex(0, 0, 48, 32), coatSide = Tex(48, 0, 48, 16);
const coatPlate = Tex(48, 16, 48, 16);

const ammoSide = Tex(96, 0, 32, 32);
const steel = Tex(0, 32, 48, 16), sleeve = Tex(48, 32, 48, 16);
const rounds = Tex(96, 32, 32, 16);
const bore = Tex(0, 48, 16, 16), bigBore = Tex(16, 48, 16, 16);
const grip = Tex(32, 48, 16, 16), dark = Tex(48, 48, 16, 16);
const lens = Tex(64, 48, 16, 16), nozzle = Tex(80, 48, 16, 16);
const brass = Tex(96, 48, 16, 16), rubber = Tex(112, 48, 16, 16);
const rocketSkin = Tex(0, 64, 32, 16), rocketNose = Tex(32, 64, 16, 16);
const bright = Tex(48, 64, 16, 16), ammoTop = Tex(64, 64, 32, 16);
const slats = Tex(96, 64, 32, 16);

/// Whether the texel ([u], [v]) (0..1) is in the finish's own paint.
bool isCoat(double u, double v) =>
    u * weaponPage < _coatX && v * weaponPage < _coatY;

String weaponTexture(WeaponFinish f) => 'car_weapons_${f.name}';

int _hash(int x, int y) {
  var h = (x * 73856093) ^ (y * 19349663);
  h = (h ^ (h >> 13)) * 1274126177;
  return (h >> 16) & 255;
}

/// Soft patches, 0..1 (rust, worn paint): value noise at two sizes.
double _patch(int x, int y, int seed) {
  double at(double s) {
    final fx = x / s, fy = y / s;
    final ix = fx.floor(), iy = fy.floor();
    double h(int a, int b) => _hash(a + seed * 31, b + seed * 17) / 255;
    final tx = fx - ix, ty = fy - iy;
    final a = h(ix, iy) + (h(ix + 1, iy) - h(ix, iy)) * tx;
    final b = h(ix, iy + 1) + (h(ix + 1, iy + 1) - h(ix, iy + 1)) * tx;
    return a + (b - a) * ty;
  }

  return 0.65 * at(7) + 0.35 * at(3);
}

Uint32List _paint(WeaponFinish f) {
  final px = Uint32List(128 * 128);
  final metal = grain('gunmetal'), shine = grain('chrome');
  final enamel = grain('enamel');
  final scrap = f == WeaponFinish.scrap;
  final (skin, bare, steelC, ammo) = switch (f) {
    WeaponFinish.gunmetal => (0xFF4B4D51, 0xFF8E9298, 0xFF383B42, 0xFF5E6A3E),
    WeaponFinish.olive => (0xFF666E42, 0xFF4A4C48, 0xFF3B3D3E, 0xFF515A34),
    WeaponFinish.scrap => (0xFF6E5C50, 0xFFA2948A, 0xFF57483F, 0xFF6F5A3A),
    WeaponFinish.painted => (0xFFE6E4DE, 0xFF55585E, 0xFF383B42, 0xFF5E6A3E),
  };
  int rust(int c, int x, int y, double much) {
    final n = _patch(x, y, 5);
    if (n < 1 - much) return c;
    final deep = _patch(x + 40, y + 9, 8) > 0.55;
    return mix(c, deep ? 0xFF6A3218 : 0xFFA4562A, n > 1.12 - much ? 0.85 : 0.5);
  }

  void fill(Tex t, int Function(int x, int y) c) {
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        final ax = t.x.toInt() + x, ay = t.y.toInt() + y;
        px[ay * 128 + ax] = to15(c(x, y));
      }
    }
  }

  // The finish: over the photo grain, chipped to bare metal (a gunmetal's
  // edges only rubbed bright), streaked with rust on scrap.
  int coated(int x, int y, {double chips = 0.24}) {
    // (Bare metal wears through in small spots, not in patches.)
    if (f == WeaponFinish.gunmetal) chips -= 0.06;
    var c = (f == WeaponFinish.painted || f == WeaponFinish.olive)
        ? enamel.tint(skin, x, y, 0.14)
        : metal.tint(skin, x, y, 0.3);
    final worn = _patch(x + 13, y + 5, 3);
    if (worn < chips) {
      c = mix(c, metal.tint(bare, x, y, 0.3), worn < chips - 0.06 ? 0.8 : 0.4);
    }
    return scrap ? rust(c, x, y, 0.62) : c;
  }

  fill(coat, (x, y) => coated(x, y, chips: 0.2));
  int line(int x, int y, Tex t, int c, {required bool edge}) {
    // (An edge: lit above and left, dark below and right.)
    if (!edge) return c;
    if (y == 0 || x == 0) return mix(c, bare, 0.55);
    if (y == t.h - 1 || x == t.w - 1) return shade(c, 0.6);
    return c;
  }

  // A receiver's side: a pressed panel, an ejection port, pins, a slot.
  fill(coatSide, (x, y) {
    var c = line(x, y, coatSide, coated(x + 60, y), edge: true);
    if (y == 11 && x > 2 && x < 45) c = shade(c, 0.55);
    if (y == 12 && x > 2 && x < 45) c = mix(c, 0xFFFFFFFF, 0.16);
    if (x > 26 && x < 38 && y > 3 && y < 9) {
      c = y == 4 || x == 27 ? 0xFF0E0E10 : 0xFF1E1F22;
      if (y == 7 && x > 29) c = shade(bare, 0.8);
    }
    for (final (px0, py0) in const [
      (5, 4),
      (12, 4),
      (5, 13),
      (42, 13),
      (24, 13),
    ]) {
      final d = (x - px0).abs() + (y - py0).abs();
      if (d == 0) c = mix(c, 0xFFFFFFFF, 0.45);
      if (d == 1) c = shade(c, 0.6);
    }
    if (x == 19 && y < 11) c = shade(c, 0.6);
    return c;
  });
  // A plate: bolts at its corners and along it.
  fill(coatPlate, (x, y) {
    var c = line(x, y, coatPlate, coated(x + 7, y + 40), edge: true);
    for (final bx in const [4, 17, 30, 43]) {
      for (final by in const [3, 12]) {
        final d = math.max((x - bx).abs(), (y - by).abs());
        if (d == 1) c = (x < bx || y < by) ? mix(c, bare, 0.7) : shade(c, 0.5);
        if (d == 0) c = shade(c, 0.85);
      }
    }
    return c;
  });
  // The ammunition box: pressed ribs, a rim, a latch.
  fill(ammoSide, (x, y) {
    var c = enamel.tint(ammo, x, y, 0.16);
    if (_patch(x + 3, y + 70, 4) < 0.2) c = metal.tint(0xFF4A4C48, x, y, 0.3);
    if (scrap) c = rust(c, x + 9, y + 3, 0.5);
    if (y < 4) c = mix(c, 0xFFFFFFFF, 0.12);
    if (y == 4) c = shade(c, 0.5);
    final frame = x > 4 && x < 27 && y > 8 && y < 28;
    if (frame && (x == 5 || y == 9)) c = shade(c, 0.6);
    if (frame && (x == 26 || y == 27)) c = mix(c, 0xFFFFFFFF, 0.25);
    if (frame && (x == 12 || x == 19) && y > 9 && y < 27) c = shade(c, 0.72);
    if (frame && (x == 13 || x == 20) && y > 9 && y < 27) {
      c = mix(c, 0xFFFFFFFF, 0.18);
    }
    if (x > 13 && x < 18 && y > 2 && y < 8) c = shade(0xFF9AA0A8, 0.9 - y / 16);
    if (x == 0 || y == 31 || x == 31) c = shade(c, 0.62);
    return c;
  });
  fill(ammoTop, (x, y) {
    var c = enamel.tint(ammo, x + 5, y, 0.16);
    if (scrap) c = rust(c, x + 1, y + 23, 0.5);
    if (x == 0 || y == 0 || x == 31 || y == 15) return shade(c, 0.62);
    if ((y == 6 || y == 10) && x > 9 && x < 22) return 0xFF2A2C2E;
    if ((x == 9 || x == 22) && y > 5 && y < 11) return 0xFF2A2C2E;
    return c;
  });
  // Blued steel, a bright line rubbed along it.
  fill(steel, (x, y) {
    var c = metal.tint(steelC, x, y, 0.34);
    if (y % 8 == 2 && _hash(x ~/ 3, y) > 90) c = mix(c, bare, 0.4);
    if (scrap) c = rust(c, x + 21, y + 11, 0.55);
    return c;
  });
  // The sleeve: round holes drilled right through, row by row.
  fill(sleeve, (x, y) {
    var c = metal.tint(steelC, x + 3, y + 3, 0.34);
    if (scrap) c = rust(c, x + 21, y + 40, 0.5);
    final row = y ~/ 8;
    final lx = (x + row * 4) % 8, ly = y % 8;
    final d = (lx - 3.5) * (lx - 3.5) + (ly - 3.5) * (ly - 3.5);
    if (d < 6.8) return ly < 3 ? 0xFF08080A : 0xFF141416;
    if (d < 12) return ly > 3 ? mix(c, bare, 0.6) : shade(c, 0.7);
    return c;
  });
  // Rounds in their links: brass cases side by side, copper tips.
  fill(rounds, (x, y) {
    final lx = x % 4;
    if (lx == 3) return 0xFF1C1A18;
    final k = lx == 0 ? 0.78 : (lx == 1 ? 1.12 : 0.92);
    if (y < 5) {
      if (y < 2 && lx != 1) return 0xFF1C1A18;
      return shade(0xFFA85A34, k);
    }
    if (y == 8 || y == 12) return shade(0xFF43464A, k);
    return shade(0xFFC9A044, k * (y == 15 ? 0.75 : 1));
  });
  fill(brass, (x, y) => shine.tint(0xFFC09A48, x, y, 0.3));
  fill(
    bright,
    (x, y) => shine.tint(scrap ? 0xFF8A7A6C : 0xFFA6ACB4, x, y, 0.4),
  );
  // A muzzle: a dark hole in a bright worn ring; a big one with its rifling.
  int hole(int x, int y, double r, {bool rifled = false}) {
    final dx = x - 7.5, dy = y - 7.5, d = math.sqrt(dx * dx + dy * dy);
    if (d < r - 1) return 0xFF060607;
    if (d < r) {
      if (rifled && ((math.atan2(dy, dx) * 8 / math.pi).floor()).isEven) {
        return 0xFF2E3034;
      }
      return 0xFF121214;
    }
    if (d < r + 1.2) return mix(steelC, bare, dy > 0 ? 0.8 : 0.35);
    return metal.tint(steelC, x, y, 0.3);
  }

  fill(bore, (x, y) => hole(x, y, 4.2));
  fill(bigBore, (x, y) => hole(x, y, 5.8, rifled: true));
  fill(grip, (x, y) {
    final c = metal.tint(0xFF5E3A26, x, y, 0.3);
    return y % 4 == 3
        ? shade(c, 0.6)
        : (y % 4 == 0 ? mix(c, 0xFFFFFFFF, 0.12) : c);
  });
  fill(dark, (x, y) => metal.tint(0xFF16171A, x, y, 0.3));
  fill(rubber, (x, y) => metal.tint(0xFF26272A, x, y, 0.3));
  // A sight's glass: deep blue, a glint across it.
  fill(lens, (x, y) {
    if (x == 0 || y == 0 || x == 15 || y == 15) return 0xFF1A1B1E;
    final t = x + y;
    if (t > 9 && t < 13) return 0xFF9CC8DC;
    return mix(0xFF1C3A50, 0xFF3C7896, (15 - y) / 15);
  });
  // A rocket motor's end: a dark throat in a ring.
  fill(nozzle, (x, y) => hole(x, y, 5));
  // A rocket: off-white, two dark bands and a red one, a seam.
  fill(rocketSkin, (x, y) {
    var c = enamel.tint(scrap ? 0xFFB9A88E : 0xFFDAD6C6, x, y, 0.16);
    if (x == 4 || x == 5 || x == 24) c = 0xFF34363A;
    if (x > 25 && x < 30) c = enamel.tint(0xFFC23A2A, x, y, 0.2);
    if (x == 14) c = shade(c, 0.72);
    if (y % 8 == 7) c = shade(c, 0.84);
    return scrap ? rust(c, x + 4, y + 60, 0.42) : c;
  });
  fill(rocketNose, (x, y) {
    if (x > 13) return 0xFF34363A;
    return enamel.tint(0xFFC23A2A, x, y, 0.2);
  });
  // A deck of slats, dark between.
  fill(slats, (x, y) {
    final c = coated(x + 31, y + 57);
    final base = f == WeaponFinish.painted ? metal.tint(steelC, x, y, 0.3) : c;
    return switch (x % 8) {
      0 => mix(base, bare, 0.5),
      6 => shade(base, 0.5),
      7 => 0xFF0C0C0E,
      _ => base,
    };
  });
  return px;
}

/// The finish [f]'s texels, new (derby_paint.dart paints its own under
/// them).
Uint32List weaponPixels(WeaponFinish f) => _paint(f);

/// The picture of the finish [f] (`tex:<id>` as a piece's `room`).
String registerWeaponTexture(WeaponFinish f) {
  final id = weaponTexture(f);
  roomTextures.putIfAbsent(
    id,
    () => RoomTexture.made(id, 128, 128, () => _paint(f)),
  );
  return id;
}
