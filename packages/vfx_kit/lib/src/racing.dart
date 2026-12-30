// Wreck and racing effects for cars, in the style of the fires (fire.dart),
// the smoke family (smoke.dart) and the rim sparks (road.dart):
//
//   damage smoke   `car_steam_*` (a hot radiator: white, hissing, gone
//                  fast), `car_oil_smoke_*` (burning oil: blue-grey, lazy),
//                  `car_black_smoke_*` (a dying car: thick, rolling), each
//                  `light`, `medium`, `heavy` as a column off a still car;
//                  `..._stream` blown back off a moving one; `..._puff` one
//                  rolling clump (a row of them is a stream seen end on,
//                  and what a game leaves behind a moving car).
//   tyre smoke     `tyre_smoke_*` off a spinning or sliding tyre, and its
//                  `tyre_smoke_puff`.
//   scrape sparks  `scrape_sparks_*` off a body or skid plate dragged on
//                  the road: a low sheet from a glowing line, not the
//                  rim's fan from a point; each with its `_end` view.
//   boost          `boost_flame_*` (orange, blue at the pipe) and
//                  `nitro_flame_*` (blue), a hard jet with shock diamonds;
//                  `boost_end_*` the same seen down the pipe;
//                  `backfire_pop_*` one bang out of the pipe.
//   spray          `spray_<ground>` thrown off a wheel on dirt, gravel,
//                  grass, water and snow, each with its `_end` view.
//   trails         `trail_smoke`, `trail_dust`, `trail_mist`, `trail_powder`:
//                  clumps a game
//                  drops along the car's path, which hang there (the long
//                  trail behind a drift, or a car on dirt);
//                  `splash_shallows` and `water_wake` for shallow water.
//   debris         `debris_glass`, `debris_plastic`, `debris_metal`,
//                  `debris_wood`, `debris_sparks`: the bits that fly when a part breaks.
//   wreck          `wreck_flash`, `wreck_fireball`, `wreck_shockwave`,
//                  `wreck_dust`, `wreck_debris`, `wreck_smoke_column`: an
//                  explosion's pieces (racing_rig.dart lays them out in
//                  time on a car and hands over to the wreck's fire).
//
// As authored the car goes right: what is thrown back goes left
// (`aimDegrees` 180), from the pivot (the pipe's end, the tyre's patch on
// the road). racing_rig.dart stands them on a car, many cards at depth.
import 'dart:math' as math;

import 'effect.dart';
import 'acting.dart';
import 'washer.dart';

/// The frame size (pixels, square) [fx] is drawn for on a car: 64 pixels
/// a metre like the fire's parts and the rim sparks, the big ones no
/// more than 192.
int racingFrame(VfxEffect fx) =>
    (math.min(192, math.max(64, fx.billboardMetres * 64)) / 16).round() * 16;

/// The car anchors: where on a car each racing effect's pivot belongs,
/// each the car file's seat of that name (`extras.racing.seats`,
/// EXPORTS.md, Cars: Racing seats): `bonnet` (its `panel`: damage smoke;
/// also laid at `pipe` and `under` by the rigs), `exhaust` (an exhaust
/// tip's mouth: flames, pops), `tyreContact` (a tyre's patch on the
/// road: tyre smoke, spray and what trails behind), `scrape` (the road
/// under a dragging edge), `impact` (where a piece tears off: debris)
/// and `wreck` (the ground under the car's middle). `washer` is the one
/// that is no racing seat: a windscreen washer's nozzle, or where its jet
/// lands (`extras.gameData.wipers.washers`; Cars: Wipers); `headLamp`,
/// where a car's tears come from (its `lampLeft` and `lampRight`; Cars:
/// Feelings and moves).
const racingAnchors = [
  'bonnet',
  'exhaust',
  'tyreContact',
  'scrape',
  'impact',
  'wreck',
  'washer',
  'headLamp',
];

/// The car anchor of the racing effect called [name] ([racingAnchors]).
String racingAnchorOf(String name) {
  if (name.startsWith('car_')) return 'bonnet';
  if (name.startsWith('washer_')) return 'washer';
  if (name.startsWith('tears_')) return 'headLamp';
  if (name.startsWith('boost_') ||
      name.startsWith('nitro_') ||
      name.startsWith('backfire_')) {
    return 'exhaust';
  }
  if (name.startsWith('scrape_')) return 'scrape';
  if (name.startsWith('debris_')) return 'impact';
  if (name.startsWith('wreck_')) return 'wreck';
  // (Tyre smoke, spray, shallows, the wake and the trails.)
  return 'tyreContact';
}

/// The strengths of the smokes, the sparks and the flames, weak to strong.
const racingStrengths = ['light', 'medium', 'heavy'];

VfxEffect _loop(
  String name, {
  required double metres,
  required List<Emitter> emitters,
  required int seed,
  double pivotX = 0.5,
  double pivotY = 0.92,
  double? aim,
  BlendMode blend = BlendMode.alpha,
  int frames = 16,
  double fps = 16,
  int levels = 4,
}) => VfxEffect(
  name: name,
  frames: frames,
  fps: fps,
  loop: true,
  blend: blend,
  dither: blend == BlendMode.alpha,
  ditherLevels: levels,
  pixelScale: 1,
  billboardMetres: metres,
  pivotX: pivotX,
  pivotY: pivotY,
  seed: seed,
  anchor: racingAnchorOf(name),
  aimDegrees: aim,
  emitters: emitters,
);

VfxEffect _shot(
  String name, {
  required double metres,
  required List<Emitter> emitters,
  required int seed,
  required int frames,
  double fps = 16,
  double pivotX = 0.5,
  double pivotY = 0.5,
  double? aim,
  BlendMode blend = BlendMode.alpha,
}) => VfxEffect(
  name: name,
  frames: frames,
  fps: fps,
  blend: blend,
  dither: blend == BlendMode.alpha,
  pixelScale: 1,
  billboardMetres: metres,
  pivotX: pivotX,
  pivotY: pivotY,
  seed: seed,
  anchor: racingAnchorOf(name),
  aimDegrees: aim,
  emitters: emitters,
);

int _dim(int rgb, double f) =>
    (((rgb >> 16 & 0xFF) * f).round() << 16) |
    (((rgb >> 8 & 0xFF) * f).round() << 8) |
    ((rgb & 0xFF) * f).round();

/// Smoke over its life from its lit [rgb]: in above its source, thinning
/// and cooling, gone ([thin]: how soon it starts to go; steam goes early).
List<Key<int>> _ramp(int rgb, int alpha, {double thin = 0.65}) => [
  Key(0, rgb),
  Key(0.1, (alpha << 24) | rgb),
  Key(thin, ((alpha * 0.8).round() << 24) | _dim(rgb, 0.92)),
  Key(1, _dim(rgb, 0.82)),
];

// ---------------------------------------------------------------- smoke

/// What a damaged car smokes: its lit colour, how thick, how soon it
/// thins, and how fast it climbs against the others.
class _Smoke {
  const _Smoke(this.id, this.rgb, this.alpha, this.thin, this.lift, this.fat);
  final String id;
  final int rgb, alpha;
  final double thin, lift, fat;
}

const _steam = _Smoke('steam', 0xECF0F4, 0xC8, 0.36, 1.35, 0.85);
const _oil = _Smoke('oil_smoke', 0x8C98AC, 0xB4, 0.6, 0.95, 1.0);
const _black = _Smoke('black_smoke', 0x3C383C, 0xF4, 0.7, 1.0, 1.15);

/// The damage smokes, in display order: steam, oil smoke, black smoke.
const racingSmokeKinds = ['steam', 'oil_smoke', 'black_smoke'];

/// Billows rolling up [rise] metres from a foot [width] wide.
Emitter _column(
  _Smoke s, {
  required double rise,
  required double size,
  required double rate,
  double width = 0,
  double life = 1.7,
  double y = 0.03,
  double spread = 20,
  double alpha = 1,
  double curl = 0,
}) => Emitter(
  shape: EmitterShape.box,
  width: width,
  height: size * 0.4,
  offsetY: y,
  rate: rate,
  lifeMin: life * 0.78,
  lifeMax: life,
  speedMin: rise / life * 0.85 * s.lift,
  speedMax: rise / life * 1.3 * s.lift,
  direction: 88,
  spread: spread,
  drag: 0.5 * s.lift,
  sprite: SpriteShape.billow,
  size: [
    Key(0, size * 0.3 * s.fat),
    Key(0.4, size * 0.75 * s.fat),
    Key(1, size * 1.25 * s.fat),
  ],
  sizeJitter: 0.3,
  colour: _ramp(s.rgb, (s.alpha * alpha).round(), thin: s.thin),
  spinMin: 10,
  spinMax: 40,
  curl: curl,
  curlHz: 0.5,
);

/// Thin curling threads round a column.
Emitter _threads(
  _Smoke s, {
  required double rise,
  required double rate,
  double width = 0,
  double life = 1.5,
  double curl = 0.07,
  double thick = 0.018,
}) => Emitter(
  shape: EmitterShape.box,
  width: width,
  offsetY: 0.02,
  rate: rate,
  lifeMin: life * 0.8,
  lifeMax: life,
  speedMin: rise / life * 0.8,
  speedMax: rise / life * 1.1,
  direction: 88,
  spread: 18,
  sprite: SpriteShape.dot,
  size: [Key(0, thick), Key(1, thick * 1.6)],
  colour: [
    Key(0, s.rgb),
    Key(0.15, 0xC0000000 | s.rgb),
    Key(0.6, 0x70000000 | s.rgb),
    Key(1, s.rgb),
  ],
  trail: 10,
  trailGap: 0.035,
  curl: curl,
  curlHz: 0.8,
);

/// A hard hiss out of a split hose: narrow at the foot, a cloud above.
Emitter _hiss(_Smoke s, double reach, double rate) => Emitter(
  shape: EmitterShape.box,
  width: 0.04,
  rate: rate,
  lifeMin: 0.55,
  lifeMax: 0.85,
  speedMin: reach * 2.4,
  speedMax: reach * 3.3,
  direction: 90,
  spread: 11,
  drag: 2.8,
  sprite: SpriteShape.billow,
  stretch: 0.16,
  size: [Key(0, 0.035), Key(0.35, reach * 0.11), Key(1, reach * 0.24)],
  sizeJitter: 0.25,
  colour: _ramp(s.rgb, 0xE8, thin: 0.4),
  spinMin: 20,
  spinMax: 70,
);

