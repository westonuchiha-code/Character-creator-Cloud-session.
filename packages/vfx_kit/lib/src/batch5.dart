// Batch 5: combo vape spells (two elements in one smoke), smoke-ring tricks
// as spells, combat extras and small world/UI effects. Casts are jets from
// the cast point (reach 2.5 m); impacts and the rest are anchored in
// anchors.dart.
import 'effect.dart';
import 'reach.dart';

/// A smoke stream of one colour, aimed right (casts).
Emitter _stream(List<Key<int>> colour, {double rate = 40, double emitFor = 0.55, double spread = 10, double size = 0.2, double drag = 1.9, double hi = 3.6}) => Emitter(
      rate: rate,
      emitFor: emitFor,
      lifeMin: 0.6,
      lifeMax: 0.85,
      speedMin: hi - 0.8,
      speedMax: hi,
      direction: 0,
      spread: spread,
      drag: drag,
      sprite: SpriteShape.billow,
      stretch: 0.25,
      size: [Key(0, size * 0.4), Key(0.3, size), Key(1, size * 1.5)],
      sizeJitter: 0.25,
      colour: colour,
      spinMin: 15,
      spinMax: 45,
    );

/// Fast small bits riding the stream (aimed right).
Emitter _bits(SpriteShape sprite, List<Key<int>> colour, {double rate = 24, double size = 0.07, double hi = 4.6, double spread = 14, double h = 0.3, double twinkle = 0, int trail = 0, double curl = 0}) => Emitter(
      shape: EmitterShape.box,
      width: 0.05,
      height: h,
      rate: rate,
      emitFor: 0.5,
      lifeMin: 0.45,
      lifeMax: 0.65,
      speedMin: hi - 1.2,
      speedMax: hi,
      direction: 0,
      spread: spread,
      drag: 1.6,
      sprite: sprite,
      size: [Key(0, size), Key(1, size * 0.5)],
      colour: colour,
      twinkle: twinkle,
      twinkleHz: 7,
      trail: trail,
      trailGap: 0.02,
      curl: curl,
      curlHz: 1.2,
      spinMin: 40,
      spinMax: 120,
    );

VfxEffect _cast(String name, int seed, List<Emitter> emitters, {int frames = 16, double life = 0.8}) => jet(
      VfxEffect(
        name: name,
        frames: frames,
        fps: 16,
        blend: BlendMode.alpha,
        dither: true,
        billboardMetres: 2.4,
        pivotX: 0.08,
        pivotY: 0.55,
        seed: seed,
        aimDegrees: 0,
        emitters: emitters,
      ),
      life: life,
    );

/// A rising body of smoke at an impact: [cols] billows plus [extra].
VfxEffect _impact(String name, int seed, List<Key<int>> cols, List<Emitter> extra, {int frames = 18, double board = 1.9, double pivotY = 0.7, double radius = 0.25, double rise = 0.5}) => VfxEffect(
      name: name,
      frames: frames,
      fps: 16,
      blend: BlendMode.alpha,
      dither: true,
      billboardMetres: board,
      pivotY: pivotY,
      seed: seed,
      emitters: [
        Emitter(
          shape: EmitterShape.circle,
          radius: radius,
          rate: 34,
          emitFor: 0.55,
          lifeMin: 0.7,
          lifeMax: 1.0,
          speedMin: rise * 0.5,
          speedMax: rise,
          direction: 90,
          spread: 70,
          drag: 0.8,
          gravity: 0.3,
          sprite: SpriteShape.billow,
          size: [Key(0, 0.12), Key(0.4, 0.26), Key(1, 0.34)],
          sizeJitter: 0.3,
          colour: cols,
          spinMin: 10,
          spinMax: 40,
        ),
        ...extra,
      ],
    );

Emitter _spray(SpriteShape s, List<Key<int>> c, {int n = 10, double at = 0.05, double lo = 0.8, double hi = 2.0, double size = 0.07, double grav = -2.0, double life = 0.5, double dir = 90, double spread = 160}) => Emitter(
      burst: n,
      burstAt: at,
      lifeMin: life * 0.7,
      lifeMax: life,
      speedMin: lo,
      speedMax: hi,
      direction: dir,
      spread: spread,
      drag: 1.0,
      gravity: grav,
      sprite: s,
      size: [Key(0, size), Key(1, size * 0.4)],
      colour: c,
      spinMin: 60,
      spinMax: 240,
    );

