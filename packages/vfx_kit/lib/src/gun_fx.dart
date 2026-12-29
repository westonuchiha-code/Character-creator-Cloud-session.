// What a gun in the hand needs besides the shooting set, whose flashes
// already have their casing and their smoke drawn in: flashes that are
// only the flash, six torn shapes so that no two shots running look the
// same, one seen from behind the gun and a bigger one for a shotgun; and,
// apart, the smoke that hangs at the muzzle, the thread of smoke off a
// hot barrel, a smoke ring, a silencer's mist and the flash's light on
// the ground. A game lays a flash, a smoke and the casing's own model
// (item_kit) together.
part of 'shooting.dart';

/// One lump of a torn flash: how far forward and up of the muzzle, and
/// how big, in metres.
typedef _Lump = (double x, double y, double r);

const _gunGold = 0xFFFFA030;

const _tornRim = [
  Key(0, 0xFFFF9420),
  Key(0.45, 0xFFFF7A18),
  Key(0.8, 0xE0F04A10),
  Key(1, 0x00B02808),
];
const _tornBody = [
  Key(0, 0xFFFFE070),
  Key(0.4, 0xFFFFC040),
  Key(0.75, 0xD0FF8A20),
  Key(1, 0x00FF5010),
];
const _tornHeart = [
  Key(0, 0xFFFFFFFF),
  Key(0.45, 0xFFFFF6C8),
  Key(0.8, 0xC0FFD060),
  Key(1, 0x00FF9020),
];

/// A flash torn out of [lumps], [s] times as big: an orange rim, a gold
/// body and a white heart, whole for two frames; then the lumps go out one
/// by one, the ones furthest from the muzzle last, so it breaks up.
List<Emitter> _torn(List<_Lump> lumps, {double s = 1}) {
  final far = [for (final (x, y, _) in lumps) math.sqrt(x * x + y * y)];
  final most = far.reduce(math.max);
  Emitter lump(int i, double k, List<Key<int>> colour, double life) {
    final (x, y, r) = lumps[i];
    return Emitter(
      // (A lump's own ragged outline comes from the draws after its place:
      // three kinds of place, so neighbours are not ragged alike.)
      shape: EmitterShape.values[i % 3],
      radius: 0.012 * s,
      burst: 1,
      lifeMin: life,
      lifeMax: life,
      offsetX: x * s,
      offsetY: y * s,
      speedMin: far[i] * s * 2.6,
      speedMax: far[i] * s * 2.6,
      direction: math.atan2(y, x) * 180 / math.pi,
      sprite: SpriteShape.puff,
      size: [
        Key(0, r * s * k),
        Key(0.4, r * s * k * 1.08),
        Key(1, r * s * k * 0.4),
      ],
      colour: colour,
      homeTint: _gunGold,
    );
  }

  double life(int i) =>
      0.088 + 0.049 * far[i] / most + 0.022 * ((i * 7) % 5) / 4;
  return [
    for (var i = 0; i < lumps.length; i++) lump(i, 1.45, _tornRim, life(i)),
    for (var i = 0; i < lumps.length; i++)
      lump(i, 1.1, _tornBody, life(i) * 0.9),
    for (var i = 0; i < lumps.length; i++)
      if (far[i] < most * 0.8) lump(i, 0.8, _tornHeart, life(i) * 0.7),
  ];
}

/// The few sparks that fly on ahead of a flash.
Emitter _flashSparks(int n, {double s = 1, double spread = 40}) => Emitter(
  burst: n,
  burstAt: 0.02,
  offsetX: 0.08 * s,
  lifeMin: 0.09,
  lifeMax: 0.13,
  speedMin: 3 * s,
  speedMax: 5.5 * s,
  direction: 0,
  spread: spread,
  drag: 7,
  sprite: SpriteShape.streak,
  size: [Key(0, 0.09 * s), Key(1, 0.03 * s)],
  colour: _spark,
  homeTint: _gunGold,
);

