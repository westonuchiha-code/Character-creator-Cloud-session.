// Fires of four kinds, each in four sizes (`fire_<kind>_<size>`), all
// looping:
//
//   wood        the plain one: a rubbish or camp fire. Warm cone of
//               tongues, drifting embers, grey-brown smoke.
//   electrical  wiring burning: blue-white arcs and flashes, sparks
//               spat out and falling, a sputtering flame with a teal
//               (copper) foot, thin acrid olive-black smoke.
//   gas         a leak alight: a hard jet, blue at the nozzle going
//               yellow then orange, almost no smoke. Aimed (authored
//               pointing up, `aimDegrees` 90): turn it to the leak.
//   engine      oil burning under a bonnet: a wide low dirty-red fire,
//               tongues licking out sideways at both ends, flaming
//               drips, thick black smoke.
//
//   smoulder < small < medium < ablaze
//
// Sized on the cars (kei cars: 1.48 m wide, a bonnet about 1.2 m by
// 0.7 m): an engine fire is never wider than a bonnet, it grows upward.
// A bigger thing takes a bigger billboard (the sidecar's
// `billboardMetres` times any scale).
//
// Alpha blended (the smoke is dark, the flames are opaque cel colours
// over it), dithered like the smoke family. The pivot is where the fire
// sits: the ground under it, the leak, the bonnet's edge.
import 'effect.dart';

/// The kinds of fire, in display order.
const fireKinds = ['wood', 'electrical', 'gas', 'engine'];

/// The sizes of each kind, small to big.
const fireSizes = ['smoulder', 'small', 'medium', 'ablaze'];

/// A fire's three flame colours, back to front.
class _Pal {
  final List<Key<int>> outer, mid, core;
  const _Pal(this.outer, this.mid, this.core);
}

const _wood = _Pal(
  [
    Key(0, 0xFFF05A18),
    Key(0.6, 0xFFD23412),
    Key(0.78, 0x80A01C0C),
    Key(1, 0x00801008),
  ],
  [
    Key(0, 0xFFFFB428),
    Key(0.6, 0xFFF88018),
    Key(0.78, 0xFFE85014),
    Key(1, 0x00D04010),
  ],
  [
    Key(0, 0xFFFFF4B0),
    Key(0.6, 0xFFFFDC58),
    Key(0.78, 0xFFFFB030),
    Key(1, 0x00FF9020),
  ],
);

/// Plastic and insulation: paler, sharper amber than wood.
const _wire = _Pal(
  [
    Key(0, 0xFFF08820),
    Key(0.6, 0xFFD85818),
    Key(0.78, 0x808C3410),
    Key(1, 0x00602008),
  ],
  [
    Key(0, 0xFFFFD860),
    Key(0.6, 0xFFFFA830),
    Key(0.78, 0xFFF07820),
    Key(1, 0x00E06010),
  ],
  [
    Key(0, 0xFFFFFFF0),
    Key(0.6, 0xFFF4FFD8),
    Key(0.78, 0xFFD8F8C0),
    Key(1, 0x00C0F0B0),
  ],
);

/// Oil: dirty dark red, a dull orange, hardly any white.
const _oil = _Pal(
  [
    Key(0, 0xFFC02C10),
    Key(0.55, 0xFF94180C),
    Key(0.78, 0x804C0C08),
    Key(1, 0x00280404),
  ],
  [
    Key(0, 0xFFF47814),
    Key(0.6, 0xFFE04C10),
    Key(0.78, 0xFFB42C0C),
    Key(1, 0x00801808),
  ],
  [
    Key(0, 0xFFFFD050),
    Key(0.6, 0xFFFFA428),
    Key(0.78, 0xFFF07018),
    Key(1, 0x00E05010),
  ],
);

// Gas: the blue foot, the pale cone inside it, then the yellow and the
// orange it burns out to.
const _gasBlue = [
  Key(0, 0xFF2448E0),
  Key(0.6, 0xFF2C6CF0),
  Key(0.78, 0xFF3C98F8),
  Key(1, 0x0040A0FF),
];
const _gasCone = [
  Key(0, 0xFFD8F8FF),
  Key(0.6, 0xFF90DCFF),
  Key(0.78, 0xFF58A8FF),
  Key(1, 0x004080FF),
];
const _gasYellow = [
  Key(0, 0xFFFFF090),
  Key(0.5, 0xFFFFD040),
  Key(0.78, 0xFFFFA020),
  Key(1, 0x00FF8010),
];
const _gasOrange = [
  Key(0, 0xFFFFA828),
  Key(0.5, 0xFFF87018),
  Key(0.78, 0xFFD83C10),
  Key(1, 0x00A02008),
];

/// Burning copper: the green-blue foot of an electrical fire.
const _teal = [
  Key(0, 0xFFB0FFF0),
  Key(0.5, 0xFF30D8B8),
  Key(0.9, 0xFF1890A0),
  Key(1, 0x00106888),
];