// ---- steam: fire + water ----
const _steamSmoke = [Key(0, 0xFFFFFFFF), Key(0.5, 0xF0DCE8F0), Key(1, 0x00F0F8FF)];
const _steamHot = [Key(0, 0xFFFFE0A0), Key(0.5, 0xFFFF9040), Key(1, 0x00D03000)];
const _drop = [Key(0, 0xFFE8FFFF), Key(0.5, 0xFF70C0FF), Key(1, 0x002070D0)];

final vapeSteamCast = _cast('vape_steam_cast', 111, [
  _stream(_steamSmoke, rate: 46, size: 0.22),
  _bits(SpriteShape.flame, _steamHot, rate: 10, size: 0.09),
  _bits(SpriteShape.dot, _drop, rate: 22, size: 0.05, trail: 8),
]);
final vapeSteam = _impact('vape_steam', 112, _steamSmoke, [
  _spray(SpriteShape.dot, _drop, n: 12, size: 0.05),
  _spray(SpriteShape.flame, _steamHot, n: 4, size: 0.07, life: 0.3),
]);

// ---- thunderstorm: lightning + water ----
const _stormSmoke = [Key(0, 0xFF7C8498), Key(0.5, 0xF0545C74), Key(1, 0x00303848)];
const _bolt = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFF080), Key(1, 0x00FFC030)];

final vapeThunderstormCast = _cast('vape_thunderstorm_cast', 113, [
  _stream(_stormSmoke, rate: 46, size: 0.22),
  _bits(SpriteShape.streak, _bolt, rate: 20, size: 0.3, hi: 5.2, twinkle: 0.5),
  _bits(SpriteShape.dot, _drop, rate: 22, size: 0.045, trail: 8),
]);
final vapeThunderstorm = VfxEffect(
  name: 'vape_thunderstorm',
  frames: 20,
  fps: 18,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 2.5,
  pivotY: 0.9,
  seed: 114,
  emitters: [
    Emitter(
      shape: EmitterShape.box,
      width: 1.3,
      height: 0.2,
      offsetY: 1.5,
      rate: 44,
      emitFor: 0.7,
      lifeMin: 0.8,
      lifeMax: 1.0,
      speedMin: 0.02,
      speedMax: 0.1,
      direction: 90,
      spread: 160,
      sprite: SpriteShape.billow,
      size: [Key(0, 0.16), Key(0.4, 0.3), Key(1, 0.32)],
      sizeJitter: 0.3,
      colour: _stormSmoke,
      spinMin: 6,
      spinMax: 20,
    ),
    for (final (at, x) in [(0.25, -0.35), (0.4, 0.3), (0.55, 0.0)])
      Emitter(burst: 1, burstAt: at, offsetX: x, lifeMin: 0.12, lifeMax: 0.12, sprite: SpriteShape.bolt, size: [Key(0, 0.7)], colour: _bolt),
    Emitter(
      shape: EmitterShape.box,
      width: 1.1,
      height: 0.1,
      offsetY: 1.3,
      rate: 70,
      emitFor: 0.8,
      lifeMin: 0.3,
      lifeMax: 0.4,
      speedMin: 3,
      speedMax: 4,
      direction: 270,
      spread: 6,
      sprite: SpriteShape.streak,
      size: [Key(0, 0.22)],
      colour: [Key(0, 0xFFE0F4FF), Key(1, 0x0060A8F0)],
    ),
    _spray(SpriteShape.star, _bolt, n: 8, at: 0.3, size: 0.08, life: 0.3),
  ],
);

// ---- magma: fire + earth ----
const _magmaSmoke = [Key(0, 0xFFFFC060), Key(0.4, 0xF0D8501C), Key(1, 0x00401810)];
const _lava = [Key(0, 0xFFFFE890), Key(0.5, 0xFFFF6820), Key(1, 0x00A01800)];
const _rock = [Key(0, 0xFFB08868), Key(1, 0x00402820)];

