// Driving effects the racing set (racing.dart, road.dart) lacked, for
// the 'Driving' group: sparks off a wall, speed lines, skid marks to
// lay on the road, a bonk between two cars, confetti, and the tyre
// smoke in colours. Made like the shooting effects (same frame sizes,
// alpha blended in solid colours so they read on a bright road as well
// as at night). As authored the car goes right.
part of 'shooting.dart';

/// Solid [rgb] that fades out over the last part of its life.
List<Key<int>> _solid(int rgb, {double hold = 0.75}) => [
  Key(0, 0xFF000000 | rgb),
  Key(hold, 0xFF000000 | rgb),
  Key(1, rgb),
];

/// Sparks off a car's side grinding along a wall (a loop): from the
/// white-hot point of contact (the pivot) a flat fan thrown back up and
/// down the wall, long streaks that fall, a glowing scratch left behind
/// and bits that bounce. `scrape_sparks_*` is the floor's low sheet.
final wallSparks = VfxEffect(
  name: 'wall_sparks',
  anchor: 'impact',
  frames: 12,
  fps: 24,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotX: 0.82,
  pivotY: 0.5,
  seed: 501,
  aimDegrees: 180,
  emitters: [
    // The scratch glowing along the wall behind the contact.
    for (final (len, c) in const [(0.9, 0xFFD03010), (0.55, 0xFFFF9020)])
      Emitter(
        shape: EmitterShape.box,
        width: 0.02,
        height: 0.01,
        offsetX: -0.02,
        rate: 24,
        lifeMin: 0.05,
        lifeMax: 0.05,
        speedMin: 0.1,
        speedMax: 0.1,
        direction: 0,
        sprite: SpriteShape.streak,
        size: [Key(0, len)],
        colour: [Key(0, c), Key(1, c)],
      ),
    // The fan: up the wall and down it, thrown back.
    for (final (dir, n) in const [(140.0, 46.0), (215.0, 46.0), (180.0, 30.0)])
      Emitter(
        rate: n,
        lifeMin: 0.16,
        lifeMax: 0.32,
        speedMin: 3.5,
        speedMax: 7,
        direction: dir,
        spread: 26,
        gravity: -9,
        drag: 1.5,
        sprite: SpriteShape.streak,
        size: const [Key(0, 0.3), Key(1, 0.12)],
        sizeJitter: 0.4,
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.3, 0xFFFFE860),
          Key(0.7, 0xFFFF8A18),
          Key(1, 0x00C03008),
        ],
      ),
    // Bits that carry on and bounce.
    const Emitter(
      rate: 14,
      lifeMin: 0.3,
      lifeMax: 0.45,
      speedMin: 2.5,
      speedMax: 5,
      direction: 200,
      spread: 50,
      gravity: -12,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.028)],
      colour: [Key(0, 0xFFFFF0A0), Key(0.6, 0xFFFF7A10), Key(1, 0x00A02000)],
    ),
    // The contact itself.
    const Emitter(
      rate: 24,
      lifeMin: 0.05,
      lifeMax: 0.05,
      sprite: SpriteShape.star,
      size: [Key(0, 0.3), Key(1, 0.2)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xFFFFFFFF), Key(1, 0xFFFFF0A0)],
      ownColour: true,
    ),
  ],
);