/// Boiling coolant spat out with the steam, falling.
Emitter _spit(double speed, double rate) => Emitter(
  rate: rate,
  lifeMin: 0.3,
  lifeMax: 0.6,
  speedMin: speed * 0.5,
  speedMax: speed,
  direction: 90,
  spread: 70,
  gravity: -8,
  drag: 0.8,
  sprite: SpriteShape.dot,
  size: const [Key(0, 0.014), Key(1, 0.008)],
  colour: const [Key(0, 0xFFFFFFFF), Key(0.6, 0xE0D0E4F0), Key(1, 0x00A8C8E0)],
);

/// Dull embers carried up a black column, and soot falling out of it.
List<Emitter> _cinders(double w, double rise, double rate) => [
  Emitter(
    shape: EmitterShape.box,
    width: w,
    offsetY: 0.05,
    rate: rate,
    lifeMin: 0.6,
    lifeMax: 1.1,
    speedMin: rise * 0.5,
    speedMax: rise,
    direction: 90,
    spread: 36,
    drag: 0.6,
    sprite: SpriteShape.dot,
    size: const [Key(0, 0.016), Key(1, 0.008)],
    colour: const [
      Key(0, 0xFFFFC050),
      Key(0.3, 0xFFF06818),
      Key(0.8, 0xFFA02408),
      Key(1, 0x00601004),
    ],
    twinkle: 0.5,
    twinkleHz: 7,
    curl: 0.07,
    curlHz: 1.1,
  ),
  Emitter(
    shape: EmitterShape.box,
    width: w * 1.6,
    offsetY: rise * 0.5,
    rate: rate * 0.8,
    lifeMin: 0.8,
    lifeMax: 1.3,
    speedMin: 0.1,
    speedMax: 0.5,
    direction: 90,
    spread: 160,
    gravity: -0.7,
    sprite: SpriteShape.dot,
    size: const [Key(0, 0.012), Key(1, 0.012)],
    colour: const [
      Key(0, 0x00100E10),
      Key(0.2, 0xE0100E10),
      Key(1, 0x00100E10),
    ],
    curl: 0.1,
    curlHz: 0.9,
  ),
];

/// The columns of [s], light to heavy.
List<VfxEffect> _columns(_Smoke s, int seed) {
  final steam = s == _steam, black = s == _black, oil = s == _oil;
  return [
    _loop(
      'car_${s.id}_light',
      metres: black ? 1.6 : 1.3,
      seed: seed,
      emitters: [
        _column(
          s,
          rise: black ? 0.95 : 0.7,
          size: black ? 0.15 : 0.085,
          rate: black ? 12 : 8,
          width: 0.06,
          life: steam ? 1.0 : 1.6,
          alpha: black ? 0.9 : 0.75,
          spread: oil ? 34 : 20,
          curl: oil ? 0.05 : 0,
        ),
        _threads(s, rise: steam ? 0.75 : 0.6, rate: 7, width: 0.12),
        if (steam) _hiss(s, 0.22, 9),
      ],
    ),
    _loop(
      'car_${s.id}_medium',
      metres: black ? 2.5 : 2.0,
      seed: seed + 1,
      emitters: [
        _column(
          s,
          rise: black ? 1.75 : 1.2,
          size: black ? 0.27 : 0.17,
          rate: black ? 20 : 15,
          width: black ? 0.3 : 0.22,
          life: steam ? 1.2 : 1.8,
          alpha: black ? 1 : 0.9,
          spread: oil ? 34 : 22,
          curl: oil ? 0.07 : 0,
        ),
        _threads(s, rise: 1.0, rate: 8, width: 0.3, curl: oil ? 0.12 : 0.07),
        if (steam) ...[_hiss(s, 0.5, 16), _spit(1.4, 8)],
        // (Oil hangs: a haze spreading low before it climbs.)
        if (oil)
          _column(
            s,
            rise: 0.35,
            size: 0.2,
            rate: 4,
            width: 0.6,
            alpha: 0.4,
            spread: 90,
          ),
      ],
    ),
    _loop(
      'car_${s.id}_heavy',
      metres: black ? 3.4 : 2.8,
      seed: seed + 2,
      emitters: [
        if (black)
          // (Its root: dense, rolling, never a gap.)
          _column(
            s,
            rise: 0.8,
            size: 0.22,
            rate: 16,
            width: 0.5,
            life: 1.1,
            spread: 40,
          ),
        _column(
          s,
          rise: black ? 2.5 : 1.8,
          size: black ? 0.4 : 0.28,
          rate: black ? 26 : 20,
          width: black ? 0.5 : 0.34,
          life: steam ? 1.5 : 1.9,
          alpha: black ? 1.02 : 1.05,
          spread: oil ? 36 : 24,
          curl: oil ? 0.09 : 0,
        ),
        _threads(s, rise: 1.5, rate: 9, width: 0.5, curl: 0.12, thick: 0.022),
        if (steam) ...[_hiss(s, 1.05, 30), _spit(2.6, 16)],
        if (oil)
          _column(
            s,
            rise: 0.5,
            size: 0.3,
            rate: 5,
            width: 0.9,
            alpha: 0.45,
            spread: 90,
          ),
        if (black) ..._cinders(0.4, 1.6, 7),
      ],
    ),
  ];
}

/// [s] blown back off a moving car: narrow at the source, billowing
/// about three metres behind. Aimed (180), the pivot on the source.
VfxEffect _stream(_Smoke s, int seed) => _loop(
  'car_${s.id}_stream',
  metres: 3.6,
  pivotX: 0.93,
  pivotY: 0.62,
  aim: 180,
  seed: seed,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      height: 0.05,
      rate: 34,
      lifeMin: s == _steam ? 0.6 : 0.95,
      lifeMax: s == _steam ? 0.85 : 1.3,
      speedMin: 4.2,
      speedMax: 5.8,
      direction: 178,
      spread: 9,
      drag: 1.7,
      gravity: 0.5 * s.lift,
      sprite: SpriteShape.billow,
      stretch: 0.07,
      size: [Key(0, 0.05 * s.fat), Key(0.3, 0.2 * s.fat), Key(1, 0.44 * s.fat)],
      sizeJitter: 0.25,
      colour: _ramp(s.rgb, s.alpha, thin: s.thin),
      spinMin: 20,
      spinMax: 60,
    ),
    Emitter(
      rate: 9,
      lifeMin: 0.7,
      lifeMax: 1.0,
      speedMin: 3.2,
      speedMax: 4.6,
      direction: 176,
      spread: 22,
      drag: 1.8,
      gravity: 0.3,
      sprite: SpriteShape.dot,
      size: const [Key(0, 0.018), Key(1, 0.03)],
      colour: [
        Key(0, s.rgb),
        Key(0.15, 0xB0000000 | s.rgb),
        Key(0.6, 0x70000000 | s.rgb),
        Key(1, s.rgb),
      ],
      trail: 8,
      trailGap: 0.025,
      curl: 0.09,
      curlHz: 1.1,
    ),
  ],
);

/// One rolling clump of [s], about 0.7 m across (pivot in its middle).
VfxEffect _puff(String name, int rgb, int alpha, double thin, int seed) =>
    _loop(
      name,
      metres: 1.1,
      pivotY: 0.5,
      seed: seed,
      emitters: [
        Emitter(
          shape: EmitterShape.circle,
          radius: 0.13,
          rate: 13,
          outward: true,
          lifeMin: 0.8,
          lifeMax: 1.15,
          speedMin: 0.08,
          speedMax: 0.26,
          gravity: 0.12,
          sprite: SpriteShape.billow,
          size: const [Key(0, 0.1), Key(0.4, 0.2), Key(1, 0.27)],
          sizeJitter: 0.3,
          colour: [
            Key(0, rgb),
            Key(0.2, (alpha << 24) | rgb),
            Key(thin, ((alpha * 0.8).round() << 24) | _dim(rgb, 0.92)),
            Key(1, _dim(rgb, 0.82)),
          ],
          spinMin: 15,
          spinMax: 50,
        ),
      ],
    );

/// Damage smoke as columns off a still car: steam, oil smoke and black
/// smoke, each light, medium, heavy.
final carSmokeColumns = [
  ..._columns(_steam, 201),
  ..._columns(_oil, 211),
  ..._columns(_black, 221),
];

/// The same blown back off a moving car, one of each kind.
final carSmokeStreams = [
  _stream(_steam, 231),
  _stream(_oil, 232),
  _stream(_black, 233),
];

/// One rolling clump of each kind.
final carSmokePuffs = [
  for (final (i, s) in const [_steam, _oil, _black].indexed)
    _puff('car_${s.id}_puff', s.rgb, s.alpha, math.max(0.5, s.thin), 241 + i),
];

// ----------------------------------------------------------- tyre smoke

const _rubber = 0xEEF0F2;

/// Smoke torn off the tyre's patch, rolled back along the road and up.
Emitter _tyreRoll({
  required double reach,
  required double size,
  required double rate,
  required double life,
  double dir = 172,
  double spread = 16,
  double lift = 0.7,
  int alpha = 0xE0,
}) => Emitter(
  shape: EmitterShape.box,
  width: 0.08,
  offsetY: size * 0.12,
  rate: rate,
  lifeMin: life * 0.7,
  lifeMax: life,
  speedMin: reach * 1.5,
  speedMax: reach * 2.3,
  direction: dir,
  spread: spread,
  drag: 2,
  gravity: lift,
  sprite: SpriteShape.billow,
  stretch: 0.05,
  size: [Key(0, size * 0.22), Key(0.35, size * 0.7), Key(1, size * 1.2)],
  sizeJitter: 0.3,
  colour: _ramp(_rubber, alpha, thin: 0.68),
  spinMin: 30,
  spinMax: 90,
);