final vapeMagmaCast = _cast('vape_magma_cast', 115, [
  _stream(_magmaSmoke, rate: 44, size: 0.22),
  _bits(SpriteShape.rock, _rock, rate: 10, size: 0.07, hi: 4),
  _bits(SpriteShape.flame, _lava, rate: 14, size: 0.09),
]);
final vapeMagma = _impact('vape_magma', 116, _magmaSmoke, [
  _spray(SpriteShape.rock, _rock, n: 6, size: 0.08, hi: 2.4),
  _spray(SpriteShape.flame, _lava, n: 8, size: 0.09, life: 0.4),
  _spray(SpriteShape.dot, _lava, n: 10, size: 0.05, hi: 2.6),
]);

// ---- blizzard: ice + wind ----
const _snowSmoke = [Key(0, 0xFFF4FCFF), Key(0.5, 0xF0B8DCF8), Key(1, 0x00D8F0FF)];
const _frost = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFA0E0FF), Key(1, 0x004890E0)];

final vapeBlizzardCast = _cast('vape_blizzard_cast', 117, [
  _stream(_snowSmoke, rate: 48, size: 0.2, spread: 14, hi: 3.8),
  _bits(SpriteShape.shard, _frost, rate: 16, size: 0.08, hi: 4.8),
  _bits(SpriteShape.dot, _frost, rate: 26, size: 0.04, curl: 0.15, trail: 6, h: 0.4),
]);
final vapeBlizzard = _impact('vape_blizzard', 118, _snowSmoke, [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.5,
    rate: 40,
    emitFor: 0.7,
    lifeMin: 0.5,
    lifeMax: 0.8,
    speedMin: 0.6,
    speedMax: 1.2,
    direction: 180,
    spread: 40,
    sprite: SpriteShape.dot,
    size: [Key(0, 0.04), Key(1, 0.02)],
    colour: _frost,
    curl: 0.12,
    curlHz: 1.5,
    trail: 5,
    trailGap: 0.025,
  ),
  _spray(SpriteShape.shard, _frost, n: 6, size: 0.08),
]);

// ---- toxic fog: poison + dark ----
const _toxSmoke = [Key(0, 0xFFA8B848), Key(0.5, 0xF0584878), Key(1, 0x00201830)];
const _toxGlow = [Key(0, 0xFFE0FF80), Key(0.5, 0xFFA0E040), Key(1, 0x00406018)];

final vapeToxicFogCast = _cast('vape_toxic_fog_cast', 119, [
  _stream(_toxSmoke, rate: 50, size: 0.24, spread: 13, hi: 3.2),
  _bits(SpriteShape.ring, _toxGlow, rate: 14, size: 0.05, hi: 3.6),
  _bits(SpriteShape.dot, _toxGlow, rate: 14, size: 0.04, curl: 0.12, trail: 5),
], life: 0.9);
final vapeToxicFog = _impact('vape_toxic_fog', 120, _toxSmoke, [
  Emitter(
    shape: EmitterShape.circle,
    radius: 0.35,
    rate: 14,
    emitFor: 0.8,
    lifeMin: 0.4,
    lifeMax: 0.6,
    speedMin: 0.3,
    speedMax: 0.7,
    direction: 90,
    spread: 30,
    sprite: SpriteShape.ring,
    size: [Key(0, 0.03), Key(1, 0.1)],
    colour: _toxGlow,
  ),
], radius: 0.4, rise: 0.35);

// ---- radiant smoke: holy + wind ----
const _radSmoke = [Key(0, 0xFFFFFFF0), Key(0.5, 0xF0F4FFD0), Key(1, 0x00E8FFF0)];
const _ray = [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFF0A0), Key(1, 0x00FFD060)];

final vapeRadiantCast = _cast('vape_radiant_cast', 121, [
  _stream(_radSmoke, rate: 44, size: 0.2, hi: 3.8),
  _bits(SpriteShape.star, _ray, rate: 14, size: 0.07, twinkle: 0.5),
  _bits(SpriteShape.crest, [Key(0, 0xFFE8FFF0), Key(1, 0x0070D0A0)], rate: 6, size: 0.14, hi: 3.4),
]);
final vapeRadiant = _impact('vape_radiant', 122, _radSmoke, [
  Emitter(
    shape: EmitterShape.box,
    width: 0.8,
    height: 0.1,
    rate: 14,
    emitFor: 0.5,
    lifeMin: 0.35,
    lifeMax: 0.5,
    speedMin: 0.8,
    speedMax: 1.4,
    direction: 90,
    spread: 20,
    sprite: SpriteShape.streak,
    size: [Key(0, 0.5)],
    colour: [Key(0, 0x00FFFFE8), Key(0.2, 0xC0FFFFF0), Key(1, 0x00FFF0A0)],
  ),
  _spray(SpriteShape.star, _ray, n: 8, size: 0.08),
], pivotY: 0.85);

