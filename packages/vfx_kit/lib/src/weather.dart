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
  // As drawn when not coloured; else each layer keeps its brightness and
  // takes the new colour whole (gold rain's far drops are not olive).
  homeTint: own ? null : 0xFFFFFFFF,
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
    SpriteShape.puff,
    30,
    -8,
    -4,
    0.12,
    const [Key(0, 0xFFFFFFFF)],
    stretch: 0.05,
    curl: 0.16,
    curlHz: 2,
  ),
]);

/// Ash coming down after a fire: dark and pale flakes turning over as
/// they sway, slower than snow, and a few embers still glowing on and
/// off.
final ashFall = _weather('ash_fall', 863, 36, 12, [
  for (final (c, back, rate, v, size) in const [
    (0x3A3638, 0xC4BCB8, 5.0, -0.667, 0.1),
    (0x5A5454, 0xD8D0CA, 4.0, -0.667, 0.085),
    (0xCFC8C2, 0x4A4446, 4.0, -1.333, 0.075),
  ])
    _fall(
      SpriteShape.rock,
      rate,
      -0.667,
      v,
      size,
      // Turning over as it falls, it shows its pale side and its dark one.
      [
        for (final (i, side) in [c, c, back, back, c, c, back, back, c].indexed)
          Key(i / 8 + (i.isOdd ? 0.05 : 0), 0xFF000000 | side),
      ],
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

/// Fog lying on the ground and drifting left at three depths: a thin far
/// haze high up, broken banks in the middle, big torn ones close by that
/// slide past faster. Each bank is a heap of lumps of every size, tall at
/// one end and trailing off at the other, with clear air between banks.
/// A 2 m strip, the fog in its bottom 1.2 m; lay it side by side along
/// the ground like `dust_blowing`.
final fogDrift = _weather('fog_drift', 864, 48, 8, strip: true, [
  for (final (banks, tiles, light, shade, alpha) in const [
    // (x, foot, length, height) of each bank, far to near.
    (
      [
        (-0.62, 0.74, 0.62, 0.15),
        (0.3, 0.84, 0.44, 0.1),
        (0.72, 0.68, 0.36, 0.13),
      ],
      1,
      0xB4C2D4,
      0x7E8EA6,
      0x90,
    ),
    (
      [(-0.35, 0.36, 0.95, 0.3), (0.62, 0.44, 0.5, 0.19)],
      1,
      0xD6DFEA,
      0x74849E,
      0xB0,
    ),
    (
      [(0.1, 0.0, 1.15, 0.36), (-0.8, 0.06, 0.55, 0.24)],
      2,
      0xF6F9FD,
      0x66768F,
      0xD0,
    ),
  ])
    for (final (bi, (x, foot, len, tall)) in banks.indexed)
      ..._fogBank(x, foot, len, tall, tiles, light, shade, alpha, bi + tiles),
]);

/// One bank of [fogDrift]: its lumps lie along [len] metres from its thick
/// end (the left one, or the right with an odd [seed]) to a thin tail,
/// a dark foot under pale tops.
List<Emitter> _fogBank(
  double x,
  double foot,
  double len,
  double tall,
  int tiles,
  int light,
  int shade,
  int alpha,
  int seed,
) {
  final rnd = math.Random(seed * 131 + (len * 100).round());
  final n = (len / 0.13).round();
  final out = <Emitter>[];
  for (final top in const [false, true]) {
    for (var i = 0; i < n; i++) {
      final f = i / (n - 1);
      // Thick a little way in, thin at the far end, with a notch or two.
      final swell =
          math.sin(math.pi * math.pow(f, 0.6)) *
          (0.55 + 0.45 * rnd.nextDouble());
      final r = tall * (0.2 + 0.36 * swell);
      final along = (seed.isOdd ? 1 - f : f) - 0.5;
      out.add(
        Emitter(
          burst: 1,
          offsetX: x + along * len + (rnd.nextDouble() - 0.5) * 0.05,
          offsetY: foot + (top ? tall * (0.3 + 0.34 * swell) : r * 0.75),
          lifeMin: 6,
          lifeMax: 6,
          speedMin: tiles / 3,
          speedMax: tiles / 3,
          direction: 180,
          sprite: SpriteShape.puff,
          homeTint: 0xFFFFFFFF,
          stretch: (0.5 + 0.8 * rnd.nextDouble()) * 3 / tiles,
          // Each lump swells and sinks in its own time, once a loop.
          size: [
            Key(0, r),
            Key(0.25 + 0.5 * rnd.nextDouble(), r * (top ? 1.3 : 1.15)),
            Key(1, r),
          ],
          colour: [Key(0, (alpha << 24) | (top ? light : shade))],
        ),
      );
    }
  }
  return out;
}

/// The weather made here, in display order.
final weatherEffects = [rainHeavy, blizzard, ashFall, fogDrift];