const _arc = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFB8E8FF), Key(1, 0x0050A0FF)];
const _spark = [
  Key(0, 0xFFFFFFFF),
  Key(0.3, 0xFFD8F0FF),
  Key(0.7, 0xFFFFD860),
  Key(1, 0x00F08020),
];
const _ember = [
  Key(0, 0xFFFFF0A0),
  Key(0.3, 0xFFFFB030),
  Key(0.8, 0xFFE84818),
  Key(1, 0x00901808),
];

/// Smoke colour over life from its lit [rgb] (0xRRGGBB): fades in above
/// the flames, thins and cools, gone.
List<Key<int>> _smokeRamp(int rgb, int alpha) {
  int dim(double f) =>
      (((rgb >> 16 & 0xFF) * f).round() << 16) |
      (((rgb >> 8 & 0xFF) * f).round() << 8) |
      ((rgb & 0xFF) * f).round();
  return [
    Key(0, rgb),
    Key(0.1, (alpha << 24) | rgb),
    Key(0.65, ((alpha * 0.8).round() << 24) | dim(0.9)),
    Key(1, dim(0.8)),
  ];
}

const _woodSmoke = 0x988C80;
const _acridSmoke = 0x4E5440;
const _oilSmoke = 0x464246;
const _gasSmoke = 0x5C5A60;

/// Flame tongues rising [rise] metres from a base [width] wide.
Emitter _tongues({
  required double width,
  required double rise,
  required double size,
  required double rate,
  required List<Key<int>> colour,
  double life = 0.5,
  double spread = 24,
  double x = 0,
  double y = 0,
  double dir = 90,
  double sway = 0,
  double stretch = 0,
  double lift = 0,
}) => Emitter(
  shape: EmitterShape.box,
  width: width,
  height: size * 0.3,
  offsetX: x,
  offsetY: y,
  rate: rate,
  lifeMin: life * 0.65,
  lifeMax: life,
  speedMin: rise / life * 0.7,
  speedMax: rise / life * 1.15,
  direction: dir,
  spread: spread,
  gravity: lift,
  sprite: SpriteShape.flame,
  size: [
    Key(0, size * 0.6),
    Key(0.25, size),
    Key(0.7, size * 0.7),
    Key(1, size * 0.15),
  ],
  sizeJitter: 0.35,
  colour: colour,
  curl: sway,
  curlHz: 1.4,
  stretch: stretch,
);

/// A fire's body: a cone of tongues [w] wide at the foot and [h] high,
/// dark outside, bright inside.
List<Emitter> _body(
  double w,
  double height,
  _Pal p, {
  double thick = 1,
  double x = 0,
  double y = 0,
  double dir = 90,
}) {
  // (Tongues taper to nothing: they read about three quarters as high
  // as they reach. A wide low fire needs more of them to stay whole.)
  final h = height * 1.3;
  final density = thick * (w > height ? w / height : 1);
  return [
    _tongues(
      width: w,
      rise: h * 0.4,
      size: h * 0.26,
      rate: 22 * density,
      colour: p.outer,
      spread: 40,
      sway: h * 0.04,
      x: x,
      y: y,
      dir: dir,
    ),
    _tongues(
      width: w * 0.5,
      rise: h * 0.64,
      size: h * 0.24,
      rate: 18 * density,
      colour: p.outer,
      life: 0.56,
      spread: 14,
      sway: h * 0.06,
      x: x,
      y: y,
      dir: dir,
    ),
    _bed(w * 0.8, h * 0.17, 14 * density, p.outer, x: x, y: y + h * 0.1),
    _tongues(
      width: w * 0.72,
      rise: h * 0.3,
      size: h * 0.2,
      rate: 20 * density,
      colour: p.mid,
      life: 0.42,
      spread: 30,
      x: x,
      y: y,
      dir: dir,
    ),
    _tongues(
      width: w * 0.36,
      rise: h * 0.5,
      size: h * 0.18,
      rate: 13 * density,
      colour: p.mid,
      life: 0.46,
      spread: 12,
      sway: h * 0.03,
      x: x,
      y: y,
      dir: dir,
    ),
    _bed(w * 0.55, h * 0.12, 12 * density, p.mid, x: x, y: y + h * 0.08),
    _tongues(
      width: w * 0.46,
      rise: h * 0.2,
      size: h * 0.13,
      rate: 14 * density,
      colour: p.core,
      life: 0.32,
      spread: 20,
      x: x,
      y: y,
      dir: dir,
    ),
    _bed(w * 0.3, h * 0.07, 10 * density, p.core, x: x, y: y + h * 0.06),
  ];
}

/// The solid foot of a fire: round blobs [size] in radius welling up
/// along a line [w] wide.
Emitter _bed(
  double w,
  double size,
  double rate,
  List<Key<int>> colour, {
  double x = 0,
  double y = 0,
}) => Emitter(
  shape: EmitterShape.box,
  width: w,
  offsetX: x,
  offsetY: y,
  rate: rate,
  lifeMin: 0.3,
  lifeMax: 0.45,
  speedMin: size * 0.6,
  speedMax: size * 1.6,
  direction: 90,
  spread: 50,
  sprite: SpriteShape.dot,
  size: [Key(0, size * 0.7), Key(0.3, size), Key(1, size * 0.3)],
  sizeJitter: 0.3,
  colour: [Key(0, colour.first.value), Key(1, colour.first.value)],
);

