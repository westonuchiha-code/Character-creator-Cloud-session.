/// What shows in a lit window at night, drawn in code (spread into
/// roomTextures): a look into the room behind the glass, so a lit pane
/// is a room with its lamp on, not a flat card. Light tones only: the
/// pane's own colour (warm, pale, cool: building_build.dart) tints them.
///
/// `nl_windows`, 256 texels square, four rows of 64, each tiling along:
///
/// * row 0, a shop seen through its front: strip lights on the ceiling,
///   shelves of goods on the back wall, a counter, the floor's shine;
/// * row 1, four rooms side by side: curtains drawn back under a
///   ceiling lamp; a blind half down, a plant on the sill; a bare room,
///   shelves on its back wall and a door; net curtains, a table lamp
///   low to one side;
/// * row 2, an office floor: tube lights along the ceiling, desks and
///   cabinets, a pillar between its bays;
/// * row 3, plain light (a lamp's lens, a lit band: no room behind).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'skater_art.dart' show RoomTexture;

/// The lit windows' picture, its size, and how many rows and rooms.
const litWindowsTexture = 'nl_windows';
const litWindowsSize = 256, litWindowsRows = 4, litWindowsRooms = 4;

/// The rows of [litWindowsTexture].
const litRowShop = 0, litRowRooms = 1, litRowOffice = 2, litRowPlain = 3;

double _hash(int a, int b, int seed) {
  var h = (a * 374761393 + b * 668265263 + seed * 1274126177) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 0xffff;
}

/// A warm paper tone [k] bright (0..1): the room's wall in its lamp's
/// light, a little redder as it darkens.
int _tone(double k, [int tint = 0xFFFFFFFF]) {
  final v = k.clamp(0.0, 1.0);
  int ch(int s, double fall) =>
      ((tint >> s & 255) * (v + (1 - v) * fall * v)).round().clamp(0, 255);
  return 0xFF000000 | ch(16, 0.22) << 16 | ch(8, 0.08) << 8 | ch(0, -0.1);
}

/// Steps of light, as a low-colour picture has them (no smooth fade).
double _step(double v, [int steps = 7]) => (v * steps).round() / steps;

/// How lit a spot is by a lamp at ([lx], [ly]), [reach] texels.
double _lamp(double x, double y, double lx, double ly, double reach) {
  final d2 = ((x - lx) * (x - lx) + (y - ly) * (y - ly)) / (reach * reach);
  return 1 / (1 + d2 * 2.2);
}