// ---- smoke ring tricks as spells ----
const _ringCol = [Key(0, 0xFFFFFFFF), Key(0.7, 0xFFE4EEF6), Key(1, 0x00F0F8FF)];
// Dark rim laid under smoke so it holds on light rooms as well as dark ones.
const _smokeRim = [Key(0, 0xFF3C4660), Key(0.7, 0xE63C4660), Key(1, 0x003C4660)];

/// A shot ring: a dark rim ring underneath, the bright ring on top.
List<Emitter> _ringShot({double at = 0, double hi = 3.4, double size = 0.36, double yOff = 0, double angle = 0}) => [
      for (final (grow, col) in [(1.18, _smokeRim), (1.0, _ringCol)])
        Emitter(
          burst: 1,
          burstAt: at,
          offsetY: yOff,
          lifeMin: 0.95,
          lifeMax: 0.95,
          speedMin: hi,
          speedMax: hi,
          direction: angle,
          drag: 0.9,
          sprite: SpriteShape.torus,
          size: [Key(0, size * 0.6 * grow), Key(0.3, size * grow), Key(1, size * 1.5 * grow)],
          colour: col,
          trail: 3,
          trailGap: 0.04,
        ),
    ];

final vapeRingShotCast = _cast('vape_ring_shot_cast', 123, [
  ..._ringShot(),
  _bits(SpriteShape.puff, _ringCol, rate: 10, size: 0.05, hi: 2.2),
]);
final vapeRingBarrageCast = _cast('vape_ring_barrage_cast', 124, [
  ..._ringShot(size: 0.3),
  ..._ringShot(at: 0.12, yOff: 0.12, angle: 5, size: 0.27, hi: 3.2),
  ..._ringShot(at: 0.24, yOff: -0.12, angle: -5, size: 0.27, hi: 3.0),
  ..._ringShot(at: 0.36, yOff: 0.05, size: 0.22, hi: 3.3),
  ..._ringShot(at: 0.48, yOff: -0.06, angle: 3, size: 0.27, hi: 3.1),
], life: 1.0);

const _jellyBell = [Key(0, 0xE0F8FFFF), Key(0.5, 0xC8C8E4FF), Key(1, 0x00B0C8F0)];
final vapeJellyfishCast = _cast('vape_jellyfish_cast', 125, [
  Emitter(
    burst: 1,
    lifeMin: 0.85,
    lifeMax: 0.85,
    speedMin: 3.0,
    speedMax: 3.0,
    direction: 0,
    drag: 1.0,
    sprite: SpriteShape.billow,
    size: [Key(0, 0.1), Key(0.3, 0.2), Key(1, 0.25)],
    colour: _jellyBell,
  ),
  Emitter(
    shape: EmitterShape.box,
    width: 0.02,
    height: 0.16,
    rate: 40,
    emitFor: 0.6,
    lifeMin: 0.35,
    lifeMax: 0.5,
    speedMin: 0.2,
    speedMax: 0.6,
    direction: 180,
    spread: 20,
    gravity: -0.3,
    sprite: SpriteShape.dot,
    size: [Key(0, 0.04), Key(1, 0.015)],
    colour: [Key(0, 0xF0F0F8FF), Key(1, 0x00A0B8F0)],
    trail: 4,
    trailGap: 0.03,
    curl: 0.05,
    curlHz: 2,
  ),
], frames: 18, life: 1.0);