/// Wisps whipped off its edges.
Emitter _tyreWisps(double reach, double rate) => Emitter(
  rate: rate,
  offsetY: 0.04,
  lifeMin: 0.5,
  lifeMax: 0.8,
  speedMin: reach * 1.6,
  speedMax: reach * 2.6,
  direction: 165,
  spread: 34,
  drag: 2.2,
  gravity: 0.4,
  sprite: SpriteShape.dot,
  size: const [Key(0, 0.016), Key(1, 0.028)],
  colour: const [
    Key(0, 0x00FFFFFF),
    Key(0.15, 0xC8F4F6FA),
    Key(0.6, 0x80E8ECF2),
    Key(1, 0x00DCE2EA),
  ],
  trail: 9,
  trailGap: 0.022,
  curl: 0.07,
  curlHz: 1.3,
);

/// Tyre smoke, a sliding tyre to a burnout. Aimed (180: thrown back),
/// the pivot on the tyre's patch on the road, the road the frame's foot.
final tyreSmokes = [
  _loop(
    'tyre_smoke_light',
    metres: 1.6,
    pivotX: 0.9,
    pivotY: 0.95,
    aim: 180,
    seed: 251,
    emitters: [
      _tyreRoll(reach: 1.0, size: 0.18, rate: 18, life: 0.85, alpha: 0xB8),
      _tyreWisps(1.0, 12),
    ],
  ),
  _loop(
    'tyre_smoke_medium',
    metres: 2.6,
    pivotX: 0.92,
    pivotY: 0.95,
    aim: 180,
    seed: 252,
    emitters: [
      _tyreRoll(reach: 1.5, size: 0.36, rate: 26, life: 1.2, alpha: 0xF8),
      // (Hugging the road under it.)
      _tyreRoll(
        reach: 1.1,
        size: 0.16,
        rate: 16,
        life: 0.7,
        dir: 179,
        spread: 6,
        lift: 0.1,
      ),
      _tyreWisps(1.3, 12),
    ],
  ),
  _loop(
    'tyre_smoke_heavy',
    metres: 3.6,
    pivotX: 0.92,
    pivotY: 0.95,
    aim: 180,
    seed: 253,
    emitters: [
      _tyreRoll(
        reach: 2.0,
        size: 0.6,
        rate: 32,
        life: 1.6,
        dir: 171,
        spread: 18,
        lift: 0.55,
        alpha: 0xFF,
      ),
      _tyreRoll(
        reach: 1.5,
        size: 0.24,
        rate: 22,
        life: 0.8,
        dir: 179,
        spread: 8,
        lift: 0.15,
        alpha: 0xF0,
      ),
      // (Boiling at the patch itself.)
      _tyreRoll(
        reach: 0.35,
        size: 0.16,
        rate: 20,
        life: 0.45,
        dir: 140,
        spread: 70,
        alpha: 0xF0,
      ),
      _tyreWisps(1.8, 14),
    ],
  ),
];

/// One rolling clump of tyre smoke.
final tyreSmokePuff = _puff('tyre_smoke_puff', _rubber, 0xDC, 0.55, 254);

// -------------------------------------------------------- scrape sparks

/// The rim sparks' colours (road.dart), a shade more orange: steel
/// dragged flat throws cooler sparks than a rim's edge.
const _scrapeHot = [
  Key(0, 0xFFFFF8D0),
  Key(0.2, 0xFFFFD860),
  Key(0.6, 0xFFFF8A28),
  Key(1, 0x00D83C10),
];
const _scrapeEmber = [
  Key(0, 0xFFFFE890),
  Key(0.3, 0xFFFFA038),
  Key(0.75, 0xFFE85014),
  Key(1, 0x00B02008),
];

/// The ragged glowing line where metal drags, [w] long.
List<Emitter> _scrapeLine(double w, double size) => [
  Emitter(
    shape: EmitterShape.box,
    width: w,
    offsetY: size * 0.5,
    rate: 60 + w * 260,
    lifeMin: 0.04,
    lifeMax: 0.08,
    sprite: SpriteShape.dot,
    size: [Key(0, size), Key(1, size * 0.5)],
    sizeJitter: 0.6,
    colour: const [
      Key(0, 0xFFFFFFE8),
      Key(0.5, 0xFFFFD060),
      Key(1, 0x00FF7018),
    ],
  ),
  Emitter(
    shape: EmitterShape.box,
    width: w,
    offsetY: size * 0.6,
    rate: 30 + w * 100,
    lifeMin: 0.05,
    lifeMax: 0.08,
    sprite: SpriteShape.dot,
    size: [Key(0, size * 2.2), Key(1, size * 1.6)],
    sizeJitter: 0.4,
    colour: const [Key(0, 0x58FF8A20), Key(1, 0x00FF5010)],
  ),
];

Emitter _scrapeStreaks({
  required double w,
  required double rate,
  required double speedMin,
  required double speedMax,
  double direction = 177,
  double spread = 7,
  double gravity = 0,
  double lifeMax = 0.2,
  double length = 0.09,
  double stretch = 0.2,
}) => Emitter(
  shape: EmitterShape.box,
  width: w,
  offsetY: 0.012,
  rate: rate,
  lifeMin: 0.06,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: direction,
  spread: spread,
  gravity: gravity,
  drag: 2.4,
  sprite: SpriteShape.streak,
  size: [Key(0, length), Key(1, length * 0.5)],
  sizeJitter: 0.5,
  stretch: stretch,
  colour: _scrapeHot,
  twinkle: 0.3,
  twinkleHz: 14,
);

/// Grains skittering away low, cooling to red.
Emitter _scrapeGrains({
  required double w,
  required double rate,
  required double speed,
  double direction = 160,
  double spread = 34,
}) => Emitter(
  shape: EmitterShape.box,
  width: w,
  offsetY: 0.012,
  rate: rate,
  lifeMin: 0.2,
  lifeMax: 0.55,
  speedMin: speed * 0.4,
  speedMax: speed,
  direction: direction,
  spread: spread,
  gravity: -6,
  drag: 1.6,
  sprite: SpriteShape.dot,
  size: const [Key(0, 0.008)],
  colour: _scrapeEmber,
  twinkle: 0.5,
  twinkleHz: 11,
);

/// Sparks kicked up off the road's grain: short hops, one after
/// another down the sheet, falling back.
Emitter _scrapeHops({
  required double w,
  required double rate,
  required double speed,
}) => Emitter(
  shape: EmitterShape.box,
  width: w + speed * 0.12,
  offsetX: -speed * 0.05,
  offsetY: 0.012,
  rate: rate,
  lifeMin: 0.1,
  lifeMax: 0.3,
  speedMin: speed * 0.45,
  speedMax: speed,
  direction: 157,
  spread: 40,
  gravity: -9.8,
  drag: 1.6,
  sprite: SpriteShape.streak,
  size: const [Key(0, 0.05), Key(1, 0.028)],
  sizeJitter: 0.5,
  stretch: 0.24,
  colour: _scrapeHot,
  twinkle: 0.35,
  twinkleHz: 14,
);

VfxEffect _scrape(
  String name, {
  required double metres,
  required int seed,
  required List<Emitter> emitters,
  bool end = false,
}) => VfxEffect(
  name: name,
  frames: 16,
  fps: 24,
  loop: true,
  billboardMetres: metres,
  pivotX: end ? 0.5 : 0.88,
  pivotY: 1,
  pixelScale: 1,
  aimDegrees: end ? null : 180,
  anchor: racingAnchorOf(name),
  seed: seed,
  emitters: emitters,
);

/// Sparks off a body or a skid plate dragged along the road, from the
/// side, light to heavy: a long low sheet from a glowing line. Additive,
/// aimed (180: thrown back), the pivot on the middle of the dragging
/// edge, the road the drawing's foot.
final scrapeSparks = [
  _scrape(
    'scrape_sparks_light',
    metres: 1.0,
    seed: 261,
    emitters: [
      ..._scrapeLine(0.14, 0.012),
      _scrapeStreaks(w: 0.14, rate: 90, speedMin: 2.5, speedMax: 6),
      _scrapeHops(w: 0.14, rate: 40, speed: 2.6),
      _scrapeGrains(w: 0.14, rate: 30, speed: 2.4),
    ],
  ),
  _scrape(
    'scrape_sparks_medium',
    metres: 1.75,
    seed: 262,
    emitters: [
      ..._scrapeLine(0.22, 0.014),
      _scrapeStreaks(w: 0.22, rate: 240, speedMin: 4.5, speedMax: 10.5),
      _scrapeHops(w: 0.22, rate: 130, speed: 4.4),
      _scrapeGrains(w: 0.22, rate: 90, speed: 3.8),
    ],
  ),
  _scrape(
    'scrape_sparks_heavy',
    metres: 2.75,
    seed: 263,
    emitters: [
      ..._scrapeLine(0.32, 0.017),
      _scrapeStreaks(
        w: 0.32,
        rate: 380,
        speedMin: 7,
        speedMax: 16,
        lifeMax: 0.22,
        length: 0.1,
      ),
      _scrapeHops(w: 0.32, rate: 260, speed: 6.5),
      _scrapeGrains(w: 0.32, rate: 200, speed: 5.5, spread: 40),
    ],
  ),
];

/// [scrapeSparks] end on (looking along the road): a glowing line as
/// wide as the dragging edge and a low curtain off it.
final scrapeSparkEnds = [
  for (final (i, (name, w, v, rate)) in const [
    ('light', 0.3, 1.5, 110.0),
    ('medium', 0.45, 2.6, 260.0),
    ('heavy', 0.6, 3.8, 420.0),
  ].indexed)
    _scrape(
      'scrape_sparks_${name}_end',
      metres: const [0.75, 1.25, 1.75][i],
      seed: 271 + i,
      end: true,
      emitters: [
        ..._scrapeLine(w, 0.014 + i * 0.003),
        _scrapeStreaks(
          w: w,
          rate: rate,
          speedMin: v * 0.2,
          speedMax: v,
          direction: 90,
          spread: 140,
          gravity: -9.8,
          lifeMax: 0.26,
          length: 0.04,
          stretch: 0.4,
        ),
        _scrapeGrains(
          w: w,
          rate: rate * 0.4,
          speed: v,
          direction: 90,
          spread: 110,
        ),
      ],
    ),
];