void _room(Uint32List px, int ox, int oy, int kind) {
  const s = 64;
  void set(int x, int y, int c) {
    if (x < 0 || y < 0 || x >= s || y >= s) return;
    px[(oy + y) * litWindowsSize + ox + x] = c;
  }

  // (The lamp: where it hangs or stands.)
  final (lx, ly, reach) = switch (kind) {
    0 => (32.0, 13.0, 34.0),
    1 => (22.0, 8.0, 40.0),
    2 => (40.0, 6.0, 38.0),
    _ => (15.0, 38.0, 30.0),
  };
  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      // (The back wall, in the lamp's light; darker down to the floor
      // and into the corners.)
      var k = 0.5 + 0.5 * _lamp(x + 0.5, y + 0.5, lx, ly, reach);
      // (The ceiling's line and the skirting: the room has a depth.)
      if (y < 5) k *= 0.86;
      if (y > 56) k *= 0.78;
      k += (_hash(x, y, 31 + kind) - 0.5) * 0.03;
      set(x, y, _tone(_step(k)));
    }
  }
  void rect(int x0, int y0, int x1, int y1, double k, [int tint = -1]) {
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        final l = 0.55 + 0.45 * _lamp(x + 0.5, y + 0.5, lx, ly, reach);
        set(x, y, _tone(_step(k * l), tint == -1 ? 0xFFFFFFFF : tint));
      }
    }
  }

  switch (kind) {
    case 0:
      // A ceiling lamp: its flex, its shade, the bright under it.
      rect(31, 0, 33, 8, 0.42);
      for (var y = 8; y < 15; y++) {
        final half = 3 + (y - 8);
        rect(32 - half, y, 32 + half, y + 1, 0.62, 0xFFFFD0A0);
      }
      rect(27, 15, 37, 17, 1.25);
      // A picture on the wall, a chair's back low down.
      rect(42, 24, 52, 33, 0.6, 0xFFE0C8B0);
      rect(43, 25, 51, 32, 0.78, 0xFFC8E0D8);
      rect(8, 46, 22, 64, 0.46, 0xFFE8B0A0);
      rect(10, 42, 20, 46, 0.5, 0xFFE8B0A0);
      // Curtains drawn back either side, in folds.
      for (var x = 0; x < 13; x++) {
        final fold = 0.5 + 0.16 * math.sin(x * 1.5);
        for (var y = 0; y < s; y++) {
          // (Gathered at the waist by a tie.)
          final w = 13 - (y > 30 && y < 40 ? 4 : 0) - (y >= 40 ? 2 : 0);
          if (x < w) {
            set(x, y, _tone(_step(fold), 0xFFFFB8A0));
            set(s - 1 - x, y, _tone(_step(fold * 0.94), 0xFFFFB8A0));
          }
        }
      }
      rect(0, 0, s, 3, 0.4, 0xFFE8B090);
    case 1:
      // A blind half down: slats, the cord; a plant on the sill.
      for (var y = 0; y < 30; y++) {
        final slat = y % 5;
        for (var x = 0; x < s; x++) {
          final l = 0.7 + 0.3 * _lamp(x + 0.5, y + 0.5, lx, ly, reach);
          set(
            x,
            y,
            _tone(
              _step((slat == 4 ? 0.48 : 0.8 + slat * 0.03) * l),
              0xFFF4EAD8,
            ),
          );
        }
      }
      rect(0, 30, s, 32, 0.4);
      rect(54, 32, 55, 46, 0.4);
      // (The plant: a pot, leaves fanning up.)
      rect(38, 54, 48, 64, 0.4, 0xFFE89070);
      for (final (cx, cy, r) in const [
        (43, 46, 6),
        (37, 49, 4),
        (49, 48, 4),
        (43, 39, 3),
      ]) {
        for (var y = -r; y <= r; y++) {
          for (var x = -r; x <= r; x++) {
            if (x * x + y * y <= r * r) {
              set(
                cx + x,
                cy + y,
                _tone(_step(0.36 + 0.08 * _hash(x, y, 5)), 0xFF90D890),
              );
            }
          }
        }
      }
      // A cupboard's corner behind.
      rect(4, 40, 20, 64, 0.58, 0xFFE8C8A0);
      rect(5, 42, 19, 51, 0.66, 0xFFE8C8A0);
    case 2:
      // A bare room: a strip of shelves, a door standing shut.
      rect(6, 20, 34, 22, 0.44, 0xFFD8B090);
      rect(6, 34, 34, 36, 0.44, 0xFFD8B090);
      for (final (x0, x1, top, tint) in const [
        (8, 12, 12, 0xFFE8A0A0),
        (12, 15, 10, 0xFFA0C8E8),
        (15, 20, 13, 0xFFE8D8A0),
        (24, 31, 14, 0xFFB0E0B8),
        (9, 17, 27, 0xFFD0B0E0),
        (20, 24, 25, 0xFFE8B890),
        (24, 27, 26, 0xFFA0C8E8),
      ]) {
        rect(x0, top, x1, top < 20 ? 20 : 34, 0.62, tint);
      }
      rect(44, 18, 60, 64, 0.5, 0xFFD8B898);
      rect(46, 20, 58, 40, 0.58, 0xFFD8B898);
      rect(46, 43, 58, 62, 0.58, 0xFFD8B898);
      rect(47, 40, 49, 43, 0.9);
      // (The ceiling light: a bright bar.)
      rect(32, 4, 48, 7, 1.3);
    default:
      // Net curtains right across: soft upright folds; a table lamp low
      // on one side, its shade bright, a table's edge.
      for (var y = 0; y < s; y++) {
        for (var x = 0; x < s; x++) {
          final fold =
              0.82 + 0.1 * math.sin(x * 0.9 + math.sin(y * 0.11) * 1.5);
          final l = 0.55 + 0.6 * _lamp(x + 0.5, y + 0.5, lx, ly, reach);
          set(x, y, _tone(_step(fold * l, 9), 0xFFFFF4E4));
        }
      }
      for (var y = 30; y < 40; y++) {
        final half = 4 + (y - 30) ~/ 2;
        rect(15 - half, y, 15 + half, y + 1, 1.3, 0xFFFFE0B0);
      }
      rect(14, 40, 16, 50, 0.5);
      rect(0, 50, 34, 53, 0.5, 0xFFD8A888);
      rect(4, 53, 7, 64, 0.46, 0xFFD8A888);
      rect(28, 53, 31, 64, 0.46, 0xFFD8A888);
      // (A hem along the top: the rail.)
      rect(0, 0, s, 2, 0.45);
  }
}

