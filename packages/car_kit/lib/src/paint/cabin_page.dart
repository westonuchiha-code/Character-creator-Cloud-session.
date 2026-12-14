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

  /// Free for the steps to come: 64 x 16 beside the dash, and 80 x 16
  /// at the foot of the engine's tiles ([EngineAtlas]).
  static const free = [Tex(64, 48, 64, 16), Tex(48, 112, 80, 16)];
}

/// The engine bay's and the underside's tiles, on the cabin page's lower
/// half (parts/engine_paint.dart).
abstract final class EngineAtlas {
  /// Cast iron (the block), cast alloy (the head, the gearbox), the cam
  /// cover's top (its ribs and bolts) and its sides.
  static const iron = Tex(0, 64, 16, 16);
  static const alloy = Tex(16, 64, 16, 16);
  static const cam = Tex(32, 64, 32, 16);
  static const camSide = Tex(64, 64, 16, 16);

  /// Hoses, black plastic (the air box, a battery's case), a radiator's
  /// core.
  static const rubber = Tex(80, 64, 16, 16);
  static const plastic = Tex(96, 64, 16, 16);
  static const core = Tex(112, 64, 16, 16);

  /// A battery's top, the bottles (coolant on the left half, washer on
  /// the right), a pod filter's pleats, a pulley's face.
  static const battery = Tex(0, 80, 16, 16);
  static const bottle = Tex(16, 80, 16, 16);
  static const filter = Tex(32, 80, 16, 16);
  static const pulley = Tex(48, 80, 16, 16);

  /// Heat-stained steel (the manifold's shield, the exhaust), polished
  /// alloy (pipes, a brace), an intercooler's core, a motor's ribs.
  static const heat = Tex(64, 80, 16, 16);
  static const polished = Tex(80, 80, 16, 16);
  static const cooler = Tex(96, 80, 16, 16);
  static const motor = Tex(112, 80, 16, 16);

  /// Orange cable, a plug lead, the oil cap, a radiator's cap.
  static const cable = Tex(0, 96, 8, 8);
  static const lead = Tex(8, 96, 8, 8);
  static const oilCap = Tex(0, 104, 8, 8);
  static const radCap = Tex(8, 104, 8, 8);

  /// An inverter's finned lid, the tank's pressed steel, a silencer, a
  /// skid plate, the chassis black (arms, axles), a battery pack.
  static const inverter = Tex(16, 96, 32, 16);
  static const tank = Tex(48, 96, 16, 16);
  static const silencer = Tex(64, 96, 16, 16);
  static const skid = Tex(80, 96, 16, 16);
  static const chassis = Tex(96, 96, 16, 16);
  static const pack = Tex(112, 96, 16, 16);

  /// The air box's lid (its ribs and clips), a radiator's fan in its
  /// shroud.
  static const airBox = Tex(0, 112, 32, 16);
  static const fan = Tex(32, 112, 16, 16);
}

/// A cabin page being painted (ARGB, not premultiplied; every texel
/// solid).
class CabinPage {
  CabinPage([Uint32List? px])
    : px =
          px ??
          (Uint32List(cabinTexels * cabinTexels)
            ..fillRange(0, cabinTexels * cabinTexels, 0xFF808080));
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