// ---------------------------------------------------------------- boost

/// A jet's colours from the pipe out: its foot, the cone in it, its
/// body and what it tears off into.
class _JetPal {
  const _JetPal(this.foot, this.cone, this.body, this.tip, this.diamond);
  final List<Key<int>> foot, cone, body, tip;
  final int diamond;
}

/// Petrol on boost: blue at the pipe, yellow, orange.
const _boostPal = _JetPal(
  [
    Key(0, 0xFF2448E0),
    Key(0.6, 0xFF2C6CF0),
    Key(0.78, 0xFF3C98F8),
    Key(1, 0x0040A0FF),
  ],
  [
    Key(0, 0xFFFFFFF0),
    Key(0.6, 0xFFFFF4B0),
    Key(0.8, 0xFFFFE070),
    Key(1, 0x00FFD050),
  ],
  [
    Key(0, 0xFFFFF090),
    Key(0.5, 0xFFFFD040),
    Key(0.78, 0xFFFFA020),
    Key(1, 0x00FF8010),
  ],
  [
    Key(0, 0xFFFFA828),
    Key(0.5, 0xFFF87018),
    Key(0.78, 0xFFD83C10),
    Key(1, 0x00A02008),
  ],
  0xFFFFFFE8,
);

/// Nitrous: violet at the edge, blue, a white-cyan cone.
const _nitroPal = _JetPal(
  [
    Key(0, 0xFF6038E8),
    Key(0.6, 0xFF4848F0),
    Key(0.78, 0xFF3460F0),
    Key(1, 0x002C50E0),
  ],
  [
    Key(0, 0xFFFFFFFF),
    Key(0.6, 0xFFD8F8FF),
    Key(0.8, 0xFF90E0FF),
    Key(1, 0x0060C0FF),
  ],
  [
    Key(0, 0xFFB0ECFF),
    Key(0.5, 0xFF58B8FF),
    Key(0.78, 0xFF3880F8),
    Key(1, 0x002860F0),
  ],
  [
    Key(0, 0xFF5C6CF8),
    Key(0.5, 0xFF7048F0),
    Key(0.78, 0xFFA040E0),
    Key(1, 0x00C038C0),
  ],
  0xFFFFFFFF,
);

/// Tongues shot back (left) from a pipe [w] across, [from] metres out,
/// reaching [reach] more.
Emitter _blast({
  required double w,
  required double reach,
  required double size,
  required double rate,
  required List<Key<int>> colour,
  double from = 0,
  double life = 0.22,
  double spread = 8,
}) => Emitter(
  shape: EmitterShape.box,
  width: size * 0.3,
  height: w,
  offsetX: -from,
  rate: rate,
  lifeMin: life * 0.65,
  lifeMax: life,
  speedMin: reach / life * 0.7,
  speedMax: reach / life * 1.15,
  direction: 180,
  spread: spread,
  sprite: SpriteShape.flame,
  stretch: 0.05,
  size: [
    Key(0, size * 0.6),
    Key(0.25, size),
    Key(0.7, size * 0.7),
    Key(1, size * 0.15),
  ],
  sizeJitter: 0.3,
  colour: colour,
);

/// A hard jet [h] metres long out of a pipe [w] across: the flare, the
/// body, the foot and the cone, then the shock diamonds standing in it.
List<Emitter> _boostJet(double h, double w, _JetPal p, {double rate = 1}) => [
  _blast(
    w: w * 2.2,
    from: h * 0.42,
    reach: h * 0.55,
    size: h * 0.21,
    rate: 30 * rate,
    colour: p.tip,
    life: 0.26,
    spread: 20,
  ),
  _blast(
    w: w * 1.7,
    from: h * 0.16,
    reach: h * 0.56,
    size: h * 0.18,
    rate: 38 * rate,
    colour: p.body,
    spread: 10,
  ),
  _blast(
    w: w * 1.25,
    reach: h * 0.34,
    size: h * 0.14,
    rate: 44 * rate,
    colour: p.foot,
    life: 0.16,
    spread: 7,
  ),
  _blast(
    w: w * 0.5,
    reach: h * 0.5,
    size: h * 0.085,
    rate: 48 * rate,
    colour: p.cone,
    life: 0.16,
    spread: 3,
  ),
  // The shock diamonds: bright beads standing in the jet, closer and
  // smaller down it.
  for (final (i, f) in const [0.13, 0.27, 0.39, 0.49].indexed)
    Emitter(
      offsetX: -h * f,
      rate: 40,
      lifeMin: 0.05,
      lifeMax: 0.09,
      sprite: SpriteShape.dot,
      size: [
        Key(0, h * 0.06 * (1 - i * 0.17)),
        Key(1, h * 0.04 * (1 - i * 0.17)),
      ],
      sizeJitter: 0.25,
      colour: [Key(0, p.diamond), Key(1, p.diamond & 0x00FFFFFF | 0xB0000000)],
    ),
  // (Bits of fire spat out past its end.)
  Emitter(
    shape: EmitterShape.box,
    height: w,
    offsetX: -h * 0.5,
    rate: 12 * rate,
    lifeMin: 0.12,
    lifeMax: 0.3,
    speedMin: h * 2,
    speedMax: h * 4.5,
    direction: 180,
    spread: 16,
    drag: 3,
    sprite: SpriteShape.streak,
    size: [Key(0, h * 0.06), Key(1, h * 0.03)],
    colour: p.tip,
  ),
];

List<VfxEffect> _jets(String id, _JetPal p, int seed) => [
  for (final (i, (h, w, rate)) in const [
    (0.5, 0.06, 0.85),
    (0.95, 0.08, 1.0),
    (1.6, 0.1, 1.25),
  ].indexed)
    _loop(
      '${id}_flame_${racingStrengths[i]}',
      metres: const [0.75, 1.25, 2.0][i],
      pivotX: 0.92,
      pivotY: 0.5,
      aim: 180,
      seed: seed + i,
      emitters: _boostJet(h, w, p, rate: rate),
    ),
];

/// The boost flame out of the exhaust, light to heavy (0.5, 0.95 and
/// 1.6 m long). Aimed (180), the pivot on the pipe's end.
final boostFlames = _jets('boost', _boostPal, 281);

/// The nitrous flame, the same three lengths.
final nitroFlames = _jets('nitro', _nitroPal, 284);

/// A jet seen down the pipe: a ring of tongues round a white-hot eye,
/// about 0.4 m across (pivot in the middle).
VfxEffect _jetEnd(String id, _JetPal p, int seed) {
  Emitter ring(double r, List<Key<int>> colour, double rate) => Emitter(
    shape: EmitterShape.circle,
    radius: r * 0.45,
    rate: rate,
    outward: true,
    spread: 40,
    lifeMin: 0.14,
    lifeMax: 0.24,
    speedMin: r * 1.4,
    speedMax: r * 3,
    sprite: SpriteShape.flame,
    size: [Key(0, r * 0.7), Key(0.3, r), Key(1, r * 0.2)],
    sizeJitter: 0.3,
    colour: colour,
  );
  Emitter eye(double r, int c, double rate) => Emitter(
    shape: EmitterShape.circle,
    radius: r * 0.25,
    rate: rate,
    lifeMin: 0.06,
    lifeMax: 0.1,
    sprite: SpriteShape.dot,
    size: [Key(0, r), Key(1, r * 0.7)],
    sizeJitter: 0.25,
    colour: [Key(0, c), Key(1, c)],
  );
  return _loop(
    '${id}_end',
    metres: 0.75,
    pivotY: 0.5,
    seed: seed,
    emitters: [
      ring(0.13, p.tip, 60),
      eye(0.12, p.tip.first.value, 30),
      ring(0.1, p.body, 50),
      eye(0.095, p.body.first.value, 30),
      ring(0.07, p.foot, 40),
      eye(0.065, p.cone.first.value, 36),
      Emitter(
        rate: 20,
        lifeMin: 0.04,
        lifeMax: 0.06,
        sprite: SpriteShape.star,
        size: const [Key(0, 0.16)],
        sizeJitter: 0.5,
        colour: [Key(0, p.diamond), Key(1, p.diamond)],
      ),
    ],
  );
}

/// The jets seen down the pipe: `boost_end` and `nitro_end`.
final boostEnds = [
  _jetEnd('boost', _boostPal, 291),
  _jetEnd('nitro', _nitroPal, 292),
];

/// The grey puff a bang leaves hanging.
Emitter _popSmoke(double size, {double dir = 180, double speed = 1.2}) =>
    Emitter(
      burst: 3,
      lifeMin: 0.42,
      lifeMax: 0.5,
      speedMin: speed * 0.5,
      speedMax: speed,
      direction: dir,
      spread: 50,
      drag: 3,
      gravity: 0.4,
      sprite: SpriteShape.billow,
      size: [Key(0, size * 0.4), Key(0.5, size), Key(1, size * 1.3)],
      sizeJitter: 0.3,
      colour: const [
        Key(0, 0x00505058),
        Key(0.25, 0xE0606068),
        Key(0.7, 0xB0707078),
        Key(1, 0x00808088),
      ],
      spinMin: 30,
      spinMax: 80,
    );

/// One bang out of the pipe [reach] metres long.
VfxEffect _pop(String size, double reach, int seed) {
  Emitter burst(int n, double r, double s, List<Key<int>> c, double sp) =>
      Emitter(
        shape: EmitterShape.box,
        height: 0.05,
        burst: n,
        lifeMin: 0.12,
        lifeMax: 0.24,
        speedMin: r * 4,
        speedMax: r * 11,
        direction: 180,
        spread: sp,
        drag: 7,
        sprite: SpriteShape.flame,
        size: [Key(0, s * 0.7), Key(0.3, s), Key(1, s * 0.25)],
        sizeJitter: 0.35,
        colour: c,
      );
  return _shot(
    'backfire_pop_$size',
    metres: reach * 2.6,
    frames: 8,
    fps: 24,
    pivotX: 0.86,
    pivotY: 0.5,
    aim: 180,
    seed: seed,
    emitters: [
      _popSmoke(reach * 0.24, speed: reach * 2.4),
      burst(14, reach, reach * 0.32, _boostPal.tip, 50),
      burst(10, reach * 0.8, reach * 0.24, _boostPal.body, 34),
      burst(7, reach * 0.55, reach * 0.16, _boostPal.cone, 20),
      // (Sparks out with it.)
      Emitter(
        burst: 12,
        lifeMin: 0.14,
        lifeMax: 0.36,
        speedMin: reach * 4,
        speedMax: reach * 12,
        direction: 180,
        spread: 50,
        gravity: -7,
        drag: 2.5,
        sprite: SpriteShape.streak,
        size: [Key(0, reach * 0.1), Key(1, reach * 0.04)],
        sizeJitter: 0.4,
        colour: _scrapeHot,
      ),
    ],
  );
}