/// Smoke drawn in through the nose and mouth (pivot on the mouth).
final vapeFrenchInhale = VfxEffect(
  name: 'vape_french_inhale',
  frames: 14,
  fps: 14,
  blend: BlendMode.alpha,
  dither: true,
  billboardMetres: 1.2,
  seed: 126,
  anchor: 'mouth',
  emitters: [
    for (final (grow, col) in [(1.4, _smokeRim), (1.0, _ringCol)])
      for (final (ox, oy, d) in [(0.0, 0.14, 270.0), (0.2, 0.0, 180.0), (0.0, -0.1, 90.0)])
        Emitter(
          offsetX: ox,
          offsetY: oy,
          rate: 18,
          emitFor: 0.8,
          lifeMin: 0.26,
          lifeMax: 0.34,
          speedMin: 0.4,
          speedMax: 0.6,
          direction: d,
          spread: 24,
          sprite: SpriteShape.puff,
          size: [Key(0, 0.1 * grow), Key(1, 0.04 * grow)],
          colour: col,
          curl: 0.03,
          curlHz: 2,
          trail: 3,
          trailGap: 0.03,
        ),
    Emitter(burst: 1, burstAt: 0.55, lifeMin: 0.4, lifeMax: 0.4, sprite: SpriteShape.puff, size: [Key(0, 0.07), Key(1, 0.2)], colour: _smokeRim),
    Emitter(burst: 1, burstAt: 0.55, lifeMin: 0.4, lifeMax: 0.4, sprite: SpriteShape.puff, size: [Key(0, 0.05), Key(1, 0.15)], colour: _ringCol),
  ],
);

// ---- combat extras ----
const _flashHot = [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFE090), Key(1, 0x00FF8030)];
const _blockCool = [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFA0D0FF), Key(1, 0x004080FF)];

const blockSparkBig = VfxEffect(
  name: 'block_spark_big',
  frames: 9,
  fps: 22,
  billboardMetres: 1.8,
  seed: 127,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.2, lifeMax: 0.2, sprite: SpriteShape.star, size: [Key(0, 0.6), Key(1, 0.25)], colour: _flashHot),
    Emitter(burst: 1, lifeMin: 0.35, lifeMax: 0.35, sprite: SpriteShape.ring, size: [Key(0, 0.15), Key(1, 0.8)], colour: _blockCool),
    Emitter(burst: 1, burstAt: 0.04, lifeMin: 0.3, lifeMax: 0.3, sprite: SpriteShape.hex, size: [Key(0, 0.2), Key(1, 0.5)], colour: _blockCool, spinMin: 60, spinMax: 90),
    Emitter(burst: 16, outward: true, lifeMin: 0.2, lifeMax: 0.38, speedMin: 3, speedMax: 7, drag: 5, sprite: SpriteShape.streak, size: [Key(0, 0.34), Key(1, 0.06)], colour: _flashHot),
  ],
);

const critStarBurst = VfxEffect(
  name: 'crit_star_burst',
  frames: 12,
  fps: 22,
  billboardMetres: 2.0,
  seed: 128,
  emitters: [
    Emitter(burst: 1, lifeMin: 0.3, lifeMax: 0.3, sprite: SpriteShape.star, size: [Key(0, 0.3), Key(0.3, 0.8), Key(1, 0.5)], colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFE060), Key(1, 0x00FF9020)], spinMin: 40, spinMax: 60),
    Emitter(burst: 1, lifeMin: 0.35, lifeMax: 0.35, sprite: SpriteShape.ring, size: [Key(0, 0.2), Key(1, 0.9)], colour: _flashHot),
    Emitter(burst: 12, burstAt: 0.03, outward: true, lifeMin: 0.35, lifeMax: 0.5, speedMin: 1.6, speedMax: 3.2, drag: 3, sprite: SpriteShape.star, size: [Key(0, 0.16), Key(0.6, 0.12), Key(1, 0)], colour: [Key(0, 0xFFFFFFFF), Key(0.4, 0xFFFFD848), Key(1, 0x00FF8020)], spinMin: 100, spinMax: 300, twinkle: 0.4, twinkleHz: 8),
    Emitter(burst: 10, outward: true, lifeMin: 0.15, lifeMax: 0.25, speedMin: 5, speedMax: 8, drag: 6, sprite: SpriteShape.streak, size: [Key(0, 0.4), Key(1, 0.05)], colour: _flashHot),
  ],
);