/// Speed lines round the edge of the screen (a loop): streaks racing
/// out from the middle, white with dark ones between so they show on
/// sky and on tunnel. Stretch it over the whole screen, its pivot on
/// the point the car is heading for; the middle stays clear.
final speedLines = VfxEffect(
  name: 'speed_lines',
  anchor: 'screen',
  frames: 8,
  fps: 24,
  loop: true,
  blend: BlendMode.alpha,
  billboardMetres: 3.2,
  seed: 502,
  emitters: [
    // Bold wedges, then fine lines between them.
    for (final (c, rate, len, sprite) in const [
      (0xFFFFFFFF, 60.0, 0.62, SpriteShape.shard),
      (0xE0182030, 34.0, 0.5, SpriteShape.shard),
      (0xFFFFFFFF, 70.0, 0.5, SpriteShape.streak),
      (0xFF9CE8FF, 40.0, 0.4, SpriteShape.streak),
    ])
      Emitter(
        shape: EmitterShape.ring,
        radius: sprite == SpriteShape.shard ? 1.25 : 1.0,
        outward: true,
        rate: rate,
        lifeMin: 0.1,
        lifeMax: 0.2,
        speedMin: 3,
        speedMax: 6,
        sprite: sprite,
        size: [Key(0, len * 0.5), Key(1, len)],
        sizeJitter: 0.5,
        colour: [Key(0, c & 0x00FFFFFF), Key(0.3, c), Key(1, c)],
      ),
  ],
);

/// Speed lines seen from the side (a loop, a 2 m tile that meets itself
/// on every edge): streaks flying back past the car. Lay it over the
/// scene, or in strips behind the car.
final speedLinesSide = VfxEffect(
  name: 'speed_lines_side',
  anchor: 'screen',
  frames: 8,
  fps: 24,
  loop: true,
  tile: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 1.0,
  seed: 503,
  emitters: [
    _wind(SpriteShape.streak, 20, 12, 0.7, _inOut(0xFFFFFF, 0xFF), jitter: 0.6),
    _wind(SpriteShape.streak, 12, 12, 0.5, _inOut(0x182030, 0xD0), jitter: 0.6),
    _wind(SpriteShape.streak, 10, 9, 0.4, _inOut(0x9CE8FF, 0xFF), jitter: 0.5),
  ],
);

/// One band of a skid mark: streaks of rubber lying along the road in a
/// box [w] x [h] at ([x], [y]).
List<Emitter> _rubberBand(double x, double y, double w, double h, int n) => [
  for (final (c, k, len) in const [
    (0xB0181414, 1.0, 0.3),
    (0xE00C0A0A, 0.6, 0.22),
    (0x70302824, 0.5, 0.36),
  ])
    Emitter(
      shape: EmitterShape.box,
      width: w,
      height: h,
      offsetX: x,
      offsetY: y,
      burst: (n * k).round(),
      lifeMin: 1,
      lifeMax: 1,
      speedMin: 0.001,
      speedMax: 0.001,
      direction: 0,
      sprite: SpriteShape.streak,
      size: [Key(0, len)],
      sizeJitter: 0.4,
      colour: [Key(0, c), Key(1, c)],
    ),
];

/// A skid mark's length of road, seen from above (one still picture, a
/// decal to lay flat on the road): one tyre's black stripe across the
/// middle of a 1 m square, running along x and meeting itself at the
/// left and right edges, so squares laid end to end make a mark of any
/// length. Two of them side by side are one axle's pair; bend the row
/// along the car's path.
final skidMarkStrip = VfxEffect(
  name: 'skid_mark_strip',
  anchor: 'tyreContact',
  frames: 1,
  fps: 1,
  tile: true,
  strip: true,
  blend: BlendMode.alpha,
  billboardMetres: 1.0,
  pivotY: 0.5,
  seed: 504,
  emitters: _rubberBand(0, 0, 1.0, 0.16, 70),
);

/// Where a skid mark begins (a still decal, as `skid_mark_strip`): faint
/// and thin at the left, growing to the full stripe at the right edge,
/// where a strip joins on. Turn it round for the end of the mark.
final skidMark = VfxEffect(
  name: 'skid_mark',
  anchor: 'tyreContact',
  frames: 1,
  fps: 1,
  blend: BlendMode.alpha,
  billboardMetres: 1.0,
  pivotY: 0.5,
  seed: 505,
  emitters: [
    ..._rubberBand(0.36, 0, 0.3, 0.16, 26),
    ..._rubberBand(0.1, 0, 0.3, 0.13, 16),
    ..._rubberBand(-0.12, 0, 0.3, 0.09, 8),
    ..._rubberBand(-0.3, 0, 0.2, 0.05, 3),
  ],
);