VfxEffect _gunFlash(
  String name,
  int seed,
  List<_Lump> lumps, {
  double s = 1,
  double metres = 1.2,
  double pivotX = 0.3,
  int sparks = 3,
  List<Emitter> under = const [],
}) => VfxEffect(
  name: name,
  frames: 5,
  fps: 30,
  blend: BlendMode.alpha,
  dither: true,
  pixelScale: 1,
  billboardMetres: metres,
  pivotX: pivotX,
  seed: seed,
  tint: _gunGold,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    ...under,
    if (sparks > 0) _flashSparks(sparks, s: s),
    ..._torn(lumps, s: s),
  ],
);

/// A round ball just off the muzzle.
final gunFlashBall = _gunFlash('gun_flash_ball', 901, const [
  (0.05, 0.0, 0.07),
  (0.13, 0.045, 0.075),
  (0.12, -0.06, 0.07),
  (0.2, -0.01, 0.08),
  (0.17, 0.1, 0.045),
  (0.25, 0.06, 0.04),
  (0.21, -0.1, 0.045),
]);

/// One long tongue straight ahead.
final gunFlashTongue = _gunFlash('gun_flash_tongue', 902, const [
  (0.04, 0.0, 0.06),
  (0.1, 0.02, 0.07),
  (0.17, -0.015, 0.065),
  (0.24, 0.012, 0.055),
  (0.31, -0.005, 0.045),
  (0.38, 0.008, 0.035),
  (0.45, 0.0, 0.026),
  (0.1, -0.06, 0.035),
  (0.13, 0.075, 0.032),
]);

/// A tongue ahead and a jet out of each side.
final gunFlashJets = _gunFlash('gun_flash_jets', 903, const [
  (0.03, 0.0, 0.055),
  (0.05, 0.08, 0.055),
  (0.03, 0.15, 0.045),
  (0.01, 0.21, 0.03),
  (0.05, -0.075, 0.05),
  (0.035, -0.14, 0.045),
  (0.02, -0.195, 0.028),
  (0.12, 0.0, 0.055),
  (0.2, 0.01, 0.042),
  (0.28, -0.005, 0.03),
  (0.35, 0.004, 0.026),
  (0.4, -0.008, 0.022),
]);

/// Split in two, one lump up and one down, open in the middle.
final gunFlashSplit = _gunFlash('gun_flash_split', 904, const [
  (0.035, 0.0, 0.05),
  (0.1, 0.075, 0.06),
  (0.18, 0.125, 0.055),
  (0.25, 0.155, 0.035),
  (0.1, -0.06, 0.055),
  (0.17, -0.115, 0.06),
  (0.25, -0.15, 0.045),
  (0.31, -0.165, 0.028),
]);

/// A tongue that hangs, with one jet under it.
final gunFlashHook = _gunFlash('gun_flash_hook', 905, const [
  (0.04, 0.0, 0.065),
  (0.05, -0.08, 0.055),
  (0.04, -0.15, 0.042),
  (0.035, -0.205, 0.026),
  (0.12, 0.015, 0.065),
  (0.2, 0.03, 0.05),
  (0.27, 0.025, 0.04),
  (0.34, 0.04, 0.026),
  (0.09, 0.08, 0.03),
]);

/// A ragged star, points all round.
final gunFlashStar = _gunFlash('gun_flash_star', 906, const [
  (0.09, 0.0, 0.08),
  (0.09, 0.11, 0.045),
  (0.085, 0.18, 0.028),
  (0.1, -0.1, 0.045),
  (0.11, -0.17, 0.026),
  (0.19, 0.055, 0.042),
  (0.26, 0.095, 0.026),
  (0.2, -0.035, 0.045),
  (0.28, -0.06, 0.028),
  (0.02, 0.07, 0.03),
  (0.015, -0.07, 0.03),
], sparks: 5);

/// The six side-on flashes a gun picks from, a different one each shot.
final gunFlashShapes = [
  gunFlashBall,
  gunFlashTongue,
  gunFlashJets,
  gunFlashSplit,
  gunFlashHook,
  gunFlashStar,
];