/// A backfire: one bang of flame, sparks and a puff out of the exhaust
/// (one-shot; aimed, 180; pivot on the pipe's end). 0.35 and 0.65 m.
final backfirePops = [_pop('small', 0.35, 295), _pop('large', 0.65, 296)];

/// A backfire seen down the pipe: a flash ball about 0.5 m across
/// (one-shot; pivot in the middle).
final backfirePopEnd = _shot(
  'backfire_pop_end',
  metres: 1,
  frames: 8,
  fps: 24,
  seed: 297,
  emitters: [
    _popSmoke(0.13, dir: 90, speed: 0.5),
    for (final (n, r, c) in [
      (12, 0.2, _boostPal.tip),
      (9, 0.15, _boostPal.body),
      (6, 0.1, _boostPal.cone),
    ])
      Emitter(
        shape: EmitterShape.circle,
        radius: r * 0.3,
        burst: n,
        outward: true,
        lifeMin: 0.1,
        lifeMax: 0.2,
        speedMin: r * 3,
        speedMax: r * 9,
        drag: 8,
        sprite: SpriteShape.flame,
        size: [Key(0, r * 0.7), Key(0.3, r), Key(1, r * 0.25)],
        sizeJitter: 0.3,
        colour: c,
      ),
    const Emitter(
      burst: 1,
      lifeMin: 0.1,
      lifeMax: 0.1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.3), Key(1, 0.1)],
      colour: [Key(0, 0xFFFFFFF0), Key(1, 0x00FFE080)],
    ),
    Emitter(
      burst: 10,
      outward: true,
      shape: EmitterShape.circle,
      radius: 0.03,
      lifeMin: 0.14,
      lifeMax: 0.34,
      speedMin: 1,
      speedMax: 3.5,
      gravity: -7,
      drag: 2.5,
      sprite: SpriteShape.streak,
      size: const [Key(0, 0.05), Key(1, 0.02)],
      colour: _scrapeHot,
    ),
  ],
);

// ---------------------------------------------------------------- spray

/// The grounds a wheel throws spray off, in display order.
const sprayGrounds = ['dirt', 'gravel', 'grass', 'water', 'snow'];

/// Turns what is thrown back and up (the side view) into the same seen
/// from behind: up and out to both sides, its run along the road gone.
class _Throw {
  const _Throw(this.end);
  final bool end;

  /// Bits (of [sprite]) flung at [dir] degrees within [spread], falling.
  Emitter bits({
    required SpriteShape sprite,
    required double rate,
    required double speedMin,
    required double speedMax,
    required List<Key<double>> size,
    required List<Key<int>> colour,
    double dir = 150,
    double spread = 30,
    double lifeMin = 0.3,
    double lifeMax = 0.6,
    double jitter = 0.5,
    double spin = 0,
    double stretch = 0,
    double gravity = -9.8,
    double drag = 0.7,
    double twinkle = 0,
  }) {
    // (End on, only the climb is seen: its share of the speed.)
    final up = math.sin(dir * math.pi / 180).abs().clamp(0.35, 1.0);
    return Emitter(
      shape: EmitterShape.box,
      width: end ? 0.14 : 0.1,
      offsetY: 0.02,
      rate: rate,
      lifeMin: lifeMin,
      lifeMax: lifeMax,
      speedMin: end ? speedMin * up : speedMin,
      speedMax: end ? speedMax * (up + 0.3) : speedMax,
      direction: end ? 90 : dir,
      spread: end ? math.min(120, spread * 2.2) : spread,
      gravity: gravity,
      drag: drag,
      sprite: sprite,
      size: size,
      sizeJitter: jitter,
      colour: colour,
      spinMin: spin * 0.4,
      spinMax: spin,
      stretch: stretch,
      twinkle: twinkle,
      twinkleHz: 9,
    );
  }

  /// A cloud (dust, mist, powder) rolled back and up.
  Emitter cloud({
    required int rgb,
    required int alpha,
    required double rate,
    required double size,
    double reach = 1.0,
    double life = 0.9,
    double lift = 0.3,
    double dir = 168,
  }) => Emitter(
    shape: EmitterShape.box,
    width: end ? 0.2 : 0.1,
    offsetY: size * 0.3,
    rate: rate,
    lifeMin: life * 0.7,
    lifeMax: life,
    speedMin: (end ? 0.6 : 1.5) * reach,
    speedMax: (end ? 1.4 : 2.4) * reach,
    direction: end ? 90 : dir,
    spread: end ? 120 : 20,
    drag: 2.2,
    gravity: lift,
    sprite: SpriteShape.billow,
    size: [Key(0, size * 0.25), Key(0.4, size * 0.75), Key(1, size * 1.2)],
    sizeJitter: 0.3,
    colour: _ramp(rgb, alpha, thin: 0.5),
    spinMin: 20,
    spinMax: 70,
  );
}

List<Key<int>> _solidThenGone(int a, int b) => [
  Key(0, a),
  Key(0.75, b),
  Key(1, b & 0x00FFFFFF),
];

List<Emitter> _sprayOf(String ground, _Throw t) => switch (ground) {
  // Dirt: a rooster tail of clods and grit in a tan dust.
  'dirt' => [
    t.cloud(rgb: 0xC4A070, alpha: 0xC0, rate: 16, size: 0.3, reach: 1.25),
    t.bits(
      sprite: SpriteShape.dot,
      rate: 150,
      speedMin: 3,
      speedMax: 7,
      size: const [Key(0, 0.016), Key(1, 0.012)],
      colour: _solidThenGone(0xFF7A5630, 0xFF64462A),
      spread: 34,
      dir: 143,
      lifeMax: 0.7,
    ),
    t.bits(
      sprite: SpriteShape.rock,
      rate: 60,
      speedMin: 3.5,
      speedMax: 7.5,
      size: const [Key(0, 0.05), Key(1, 0.035)],
      colour: _solidThenGone(0xFF6E4A28, 0xFF543820),
      spin: 500,
      dir: 141,
      lifeMax: 0.7,
    ),
  ],
  // Gravel: stones thrown hard and low, hardly any dust.
  'gravel' => [
    t.cloud(rgb: 0xC8C4BC, alpha: 0x90, rate: 10, size: 0.22),
    t.bits(
      sprite: SpriteShape.rock,
      rate: 90,
      speedMin: 4.5,
      speedMax: 9,
      size: const [Key(0, 0.05), Key(1, 0.042)],
      colour: _solidThenGone(0xFFDCD8D0, 0xFFB8B4AC),
      dir: 152,
      spread: 26,
      spin: 700,
      lifeMax: 0.6,
    ),
    t.bits(
      sprite: SpriteShape.rock,
      rate: 40,
      speedMin: 3.5,
      speedMax: 7,
      size: const [Key(0, 0.034)],
      colour: _solidThenGone(0xFF54525A, 0xFF44424A),
      dir: 146,
      spread: 36,
      spin: 700,
      lifeMax: 0.65,
    ),
    t.bits(
      sprite: SpriteShape.dot,
      rate: 110,
      speedMin: 3.5,
      speedMax: 8,
      size: const [Key(0, 0.014)],
      colour: _solidThenGone(0xFFE8E4DC, 0xFFA8A49C),
      dir: 150,
      lifeMax: 0.6,
    ),
  ],
  // Grass: torn blades fluttering down, and the earth under them.
  'grass' => [
    t.cloud(rgb: 0xA89468, alpha: 0x80, rate: 9, size: 0.2),
    t.bits(
      sprite: SpriteShape.rock,
      rate: 44,
      speedMin: 3,
      speedMax: 6.5,
      size: const [Key(0, 0.05), Key(1, 0.036)],
      colour: _solidThenGone(0xFF604428, 0xFF4E3820),
      spin: 500,
      dir: 145,
    ),
    t.bits(
      sprite: SpriteShape.shard,
      rate: 150,
      speedMin: 3,
      speedMax: 7,
      size: const [Key(0, 0.085), Key(1, 0.065)],
      colour: _solidThenGone(0xFF3C8424, 0xFF2C6C1C),
      spread: 40,
      dir: 142,
      gravity: -6,
      drag: 1.8,
      lifeMax: 0.8,
    ),
    t.bits(
      sprite: SpriteShape.shard,
      rate: 100,
      speedMin: 2.5,
      speedMax: 6,
      size: const [Key(0, 0.07), Key(1, 0.05)],
      colour: _solidThenGone(0xFF9CD048, 0xFF78B034),
      spread: 46,
      dir: 140,
      gravity: -5,
      drag: 2,
      lifeMax: 0.85,
    ),
    t.bits(
      sprite: SpriteShape.dot,
      rate: 130,
      speedMin: 2.5,
      speedMax: 6.5,
      size: const [Key(0, 0.018)],
      colour: _solidThenGone(0xFF78B838, 0xFF589828),
      spread: 44,
      dir: 142,
    ),
  ],
  // Water: a sheet of streaks off the tread, drops, a mist.
  'water' => [
    t.cloud(rgb: 0xDCE8F4, alpha: 0x80, rate: 12, size: 0.24, lift: 0.1),
    t.bits(
      sprite: SpriteShape.streak,
      rate: 200,
      speedMin: 3.5,
      speedMax: 7.5,
      size: const [Key(0, 0.1), Key(1, 0.04)],
      colour: const [
        Key(0, 0xFFFFFFFF),
        Key(0.5, 0xE0C8E4F8),
        Key(1, 0x0090C0E8),
      ],
      spread: 28,
      dir: 145,
      stretch: 0.12,
      lifeMax: 0.6,
    ),
    t.bits(
      sprite: SpriteShape.dot,
      rate: 110,
      speedMin: 3,
      speedMax: 7.5,
      size: const [Key(0, 0.02), Key(1, 0.012)],
      colour: const [
        Key(0, 0xFFFFFFFF),
        Key(0.6, 0xF0B8DCF8),
        Key(1, 0x0080B8E8),
      ],
      spread: 46,
      dir: 140,
      twinkle: 0.4,
      lifeMax: 0.7,
    ),
  ],
  // Snow: powder hanging, flakes, a few thrown lumps.
  _ => [
    t.cloud(
      rgb: 0xF4F8FF,
      alpha: 0xD8,
      rate: 24,
      size: 0.26,
      reach: 1.3,
      lift: -0.5,
      life: 0.85,
      dir: 160,
    ),
    t.bits(
      sprite: SpriteShape.dot,
      rate: 150,
      speedMin: 2.5,
      speedMax: 6.5,
      size: const [Key(0, 0.016), Key(1, 0.012)],
      colour: _solidThenGone(0xFFFFFFFF, 0xFFE0ECFF),
      spread: 46,
      dir: 145,
      gravity: -4.5,
      drag: 2,
      lifeMax: 0.8,
    ),
    t.bits(
      sprite: SpriteShape.rock,
      rate: 26,
      speedMin: 3.5,
      speedMax: 6.5,
      size: const [Key(0, 0.05), Key(1, 0.03)],
      colour: _solidThenGone(0xFFFFFFFF, 0xFFD8E4F8),
      spin: 400,
      dir: 143,
    ),
  ],
};