/// A column of smoke starting [y] metres up and rising [rise] more.
Emitter _smoke({
  required int rgb,
  required double y,
  required double rise,
  required double size,
  required double rate,
  double width = 0,
  double life = 1.8,
  int alpha = 0xD0,
  double dir = 86,
  double spread = 18,
  double x = 0,
}) => Emitter(
  shape: EmitterShape.box,
  width: width,
  height: size * 0.4,
  offsetX: x,
  offsetY: y,
  rate: rate,
  lifeMin: life * 0.8,
  lifeMax: life,
  speedMin: rise / life * 0.85,
  speedMax: rise / life * 1.25,
  direction: dir,
  spread: spread,
  drag: 0.5,
  sprite: SpriteShape.billow,
  size: [Key(0, size * 0.3), Key(0.4, size * 0.75), Key(1, size * 1.2)],
  sizeJitter: 0.3,
  colour: _smokeRamp(rgb, alpha),
  spinMin: 10,
  spinMax: 40,
);

/// Thin curling threads of smoke (a smoulder, or the edges of a column).
Emitter _threads({
  required int rgb,
  required double y,
  required double rise,
  required double rate,
  double width = 0,
  double life = 1.6,
  double curl = 0.08,
  double thick = 0.02,
}) => Emitter(
  shape: EmitterShape.box,
  width: width,
  offsetY: y,
  rate: rate,
  lifeMin: life * 0.8,
  lifeMax: life,
  speedMin: rise / life * 0.8,
  speedMax: rise / life * 1.1,
  direction: 88,
  spread: 16,
  sprite: SpriteShape.dot,
  size: [Key(0, thick), Key(1, thick * 1.6)],
  colour: [
    Key(0, rgb),
    Key(0.15, 0xC0000000 | rgb),
    Key(0.6, 0x80000000 | rgb),
    Key(1, rgb),
  ],
  trail: 10,
  trailGap: 0.035,
  curl: curl,
  curlHz: 0.8,
);

/// Embers drifting up off a fire [w] wide, to about [rise] metres.
Emitter _embers(double w, double rise, double rate, {double y = 0}) => Emitter(
  shape: EmitterShape.box,
  width: w,
  offsetY: y,
  rate: rate,
  lifeMin: 0.7,
  lifeMax: 1.3,
  speedMin: rise * 0.6,
  speedMax: rise * 1.1,
  direction: 90,
  spread: 40,
  drag: 0.6,
  sprite: SpriteShape.dot,
  size: const [Key(0, 0.016), Key(1, 0.008)],
  colour: _ember,
  twinkle: 0.5,
  twinkleHz: 7,
  curl: 0.07,
  curlHz: 1.1,
);

/// Coals glowing in a bed [w] wide.
Emitter _coals(double w, double rate, {double size = 0.03}) => Emitter(
  shape: EmitterShape.box,
  width: w,
  height: size,
  offsetY: size * 0.6,
  rate: rate,
  lifeMin: 0.5,
  lifeMax: 0.9,
  sprite: SpriteShape.dot,
  size: [Key(0, size * 0.6), Key(0.5, size), Key(1, size * 0.6)],
  sizeJitter: 0.4,
  colour: const [
    Key(0, 0x00C02808),
    Key(0.3, 0xFFF06818),
    Key(0.5, 0xFFFFC040),
    Key(0.7, 0xFFE84814),
    Key(1, 0x00901808),
  ],
);

VfxEffect _fire(
  String kind,
  String size, {
  required double metres,
  required List<Emitter> emitters,
  required int seed,
  double pivotY = 0.9,
  double? aim,
}) => VfxEffect(
  name: 'fire_${kind}_$size',
  frames: 16,
  fps: 16,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  pixelScale: 1,
  billboardMetres: metres,
  pivotY: pivotY,
  seed: seed,
  anchor: 'feet',
  aimDegrees: aim,
  emitters: emitters,
);

// ---- Wood ----

/// A dying fire: coals, a flicker now and then, a thread of smoke.
final fireWoodSmoulder = _fire(
  'wood',
  'smoulder',
  metres: 1.0,
  seed: 61,
  emitters: [
    _smoke(
      rgb: _woodSmoke,
      y: 0.08,
      rise: 0.8,
      size: 0.09,
      rate: 8,
      alpha: 0xA0,
    ),
    _threads(rgb: 0xB0A498, y: 0.06, rise: 0.7, rate: 4, width: 0.2),
    _coals(0.34, 16),
    _tongues(
      width: 0.2,
      rise: 0.07,
      size: 0.05,
      rate: 9,
      colour: _wood.mid,
      life: 0.3,
    ),
    _embers(0.25, 0.3, 3),
  ],
);