/// A bonk between two cars, at the point they touch: the hit squeezes
/// out sideways, so it is a bright bar across the line of the hit with
/// two fans of chips off its ends, a ring knocked flat, and flecks of
/// paint. `aimDegrees` 0 is the line of the hit.
final carBonk = VfxEffect(
  name: 'car_bonk',
  anchor: 'impact',
  frames: 10,
  fps: 20,
  blend: BlendMode.alpha,
  billboardMetres: 1.8,
  seed: 506,
  aimDegrees: 0,
  emitters: [
    // The bar: two blades up and down from the point.
    for (final dir in const [90.0, 270.0])
      ..._lit([
        (
          Emitter(
            burst: 1,
            lifeMin: 0.16,
            lifeMax: 0.16,
            speedMin: 1.2,
            speedMax: 1.2,
            direction: dir,
            sprite: SpriteShape.shard,
            size: const [Key(0, 0.34), Key(0.4, 0.5), Key(1, 0.2)],
            colour: const [
              Key(0, 0xFFFFE23A),
              Key(0.6, 0xFFFF9A1A),
              Key(1, 0x00FF5A10),
            ],
          ),
          1.25,
          0.5,
        ),
      ]),
    // Short white blades along the hit: the first frame is a tall,
    // narrow cross.
    for (final dir in const [0.0, 180.0])
      Emitter(
        burst: 1,
        lifeMin: 0.1,
        lifeMax: 0.1,
        speedMin: 0.5,
        speedMax: 0.5,
        direction: dir,
        sprite: SpriteShape.shard,
        size: const [Key(0, 0.16), Key(1, 0.1)],
        colour: const [Key(0, 0xFFFFFFFF), Key(1, 0x00FFE23A)],
        ownColour: true,
      ),
    // The fans of chips off both ends.
    for (final dir in const [90.0, 270.0])
      Emitter(
        burst: 9,
        lifeMin: 0.2,
        lifeMax: 0.4,
        speedMin: 2.5,
        speedMax: 5,
        direction: dir,
        spread: 34,
        gravity: -6,
        drag: 2,
        sprite: SpriteShape.streak,
        size: const [Key(0, 0.22), Key(1, 0.08)],
        sizeJitter: 0.4,
        colour: const [
          Key(0, 0xFFFFFFFF),
          Key(0.4, 0xFFFFD040),
          Key(1, 0x00E06010),
        ],
      ),
    // Paint knocked off: one car's red, the other's blue.
    for (final (c, dir) in const [(0xE02A2A, 60.0), (0x2A6AE0, 120.0)])
      Emitter(
        burst: 6,
        lifeMin: 0.3,
        lifeMax: 0.5,
        speedMin: 1.5,
        speedMax: 3.5,
        direction: dir,
        spread: 50,
        gravity: -9,
        sprite: SpriteShape.rock,
        size: const [Key(0, 0.05), Key(1, 0.035)],
        sizeJitter: 0.4,
        spinMin: 200,
        spinMax: 600,
        colour: _solid(c),
      ),
    // The ring, knocked flat against the panels.
    const Emitter(
      burst: 1,
      burstAt: 0.05,
      lifeMin: 0.25,
      lifeMax: 0.25,
      sprite: SpriteShape.ring,
      size: [Key(0, 0.2), Key(1, 0.8)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xC0FFE890), Key(1, 0x00FFC040)],
    ),
  ],
);

const _confetti = [0xFF3A5A, 0x2AB8FF, 0xFFD52A, 0x3AD86A, 0xB86AFF, 0xFFFFFF];

