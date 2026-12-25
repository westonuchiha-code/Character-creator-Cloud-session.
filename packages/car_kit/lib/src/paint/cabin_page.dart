/// The interior parts' own texture page (the plan's "parts/interior
/// page"): seat covers, the steering wheel, dials, mats, a cage's paint,
/// harness webbing and swatches of the cabin's materials; the engine's
/// tiles; what fills the back ([BackAtlas]). The body page's size; the
/// same for a modelled body and a grey box.
library;

import 'dart:typed_data';

import '../geometry.dart';
import 'tiles.dart';

/// The cabin page's size in PS1 texels.
const cabinTexels = 256;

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

  /// A taxi's fare meter: its face (parts/service_build.dart).
  static const meter = Tex(64, 48, 16, 8);

  /// Curtain cloth, its pleats down the tile; a dash ornament's tiles
  /// (a helmet's shell and visor, a nodding dog's face and coat). Painted
  /// only on a car that has them.
  static const curtain = Tex(80, 48, 16, 16);
  static const shell = Tex(96, 48, 8, 8);
  static const visor = Tex(104, 48, 8, 8);
  static const dogFace = Tex(96, 56, 8, 8);
  static const dogCoat = Tex(104, 56, 8, 8);

  /// Free for the steps to come: 16 x 16 and 16 x 8 beside the dash and
  /// the fare meter's face, 80 x 16 at the foot of the engine's tiles ([EngineAtlas]) and two strips left
  /// in the top right quarter (the rest: [WearAtlas]).
  static const free = [
    Tex(112, 48, 16, 16),
    Tex(64, 56, 16, 8),
    Tex(48, 112, 80, 16),
    Tex(160, 88, 48, 8),
    // (The rest of this strip: the shop box's, parts/shop_box.dart.)
    Tex(240, 112, 16, 16),
  ];
}

/// The interior's condition (parts/interior_wear.dart), in the cabin
/// page's top right quarter: blank on the page a car is built with, filled
/// on each condition's own page (parts/interior_wear_paint.dart). The
/// body's own cabin tiles (its carpet, roof lining, dash face and the trim
/// swatches its cabin shows) are copied here so that a worn cabin is
/// skinned from one page; then the tiles a few faces are given instead of
/// their own (a worn bolster, a split seam, a stain, char, a cracked dash
/// top, a scuffed door card).
abstract final class WearAtlas {
  /// A seat's panel worn in, stained, split at a seam, charred (the
  /// insert's size: a panel shows its whole tile).
  static const insertWorn = Tex(128, 0, 32, 32);
  static const insertStain = Tex(160, 0, 32, 32);
  static const insertTorn = Tex(192, 0, 32, 32);
  static const insertChar = Tex(224, 0, 32, 32);

  /// A seat's sides worn through, split, charred.
  static const seatWorn = Tex(128, 32, 32, 32);
  static const seatTorn = Tex(160, 32, 32, 32);
  static const seatChar = Tex(192, 32, 32, 32);

  /// The body's carpet, and a stained patch of it.
  static const carpet = Tex(224, 32, 32, 32);
  static const carpetStain = Tex(128, 64, 32, 32);

  /// The door card (its overlay: the card at that condition).
  static const doorCard = Tex(160, 64, 48, 24);

  /// The roof lining, and a stained piece of it.
  static const liner = Tex(208, 64, 16, 16);
  static const linerStain = Tex(224, 64, 16, 16);

  /// The driver's mat, worn under the heel.
  static const matWorn = Tex(240, 64, 16, 16);

  /// The body's swatches its cabin shows: dark trim, the trim colour's
  /// plastic, the door jambs' paint, the trim.
  static const dark = Tex(208, 80, 16, 16);
  static const plastic = Tex(224, 80, 16, 16);
  static const jamb = Tex(240, 80, 16, 16);
  static const trim = Tex(128, 112, 16, 16);

  /// The body's dash face, and its top cracked (long: the top is wide).
  static const dash = Tex(128, 96, 64, 16);
  static const dashTop = Tex(192, 96, 64, 16);
}

/// What fills the back (parts/back_fit_paint.dart), on the cabin page's
/// lower half: the linings, the fit-outs' things and the loads.
abstract final class BackAtlas {
  /// The linings: carpet, shag, ribbed rubber, wooden boards (all in the
  /// 'back' colour).
  static const carpet = Tex(0, 128, 32, 32);
  static const shag = Tex(32, 128, 32, 32);
  static const rubber = Tex(64, 128, 32, 32);
  static const boards = Tex(96, 128, 32, 32);