/// A shotgun's: twice as wide, torn, a fan of sparks after it.
final gunFlashWide = _gunFlash(
  'gun_flash_wide',
  907,
  const [
    (0.05, 0.0, 0.075),
    (0.13, 0.05, 0.085),
    (0.13, -0.055, 0.08),
    (0.22, 0.0, 0.09),
    (0.22, 0.115, 0.06),
    (0.23, -0.12, 0.062),
    (0.32, 0.05, 0.065),
    (0.33, -0.05, 0.06),
    (0.31, 0.15, 0.036),
    (0.33, -0.17, 0.034),
    (0.42, 0.09, 0.036),
    (0.43, -0.01, 0.045),
    (0.42, -0.1, 0.032),
  ],
  s: 1.5,
  metres: 1.8,
  pivotX: 0.24,
  sparks: 12,
);

/// Seen from behind the gun, the way the shooter sees it: petals round
/// the muzzle, open in the middle where the gun is. It does not point
/// anywhere: the billboard faces the eye, and a game turns it any way it
/// likes about the muzzle, a new way each shot.
final gunFlashBehind = VfxEffect(
  name: 'gun_flash_behind',
  frames: 5,
  fps: 30,
  blend: BlendMode.alpha,
  dither: true,
  pixelScale: 1,
  billboardMetres: 1.2,
  seed: 908,
  tint: _gunGold,
  anchor: 'hand',
  emitters: _torn(const [
    (0.0, 0.0, 0.085),
    (0.09, 0.05, 0.06),
    (0.17, 0.085, 0.045),
    (0.235, 0.115, 0.026),
    (-0.085, 0.065, 0.058),
    (-0.15, 0.12, 0.04),
    (-0.2, 0.16, 0.022),
    (-0.01, -0.1, 0.06),
    (-0.02, -0.18, 0.042),
    (-0.025, -0.245, 0.024),
    (0.1, -0.065, 0.04),
    (0.15, -0.1, 0.022),
    (0.02, 0.11, 0.04),
    (-0.11, -0.04, 0.034),
  ]),
);

const _hangingSmoke = [
  Key(0, 0xE0F4E8D0),
  Key(0.15, 0xD0DCD6D0),
  Key(0.6, 0x98B4B2B6),
  Key(1, 0x0090909A),
];

/// The smoke of one shot: a puff blown forward that slows, hangs and
/// climbs. [gunFlashShapes] play over its first frames.
const gunSmokePuff = VfxEffect(
  name: 'gun_smoke_puff',
  frames: 15,
  fps: 15,
  blend: BlendMode.alpha,
  dither: true,
  ditherLevels: 6,
  billboardMetres: 1.4,
  pivotX: 0.26,
  pivotY: 0.66,
  seed: 910,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    Emitter(
      burst: 12,
      offsetX: 0.06,
      lifeMin: 0.6,
      lifeMax: 0.97,
      speedMin: 0.3,
      speedMax: 2.6,
      direction: 6,
      spread: 34,
      gravity: 0.7,
      drag: 4.5,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.06), Key(0.3, 0.15), Key(1, 0.24)],
      sizeJitter: 0.35,
      colour: _hangingSmoke,
      spinMin: 15,
      spinMax: 45,
    ),
  ],
);

/// The thread of smoke that climbs off a hot barrel after the last shot,
/// curling (looping: for as long as the barrel is hot).
const gunSmokeThread = VfxEffect(
  name: 'gun_smoke_thread',
  frames: 24,
  fps: 12,
  loop: true,
  blend: BlendMode.alpha,
  dither: true,
  ditherLevels: 6,
  pixelScale: 1,
  billboardMetres: 1,
  pivotX: 0.42,
  pivotY: 0.94,
  seed: 911,
  anchor: 'hand',
  emitters: [
    Emitter(
      rate: 60,
      lifeMin: 1.5,
      lifeMax: 1.7,
      speedMin: 0.42,
      speedMax: 0.46,
      direction: 84,
      spread: 4,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.016), Key(0.5, 0.036), Key(1, 0.07)],
      sizeJitter: 0.2,
      colour: [Key(0, 0xD0ECE8E4), Key(0.45, 0x9084828A), Key(1, 0x00686872)],
      orbit: 0.03,
      orbitHz: 1,
      curl: 0.012,
      curlHz: 0.5,
    ),
  ],
);