/// Confetti shot up from a cannon at the pivot: a fan of paper in six
/// colours that slows, turns over and flutters down, with ribbons.
final confettiBurst = VfxEffect(
  name: 'confetti_burst',
  anchor: 'feet',
  frames: 22,
  fps: 16,
  blend: BlendMode.alpha,
  billboardMetres: 3.6,
  pivotY: 0.72,
  seed: 507,
  emitters: [
    for (final (i, c) in _confetti.indexed)
      Emitter(
        shape: EmitterShape.box,
        width: 0.3,
        height: 0.5,
        offsetY: 0.3,
        burst: 9,
        lifeMin: 1.0,
        lifeMax: 1.3,
        speedMin: 6,
        speedMax: 13,
        direction: 90,
        spread: 34,
        gravity: -3.2,
        drag: 5,
        curl: 0.1,
        curlHz: 1.5 + i * 0.2,
        sprite: SpriteShape.dot,
        stretch: i.isEven ? 0 : 0.012,
        size: [Key(0, i.isEven ? 0.1 : 0.075)],
        sizeJitter: 0.25,
        twinkle: 0.5,
        twinkleHz: 4 + i * 0.5,
        colour: _solid(c, hold: 0.9),
      ),
    // Ribbons: a dot drawing its own wake.
    for (final c in const [0xFF3A5A, 0xFFD52A, 0x2AB8FF])
      Emitter(
        burst: 3,
        lifeMin: 1.0,
        lifeMax: 1.4,
        speedMin: 8,
        speedMax: 14,
        direction: 90,
        spread: 30,
        gravity: -3.2,
        drag: 4.6,
        curl: 0.16,
        curlHz: 2.4,
        sprite: SpriteShape.dot,
        size: const [Key(0, 0.05)],
        trail: 8,
        trailGap: 0.03,
        colour: _solid(c, hold: 0.85),
      ),
  ],
);

/// Confetti coming down over the finish (a loop, a 2 m tile like
/// `snow`: lay tiles side by side and stack them).
final confettiFall = VfxEffect(
  name: 'confetti_fall',
  anchor: 'feet',
  frames: 24,
  fps: 12,
  loop: true,
  tile: true,
  blend: BlendMode.alpha,
  billboardMetres: 2.0,
  pivotY: 1.0,
  seed: 508,
  emitters: [
    for (final (i, c) in _confetti.indexed)
      Emitter(
        shape: EmitterShape.box,
        width: 2.0,
        height: 2.0,
        offsetY: 1.0,
        rate: 3,
        lifeMin: 2.0,
        lifeMax: 2.0,
        speedMin: 1.0,
        speedMax: 1.0,
        direction: 270,
        curl: 0.12,
        curlHz: 1.0,
        sprite: SpriteShape.dot,
        stretch: i.isEven ? 0 : 0.03,
        size: [Key(0, i.isEven ? 0.1 : 0.075)],
        sizeJitter: 0.25,
        twinkle: 0.5,
        twinkleHz: 2.0,
        colour: [Key(0, 0xFF000000 | c), Key(1, 0xFF000000 | c)],
      ),
  ],
);

/// The colours the tyre smoke comes in besides white (`<name>_<colour>`).
const tyreSmokeTints = {
  'red': 0xFFFF4040,
  'blue': 0xFF4090FF,
  'yellow': 0xFFFFD830,
  'green': 0xFF50E060,
  'pink': 0xFFFF70C8,
  'purple': 0xFFA860FF,
};

/// Every driving effect made here, in display order.
final drivingEffects = [
  wallSparks,
  speedLines,
  speedLinesSide,
  skidMark,
  skidMarkStrip,
  carBonk,
  confettiBurst,
  confettiFall,
];

/// The racing set's tyre smoke in each of [tyreSmokeTints]
/// (`tyre_smoke_medium_red`...), with the effect it is a colour of.
List<(VfxEffect, VfxEffect)> tyreSmokeColours() => [
  for (final fx in [...tyreSmokes, tyreSmokePuff])
    for (final e in tyreSmokeTints.entries)
      (fx.withTint(e.value, suffix: e.key), fx),
];