/// Dizzy spiral and stars circling up off the head; pivot above the head.
const koSpiral = VfxEffect(
  name: 'ko_spiral',
  frames: 16,
  fps: 16,
  billboardMetres: 1.2,
  seed: 129,
  anchor: 'head',
  emitters: [
    Emitter(
      rate: 40,
      emitFor: 0.8,
      lifeMin: 0.45,
      lifeMax: 0.55,
      speedMin: 0.35,
      speedMax: 0.4,
      direction: 90,
      sprite: SpriteShape.dot,
      size: [Key(0, 0.045), Key(1, 0.02)],
      colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFC8B0FF), Key(1, 0x006040D0)],
      curl: 0.2,
      curlHz: 1.6,
      trail: 5,
      trailGap: 0.025,
    ),
    Emitter(
      rate: 8,
      emitFor: 0.8,
      lifeMin: 0.5,
      lifeMax: 0.6,
      speedMin: 0.3,
      speedMax: 0.4,
      direction: 90,
      sprite: SpriteShape.star,
      size: [Key(0, 0.05), Key(0.4, 0.1), Key(1, 0.03)],
      colour: [Key(0, 0xFFFFFFE0), Key(0.5, 0xFFFFE060), Key(1, 0x00D08000)],
      curl: 0.25,
      curlHz: -1.3,
      twinkle: 0.4,
      twinkleHz: 6,
    ),
  ],
);

/// A bright vertical beam dropping onto the feet with sparkles climbing it.
const reviveBeam = VfxEffect(
  name: 'revive_beam',
  frames: 20,
  fps: 18,
  billboardMetres: 3.0,
  pivotY: 0.92,
  seed: 130,
  emitters: [
    Emitter(shape: EmitterShape.box, width: 0.45, height: 0, rate: 90, emitFor: 0.8, lifeMin: 0.35, lifeMax: 0.5, speedMin: 3.5, speedMax: 5, direction: 90, spread: 2, sprite: SpriteShape.streak, size: [Key(0, 0.9), Key(1, 0.5)], colour: [Key(0, 0xFFFFFFFF), Key(0.3, 0xFFFFF8C0), Key(1, 0x00FFD060)]),
    Emitter(burst: 1, lifeMin: 0.5, lifeMax: 0.5, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.7)], colour: _flashHot),
    Emitter(burst: 1, burstAt: 0.3, lifeMin: 0.5, lifeMax: 0.5, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.7)], colour: _flashHot),
    Emitter(shape: EmitterShape.box, width: 0.5, height: 0.1, rate: 22, emitFor: 0.9, lifeMin: 0.6, lifeMax: 0.9, speedMin: 1.0, speedMax: 1.8, direction: 90, spread: 6, sprite: SpriteShape.star, size: [Key(0, 0.02), Key(0.3, 0.1), Key(1, 0)], colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFE890), Key(1, 0x00FFC040)], twinkle: 0.5, twinkleHz: 6),
  ],
);

/// Rings and arrows climbing a pillar of light; pivot at the feet.
final levelUpColumn = VfxEffect(
  name: 'level_up_column',
  frames: 20,
  fps: 18,
  billboardMetres: 3.0,
  pivotY: 0.92,
  seed: 131,
  emitters: [
    Emitter(shape: EmitterShape.box, width: 0.7, height: 0, rate: 60, emitFor: 0.9, lifeMin: 0.4, lifeMax: 0.6, speedMin: 2.5, speedMax: 3.5, direction: 90, sprite: SpriteShape.streak, size: [Key(0, 0.6), Key(1, 0.3)], colour: [Key(0, 0xA0FFFFFF), Key(0.4, 0x80B8F8A0), Key(1, 0x0060D860)]),
    for (var i = 0; i < 4; i++)
      Emitter(burst: 1, burstAt: 0.1 + i * 0.2, lifeMin: 0.3, lifeMax: 0.3, speedMin: 2.5, speedMax: 2.5, direction: 90, sprite: SpriteShape.ring, size: [Key(0, 0.35), Key(1, 0.3)], colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFB8FF90), Key(1, 0x0040C040)]),
    Emitter(shape: EmitterShape.box, width: 0.6, height: 0.1, rate: 8, emitFor: 0.9, lifeMin: 0.5, lifeMax: 0.7, speedMin: 1.6, speedMax: 2.2, direction: 90, sprite: SpriteShape.arrow, size: [Key(0, 0.08), Key(1, 0.06)], colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFFFE860), Key(1, 0x00FFA020)]),
  ],
);