final fireWoodSmall = _fire(
  'wood',
  'small',
  metres: 1.4,
  seed: 62,
  emitters: [
    _smoke(
      rgb: _woodSmoke,
      y: 0.3,
      rise: 0.85,
      size: 0.12,
      rate: 15,
      width: 0.1,
      alpha: 0xB0,
    ),
    _coals(0.36, 10),
    ..._body(0.36, 0.6, _wood),
    _embers(0.3, 0.6, 5, y: 0.2),
  ],
);

final fireWoodMedium = _fire(
  'wood',
  'medium',
  metres: 2.2,
  seed: 63,
  emitters: [
    _smoke(
      rgb: _woodSmoke,
      y: 0.6,
      rise: 1.3,
      size: 0.2,
      rate: 18,
      width: 0.3,
      alpha: 0xB8,
    ),
    _coals(0.7, 12, size: 0.04),
    ..._body(0.7, 1.15, _wood, thick: 1.4),
    _embers(0.6, 1.0, 9, y: 0.4),
  ],
);

final fireWoodAblaze = _fire(
  'wood',
  'ablaze',
  metres: 3.4,
  pivotY: 0.92,
  seed: 64,
  emitters: [
    _smoke(
      rgb: _woodSmoke,
      y: 1.0,
      rise: 1.85,
      size: 0.42,
      rate: 21,
      width: 0.7,
      alpha: 0xC0,
    ),
    ..._body(0.55, 1.25, _wood, thick: 0.9, x: -0.45),
    ..._body(0.55, 1.4, _wood, thick: 0.9, x: 0.42),
    ..._body(0.9, 2.0, _wood, thick: 1.8),
    _embers(1.2, 1.7, 16, y: 0.6),
  ],
);

// ---- Electrical ----

/// Short arcs crackling within [r] metres of a point [y] up.
Emitter _arcs(double r, double size, double rate, {double y = 0}) => Emitter(
  shape: EmitterShape.circle,
  radius: r,
  offsetY: y,
  rate: rate,
  lifeMin: 0.08,
  lifeMax: 0.16,
  speedMin: 0.05,
  speedMax: 0.1,
  direction: 0,
  spread: 360,
  sprite: SpriteShape.zap,
  size: [Key(0, size)],
  sizeJitter: 0.4,
  colour: _arc,
);

/// The white flash where an arc strikes.
Emitter _flashes(double r, double size, double rate, {double y = 0}) => Emitter(
  shape: EmitterShape.circle,
  radius: r,
  offsetY: y,
  rate: rate,
  lifeMin: 0.06,
  lifeMax: 0.1,
  sprite: SpriteShape.star,
  size: [Key(0, size * 0.4), Key(0.4, size), Key(1, size * 0.3)],
  colour: const [Key(0, 0xFFFFFFFF), Key(0.6, 0xFFC8F0FF), Key(1, 0x0060B0FF)],
);

/// Sparks spat up and out, falling: quick streaks and slower hot beads.
List<Emitter> _spits(
  double speed,
  double rate, {
  double y = 0,
  double len = 0.07,
}) => [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.03,
    offsetY: y,
    rate: rate * 1.5,
    lifeMin: 0.22,
    lifeMax: 0.5,
    speedMin: speed * 0.6,
    speedMax: speed * 1.3,
    direction: 90,
    spread: 170,
    gravity: -7,
    drag: 1.6,
    sprite: SpriteShape.streak,
    size: [Key(0, len * 1.6), Key(1, len * 0.6)],
    sizeJitter: 0.4,
    colour: _spark,
    twinkle: 0.3,
    twinkleHz: 12,
  ),
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.03,
    offsetY: y,
    rate: rate * 0.7,
    lifeMin: 0.45,
    lifeMax: 0.8,
    speedMin: speed * 0.4,
    speedMax: speed * 0.9,
    direction: 90,
    spread: 120,
    gravity: -6,
    drag: 0.8,
    sprite: SpriteShape.dot,
    size: [Key(0, len * 0.22), Key(1, len * 0.1)],
    colour: _spark,
    twinkle: 0.4,
    twinkleHz: 9,
  ),
];

/// The blue-white flicker an arc throws on the smoke behind it.
Emitter _flicker(double r, double rate, {double y = 0}) => Emitter(
  shape: EmitterShape.circle,
  radius: r * 0.5,
  offsetY: y,
  rate: rate,
  lifeMin: 0.06,
  lifeMax: 0.1,
  sprite: SpriteShape.puff,
  size: [Key(0, r * 0.7), Key(1, r)],
  colour: const [Key(0, 0xD0A8D8FF), Key(1, 0x003868FF)],
);

/// Long forked arcs leaping up out of the fire.
Emitter _leaps(double size, double rate, {double w = 0, double y = 0}) =>
    Emitter(
      shape: EmitterShape.box,
      width: w,
      offsetY: y,
      rate: rate,
      lifeMin: 0.08,
      lifeMax: 0.12,
      sprite: SpriteShape.bolt,
      size: [Key(0, size)],
      sizeJitter: 0.4,
      colour: _arc,
    );