/// Spray thrown back off a wheel, from the side, one for each of
/// [sprayGrounds] (`spray_<ground>`). Aimed (180), the pivot on the
/// tyre's patch on the ground, the ground the frame's foot.
final sprays = [
  for (final (i, g) in sprayGrounds.indexed)
    _loop(
      'spray_$g',
      metres: 2.25,
      pivotX: 0.9,
      pivotY: 0.95,
      aim: 180,
      seed: 301 + i,
      emitters: _sprayOf(g, const _Throw(false)),
    ),
];

/// The same from behind (or ahead): up and out to both sides
/// (`spray_<ground>_end`).
final sprayEnds = [
  for (final (i, g) in sprayGrounds.indexed)
    _loop(
      'spray_${g}_end',
      metres: 1.75,
      pivotY: 0.95,
      seed: 311 + i,
      emitters: _sprayOf(g, const _Throw(true)),
    ),
];

/// One clump left hanging where a car went by (one-shot, two seconds:
/// it swells, thins and is gone; pivot at its foot, on the ground).
VfxEffect _trail(String name, int rgb, int alpha, int seed) => _shot(
  name,
  metres: 2.25,
  frames: 32,
  pivotY: 0.82,
  seed: seed,
  emitters: [
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.22,
      flatten: 0.5,
      offsetY: 0.25,
      burst: 8,
      outward: true,
      lifeMin: 1.5,
      lifeMax: 2.2,
      speedMin: 0.1,
      speedMax: 0.4,
      drag: 0.8,
      gravity: 0.1,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.2), Key(0.3, 0.42), Key(1, 0.62)],
      sizeJitter: 0.3,
      colour: [
        Key(0, (alpha << 24) | rgb),
        Key(0.4, ((alpha * 0.85).round() << 24) | _dim(rgb, 0.95)),
        Key(1, _dim(rgb, 0.85)),
      ],
      spinMin: 8,
      spinMax: 30,
    ),
  ],
);

/// What a car leaves hanging along its path: `trail_smoke` (a drift's
/// tyre smoke), `trail_dust` (driving on dirt), `trail_mist` (through
/// water) and `trail_powder` (on snow). A game drops one where the wheel is every metre or so and
/// leaves it there: together they are the long trail behind the car.
final trailEffects = [
  _trail('trail_smoke', _rubber, 0xF0, 341),
  _trail('trail_dust', 0xC8A878, 0xB8, 342),
  _trail('trail_mist', 0xE4F0FC, 0x48, 343),
  _trail('trail_powder', 0xFAFCFF, 0xA8, 344),
];

List<Emitter> _shallows(_Throw t) => [
  t.cloud(rgb: 0xE4EEF8, alpha: 0x90, rate: 14, size: 0.36, lift: 0.1),
  // (Foam boiling at the wheel.)
  t.cloud(
    rgb: 0xFFFFFF,
    alpha: 0xF0,
    rate: 26,
    size: 0.2,
    reach: 0.7,
    life: 0.5,
  ),
  t.bits(
    sprite: SpriteShape.streak,
    rate: 420,
    speedMin: 4.5,
    speedMax: 10.5,
    size: const [Key(0, 0.14), Key(1, 0.05)],
    colour: const [
      Key(0, 0xFFFFFFFF),
      Key(0.5, 0xE8C8E4F8),
      Key(1, 0x0090C0E8),
    ],
    spread: 34,
    dir: 138,
    stretch: 0.1,
    lifeMin: 0.4,
    lifeMax: 0.85,
  ),
  t.bits(
    sprite: SpriteShape.dot,
    rate: 170,
    speedMin: 4,
    speedMax: 10,
    size: const [Key(0, 0.026), Key(1, 0.014)],
    colour: const [
      Key(0, 0xFFFFFFFF),
      Key(0.6, 0xF0B8DCF8),
      Key(1, 0x0080B8E8),
    ],
    spread: 50,
    dir: 134,
    twinkle: 0.4,
    lifeMin: 0.4,
    lifeMax: 0.95,
  ),
];

/// Driving through shallow water (a shoreline, a ford): a big sheet of
/// spray off the wheel, from the side (aimed, 180) and from behind.
final shallowsSplashes = [
  _loop(
    'splash_shallows',
    metres: 3.5,
    pivotX: 0.9,
    pivotY: 0.95,
    aim: 180,
    seed: 345,
    emitters: _shallows(const _Throw(false)),
  ),
  _loop(
    'splash_shallows_end',
    metres: 3,
    pivotY: 0.95,
    seed: 346,
    emitters: _shallows(const _Throw(true)),
  ),
];

/// The wake a wheel leaves on shallow water, seen from above (one-shot,
/// two seconds; lay it flat on the water, the frame's top the way the
/// car came from): foam churned at the wheel and two lines of it
/// running out to the sides. A game drops one every metre or so.
final waterWake = _shot(
  'water_wake',
  metres: 3,
  frames: 24,
  fps: 12,
  seed: 347,
  emitters: [
    for (final dir in const [18.0, 162.0])
      Emitter(
        shape: EmitterShape.box,
        width: 0.15,
        height: 0.5,
        burst: 16,
        lifeMin: 1.4,
        lifeMax: 2.1,
        speedMin: 0.7,
        speedMax: 1.5,
        direction: dir,
        spread: 16,
        drag: 1.2,
        sprite: SpriteShape.puff,
        size: const [Key(0, 0.05), Key(0.3, 0.1), Key(1, 0.13)],
        sizeJitter: 0.4,
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.4, 0xD0F0F8FF),
          Key(1, 0x00D0E8F8),
        ],
      ),
    Emitter(
      shape: EmitterShape.box,
      width: 0.3,
      height: 0.6,
      burst: 14,
      lifeMin: 1.0,
      lifeMax: 2.1,
      speedMin: 0.05,
      speedMax: 0.3,
      direction: 90,
      spread: 360,
      sprite: SpriteShape.puff,
      size: const [Key(0, 0.08), Key(0.4, 0.16), Key(1, 0.2)],
      sizeJitter: 0.4,
      colour: const [
        Key(0, 0xF0FFFFFF),
        Key(0.3, 0xA0E8F4FF),
        Key(1, 0x00C8E0F4),
      ],
    ),
  ],
);

// --------------------------------------------------------------- debris

Emitter _fling({
  required SpriteShape sprite,
  required int burst,
  required double speedMin,
  required double speedMax,
  required List<Key<double>> size,
  required List<Key<int>> colour,
  double spread = 140,
  double lifeMin = 0.7,
  double lifeMax = 1.2,
  double spin = 0,
  double twinkle = 0,
  double jitter = 0.5,
  double drag = 0.6,
  double radius = 0.06,
}) => Emitter(
  shape: EmitterShape.circle,
  radius: radius,
  burst: burst,
  lifeMin: lifeMin,
  lifeMax: lifeMax,
  speedMin: speedMin,
  speedMax: speedMax,
  direction: 90,
  spread: spread,
  gravity: -9.8,
  drag: drag,
  sprite: sprite,
  size: size,
  sizeJitter: jitter,
  colour: colour,
  spinMin: spin * 0.3,
  spinMax: spin,
  twinkle: twinkle,
  twinkleHz: 10,
);

/// Glass bursting out of a window: shards catching the light, crumbs.
final debrisGlass = _shot(
  'debris_glass',
  metres: 2.5,
  frames: 14,
  pivotY: 0.62,
  aim: 90,
  seed: 321,
  emitters: [
    _fling(
      sprite: SpriteShape.dot,
      burst: 60,
      speedMin: 1.5,
      speedMax: 5,
      size: const [Key(0, 0.014)],
      colour: _solidThenGone(0xFFF0FFFF, 0xFFB0E0E8),
      twinkle: 0.7,
    ),
    _fling(
      sprite: SpriteShape.shard,
      burst: 30,
      speedMin: 2,
      speedMax: 4.5,
      size: const [Key(0, 0.075), Key(1, 0.06)],
      colour: _solidThenGone(0xE0A8DCE0, 0xC088C4D0),
      twinkle: 0.5,
    ),
    _fling(
      sprite: SpriteShape.shard,
      burst: 12,
      speedMin: 1.5,
      speedMax: 4,
      size: const [Key(0, 0.12), Key(1, 0.1)],
      colour: _solidThenGone(0xF0E8FFFF, 0xD0B0E4EC),
      twinkle: 0.6,
      spread: 110,
    ),
    const Emitter(
      burst: 1,
      lifeMin: 0.12,
      lifeMax: 0.12,
      sprite: SpriteShape.star,
      size: [Key(0, 0.22), Key(1, 0.06)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00C0F0FF)],
    ),
  ],
);

