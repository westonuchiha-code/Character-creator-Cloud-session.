/// The derby parts' picture (the .glb's image `room:car_derby`): the
/// weapons' metal, and under it pipes burnt by their own heat, a worn
/// painted board and chain links. Our own, no words.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../geometry.dart';
import '../paint/tiles.dart';
import 'weapons.dart' show WeaponFinish;
import 'weapons_paint.dart';

/// Along a pipe: its foot at the left, its mouth at the right.
const pipeRust = Tex(0, 80, 48, 16), pipeBright = Tex(48, 80, 48, 16);
const pipeMouth = Tex(96, 80, 16, 16), weld = Tex(112, 80, 16, 16);

/// The board's paint, pale: takes the number's colours.
const boardPaint = Tex(0, 96, 64, 32);
const chainLink = Tex(64, 96, 32, 16), chainEdge = Tex(64, 112, 32, 8);

const _id = 'car_derby';

int _h(int x, int y) {
  var h = (x * 73856093) ^ (y * 19349663);
  h = (h ^ (h >> 13)) * 1274126177;
  return (h >> 16) & 255;
}

/// The picture (`tex:<id>` as a piece's `room`).
String registerDerbyTexture() {
  roomTextures.putIfAbsent(
    _id,
    () => RoomTexture.made(_id, 128, 128, () {
      final px = weaponPixels(WeaponFinish.gunmetal);
      final metal = grain('gunmetal'), shine = grain('chrome');
      final enamel = grain('enamel');
      void fill(Tex t, int Function(int x, int y) c) {
        for (var y = 0; y < t.h; y++) {
          for (var x = 0; x < t.w; x++) {
            px[(t.y.toInt() + y) * 128 + t.x.toInt() + x] = to15(c(x, y));
          }
        }
      }

      double patch(int x, int y) =>
          (_h(x ~/ 4, y ~/ 3) * 0.6 + _h(x ~/ 2 + 9, y ~/ 2) * 0.4) / 255;
      int rusty(int c, int x, int y, double much) => patch(x, y) < much
          ? mix(c, _h(x, y) > 150 ? 0xFF6A3218 : 0xFF9A5028, 0.7)
          : c;
      // Raw steel: rust at its foot, straw then blue from the heat
      // further up, black round the mouth.
      fill(pipeRust, (x, y) {
        var c = metal.tint(0xFF7C7670, x, y, 0.4);
        c = rusty(c, x, y, 0.75 - x / 60);
        final e = x + (_h(x, y ~/ 2) % 3) - 1;
        if (e > 27) c = mix(c, 0xFFA8823C, 0.5);
        if (e > 33) c = mix(c, 0xFF4A5478, 0.6);
        if (e > 41) c = mix(c, 0xFF17171A, 0.75);
        return y % 8 == 2 ? mix(c, 0xFFFFFFFF, 0.16) : c;
      });
      // Bright pipe: a sharp dark line under a white one, a clamp band
      // low down, golden and blue at the top.
      fill(pipeBright, (x, y) {
        final row = y % 8;
        var c = shine.tint(0xFFB4BAC2, x, y, 0.35);
        if (row == 2) c = mix(c, 0xFFFFFFFF, 0.6);
        if (row == 5 || row == 6) c = mix(c, 0xFF3A4048, 0.55);
        if (x < 5) c = rusty(c, x, y, 0.6);
        if (x == 9 || x == 13) c = shade(c, 0.45);
        if (x > 9 && x < 13) c = metal.tint(0xFF55585E, x, y, 0.3);
        final e = x + (_h(x, y ~/ 2) % 3) - 1;
        if (e > 34) c = mix(c, 0xFFB08A48, 0.4);
        if (e > 39) c = mix(c, 0xFF56607E, 0.5);
        if (e > 44) c = mix(c, 0xFF17171A, 0.7);
        return c;
      });
      fill(pipeMouth, (x, y) {
        final dx = x - 7.5, dy = y - 7.5, d = math.sqrt(dx * dx + dy * dy);
        if (d < 5.6) return 0xFF060606;
        if (d < 6.4) return 0xFF1C1816;
        return metal.tint(0xFF6A645E, x, y, 0.3);
      });
      // The weld round a pipe's foot: burnt paint, a bright bead.
      fill(weld, (x, y) {
        if (y < 4) return (x + y) % 4 < 2 ? 0xFF8C8880 : 0xFF5A544E;
        return rusty(metal.tint(0xFF2C2826, x, y, 0.4), x + 3, y, 0.4);
      });
      // Brushed paint on ply: scuffs, a bolt at each corner.
      fill(boardPaint, (x, y) {
        var c = enamel.tint(0xFFF2F0EA, x, y, 0.16);
        if (y % 4 == 1 && _h(x ~/ 6, y) > 170) c = shade(c, 0.93);
        final p = patch(x + 21, y + 5);
        if (p < 0.17) c = mix(c, 0xFF6E6456, 0.55);
        if (x == 0 || y == 0 || x == 63 || y == 31) c = shade(c, 0.72);
        for (final bx in const [3, 60]) {
          for (final by in const [3, 28]) {
            final d = (x - bx).abs() + (y - by).abs();
            if (d < 2) c = d == 0 ? 0xFF8E9298 : 0xFF3A3C40;
          }
        }
        return c;
      });
      // A link from its flat side: a thick bent bar round a dark gap.
      fill(chainLink, (x, y) {
        final dx = math.max(0.0, (x - 15.5).abs() - 8), dy = y - 7.5;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 1.9) return 0xFF100E0E;
        if (d < 2.8) return 0xFF2A2622;
        var c = metal.tint(0xFF8A8A8C, x, y, 0.4);
        if (d > 4.4 && d < 5.6 && dy < 1) c = mix(c, 0xFFFFFFFF, 0.3);
        if (d > 6.6) c = shade(c, 0.55);
        return rusty(c, x + 5, y + 2, 0.22);
      });
      fill(chainEdge, (x, y) {
        var c = metal.tint(0xFF6A645E, x, y, 0.4);
        if (y == 2) c = mix(c, 0xFFFFFFFF, 0.25);
        if (y > 5) c = shade(c, 0.65);
        return rusty(c, x, y + 11, 0.22);
      });
      return px;
    }),
  );
  return _id;
}