/// Wiring cooking: a crackle, a spit of sparks, acrid smoke; no flame.
final fireElectricalSmoulder = _fire(
  'electrical',
  'smoulder',
  metres: 1.2,
  seed: 71,
  emitters: [
    _smoke(
      rgb: _acridSmoke,
      y: 0.12,
      rise: 0.7,
      size: 0.09,
      rate: 8,
      alpha: 0xB0,
    ),
    _threads(rgb: 0x34382C, y: 0.05, rise: 0.8, rate: 4, width: 0.1, curl: 0.1),
    _coals(0.12, 6, size: 0.025),
    ..._spits(1.6, 12, y: 0.05, len: 0.05),
    _flicker(0.1, 5, y: 0.08),
    _arcs(0.12, 0.12, 12, y: 0.08),
    _flashes(0.06, 0.09, 4, y: 0.07),
  ],
);

final fireElectricalSmall = _fire(
  'electrical',
  'small',
  metres: 1.4,
  seed: 72,
  emitters: [
    _smoke(
      rgb: _acridSmoke,
      y: 0.2,
      rise: 0.95,
      size: 0.12,
      rate: 11,
      alpha: 0xD0,
    ),
    _threads(rgb: 0x34382C, y: 0.2, rise: 0.8, rate: 3, width: 0.2, curl: 0.1),
    _flicker(0.22, 7, y: 0.2),
    ..._body(0.24, 0.3, _wire),
    _tongues(
      width: 0.26,
      rise: 0.06,
      size: 0.06,
      rate: 14,
      colour: _teal,
      life: 0.25,
    ),
    ..._spits(2.2, 18, y: 0.1),
    _arcs(0.24, 0.18, 18, y: 0.18),
    _flashes(0.14, 0.12, 5, y: 0.14),
  ],
);

final fireElectricalMedium = _fire(
  'electrical',
  'medium',
  metres: 2.2,
  seed: 73,
  emitters: [
    _smoke(
      rgb: _acridSmoke,
      y: 0.45,
      rise: 1.5,
      size: 0.2,
      rate: 20,
      width: 0.2,
      alpha: 0xE0,
    ),
    _threads(
      rgb: 0x34382C,
      y: 0.5,
      rise: 1.0,
      rate: 4,
      width: 0.5,
      curl: 0.14,
      thick: 0.03,
    ),
    _flicker(0.4, 8, y: 0.4),
    ..._body(0.5, 0.6, _wire, thick: 1.2),
    _tongues(
      width: 0.56,
      rise: 0.1,
      size: 0.1,
      rate: 20,
      colour: _teal,
      life: 0.26,
    ),
    ..._spits(3.2, 30, y: 0.2, len: 0.1),
    _leaps(0.3, 7, w: 0.6, y: 0.1),
    _arcs(0.48, 0.3, 24, y: 0.38),
    _flashes(0.3, 0.16, 7, y: 0.3),
  ],
);

final fireElectricalAblaze = _fire(
  'electrical',
  'ablaze',
  metres: 3.4,
  pivotY: 0.92,
  seed: 74,
  emitters: [
    _smoke(
      rgb: _acridSmoke,
      y: 0.8,
      rise: 2.1,
      size: 0.33,
      rate: 22,
      width: 0.5,
      alpha: 0xE8,
    ),
    _threads(
      rgb: 0x34382C,
      y: 0.9,
      rise: 1.5,
      rate: 5,
      width: 0.9,
      curl: 0.2,
      thick: 0.04,
    ),
    _flicker(0.7, 9, y: 0.7),
    ..._body(0.5, 0.65, _wire, x: -0.4),
    ..._body(0.5, 0.75, _wire, x: 0.38),
    ..._body(0.8, 1.1, _wire, thick: 1.6),
    _tongues(
      width: 1.2,
      rise: 0.16,
      size: 0.15,
      rate: 30,
      colour: _teal,
      life: 0.28,
    ),
    ..._spits(4.6, 46, y: 0.3, len: 0.14),
    _leaps(0.5, 9, w: 1.2, y: 0.15),
    _arcs(0.85, 0.45, 34, y: 0.65),
    _flashes(0.55, 0.24, 9, y: 0.5),
  ],
);

// ---- Gas ----

