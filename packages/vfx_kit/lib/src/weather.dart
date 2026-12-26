// More weather a scene can loop (the 'Weather' group): heavy rain, a
// blizzard and falling ash as 2 m tiles that cover any area, and a bank
// of fog drifting along the ground. (Light rain, its splashes on the
// ground, snow and a sandstorm are in the library already: `rain`,
// `rain_splashes`, `snow`, `sandstorm`.)
part of 'shooting.dart';

/// One layer of weather over a whole 2 m tile, moving [vx], [vy] metres a
/// second (whole tiles a loop, or it is rounded to them).
Emitter _fall(
  SpriteShape sprite,
  double rate,
  double vx,
  double vy,
  double size,
  List<Key<int>> colour, {
  double jitter = 0.4,
  double curl = 0,
  double curlHz = 0,
  double spin = 0,
  double twinkle = 0,
  double twinkleHz = 0,
  bool own = false,
  double stretch = 0,
}) => Emitter(
  stretch: stretch,
  shape: EmitterShape.box,
  width: 2.0,
  height: 2.0,
  offsetY: 1.0,
  rate: rate,
  direction: math.atan2(vy, vx) * 180 / math.pi,
  speedMin: math.sqrt(vx * vx + vy * vy),
  speedMax: math.sqrt(vx * vx + vy * vy),
  curl: curl,
  curlHz: curlHz,
  sprite: sprite,
  size: [Key(0, size)],
  sizeJitter: jitter,
  spinMin: spin * 0.5,
  spinMax: spin,
  twinkle: twinkle,
  twinkleHz: twinkleHz,
  colour: colour,
  ownColour: own,
);

VfxEffect _weather(
  String name,
  int seed,
  int frames,
  double fps,
  List<Emitter> emitters, {
  bool strip = false,
}) => VfxEffect(
  name: name,
  frames: frames,
  fps: fps,
  loop: true,
  tile: true,
  strip: strip,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.0,
  pivotY: 1.0,
  anchor: 'feet',
  seed: seed,
  emitters: emitters,
);

/// Heavy rain: long thick drops driving down at a slant in dense rows,
/// darker ones behind. Same tile and loop length as `rain`, so
/// `rain_splashes` goes under it in step.
final rainHeavy = _weather('rain_heavy', 861, 16, 24, [
  _fall(SpriteShape.streak, 45, -3, -12, 0.5, const [Key(0, 0xD0405A80)]),
  _fall(SpriteShape.streak, 40, -3, -15, 0.7, const [Key(0, 0xE86C94CC)]),
  _fall(SpriteShape.streak, 36, -3, -18, 0.95, const [Key(0, 0xFFE4F2FF)]),
]);

/// A blizzard: snow driven nearly level to the left, fat flakes tumbling
/// in the gusts, long blue-grey wind lines, banks of drift between them.
final blizzard = _weather('blizzard', 862, 16, 16, [
  _fall(
    SpriteShape.puff,
    8,
    -8,
    -2,
    0.15,
    _inOut(0xDCE8F8, 0xD0),
    stretch: 0.42,
  ),
  _fall(SpriteShape.streak, 22, -10, -2, 0.55, _inOut(0x5C7498, 0xD8)),
  _fall(SpriteShape.streak, 26, -12, -4, 0.5, _inOut(0xFFFFFF, 0xF0)),
  _fall(
    SpriteShape.dot,
    30,
    -8,
    -2,
    0.03,
    const [Key(0, 0xFF7890B4)],
    curl: 0.12,
    curlHz: 1,
  ),
  _fall(
    SpriteShape.dot,
    34,
    -8,
    -4,
    0.065,
    const [Key(0, 0xFFFFFFFF)],
    curl: 0.16,
    curlHz: 2,
  ),
]);

/// Ash coming down after a fire: dark and pale flakes turning over as
/// they sway, slower than snow, and a few embers still glowing on and
/// off.
final ashFall = _weather('ash_fall', 863, 36, 12, [
  for (final (c, rate, v, size) in const [
    (0x3A3638, 5.0, -0.667, 0.1),
    (0x6E6868, 4.0, -0.667, 0.085),
    (0xCFC8C2, 4.0, -1.333, 0.075),
  ])
    _fall(
      SpriteShape.rock,
      rate,
      -0.667,
      v,
      size,
      [Key(0, 0xFF000000 | c)],
      curl: 0.2,
      curlHz: 0.34,
      spin: 240,
    ),
  _fall(SpriteShape.dot, 9, -0.667, -0.667, 0.02, const [Key(0, 0xFF585254)]),
  _fall(
    SpriteShape.dot,
    3,
    -0.667,
    -0.667,
    0.045,
    const [Key(0, 0xFFFF7A20)],
    curl: 0.25,
    curlHz: 0.34,
    twinkle: 0.9,
    twinkleHz: 0.67,
    own: true,
  ),
]);

/// Fog lying on the ground and drifting left: long flat banks sliding
/// past each other, near ones faster, each pale on top and grey-blue
/// beneath. A 2 m strip, the fog in its bottom 1 m; lay it side by side
/// along the ground like `dust_blowing`.
final fogDrift = _weather('fog_drift', 864, 48, 8, strip: true, [
  for (final (x, y, len, tall, tiles) in const [
    (-0.5, 0.95, 0.8, 0.1, 1),
    (0.45, 0.76, 1.0, 0.13, 2),
    (-0.65, 0.56, 1.0, 0.14, 1),
    (0.3, 0.36, 1.2, 0.17, 1),
    (-0.4, 0.2, 1.1, 0.17, 2),
    (0.6, 0.05, 1.3, 0.2, 1),
  ])
    for (final (rgb, alpha, dy, k) in const [
      (0x5C6A80, 0xB0, -0.045, 1.3),
      (0xF4F8FC, 0xF0, 0.03, 1.1),
    ])
      Emitter(
        burst: 1,
        offsetX: x,
        offsetY: y + dy,
        lifeMin: 6,
        lifeMax: 6,
        speedMin: tiles / 3,
        speedMax: tiles / 3,
        direction: 180,
        sprite: SpriteShape.puff,
        // The bank breathes: thicker and thinner once a loop.
        size: [
          Key(0, tall * k / 2),
          Key(0.5, tall * k * 0.62),
          Key(1, tall * k / 2),
        ],
        stretch: (len / tall - 1) / (tiles / 3),
        colour: [Key(0, (alpha << 24) | rgb)],
      ),
]);

/// The weather made here, in display order.
final weatherEffects = [rainHeavy, blizzard, ashFall, fogDrift];