void _shop(Uint32List px) {
  const w = litWindowsSize, h = 64;
  // (How lit: under two strip lights, wrapping along.)
  double light(int x, int y) {
    var k = 0.0;
    for (final lx in const [32.0, 96.0, 160.0, 224.0]) {
      var dx = (x + 0.5 - lx).abs();
      if (dx > w / 2) dx = w - dx;
      k = math.max(k, 1 / (1 + (dx * dx * 0.5 + (y - 4.0) * (y - 4.0)) / 900));
    }
    return 0.6 + 0.4 * k;
  }

  void set(int x, int y, double k, [int tint = 0xFFFFFFFF]) {
    if (y < 0 || y >= h) return;
    final xx = x % w;
    px[y * w + xx] = _tone(_step(k * light(xx, y), 8), tint);
  }

  void rect(int x0, int y0, int x1, int y1, double k, [int tint = 0xFFFFFFFF]) {
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        set(x, y, k, tint);
      }
    }
  }

  // The back wall, the ceiling's edge, the floor and its shine.
  rect(0, 0, w, h, 0.84);
  rect(0, 0, w, 3, 0.6);
  rect(0, 52, w, h, 0.66, 0xFFE8E0D0);
  rect(0, 52, w, 53, 0.5);
  for (final lx in const [32, 96, 160, 224]) {
    rect(lx - 14, 3, lx + 14, 6, 1.4);
    rect(lx - 9, 56, lx + 9, 58, 0.8, 0xFFE8E0D0);
  }
  // Shelves along the back wall, goods standing on them: small blocks
  // in a handful of colours, gaps where something sold.
  const goods = [
    0xFFE89088,
    0xFF88B8E8,
    0xFFE8D080,
    0xFF98D8A0,
    0xFFD0A0E0,
    0xFFE8B080,
    0xFFF0F0F0,
  ];
  for (final (bay0, bay1) in const [
    (4, 58),
    (70, 124),
    (132, 186),
    (198, 252),
  ]) {
    rect(bay0, 10, bay1, 50, 0.7, 0xFFE0D0C0);
    for (var shelf = 0; shelf < 3; shelf++) {
      final y1 = 22 + shelf * 13;
      rect(bay0, y1, bay1, y1 + 2, 0.46, 0xFFD0B8A0);
      var x = bay0 + 1;
      var i = 0;
      while (x < bay1 - 3) {
        final r = _hash(x, shelf, bay0);
        final gw = 2 + (r * 4).floor(),
            gh = 4 + (_hash(x, shelf, 7) * 6).floor();
        if (r > 0.14) {
          final tint =
              goods[(_hash(i, shelf, bay0 + 3) * goods.length).floor()];
          rect(x, y1 - gh, math.min(x + gw, bay1 - 1), y1, 0.74, tint);
          // (A paler band on some: a label, no writing.)
          if (gh > 6 && r > 0.5) {
            rect(x, y1 - gh + 2, math.min(x + gw, bay1 - 1), y1 - gh + 4, 0.92);
          }
        }
        x += gw + 1;
        i++;
      }
    }
  }
  // A counter before the gap between the bays, a till's shape on it.
  rect(52, 40, 78, 54, 0.52, 0xFFE0B8A0);
  rect(52, 40, 78, 42, 0.72, 0xFFE8D8C8);
  rect(60, 33, 68, 40, 0.42, 0xFFB0B8C8);
  rect(61, 34, 67, 37, 0.95, 0xFFB8E8D8);
  // A rack of hanging things before the other gap: a rail, shapes
  // under it.
  rect(184, 30, 202, 31, 0.45);
  for (var k = 0; k < 5; k++) {
    rect(185 + k * 3, 31, 187 + k * 3, 44 + (k * 5) % 4, 0.64, goods[k]);
  }
  rect(192, 31, 193, 54, 0.4);
}