/// A jet [h] metres long from a leak [w] wide; [hot] 0..1 is how much of
/// it burns blue (a small clean flame is all blue).
List<Emitter> _jet(double h, double w, {double hot = 0.26, double rate = 1}) =>
    [
      // (The orange it flares out to, widest.)
      _tongues(
        width: w * 2.6,
        y: h * (hot + 0.14),
        rise: h * (0.72 - hot),
        size: h * 0.2,
        rate: 30 * rate,
        colour: _gasOrange,
        life: 0.34,
        spread: 26,
        stretch: 0.06,
        sway: h * 0.02,
      ),
      _tongues(
        width: w * 1.8,
        y: h * hot * 0.9,
        rise: h * (0.6 - hot),
        size: h * 0.17,
        rate: 30 * rate,
        colour: _gasYellow,
        life: 0.26,
        spread: 18,
        stretch: 0.06,
      ),
      _tongues(
        width: w,
        y: h * hot,
        rise: h * 0.2,
        size: h * 0.1,
        rate: 18 * rate,
        colour: const [
          Key(0, 0xFFFFFFE0),
          Key(0.8, 0xFFFFF0A0),
          Key(1, 0x00FFE070),
        ],
        life: 0.2,
        spread: 10,
      ),
      // (The blue foot and the pale cone in it.)
      _tongues(
        width: w * 1.2,
        rise: h * (hot + 0.06),
        size: h * 0.13,
        rate: 36 * rate,
        colour: _gasBlue,
        life: 0.2,
        spread: 12,
        stretch: 0.06,
      ),
      _tongues(
        width: w * 0.4,
        rise: h * hot * 0.6,
        size: h * 0.075,
        rate: 24 * rate,
        colour: _gasCone,
        life: 0.14,
        spread: 5,
        stretch: 0.06,
      ),
    ];

/// A leak just alight: a small steady blue flame with a yellow tip.
final fireGasSmoulder = _fire(
  'gas',
  'smoulder',
  metres: 1.2,
  seed: 81,
  aim: 90,
  emitters: [
    _tongues(
      width: 0.03,
      y: 0.14,
      rise: 0.1,
      size: 0.05,
      rate: 12,
      colour: _gasYellow,
      life: 0.22,
      spread: 10,
    ),
    _tongues(
      width: 0.05,
      rise: 0.16,
      size: 0.07,
      rate: 30,
      colour: _gasBlue,
      life: 0.22,
      spread: 12,
    ),
    _tongues(
      width: 0.02,
      rise: 0.07,
      size: 0.04,
      rate: 20,
      colour: _gasCone,
      life: 0.16,
      spread: 6,
    ),
  ],
);

final fireGasSmall = _fire(
  'gas',
  'small',
  metres: 1.4,
  seed: 82,
  aim: 90,
  emitters: _jet(0.8, 0.05, hot: 0.36),
);

final fireGasMedium = _fire(
  'gas',
  'medium',
  metres: 2.2,
  seed: 83,
  aim: 90,
  emitters: [
    ..._jet(1.6, 0.09, rate: 1.3),
    // (Tips torn off the top.)
    _tongues(
      width: 0.3,
      y: 1.25,
      rise: 0.4,
      size: 0.12,
      rate: 9,
      colour: _gasOrange,
      life: 0.3,
      spread: 50,
    ),
  ],
);

/// A main gone up: a roaring pillar with a rolling head.
final fireGasAblaze = _fire(
  'gas',
  'ablaze',
  metres: 3.4,
  pivotY: 0.92,
  seed: 84,
  aim: 90,
  emitters: [
    _smoke(
      rgb: _gasSmoke,
      y: 2.4,
      rise: 0.5,
      size: 0.2,
      rate: 7,
      width: 0.6,
      life: 1.0,
      alpha: 0x70,
    ),
    // (The head: the jet breaking into rolling orange.)
    ..._body(0.9, 0.9, _wood, y: 1.7, thick: 1.1),
    ..._jet(2.6, 0.2, rate: 1.9),
    _tongues(
      width: 0.6,
      y: 2.0,
      rise: 0.6,
      size: 0.2,
      rate: 12,
      colour: _gasOrange,
      life: 0.34,
      spread: 60,
    ),
    _tongues(
      width: 0.4,
      y: 1.9,
      rise: 0.4,
      size: 0.15,
      rate: 10,
      colour: _gasYellow,
      life: 0.3,
      spread: 40,
    ),
  ],
);

// ---- Engine ----

/// Curling oily tongues licking out sideways from [x] (left if negative).
List<Emitter> _licks(double x, double h, {double rate = 1}) {
  final dir = x < 0 ? 160.0 : 20.0;
  return [
    _tongues(
      width: h * 0.3,
      x: x,
      rise: h * 0.6,
      size: h * 0.3,
      rate: 12 * rate,
      colour: _oil.outer,
      dir: dir,
      spread: 34,
      lift: h * 6,
      sway: h * 0.08,
    ),
    _tongues(
      width: h * 0.2,
      x: x,
      rise: h * 0.4,
      size: h * 0.2,
      rate: 10 * rate,
      colour: _oil.mid,
      dir: dir,
      spread: 26,
      life: 0.4,
      lift: h * 6,
    ),
  ];
}

/// Flaming oil dripping from a line [w] wide.
Emitter _drips(double w, double rate) => Emitter(
  shape: EmitterShape.box,
  width: w,
  rate: rate,
  lifeMin: 0.2,
  lifeMax: 0.34,
  speedMin: 0,
  speedMax: 0.3,
  direction: 270,
  spread: 30,
  gravity: -8,
  sprite: SpriteShape.streak,
  size: const [Key(0, 0.05), Key(1, 0.09)],
  colour: const [Key(0, 0xFFFFC040), Key(0.6, 0xFFF06814), Key(1, 0x00A02008)],
);