// ---- UI-ish world effects (loops) ----
/// A chevron bobbing above a quest giver or goal; pivot at its resting point
/// (anchor head: stand it above the head).
final questMarkerBounce = VfxEffect(
  name: 'quest_marker_bounce',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 0.9,
  pivotY: 0.75,
  seed: 132,
  anchor: 'head',
  emitters: [
    for (final at in [0.0, 0.5])
      for (final (grow, col) in [
        (1.0, const [Key(0, 0xFFFFB020), Key(0.7, 0xFFF08000), Key(1, 0xFFD06000)]),
      ])
      Emitter(
        burst: 1,
        burstAt: at,
        offsetY: 0.1,
        lifeMin: 0.5,
        lifeMax: 0.5,
        speedMin: 0.4,
        speedMax: 0.4,
        direction: 270,
        drag: 3,
        sprite: SpriteShape.bigArrow,
        size: [Key(0, 0.17 * grow), Key(0.3, 0.2 * grow), Key(1, 0.18 * grow)],
        colour: col,
      ),
  ],
);

/// A small glint loop for something that can be used; pivot at its centre.
const interactSparkle = VfxEffect(
  name: 'interact_sparkle',
  frames: 12,
  fps: 12,
  loop: true,
  billboardMetres: 0.8,
  seed: 133,
  anchor: 'chest',
  emitters: [
    Emitter(shape: EmitterShape.circle, radius: 0.22, rate: 7, lifeMin: 0.6, lifeMax: 0.9, speedMin: 0.05, speedMax: 0.12, direction: 90, spread: 80, sprite: SpriteShape.star, size: [Key(0, 0.02), Key(0.4, 0.07), Key(1, 0)], colour: [Key(0, 0xFFFFFFFF), Key(0.5, 0xFFC8F0FF), Key(1, 0x0080B0FF)], twinkle: 0.4, twinkleHz: 4),
  ],
);

/// A hovering crystal with a soft pulse and motes; pivot at the ground below.
const saveCrystalGlow = VfxEffect(
  name: 'save_crystal_glow',
  frames: 20,
  fps: 12,
  loop: true,
  billboardMetres: 1.6,
  pivotY: 0.9,
  seed: 134,
  anchor: 'feet',
  emitters: [
    Emitter(rate: 4, offsetY: 0.8, lifeMin: 1.2, lifeMax: 1.2, speedMin: 0.02, speedMax: 0.02, direction: 90, sprite: SpriteShape.shard, size: [Key(0, 0.2), Key(0.5, 0.26), Key(1, 0.2)], colour: [Key(0, 0x00A0F0FF), Key(0.25, 0xFFB8F0FF), Key(0.75, 0xFF90C0FF), Key(1, 0x006090F0)]),
    Emitter(rate: 5, offsetY: 0.8, lifeMin: 1.0, lifeMax: 1.3, speedMin: 0, speedMax: 0.02, sprite: SpriteShape.puff, size: [Key(0, 0.2), Key(0.5, 0.42), Key(1, 0.2)], colour: [Key(0, 0x0060C0FF), Key(0.4, 0x5090D0FF), Key(1, 0x004060C0)]),
    Emitter(shape: EmitterShape.ring, radius: 0.3, rate: 3, lifeMin: 1.2, lifeMax: 1.2, speedMin: 0, speedMax: 0, sprite: SpriteShape.ring, size: [Key(0, 0.1), Key(1, 0.3)], colour: [Key(0, 0xA0C0F0FF), Key(1, 0x004080E0)]),
    Emitter(shape: EmitterShape.circle, radius: 0.3, offsetY: 0.8, rate: 6, lifeMin: 0.8, lifeMax: 1.2, speedMin: 0.05, speedMax: 0.15, direction: 90, spread: 180, sprite: SpriteShape.star, size: [Key(0, 0.01), Key(0.4, 0.05), Key(1, 0)], colour: [Key(0, 0xFFFFFFFF), Key(1, 0x0090C0FF)], twinkle: 0.5, twinkleHz: 4),
  ],
);

final batch5Combos = [
  vapeSteamCast, vapeSteam, vapeThunderstormCast, vapeThunderstorm, vapeMagmaCast, vapeMagma,
  vapeBlizzardCast, vapeBlizzard, vapeToxicFogCast, vapeToxicFog, vapeRadiantCast, vapeRadiant,
];
final batch5Tricks = [vapeRingShotCast, vapeRingBarrageCast, vapeJellyfishCast, vapeFrenchInhale];
final batch5Combat = [blockSparkBig, critStarBurst, koSpiral, reviveBeam, levelUpColumn];
final batch5World = [questMarkerBounce, interactSparkle, saveCrystalGlow];
final batch5Effects = [...batch5Combos, ...batch5Tricks, ...batch5Combat, ...batch5World];