void _office(Uint32List px) {
  const w = litWindowsSize, oy = 64 * litRowOffice;
  double light(int x, int y) {
    // (Tube lights in a row along the ceiling, every 32 texels.)
    final dx = ((x + 16) % 32 - 16).abs();
    return 0.62 + 0.38 / (1 + (dx * dx * 0.6 + (y - 5.0) * (y - 5.0)) / 500);
  }

  void rect(int x0, int y0, int x1, int y1, double k, [int tint = 0xFFFFFFFF]) {
    for (var y = math.max(0, y0); y < math.min(64, y1); y++) {
      for (var x = x0; x < x1; x++) {
        final xx = x % w;
        px[(oy + y) * w + xx] = _tone(_step(k * light(xx, y), 8), tint);
      }
    }
  }

  rect(0, 0, w, 64, 0.82, 0xFFF0F4FF);
  rect(0, 0, w, 3, 0.58);
  for (var x = 0; x < w; x += 32) {
    rect(x + 5, 4, x + 27, 6, 1.4);
  }
  for (var bay = 0; bay < 4; bay++) {
    final x0 = bay * 64;
    // (A pillar between the bays.)
    rect(x0, 0, x0 + 5, 64, 0.5, 0xFFD8D8E0);
    switch (bay) {
      case 0:
        // Desks, a screen's back on each, a chair.
        rect(x0 + 10, 44, x0 + 34, 47, 0.5, 0xFFD8C0A8);
        rect(x0 + 12, 47, x0 + 14, 64, 0.45);
        rect(x0 + 30, 47, x0 + 32, 64, 0.45);
        rect(x0 + 17, 34, x0 + 27, 43, 0.4, 0xFFB8C0D0);
        rect(x0 + 40, 38, x0 + 50, 52, 0.44, 0xFF90A8D0);
        rect(x0 + 44, 52, x0 + 46, 64, 0.4);
      case 1:
        // Filing cabinets along the back wall, a board over them.
        for (var k = 0; k < 3; k++) {
          rect(x0 + 10 + k * 14, 34, x0 + 22 + k * 14, 64, 0.56, 0xFFC8D0C8);
          rect(x0 + 12 + k * 14, 38, x0 + 20 + k * 14, 40, 0.42);
          rect(x0 + 12 + k * 14, 50, x0 + 20 + k * 14, 52, 0.42);
        }
        rect(x0 + 14, 14, x0 + 46, 28, 0.94);
        rect(x0 + 14, 14, x0 + 46, 15, 0.5);
        rect(x0 + 14, 27, x0 + 46, 28, 0.5);
      case 2:
        // A screen dividing the floor, a tall plant, a desk's end.
        rect(x0 + 8, 30, x0 + 40, 64, 0.6, 0xFFB8C8E0);
        rect(x0 + 8, 30, x0 + 40, 32, 0.46);
        rect(x0 + 48, 52, x0 + 56, 64, 0.42, 0xFFE0A080);
        for (final (cx, cy, r) in const [
          (52, 44, 6),
          (49, 36, 4),
          (55, 38, 4),
        ]) {
          for (var y = -r; y <= r; y++) {
            for (var x = -r; x <= r; x++) {
              if (x * x + y * y <= r * r) {
                rect(
                  x0 + cx + x,
                  cy + y,
                  x0 + cx + x + 1,
                  cy + y + 1,
                  0.4,
                  0xFF90D890,
                );
              }
            }
          }
        }
      default:
        // A blind part-way down this bay, a desk lamp under it.
        for (var y = 3; y < 26; y++) {
          rect(x0 + 5, y, x0 + 64, y + 1, y % 4 == 3 ? 0.5 : 0.86, 0xFFF4EAD8);
        }
        rect(x0 + 12, 46, x0 + 50, 49, 0.5, 0xFFD8C0A8);
        rect(x0 + 16, 49, x0 + 18, 64, 0.45);
        rect(x0 + 44, 49, x0 + 46, 64, 0.45);
        rect(x0 + 24, 38, x0 + 32, 42, 1.3, 0xFFFFE0B0);
        rect(x0 + 27, 42, x0 + 29, 46, 0.45);
    }
  }
}

Uint32List _windows() {
  const s = litWindowsSize;
  final px = Uint32List(s * s);
  _shop(px);
  for (var k = 0; k < litWindowsRooms; k++) {
    _room(px, k * 64, 64 * litRowRooms, k);
  }
  _office(px);
  // (Plain light.)
  px.fillRange(64 * litRowPlain * s, s * s, 0xFFFFFFFF);
  return px;
}

/// The lit windows' picture by id.
final nightTextures = <String, RoomTexture>{
  litWindowsTexture: RoomTexture.made(
    litWindowsTexture,
    litWindowsSize,
    litWindowsSize,
    _windows,
  ),
};