/// Sooty puffs rolling through the flames themselves.
Emitter _soot(double w, double y, double rise, double size, double rate) =>
    _smoke(
      rgb: 0x2C282A,
      y: y,
      rise: rise,
      size: size,
      rate: rate,
      width: w,
      life: 0.9,
      alpha: 0xE8,
      spread: 40,
    );

/// Oil smoking on a hot block: black smoke, a dull red flicker along
/// the gap.
final fireEngineSmoulder = _fire(
  'engine',
  'smoulder',
  metres: 1.2,
  pivotY: 0.86,
  seed: 91,
  emitters: [
    _smoke(
      rgb: _oilSmoke,
      y: 0.02,
      rise: 0.8,
      size: 0.14,
      rate: 21,
      width: 0.4,
      alpha: 0xE8,
    ),
    _tongues(
      width: 0.5,
      rise: 0.06,
      size: 0.06,
      rate: 16,
      colour: _oil.outer,
      life: 0.3,
      spread: 50,
    ),
    _tongues(
      width: 0.4,
      rise: 0.04,
      size: 0.04,
      rate: 8,
      colour: _oil.mid,
      life: 0.25,
      spread: 40,
    ),
  ],
);

final fireEngineSmall = _fire(
  'engine',
  'small',
  metres: 1.6,
  pivotY: 0.86,
  seed: 92,
  emitters: [
    _smoke(
      rgb: _oilSmoke,
      y: 0.25,
      rise: 1.0,
      size: 0.2,
      rate: 22,
      width: 0.5,
      alpha: 0xF0,
    ),
    ..._body(0.7, 0.5, _oil, thick: 1.3),
    ..._licks(-0.36, 0.36),
    ..._licks(0.36, 0.36),
    _drips(0.6, 5),
  ],
);

final fireEngineMedium = _fire(
  'engine',
  'medium',
  metres: 2.4,
  pivotY: 0.88,
  seed: 93,
  emitters: [
    _smoke(
      rgb: _oilSmoke,
      y: 0.45,
      rise: 1.6,
      size: 0.3,
      rate: 24,
      width: 0.6,
      alpha: 0xF4,
    ),
    ..._body(0.85, 0.95, _oil, thick: 1.7),
    ..._licks(-0.42, 0.42, rate: 1.3),
    ..._licks(0.42, 0.42, rate: 1.3),
    _soot(0.6, 0.5, 0.5, 0.12, 7),
    _drips(0.7, 9),
  ],
);

final fireEngineAblaze = _fire(
  'engine',
  'ablaze',
  metres: 3.6,
  pivotY: 0.9,
  seed: 94,
  emitters: [
    _smoke(
      rgb: _oilSmoke,
      y: 1.0,
      rise: 2.1,
      size: 0.42,
      rate: 27,
      width: 0.8,
      alpha: 0xF8,
    ),
    ..._body(0.5, 1.1, _oil, x: -0.36, thick: 1.1),
    ..._body(0.5, 1.2, _oil, x: 0.34, thick: 1.1),
    ..._body(0.9, 1.8, _oil, thick: 1.9),
    ..._licks(-0.5, 0.6, rate: 1.6),
    ..._licks(0.5, 0.6, rate: 1.6),
    _soot(0.9, 1.0, 0.8, 0.2, 9),
    _drips(1.0, 14),
  ],
);

/// Every fire: each kind ([fireKinds]) in each size ([fireSizes]).
final fireEffects = [
  fireWoodSmoulder,
  fireWoodSmall,
  fireWoodMedium,
  fireWoodAblaze,
  fireElectricalSmoulder,
  fireElectricalSmall,
  fireElectricalMedium,
  fireElectricalAblaze,
  fireGasSmoulder,
  fireGasSmall,
  fireGasMedium,
  fireGasAblaze,
  fireEngineSmoulder,
  fireEngineSmall,
  fireEngineMedium,
  fireEngineAblaze,
];

/// The fire of [kind] (one of [fireKinds]) at [size] (one of
/// [fireSizes]).
VfxEffect fireEffect(String kind, String size) =>
    fireEffects.firstWhere((fx) => fx.name == 'fire_${kind}_$size');

// ---- Parts ----
//
// A fire on a thing with a shape (a car) is not one card: it is many
// small ones, each on its own point of the thing and hidden by the thing
// where it is nearer, so the fire has depth and comes out of the gaps
// (fire_rig.dart lays them out). These are those cards.

VfxEffect _part(
  String name, {
  required List<Emitter> emitters,
  required int seed,
  double metres = 1,
  double pivotY = 0.9,
  BlendMode blend = BlendMode.alpha,
}) => VfxEffect(
  name: 'fire_part_$name',
  frames: 16,
  fps: 16,
  loop: true,
  blend: blend,
  dither: true,
  pixelScale: 1,
  billboardMetres: metres,
  pivotY: pivotY,
  seed: seed,
  anchor: 'feet',
  emitters: emitters,
);