/// A ring of smoke blown out of the muzzle, opening as it goes: now and
/// then, after a big shot.
const gunSmokeRing = VfxEffect(
  name: 'gun_smoke_ring',
  frames: 13,
  endingFrames: 1,
  fps: 15,
  blend: BlendMode.alpha,
  dither: true,
  ditherLevels: 6,
  pixelScale: 1,
  billboardMetres: 1.4,
  pivotX: 0.2,
  seed: 912,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    Emitter(
      burst: 1,
      lifeMin: 0.87,
      lifeMax: 0.87,
      speedMin: 1.9,
      speedMax: 1.9,
      direction: 0,
      drag: 2.2,
      sprite: SpriteShape.torus,
      size: [Key(0, 0.04), Key(0.4, 0.16), Key(1, 0.25)],
      colour: [Key(0, 0xF0F0ECE4), Key(0.5, 0xC08C8A92), Key(1, 0x00686872)],
      spinMin: 30,
      spinMax: 30,
    ),
  ],
);

/// A silencer's: no flash, a thin mist and one ember.
const gunMist = VfxEffect(
  name: 'gun_mist',
  frames: 7,
  endingFrames: 1,
  fps: 20,
  blend: BlendMode.alpha,
  dither: true,
  ditherLevels: 6,
  billboardMetres: 1.2,
  pivotX: 0.3,
  pivotY: 0.55,
  seed: 913,
  aimDegrees: 0,
  anchor: 'hand',
  emitters: [
    Emitter(
      burst: 6,
      offsetX: 0.03,
      lifeMin: 0.26,
      lifeMax: 0.37,
      speedMin: 0.6,
      speedMax: 2.6,
      direction: 3,
      spread: 22,
      gravity: 0.5,
      drag: 6,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.05), Key(1, 0.15)],
      sizeJitter: 0.3,
      colour: [Key(0, 0xA0E8E8EC), Key(0.5, 0x8080808A), Key(1, 0x00686872)],
    ),
    Emitter(
      burst: 1,
      lifeMin: 0.07,
      lifeMax: 0.07,
      offsetX: 0.02,
      sprite: SpriteShape.puff,
      size: [Key(0, 0.045)],
      colour: [Key(0, 0xFFFFE8B0), Key(1, 0xC0FF9030)],
    ),
  ],
);

/// The flash's light on the ground under the gun, laid flat: it comes up
/// with the flash and is gone a frame after it.
const gunGroundLight = VfxEffect(
  name: 'gun_ground_light',
  frames: 5,
  endingFrames: 1,
  fps: 30,
  ditherLevels: 8,
  billboardMetres: 3,
  seed: 914,
  tint: _gunGold,
  anchor: 'feet',
  flat: true,
  emitters: [
    Emitter(
      shape: EmitterShape.ring,
      radius: 0.1,
      burst: 9,
      lifeMin: 0.175,
      lifeMax: 0.175,
      sprite: SpriteShape.puff,
      size: [Key(0, 1.05), Key(1, 1.15)],
      colour: [
        Key(0, 0x16FFA848),
        Key(0.3, 0x13FF9838),
        Key(0.6, 0x0BF07028),
        Key(1, 0x00B03010),
      ],
      homeTint: _gunGold,
    ),
  ],
);

/// The Guns effects that can be recoloured with [shootingTints].
final gunTintable = {
  for (final fx in [
    ...gunFlashShapes,
    gunFlashWide,
    gunFlashBehind,
    gunGroundLight,
    for (final r in gunRounds.values) ...r,
  ])
    fx.name,
};

/// Everything of the Guns group, in the order it is shown.
final gunEffects = [
  ...gunFlashShapes,
  gunFlashWide,
  gunFlashBehind,
  gunSmokePuff,
  gunSmokeThread,
  gunSmokeRing,
  gunMist,
  gunGroundLight,
  for (final r in gunRounds.values) ...r,
];
