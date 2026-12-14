/// The interior parts' own texture page (the plan's "parts/interior
/// page"): seat covers, the steering wheel, dials, mats, a cage's paint,
/// harness webbing and swatches of the cabin's materials. Half the body
/// page's size; the same for a modelled body and a grey box.
library;

import 'dart:typed_data';

import '../geometry.dart';
import 'tiles.dart';

/// The cabin page's size in PS1 texels.
const cabinTexels = 128;

/// The cabin page's regions.
abstract final class CabinAtlas {
  /// A seat's sides and bolsters, and its panels (the cover's pattern).
  static const seat = Tex(0, 0, 32, 32);
  static const insert = Tex(32, 0, 32, 32);

  /// Mats, a dial, a screen, a cage's painted tube.
  static const mat = Tex(64, 0, 16, 16);
  static const gauge = Tex(80, 0, 16, 16);
  static const screen = Tex(96, 0, 32, 16);
  static const cage = Tex(64, 16, 16, 16);

  /// Harness webbing (along the tile) and its buckle.
  static const belt = Tex(80, 16, 16, 8);
  static const buckle = Tex(80, 24, 8, 8);

  /// What is inside a clear knob.
  static const charm = Tex(88, 24, 8, 8);

  /// The steering wheel: its rim, its spokes, its boss.
  static const grip = Tex(96, 16, 16, 16);
  static const spoke = Tex(112, 16, 16, 8);
  static const boss = Tex(112, 24, 16, 8);

  /// Swatches: dark trim plastic, bright metal, carpet, a knob's black,
  /// a load floor's board, a runner's metal.
  static const dark = Tex(0, 32, 16, 16);
  static const chrome = Tex(16, 32, 16, 16);
  static const carpet = Tex(32, 32, 16, 16);
  static const knob = Tex(48, 32, 16, 16);
  static const board = Tex(64, 32, 16, 16);
  static const runner = Tex(80, 32, 16, 8);
  static const pedal = Tex(80, 40, 8, 8);

  /// A grey box's own dash face (a modelled body has its own on its
  /// page).
  static const dash = Tex(0, 48, 64, 16);

  /// Free for the steps to come (the engine bay's parts): the page's
  /// lower half, and 64 x 16 beside the dash.
  static const free = [Tex(64, 48, 64, 16), Tex(0, 64, 128, 64)];
}

/// A cabin page being painted (ARGB, not premultiplied; every texel
/// solid).
class CabinPage {
  CabinPage()
    : px = Uint32List(cabinTexels * cabinTexels)
        ..fillRange(0, cabinTexels * cabinTexels, 0xFF808080);
  final Uint32List px;

  /// Paints [t]: [f] gives each texel's colour from its place on the
  /// page ([x], [y]) and in the region ([tx], [ty]: texels from its top
  /// left).
  void fill(Tex t, int Function(int x, int y, int tx, int ty) f) {
    final x0 = t.x.toInt(), y0 = t.y.toInt();
    for (var y = y0; y < y0 + t.h.toInt(); y++) {
      for (var x = x0; x < x0 + t.w.toInt(); x++) {
        px[y * cabinTexels + x] = to15(f(x, y, x - x0, y - y0));
      }
    }
  }

  /// [t] in [color] with [g]'s grain.
  void swatch(Tex t, Grain g, int color, [double swing = 0.12]) =>
      fill(t, (x, y, _, _) => g.tint(color, x, y, swing));
}