const _partPals = {'wood': _wood, 'oil': _oil, 'wire': _wire};

/// A clump of tongues about 0.3 m wide and 0.55 m high, no smoke: one
/// each of wood, oil and wire colours.
final firePartFlames = [
  for (final (i, e) in _partPals.entries.indexed)
    _part(
      'flames_${e.key}',
      seed: 101 + i,
      emitters: _body(0.28, 0.5, e.value, thick: 1.2),
    ),
];

/// A low row of flame about 0.6 m long and 0.2 m high: what comes
/// through a shut line, a sill or the edge of a broken window.
final firePartSeams = [
  for (final (i, e) in _partPals.entries.indexed)
    _part(
      'seam_${e.key}',
      seed: 111 + i,
      emitters: [
        ..._body(0.6, 0.26, e.value),
        _tongues(
          width: 0.5,
          rise: 0.3,
          size: 0.1,
          rate: 7,
          colour: e.value.outer,
          spread: 30,
          sway: 0.03,
        ),
      ],
    ),
];

/// A column of smoke rolling up about 2 m from its foot, nothing else:
/// grey (wood), black (oil) and acrid (wiring).
final firePartSmokes = [
  for (final (i, (name, rgb, alpha)) in [
    ('grey', _woodSmoke, 0xC0),
    ('black', _oilSmoke, 0xF4),
    ('acrid', _acridSmoke, 0xE0),
  ].indexed)
    _part(
      'smoke_$name',
      seed: 121 + i,
      metres: 2.4,
      pivotY: 0.92,
      emitters: [
        _smoke(
          rgb: rgb,
          y: 0.05,
          rise: 1.75,
          size: 0.27,
          rate: 20,
          width: 0.25,
          alpha: alpha,
          spread: 26,
        ),
      ],
    ),
];

/// Arcs, flashes and spat sparks round a point, no flame (pivot in the
/// middle).
final firePartArcs = _part(
  'arcs',
  seed: 131,
  metres: 1.2,
  pivotY: 0.5,
  emitters: [
    _flicker(0.2, 7),
    ..._spits(2.2, 18),
    _arcs(0.22, 0.17, 16),
    _flashes(0.14, 0.12, 5),
  ],
);

Emitter _ballTongues(double r, List<Key<int>> colour, double rate) => Emitter(
  shape: EmitterShape.circle,
  radius: r * 0.5,
  rate: rate,
  outward: true,
  spread: 50,
  lifeMin: 0.2,
  lifeMax: 0.34,
  speedMin: r * 1.2,
  speedMax: r * 2.4,
  gravity: r * 3,
  sprite: SpriteShape.flame,
  size: [Key(0, r * 0.7), Key(0.3, r), Key(1, r * 0.2)],
  sizeJitter: 0.3,
  colour: colour,
);

/// A rolling ball of flame about 0.5 m across (pivot in the middle): a
/// jet seen end on is a row of them. Blue (near the leak) and orange.
final firePartBalls = [
  _part(
    'ball_blue',
    seed: 141,
    pivotY: 0.5,
    emitters: [
      _ballTongues(0.2, _gasBlue, 40),
      _bed(0.14, 0.13, 18, _gasBlue),
      _ballTongues(0.12, _gasCone, 26),
      _bed(0.06, 0.07, 14, _gasCone),
    ],
  ),
  _part(
    'ball_orange',
    seed: 142,
    pivotY: 0.5,
    emitters: [
      _ballTongues(0.24, _gasOrange, 44),
      _bed(0.18, 0.15, 18, _gasOrange),
      _ballTongues(0.17, _gasYellow, 30),
      _bed(0.1, 0.1, 14, _gasYellow),
    ],
  ),
];

/// The glow a fire throws on the ground: a soft flickering pool 2 m
/// across to lay flat under it (additive; pivot in the middle). White
/// hot in the middle: tint it with the fire's light colour.
final firePartGlow = _part(
  'glow',
  seed: 151,
  metres: 2,
  pivotY: 0.5,
  blend: BlendMode.additive,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.06,
      rate: 14,
      lifeMin: 0.16,
      lifeMax: 0.3,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.8), Key(1, 0.95)],
      sizeJitter: 0.15,
      colour: [Key(0, 0x00FFA040), Key(0.4, 0x38FFA040), Key(1, 0x00FF7020)],
    ),
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.05,
      rate: 12,
      lifeMin: 0.14,
      lifeMax: 0.26,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.4), Key(1, 0.5)],
      sizeJitter: 0.2,
      colour: [Key(0, 0x00FFD890), Key(0.4, 0x40FFD890), Key(1, 0x00FFB050)],
    ),
  ],
);

/// Every part a fire rig is laid out from.
final firePartEffects = [
  ...firePartFlames,
  ...firePartSeams,
  ...firePartSmokes,
  firePartArcs,
  ...firePartBalls,
  firePartGlow,
];