/// Plastic breaking: a bumper's or a lamp's bits, tumbling. Pale grey
/// as authored: tint it the part's colour.
final debrisPlastic = _shot(
  'debris_plastic',
  metres: 2.5,
  frames: 14,
  pivotY: 0.62,
  aim: 90,
  seed: 322,
  emitters: [
    Emitter(
      burst: 4,
      lifeMin: 0.5,
      lifeMax: 0.7,
      speedMin: 0.3,
      speedMax: 0.9,
      direction: 90,
      spread: 160,
      drag: 2,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.05), Key(1, 0.2)],
      colour: _ramp(0xB0ACA8, 0x70, thin: 0.4),
      spinMin: 20,
      spinMax: 60,
    ),
    _fling(
      sprite: SpriteShape.dot,
      burst: 34,
      speedMin: 1.5,
      speedMax: 5,
      size: const [Key(0, 0.016)],
      colour: _solidThenGone(0xFF9C9CA4, 0xFF84848C),
    ),
    _fling(
      sprite: SpriteShape.rock,
      burst: 20,
      speedMin: 2,
      speedMax: 4.5,
      size: const [Key(0, 0.06)],
      colour: _solidThenGone(0xFFD4D4DC, 0xFFC0C0C8),
      spin: 700,
    ),
    _fling(
      sprite: SpriteShape.rock,
      burst: 6,
      speedMin: 1.8,
      speedMax: 3.8,
      size: const [Key(0, 0.11)],
      colour: _solidThenGone(0xFFE4E4EC, 0xFFCCCCD4),
      spin: 420,
      spread: 100,
      jitter: 0.3,
    ),
  ],
);

/// Metal tearing: bent bits and slivers of steel, sparks struck off.
final debrisMetal = _shot(
  'debris_metal',
  metres: 2.5,
  frames: 14,
  pivotY: 0.62,
  aim: 90,
  seed: 323,
  emitters: [
    _fling(
      sprite: SpriteShape.rock,
      burst: 11,
      speedMin: 2,
      speedMax: 4.5,
      size: const [Key(0, 0.1)],
      colour: _solidThenGone(0xFF8890A0, 0xFF707888),
      spin: 500,
      spread: 110,
      jitter: 0.4,
    ),
    _fling(
      sprite: SpriteShape.shard,
      burst: 18,
      speedMin: 2.5,
      speedMax: 5.5,
      size: const [Key(0, 0.085), Key(1, 0.07)],
      colour: _solidThenGone(0xFFC8D4E0, 0xFF98A4B4),
      twinkle: 0.5,
    ),
    _fling(
      sprite: SpriteShape.dot,
      burst: 24,
      speedMin: 2,
      speedMax: 6,
      size: const [Key(0, 0.016)],
      colour: _solidThenGone(0xFF484C58, 0xFF383C48),
    ),
    _fling(
      sprite: SpriteShape.streak,
      burst: 34,
      speedMin: 3,
      speedMax: 8,
      size: const [Key(0, 0.1), Key(1, 0.05)],
      colour: _scrapeHot,
      lifeMin: 0.15,
      lifeMax: 0.4,
      drag: 1.6,
    ),
    const Emitter(
      burst: 1,
      lifeMin: 0.1,
      lifeMax: 0.1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.26), Key(1, 0.08)],
      colour: [Key(0, 0xFFFFFFF0), Key(1, 0x00FFD060)],
    ),
  ],
);

/// Wood breaking: raw splinters and chips of it, crumbs, a puff of its
/// dust. (Raw pine inside whatever paint is on it: no tint needed.)
final debrisWood = _shot(
  'debris_wood',
  metres: 2.5,
  frames: 14,
  pivotY: 0.62,
  aim: 90,
  seed: 325,
  emitters: [
    Emitter(
      burst: 6,
      lifeMin: 0.5,
      lifeMax: 0.8,
      speedMin: 0.3,
      speedMax: 1.0,
      direction: 90,
      spread: 170,
      drag: 2,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.06), Key(1, 0.26)],
      colour: _ramp(0xC8AC84, 0x78, thin: 0.4),
      spinMin: 20,
      spinMax: 60,
    ),
    _fling(
      sprite: SpriteShape.dot,
      burst: 36,
      speedMin: 1.5,
      speedMax: 5,
      size: const [Key(0, 0.014)],
      colour: _solidThenGone(0xFFD8B070, 0xFFB08850),
    ),
    // (Splinters, long and thin, tip first.)
    _fling(
      sprite: SpriteShape.shard,
      burst: 26,
      speedMin: 2,
      speedMax: 5,
      size: const [Key(0, 0.1), Key(1, 0.09)],
      colour: _solidThenGone(0xFFF0CC88, 0xFFC89C5C),
    ),
    // (Chips and torn ends, tumbling: pale inside, dark outside.)
    _fling(
      sprite: SpriteShape.rock,
      burst: 12,
      speedMin: 1.8,
      speedMax: 4.2,
      size: const [Key(0, 0.07)],
      colour: _solidThenGone(0xFFC08C50, 0xFF9C6C3C),
      spin: 620,
      jitter: 0.4,
    ),
    _fling(
      sprite: SpriteShape.shard,
      burst: 8,
      speedMin: 1.8,
      speedMax: 3.8,
      size: const [Key(0, 0.17), Key(1, 0.15)],
      colour: _solidThenGone(0xFF9C6838, 0xFF7C5028),
      spread: 110,
      jitter: 0.3,
    ),
  ],
);

/// A burst of sparks where metal strikes or is torn off (one-shot,
/// additive, fine like the rim sparks).
final debrisSparks = VfxEffect(
  name: 'debris_sparks',
  frames: 12,
  fps: 24,
  billboardMetres: 2,
  pivotY: 0.68,
  pixelScale: 1,
  aimDegrees: 90,
  anchor: 'impact',
  seed: 324,
  emitters: [
    const Emitter(
      burst: 1,
      lifeMin: 0.09,
      lifeMax: 0.09,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.07), Key(1, 0.03)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFC050)],
    ),
    const Emitter(
      burst: 2,
      lifeMin: 0.07,
      lifeMax: 0.1,
      sprite: SpriteShape.star,
      size: [Key(0, 0.2), Key(1, 0.08)],
      colour: [Key(0, 0xFFFFFFE0), Key(1, 0x40FFD870)],
    ),
    Emitter(
      burst: 70,
      lifeMin: 0.1,
      lifeMax: 0.34,
      speedMin: 2.5,
      speedMax: 10,
      direction: 90,
      spread: 150,
      gravity: -9.8,
      drag: 2.2,
      sprite: SpriteShape.streak,
      size: const [Key(0, 0.06), Key(1, 0.03)],
      sizeJitter: 0.5,
      stretch: 0.22,
      colour: _scrapeHot,
      twinkle: 0.3,
      twinkleHz: 14,
    ),
    Emitter(
      burst: 36,
      lifeMin: 0.3,
      lifeMax: 0.62,
      speedMin: 1.5,
      speedMax: 5.5,
      direction: 90,
      spread: 130,
      gravity: -9.8,
      drag: 1.4,
      sprite: SpriteShape.dot,
      size: const [Key(0, 0.008)],
      colour: _scrapeEmber,
      twinkle: 0.5,
      twinkleHz: 11,
    ),
  ],
);

/// The bits that fly when a part breaks off: glass, plastic, metal, wood
/// and sparks (one-shots thrown up and out of the pivot, `aimDegrees` 90:
/// turn them to the way the part was struck).
final debrisEffects = [
  debrisGlass,
  debrisPlastic,
  debrisMetal,
  debrisWood,
  debrisSparks,
];

// ---------------------------------------------------------------- wreck

/// A fireball's billow over its life: white hot, yellow, orange, a dirty
/// red, then the black smoke it turns into.
const _fireball = [
  Key(0, 0xFFFFF8D8),
  Key(0.1, 0xFFFFDC50),
  Key(0.24, 0xFFF88018),
  Key(0.4, 0xFFC0340C),
  Key(0.56, 0xF4402C28),
  Key(0.8, 0xD0302C30),
  Key(1, 0x00282428),
];

/// The flash an explosion starts with (one-shot, additive).
final wreckFlash = VfxEffect(
  name: 'wreck_flash',
  frames: 8,
  fps: 24,
  billboardMetres: 5,
  pivotY: 0.6,
  pixelScale: 1,
  anchor: 'wreck',
  seed: 331,
  emitters: [
    // (Its glow in steps, like the fire's light on the ground.)
    for (final (r, a) in const [(2.3, 0x20), (1.8, 0x30), (1.35, 0x48)])
      Emitter(
        burst: 1,
        lifeMin: 0.36,
        lifeMax: 0.36,
        sprite: SpriteShape.dot,
        size: [Key(0, r * 0.5), Key(0.3, r), Key(1, r * 1.1)],
        colour: [
          Key(0, (a << 24) | 0xFFC060),
          Key(0.35, (a << 24) | 0xFF9838),
          Key(1, 0x00FF6010),
        ],
      ),
    const Emitter(
      burst: 1,
      lifeMin: 0.2,
      lifeMax: 0.2,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.5), Key(0.3, 1.1), Key(1, 0.8)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFF0B0), Key(1, 0x00FFB040)],
    ),
    const Emitter(
      burst: 2,
      lifeMin: 0.16,
      lifeMax: 0.22,
      sprite: SpriteShape.star,
      size: [Key(0, 1.2), Key(0.4, 2.3), Key(1, 1.0)],
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0x00FFD070)],
      spinMin: 20,
      spinMax: 40,
    ),
    Emitter(
      burst: 26,
      outward: true,
      shape: EmitterShape.circle,
      radius: 0.2,
      lifeMin: 0.2,
      lifeMax: 0.4,
      speedMin: 6,
      speedMax: 14,
      drag: 5,
      sprite: SpriteShape.streak,
      size: const [Key(0, 0.5), Key(1, 0.15)],
      sizeJitter: 0.5,
      colour: _scrapeHot,
    ),
  ],
);