  /// A blanket (gingham), the couch's cloth, a pegboard hung with tools.
  static const blanket = Tex(128, 128, 32, 32);
  static const couch = Tex(160, 128, 32, 32);
  static const pegboard = Tex(192, 128, 64, 32);

  /// A mattress's ticking, a storage tub's side and its lid, a pillow,
  /// a teddy's fur, a patterned cushion.
  static const mattress = Tex(0, 160, 32, 16);
  static const tub = Tex(0, 176, 32, 16);
  static const pillow = Tex(32, 160, 16, 16);
  static const fur = Tex(48, 160, 16, 16);
  static const tubLid = Tex(32, 176, 16, 16);
  static const cushion = Tex(48, 176, 16, 16);

  /// A tool chest's drawers, its sides and its top mat; a toolbox, a
  /// fuel can.
  static const chest = Tex(64, 160, 32, 32);
  static const chestSide = Tex(96, 160, 16, 16);
  static const chestTop = Tex(112, 160, 16, 16);
  static const toolbox = Tex(96, 176, 16, 16);
  static const can = Tex(112, 176, 16, 16);

  /// A bike: its frame's paint, its tyres, its saddle, its grips; a
  /// skateboard's grip tape, the graphic under it, its wheels; a helmet.
  static const frame = Tex(128, 160, 16, 8);
  static const tyre = Tex(128, 168, 16, 8);
  static const saddle = Tex(144, 160, 16, 8);
  static const grips = Tex(144, 168, 16, 8);
  static const grip = Tex(160, 160, 16, 16);
  static const deck = Tex(176, 160, 32, 16);
  static const urethane = Tex(160, 176, 8, 8);
  static const helmet = Tex(208, 160, 16, 16);

  /// The fairy lights: a bulb, the wire.
  static const bulb = Tex(224, 160, 8, 8);
  static const wire = Tex(232, 160, 8, 8);

  /// Car parts: a brake disc's face, its edge, rusty steel.
  static const disc = Tex(0, 192, 32, 32);
  static const discEdge = Tex(32, 192, 16, 8);
  static const rust = Tex(48, 192, 16, 16);

  /// A four-wheeler: its plastics, its tyres' tread, its seat.
  static const plastic = Tex(64, 192, 16, 16);
  static const knobbly = Tex(80, 192, 32, 16);
  static const seat = Tex(64, 208, 16, 16);

  /// Lumber: a board's face, its end; a ratchet strap's webbing.
  static const plank = Tex(112, 192, 32, 16);
  static const plankEnd = Tex(144, 192, 16, 16);
  static const strap = Tex(160, 192, 16, 8);

  /// A crate's side and its open top.
  static const crate = Tex(176, 192, 32, 32);
  static const crateTop = Tex(208, 192, 32, 32);

  /// A hay bale's side and its cut end; a sack's weave; a log's bark and
  /// its end; checker plate.
  static const hay = Tex(0, 224, 32, 32);
  static const hayEnd = Tex(32, 224, 16, 16);
  static const sack = Tex(48, 224, 32, 32);
  static const bark = Tex(80, 224, 32, 16);
  static const logEnd = Tex(112, 224, 16, 16);
  static const plate = Tex(128, 224, 16, 16);
  static const mat = Tex(144, 224, 16, 16);

  /// A tarp's vinyl (in the fit-out colour, creased), its clear window,
  /// its rope; the bar's counter top and front and the back of its
  /// shelves.
  static const tarp = Tex(160, 224, 32, 32);
  static const tarpWindow = Tex(192, 224, 16, 16);
  static const rope = Tex(208, 224, 8, 8);
  static const shelfBack = Tex(192, 240, 32, 16);
  static const counterTop = Tex(224, 224, 32, 16);
  static const counterFront = Tex(224, 240, 32, 16);

  /// A show van: button-tufted padding (the 'back' colour), a checker
  /// floor (the 'back2' colour and white), a cabinet's door with a
  /// porthole, a control panel.
  static const tufted = Tex(168, 176, 16, 16);
  static const checker = Tex(184, 176, 16, 16);
  static const porthole = Tex(200, 176, 16, 16);
  static const panel = Tex(128, 176, 32, 16);

  /// A sound wall: a speaker's face in its box (the cone's cap in the
  /// 'back2' colour), a pair of horns.
  static const speaker = Tex(216, 176, 16, 16);
  static const horns = Tex(128, 208, 16, 16);

  /// A camp kitchen: a cupboard's door, the unit's top (a sink and a
  /// two-ring hob).
  static const cupboard = Tex(232, 176, 16, 16);
  static const hob = Tex(80, 208, 32, 16);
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