/// The fireball: fire boiling out, rolling up into a head and going to
/// black smoke as it climbs (one-shot, 1.75 s; pivot at its foot).
final wreckFireball = _shot(
  'wreck_fireball',
  metres: 6.5,
  frames: 28,
  pivotY: 0.84,
  seed: 332,
  emitters: [
    // (Out to every side first.)
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.3,
      flatten: 0.6,
      offsetY: 0.5,
      burst: 18,
      outward: true,
      lifeMin: 1.0,
      lifeMax: 1.5,
      speedMin: 3.5,
      speedMax: 8,
      drag: 3.6,
      gravity: 1.3,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.35), Key(0.25, 0.9), Key(1, 1.25)],
      sizeJitter: 0.3,
      colour: _fireball,
      spinMin: 20,
      spinMax: 70,
    ),
    // (Then the head rolling up out of the middle.)
    Emitter(
      shape: EmitterShape.box,
      width: 0.8,
      offsetY: 0.5,
      rate: 44,
      emitFor: 0.4,
      lifeMin: 1.1,
      lifeMax: 1.7,
      speedMin: 4,
      speedMax: 8.5,
      direction: 90,
      spread: 46,
      drag: 2.2,
      gravity: 0.9,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.3), Key(0.3, 0.8), Key(1, 1.15)],
      sizeJitter: 0.3,
      colour: _fireball,
      spinMin: 20,
      spinMax: 70,
    ),
    // (Its white-yellow heart, for the first moments.)
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.25,
      offsetY: 0.6,
      rate: 60,
      emitFor: 0.3,
      outward: true,
      lifeMin: 0.2,
      lifeMax: 0.36,
      speedMin: 2,
      speedMax: 6,
      drag: 3,
      gravity: 3,
      sprite: SpriteShape.flame,
      size: const [Key(0, 0.4), Key(0.3, 0.65), Key(1, 0.15)],
      sizeJitter: 0.3,
      colour: const [
        Key(0, 0xFFFFFFE0),
        Key(0.5, 0xFFFFE060),
        Key(0.8, 0xFFFFA020),
        Key(1, 0x00F06010),
      ],
    ),
    // (Tongues licking out of the smoke as it turns.)
    Emitter(
      shape: EmitterShape.circle,
      radius: 1.0,
      offsetY: 1.2,
      rate: 40,
      emitFor: 0.75,
      lifeMin: 0.25,
      lifeMax: 0.42,
      speedMin: 1.2,
      speedMax: 3,
      direction: 90,
      spread: 70,
      gravity: 2,
      sprite: SpriteShape.flame,
      size: const [Key(0, 0.22), Key(0.3, 0.4), Key(1, 0.08)],
      sizeJitter: 0.3,
      colour: const [
        Key(0, 0xFFFFB428),
        Key(0.6, 0xFFF06018),
        Key(0.8, 0xFFC0300C),
        Key(1, 0x00801008),
      ],
    ),
  ],
);

/// The shockwave on the ground: a pale ring running out and the dust it
/// lifts (one-shot; lay it flat, the pivot under the blast).
final wreckShockwave = _shot(
  'wreck_shockwave',
  metres: 9,
  frames: 14,
  seed: 333,
  emitters: [
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.5,
      burst: 54,
      outward: true,
      lifeMin: 0.75,
      lifeMax: 1.05,
      speedMin: 9,
      speedMax: 12,
      drag: 3,
      sprite: SpriteShape.billow,
      size: const [Key(0, 0.12), Key(0.3, 0.3), Key(1, 0.48)],
      sizeJitter: 0.3,
      colour: _ramp(0xC0B8A8, 0xA0, thin: 0.4),
      spinMin: 20,
      spinMax: 60,
    ),
    const Emitter(
      burst: 1,
      lifeMin: 0.5,
      lifeMax: 0.5,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.4), Key(0.5, 2.9), Key(1, 4.2)],
      colour: [Key(0, 0xF0FFFFF0), Key(0.5, 0xB0FFF0D0), Key(1, 0x00E0D8C8)],
    ),
    const Emitter(
      burst: 1,
      lifeMin: 0.42,
      lifeMax: 0.42,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.2), Key(0.5, 2.3), Key(1, 3.5)],
      colour: [Key(0, 0xC0FFE8B0), Key(0.5, 0x70FFD090), Key(1, 0x00E0C8A8)],
    ),
  ],
);

/// The dust the blast drives out along the ground, seen from the side
/// (one-shot; upright, the pivot under the blast).
final wreckDust = _shot(
  'wreck_dust',
  metres: 7,
  frames: 22,
  pivotY: 0.9,
  seed: 334,
  emitters: [
    for (final dir in const [4.0, 176.0])
      Emitter(
        shape: EmitterShape.box,
        width: 1.2,
        offsetY: 0.25,
        burst: 12,
        rate: 30,
        emitFor: 0.2,
        lifeMin: 1.0,
        lifeMax: 1.5,
        speedMin: 4.5,
        speedMax: 9,
        direction: dir,
        spread: 12,
        drag: 3.2,
        gravity: 0.15,
        sprite: SpriteShape.billow,
        size: const [Key(0, 0.2), Key(0.3, 0.55), Key(1, 0.85)],
        sizeJitter: 0.3,
        colour: _ramp(0xB4AA98, 0xC8, thin: 0.45),
        spinMin: 20,
        spinMax: 60,
      ),
    // (The grit the blast kicks up first, before the dust has grown.)
    const Emitter(
      shape: EmitterShape.box,
      width: 1.6,
      offsetY: 0.12,
      burst: 26,
      lifeMin: 0.2,
      lifeMax: 0.45,
      speedMin: 3,
      speedMax: 8,
      direction: 90,
      spread: 150,
      drag: 2,
      gravity: -6,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.05), Key(1, 0.03)],
      colour: [Key(0, 0xFFA09684), Key(0.7, 0xFF8C8272), Key(1, 0x008C8272)],
    ),
  ],
);

/// Burning bits flung out of the blast, trailing fire and falling
/// (one-shot; pivot at the blast's foot).
final wreckDebris = _shot(
  'wreck_debris',
  metres: 8,
  frames: 24,
  pivotY: 0.8,
  seed: 335,
  emitters: [
    // (Bits alight: a bright head, a tail of fire going to red.)
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.4,
      offsetY: 0.6,
      burst: 14,
      lifeMin: 1.1,
      lifeMax: 1.6,
      speedMin: 5,
      speedMax: 9.5,
      direction: 90,
      spread: 130,
      gravity: -9.8,
      drag: 0.35,
      sprite: SpriteShape.dot,
      size: const [Key(0, 0.11), Key(1, 0.05)],
      sizeJitter: 0.5,
      colour: const [
        Key(0, 0xFFFFF4B0),
        Key(0.3, 0xFFFFB028),
        Key(0.7, 0xFFE85014),
        Key(1, 0xC0901808),
      ],
      trail: 9,
      trailGap: 0.028,
    ),
    // (Ones trailing smoke.)
    Emitter(
      shape: EmitterShape.circle,
      radius: 0.4,
      offsetY: 0.6,
      burst: 7,
      lifeMin: 1.1,
      lifeMax: 1.6,
      speedMin: 4,
      speedMax: 8,
      direction: 90,
      spread: 120,
      gravity: -9.8,
      drag: 0.35,
      sprite: SpriteShape.dot,
      size: const [Key(0, 0.09), Key(1, 0.12)],
      sizeJitter: 0.4,
      colour: const [
        Key(0, 0xE0282428),
        Key(0.7, 0xA0383438),
        Key(1, 0x40484448),
      ],
      trail: 12,
      trailGap: 0.035,
    ),
    // (And plain torn lumps, tumbling.)
    _fling(
      sprite: SpriteShape.rock,
      burst: 16,
      speedMin: 4,
      speedMax: 9,
      size: const [Key(0, 0.15)],
      colour: _solidThenGone(0xFF3A3432, 0xFF2A2624),
      spin: 600,
      lifeMin: 1.2,
      lifeMax: 1.7,
      drag: 0.3,
      radius: 0.4,
    ),
    _fling(
      sprite: SpriteShape.dot,
      burst: 40,
      speedMin: 3,
      speedMax: 11,
      size: const [Key(0, 0.03)],
      colour: _scrapeEmber,
      lifeMin: 0.5,
      lifeMax: 1.1,
      drag: 0.8,
      twinkle: 0.5,
      radius: 0.4,
    ),
  ],
);

/// The smoke standing over the wreck afterwards: a tall black column
/// rolling up about five metres (looping; pivot at its foot).
final wreckSmokeColumn = _loop(
  'wreck_smoke_column',
  metres: 6.5,
  pivotY: 0.95,
  seed: 336,
  emitters: [
    _column(_black, rise: 1.6, size: 0.4, rate: 14, width: 1.0, life: 1.3),
    _column(
      _black,
      rise: 7,
      size: 0.72,
      rate: 22,
      width: 0.9,
      life: 2,
      spread: 22,
      alpha: 1.02,
    ),
    ..._cinders(0.9, 2.6, 9),
  ],
);

/// An explosion's pieces: flash, fireball, shockwave, dust, burning
/// debris, and the smoke column after.
final wreckEffects = [
  wreckFlash,
  wreckFireball,
  wreckShockwave,
  wreckDust,
  wreckDebris,
  wreckSmokeColumn,
];

/// Every wreck and racing effect, in display order.
final racingEffects = [
  ...carSmokeColumns,
  ...carSmokeStreams,
  ...carSmokePuffs,
  ...tyreSmokes,
  tyreSmokePuff,
  ...scrapeSparks,
  ...scrapeSparkEnds,
  ...boostFlames,
  ...nitroFlames,
  ...boostEnds,
  ...backfirePops,
  backfirePopEnd,
  ...sprays,
  ...sprayEnds,
  ...shallowsSplashes,
  waterWake,
  ...trailEffects,
  ...debrisEffects,
  ...wreckEffects,
  ...washerEffects,
  ...actingEffects,
];
